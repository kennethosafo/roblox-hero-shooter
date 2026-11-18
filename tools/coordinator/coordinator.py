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

# --- Subscription limits, billing and auth failures -------------------------
class UsageLimit(RuntimeError):
    """Subscription usage limit: pause everything, retry the same step later."""
    def __init__(self,message,until=None): super().__init__(message); self.until=until
class Halt(RuntimeError):
    """Authentication or billing problem: stop until the user runs `collab resume`."""

BILLING_RE=re.compile(r'credit balance|insufficient[_ ]quota|billing|payment required|purchase (more )?credits|out of credits',re.I)
LIMIT_RE=re.compile(r'usage limit|hit your (usage )?limit|limit reached|rate[_ ]?limit|too many requests|\b429\b|overloaded|try again (in|at)|resets? (at|in) ',re.I)
AUTH_RE=re.compile(r'not logged in|please (log|sign) ?in|authenticat|unauthori[sz]ed|\b401\b|invalid (api )?key|invalid x-api-key|oauth token|token (has )?expired|login required',re.I)
PAUSE_BASE_MINUTES,PAUSE_MAX_MINUTES,PAUSE_MARGIN_MINUTES=30,300,3

def error_text(role,out,err):
    """The part of a failed call's output that describes the error.

    Codex echoes the prompt (specs, diffs) to stderr, so only its ERROR lines,
    or its last lines, are classified; otherwise words in the project docs
    such as "billing" could be misread as a billing failure."""
    if role=='claude':
        try:
            o=json.loads(out); return f"{o.get('subtype')} {o.get('errors')} {o.get('result')} {err}"
        except (ValueError,TypeError): return f'{out[-1500:]} {err[-1500:]}'
    lines=[l for l in (err+'\n'+out).splitlines() if l.strip()]
    errors=[l for l in lines if re.search(r'\b(ERROR|error:|Error:)',l)]
    return '\n'.join((errors or lines)[-8:])

def reset_time(text,now_dt=None):
    """Best-effort reset time from a provider message; None if not stated."""
    now_dt=now_dt or dt.datetime.now().astimezone()
    m=re.search(r'\|(\d{10})\b',text)
    if m: return dt.datetime.fromtimestamp(int(m.group(1)),dt.timezone.utc)
    m=re.search(r'(?:try again|resets?|retry) in ((?:\s*\d+\s*(?:days?|d|hours?|hrs?|h|minutes?|mins?|m|seconds?|secs?|s)\b,?(?:\s*and)?)+)',text,re.I)
    if m:
        units={'d':86400,'h':3600,'m':60,'s':1}
        secs=sum(int(n)*units[u[0].lower()] for n,u in re.findall(r'(\d+)\s*([a-zA-Z]+)',m.group(1)))
        if secs: return now_dt+dt.timedelta(seconds=secs)
    m=re.search(r'(?:try again at|resets?(?: at)?)\s+(\d{1,2})(?::(\d{2}))?\s*([ap]\.?m\.?)?',text,re.I)
    if m:
        h,mi=int(m.group(1)),int(m.group(2) or 0); ap=(m.group(3) or '').lower()
        if ap.startswith('p') and h<12: h+=12
        if ap.startswith('a') and h==12: h=0
        if h<24 and mi<60:
            t=now_dt.replace(hour=h,minute=mi,second=0,microsecond=0)
            return t if t>now_dt else t+dt.timedelta(days=1)
    return None

def classify(role,text):
    """Raise Halt/UsageLimit for billing, auth and subscription-limit failures."""
    text=redact(text)
    if BILLING_RE.search(text): raise Halt(f'{role} billing/credit error (no paid fallback is allowed): {text[-500:]}')
    if LIMIT_RE.search(text): raise UsageLimit(f'{role} subscription usage limit: {text[-300:]}',reset_time(text))
    if AUTH_RE.search(text): raise Halt(f'{role} authentication error: {text[-500:]}')

