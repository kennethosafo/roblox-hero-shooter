"""Test fixture: minimal chunky character satisfying the coordinator's build contract."""
import bpy

col = bpy.data.collections.new('Miasma')
bpy.context.scene.collection.children.link(col)


def material(name, rgba):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.diffuse_color = rgba
    return m


SUIT, DARK, GLOW = material('Suit', (0.85, 0.65, 0.1, 1)), material('Dark', (0.08, 0.08, 0.09, 1)), material('Glow', (0.5, 1.0, 0.2, 1))


def part(name, kind, loc, dims, mat):
    if kind == 'cyl':
        bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=0.5, depth=1, location=loc)
    else:
        bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.dimensions = dims
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    for c in o.users_collection:
        c.objects.unlink(o)
    col.objects.link(o)
    o.data.materials.append(mat)


part('Miasma_Torso', 'cube', (0, 0, 1.15), (0.7, 0.42, 0.6), SUIT)
part('Miasma_Head', 'cube', (0, 0, 1.68), (0.48, 0.44, 0.44), DARK)
part('Miasma_Mask', 'cube', (0, -0.24, 1.62), (0.4, 0.12, 0.3), DARK)
for side, x in (('L', 1), ('R', -1)):
    part(f'Miasma_Arm_Upper_{side}', 'cube', (x * 0.5, 0, 1.22), (0.22, 0.24, 0.4), SUIT)
    part(f'Miasma_Arm_Lower_{side}', 'cube', (x * 0.52, 0, 0.88), (0.22, 0.24, 0.32), SUIT)
    part(f'Miasma_Hand_{side}', 'cube', (x * 0.54, 0, 0.66), (0.26, 0.26, 0.18), DARK)
    part(f'Miasma_Leg_{side}', 'cube', (x * 0.18, 0, 0.5), (0.26, 0.3, 0.6), SUIT)
    part(f'Miasma_Boot_{side}', 'cube', (x * 0.18, -0.04, 0.1), (0.3, 0.42, 0.2), DARK)
    part(f'Miasma_Tank_{side}', 'cyl', (x * 0.17, 0.3, 1.2), (0.22, 0.22, 0.55), GLOW)
part('Miasma_Canister_Chest', 'cyl', (0, -0.25, 1.2), (0.12, 0.12, 0.2), GLOW)
