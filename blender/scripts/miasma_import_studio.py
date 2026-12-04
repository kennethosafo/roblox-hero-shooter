"""Rebuild the Studio-generated Miasma in Blender from a raw Studio export.

Blender -b --factory-startup --python-exit-code 1 --python miasma_import_studio.py -- \
    --src asset-imports/miasma_studio_export --out asset-imports/miasma_rebuild/Miasma_studio_source.blend

The export (written by a Studio command over a localhost receiver) holds, per
R15 MeshPart, chunked JSON geometry in part-local studs, its CFrame and rig
attachments, and raw RGBA texture buffers (base64). Gear is primitive Parts.

Conventions: 1 Blender unit = 1 stud. Roblox (x, y, z) -> Blender (x, -z, y),
so Roblox -Z (forward) becomes Blender +Y; the stored template is turned
180 degrees, so the character faces Blender -Y (front view).
This script only reconstructs; proportion changes live in miasma_reproportion.py.
"""
import argparse
import base64
import glob
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector


def args():
    p = argparse.ArgumentParser()
    p.add_argument('--src', required=True)
    p.add_argument('--out', required=True)
    return p.parse_args(sys.argv[sys.argv.index('--') + 1:])


A = None  # filled in main


def load(name):
    with open(os.path.join(A.src, name)) as f:
        return json.load(f)


def chunks(prefix, key, n):
    out = []
    for i in range(1, n + 1):
        out.extend(load(f'{prefix}__{key}__{i:03d}.json'))
    return out


# Roblox world -> Blender world (Y-up to Z-up, right-handed both).
R2B = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def cframe(c):
    x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = c
    return Matrix(((r00, r01, r02, x), (r10, r11, r12, y), (r20, r21, r22, z), (0, 0, 0, 1)))


_images = {}


def image(asset_id, colour=True):
    if not asset_id:
        return None
    key = ''.join(ch for ch in asset_id if ch.isdigit())
    if key in _images:
        return _images[key]
    header = os.path.join(A.src, f'tex_{key}__header.json')
    if not os.path.exists(header):
        return None
    h = load(os.path.basename(header))
    raw = ''.join(open(os.path.join(A.src, f'tex_{key}__{i:03d}.b64')).read() for i in range(1, h['chunks'] + 1))
    px = np.frombuffer(base64.b64decode(raw), dtype=np.uint8).reshape(h['h'], h['w'], 4)[::-1].astype(np.float32) / 255
    img = bpy.data.images.new(f'tex_{key}', h['w'], h['h'], alpha=True)
    img.colorspace_settings.name = 'sRGB' if colour else 'Non-Color'
    img.pixels.foreach_set(px.ravel())
    img.pack()
    _images[key] = img
    return img


def material(h):
    m = bpy.data.materials.new('M_' + h['name'])
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes['Principled BSDF']
    bsdf.inputs['Base Color'].default_value = (*h['color'], 1)
    colour = image(h['colorMap'] or h['texture'])
    if colour:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = colour
        nt.links.new(t.outputs['Color'], bsdf.inputs['Base Color'])
    for key, socket in (('roughnessMap', 'Roughness'), ('metalnessMap', 'Metallic')):
        img = image(h[key], colour=False)
        if img:
            t = nt.nodes.new('ShaderNodeTexImage'); t.image = img
            nt.links.new(t.outputs['Color'], bsdf.inputs[socket])
    img = image(h['normalMap'], colour=False)
    if img:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = img
        nm = nt.nodes.new('ShaderNodeNormalMap')
        nt.links.new(t.outputs['Color'], nm.inputs['Color'])
        nt.links.new(nm.outputs['Normal'], bsdf.inputs['Normal'])
    return m


