# Decision log

## Current supervised movement milestone — 2026-11-20
- User selected **first-person** and directly authorized Codex to set up walking, sprinting, jumping, crouching, sliding and a configurable-height wall climb in the open **FPS SHOOTER** place. This supersedes earlier planning-only restrictions for this bounded movement prototype. No tool installation or automatic merge authorized.
- Initial climb limit is 8 studs, configurable; this number is a prototype default, not final balance. Wall climbing is implemented as a bounded ledge mantle.
- User requested a native Studio Miasma generation experiment. The experiment produced a candidate with editable prototype gear. The subsequent user “lets go” authorizes making Miasma playable through the shared hero rig/movement/animation setup. Original preview preserved; this is not final art approval or a decision to discard skins.
- Default locomotion and additive crouch/slide posing remain placeholders for authored FPS animation/viewmodel work.

## Earlier decisions (historical gates below are superseded for the scope above)

- **Art:** user-approved eight-hero lineup image is definitive style reference: stylized, chunky, readable, Roblox-appropriate, not photorealistic.
- **Roster:** Vanguard, Tracker, Miasma, Bastion, Pulse, Echo, Vector, Rift are working names; original identities and lore.
- **Gameplay:** fast momentum-based hero shooter; original ability presentations and tuning, not a branded Apex recreation.
- **Implementation:** Claude Code implements; ChatGPT reviews plans and milestone summaries; user approves creative decisions and merges. The authorized local coordinator exchanges documentation task results and review feedback automatically.
- **Source of truth:** private GitHub repository; Luau code stored in repo and synced to Studio with Rojo.
- **Asset pipeline:** Blender, reusable rigs and animation library; Miasma is first vertical slice.
- **Current gate:** planning only; no installations, models or scripts until approved.

## Supervised FPS presentation refinements — 2026-11-20
- User approved low obstacles below arm height mantling directly; higher reachable ledges automatically grab during a jump, then require a fresh Space press to climb. C/Ctrl releases the ledge. Existing maximum climb height remains enforced.
- User explicitly rejected replacement block hands. FPS presentation must preserve the loved generated Miasma model's sleeves/gloves and visual identity. Authored finger skinning and grip animation are the intended next refinement; do not substitute different-looking hands or claim AAA polish from procedural motion alone.
- FPS unarmed locomotion direction approved: hands rest naturally down and out of frame; alternating swing enters the lower edges briefly on walking, stronger/faster when sprinting. Avoid a persistent raised two-hand guard pose.

## Climbing removed; authored ziplines approved — 2026-11-20
- User explicitly removed climbing, mantling and ledge grabbing. They are no longer part of the current movement scope; Space only jumps. Vertical access uses deliberately placed zipline routes with a nearby interaction prompt.
- User authorized a zipline prototype: approach, press a key (E chosen), ascend and dismount onto a roof. A single test tower was added to the movement lab; this is not general map approval.
- Crouch/slide presentation is being revised toward grounded, blended FPS motion while preserving Miasma's loved model. Procedural pose changes are not final AAA animation approval; authored clips and terrain foot-contact IK remain future polish work.

## Zipline and slide arm presentation — 2026-11-20
- User requested one hand holding the zipline with the other relaxed, and bent compact slide arms instead of reaching straight out. Shared body/FPS arm targets now express this intent.
- Zipline rider clearance is .65 studs behind the cable. Original Miasma geometry/materials remain unchanged; only the camera-copy zipline presentation uses uniform perspective scaling/cropping to preserve sightline. Independent finger rigging is not added by this pose pass.

## Selected weapon prototype and feedback scope — 2026-11-24
- User selected AR_L–P, SMG_F–J and Pistol_F–O (20 total). Other imported guns remain archived, not in the active loot list.
- Approved: gun/attachment loot, Light/Heavy/Energy shared reserves, two weapon slots, switching and distinct damage. Current PC controls are F loot, 1/2/X switch, R reload, LMB fire and RMB ADS. Third-gun pickup replaces the selected slot and drops the previous gun with its magazine/attachments; incompatible attachment pickups remain available.
- User requests hand-driven weapon holding, reduced clipping, verified sight/impact agreement, strafing and improved movement feel. Preserve Miasma's visual identity and the existing liked 2x/4x optic assets. Generation of replacement scopes/guns is explicitly postponed by the user.
- Numeric weapon and movement values remain editable prototype tuning, not final competitive balance or a claim of superiority to another game. No game publishing or automatic merge authorized.

