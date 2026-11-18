# Miasma blockout script

`miasma_blockout.py` generates a reproducible, primitives-only blockout of
the original Miasma hero concept (Toxic Strategist) inside a single
`Miasma_Blockout` collection: chunky torso/limbs, respirator mask with
filters, twin back-mounted chemical tanks with harness straps, and
protective suit panels (chest, shoulders, forearms, shins).

## Running it

Headless (no GUI, Blender 5.1), in-memory only -- this does **not** write
anything to disk; the generated scene disappears when Blender exits unless
you use the save workflow below:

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

## Saving output for inspection

`build_miasma_blockout()` never touches the filesystem. To persist the
result so a human can open and inspect it after the headless run exits,
opt in explicitly with the `--save` CLI flag (after Blender's own `--`
argument separator):

```
blender --background --python blender/scripts/miasma_blockout.py -- \
    --save /tmp/miasma_blockout.blend
```

This refuses to overwrite an existing file unless you also pass
`--overwrite`:

```
blender --background --python blender/scripts/miasma_blockout.py -- \
    --save /tmp/miasma_blockout.blend --overwrite
```

The same protection is available programmatically via
`save_blockout_output(filepath, overwrite=False)`, which raises
`FileExistsError` instead of silently clobbering a file.

## Idempotency and scope

Every run:
- Checks that any existing `Miasma_Blockout` collection, and every object
  inside it, carries this script's internal owner marker before touching
  anything. If the collection, an object inside it, or any
  `Miasma_Mat_*` material name already exists but was **not** created by
  this script (name collision with unrelated content, an object linked
  into other collections too, or a material also assigned to an object
  outside this collection), the script raises an error and aborts rather
  than deleting or mutating that content.
- Once those checks pass, removes and rebuilds only the `Miasma_Blockout`
  collection (and its own meshes), and reuses/updates only its own
  `Miasma_Mat_*` materials by name (no duplicate `.001` materials pile up).
- Applies all object transforms (location/rotation/scale baked into mesh
  data, objects reset to identity) so exported/placed geometry is clean.

This is a safety check, not an absolute guarantee -- if a run aborts,
read the error message before deciding how to proceed (e.g. rename the
foreign collection/material, or investigate why an object is shared).

## Naming convention

All objects are prefixed `Miasma_`, grouped by body part, with `_L`/`_R`
suffixes for paired left/right parts, e.g. `Miasma_Torso`,
`Miasma_Mask_Body`, `Miasma_Mask_Filter_L`, `Miasma_Tank_R`,
`Miasma_SuitPanel_Forearm_L`. Harness straps are built as two routed
segments per side: `Miasma_Harness_Strap_{L,R}_Top` (across the shoulder)
and `Miasma_Harness_Strap_{L,R}_Back` (down the back to the tank).

## PROPOSAL values

`PROPOSED_PROPORTIONS`, `PROPOSED_COLORS`, and `PROPOSED_LAYOUT` at the top
of the script are **blockout starting points, not approved canonical
specs**. They are not sourced from an approved numeric spec -- only from
MASTER_PLAN.md's description of Miasma's role and silhouette cues. Do not
treat these numbers, the pose angle, or the palette as final without
explicit user approval. Note: `tank_gap` is the clearance between the two
tanks' outer surfaces (not center-to-center distance); the tanks' center
offset from the midline is derived as `tank_radius + tank_gap / 2`.

## What a human must validate visually

Before this blockout informs modeling, compare it against
`references/character-lineup.png` and check:

1. **Silhouette weight** -- is the chunky, stylized readability close to the
   approved lineup's Miasma figure, or too slim/too bulky?
2. **Mask read** -- does the respirator mask + twin filters communicate the
   toxic/chemical theme clearly at a glance, distinct from a generic
   gas-mask or any protected third-party design? Confirm the lens visibly
   sits in front of the mask body's surface from the front and 3/4 views,
   not recessed into it.
3. **Tank placement** -- do the back tanks read clearly in side/back views
   without clipping into each other or excessively breaking the back
   silhouette or clipping through the torso/arms? Confirm the two tanks
   have a visible gap between them rather than overlapping.
4. **Harness routing** -- do the shoulder-to-tank straps read as sitting on
   top of the shoulder and along the back, rather than appearing to cut
   through the torso?
5. **Suit panels** -- do the chest/shoulder/forearm/shin panels suggest a
   protective suit mounted on the limb surfaces (not floating through the
   limb's center) without looking like disconnected floating boxes; check
   for distracting overlap/clipping (expected at blockout stage, but note
   anything that must change at model stage).
6. **Palette intent** -- are the placeholder colors (murky toxic green suit,
   worn mask, dull tank metal, hazard-yellow cap) in the right direction for
   later palette approval, independent of exact hex values?
7. **Proportions vs. target height** -- the script prints the proposed
   `total_height` against the actual stacked height on each run; confirm
   they're close, and flag if the A-pose arm/leg lengths look wrong next to
   the reference image.

Record approval or requested changes in DECISIONS.md/PROGRESS.md per
COLLABORATION.md before using this blockout as the basis for final
modeling.
