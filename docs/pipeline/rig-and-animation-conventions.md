# Rig and Animation Conventions — Proposal

Status: **PROPOSAL, PENDING USER APPROVAL.** Nothing in this document is an approved decision. It exists so the user can review and approve (or redirect) the conventions before any Blender rigging work begins, per `MASTER_PLAN.md` pipeline step 2. No ability numbers, timings, or final art changes are implied here.

Scope: establishes a single shared "master humanoid rig" definition intended to be reused across all human-form heroes (Vanguard, Tracker, Miasma, Bastion, Pulse, Echo, Rift), with Miasma as the first vertical slice per `DECISIONS.md`. Vector is called out separately because it is a robot and likely needs a distinct skeleton (see Section 1).

---

## 1. Scope boundary and open dependencies

This document's conventions — terminology, naming, rest-pose/scale methodology, attachment vocabulary, clip naming — are drafted camera-agnostically and can be reviewed/approved on their own. Per `COLLABORATION.md` ("decide camera and rig requirements before authorizing dependent asset production; camera-agnostic proposals may continue"), the distinction is:

- **Not blocked:** approving this document's conventions in the abstract.
- **Blocked until the camera decision (first-person vs third-person vs hybrid) is made:** actually building the rig and any dependent asset production (Section 9's locomotion set, Miasma's modeling/rigging pass). The camera model determines whether a separate first-person arms/weapon rig variant is needed, how much head/neck/spine articulation and look-IK fidelity the body rig requires, and whether a camera-coupled visual effect (Section 6) needs to be designed alongside the body rig. There is no camera-agnostic version of "build the final rig" — only of "agree on naming/pose/attachment conventions."

Other open dependencies:

1. **Vector's skeleton** — Vector is a mobility-scout robot, not standard human proportions. It likely cannot share the master humanoid rig's bone count/proportions directly. Options to resolve later: (a) a divergent robot skeleton with its own convention doc, or (b) a "stretched/relinked" variant of the master rig if Vector's final design keeps roughly humanoid proportions with robotic accessory pieces. Vector is **out of scope** until the user approves Vector's final silhouette.
2. **Final hero proportions** — this proposal assumes "chunky, readable, stylized" proportions consistent with `references/character-lineup.png`, but exact per-hero sizing (e.g., Bastion's bulk vs Rift's leanness) is not yet modeled. See Section 5 for how proportion variance should be validated rather than assumed.

---

## 2. Terminology (to avoid conflating distinct Roblox concepts)

- **R15 body parts**: the `BasePart` instances in Roblox's stock humanoid hierarchy (`HumanoidRootPart`, `LowerTorso`, `UpperTorso`, `Head`, arm/leg segments). These are rigid pieces, not a deforming skin.
- **Motor6D joints**: rigid joint objects that connect two `BasePart`s (e.g., connecting `UpperTorso` to `LeftUpperArm`) and are rotated by `Animator`/`Humanoid` playback. Used by both R15 and traditional custom "Motor6D rigs." A Motor6D joint does not deform a mesh — it rotates one rigid part relative to another.
- **Deforming/skinning bones**: `Bone` instances arranged in a bone hierarchy that drive smooth vertex deformation of a `SkinnedMeshPart` (or mesh region), independent of `BasePart` segmentation and independent of Motor6D. Roblox Studio supports importing a skinned mesh with its bone hierarchy and animating those bones directly with the standard `Animator`/`KeyframeSequence` pipeline — this does **not** require Motor6D joints and does **not** require a custom Luau retargeting layer to play back. A custom-named bone hierarchy is a first-class, natively supported Roblox rig type, not an unsupported format that needs conversion.

A custom skeleton (arbitrary bone names/count) only needs a custom retargeting/translation layer if it must also drive, or be driven by, an R15/Motor6D rig (a hybrid). If a hero is built purely as a Bone-driven `SkinnedMeshPart` from authoring through in-game playback, no retargeter is required.

---

## 3. Rig approach options

