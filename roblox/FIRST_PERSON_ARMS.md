# Shared first-person arms

The user approved the structure observed in `/Users/osafokenneth/Downloads/restt.rbxl` (Roblox-style Blaster template): a small camera rig, simple rigid arm ends, independent full-body animation, and item actions that coordinate props and arms. The reference file was inspected and playtested; its assets, scripts and animation IDs were not imported into this project.

## Runtime

`HeroViewmodel.client.luau` creates `HeroFirstPersonArms`: an anchored root, two Motor6D arm parts, two sleeve-color sections and two accent strips (seven BaseParts total). No character clone, humanoid, skin weights, fingers, gloves or elbow IK. An AnimationController/Animator is available for later authored clips. Current motion remains deterministic procedural presentation: existing weapon reload phases and item contacts supply the arm ends; a camera-relative rear anchor establishes sleeve direction. Cosmetic frames are evaluated after weapon/item rendering, eliminating the previous simulation delay and hand-to-gun reload feedback loop.

`WeaponController` remains responsible for weapon framing, ADS, magazines, fire/reload phases and contact targets. `HandActions` renders generated items and exposes contacts from `FirstPersonItemPoses`, independent of world `HoldingPoses`. Arm ends follow the same-frame contacts; arms hide in scopes, menus and inventory, and detach/clear on respawn. Gameplay, server validation and balance are unchanged.

## Adding another hero

1. Add its normal validated world template and HeroRegistry entry.
2. Set that entry's `FirstPersonStyle` to a style key in `HeroArmStyles`.
3. Define Width, Length, EndColor, SleeveColor, AccentColor and AccentAt for that style.
4. Reuse the existing weapon and item contacts/actions. Do not duplicate controller scripts or use world body proportions as first-person camera proportions.
5. Review all equipment in first person, then separately review that hero's full-body poses from front/side.

Unknown hero IDs use the neutral Default style. Miasma uses yellow sleeves and dark arm ends. This is a color/proportion skin interface; arbitrary custom robotic mesh adapters and bespoke hero animations are future work, not completed features.

## World character and migration

The rounded mitten cosmetics were removed from active templates; their generated sources and prior backups remain archived. Existing original world hand meshes and joint rig are retained. The full-body CharacterHolding pipeline is separate, with a teardown guard for missing root/torso/hands. This milestone does not replace third-person handling with the camera rig or claim final third-person pose quality.

## Validation

Play-only fixtures are in `tests/TemplateArmFixture.server.luau` and `tests/TemplateArmQA.client.luau`, excluded from the Rojo mapping. Active roster cycling observed all 13 IDs. A sample run recorded 2,909 frames, zero contact/collision/hand-mesh failures and maximum arm-end error 0.000002417 studs. Reviewed rifle, 2x ADS, shield-cell, health-pack and grenade screenshots; 6x scope hid both arms; native grenade release cleared its held prop. Unknown hero style and return to Miasma rebuilt correctly. Respawn rebuilt one rig with no stale item; a discovered world teardown race was guarded and retested. These checks establish integration, not final art approval or comprehensive multiplayer performance validation. Supply durations/inventory changes in QA were Play-only.
