# Roblox Hero Shooter — Master Plan

## Vision
Build an original, polished, stylized Roblox hero shooter inspired by the *feel* of Apex Legends: momentum-rich traversal, responsive gunplay, team play, distinct hero kits, and lore. This is not an official Apex project. Do not reuse protected names, artwork, voice lines, story, logos, or character likenesses. Adapt mechanical inspiration into distinctive original implementations.

## Definitive art direction
`references/character-lineup.png` is the **user-approved visual reference**. Do not replace it with generic Roblox avatars or photorealistic/PS5-style characters. Target the image's readable, chunky stylized proportions, simple low-poly-ish geometry, varied silhouettes, characteristic equipment, dramatic but economical effects, and distinct color palettes. The image is concept art, not a ready-to-import 3D model. Preserve the overall style while further differentiating any elements too close to Apex's protected character designs. Every hero's design must communicate their gameplay role. User approval required for deviations.

## Eight original hero concepts (working names)
| Hero | Role | Ability theme and design cues |
|---|---|---|
| Vanguard | Combat Commander | mobile assault, smoke/cover tactics, military kit |
| Tracker | Recon Hunter | tracking, scanning, hunter equipment |
| Miasma | Toxic Strategist | area denial, respirator, chemical tanks, protective suit |
| Bastion | Defensive Anchor | heavy protection, shielding, robust silhouette |
| Pulse | Field Medic | healing/support, drone, friendly readable gear |
| Echo | Holographic Trickster | decoys, misdirection, flamboyant silhouette |
| Vector | Mobility Scout | agile robot, grapple/mobility gear |
| Rift | Dimensional Operative | phase/portal theme, mysterious lightweight silhouette |

Each hero needs a passive, tactical, ultimate, animations, sound/VFX, clear counterplay, and original lore. Exact numbers, cooldowns, and final kits are **not approved yet**. Do not silently invent canonical specs. Prioritize cohesive original expression rather than exact copying.

## Gameplay pillars
1. Fast and readable movement: acceleration, air control, sprint, crouch, slide, slope momentum, jump, authored zipline routes for vertical travel, smooth transitions; tune experimentally in Roblox rather than assuming Apex engine values.
2. Responsive weapon feel: aiming, recoil, reloads, hit feedback, replication, fair server validation.
3. Eight distinguishable heroes and readable tactical/ultimate VFX.
4. Multiplayer performance, anti-exploit validation, PC-first input with future mobile support.
5. Original world, factions, character relationships and evolving lore.

## Technology and assets
- Roblox Studio + Luau; code in Git, synchronized through Rojo (approved).
- Blender 5.1.1 for meshes, reusable rigs, modular accessories and animations.
- StyLua/Selene for quality; Wally only if justified; version-pin tools using Rokit/Aftman if adopted.
- Existing Unity weapon asset packs may be evaluated only after checking licenses, mesh/texture/animation compatibility, and Roblox import constraints. Do not assume Unity-specific assets or scripts transfer directly.
- Use efficient geometry/materials, LOD and performance profiling; no arbitrary hard polygon budgets before testing.

## Asset production pipeline
1. Analyze approved image; create model sheets (front/side/back) and original-detail checklist.
2. Build a stylized master humanoid rig and compatible animation conventions; adapt unusual proportions/robot skeleton as needed.
3. Model Miasma as vertical slice, with modular mask, canisters and clothing; inspect deformation, UV/materials, export and import.
4. Create/test shared locomotion animation set, then unique abilities and first-person/third-person handling as needed.
5. Validate in Roblox Studio on target devices; iterate; scale pipeline to remaining seven.

## Architecture goals
Shared modular movement controller, character registry/config, passive/tactical/ultimate modules, ability state machine, input mapping, weapon framework, animation graph, effects, networking/remotes with server authority and client prediction where appropriate, automated tests for pure logic, profiling harness. Keep gameplay tunables data-driven and decoupled from hero visuals.

## Phased roadmap
- Phase 0: documentation, approved image, Git/Rojo plan and collaboration protocol (NO modeling yet).
- Phase 1: Miasma concept/model/rig/import proof of concept.
- Phase 2: core movement vertical slice, test feel and replication.
- Phase 3: Miasma complete passive/tactical/ultimate, combat and feedback.
- Phase 4: shared pipeline and remaining seven heroes, individually validated.
- Phase 5: multiplayer modes, map, match flow, balancing, optimization, mobile adaptation and lore delivery.

## Quality gates
Before moving past each milestone: reproducible source files, successful Roblox import, no blocking script errors, clear screenshots/video, representative performance tests, user approval, updated PROGRESS.md and DECISIONS.md. Avoid claiming 'perfect' without measurement and playtests.

## Open decisions
Camera is first-person (user-selected 2026-11-20); viewmodel details remain open. Match format, ability specifications, weapon licensing, hero names, mobile performance targets, map and lore details. Ask rather than assume.

## Supervised movement prototype — 2026-11-20
User authorized the Phase 2 movement slice directly in FPS SHOOTER (place 126676433392842): core movement and slide. The user subsequently removed climbing/mantling/ledge grabbing and authorized proximity-prompt ziplines for vertical traversal, plus crouch/slide refinements. Source and validation: roblox/README.md. This does not mark other roadmap phases complete. Native Miasma generation is a separate unapproved visual candidate; skins versus full characters remains open.

## Supervised weapon and feedback slice — 2026-11-24
The user authorized the selected 20 imported guns (AR_L–P, SMG_F–J, Pistol_F–O), lootable attachments and three shared ammo types, two weapon slots, shooting, reload and ADS. The subsequent feedback pass authorizes hand-based holding, clipping prevention, shot/sight checks and strafe/feel tuning. Current source, provisional balance and actual validation: roblox/WEAPON_PROTOTYPE.md. Saved prototype version 59 does not approve final balance, art, multiplayer readiness or other roadmap milestones. Scope/gun generation is explicitly postponed; preserve the liked 2x/4x optics.

## Three tribute POI multiplayer review slice — 2026-11-29
User authorizes hiding Vector temporarily, repairing mixed character materials, and preparing three detailed combat POIs honoring active Miasma/Vanguard/Echo. Prepare multiplayer review sectors first; combining sectors into a battle royale map is later work. Current user correction explicitly keeps doorways and window openings empty (no door leaves or glass). Runtime selection, session free-for-all loadouts/respawn and modular connection markers support this review slice; final art, balance and real multiplayer performance approval remain pending. See docs/maps/POI_PLAYTEST.md.
