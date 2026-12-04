# FPS movement prototype

> **Current behavior (save 30):** climbing, mantling and ledge grabbing are removed. **Space only jumps.** Approach the gold cable by the movement-lab tower on the right of spawn and press **E — Take zipline** to ride to the roof. C/Ctrl crouches; sprint + C/Ctrl slides. Miasma's original meshes/materials remain intact. Earlier climbing sections below are historical and superseded by this section.

Installed in **FPS SHOOTER**, place `126676433392842`, universe `10777933681`, on 2026-11-20. This directory preserves the editable Luau source separately from Studio. No changes were made to AlexNick. No gameplay publish or main-branch merge was performed.

## Play

Press Play in FPS SHOOTER, then click **CLICK TO PLAY / RESUME** in the center of the viewport. After opening the Roblox menu or switching away from Studio, close the menu and click that button again. Movement reads live keyboard state, and menu blocking reads GuiService.MenuIsOpen rather than relying on event latches.

| Input | Action |
|---|---|
| WASD / arrow keys | Move relative to FPS view |
| Mouse | First-person look |
| Hold Shift | Sprint |
| Hold C or Ctrl | Crouch; while running, enter slide |
| Space | Jump; at an eligible wall, climb/mantle to its top |
| Hold Space while moving toward a ledge | Retry mantle when in range |
| Escape | Roblox menu / release mouse |

Gamepad bindings are included (left stick move, right stick look, L3 sprint, B crouch, A jump), but were not playtested. Mobile movement is not complete; this prototype is PC-first.

Edit **ReplicatedStorage → HeroMovement → Settings → Attributes** before Play. `MaxClimbHeight` starts at **8 studs**, measured from the server's last grounded feet rather than the player's current airborne feet. Other values include WalkSpeed 16, SprintSpeed 27, CrouchSpeed 8, SlideStartSpeed 31, SlideMaxSpeed 43, SlideDuration 1.15, and MouseSensitivity 0.14. They are initial tunables, not approved final balance.

`UseExperienceConfig` is false by default. Settings attributes work locally without a published config. If explicitly enabled, the server can consume numeric live ConfigService keys named `Movement_<SettingName>`, with defaults on failure. No live configs/experiments were published in this setup.

## Architecture

- `shared/MovementConfig.luau`: defaults and configurable movement/camera values.
- `shared/MovementQuery.luau`: finite-input checks, grounded height, headroom, landing and swept mantle path queries.
- `client/MovementController.client.luau`: explicit FPS input/camera, local acceleration, coyote/buffer jump, steerable slope-aware slide, blended crouch height and additive poses. Independent of the default PlayerModule (it was absent in one observed play session). Local avatar body/accessories are hidden to prevent the FPS camera intersecting the head; other players remain visible. There is no weapon/arms viewmodel yet.
- `server/MovementServer.server.luau`: intent rate limiting, validated slide entry, server-calculated ledge endpoints, bounded mantle tween, crouch clearance, and broad speed/displacement sanity checks. The player still owns normal character physics: this is **not** complete production anti-cheat or full deterministic server movement.
- `default.project.json`: explicit Rojo source mapping. Rojo was not installed/run in this session. World geometry and generated avatars are not represented by this project file; save them in the place.
- `studio/BuildMovementCourse.luau`: one-time edit-time course creation. Refuses to overwrite an existing course.
- `studio/ValidateMovement.luau`: repeatable geometry integration checks using a temporary fixture. Removes its fixture afterward.
- `studio/DressMiasmaPrototype.luau`: reference-inspired editable gear on the generated candidate. Refuses duplicates.

Slide uses a horizontal-plane LinearVelocity constraint, preserving gravity and collisions. It is destroyed on slide exit, climbing, death, or respawn. Physics/camera movement are frame-rate-scaled. Crouch/slide poses are local additive Motor6D offsets on top of the default avatar animations, also evaluated for other players from server state attributes. The shared pose layer supports both Motor6D and AnimationConstraint joints.

Wall climbing is a short **ledge climb/mantle**, not unlimited wall running: it needs a valid top, an anchored wall/landing, a recent grounded baseline, a clear body route, and free landing/head space. Dynamic obstacles entering after validation are not fully handled yet.

## Course

`Workspace.HeroMovementCourse`: green 8-stud wall, red 12-stud wall, yellow 4-stud ledge, low-ceiling tunnel and downhill ramp. Lab objects are test geometry, not a production map. The labels describe the initial 8-stud cap; they do not automatically update when tuning it.

## Validation performed

All **10 geometry integration checks passed**: finite direction, non-vector/NaN rejection, accepting 8 studs, respecting a reduced 4-stud cap, rejecting 12 studs, blocked landing/ceiling rejection, moving-wall rejection, crouch retention under a roof and uncrouching in open space.

