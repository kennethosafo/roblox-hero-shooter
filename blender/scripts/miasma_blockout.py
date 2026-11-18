"""Reproducible blockout generator for the original Miasma hero concept.

Builds a stylized, chunky blockout (body, respirator mask, back-mounted
chemical tanks, protective suit panels) entirely from primitives inside a
single "Miasma_Blockout" collection.

Usage (headless, in-memory only -- nothing is written to disk):
    blender --background --python blender/scripts/miasma_blockout.py

Usage (inside Blender's Scripting tab):
    exec(open("blender/scripts/miasma_blockout.py").read())

To persist the result to a .blend file so a human can inspect it after
Blender exits, opt in explicitly (see save_blockout_output() below and
README_miasma_blockout.md), e.g.:
    blender --background --python blender/scripts/miasma_blockout.py -- \
        --save /tmp/miasma_blockout.blend

Re-running the script only ever removes and rebuilds the "Miasma_Blockout"
collection and reuses/updates its own "Miasma_Mat_*" placeholder materials.
Every object, mesh datablock, and material this script creates is tagged
with an internal owner marker. Before mutating anything, a rebuild
preflights: whether the collection has foreign child collections, is
linked into other collections/scenes, or is used as a Collection
Instance; whether every owned object is single-user, untouched by
external parenting/constraints/modifiers, and (for meshes) owns its own
single-user mesh data; and whether any of this script's material names
are assigned anywhere else -- on any object type via its material slots,
or on any mesh/curve/metaball/grease-pencil datablock, used or unused.
If any of this reveals content this script doesn't own, the rebuild
raises and aborts instead of deleting or mutating it. This is a safety
check, not an absolute guarantee: always inspect the error message if a
run aborts.

All proportions and colors below are PROPOSALS for blockout purposes only.
They are starting points for a human to compare against
references/character-lineup.png, not approved canonical specifications.
See blender/scripts/README_miasma_blockout.md for what must be validated.
"""

import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

COLLECTION_NAME = "Miasma_Blockout"

# Custom-property marker written onto every collection/object/mesh/material
# this script creates, so re-runs can tell "mine, safe to replace" apart
# from "foreign, must not touch" before deleting or mutating anything.
OWNER_TAG = "miasma_blockout_owned"

# Datablock collections (besides meshes) that can hold a .materials list,
# checked during the material-ownership preflight so placeholder materials
# can never silently start driving the look of unrelated curve/text/
# metaball/grease-pencil content.
_MATERIAL_HOLDING_DATA_COLLECTIONS = ("curves", "metaballs", "grease_pencils")

# ---------------------------------------------------------------------------
# PROPOSALS -- NOT approved canonical specs. Tune only after visual
# comparison with references/character-lineup.png and explicit user
# sign-off. Box/foot/hand dims are (local X, local Y, local Z) before any
# rotation is applied; +Y is "forward", +Z is "up".
# ---------------------------------------------------------------------------
PROPOSED_PROPORTIONS = {
    "total_height": 6.4,
    "head_radius": 0.62,
    "neck_height": 0.18,
    "torso_width": 1.55,
    "torso_depth": 0.95,
    "torso_height": 1.95,
    "hip_width": 1.35,
    "hip_depth": 0.85,
    "hip_height": 0.55,
    "upper_arm_length": 0.95,
    "upper_arm_radius": 0.28,
    "forearm_length": 0.85,
    "forearm_radius": 0.24,
    "hand_size": (0.32, 0.22, 0.42),
    "upper_leg_length": 1.15,
    "upper_leg_radius": 0.34,
    "lower_leg_length": 1.05,
    "lower_leg_radius": 0.28,
    "foot_size": (0.4, 0.7, 0.26),
    "mask_filter_radius": 0.14,
    "mask_filter_depth": 0.22,
    "suit_panel_thickness": 0.06,
    "tank_radius": 0.26,
    "tank_height": 1.1,
    # tank_gap is the clearance between the two tanks' OUTER SURFACES, not
    # center-to-center distance; each tank's center offset from the body
    # midline is derived as tank_radius + tank_gap / 2.
    "tank_gap": 0.1,
    "tank_back_offset": 0.33,
    "harness_strap_radius": 0.045,
}

