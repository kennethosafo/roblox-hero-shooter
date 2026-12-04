"""Build a skinned Roblox R15 rig for the re-proportioned Miasma.

Blender -b Miasma_v2_proportions.blend --python miasma_rig.py -- --out Miasma_v2_rigged.blend [--report rig.json]

Follows Roblox's humanoid rig spec (create.roblox.com/docs/art/characters/specifications):
Root > HumanoidRootNode > LowerTorso > UpperTorso > Head/arms, LowerTorso > legs;
15 mesh objects named after their R15 part; <= 4 influences; no Root influence.

Each part is weighted fully to its own bone, then blended linearly across a
per-joint radius into the neighbouring bone, so elbows, shoulders, knees and
the waist bend as one surface instead of rigid blocks clipping. Shoulder-pad
vertices keep part of their weight on UpperTorso so raising or crossing an arm
does not swing the pad into the head or chest. Gear stays as separate welded
parts in Studio and is not exported. Finger bones are a later pass.
"""
import argparse
import json
import sys

import bpy
from mathutils import Vector

PARTS = ['LowerTorso', 'UpperTorso', 'Head', 'LeftUpperArm', 'LeftLowerArm', 'LeftHand', 'RightUpperArm', 'RightLowerArm',
         'RightHand', 'LeftUpperLeg', 'LeftLowerLeg', 'LeftFoot', 'RightUpperLeg', 'RightLowerLeg', 'RightFoot']
PARENT = {'LowerTorso': 'HumanoidRootNode', 'UpperTorso': 'LowerTorso', 'Head': 'UpperTorso'}
for s in ('Left', 'Right'):
    PARENT.update({f'{s}UpperArm': 'UpperTorso', f'{s}LowerArm': f'{s}UpperArm', f'{s}Hand': f'{s}LowerArm',
                   f'{s}UpperLeg': 'LowerTorso', f'{s}LowerLeg': f'{s}UpperLeg', f'{s}Foot': f'{s}LowerLeg'})
# Bone head = the joint attachment on the part itself; tail = the joint where its child attaches.
JOINT = {'LowerTorso': ('LowerTorso', 'RootRigAttachment'), 'UpperTorso': ('UpperTorso', 'WaistRigAttachment'),
         'Head': ('Head', 'NeckRigAttachment')}
TAIL = {'LowerTorso': ('UpperTorso', 'WaistRigAttachment'), 'UpperTorso': ('UpperTorso', 'NeckRigAttachment')}
RADIUS = {'UpperTorso': .30, 'Head': .14}
CHILD_INTO_PARENT_MAX = {'LeftUpperArm': .25, 'RightUpperArm': .25}  # torso shoulder area follows arms only a little
for s in ('Left', 'Right'):
    JOINT.update({f'{s}UpperArm': (f'{s}UpperArm', f'{s}ShoulderRigAttachment'), f'{s}LowerArm': (f'{s}LowerArm', f'{s}ElbowRigAttachment'),
                  f'{s}Hand': (f'{s}Hand', f'{s}WristRigAttachment'), f'{s}UpperLeg': (f'{s}UpperLeg', f'{s}HipRigAttachment'),
                  f'{s}LowerLeg': (f'{s}LowerLeg', f'{s}KneeRigAttachment'), f'{s}Foot': (f'{s}Foot', f'{s}AnkleRigAttachment')})
    TAIL.update({f'{s}UpperArm': (f'{s}LowerArm', f'{s}ElbowRigAttachment'), f'{s}LowerArm': (f'{s}Hand', f'{s}WristRigAttachment'),
                 f'{s}UpperLeg': (f'{s}LowerLeg', f'{s}KneeRigAttachment'), f'{s}LowerLeg': (f'{s}Foot', f'{s}AnkleRigAttachment')})
    RADIUS.update({f'{s}UpperArm': .30, f'{s}LowerArm': .24, f'{s}Hand': .12, f'{s}UpperLeg': .30, f'{s}LowerLeg': .24, f'{s}Foot': .12})
PAD_TORSO_SHARE = 0.35


def att(part, name):
    return bpy.context.scene.objects[f'{part}.{name}'].matrix_world.translation.copy()


