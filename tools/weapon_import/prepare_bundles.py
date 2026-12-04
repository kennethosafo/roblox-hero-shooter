"""Build static FBX import bundles from approved source packs without editing originals."""
import copy, hashlib, json, tarfile
from pathlib import Path
import numpy as np
from fbx_binary import Document, Node, Property
from split_smg import partition
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'asset-imports'
INVENTORY=json.loads((ROOT/'docs/imports/unity-weapon-inventory.json').read_text())
PACKS={'Low Poly AR Weapon Pack 3':'AR3','Low Poly Guns':'Guns','Low Poly Pistol Weapon Pack 2':'Pistol2','Low Poly Pistol Weapon Pack 3':'Pistol3','Low Poly SMG Weapon Pack 2':'SMG2'}
def props(n):return {c.properties[0].value:[p.value for p in c.properties[4:]] for c in n.child('Properties70').children} if n.child('Properties70') else {}
def targets(doc):
    objects=doc.child('Objects').children;byid={n.properties[0].value:n for n in objects}
    connections=[c for c in doc.child('Connections').children if c.name=='C']
    parents={c.properties[1].value:c.properties[2].value for c in connections if c.properties[0].value==b'OO' and c.properties[1].value in byid and byid[c.properties[1].value].name=='Model'}
    def local(n):
        p=props(n)
        for key in (b'PreRotation',b'PostRotation',b'GeometricTranslation',b'GeometricRotation'):
            if any(abs(x)>1e-7 for x in p.get(key,[0,0,0])):raise ValueError('Unsupported transform '+str(key))
        x,y,z=np.deg2rad(p.get(b'Lcl Rotation',[0,0,0]));cx,sx=np.cos(x),np.sin(x);cy,sy=np.cos(y),np.sin(y);cz,sz=np.cos(z),np.sin(z)
        rx=np.array([[1,0,0],[0,cx,-sx],[0,sx,cx]]);ry=np.array([[cy,0,sy],[0,1,0],[-sy,0,cy]]);rz=np.array([[cz,-sz,0],[sz,cz,0],[0,0,1]])
        m=np.eye(4);m[:3,:3]=rz@ry@rx@np.diag(p.get(b'Lcl Scaling',[1,1,1]));m[:3,3]=p.get(b'Lcl Translation',[0,0,0]);return m
    def world(i):return (world(parents[i]) if parents.get(i) in byid else np.eye(4))@local(byid[i])
    meshes=[];lo=np.full(3,np.inf);hi=-lo
    for geo in objects:
        if geo.name!='Geometry':continue
        gid=geo.properties[0].value
        model=next(c.properties[2].value for c in connections if c.properties[0].value==b'OO' and c.properties[1].value==gid)
        v=np.array(geo.child('Vertices').properties[0].value).reshape(-1,3);v=np.c_[v,np.ones(len(v))]@world(model).T;lo=np.minimum(lo,v[:,:3].min(axis=0));hi=np.maximum(hi,v[:,:3].max(axis=0))
        tri=0;count=0
        for index in geo.child('PolygonVertexIndex').properties[0].value:
            count+=1
            if index<0:tri+=count-2;count=0
        if tri>20000:raise ValueError('Mesh over triangle limit')
        meshes.append({'name':byid[model].properties[1].value.split(b'\0')[0].decode(),'triangles':tri,'vertices':len(v)})
    return {'meshes':meshes,'bounds_source_units':[lo.tolist(),hi.tolist()],'dimensions_authored_metres':(hi-lo).tolist(),'scale_note':'Unity useFileScale=0; authored numeric units treated as metres, not misleading FBX centimetre metadata; final size checked visually.','orientation':'Y up; muzzle along +Z; SMG_F charging bolt on +X'}

