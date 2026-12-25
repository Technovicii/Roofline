from pathlib import Path
from struct import unpack_from
import numpy as np, json,base64,zlib
root=Path(__file__).resolve().parents[4]
src=root/'assets/v7/market/bellwork.glb';data=src.read_bytes()
n=unpack_from('<I',data,12)[0];doc=json.loads(data[20:20+n]);off=28+n
def arr(index):
    a=doc['accessors'][index];v=doc['bufferViews'][a['bufferView']]
    dtype={5126:'<f4',5125:'<u4',5123:'<u2'}[a['componentType']]
    dim={'SCALAR':1,'VEC4':4,'VEC3':3,'VEC2':2}[a['type']]
    return np.frombuffer(data,dtype,dim*a['count'],off+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,dim)
tri=verts=bad=invalid=0
bounds={}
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
    bounds[key]=[p.min(axis=0),p.max(axis=0)]
    if not key.startswith('Ridge'):
        coords=uv*np.array([4.,2.]);lo=coords-np.floor(coords)
        minimum=min(minimum,lo.min(),(1.-lo).min())
        tile=np.floor(coords)[ix]
        invalid+=int((np.max(tile,axis=1)!=np.min(tile,axis=1)).any(axis=-1).sum())
print('parts',len(bounds),'tris',tri,'verts',verts,'zeroarea',bad,'normalerr',maxerr,'tile crossings',invalid,'UV margin',minimum)
lines=(root/'game/openstory/v7_market_layout.gd').read_text().splitlines()
table,raw=[json.loads(next(l.split(' = ',1)[1] for l in lines if l.startswith('const '+s+' = '))) for s in ('TABLE','ROWS')]
t=np.frombuffer(zlib.decompress(base64.b64decode(raw)),dtype='<f4').reshape(-1,3,4)
assert np.isfinite(t).all()
det=np.linalg.det(t[:,:,:3]); assert np.min(det)>0
offset=0;ridge=999;limit=0
plates=('LeadFold','Clearway','DeckClasp','Scupper','WearPlate')
for key,end,grade,n in table:
    c=t[offset:offset+n];offset+=n
    if key.startswith('Ridge'):
        lo,hi=bounds[key];r=np.maximum(abs(lo),abs(hi))
        mins=(abs(c[:,:,3])-np.abs(c[:,:,:3])@r)
        ridge=min(ridge,np.minimum.reduce(np.maximum(mins[:,0],mins[:,2])))
    if key in plates:
        scale=np.linalg.norm(c[:,:,1],axis=-1).max()
        limit=max(limit,scale*bounds[key][1][1])
print('transforms',len(t),'det min',det.min(),'ridge extent min',ridge,'deck max',limit)
print('panels max z',max(bounds[k][1][2] for k in ('BronzeChest','SaffronBay','Fanlight','Draper','Ledgers','TeaArchive','Weft','TeaShutter')))
assert len(t)==offset and ridge>220 and limit<.026 and minimum>.06 and not invalid and not bad
