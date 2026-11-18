# Miasma Blender build script

`miasma_blockout.py` is the Blender 5.1.1 script run headlessly by the
protected production harness. It builds a complete, chunky, low-poly
Miasma hero blockout directly into a collection named exactly `Miasma`,
then the harness saves `Miasma.blend`, exports `Miasma.fbx`, and renders
front/side/three-quarter previews. The script itself never touches disk
(no save/export/render/import calls) and only uses `bpy`, `bmesh`,
`mathutils`, and `math`.

## Running it manually

```
blender --background --python blender/scripts/miasma_blockout.py
```

Re-running is **conditionally** safe, not unconditionally safe, and a
Miasma_-prefixed name is never treated as proof of ownership on its own.
If a `Miasma` collection already exists, the script runs a full
preflight pass **before touching anything**:

- The `Miasma` collection itself must be linked only directly under the
  scene's root collection, and must carry a custom property
  (`miasma_blockout_owned = True`) that this script stamps on every
  collection it creates.
- Every object inside it must carry that same custom property (not just
  a `Miasma_`-prefixed name), have no constraints or modifiers the
  script did not add, not be a collection instance, not be linked into
  any collection besides `Miasma`, and have no children outside the
  collection.
- The whole scene is scanned for objects outside the collection that
  instance the `Miasma` collection, or that have a constraint or
  modifier referencing an object the script owns.
- Every material the script would (re)create is checked the same way: it
  must either not exist yet, or exist with the ownership property set
  and be used by nothing outside the script's own objects.

All of this runs, and must pass, before a single object, mesh, or
material is deleted. If any check fails, the script raises an error and
leaves the scene completely untouched — no partial deletion, no empty
collection, no half-replaced materials. Only after every check passes
does the script remove the collection's existing objects/mesh data and
rebuild from scratch.

## Orientation

The character is built standing with feet at `z = 0`, centred on the
origin in X, and facing **-Y** (front = -Y, back = +Y, up = +Z). Front
elements (mask, lenses, filters, apron, bandolier/canisters) sit on the
-Y side; back elements (tanks, hose) sit on the +Y side.

## Parts list

All objects are linked into the `Miasma` collection, named
`Miasma_<Part>[_L|_R]`, with a material whose `diffuse_color` and
Principled BSDF Base Color match (lenses and canisters also drive
Emission Color/Strength for the glow):