### Option A — R15 BaseParts + Motor6D (rigid segmented rig)
Build the master rig on Roblox's stock R15 `BasePart` hierarchy, connected by Motor6D joints, using Roblox's native Animation Editor / `KeyframeSequence` pipeline. Each rigid part can carry its own mesh (including its own small internal bones for part-local detail), but the body only bends at the fifteen rigid joints — there is no smooth cross-joint deformation.

**Pros**
- Directly compatible with Roblox's built-in `Animator`, `Humanoid`, and default R15 placeholder animations.
- Avoids building any custom import/animation-playback pipeline; animations authored in Blender and exported as R15 `KeyframeSequence`s load with minimal glue code.
- Mature, well-documented community tooling (Blender-to-Roblox R15 exporters, Moon Animator) reduces pipeline risk for a small team.
- Segmented rigid joints are a reasonable fit for a stylized, chunky look (acceptable visual pinching at joints is common in this style), pending the deformation check in Section 5.

**Cons**
- No smooth skin deformation across joints — only rigid rotation at fixed pivots. Larger shoulder pauldrons, bulky tanks, or soft-body-looking silhouettes need extra accessory parts layered on, not true deformation.
- Extending beyond fifteen standard joints (extra spine bend, clavicle roll) is not supported without non-standard accessory rigging.

### Option B — Custom skeleton with native Bone-driven skinning
Build a fully custom Blender armature (arbitrary bone count/naming, true smooth-skinned mesh deformation, extra joints such as spine segments, clavicles, bend-correction bones), export the skinned mesh with its bone hierarchy, and import it into Studio as one or more `SkinnedMeshPart`s with their `Bone` hierarchy. Animate directly with Roblox's standard `Animator`/`KeyframeSequence` pipeline targeting bones — no Motor6D, and no custom Luau retargeter required for basic playback.

**Pros**
- Smooth, continuous deformation at joints; full control over bone count and placement for stylized anatomy, non-uniform proportions, or eventual robot (Vector) needs.
- No fixed fifteen-joint ceiling; can add bend-correction or extra spine bones where the art needs them.

**Cons**
- The Blender→Roblox skinned-mesh export/import workflow is less mature and far less documented in the Roblox community than the R15 Motor6D workflow (fewer tutorials, fewer tested exporters, open questions around skinning-method compatibility such as linear vs dual-quaternion blending surviving export).
- Native Roblox Animation Editor and most community animation tooling assume R15/Motor6D conventions, so tooling support drops for a from-scratch bone rig.
- Multi-part/multi-SkinnedMeshPart performance at scale (many heroes, many bones) has not been profiled.
- More upfront validation needed before any animation work is usable in-game, even though no custom retargeter code is strictly required.

### Recommendation (non-binding, pending approval)
Given Phase 1 is explicitly a proof-of-concept vertical slice (Miasma) under time/tooling constraints, and `MASTER_PLAN.md`'s quality gates emphasize "successful Roblox import" and "no blocking script errors" early, **Option A is the lower-risk starting point**. This is a recommendation only.

If Option A is approved now and a hero or feature later needs Option B's deformation quality (e.g., Vector, or higher-fidelity cloth), that migration should be treated as a reauthoring pass with its own validation, not an automatic conversion: Options A and B differ in hierarchy, joint/bone orientation conventions, and bind-pose transforms, so matching segment names across the two systems (Section 4) reduces translation friction but does not guarantee that existing animation data maps 1:1 or ports without re-timing/re-posing work.

---

## 4. Hierarchy and naming

