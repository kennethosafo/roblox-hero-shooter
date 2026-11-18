#!/usr/bin/env python3
"""Serial, file-backed Claude/Codex collaboration with an optional sandboxed Blender build step. No merge operation exists."""
import argparse
import base64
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
               gh_path=shutil.which('gh'), base_branch='main',
               blender_path='/Applications/Blender.app/Contents/MacOS/Blender', blender_timeout_seconds=900,
               build_call_timeout_seconds=1800, build_task_runtime_seconds=14400)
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
    # Keys added in later versions fall back to defaults; saved values always win.
    return {**DEFAULT,**read(STATE/'config.json')}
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

def claude_result(stdout):
    """The final result object from `claude -p` json or stream-json output, or None."""
    try:
        o=json.loads(stdout)
        if isinstance(o,dict): return o
    except (ValueError,TypeError): pass
    for line in reversed((stdout or '').splitlines()):
        try: o=json.loads(line)
        except ValueError: continue
        if isinstance(o,dict) and o.get('type')=='result': return o
    return None

def claude_failure(stdout):
    o=claude_result(stdout)
    if o is None: return 'unparseable Claude output'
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
        o=claude_result(out)
        if o is not None: return f"{o.get('subtype')} {o.get('errors')} {o.get('result')} {err}"
        return f'{out[-1500:]} {err[-1500:]}'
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

def claude_message(prompt,images):
    """stream-json user message carrying images (base64) followed by the prompt."""
    content=[{'type':'image','source':{'type':'base64','media_type':'image/jpeg' if str(p).lower().endswith(('.jpg','.jpeg')) else 'image/png',
              'data':base64.b64encode(Path(p).read_bytes()).decode()}} for p in images]
    content.append({'type':'text','text':prompt})
    return json.dumps({'type':'user','message':{'role':'user','content':content}})+'\n'

def task_runtime_limit(c,t):
    return c['build_task_runtime_seconds'] if t.get('kind')=='blender_build' else c['task_runtime_seconds']

def call_agent(c,t,role,prompt,work,images=()):
    reserve(c,role)
    remaining=task_runtime_limit(c,t)-t['runtime_seconds']
    if remaining<=0: raise RuntimeError('Task runtime limit reached')
    # Build-script rewrites are long (a full Blender script), so build tasks get their own limits.
    call_limit=c['build_call_timeout_seconds'] if t.get('kind')=='blender_build' else c['call_timeout_seconds']
    timeout=min(call_limit,remaining)
    log=STATE/'logs'/f"{t['id']}-{t['cycle']:02}-{role}"
    images=[str(p) for p in images if Path(p).is_file()]
    if role=='claude':
        # No --json-schema: with it, Claude sometimes "tests" the structured-output
        # tool with placeholder data and the CLI returns that call as the result.
        fmt=['--input-format','stream-json','--output-format','stream-json','--verbose'] if images else ['--output-format','json']
        args=[c['claude_path'],'-p',*fmt,
              '--max-budget-usd',str(c['claude_call_budget_usd']),'--tools','',
              '--strict-mcp-config','--mcp-config','{"mcpServers":{}}','--disable-slash-commands',
              '--setting-sources','','--no-session-persistence']
        if images: prompt=claude_message(prompt,images)
    else:
        schema=STATE/'review-schema.json'; write(schema,REVIEW_SCHEMA)
        args=[c['codex_path'],'-a','never','exec','--ignore-user-config','--ephemeral','--sandbox','read-only',
              '-c','sandbox_read_only.network_access=false','--output-schema',str(schema),
              '--output-last-message',str(log.with_suffix('.result.json')),*[f'--image={p}' for p in images],'-']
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
            obj=claude_result(output)
            if obj is None: raise RuntimeError('Claude produced no result message; see call log')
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
        publish(c,t,work,f"Codex review of {t['head_sha']} — cycle {t['cycle']}\n\n{review['verdict']}\n\n{review['feedback']}\n\nHuman approval required; no automatic merge.\n")