Actual Studio keyboard/physics checks: walking ≈16 studs/s; sprint ≈27; flat slide samples 28.28→20.23 with continuous decay; downhill slide increased ≈31.5→35.4 before leaving the slope; 8-stud mantle completed and unanchored safely; 12-stud wall never entered Climb; jumping returned to ground; crouch remained under the tunnel after key release and returned to Walk outside. Final play session had no console output errors. First-person visibility was visually checked after hiding the local body.

Mouse lock is active. Automated mouse injection did not produce a measurable yaw change, so actual mouse-look feel still needs a human test. No claim of Apex-equivalent feel, multiplayer latency validation, high-player-count performance, mobile QA or complete animation polish is made.

## Generated Miasma candidate

The native Studio avatar request initially timed out after 300 s, then delivered `Workspace.Miasma Prototype`. The body is rigged R15 with MeshParts and modern joint constraints. Its mask, goggles, four chest vials and two back tanks were added as separate welded prototype gear because generation omitted them. The original preview stands near spawn. A fitted copy now also serves as the playable StarterCharacter; see the playable setup below.

A native generated `Sliding` animation is preserved as `ReplicatedStorage.HeroMovement.AnimationPreviews.GeneratedSlide` (`rbxassetid://134389581518895`) and in `ServerStorage.RBX_ASSISTANT_ANIMGEN.sliding`. It is about 5.97 seconds with an R15+ hierarchy. Retiming, deformation and standard-R15 compatibility must be reviewed before use in the 1.15-second slide; it is not used by the movement controller.

The generated candidate is a visual experiment, not an approved replacement for the lineup or a decision to discard skins. Inspect face equipment fit, shoulders, tanks and limb deformation first. No Blender/Higgsfield or paid external generation service was invoked.

Save confirmation: FPS SHOOTER saved to Roblox Team Create as place version **7**. Edit mode restored. No publish to players performed.

Input recovery follow-up: saved as place version **9**. Fresh click-to-play and menu/resume movement were verified. Body yaw uses AlignOrientation rather than per-frame root CFrame writes. The Miasma candidate is explicitly labelled as a separate preview.

Movement ownership correction: final Humanoid:Move command is issued in a late render step (RenderPriority.Last+1) after Roblox's default controls. PreSimulation still performs physics/state work. Sprint and slide use the controller's own desiredMove. Regression verified that the panel blocks native WASD and captured WASD accelerates to stable 27 studs/s; slide entry/cleanup and jumping also checked.

## Jump momentum and fitted gear follow-up

Saved place version **12**. Air motion now preserves takeoff horizontal velocity through a temporary plane constraint, independent of Humanoid air braking. Walking jump (including releasing W) retains ~16 studs/s, sprinting jump ~27, and a tested slide-jump ~28.7. Vertical motion remains gravity-driven. Collision sweeps trim into-wall velocity. Air constraint is removed on landing, slide, mantle, death or respawn.

`studio/FitMiasmaGear.luau` is an idempotent edit-time fitting pass for the existing generated candidate. It corrects the generated torso-origin offset using the root centreline, moves the chest/back gear inward, adds mounts and temple straps, and safely rebuilds gear welds without moving the body. Front/back/profile visually inspected; centreline and weld checks pass. Run this after DressMiasmaPrototype when recreating the candidate's gear. The original preview remains preserved; playable copies were subsequently installed as described below.


## Playable heroes — current setup, save version 14

Press Play and click the capture button to spawn as Miasma. In Studio only, **V** toggles a third-person inspection camera; normal play stays first-person. Respawning restores Miasma and his gear and shows the capture button again. First-person arms/weapons are a later milestone.

- `shared/HeroRegistry.luau`: approved hero IDs, template names and animation IDs. Miasma is currently the only registered hero.
- `shared/HeroRig.luau`: validates the connected R15 joint graph, rejects scripts, prepares collision/mass/eye height and unanchors playable copies. Both Motor6D and AnimationConstraint rigs are supported.
- `server/HeroService.server.luau`: server-owned selection through `SelectedHero`, allowlisted templates and death recovery. No public selection remote or menu yet.
- `client/HeroAnimationController.client.luau`: shared state-based idle/walk/run/jump/fall/climb tracks with crossfades. Disables default Animate and stops its existing tracks. Crouch/slide use the movement controller's additive joint poses. These are placeholder animations, requiring a later polish/deformation review.
- `studio/InstallMiasmaPlayable.luau`: one-time template installer, refusing duplicate assets. It preserves the original preview and installs `ServerStorage.HeroCharacters.Miasma` plus `StarterPlayer.StarterCharacter`. Those models are saved in Studio, not serialized in this repo. Do not rerun the installer on this place.

