"""Export three compressed-depth, continuously surfaced horizons.
blender -b -t 2 --factory-startup --python bake.py
Requires relief.py preprocessing. Every visible object is editable in Blender.
"""
from pathlib import Path
from math import sin,cos,tau,atan2,hypot,pi
import bpy, numpy as np, random
folder=Path(__file__).resolve().parent
bpy.context.preferences.filepaths.save_version=0

def object_for(name,pts,polys,uv_by_corner,smooth=False):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(pts,[],polys)
    assert not mesh.validate(verbose=True)
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    uv=mesh.uv_layers.new(name='Relief').data
    uv_array=np.array(uv_by_corner,dtype='f')
    uv_array[:,1]=1.-uv_array[:,1]
    uv.foreach_set("uv",uv_array.flatten())
    if smooth:mesh.polygons.foreach_set('use_smooth',np.ones(len(polys),dtype=bool))
    mesh.materials.append(material)
    return obj

def ridge():
    # 1024 longitudes x 85 radial intervals; use QEM for a curvature-
    # adaptive sampling density, rather than uniform rings at runtime.
    N=1024; M=85
    verts=[]; faces=[]; loops=[]
    for i in range(M+1):
        r=472.+680.*i/M
        for j in range(N):
            a=j*tau/N
            verts.append((r*sin(a),r*cos(a),float(h[3*i,j*2])))
    for i in range(M):
        for j in range(N):
            a=i*N+j
            b=i*N+(j+1)%N
            faces.append((a,b,b+N,a+N))
            loops.extend([(j/N,i/M),((j+1)/N,i/M),((j+1)/N,(i+1)/M),(j/N,(i+1)/M)])
    obj=object_for('Faults',verts,faces,loops,True)
    bpy.context.view_layer.objects.active=obj
    mod=obj.modifiers.new('Adaptive field sampling','DECIMATE')
    mod.ratio=.275
    mod.use_collapse_triangulate=True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    # Edge collapses can fold thin triangles in the XY projection.
    # Constrain their middle vertex back onto the correct side, retaining
    # the original elevation and topology; all replacements are < 1 pixel at range.
    mesh=obj.data
    for _ in range(12):
        fixed=0
        for f in mesh.polygons:
            if f.normal.z>.01:continue
            inds=list(f.vertices)
            pp=[mesh.vertices[k].co for k in inds]
            m=max(range(3),key=lambda a:(pp[a-1].xy-pp[(a+1)%3].xy).length_squared)
            start=pp[m-1].xy
            line=pp[(m+1)%3].xy-start
            off=pp[m].xy-start
            t=off.dot(line)/line.length_squared
            norm=line.normalized()
            mid=start+line*t
            pp[m].x=mid.x+norm.y*.33
            pp[m].y=mid.y-norm.x*.33
            fixed+=1
        mesh.update()
        if not fixed:break
    print('Faults',len(obj.data.vertices),len(obj.data.polygons),flush=True)
    return obj

def at(x,y):
    # Terrain atlas sample; detached or high-slope building foundations are rejected.
    u=(atan2(x,y)%tau)/tau*h.shape[1]
    v=max(0.,min(h.shape[0]-1.001,(hypot(x,y)-472.)/680.*(h.shape[0]-1)))
    q=int(u); t=(q+1)%h.shape[1]
    j=int(v)
    return float(((1.-(u-q))*h[j,q]+(u-q)*h[j,t])*(1.-(v-j))+((1.-(u-q))*h[j+1,q]+(u-q)*h[j+1,t])*(v-j))

