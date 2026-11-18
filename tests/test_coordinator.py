import importlib.util
import json
from pathlib import Path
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
        for path in ('../docs/a.md','/tmp/a.md','src/game.lua','docs/../AGENTS.md','docs/AGENTS.md','docs/.hidden/a.md'):
            with self.assertRaises(ValueError): c.safe_path(path)
    def test_allowlist_and_atomic_validation(self):
        t=self.task(); work=self.root/'work'; work.mkdir()
        with self.assertRaises(ValueError): c.apply_files(work,t,{'summary':'x','files':[{'path':'docs/test.md','content':'ok'},{'path':'docs/other.md','content':'no'}]})
        self.assertFalse((work/'docs/test.md').exists())
    def test_symlink(self):
        t=self.task(); work=self.root/'work'; work.mkdir(); (work/'docs').symlink_to(self.root,target_is_directory=True)
        with self.assertRaises(ValueError):c.apply_files(work,t,{'summary':'x','files':[{'path':'docs/test.md','content':'no'}]})
    def test_budget_and_calls_persist(self):
        config=dict(c.DEFAULT,accept_codex_estimated_budget=True,daily_call_limit=1)
        c.reserve(config,'claude')
        with self.assertRaises(RuntimeError):c.reserve(config,'codex')
        self.assertEqual(c.read(c.STATE/'usage.json')['calls'],1)
    def test_budget_consent_required(self):
        with self.assertRaises(RuntimeError):c.reserve(c.DEFAULT,'codex')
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

if __name__=='__main__': unittest.main()
