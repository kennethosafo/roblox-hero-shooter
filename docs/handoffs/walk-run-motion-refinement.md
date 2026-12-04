Date / milestone / owner / branch: 2026-11-28 / walk-run refinement / Codex / codex/phase-0-collaboration
Base: 6fcd854; uncommitted in existing dirty checkout.
Scope: improve the rejected first-person arm swing and world gait, preserving equipment and movement mechanics.
Files: HeroViewmodel, HeroPosture, MovementController, WeaponPose, CharacterHolding.
Behavior: continuous FP swing/cropping and common phase; eased gait velocity, movement and run blend; reduced marching knee lift; flatter feet and bounded pelvis drop; sprint forearm bend.
Validation: native walk/sprint/start-stop, front-side world screenshots and final FPS recording reviewed in sequential frames. Hip peaks .418/.553 radians sampled during state transitions; resting gait weight ~5.2e-13. Console clean. dt-threshold frame-delta result is inconclusive and excluded. Play-only inspectors removed on stop.
Risks: procedural motion remains an art iteration, not a newly authored animation asset; subjective approval and real multiplayer review pending.
Result: saved Studio, Edit. No publish/upload/install/purchase/merge.
Review: self-checked; no reviewed SHA.
Next: user gait feedback.
