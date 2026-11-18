"""Validate a Blender collection against Roblox export conventions and export it to FBX.

Headless usage:
    blender -b <file.blend> --python blender/scripts/validate_and_export.py -- \
        --collection <name> --out <path.fbx> [--settings <path.json>]

If --out is omitted, the script only validates the collection and skips export.
Export settings and validation rules are read from export_settings.json so this
script never hardcodes scale/axis conventions or user-specific paths.
"""

import argparse
import json
import os
import re
import sys

import bpy

VALID_FBX_OBJECT_TYPES = {"EMPTY", "CAMERA", "LIGHT", "ARMATURE", "MESH", "OTHER"}


class ValidationError(Exception):
    pass


def parse_args():
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1:]
    else:
        argv = []

    parser = argparse.ArgumentParser(
        description="Validate and export a Blender collection to a Roblox-ready FBX."
    )
    parser.add_argument("--collection", required=True, help="Name of the collection to validate/export.")
    parser.add_argument("--out", default=None, help="Output .fbx path. Validation only if omitted.")
    parser.add_argument(
        "--settings",
        default=None,
        help="Path to export_settings.json. Defaults to blender/pipeline/export_settings.json next to this script.",
    )
    return parser.parse_args(argv)


def default_settings_path():
    script_dir = os.path.dirname(os.path.abspath(__file__))
    blender_root = os.path.dirname(script_dir)
    return os.path.join(blender_root, "pipeline", "export_settings.json")


def load_settings(path):
    resolved_path = bpy.path.abspath(path)
    if not os.path.isfile(resolved_path):
        raise ValidationError(f"Export settings file not found: {resolved_path}")
    with open(resolved_path, "r", encoding="utf-8") as handle:
        try:
            return json.load(handle)
        except json.JSONDecodeError as exc:
            raise ValidationError(f"Could not parse export settings JSON at {resolved_path}: {exc}")


def validate_settings(settings):
    if not isinstance(settings, dict):
        raise ValidationError("Export settings file must contain a JSON object.")

    validation_rules = settings.get("validation")
    if not isinstance(validation_rules, dict):
        raise ValidationError("Export settings must include a 'validation' object section.")

    for key in ("required_name_pattern", "bone_name_pattern"):
        pattern = validation_rules.get(key)
        if not isinstance(pattern, str):
            raise ValidationError(f"validation.{key} must be a string regex pattern.")
        try:
            re.compile(pattern)
        except re.error as exc:
            raise ValidationError(f"validation.{key} is not a valid regex: {exc}")

    for key in (
        "require_applied_transforms",
        "require_uv_map",
        "flag_ngons",
        "report_triangle_count",
        "report_material_count",
    ):
        if key in validation_rules and not isinstance(validation_rules[key], bool):
            raise ValidationError(f"validation.{key} must be a boolean.")

    fbx_settings = settings.get("fbx_export_settings")
    if not isinstance(fbx_settings, dict):
        raise ValidationError("Export settings must include an 'fbx_export_settings' object section.")

    object_types = fbx_settings.get("object_types")
    if object_types is not None:
        if not isinstance(object_types, list) or not all(isinstance(item, str) for item in object_types):
            raise ValidationError("fbx_export_settings.object_types must be a list of strings.")
        unknown = sorted(set(object_types) - VALID_FBX_OBJECT_TYPES)
        if unknown:
            raise ValidationError(
                f"fbx_export_settings.object_types contains unsupported type(s) {unknown}. "
                f"Valid types are: {sorted(VALID_FBX_OBJECT_TYPES)}."
            )

    batch_mode = fbx_settings.get("batch_mode", "OFF")
    if batch_mode != "OFF":
        raise ValidationError(
            "fbx_export_settings.batch_mode must be 'OFF'. This pipeline always exports exactly "
            "one named collection per invocation; any other batch mode would export multiple "
            "files and break that invariant."
        )


def resolve_collection(name):
    collection = bpy.data.collections.get(name)
    if collection is None:
        available = ", ".join(sorted(c.name for c in bpy.data.collections)) or "(none)"
        raise ValidationError(
            f"Collection '{name}' not found in this .blend file. Available collections: {available}"
        )
    return collection


def gather_objects(collection):
    objects = list(collection.all_objects)
    if not objects:
        raise ValidationError(f"Collection '{collection.name}' has no objects to validate or export.")
    return objects


def check_name(name, pattern, kind, errors):
    if not re.match(pattern, name):
        errors.append(
            f"{kind} name '{name}' does not match required pattern '{pattern}' "
            "(likely contains spaces, dots, or a default/duplicate suffix like '.001')."
        )


def check_applied_transform(obj, epsilon, errors):
    _loc, rot, scale = obj.matrix_basis.decompose()
    if any(abs(component - 1.0) > epsilon for component in scale):
        errors.append(
            f"Object '{obj.name}' has an unapplied scale {tuple(round(s, 4) for s in scale)}. "
            "Apply scale (Ctrl+A > Scale) before export."
        )
    identity_quat_diff = sum(abs(a - b) for a, b in zip(rot, (1.0, 0.0, 0.0, 0.0)))
    if identity_quat_diff > epsilon:
        errors.append(
            f"Object '{obj.name}' has an unapplied rotation. Apply rotation (Ctrl+A > Rotation) before export."
        )