### Option A: BaseParts and Motor6D joint names (proposed, pending validation against the actual default R15 rig in Studio)
```
HumanoidRootPart
└─ LowerTorso            (joint "Root")
   └─ UpperTorso          (joint "Waist")
      ├─ Head              (joint "Neck")
      ├─ LeftUpperArm       (joint "LeftShoulder")
      │  └─ LeftLowerArm     (joint "LeftElbow")
      │     └─ LeftHand       (joint "LeftWrist")
      ├─ RightUpperArm      (joint "RightShoulder")
      │  └─ RightLowerArm    (joint "RightElbow")
      │     └─ RightHand      (joint "RightWrist")
      ├─ LeftUpperLeg       (joint "LeftHip")
      │  └─ LeftLowerLeg      (joint "LeftKnee")
      │     └─ LeftFoot         (joint "LeftAnkle")
      └─ RightUpperLeg      (joint "RightHip")
         └─ RightLowerLeg     (joint "RightKnee")
            └─ RightFoot         (joint "RightAnkle")
```
Part names reuse R15's canonical names exactly. Joint names are the proposed Motor6D object names; both must be confirmed against an actual R15 rig instance pulled from Studio before being treated as final (see Section 5 — no values here are asserted as verified facts).

### Option B: Bone hierarchy (proposed, distinct from the above)
If Option B is approved, propose a bone hierarchy that mirrors the same body segments but is explicitly a different kind of object (bones, not parts, not joints):
```
Root
└─ Pelvis
   └─ Spine1 → Spine2 → Chest
      ├─ Neck → Head
      ├─ Clavicle_L → UpperArm_L → Forearm_L → Hand_L
      ├─ Clavicle_R → UpperArm_R → Forearm_R → Hand_R
      ├─ Thigh_L → Shin_L → Foot_L
      └─ Thigh_R → Shin_R → Foot_R
```
Note the extra `Spine1/Spine2/Chest` and `Clavicle_L/R` bones that Option A's fifteen-part hierarchy does not have — this is one of Option B's deformation advantages, not something that can be 1:1 mapped back onto Option A.

**Compatibility caveat:** reusing analogous names between Option A and Option B (or renaming Option B's bones to match Option A's part names) only reduces translation friction when authoring. It does not by itself guarantee that an animation clip plays correctly across the two systems. Compatibility additionally depends on hierarchy depth/parenting order, joint or bone local-axis orientation conventions, bind-pose transforms, and proportions matching between the source and target rig. Any future migration between options should be budgeted as a reauthoring/retiming pass with visual validation, not assumed to be automatic.

---

## 5. Rest pose, reference rig, scale, and required validation

No specific rest-pose angle or stud height is asserted here as a known fact; the following is a proposed *process* for arriving at and validating those numbers, not the numbers themselves.

- **Reference rig:** before finalizing any bind-pose angle or height number, pull an actual default R15 rig from Studio's Rig Builder as the ground-truth reference and measure it directly (joint positions, default pose, default height in studs). Do not carry forward assumed figures from outside documentation.
- **Proposed bind pose for Blender authoring:** a relaxed near-A-pose (arms lowered close to the body with a small abduction angle) rather than a full horizontal T-pose, because it is closer to common default-rig conventions and reduces shoulder-deformation artifacts at rest — but the exact angle is **pending validation** against the reference rig pulled above, not a stated standard.
- **Axis orientation:** propose Blender's Z-up / -Y-forward authoring space, converted on export to Roblox's Y-up / -Z-forward convention via a documented, scripted step (not manual per-asset correction). For Option B in particular, per-bone local-axis orientation must be verified to survive export/import, since axis errors there cause visible skew that rigid Motor6D joints would mask but skinned bones will not.
- **Blender-to-stud conversion:** propose a single documented unit-scale constant inside the Blender export script (e.g., "1 Blender meter = N studs"), rather than relying on default FBX/OBJ unit assumptions. The exact value of N is **pending** a validation import of a known-dimension reference block into Studio to confirm a correct round-trip, not decided here.
- **Height vs. bulk:** uniform scaling of one base rig cannot independently satisfy both a hero's target height and target bulk (girth, limb thickness, clearance for mask/tank gear) — those are two different proportion axes. Propose per-hero non-uniform scaling (independent axis or per-bone scale adjustments) plus manual proportion sculpting, rather than deriving a hero's full proportions from a single scale multiplier.
- **Required validation gates before any hero's rig is considered final** (none performed yet — these are proposed pipeline checks, not completed results):
  1. Deformation check across a representative range of poses (arm raise, crouch, slide extremes) for visible pinching/stretching at joints.
  2. Foot-contact/ground-plane check so feet neither clip through nor float above the floor across the proportion range used for different heroes.
  3. Gear-clearance check so modular attachments (mask, tanks, and future hero-specific gear) don't interpenetrate the body mesh across that same proportion range.

