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

Before validating or exporting any collection, the script checks `export_settings.json` itself:
`validation.*` must contain the expected keys with the expected types (booleans, valid regex
strings), `fbx_export_settings` must be present, `object_types` (if given) must only contain
types Blender's FBX exporter supports (`EMPTY`, `CAMERA`, `LIGHT`, `ARMATURE`, `MESH`, `OTHER`),
and `batch_mode` must be `"OFF"`. Malformed settings fail loudly before touching the collection.
`batch_mode` is locked to `OFF` because this script always exports exactly one named collection
per invocation; any other batch mode would produce multiple output files and break that
guarantee.

Internally, `object_types` is supplied in the JSON as a plain list (JSON has no set type) and the
script converts it to a Python `set` before calling Blender's FBX operator, since that is the
type its `object_types` enum-flag property expects.

## What validation checks (blocking vs. informational)

Run before every export. Blocking errors stop the export; informational reports never do (there
are intentionally no hard polygon/material budgets yet, per MASTER_PLAN.md).

Blocking:
- **Applied transforms** — each object's local rotation and scale must be identity (location is
  not required to be zero, since placement within a collection is legitimate). Apply with
  Ctrl+A in Blender.
- **Object/bone naming** — must match the configured regex patterns.
- **Missing UVs** — every mesh must have at least one UV layer.
- **N-gons** — faces with more than 4 sides are flagged; triangulate or quad-fill them.

Informational only (printed, never fails the build; each can be disabled via its
`validation.report_*` toggle in the JSON):
- **Material count** — number of distinct materials referenced across the collection's meshes.
- **Triangle count** — total triangles, evaluated with the same `fbx_export_settings.use_mesh_modifiers`
  flag used for export. If that flag is `true`, modifiers are evaluated through the depsgraph
  before counting (matching what the exporter will actually write); if `false`, the base mesh is
  counted instead. Armature modifiers deform but do not change triangle/vertex counts, so this
  number is stable regardless of the rig's current pose.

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
non-zero status and prints clear error messages to stderr on any configuration error, validation
failure, missing collection, bad settings file, or export failure — there is no network access
anywhere in this pipeline.

## Extending to other heroes

This script is collection-name-driven and config-driven, so the same command works for every
hero: put each character's editable rig/mesh in its own named collection inside its `.blend`
source file, then run the script with `--collection <HeroName>`.
