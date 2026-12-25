"""Bake an azimuthal coast proxy from the three exported terrain meshes.
Also verifies UV continuity, triangle winding and the exclusion radius.
No graphics, drivers or network required. Run after bake.py.
"""
from pathlib import Path
from PIL import Image
import math,json,struct,numpy as np
BASE=Path(__file__).resolve().parent.parent
N=2048
def mesh(path):
    blob=path.read_bytes()
    size=struct.unpack_from('<I',blob,12)[0]
    d=json.loads(blob[20:20+size])
    def attr(k):
        a=d['accessors'][k]; v=d['bufferViews'][a['bufferView']]
        n={'SCALAR':1,'VEC2':2,'VEC3':3}[a['type']]
        return np.frombuffer(blob,{5126:np.float32,5125:np.uint32,5123:np.uint16}[a['componentType']],count=n*a['count'],offset=28+size+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,n)
    out=[]
    for m in d['meshes']:
        prim=m['primitives'][0]; assert len(m['primitives'])==1
        data={k:attr(v) for k,v in prim['attributes'].items()}
        vs=data['POSITION']
        tri=attr(prim['indices']).reshape(-1,3)
        uv=data['TEXCOORD_0']
        a,b,c=vs[tri[:,0]],vs[tri[:,1]],vs[tri[:,2]]
        x=np.cross(b-a,c-a)
        ar=np.linalg.norm(x,axis=1)
        r=np.hypot(vs[:,0],vs[:,2])
        assert r.min()>470 and ar.min()>.01
        if m['name']=='Faults':
            assert np.min(x[:,1])>0
            assert np.max(np.ptp(uv[tri][:,:,0],axis=1))<.14
        print(path.stem,m['name'],len(tri),'triangles, radial bounds',r.min(),r.max(),'min area',ar.min()*.5)
        if m['name']=='Lanterns':
            # UV 1.45 reserved for the actual illuminated cards in Blender.
            ok=(uv[:,0]>1.4)&(uv[:,0]<1.5)
            out=vs[ok]
    return out
def render():
    p=BASE/'skyline.png'
    a=np.array(Image.open(p))
    for i,label in enumerate(['market','harbor','station']):
        pts=mesh(BASE/(label+'.glb'))
        x,y,z=pts.T
        radius=np.hypot(x,z)
        buckets=np.rint(np.arctan2(x,-z)*N/math.tau).astype('i')%N
        light=np.zeros(N)
        np.maximum.at(light,buckets,np.clip((y+2.)/radius*3.1,0.,1.))
        peaks=np.maximum.reduce([np.roll(light,d) for d in (-1,0,1)])
        light=np.rint(255.*(.33*np.roll(peaks,-1)+.34*peaks+.33*np.roll(peaks,1))).astype('uint8')
        a[i*4:i*4+4,:,2]=light
    Image.fromarray(a).save(p)
if __name__=='__main__':render()
