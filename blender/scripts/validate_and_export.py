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

BLENDER_TO_FBX_TYPE = {
    "MESH": "MESH",
    "ARMATURE": "ARMATURE",
    "EMPTY": "EMPTY",
    "CAMERA": "CAMERA",
    "LIGHT": "LIGHT",
}

FBX_AXIS_VALUES = {"X", "Y", "Z", "-X", "-Y", "-Z"}

REQUIRED_VALIDATION_KEYS = {
    "required_name_pattern",
    "bone_name_pattern",
    "require_applied_transforms",
    "require_uv_map",
    "flag_ngons",
    "report_triangle_count",
    "report_material_count",
}

REQUIRED_FBX_KEYS = {
    "global_scale",
    "apply_unit_scale",
    "apply_scale_options",
    "axis_forward",
    "axis_up",
    "object_types",
    "use_mesh_modifiers",
    "batch_mode",
}


def _is_bool(value):
    return isinstance(value, bool)


def _is_positive_number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool) and value > 0


def _is_nonnegative_number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool) and value >= 0


def _is_object_types_list(value):
    if not isinstance(value, list) or not value:
        return False
    if not all(isinstance(item, str) for item in value):
        return False
    return set(value) <= VALID_FBX_OBJECT_TYPES


def _axis_letter(value):
    return value[-1]


# Keys the Blender FBX exporter (bpy.ops.export_scene.fbx) actually supports, with a
# validator for each. batch_mode is intentionally not here: it is checked separately
# below with its own explanatory error message, but it is still a recognized and
# required key (see ALL_FBX_KEYS / REQUIRED_FBX_KEYS).
FBX_SETTING_VALIDATORS = {
    "global_scale": _is_positive_number,
    "apply_unit_scale": _is_bool,
    "apply_scale_options": lambda v: v in {"FBX_SCALE_NONE", "FBX_SCALE_UNITS", "FBX_SCALE_CUSTOM", "FBX_SCALE_ALL"},
    "axis_forward": lambda v: v in FBX_AXIS_VALUES,
    "axis_up": lambda v: v in FBX_AXIS_VALUES,
    "object_types": _is_object_types_list,
    "use_mesh_modifiers": _is_bool,
    "mesh_smooth_type": lambda v: v in {"OFF", "FACE", "EDGE"},
    "use_tspace": _is_bool,
    "use_triangles": _is_bool,
    "add_leaf_bones": _is_bool,
    "primary_bone_axis": lambda v: v in FBX_AXIS_VALUES,
    "secondary_bone_axis": lambda v: v in FBX_AXIS_VALUES,
    "use_armature_deform_only": _is_bool,
    "armature_nodetype": lambda v: v in {"NULL", "ROOT", "LIMBNODE"},
    "bake_anim": _is_bool,
    "bake_anim_use_all_bones": _is_bool,
    "bake_anim_use_nla_strips": _is_bool,
    "bake_anim_use_all_actions": _is_bool,
    "bake_anim_force_startend_keying": _is_bool,
    "bake_anim_step": _is_positive_number,
    "bake_anim_simplify_factor": _is_nonnegative_number,
    "path_mode": lambda v: v in {"AUTO", "ABSOLUTE", "RELATIVE", "MATCH", "STRIP", "COPY"},
    "embed_textures": _is_bool,
    "use_metadata": _is_bool,
    "check_existing": _is_bool,
}

ALL_FBX_KEYS = set(FBX_SETTING_VALIDATORS) | {"batch_mode"}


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

    missing_validation_keys = sorted(REQUIRED_VALIDATION_KEYS - validation_rules.keys())
    if missing_validation_keys:
        raise ValidationError(
            f"Export settings 'validation' section is missing required key(s): {missing_validation_keys}"
        )

    for key in ("required_name_pattern", "bone_name_pattern"):
        pattern = validation_rules[key]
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
        if not isinstance(validation_rules[key], bool):
            raise ValidationError(f"validation.{key} must be a boolean.")

    fbx_settings = settings.get("fbx_export_settings")
    if not isinstance(fbx_settings, dict):
        raise ValidationError("Export settings must include an 'fbx_export_settings' object section.")

    unknown_keys = sorted(set(fbx_settings.keys()) - ALL_FBX_KEYS)
    if unknown_keys:
        raise ValidationError(
            f"fbx_export_settings contains unsupported keyword(s) {unknown_keys}. "
            f"Supported keys are: {sorted(ALL_FBX_KEYS)}."
        )

    missing_fbx_keys = sorted(REQUIRED_FBX_KEYS - fbx_settings.keys())
    if missing_fbx_keys:
        raise ValidationError(
            f"fbx_export_settings is missing required key(s) needed for reproducible export: {missing_fbx_keys}"
        )

    for key, value in fbx_settings.items():
        if key == "batch_mode":
            continue
        validator = FBX_SETTING_VALIDATORS[key]
        if not validator(value):
            raise ValidationError(f"fbx_export_settings.{key} has an invalid value: {value!r}")

    batch_mode = fbx_settings["batch_mode"]
    if batch_mode != "OFF":
        raise ValidationError(
            "fbx_export_settings.batch_mode must be 'OFF'. This pipeline always exports exactly "
            "one named collection per invocation; any other batch mode would export multiple "
            "files and break that invariant."
        )

    axis_forward = fbx_settings["axis_forward"]
    axis_up = fbx_settings["axis_up"]
    if _axis_letter(axis_forward) == _axis_letter(axis_up):
        raise ValidationError(
            f"fbx_export_settings.axis_forward ({axis_forward}) and axis_up ({axis_up}) "
            "must reference different axes."
        )

    if "primary_bone_axis" in fbx_settings and "secondary_bone_axis" in fbx_settings:
        primary = fbx_settings["primary_bone_axis"]
        secondary = fbx_settings["secondary_bone_axis"]
        if _axis_letter(primary) == _axis_letter(secondary):
            raise ValidationError(
                f"fbx_export_settings.primary_bone_axis ({primary}) and secondary_bone_axis ({secondary}) "
                "must reference different axes."
            )


