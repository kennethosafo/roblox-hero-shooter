"""Protected Blender validator. Run by the coordinator, never edited by agents.

Blender -b --factory-startup --python-exit-code 1 --python validate.py -- --dir D --report R

Opens D/Miasma.blend and checks parts, mesh validity, transforms, scale,
proportions and triangle budget; re-imports D/Miasma.fbx into an empty scene
to check scale and mesh count survive export; checks the three previews are
real renders. Writes a JSON report; "passed" is true only if every check passes.
"""
import argparse
import json
import math
import os
import sys
import traceback

import bpy
import numpy as np
from mathutils import Vector

# Name keywords (case-insensitive, matched against object names) -> minimum count.
REQUIRED_PARTS = {
    'torso': (('torso', 'body', 'chest'), 1),
    'head': (('head',), 1),
    'mask': (('mask', 'respirator'), 1),
    'tanks_or_canisters': (('tank', 'canister', 'vial'), 2),
    'arms': (('arm',), 2),
    'hands': (('hand', 'glove'), 2),
    'legs': (('leg', 'thigh', 'shin'), 2),
    'feet': (('boot', 'foot', 'feet'), 2),
}
HEIGHT_M = (1.6, 2.6)          # 1 Blender unit = 1 m; ~5.7-9.3 studs at 0.28 m/stud
TRIANGLES = (800, 30000)       # low-poly blockout budget
MIN_OBJECTS = 12
STUD_M = 0.28


class Report:
    def __init__(self):
        self.checks, self.stats = [], {}

    def check(self, name, ok, detail=''):
        self.checks.append({'name': name, 'ok': bool(ok), 'detail': str(detail)[:400]})
        return ok

    def data(self):
        failures = [f"{c['name']}: {c['detail']}" for c in self.checks if not c['ok']]
        return {'passed': not failures and bool(self.checks), 'failures': failures,
                'checks': self.checks, 'stats': self.stats}


