"""Validate a lossless static SMG split in memory without exporting asset files."""
import argparse
import copy
import hashlib
import json
from pathlib import Path
from fbx_binary import Document

SOURCE = Path('/Users/osafokenneth/Desktop/unity/OpenW/Assets/Low Poly Guns/Models/Guns/smg1/smg1.fbx')

def partition(data, limit=18000):
    document = Document(data)
    objects = document.child('Objects')
    if any(n.name == 'Deformer' for n in objects.children):
        raise ValueError('Skinned FBX requires a different export workflow')
    geometries = [n for n in objects.children if n.name == 'Geometry']
    if len(geometries) != 1:
        raise ValueError('Expected one static mesh')
    geometry = geometries[0]
    vertices = geometry.child('Vertices').properties[0].value
    indices = geometry.child('PolygonVertexIndex').properties[0].value
    faces=[]; start=0
    for i, index in enumerate(indices):
        if index < 0:
            faces.append(list(range(start, i+1))); start=i+1
    assert start == len(indices)
    vertex_id = lambda corner: indices[corner] if indices[corner] >= 0 else -indices[corner]-1
    axis=max(range(3), key=lambda a:max(vertices[a::3])-min(vertices[a::3]))
    faces.sort(key=lambda face:sum(vertices[vertex_id(c)*3+axis] for c in face)/len(face))
    groups=[]; current=[]; triangles=0
    for face in faces:
        count=len(face)-2
        if count>limit: raise ValueError('Single polygon exceeds limit')
        if current and triangles+count>limit:
            groups.append(current);current=[];triangles=0
        current.append(face);triangles+=count
    if current:groups.append(current)
    results=[];covered=[]
    for group in groups:
        output=copy.deepcopy(document)
        mesh=next(n for n in output.child('Objects').children if n.name=='Geometry')
        corners=[c for face in group for c in face]
        used=sorted({vertex_id(c) for c in corners}); remap={v:i for i,v in enumerate(used)}
        mesh.child('Vertices').properties[0].value=[vertices[v*3+a] for v in used for a in range(3)]
        remapped=[]
        for face in group:
            remapped.extend(remap[vertex_id(c)] for c in face)
            remapped[-1]=-remapped[-1]-1
        mesh.child('PolygonVertexIndex').properties[0].value=remapped
        # FBX edge indices refer to the old polygon array. Explicit corner normals suffice.
        mesh.children=[n for n in mesh.children if n.name!='Edges']
        for layer in mesh.children:
            if not layer.name.startswith('LayerElement'):continue
            mapping=layer.child('MappingInformationType').properties[0].value
            reference=layer.child('ReferenceInformationType').properties[0].value
            if mapping==b'AllSame':continue
            if mapping!=b'ByPolygonVertex':raise ValueError('Unsupported layer mapping')
            if layer.name=='LayerElementNormal' and reference==b'Direct':
                values=layer.child('Normals').properties[0]
                original=values.value
                values.value=[original[c*3+a] for c in corners for a in range(3)]
            elif layer.name=='LayerElementUV' and reference==b'IndexToDirect':
                values=layer.child('UVIndex').properties[0]
                values.value=[values.value[c] for c in corners]
            else:raise ValueError('Unsupported layer '+layer.name)
        encoded=output.dumps(); check=Document(encoded)
        actual=next(n for n in check.child('Objects').children if n.name=='Geometry')
        assert actual==mesh, 'FBX roundtrip changed mesh'
        source_normals=geometry.child('LayerElementNormal').child('Normals').properties[0].value
        assert actual.child('LayerElementNormal').child('Normals').properties[0].value==[source_normals[c*3+a] for c in corners for a in range(3)]
        source_uv=geometry.child('LayerElementUV')
        assert actual.child('LayerElementUV').child('UV')==source_uv.child('UV')
        assert actual.child('LayerElementUV').child('UVIndex').properties[0].value==[source_uv.child('UVIndex').properties[0].value[c] for c in corners]
        assert actual.child('LayerElementMaterial')==geometry.child('LayerElementMaterial')
        assert output.child('Connections')==document.child('Connections')
        assert [n for n in output.child('Objects').children if n.name!='Geometry']==[n for n in objects.children if n.name!='Geometry']
        actual_vertices=actual.child('Vertices').properties[0].value
        for c, new in zip(corners, actual.child('PolygonVertexIndex').properties[0].value):
            new = new if new>=0 else -new-1
            assert actual_vertices[new*3:new*3+3]==vertices[vertex_id(c)*3:vertex_id(c)*3+3]
        count=sum(len(f)-2 for f in group)
        assert count<=limit
        results.append((encoded, {'vertices':len(used),'triangles':count,'polygons':len(group),'bytes':len(encoded),'sha256':hashlib.sha256(encoded).hexdigest()}))
        covered.extend(corners)
    assert sorted(covered)==list(range(len(indices))), 'Faces missing or duplicated'
    return results

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--report', type=Path)
    args=parser.parse_args()
    source=SOURCE.read_bytes();parts=partition(source)
    report={'source':str(SOURCE),'source_sha256':hashlib.sha256(source).hexdigest(),'mode':'in-memory dry run; no FBX exported or uploaded','preserved':['all polygons','positions','corner normals','UV indices and palette coordinates','materials','model transforms','connections'],'parts':[r for _,r in parts],'total_triangles':sum(r['triangles'] for _,r in parts)}
    if args.report:args.report.write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps(report,indent=2))
