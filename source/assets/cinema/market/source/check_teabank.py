from pathlib import Path
from struct import unpack_from
import numpy as np, json,base64,zlib
root=Path(__file__).resolve().parents[4]
src=root/'assets/cinema/market/teabank.glb';data=src.read_bytes()
n=unpack_from('<I',data,12)[0];doc=json.loads(data[20:20+n]);off=28+n
def arr(index):
    a=doc['accessors'][index];v=doc['bufferViews'][a['bufferView']]
    dtype={5126:'<f4',5125:'<u4',5123:'<u2'}[a['componentType']]
    dim={'SCALAR':1,'VEC4':4,'VEC3':3,'VEC2':2}[a['type']]
    return np.frombuffer(data,dtype,dim*a['count'],off+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,dim)
tri=verts=bad=invalid=0
bounds={};runs={};matched=set()
minimum=1.;maxerr=0.
for g in doc['meshes']:
    key=g['name'];assert len(g['primitives'])==1
    m=g['primitives'][0];attr=m['attributes'];ix=arr(m['indices']).reshape(-1,3)
    p=arr(attr['POSITION']);norm=arr(attr['NORMAL']);uv=arr(attr['TEXCOORD_0']);tan=arr(attr['TANGENT'])
    assert all(np.isfinite(a).all() for a in (p,norm,tan,uv))
    assert np.amin(ix)>=0 and np.amax(ix)<len(p)
    error=np.abs(np.linalg.norm(norm,axis=-1)-1).max();maxerr=max(maxerr,error)
    q=p[ix];a=q[:,1]-q[:,0];b=q[:,2]-q[:,0];area=np.linalg.norm(np.cross(a,b),axis=-1)
    tri+=len(ix);verts+=len(p);bad+=np.sum(area<1.e-10)
    if np.sum(area<1.e-10):print("DEGENERATE",key,np.sum(area<1.e-10))
    bounds[key]=[p.min(axis=0),p.max(axis=0)]
    if key in ('ShopApothecaryTransom','ShopWeaversGallery'):
        runs[key]=p.copy()
    if key.startswith('Ridge'):
        assert uv[:,0].min()>1.401 and uv[:,0].max()<1.499
        assert uv[:,1].min()>.90
    if not key.startswith(('Mossbank','SlopeTrees','Ridge')):
        coords=uv*np.array([4.,2.]);lo=coords-np.floor(coords)
        minimum=min(minimum,lo.min(),(1.-lo).min())
        tile=np.floor(coords)[ix]
        invalid+=int((np.max(tile,axis=1)!=np.min(tile,axis=1)).any(axis=-1).sum())
print('parts',len(bounds),'tris',tri,'verts',verts,'zeroarea',bad,'normalerr',maxerr,'tile crossings',invalid,'UV margin',minimum)
lines=(root/'game/openstory/cinema_teabank_layout.gd').read_text().splitlines()
table,raw=[json.loads(next(l.split(' = ',1)[1] for l in lines if l.startswith('const '+s+' = '))) for s in ('TABLE','ROWS')]
t=np.frombuffer(zlib.decompress(base64.b64decode(raw)),dtype='<f4').reshape(-1,3,4)
assert np.isfinite(t).all()
det=np.linalg.det(t[:,:,:3]); assert np.min(det)>0
offset=0;ridge=999;limit=0
plates=('ShopStringer','ShopFerrule','ShopTerminal','ShopLip')
for key,end,grade,n in table:
    c=t[offset:offset+n];offset+=n
    if not key.startswith(('Mossbank','Shop')):
        lo,hi=bounds[key];r=np.maximum(abs(lo),abs(hi))
        mins=(abs(c[:,:,3])-np.abs(c[:,:,:3])@r)
        ridge=min(ridge,np.minimum.reduce(np.maximum(mins[:,0],mins[:,2])))
    if key in runs:
        # Independent of the Blender kit: world-space top face and usable
        # underpass. A bracket may sit below the collider only above headroom.
        assert n==1 and grade==0 and end==0 and key not in matched
        matched.add(key)
        vertices=runs[key]@c[0,:,:3].T+c[0,:,3]
        expected=([-32.,-30.68,-19.62,-17.69,2.55] if key=='ShopApothecaryTransom' else [-29.85,-28.,-23.82,-20.25,4.09])
        hi=vertices[:,1].max()
        low=vertices[:,1].min()
        top=vertices[vertices[:,1]>expected[-1]-.031]
        residual=np.abs(np.array([top[:,0].min(),top[:,0].max(),top[:,2].min(),top[:,2].max(),hi])-np.array(expected))
        print('running surface',key,'maximum error (m)',residual.max(),'underside clearance (m)',low)
        assert low>1.82 and residual.max()<.025
    if key in plates:
        scale=np.linalg.norm(c[:,:,1],axis=-1).max()
        limit=max(limit,scale*bounds[key][1][1])
print('transforms',len(t),'det min',det.min(),'ridge extent min',ridge,'deck max',limit)
print('return: max static stringer thickness',bounds["ShopStringer"][1][1])
assert len(matched)==2 and len(t)==offset and limit<.026 and ridge>182 and bounds["ShopStringer"][1][1]<.026 and minimum>.06 and not invalid and not bad
