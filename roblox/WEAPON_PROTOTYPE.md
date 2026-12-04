# FPS weapon prototype (21 guns)

FPS SHOOTER (126676433392842). Current scope includes the selected twenty imported guns and SR_A Longwatch. Historical save/version and validation notes below describe their dated milestones.

## Controls

| Action | Input |
|---|---|
| Loot gun, ammo or compatible attachment | F |
| Select weapon slot | 1 / 2 |
| Switch slots / draw | Tap X |
| Stow weapon | Hold X for .45 seconds |
| Fire / automatic fire where configured | LMB |
| Aim through sights | Hold RMB |
| Reload | R |
| Strafe / move | A / D / WASD |
| Forward sprint | Shift + forward |
| Crouch / sprint-slide | C or Ctrl |
| Jump | Space |
| Zipline | E near authored cable |

Players start unarmed. Gun pickups have empty magazines; collect the matching ammo and press R. Reserves are shared by ammo type across both guns, capped at 300 per type. A third gun replaces the selected slot and drops its previous gun with magazine and attachments. Attachments equip to the selected compatible gun; replaced attachments drop, incompatible ones remain available. Lab fixtures respawn after 35 seconds. Dropped items do not respawn and expire after 180 seconds.

## Prototype weapon tuning

Values are editable defaults, not approved final balance. Tuning attributes under ReplicatedStorage.HeroWeapons.Tuning are read at server startup.

| Gun | Type | Ammo | Body damage | RPM | Magazine | Reload seconds |
|---|---|---|---:|---:|---:|---:|
| AR_L | Rifle | Energy | 22 | 600 | 28 | 2.2 |
| AR_M | Rifle | Heavy | 25 | 480 | 24 | 2.5 |
| AR_N | Rifle | Energy | 27 | 420 | 22 | 2.4 |
| AR_O | Rifle | Light | 20 | 660 | 30 | 2.1 |
| AR_P | Rifle | Heavy | 29 | 360 | 20 | 2.6 |
| SMG_F | SMG | Light | 14 | 840 | 30 | 1.8 |
| SMG_G | SMG | Energy | 16 | 780 | 28 | 1.9 |
| SMG_H | SMG | Heavy | 17 | 660 | 26 | 2.1 |
| SMG_I | SMG | Light | 15 | 900 | 32 | 1.7 |
| SMG_J | SMG | Energy | 19 | 600 | 24 | 2 |
| Pistol_F | Pistol | Light | 24 | 360 | 16 | 1.4 |
| Pistol_G | Pistol | Light | 26 | 330 | 15 | 1.5 |
| Pistol_H | Pistol | Heavy | 28 | 300 | 14 | 1.6 |
| Pistol_I | Pistol | Energy | 30 | 280 | 14 | 1.6 |
| Pistol_J | Pistol | Light | 32 | 260 | 12 | 1.5 |
| Pistol_K | Pistol | Heavy | 34 | 240 | 12 | 1.7 |
| Pistol_L | Pistol | Energy | 36 | 220 | 11 | 1.7 |
| Pistol_M | Pistol | Heavy | 38 | 200 | 10 | 1.8 |
| Pistol_N | Pistol | Energy | 40 | 180 | 10 | 1.8 |
| Pistol_O | Pistol | Heavy | 42 | 160 | 9 | 1.9 |
| SR_A Longwatch | Sniper | Heavy | 80 | 50 | 5 | 3 |

Headshots multiply damage by 1.5. Damage falls off toward 55% beyond half effective range. Settled ADS has no random dispersion: recoil moves the real view direction. Hip fire retains server-generated spread with movement/air/crouch modifiers. A server-validated camera aim ray chooses the point; an independently checked head-to-muzzle and muzzle-to-point path prevents shooting through cover.

## Attachments