def publish(c,t,work,comment):
    """Push the task branch, open (once) a draft PR and add a comment. Never merges."""
    base=t.get('pr_base') or c['base_branch']
    git_remote(c,['push','-u','origin',t['branch']],cwd=work)
    existing=run([c['gh_path'],'pr','list','--head',t['branch'],'--base',base,'--state','open','--json','url'],cwd=work)
    prs=json.loads(existing)
    if prs: t['pr_url']=prs[0]['url']
    else:
        body=STATE/'logs'/f"{t['id']}-pr.md"
        body.write_text(f"Task: {t['title']}\n\n{t['description']}\n\nAutomated draft. Human approval and manual merge required.\n")
        t['pr_url']=run([c['gh_path'],'pr','create','--draft','--base',base,'--head',t['branch'],'--title',t['title'],'--body-file',str(body)],cwd=work).strip()
    feedback=STATE/'logs'/f"{t['id']}-{t['cycle']:02}-comment.md"
    feedback.write_text(comment)
    run([c['gh_path'],'pr','comment',t['pr_url'],'--body-file',str(feedback)],cwd=work)

# --- Phase 1 Blender production milestone (user-authorized 2026-11-18) -------
# Claude edits only the task's modeling script. The coordinator runs a protected
# harness (tools/coordinator/blender/harness.py) that executes that script in
# headless Blender under a macOS sandbox (no network, no access to credential
# stores, writes only to the asset folder and temp), then saves Miasma.blend,
# exports Miasma.fbx and renders previews. A protected validator checks them.
# Failures feed back to Claude automatically, within BUILD_MAX_CYCLES.
BUILD_MAX_CYCLES=5
BLENDER_TOOLS=Path(__file__).resolve().parent/'blender'
REFERENCE_IMAGE='references/character-lineup.png'
ASSET_DIR='assets/characters/miasma'
ASSET_FILES=('Miasma.blend','Miasma.fbx','previews/front.png','previews/side.png','previews/three_quarter.png','validation.json')
PREVIEWS=('previews/front.png','previews/side.png','previews/three_quarter.png')
MIRROR_DIR='overnight-output/miasma'
SECRET_DIRS=('.codex','.claude','.ssh','.config/gh','.config/git','Library/Keychains','.aws','.gnupg','.docker','.kube','Library/Application Support/Claude')
SECRET_FILES=('.claude.json','.netrc','.git-credentials','.npmrc','.pypirc','.gitconfig')
FORBIDDEN_SCRIPT_RE=re.compile(
    r'^\s*(?:import|from)\s+(?:subprocess|socket|urllib|http|requests|ctypes|shutil|multiprocessing|asyncio|ssl|ftplib|smtplib|'
    r'webbrowser|importlib|pathlib|tempfile|glob|pickle|marshal)\b'
    r'|\bos\.(?:system|popen|exec\w*|spawn\w*|remove|unlink|rmdir|removedirs|rename|replace|fork|kill|chmod|chown|makedirs|mkdir|environ|walk|listdir|scandir)'
    r'|__import__|\beval\s*\(|\bexec\s*\(|\bcompile\s*\(|\bopen\s*\(|\bbpy\.ops\.wm\.(?:save|open|read|append|link)\w*'
    r'|\bbpy\.ops\.(?:export_\w+|import_\w+|render\.\w+|script\.\w+|preferences\.\w+)|\bbpy\.utils\.(?:register|unregister|script)\w*'
    r'|\bbpy\.app\.handlers|\bbpy\.data\.libraries\.load|\bbpy\.data\.texts',re.M)