def check_uvs(obj, errors):
    if obj.type != "MESH":
        return
    if len(obj.data.uv_layers) == 0:
        errors.append(f"Mesh '{obj.name}' has no UV map. Add and unwrap a UV layer before export.")


def check_ngons(obj, errors):
    if obj.type != "MESH":
        return
    ngon_count = sum(1 for polygon in obj.data.polygons if polygon.loop_total > 4)
    if ngon_count > 0:
        errors.append(
            f"Mesh '{obj.name}' has {ngon_count} n-gon face(s) (faces with more than 4 sides). "
            "Triangulate or quad-fill them before export."
        )


def collect_report(objects, depsgraph, settings):
    validation_rules = settings.get("validation", {})
    fbx_settings = settings.get("fbx_export_settings", {})
    use_modifiers = fbx_settings.get("use_mesh_modifiers", True)
    want_materials = validation_rules.get("report_material_count", True)
    want_triangles = validation_rules.get("report_triangle_count", True)

    material_names = set()
    triangle_count = 0

    for obj in objects:
        if obj.type != "MESH":
            continue

        if want_materials:
            for slot in obj.material_slots:
                if slot.material is not None:
                    material_names.add(slot.material.name)

        if want_triangles:
            if use_modifiers:
                eval_obj = obj.evaluated_get(depsgraph)
                mesh = eval_obj.to_mesh()
                mesh.calc_loop_triangles()
                triangle_count += len(mesh.loop_triangles)
                eval_obj.to_mesh_clear()
            else:
                mesh = obj.data
                mesh.calc_loop_triangles()
                triangle_count += len(mesh.loop_triangles)

    report = {}
    if want_materials:
        report["material_count"] = len(material_names)
    if want_triangles:
        report["triangle_count"] = triangle_count
    return report


def validate(collection, settings):
    rules = settings.get("validation", {})
    object_pattern = rules.get("required_name_pattern", r"^[A-Za-z0-9_]+$")
    bone_pattern = rules.get("bone_name_pattern", r"^[A-Za-z0-9_]+$")
    epsilon = 1e-4

    objects = gather_objects(collection)
    errors = []

    for obj in objects:
        if rules.get("require_applied_transforms", True):
            check_applied_transform(obj, epsilon, errors)
        check_name(obj.name, object_pattern, "Object", errors)
        if rules.get("require_uv_map", True):
            check_uvs(obj, errors)
        if rules.get("flag_ngons", True):
            check_ngons(obj, errors)
        if obj.type == "ARMATURE":
            for bone in obj.data.bones:
                check_name(bone.name, bone_pattern, "Bone", errors)

    depsgraph = bpy.context.evaluated_depsgraph_get()
    report = collect_report(objects, depsgraph, settings)

    return objects, errors, report


def print_report(collection_name, objects, report):
    print(f"[validate_and_export] Collection '{collection_name}': {len(objects)} object(s).")
    if "material_count" in report:
        print(f"[validate_and_export] Material count: {report['material_count']} (informational, no hard budget).")
    if "triangle_count" in report:
        print(
            f"[validate_and_export] Triangle count: {report['triangle_count']} "
            "(informational, no hard budget; computed with the same use_mesh_modifiers setting used for export)."
        )


def export_fbx(collection_name, out_path, settings):
    out_path = bpy.path.abspath(out_path)
    out_dir = os.path.dirname(out_path)
    if out_dir and not os.path.isdir(out_dir):
        os.makedirs(out_dir, exist_ok=True)

    export_kwargs = dict(settings.get("fbx_export_settings", {}))
    if "object_types" in export_kwargs:
        export_kwargs["object_types"] = set(export_kwargs["object_types"])
    export_kwargs.setdefault("check_existing", False)
    export_kwargs["filepath"] = out_path
    export_kwargs["collection"] = collection_name
    export_kwargs["use_selection"] = False
    export_kwargs["use_active_collection"] = False
    export_kwargs["batch_mode"] = "OFF"

    result = bpy.ops.export_scene.fbx(**export_kwargs)
    if result != {"FINISHED"}:
        raise ValidationError(f"FBX export did not finish successfully: {result}")

    print(f"[validate_and_export] Exported '{collection_name}' to {out_path}")


def main():
    args = parse_args()
    settings_path = args.settings or default_settings_path()

    try:
        settings = load_settings(settings_path)
        validate_settings(settings)
        collection = resolve_collection(args.collection)
        objects, errors, report = validate(collection, settings)
        print_report(args.collection, objects, report)

        if errors:
            print("[validate_and_export] Validation FAILED:", file=sys.stderr)
            for error in errors:
                print(f"  - {error}", file=sys.stderr)
            sys.exit(1)

        print("[validate_and_export] Validation passed.")

        if args.out:
            export_fbx(args.collection, args.out, settings)
        else:
            print("[validate_and_export] No --out supplied; validation-only run, skipping export.")

    except ValidationError as exc:
        print(f"[validate_and_export] ERROR: {exc}", file=sys.stderr)
        sys.exit(1)
    except Exception as exc:  # fail loudly with one clear message instead of a bare traceback
        print(f"[validate_and_export] UNEXPECTED ERROR: {exc}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