PROPOSED_COLORS = {
    "suit_primary": (0.16, 0.28, 0.14, 1.0),
    "suit_secondary": (0.10, 0.11, 0.09, 1.0),
    "mask_body": (0.22, 0.22, 0.24, 1.0),
    "mask_lens": (0.55, 0.85, 0.35, 1.0),
    "tank_metal": (0.35, 0.37, 0.33, 1.0),
    "tank_warning": (0.85, 0.75, 0.10, 1.0),
    "harness": (0.08, 0.08, 0.08, 1.0),
}

PROPOSED_LAYOUT = {
    "arm_outward_deg": 12.0,
    "mask_filter_forward_bias": 0.8,
    "mask_filter_side_bias": 0.6,
}

# Maps logical material keys to the placeholder material names this script
# owns. Colors are intentionally NOT captured here -- they are resolved
# from PROPOSED_COLORS at build time (see build_miasma_blockout()) so
# editing PROPOSED_COLORS and calling build_miasma_blockout() again
# actually changes the result, instead of reusing stale values baked in
# at module import time.
MATERIAL_NAMES = {
    "suit_primary": "Miasma_Mat_SuitPrimary",
    "suit_secondary": "Miasma_Mat_SuitSecondary",
    "mask_body": "Miasma_Mat_MaskBody",
    "mask_lens": "Miasma_Mat_MaskLens",
    "tank_metal": "Miasma_Mat_TankMetal",
    "tank_warning": "Miasma_Mat_TankWarning",
    "harness": "Miasma_Mat_Harness",
}


def assert_collection_owned_or_absent(name):
    """Return the existing collection if it is safe to rebuild, or None if
    it doesn't exist yet. Raises if it, anything inside it, or anything
    referencing it was not created by / is not exclusively owned by this
    script, so a rebuild never deletes or disrupts foreign content.
    """
    coll = bpy.data.collections.get(name)
    if coll is None:
        return None
    if not coll.get(OWNER_TAG):
        raise RuntimeError(
            f"Refusing to rebuild: a collection named '{name}' already "
            "exists but was not created by this script (missing the "
            f"'{OWNER_TAG}' marker). Investigate/rename it before "
            "re-running; rebuilding would otherwise delete its contents."
        )
    if len(coll.children) > 0:
        raise RuntimeError(
            f"Refusing to rebuild: '{name}' contains nested child "
            f"collection(s) ({[c.name for c in coll.children]}), which "
            "this script never creates and does not know how to safely "
            "remove. Investigate before re-running."
        )
    parent_collections = [
        c.name for c in bpy.data.collections if name in c.children.keys()
    ]
    if parent_collections:
        raise RuntimeError(
            f"Refusing to rebuild: '{name}' is linked as a child of other "
            f"collection(s) ({parent_collections}), not only the scene "
            "root. Investigate before re-running."
        )
    linking_scenes = [
        s.name for s in bpy.data.scenes if name in s.collection.children.keys()
    ]
    if linking_scenes and linking_scenes != [bpy.context.scene.name]:
        raise RuntimeError(
            f"Refusing to rebuild: '{name}' is linked into scene(s) "
            f"{linking_scenes}, not only the current scene "
            f"'{bpy.context.scene.name}'. Investigate before re-running."
        )
    instancing_objects = [
        obj.name
        for obj in bpy.data.objects
        if obj.instance_type == "COLLECTION" and obj.instance_collection == coll
    ]
    if instancing_objects:
        raise RuntimeError(
            f"Refusing to rebuild: '{name}' is used as a Collection "
            f"Instance by object(s) {instancing_objects}. Removing its "
            "contents would break that instance. Investigate before "
            "re-running."
        )

    owned_objects = set(coll.objects)
    for obj in owned_objects:
        if not obj.get(OWNER_TAG):
            raise RuntimeError(
                f"Refusing to rebuild: object '{obj.name}' in '{name}' is "
                "not tagged as owned by this script. Investigate before "
                "re-running."
            )
        if tuple(obj.users_collection) != (coll,):
            raise RuntimeError(
                f"Refusing to rebuild: object '{obj.name}' is linked into "
                "collection(s) other than "
                f"'{name}' ({[c.name for c in obj.users_collection]}); "
                "deleting it would also affect those collections."
            )
        if obj.users > 1:
            raise RuntimeError(
                f"Refusing to rebuild: object '{obj.name}' has "
                f"{obj.users} users (e.g. linked into more than one "
                "scene/collection elsewhere). Investigate before "
                "re-running."
            )
        if obj.children:
            raise RuntimeError(
                "Refusing to rebuild: external object(s) "
                f"{[c.name for c in obj.children]} are parented to owned "
                f"object '{obj.name}'. Removing it would change their "
                "transforms. Investigate before re-running."
            )
        if obj.type == "MESH" and obj.data is not None:
            mesh = obj.data
            if not mesh.get(OWNER_TAG):
                raise RuntimeError(
                    f"Refusing to rebuild: mesh data '{mesh.name}' on "
                    f"owned object '{obj.name}' was not created by this "
                    "script (its mesh data may have been reassigned to "
                    "unrelated data). Investigate before re-running."
                )
            if mesh.users > 1:
                raise RuntimeError(
                    f"Refusing to rebuild: mesh data '{mesh.name}' used "
                    f"by '{obj.name}' has {mesh.users} users; removing "
                    f"'{obj.name}' could delete data still used "
                    "elsewhere. Investigate before re-running."
                )

    for obj in bpy.data.objects:
        if obj in owned_objects:
            continue
        if obj.parent is not None and obj.parent in owned_objects:
            raise RuntimeError(
                f"Refusing to rebuild: external object '{obj.name}' is "
                f"parented to owned object '{obj.parent.name}'. Removing "
                "the parent would change its transform. Investigate "
                "before re-running."
            )
        for constraint in obj.constraints:
            target = getattr(constraint, "target", None)
            if target is not None and target in owned_objects:
                raise RuntimeError(
                    f"Refusing to rebuild: external object '{obj.name}' "
                    "has a constraint targeting owned object "
                    f"'{target.name}'. Investigate before re-running."
                )
        for modifier in obj.modifiers:
            target = getattr(modifier, "object", None)
            if target is not None and target in owned_objects:
                raise RuntimeError(
                    f"Refusing to rebuild: external object '{obj.name}' "
                    "has a modifier targeting owned object "
                    f"'{target.name}'. Investigate before re-running."
                )
    return coll