BUILD_PROMPT=('\nTASK TYPE: Blender production. Your modeling script is executed headless in Blender 5.1.1 by a protected harness '
    'inside a sandbox, then saved, exported and rendered by the harness, and checked by a protected validator.\n'
    'Script contract (violations are rejected before running):\n'
    '- Plain bpy/bmesh/mathutils/math/random only. No file I/O, no os/subprocess/network, no saving, exporting, importing or rendering.\n'
    '- Starts from an empty scene; builds every object into a collection named exactly "Miasma" linked to the scene.\n'
    '- Units are metres. Total height 1.8-2.2 m, lowest point at z=0, centred on the origin, character faces -Y.\n'
    '- Separate mesh objects named "Miasma_<Part>[_L|_R]": Torso, Head, Mask/Respirator, Lens, Filter, Hair, Arm_Upper/Arm_Lower, '
    'Hand (gloves), Leg_Upper/Leg_Lower, Boot, Apron, Belt, Bandolier, at least 3 chest Canister objects and 2 back Tank objects, Hose. '
    'Origins at sensible joint pivots for later rigging.\n'
    '- Chunky stylized low-poly Roblox proportions: big head and hands, thick limbs and boots, simplified forms, bevelled boxes '
    'and low-segment cylinders; about 2,000-20,000 triangles in total.\n'
    '- Apply rotation and scale on every object (scale exactly 1). Every mesh has a material: set material.diffuse_color (used by the '
    'preview renderer) and the Principled BSDF Base Color to the same colour; glowing parts may also set Emission.\n'
    '- Deterministic and idempotent: if a "Miasma" collection exists, remove only its objects first.\n'
    'Validator checks: required parts, valid meshes, scale applied, materials, triangle budget, height/ground/centring, chunky width, '
    'FBX re-import scale and mesh count, and that front/side/three-quarter previews show the model.\n'
    'Images attached: (1) the approved character lineup (Miasma is third from the left), then, if present, the previous build\'s '
    'front, side and three-quarter previews. Match the approved chunky Roblox style and Miasma\'s reference look (mustard-yellow '
    'protective suit with black and grey panels, black full-face respirator with large round green lenses and side filters, dark '
    'hair, bandolier of glowing lime-green canisters across the chest, hazard apron, dark gloves and boots) while keeping it an '
    'original design per the brief: distinct back-tank arrangement and hoses, asymmetric details, no copying of any existing '
    'commercial character. Fix every validation failure and review point listed in the task feedback.\n')
BUILD_REVIEW_PROMPT=('Review only; do not execute commands or edit files. Phase 1 Blender production milestone. Images: (1) the approved '
    'lineup reference (Miasma third from left), then the front, side and three-quarter renders of the generated model. Judge: does '
    'the model read as a complete chunky low-poly Roblox-style Miasma with separate body parts, mask, canisters and tanks; match the '
    'reference style and proportions; stay original rather than copying protected game characters; and is the script clean, '
    'deterministic and rig-ready. The validator already passed; consider its stats. Use "pass" if it is a sound blockout for human '
    'review, "changes_requested" with concrete modelling fixes otherwise. No merge authorization.\n')

def sandbox_profile(out_dir):
    """macOS sandbox for agent-written Blender code: no network, no reads of
    credential stores, writes only to out_dir and temp folders."""
    home=Path.home(); q=lambda p: json.dumps(str(p))
    deny_read=' '.join([f'(subpath {q(home/d)})' for d in SECRET_DIRS]+[f'(literal {q(home/f)})' for f in SECRET_FILES])
    return ('(version 1)\n(allow default)\n(deny network*)\n(allow network* (local unix-socket))\n(deny file-write*)\n'
            f'(allow file-write* (subpath {q(Path(out_dir).resolve())}) (subpath "/private/tmp") (subpath "/private/var/folders") '
            '(literal "/dev/null") (literal "/dev/stdout") (literal "/dev/stderr") (regex #"^/dev/tty"))\n'
            f'(deny file-read* {deny_read})\n')

def run_blender(c,tool,tool_args,out_dir,log):
    """Run a protected Blender tool sandboxed. Returns (ok, output tail)."""
    out_dir.mkdir(parents=True,exist_ok=True)
    profile=STATE/'logs'/'blender-sandbox.sb'; profile.write_text(sandbox_profile(out_dir))
    args=['/usr/bin/sandbox-exec','-f',str(profile),c.get('blender_path') or DEFAULT['blender_path'],'-b','--factory-startup',
          '--python-exit-code','1','--python',str(BLENDER_TOOLS/tool),'--',*tool_args]
    try: output,ok=run(args,cwd=out_dir,timeout=c.get('blender_timeout_seconds',900),env=scheduler_env(),with_stderr=True),True
    except CommandError as e: output,ok=e.stdout+'\n'+e.stderr,False
    except subprocess.TimeoutExpired: output,ok=f'Blender timed out after {c.get("blender_timeout_seconds",900)} s',False
    output=redact(output); log.write_text(output)
    return ok,output[-3000:]

def check_script(text):
    m=FORBIDDEN_SCRIPT_RE.search(text)
    if m: raise ValueError(f'Modeling script uses a forbidden construct: {m.group(0).strip()!r} (see script contract)')

