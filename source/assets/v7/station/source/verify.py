"""Static end-product geometry check; no renderer or engine import required."""
import sys,json,struct
import numpy as np
from pathlib import Path
f=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parent.parent/'NorthWorks.glb'
with open(f,'rb') as fp:
    magic,version,size=struct.unpack('<III',fp.read(12))
    assert magic==0x46546c67 and version==2 and size==f.stat().st_size
    n=struct.unpack('<I',fp.read(4))[0];fp.seek(20);j=json.loads(fp.read(n));fp.seek(8,1);data=fp.read()
def read(a):
    a=j['accessors'][a];v=j['bufferViews'][a['bufferView']]
    d=np.dtype({5121:'<u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']])
    k={'SCALAR':1,'VEC3':3,'VEC4':4,'VEC2':2}[a['type']]
    return np.ndarray((a['count'],k),dtype=d,buffer=data,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*d.itemsize),d.itemsize))
triangles=[]
degenerate=opposite=collapsed=duplicates=0
for mid,mesh in enumerate(j['meshes']):
    assert len(mesh['primitives'])==1
    prim=mesh['primitives'][0];attrib=prim['attributes'];idx=read(prim['indices']).reshape(-1,3)
    xyz=read(attrib['POSITION']);uv=read(attrib['TEXCOORD_0']);normal=read(attrib['NORMAL'])
    assert np.isfinite(xyz).all() and np.isfinite(uv).all() and np.isfinite(normal).all()
    assert idx.max()<len(xyz)
    pts=xyz[idx].astype(np.float64)
    hu,hv=(uv[idx][:,1:,:]-uv[idx][:,:1,:]).transpose(1,0,2)
    area_uv=np.abs(hu[:,0]*hv[:,1]-hu[:,1]*hv[:,0])
    cp=np.cross(pts[:,1]-pts[:,0],pts[:,2]-pts[:,0])
    area=np.linalg.norm(cp,axis=1)*.5
    winding=np.sum(cp*normal[idx].mean(axis=1),axis=1)
    dupe=[]
    used=set()
    for k,face in enumerate(np.rint(pts*10000).astype('<i4')):
        key=b''.join(sorted(c.tobytes() for c in face))
        if key in used:dupe.append(k)
        used.add(key)
    if area.min()<1.e-9 or area_uv.min()<1.e-9 or winding.min()<0 or len(dupe):
        print(mesh['name'],'min area',area.min(),'UV',area_uv.min(),'winding',winding.min(),'duplicates',len(dupe))
        if dupe:print(' first duplicate triangle\n',pts[dupe[0]])
    degenerate+=int(np.sum(area<1.e-9));opposite+=int(np.sum(winding<0));collapsed+=int(np.sum(area_uv<1.e-9));duplicates+=len(dupe)
    triangles.append(len(pts))
nodes=[n for n in j['nodes'] if 'mesh' in n]
print('North Works:',len(j['meshes']),'shared mesh resources,',len(nodes),'instances,',sum(triangles),'source triangles,',sum(triangles[n['mesh']] for n in nodes),'instanced triangles.')
print('Degenerate',degenerate,'opposite',opposite,'UV collapsed',collapsed,'duplicates',duplicates)
assert not (degenerate or opposite or collapsed or duplicates)
