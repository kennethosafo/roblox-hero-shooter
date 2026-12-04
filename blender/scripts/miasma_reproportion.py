"""Re-proportion the imported Studio Miasma without changing its look.

Blender -b Miasma_studio_source.blend --python miasma_reproportion.py -- --out Miasma_v2.blend \
    [--upper 1.3] [--lower 1.35] [--mask-back 0.10] [--report report.json]

1. Removes stray loose fragments (tiny islands far from each part's main body)
   that inflated Roblox part sizes (UpperTorso read 3.67 studs wide).
2. Lengthens each arm segment by stretching only its middle band, so the
   shoulder pad, elbow, cuff and glove shapes keep their authored form; all
   child parts and rig attachments move with the new joint positions.
3. Caps open boundary loops (Roblox requires watertight limbs).
4. Seats the head gear (goggles/respirator) closer to the face.
Proportion values are proposals for user review, not approved art direction.
"""
import argparse
import json
import sys

import bmesh
import bpy
from mathutils import Vector

ARM_CHAIN = {'Upper': ('{s}UpperArm', '{s}ShoulderRigAttachment', '{s}ElbowRigAttachment'),
             'Lower': ('{s}LowerArm', '{s}ElbowRigAttachment', '{s}WristRigAttachment')}
BAND = (0.2, 0.8)  # stretch only this fraction of the segment's length


def scene_objects():
    return bpy.context.scene.objects


def att(part, name):
    return scene_objects()[f'{part}.{name}']


def clean_islands(ob, min_share=0.01, max_gap=1.0):
    """Delete loose islands that are small and detached from the part's main mass."""
    bm = bmesh.new(); bm.from_mesh(ob.data); bm.verts.ensure_lookup_table()
    seen, islands = set(), []
    for v in bm.verts:
        if v.index in seen:
            continue
        stack, island = [v], []
        seen.add(v.index)
        while stack:
            cur = stack.pop(); island.append(cur)
            for e in cur.link_edges:
                o = e.other_vert(cur)
                if o.index not in seen:
                    seen.add(o.index); stack.append(o)
        islands.append(island)
    main = max(islands, key=len)
    lo = Vector([min(v.co[i] for v in main) for i in range(3)])
    hi = Vector([max(v.co[i] for v in main) for i in range(3)])
    removed = 0
    for island in islands:
        if island is main or len(island) > len(bm.verts) * min_share:
            continue
        c = sum((v.co for v in island), Vector()) / len(island)
        gap = max(max(lo[i] - c[i], c[i] - hi[i], 0) for i in range(3))
        if gap > max_gap:
            bmesh.ops.delete(bm, geom=island, context='VERTS'); removed += len(island)
    bm.to_mesh(ob.data); bm.free(); ob.data.update()
    return removed


def cap_open_ends(ob, max_sides=400):
    """Seal open boundary loops (arm sockets, neck, waist) so posing never exposes a hole.

    Roblox's character spec requires watertight, capped limbs. Each cap takes the
    average UV of its rim, so it reads as a continuation of the surrounding suit.
    """
    bm = bmesh.new(); bm.from_mesh(ob.data)
    # Roblox meshes split vertices along every UV seam; weld them (UVs live on loops,
    # so seams survive) so only genuine openings count as boundaries.
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    uv = bm.loops.layers.uv.active
    before = set(bm.faces)
    boundary = [e for e in bm.edges if e.is_boundary]
    if not boundary:
        bm.free(); return 0
    bmesh.ops.holes_fill(bm, edges=boundary, sides=max_sides)
    new = [f for f in bm.faces if f not in before]
    for f in new:
        rim = [l2[uv].uv for v in f.verts for l2 in v.link_loops if l2.face in before]
        if uv and rim:
            avg = sum((Vector((u.x, u.y)) for u in rim), Vector((0, 0))) / len(rim)
            for loop in f.loops:
                loop[uv].uv = avg
        f.smooth = True
    bmesh.ops.triangulate(bm, faces=new)
    bm.to_mesh(ob.data); bm.free(); ob.data.update()
    return len(new)


def descendants_of(part_names):
    """Objects to translate when a joint moves: listed parts, their attachments and welded gear."""
    names = set(part_names)
    return [o for o in scene_objects() if o.parent is None and o.name in names]


