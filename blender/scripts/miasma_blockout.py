"""Reproducible build script for the original Miasma hero concept.

Run headless by the production harness:
    blender --background --python blender/scripts/miasma_blockout.py

Builds every part as a separate mesh object into a collection named
exactly "Miasma", linked to the scene. Uses only bpy/bmesh/mathutils/math.
Nothing is saved, exported, imported, or rendered by this script; the
harness owns those steps.

Character faces -Y (front = -Y, back = +Y, up = +Z). Re-running this
script is conditionally idempotent: before touching the scene it runs a
full preflight pass over everything it is about to delete or recreate --
the "Miasma" collection itself, every object inside it, and every
material it would (re)create.

A matching "Miasma_" name alone is never treated as proof of ownership.
Every collection, object, and material this script creates is stamped
with a custom property (OWNERSHIP_TAG) when it is created; the preflight
pass requires that tag to be present before anything with that name is
touched again. Preflight also scans the whole scene (not just the
collection) for: external objects that instance the "Miasma" collection,
external constraints or modifiers that target an object this script
owns, objects linked into collections beyond "Miasma", children outside
the collection, and materials used by any object this script does not
own. If any check fails, the script raises an error and leaves the
scene completely untouched -- no objects, meshes, or materials are
deleted or replaced. All of this runs and must pass before the existing
build is deleted, so a conflict can never be discovered only after the
old model is already gone.

All proportions and colors below are PROPOSALS for this blockout pass,
not approved canonical specs. They concretize MASTER_PLAN.md's
description of Miasma and the approved lineup image, but still need
human visual sign-off (see README_miasma_blockout.md) before being
treated as final.
"""

import math

import bmesh
import bpy
from mathutils import Euler, Vector

COLLECTION_NAME = "Miasma"
OWNERSHIP_TAG = "miasma_blockout_owned"

MATERIAL_NAMES = [
    "Miasma_Mat_Suit",
    "Miasma_Mat_Dark",
    "Miasma_Mat_Mask",
    "Miasma_Mat_Lens",
    "Miasma_Mat_Hair",
    "Miasma_Mat_Apron",
    "Miasma_Mat_Tank",
    "Miasma_Mat_Canister",
    "Miasma_Mat_Hose",
    "Miasma_Mat_Skin",
]

PROPOSED_PROPORTIONS = {
    "boot_h": 0.22,
    "boot_w": 0.30,
    "boot_len": 0.46,
    "leg_lower_len": 0.34,
    "leg_lower_radius": 0.135,
    "leg_upper_len": 0.36,
    "leg_upper_radius": 0.165,
    "hip_x": 0.19,
    "torso_w": 0.70,
    "torso_d": 0.42,
    "torso_h": 0.58,
    "head_radius": 0.23,
    "mask_upper_w": 0.34,
    "mask_upper_d": 0.18,
    "mask_upper_h": 0.16,
    "mask_lower_w": 0.28,
    "mask_lower_d": 0.24,
    "mask_lower_h": 0.17,
    "mask_lower_tip_dims": (0.19, 0.09, 0.13),
    "lens_x": 0.095,
    "lens_radius": 0.075,
    "lens_protrusion": 0.06,
    "lens_socket_radius": 0.095,
    "lens_socket_depth": 0.03,
    "filter_x": 0.16,
    "filter_radius": 0.06,
    "filter_len": 0.12,
    "filter_cap_radius": 0.075,
    "filter_cap_len": 0.035,
    # Hair offsets are local to the Hair object's origin, which is placed
    # at head_center (the HEAD SPHERE'S CENTER, i.e. head_radius above the
    # neck base -- not at the neck base itself). z=0 here means "level
    # with the middle of the head", not "level with the shoulders".
    "hair_crown_dims": (0.44, 0.38, 0.26),
    "hair_crown_offset": (0.0, 0.02, 0.11),
    "hair_sweep_dims": (0.30, 0.26, 0.24),
    "hair_sweep_offset": (0.0, 0.12, -0.04),
    "hair_tuft_dims": (0.12, 0.10, 0.14),
    "hair_tuft_offset": (-0.12, -0.10, 0.08),
    "shoulder_x": 0.40,
    "shoulder_drop": 0.08,
    "shoulder_panel_dims": (0.24, 0.24, 0.15),
    "arm_upper_len": 0.30,
    "arm_upper_radius": 0.135,
    "arm_lower_len": 0.26,
    "arm_lower_radius": 0.115,
    "forearm_panel_dims": (0.16, 0.10, 0.17),
    "hand_dims": (0.28, 0.17, 0.26),
    "shin_panel_dims": (0.17, 0.10, 0.19),
    "tank_x": 0.17,
    "tank_radius": 0.12,
    "tank_len_l": 0.40,
    "tank_len_r": 0.30,
}

