# Rig and Animation Conventions — Proposal

Status: **PROPOSAL, PENDING USER APPROVAL.** Nothing in this document is an approved decision. It exists so the user can review and approve (or redirect) the conventions before any Blender rigging work begins, per `MASTER_PLAN.md` pipeline step 2. No ability numbers, timings, or final art changes are implied here.

Scope: establishes a single shared "master humanoid rig" definition intended to be reused across all human-form heroes (Vanguard, Tracker, Miasma, Bastion, Pulse, Echo, Rift), with Miasma as the first vertical slice per `DECISIONS.md`. Vector is called out separately because it is a robot and likely needs a distinct skeleton (see Dependencies below).

---

## 1. Open blocking dependencies

These must be resolved before this document can move from proposal to approved convention:

1. **Camera model (first-person vs third-person vs hybrid)** — unresolved per `MASTER_PLAN.md` Open Decisions. This affects:
   - Whether a first-person arms/weapon rig variant is needed in addition to the third-person body rig.
   - How much head/neck/spine articulation and look-IK fidelity is required (hybrid and third-person need more readable head aim than a pure first-person game would).
   - Whether the root motion policy (Section 5) needs to stay strictly in sync with a first-person camera offset.
2. **Vector's skeleton** — Vector is a mobility-scout robot, not a standard human proportioned hero. It likely cannot share the master humanoid rig's bone count/proportions directly. Options to resolve later: (a) a divergent robot skeleton with its own convention doc, or (b) a "stretched/relinked" variant of the master rig if Vector's final design keeps roughly humanoid proportions with robotic accessory pieces. This document assumes Vector is **out of scope** until the user approves Vector's final silhouette.
3. **Final hero proportions** — this proposal assumes "chunky, readable, stylized" proportions consistent with `references/character-lineup.png`, but exact per-hero sizing (e.g., Bastion's bulk vs Rift's leanness) is not yet modeled. The master rig must tolerate moderate proportion variance (height, limb thickness) without breaking shared animations — see Section 4 (scale) and Section 7 (retargeting notes).

---

## 2. Rig approach options

### Option A — Roblox R15-compatible skinned rig
Build the master rig on Roblox's stock R15 bone hierarchy (`HumanoidRootPart`, `LowerTorso`, `UpperTorso`, `Head`, `LeftUpperArm`/`LeftLowerArm`/`LeftHand`, `RightUpperArm`/.../`RightHand`, `LeftUpperLeg`/`LeftLowerLeg`/`LeftFoot`, `RightUpperLeg`/.../`RightFoot`, plus optional `Neck`/accessory attachments), using Motor6D joints and Roblox's native Animation Editor/KeyframeSequence pipeline.

**Pros**
- Directly compatible with Roblox's built-in `Animator`, `Humanoid`, default R15 animation retargeting (walk/run/jump/fall placeholders can be swapped in immediately).
- Avoids building a custom import/retarget pipeline in Luau; animations authored in Blender and exported as R15 KeyframeSequences load with minimal glue code.
- Well-documented community tooling (Blender-to-Roblox R15 exporters, Moon Animator compatibility) reduces pipeline risk for a small team.
- Deformation (skinning) can still be custom per-part mesh as long as joint pivots match R15 conventions — compatible with stylized, chunky proportions.

