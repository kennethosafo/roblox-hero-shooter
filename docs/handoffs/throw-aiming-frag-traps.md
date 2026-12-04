2026-11-28 / throwable aiming and blast counterplay / Codex / codex/phase-0-collaboration
Base 6fcd854; uncommitted.
Implemented reusable beam arc, ground ring and reticle; equipped frag preview follows shared fixed-step bounce/fuse solver. Gas Q previews placement immediately and toss on hold. Trap speed 22–36, cap 28, lifetime 1.8s. Frag blasts trigger unused nearby traps within 18 studs and line of sight, without resetting active gas timers.
Files: shared FragTrajectory/ThrowPreview/GasAbilityConfig; client FragController/GasAbilities; server FragGrenadeService; project mapping. Play-only QA source: tests/ThrowAimQA.server.luau.
Validation: native grenade equip/throw and Q hold/release; near/far/wall/timer blast checks passed; initial predicted detonation matched actual (0 error), before final shared rest-state optimization. Final reticle active and console clean. Test props/grants/wrapper removed on stop.
Limitations: moving obstacles/network latency can change an aim prediction; final multiplayer/performance/art review pending.
Saved Studio and Edit. No publish, spend, uploads, installs or merge. Gameplay damage and fuse unchanged.
Next: user tests aim indicator and throw feel.
