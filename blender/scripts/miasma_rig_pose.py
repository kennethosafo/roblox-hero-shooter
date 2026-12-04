"""Pose the skinned Miasma rig for deformation review (not a game animation).

Blender -b Miasma_v2_rigged.blend --python miasma_rig_pose.py -- --pose rifle --out posed.blend [--gun-length 2.9]
Poses: rifle (shouldered aim), medkit (hands at chest, head down), cross (arm across chest stress test).
Arms are solved with IK onto contacts defined relative to the posed shoulders,
so the same targets work for any proportion pass. Prints hand-contact gaps.
"""
import argparse
import json
import math
import sys

import bpy
from mathutils import Matrix, Vector

FWD, RIGHT, UP = Vector((0, -1, 0)), Vector((-1, 0, 0)), Vector((0, 0, 1))


def rot(pb, x=0, y=0, z=0):
    pb.rotation_mode = 'XYZ'
    pb.rotation_euler = (math.radians(x), math.radians(y), math.radians(z))


def box(name, size, loc, colour, parent):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.active_object; o.name = name; o.scale = size
    m = bpy.data.materials.new(name); m.diffuse_color = (*colour, 1)
    m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (*colour, 1)
    o.data.materials.append(m)
    if parent:
        o.parent = parent; o.matrix_parent_inverse = parent.matrix_world.inverted()
    return o


def empty(name, loc):
    e = bpy.data.objects.new(name, None); e.location = loc
    bpy.context.scene.collection.objects.link(e)
    return e


def ik(rig, side, target, pole, aim, pole_angle=-90):
    pb = rig.pose.bones
    c = pb[f'{side}LowerArm'].constraints.new('IK')
    c.target = empty(f'{side}Target', target); c.pole_target = empty(f'{side}Pole', pole)
    c.chain_count = 2; c.pole_angle = math.radians(pole_angle)
    t = pb[f'{side}Hand'].constraints.new('DAMPED_TRACK'); t.target = empty(f'{side}Aim', aim)


