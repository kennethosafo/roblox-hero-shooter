"""Bake closed poses from project-owned glove samples; preserve UVs and skin weights.
No Blender launch or runtime EditableMesh dependency. Exports one GLB per hand.
"""
import gzip, json, math, struct
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'asset-imports'
def matrix(cf):
    m=np.eye(4);m[:3,3]=cf[:3];m[:3,:3]=np.array(cf[3:]).reshape(3,3);return m
def bake(side,data):
    blob=bytearray();views=[];accessors=[]
    def array(values,dtype,kind,component,bounds=False):
        a=np.asarray(values,dtype=dtype)
        while len(blob)%4:blob.append(0)
        start=len(blob);blob.extend(a.tobytes())
        views.append({'buffer':0,'byteOffset':start,'byteLength':a.nbytes})
        acc={'bufferView':len(views)-1,'componentType':component,'count':len(a),'type':kind}
        if bounds:acc.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
        accessors.append(acc);return len(accessors)-1
    rx=np.eye(4);rx[:3,:3]=[[1,0,0],[0,0,-1],[0,1,0]]
    anatomy=matrix(data['attachment'])@rx;inv=np.linalg.inv(anatomy)
    vertices={v['id']:v for v in data['vertices']};bones={b['id']:i for i,b in enumerate(data['bones'])}
    lo=np.min([v['p'] for v in vertices.values()],axis=0);hi=np.max([v['p'] for v in vertices.values()],axis=0)
    sign=-1 if side=='Right' else 1
    def curl(p,n):
        p=(inv@[*p,1])[:3];n=anatomy[:3,:3].T@np.array(n)
        if p[1]<-.07:
            theta=min(2.5,(-.07-p[1])/.14);c,s=math.cos(theta),math.sin(theta)
            x,y,z=p;p=np.array([c*x+sign*.14*(1-c),-.07-s*(.14-sign*x),z])
            n=np.array([c*n[0]-sign*s*n[1],sign*s*n[0]+c*n[1],n[2]])
        return np.clip((anatomy@[*p,1])[:3],lo,hi),(anatomy[:3,:3]@n)
    pos=[];norm=[];uv=[];joints=[];weights=[]
    for face in data['faces']:
        for corner in face:
            v=vertices[corner['v']];p,n=curl(v['p'],corner['n']);pos.append(p);norm.append(n);uv.append(corner['uv'])
            js=[bones[b] for b in v['bones']];ws=v['weights'];joints.append((js+[0]*4)[:4]);weights.append((ws+[0]*4)[:4])
    # Roblox's glTF importer rotates raw mesh coordinates 180 degrees about Y.
    # Compensate in both geometry and bind matrices before uploading.
    basis=np.diag([-1.,1.,-1.,1.])
    pos=[(basis@[*p,1])[:3] for p in pos]
    norm=[basis[:3,:3]@n for n in norm]
    count=len(pos)
    for p in (lo,hi):pos.append((basis@[*p,1])[:3]);norm.append([0,1,0]);uv.append([0,0]);joints.append([6,0,0,0]);weights.append([1,0,0,0])
    attrs={'POSITION':array(pos,'<f4','VEC3',5126,True),'NORMAL':array(norm,'<f4','VEC3',5126),'TEXCOORD_0':array(uv,'<f4','VEC2',5126),'JOINTS_0':array(joints,'<u2','VEC4',5123),'WEIGHTS_0':array(weights,'<f4','VEC4',5126)}
    indices=array(list(range(count)),'<u4','SCALAR',5125)
    nodes=[];world={b['id']:basis@matrix(b['cf']) for b in data['bones']}
    for b in data['bones']:
        local=np.linalg.inv(world[b['parent']])@world[b['id']] if b['parent'] else world[b['id']]
        node={'name':b['name'],'matrix':local.T.flatten().tolist()}
        children=[i for i,x in enumerate(data['bones']) if x['parent']==b['id']]
        if children:node['children']=children
        nodes.append(node)
    nodes.append({'name':'Miasma'+side+'ClosedGrip','mesh':0,'skin':0})
    ibm=array([np.linalg.inv(world[b['id']]).T.flatten() for b in data['bones']],'<f4','MAT4',5126)
    doc={'asset':{'version':'2.0','generator':'Project glove grip baker'},'scene':0,'scenes':[{'nodes':[0,7]}], 'nodes':nodes,'skins':[{'joints':list(range(7)),'inverseBindMatrices':ibm,'skeleton':0}],'meshes':[{'name':'Miasma'+side+'ClosedGrip','primitives':[{'attributes':attrs,'indices':indices,'mode':4}]}],'buffers':[{'byteLength':len(blob)}],'bufferViews':views,'accessors':accessors}
    js=json.dumps(doc,separators=(',',':')).encode();js+=b' '*((-len(js))%4);blob+=b'\0'*((-len(blob))%4)
    raw=struct.pack('<III',0x46546C67,2,12+8+len(js)+8+len(blob))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(blob),b'BIN\0')+blob
    path=OUT/f'Miasma{side}ClosedGrip.glb';path.write_bytes(raw)
    return {'path':str(path),'triangles':count//3,'original_vertices':len(vertices),'exported_vertices':len(pos),'bones':len(nodes)-1,'original_mesh':data['mesh'],'bounds':[lo.tolist(),hi.tolist()],'bytes':len(raw),'preserved':['face count','UVs','bone names and hierarchy','bind matrices','vertex bone weights'],'authored':'finger curl positions and normals only'}
if __name__=='__main__':
    OUT.mkdir(exist_ok=True)
    source=json.loads(gzip.decompress((ROOT/'references/miasma-glove-source.json.gz').read_bytes()));report={s:bake(s,d) for s,d in source.items()};(ROOT/'docs/imports/glove-grip-export.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,indent=2))