def main():
    OUT.mkdir(exist_ok=True);manifest={'packs':{},'textures':{},'status':'prepared; pilot previously uploaded'}
    for pack,short in PACKS.items():
        records=[r for r in INVENTORY['meshes'] if pack in r['main_for'] or any('/'+pack+'/' in a['path'] for a in r.get('archive_sources',[]))]
        base=Document(Path(records[0]['sources'][0]).read_bytes());base.child('Objects').children=[];base.child('Connections').children=[]
        # No animation stacks are imported. Static source geometry and model/material hierarchy retained.
        base.nodes=[n for n in base.nodes if n.name not in ('Takes',)]
        nextid=1000000;items=[]
        for record in records:
            source=Path(record['sources'][0]);stem=source.stem
            if short=='SMG2' and stem=='SMG_F':continue # reuse approved pilot, do not duplicate upload
            raw=source.read_bytes();chunks=[(raw,'')]
            if record.get('fbx',{}).get('over_20000'):
                chunks=[(data,'_Part'+str(i+1)) for i,(data,_) in enumerate(partition(raw))]
            for raw,suffix in chunks:
                name=stem+suffix;doc=Document(raw)
                if any(n.name=='Deformer' for n in doc.child('Objects').children):raise ValueError('Unexpected skin')
                verification=targets(doc)
                nodes=[n for n in doc.child('Objects').children if n.name in ('Geometry','Model','Material')]
                ids={n.properties[0].value:nextid+i for i,n in enumerate(nodes)};nextid+=len(nodes)
                groupid=nextid;nextid+=1
                group=Node('Model',[Property('L',groupid),Property('S',(name+'\0\1Model').encode()),Property('S',b'Null')],[Node('Version',[Property('I',232)],[])])
                base.child('Objects').children.append(group)
                base.child('Connections').children.append(Node('C',[Property('S',b'OO'),Property('L',groupid),Property('L',0)],[]))
                for n in nodes:
                    n.properties[0].value=ids[n.properties[0].value]
                    oldname=n.properties[1].value.split(b'\0')[0].decode()
                    n.properties[1].value=(name+'__'+oldname+'\0\1'+n.name).encode()
                    base.child('Objects').children.append(n)
                for c in doc.child('Connections').children:
                    if c.name!='C':continue
                    a,b=c.properties[1].value,c.properties[2].value
                    if a in ids and (b in ids or b==0):
                        c.properties[1].value=ids[a];c.properties[2].value=ids[b] if b in ids else groupid;base.child('Connections').children.append(c)
                items.append({'name':name,'source':str(source),'source_sha256':record['sha256'],'main':pack in record['main_for'],'verification':verification})
        # Regenerate Definitions counts while retaining original property templates where available.
        counts={}
        for n in base.child('Objects').children:counts[n.name]=counts.get(n.name,0)+1
        defs=base.child('Definitions');templates={n.properties[0].value.decode():n for n in defs.children if n.name=='ObjectType'}
        defs.children=[Node('Version',[Property('I',100)],[]),Node('Count',[Property('I',sum(counts.values()))],[])]
        for kind,count in counts.items():
            n=copy.deepcopy(templates.get(kind,Node('ObjectType',[Property('S',kind.encode())],[])))
            c=n.child('Count')
            if c:c.properties[0].value=count
            else:n.children.insert(0,Node('Count',[Property('I',count)],[]))
            defs.children.append(n)
        payload=base.dumps();check=Document(payload);assert len(check.child('Objects').children)==len(base.child('Objects').children); assert len(payload)<20000000
        for before,after in zip(base.child('Objects').children,check.child('Objects').children):
            # Writer adds the FBX-required terminator to newly created container nodes.
            before.terminated=after.terminated
            assert before==after, before.name
        dest=OUT/(short+'-bundle.fbx');dest.write_bytes(payload)
        manifest['packs'][short]={'pack':pack,'path':str(dest),'sha256':hashlib.sha256(payload).hexdigest(),'mesh_count':sum(len(i['verification']['meshes']) for i in items),'items':items,'bytes':len(payload)}
        print(short,len(items),'items',manifest['packs'][short]['mesh_count'],'meshes',len(payload),'bytes')
        if short!='Guns':
            directory=Path(INVENTORY['source_root'])/pack;pkg=next(p for p in directory.glob('*.unitypackage') if 'URP' in p.name)
            with tarfile.open(pkg) as archive:
                for member in archive.getmembers():
                    if member.name.endswith('/pathname'):
                        path=archive.extractfile(member).read().decode()
                        if path.lower().endswith('.png'):
                            data=archive.extractfile(member.name.rsplit('/',1)[0]+'/asset').read();dest=OUT/(short+'-palette.png');dest.write_bytes(data)
                            manifest['textures'][short]={'path':str(dest),'sha256':hashlib.sha256(data).hexdigest()}
        else:
            for r in records:
                source=Path(r['sources'][0])
                for maptype in ('diffuse','normal'):
                    f=source.parent/(source.stem+'_'+maptype+'.png')
                    manifest['textures']['Guns_'+source.stem+'_'+maptype]={'path':str(f),'sha256':hashlib.sha256(f.read_bytes()).hexdigest()}
    (ROOT/'docs/imports/prepared-weapon-bundles.json').write_text(json.dumps(manifest,indent=2)+'\n')
if __name__=='__main__':main()
