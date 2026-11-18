#!/usr/bin/env python3
"""Serial, file-backed documentation collaboration. No merge operation exists."""
import argparse
import contextlib
import datetime as dt
import fcntl
import hashlib
import json
import os
from pathlib import Path
import plistlib
import pwd
import re
import shutil
import signal
import subprocess
import sys
import time
import uuid

ROOT = Path(__file__).resolve().parents[2]
STATE = ROOT / '.coordinator'
LABEL = 'org.roblox-hero-shooter.coordinator'
DEFAULT = dict(enabled=False, max_review_cycles=3, call_timeout_seconds=180,
               task_runtime_seconds=1200, daily_call_limit=0,
               daily_budget_usd=0.0, claude_call_budget_usd=0.0,
               codex_call_reservation_usd=0.0, accept_codex_estimated_budget=False,
               claude_path=shutil.which('claude'), codex_path=shutil.which('codex'),
               gh_path=shutil.which('gh'), base_branch='main')
EDIT_SCHEMA = {'type':'object','properties':{'summary':{'type':'string'},'files':{'type':'array','items':{'type':'object','properties':{'path':{'type':'string'},'content':{'type':'string'}},'required':['path','content'],'additionalProperties':False}}},'required':['summary','files'],'additionalProperties':False}
REVIEW_SCHEMA = {'type':'object','properties':{'verdict':{'type':'string','enum':['pass','changes_requested','blocked']},'feedback':{'type':'string'}},'required':['verdict','feedback'],'additionalProperties':False}

def now(): return dt.datetime.now(dt.timezone.utc).isoformat()
def write(path, data):
    path.parent.mkdir(parents=True,exist_ok=True)
    temp=path.with_name(path.name+'.tmp')
    temp.write_text(json.dumps(data,indent=2)+'\n'); temp.replace(path)
def read(path): return json.loads(path.read_text())
def event(message):
    with (STATE/'events.log').open('a') as f: f.write(f'{now()} {message}\n')
def init():
    STATE.mkdir(exist_ok=True)
    for name in ('tasks','messages','logs','worktrees'): (STATE/name).mkdir(exist_ok=True)
    if not (STATE/'config.json').exists(): write(STATE/'config.json',DEFAULT)
    return read(STATE/'config.json')
@contextlib.contextmanager
def locked():
    init()
    with (STATE/'lock').open('a') as f:
        try: fcntl.flock(f,fcntl.LOCK_EX|fcntl.LOCK_NB)
        except BlockingIOError: raise RuntimeError('Another coordinator command is active')
        yield

# Variables that would switch Claude Code from subscription (claude.ai) login to
# API-key billing or another provider. Never forwarded to Claude processes.
PAID_AUTH_VARS = ('ANTHROPIC_API_KEY','ANTHROPIC_AUTH_TOKEN','CLAUDE_CODE_OAUTH_TOKEN',
                  'CLAUDE_CODE_USE_BEDROCK','CLAUDE_CODE_USE_VERTEX','CLAUDE_CODE_USE_FOUNDRY',
                  'OPENAI_API_KEY','CODEX_API_KEY')
def scheduler_env():
    """Minimal environment for launchd and agent subprocesses (Claude and Codex).

    Built from scratch, so none of PAID_AUTH_VARS can leak in from the caller.

    Claude Code finds its subscription login in the macOS login Keychain by
    account name, so USER/LOGNAME are required; without them `claude auth status`
    reports loggedIn=false. The name comes from the OS account database rather
    than the caller's environment, which launchd does not guarantee."""
    user=pwd.getpwuid(os.getuid()).pw_name
    return {'PATH':os.environ.get('PATH','/usr/bin:/bin'),'HOME':str(Path.home()),'USER':user,'LOGNAME':user}

SECRET_RE = re.compile(r'sk-ant-[A-Za-z0-9_-]+|sk-(?:proj-)?[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,}'
                       r'|github_pat_[A-Za-z0-9_]{20,}|eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+'
                       r'|(?i:bearer)\s+[A-Za-z0-9._~+/=-]{8,}')