| Loot | Effect | Compatibility |
|---|---|---|
| 1x optic | Clear aiming reference; tighter spread during ADS transition | All twenty imported guns |
| 2x optic | 2x optical zoom, tighter transition spread, +15% effective range | AR_L–P; SMG_G/J |
| 4x optic | 4x optical zoom, tighter transition spread, +35% effective range | AR_N/P |
| 6x sniper scope | 6x optical zoom, tighter transition spread, +50% effective range | SR_A only |
| Suppressor | Quieter report, reduced flash/tracer, 10% less recoil/spread | All selected guns |
| Muzzle brake | 35% less recoil, 5% tighter spread | All selected guns |
| Vertical grip | 25% less recoil, 30% tighter spread/sway | Rifles / SMGs |

Base ADS FOV is 65 degrees; perspective-correct 2x/4x magnification produces about 35.34/18.10 degrees. Sight markers align to the view centre. The liked 1x/2x source geometry is preserved. New tubular 4x/6x optics use a circular ADS mask. One generated sniper was specifically authorized; further generation requires separate authorization.

## Feedback refinement

- World weapon WeaponHold.Part0 is RightHand; the shared palm offset aligns the gun grip. The right-arm goal is independent of the gun to avoid an IK feedback loop; the support arm follows its fore-end. The cosmetic FPS rig remains camera-driven with the original Miasma meshes/materials. Finger geometry is not newly rigged.
- Camera gun transforms and authoritative shot muzzle transforms share WeaponHandling. Long guns, optics and suppressors use their own marker positions. Fully settled ADS is deterministic; camera recoil affects actual shot direction.
- A spherecast checks wall clearance. The gun lowers near obstruction; if lowered mesh bounds still cross the wall plane, it is hidden instead of ghosting through it. Hands and magazine respect the same visibility. Firing/ADS is blocked locally while obstructed, with server-side cover checks as well.
- Walk/strafe 18, sprint 28, ADS strafe 15.48 studs/s. Stronger grounded acceleration, braking and reversal; normalized diagonals; forward-only sprint. Air momentum preserved with modestly increased air control. Sideways hip/waist posing and reduced camera bob/roll improve readability. Config and Settings attributes remain editable.

## Verification and limits

98 inventory checks; 259 inventory/fire-service regression checks; 600 actual service accuracy/hand-weld assertions across all 20 guns; 1,481 shared geometry/dynamics checks covering 70 presentation variants and 630 angle/distance cases; 14 existing movement/posture regressions.

The rendered 70-case observer measured sight error below 0.035 pixels, right palm error below 0.000002 studs and support palm error below 0.151 studs; original glove MeshIds matched. Actual service hit-line error was below 0.00004 studs in the controlled tests. Native ADS click measured zero pixel error at its captured sight centre. A close-wall LMB test consumed no ammo and exposed no penetrating meshes; backing away restored 13 visible meshes and centred ADS.

Native movement traces: forward, sideways and diagonal peak 18; ADS sideways 15.48; sprint/jump horizontal peak 28 with vertical peak about 49.5; slide entered near 29.8. One A/D reversal measured about 66 ms in this local Studio run. This is not a latency/device benchmark or a comparison proving superiority to another game.

Final console clean; temporary test Scripts, ACK RemoteEvent and walls existed only in Play and were removed by stopping. Reports: docs/imports/feedback-*.json. Muzzle texture and audio attribution: docs/imports/weapon-effects-provenance.md.

Procedural hands/reload remain a prototype, not authored AAA animation. Individual finger closure, exhaustive visual art review, world aim-pitch presentation and real multiplayer/latency tests remain polish/validation work. Imported source package updates can overwrite this place's repairs. No paid services, installs, generation, game publishing or automatic merges occurred. Local code/doc changes remain uncommitted alongside prior work.

## Visible grip correction (2026-11-25, saved version 66)

WeaponHandling.contact/handFrame uses the generated glove's GripAttachment, including its diagonal bind orientation. Body targets use shoulder midpoint; UpperTorso's mesh origin is offset. WeaponVisual chooses the real separate pistol grip when available and classifies support poses. World gun presentation scale .8 is applied after computing the shared authoritative FPS markers. FPS arms use .55 camera-only scale and a forward root; gun scale remains .65. Gameplay collision/body proportions remain unchanged.

