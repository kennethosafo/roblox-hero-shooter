"""Miasma reference-driven static modeling pass. Run in a fresh Blender scene.
Local procedural geometry only; no paid services, rig or game-ready claims.
The coordinator's original model is preserved. Outputs stay in overnight-output.
"""
import bpy, math, json
from pathlib import Path
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'overnight-output'/'miasma-refined-v1'
OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
col=bpy.data.collections.new('Miasma'); bpy.context.scene.collection.children.link(col)

def mat(name,c,metal=.0,rough=.4,glow=0):
 m=bpy.data.materials.new(name);m.diffuse_color=(*c,1);m.use_nodes=True
 b=m.node_tree.nodes.get('Principled BSDF');b.inputs['Base Color'].default_value=(*c,1);b.inputs['Metallic'].default_value=metal;b.inputs['Roughness'].default_value=rough
 if glow:b.inputs['Emission Color'].default_value=(*c,1);b.inputs['Emission Strength'].default_value=glow
 return m
Y=mat('Hazard yellow',(.92,.49,.012),.28); D=mat('Graphite rubber',(.025,.032,.04),.12,.48); S=mat('Steel trim',(.22,.26,.3),.75,.28)
K=mat('Fabric black',(.045,.047,.05),0,.8); G=mat('Lime chemical',(.39,.95,.006),.15,.22,1.4); H=mat('Hair charcoal',(.028,.018,.014),.05,.38); SK=mat('Skin',(.62,.32,.13),0,.55)

def finish(o,name,material,bevel=0):
 o.name=name
 for c in list(o.users_collection):c.objects.unlink(o)
 col.objects.link(o);o.data.materials.append(material)
 if bevel:
  m=o.modifiers.new('Rounded armor edges','BEVEL');m.width=bevel;m.segments=3
  n=o.modifiers.new('Weighted highlights','WEIGHTED_NORMAL')
 return o

def box(name,p,size,material,bevel=.025,rot=None):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p);o=bpy.context.object;o.scale=size
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if rot:o.rotation_euler=rot
 return finish(o,name,material,bevel)

def sphere(name,p,size,material):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,location=p);o=bpy.context.object;o.scale=size
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 for f in o.data.polygons:f.use_smooth=True
 return finish(o,name,material)

def cyl(name,a,b,r,material,verts=20):
 v=Vector(b)-Vector(a);p=(Vector(a)+Vector(b))/2
 bpy.ops.mesh.primitive_cylinder_add(vertices=verts,radius=r,depth=v.length,location=p)
 o=bpy.context.object;o.rotation_euler=v.to_track_quat('Z','Y').to_euler()
 return finish(o,name,material,.008)

def tube(name,points,r,material):
 curve=bpy.data.curves.new(name,'CURVE');curve.dimensions='3D';curve.bevel_depth=r;curve.bevel_resolution=3
 sp=curve.splines.new('BEZIER');sp.bezier_points.add(len(points)-1)
 for b,p in zip(sp.bezier_points,points):b.co=p;b.handle_left_type='AUTO';b.handle_right_type='AUTO'
 o=bpy.data.objects.new(name,curve);col.objects.link(o);o.data.materials.append(material);return o

