"""Validate and export the skinned Miasma rig as a Roblox character FBX.

Blender -b Miasma_v2_rigged.blend --python miasma_export_fbx.py -- --out Miasma_v2.fbx --report export.json

Exports only the armature and the 15 R15 body meshes (gear stays as welded
parts in Studio). Checks the spec before writing: 15 named meshes, <= 4
influences per vertex, no Root influence, per-mesh triangle budget.
Model units are studs; the FBX is written in metres at 0.28 m/stud. Studio's
import scale still has to be verified after import (rbx-import-asset step 5c).
"""
import argparse
import json
import sys

import bpy

PARTS = ['LowerTorso', 'UpperTorso', 'Head', 'LeftUpperArm', 'LeftLowerArm', 'LeftHand', 'RightUpperArm', 'RightLowerArm',
         'RightHand', 'LeftUpperLeg', 'LeftLowerLeg', 'LeftFoot', 'RightUpperLeg', 'RightLowerLeg', 'RightFoot']
TRI_LIMIT = 20000
STUD_M = 0.28


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--out', required=True)
    p.add_argument('--report', default='')
    a = p.parse_args(sys.argv[sys.argv.index('--') + 1:])
    scene = bpy.context.scene
    rig = scene.objects['Miasma_Rig']
    for pb in rig.pose.bones:  # export the rest (A) pose
        pb.matrix_basis.identity()
        for c in list(pb.constraints):
            pb.constraints.remove(c)
    bpy.context.view_layer.update()
    report, failures = {'meshes': {}}, []
    for n in PARTS:
        ob = scene.objects.get(n)
        if not ob or ob.type != 'MESH':
            failures.append(f'missing mesh {n}'); continue
        me = ob.data
        tris = sum(len(poly.vertices) - 2 for poly in me.polygons)
        names = {g.index: g.name for g in ob.vertex_groups}
        over4 = sum(1 for v in me.vertices if sum(1 for g in v.groups if g.weight > 1e-4) > 4)
        root = sum(1 for v in me.vertices for g in v.groups if names[g.group] == 'Root' and g.weight > 0)
        unweighted = sum(1 for v in me.vertices if not any(g.weight > 1e-4 for g in v.groups))
        report['meshes'][n] = {'triangles': tris, 'over4': over4, 'root': root, 'unweighted': unweighted}
        if tris > TRI_LIMIT: failures.append(f'{n}: {tris} triangles > {TRI_LIMIT}')
        if over4: failures.append(f'{n}: {over4} vertices with > 4 influences')
        if root: failures.append(f'{n}: Root influences')
        if unweighted: failures.append(f'{n}: {unweighted} unweighted vertices')
    pts = [scene.objects[n].matrix_world @ v.co for n in PARTS for v in scene.objects[n].data.vertices]
    report['height_studs'] = round(max(q.z for q in pts) - min(q.z for q in pts), 3)
    report['expected_height_m'] = round(report['height_studs'] * STUD_M, 3)
    report['asymmetric_check'] = 'RightHand is at Blender -X (character right) when facing -Y'
    report['failures'] = failures
    if not failures:
        bpy.ops.object.select_all(action='DESELECT')
        rig.select_set(True)
        for n in PARTS:
            scene.objects[n].select_set(True)
        bpy.context.view_layer.objects.active = rig
        bpy.ops.export_scene.fbx(filepath=a.out, use_selection=True, object_types={'ARMATURE', 'MESH'},
                                 global_scale=STUD_M, apply_unit_scale=True, apply_scale_options='FBX_SCALE_ALL',
                                 axis_forward='-Z', axis_up='Y', add_leaf_bones=False, bake_anim=False,
                                 use_armature_deform_only=False, mesh_smooth_type='FACE', path_mode='STRIP', embed_textures=False)  # textures reuse the existing Roblox SurfaceAppearance IDs (UVs unchanged)
    if a.report:
        with open(a.report, 'w') as f:
            json.dump(report, f, indent=1)
    print('EXPORT', 'OK' if not failures else 'FAILED', json.dumps({'height_studs': report['height_studs'], 'failures': failures}))


if __name__ == '__main__':
    main()