For a future approved hero: supply a script-free R15 model with connected standard joints and welded, nonblocking gear; validate/prepare it with HeroRig; put it in ServerStorage.HeroCharacters; register its ID, template and compatible animation set. The existing movement, camera and animation systems then apply. Server-side `SelectedHero` selects a registered hero; never accept arbitrary client model or animation IDs. Changing the default additionally requires updating StarterCharacter to the chosen prepared template. This does not authorize adding unapproved heroes.

Rojo mappings include the shared hero scripts and preserve unknown scene instances. Rojo remains uninstalled/unrun; it does not recreate the generated model assets. Back up the place before any future sync.

Validation: live Miasma sprint 27 studs/s; airborne sprint momentum ~27 after W release; crouch knee transforms and lower hip height; slide state/constraint; death/respawn with gear, capture reset and one active idle track. Miasma's actual rig passed 8-stud ledge query and rejected 12 studs. Ten geometry integration checks passed. Template validation rejected missing limbs and embedded scripts; all 54 playable parts unanchored, original preview root anchored. Console clean. Live mantle verified by walking to the 8-stud wall: observed server Climb state, peak root Y 11.5687, stable landing Y 11.4487, root unanchored afterward. An earlier server test teleport was reverted by movement sanity checks; the successful test used normal movement. Multiplayer replication, animation polish and mouse feel still need dedicated validation.

## Current presentation and ledges — save version 21

The latest supervised changes supersede earlier “no FPS arms” notes. `HeroViewmodel.client.luau` now uses a complete client-only source-rig copy, rendering only the original arm meshes with original size and SurfaceAppearance. Hidden body parts preserve the generated shared skinning. The viewmodel copy's root PivotOffset is reset; the original hero is preserved. Opposing shoulder/elbow/wrist motion follows travel speed and blends between movement poses. Scripts, gear and motion forces are removed from the copy; physics/query/shadows are disabled. Death/respawn cleans and recreates it. The rejected block-glove prototype is removed.

`HeroPosture.luau` supplies absolute crouch/slide/hang poses and rig-specific foot-height compensation. Low ledges mantle directly on a jump attempt; higher ledges require an airborne grab, then a fresh Space press to pull up. C/Ctrl drops; HangTimeout defaults to 10 seconds. Server checks grounded baseline, height, wall stability, landing and path clearance. Client/server grounded baselines use raycasts. Ten geometry checks pass, with live low mantle/high hang/second-press/drop checks. Dedicated timeout and blocked-pull-up integration tests remain pending.

The actual hand mesh contains body-chain skinning but no independent finger bones. A read-only right-hand inspection counted 1904 vertices and 7 bones. No finger skin weights were edited. Proper gripping requires new finger chains/weights on a separate copy, deformation review and authored poses; attaching empty Bone objects alone is insufficient. Procedural movement is not final AAA animation approval.