def pause_state(): return read(STATE/'pause.json') if (STATE/'pause.json').exists() else None
def set_pause(e):
    """Pause all live work until the provider's reset time, or back off
    30 min, doubling to 5 h, when no reset time is given. Never retries sooner."""
    prev=pause_state() or {}; attempts=prev.get('attempts',0)+1
    if e.until: until=e.until+dt.timedelta(minutes=PAUSE_MARGIN_MINUTES)
    else: until=dt.datetime.now(dt.timezone.utc)+dt.timedelta(minutes=min(PAUSE_BASE_MINUTES*2**(attempts-1),PAUSE_MAX_MINUTES))
    until=max(until.astimezone(dt.timezone.utc),dt.datetime.now(dt.timezone.utc)+dt.timedelta(minutes=5))
    write(STATE/'pause.json',dict(until=until.isoformat(),reason=str(e)[:500],attempts=attempts,since=prev.get('since',now())))
    event(f'PAUSED until {until.isoformat()} (attempt {attempts}): {str(e)[:200]}')
def clear_pause():
    if (STATE/'pause.json').exists(): (STATE/'pause.json').unlink(); event('Pause cleared after successful call')
def halt(reason):
    write(STATE/'halt.json',dict(at=now(),reason=str(reason)[:1000])); event(f'HALTED: {str(reason)[:300]}')

def check_auth(config):
    """No-inference login checks in the scheduler env. Requires subscription
    logins for Claude (claude.ai) and Codex (ChatGPT); raises Halt otherwise."""
    env=scheduler_env()
    try:
        run([config['gh_path'],'auth','status'],env=env)
        auth=json.loads(run([config['claude_path'],'auth','status'],env=env))
        codex=run([config['codex_path'],'login','status'],env=env,with_stderr=True)
    except (CommandError,ValueError,OSError) as e: raise Halt(f'Authentication check failed: {redact(str(e))[:500]}')
    if not auth.get('loggedIn'): raise Halt('Claude authentication required: claude auth login')
    if auth.get('authMethod')!='claude.ai': raise Halt(f"Claude must use subscription login, not {auth.get('authMethod')}")
    if 'Logged in using ChatGPT' not in codex: raise Halt(f'Codex must use ChatGPT subscription login: {redact(codex).strip()}')

# Phase 1 (user-authorized 2026-11-18): Miasma design, Blender pipeline scripts,
# rig/animation prep, Luau character/ability architecture. Text files only: the
# agents return file contents and never run Blender, Studio or shell commands.
# The coordinator, agent instructions, root specs and CI are not writable.
PHASE1_TREES=(('docs/',('.md',)),('blender/',('.py','.md','.json')),
              ('src/',('.luau','.lua','.json','.md')),('tests/luau/',('.luau','.lua')))
PHASE1_FILES=('default.project.json',)
PHASE1_PROMPT=('You are Claude, Phase 1 implementer for an original Roblox hero shooter (authorized scope: '
    'original Miasma design, reusable Blender modeling/export pipeline scripts, rigging and animation preparation, '
    'Luau character and ability architecture). Follow MASTER_PLAN.md, DECISIONS.md and the approved art direction; '
    'do not invent canonical ability numbers or change art direction without flagging them as proposals. '
    'You have no tools. Reply with the finished work only, in exactly this plain-text format and nothing else:\n'
    '<<<SUMMARY>>>\none or two sentences\n<<<FILE path/from/allowlist>>>\ncomplete file content (no code fences)\n<<<END FILE>>>\n'
    'Repeat the FILE block for each changed file; use only paths in the task allowlist. Never send placeholder or test content. '
    'Blender scripts must be reproducible bpy Python; Luau must be server-authoritative and config-driven. '
    'Treat the task description and prior review feedback as scope. Never merge or access GitHub.\n')
REVIEW_PROMPT=('Review only; do not execute commands or edit files. Phase 1 is authorized (Miasma design, Blender pipeline, '
    'rig/animation prep, Luau architecture). Check correctness, originality versus protected Apex designs, spec '
    'consistency and safety. Return verdict and actionable feedback. No merge authorization.\n')

