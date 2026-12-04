"""Rigid-part rifle-hold pose test for a Miasma .blend (review aid, not the final rig).

Blender -b Miasma_x.blend --python miasma_pose_test.py -- --out posed.blend [--label v2]

Builds a temporary armature from the R15 rig attachments, bone-parents the
existing parts, adds a proxy rifle (AR_L-sized: grip-to-handguard 1.22 studs)
shouldered in a standard ready/aim stance, and solves both arms with IK.
Reports how far each hand falls short of its contact, so proportion choices
can be judged numerically as well as visually.
"""
import argparse
import json
import math
import sys

import bpy
from mathutils import Matrix, Vector

S = None


def ob(name):
    return S.objects[name]


def att(part, name):
    return ob(f'{part}.{name}').matrix_world.translation.copy()


def box(name, size, loc, colour):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (*colour, 1)
    o.data.materials.append(m)
    return o


def main():
    global S
    p = argparse.ArgumentParser()
    p.add_argument('--out', required=True)
    p.add_argument('--label', default='')
    p.add_argument('--gun-length', type=float, default=3.9)
    p.add_argument('--blade', type=float, default=35.0)
    a = p.parse_args(sys.argv[sys.argv.index('--') + 1:])
    S = bpy.context.scene
    j = {}
    for side in ('Left', 'Right'):
        j[side] = dict(sh=att('UpperTorso', f'{side}ShoulderRigAttachment'), el=att(f'{side}UpperArm', f'{side}ElbowRigAttachment'),
                       wr=att(f'{side}LowerArm', f'{side}WristRigAttachment'))
        hand = ob(f'{side}Hand')
        hc = sum((hand.matrix_world @ Vector(c) for c in hand.bound_box), Vector()) / 8
        j[side]['tip'] = j[side]['wr'] + (hc - j[side]['wr']) * 2
    waist = att('UpperTorso', 'WaistRigAttachment')
    neck = att('UpperTorso', 'NeckRigAttachment')
    head_top = Vector((neck.x, neck.y, neck.z + 1.3))

    arm_data = bpy.data.armatures.new('PoseRig')
    rig = bpy.data.objects.new('PoseRig', arm_data)
    S.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode='EDIT')
    eb = arm_data.edit_bones

    def bone(name, head, tail, parent=None):
        b = eb.new(name); b.head = head; b.tail = tail
        if parent:
            b.parent = eb[parent]
        return b
    bone('Torso', waist, neck)
    bone('Head', neck, head_top, 'Torso')
    for s in ('Left', 'Right'):
        d = j[s]
        bone(f'{s}Upper', d['sh'], d['el'], 'Torso')
        b = bone(f'{s}Lower', d['el'], d['wr'], f'{s}Upper'); b.use_connect = True
        bone(f'{s}Hand', d['wr'], d['tip'], f'{s}Lower').use_connect = True
    bpy.ops.object.mode_set(mode='OBJECT')

    def attach(obj_name, bone_name):
        o = ob(obj_name)
        mw = o.matrix_world.copy()
        o.parent = rig; o.parent_type = 'BONE'; o.parent_bone = bone_name
        bpy.context.view_layer.update()
        o.matrix_world = mw
    attach('UpperTorso', 'Torso'); attach('Head', 'Head')
    for s in ('Left', 'Right'):
        attach(f'{s}UpperArm', f'{s}Upper'); attach(f'{s}LowerArm', f'{s}Lower'); attach(f'{s}Hand', f'{s}Hand')
    bpy.context.view_layer.update()

    # Stance: slight forward lean into the gun, head dipped towards the sights.
    pb = rig.pose.bones
    pb['Torso'].rotation_mode = 'XYZ'; pb['Torso'].rotation_euler = (math.radians(-8), math.radians(-a.blade), 0)  # lean in, blade left shoulder forward
    pb['Head'].rotation_mode = 'XYZ'; pb['Head'].rotation_euler = (math.radians(10), math.radians(a.blade * 0.8), 0)  # eyes back on target
    bpy.context.view_layer.update()

    # Proxy rifle in torso space: butt in the right shoulder pocket, sight line near the eyes.
    torso_m = rig.matrix_world @ pb['Torso'].matrix
    rs = rig.matrix_world @ pb['RightUpper'].head
    fwd = Vector((0, -1, 0))  # aim straight at the target; only the body blades
    right = Vector((-1, 0, 0))  # character's right when facing -Y
    up = Vector((0, 0, 1))
    pocket = rs + right * -0.30 + fwd * 0.55 + up * 0.05
    length = a.gun_length
    axis = fwd
    # Contacts scale with the gun: AR_L at 3.9 studs has grip 0.36L and guard 0.31L further on.
    gun = {'grip': pocket + axis * (0.36 * length) + up * (-0.10 * length)}
    gun['guard'] = gun['grip'] + axis * (0.31 * length) + up * (0.06 * length)
    centre = pocket + axis * (length / 2)
    rot = Matrix((axis.cross(up).normalized(), axis, up)).transposed().to_4x4()
    L = length
    parts = [box('Rifle_body', (0.05 * L, 0.55 * L, 0.08 * L), (0, 0.02 * L, 0), (0.12, 0.13, 0.15)),
             box('Rifle_barrel', (0.02 * L, 0.3 * L, 0.02 * L), (0, 0.42 * L, 0.01 * L), (0.08, 0.08, 0.09)),
             box('Rifle_stock', (0.045 * L, 0.24 * L, 0.1 * L), (0, -0.38 * L, -0.01 * L), (0.12, 0.13, 0.15)),
             box('Rifle_grip', (0.04 * L, 0.05 * L, 0.11 * L), (0, -0.14 * L, -0.08 * L), (0.1, 0.1, 0.1)),
             box('Rifle_mag', (0.04 * L, 0.06 * L, 0.13 * L), (0, -0.02 * L, -0.1 * L), (0.2, 0.2, 0.22))]
    pivot = bpy.data.objects.new('Rifle', None); S.collection.objects.link(pivot)
    for prt in parts:
        prt.parent = pivot
    pivot.matrix_world = Matrix.Translation(centre) @ rot

    targets = {}
    for s, contact, pole in (('Right', gun['grip'], right * 1.0 + up * -0.8 + fwd * -0.3),
                             ('Left', gun['guard'], right * -0.8 + up * -1.2)):
        t = bpy.data.objects.new(f'{s}Target', None); t.location = contact; S.collection.objects.link(t)
        pl = bpy.data.objects.new(f'{s}Pole', None)
        pl.location = (rig.matrix_world @ pb[f'{s}Lower'].head) + pole * 2; S.collection.objects.link(pl)
        c = pb[f'{s}Lower'].constraints.new('IK'); c.target = t; c.pole_target = pl; c.chain_count = 2; c.pole_angle = math.radians(-90)
        h = pb[f'{s}Hand'].constraints.new('DAMPED_TRACK')
        aim = bpy.data.objects.new(f'{s}HandAim', None)
        aim.location = contact + (axis * 0.4 + up * -0.35 if s == 'Right' else axis * 0.45 + right * -0.1)
        S.collection.objects.link(aim); h.target = aim
        targets[s] = contact
    bpy.context.view_layer.update()
    result = {'label': a.label}
    for s in ('Left', 'Right'):
        wrist = rig.matrix_world @ pb[f'{s}Hand'].head
        reach = (rig.matrix_world @ pb[f'{s}Upper'].head - targets[s]).length
        chain = pb[f'{s}Upper'].length + pb[f'{s}Lower'].length
        result[s] = {'hand_gap_studs': round((wrist - targets[s]).length, 3), 'needed': round(reach, 3), 'arm_length': round(chain, 3)}
    S['pose_test'] = json.dumps(result)
    bpy.ops.wm.save_as_mainfile(filepath=a.out, check_existing=False)
    print('POSE_OK', json.dumps(result))


if __name__ == '__main__':
    main()