def stretch_segment(side, seg, factor, report):
    part, a_start, a_end = (x.format(s=side) for x in ARM_CHAIN[seg])
    ob = scene_objects()[part]
    start = att(part, a_start).matrix_world.translation.copy()
    end = att(part, a_end).matrix_world.translation.copy()
    axis = end - start
    length = axis.length; axis.normalize()
    lo_t, hi_t = BAND[0] * length, BAND[1] * length
    k = 1 + length * (factor - 1) / (hi_t - lo_t)
    delta = axis * length * (factor - 1)
    mw, inv = ob.matrix_world, ob.matrix_world.inverted()
    for v in ob.data.vertices:
        w = mw @ v.co
        t = (w - start).dot(axis)
        if t <= lo_t:
            continue
        shift = (min(t, hi_t) - lo_t) * (k - 1)
        v.co = inv @ (w + axis * shift)
    ob.data.update()
    # Move the end attachment (child gear/empties keep their local frames).
    end_empty = att(part, a_end)
    end_empty.matrix_world.translation = end_empty.matrix_world.translation + delta
    # Everything further down the chain moves rigidly by delta.
    downstream = {'Upper': [f'{side}LowerArm', f'{side}Hand'], 'Lower': [f'{side}Hand']}[seg]
    for name in downstream:
        o = scene_objects()[name]
        o.matrix_world.translation = o.matrix_world.translation + delta
    report[f'{side}{seg}Arm'] = {'before': round(length, 3), 'after': round(length * factor, 3)}


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--out', required=True)
    p.add_argument('--upper', type=float, default=1.3)
    p.add_argument('--lower', type=float, default=1.35)
    p.add_argument('--mask-back', type=float, default=0.10)
    p.add_argument('--report', default='')
    a = p.parse_args(sys.argv[sys.argv.index('--') + 1:])
    report = {'params': vars(a).copy(), 'stray_vertices_removed': {}}
    for ob in [o for o in scene_objects() if o.type == 'MESH' and not o.name.startswith('Gear_')]:
        n = clean_islands(ob)
        if n:
            report['stray_vertices_removed'][ob.name] = n
    report['caps_added'] = {}
    for ob in [o for o in scene_objects() if o.type == 'MESH' and not o.name.startswith('Gear_')]:
        n = cap_open_ends(ob)
        if n:
            report['caps_added'][ob.name] = n
    # The empties/gear are parented to their parts, so moving a part moves them too.
    for side in ('Left', 'Right'):
        stretch_segment(side, 'Upper', a.upper, report)
        bpy.context.view_layer.update()
        stretch_segment(side, 'Lower', a.lower, report)
        bpy.context.view_layer.update()
    for o in scene_objects():
        if o.name.startswith('Gear_') and o.get('weld_to') == 'Head' and 'strap' not in o.name.lower():
            o.matrix_world.translation = o.matrix_world.translation + Vector((0, a.mask_back, 0))
    bpy.context.view_layer.update()
    for side in ('Left', 'Right'):
        sh = att('UpperTorso', f'{side}ShoulderRigAttachment').matrix_world.translation
        wr = att(f'{side}LowerArm', f'{side}WristRigAttachment').matrix_world.translation
        el = att(f'{side}UpperArm', f'{side}ElbowRigAttachment').matrix_world.translation
        report[f'{side}_reach_shoulder_to_wrist'] = round((el - sh).length + (wr - el).length, 3)
    sizes = {}
    for o in scene_objects():
        if o.type == 'MESH' and not o.name.startswith('Gear_'):
            d = o.dimensions
            sizes[o.name] = [round(d.x, 2), round(d.z, 2), round(d.y, 2)]  # Roblox X, Y(up), Z
    report['part_sizes_studs_xyz'] = sizes
    bpy.ops.wm.save_as_mainfile(filepath=a.out, check_existing=False, compress=True)
    if a.report:
        with open(a.report, 'w') as f:
            json.dump(report, f, indent=1)
    print('REPROPORTION_OK', json.dumps({k: v for k, v in report.items() if k != 'part_sizes_studs_xyz'}))


if __name__ == '__main__':
    main()
