# Blender → Roblox export pipeline

Reusable, reproducible pipeline for validating and exporting stylized character
assets from Blender 5.1 to Roblox-ready FBX files. Targets the Miasma vertical
slice first (per MASTER_PLAN.md Phase 1) and is meant to scale to the remaining
seven heroes.

## Folder layout

This pipeline only ships the script and config below; the asset folders are
created as real assets are produced, following this convention:

- `blender/scripts/validate_and_export.py` — the headless validation/export script (this pipeline).
- `blender/pipeline/export_settings.json` — data-driven validation rules and FBX export settings.
- `blender/source/` — editable `.blend` source files (one per character/prop). These are the
  authoritative, hand-edited files.
- `blender/exports/` — generated `.fbx` files produced by this script. Treat these as build
  output: regenerate from `blender/source/` rather than hand-editing, and it is safe to delete
  and re-export them at any time.

**Git LFS:** not yet decided. COLLABORATION.md requires a Git LFS strategy to be chosen before
large binary assets are added to the repository. Whether `.blend` sources and exports should
always be committed is conditional on that decision — do not commit sizable binary assets until
the LFS strategy is chosen; flag it to the user/Codex first.

## Naming conventions

Object and bone names must match the regex patterns in `export_settings.json`
(`validation.required_name_pattern` / `validation.bone_name_pattern`). The default is
`^[A-Za-z0-9_]+$`: letters, numbers, and underscores only. This rejects spaces, dots, and
Blender's auto-numbered duplicate suffixes (e.g. `Cube.001`), forcing every exported object and
bone to have a deliberate, unique name. Adjust the patterns in the JSON file if a different
convention (e.g. a bone namespace prefix) is adopted later — do not hardcode naming rules in the
script.

## Configuration validation

Before validating or exporting any collection, the script checks `export_settings.json` itself
and fails loudly on any problem:

- `validation` must be present and contain **all** of: `required_name_pattern`,
  `bone_name_pattern` (valid regex strings), and the boolean toggles
  `require_applied_transforms`, `require_uv_map`, `flag_ngons`, `report_triangle_count`,
  `report_material_count`. A missing key is rejected, not silently defaulted — the script no
  longer makes assumptions about which checks you intended to enable.
- `fbx_export_settings` must be present. Every key in it is checked against a fixed allow-list of
  the FBX exporter's actual supported properties (scale, axes, bone axes, modifier/animation
  flags, path/metadata options, etc.); **unknown keys are rejected** rather than silently passed
  through to `bpy.ops.export_scene.fbx`. Each recognized key is also checked for a valid
  type/range (e.g. `global_scale` must be a positive number, `axis_forward`/`axis_up` must be one
  of `X/Y/Z/-X/-Y/-Z`, `object_types` must be a non-empty list drawn only from
  `EMPTY/CAMERA/LIGHT/ARMATURE/MESH/OTHER`).
- `global_scale`, `apply_unit_scale`, `apply_scale_options`, `axis_forward`, `axis_up`,
  `object_types`, `use_mesh_modifiers`, and `batch_mode` are **required** keys — the minimum set
  needed to pin down reproducible scale, orientation, and object-set behavior. Omitting any of
  them fails validation before the collection is even touched.
- `axis_forward` and `axis_up` must reference different axes (e.g. `Y` and `-Y`, or `Y` and `Y`,
  are rejected as conflicting); the same conflict check applies to `primary_bone_axis` and
  `secondary_bone_axis` when both are present.
- `batch_mode` must be `"OFF"`, because this script always exports exactly one named collection
  per invocation; any other batch mode would produce multiple output files and break that
  guarantee.

Internally, `object_types` is supplied in the JSON as a plain list (JSON has no set type) and the
script converts it to a Python `set` before calling Blender's FBX operator, since that is the
type its `object_types` enum-flag property expects.

## What gets validated and exported (object_types and collection isolation)

`collection.all_objects` already recurses into nested collections, so everything placed in a
child collection under the named export collection is included. From that full object set, the
script computes the **eligible set**: only objects whose Blender type maps to one of the types
listed in `fbx_export_settings.object_types` (e.g. a `CURVE` object is excluded if `object_types`
only lists `MESH`/`ARMATURE`/`EMPTY`). All validation checks, the triangle/material report, and
the export itself operate on this same eligible set — an object excluded by `object_types` is
never validated, reported on, or expected to appear in the FBX.

If no object in the collection matches the configured `object_types`, the script fails loudly
instead of silently producing an empty or near-empty export.

**Rig dependency check:** for every eligible mesh, the script inspects its Armature modifier(s)
(and armature-type parent, if any). If the referenced armature object is not itself part of the
same collection (including nested sub-collections), validation fails — exporting the collection
in isolation would otherwise produce an unskinned or broken mesh in Roblox, since the armature it
depends on would not be included in the FBX.

## What validation checks (blocking vs. informational)

Run before every export. Blocking errors stop the export; informational reports never do (there
are intentionally no hard polygon/material budgets yet, per MASTER_PLAN.md).

Blocking:
- **Applied transforms** — each object's local rotation and scale must be identity (location is
  not required to be zero, since placement within a collection is legitimate). Apply with
  Ctrl+A in Blender.
