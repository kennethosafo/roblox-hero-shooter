Date / milestone / owner / branch: 2026-11-28 / shared first-person rig / Codex / codex/phase-0-collaboration
Base SHA: 6fcd854; uncommitted in existing dirty tree.
Scope: template-style simple camera arms, weapon and supply integration, future hero styling. Original reference file untouched.
Changed: HeroViewmodel, WeaponController, HandActions; added HeroArmStyles and FirstPersonItemPoses; HeroRegistry and Rojo mapping; CharacterHolding teardown guard. Active rounded-mitten cosmetics removed; archived backups retained.
Behavior: seven-part camera rig follows current item contacts without cloned anatomy or finger/elbow IK. Per-hero style data with neutral fallback. World character uses its separate existing rig/holding pipeline. No gameplay or balance change.
Validation: 13 active weapon IDs observed; 2,909 frame samples, zero contact/collision failures, .000002417-stud max error. Rifle/2x/shield/health/frag visually inspected; 6x hides arms; grenade clears item. Unknown hero style and return passed. Respawn leaves one rig/no stale item. Root teardown race found and guarded; repeat respawn checked. Fixtures runtime-only.
Limitations: procedural actions, not newly uploaded authored clips. Full-body pose polish, per-gun final art and real multiplayer testing remain open.
Result: Studio saved, Edit; no publish, purchase, upload, installation or merge.
Review: self-check, no separate SHA.
Next: user visual feedback, bounded animation/pose refinement.