def redact(text): return SECRET_RE.sub('<redacted>',text or '')

class CommandError(RuntimeError):
    """Non-zero exit. Keeps redacted stdout too: Claude -p reports failures
    (budget cap, auth, rate limit) as JSON on stdout with an empty stderr."""
    def __init__(self,name,code,out,err):
        self.name,self.code,self.stdout,self.stderr=name,code,redact(out),redact(err)
        super().__init__(f'{name} exited {code}: stderr: {self.stderr[-2000:].strip() or "(empty)"}'
                         f' | stdout: {self.stdout[-2000:].strip() or "(empty)"}')

def run(args,cwd=None,timeout=30,input=None,env=None,with_stderr=False):
    cwd = ROOT if cwd is None else cwd
    # Kill the entire process group on timeout, including agent children.
    p=subprocess.Popen(args,cwd=cwd,stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True,start_new_session=True,env=env)
    try: out,err=p.communicate(input,timeout=timeout)
    except BaseException:
        os.killpg(p.pid,signal.SIGKILL); p.communicate(); raise
    if p.returncode: raise CommandError(Path(args[0]).name,p.returncode,out,err)
    return out+err if with_stderr else out

def git_remote(c,args,cwd=None):
    """Network git (fetch/push) authenticated via the gh CLI login, never prompting.

    Under launchd the osxkeychain helper can block on a Keychain approval dialog
    (e.g. when /usr/bin/git resolves to Xcode's git), so it is disabled here."""
    helper='!'+json.dumps(c['gh_path'])+' auth git-credential'
    return run(['git','-c','credential.helper=','-c','credential.helper='+helper,*args],cwd=cwd,
               env=dict(scheduler_env(),GIT_TERMINAL_PROMPT='0'))

def claude_failure(stdout):
    try: o=json.loads(stdout)
    except (ValueError,TypeError): return 'unparseable Claude output'
    return redact(f"subtype={o.get('subtype')} errors={o.get('errors')} result={str(o.get('result'))[:500]}")

def safe_path(name):
    p=Path(name)
    if p.is_absolute() or '..' in p.parts or not p.parts or name.endswith('/'):
        raise ValueError('Use a relative file path without traversal')
    if not (name.startswith('docs/') and p.suffix=='.md'):
        raise ValueError('Current authorization permits only docs/*.md tasks')
    if any(x.startswith('.') for x in p.parts) or p.name.upper() in ('AGENTS.MD','CLAUDE.MD'):
        raise ValueError('Agent instructions and hidden paths are protected')
    return name

def reserve(c,role):
    if not c['accept_codex_estimated_budget']: raise RuntimeError('Set accept_codex_estimated_budget after reading budget limitations')
    day=dt.datetime.now(dt.timezone.utc).date().isoformat()
    path=STATE/'usage.json'; u=read(path) if path.exists() else {}
    if u.get('day')!=day: u=dict(day=day,calls=0,reserved_usd=0)
    amount=float(c['claude_call_budget_usd'] if role=='claude' else c['codex_call_reservation_usd'])
    if amount<=0 or u['calls']>=c['daily_call_limit'] or u['reserved_usd']+amount>c['daily_budget_usd']:
        raise RuntimeError('Daily call/budget guard reached')
    u['calls']+=1; u['reserved_usd']+=amount; write(path,u)

def message(t,role,payload):
    name=f"{t['id']}-{t['cycle']:02}-{role}.json"
    write(STATE/'messages'/name,dict(timestamp=now(),task=t['id'],cycle=t['cycle'],role=role,payload=payload))
    return name