# Compact oversized armor; separate pieces for a later deformation/rig review.
box('Torso fabric',(0,0,1.55),(.76,.43,.63),K,.09)
box('Chest shell',(0,-.035,1.68),(.8,.46,.43),Y,.075)
box('Hip undersuit',(0,0,1.02),(.66,.4,.3),K,.06)
box('Waist belt',(0,-.005,1.15),(.82,.47,.115),D,.02)
box('Belt buckle',(0,-.26,1.15),(.14,.055,.09),S,.012)
# Split coat panels, apron and exposed flexible joints.
box('Front apron',(0,-.275,1.025),(.49,.085,.4),Y,.035)
for side in (-1,1):
 tag='L' if side<0 else 'R'
 box('Coat skirt '+tag,(side*.34,.015,.99),(.18,.47,.47),Y,.028,rot=(0,side*-.12,0))
 box('Thigh '+tag,(side*.215,0,.74),(.31,.34,.4),K,.07)
 box('Thigh strap '+tag,(side*.215,-.005,.79),(.33,.365,.075),Y,.012)
 box('Knee guard '+tag,(side*.22,-.2,.55),(.29,.1,.21),D,.038)
 box('Shin '+tag,(side*.22,.015,.36),(.29,.31,.34),K,.045)
 box('Shin yellow cuff '+tag,(side*.22,-.015,.4),(.34,.35,.095),Y,.018)
 box('Boot '+tag,(side*.23,-.075,.15),(.38,.59,.25),D,.065)
 box('Toe cap '+tag,(side*.23,-.27,.17),(.36,.21,.17),S,.04)
 box('Boot sole '+tag,(side*.23,-.08,.045),(.4,.61,.085),D,.02)
 for dx in (-.12,0,.12):box('Sole tread '+tag,(side*.23+dx,-.39,.045),(.032,.025,.06),S,.004)
 # The shoulders taper into elbows rather than one long cylinder.
 sphere('Shoulder joint '+tag,(side*.48,0,1.79),(.2,.22,.23),K)
 box('Shoulder armor '+tag,(side*.53,-.012,1.8),(.35,.47,.32),Y,.05,rot=(0,side*-.26,0))
 box('Shoulder edge '+tag,(side*.54,-.01,1.66),(.37,.48,.055),D,.015,rot=(0,side*-.26,0))
 cyl('Upper arm '+tag,(side*.57,0,1.63),(side*.66,-.015,1.4),.135,Y)
 sphere('Elbow '+tag,(side*.67,-.015,1.38),(.13,.15,.13),K)
 box('Forearm cuff '+tag,(side*.71,-.015,1.24),(.31,.36,.31),D,.035,rot=(0,side*.13,0))
 box('Forearm plate '+tag,(side*.72,-.205,1.24),(.26,.06,.25),S,.02,rot=(0,side*.13,0))
 box('Glove palm '+tag,(side*.74,-.01,1.015),(.25,.26,.21),D,.045)
 for j in range(3):box('Finger '+tag,(side*.74+(j-1)*.067,-.155,.99),(.058,.12,.12),K,.02)
 sphere('Thumb '+tag,(side*.62,-.1,1.035),(.06,.095,.085),D)
 for z in (1.16,1.32):sphere('Cuff bolt '+tag,(side*.79,-.245,z),(.015,.01,.015),S)
 # Back pressure tanks, bracket and caps.
 cyl('Tank '+tag,(side*.19,.33,1.32),(side*.19,.33,1.88),.13,G)
 for z in (1.33,1.87):cyl('Tank steel collar '+tag,(side*.19,.33,z-.045),(side*.19,.33,z+.045),.145,S)
 for z in (1.45,1.77):box('Tank brace '+tag,(side*.19,.465,z),(.27,.045,.055),D,.008)
 box('Back pouch '+tag,(side*.28,.305,1.12),(.24,.16,.19),D,.02)
 # Hoses over shoulders and toward apron.
 tube('Shoulder hose '+tag,[(side*.17,.31,1.95),(side*.38,.12,2.0),(side*.4,-.23,1.89),(side*.32,-.36,1.77)],.043,D)
 tube('Lower hose '+tag,[(side*.29,-.31,1.45),(side*.4,-.31,1.35),(side*.36,-.32,1.17)],.032,D)
# Four vertical vials across a distinct chest rack.
box('Chest canister rack',(0,-.31,1.58),(.67,.095,.32),D,.02)
for i in range(4):
 x=(i-1.5)*.157
 cyl('Vial '+str(i),(x,-.399,1.45),(x,-.399,1.7),.057,G)
 for z in (1.45,1.7):cyl('Vial cap '+str(i),(x,-.399,z-.035),(x,-.399,z+.035),.069,S)
 cyl('Vial black strap '+str(i),(x,-.399,1.51),(x,-.399,1.55),.062,D)
# Head, neck and respirator assembly.
cyl('Neck',(0,0,1.98),(0,0,2.1),.135,SK)
cyl('Collar',(0,0,1.94),(0,0,2.025),.22,D)
box('Head',(0,-.015,2.24),(.43,.35,.43),SK,.09)
box('Goggle surround',(0,-.202,2.3),(.46,.085,.2),D,.045)
for side in (-1,1):
 x=side*.116
 cyl('Goggle steel rim',(x,-.225,2.3),(x,-.271,2.3),.103,S)
 cyl('Goggle lime lens',(x,-.273,2.3),(x,-.28,2.3),.082,G)
 cyl('Ear cup',(side*.217,0,2.3),(side*.275,0,2.3),.105,D)
 cyl('Ear cup trim',(side*.274,0,2.3),(side*.285,0,2.3),.08,S)
 sphere('Respirator cheek',(side*.105,-.23,2.13),(.115,.095,.12),D)
 cyl('Side filter',(side*.12,-.305,2.105),(side*.225,-.305,2.105),.075,D)
 cyl('Side filter silver',(side*.17,-.305,2.105),(side*.19,-.305,2.105),.08,S)