PROPOSED_COLORS = {
    "suit": (0.70, 0.54, 0.12, 1.0),
    "dark": (0.07, 0.07, 0.08, 1.0),
    "mask": (0.05, 0.05, 0.06, 1.0),
    "lens": (0.25, 0.95, 0.30, 1.0),
    "hair": (0.05, 0.035, 0.03, 1.0),
    "apron": (0.80, 0.63, 0.09, 1.0),
    "tank": (0.36, 0.37, 0.35, 1.0),
    "canister": (0.30, 0.92, 0.28, 1.0),
    "hose": (0.06, 0.06, 0.07, 1.0),
    "skin": (0.55, 0.40, 0.32, 1.0),
}


def _collection_parents(coll):
    parents = [c for c in bpy.data.collections if coll.name in c.children]
    if coll.name in bpy.context.scene.collection.children:
        parents.append(bpy.context.scene.collection)
    return parents


def preflight_check(coll):
    parents = _collection_parents(coll)
    if parents != [bpy.context.scene.collection]:
        raise RuntimeError(
            f"Refusing to rebuild: '{COLLECTION_NAME}' must be linked only "
            f"directly under the scene's root collection; found "
            f"{[p.name for p in parents]}. Aborting without changes."
        )
    if not coll.get(OWNERSHIP_TAG):
        raise RuntimeError(
            f"Refusing to rebuild: collection '{COLLECTION_NAME}' is missing "
            f"the '{OWNERSHIP_TAG}' marker this script stamps on its own "
            "collection; a matching name alone is not proof of ownership. "
            "Aborting without changes."
        )

    owned_names = {obj.name for obj in coll.objects}

    for obj in coll.objects:
        if not obj.name.startswith("Miasma_"):
            raise RuntimeError(
                f"Refusing to rebuild: object '{obj.name}' in "
                f"'{COLLECTION_NAME}' does not match the Miasma_ naming "
                "convention; aborting without changes."
            )
        if not obj.get(OWNERSHIP_TAG):
            raise RuntimeError(
                f"Refusing to rebuild: object '{obj.name}' is missing the "
                f"'{OWNERSHIP_TAG}' marker this script stamps on everything "
                "it creates; a Miasma_ name alone is not proof of ownership. "
                "Aborting without changes."
            )
        if obj.instance_type != "NONE":
            raise RuntimeError(
                f"Refusing to rebuild: object '{obj.name}' is a collection "
                "instance; aborting without changes to avoid deleting "
                "shared instanced content."
            )
        if obj.constraints:
            raise RuntimeError(
                f"Refusing to rebuild: object '{obj.name}' has constraints "
                "this script did not add; aborting without changes."
            )
        if obj.modifiers:
            raise RuntimeError(
                f"Refusing to rebuild: object '{obj.name}' has modifiers "
                "this script did not add; aborting without changes."
            )
        if len(obj.users_collection) > 1:
            raise RuntimeError(
                f"Refusing to rebuild: object '{obj.name}' is linked into "
                f"collections beyond '{COLLECTION_NAME}'; aborting without "
                "changes."
            )
        for child in obj.children:
            if child.name not in owned_names:
                raise RuntimeError(
                    f"Refusing to rebuild: object '{obj.name}' has an "
                    f"external child '{child.name}' outside "
                    f"'{COLLECTION_NAME}'; aborting without changes."
                )

    reference_attrs = ("object", "target", "mirror_object", "offset_object")
    for obj in bpy.data.objects:
        if obj.name in owned_names:
            continue
        if obj.instance_type == "COLLECTION" and obj.instance_collection == coll:
            raise RuntimeError(
                f"Refusing to rebuild: external object '{obj.name}' "
                f"instances the '{COLLECTION_NAME}' collection; aborting "
                "without changes."
            )
        for constraint in obj.constraints:
            target = getattr(constraint, "target", None)
            if target is not None and target.name in owned_names:
                raise RuntimeError(
                    f"Refusing to rebuild: external object '{obj.name}' has "
                    f"a constraint targeting owned object '{target.name}'; "
                    "aborting without changes."
                )
        for modifier in obj.modifiers:
            for attr in reference_attrs:
                target = getattr(modifier, attr, None)
                if target is not None and getattr(target, "name", None) in owned_names:
                    raise RuntimeError(
                        f"Refusing to rebuild: external object '{obj.name}' "
                        f"has a modifier referencing owned object "
                        f"'{target.name}'; aborting without changes."
                    )

    for mat_name in MATERIAL_NAMES:
        existing = bpy.data.materials.get(mat_name)
        if existing is None:
            continue
        if not existing.get(OWNERSHIP_TAG):
            raise RuntimeError(
                f"Refusing to rebuild: material '{mat_name}' already "
                "exists and is not marked as owned by this script; "
                "aborting without changes instead of mutating a possibly "
                "shared material."
            )
        for obj in bpy.data.objects:
            if obj.name in owned_names:
                continue
            for slot in obj.material_slots:
                if slot.material == existing:
                    raise RuntimeError(
                        f"Refusing to rebuild: material '{mat_name}' is "
                        f"used by external object '{obj.name}'; aborting "
                        "without changes."
                    )