| Part | Object name(s) | Notes |
|---|---|---|
| Torso | `Miasma_Torso` | wide, deep beveled box, mustard suit material |
| Head | `Miasma_Head` | sphere, skin-tone, covered by the mask in front and the hair above/behind |
| Mask/Respirator | `Miasma_Mask` | three-piece respirator: an upper goggle band with recessed eye sockets, a wider lower breathing box, and a narrower tapered tip flush against it so the snout reads as tapered instead of a flat rectangle |
| Lens | `Miasma_Lens_L`, `_R` | glowing-green cylinders seated in the mask's eye sockets and protruding proud of the mask surface |
| Filter | `Miasma_Filter_L`, `_R` | each is a flush chain of a wide mounting socket (overlapping the mask's side edge, no gap), a tube, and a flared end cap |
| Hair | `Miasma_Hair` | a dome that overlaps the top half of the head sphere (no gap to the scalp), a swept-back lobe over the nape that overlaps both the dome and the head, and a small asymmetric forward tuft near the temple that overlaps the dome — all positioned relative to the head sphere's own center so the cap reads as connected scalp coverage |
| Arm_Upper / Arm_Lower | `Miasma_Arm_Upper_{L,R}`, `Miasma_Arm_Lower_{L,R}` | thick, shortened limb chain, shoulder/elbow/wrist pivots |
| Hand | `Miasma_Hand_L`, `_R` | oversized glove box at the wrist |
| Leg_Upper / Leg_Lower | `Miasma_Leg_Upper_{L,R}`, `Miasma_Leg_Lower_{L,R}` | thick, shortened thigh/shin cylinders |
| Boot | `Miasma_Boot_L`, `_R` | sharp-edged (unbeveled) box so the model's lowest point stays exactly at z=0 |
| Apron | `Miasma_Apron` | tapered two-tier bib (wide chest panel over a narrower lower panel) plus a longer flap on the left side |
| Belt | `Miasma_Belt` | waist band box |
| Bandolier | `Miasma_Bandolier` | single diagonal strap, left shoulder to right hip |
| Canister | `Miasma_Canister_1`..`4` | cylinders mounted with their own axis **perpendicular** to the bandolier strap (crossing it, not lying nose-to-tail along it), spaced along the strap so their footprints never overlap |
| Shoulder | `Miasma_Shoulder_L`, `_R` | dark pauldron panel capping each shoulder joint |
| Forearm_Panel | `Miasma_Forearm_Panel_L`, `_R` | dark armor panel offset outward from the forearm cylinder's surface so most of the panel is visibly proud of the limb, not buried inside it |
| Shin_Panel | `Miasma_Shin_Panel_L`, `_R` | dark armor panel offset outward from the shin cylinder's surface for the same reason |
| Canister_Cap | `Miasma_Canister_Cap_1`..`4` | dark end caps flush against both ends of each canister (no gap) so the glowing bodies read as capped chemical containers |
| Tank | `Miasma_Tank_L`, `_R` | asymmetric mounting: left tank vertical, right tank shorter and angled outward/back |
| Tank_Strap | `Miasma_Tank_Strap_{L,R}` | two external collar bands (slightly larger radius than the tank) encircling each tank near its top and bottom, following the tank's own axis, instead of boxes cutting through the tank's interior |
| Tank_Bracket | `Miasma_Tank_Bracket_{L,R}` | a box that physically bridges from the torso's back surface to the tank's near surface, so the connection reads as deliberate hardware rather than a floating/disconnected block |
| Hose | `Miasma_Hose` | multi-segment pipe from the right tank's valve (with a connector nub), over the shoulder, to a connector nub at the right filter |
| Apron_Marking | `Miasma_Apron_Marking` | dark diamond badge proud of the apron surface, an original hazard mark |

Total height is ~1.97 m (feet at z = 0, the hair dome's top is the
tallest point, sitting just above the bare head sphere's top with no
gap), within the 1.8–2.2 m contract range.

## Rigging notes

Every part's geometry is built in the object's own local space and then
positioned with `object.location` only; `rotation_euler` stays `(0, 0,
0)` and `scale` stays `(1, 1, 1)` for every object, so rotation/scale
are already "applied" by construction. Object origins sit at sensible
joint pivots (ankle, knee, hip, neck base/head centre, shoulder, elbow,
wrist, waist, strap/tank/canister attachment points), ready to parent to
a future skeleton without further transform cleanup. Bone
creation/weighting is out of scope for this task.

## Roblox import notes

- Roblox's standard world scale is **1 stud ≈ 0.28 metres**, not 1:1.
  At the current ~1.97 m total height, that corresponds to roughly
  1.97 / 0.28 ≈ **7 Studio studs**, noticeably taller than the ~5-stud
  default R15 rig. When importing the harness-exported `Miasma.fbx`,
  measure the result with Studio's own measuring tool and apply an
  explicit import/model scale (roughly 0.7–0.8x as a starting point)
  rather than assuming 1 Blender metre lands as 1 stud.
- Keep the `Miasma_` prefix and part names intact through import so
  parts stay identifiable for a later rigging/skinning pass.
- This is still a blockout: expect to re-topologize/clean up overlapping
  geometry (e.g. apron vs. legs, tanks vs. torso) once a real rig and
  skin weights are in place.

## PROPOSAL values

`PROPOSED_COLORS` and all the proportion constants in
`miasma_blockout.py` are initial production values for this blockout,
not an approved numeric specification. They concretize MASTER_PLAN.md's
description of Miasma (Toxic Strategist) and the approved lineup image,
but still require human visual sign-off before being treated as final.

## Distinguishing design choices in this build

Concrete, code-grounded choices to check against the approved lineup and
against generic "toxic trooper" tropes, to support originality review:

- The bandolier is a single diagonal strap from the left shoulder to the
  right hip with unevenly sized canisters; each canister's own long axis
  runs **across** the strap rather than along it, so they read as
  separate capped cylinders crossing the strap instead of a continuous
  diagonal tube.
- The two back tanks are mounted asymmetrically: the left tank hangs
  straight down with two external collar straps and a bracket to the
  torso, the right tank is shorter and angled outward/backward with its
  own collar straps and bracket, and only the right tank feeds the hose.
- The hose is a single multi-segment pipe (with distinct connector nubs
  at both ends) from the right tank's valve, over the shoulder, to the
  right mask filter — not a pair of symmetric hoses or a hose running
  down the spine.
- The mask is built from three stacked, differently-proportioned
  sections (a narrower upper goggle band with recessed eye sockets, a
  wider lower breathing box, and a narrower tapered tip flush against
  it) rather than a single flat plate, with two separate flared filter
  assemblies mounted flush on the lower section's sides rather than a
  single centered snout/trunk filter.
- The hair cap is three overlapping lobes (dome, back-swept nape lobe,
  forward temple tuft) rather than a single symmetric block, giving an
  asymmetric swept silhouette instead of a bowl cut.
- The apron is a tapered two-tier bib with an asymmetric longer flap on
  the left side, plus a small original diamond hazard badge, rather than
  a uniform symmetric skirt with no markings.
- Shoulder, forearm and shin armor panels are dark-contrast accents,
  offset outward so they sit visibly proud of the suit's limb cylinders,
  breaking up the silhouette into readable protective sections.

Record any further distinguishing decisions made during follow-up
modeling passes in DECISIONS.md so this list stays current.

## What a human must still validate

The agent that wrote this script has no Blender execution environment
and has not run any of the checks below; the harness runs the script,
saves/exports/renders, and a validator checks structure, but only a
human can confirm visual/creative fit. Before using this build as a
basis for rigging or final modeling, a human should:

1. Review the harness's rendered front/side/three-quarter previews
   against `references/character-lineup.png` for silhouette weight,
   chunkiness, and overall Roblox-style readability, and confirm the
   hair now sits flush on the scalp with no visible gap, and that the
   mask taper, limb panels, and tank straps/brackets read clearly rather
   than as buried or floating geometry.
2. Confirm the tapered mask reads clearly as a toxic/chemical respirator
   (lens visibly proud of the mask surface and seated in a socket,
   filters flush-mounted and readable on the lower section) and is
   distinct from any specific third-party design.
3. Confirm the back-tank/strap/bracket arrangement reads as deliberately
   asymmetric, securely mounted hardware rather than clipping geometry.
4. Confirm the re-spaced bandolier/canisters read as separate glowing
   chemical containers crossing the chest strap, and don't clip
   distractingly through the apron or arms.
5. Confirm the palette direction (mustard suit, black/grey panels, green
   glow accents) and the new apron hazard marking before treating
   `PROPOSED_COLORS` as final.
6. Record approval or requested changes in DECISIONS.md/PROGRESS.md per
   COLLABORATION.md before this build is used as the basis for rigging.