## Visible gripping correction — 2026-11-25
- User explicitly authorized fixing the grip after online visual reference research and rejected the previous numerical-only result. Preserve Miasma's glove identity; a new gun is not required for this correction.
- Use native palm contact frames and shoulder-centred body placement. Closed variants may be authored from the original glove geometry; restore relaxed original meshes outside weapon holding. Current baked curl does not add finger joints or approve final animation quality.
- Replacement gun/scope generation remains deferred. Existing 2x/4x optics unchanged. No publishing, paid services or automatic merge authorized.

## Reload, stow, optics and sniper — 2026-11-25
User approved the current grip, requested forearm continuity and reload recovery, shooting that interrupts sprint, and hold-X stow. Corrected liked optics: 1x/2x, not 4x. Authorized one generated sniper matching the current roster, and weapon-specific optic mounts; supersedes generation deferral for SR_A. Existing twenty gun models and original Miasma source meshes/materials preserved. Prototype mounts: pistols and SMG_F/H/I 1x; SMG_G/J and AR_L/M/O 1x/2x; AR_N/P 1x/2x/4x; SR_A 6x only. New values are prototype tuning, not final balance approval.

## Authorized generated weapon refresh — 2026-11-25 (recovered user instructions)
- User retained AR_L/M/N/O/P, SMG_F/H, Pistol_G and SR_A loot; do not restore deleted gun loot. Generate original retained-gun replacements in the existing sniper style while preserving source models and the sniper.
- AR_P: Heavy repeated three-round bursts with individually damaging shots and 1x/2x mounts. AR_O: Light automatic. SMG_F Light and SMG_H Heavy rapid automatics. Pistol_G must support dual wielding.
- Add two shotguns with a fourth Shells ammo pool, plus original heat-managed and charge-accelerating burst energy weapons. This bounded generation authorization supersedes the earlier generation deferral. Liked 1x/2x optics and Miasma identity remain protected. Numeric balance remains provisional.
- Twelve generated candidates have been staged for review; this does not record user art acceptance or completion of functional integration. No paid services, installs, publishing or automatic merges authorized.

## Direct implementation ownership — 2026-11-25
User explicitly authorized Codex to implement the generated-weapon refresh directly after the Claude login blocker. This overrides earlier Claude-only ownership for the bounded current weapon task; no repeat confirmation required.

## Gun framing, arm continuity and reload balance — 2026-11-27
- User rejected oversized high stocks, exposed shoulder ends and disappearing/disconnected arms. Supplied Apex screenshot defines framing intent: original hands and enough forearm visible holding the gun, arms entering the bottom edge, shoulders outside the view, no edge distortion. Original Miasma source meshes/materials and liked 1x/2x optics remain protected; Mixamo is explicitly set aside.
- User authorized visible reload actions and gun-specific reload times as a balancing lever, plus continued strafing/holding/ADS checks across the active roster. Numeric reload/acceleration tuning remains prototype balance.
- Camera-only fabric sleeve continuity is permitted within existing presentation work; no body/source mesh deformation or new paid generation. No installations, publishing or automatic merges.

## 2026-11-27 — Frag and compact item HUD
User authorized a tactical image/key presentation, smaller weapon slots, functional frag grenade with an adjacent equip image/button, and shield/healing use animation. Implemented 3 equip / LMB throw, preserving G/H healing controls; provisional frag balance is three-second fuse, 18-stud radius, 100→25 falloff and two per backpack slot. These are tunable prototype defaults. First-person animation uses the original rig and generated item meshes.

## 2026-11-27 — Whole-character holding review
User authorized correcting all held-item poses using close front and side inspection, preserving the liked first-person weapon grip; regeneration permitted only if useful. Current fix retains the rig and uses shared world poses and separate world weapon support markers. Individual finger articulation remains outside the existing preset glove meshes; no full-character regeneration was required.

## Miasma v2 proportions — 2026-11-27
- User approved a re-proportioned Miasma: arms ~30% longer (shoulder-to-wrist 2.28–2.35 studs), same look, textures and gear; skinned R15 rig replaces rigid parts. Body-held guns scaled to 0.85 (user approved "about 75%"; measured target of ~half hero height gives 0.85–0.89).
- Third-person rifle hold is stylised: bore at shoulder height with a 20° chest blade; the big head sits above the sights. First-person aiming is unchanged.

## Gas health damage and trap shot response — 2026-11-27
User requested health-only gas, a destructible very bottom base, and owner/enemy body shots that burst the trap. Gas bypasses shields; bottom hit height is a tunable .22 studs. Destruction does not refund a charge. Walking/running restoration on the rebuilt rig is authorized; the implemented fallback uses procedural full-body gait with existing hand-contact poses.

## Rounded Miasma glove direction — 2026-11-28
User approved simplified rounded glove shapes with fused fingers, preserving Miasma's suit, mask and tanks, and authorized generation for weapon/medical handling. Current implementation replaces only visible hand cosmetics and retains the existing rig/contact frames. This does not record final approval of every pose or of a complete character regeneration.