def rebuild_collection(existing_coll):
    if existing_coll is None:
        coll = bpy.data.collections.new(COLLECTION_NAME)
        coll[OWNERSHIP_TAG] = True
        bpy.context.scene.collection.children.link(coll)
        return coll
    for obj in list(existing_coll.objects):
        mesh = obj.data if obj.type == "MESH" else None
        existing_coll.objects.unlink(obj)
        bpy.data.objects.remove(obj, do_unlink=True)
        if mesh is not None and mesh.users == 0:
            bpy.data.meshes.remove(mesh)
    return existing_coll


def get_material(name, color, emission=None, emission_strength=3.0):
    existing = bpy.data.materials.get(name)
    if existing is not None:
        bpy.data.materials.remove(existing)
    mat = bpy.data.materials.new(name)
    mat[OWNERSHIP_TAG] = True
    mat.diffuse_color = color
    mat.use_nodes = True
    principled = mat.node_tree.nodes.get("Principled BSDF")
    if principled is not None:
        principled.inputs["Base Color"].default_value = color
        if emission is not None:
            principled.inputs["Emission Color"].default_value = emission
            principled.inputs["Emission Strength"].default_value = emission_strength
    return mat


def build_materials():
    c = PROPOSED_COLORS
    return {
        "suit": get_material("Miasma_Mat_Suit", c["suit"]),
        "dark": get_material("Miasma_Mat_Dark", c["dark"]),
        "mask": get_material("Miasma_Mat_Mask", c["mask"]),
        "lens": get_material("Miasma_Mat_Lens", c["lens"], emission=c["lens"]),
        "hair": get_material("Miasma_Mat_Hair", c["hair"]),
        "apron": get_material("Miasma_Mat_Apron", c["apron"]),
        "tank": get_material("Miasma_Mat_Tank", c["tank"]),
        "canister": get_material("Miasma_Mat_Canister", c["canister"], emission=c["canister"]),
        "hose": get_material("Miasma_Mat_Hose", c["hose"]),
        "skin": get_material("Miasma_Mat_Skin", c["skin"]),
    }


def append_box(bm, dims, local_offset=(0.0, 0.0, 0.0), bevel=True,
                bevel_ratio=0.12, bevel_max=0.025, bevel_segments=3, rotate=None):
    result = bmesh.ops.create_cube(bm, size=1.0)
    verts = result["verts"]
    bmesh.ops.scale(bm, vec=Vector(dims), verts=verts)
    if rotate is not None:
        rot_matrix = Euler(rotate, "XYZ").to_matrix().to_4x4()
        bmesh.ops.transform(bm, matrix=rot_matrix, verts=verts)
    bmesh.ops.translate(bm, vec=Vector(local_offset), verts=verts)
    if bevel:
        vertset = set(verts)
        edges = [e for e in bm.edges if e.verts[0] in vertset and e.verts[1] in vertset]
        offset = min(min(dims) * bevel_ratio, bevel_max)
        if offset > 1e-5 and edges:
            bmesh.ops.bevel(bm, geom=edges, offset=offset, segments=bevel_segments, affect="EDGES")