Research informing the approach:
- Epic's [FPS character guide](https://dev.epicgames.com/documentation/en-us/unreal-engine/implementing-your-character-in-unreal-engine) describes separate first-person and world character meshes. Its engine-specific rendering implementation is not assumed to exist in Roblox.
- Blizzard's [First Person Animation of Overwatch](https://gdcvault.com/play/1024319/Animation-Bootcamp-The-First-Person) describes preserving hero personality in first-person animation. Consulted the session overview, not a claim of watching the full talk.
- Roblox [EditableMesh](https://create.roblox.com/docs/reference/engine/classes/EditableMesh) documents bone hierarchy and vertex weights; [AnimationConstraint](https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint) documents the generated rig joint API.

### Relaxed unarmed locomotion — save version 22

At rest, the original arm meshes hang down outside the FPS frame. During walking, opposing shoulder/elbow motion briefly brings each hand into the lower screen edge; sprinting has stronger, faster swing. Stopping smoothly lowers them again. No mesh, texture or proportion replacement. Live projected-hand checks verified intermittent entry on walk/run and below-frame idle/stop; user feel review remains pending.


## Current zipline and posture architecture

- `server/ZiplineService.luau` + `ZiplineServer.server.luau`: authored routes under Workspace.HeroZiplines. Each route is a Model with anchored `Start`, `End` and `Exit` BaseParts. Exit.Position marks the standing surface, not the character root. The service adds an E / gamepad X ProximityPrompt to Start (touch prompt uses Roblox's native UI). Default range 7 studs and ascent speed 24 studs/s; adjust HeroMovement.Settings attributes. No arbitrary client destinations or paid services.
- Validates player health, proximity, approach visibility, static endpoints, supported landing, and swept body clearance before riding. Server anchors only during the ride, checks the route and obstacles each heartbeat, enforces a 20-second fail-safe, and releases on completion, death or route removal/change. Route/obstacle aborts release at the last clear position; there is no automatic rescue platform. Exits on flat static roofs are the current tested use case.
- `studio/BuildZiplineLab.luau`: one isolated 30-stud test tower and gold vertical cable. The start is (35,6,-18), exit surface is (43,30.05,-18). The tower is test geometry, not an approved production building. Future buildings need their own positioned route markers and clearance review. Model assets/route geometry remain in the saved place; Rojo only maps source.
- All climb/hang client requests, server handlers and Query helpers removed; Humanoid native climbing disabled client/server. Removed obsolete climb tuning, HUD hints and animation selection. Static course walls remain for collision tests.
- `HeroPosture.luau`: athletic crouch with pelvis back, chest forward and level head; lower seated slide with leading leg extended and other leg folded. Absolute poses blend onto the generated rig and compensate foot height. Crouch gait uses a speed-driven cycle. This remains procedural, not a mocap library or a complete terrain foot-IK system.
- Slide entry adds 2 studs/s rather than forcing a fixed start speed. Steering reduced to .9. Direction follows travel independently from mouse look. Ground checks use geometry; a .35-second entry allowance accounts for the hips lowering so slides do not cancel immediately. Friction, slope response, gravity, slide-jump momentum, low-ceiling stand checks and cleanup remain.
- FPS camera drops smoothly for crouch/slide. Original viewmodel meshes retained; copied Humanoid replaced by AnimationController to isolate cosmetic rig physics/scaling, and hidden copies detach from the camera during inspection. Crouch idle arms stay down.

Validation: 10 updated geometry/config/posture checks pass. Native prompt appeared in range; E carried Miasma to root Y ~33.449 on the 30-stud roof, returned Walk and unanchored. Distant request rejected; blocked route rejected; death during ascent released the root. Retired Climb request left Walk; native Climbing state disabled. Slide still active on both client/server after .45 seconds, with lead/trailing foot positions distinct. Side-view body and FPS camera inspected. Final console clean; one earlier session had transient SSL animation fetch failures. Some inspection captures showed missing skinned body rendering with the old camera Humanoid copy; isolated-world capture succeeded, and the cosmetic copy now uses AnimationController and detaches when hidden. Broader multiplayer/latency and repeated render validation remain pending.

Research: Epic's [Game Animation Sample](https://dev.epicgames.com/documentation/en-us/unreal-engine/game-animation-sample-project-in-unreal-engine) demonstrates authored/mocap animation coverage, blending and leg IK; EA's [Apex beginner guide](https://help.ea.com/en/articles/apex-legends/how-to-play/) identifies downhill sliding as a traversal tool. These inform the direction; Unreal animation assets/code were not imported, and no claim of equivalent AAA quality is made. Further polish needs reviewed motion clips and actual foot-contact IK, not just camera lowering.


### One-hand zipline and compact slide arms — save version 30

`HeroPosture.armTargets` is shared by the full-body and FPS rigs. Zipline ascent uses the right hand at the cable, bent right elbow outside the face/sightline, and relaxed left arm down. `ZiplinePhase` distinguishes Attach/Ascend/Exit; the right arm lowers during dismount. The route positions the rider .65 studs behind the cable (ZiplineStandoff), rather than through its centre. The grip pose is fitted to Miasma at the default 2.4-stud ride offset and .65 standoff; retune/revalidate if those dimensions or hero proportions change.

Slide arms now fold close to the ribs/abdomen with asymmetric ~125°/115° elbow flexion, replacing the forward-reaching pose. Transitions stay blended. Original hero meshes, skin weights and materials are unchanged; independent finger curl remains unfinished.

For the zipline only, FPS arms use the world rider orientation so camera look cannot pull the hand off the cable. A uniform .6 camera-copy perspective scale pivots around the same grip point to reduce camera obstruction; the free arm and shoulder are cropped from FPS rendering. World-character geometry is untouched. Normal viewmodel scale restores after the ride, verified against the original hand size. Walking/running rest/swing behavior remains unchanged.

Validation: 14 geometry/pose checks pass, including grip/end-effector fit, free-arm lowering, release pose and compact slide hands. Live default-speed E ride: body horizontal grip error ~.0134 studs, right FPS hand visible and free FPS arm hidden; arrived/unanchored with phase cleared and normal viewmodel scale restored. Live slide body elbows ~124.8°/114.8°, FPS right elbow ~125°, original hand MeshId unchanged. World and FPS screenshots reviewed. Final console clean; an earlier inspection run had transient Roblox SSL animation fetch failures. Temporary slower inspection speed/spawn fixtures were playtest-only and removed. Animation quality still requires user visual approval; this is not a claim of a finished AAA motion library.