def valley():
    verts=[]; faces=[]; corner=[]
    def poly(k,shade,*pts):
        f=list(range(len(verts),len(verts)+len(pts)))
        verts.extend(pts);faces.append(f)
        corner.extend([(1.25+k*.1,shade)]*len(pts))
    # Only on viable banks. Courtyard clusters with curved outlying lanes,
    # salt-roof stores by the cove, or hillside signal boxes and tenements.
    # Shoreline warehouses and dwellings in the port are now the
    # responsibility of the physical industrial district, with one exception:
    # a small, low-slung offshore boathouse group on the western headland.
    for az in angles:
        theta=az*pi/180
        center=rng.uniform(508.,544.)
        for lane in range(2):
            pitch=rng.uniform(15.,19.)
            span=rng.randint(4,9)
            for col in range(span):
                if rng.random()<.15:continue
                a=theta+(col-span*.5)*pitch/center+lane*.007
                rad=center+lane*18.+rng.uniform(-2.,2.)+sin(a*27.)*5.
                bx,by=rad*sin(a),rad*cos(a)
                w=rng.uniform(4.4,6.5)
                d=rng.uniform(3.5,5.7)
                b=a+rng.uniform(-.07,.07)
                def plan(x,y):
                    return bx+cos(b)*x+sin(b)*y, by-sin(b)*x+cos(b)*y
                anchors=[at(*plan(x,y)) for x in (-w,w) for y in (-d,d)]
                top=max(anchors); bottom=min(anchors)
                if top-bottom>13. or top<.3:continue
                y0=bottom-5.5; level=top+3.14*rng.randint((2,1,2)[district],(4,2,6)[district])
                def pt(x,y,z):return (*plan(x,y),z)
                def corners(width,depth,l):
                    return [pt(x*width,y*depth,l) for x,y in ((-1,-1),(1,-1),(1,1),(-1,1))]
                shade=rng.uniform(.28,.91) if district!=1 else rng.uniform(.14,.38)
                base=corners(w,d,y0)
                wall=corners(w,d,level)
                for e in range(4):
                    poly(0,shade,base[e-1],base[e],wall[e],wall[e-1])
                up=corners(w+.77,d+.8,level+.21)
                pitch0=rng.uniform(1.84,3.35) if district!=2 else rng.uniform(.48,1.44)
                p=pt(-w*.72,.0,level+pitch0)
                q=pt(w*.72,.0,level+pitch0)
                poly(1,shade,*up[:2],q,p);poly(1,shade,*up[2:],p,q)
                poly(1,shade,up[1],up[2],q);poly(1,shade,up[3],up[0],p)
                # Eave thickness and dark soffit root each roof in its wall.
                # No daylight slit on the low cross-bay sightline.
                for e in range(4):
                    poly(1,shade*.72,wall[e-1],wall[e],up[e],up[e-1])
                if rng.random()<.64:
                    for k in range(2 if district==2 else 1):
                        ht=level-2.-3.16*k
                        z=-d-.06; cx=rng.uniform(-2,1.)
                        poly(2,shade,pt(cx-1.76,z,ht),pt(cx+1.9,z,ht),pt(cx+1.9,z,ht+1.37),pt(cx-1.76,z,ht+1.37))
    # Sparse ridge-line groups of wind bent canopies rooted into the actual terrain.
    for _ in range((135,81,106)[district]):
        a=rng.random()*tau; r=rng.uniform(506.,610.)
        for j in range(rng.randint(4,11)):
            b=a+rng.gauss(0.,.014)
            d=r+rng.gauss(.0,5.7)
            x,y=d*sin(b),d*cos(b)
            z=at(x,y)
            if z<.38 or z>122.:continue
            size=rng.uniform(1.95,5.76); H=size*rng.uniform(1.4,2.6)
            t=rng.random()*tau
            profile=[(x+cos(t+k*tau/5)*size*rng.uniform(.75,1.2),y+sin(t+k*tau/5)*size,z+H*rng.uniform(.39,.78)) for k in range(5)]
            shade=rng.uniform(.16,.88)
            tip=(x+.45*size,y,z+H)
            root=(x,y,z-4.9)
            for k in range(5):
                poly(3,shade,profile[k-1],profile[k],tip)
                poly(3,shade*.5,profile[k],profile[k-1],root)
    print('Lanterns',len(faces),'faces',flush=True)
    return object_for('Lanterns',verts,faces,corner)
for district,label in enumerate(('market','harbor','station')):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system='METRIC'
    material=bpy.data.materials.new('Basalt and pine • Godot relief pass')
    material.diffuse_color=(.12,.16,.15,1.)
    rng=random.Random(6527+district)
    h=np.load(folder/(label+'.npy'))
    angles=([3,17,35,56,90,129,151,167,185,194,236,268,281,325,344],
            [237,253,275],
            [4,18,34,54,75,97,127,155,172,187,224,241,252,274,300,321,337,353])[district]
    ridge();valley()
    bpy.ops.wm.save_as_mainfile(filepath=str(folder/(label+'.blend')),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(folder.parent/(label+'.glb')),export_format='GLB',
        export_tangents=False,export_normals=True,export_animations=False,export_cameras=False,
        export_lights=False,export_texcoords=True,export_yup=True,check_existing=False)