def append_cylinder(bm, radius, start, end, segments=10):
    start = Vector(start)
    end = Vector(end)
    d = end - start
    height = d.length
    if height < 1e-6:
        return
    direction = d.normalized()
    rot = Vector((0.0, 0.0, 1.0)).rotation_difference(direction).to_matrix().to_4x4()
    result = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=True, segments=segments,
                                    radius1=radius, radius2=radius, depth=height)
    verts = result["verts"]
    bmesh.ops.transform(bm, matrix=rot, verts=verts)
    bmesh.ops.translate(bm, vec=(start + end) / 2.0, verts=verts)


def append_sphere(bm, radius, local_offset=(0.0, 0.0, 0.0), u_segments=10, v_segments=8):
    result = bmesh.ops.create_uvsphere(bm, u_segments=u_segments, v_segments=v_segments, radius=radius)
    verts = result["verts"]
    bmesh.ops.translate(bm, vec=Vector(local_offset), verts=verts)


def finalize_object(bm, name, collection, origin, material):
    faces = list(bm.faces)
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    obj[OWNERSHIP_TAG] = True
    collection.objects.link(obj)
    obj.location = Vector(origin)
    if material is not None:
        obj.data.materials.append(material)
    return obj


def build_miasma():
    existing_coll = bpy.data.collections.get(COLLECTION_NAME)
    if existing_coll is not None:
        preflight_check(existing_coll)

    collection = rebuild_collection(existing_coll)
    mats = build_materials()
    p = PROPOSED_PROPORTIONS

    z_ankle = p["boot_h"]
    z_knee = z_ankle + p["leg_lower_len"]
    z_hip = z_knee + p["leg_upper_len"]
    z_shoulder_base = z_hip + p["torso_h"]
    z_head_center = z_shoulder_base + p["head_radius"]
    shoulder_z = z_shoulder_base - p["shoulder_drop"]
    head_center = Vector((0.0, 0.0, z_head_center))

    for sign, side in ((-1.0, "L"), (1.0, "R")):
        x = sign * p["hip_x"]

        bm = bmesh.new()
        append_box(bm, (p["boot_w"], p["boot_len"], p["boot_h"]),
                   local_offset=(0.0, -p["boot_len"] * 0.18, -p["boot_h"] / 2.0),
                   bevel=False)
        finalize_object(bm, f"Miasma_Boot_{side}", collection, (x, 0.0, z_ankle), mats["dark"])

        bm = bmesh.new()
        append_cylinder(bm, p["leg_lower_radius"], (0, 0, 0), (0, 0, -p["leg_lower_len"]))
        finalize_object(bm, f"Miasma_Leg_Lower_{side}", collection, (x, 0.0, z_knee), mats["suit"])

        shin_depth = p["shin_panel_dims"][1]
        shin_embed = 0.02
        bm = bmesh.new()
        append_box(bm, p["shin_panel_dims"],
                   local_offset=(0.0, -(p["leg_lower_radius"] + shin_depth / 2.0 - shin_embed), -0.08))
        finalize_object(bm, f"Miasma_Shin_Panel_{side}", collection, (x, 0.0, z_knee), mats["dark"])

        bm = bmesh.new()
        append_cylinder(bm, p["leg_upper_radius"], (0, 0, 0), (0, 0, -p["leg_upper_len"]))
        finalize_object(bm, f"Miasma_Leg_Upper_{side}", collection, (x, 0.0, z_hip), mats["suit"])

    bm = bmesh.new()
    append_box(bm, (p["torso_w"], p["torso_d"], p["torso_h"]), local_offset=(0.0, 0.0, p["torso_h"] / 2.0))
    finalize_object(bm, "Miasma_Torso", collection, (0.0, 0.0, z_hip), mats["suit"])

    bm = bmesh.new()
    append_sphere(bm, p["head_radius"], local_offset=(0.0, 0.0, p["head_radius"]))
    finalize_object(bm, "Miasma_Head", collection, (0.0, 0.0, z_shoulder_base), mats["skin"])

    mask_upper_offset = (0.0, -(p["head_radius"] * 0.85), 0.03)
    mask_upper_front_y = mask_upper_offset[1] - p["mask_upper_d"] / 2.0
    mask_lower_offset = (0.0, -(p["head_radius"] * 0.95 + 0.02), -0.14)
    mask_lower_half_d = p["mask_lower_d"] / 2.0
    mask_lower_tip_dims = p["mask_lower_tip_dims"]
    mask_lower_tip_offset = (
        0.0,
        mask_lower_offset[1] - mask_lower_half_d - mask_lower_tip_dims[1] / 2.0,
        mask_lower_offset[2] - 0.01,
    )

    bm = bmesh.new()
    append_box(bm, (p["mask_upper_w"], p["mask_upper_d"], p["mask_upper_h"]), local_offset=mask_upper_offset)
    append_box(bm, (p["mask_lower_w"], p["mask_lower_d"], p["mask_lower_h"]), local_offset=mask_lower_offset)
    append_box(bm, mask_lower_tip_dims, local_offset=mask_lower_tip_offset)
    for sign in (-1.0, 1.0):
        socket_start = (sign * p["lens_x"], mask_upper_front_y, mask_upper_offset[2])
        socket_end = (sign * p["lens_x"], mask_upper_front_y - p["lens_socket_depth"], mask_upper_offset[2])
        append_cylinder(bm, p["lens_socket_radius"], socket_start, socket_end, segments=10)
    finalize_object(bm, "Miasma_Mask", collection, head_center, mats["mask"])

    filter_mount_x = p["mask_lower_w"] / 2.0 - 0.015
    filter_socket_len = 0.035
    filter_y = mask_lower_offset[1]
    filter_z = mask_lower_offset[2]

    for sign, side in ((-1.0, "L"), (1.0, "R")):
        bm = bmesh.new()
        lens_start = (sign * p["lens_x"], mask_upper_front_y - 0.01, mask_upper_offset[2])
        lens_end = (sign * p["lens_x"], mask_upper_front_y - 0.01 - p["lens_protrusion"], mask_upper_offset[2])
        append_cylinder(bm, p["lens_radius"], lens_start, lens_end, segments=10)
        finalize_object(bm, f"Miasma_Lens_{side}", collection, head_center, mats["lens"])

        bm = bmesh.new()
        socket_start = (sign * filter_mount_x, filter_y, filter_z)
        socket_end = (sign * (filter_mount_x + filter_socket_len), filter_y, filter_z)
        append_cylinder(bm, p["filter_radius"] * 1.25, socket_start, socket_end, segments=8)
        tube_end = (sign * (filter_mount_x + filter_socket_len + p["filter_len"]), filter_y, filter_z)
        append_cylinder(bm, p["filter_radius"], socket_end, tube_end, segments=8)
        cap_end = (sign * (filter_mount_x + filter_socket_len + p["filter_len"] + p["filter_cap_len"]),
                   filter_y, filter_z)
        append_cylinder(bm, p["filter_cap_radius"], tube_end, cap_end, segments=8)
        finalize_object(bm, f"Miasma_Filter_{side}", collection, head_center, mats["mask"])

    # Hair is built relative to head_center, i.e. the HEAD SPHERE'S CENTER
    # (head_radius above the neck base). local_offset z=0 therefore means
    # "level with the middle of the head", and the sphere's own top sits
    # at local z=+head_radius. All three lobes are sized/positioned so
    # each one's local z-range overlaps the sphere and the other lobes,
    # giving a connected scalp-covering cap instead of floating boxes.
    bm = bmesh.new()
    append_box(bm, p["hair_crown_dims"], local_offset=p["hair_crown_offset"])
    append_box(bm, p["hair_sweep_dims"], local_offset=p["hair_sweep_offset"])
    append_box(bm, p["hair_tuft_dims"], local_offset=p["hair_tuft_offset"])
    finalize_object(bm, "Miasma_Hair", collection, head_center, mats["hair"])

    for sign, side in ((-1.0, "L"), (1.0, "R")):
        sx = sign * p["shoulder_x"]
        shoulder = Vector((sx, 0.0, shoulder_z))

        bm = bmesh.new()
        append_box(bm, p["shoulder_panel_dims"], local_offset=(0.0, -0.02, -0.03))
        finalize_object(bm, f"Miasma_Shoulder_{side}", collection, shoulder, mats["dark"])

        bm = bmesh.new()
        append_cylinder(bm, p["arm_upper_radius"], (0, 0, 0), (0, 0, -p["arm_upper_len"]))
        finalize_object(bm, f"Miasma_Arm_Upper_{side}", collection, shoulder, mats["suit"])

        elbow_z = shoulder_z - p["arm_upper_len"]
        bm = bmesh.new()
        append_cylinder(bm, p["arm_lower_radius"], (0, 0, 0), (0, 0, -p["arm_lower_len"]))
        finalize_object(bm, f"Miasma_Arm_Lower_{side}", collection, (sx, 0.0, elbow_z), mats["suit"])

        forearm_depth = p["forearm_panel_dims"][1]
        forearm_embed = 0.025
        bm = bmesh.new()
        append_box(bm, p["forearm_panel_dims"],
                   local_offset=(0.0, -(p["arm_lower_radius"] + forearm_depth / 2.0 - forearm_embed), -0.07))
        finalize_object(bm, f"Miasma_Forearm_Panel_{side}", collection, (sx, 0.0, elbow_z), mats["dark"])

        wrist_z = elbow_z - p["arm_lower_len"]
        bm = bmesh.new()
        append_box(bm, p["hand_dims"], local_offset=(0.0, 0.0, -p["hand_dims"][2] / 2.0))
        finalize_object(bm, f"Miasma_Hand_{side}", collection, (sx, 0.0, wrist_z), mats["dark"])

    front_y = -(p["torso_d"] / 2.0 + 0.08)
    bm = bmesh.new()
    append_box(bm, (0.38, 0.09, 0.22), local_offset=(-0.02, front_y, -0.06))
    append_box(bm, (0.26, 0.08, 0.20), local_offset=(-0.02, front_y + 0.005, -0.28))
    append_box(bm, (0.17, 0.07, 0.40), local_offset=(-0.23, front_y + 0.01, -0.24))
    finalize_object(bm, "Miasma_Apron", collection, (0.0, 0.0, z_hip), mats["apron"])

    bm = bmesh.new()
    append_box(bm, (0.11, 0.025, 0.11), local_offset=(0.0, front_y - 0.07, -0.06),
               bevel=False, rotate=(0.0, math.radians(45.0), 0.0))
    finalize_object(bm, "Miasma_Apron_Marking", collection, (0.0, 0.0, z_hip), mats["dark"])

    bm = bmesh.new()
    append_box(bm, (p["torso_w"] * 0.95, p["torso_d"] * 1.1, 0.10), local_offset=(0.0, 0.0, 0.0))
    finalize_object(bm, "Miasma_Belt", collection, (0.0, 0.0, z_hip), mats["dark"])

    shoulder_front = Vector((-p["shoulder_x"] * 0.55, -(p["torso_d"] / 2.0 + 0.03), shoulder_z + 0.03))
    hip_front = Vector((p["hip_x"] * 0.9, -(p["torso_d"] / 2.0 + 0.01), z_hip + 0.12))
    bandolier_dir = (hip_front - shoulder_front).normalized()
    bm = bmesh.new()
    append_cylinder(bm, 0.045, (0, 0, 0), hip_front - shoulder_front, segments=8)
    finalize_object(bm, "Miasma_Bandolier", collection, shoulder_front, mats["dark"])

    canister_axis = Vector((-bandolier_dir.z, 0.0, bandolier_dir.x)).normalized()
    canister_cap_len = 0.03
    canister_specs = [
        (0.08, 0.050, 0.20),
        (0.36, 0.062, 0.24),
        (0.64, 0.054, 0.20),
        (0.92, 0.046, 0.18),
    ]
    for i, (t, radius, length) in enumerate(canister_specs, start=1):
        center = shoulder_front.lerp(hip_front, t) + Vector((0.0, -0.07, 0.0))
        half = canister_axis * (length / 2.0)

        bm = bmesh.new()
        append_cylinder(bm, radius, -half, half, segments=8)
        finalize_object(bm, f"Miasma_Canister_{i}", collection, center, mats["canister"])

        bm = bmesh.new()
        append_cylinder(bm, radius * 1.15, half, half + canister_axis * canister_cap_len, segments=8)
        append_cylinder(bm, radius * 1.15, -half, -half - canister_axis * canister_cap_len, segments=8)
        finalize_object(bm, f"Miasma_Canister_Cap_{i}", collection, center, mats["dark"])

    tank_mount_y = p["torso_d"] / 2.0 + 0.09
    tank_mount_z = shoulder_z - 0.02
    tank_l_origin = Vector((-p["tank_x"], tank_mount_y, tank_mount_z))
    tank_r_origin = Vector((p["tank_x"], tank_mount_y, tank_mount_z))
    tank_r_radius = p["tank_radius"] * 0.9
    torso_back_y = p["torso_d"] / 2.0 - 0.015

    bm = bmesh.new()
    append_cylinder(bm, p["tank_radius"], (0, 0, 0), (0, 0, -p["tank_len_l"]), segments=10)
    finalize_object(bm, "Miasma_Tank_L", collection, tank_l_origin, mats["tank"])

    strap_radius_l = p["tank_radius"] * 1.16
    bm = bmesh.new()
    append_cylinder(bm, strap_radius_l, (0, 0, -0.04), (0, 0, -0.085), segments=10)
    append_cylinder(bm, strap_radius_l, (0, 0, -(p["tank_len_l"] - 0.11)), (0, 0, -(p["tank_len_l"] - 0.065)),
                     segments=10)
    finalize_object(bm, "Miasma_Tank_Strap_L", collection, tank_l_origin, mats["dark"])

    near_tank_l_y = tank_mount_y - p["tank_radius"]
    bracket_l_depth = max(near_tank_l_y - torso_back_y, 0.03)
    bracket_l_y_mid = (torso_back_y + near_tank_l_y) / 2.0
    bm = bmesh.new()
    append_box(bm, (0.07, bracket_l_depth, 0.06))
    finalize_object(bm, "Miasma_Tank_Bracket_L", collection,
                     (tank_l_origin.x, bracket_l_y_mid, tank_mount_z - 0.07), mats["dark"])

    tank_r_end = Vector((0.07, 0.11, -p["tank_len_r"]))
    tank_r_dir = tank_r_end.normalized()
    bm = bmesh.new()
    append_cylinder(bm, tank_r_radius, (0, 0, 0), tank_r_end, segments=10)
    finalize_object(bm, "Miasma_Tank_R", collection, tank_r_origin, mats["tank"])

    strap_radius_r = tank_r_radius * 1.16
    bm = bmesh.new()
    append_cylinder(bm, strap_radius_r, tank_r_dir * 0.035, tank_r_dir * 0.075, segments=10)
    append_cylinder(bm, strap_radius_r, tank_r_end - tank_r_dir * 0.09, tank_r_end - tank_r_dir * 0.05,
                     segments=10)
    finalize_object(bm, "Miasma_Tank_Strap_R", collection, tank_r_origin, mats["dark"])

    near_tank_r_y = tank_mount_y - tank_r_radius
    bracket_r_depth = max(near_tank_r_y - torso_back_y, 0.03)
    bracket_r_y_mid = (torso_back_y + near_tank_r_y) / 2.0
    bm = bmesh.new()
    append_box(bm, (0.07, bracket_r_depth, 0.06))
    finalize_object(bm, "Miasma_Tank_Bracket_R", collection,
                     (tank_r_origin.x, bracket_r_y_mid, tank_mount_z - 0.06), mats["dark"])

    filter_r_world = head_center + Vector((
        filter_mount_x + filter_socket_len + p["filter_len"] + p["filter_cap_len"],
        filter_y,
        filter_z,
    ))
    hose_mid = tank_r_origin + Vector((0.09, -0.05, 0.14))
    bm = bmesh.new()
    append_cylinder(bm, 0.07, (0.0, 0.0, 0.0), (0.0, 0.0, -0.04), segments=8)
    append_cylinder(bm, 0.04, (0.0, 0.0, 0.0), hose_mid - tank_r_origin, segments=8)
    append_cylinder(bm, 0.04, hose_mid - tank_r_origin, filter_r_world - tank_r_origin, segments=8)
    end_local = filter_r_world - tank_r_origin
    approach_dir = (end_local - (hose_mid - tank_r_origin)).normalized()
    append_cylinder(bm, 0.065, end_local, end_local + approach_dir * 0.04, segments=8)
    finalize_object(bm, "Miasma_Hose", collection, tank_r_origin, mats["hose"])

    head_top = z_head_center + p["head_radius"]
    hair_crown_top_local = p["hair_crown_offset"][2] + p["hair_crown_dims"][2] / 2.0
    hair_top = head_center.z + hair_crown_top_local
    total_height = max(head_top, hair_top)
    print(f"[miasma_blockout] Built {len(collection.objects)} objects in '{COLLECTION_NAME}'.")
    print(f"[miasma_blockout] Total height = {total_height:.3f} m (contract range 1.8-2.2 m).")
    return collection


build_miasma()