def build_part(col, name):
    prefix = f'mesh_{name}'
    h = load(prefix + '__header.json')
    c = h['chunks']
    verts, uvs, faces = chunks(prefix, 'verts', c['verts']), chunks(prefix, 'uvs', c['uvs']), chunks(prefix, 'faces', c['faces'])
    scale = [s / m if m else 1 for s, m in zip(h['size'], h['meshSize'])]
    pts = [Vector((verts[i] * scale[0], verts[i + 1] * scale[1], verts[i + 2] * scale[2])) for i in range(0, len(verts), 3)]
    tris = [(faces[i], faces[i + 3], faces[i + 6]) for i in range(0, len(faces), 9)]
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(p) for p in pts], [], tris)
    uv = me.uv_layers.new(name='UVMap')
    loop_uv = []
    for i in range(0, len(faces), 9):
        for k in range(3):
            u = faces[i + 3 * k + 1]
            loop_uv.append((uvs[2 * u], 1 - uvs[2 * u + 1]) if u >= 0 else (0, 0))
    uv.data.foreach_set('uv', [x for p in loop_uv for x in p])
    me.validate(clean_customdata=False)
    for poly in me.polygons:
        poly.use_smooth = True
    me.materials.append(material(h))
    ob = bpy.data.objects.new(name, me)
    ob.matrix_world = R2B @ cframe(h['cframe'])
    col.objects.link(ob)
    for aname, a in h['attachments'].items():
        e = bpy.data.objects.new(f'{name}.{aname}', None)
        e.empty_display_size = .15
        e.parent = ob
        e.matrix_parent_inverse = Matrix.Identity(4)
        e.matrix_basis = cframe(a)
        col.objects.link(e)
    return ob


def build_gear(col, g, parts):
    shape = g.get('shape') or 'Block'
    sx, sy, sz = g['size']
    if shape == 'Cylinder':  # Roblox cylinders run along local X
        bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=.5, depth=1)
        ob = bpy.context.active_object
        ob.data.transform(Matrix.Rotation(math.pi / 2, 4, 'Y') @ Matrix.Diagonal((sz, sy, sx, 1)))
    elif shape == 'Ball':
        bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=.5)
        ob = bpy.context.active_object
        ob.data.transform(Matrix.Diagonal((sx, sy, sz, 1)))
    else:
        bpy.ops.mesh.primitive_cube_add(size=1)
        ob = bpy.context.active_object
        ob.data.transform(Matrix.Diagonal((sx, sy, sz, 1)))
    ob.name = 'Gear_' + g['name']
    for c in ob.users_collection:
        c.objects.unlink(ob)
    col.objects.link(ob)
    ob.matrix_world = R2B @ cframe(g['cframe'])
    m = bpy.data.materials.new('G_' + g['name'])
    m.diffuse_color = (*g['color'], 1)
    m.use_nodes = True
    m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (*g['color'], 1)
    if g['material'] == 'Neon':
        m.node_tree.nodes['Principled BSDF'].inputs['Emission Color'].default_value = (*g['color'], 1)
        m.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = 2
    ob.data.materials.append(m)
    ob['weld_to'] = g.get('weldTo') or ''
    target = parts.get(g.get('weldTo') or '')
    if target:
        mw = ob.matrix_world.copy()
        ob.parent = target
        ob.matrix_world = mw
    return ob


def main():
    global A
    A = args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    manifest = load('manifest.json')
    col = bpy.data.collections.new('Miasma_Studio')
    bpy.context.scene.collection.children.link(col)
    parts = {p['name']: build_part(col, p['name']) for p in manifest['parts']}
    for g in manifest['gear']:
        build_gear(col, g, parts)
    # Recentre on the floor: feet at z=0, character centred on origin, facing -Y.
    meshes = [o for o in col.objects if o.type == 'MESH']
    pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    shift = Matrix.Translation(Vector((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z)))
    # The Studio template is stored turned 180 degrees about Y (Orientation 0,-180,0),
    # so after the axis swap it already faces Blender -Y (front view). No turn needed.
    turn = Matrix.Identity(4)
    for o in col.objects:
        if o.parent is None:
            o.matrix_world = turn @ shift @ o.matrix_world
    bpy.context.scene['miasma_joints'] = json.dumps(manifest['joints'])
    bpy.context.scene['source_hip_height'] = manifest['humanoid']['hipHeight']
    os.makedirs(os.path.dirname(os.path.abspath(A.out)), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(A.out), check_existing=False, compress=True)
    print('IMPORT_OK', json.dumps({'parts': len(parts), 'gear': len(manifest['gear']), 'height_studs': round(hi.z - lo.z, 3), 'images': len(_images)}))


if __name__ == '__main__':
    main()