def reference_image():
    """Downscaled JPEG copy of the approved reference for agent image input."""
    src=ROOT/REFERENCE_IMAGE; dst=STATE/'refcache'/'character-lineup.jpg'
    if src.is_file() and (not dst.exists() or dst.stat().st_mtime<src.stat().st_mtime):
        dst.parent.mkdir(exist_ok=True)
        run(['/usr/bin/sips','-s','format','jpeg','-Z','1600',str(src),'--out',str(dst)])
    return dst if dst.exists() else None

def build_base(c,t):
    """Base ref: the dependency task's pushed branch when it finished, else base_branch."""
    dep=STATE/'tasks'/f"{t.get('depends_on')}.json"
    if t.get('depends_on') and dep.exists():
        d=read(dep)
        if d['status'] in ('awaiting_human_approval','review_limit_reached') and d.get('pr_url'):
            git_remote(c,['fetch','origin',d['branch']]); t['pr_base']=d['branch']
            return 'origin/'+d['branch']
    git_remote(c,['fetch','origin',c['base_branch']])
    return 'origin/'+c['base_branch']

def process_build(c,t):
    work=STATE/'worktrees'/t['id']
    resume_review=t.get('stage')=='review'
    if not resume_review: t['cycle']+=1
    if not work.exists():
        base=build_base(c,t)
        t['base_sha']=run(['git','rev-parse',base]).strip()
        run(['git','worktree','add','-b',t['branch'],str(work),t['base_sha']])
    out=work/ASSET_DIR; script=t['allowed_paths'][0]
    specs={name:(ROOT/name).read_text() for name in ('MASTER_PLAN.md','AGENTS.md','CLAUDE.md','COLLABORATION.md','DECISIONS.md')}
    ref=reference_image(); log_base=STATE/'logs'/f"{t['id']}-{t['cycle']:02}"
    if not resume_review:
        if run(['git','status','--porcelain'],cwd=work).strip(): raise RuntimeError('Worktree is dirty; inspect manually')
        contexts={name:(work/name).read_text() if (work/name).exists() else '(new file)' for name in t['allowed_paths']}
        prompt=PHASE1_PROMPT+BUILD_PROMPT+json.dumps(dict(task=t,files=contexts,specs=specs))
        result=call_agent(c,t,'claude',prompt,work,images=[ref,*[out/p for p in PREVIEWS]] if ref else [])
        apply_files(work,t,result); message(t,'claude',result)
        for name in ASSET_FILES: (out/name).unlink(missing_ok=True)
        try:
            check_script((work/script).read_text())
            ok,tail=run_blender(c,'harness.py',['--script',str(work/script),'--out-dir',str(out)],out,log_base.with_suffix('.blender-build.log'))
            if ok:
                run_blender(c,'validate.py',['--dir',str(out),'--report',str(out/'validation.json')],out,log_base.with_suffix('.blender-validate.log'))
                report=read(out/'validation.json') if (out/'validation.json').exists() else {'passed':False,'failures':['validator produced no report']}
            else: report={'passed':False,'failures':['Blender build failed:\n'+tail[-2500:]]}
        except ValueError as e: report={'passed':False,'failures':[str(e)]}
        if not (out/'validation.json').exists(): write(out/'validation.json',report)
        t['last_validation']={'passed':report['passed'],'failures':report.get('failures',[])[:20],'stats':{k:v for k,v in report.get('stats',{}).items() if k!='parts'}}
        produced=[f'{ASSET_DIR}/{n}' for n in ASSET_FILES if (out/n).exists()] if report['passed'] else [f'{ASSET_DIR}/validation.json']
        run(['git','add','--',*t['allowed_paths'],*produced],cwd=work)
        if run(['git','diff','--cached','--name-only'],cwd=work).strip():
            run(['git','-c','core.hooksPath=/dev/null','commit','-m',f"phase1: Miasma build cycle {t['cycle']} — validation {'passed' if report['passed'] else 'failed'} ({t['id']})"],cwd=work)
        if not report['passed']:
            # No Codex call for a failed build: the validator's findings are the feedback.
            t['feedback']='Automated Blender build/validation FAILED. Fix all of these:\n- '+'\n- '.join(report.get('failures',[]))
            message(t,'validator',report)
            t['status']='pending' if t['cycle']<BUILD_MAX_CYCLES else 'build_failed'
            t['head_sha']=run(['git','rev-parse','HEAD'],cwd=work).strip()
            publish(c,t,work,f"Build cycle {t['cycle']} at {t['head_sha']}: validation FAILED\n\n{t['feedback'][:6000]}\n")
            return
        mirror=ROOT/MIRROR_DIR
        for name in ASSET_FILES:
            (mirror/name).parent.mkdir(parents=True,exist_ok=True); shutil.copy2(out/name,mirror/name)
        event(f"{t['id']} validation passed; assets in {out} and {mirror}")
        t['stage']='review'
    head=run(['git','rev-parse','HEAD'],cwd=work).strip(); t['head_sha']=head
    diff=run(['git','diff',t['base_sha'],head,'--',*t['allowed_paths']],cwd=work)
    review_dir=STATE/'review-input'; review_dir.mkdir(exist_ok=True)
    review=call_agent(c,t,'codex',BUILD_REVIEW_PROMPT+json.dumps(dict(task=t,validation=read(out/'validation.json'),script_diff=diff[-150000:])),
                      review_dir,images=[ref,*[out/p for p in PREVIEWS]] if ref else [out/p for p in PREVIEWS])
    t.pop('stage',None)
    if review.get('verdict') not in ('pass','changes_requested','blocked') or not isinstance(review.get('feedback'),str):
        raise ValueError('Invalid reviewer response')
    message(t,'codex',review); t['feedback']=review['feedback']
    if review['verdict']=='pass': t['status']='awaiting_human_approval'
    elif review['verdict']=='blocked': t['status']='blocked'
    elif t['cycle']>=BUILD_MAX_CYCLES: t['status']='review_limit_reached'
    else: t['status']='pending'
    publish(c,t,work,f"Build cycle {t['cycle']} at {head}: validation PASSED; Codex review: {review['verdict']}\n\n{review['feedback']}\n\n"
            f"Assets: `{ASSET_DIR}/` (Miasma.blend, Miasma.fbx, previews/). Human approval required; no automatic merge.\n")