def load_weapon(folder, scale):
    """Build the real exported weapon (Roblox local frame, muzzle along -Z) facing Blender -Y."""
    import base64, json as js, os
    import numpy as np
    man = js.load(open(os.path.join(folder, 'weapon_manifest.json')))
    piv = bpy.data.objects.new('Weapon', None); bpy.context.scene.collection.objects.link(piv)
    # Roblox (x, y, z) -> Blender (-x, z, y): up stays up, muzzle (-Z) points Blender -Y.
    conv = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    images = {}
    for name in man['parts']:
        d = js.load(open(os.path.join(folder, f'w_{name}.json')))
        sc = [a / b if b else 1 for a, b in zip(d['size'], d['meshSize'])]
        x, y, z, *r = d['cframe']
        cfm = Matrix(((r[0], r[1], r[2], x), (r[3], r[4], r[5], y), (r[6], r[7], r[8], z), (0, 0, 0, 1)))
        v = d['verts']
        pts = [tuple(conv @ cfm @ Vector((v[i] * sc[0], v[i + 1] * sc[1], v[i + 2] * sc[2]))) for i in range(0, len(v), 3)]
        f = d['faces']
        me = bpy.data.meshes.new(name); me.from_pydata(pts, [], [(f[i], f[i + 2], f[i + 4]) for i in range(0, len(f), 6)])
        me.flip_normals() if hasattr(me, 'flip_normals') else None
        uv = me.uv_layers.new(); flat = []
        for i in range(0, len(f), 6):
            for k in range(3):
                u = f[i + 2 * k + 1]; flat += [d['uvs'][2 * u], 1 - d['uvs'][2 * u + 1]] if u >= 0 else [0, 0]
        uv.data.foreach_set('uv', flat)
        m = bpy.data.materials.new(name); m.use_nodes = True
        bsdf = m.node_tree.nodes['Principled BSDF']; bsdf.inputs['Base Color'].default_value = (*d['color'], 1)
        key = ''.join(ch for ch in d['tex'] if ch.isdigit())
        hdr = os.path.join(folder, f'tex_{key}__header.json')
        if key and os.path.exists(hdr):
            if key not in images:
                h = js.load(open(hdr))
                raw = ''.join(open(os.path.join(folder, f'tex_{key}__{i:03d}.b64')).read() for i in range(1, h['chunks'] + 1))
                px = np.frombuffer(base64.b64decode(raw), dtype=np.uint8).reshape(h['h'], h['w'], 4)[::-1].astype(np.float32) / 255
                img = bpy.data.images.new('wtex_' + key, h['w'], h['h'], alpha=True); img.pixels.foreach_set(px.ravel()); images[key] = img
            t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = images[key]
            m.node_tree.links.new(t.outputs['Color'], bsdf.inputs['Base Color'])
        me.materials.append(m)
        for poly in me.polygons:
            poly.use_smooth = False
        o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); o.parent = piv
    marks = {}
    for k, c in man['atts'].items():
        marks[k] = conv @ Vector(c[:3])
    piv.scale = (scale, scale, scale)
    return piv, {k: v * scale for k, v in marks.items()}


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--pose', default='rifle')
    p.add_argument('--out', required=True)
    p.add_argument('--gun-length', type=float, default=2.9)
    p.add_argument('--weapon-dir', default='')
    p.add_argument('--weapon-scale', type=float, default=0.89)
    a = p.parse_args(sys.argv[sys.argv.index('--') + 1:])
    scene = bpy.context.scene
    rig = scene.objects['Miasma_Rig']
    pb = rig.pose.bones
    W = rig.matrix_world
    contacts = {}
    if a.pose == 'rifle_real':
        rot(pb['LowerTorso'], 0, -12, 0)
        rot(pb['UpperTorso'], 6, -18, 0)
        rot(pb['Head'], 4, 26, 0)
        bpy.context.view_layer.update()
        gun, mk = load_weapon(a.weapon_dir, a.weapon_scale)
        rs0 = W @ pb['RightUpperArm'].head
        # Stylised third-person hold: bore near shoulder height, stock against the chest pad;
        # the big head sits above the sights rather than a realistic cheek weld.
        grip_world = rs0 + RIGHT * -0.30 + FWD * 1.35 + UP * -0.30
        gun.location = grip_world - mk['GripPoint']
        bpy.context.view_layer.update()
        grip, support = gun.location + mk['GripPoint'], gun.location + mk['SupportPoint']
        rs, ls = W @ pb['RightUpperArm'].head, W @ pb['LeftUpperArm'].head
        # Wrist targets sit behind/below the contact so the glove wraps it instead of the wrist.
        # Pole angles measured on this rig: right elbow out and down, left elbow tucked under the gun.
        ik(rig, 'Right', grip + FWD * -0.22 + UP * 0.12, rs + RIGHT * 1.3 + UP * -1.0 + FWD * 0.2, grip + FWD * 0.25 + UP * -0.45, 45)
        ik(rig, 'Left', support + FWD * -0.25 + UP * -0.22 + RIGHT * -0.08, ls + RIGHT * -0.7 + UP * -1.6, support + FWD * 0.5 + UP * -0.05, 135)
        contacts = {'Right': grip + FWD * -0.22 + UP * 0.12, 'Left': support + FWD * -0.25 + UP * -0.22 + RIGHT * -0.08}
        bpy.context.view_layer.update()
        stock_back = max((gun.matrix_world @ Vector(c)).y for o in gun.children for c in o.bound_box)
        print('GUN', json.dumps({'grip': [round(v, 2) for v in grip], 'stock_back_y': round(stock_back, 2), 'right_shoulder_y': round(rs.y, 2)}))
    elif a.pose == 'rifle':
        rot(pb['LowerTorso'], 0, -10, 0)          # hips start the blade (bone Y is up; -Y brings the left side forward)
        rot(pb['UpperTorso'], 8, -14, 0)          # chest leans in (+X tips forward), left shoulder forward
        rot(pb['Head'], 12, 22, 0)                # chin down onto the stock, eyes back on target
        bpy.context.view_layer.update()
        rs = W @ pb['RightUpperArm'].head
        L = a.gun_length
        pocket = rs + RIGHT * -0.32 + FWD * 0.50 + UP * 0.12
        grip = pocket + FWD * (0.36 * L) + UP * (-0.10 * L)
        guard = grip + FWD * (0.31 * L) + UP * (0.06 * L)
        piv = bpy.data.objects.new('Rifle', None); scene.collection.objects.link(piv)
        piv.matrix_world = Matrix.Translation(pocket)
        box('Rifle_body', (0.05 * L, 0.55 * L, 0.08 * L), pocket + FWD * 0.5 * L, (0.12, 0.13, 0.15), piv)
        box('Rifle_barrel', (0.02 * L, 0.3 * L, 0.02 * L), pocket + FWD * 0.92 * L, (0.08, 0.08, 0.09), piv)
        box('Rifle_stock', (0.045 * L, 0.24 * L, 0.1 * L), pocket + FWD * 0.12 * L + UP * -0.01 * L, (0.12, 0.13, 0.15), piv)
        box('Rifle_grip', (0.04 * L, 0.05 * L, 0.12 * L), grip + UP * 0.03 * L, (0.1, 0.1, 0.1), piv)
        box('Rifle_mag', (0.04 * L, 0.06 * L, 0.13 * L), grip + FWD * 0.13 * L + UP * 0.0, (0.2, 0.2, 0.22), piv)
        ik(rig, 'Right', grip, rs + RIGHT * 1.2 + UP * -1.0 + FWD * -0.3, grip + FWD * 0.15 + UP * -0.4)
        ls = W @ pb['LeftUpperArm'].head
        ik(rig, 'Left', guard + UP * -0.08, ls + RIGHT * -0.6 + UP * -1.6, guard + FWD * 0.5 + RIGHT * 0.1)
        contacts = {'Right': grip, 'Left': guard + UP * -0.08}
    elif a.pose == 'medkit':
        rot(pb['UpperTorso'], 10, 0, 0); rot(pb['Head'], 22, 0, 0)
        bpy.context.view_layer.update()
        chest = (W @ pb['UpperTorso'].head + W @ pb['UpperTorso'].tail) / 2 + FWD * 1.1 + UP * -0.25
        for side, sgn in (('Right', 1), ('Left', -1)):
            sh = W @ pb[f'{side}UpperArm'].head
            target = chest + RIGHT * 0.35 * sgn
            ik(rig, side, target, sh + RIGHT * 1.0 * sgn + UP * -1.2, target + FWD * 0.3 + RIGHT * -0.3 * sgn, 45 if side == 'Right' else 135)
            contacts[side] = target
        box('Medkit', (0.7, 0.45, 0.45), chest, (0.85, 0.2, 0.2), None)
    elif a.pose == 'cross':
        bpy.context.view_layer.update()
        ls = W @ pb['LeftUpperArm'].head
        target = ls + RIGHT * 1.6 + FWD * 0.9 + UP * -0.2
        ik(rig, 'Left', target, ls + RIGHT * -0.5 + UP * -1.4, target + RIGHT * 0.5, 135)
        contacts['Left'] = target
    bpy.context.view_layer.update()
    gaps = {s: round(((W @ pb[f'{s}Hand'].head) - t).length, 3) for s, t in contacts.items()}
    bpy.ops.wm.save_as_mainfile(filepath=a.out, check_existing=False)
    print('POSE_OK', json.dumps({'pose': a.pose, 'wrist_gaps': gaps}))


if __name__ == '__main__':
    main()
