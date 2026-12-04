Date / milestone / owner / branch: 2026-11-27 / gait and trap shots / Codex / codex/phase-0-collaboration
Base SHA: 6fcd854; uncommitted on existing dirty branch.
Scope: restore walking/running, health-only gas, bottom-base destruction and body-shot burst.
Changed: HeroPosture, MovementController, CharacterHolding add imported-v3 gait and synchronized free arms. GasAbilityConfig, GasAbilityService, SurvivalService and WeaponService implement health bypass and authoritative trap hit handling. Updated gas QA expectation and behavior documentation.
Validation: Native W reproduced frozen stock tracks despite 18-stud/s movement. W/Shift after fallback sampled 126 frames, 1.395-radian hip range; held-gun walking visually inspected. Nine runtime assertions passed, plus real WeaponService.Fire body/base hits and A.step shield bypass. Final console clean. Fixtures existed only in Play.
Risks: procedural gait is a fallback, not uploaded animation repair. Real multiplayer observer/ownership tests and final gait polish remain open. Existing grips, low postures and legacy rig animation preserved.
Result: saved Studio, Edit; no publish/merge/install/spend.
Review verdict: self-checked, no separate review SHA.
Next bounded task: user feedback on gait and trap counterplay.
