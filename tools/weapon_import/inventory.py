"""Read-only FBX/package inventory. Does not extract, upload or edit source assets."""
import collections, hashlib, json, struct, tarfile, zlib
from pathlib import Path

ROOT = Path('/Users/osafokenneth/Desktop/unity/OpenW/Assets')
PACKS = ['Low Poly AR Weapon Pack 3', 'Low Poly Guns', 'Low Poly Pistol Weapon Pack 2',
         'Low Poly Pistol Weapon Pack 3', 'Low Poly SMG Weapon Pack 2']

def inspect_fbx(data):
    if not data.startswith(b'Kaydara FBX Binary'):
        return {'parsed': False, 'reason': 'Not binary FBX'}
    version = struct.unpack_from('<I', data, 23)[0]
    wide = version >= 7500
    header, width = ('<QQQB', 25) if wide else ('<IIIB', 13)
    meshes, settings = [], {}
    def prop(offset):
        kind = chr(data[offset]); offset += 1
        scalar = {'Y':'h', 'C':'?', 'I':'i', 'F':'f', 'D':'d', 'L':'q'}
        if kind in scalar:
            fmt = '<' + scalar[kind]; value = struct.unpack_from(fmt, data, offset)[0]
            return value, offset + struct.calcsize(fmt)
        if kind in ('S', 'R'):
            n = struct.unpack_from('<I', data, offset)[0]; offset += 4
            raw = data[offset:offset+n]
            return (raw.decode('utf-8', errors='replace') if kind == 'S' else None), offset+n
        if kind in 'fdlibc':
            n, encoding, length = struct.unpack_from('<III', data, offset); offset += 12
            raw = data[offset:offset+length]
            if encoding: raw = zlib.decompress(raw)
            fmt = {'f':'f', 'd':'d', 'l':'q', 'i':'i', 'b':'b', 'c':'b'}[kind]
            values = list(struct.unpack('<' + str(n) + fmt, raw))
            return values, offset+length
        raise ValueError('Unknown FBX property ' + kind)
    def node(offset):
        end, count, _, name_size = struct.unpack_from(header, data, offset)
        if end == 0: return None, offset+width
        cursor = offset+width
        name = data[cursor:cursor+name_size].decode(errors='replace'); cursor += name_size
        props=[]
        for _ in range(count):
            value,cursor=prop(cursor); props.append(value)
        children=[]
        while cursor < end-width:
            child,cursor=node(cursor)
            if child is None: break
            children.append(child)
        return (name,props,children), end
    def visit(n):
        name,props,children=n
        if name=='Geometry' and len(props)>2 and props[2]=='Mesh':
            arrays={c[0]:c[1][0] for c in children if c[1] and c[0] in ('Vertices','PolygonVertexIndex')}
            triangles=0; polygon=0
            for index in arrays.get('PolygonVertexIndex',[]):
                polygon+=1
                if index<0: triangles+=max(0,polygon-2); polygon=0
            meshes.append({'name':props[1].split('\x00')[0], 'vertices':len(arrays.get('Vertices',[]))//3,
                           'triangles':triangles})
        if name=='P' and props and props[0] in ('UnitScaleFactor','UpAxis','UpAxisSign','FrontAxis','FrontAxisSign','CoordAxis','CoordAxisSign'):
            settings[props[0]]=props[-1]
        for child in children: visit(child)
    cursor=27
    while cursor < len(data)-width:
        n,cursor=node(cursor)
        if n is None: break
        visit(n)
    return {'parsed':True,'version':version,'geometry':meshes,'settings':settings,
            'triangles':sum(m['triangles'] for m in meshes),'over_20000':any(m['triangles']>20000 for m in meshes)}

def main():
    records={}; packs=[]; textures=[]
    for pack in PACKS:
        directory=ROOT/pack
        direct=list(directory.rglob('*.fbx'))
        local_hashes={}
        for f in direct:
            digest=hashlib.sha256(f.read_bytes()).hexdigest()
            local_hashes.setdefault(digest,[]).append(str(f))
            records.setdefault(digest,{'sha256':digest,'sources':[], 'main_for':[]})['sources'].append(str(f))
        canonical=[]
        packages=[p for p in directory.glob('*.unitypackage') if 'URP' in p.name]
        if packages:
            with tarfile.open(packages[0],'r:gz') as archive:
                for member in archive.getmembers():
                    if not member.name.endswith('/pathname'): continue
                    asset_path=archive.extractfile(member).read().decode(errors='replace')
                    suffix=Path(asset_path).suffix.lower()
                    if suffix not in ('.fbx','.png'): continue
                    payload=archive.extractfile(member.name.rsplit('/',1)[0]+'/asset').read()
                    digest=hashlib.sha256(payload).hexdigest()
                    if suffix=='.png':
                        textures.append({'pack':pack,'path':asset_path,'sha256':digest,'bytes':len(payload)})
                        continue
                    rec=records.setdefault(digest,{'sha256':digest,'sources':[],'main_for':[]})
                    rec.setdefault('archive_sources',[]).append({'package':str(packages[0]),'path':asset_path})
                    if 'fbx' not in rec: rec['fbx']=inspect_fbx(payload)
                    if '/Models/Weapons/' in asset_path:
                        rec['main_for'].append(pack); canonical.append(Path(asset_path).name)
        else:
            for f in direct:
                payload=f.read_bytes(); digest=hashlib.sha256(payload).hexdigest()
                records[digest]['fbx']=inspect_fbx(payload)
                records[digest]['main_for'].append(pack);canonical.append(f.name)
        packs.append({'name':pack,'direct_fbx':len(direct),'main_weapons':sorted(canonical),
                      'license_documents':[str(p) for p in directory.rglob('*') if p.is_file() and any(k in p.name.lower() for k in ('license','readme','eula'))]})
    # Resolve archive hashes against all five supplied folders, including AR files extracted under the pistol directory.
    source_by_hash={}
    for rec in records.values():
        for source in rec['sources']: source_by_hash.setdefault(rec['sha256'],[]).append(source)
    for rec in records.values():
        rec['sources']=sorted(set(source_by_hash.get(rec['sha256'],[])))
    output={'source_root':str(ROOT),'status':'Inspected only; no assets uploaded', 'packs':packs,
            'summary':{'unique_fbx':len(records),'main_weapon_meshes':sum(bool(r['main_for']) for r in records.values()),
                       'archive_only_meshes':sum(not r['sources'] for r in records.values()),
                       'over_limit':sum(r.get('fbx',{}).get('over_20000',False) for r in records.values())},
            'palette_textures':textures,'meshes':list(records.values())}
    destination=Path('docs/imports/unity-weapon-inventory.json')
    destination.write_text(json.dumps(output,indent=2)+'\n')
    print(json.dumps(output['summary']))
    for pack in packs: print(pack['name']+': '+', '.join(pack['main_weapons']))
    print('Saved '+str(destination))

if __name__=='__main__': main()
