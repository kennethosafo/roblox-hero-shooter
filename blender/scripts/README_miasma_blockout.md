# Miasma blockout script

`miasma_blockout.py` generates a reproducible, primitives-only blockout of
the original Miasma hero concept (Toxic Strategist) inside a single
`Miasma_Blockout` collection: chunky torso/limbs, respirator mask with
filters, twin back-mounted chemical tanks with harness straps, and
protective suit panels (chest, shoulders, forearms, shins).

## Running it

Headless (no GUI, Blender 5.1):

```
blender --background --python blender/scripts/miasma_blockout.py
```

Inside Blender's Scripting tab, open the file and run the script, or:

```python
exec(open("blender/scripts/miasma_blockout.py").read())
```

To rebuild with edited parameters without restarting Blender, re-run the
script, or call `build_miasma_blockout()` again after editing the
`PROPOSED_*` dictionaries at the top of the file.

## Idempotency and scope

Every run:
- Removes only the `Miasma_Blockout` collection (and its own meshes) if it
  already exists, then rebuilds it from scratch.
- Reuses/updates only its own `Miasma_Mat_*` placeholder materials by name
  (no duplicate `.001` materials pile up).
- Never touches any other collection, object, material, or scene setting.
- Applies all object transforms (location/rotation/scale baked into mesh
  data, objects reset to identity) so exported/placed geometry is clean.

## Naming convention

All objects are prefixed `Miasma_`, grouped by body part, with `_L`/`_R`
suffixes for paired left/right parts, e.g. `Miasma_Torso`,
`Miasma_Mask_Body`, `Miasma_Mask_Filter_L`, `Miasma_Tank_R`,
`Miasma_SuitPanel_Forearm_L`, `Miasma_Harness_Strap_R`.

## PROPOSAL values

`PROPOSED_PROPORTIONS`, `PROPOSED_COLORS`, and `PROPOSED_LAYOUT` at the top
of the script are **blockout starting points, not approved canonical
specs**. They are not sourced from an approved numeric spec — only from
MASTER_PLAN.md's description of Miasma's role and silhouette cues. Do not
treat these numbers, the pose angle, or the palette as final without
explicit user approval.

## What a human must validate visually

Before this blockout informs modeling, compare it against
`references/character-lineup.png` and check:

1. **Silhouette weight** — is the chunky, stylized readability close to the
   approved lineup's Miasma figure, or too slim/too bulky?
2. **Mask read** — does the respirator mask + twin filters communicate the
   toxic/chemical theme clearly at a glance, distinct from a generic
   gas-mask or any protected third-party design?
3. **Tank placement** — do the back tanks read clearly in side/back views
   without excessively breaking the back silhouette or clipping through the
   torso/arms?
4. **Suit panels** — do the chest/shoulder/forearm/shin panels suggest a
   protective suit without looking like disconnected floating boxes; check
   for distracting overlap/clipping (expected at blockout stage, but note
   anything that must change at model stage).
5. **Palette intent** — are the placeholder colors (murky toxic green suit,
   worn mask, dull tank metal, hazard-yellow cap) in the right direction for
   later palette approval, independent of exact hex values?
6. **Proportions vs. target height** — the script prints the proposed
   `total_height` against the actual stacked height on each run; confirm
   they're close, and flag if the A-pose arm/leg lengths look wrong next to
   the reference image.

Record approval or requested changes in DECISIONS.md/PROGRESS.md per
COLLABORATION.md before using this blockout as the basis for final
modeling.