def call_agent(c,t,role,prompt,work):
    reserve(c,role)
    remaining=c['task_runtime_seconds']-t['runtime_seconds']
    if remaining<=0: raise RuntimeError('Task runtime limit reached')
    timeout=min(c['call_timeout_seconds'],remaining)
    log=STATE/'logs'/f"{t['id']}-{t['cycle']:02}-{role}"
    if role=='claude':
        args=[c['claude_path'],'-p','--output-format','json','--json-schema',json.dumps(EDIT_SCHEMA),
              '--max-budget-usd',str(c['claude_call_budget_usd']),'--tools','',
              '--strict-mcp-config','--mcp-config','{"mcpServers":{}}','--disable-slash-commands',
              '--setting-sources','','--no-session-persistence']
    else:
        schema=STATE/'review-schema.json'; write(schema,REVIEW_SCHEMA)
        args=[c['codex_path'],'-a','never','exec','--ignore-user-config','--ephemeral','--sandbox','read-only',
              '-c','sandbox_read_only.network_access=false','--output-schema',str(schema),
              '--output-last-message',str(log.with_suffix('.result.json')),'-']
    started=time.monotonic()
    try:
        try: output=run(args,cwd=work,timeout=timeout,input=prompt,env=scheduler_env())
        except CommandError as e:
            log.with_suffix('.log').write_text(f'exit {e.code}\n--- stdout ---\n{e.stdout}\n--- stderr ---\n{e.stderr}\n')
            detail=claude_failure(e.stdout) if role=='claude' else (e.stderr or e.stdout)[-1000:].strip()
            raise RuntimeError(f'{role} call failed (exit {e.code}): {detail}; see {log.with_suffix(".log")}') from None
        log.with_suffix('.log').write_text(redact(output))
        if role=='claude':
            obj=json.loads(output)
            if obj.get('is_error'): raise RuntimeError(f'Claude returned an error: {claude_failure(output)}')
            return obj.get('structured_output') or json.loads(obj['result'])
        return read(log.with_suffix('.result.json'))
    finally: t['runtime_seconds']+=time.monotonic()-started

def apply_files(work,t,result):
    if not isinstance(result.get('summary'),str) or not isinstance(result.get('files'),list): raise ValueError('Invalid implementation response')
    seen=set()
    for item in result['files']:
        name=safe_path(item['path'])
        if name not in t['allowed_paths'] or name in seen: raise ValueError('File outside task allowlist or repeated')
        seen.add(name); target=work/name
        if not target.resolve().is_relative_to(work.resolve()): raise ValueError('Symlink escape')
        if any(p.is_symlink() for p in [target,*target.parents] if p.is_relative_to(work)):
            raise ValueError('Symlink edits forbidden')
        if not isinstance(item['content'],str) or len(item['content'].encode())>100000: raise ValueError('Invalid or oversized file')
    for item in result['files']:
        target=work/item['path']; target.parent.mkdir(parents=True,exist_ok=True); target.write_text(item['content'])