**Cons**
- R15's 15-part rigid hierarchy is not a true smooth-skinned deformable mesh; it's segmented rigid parts connected by joints, which limits cloth-like or heavy muscle deformation at joints (acceptable for a stylized low-poly-ish look, but worth confirming against the reference image's smoothness).
- Less flexible for non-standard anatomy (e.g., larger shoulder pauldrons, bulky tanks) without extra accessory parts/attachments layered on top.
- Some stylization work (e.g., exaggerated proportions, extra bend joints) requires extending R15 with extra accessory rigging rather than true additional bones.

### Option B — Custom skeleton with retargeting layer
Build the master rig as a fully custom Blender armature (arbitrary bone count/naming, true skinned mesh deformation, extra joints such as spine3, clavicles, bend-correction bones), then write a retargeting step (Blender export script + Luau/Studio import tooling) that maps the custom skeleton onto Roblox's animation/rig system (either driving an R15 rig via bone-to-Motor6D mapping, or using a fully custom `Motor6D` rig with non-standard part names).

**Pros**
- Full creative and technical control over deformation quality, proportions, and extra joints needed for stylized chunky anatomy or Vector's eventual robot skeleton.
- One skeleton definition can better accommodate per-hero proportion variance (tall/short, bulky/lean) via consistent bone naming even if part dimensions differ.
- Decouples "how the animation was authored" from "Roblox's native rig assumptions," useful if we later want smoother skinned meshes instead of rigid R15 parts.

**Cons**
- Requires building and maintaining a custom export/import/retarget pipeline (Blender script + Studio-side rig builder) before any animation work is usable in-game — meaningfully more upfront engineering risk and time than Option A.
- Native Roblox Animation Editor and most community Roblox animation tooling assume R15/R6 conventions, so tooling compatibility drops.
- Harder to verify quickly in Studio; more custom code paths to debug during the Phase 1 vertical slice.

### Recommendation (non-binding, pending approval)
Given Phase 1 is explicitly a proof-of-concept vertical slice (Miasma) under time/tooling constraints, and per `MASTER_PLAN.md` quality gates emphasizing "successful Roblox import" and "no blocking script errors" early, **Option A (R15-compatible skinned rig) is the lower-risk starting point**, with the master rig's bone naming (Section 3) and attachment convention (Section 6) designed so a future migration to Option B (if smoother deformation is later required, e.g., for Vector or higher-fidelity capes/cloth) does not require renaming or re-authoring existing animation clips. This is a recommendation only — the user should confirm before any rig is built.

---

## 3. Recommended bone / part naming

To stay interoperable with Roblox's native R15 system (Option A) while keeping names predictable for any future custom retarget (Option B), propose reusing R15's canonical part names exactly, with no renaming:

```
HumanoidRootPart
LowerTorso
UpperTorso
Head
LeftUpperArm, LeftLowerArm, LeftHand
RightUpperArm, RightLowerArm, RightHand
LeftUpperLeg, LeftLowerLeg, LeftFoot
RightUpperLeg, RightLowerLeg, RightFoot
```

Attachments (see Section 6) should use Roblox's existing R15 attachment naming where one already exists (e.g., `RightGripAttachment`, `NeckRigAttachment`, `WaistFrontAttachment`, `BodyFrontAttachment`, `BodyBackAttachment`), and new project-specific attachments should follow the pattern `<Part><Purpose>Attachment` (e.g., `HeadMaskAttachment`, `UpperTorsoTankAttachment`) to avoid colliding with Roblox-reserved names.

If the user later approves Option B, propose keeping the same part/segment names as bone names in the custom armature (rather than inventing a parallel Blender-only naming scheme), so exported KeyframeSequence data can be mapped 1:1 without a translation table.

---

## 4. Rest pose and scale

Proposed conventions (pending approval):

- **Rest pose:** Roblox's standard R15 "T-pose-adjacent" bind pose (arms at roughly 45° from the body, not a full horizontal T-pose) — this is what Roblox's default R15 rig and most community export tooling assume, and keeps compatibility with stock animation retargeting if needed as a fallback.
- **Scale:** Use Roblox's default R15 proportions (~5 "studs" tall for an average adult rig) as the baseline grid, then apply each hero's stylized proportion multipliers (bulkier for Bastion, leaner for Rift, etc.) as uniform or near-uniform scaling on top of that baseline, rather than redefining the base rig's stud scale per hero. This keeps joint pivot ratios consistent so shared animation clips don't need per-hero retiming.
- Exact per-hero height/bulk multipliers are not decided and depend on final character model sheets (Phase 1 step 1 in `MASTER_PLAN.md`); this section only proposes the method of scaling, not specific numbers.

---

## 5. Root motion policy

Two sub-questions, both open:

1. **Root motion source:** Should locomotion clips (walk, sprint, slide, mantle) carry baked root translation in the animation itself ("root motion" authored in Blender), or should all translation stay driven purely by the server-authoritative movement controller (per `MASTER_PLAN.md` architecture goals: "shared modular movement controller... server authority") with animations played in-place and only visually blended?

   **Proposed default:** In-place animation with server/controller-driven translation, since `MASTER_PLAN.md` explicitly requires server-authoritative movement and client prediction; baked root motion risks desyncing from server-corrected positions and complicates anti-exploit validation. Baked root motion would only be considered for non-networked, cosmetic-only moments (e.g., emotes) if ever added.

2. **Root part behavior:** `HumanoidRootPart` (Option A) stays kinematically driven by the movement controller every frame; animation clips should not key `HumanoidRootPart`'s CFrame directly, only the body parts beneath it, to avoid conflicting authority over position.

This policy should be re-confirmed once the camera decision (first/third/hybrid) is resolved, since first-person games sometimes want subtle camera-coupled root bob that a pure "no root motion" policy would need to special-case.

---

## 6. Attachment points for modular gear

Miasma's design requires a modular respirator mask and chemical tanks (`MASTER_PLAN.md` asset pipeline step 3); other heroes will need comparable modular attachment slots (Pulse's medic drone, Echo's holographic emitters, Bastion's shield hardware, etc.), so the master rig should define a small reusable set of attachment points rather than one-off bolt-ons per hero:

