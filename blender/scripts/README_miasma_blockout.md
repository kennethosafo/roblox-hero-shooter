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
`PROPOSED_*` dictionaries at the top of the file. Colors in
`PROPOSED_COLORS` are read fresh every time `build_miasma_blockout()`
runs, so editing that dict and calling it again (without restarting
Blender) does update the materials.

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
- Checks that any existing `Miasma_Blockout` collection carries this
  script's owner marker, has no foreign child collections, is not linked
  into any other collection or scene, and is not used as a Collection
  Instance anywhere.
- Checks that every object inside it carries the owner marker, is
  single-user, is linked into no other collection, has no externally
  parented children, and (for meshes) owns single-user mesh data that
  also carries the owner marker.
- Checks that no external object parents to, constrains to, or
  modifier-targets an owned object.
- Checks that every `Miasma_Mat_*` material name either doesn't exist yet,
  or carries the owner marker AND is not assigned -- via any object's
  material slots (any object type) or via any mesh/curve/metaball/
  grease-pencil datablock, used or unused -- to anything outside this
  collection.
- If any of the above fails, the script raises an error and aborts rather
  than deleting or mutating that content.
- Once those checks pass, removes and rebuilds only the `Miasma_Blockout`
  collection (and its own owned meshes), and reuses/updates only its own
  `Miasma_Mat_*` materials by name (no duplicate `.001` materials pile up).
- Applies all object transforms (location/rotation/scale baked into mesh
  data, objects reset to identity) so exported/placed geometry is clean.

This is a safety check, not an absolute guarantee -- if a run aborts,
read the error message before deciding how to proceed (e.g. rename the
foreign collection/material, or investigate why an object/mesh is shared).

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

## Distinguishing design choices already in this blockout

These are concrete, code-grounded choices a reviewer can check against the
approved lineup and against generic "toxic trooper" tropes, to help record
why this reads as original rather than a recreation of any specific
third-party character:

- The harness is two short, deliberately routed segments per side (across
  the top of the shoulder, then down the back to the tank) rather than a
  single diagonal bandolier strap across the chest.
- The mask has two separate filter cylinders angled outward and forward
  from the mask body, rather than a single centered trunk/snout filter.
- Tank caps are bright hazard-yellow and proportionally small relative to
  the tank body, for an industrial-canister read rather than rounded
  scuba-style tanks.
- Suit reinforcement is expressed as discrete rectangular panels (chest,
  shoulders, forearms, shins) mounted on the limb/torso surfaces, rather
  than a single continuous coverall silhouette.
- The head/mask is built from two overlapping ellipsoids (head, then a
  smaller offset mask body) rather than a single faceted/angular mask
  shape.

Record any additional distinguishing decisions made during modeling in
DECISIONS.md so this list stays current.

## What a human must validate

The agent that wrote this script has no Blender execution environment
available and has **not** run any of the checks below. All of the
following must be performed and the results recorded (DECISIONS.md /
PROGRESS.md) before this blockout is used as a basis for modeling:

1. **Clean run**: execute the headless command above against Blender
   5.1.1 with no pre-existing `Miasma_Blockout` content. Confirm it
   completes with no errors/tracebacks and the printed object count and
   height comparison look sane.
2. **Idempotency / repeat-build check**: run it again immediately
   afterward (same session or a fresh one). Confirm it completes with no
   errors, produces the same object count, and does not create duplicate
   `.001`-suffixed materials or meshes.
3. **Scene-preservation check**: before a rerun, add an unrelated object,
   an unrelated collection, and a material with an unrelated name to the
   scene. Confirm the rerun leaves all of them completely untouched.
4. **Negative/ownership checks**: rename an unrelated collection or
   material to collide with `Miasma_Blockout` or a `Miasma_Mat_*` name
   (without the owner marker), then rerun. Confirm the script raises a
   clear error and makes no changes, rather than deleting/mutating that
   content.
5. **Save workflow**: run with `--save <path>`, confirm the `.blend` is
   written; run again with `--save <path>` (no `--overwrite`) and confirm
   it raises `FileExistsError`; rerun with `--overwrite` and confirm it
   replaces the file.
6. **Visual comparison**: open the result, capture front/side/back
   viewport screenshots or renders, and compare against
   `references/character-lineup.png` on:
   - **Silhouette weight** -- chunky/stylized readability vs. too
     slim/too bulky.
   - **Mask read** -- does the respirator + twin filters read clearly as
     toxic/chemical and distinct from a generic gas mask or any
     protected third-party design? Confirm the lens visibly sits in
     front of the mask body's surface, not recessed into it.
   - **Tank placement** -- clear in side/back views, visible gap between
     the two tanks, no clipping into the torso/arms.
   - **Harness routing** -- after this round's fix, confirm the top strap
     segment now visibly sits on/above the shoulder surface (not mostly
     buried) and the back segment reads as running down the back to the
     tank, not through the torso.
   - **Suit panels** -- read as mounted on limb/torso surfaces, not
     floating through the limb's center; note any distracting
     clipping/overlap expected to change at model stage.
   - **Palette intent** -- placeholder colors in the right direction for
     later palette approval, independent of exact hex values.
   - **Proportions** -- compare the script's printed proposed vs. actual
     stacked height, and the A-pose arm/leg lengths, against the
     reference image.

Record approval or requested changes in DECISIONS.md/PROGRESS.md per
COLLABORATION.md before using this blockout as the basis for final
modeling. A code review alone cannot establish originality or art-
direction fit -- only this visual comparison can.
