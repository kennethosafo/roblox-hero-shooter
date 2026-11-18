# Local Claude + Codex coordinator

## Current overnight policy: no additional charges

Live execution is blocked. The user prohibits API billing, paid credits, upgrades and paid overages. Defaults are now disabled with zero calls and zero dollar allowances. The earlier estimated-budget workflow below is historical and does **not** authorize enabling it. Do not raise these limits to work around this block. A subscription-only execution adapter and account-level proof that paid usage/auto-reload are disabled must be verified before unattended inference. Neither desktop subscription access nor CLI login status proves this.

Claude authentication, GitHub authentication, billing verification and approval of the next roadmap milestone remain unresolved. A scheduler alone cannot resolve these. No subscription reset timestamp has been verified; do not guess a cooldown or continuously retry inference. Stop on this verification failure. Rate-limit pause/resume is not implemented in the current coordinator; it requires verified provider signals and tests before activation.


A serial file queue checked by a macOS launchd user agent every 300 seconds while logged in and awake. Claude proposes documentation changes; the coordinator applies them in a task-specific Git branch/worktree. Codex reviews the exact committed diff. Feedback is automatically included in Claude's next attempt. A draft PR and review comments expose progress. There is no merge command or automatic PR approval.

## Current authorization
Only explicitly allowlisted `docs/**/*.md` files may be changed. Modeling, gameplay, tools, agent instructions and arbitrary shell commands are outside this version's task interface. Claude runs with all tools disabled and returns structured file contents; this deliberately bounds unattended actions. Codex uses the read-only sandbox with network disabled, receives the exact diff and specifications, and is instructed to return review JSON without executing commands. The Python coordinator alone commits/pushes and creates/comments on PRs. Review is static: no claim of running task-specific tests is made. General coding/testing tasks require a separately reviewed expansion of this interface.

The working checkout can remain dirty: changes happen in isolated worktrees based on fetched `origin/main`. Uncommitted files from the checkout are never copied into task branches. Current project instructions are explicitly supplied from the checkout. Commit and review coordinator/specification changes before live use; do not edit them while it is running.

## Commands
Run from the repository:

```sh
./collab init
./collab add 'Dry run' --description 'Exercise the queue' --allow docs/example.md --dry-run
./collab tick --dry-run
./collab start --dry-run
./collab status
./collab stop
```

Dry-run tasks and live tasks are separate. Dry-run makes no model, Git, GitHub, or content-edit calls; it still writes queue state, messages and logs. Use `--simulate changes` on a dry-run task to exercise three failed reviews (run `tick --dry-run` three times). Completed simulations are never converted to live work.

`start` registers `.coordinator/scheduler.plist` with the current user's launchd GUI domain. It runs immediately and then at five-minute intervals. This uses the existing absolute Python/CLI paths and inherited login environment, without modifying shell startup files. No sudo is needed. If registration is denied by the Codex host, run the same command in macOS Terminal. It must run in your logged-in GUI session. After logout/reboot, run start again; no Login Item or LaunchAgents install is performed. Stop before switching dry/live modes. Mac sleep delays processing until awake. `stop` terminates an active scheduler job; an interrupted task is blocked for inspection on its next tick.

## Enable live operation
Authenticate once in Terminal:

```sh
claude auth login
gh auth login
codex login status
```

Edit `.coordinator/config.json`:

- Set `enabled` to `true`.
- Read the budget limitations below, then set `accept_codex_estimated_budget` to `true`.
- Choose your call/runtime/budget limits. Defaults: three review cycles (hard maximum), 180 seconds per AI invocation, 1200 cumulative AI seconds per task, zero live calls and zero dollar allowances. The earlier 12-call/$6 reservation example is superseded by the no-additional-charges policy.
- CLI paths were resolved during init. Update them if installations move. `base_branch` defaults to `main`.

Then assign a bounded task:

```sh
./collab add 'Document Phase 0 open decisions' \
  --description 'Create a concise checklist of unresolved camera, rig and originality decisions from MASTER_PLAN.md. Make no creative decisions and do not start implementation.' \
  --allow docs/phase-0-open-decisions.md
./collab start
./collab status
```

No message copying is needed. One cycle runs per tick; requested changes feed into the next scheduled cycle. Review pass ends at `awaiting_human_approval`. Three unsuccessful reviews end at `review_limit_reached`; failures or interruptions end at `blocked`. Review the linked draft PR and merge manually in GitHub only when you approve. Even a passing review never merges or authorizes a later milestone.

## Safeguards and limits

- One OS file lock covers queue mutations and processing. Concurrent ticks exit rather than duplicate processing. Each task has a unique branch and worktree; agents never switch your checkout branch.
- Atomic JSON replacement persists task transitions. A stale `running` task becomes `blocked`; no automatic replay after a crash. Inspect the worktree, event log, per-call output and PR before assigning a fresh follow-up task. Keep the existing blocked branch for evidence.
- Each attempted AI call reserves its full allowance before starting, including failed calls. UTC daily call and reservation totals persist in `.coordinator/usage.json`; reservations are not refunded. Failed calls block rather than retry indefinitely.
- Claude's `--max-budget-usd` is passed on every invocation. **Codex CLI 0.155.1 has no hard dollar cap. Its reservation is a planning allowance, not a charge limit.** Time and call limits are enforced locally; actual costs may exceed reservations. For a hard monetary ceiling, configure provider-side billing limits before live use. Subscription usage is not equivalent to API-dollar billing. This tool does not read or change provider billing settings.
- Timeouts kill an entire process group. Cumulative runtime tracks AI subprocess time, not time waiting between scheduler ticks. Git/GitHub commands have separate 30-second timeouts. Partial edits or uncertain external results block the task; inspect manually.
- File allowlists, size limits and symlink/traversal checks constrain applied changes. Source documents, settings and queue files are trusted local inputs; this is not a security boundary against malicious local users or hostile CLI customizations. No permission/sandbox bypass flags are used.
- Local task data, messages, logs and editable worktrees live in ignored `.coordinator/`. Do not delete it to reset limits or during work. Back it up if retaining task history matters. No automatic cleanup removes branches or evidence.

## Validation

```sh
python3 -m unittest discover -s tests -v
```

Tests cover no-call dry-run execution, cycle caps, disabled live operation, interruption blocking, lock contention, path/allowlist/symlink checks, budget persistence, process timeouts and a real temporary Git branch/worktree/commit/push flow with mocked AI and GitHub calls. Paid live CLI output compatibility and live PR creation require an authenticated smoke task; they have not been run during setup.