def resolve_collection(name):
    collection = bpy.data.collections.get(name)
    if collection is None:
        available = ", ".join(sorted(c.name for c in bpy.data.collections)) or "(none)"
        raise ValidationError(
            f"Collection '{name}' not found in this .blend file. Available collections: {available}"
        )
    return collection


def fbx_type_of(obj):
    return BLENDER_TO_FBX_TYPE.get(obj.type, "OTHER")


def check_rig_dependencies(eligible_objects, collection_object_set, collection_name, errors):
    for obj in eligible_objects:
        if obj.type != "MESH":
            continue
        armatures = set()
        for modifier in obj.modifiers:
            if modifier.type == "ARMATURE" and modifier.object is not None:
                armatures.add(modifier.object)
        if obj.parent is not None and obj.parent.type == "ARMATURE":
            armatures.add(obj.parent)
        for armature in armatures:
            if armature not in collection_object_set:
                errors.append(
                    f"Mesh '{obj.name}' is deformed by armature '{armature.name}', which is not "
                    f"inside collection '{collection_name}'. Include the armature in the collection "
                    "before export; otherwise the exported mesh will be unskinned or broken."
                )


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


def check_uvs(obj_name, mesh, errors):
    if len(mesh.uv_layers) == 0:
        errors.append(f"Mesh '{obj_name}' has no UV map. Add and unwrap a UV layer before export.")


def check_ngons(obj_name, mesh, errors):
    ngon_count = sum(1 for polygon in mesh.polygons if polygon.loop_total > 4)
    if ngon_count > 0:
        errors.append(
            f"Mesh '{obj_name}' has {ngon_count} n-gon face(s) (faces with more than 4 sides) "
            "in its exported (evaluated) geometry. Triangulate or quad-fill them, or adjust the "
            "modifier(s) producing them, before export."
        )


def validate(collection, settings):
    rules = settings["validation"]
    fbx_settings = settings["fbx_export_settings"]
    object_pattern = rules["required_name_pattern"]
    bone_pattern = rules["bone_name_pattern"]
    epsilon = 1e-4

    object_types = set(fbx_settings["object_types"])
    use_modifiers = fbx_settings["use_mesh_modifiers"]

    all_objects = list(collection.all_objects)
    if not all_objects:
        raise ValidationError(f"Collection '{collection.name}' has no objects to validate or export.")

    all_objects_set = set(all_objects)
    eligible = [obj for obj in all_objects if fbx_type_of(obj) in object_types]
    if not eligible:
        raise ValidationError(
            f"No objects in collection '{collection.name}' match the configured "
            f"fbx_export_settings.object_types {sorted(object_types)}; nothing would be exported."
        )

    errors = []
    check_rig_dependencies(eligible, all_objects_set, collection.name, errors)

    depsgraph = bpy.context.evaluated_depsgraph_get()
    want_materials = rules["report_material_count"]
    want_triangles = rules["report_triangle_count"]
    material_names = set()
    triangle_count = 0

    for obj in eligible:
        if rules["require_applied_transforms"]:
            check_applied_transform(obj, epsilon, errors)
        check_name(obj.name, object_pattern, "Object", errors)

        if obj.type == "MESH":
            eval_obj = obj.evaluated_get(depsgraph) if use_modifiers else obj
            mesh = eval_obj.to_mesh() if use_modifiers else obj.data
            try:
                if rules["require_uv_map"]:
                    check_uvs(obj.name, mesh, errors)
                if rules["flag_ngons"]:
                    check_ngons(obj.name, mesh, errors)
                if want_materials:
                    for material in mesh.materials:
                        if material is not None:
                            material_names.add(material.name)
                if want_triangles:
                    mesh.calc_loop_triangles()
                    triangle_count += len(mesh.loop_triangles)
            finally:
                if use_modifiers:
                    eval_obj.to_mesh_clear()
        elif obj.type == "ARMATURE":
            for bone in obj.data.bones:
                check_name(bone.name, bone_pattern, "Bone", errors)

    report = {}
    if want_materials:
        report["material_count"] = len(material_names)
    if want_triangles:
        report["triangle_count"] = triangle_count

    return eligible, errors, report


def print_report(collection_name, total_object_count, eligible_objects, report):
    print(
        f"[validate_and_export] Collection '{collection_name}': {total_object_count} object(s) total, "
        f"{len(eligible_objects)} eligible for export under the configured object_types."
    )
    if "material_count" in report:
        print(f"[validate_and_export] Material count: {report['material_count']} (informational, no hard budget).")
    if "triangle_count" in report:
        print(
            f"[validate_and_export] Triangle count: {report['triangle_count']} "
            "(informational, no hard budget; computed from the same evaluated geometry used for export)."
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
        eligible, errors, report = validate(collection, settings)
        print_report(args.collection, len(collection.all_objects), eligible, report)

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