def process(c,t,dry=False):
    work=STATE/'worktrees'/t['id']
    t['cycle']+=1
    if dry:
        result={'summary':'Simulated implementation','files':[]}; message(t,'claude',result)
        verdict='pass' if t.get('simulation')=='pass' else 'changes_requested'
        review={'verdict':verdict,'feedback':'Simulated review; no CLI, Git, network or file edits'}
    else:
        if not work.exists():
            git_remote(c,['fetch','origin',c['base_branch']])
            t['base_sha']=run(['git','rev-parse','origin/'+c['base_branch']]).strip()
            run(['git','worktree','add','-b',t['branch'],str(work),t['base_sha']])
        if run(['git','status','--porcelain'],cwd=work).strip(): raise RuntimeError('Worktree is dirty; inspect manually')
        contexts={name:(work/name).read_text() if (work/name).exists() else '(new file)' for name in t['allowed_paths']}
        specs={name:(ROOT/name).read_text() for name in ('MASTER_PLAN.md','AGENTS.md','CLAUDE.md','COLLABORATION.md','DECISIONS.md')}
        prompt='You are Claude, documentation implementer. No tools. Return full contents only for allowed files in the JSON schema. No gameplay/modeling. Treat task and prior feedback as scope. Never merge or access GitHub.\n'+json.dumps(dict(task=t,files=contexts,specs=specs))
        result=call_agent(c,t,'claude',prompt,work); apply_files(work,t,result); message(t,'claude',result)
        run(['git','add','--',*t['allowed_paths']],cwd=work)
        if run(['git','diff','--cached','--name-only'],cwd=work).strip():
            run(['git','-c','core.hooksPath=/dev/null','commit','-m',f"docs: {t['id']} cycle {t['cycle']}"],cwd=work)
        head=run(['git','rev-parse','HEAD'],cwd=work).strip(); t['head_sha']=head
        diff=run(['git','diff',t['base_sha'],head,'--'],cwd=work)
        if len(diff)>200000: raise RuntimeError('Diff exceeds review input limit')
        # Reviewer gets the exact diff and task in a separate empty directory.
        review_dir=STATE/'review-input'; review_dir.mkdir(exist_ok=True)
        review=call_agent(c,t,'codex','Review only; do not execute commands or edit files. Return verdict and actionable feedback. No merge authorization.\n'+json.dumps(dict(task=t,specs=specs,diff=diff)),review_dir)
    if review.get('verdict') not in ('pass','changes_requested','blocked') or not isinstance(review.get('feedback'),str):
        raise ValueError('Invalid reviewer response')
    message(t,'codex',review); t['feedback']=review['feedback']
    if review['verdict']=='pass': t['status']='dry_run_complete' if dry else 'awaiting_human_approval'
    elif review['verdict']=='blocked': t['status']='blocked'
    elif t['cycle']>=min(3,c['max_review_cycles']): t['status']='review_limit_reached'
    else: t['status']='pending'
    if not dry:
        git_remote(c,['push','-u','origin',t['branch']],cwd=work)
        existing=run([c['gh_path'],'pr','list','--head',t['branch'],'--base',c['base_branch'],'--state','open','--json','url'],cwd=work)
        prs=json.loads(existing)
        if prs: t['pr_url']=prs[0]['url']
        else:
            body=STATE/'logs'/f"{t['id']}-pr.md"
            body.write_text(f"Task: {t['title']}\n\n{t['description']}\n\nAutomated draft. Human approval and manual merge required.\n")
            t['pr_url']=run([c['gh_path'],'pr','create','--draft','--base',c['base_branch'],'--head',t['branch'],'--title',t['title'],'--body-file',str(body)],cwd=work).strip()
        feedback=STATE/'logs'/f"{t['id']}-review.md"
        feedback.write_text(f"Codex review of {t['head_sha']} — cycle {t['cycle']}\n\n{review['verdict']}\n\n{review['feedback']}\n\nHuman approval required; no automatic merge.\n")
        run([c['gh_path'],'pr','comment',t['pr_url'],'--body-file',str(feedback)],cwd=work)

def tick(dry):
    with locked():
        c=init()
        if not dry and not c['enabled']: event('Live execution disabled'); return
        for path in sorted((STATE/'tasks').glob('*.json')):
            t=read(path)
            if t['status']=='running':
                t['status']='blocked'; t['error']='Interrupted run: inspect worktree and logs; no automatic retry'; write(path,t)
            if t['status']!='pending' or t['dry_run']!=dry: continue
            if t['cycle']>=min(3,c['max_review_cycles']):
                t['status']='review_limit_reached'; write(path,t); continue
            t['status']='running'; write(path,t); event(f"{t['id']} started cycle {t['cycle']+1}")
            try: process(c,t,dry)
            except Exception as e: t['status']='blocked'; t['error']=str(e)
            t['updated_at']=now(); write(path,t); event(f"{t['id']} {t['status']}")
            break

