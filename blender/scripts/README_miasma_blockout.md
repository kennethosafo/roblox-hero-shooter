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

Or paste the file into Blender's Scripting tab and run it. Re-running is
safe: if a `Miasma` collection already exists, the script removes only
the objects inside it (and their now-unused mesh data) before rebuilding,
so it never touches unrelated scene content.

## Parts list

All objects are linked into the `Miasma` collection, named
`Miasma_<Part>[_L|_R]`, with a material whose `diffuse_color` and
Principled BSDF Base Color match (glowing parts also drive Emission):

| Part | Object name(s) | Notes |
|---|---|---|
| Torso | `Miasma_Torso` | beveled box, suit material |
| Head | `Miasma_Head` | neck cylinder + head sphere, one mesh |
| Mask/Respirator | `Miasma_Mask` | beveled box over the lower face |
| Lens | `Miasma_Lens_L`, `_R` | emissive green, protrudes past the mask surface |
| Filter | `Miasma_Filter_L`, `_R` | angled cylinders on the mask cheeks |
| Hair | `Miasma_Hair` | small dark tuft visible above/behind the mask |
| Arm_Upper / Arm_Lower | `Miasma_Arm_Upper_{L,R}`, `Miasma_Arm_Lower_{L,R}` | straight A-pose limb chain |
| Hand | `Miasma_Hand_L`, `_R` | chunky glove box at the wrist |
| Leg_Upper / Leg_Lower | `Miasma_Leg_Upper_{L,R}`, `Miasma_Leg_Lower_{L,R}` | thigh/shin cylinders |
| Boot | `Miasma_Boot_L`, `_R` | beveled box, dark material |
| Apron | `Miasma_Apron` | main panel + an asymmetric longer left-side flap |
| Belt | `Miasma_Belt` | waist band + small front buckle |
| Bandolier | `Miasma_Bandolier` | single strap routed shoulder-to-hip (not a straight symmetric chest strap) |
| Canister | `Miasma_Canister_1`..`4` | glowing lime-green, uneven lengths/radii/spacing along the bandolier |
| Tank | `Miasma_Tank_L`, `_R` | distinct mounting: left tank vertical, right tank angled/shorter |
| Hose | `Miasma_Hose` | three-segment pipe from the right tank's valve, over the shoulder, to the right filter |

Total height is ~2.00 m (feet at z = 0, head top at z ≈ 2.00), within the
1.8–2.2 m contract range with margin on both sides.

## Rigging notes

Every object's mesh geometry is authored directly in world space and
then re-centered so `object.location` sits at a sensible joint pivot
(ankle, knee, hip, neck base, shoulder, elbow, wrist, head center, strap
and tank attachment points), while `rotation_euler` stays `(0, 0, 0)`
and `scale` stays `(1, 1, 1)`. This means rotation/scale are already
"applied" by construction and object origins are ready to parent to a
future skeleton without any further transform cleanup. Actual bone
creation/weighting is out of scope for this task.

## Roblox import notes

- The harness exports `Miasma.fbx` from the saved `.blend`; when
  bringing that FBX into Roblox Studio, verify the import scale lands at
  1 Blender metre ≈ 1 Roblox stud (confirm against Studio's own
  measurement tools rather than assuming) and correct the importer's
  scale factor if it does not.
- Keep the `Miasma_` prefix and part names intact through import so
  parts stay identifiable for a later rigging/skinning pass.
- This is still a blockout: expect to re-topologize/clean up overlapping
  geometry (e.g. apron vs. legs, canisters vs. apron) once a real rig and
  skin weights are in place.

## PROPOSAL values

`PROPOSED_COLORS` and all the proportion constants near the top of
`miasma_blockout.py` are initial production values for this blockout,
not an approved numeric specification. They concretize MASTER_PLAN.md's
description of Miasma (Toxic Strategist) and the approved lineup image,
but still require human visual sign-off before being treated as final.

## Distinguishing design choices in this build

Concrete, code-grounded choices to check against the approved lineup and
against generic "toxic trooper" tropes, to support originality review:

- The bandolier is a single strap routed shoulder-to-hip with unevenly
  sized, unevenly spaced canisters, not a uniform symmetric row across
  the chest.
- The two back tanks are mounted asymmetrically: the left tank stands
  vertical, the right tank is shorter and mounted at an outward/backward
  angle, and only the right tank feeds the hose.
- The hose is a single three-segment pipe from the right tank's valve,
  over the shoulder, to the right mask filter — not a pair of symmetric
  hoses or a hose running down the spine.
- The mask has two separate angled filter cylinders on the cheeks rather
  than a single centered snout/trunk filter.
- The apron has an asymmetric longer flap on the left side rather than a
  uniform symmetric skirt.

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
   chunkiness, and overall Roblox-style readability.
2. Confirm the mask reads clearly as a toxic/chemical respirator (lens
   visibly proud of the mask surface, filters readable) and is distinct
   from any specific third-party design.
3. Confirm the back-tank/hose arrangement reads as deliberately
   asymmetric rather than as a rendering glitch or misplaced geometry.
4. Confirm the bandolier/canisters read as glowing chemical canisters
   and don't clip distractingly through the apron or arms.
5. Confirm the palette direction (mustard suit, black/grey panels, green
   glow accents) before treating `PROPOSED_COLORS` as final.
6. Record approval or requested changes in DECISIONS.md/PROGRESS.md per
   COLLABORATION.md before this build is used as the basis for rigging.
