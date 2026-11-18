# Progress

## Current status — 2026-11-18 (Claude Code)
- **Phase 1 authorized by the user** (Miasma original design, reusable Blender modeling/export pipeline, rigging/animation preparation, Luau character and ability architecture). Sections below dated earlier describe superseded Phase 0 state.
- Development branch: `codex/phase-0-collaboration`. Coordinator tasks branch from it and open draft PRs against it; nothing merges automatically and `main` is untouched.
- Resolved blockers: Claude CLI subscription login works under the scheduler (missing `USER` was the cause); Codex uses ChatGPT login; gh/git authenticate in the scheduler environment; launchd registration works from the logged-in GUI session (earlier error 5 came from Codex's sandbox); user confirmed Claude paid Extra Usage and ChatGPT paid credits/auto-reload are off.
- Coordinator now: subscription-only agent environments (API-key variables stripped), auth/billing errors halt, subscription limits pause and retry the same step, redacted error logs, Phase 1 text-file permissions, 33 tests passing. Usage caps are estimates of plan usage, not charges.
- Overnight development is **active**: launchd scheduler registered and running unattended; see "Overnight activation" below.

## Phase 0 status (historical): documentation review corrections prepared
- Branch: `codex/phase-0-collaboration`; reviewed commit: `9cc76d5e8b0917491408699f9242da949e586d9a`.
- Local `main` remains at `23a2a90ef9094cce9e87aa8d745d2c9121a8e33a`.
- The eight Phase 0 files and approved image are committed. Cached remote branch matches; Claude reports push and live GitHub verification succeeded. Codex has not independently repeated live verification.
- Current status corrections and review notes are uncommitted follow-up changes.
- Exact PNG is present at `references/character-lineup.png`: 1774×887, 3,304,775 bytes. SHA-256 independently verified by Codex: `970ecc27452e11c09a2438f311f12b211dd6470cc81d136fffca647435cfb127`.
- No PR or merge reported. No branch protection configured by Codex.

## Authorization
Planning only. No modeling, rigs, animations, gameplay implementation, asset imports into Studio, or tool installations authorized or performed by Codex.

## Environment evidence
Earlier Blender 5.1.1, Studio 0.747, connector, and tool-installation statements came from the original handoff and have not been independently verified in this review. Earlier Codex Git write restrictions were session limitations; Claude subsequently created and pushed the branch successfully.

## Next action
Commit the documentation corrections, then review that exact commit through a Phase 0 PR. Before any Phase 1 authorization, prepare a written originality checklist and resolve camera/rig requirements. Camera, match format, final kits, names, performance targets, and lore remain open.

## Remaining provenance limitation
Markdown specifications were recovered from the saved handoff documents. Full ZIP inventory comparison has not been performed; this does not imply the image is missing.

## Local coordinator — 2026-11-18
- Added a five-minute launchd scheduler, persistent file queue, isolated Git worktrees, three-cycle maximum, conservative budget reservations, timeouts and manual-only merges. Scope is allowlisted Markdown documentation.
- All 15 automated dry-run and temporary-Git integration tests pass; no paid agent calls or real PR creation performed.
- Current environment: Claude Code 2.1.197 logged out; Codex CLI 0.155.1 logged in via ChatGPT; gh authentication reports invalid token.
- Dry-run smoke task completed. Scheduler bootstrap was attempted and rejected by launchctl with error 5 in this host; scheduler is not loaded. Run the documented start command from macOS Terminal after authenticating and setting live safeguards.
- Live execution defaults disabled. No modeling or gameplay started.

## Overnight readiness check — 2026-11-18
- User requires no extra charges and no unapproved roadmap work. Live execution remains disabled; zero calls and zero dollar allowances now apply to both local configuration and checked-in defaults.
- 17 tests passed. A new no-inference dry run exchanged feedback across exactly three cycles and stopped at the cap.
- Claude logged out; Codex signed in with ChatGPT; gh authentication invalid. Account-level paid-usage settings and allowance reset signals are unverified. Automatic subscription-limit recovery is not implemented.
- Scheduler registration again failed with launchctl error 5; no overnight worker is running.
- No Phase 1 authorization found; modeling and gameplay remain blocked. No new development commits or merges in this run. Follow-up safeguards and report are uncommitted.
- Detailed return report: docs/handoffs/overnight-readiness.md. Stop conditions reached; do not retry inference or spend money.

## Overnight activation — 2026-11-18 (Claude Code)
- Resolved: Claude login under launchd, GitHub auth, scheduler registration, subscription-only enforcement, usage-limit pause/retry, Phase 1 authorization, paid-usage confirmation (user).
- Local usage controls (`.coordinator/config.json`, not committed): 40 calls/day, 3 estimated units per Claude call, 2 per Codex review, 600 s per call, 3600 s per task. Estimates, not money.
- Agents cannot run Blender or Studio. Blender scripts and Luau produced overnight are reviewed statically by Codex and still need a supervised run/import validation.
- Progress log: `./collab status` and `.coordinator/events.log`; each task's draft PR carries Codex review comments.
- Live cycles (2026-11-18 UTC): Miasma design brief ran 3 Claude→Codex cycles (two manual ticks, one by launchd). Cycle 1 exposed a CLI structured-output bug (placeholder "test" content); fixed in 8e43c4d with delimited text output. Cycles 2–3 produced a real brief; Codex feedback flowed back automatically. Ended at `review_limit_reached` with one small requested correction (mark "terrain control rather than burst damage" as a proposal). Draft PR #1 → `codex/phase-0-collaboration`, three review comments. Visual comparison with the approved lineup is still required before modeling from it.
- Scheduler: `./collab start` from the logged-in session at 03:41 UTC; run 1 exited 0 after cycle 3; run 2 started automatically at 03:54 UTC on the next task. Run 1 waited ~7 min before starting, most likely on a one-time macOS Desktop-folder access prompt for python3; later runs start immediately.
- Queued Phase 1 tasks (each ends as a draft PR for human review, never merged automatically): Blender→Roblox validate/export pipeline; rig and animation conventions proposal; Miasma procedural blockout script; Luau character/ability architecture with Rojo project.

## Blender production milestone — 2026-11-18 (Claude Code)
- User extended Phase 1: overnight automation must produce a real Miasma model, not only scripts.
- New task kind `blender_build`: Claude revises the modeling script (seeing the approved lineup and the previous previews), the coordinator runs it in headless Blender 5.1.1 under a macOS sandbox (no network, no credential-store reads, writes only to the asset folder), a protected harness saves `Miasma.blend`, exports `Miasma.fbx` and renders front/side/three-quarter previews, and a protected validator checks parts, mesh validity, scale, proportions, triangle budget, FBX re-import and previews. Failures feed back to Claude automatically; at most 5 cycles. Codex reviews the script, report and renders when validation passes.
- Queued after the Miasma blockout script task and building on its branch. Validated assets are committed under `assets/characters/miasma/` on the task branch and copied to `overnight-output/miasma/` in this checkout. Daily usage cap raised to 50 calls (plan-usage control, not spending).
- The model is complete only if the build task's validation passes; check `./collab status` and `assets/characters/miasma/validation.json`.

### Morning check — 2026-11-18 (Claude Code)
- Overnight: PRs #1, #2, #4, #5 reached the 3-cycle review limit; PR #3 awaits approval.
- The Miasma build (82b2394f) **did not produce a model**. Cycle 1 blocked when the Claude call hit the 600 s per-call timeout while rewriting the 663-line blockout script. The image input path was verified separately (10 s).
- Fix: build tasks now use a 1800 s per-call and 14400 s per-task limit. The first requeue then blocked with a KeyError because the saved config lacked the new keys, so config loading now fills missing keys from defaults (saved values win). Regression tests added; 46 pass. The task was requeued at cycle 0.
- No Miasma.blend, FBX or previews exist yet.