## Shared template arm presentation — 2026-11-28
User rejected separate generated gloves and approved adapting the weapon-and-simple-arms approach observed in restt.rbxl. First-person styling must be shared across future heroes, with independent style data and full-body presentation. Preserve the existing gameplay/server authority and protected assets. Current implementation uses simple arm ends and procedural item/weapon phases; final art approval and authored animation-clip production remain separate.

## Combat audio direction — 2026-11-28
User requested AAA-style weapon and grenade sounds and explicitly rejected reuse of the existing generic sounds. New recordings and layered mixing are authorized within the free-assets constraint. Source selection and current tuning remain provisional until listening approval; no purchase or game publication is authorized.

## Spectator locomotion remake — 2026-11-28
User approved the existing first-person view and feel and explicitly requested a rebuild of third-person walk, run and slide. Preserve camera, first-person arms, weapon/item presentation and movement physics. World motion has a separate phase/pose path; current procedural replacement remains pending user visual approval before the second hero.

## Next hero trio and preferred Vanguard — 2026-11-28
User authorized generation/preparation of Vanguard, Echo and Vector with animation-friendly body design using the established pipeline. User explicitly prefers the darker-skinned native Vanguard candidate that had been archived; restore and keep that identity. Keep Miasma's approved first-person behaviour, preserve generated source variants, and validate shared animation/holding compatibility. The native human-headed Vector is an unsuitable robot candidate; a generated robot mesh with R15 setup replaces it. New abilities and complete visual approval remain subsequent work.

## Vanguard tactical and ultimate — 2026-11-28
User authorized functional hold-to-aim smoke launching and a missile-drop/then-explode ultimate, with generated launcher/projectiles and effective smoke. Implemented two-charge neutral smoke cover and a forward five-by-three rolling artillery pattern. Settings are provisional: 18s smoke, 25s per charge; ultimate 120s cooldown, 40 shield-first blast damage, 3s movement slow. Preferred Vanguard identity and existing shared first-person movement remain protected. No passive added, purchases, installations, publication or merge.

## Echo decoys — 2026-11-28
- User authorizes Mirage-like Echo tactical/ultimate: forward decoy, look-to-toggle mimic, timed expiry, nine randomly scattering uncontrollable ultimate decoys, owner holograms and enemy-identical bodies, enemy shots dismissing fakes. Q/T/Z chosen to match existing hero controls; no real decoy attacks or ability recursion.
- Clone current hero appearance and equipment rather than generate alternate bodies. First-person movement remains protected. 25s/18s tactical and 16s/100s ultimate are provisional balance, not creative approval.
- User rejects frying energy reports; replace all energy firing bodies with short laser-shot recording. Preserve quiet shield charging.

## Generated Vector equipment and default running — 2026-11-29
User directly authorizes continuing implementation: replace generic/laser-like tactical and ultimate presentation with generated grapple and zipline equipment, remove laser-like gunshot trails, and remove Shift-to-run so the existing run speed is default. Applies to the existing Vector/Pathfinder-like kit; no full robot redesign in this change. Preserve established shooting/healing/ADS/crouch slowdowns and resume running automatically. Generated equipment/source variants are retained; final visual approval remains pending. No purchases, installations, publication or automatic merge authorized.

## Vector combat redesign, hand grapple and surface ziplines — 2026-11-29
User rejects the domestic robot, heart-shaped stations, invisible rope and first-person launcher device. Directly authorizes a slim mechanical combat robot, grapple visibly coming from the hand in first and world views, combat anchor equipment and a long-range ultimate that attaches directly to walls or raised platforms. Prior Vector body/equipment are rejected variants, preserved as backups. Current prototype limit is 600 studs with full-body travel clearance; this value remains tunable. Auto-run and protected Miasma/Vanguard/Echo identity remain. No purchases, installations, publication or automatic merges.

## Active trio and POI review scope — 2026-11-29
User requests hiding Pathfinder/Vector for now, checking mixed character textures, and three (revised from five) richer combat POIs as tributes to the remaining active heroes. Miasma/Vanguard/Echo are the working trio. Generated environment meshes and free Toolbox assets are authorized; no purchases/installations/publication/merges. Multiplayer review comes before any battle royale conversion. Working POIs: Vanguard Relay Depot, Echo Signal Exchange, Miasma Containment Works; final creative approval is pending.

## Open doorway/window correction — 2026-11-29
User subsequently explicitly requests leaving doorways without doors and windows without glass. This supersedes initial interactive-door and destructible-glass requirements for the present slice. Leaves/panes and their runtime hooks are removed; source work is preserved as deferred material. Do not reintroduce those blockers unless requested.