def assert_material_safe_to_reuse(name, old_collection):
    """Raise if a material with this name exists but either wasn't created
    by this script, or is assigned anywhere -- on any object's material
    slots (data-linked or object-linked, any object type), or on any
    mesh/curve/metaball/grease-pencil datablock whether or not it's
    currently linked to an object -- outside the collection that's about
    to be rebuilt.
    """
    mat = bpy.data.materials.get(name)
    if mat is None:
        return
    if not mat.get(OWNER_TAG):
        raise RuntimeError(
            f"Refusing to modify material '{name}': it already exists but "
            f"was not created by this script (missing the '{OWNER_TAG}' "
            "marker). Rename the existing material or resolve the name "
            "collision before re-running."
        )
    owned_objects = set(old_collection.objects) if old_collection is not None else set()

    for obj in bpy.data.objects:
        if obj in owned_objects:
            continue
        for slot in obj.material_slots:
            if slot.material == mat:
                raise RuntimeError(
                    f"Refusing to modify material '{name}': it is also "
                    f"assigned to '{obj.name}' (object type {obj.type}), "
                    f"which is outside '{COLLECTION_NAME}'. Modifying it "
                    "would change that object's appearance too."
                )

    owned_mesh_data = {
        obj.data for obj in owned_objects if obj.type == "MESH" and obj.data is not None
    }
    for mesh in bpy.data.meshes:
        if mesh in owned_mesh_data:
            continue
        if name in mesh.materials.keys():
            raise RuntimeError(
                f"Refusing to modify material '{name}': it is also "
                f"referenced by mesh datablock '{mesh.name}' "
                f"(users={mesh.users}), which is not owned by this "
                "script's collection. Investigate before re-running."
            )
    for attr_name in _MATERIAL_HOLDING_DATA_COLLECTIONS:
        for datablock in getattr(bpy.data, attr_name):
            if name in datablock.materials.keys():
                raise RuntimeError(
                    f"Refusing to modify material '{name}': it is also "
                    f"referenced by {attr_name[:-1]} datablock "
                    f"'{datablock.name}' (users={datablock.users}), which "
                    "is not owned by this script. Investigate before "
                    "re-running."
                )


