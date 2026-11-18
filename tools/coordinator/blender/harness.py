"""Protected Blender build harness. Run by the coordinator, never edited by agents.

Blender -b --factory-startup --python-exit-code 1 --python harness.py -- --script S --out-dir D

Runs the agent-written modeling script in an empty scene (inside the macOS
sandbox the coordinator applies), then itself saves Miasma.blend, exports a
Roblox-oriented Miasma.fbx and renders front/side/three-quarter previews.
Keeping save/export/render here means outputs do not depend on agent code.
"""
import argparse
import json
import os
import runpy
import sys
import traceback

import bpy
from mathutils import Vector

VIEWS = {'front': (0.0, -1.0, 0.0), 'side': (1.0, 0.0, 0.0), 'three_quarter': (0.7071, -0.7071, 0.0)}


def parse_args():
    p = argparse.ArgumentParser()
    p.add_argument('--script', required=True)
    p.add_argument('--out-dir', required=True)
    p.add_argument('--resolution', type=int, default=1024)
    return p.parse_args(sys.argv[sys.argv.index('--') + 1:])


def miasma_collection():
    for name in ('Miasma', 'Miasma_Blockout'):
        col = bpy.data.collections.get(name)
        if col:
            col.name = 'Miasma'
            if col.name not in bpy.context.scene.collection.children:
                bpy.context.scene.collection.children.link(col)
            return col
    raise RuntimeError('The modeling script must build its geometry into a collection named "Miasma"')


def bounds(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    return lo, hi


def export_fbx(col, path):
    bpy.ops.object.select_all(action='DESELECT')
    objs = [o for o in col.all_objects if o.type in {'MESH', 'ARMATURE', 'EMPTY'}]
    for o in objs:
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = next(o for o in objs if o.type == 'MESH')
    # Roblox Blender export guidance: FBX All scaling, -Z forward, Y up,
    # no leaf bones, no baked animation for a static blockout.
    bpy.ops.export_scene.fbx(
        filepath=path, use_selection=True, object_types={'MESH', 'ARMATURE', 'EMPTY'},
        apply_unit_scale=True, apply_scale_options='FBX_SCALE_ALL', axis_forward='-Z', axis_up='Y',
        use_mesh_modifiers=True, mesh_smooth_type='FACE', add_leaf_bones=False, bake_anim=False,
        path_mode='AUTO')


def render_previews(col, out_dir, resolution):
    scene = bpy.context.scene
    meshes = [o for o in col.all_objects if o.type == 'MESH']
    lo, hi = bounds(meshes)
    center = (lo + hi) / 2
    height = max(hi.z - lo.z, 0.1)
    scene.render.engine = 'BLENDER_WORKBENCH'
    shading = scene.display.shading
    shading.light = 'STUDIO'
    shading.color_type = 'MATERIAL'
    shading.show_cavity = True
    shading.show_object_outline = True
    scene.render.resolution_x = scene.render.resolution_y = resolution
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    world = scene.world or bpy.data.worlds.new('PreviewWorld')
    scene.world = world
    world.color = (0.18, 0.19, 0.21)
    cam_data = bpy.data.cameras.new('PreviewCam')
    cam_data.lens = 50
    cam = bpy.data.objects.new('PreviewCam', cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    distance = max(height, (hi - lo).length * 0.8) * 1.75
    for name, direction in VIEWS.items():
        cam.location = center + Vector(direction) * distance + Vector((0, 0, height * 0.05))
        cam.rotation_euler = (center - cam.location).to_track_quat('-Z', 'Y').to_euler()
        scene.render.filepath = os.path.join(out_dir, 'previews', name + '.png')
        bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam)


def main():
    a = parse_args()
    out = os.path.abspath(a.out_dir)
    os.makedirs(os.path.join(out, 'previews'), exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sys.argv = [a.script]
    runpy.run_path(a.script, run_name='__main__')
    col = miasma_collection()
    if not any(o.type == 'MESH' for o in col.all_objects):
        raise RuntimeError('Collection "Miasma" contains no mesh objects')
    if bpy.context.object and bpy.context.object.mode != 'OBJECT':
        bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, 'Miasma.blend'), check_existing=False)
    export_fbx(col, os.path.join(out, 'Miasma.fbx'))
    render_previews(col, out, a.resolution)
    print('HARNESS_OK ' + json.dumps({'objects': len(col.all_objects), 'blender': bpy.app.version_string}))


if __name__ == '__main__':
    try:
        main()
    except Exception:
        traceback.print_exc()
        sys.exit(1)
