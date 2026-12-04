# Jump momentum and Miasma gear fitting

Date: 2026-11-20. Owner: Codex (directly authorized). Branch: codex/phase-0-collaboration; changes uncommitted.

Changed roblox/client/MovementController.client.luau: cache takeoff momentum, constrain only horizontal air velocity, retain bounded steering and gravity, trim into-wall velocity, clean up on landing/slide/climb/death/respawn.

Added roblox/studio/FitMiasmaGear.luau: correct the torso mesh origin's ~0.697-stud lateral offset, fit rack and tanks to body centreline/surfaces with visual inset, add mounts/straps, move headgear closer, and recreate gear welds safely. Body untouched. Updated README and PROGRESS.

Validation: sprint jump air samples ~27; walk jump with input released retains ~16 across 8 samples; landing removes air force; slide-jump ~28.73 with no leftover slide force. Front/back/side inspected; chest centre error 0, tank centre error <0.000001; all gear has valid welds.

Saved FPS SHOOTER version 12, not published. Left Edit mode. Next: user evaluates jump feel and visual fitting. No player-avatar replacement, paid service, main merge, or additional feature scope.
