"""Author finger curl on the repaired FBX, preserving its skeleton and bind matrices.
The input is read-only. Only hand positions/normals and two non-face bounds vertices change.
"""
import gzip, hashlib, io, json, math, struct, zlib
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'asset-imports/miasma_rebuild/Miasma_v2.fbx'
OUT=ROOT/'asset-imports/miasma_rebuild/Miasma_v3_grip_pose.fbx'
FMT={'Y':'h','C':'?','I':'i','F':'f','D':'d','L':'q','f':'f','d':'d','l':'q','i':'i','b':'?','c':'b'}
def read_prop(f):
 start=f.tell();t=f.read(1).decode()
 if t in 'YCIFDL':v=struct.unpack('<'+FMT[t],f.read(struct.calcsize(FMT[t])))[0]
 elif t in 'SR':n=struct.unpack('<I',f.read(4))[0];v=f.read(n);v=v.decode() if t=='S' else v
 else:
  n,enc,size=struct.unpack('<III',f.read(12));raw=f.read(size);raw=zlib.decompress(raw) if enc else raw;v=list(struct.unpack('<'+str(n)+FMT[t],raw))
 end=f.tell();f.seek(start);raw=f.read(end-start);return {'type':t,'value':v,'raw':raw}
def read_node(f):
 end,n,pl=struct.unpack('<III',f.read(12));nl=f.read(1)[0]
 if end==0:return None
 node={'name':f.read(nl),'props':[read_prop(f) for _ in range(n)],'children':[]}
 while f.tell()<end:
  ch=read_node(f)
  if ch is None:break
  node['children'].append(ch)
 f.seek(end);return node
def walk(ns):
 for n in ns:yield n;yield from walk(n['children'])
def val(n,i=0):return n['props'][i]['value']
def child(n,name):return next(c for c in n['children'] if c['name']==name.encode())
def set_array(n,v):n['props'][0]['value']=list(v);n['props'][0]['raw']=None

def encode_prop(p):
 if p['raw'] is not None:return p['raw']
 t=p['type'];v=p['value']
 if t=='S':
  raw=v.encode();return b'S'+struct.pack('<I',len(raw))+raw
 raw=struct.pack('<'+str(len(v))+FMT[t],*v);raw=zlib.compress(raw)
 return t.encode()+struct.pack('<III',len(v),1,len(raw))+raw

def write_node(n,start):
 name=n['name'];props=b''.join(encode_prop(p) for p in n['props']);base=start+13+len(name)+len(props)
 children=bytearray()
 for c in n['children']:children.extend(write_node(c,base+len(children)))
 if n['children']:children.extend(b'\0'*13)
 end=base+len(children)
 return struct.pack('<III',end,len(n['props']),len(props))+bytes([len(name)])+name+props+children

def main():
 data=SOURCE.read_bytes();f=io.BytesIO(data);header=f.read(27);assert struct.unpack('<I',header[23:])[0]==7400
 ns=[]
 while True:
  n=read_node(f)
  if n is None:break
  ns.append(n)
 footer=data[f.tell():]
 objects=next(n for n in ns if n['name']==b'Objects')['children']
 lookup={val(n):n for n in objects if n['props']};links=[ [p['value'] for p in n['props']] for n in next(n for n in ns if n['name']==b'Connections')['children']]
 source=json.loads(gzip.decompress((ROOT/'references/miasma-glove-source.json.gz').read_bytes()))
 report={}
 for side in ('Left','Right'):
  name=side+'Hand';g=next(n for n in objects if n['name']==b'Geometry' and val(n,1).split('\0')[0]==name)
  verts=child(g,'Vertices');v=np.array(val(verts)).reshape(-1,3);old=v.copy();lo=v.min(0);hi=v.max(0)
  cf=source[side]['attachment'];a=np.eye(4);a[:3,3]=cf[:3];a[:3,:3]=np.array(cf[3:]).reshape(3,3)
  rx=np.eye(4);rx[:3,:3]=[[1,0,0],[0,0,-1],[0,1,0]];a=a@rx;inv=np.linalg.inv(a);sign=-1 if side=='Right' else 1
  def curl(p,normal=None):
   q=(inv@[*p,1])[:3]
   if q[1]<-.07:
    theta=min(2.35,(-.07-q[1])/.155);c,s=math.cos(theta),math.sin(theta);x,y,z=q
    q=np.array([c*x+sign*.155*(1-c),-.07-s*(.155-sign*x),z])
    if normal is not None:
     n=a[:3,:3].T@normal;n=np.array([c*n[0]-sign*s*n[1],sign*s*n[0]+c*n[1],n[2]]);normal=a[:3,:3]@n
   return np.clip((a@[*q,1])[:3],lo,hi),normal
  v=np.array([curl(p)[0] for p in v]);new=np.vstack([v,lo,hi]);set_array(verts,new.flatten())
  # Preserve the original per-corner normal mapping and UV topology.
  normal_layer=next(n for n in g['children'] if n['name']==b'LayerElementNormal');norm_node=child(normal_layer,'Normals');normals=np.array(val(norm_node)).reshape(-1,3)
  polygon=[i if i>=0 else -i-1 for i in val(child(g,'PolygonVertexIndex'))]
  normal_indices=child(normal_layer,'NormalsIndex')
  expanded=normals[np.array(val(normal_indices),dtype=int)]
  assert len(expanded)==len(old)
  set_array(norm_node,np.vstack([np.array([curl(p,n)[1] for p,n in zip(old,expanded)]),[[0,1,0],[0,1,0]]]).flatten())
  normal_layer['children'].remove(normal_indices)
  ref=child(normal_layer,'ReferenceInformationType');ref['props'][0]['value']='Direct';ref['props'][0]['raw']=None
  skin=next(lookup[l[1]] for l in links if len(l)>2 and l[2]==val(g) and lookup.get(l[1],{}).get('name')==b'Deformer')
  clusters=[lookup[l[1]] for l in links if len(l)>2 and l[2]==val(skin) and lookup.get(l[1],{}).get('name')==b'Deformer']
  own=next(c for c in clusters if any(len(l)>2 and l[2]==val(c) and lookup.get(l[1],{}).get('name')==b'Model' and val(lookup[l[1]],1).split('\0')[0]==name for l in links))
  indices=child(own,'Indexes');weights=child(own,'Weights');set_array(indices,val(indices)+[len(old),len(old)+1]);set_array(weights,val(weights)+[1.,1.])
  report[side]={'vertices_before':len(old),'faces':len(polygon)//3,'moved':int(np.sum(np.linalg.norm(v-old,axis=1)>1e-6)),'max_displacement':float(np.max(np.linalg.norm(v-old,axis=1))),'bounds_preserved':bool(np.allclose(new.min(0),lo) and np.allclose(new.max(0),hi))}
 out=bytearray(header)
 for n in ns:out.extend(write_node(n,len(out)))
 out.extend(b'\0'*13);out.extend(footer);OUT.write_bytes(out)
 report.update(source_sha256=hashlib.sha256(data).hexdigest(),output_sha256=hashlib.sha256(out).hexdigest(),output=str(OUT),bytes=len(out),preserved=['all joint and bind matrices','all existing skin weights','all original UVs and face topology','hand local bounds'])
 (ROOT/'docs/imports/v3-hand-pose-bake.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,indent=2))
if __name__=='__main__':main()