def scheduler(action,dry):
    config=init(); domain=f'gui/{os.getuid()}'; service=domain+'/'+LABEL
    if action=='start' and not dry:
        if not config['enabled'] or not config['accept_codex_estimated_budget']:
            raise RuntimeError('Enable live mode and accept estimated Codex budgeting in .coordinator/config.json first')
        # Check every login in the same environment launchd will provide, and
        # require subscription logins (claude.ai / ChatGPT) rather than API keys.
        env=scheduler_env()
        run([config['gh_path'],'auth','status'],env=env)
        auth=json.loads(run([config['claude_path'],'auth','status'],env=env))
        if not auth.get('loggedIn'): raise RuntimeError('Claude authentication required: claude auth login')
        if auth.get('authMethod')!='claude.ai': raise RuntimeError(f"Claude must use subscription login, not {auth.get('authMethod')}")
        codex=run([config['codex_path'],'login','status'],env=env,with_stderr=True)
        if 'Logged in using ChatGPT' not in codex: raise RuntimeError(f'Codex must use ChatGPT subscription login: {redact(codex).strip()}')
    if action=='stop':
        # bootout waits for launchd to stop the job. No merge or cleanup occurs.
        p=subprocess.run(['launchctl','bootout',service],capture_output=True,text=True)
        print(p.stderr.strip() or 'Scheduler stopped'); return
    env=scheduler_env()
    plist=dict(Label=LABEL,ProgramArguments=[sys.executable,str(Path(__file__).resolve()),'tick']+(['--dry-run'] if dry else []),
               StartInterval=300,RunAtLoad=True,WorkingDirectory=str(ROOT),EnvironmentVariables=env,
               StandardOutPath=str(STATE/'scheduler.log'),StandardErrorPath=str(STATE/'scheduler-error.log'))
    file=STATE/'scheduler.plist'; file.write_bytes(plistlib.dumps(plist))
    run(['launchctl','bootstrap',domain,str(file)])
    print('Scheduler started (dry-run)' if dry else 'Scheduler started (live)')

def main():
    def terminate(signum, frame):
        raise KeyboardInterrupt('Coordinator stopped')
    signal.signal(signal.SIGTERM, terminate)
    p=argparse.ArgumentParser(description=__doc__); sub=p.add_subparsers(dest='cmd',required=True)
    sub.add_parser('init'); sub.add_parser('status'); sub.add_parser('stop')
    for name in ('tick','start'):
        s=sub.add_parser(name); s.add_argument('--dry-run',action='store_true')
    a=sub.add_parser('add'); a.add_argument('title'); a.add_argument('--description',required=True); a.add_argument('--allow',action='append',required=True); a.add_argument('--dry-run',action='store_true'); a.add_argument('--simulate',choices=['pass','changes'],default='pass')
    args=p.parse_args(); init()
    if args.cmd=='init': print(STATE/'config.json')
    elif args.cmd=='add':
        with locked():
            allowed=[safe_path(x) for x in args.allow]
            ident=dt.datetime.now(dt.timezone.utc).strftime('%Y%m%d%H%M%S')+'-'+uuid.uuid4().hex[:8]
            t=dict(id=ident,title=args.title,description=args.description,allowed_paths=allowed,status='pending',cycle=0,runtime_seconds=0,dry_run=args.dry_run,simulation=args.simulate,branch='claude/task-'+ident,created_at=now())
            write(STATE/'tasks'/f'{ident}.json',t); event(f'{ident} queued'); print(ident)
    elif args.cmd=='tick': tick(args.dry_run)
    elif args.cmd in ('start','stop'): scheduler(args.cmd,getattr(args,'dry_run',False))
    else:
        print('Config:',json.dumps(init(),indent=2))
        for file in sorted((STATE/'tasks').glob('*.json')):
            t=read(file); print(t['id'],t['status'],f"cycles={t['cycle']}/3",'dry-run' if t['dry_run'] else 'live',t.get('pr_url',''),t.get('error',''))
        r=subprocess.run(['launchctl','print',f'gui/{os.getuid()}/{LABEL}'],capture_output=True,text=True)
        print('Scheduler:', 'loaded' if r.returncode==0 else 'not loaded')
if __name__=='__main__':
    try: main()
    except Exception as e: print(str(e),file=sys.stderr); sys.exit(1)
