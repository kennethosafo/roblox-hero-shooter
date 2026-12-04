# FPS control ownership correction

Date: 2026-11-20. Owner: Codex. Current branch: codex/phase-0-collaboration; local changes uncommitted.

Problem: default Roblox controls could overwrite the custom PreSimulation movement call, making WASD work before mouse capture and fail afterward. The earlier focus-only patch did not fix it.

Changed roblox/client/MovementController.client.luau: add final late-render movement ownership, pause native movement before capture, and derive sprint/slide/air control from desiredMove instead of an externally overwritten MoveDirection.

Validation: W held before capture produces zero speed; after clicking Capture, timed sprint samples settle at 27 rather than repeatedly dipping to ~13; Sprint+C reaches matching client/server Slide at ~22.92; slide force removed on exit; jump reaches Freefall. External avatar mood animation SSL errors observed, no controller errors.

Applied in FPS SHOOTER only. Saved place version recorded in PROGRESS.md after save result. No publish or merge. Next: user repeats the exact capture/WASD/sprint/slide flow on their keyboard.