def clear_collection(name):
    coll = bpy.data.collections.get(name)
    if coll is None:
        return
    for obj in list(coll.objects):
        mesh = obj.data if obj.type == "MESH" else None
        bpy.data.objects.remove(obj, do_unlink=True)
        if mesh is not None and mesh.users == 0 and mesh.get(OWNER_TAG):
            bpy.data.meshes.remove(mesh)
    scene_root = bpy.context.scene.collection
    if coll.name in scene_root.children:
        scene_root.children.unlink(coll)
    for parent in bpy.data.collections:
        if coll.name in parent.children:
            parent.children.unlink(coll)
    bpy.data.collections.remove(coll)


def get_or_create_material(name, color):
    mat = bpy.data.materials.get(name)
    if mat is None:
        mat = bpy.data.materials.new(name)
        mat[OWNER_TAG] = True
    mat.use_nodes = True
    mat.diffuse_color = color
    principled = None
    for node in mat.node_tree.nodes:
        if node.type == "BSDF_PRINCIPLED":
            principled = node
            break
    if principled is not None:
        principled.inputs["Base Color"].default_value = color
    return mat


def apply_transform(obj):
    """Bake obj.matrix_world into mesh data and reset the object to
    identity, equivalent to Object > Apply > All Transforms without
    depending on bpy.ops context (selection/active object), so no other
    object is touched.
    """
    matrix = obj.matrix_world.copy()
    obj.data.transform(matrix)
    obj.matrix_world.identity()


def finalize_and_link(bm, name, collection, location, rotation, material):
    mesh = bpy.data.meshes.new(f"{name}_Mesh")
    mesh[OWNER_TAG] = True
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    obj[OWNER_TAG] = True
    obj.rotation_euler = rotation
    obj.location = location
    apply_transform(obj)
    if material is not None:
        obj.data.materials.append(material)
    return obj


def make_box(collection, name, dims, location, material, rotation=(0.0, 0.0, 0.0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, calc_uvs=True)
    bmesh.ops.scale(bm, vec=Vector(dims), verts=bm.verts)
    return finalize_and_link(bm, name, collection, location, rotation, material)


def make_cylinder(collection, name, radius, height, location, material,
                   segments=14, rotation=(0.0, 0.0, 0.0)):
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm, cap_ends=True, cap_tris=False, segments=segments,
        radius1=radius, radius2=radius, depth=height, calc_uvs=True,
    )
    return finalize_and_link(bm, name, collection, location, rotation, material)


def make_ellipsoid(collection, name, radii, location, material,
                    u_segments=14, v_segments=10, rotation=(0.0, 0.0, 0.0)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=u_segments, v_segments=v_segments,
                               radius=1.0, calc_uvs=True)
    bmesh.ops.scale(bm, vec=Vector(radii), verts=bm.verts)
    return finalize_and_link(bm, name, collection, location, rotation, material)


def axis_rotation_to(direction):
    """Euler that rotates a primitive's default local +Z axis to point
    along the given world-space direction. Twist around that axis is left
    undefined -- only use this for rotationally symmetric primitives
    (plain cylinders) where twist doesn't matter.
    """
    direction = Vector(direction)
    if direction.length == 0.0:
        return (0.0, 0.0, 0.0)
    direction = direction.normalized()
    return Vector((0.0, 0.0, 1.0)).rotation_difference(direction).to_euler()


def build_frame(z_axis, up_hint=(0.0, 0.0, 1.0)):
    """Build a rotation (local X/Y/Z -> world) with local +Z along z_axis
    and local +Y resolved from up_hint, giving a well-defined "outward"
    local Y axis instead of an arbitrary twist. Needed for boxes (suit
    panels) mounted against the outward surface of a rotated limb. Falls
    back to an arbitrary perpendicular if up_hint is parallel to z_axis.
    Returns (euler, x_axis, y_axis, z_axis) in world space.
    """
    z_axis = Vector(z_axis)
    if z_axis.length == 0.0:
        z_axis = Vector((0.0, 0.0, 1.0))
    z_axis = z_axis.normalized()
    up_hint = Vector(up_hint)
    x_axis = up_hint.cross(z_axis)
    if x_axis.length < 1e-6:
        fallback = Vector((1.0, 0.0, 0.0))
        if abs(z_axis.dot(fallback)) > 0.99:
            fallback = Vector((0.0, 1.0, 0.0))
        x_axis = fallback.cross(z_axis)
    x_axis = x_axis.normalized()
    y_axis = z_axis.cross(x_axis).normalized()
    rotation_matrix = Matrix((x_axis, y_axis, z_axis)).transposed()
    return rotation_matrix.to_euler(), x_axis, y_axis, z_axis