---

## 6. Root motion and the movement/animation boundary

Proposed animation-authoring convention only — this section does not decide movement architecture:

- Locomotion clips (`loco_walk_*`, `loco_sprint_*`, `loco_crouch_*`, `loco_slide`, `loco_mantle`) are authored **in-place**, with no baked root translation. The intent is that whatever displacement the player sees is controlled by the movement system, not baked into the clip, so animation and server-authoritative movement don't fight over position.
- This is an authoring convention, not an implementation decision. Whether `HumanoidRootPart` is moved kinematically every frame, through Roblox's `Humanoid`/`CharacterController`, through physics-based movement, or some other mechanism — and how client prediction and server reconciliation are structured — are movement-architecture decisions that belong to the Phase 2 movement controller design, not to this rig/animation document.
- **Mantle is a visual presentation only.** The mantle clip must not be able to move the character and must not be treated as authorization for a mantle action. The movement/ability system remains solely responsible for validating whether a mantle is legal (reachable surface, cooldown, etc.) and for performing any resulting displacement; the animation plays to match the already-validated outcome, never the reverse.
- **Camera bob is a separate concern.** If a later camera decision wants subtle footstep-synced camera motion (e.g., first-person view bob), that should be implemented as a separate client-side visual camera effect layered on top of the animation/movement system — not as root motion baked into a locomotion clip, and not as anything that moves the character's actual simulated position.

---

## 7. Attachment points for modular gear

Miasma's design requires a modular respirator mask and chemical tanks (`MASTER_PLAN.md` asset pipeline step 3); other heroes will need comparable modular attachment slots, so the master rig should define a small reusable set of attachment points rather than one-off bolt-ons per hero.

**General orientation convention:** unless noted otherwise, an attachment's local forward (+Z) points away from the body surface along the outward normal at that location, and local up (+Y) follows the parent part's up axis — so a modular gear mesh can be authored once with a consistent default facing and reused across attachment points of the same type. For paired Left/Right attachments, the Right-side orientation is the mirror of the Left-side orientation across the character's local X axis, rather than independently authored, so a single canister/gauntlet mesh can be reused on both sides without a separate mirrored model.

| Attachment name | Parent part | Purpose |
|---|---|---|
| `HeadMaskAttachment` | `Head` | Respirator/mask pieces (Miasma), goggles, visors |
| `HeadGearTopAttachment` | `Head` | Helmets, hats, antennae |
| `BackTankLeftAttachment` | `UpperTorso` | Left chemical canister (Miasma); also reusable for Pulse's drone pack or Bastion's shield generator mount |
| `BackTankRightAttachment` | `UpperTorso` | Right chemical canister (Miasma); mirrors `BackTankLeftAttachment` per the general orientation convention above |
| `UpperTorsoFrontAttachment` / `UpperTorsoBackAttachment` | `UpperTorso` | Chest rigs, capes, other back-mounted gear |
| `WaistAttachment` (reuse R15 `WaistFrontAttachment`/`WaistBackAttachment`) | `LowerTorso` | Belts, pouches, holsters |
| `LeftGripAttachment` / `RightGripAttachment` (reuse R15 names) | `LeftHand` / `RightHand` | Held weapons/tools |
| `LeftForearmAttachment` / `RightForearmAttachment` | `LeftLowerArm` / `RightLowerArm` | Bracers, gauntlet gadgets (e.g., Vector's or Tracker's gear) |

Exact per-hero gear-to-attachment mapping is not decided; this table only proposes a shared vocabulary of slots so modular accessory meshes can be authored once per slot type and adjusted across heroes, consistent with `MASTER_PLAN.md`'s "modular mask, canisters and clothing" goal for Miasma.