WeaponHandPose switches original gloves to two baked closed variants only while holding a weapon. Original materials and UVs are retained. It restores original relaxed MeshContent outside weapon holding. It uses no runtime EditableMesh API. This is a static curl variant, not independent finger rigging. New heroes need their own validated glove poses; the current variants explicitly match Miasma's original mesh IDs.

Rebuild exports with `python3 tools/weapon_import/bake_glove_grips.py`. Project-owned mesh samples are in references/miasma-glove-source.json.gz; generated GLBs go to ignored asset-imports/. Asset IDs/provenance are in docs/imports/glove-grip-assets.json. In a reconstructed Studio place, run studio/BuildGloveGripPoses.luau after the Miasma source rig exists. Rojo preserves these native assets through $ignoreUnknownInstances. No new upload is required for reconstruction.

Validation and limits: docs/imports/grip-validation-summary.json. Earlier numeric passes did not imply user visual approval. Final local functional checks passed; visual acceptance, bespoke animation, finger articulation and remote-client validation remain pending.

## Continuation review — 2026-11-25

Re-ran existing inventory and feedback-rule suites in the Server Play DataModel: 110 and 549 assertions passed, respectively, covering 21 weapons. Temporary test modules were destroyed and Studio returned to Edit. No gameplay code or assets changed. A supplementary service-definition probe failed because its required service table had no SR_A definition in that execution context; runtime cadence was not established by this probe.

Live Edit metadata reported placeVersion 55, while the previous handoff records 66; the discrepancy is unresolved and no save was made during this review. The integrated sniper magazine and bespoke bolt/reload animation remain unfinished. Remote-client validation and human visual/feel acceptance remain pending.

## Current framing and reload balance — 2026-11-27

The active roster is thirteen guns: the retained nine IDs plus SG_PUMP, SG_AUTO, EN_HEAT and EN_BURST. Archived IDs are not restored to loot. The latest user reference calls for visible original gloves/forearms entering from below the viewport, with shoulders outside the view. Camera-only fabric sleeve continuations join the original cuff interiors to the lower frame; source character meshes, UVs and materials are unchanged. Gun silhouette fitting keeps high stocks below the hip sight line and at least one stud ahead of the camera; ADS uses the original shared aim markers.

Per-gun support contacts live in WeaponFit. Arm fitting checks both maximum reach and minimum elbow folding distance, using camera-relative elbow directions. These remain procedural first-person poses, not authored finger/weapon animation clips.

| Weapon | Full reload seconds | Action |
|---|---:|---|
| SMG_F | 1.25 | Magazine |
| SMG_H | 1.45 | Internal feed |
| AR_O | 1.55 | Internal feed |
| Pistol_G | 1.70 | Paired magazines |
| AR_L | 1.75 | Energy cell |
| AR_N | 1.90 | Energy cell |
| AR_P | 1.95 | Magazine |
| AR_M | 2.05 | Magazine |
| SG_AUTO | 2.15 | Magazine |
| EN_BURST | 2.15 | Energy cell |
| SR_A | 2.45 | Internal feed/bolt gesture |
| SG_PUMP | 2.47 empty | Shell feed; .55 + .32 per missing shell |
| EN_HEAT | No magazine reload | Consumes Energy reserve; release to cool |

Reloads have visible gun presentation, off-hand manipulation, magazine travel or feed props, and deterministic return to rest. Shell-feed duration is calculated on the server from the number of rounds actually available to load. Ammunition is transferred only on successful completion; cancellation preserves the reserve. Numeric values are provisional balance.

Strafing retains equal 18-stud forward/lateral speed (15.48 ADS), normalized diagonals and existing jump/slide mechanics. Ground acceleration/deceleration/counterstrafe rates are 160/220/260; low-frame-rate integration now accepts up to .10 seconds. Camera lean follows actual lateral velocity. Mixamo is deferred at the user's request.