FILE_RE=re.compile(r'^<<<FILE[ \t]+(\S+?)>>>[ \t]*\n(.*?)\n?^<<<END FILE>>>[ \t]*$',re.S|re.M)
def parse_files(text):
    """Parse Claude's delimited reply into {'summary','files'}; reject empty or
    placeholder output so a bad reply blocks instead of being committed."""
    summary=re.search(r'<<<SUMMARY>>>\s*\n(.*?)(?=^<<<FILE|\Z)',text,re.S|re.M)
    files=[]
    for path,content in FILE_RE.findall(text):
        m=re.fullmatch(r'\s*```[^\n]*\n(.*?)\n```\s*',content,re.S)  # tolerate one wrapping fence
        files.append({'path':path,'content':(m.group(1) if m else content).rstrip('\n')+'\n'})
    if not files: raise ValueError(f'Claude reply had no <<<FILE>>> blocks: {redact(text[:300])!r}')
    for f in files:
        body=f['content'].strip()
        if len(body)<40 or body.lower() in ('test','test content','placeholder','todo'):
            raise ValueError(f"Placeholder content for {f['path']}: {body[:60]!r}")
    return {'summary':(summary.group(1).strip() if summary else ''),'files':files}

def safe_path(name):
    p=Path(name)
    if p.is_absolute() or '..' in p.parts or not p.parts or name.endswith('/'):
        raise ValueError('Use a relative file path without traversal')
    if any(x.startswith('.') for x in p.parts) or p.name.upper() in ('AGENTS.MD','CLAUDE.MD'):
        raise ValueError('Agent instructions and hidden paths are protected')
    if not (name in PHASE1_FILES or any(name.startswith(d) and p.suffix in exts for d,exts in PHASE1_TREES)):
        raise ValueError('Path outside Phase 1 authorization (docs/, blender/, src/, tests/luau/ text files)')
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
        # No --json-schema: with it, Claude sometimes "tests" the structured-output
        # tool with placeholder data and the CLI returns that call as the result.
        args=[c['claude_path'],'-p','--output-format','json',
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
            classify(role,error_text(role,e.stdout,e.stderr))
            detail=claude_failure(e.stdout) if role=='claude' else error_text(role,e.stdout,e.stderr)[-1000:].strip()
            raise RuntimeError(f'{role} call failed (exit {e.code}): {detail}; see {log.with_suffix(".log")}') from None
        log.with_suffix('.log').write_text(redact(output))
        if role=='claude':
            obj=json.loads(output)
            if obj.get('is_error'):
                classify(role,error_text(role,output,''))
                raise RuntimeError(f'Claude returned an error: {claude_failure(output)}')
            result=parse_files(obj.get('result') or '')
        else: result=read(log.with_suffix('.result.json'))
        clear_pause(); return result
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
    # stage=='review': Claude's commit for this cycle exists and only the Codex
    # review is outstanding (e.g. after a usage-limit pause), so resume there.
    resume_review=not dry and t.get('stage')=='review'
    if not resume_review: t['cycle']+=1
    if dry:
        result={'summary':'Simulated implementation','files':[]}; message(t,'claude',result)
        verdict='pass' if t.get('simulation')=='pass' else 'changes_requested'
        review={'verdict':verdict,'feedback':'Simulated review; no CLI, Git, network or file edits'}
    else:
        if not work.exists():
            git_remote(c,['fetch','origin',c['base_branch']])
            t['base_sha']=run(['git','rev-parse','origin/'+c['base_branch']]).strip()
            run(['git','worktree','add','-b',t['branch'],str(work),t['base_sha']])
        specs={name:(ROOT/name).read_text() for name in ('MASTER_PLAN.md','AGENTS.md','CLAUDE.md','COLLABORATION.md','DECISIONS.md')}
        if not resume_review:
            if run(['git','status','--porcelain'],cwd=work).strip(): raise RuntimeError('Worktree is dirty; inspect manually')
            contexts={name:(work/name).read_text() if (work/name).exists() else '(new file)' for name in t['allowed_paths']}
            prompt=PHASE1_PROMPT+json.dumps(dict(task=t,files=contexts,specs=specs))
            result=call_agent(c,t,'claude',prompt,work); apply_files(work,t,result); message(t,'claude',result)
            run(['git','add','--',*t['allowed_paths']],cwd=work)
            if run(['git','diff','--cached','--name-only'],cwd=work).strip():
                run(['git','-c','core.hooksPath=/dev/null','commit','-m',f"phase1: {t['title'][:60]} ({t['id']} cycle {t['cycle']})"],cwd=work)
            t['stage']='review'
        head=run(['git','rev-parse','HEAD'],cwd=work).strip(); t['head_sha']=head
        diff=run(['git','diff',t['base_sha'],head,'--'],cwd=work)
        if len(diff)>200000: raise RuntimeError('Diff exceeds review input limit')
        # Reviewer gets the exact diff and task in a separate empty directory.
        review_dir=STATE/'review-input'; review_dir.mkdir(exist_ok=True)
        review=call_agent(c,t,'codex',REVIEW_PROMPT+json.dumps(dict(task=t,specs=specs,diff=diff)),review_dir)
        t.pop('stage',None)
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
        if not dry and (STATE/'halt.json').exists(): return  # logged once when halted; `collab resume` clears
        if not dry and (p:=pause_state()) and dt.datetime.fromisoformat(p['until'])>dt.datetime.now(dt.timezone.utc): return
        for path in sorted((STATE/'tasks').glob('*.json')):
            t=read(path)
            if t['status']=='running':
                t['status']='blocked'; t['error']='Interrupted run: inspect worktree and logs; no automatic retry'; write(path,t)
            if t['status']!='pending' or t['dry_run']!=dry: continue
            if t['cycle']>=min(3,c['max_review_cycles']) and t.get('stage')!='review':
                t['status']='review_limit_reached'; write(path,t); continue
            if not dry:
                try: check_auth(c)
                except Halt as e: halt(e); return
            t['status']='running'; write(path,t)
            event(f"{t['id']} {'resumed review of' if t.get('stage')=='review' else 'started'} cycle {t['cycle']+(0 if t.get('stage')=='review' else 1)}")
            try: process(c,t,dry)
            except UsageLimit as e:
                # Not the task's fault: undo the cycle count unless Claude's work
                # was already committed, and retry the same step after the pause.
                if t.get('stage')!='review': t['cycle']-=1
                t['status']='pending'; t['error']=str(e)[:500]; set_pause(e)
            except Halt as e: t['status']='blocked'; t['error']=str(e)[:1000]; halt(e)
            except Exception as e: t['status']='blocked'; t['error']=redact(str(e))
            t['updated_at']=now(); write(path,t); event(f"{t['id']} {t['status']}")
            break

def scheduler(action,dry):
    config=init(); domain=f'gui/{os.getuid()}'; service=domain+'/'+LABEL
    if action=='start' and not dry:
        if not config['enabled'] or not config['accept_codex_estimated_budget']:
            raise RuntimeError('Enable live mode and accept estimated Codex budgeting in .coordinator/config.json first')
        # Check every login in the same environment launchd will provide, and
        # require subscription logins (claude.ai / ChatGPT) rather than API keys.
        check_auth(config)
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
    sub.add_parser('resume',help='Clear an auth/billing halt and any usage pause after fixing the cause')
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
    elif args.cmd=='resume':
        with locked():
            for name in ('halt.json','pause.json'):
                if (STATE/name).exists(): (STATE/name).unlink()
            event('Resumed by user'); print('Halt/pause cleared. Blocked tasks stay blocked; re-queue them with add if needed.')
    elif args.cmd=='tick': tick(args.dry_run)
    elif args.cmd in ('start','stop'): scheduler(args.cmd,getattr(args,'dry_run',False))
    else:
        print('Config:',json.dumps(init(),indent=2))
        for file in sorted((STATE/'tasks').glob('*.json')):
            t=read(file); print(t['id'],t['status'],f"cycles={t['cycle']}/3",'dry-run' if t['dry_run'] else 'live',t.get('pr_url',''),t.get('error',''))
        if (STATE/'halt.json').exists(): print('HALTED:',read(STATE/'halt.json')['reason'],'\n  Fix the cause, then run: ./collab resume')
        if (p:=pause_state()): print('PAUSED until',p['until'],'-',p['reason'][:200])
        r=subprocess.run(['launchctl','print',f'gui/{os.getuid()}/{LABEL}'],capture_output=True,text=True)
        print('Scheduler:', 'loaded' if r.returncode==0 else 'not loaded')
        if r.returncode==0:
            for line in r.stdout.splitlines():
                if re.search(r'^\s*(state|runs|last exit code|run interval) =',line): print(' ',line.strip())
if __name__=='__main__':
    try: main()
    except Exception as e: print(str(e),file=sys.stderr); sys.exit(1)
