#!/usr/bin/env python3
"""Read-only GLB and source inventory for V7 production assets."""
import argparse,hashlib,json,struct
from pathlib import Path

def gltf_json(path):
    with path.open('rb') as f:
        magic,version,total=struct.unpack('<4sII',f.read(12))
        assert magic==b'glTF' and version==2 and total==path.stat().st_size, path
        n,typ=struct.unpack('<I4s',f.read(8))
        assert typ==b'JSON',path
        return json.loads(f.read(n))

def summarize(rel,path):
    obj=gltf_json(path)
    sizes=obj.get('accessors',[])
    primitives=[v for m in obj.get('meshes',[]) for v in m.get('primitives',[])]
    def tri(v):
        if v.get('mode',4)!=4:return 0
        i=v.get('indices',v.get('attributes',{}).get('POSITION'))
        return sizes[i]['count']//3 if i is not None else 0
    if '/v7/' in str(rel):
        for n in obj.get('nodes',[]):
            name=n.get('name','').lower()
            assert not name.endswith(('-col','-colonly','-convcol','-convcolonly','-navmesh','-rigid')), (rel,name)
        for x in obj.get('images',[])+obj.get('buffers',[]):
            uri=x.get('uri','')
            if not uri or uri.startswith('data:'):continue
            assert ':' not in uri and not uri.startswith(('/','\\')),(rel,uri)
            assert (path.parent/uri).is_file(),(rel,uri)
    mats=obj.get('materials',[])
    return {'meshes':len(obj.get('meshes',[])),'surfaces':len(primitives),'source_triangles':sum(tri(v) for v in primitives),
            'materials':len(mats),'material_normals':sum('normalTexture' in m for m in mats),
            'textured_pbr':sum('baseColorTexture' in m.get('pbrMetallicRoughness',{}) for m in mats),
            'images':len(obj.get('images',[])),'nodes':len(obj.get('nodes',[]))}
def digest(path):
    with path.open('rb') as f: return hashlib.file_digest(f,'sha256').hexdigest()
def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('project',type=Path)
    parser.add_argument('--against',type=Path)
    parser.add_argument('--output',type=Path)
    ns=parser.parse_args()
    output=[]
    allowed={'.glb','.blend','.png','.jpg','.jpeg','.webp','.exr','.gdshader','.tres'}
    for p in sorted((ns.project/'assets').rglob('*')):
        if not p.is_file() or p.suffix.lower() not in allowed:continue
        rel=p.relative_to(ns.project)
        h=digest(p)
        if ns.against and (old:=ns.against/rel).exists() and old.stat().st_size==p.stat().st_size and digest(old)==h:continue
        stats=summarize(rel,p) if p.suffix=='.glb' else {}
        output.append({'path':rel.as_posix(),'bytes':p.stat().st_size,'sha256':h,**stats})
    report={'asset_count':len(output),'asset_bytes':sum(x['bytes'] for x in output),
            'glbs':sum(x['path'].endswith('.glb') for x in output),'editable_blends':sum(x['path'].endswith('.blend') for x in output),'assets':output}
    if ns.output:
        ns.output.write_text(json.dumps(report,indent=2,ensure_ascii=False)+'\n')
    print({k:v for k,v in report.items() if k!='assets'})
if __name__=='__main__':main()
