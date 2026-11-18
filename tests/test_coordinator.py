import importlib.util
import json
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
from unittest.mock import patch

spec=importlib.util.spec_from_file_location('coordinator',Path(__file__).resolve().parents[1]/'tools/coordinator/coordinator.py')
c=importlib.util.module_from_spec(spec); spec.loader.exec_module(c)

class CoordinatorTests(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory(); self.root=Path(self.tmp.name)
        self.patches=[patch.object(c,'ROOT',self.root),patch.object(c,'STATE',self.root/'.coordinator')]
        for p in self.patches:p.start()
        c.init()
    def tearDown(self):
        for p in self.patches:p.stop()
        self.tmp.cleanup()
    def task(self,simulation='pass',dry=True):
        t=dict(id='test',title='Test',description='test',allowed_paths=['docs/test.md'],status='pending',cycle=0,runtime_seconds=0,dry_run=dry,simulation=simulation,branch='claude/test')
        c.write(c.STATE/'tasks/test.json',t); return t
    def test_dry_pass_no_external_calls(self):
        self.task()
        with patch.object(c,'run',side_effect=AssertionError('external call')): c.tick(True); c.tick(True)
        t=c.read(c.STATE/'tasks/test.json'); self.assertEqual(t['status'],'dry_run_complete'); self.assertEqual(t['cycle'],1)
        self.assertEqual(len(list((c.STATE/'messages').glob('*.json'))),2)
    def test_three_review_cycles(self):
        self.task('changes')
        for _ in range(5):c.tick(True)
        t=c.read(c.STATE/'tasks/test.json'); self.assertEqual(t['cycle'],3); self.assertEqual(t['status'],'review_limit_reached')
    def test_live_disabled(self):
        self.task(dry=False); c.tick(False)
        self.assertEqual(c.read(c.STATE/'tasks/test.json')['cycle'],0)
    def test_interrupted_run_blocks(self):
        t=self.task(); t['status']='running'; c.write(c.STATE/'tasks/test.json',t); c.tick(True)
        self.assertEqual(c.read(c.STATE/'tasks/test.json')['status'],'blocked')
    def test_duplicate_lock(self):
        with c.locked():
            with self.assertRaises(RuntimeError):
                with c.locked():pass
    def test_paths(self):
        for path in ('../docs/a.md','/tmp/a.md','docs/../AGENTS.md','docs/AGENTS.md','docs/.hidden/a.md',
                     'tools/coordinator/coordinator.py','tests/test_coordinator.py','MASTER_PLAN.md','CLAUDE.md',
                     'blender/miasma.blend','blender/export.fbx','src/server/run.py','.github/workflows/ci.yml','src/'):
            with self.assertRaises(ValueError,msg=path): c.safe_path(path)
    def test_phase1_paths_allowed(self):
        for path in ('docs/characters/miasma.md','blender/scripts/build_miasma.py','blender/pipeline/export_settings.json',
                     'src/shared/Abilities/AbilityStateMachine.luau','src/server/init.server.lua','tests/luau/abilities.spec.luau','default.project.json'):
            self.assertEqual(c.safe_path(path),path)
    # --- usage limits, billing and auth --------------------------------------
    def live_config(self):
        config=dict(c.read(c.STATE/'config.json'),enabled=True,accept_codex_estimated_budget=True,daily_call_limit=10,
                    daily_budget_usd=10,claude_call_budget_usd=1,codex_call_reservation_usd=1)
        c.write(c.STATE/'config.json',config)
        for name in ('MASTER_PLAN.md','AGENTS.md','CLAUDE.md','COLLABORATION.md','DECISIONS.md'):(self.root/name).write_text('spec')
        return config
    def test_classify_provider_messages(self):
        epoch=1893456000
        with self.assertRaises(c.UsageLimit) as e: c.classify('claude',c.error_text('claude',json.dumps({'is_error':True,'result':f'Claude AI usage limit reached|{epoch}'}),''))
        self.assertEqual(e.exception.until.timestamp(),epoch)
        start=c.dt.datetime.now().astimezone()
        with self.assertRaises(c.UsageLimit) as e: c.classify('codex',c.error_text('codex','',"prompt...\nERROR: You've hit your usage limit. Try again in 2 hours 5 minutes."))
        self.assertAlmostEqual((e.exception.until-start).total_seconds(),7500,delta=60)
        with self.assertRaises(c.Halt): c.classify('claude','Credit balance is too low')
        with self.assertRaises(c.Halt): c.classify('claude','Invalid API key · Please run /login')
        # Codex echoes the prompt (project docs mention billing/credits); only ERROR lines count.
        text=c.error_text('codex','','user: specs say no API billing, no credits, no payment\n'*50+'ERROR: stream disconnected unexpectedly')
        c.classify('codex',text)  # generic error: no Halt/UsageLimit
    def test_reset_time_clock_formats(self):
        base=c.dt.datetime(2026,11,18,16,30,tzinfo=c.dt.timezone.utc)
        self.assertEqual(c.reset_time('resets 3pm',base),base.replace(day=19,hour=15,minute=0))
        self.assertEqual(c.reset_time('try again at 5:45 PM',base),base.replace(hour=17,minute=45))
        self.assertIsNone(c.reset_time('limit reached',base))
    def test_usage_limit_pauses_then_retries_same_cycle(self):
        self.live_config(); t=self.task(dry=False)
        with patch.object(c,'check_auth'),patch.object(c,'run',return_value=''),patch.object(c,'git_remote'),patch.object(c,'call_agent',side_effect=c.UsageLimit('claude limit',None)):
            c.tick(False)
        t=c.read(c.STATE/'tasks/test.json'); p=c.pause_state()
        self.assertEqual((t['status'],t['cycle']),('pending',0)); self.assertIsNotNone(p)
        self.assertAlmostEqual((c.dt.datetime.fromisoformat(p['until'])-c.dt.datetime.now(c.dt.timezone.utc)).total_seconds(),1800,delta=60)
        with patch.object(c,'check_auth'),patch.object(c,'process',side_effect=AssertionError('must stay paused')): c.tick(False)
        c.set_pause(c.UsageLimit('again',None)); self.assertEqual(c.pause_state()['attempts'],2)
        self.assertAlmostEqual((c.dt.datetime.fromisoformat(c.pause_state()['until'])-c.dt.datetime.now(c.dt.timezone.utc)).total_seconds(),3600,delta=60)
        c.write(c.STATE/'pause.json',dict(c.pause_state(),until='2000-01-01T00:00:00+00:00'))
        with patch.object(c,'check_auth'),patch.object(c,'process') as proc: c.tick(False)
        proc.assert_called_once()
    def test_codex_limit_resumes_review_without_new_claude_call(self):
        config=self.live_config(); t=self.task(dry=False); work=c.STATE/'worktrees/test'; work.mkdir(parents=True)
        t.update(cycle=1,stage='review',base_sha='base'); c.write(c.STATE/'tasks/test.json',t)
        def external(args,**kwargs):
            if args[:2]==['fake-gh','pr'] and args[2]=='list': return '[]'
            return 'https://example.test/pr/1' if args[0]=='fake-gh' else 'sha'
        c.write(c.STATE/'config.json',dict(config,gh_path='fake-gh'))
        roles=[]
        def agent(cfg,task,role,prompt,w): roles.append(role); return {'verdict':'pass','feedback':'ok'}
        with patch.object(c,'check_auth'),patch.object(c,'run',side_effect=external),patch.object(c,'git_remote'),patch.object(c,'call_agent',side_effect=agent):
            c.tick(False)
        t=c.read(c.STATE/'tasks/test.json')
        self.assertEqual(roles,['codex']); self.assertEqual(t['cycle'],1); self.assertNotIn('stage',t); self.assertEqual(t['status'],'awaiting_human_approval')
    def test_auth_failure_halts_until_resume(self):
        self.live_config(); self.task(dry=False)
        with patch.object(c,'check_auth',side_effect=c.Halt('Claude authentication required')),patch.object(c,'process') as proc: c.tick(False)
        proc.assert_not_called(); self.assertTrue((c.STATE/'halt.json').exists())
        self.assertEqual(c.read(c.STATE/'tasks/test.json')['status'],'pending')
        with patch.object(c,'check_auth',side_effect=AssertionError('halted: no checks')),patch.object(c,'process') as proc: c.tick(False)
        proc.assert_not_called()
    def test_billing_error_during_call_halts(self):
        self.live_config(); self.task(dry=False)
        with patch.object(c,'check_auth'),patch.object(c,'process',side_effect=c.Halt('billing')): c.tick(False)
        self.assertEqual(c.read(c.STATE/'tasks/test.json')['status'],'blocked'); self.assertTrue((c.STATE/'halt.json').exists())
    def test_allowlist_and_atomic_validation(self):
        t=self.task(); work=self.root/'work'; work.mkdir()
        with self.assertRaises(ValueError): c.apply_files(work,t,{'summary':'x','files':[{'path':'docs/test.md','content':'ok'},{'path':'docs/other.md','content':'no'}]})
        self.assertFalse((work/'docs/test.md').exists())
    def test_symlink(self):
        t=self.task(); work=self.root/'work'; work.mkdir(); (work/'docs').symlink_to(self.root,target_is_directory=True)
        with self.assertRaises(ValueError):c.apply_files(work,t,{'summary':'x','files':[{'path':'docs/test.md','content':'no'}]})
    def test_budget_and_calls_persist(self):
        config=dict(c.DEFAULT,accept_codex_estimated_budget=True,daily_call_limit=1,
                    daily_budget_usd=1,claude_call_budget_usd=.5,codex_call_reservation_usd=.5)
        c.reserve(config,'claude')
        with self.assertRaises(RuntimeError):c.reserve(config,'codex')
        self.assertEqual(c.read(c.STATE/'usage.json')['calls'],1)
    def test_budget_consent_required(self):
        with self.assertRaises(RuntimeError):c.reserve(c.DEFAULT,'codex')
    def test_zero_spend_defaults_block_even_with_budget_acknowledged(self):
        config=dict(c.DEFAULT,enabled=True,accept_codex_estimated_budget=True)
        for role in ('claude','codex'):
            with self.assertRaises(RuntimeError):c.reserve(config,role)
        self.assertFalse((c.STATE/'usage.json').exists())
    def test_no_model_process_when_zero_spend(self):
        t=self.task(dry=False)
        config=dict(c.DEFAULT,enabled=True,accept_codex_estimated_budget=True)
        with patch.object(c,'run',side_effect=AssertionError('model process must not start')):
            with self.assertRaises(RuntimeError):c.call_agent(config,t,'claude','test',self.root)
    def test_timeout(self):
        with self.assertRaises(subprocess.TimeoutExpired):c.run(['/bin/sleep','2'],timeout=.05)
    def test_scheduler_interval_and_dry_run(self):
        with patch.object(c,'run',return_value='') as external:
            c.scheduler('start',True)
        import plistlib
        plist=plistlib.loads((c.STATE/'scheduler.plist').read_bytes())
        self.assertEqual(plist['StartInterval'],300)
        self.assertTrue(plist['RunAtLoad'])
        self.assertEqual(plist['ProgramArguments'][-1],'--dry-run')
        self.assertEqual(external.call_args.args[0][1],'bootstrap')
    def test_scheduler_env_has_keychain_identity_and_no_paid_auth(self):
        # Regression: launchd env lacked USER, so Claude's Keychain-stored
        # subscription login was invisible and auth status said loggedIn=false.
        import os,plistlib,pwd
        user=pwd.getpwuid(os.getuid()).pw_name
        leaked={name:'should-not-pass' for name in c.PAID_AUTH_VARS}
        with patch.dict(os.environ,leaked),patch.dict(os.environ,{'USER':'someone-else'}),patch.object(c,'run',return_value=''):
            env=c.scheduler_env(); c.scheduler('start',True)
        plist_env=plistlib.loads((c.STATE/'scheduler.plist').read_bytes())['EnvironmentVariables']
        for e in (env,plist_env):
            self.assertEqual(e['USER'],user); self.assertEqual(e['LOGNAME'],user); self.assertIn('HOME',e)
            for name in c.PAID_AUTH_VARS: self.assertNotIn(name,e)
    def test_claude_call_uses_scheduler_env(self):
        import os
        t=self.task(dry=False)
        config=dict(c.DEFAULT,enabled=True,accept_codex_estimated_budget=True,daily_call_limit=1,daily_budget_usd=1,claude_call_budget_usd=.5)
        (c.STATE/'logs').mkdir(exist_ok=True)
        reply=json.dumps({'is_error':False,'result':'<<<SUMMARY>>>\nx\n<<<FILE docs/test.md>>>\n'+'Real content line for the brief.\n'*3+'<<<END FILE>>>\n'})
        with patch.dict(os.environ,{'ANTHROPIC_API_KEY':'should-not-pass'}),patch.object(c,'run',return_value=reply) as external:
            c.call_agent(config,t,'claude','test',self.root)
        env=external.call_args.kwargs['env']
        self.assertEqual(env,c.scheduler_env()); self.assertNotIn('ANTHROPIC_API_KEY',env)
    def test_live_start_checks_subscription_auth_in_scheduler_env(self):
        config=dict(c.read(c.STATE/'config.json'),enabled=True,accept_codex_estimated_budget=True,claude_path='fake-claude',gh_path='fake-gh',codex_path='fake-codex')
        c.write(c.STATE/'config.json',config); calls=[]
        def external(args,**kwargs):
            calls.append((args,kwargs))
            if args[0]=='fake-claude': return json.dumps({'loggedIn':True,'authMethod':'api_key'})
            return ''
        with patch.object(c,'run',side_effect=external):
            with self.assertRaisesRegex(RuntimeError,'subscription'):c.scheduler('start',False)
        claude=[k for a,k in calls if a[0]=='fake-claude'][0]
        self.assertEqual(claude['env'],c.scheduler_env())
        self.assertFalse(any(a[1]=='bootstrap' for a,_ in calls))
    @unittest.skipUnless(shutil.which('claude'),'Claude CLI not installed')
    def test_real_claude_subscription_auth_in_scheduler_env(self):
        # Local check: auth status reads stored login only (no inference/usage).
        out=subprocess.run([shutil.which('claude'),'auth','status'],env=c.scheduler_env(),capture_output=True,text=True,timeout=30)
        auth=json.loads(out.stdout)
        self.assertTrue(auth.get('loggedIn'),'Claude CLI not logged in under scheduler env')
        self.assertEqual(auth.get('authMethod'),'claude.ai')
    def test_parse_delimited_files(self):
        text=('<<<SUMMARY>>>\nAdded brief.\n<<<FILE docs/a.md>>>\n# Miasma\n\nRole fantasy: area denial strategist.\n<<<END FILE>>>\n'
              '<<<FILE src/shared/A.luau>>>\n```lua\nlocal A = {}\n-- ability registry module for testing\nreturn A\n```\n<<<END FILE>>>')
        r=c.parse_files(text)
        self.assertEqual(r['summary'],'Added brief.')
        self.assertEqual([f['path'] for f in r['files']],['docs/a.md','src/shared/A.luau'])
        self.assertEqual(r['files'][1]['content'],'local A = {}\n-- ability registry module for testing\nreturn A\n')
    def test_parse_rejects_placeholder_or_missing_files(self):
        with self.assertRaises(ValueError): c.parse_files('{"summary":"test","files":[]}')
        with self.assertRaises(ValueError): c.parse_files('<<<FILE docs/a.md>>>\ntest content\n<<<END FILE>>>')
    def test_failed_command_keeps_redacted_stdout(self):
        secret='sk-ant-api03-'+'x'*40
        script=f'echo \'{{"subtype":"error_max_budget_usd","token":"{secret}"}}\'; echo "auth ghp_{"y"*36}" >&2; exit 1'
        with self.assertRaises(c.CommandError) as caught: c.run(['/bin/sh','-c',script])
        message=str(caught.exception)
        self.assertIn('error_max_budget_usd',message); self.assertIn('<redacted>',message)
        self.assertNotIn(secret,message); self.assertNotIn('y'*36,message)
    def test_failed_claude_call_reports_reason_and_keeps_log(self):
        t=self.task(dry=False)
        config=dict(c.DEFAULT,enabled=True,accept_codex_estimated_budget=True,daily_call_limit=1,daily_budget_usd=1,claude_call_budget_usd=.5)
        (c.STATE/'logs').mkdir(exist_ok=True)
        stdout=json.dumps({'type':'result','subtype':'error_max_budget_usd','is_error':True,'errors':['Reached maximum budget'],'session':'Bearer abcdefghijklmnop'})
        with patch.object(c,'run',side_effect=c.CommandError('claude',1,stdout,'')):
            with self.assertRaisesRegex(RuntimeError,'error_max_budget_usd.*Reached maximum budget'):c.call_agent(config,t,'claude','test',self.root)
        log=(c.STATE/'logs/test-00-claude.log').read_text()
        self.assertIn('error_max_budget_usd',log); self.assertNotIn('abcdefghijklmnop',log)
    def test_codex_call_uses_scheduler_env(self):
        import os
        t=self.task(dry=False)
        config=dict(c.DEFAULT,enabled=True,accept_codex_estimated_budget=True,daily_call_limit=1,daily_budget_usd=1,codex_call_reservation_usd=.5,codex_path='fake-codex')
        (c.STATE/'logs').mkdir(exist_ok=True); c.write(c.STATE/'logs/test-00-codex.result.json',{'verdict':'pass','feedback':'ok'})
        with patch.dict(os.environ,{'OPENAI_API_KEY':'should-not-pass','CODEX_API_KEY':'should-not-pass'}),patch.object(c,'run',return_value='') as external:
            c.call_agent(config,t,'codex','test',self.root)
        env=external.call_args.kwargs['env']
        self.assertEqual(env,c.scheduler_env()); self.assertNotIn('OPENAI_API_KEY',env); self.assertNotIn('CODEX_API_KEY',env)
    def test_live_start_requires_codex_chatgpt_login(self):
        config=dict(c.read(c.STATE/'config.json'),enabled=True,accept_codex_estimated_budget=True,claude_path='fake-claude',gh_path='fake-gh',codex_path='fake-codex')
        c.write(c.STATE/'config.json',config); calls=[]
        def external(args,**kwargs):
            calls.append(args)
            if args[0]=='fake-claude': return json.dumps({'loggedIn':True,'authMethod':'claude.ai'})
            if args[0]=='fake-codex': return 'Logged in using an API key - sk-proj-'+'z'*30
            return ''
        with patch.object(c,'run',side_effect=external):
            with self.assertRaisesRegex(RuntimeError,'ChatGPT subscription') as caught:c.scheduler('start',False)
        self.assertNotIn('z'*30,str(caught.exception))
        self.assertFalse(any(a[1]=='bootstrap' for a in calls))
    def test_git_remote_uses_gh_credentials_without_prompts(self):
        with patch.object(c,'run',return_value='') as external:
            c.git_remote(dict(c.DEFAULT,gh_path='/opt/gh dir/gh'),['push','-u','origin','b'])
        args=external.call_args.args[0]; env=external.call_args.kwargs['env']
        self.assertEqual(args[:5],['git','-c','credential.helper=','-c','credential.helper=!"/opt/gh dir/gh" auth git-credential'])
        self.assertEqual(args[5:],['push','-u','origin','b']); self.assertEqual(env['GIT_TERMINAL_PROMPT'],'0')
    def test_live_start_requires_safeguards(self):
        with patch.object(c,'run',side_effect=AssertionError('external call')):
            with self.assertRaises(RuntimeError):c.scheduler('start',False)
    def test_scheduler_stop(self):
        with patch.object(c.subprocess,'run',return_value=subprocess.CompletedProcess([],0,'','')) as external:
            c.scheduler('stop',False)
        self.assertEqual(external.call_args.args[0][1],'bootout')
    def test_live_cycle_with_mock_agents_and_real_git(self):
        # Exercises worktree, commit, feedback, push, and PR routing without AI/network.
        def git(*args,cwd=None):return subprocess.check_output(['git',*args],cwd=cwd or self.root,text=True,stderr=subprocess.DEVNULL)
        remote=self.root/'remote.git'; git('init','--bare',str(remote))
        git('init','-b','main'); git('config','user.email','test@example.com');git('config','user.name','Test')
        for name in ('MASTER_PLAN.md','AGENTS.md','CLAUDE.md','COLLABORATION.md','DECISIONS.md'):(self.root/name).write_text('Documentation only')
        git('add','.'); git('commit','-m','initial'); git('remote','add','origin',str(remote));git('push','-u','origin','main')
        t=self.task(dry=False); config=dict(c.DEFAULT,gh_path='fake-gh')
        original=c.run
        def external(args,**kwargs):
            if args[0]=='fake-gh':return '[]' if args[1:3]==['pr','list'] else 'https://example.test/pr/1'
            return original(args,**kwargs)
        with patch.object(c,'run',side_effect=external),patch.object(c,'call_agent',side_effect=[{'summary':'done','files':[{'path':'docs/test.md','content':'hello'}]},{'verdict':'pass','feedback':'OK'}]):
            c.process(config,t)
        self.assertEqual(t['status'],'awaiting_human_approval');self.assertEqual(git('branch','--show-current').strip(),'main')
        self.assertEqual(git('show','claude/test:docs/test.md').strip(),'hello')


BLENDER=Path(c.DEFAULT['blender_path'])
FIXTURE=Path(__file__).resolve().parent/'fixtures'/'blender_good_character.py'

class BlenderBuildTests(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory(); self.root=Path(self.tmp.name).resolve()
        self.patches=[patch.object(c,'ROOT',self.root),patch.object(c,'STATE',self.root/'.coordinator')]
        for p in self.patches:p.start()
        c.init()
    def tearDown(self):
        for p in self.patches:p.stop()
        self.tmp.cleanup()
    def test_script_screen(self):
        c.check_script(FIXTURE.read_text())
        for bad in ('import subprocess','from socket import socket','import os\nos.system("x")','open("/tmp/x","w")',
                    'bpy.ops.wm.save_as_mainfile(filepath="x")','bpy.ops.export_scene.fbx(filepath="x")','__import__("os")',
                    'exec("x")','bpy.app.handlers.load_post.append(f)','import shutil','x=os.environ["HOME"]'):
            with self.assertRaises(ValueError,msg=bad): c.check_script(bad)
    def test_sandbox_profile(self):
        prof=c.sandbox_profile(self.root/'out')
        self.assertIn('(deny network*)',prof); self.assertIn('(deny file-write*)',prof)
        self.assertIn(json.dumps(str((self.root/'out').resolve())),prof)
        for d in ('.codex','.claude','.ssh','Library/Keychains'): self.assertIn(json.dumps(str(Path.home()/d)),prof)
    @unittest.skipUnless(Path('/usr/bin/sandbox-exec').exists(),'macOS only')
    def test_sandbox_blocks_secrets_and_writes(self):
        out=self.root/'out'; out.mkdir(); prof=self.root/'p.sb'; prof.write_text(c.sandbox_profile(out))
        target=Path.home()/'.claude.json'
        if target.exists():
            r=subprocess.run(['/usr/bin/sandbox-exec','-f',str(prof),'/bin/cat',str(target)],capture_output=True)
            self.assertNotEqual(r.returncode,0)
        home_dir=Path(tempfile.mkdtemp(dir=Path.home()/'Library'/'Caches'))  # temp folders are writable by design
        try:
            r=subprocess.run(['/usr/bin/sandbox-exec','-f',str(prof),'/usr/bin/touch',str(home_dir/'outside')],capture_output=True)
            self.assertNotEqual(r.returncode,0); self.assertFalse((home_dir/'outside').exists())
        finally: shutil.rmtree(home_dir)
        r=subprocess.run(['/usr/bin/sandbox-exec','-f',str(prof),'/usr/bin/touch',str(out/'inside')],capture_output=True)
        self.assertEqual(r.returncode,0)
    def test_agent_image_arguments(self):
        t=dict(id='b',cycle=1,runtime_seconds=0); img=self.root/'i.png'; img.write_bytes(b'png')
        config=dict(c.DEFAULT,enabled=True,accept_codex_estimated_budget=True,daily_call_limit=5,daily_budget_usd=5,claude_call_budget_usd=1,codex_call_reservation_usd=1,codex_path='fake-codex',claude_path='fake-claude')
        (c.STATE/'logs').mkdir(exist_ok=True); c.write(c.STATE/'logs/b-01-codex.result.json',{'verdict':'pass','feedback':'ok'})
        with patch.object(c,'run',return_value='') as ext: c.call_agent(config,t,'codex','p',self.root,images=[img,self.root/'missing.png'])
        self.assertIn(f'--image={img}',ext.call_args.args[0]); self.assertEqual(ext.call_args.args[0][-1],'-'); self.assertNotIn('missing',str(ext.call_args.args[0]))
        result=json.dumps({'type':'result','is_error':False,'result':'<<<FILE docs/x.md>>>\n'+'Body line long enough to count.\n'*2+'<<<END FILE>>>'})
        with patch.object(c,'run',return_value='{"type":"system"}\n'+result+'\n') as ext: c.call_agent(config,t,'claude','p',self.root,images=[img])
        args=ext.call_args.args[0]; self.assertIn('stream-json',args)
        msg=json.loads(ext.call_args.kwargs['input']); self.assertEqual(msg['message']['content'][0]['type'],'image')
    def test_build_waits_for_dependency(self):
        c.write(c.STATE/'config.json',dict(c.read(c.STATE/'config.json'),enabled=True))
        dep=dict(id='dep',status='pending',cycle=0,dry_run=False,title='d',allowed_paths=['blender/scripts/m.py'],branch='claude/dep')
        build=dict(id='zbuild',status='pending',cycle=0,dry_run=False,kind='blender_build',depends_on='dep',allowed_paths=['blender/scripts/m.py'],branch='claude/b',title='b',description='b',runtime_seconds=0)
        c.write(c.STATE/'tasks/dep.json',dep); c.write(c.STATE/'tasks/zbuild.json',build)
        with patch.object(c,'check_auth'),patch.object(c,'process',side_effect=lambda *a:None) as docs,patch.object(c,'process_build') as pb:
            c.tick(False)
        docs.assert_called_once(); pb.assert_not_called()
        c.write(c.STATE/'tasks/dep.json',dict(dep,status='review_limit_reached'))
        with patch.object(c,'check_auth'),patch.object(c,'process_build') as pb: c.tick(False)
        pb.assert_called_once()
    def git(self,*args,cwd=None): return subprocess.check_output(['git',*args],cwd=cwd or self.root,text=True,stderr=subprocess.DEVNULL)
    def repo(self):
        remote=self.root/'remote.git'; self.git('init','--bare',str(remote))
        self.git('init','-b','main'); self.git('config','user.email','t@example.com'); self.git('config','user.name','T')
        for name in ('MASTER_PLAN.md','AGENTS.md','CLAUDE.md','COLLABORATION.md','DECISIONS.md'):(self.root/name).write_text('spec')
        (self.root/'references').mkdir(); shutil.copy(FIXTURE.parent.parent.parent/'references/character-lineup.png',self.root/'references/character-lineup.png')
        (self.root/'.gitignore').write_text('.coordinator/\novernight-output/\n')
        self.git('add','.'); self.git('commit','-m','init'); self.git('remote','add','origin',str(remote)); self.git('push','-u','origin','main')
        config=dict(c.read(c.STATE/'config.json'),enabled=True,gh_path='fake-gh',base_branch='main')
        c.write(c.STATE/'config.json',config); return config
    def build_task(self):
        t=dict(id='build',title='Miasma build',description='d',allowed_paths=['blender/scripts/miasma_blockout.py'],status='pending',cycle=0,runtime_seconds=0,dry_run=False,branch='claude/build',kind='blender_build')
        c.write(c.STATE/'tasks/build.json',t); return t
    def run_build(self,config,script_text,review):
        calls=[]
        def agent(cfg,task,role,prompt,work,images=()):
            calls.append((role,[Path(i).name for i in images]))
            if role=='claude': return {'summary':'s','files':[{'path':'blender/scripts/miasma_blockout.py','content':script_text}]}
            return review
        original=c.run
        def external(args,**kw):
            if args[0]=='fake-gh': return '[]' if args[1:3]==['pr','list'] else 'https://example.test/pr/9'
            return original(args,**kw)
        with patch.object(c,'check_auth'),patch.object(c,'call_agent',side_effect=agent),patch.object(c,'run',side_effect=external):
            c.tick(False)
        return calls,c.read(c.STATE/'tasks/build.json')
    @unittest.skipUnless(BLENDER.exists() and Path('/usr/bin/sandbox-exec').exists(),'Blender not installed')
    def test_real_blender_build_passes_and_commits_assets(self):
        config=self.repo(); self.build_task()
        calls,t=self.run_build(config,FIXTURE.read_text(),{'verdict':'pass','feedback':'good blockout'})
        self.assertEqual([r for r,_ in calls],['claude','codex'])
        self.assertIn('front.png',calls[1][1]); self.assertIn('character-lineup.jpg',calls[0][1])
        self.assertEqual(t['status'],'awaiting_human_approval',t.get('error')); self.assertTrue(t['last_validation']['passed'])
        files=self.git('ls-tree','-r','--name-only','claude/build').split()
        for name in c.ASSET_FILES: self.assertIn(f'{c.ASSET_DIR}/{name}',files)
        for name in c.ASSET_FILES: self.assertTrue((self.root/c.MIRROR_DIR/name).exists(),name)
        remote_files=subprocess.check_output(['git','ls-tree','-r','--name-only','claude/build'],cwd=self.root/'remote.git',text=True)
        self.assertIn('assets/characters/miasma/Miasma.fbx',remote_files)
    @unittest.skipUnless(BLENDER.exists() and Path('/usr/bin/sandbox-exec').exists(),'Blender not installed')
    def test_real_blender_failure_feeds_back_without_codex(self):
        config=self.repo(); self.build_task()
        bad='import bpy\ncol=bpy.data.collections.new("Miasma")\nbpy.context.scene.collection.children.link(col)\nbpy.ops.mesh.primitive_cube_add()\no=bpy.context.active_object\nfor x in o.users_collection: x.objects.unlink(o)\ncol.objects.link(o)\n'
        calls,t=self.run_build(config,bad,None)
        self.assertEqual([r for r,_ in calls],['claude'])
        self.assertEqual((t['status'],t['cycle']),('pending',1)); self.assertFalse(t['last_validation']['passed'])
        self.assertIn('part_head',t['feedback']); self.assertIn('FAILED',t['feedback'])
        files=self.git('ls-tree','-r','--name-only','claude/build').split()
        self.assertIn(f'{c.ASSET_DIR}/validation.json',files); self.assertNotIn(f'{c.ASSET_DIR}/Miasma.blend',files)
    def test_forbidden_script_is_not_executed(self):
        config=self.repo(); self.build_task()
        with patch.object(c,'run_blender',side_effect=AssertionError('must not run')):
            calls,t=self.run_build(config,'import subprocess\nsubprocess.run(["id"])\n',None)
        self.assertEqual(t['status'],'pending'); self.assertIn('forbidden construct',t['feedback'])
    def test_build_cycle_cap_is_five(self):
        self.assertEqual(c.task_cycle_cap(c.DEFAULT,{'kind':'blender_build'}),5)
        self.assertEqual(c.task_cycle_cap(dict(c.DEFAULT,max_review_cycles=9),{}),3)
    def test_old_config_gets_new_default_keys(self):
        # Regression: a config.json saved before build limits existed raised KeyError.
        c.write(c.STATE/'config.json',{'enabled':True,'call_timeout_seconds':600})
        cfg=c.init()
        self.assertIsNotNone(cfg)
        self.assertEqual(cfg['call_timeout_seconds'],600)
        self.assertEqual(cfg['build_task_runtime_seconds'],14400)
    def test_build_tasks_get_longer_call_timeout(self):
        # Regression: the first live build cycle timed out at the 600 s docs call limit
        # while Claude rewrote a ~30 KB Blender script.
        cfg=dict(c.DEFAULT,call_timeout_seconds=600,task_runtime_seconds=3600)
        self.assertEqual(c.task_runtime_limit(cfg,{'kind':'blender_build'}),14400)
        self.assertEqual(c.task_runtime_limit(cfg,{'kind':'docs'}),3600)
        seen={}
        def fake_run(args,**kw):
            seen['timeout']=kw.get('timeout'); raise RuntimeError('stop')
        for kind,expected in (('blender_build',1800),('docs',600)):
            t={'id':'x','cycle':1,'runtime_seconds':0,'kind':kind}
            with patch.object(c,'reserve'),patch.object(c,'run',side_effect=fake_run):
                with self.assertRaises(Exception): c.call_agent(cfg,t,'claude','p',self.root)
            self.assertEqual(seen['timeout'],expected,kind)

if __name__=='__main__': unittest.main()
