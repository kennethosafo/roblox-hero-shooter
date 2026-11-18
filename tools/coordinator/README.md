# Local Claude + Codex coordinator

## Current overnight policy: subscription only, no additional charges

The user prohibits API billing, paid credits, upgrades and paid overages. On 2026-11-18 the user confirmed Claude paid Extra Usage and ChatGPT paid credits/auto-reload are **off**, and authorized subscription-only live operation.

- **Subscription logins only.** Claude must report `authMethod: claude.ai`, Codex `Logged in using ChatGPT`. Agents run with an environment built from scratch, so `ANTHROPIC_*`, `OPENAI_API_KEY`, `CODEX_API_KEY` and alternative-provider variables can never reach them. There is no API-key fallback.
- **Auth/billing errors halt.** Login status is checked (no inference) before each live tick. An authentication or billing/credit error writes `.coordinator/halt.json`; nothing runs until the user fixes the cause and runs `./collab resume`.
- **Usage limits pause.** A subscription usage/rate-limit message from either agent pauses all work until the reset time the provider states (+3 min), or, if none is stated, 30 min doubling to a 5 h maximum. The same step is retried afterwards: a usage-limit failure never consumes a review cycle, and if Codex hits the limit after Claude's commit, only the review is retried.
- **Estimated-cost fields are usage controls, not money.** `*_usd` settings and Claude's reported `total_cost_usd` are token-equivalent estimates. Subscription use is not billed per token; the caps only bound how much of the plan allowance one call or day may use. Local limits (not committed, `.coordinator/config.json`): 50 calls/day, 120 estimated units/day, 3 per Claude call (`--max-budget-usd`), 2 reserved per Codex review, 600 s per call, 3600 s per task; `blender_build` tasks use `build_call_timeout_seconds` (1800) and `build_task_runtime_seconds` (14400) because each cycle rewrites a full Blender script. Checked-in defaults stay zero for fresh setups.

A serial file queue checked by a macOS launchd user agent every 300 seconds while logged in and awake. Claude proposes documentation changes; the coordinator applies them in a task-specific Git branch/worktree. Codex reviews the exact committed diff. Feedback is automatically included in Claude's next attempt. A draft PR and review comments expose progress. There is no merge command or automatic PR approval.

## Current authorization
Phase 1 (authorized by the user 2026-11-18): original Miasma design, reusable Blender modeling/export pipeline, rigging/animation preparation, Luau character and ability architecture. Tasks may allowlist text files under `docs/` (`.md`), `blender/` (`.py`, `.md`, `.json`), `src/` (`.luau`, `.lua`, `.json`, `.md`), `tests/luau/` (`.luau`, `.lua`) and `default.project.json`. The coordinator, its tests, agent instructions, root specifications, hidden paths and binary assets (`.blend`, `.fbx`) are not writable by tasks (they are produced only by the protected Blender harness). Agents never run Blender, Studio or shell commands: Blender scripts are reviewed statically and must be run and validated by a human or a supervised session. Arbitrary shell commands remain outside this task interface. Claude runs with all tools disabled and returns structured file contents; this deliberately bounds unattended actions. Codex uses the read-only sandbox with network disabled, receives the exact diff and specifications, and is instructed to return review JSON without executing commands. The Python coordinator alone commits/pushes and creates/comments on PRs. Review is static: no claim of running task-specific tests is made. General coding/testing tasks require a separately reviewed expansion of this interface.

The working checkout can remain dirty: changes happen in isolated worktrees based on the fetched `base_branch` (currently `codex/phase-0-collaboration`; draft PRs target it, never `main`). Uncommitted files from the checkout are never copied into task branches. Current project instructions are explicitly supplied from the checkout. Commit and review coordinator/specification changes before live use; do not edit them while it is running.

## Blender production milestone (Phase 1, user-authorized 2026-11-18)

Task kind `blender_build` (`./collab add ... --kind blender_build --depends-on <task> --allow blender/scripts/<script>.py`) turns a modeling script into real assets each cycle:

1. Claude revises only the allowlisted script, seeing the approved lineup and the previous previews as images.
2. The script is screened (no file I/O, subprocess, network, imports beyond bpy/bmesh/mathutils, no save/export/render calls), then run by the protected harness `tools/coordinator/blender/harness.py` in headless Blender (`blender_path`, default `/Applications/Blender.app/Contents/MacOS/Blender`) under `sandbox-exec`: no network, no reads of credential stores (`~/.codex`, `~/.claude`, `~/.ssh`, gh config, Keychains, ...), writes only to the asset folder and temp. The harness saves `Miasma.blend`, exports `Miasma.fbx` (FBX All scaling, -Z forward, Y up, no leaf bones) and renders front/side/three-quarter previews with Workbench.
3. The protected validator `tools/coordinator/blender/validate.py` checks required parts, mesh validity, applied scale, materials, triangle budget (800-30,000), height 1.6-2.6 m with feet at z=0, centring, chunky width, FBX re-import scale and mesh count, and that each preview shows the model.
4. Failure: the findings become Claude's next feedback (no Codex call); only `validation.json` is committed. Pass: assets are committed under `assets/characters/miasma/`, copied to ignored `overnight-output/miasma/` for easy access, and Codex reviews script, report and renders against the reference. At most 5 cycles (`build_failed` / `review_limit_reached` after that). Draft PRs stack on the dependency task's branch; nothing merges automatically.

Roblox import: the FBX is in metres; in the Roblox 3D Importer use metre units (about 6-7 studs tall). Binary assets are committed to normal Git for now; the Git LFS decision is still pending.

## Commands
Run from the repository:

```sh
./collab init
./collab add 'Dry run' --description 'Exercise the queue' --allow docs/example.md --dry-run
./collab tick --dry-run
./collab start --dry-run
./collab status
./collab stop
./collab resume   # after fixing an auth/billing halt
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