def task_cycle_cap(c,t): return BUILD_MAX_CYCLES if t.get('kind')=='blender_build' else min(3,c['max_review_cycles'])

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
            if t.get('depends_on') and (dep:=STATE/'tasks'/f"{t['depends_on']}.json").exists() and read(dep)['status'] in ('pending','running'):
                continue  # wait for the dependency (e.g. the blockout script task) to finish
            if t['cycle']>=task_cycle_cap(c,t) and t.get('stage')!='review':
                t['status']='review_limit_reached'; write(path,t); continue
            if t.get('kind')=='blender_build' and dry: continue
            if not dry:
                try: check_auth(c)
                except Halt as e: halt(e); return
            t['status']='running'; write(path,t)
            event(f"{t['id']} {'resumed review of' if t.get('stage')=='review' else 'started'} cycle {t['cycle']+(0 if t.get('stage')=='review' else 1)}")
            try: (process_build(c,t) if t.get('kind')=='blender_build' else process(c,t,dry))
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
    a.add_argument('--kind',choices=['docs','blender_build'],default='docs',help='blender_build: first --allow is the modeling script run in sandboxed Blender')
    a.add_argument('--depends-on',help='task id that must finish first; a blender_build bases on its branch')
    args=p.parse_args(); init()
    if args.cmd=='init': print(STATE/'config.json')
    elif args.cmd=='add':
        with locked():
            allowed=[safe_path(x) for x in args.allow]
            if args.kind=='blender_build' and not (allowed[0].startswith('blender/scripts/') and allowed[0].endswith('.py')):
                raise ValueError('blender_build: first --allow must be a blender/scripts/*.py modeling script')
            if args.depends_on and not (STATE/'tasks'/f'{args.depends_on}.json').exists(): raise ValueError('Unknown --depends-on task')
            ident=dt.datetime.now(dt.timezone.utc).strftime('%Y%m%d%H%M%S')+'-'+uuid.uuid4().hex[:8]
            t=dict(id=ident,title=args.title,description=args.description,allowed_paths=allowed,status='pending',cycle=0,runtime_seconds=0,dry_run=args.dry_run,simulation=args.simulate,branch='claude/task-'+ident,created_at=now(),kind=args.kind,depends_on=args.depends_on)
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
            t=read(file); print(t['id'],t['status'],f"cycles={t['cycle']}/{task_cycle_cap(init(),t)}",'dry-run' if t['dry_run'] else 'live',t.get('pr_url',''),t.get('error',''))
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
