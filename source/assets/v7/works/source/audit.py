"""Recompute retained mesh counts, field bounds and metric UV validity from GLB.
Usage: python audit.py > report.tsv. Requires numpy, no network or game state.
"""
from pathlib import Path
import sys,struct,json
import numpy as np
glb=Path(__file__).resolve().parents[1]/'Brazen.glb'
with glb.open('rb') as fd:
    magic,version,size=struct.unpack('<4sII',fd.read(12));assert magic==b'glTF' and version==2
    n,tag=struct.unpack('<I4s',fd.read(8));assert tag==b'JSON'
    doc=json.loads(fd.read(n))
    n,tag=struct.unpack('<I4s',fd.read(8));assert tag==b'BIN\0'
    payload=fd.read(n);assert len(payload)==n
def data(accessor):
    a=doc['accessors'][accessor];v=doc['bufferViews'][a['bufferView']]
    width={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
    dtype={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
    stride=v.get('byteStride',np.dtype(dtype).itemsize*width)
    return np.ndarray((a['count'],width),dtype,payload,v.get('byteOffset',0)+a.get('byteOffset',0),(stride,np.dtype(dtype).itemsize))
def dims(row):return ','.join(f'{x:.5f}' for x in row)
print('module\ttriangle_count\tvertices_after_split\tbound_min_xyz_m\tbound_max_xyz_m\tmin_roughness\tmax_roughness\tuv_degenerate_faces\tmin_face_area_m2')
assert not doc.get('animations') and not doc.get('cameras') and not doc.get('images')
bad=0;total=0
for mesh in doc['meshes']:
    prim,=mesh['primitives'];attrs=prim['attributes']
    x=data(attrs['POSITION']).astype('f8')
    idx=data(prim['indices']).reshape(-1,3)
    uv=data(attrs['TEXCOORD_0']).astype('f8')
    uv2=data(attrs['TEXCOORD_1'])
    col=data(attrs['COLOR_0']);norm=data(attrs['NORMAL'])
    assert np.isfinite(x).all() and np.isfinite(uv).all()
    assert x.shape[0]==uv.shape[0]==uv2.shape[0]==col.shape[0]==norm.shape[0]
    pts=x[idx]
    a,b=pts[:,1]-pts[:,0],pts[:,2]-pts[:,0]
    area=np.linalg.norm(np.cross(a,b),axis=1)*.5
    p=uv[idx];a,b=p[:,1]-p[:,0],p[:,2]-p[:,0]
    det=a[:,0]*b[:,1]-a[:,1]*b[:,0]
    broken=int(np.sum(abs(det)<1.e-11))
    bad+=broken+int(np.sum(area<1.e-11));total+=idx.shape[0]
    print(mesh['name'],idx.shape[0],len(x),dims(x.min(axis=0)),dims(x.max(axis=0)),f'{min(uv2[:,0]):.2f}',f'{max(uv2[:,0]):.2f}',broken,f'{area.min():.7g}',sep='\t')
print(len(doc['meshes']),'meshes',total,'triangles',bad,'invalid triangles/UV',file=sys.stderr)
assert bad==0