---

## 8. Animation clip naming

Proposed naming scheme: `loco_<clipname>` for shared locomotion, `ability_<hero>_<abilityslot>_<clipname>` for hero-specific ability animations, `combat_<clipname>` for shared weapon-handling animations (fire, reload, equip), e.g.:

```
loco_idle
loco_walk_forward
loco_sprint_forward
loco_crouch_idle
loco_crouch_walk
loco_slide
loco_jump_start
loco_jump_fall
loco_jump_land
loco_mantle
combat_fire_rifle
combat_reload_rifle
ability_miasma_tactical_throw
```

This keeps shared locomotion/combat clips hero-agnostic and reusable, while unique ability animations are namespaced per hero/slot to avoid collisions once all eight heroes have ability clips. Exact ability clip names depend on each hero's unapproved kit and are illustrative only.

---

## 9. Shared locomotion set (first pass)

Minimum shared clip list proposed for the vertical slice and later reuse, per `MASTER_PLAN.md` pipeline step 4 ("shared locomotion animation set"):

- `loco_idle`
- `loco_walk_forward` (and strafe/back variants if needed once the movement controller is built in Phase 2)
- `loco_sprint_forward`
- `loco_crouch_idle`
- `loco_crouch_walk`
- `loco_slide`
- `loco_jump_start`, `loco_jump_fall`, `loco_jump_land`
- `loco_mantle`

Whether strafe/backward walk variants are separate clips or driven by a blend space is an animation-graph decision for Phase 2 and is not resolved here. One clarification: a blend space is a runtime technique that smoothly combines multiple already-authored source clips (e.g., walk-forward, left-strafe, right-strafe, walk-back) based on input direction — it does not remove the need to author that directional source data. If only `loco_walk_forward` is produced for the vertical slice, a strafe/backward blend space is not usable until the corresponding directional clips exist; that authoring scope is still open and should be decided before assuming a blend space solves it for free. This list is a starting proposal and should be revisited once real movement-feel testing begins per `MASTER_PLAN.md` Gameplay Pillar 1.

---

## 10. Originality requirement

All rig poses, bind-pose silhouette, animation timing/curves, and gear attachment arrangement produced under this convention — for Miasma and every subsequent hero — must be independently originated for this project. No Apex Legends rig, animation timing, pose reference, or gear placement should be used, traced, or copied as source material during modeling, rigging, or animation work. This document is text-only and does not itself contain any visual asset, so visual originality cannot be assessed here; it must be verified against `references/character-lineup.png` and the project's own original design decisions once actual meshes/rigs/animations are produced.

---

## 11. Open questions for the user

1. Approve or redirect the rig approach: Option A (R15 BaseParts + Motor6D, as recommended), Option B (custom Bone-driven skinning), or a hybrid not described here?
2. Confirm the scope boundary in Section 1: this document's conventions may be approved camera-agnostically, but actual rig construction and Miasma's modeling/rigging pass wait for the camera decision (first/third/hybrid). Agreed, or should the camera decision be resolved first in all cases?
3. Is Vector confirmed to need a fully separate robot skeleton, or might Vector's final design stay humanoid enough to reuse the master rig with heavier proportion scaling? (Blocks Vector-specific rig work; does not block Miasma.)
4. Does the proposed attachment slot vocabulary (Section 7) cover the gear needs you anticipate for all eight heroes, or are there known gear types (e.g., Echo's holographic emitters, Rift's portal device) that need a new slot type called out now rather than discovered later?
5. Any objection to treating root motion, mantle validation ownership, and camera bob as described in Section 6 (in-place clips; movement/ability system owns displacement and mantle legality; camera bob is a separate visual effect), given that the movement architecture itself is deferred to Phase 2?
6. Any preference on authoring strafe/backward locomotion clips now vs. deferring that scope (and any blend-space decision) to Phase 2 as proposed in Section 9?

No rigging, modeling, or animation work will begin on this basis until these are resolved and the user approves this document (or an amended version).
