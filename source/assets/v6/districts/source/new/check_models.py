"""Mesh and collision sanity checks of exported, final binary. No source-side assumptions."""
from pathlib import Path
import numpy as np
import struct, json, sys
root=Path(__file__).resolve().parent.parent.parent
tapes={'silverline':(9.35,-171.),'glasssea':(-9.4,-119.),'relay':(6.9,-84.55),'northbank':(-6.64,-239.2)}
def inspect(key):
    f=(root/(key+'.glb')).read_bytes()
    n=struct.unpack_from('<I',f,12)[0];data=json.loads(f[20:n+20]);buffer=f[n+28:]
    def view(i):
        a=data['accessors'][i];v=data['bufferViews'][a['bufferView']]
        return np.frombuffer(buffer,{5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']],a['count']*{'VEC3':3,'SCALAR':1}[a['type']],v.get('byteOffset',0)+a.get('byteOffset',0))
    tri=[];ids=[];cols=[]
    for node in data['nodes']:
        name=node['name']
        if name.startswith('COL_'):
            p=np.asarray(node['translation']);s=np.asarray(node['scale'])*.5
            cols.append((name,p-s,p+s))
            continue
        if 'mesh' not in node:continue
        me=data['meshes'][node['mesh']]
        for p in me['primitives']:
            pos=view(p['attributes']['POSITION']).reshape(-1,3)
            idx=view(p['indices'])
            tri.append(pos[idx].reshape(-1,3,3))
            ids+=[name]*(len(idx)//3)
    tris=np.vstack(tri)
    assert np.isfinite(tris).all()
    ids=np.asarray(ids)
    def clear(x0,x1,y,z):
        bounds=(np.max(tris[:,:,0],axis=1)>=min(x0,x1))&(np.min(tris[:,:,0],axis=1)<=max(x0,x1))
        for axis,val in [(1,y),(2,z)]:
            bounds &= (np.max(tris[:,:,axis],axis=1)>=val)&(np.min(tris[:,:,axis],axis=1)<=val)
        sub=tris[bounds]
        if len(sub)==0:return []
        p0=sub[:,0];d1=sub[:,1]-p0;d2=sub[:,2]-p0
        den=d1[:,1]*d2[:,2]-d1[:,2]*d2[:,1];den[np.abs(den)<1e-8]=np.nan
        u=((y-p0[:,1])*d2[:,2]-(z-p0[:,2])*d2[:,1])/den
        v=(d1[:,1]*(z-p0[:,2])-d1[:,2]*(y-p0[:,1]))/den
        px=p0[:,0]+u*d1[:,0]+v*d2[:,0]
        bad=(u>=0)&(v>=0)&(u+v<=1)&(px>=min(x0,x1))&(px<=max(x0,x1))
        return list(set(ids[bounds][bad]))
    x,z=tapes[key]
    floor=[name for name,l,h in cols if l[0]<x<h[0] and l[2]<z<h[2] and -.04<h[1]<.01]
    assert floor
    print(key,'TRIS',len(tris),'COL',len(cols),'MAT',len(data['materials']),'IMAGES',len(data['images']),'TAPE',x,z,floor)
    fail=[]
    for name,l,h in cols:
        if h[1]>.045 and l[1]<1.92 and h[0]>min(0,x)-.34 and l[0]<max(0,x)+.34 and l[2]<z+.34 and h[2]>z-.34:fail.append(name)
    for d in (0,.32,-.32):
        for h in (.24,.67,1.23,1.68):
            fail.extend(clear(0,x+np.sign(x)*.35,h,z+d))
    assert not fail, ('blocked cassette',key,set(fail))
    for j in range(7):
        zz=-40.*j
        assert any(l[0]<=-4 and h[0]>=4 and l[2]<zz-6.9 and h[2]>zz+6.9 and abs(h[1])<.002 for name,l,h in cols)
        assert not any(h[1]>.115 and l[1]<1.9 and l[0]<3.48 and h[0]>-3.48 and l[2]<zz+6.9 and h[2]>zz-6.9 for name,l,h in cols)
    if key=='relay':
        assert not [n for n,l,h in cols if 'Retract' not in n and l[2]<-213.001 and h[2]>-223.799]
        print(' 213–223.8m opening clear')
        assert sum(name.endswith('DawnBridge') for name,_,_ in cols)==4
        assert sum(name.endswith('Retract') for name,_,_ in cols)==3
    if key=='northbank':assert 'Departure' in ids
    for m in data['images']:
        assert 'bufferView' in m and 'uri' not in m
    return (len(data['meshes']),len(cols),len(data['images']))

import bpy,sys
from pathlib import Path
folder=Path(__file__).resolve().parent
for key in tapes:
    p=folder/(key+'.blend')
    counts=inspect(key)
    bpy.ops.wm.open_mainfile(filepath=str(p),load_ui=False)
    meshes=[o for o in bpy.data.objects if o.type=='MESH']
    boxes=[o for o in bpy.data.objects if o.type=='EMPTY' and o.name.startswith('COL_')]
    pics=[im for im in bpy.data.images if im.source=='FILE' and im.users>0]
    print('BLEND',p.name,'meshes',len(meshes),'COL',len(boxes),'textures',len(pics),'packed',sum(im.packed_file is not None for im in pics),flush=True)
    assert counts==(len(meshes),len(boxes),len(pics))
    assert len(pics)>=5 and all(im.packed_file is not None for im in pics)
    assert all(not obj.data.validate(verbose=False, clean_customdata=False) for obj in meshes)
    assert all('Dye' in obj.data.color_attributes and 'Map' in obj.data.uv_layers for obj in meshes)
    assert all(o.hide_select and not o.hide_render and o.scale[0]>.001 and o.scale[1]>.001 and o.scale[2]>.001 for o in boxes)
print('CHECK_BLENDS OK')