def mesh_centre(name):
    o = bpy.context.scene.objects[name]
    pts = [o.matrix_world @ v.co for v in o.data.vertices]
    return sum(pts, Vector()) / len(pts), pts


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--out', required=True)
    p.add_argument('--report', default='')
    a = p.parse_args(sys.argv[sys.argv.index('--') + 1:])
    scene = bpy.context.scene
    heads = {n: att(*JOINT[n]) for n in PARTS}
    tails = {n: att(*TAIL[n]) for n in TAIL}
    tails['Head'] = heads['Head'] + Vector((0, 0, 1.2))
    for s in ('Left', 'Right'):
        for end in ('Hand', 'Foot'):
            c, pts = mesh_centre(f'{s}{end}')
            if end == 'Hand':
                tails[f'{s}Hand'] = heads[f'{s}Hand'] + (c - heads[f'{s}Hand']) * 2
            else:
                tails[f'{s}Foot'] = Vector((c.x, min(q.y for q in pts), min(q.z for q in pts) + .15))
    root_pos = heads['LowerTorso']

    # Everything moves so the floor sits at z=0 directly under the root joint.
    floor = min(v.z for n in PARTS for v in mesh_centre(n)[1])
    shift = Vector((-root_pos.x, -root_pos.y, -floor))
    for o in scene.objects:
        if o.parent is None:
            o.location += shift
    bpy.context.view_layer.update()
    heads = {k: v + shift for k, v in heads.items()}
    tails = {k: v + shift for k, v in tails.items()}

    arm = bpy.data.armatures.new('Miasma_Rig')
    rig = bpy.data.objects.new('Miasma_Rig', arm)
    scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode='EDIT')
    eb = arm.edit_bones
    root = eb.new('Root'); root.head = (0, 0, 0); root.tail = (0, 0, .5)
    hrn = eb.new('HumanoidRootNode'); hrn.head = heads['LowerTorso']; hrn.tail = heads['LowerTorso'] + Vector((0, 0, .5)); hrn.parent = root
    for n in PARTS:  # PARTS is ordered parents-first
        b = eb.new(n); b.head = heads[n]; b.tail = tails[n]
        b.parent = eb[PARENT[n]]
        b.use_connect = False
        b.roll = 0
    bpy.ops.object.mode_set(mode='OBJECT')
    bones = {b.name: b for b in arm.bones}

    report = {'bones': len(arm.bones), 'parts': {}}
    for n in PARTS:
        ob = scene.objects[n]
        mw = ob.matrix_world.copy()
        ob.parent = rig
        ob.matrix_world = mw
        ob.vertex_groups.clear()
        groups = {}

        def group(name):
            if name not in groups:
                groups[name] = ob.vertex_groups.new(name=name)
            return groups[name]
        head, tail = heads[n], tails[n]
        axis = (tail - head).normalized()
        length = (tail - head).length
        children = [c for c in PARTS if PARENT.get(c) == n]
        counts = {}
        for v in ob.data.vertices:
            w = mw @ v.co
            weights = {}
            # Share for the parent across this part's own joint: 0.5 at the joint, 1 at -r, 0 at +r.
            parent = PARENT[n]
            sp = 0.0
            if parent != 'HumanoidRootNode':
                r = RADIUS.get(n, .2)
                sp = max(0.0, min(1.0, 0.5 * (1 - (w - head).dot(axis) / r)))
            # Share for the nearest child across the child's joint: 0.5 at the joint, 1 past +r.
            best = None
            for c in children:
                ch = heads[c]
                r = RADIUS.get(c, .2)
                d = (w - ch).dot((tails[c] - ch).normalized())
                if d > -r and (w - ch).length < max(.9, r * 3):
                    sc = min(1.0, 0.5 * (1 + d / r))
                    if best is None or sc > best[1]:
                        best = (c, sc)
            sc = min(best[1], CHILD_INTO_PARENT_MAX.get(best[0], 1.0)) if best else 0.0
            if sp + sc > 1:
                sp, sc = sp / (sp + sc), sc / (sp + sc)
            weights[n] = 1 - sp - sc
            if sp:
                weights[parent] = sp
            if best and sc:
                weights[best[0]] = sc
            # Shoulder pads ride partly with the torso so they don't swing into the head or chest.
            if n.endswith('UpperArm') and w.z > head.z - 0.12 and (w - head).dot(axis) < .45:
                own = weights[n]
                weights[n] = own * (1 - PAD_TORSO_SHARE)
                weights['UpperTorso'] = weights.get('UpperTorso', 0) + own * PAD_TORSO_SHARE
            top = sorted(weights.items(), key=lambda kv: -kv[1])[:4]
            total = sum(x for _, x in top)
            for bone, x in top:
                if x > 1e-4:
                    group(bone).add([v.index], x / total, 'REPLACE')
                    counts[bone] = counts.get(bone, 0) + 1
        mod = ob.modifiers.new('Armature', 'ARMATURE'); mod.object = rig
        report['parts'][n] = counts
    # Rest-pose attachments are no longer needed (Studio regenerates rig attachments from bones),
    # but keep them parented for reference; gear stays for review renders only.
    for g in [o for o in scene.objects if o.name.startswith('Gear_')]:
        target = g.get('weld_to')
        if target in bones:  # follow the bone in posed review renders
            mw = g.matrix_world.copy()
            g.parent = rig; g.parent_type = 'BONE'; g.parent_bone = target
            bpy.context.view_layer.update()
            g.matrix_world = mw
    scene['rig_notes'] = 'Gear_* objects are review-only and are not exported.'
    bpy.ops.wm.save_as_mainfile(filepath=a.out, check_existing=False, compress=True)
    if a.report:
        with open(a.report, 'w') as f:
            json.dump(report, f, indent=1)
    print('RIG_OK', json.dumps({'bones': report['bones'], 'shift': [round(x, 3) for x in shift]}))


if __name__ == '__main__':
    main()
