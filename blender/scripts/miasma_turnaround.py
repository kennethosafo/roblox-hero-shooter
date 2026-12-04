"""Render a labelled turnaround contact sheet of a Miasma .blend.

Blender -b <file.blend> --python miasma_turnaround.py -- --out sheet.png [--views front,left,back,right,three_quarter] [--size 640]
Renders every visible mesh with EEVEE under a neutral three-point rig and
stitches the views left-to-right into one PNG for side-by-side review.
"""
import argparse
import math
import os
import sys
import tempfile

import bpy
import numpy as np
from mathutils import Vector

DIRS = {'front': (0, -1), 'three_quarter': (0.7071, -0.7071), 'right': (1, 0), 'back': (0, 1), 'left': (-1, 0),
        'back_three_quarter': (-0.7071, 0.7071)}


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--out', required=True)
    p.add_argument('--views', default='front,three_quarter,right,back,left')
    p.add_argument('--size', type=int, default=640)
    p.add_argument('--zoom', type=float, default=1.0)
    p.add_argument('--target', default='')
    a = p.parse_args(sys.argv[sys.argv.index('--') + 1:])
    scene = bpy.context.scene
    meshes = [o for o in scene.objects if o.type == 'MESH' and o.visible_get()]
    pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    lo = Vector([min(q[i] for q in pts) for i in range(3)])
    hi = Vector([max(q[i] for q in pts) for i in range(3)])
    centre, height = (lo + hi) / 2, hi.z - lo.z
    if a.target:
        x, y, z, h = (float(v) for v in a.target.split(','))
        centre, height = Vector((x, y, z)), h
    scene.render.engine = 'BLENDER_EEVEE'
    scene.render.resolution_x = a.size
    scene.render.resolution_y = int(a.size * 1.25)
    scene.render.film_transparent = False
    scene.view_settings.view_transform = 'Standard'
    world = scene.world or bpy.data.worlds.new('W')
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes['Background'].inputs['Color'].default_value = (0.36, 0.39, 0.43, 1)
    world.node_tree.nodes['Background'].inputs['Strength'].default_value = 0.9
    for name, rot, energy in (('Key', (50, 0, 35), 4.0), ('Fill', (60, 0, -120), 1.5), ('Rim', (70, 0, 180), 2.5)):
        ld = bpy.data.lights.new(name, 'SUN'); ld.energy = energy
        lo_ = bpy.data.objects.new(name, ld); lo_.rotation_euler = [math.radians(v) for v in rot]
        scene.collection.objects.link(lo_)
    cam_data = bpy.data.cameras.new('Cam'); cam_data.type = 'ORTHO'; cam_data.ortho_scale = height * 1.18 / a.zoom
    cam = bpy.data.objects.new('Cam', cam_data); scene.collection.objects.link(cam); scene.camera = cam
    tiles = []
    tmp = tempfile.mkdtemp()
    for view in a.views.split(','):
        dx, dy = DIRS[view]
        cam.location = centre + Vector((dx, dy, 0.12)) * height * 3
        cam.rotation_euler = (centre - cam.location).to_track_quat('-Z', 'Y').to_euler()
        scene.render.filepath = os.path.join(tmp, view + '.png')
        bpy.ops.render.render(write_still=True)
        img = bpy.data.images.load(scene.render.filepath)
        w, h = img.size
        px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
        tiles.append(px)
    sheet = np.concatenate(tiles, axis=1)
    out = bpy.data.images.new('sheet', sheet.shape[1], sheet.shape[0], alpha=True)
    out.pixels.foreach_set(sheet.ravel())
    out.filepath_raw = os.path.abspath(a.out); out.file_format = 'PNG'; out.save()
    print('SHEET_OK', a.out, a.views)


if __name__ == '__main__':
    main()
