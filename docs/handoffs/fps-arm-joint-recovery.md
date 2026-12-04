# First-person arm joint recovery

Date / milestone / owner / branch: 2026-11-27 / weapon presentation continuation / Codex / codex/phase-0-collaboration.
Base / head: 6fcd854 / uncommitted; existing work preserved.
Scope: recover first-person holding/reload animation and validate the active roster, ADS and strafing.
Changes: HeroViewmodel uses equivalent writable Motor6D joints in the camera-only clone. AnimationConstraint.C0 writes previously raised errors every simulation frame before the hand solver ran. Original character constraints, meshes and materials remain unchanged. Recovered the complete sleeve continuation from Studio into the unfinished local source. RefreshNativeHarness now respects requested empty magazines so reload QA actually starts.
Validation: initial corrected hip run passed all 34 weapon/optic combinations, hands opaque and contact error below .000001 studs. Native A/D reversal measured .049 seconds at approximately 18 studs/second. Reload and ADS follow-up results recorded in PROGRESS.md when complete.
Risks: local single-player measurements do not establish multiplayer behavior or artistic acceptance; procedural reloads remain prototype presentation.
Review: runtime blocker corrected; final visual/feel approval remains with user.
Next bounded task: continue authorized weapon presentation feedback; no new milestone approval implied. No installations, purchases, publishing or merges.