box('Mask nose bridge',(0,-.26,2.18),(.135,.12,.18),S,.04)
cyl('Center respirator',(0,-.27,2.105),(0,-.405,2.105),.116,S)
cyl('Center filter face',(0,-.406,2.105),(0,-.425,2.105),.096,D)
for a in range(8):
 ang=a*math.tau/8
 box('Respirator vent',(math.sin(ang)*.062,-.439,2.105+math.cos(ang)*.062),(.027,.012,.018),K,.003,rot=(0,ang,0))
# Swept sculptural hair locks: elongated tapered meshes, overlapping crown.
sphere('Hair base',(0,.018,2.415),(.225,.18,.135),H)
for i in range(9):
 x=(i-4)*.047
 tube('Swept hair ridge '+str(i),[(x,-.15,2.425),(x-.02,-.04,2.55),(x+.025,.12,2.52),(x+.05,.18,2.41)],.036,H)
for side in (-1,1):
 for j in range(3):tube('Side swept hair',[(side*.2,-.09,2.38+j*.025),(side*.235,.025,2.41+j*.02),(side*.18,.17,2.37+j*.02)],.026,H)
# Fasteners and panel seams add readable mechanical scale.
for x in (-.19,.19):
 for z in (.89,1.16):sphere('Apron bolt',(x,-.323,z),(.018,.012,.018),S)
box('Apron badge backing',(0,-.324,1.025),(.15,.018,.15),D,.01,rot=(0,math.pi/4,0))
box('Apron badge inset',(0,-.337,1.025),(.095,.012,.095),Y,.006,rot=(0,math.pi/4,0))
# Apply curve geometry for an editable portable static asset.
for o in list(col.objects):
 if o.type=='CURVE':
  bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.convert(target='MESH');o.select_set(False)
# Modeling viewport is ready without requiring the render engine.
for a in bpy.context.screen.areas:
 if a.type=='VIEW_3D':
  a.spaces.active.shading.color_type='MATERIAL';a.spaces.active.region_3d.view_distance=4.5
  a.spaces.active.region_3d.view_location=(0,0,1.3)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
scene.world.color=(.12,.12,.12)
scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=24
scene.render.resolution_x=768;scene.render.resolution_y=900;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
# Ground in a separate studio collection, excluded from asset mesh counts.
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.006));ground=bpy.context.object;ground.name='Studio ground';ground.data.materials.append(mat('Studio slate',(.025,.03,.04),0,.65))
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
for p,power,size in [((2,-4,5),600,4),((-3,-1,3),450,3),((1,3,4),800,3)]:
 bpy.ops.object.light_add(type='AREA',location=p);o=bpy.context.object;o.data.energy=power;o.data.shape='DISK';o.data.size=size;aim(o,(0,0,1.3))
bpy.ops.object.camera_add(location=(3.2,-6,3.1));camera=bpy.context.object;camera.name='Studio camera';camera.data.type='ORTHO';camera.data.ortho_scale=3.05;aim(camera,(0,0,1.28));scene.camera=camera
# Select the character only for immediate inspection.
bpy.ops.object.select_all(action='DESELECT')
for o in col.objects:o.select_set(True)
bpy.context.view_layer.objects.active=next(iter(col.objects))
scene['milestone']='Miasma static visual refinement v1 — no rig or Roblox import validated'
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Miasma-refined-v1.blend'))
scene.render.filepath=str(OUT/'three-quarter.png');bpy.ops.render.render(write_still=True)
camera.location=(0,-6,2.6);aim(camera,(0,0,1.28));scene.render.filepath=str(OUT/'front.png');bpy.ops.render.render(write_still=True)
report={'stage':'static visual refinement','mesh_parts':sum(o.type=='MESH' for o in col.objects),'rigged':False,'roblox_import_tested':False,'paid_services_used':False}
(OUT/'report.json').write_text(json.dumps(report,indent=2))
print('MIASMA_REFINEMENT_COMPLETE',OUT)
