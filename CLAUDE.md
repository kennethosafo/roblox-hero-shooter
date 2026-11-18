# Claude Code instructions

## Mission and authority
Implement the original Roblox hero-shooter specified in `MASTER_PLAN.md`. The user owns creative decisions. Codex serves as planning/review collaborator. The local coordinator exchanges structured task results and review feedback automatically; see tools/coordinator/README.md. The approved image is `references/character-lineup.png`.

## Before any action
Read COLLABORATION.md and AGENTS.md for branch ownership, review gates, and the shared handoff protocol.
Read MASTER_PLAN.md, PROGRESS.md, DECISIONS.md and inspect the image. Confirm actual project state. Do not begin modeling or gameplay code until user authorizes the milestone. Never infer missing ability specifications or change art direction without approval.

## Token-efficient working protocol
- One milestone at a time; use concise plans and short responses.
- Inspect only relevant files; prefer diffs and targeted searches over printing whole files.
- Don't ask ChatGPT to independently implement the same code; Claude implements, ChatGPT reviews architecture and difficult issues.
- End each milestone with: changed files, tests/results, blockers, next proposed task, and a compact 'ChatGPT review handoff' (max ~250 words).
- Maintain PROGRESS.md and DECISIONS.md; commit logical milestones with descriptive messages. Never push or install without user's approval when required.
- Keep models, scripts, exports and images in organized folders; no large generated binary files in normal Git without LFS strategy.

## Engineering standards
Luau modules with explicit ownership, server-validated abilities/damage, predictable replication, config-driven tuning, error handling, maintainable naming. Use Rojo for repo-first scripts. Keep Blender scripts reproducible; retain editable .blend sources. Validate imports and actual play feel rather than only static code correctness.

## IP and asset guardrails
Original names, lore, designs, sounds and effects. Inspired-by genre mechanics are fine; avoid exact character duplication, Apex marks or promotional confusion. Check third-party asset licenses before using or distributing.

## Current instruction
Planning only. Do not install Rojo/Wally/Selene/StyLua or start Blender work until user authorizes it. Review master plan and report questions/risks first.