def bounds(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    if not pts:
        return Vector((0, 0, 0)), Vector((0, 0, 0))
    return (Vector([min(p[i] for p in pts) for i in range(3)]),
            Vector([max(p[i] for p in pts) for i in range(3)]))


def check_blend(r, path):
    if not r.check('blend_exists', os.path.isfile(path), path):
        return None
    bpy.ops.wm.open_mainfile(filepath=path)
    col = bpy.data.collections.get('Miasma')
    if not r.check('collection_Miasma', col is not None, 'collection "Miasma" missing'):
        return None
    meshes = [o for o in col.all_objects if o.type == 'MESH']
    r.check('object_count', len(meshes) >= MIN_OBJECTS, f'{len(meshes)} mesh objects (need >= {MIN_OBJECTS} separate parts)')
    names = [o.name.lower() for o in meshes]
    for part, (keys, need) in REQUIRED_PARTS.items():
        found = [n for n in names if any(k in n for k in keys)]
        r.check(f'part_{part}', len(found) >= need, f'{len(found)} found (need {need}; name keywords {keys})')
    bad_mesh, unscaled, no_mat, tris, ngons = [], [], [], 0, 0
    for o in meshes:
        me = o.data
        coords = np.empty(len(me.vertices) * 3)
        me.vertices.foreach_get('co', coords)
        if not len(me.vertices) or not len(me.polygons) or not np.isfinite(coords).all():
            bad_mesh.append(o.name)
        elif me.copy().validate(verbose=False):
            bad_mesh.append(o.name + ' (invalid geometry)')
        if any(abs(s - 1) > 1e-3 for s in o.scale):
            unscaled.append(f'{o.name} {tuple(round(s, 3) for s in o.scale)}')
        if not [s for s in o.material_slots if s.material]:
            no_mat.append(o.name)
        tris += sum(len(p.vertices) - 2 for p in me.polygons)
        ngons += sum(1 for p in me.polygons if len(p.vertices) > 8)
    r.check('mesh_validity', not bad_mesh, ', '.join(bad_mesh) or 'all meshes valid')
    r.check('scale_applied', not unscaled, ', '.join(unscaled[:8]) or 'all object scales are 1')
    r.check('materials_assigned', not no_mat, ', '.join(no_mat[:8]) or 'every part has a material')
    r.check('triangle_budget', TRIANGLES[0] <= tris <= TRIANGLES[1], f'{tris} triangles (allowed {TRIANGLES})')
    lo, hi = bounds(meshes)
    size = hi - lo
    height = size.z
    center = (lo + hi) / 2
    r.check('height', HEIGHT_M[0] <= height <= HEIGHT_M[1], f'{height:.3f} m (allowed {HEIGHT_M})')
    r.check('feet_on_ground', abs(lo.z) <= 0.05, f'lowest point z={lo.z:.3f} m (must be ~0)')
    r.check('centered', abs(center.x) <= 0.35 and abs(center.y) <= 0.35, f'center x={center.x:.3f}, y={center.y:.3f}')
    r.check('chunky_proportions', height > 0 and size.x / height >= 0.3 and size.y >= 0.15,
            f'width/height={size.x / max(height, 1e-6):.2f} (need >= 0.30), depth={size.y:.2f} m')
    r.stats.update(objects=len(meshes), triangles=tris, ngons_over_8=ngons, height_m=round(height, 3),
                   width_m=round(size.x, 3), depth_m=round(size.y, 3),
                   roblox_studs_if_imported_as_meters=round(height / STUD_M, 2),
                   materials=len({s.material.name for o in meshes for s in o.material_slots if s.material}),
                   parts=sorted(o.name for o in meshes))
    return {'meshes': len(meshes), 'height': height}


def check_fbx(r, path, blend_info):
    if not r.check('fbx_exists', os.path.isfile(path) and os.path.getsize(path) > 2048, path):
        return
    bpy.ops.wm.read_factory_settings(use_empty=True)
    try:
        bpy.ops.import_scene.fbx(filepath=path)
    except Exception as e:
        r.check('fbx_import', False, e)
        return
    meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    r.check('fbx_import', bool(meshes), f'{len(meshes)} meshes re-imported')
    if blend_info:
        r.check('fbx_mesh_count', len(meshes) == blend_info['meshes'], f"{len(meshes)} in FBX vs {blend_info['meshes']} in .blend")
        lo, hi = bounds(meshes)
        ratio = (hi.z - lo.z) / blend_info['height'] if blend_info['height'] else 0
        r.check('fbx_scale', 0.95 <= ratio <= 1.05, f'FBX/blend height ratio {ratio:.3f}')
    r.stats['fbx_bytes'] = os.path.getsize(path)


def check_preview(r, path, name):
    if not r.check(f'preview_{name}_exists', os.path.isfile(path), path):
        return
    img = bpy.data.images.load(path)
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    rgb = px.reshape(-1, 4)[:, :3]
    background = rgb[0]
    differs = np.abs(rgb - background).max(axis=1) > 0.08
    coverage = float(differs.mean())
    r.check(f'preview_{name}_size', w >= 512 and h >= 512, f'{w}x{h}')
    r.check(f'preview_{name}_visible', 0.03 <= coverage <= 0.95 and float(rgb.std()) > 0.02,
            f'model covers {coverage:.1%} of frame, std {float(rgb.std()):.3f}')
    r.stats[f'preview_{name}_coverage'] = round(coverage, 3)


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--dir', required=True)
    p.add_argument('--report', required=True)
    a = p.parse_args(sys.argv[sys.argv.index('--') + 1:])
    r = Report()
    try:
        info = check_blend(r, os.path.join(a.dir, 'Miasma.blend'))
        check_fbx(r, os.path.join(a.dir, 'Miasma.fbx'), info)
        for view in ('front', 'side', 'three_quarter'):
            check_preview(r, os.path.join(a.dir, 'previews', view + '.png'), view)
    except Exception:
        r.check('validator_exception', False, traceback.format_exc()[-400:])
    r.stats['blender'] = bpy.app.version_string
    with open(a.report, 'w') as f:
        json.dump(r.data(), f, indent=2)
    print('VALIDATION ' + ('PASSED' if r.data()['passed'] else 'FAILED'))


if __name__ == '__main__':
    main()