def build_limb_chain(collection, start_point, direction, segments, material, rotation):
    direction = Vector(direction).normalized()
    cursor = Vector(start_point)
    objects = []
    for seg in segments:
        length = seg["length"]
        center = cursor + direction * (length / 2.0)
        obj = make_cylinder(collection, seg["name"], seg["radius"], length,
                             center, material, rotation=rotation)
        objects.append(obj)
        cursor = cursor + direction * length
    return cursor, objects


def save_blockout_output(filepath, overwrite=False):
    """Opt-in helper to persist the current scene to a .blend file so a
    human can inspect the generated blockout after headless Blender exits
    (build_miasma_blockout() alone only edits the in-memory scene and
    writes nothing to disk). Kept separate from the scene-isolated builder
    so no run ever touches the filesystem unless explicitly requested.
    """
    if os.path.exists(filepath) and not overwrite:
        raise FileExistsError(
            f"{filepath} already exists; pass overwrite=True (or the "
            "--overwrite CLI flag) to replace it, or choose a different "
            "path to avoid clobbering existing work."
        )
    bpy.ops.wm.save_as_mainfile(filepath=filepath)


def build_miasma_blockout():
    existing_coll = assert_collection_owned_or_absent(COLLECTION_NAME)
    for mat_name in MATERIAL_NAMES.values():
        assert_material_safe_to_reuse(mat_name, existing_coll)

    clear_collection(COLLECTION_NAME)
    collection = bpy.data.collections.new(COLLECTION_NAME)
    collection[OWNER_TAG] = True
    bpy.context.scene.collection.children.link(collection)

    p = PROPOSED_PROPORTIONS
    lay = PROPOSED_LAYOUT

    # Colors are resolved from PROPOSED_COLORS here, at build time, so
    # editing PROPOSED_COLORS and calling build_miasma_blockout() again
    # picks up the new values instead of stale ones captured at import.
    mats = {
        key: get_or_create_material(mat_name, PROPOSED_COLORS[key])
        for key, mat_name in MATERIAL_NAMES.items()
    }

    # Vertical stack, feet at z = 0.
    z = p["foot_size"][2]
    z_foot_center = p["foot_size"][2] / 2.0
    z_lower_leg_center = z + p["lower_leg_length"] / 2.0
    z = z + p["lower_leg_length"]
    z_upper_leg_center = z + p["upper_leg_length"] / 2.0
    z = z + p["upper_leg_length"]
    z_hip_bottom = z
    z_hip_center = z + p["hip_height"] / 2.0
    z = z + p["hip_height"]
    z_torso_bottom = z
    z_torso_center = z + p["torso_height"] / 2.0
    z = z + p["torso_height"]
    z_neck_center = z + p["neck_height"] / 2.0
    z = z + p["neck_height"]
    z_head_center = z + p["head_radius"]

    leg_offset_x = p["hip_width"] * 0.27

    for sign, side in ((-1.0, "L"), (1.0, "R")):
        hip_x = sign * leg_offset_x
        make_box(collection, f"Miasma_Foot_{side}", p["foot_size"],
                 (hip_x, p["foot_size"][1] * 0.15, z_foot_center), mats["suit_secondary"])
        make_cylinder(collection, f"Miasma_LowerLeg_{side}", p["lower_leg_radius"],
                      p["lower_leg_length"], (hip_x, 0.0, z_lower_leg_center), mats["suit_primary"])
        make_cylinder(collection, f"Miasma_UpperLeg_{side}", p["upper_leg_radius"],
                      p["upper_leg_length"], (hip_x, 0.0, z_upper_leg_center), mats["suit_primary"])
        make_box(collection, f"Miasma_SuitPanel_Shin_{side}",
                 (p["lower_leg_radius"] * 1.6, p["suit_panel_thickness"], p["lower_leg_length"] * 0.8),
                 (hip_x, p["lower_leg_radius"] + p["suit_panel_thickness"] / 2.0, z_lower_leg_center),
                 mats["suit_secondary"])

    make_box(collection, "Miasma_Hips", (p["hip_width"], p["hip_depth"], p["hip_height"]),
             (0.0, 0.0, z_hip_center), mats["suit_primary"])
    make_box(collection, "Miasma_Torso", (p["torso_width"], p["torso_depth"], p["torso_height"]),
             (0.0, 0.0, z_torso_center), mats["suit_primary"])
    make_box(collection, "Miasma_SuitPanel_Chest",
             (p["torso_width"] * 0.7, p["suit_panel_thickness"], p["torso_height"] * 0.55),
             (0.0, p["torso_depth"] / 2.0 + p["suit_panel_thickness"] / 2.0,
              z_torso_center + p["torso_height"] * 0.1), mats["suit_secondary"])
    make_cylinder(collection, "Miasma_Neck", p["head_radius"] * 0.35, p["neck_height"],
                  (0.0, 0.0, z_neck_center), mats["suit_primary"])
    make_ellipsoid(collection, "Miasma_Head",
                   (p["head_radius"], p["head_radius"] * 0.95, p["head_radius"]),
                   (0.0, 0.0, z_head_center), mats["mask_body"])

    mask_body_center_y = p["head_radius"] * 0.55
    mask_body_radius = (p["head_radius"] * 0.62, p["head_radius"] * 0.5, p["head_radius"] * 0.48)
    mask_body_center_z = z_head_center - p["head_radius"] * 0.12
    make_ellipsoid(collection, "Miasma_Mask_Body", mask_body_radius,
                   (0.0, mask_body_center_y, mask_body_center_z), mats["mask_body"])

    # Push the lens well clear of the mask body's maximum possible front
    # extent (center + Y-radius), not just the extent at the lens's own
    # height, so it can never sit behind the mask's curved surface.
    lens_depth = p["suit_panel_thickness"] * 0.6
    lens_margin = p["head_radius"] * 0.05
    lens_center_y = mask_body_center_y + mask_body_radius[1] + lens_margin + lens_depth / 2.0
    lens_center_z = z_head_center - p["head_radius"] * 0.08
    make_box(collection, "Miasma_Mask_Lens",
             (p["head_radius"] * 0.55, lens_depth, p["head_radius"] * 0.28),
             (0.0, lens_center_y, lens_center_z), mats["mask_lens"])

    for sign, side in ((-1.0, "L"), (1.0, "R")):
        filter_dir = (sign * lay["mask_filter_side_bias"], lay["mask_filter_forward_bias"], 0.0)
        rotation = axis_rotation_to(filter_dir)
        make_cylinder(collection, f"Miasma_Mask_Filter_{side}", p["mask_filter_radius"],
                      p["mask_filter_depth"],
                      (sign * p["head_radius"] * 0.55, p["head_radius"] * 0.65,
                       z_head_center - p["head_radius"] * 0.2),
                      mats["mask_body"], rotation=rotation)

    # tank_gap is clearance between outer surfaces, so the center offset
    # from the midline must add the radius back on top of half the gap.
    tank_center_offset = p["tank_radius"] + p["tank_gap"] / 2.0
    tank_y = -(p["torso_depth"] / 2.0 + p["tank_back_offset"])
    tank_z = z_hip_bottom + p["tank_height"] / 2.0 + 0.1

    # Strap centerline sits above the torso's top surface rather than
    # buried near it, so the visible exposed portion is a deliberate
    # majority of the strap radius (attachment overlap stays intentional
    # but small), instead of only a sliver poking through.
    torso_top_z = z_torso_bottom + p["torso_height"]
    strap_centerline_z = torso_top_z + p["harness_strap_radius"] * 0.5

    for sign, side in ((-1.0, "L"), (1.0, "R")):
        tank_x = sign * tank_center_offset
        make_cylinder(collection, f"Miasma_Tank_{side}", p["tank_radius"], p["tank_height"],
                      (tank_x, tank_y, tank_z), mats["tank_metal"])
        cap_height = p["tank_height"] * 0.12
        make_cylinder(collection, f"Miasma_Tank_Cap_{side}", p["tank_radius"] * 0.65, cap_height,
                      (tank_x, tank_y, tank_z + p["tank_height"] / 2.0 + cap_height / 2.0),
                      mats["tank_warning"])

        # Route the strap in two segments that both stay on/behind the
        # torso's surfaces: across the top of the shoulder from the front
        # midline to the back edge, then down the back to the tank's cap,
        # instead of a single straight line that would cut through the
        # torso's interior.
        shoulder_top = Vector((sign * p["torso_width"] * 0.42, 0.0, strap_centerline_z))
        back_shoulder = Vector((sign * p["torso_width"] * 0.42,
                                 -p["torso_depth"] / 2.0, strap_centerline_z))
        tank_top = Vector((tank_x, tank_y, tank_z + p["tank_height"] / 2.0))

        for seg_name, seg_start, seg_end in (
            (f"Miasma_Harness_Strap_{side}_Top", shoulder_top, back_shoulder),
            (f"Miasma_Harness_Strap_{side}_Back", back_shoulder, tank_top),
        ):
            seg_vec = seg_end - seg_start
            seg_len = seg_vec.length
            seg_center = (seg_start + seg_end) / 2.0
            seg_rotation = axis_rotation_to(seg_vec)
            make_cylinder(collection, seg_name, p["harness_strap_radius"], seg_len,
                          seg_center, mats["harness"], rotation=seg_rotation)

    shoulder_z = z_torso_bottom + p["torso_height"] * 0.85
    outward_rad = math.radians(lay["arm_outward_deg"])
    for sign, side in ((-1.0, "L"), (1.0, "R")):
        shoulder_point = Vector((sign * (p["torso_width"] / 2.0 + p["upper_arm_radius"] * 0.8),
                                  0.0, shoulder_z))
        direction = Vector((sign * math.sin(outward_rad), 0.0, -math.cos(outward_rad))).normalized()
        # up_hint fixes the twist so local +Y is the limb's lateral
        # "outward" face, needed to mount the forearm panel on the
        # outside of the limb rather than through its center.
        rotation, _, y_axis, _ = build_frame(direction, up_hint=(sign, 0.0, 0.0))
        end_point, _ = build_limb_chain(
            collection, shoulder_point, direction,
            [
                {"name": f"Miasma_UpperArm_{side}", "length": p["upper_arm_length"],
                 "radius": p["upper_arm_radius"]},
                {"name": f"Miasma_Forearm_{side}", "length": p["forearm_length"],
                 "radius": p["forearm_radius"]},
            ],
            mats["suit_primary"], rotation,
        )
        forearm_center = shoulder_point + direction * (p["upper_arm_length"] + p["forearm_length"] / 2.0)
        forearm_panel_center = forearm_center + y_axis * (p["forearm_radius"] + p["suit_panel_thickness"] / 2.0)
        make_box(collection, f"Miasma_SuitPanel_Forearm_{side}",
                 (p["forearm_radius"] * 1.6, p["suit_panel_thickness"], p["forearm_length"] * 0.75),
                 forearm_panel_center, mats["suit_secondary"], rotation=rotation)
        hand_center = end_point + direction * (p["hand_size"][2] / 2.0)
        make_box(collection, f"Miasma_Hand_{side}", p["hand_size"], hand_center,
                 mats["suit_secondary"], rotation=rotation)

    shoulder_pad_z = shoulder_z + 0.05
    for sign, side in ((-1.0, "L"), (1.0, "R")):
        make_box(collection, f"Miasma_SuitPanel_Shoulder_{side}",
                 (p["upper_arm_radius"] * 1.8, p["torso_depth"] * 0.7, p["upper_arm_length"] * 0.3),
                 (sign * (p["torso_width"] / 2.0 + p["upper_arm_radius"] * 0.3), 0.0, shoulder_pad_z),
                 mats["suit_secondary"])

    actual_total_height = z_head_center + p["head_radius"]
    print(f"[miasma_blockout] Built {len(collection.objects)} objects in '{COLLECTION_NAME}'.")
    print(f"[miasma_blockout] Proposed total_height={p['total_height']:.3f}, "
          f"actual stacked height={actual_total_height:.3f} "
          "(adjust proportions if these diverge before review).")
    return collection


if __name__ == "__main__":
    build_miasma_blockout()
    if "--" in sys.argv:
        script_args = sys.argv[sys.argv.index("--") + 1:]
        if "--save" in script_args:
            save_path = script_args[script_args.index("--save") + 1]
            save_blockout_output(save_path, overwrite="--overwrite" in script_args)