- **Object/bone naming** — must match the configured regex patterns.
- **Rig dependencies** — any armature a mesh's Armature modifier (or armature parent) points to
  must be inside the exported collection.
- **Missing UVs** — every eligible mesh must have at least one UV layer.
- **N-gons** — faces with more than 4 sides are flagged; triangulate or quad-fill them.

The UV and n-gon checks, and the material/triangle report below, all run against **the same
evaluated geometry**: if `fbx_export_settings.use_mesh_modifiers` is `true` (the default), the
mesh is evaluated through the dependency graph (modifiers applied) before checking, matching what
the FBX exporter actually writes when `use_mesh_modifiers` is enabled; if `false`, the base mesh
is used for both, matching the exporter's un-evaluated path. This means a modifier that generates
n-gons or strips UVs, or that assigns different materials, will be caught — validation no longer
inspects different geometry than what gets exported.

Caveat: this evaluation happens at whatever pose/frame the `.blend` file is in when the script
runs. The Armature modifier itself only deforms vertex positions and never changes topology, so
triangle counts are stable across poses *if armature deformation is the only pose-dependent
modifier on the mesh*. If a mesh has another modifier stacked after the Armature modifier whose
result depends on the rig's current pose (e.g. a Shrinkwrap or Boolean targeting something that
moves with the rig), the triangle/material report and n-gon/UV checks can vary by pose. Validate
at a known rest pose for such meshes, or avoid pose-dependent modifiers in character rigs.

Informational only (printed, never fails the build; each can be disabled via its
`validation.report_*` toggle in the JSON):
- **Material count** — number of distinct materials referenced across the eligible meshes'
  evaluated geometry (so a modifier that reassigns materials is reflected correctly).
- **Triangle count** — total triangles from the same evaluated geometry described above.

## Export settings

`blender/pipeline/export_settings.json` controls the FBX exporter (axis orientation, scale,
bone axes, animation baking, etc.) so none of these conventions are hardcoded in the script.
Current defaults assume **1 Blender unit = 1 Roblox stud** and Roblox's commonly used `-Z
forward / Y up` axis convention; `global_scale` is the field to change if a different modeling
scale (e.g. real-world meters) is used instead. `apply_unit_scale` is set to `false` so the
exported scale depends only on `global_scale`, not on the current .blend file's Scene > Units >
Unit Scale setting — this keeps exports reproducible regardless of how an individual source file
has its scene units configured. This 1:1 stud convention has **not yet been confirmed** by an
actual Roblox Studio import — verify it by importing a known-size mesh and rig and comparing
dimensions in Studio, then adjust `global_scale` in the JSON (not the script) if scale or bone
orientation looks wrong.

The script always overrides `filepath`, `collection`, `use_selection`, `use_active_collection`,
and `batch_mode` regardless of what's in the JSON, so export always targets exactly the named
collection deterministically.

## Usage

Headless validation + export:

```
blender -b path/to/character.blend --python blender/scripts/validate_and_export.py -- \
    --collection Miasma --out blender/exports/Miasma.fbx
```

Validation only (omit `--out`):

```
blender -b path/to/character.blend --python blender/scripts/validate_and_export.py -- \
    --collection Miasma
```

Override the settings file (e.g. to test a different scale/axis profile):

```
blender -b path/to/character.blend --python blender/scripts/validate_and_export.py -- \
    --collection Miasma --out blender/exports/Miasma.fbx --settings blender/pipeline/export_settings.json
```

Paths may be relative to the current working directory or use Blender's `//`
blend-file-relative prefix (including for `--settings`, which is resolved with
`bpy.path.abspath` before being read); the script never assumes a user-specific absolute path.
The output directory is created automatically if it doesn't exist. The script exits with a
non-zero status (and prints a clear error to stderr) on any configuration error, validation
failure, missing collection, bad settings file, or export failure — there is no network access
anywhere in this pipeline.

## Extending to other heroes

This script is collection-name-driven and config-driven, so the same command works for every
hero: put each character's editable rig/mesh in its own named collection inside its `.blend`
source file, then run the script with `--collection <HeroName>`.

## Verification status (not yet performed)

The checks above have been implemented and reasoned through, but this implementation session has
no access to a Blender executable or any tool to run commands — so none of the following has
actually been executed yet. Before trusting this pipeline for real asset production, run and
record the results of:

1. A successful default export of a valid test collection using the documented command, confirmed
   by opening the resulting `.fbx`.
2. Invalid input (e.g. a mesh with an unapplied scale, or a name with a space) producing a
   non-zero exit code and the expected error message via the same documented command.
3. A malformed `export_settings.json` (missing required key, unknown `fbx_export_settings` key,
   conflicting `axis_forward`/`axis_up`) being rejected before touching the collection.
4. A mesh whose n-gons/missing UVs are produced only by a modifier (not present on the base mesh)
   being correctly caught by validation.
5. A mesh collection where the deforming armature lives in a different collection, confirming the
   rig-dependency check fails loudly.
6. Importing a known-size mesh and rig into Roblox Studio to confirm the `global_scale`/axis
   assumptions above actually produce correct dimensions, orientation, and deformation.

Until these are run and recorded, treat the "Roblox-ready" scale/axis defaults and the
"validation matches export" claims above as implemented-but-unverified, not confirmed.