| Attachment name | Part | Proposed purpose |
|---|---|---|
| `HeadMaskAttachment` | `Head` | Respirator/mask pieces (Miasma), goggles, visors |
| `HeadGearTopAttachment` | `Head` | Helmets, hats, antennae |
| `UpperTorsoTankAttachment` (x2, Left/Right or Back) | `UpperTorso` | Miasma's chemical canisters; also usable for Pulse's drone pack, Bastion's shield generator |
| `UpperTorsoFrontAttachment` / `UpperTorsoBackAttachment` | `UpperTorso` | Chest rigs, capes, back-mounted gear |
| `WaistAttachment` (reuse R15 `WaistFrontAttachment`/`WaistBackAttachment`) | `LowerTorso` | Belts, pouches, holsters |
| `LeftGripAttachment` / `RightGripAttachment` (reuse R15 names) | `LeftHand` / `RightHand` | Held weapons/tools |
| `LeftForearmAttachment` / `RightForearmAttachment` | `LeftLowerArm` / `RightLowerArm` | Bracers, gauntlet gadgets (e.g., Vector's or Tracker's gear) |

Exact per-hero gear-to-attachment mapping is not decided; this table only proposes a shared vocabulary of slots so modular accessory meshes can be authored once per slot type and reused/adjusted across heroes, consistent with `MASTER_PLAN.md`'s "modular mask, canisters and clothing" goal for Miasma and the broader shared-pipeline goal for Phase 4.

---

## 7. Animation clip naming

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

## 8. Shared locomotion set (first pass)

Minimum shared clip list proposed for the vertical slice and later reuse, per `MASTER_PLAN.md` pipeline step 4 ("shared locomotion animation set"):

- `loco_idle`
- `loco_walk_forward` (and strafe/back variants if needed once movement controller is built in Phase 2)
- `loco_sprint_forward`
- `loco_crouch_idle`
- `loco_crouch_walk`
- `loco_slide`
- `loco_jump_start`, `loco_jump_fall`, `loco_jump_land`
- `loco_mantle`

Whether strafe/backward walk variants are separate clips or driven by a blend space is an animation-graph decision for Phase 2 ("core movement vertical slice") and is not resolved here. This list is a starting proposal; exact count and blending strategy should be revisited once real movement-feel testing begins per `MASTER_PLAN.md` Gameplay Pillar 1.

---

## 9. Open questions for the user

1. Approve or redirect the rig approach: Option A (R15-compatible) as recommended, Option B (custom + retarget), or a hybrid not described here?
2. Should the camera decision (first/third/hybrid) be resolved before or in parallel with building the master rig? This document assumes the rig can be built in a camera-agnostic way, but first-person arm rigs (if needed) are not scoped here.
3. Is Vector confirmed to need a fully separate robot skeleton, or might Vector's final design stay humanoid enough to reuse the master rig with heavier proportion scaling? (Blocks Vector-specific rig work; does not block Miasma.)
4. Does the proposed attachment slot vocabulary (Section 6) cover the gear needs you anticipate for all eight heroes, or are there known gear types (e.g., Echo's holographic emitters, Rift's portal device) that need a new slot type called out now rather than discovered later?
5. Any objection to the root motion policy default (server-driven translation, in-place animation) given the server-authoritative movement architecture in `MASTER_PLAN.md`?
6. Any preference on strafe/backward locomotion clips vs a blend-space approach, or should that be deferred to Phase 2 as proposed?

No rigging, modeling, or animation work will begin on this basis until these are resolved and the user approves this document (or an amended version).
