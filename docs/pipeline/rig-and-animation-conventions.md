# Rig and Animation Conventions — Proposal

Status: **PROPOSAL, PENDING USER APPROVAL.** Nothing in this document is an approved decision. It exists so the user can review and approve (or redirect) the conventions before any Blender rigging work begins, per `MASTER_PLAN.md` pipeline step 2. No ability numbers, timings, or final art changes are implied here.

Scope: establishes a single shared "master humanoid rig" definition intended to be reused across all human-form heroes (Vanguard, Tracker, Miasma, Bastion, Pulse, Echo, Rift), with Miasma as the first vertical slice per `DECISIONS.md`. Vector is called out separately because it is a robot and likely needs a distinct skeleton (see Section 1).

---

## 1. Scope boundary and open dependencies

`COLLABORATION.md` states: "Decide camera and rig requirements before authorizing dependent asset production." That is a direct requirement, not a phrase this document is quoting beyond that sentence. The following is this document's own interpretation of how that requirement applies here, offered for the user to confirm or correct:

- **Not blocked (this document's interpretation):** reviewing and approving this document's conventions — terminology, naming, rest-pose/scale methodology, attachment vocabulary, clip naming — in the abstract. These are text-level agreements, not asset production.
- **Blocked until the camera decision (first-person vs third-person vs hybrid) is made (this document's interpretation):** actually building the rig and any dependent asset production — Miasma's modeling/rigging pass, the shared locomotion clip set (Section 9). The camera model determines whether a separate first-person arms/weapon rig variant is needed, how much head/neck/spine articulation and look-IK fidelity the body rig requires, and whether a camera-coupled visual effect (Section 6) needs to be designed alongside the body rig. There is no camera-agnostic version of "build the final rig" — only of "agree on naming/pose/attachment conventions."

If the user intends a stricter reading — that even this convention document should wait for the camera decision — that supersedes the interpretation above; please confirm (Section 11, question 2).

Other open dependencies:

1. **Vector's skeleton** — Vector is a mobility-scout robot, not standard human proportions. It likely cannot share the master humanoid rig's bone count/proportions directly. Options to resolve later: (a) a divergent robot skeleton with its own convention doc, or (b) a "stretched/relinked" variant of the master rig if Vector's final design keeps roughly humanoid proportions with robotic accessory pieces. Vector is **out of scope** until the user approves Vector's final silhouette.
2. **Final hero proportions** — this proposal assumes "chunky, readable, stylized" proportions consistent with `references/character-lineup.png`, but exact per-hero sizing (e.g., Bastion's bulk vs Rift's leanness) is not yet modeled. See Section 5 for how proportion variance should be validated rather than assumed.

---

## 2. Terminology (to avoid conflating distinct Roblox concepts)

- **R15 body parts**: the `BasePart` instances in Roblox's stock humanoid hierarchy (`HumanoidRootPart`, `LowerTorso`, `UpperTorso`, `Head`, arm/leg segments). These are rigid pieces, not a deforming skin.
- **Motor6D joints**: rigid joint objects that connect two `BasePart`s (e.g., connecting `UpperTorso` to `LeftUpperArm`) and are rotated by `Animator`/`Humanoid` playback. A Motor6D joint does not deform a mesh — it rotates one rigid part relative to another.
- **Skinned mesh**: a `MeshPart` carrying skinning data (vertex weights) plus a hierarchy of `Bone` instances. There is no separate "`SkinnedMeshPart`" instance class in Roblox — skinning is an attribute of an ordinary `MeshPart` plus its attached `Bone` objects. Moving a `Bone`'s `Transform` smoothly deforms the weighted vertices of its `MeshPart`, independent of `BasePart` segmentation and independent of Motor6D.

**Two independent axes, not one:** (1) whether a mesh deforms smoothly (skinning via Bones) and (2) whether a rig's part/joint naming and hierarchy is structurally compatible with the R15 convention that `Humanoid`, default R15 animations/emotes, R15-authored accessories, and most third-party R15 tooling assume. These are orthogonal — a rig can be R15-structured with no skinning (classic rigid R15), R15-structured with added intra-part skinning, or entirely custom-structured with skinning and no R15 structural compatibility. Section 3's options are built around this distinction rather than treating "skinned" and "R15-compatible" as opposites.

Roblox's documented workflow is intended to let `Animator`/`KeyframeSequence` playback target Bone names directly, without requiring Motor6D for the skinned region. **This is stated as the documented intent, not yet verified against our pipeline** — see the validation spike proposed in Section 3.

---

## 3. Rig approach options

The assigned comparison is **Roblox R15-compatible skinned rig** vs **custom skeleton with retargeting**. Framed using the two independent axes from Section 2:

### Option A — R15-compatible skinned rig
Keep Roblox's stock 15-part `BasePart` hierarchy, names, and Motor6D joints exactly as the R15 standard, preserving structural compatibility with `Humanoid`, default R15 animations/emotes, R15-authored accessories, and R15-based tooling. Within that structure, each `BasePart`'s mesh may additionally carry its own internal skinning (Bones local to that one part) for smoother surface deformation *inside* a segment — e.g., muscle/cloth movement on the upper arm — without changing the rigid Motor6D relationship *between* segments.

**Pros**
- Full structural compatibility with `Humanoid`, default R15 clip library, R15 accessory/attachment conventions, and any tooling built around the 15-name/joint convention.
- Intra-part skinning can still soften surface deformation where it matters most (e.g., chest/tank flex) without touching joint behavior.
- No new structural pipeline to validate for the skeleton itself — only the optional intra-part skinning needs the spike below.

**Cons**
- Does not solve cross-joint deformation (shoulder/hip/elbow pinch). The joint itself is still a rigid pivot; only intra-part surface deformation benefits from skinning.
- Adding deformation across a joint (bridging geometry/bones spanning two parts) starts to resemble Option B's bone bridging and erodes Option A's structural-compatibility guarantee at that joint.

### Option B — Custom skeleton with retargeting
Build a fully custom Blender armature (arbitrary bone count/naming, true smooth cross-joint deformation, extra joints such as spine segments, clavicles, bend-correction bones) and export it as one or more skinned `MeshPart`s with their `Bone` hierarchy. Because this hierarchy's names, count, and parenting differ from R15, anything that expects R15 structure — default `Humanoid` animations/emotes, R15-authored accessories, R15-based tooling — does not work against it directly. A retargeting/translation layer (mapping custom bone transforms onto equivalent R15 part/joint transforms, or vice versa) is only needed if a custom-rigged hero must interoperate with an R15-dependent system. If a hero is self-contained — its own animations authored directly against its own bones, no shared R15 assets — no retargeter is required for basic playback.

**Pros**
- Smooth, continuous deformation at every joint; full control over bone count and placement for stylized anatomy, non-uniform proportions, or eventual robot (Vector) needs.
- No fixed fifteen-joint ceiling; can add bend-correction or extra spine bones where the art needs them.

**Cons**
- Gives up R15 structural compatibility entirely — no default animations/emotes, no out-of-the-box R15 accessory compatibility, and a retargeting layer is required anywhere this rig must interoperate with R15-structured assets.
- The Blender→Roblox skinned-mesh export/import workflow's maturity relative to the R15 Motor6D workflow is **unverified** by this document — no comparative tooling claim is made here pending the validation spike below.
- Multi-part/multi-mesh performance at scale (many heroes, many bones) has not been profiled.

### Proposed validation spike (before committing either option's animation pipeline)
Build one minimal test asset validating the Blender → Roblox skinned-mesh workflow end to end: export a simple skinned `MeshPart` with a small bone chain, import into Studio, and confirm a `KeyframeSequence` plays back correctly against the bone names (no Motor6D involved). This spike should also be run for Option A's intra-part skinning case. Until this spike runs, any claim about relative tooling maturity, export fidelity, or required glue code between Options A and B is **unverified** and should not be treated as settled.

### Recommendation (non-binding, pending approval)
**Option A is the provisional, lower-new-pipeline-risk starting point**, because it reuses Roblox's native R15 structure and default tooling rather than introducing a new skinned-mesh workflow for the skeleton itself. This is a recommendation only, explicitly caveated by the unresolved validation spike above, and should be revisited once that spike's results are in. If a later hero or feature needs Option B's full cross-joint deformation (e.g., Vector, or higher-fidelity cloth), that migration should be budgeted as a reauthoring pass with its own validation, not an automatic conversion — Options A and B differ in hierarchy depth, joint/bone orientation conventions, and bind-pose transforms, so matching segment names (Section 4) reduces translation friction but does not guarantee animation data maps 1:1 or ports without re-timing/re-posing work.

---

## 4. Hierarchy and naming

The diagrams below show **joint/bone kinematic connectivity** — which part's or bone's motion is parented under which, via the Motor6D or bone chain — not necessarily the literal Studio Explorer (instance container) nesting, which may differ (e.g., `Motor6D` objects can exist as siblings referencing `Part0`/`Part1` rather than nesting the parts themselves).

### Option A: joint connectivity (R15 part/Motor6D naming, pending validation against the actual default R15 rig in Studio)
```
HumanoidRootPart
└─ LowerTorso            (joint "Root")
   ├─ UpperTorso          (joint "Waist")
   │  ├─ Head              (joint "Neck")
   │  ├─ LeftUpperArm       (joint "LeftShoulder")
   │  │  └─ LeftLowerArm     (joint "LeftElbow")
   │  │     └─ LeftHand       (joint "LeftWrist")
   │  └─ RightUpperArm      (joint "RightShoulder")
   │     └─ RightLowerArm    (joint "RightElbow")
   │        └─ RightHand      (joint "RightWrist")
   ├─ LeftUpperLeg          (joint "LeftHip")
   │  └─ LeftLowerLeg         (joint "LeftKnee")
   │     └─ LeftFoot            (joint "LeftAnkle")
   └─ RightUpperLeg         (joint "RightHip")
      └─ RightLowerLeg        (joint "RightKnee")
         └─ RightFoot            (joint "RightAnkle")
```
Note both legs connect directly beneath `LowerTorso` (via `LeftHip`/`RightHip`), not beneath `UpperTorso`. Part names reuse R15's canonical names exactly. Joint names are the proposed Motor6D object names; both must be confirmed against an actual R15 rig instance pulled from Studio before being treated as final (see Section 5 — no values here are asserted as verified facts).

### Option B: bone hierarchy (distinct object type from the above — bones, not parts, not Motor6D joints)
```
Root
└─ Pelvis
   ├─ Spine1 → Spine2 → Chest
   │  ├─ Neck → Head
   │  ├─ Clavicle_L → UpperArm_L → Forearm_L → Hand_L
   │  └─ Clavicle_R → UpperArm_R → Forearm_R → Hand_R
   ├─ Thigh_L → Shin_L → Foot_L
   └─ Thigh_R → Shin_R → Foot_R
```
Note `Thigh_L`/`Thigh_R` connect directly beneath `Pelvis`, not beneath the `Spine1`/`Spine2`/`Chest` chain. The extra `Spine1`/`Spine2`/`Chest` and `Clavicle_L`/`Clavicle_R` bones are additions Option A's fifteen-part hierarchy does not have — one of Option B's deformation advantages, not something that can be 1:1 mapped back onto Option A.

**Compatibility caveat:** reusing analogous names between Option A and Option B (or renaming Option B's bones to match Option A's part names) only reduces translation friction when authoring. It does not by itself guarantee that an animation clip plays correctly across the two systems. Compatibility additionally depends on hierarchy depth/parenting order, joint or bone local-axis orientation conventions, bind-pose transforms, and proportions matching between the source and target rig. Any future migration between options should be budgeted as a reauthoring/retiming pass with visual validation, not assumed to be automatic.

---

## 5. Rest pose, reference rig, scale, and required validation

No specific rest-pose angle or stud height is asserted here as a known fact; the following is a proposed *process* for arriving at and validating those numbers, not the numbers themselves.

- **Reference rig:** before finalizing any bind-pose angle or height number, pull an actual default R15 rig from Studio's Rig Builder as the ground-truth reference and measure it directly (joint positions, default pose, default height in studs). Do not carry forward assumed figures from outside documentation.
- **Proposed bind pose for Blender authoring:** a relaxed near-A-pose (arms lowered close to the body with a small abduction angle) rather than a full horizontal T-pose, because it is closer to common default-rig conventions and reduces shoulder-deformation artifacts at rest — but the exact angle is **pending validation** against the reference rig pulled above, not a stated standard.
- **Axis orientation:** propose Blender's Z-up / -Y-forward authoring space, converted on export to Roblox's Y-up / -Z-forward convention via a documented, scripted step (not manual per-asset correction). For Option B in particular, per-bone local-axis orientation must be verified to survive export/import, since axis errors there cause visible skew that rigid Motor6D joints would mask but skinned bones will not.
- **Blender-to-stud conversion:** propose a single documented unit-scale constant inside the Blender export script (e.g., "1 Blender meter = N studs"), rather than relying on default FBX/OBJ unit assumptions. The exact value of N is **pending** a validation import of a known-dimension reference block into Studio to confirm a correct round-trip, not decided here.
- **Height vs. bulk — two distinct kinds of change:** uniform scaling of one base rig cannot independently satisfy both a hero's target height and target bulk (girth, limb thickness, clearance for mask/tank gear) — these are two different proportion axes, and they carry different risk:
  - **(a) Mesh proportion edits** — sculpting/reshaping the skin mesh's silhouette (e.g., widening Bastion's torso mesh, thickening limbs) *without* moving joint/bone positions or changing bone count — are lower-risk and can be done per-hero on the shared rig without special validation beyond the deformation checks below.
  - **(b) Skeleton changes** — moving joint/bone positions, changing bone length, or applying non-uniform per-bone scale to reshape proportions — change the rig itself and can desynchronize a shared animation library (a clip authored against one set of bone lengths/positions may not play back correctly against a rig with different bone lengths).
  Non-uniform per-bone scaling should **not** be adopted as a general per-hero proportion tool until a validated bind/export procedure confirms that (i) skinning weights remain correct after the scale is applied, and (ii) shared locomotion/combat clips still play back correctly (no foot-sliding, limb-stretching, or pivot drift) against the rescaled skeleton. Until that procedure is validated, mesh proportion edits (a) are the proposed default per-hero differentiation tool; skeleton-level scaling (b) remains an unvalidated, higher-risk option reserved for cases mesh edits can't solve.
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

### Orientation convention

**General rule:** for most slots, local +Z (forward) points along the outward surface normal at that attachment location, and local +Y (up) is chosen to complete a right-handed basis, staying as close as possible to the parent part's up axis projected perpendicular to +Z.

**Per-slot exceptions are required where the general rule degenerates.** At `HeadGearTopAttachment`, the outward normal at the crown points straight up — coincident with `Head`'s own local +Y — so +Z (outward) and the parent's +Y cannot both be used to derive an orthogonal basis there; that slot instead uses the parent's local +Z (forward-facing) direction, projected perpendicular to the attachment's own +Z, as its up reference. Any other slot where the outward normal nearly aligns with the parent's up axis needs the same kind of documented, slot-specific substitution at authoring time rather than relying on the general rule.

**Left/Right pairs are independently-defined right-handed frames, not mirrors of one frame.** Reflecting a right-handed basis through a plane produces a left-handed basis — a reflection, not a rotation, and it cannot be represented as any sequence of rotations. So `BackTankLeftAttachment` and `BackTankRightAttachment` are each defined directly as their own right-handed frame (effectively related by a 180° rotation about the vertical axis, not a mirror), rather than one being generated by mirroring the other's transform. Because of this, a gear mesh authored for the Left slot cannot always be reused unmodified on the Right slot via the attachment's CFrame alone: rotationally-symmetric gear (e.g., a plain cylindrical canister) can share the same mesh across both slots, but asymmetric gear (e.g., a canister with a one-sided hose or label) needs a separately mirrored copy of the geometry. This document does not promise shared-mesh reuse for asymmetric gear across Left/Right.

| Attachment name | Parent part | Purpose |
|---|---|---|
| `HeadMaskAttachment` | `Head` | Respirator/mask pieces (Miasma), goggles, visors |
| `HeadGearTopAttachment` | `Head` | Helmets, hats, antennae (uses the per-slot orientation exception above) |
| `BackTankLeftAttachment` | `UpperTorso` | Left chemical canister (Miasma); also reusable for Pulse's drone pack or Bastion's shield generator mount |
| `BackTankRightAttachment` | `UpperTorso` | Right chemical canister (Miasma); independently-defined right-handed frame per the convention above, not a mirror of Left |
| `UpperTorsoFrontAttachment` / `UpperTorsoBackAttachment` | `UpperTorso` | Chest rigs, capes, other back-mounted gear |
| `WaistAttachment` (reuse R15 `WaistFrontAttachment`/`WaistBackAttachment`) | `LowerTorso` | Belts, pouches, holsters |
| `LeftGripAttachment` / `RightGripAttachment` (reuse R15 names) | `LeftHand` / `RightHand` | Held weapons/tools |
| `LeftForearmAttachment` / `RightForearmAttachment` | `LeftLowerArm` / `RightLowerArm` | Bracers, gauntlet gadgets (e.g., Vector's or Tracker's gear) |

Exact per-hero gear-to-attachment mapping is not decided; this table only proposes a shared vocabulary of slots so modular accessory meshes can be authored once per slot type and adjusted across heroes, consistent with `MASTER_PLAN.md`'s "modular mask, canisters and clothing" goal for Miasma.

### Option A: how gear follows the rig
Standard Roblox `Attachment` objects, parented to the relevant `BasePart` (`Head`, `UpperTorso`, etc.), rotate with that part's Motor6D-driven motion automatically — no extra glue code needed. This is the straightforward case.

### Option B: how gear follows the rig (bone parents required)
`Bone` instances are not `BasePart`s, so classic `Attachment` objects parented to a rigid part don't automatically track a Bone's animated transform. Proposed approach: define each gear slot as a small named leaf bone (e.g., `Attach_HeadMask`, `Attach_BackTankL`, `Attach_BackTankR`) placed at the appropriate position/orientation in the custom skeleton, parented to the nearest relevant body bone (`Head`, `Chest`, etc.) so it inherits that bone's animated transform. Gear then follows the bone one of two ways:
- **(b1, tentative recommendation if Option B is approved):** include the gear geometry as part of the same skinned mesh, fully weighted to its one attach-bone, so it moves through ordinary skinning like any other vertex region. This is the more natively-supported path.
- **(b2):** keep the gear as a separate rigid `BasePart`/mesh and update its `CFrame` every frame (or on animation events) to match the attach-bone's `Transform` via script. This requires a per-frame sync and has not been validated for performance at scale.

Neither (b1) nor (b2) has been validated end-to-end; this is a proposed approach pending the validation spike in Section 3.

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

1. Approve or redirect the rig approach: Option A (R15-compatible skinned rig, as provisionally recommended), Option B (custom skeleton with retargeting), or a hybrid not described here?
2. Confirm the scope-boundary interpretation in Section 1: this document's conventions may be approved camera-agnostically, but actual rig construction and Miasma's modeling/rigging pass wait for the camera decision (first/third/hybrid). Agreed, or should the camera decision be resolved first in all cases?
3. Is Vector confirmed to need a fully separate robot skeleton, or might Vector's final design stay humanoid enough to reuse the master rig with heavier proportion scaling? (Blocks Vector-specific rig work; does not block Miasma.)
4. Does the proposed attachment slot vocabulary (Section 7) cover the gear needs you anticipate for all eight heroes, or are there known gear types (e.g., Echo's holographic emitters, Rift's portal device) that need a new slot type called out now rather than discovered later?
5. Any objection to treating root motion, mantle validation ownership, and camera bob as described in Section 6 (in-place clips; movement/ability system owns displacement and mantle legality; camera bob is a separate visual effect), given that the movement architecture itself is deferred to Phase 2?
6. Any preference on authoring strafe/backward locomotion clips now vs. deferring that scope (and any blend-space decision) to Phase 2 as proposed in Section 9?
7. Is the proposed validation spike (Section 3) authorized to run before committing to either option's animation pipeline, and should it happen before or alongside Miasma's first modeling pass?
8. For asymmetric paired gear (Section 7), is authoring a separate mirrored mesh per side acceptable as the default assumption, or should the gear design itself be constrained to rotationally-symmetric shapes to avoid double-authoring?

No rigging, modeling, or animation work will begin on this basis until these are resolved and the user approves this document (or an amended version).
