"""Measure occupied façade fields on the compiled V6.4 district before dressing.
Read-only sampling: never change the underlying meshes or the map. Also used to
reject shelf clutter near glider launch rails, enclosed roofs and mission signs.
"""
import numpy as np
def centroid_bins():
    source=ROOT/'assets/v63/market/market.glb'
    with source.open('rb') as stream:
        stream.seek(12);size,key=struct.unpack('<II',stream.read(8));doc=json.loads(stream.read(size));stream.read(8)
        binary=stream.tell()
    def view(index):
        a=doc['accessors'][index];b=doc['bufferViews'][a['bufferView']]
        off=binary+b.get('byteOffset',0)+a.get('byteOffset',0)
        dim={'SCALAR':1,'VEC3':3}[a['type']]
        dt={5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']]
        return np.memmap(source,dtype=dt,mode='r',shape=(a['count'],dim),offset=off)
    points=[]
    for ob in doc['nodes']:
        if 'mesh' not in ob or not ob['name'].startswith(('MirrorQuay','Lit_','Loom','Tide_','Laundry')):continue
        if 'rotation' in ob or 'scale' in ob:continue
        t=np.array(ob.get('translation',(0,0,0)),dtype='f')
        for group in doc['meshes'][ob['mesh']]['primitives']:
            m=group.get('material',0)
            if m in (1,7,9):continue  # main plaster, canopy and skyline shells
            pos=view(group['attributes']['POSITION']);ix=view(group['indices']).reshape(-1,3)
            p=pos[ix].mean(axis=1)+t
            out=np.empty((len(ix),4),dtype='f')
            out[:,0]=p[:,0];out[:,1]=-p[:,2];out[:,2]=p[:,1];out[:,3]=m
            points.append(out)
    cloud=np.concatenate(points)
    return [(a[order],cloud[order]) for i in (0,1) for a in (cloud[:,i],) for order in (np.argsort(a),)]
clouds=centroid_bins()
reservations=collections.Counter()
def footprint(tag,side,pt,width,height,local_core):
    # project triangle samples onto tangent/height in the room's frame
    axis=(side+1)%2;other=side%2
    normal=1. if side in (0,3) else -1.
    tx=1. if side in (0,1) else -1.
    trace,data=clouds[axis]
    lo,hi=np.searchsorted(trace,[pt[axis]-.492,pt[axis]+.492])
    group=data[lo:hi]
    h=group[:,2]-pt.z
    x=(group[:,other]-pt[other])*tx
    y=(group[:,axis]-pt[axis])*normal
    material=group[:,3]
    depth=-.13 if local_core else -.041
    keep=((y<depth)&(h>.04)&(h<height-.101)&(np.abs(x)<width*.5-.181))
    px=x[keep];ph=h[keep];py=y[keep];pm=material[keep]
    press=(pm==5)|(pm==6)|(pm==10)|(pm==11)
    def blocked(x,z,w,h,role):
        # Deliberately exclude fascia at existing shop captions; a camera
        # approaching from the side must still resolve the printed signs.
        mask=(np.abs(px-x)<.5*w)&(np.abs(ph-z)<.5*h)
        if tag=='FernWall' and side==0 and z<4.:return True
        if tag=='FernPond' and side==2 and z<4.:return True
        if (tag=='OrchardTea' and side==1 and z>4.) or (tag=='SaltD' and side==3 and z<7.):return True
        if tag=='SE_Parasol' and side==2 and abs(x)<2.2:return True
        if role=='upper' and local_core:
            # Original letterpress front plane is further out than the lower
            # 14 cm of the window. Reserve the sign band below it, not the
            # entire storey when a low caption sits in front of the sill.
            mask=mask&(ph>3.708)
        if role=='fascia' and not local_core:
            mask=mask&(py<-.064)
        if np.count_nonzero(mask)>=(13 if role=='fascia' else 29) or np.count_nonzero(mask&press)>=5:
            reservations[(tag,side,role)]+=1
            return True
        return False
    return blocked
