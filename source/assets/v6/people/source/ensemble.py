"""ROOFLINE V7 • After rainfall / the people who stayed. Authored in millimetres, +Y faces the camera.
Blender 4.3: blender -b --factory-startup -t 2 -P ensemble.py [-- xuyao ...]
Default rebuilds all actors, including their placement in the editable studio.
"""
import bpy, math, os, sys, random, pathlib, functools
from math import pi,sin,cos,atan2,sqrt,exp,copysign,radians
from mathutils import Vector as V, Euler, Matrix
from mathutils.bvhtree import BVHTree
HERE=pathlib.Path(__file__).resolve().parent
ROOT=HERE.parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
T=2*pi
def clamp(x,a=0,b=1):return max(a,min(x,b))
def dist(a,b):return (V(a)-V(b)).length
def power(x,y):return copysign(abs(x)**y,x)
def mix(a,b,u):return a*(1.-u)+b*u
@functools.lru_cache(None)
def col(h):
    if type(h)!=str:return h
    return tuple((int(h[j:j+2],16)/255.)**2.2 for j in (0,2,4))
def light(c,s):return tuple(clamp(x*s) for x in col(c))
def tint(a,b,t):return tuple(mix(x,y,t) for x,y in zip(col(a),col(b)))
def bez(pts,n=9):
    out=[]
    for i in range(n+1):
        p=list(map(V,pts)); t=i/n
        while len(p)>1:p=[mix(a,b,t) for a,b in zip(p,p[1:])]
        out.append(p[0])
    return out
# A single shader with baked colour and near-field ambient contact, no external dependencies.
MAT=bpy.data.materials.new("YH • hand-tinted fibre & clay")
MAT.use_nodes=True
MAT.use_backface_culling=True
tree=MAT.node_tree
vc=tree.nodes.new('ShaderNodeVertexColor');vc.layer_name='Patina';vc.location=(-500,200)
pr=tree.nodes.get("Principled BSDF");pr.inputs['Roughness'].default_value=.66
tree.links.new(vc.outputs[0],pr.inputs['Base Color'])
class Part:
    def __init__(self,name,p=(0,0,0),parent=None):
        self.id=id+'_'+name; self.o=V(p); self.parent=parent
        self.v=[];self.f=[];self.c=[];self.smooth=[]
        # A single OPAQUE material across parts. Fourth channel is a finish
        # code, NOT coverage, consumed by the V7 inhabitant shader.
        self.finish=[]
        self.zone={'Head':1,'Eyes':3,'Lip':4}.get(name,0)
        cast.append(self)
    def vertex(self,p,c):
        self.v.append(tuple(V(p)*.001*scale));self.c.append(col(c))
        finish=self.zone
        if c in (metal,brass,'db9c54','dfb980','aaa9ad','d3d9d2','b7b7a0','c9d8e3'):
            finish=5  # bronze / dull metal
        elif c==skin:finish=1
        elif c==hair:finish=2
        elif c==shoe:finish=6
        elif not finish and c==trim:finish=7
        self.finish.append(finish)
        return len(self.v)-1
    def face(self,f,smooth=True):
        self.f.append(tuple(f));self.smooth.append(smooth)
    def join(self,a,b,smooth=True,closed=True):
        for j in range(len(a) if closed else len(a)-1):
            k=(j+1)%len(a)
            self.face((a[j],a[k],b[k],b[j]),smooth)
    def skin(self,loops,c,caps=True,smooth=True,closed=True):
        prev=None
        for i,row in enumerate(loops):
            cur=[self.vertex(p,c(p,i,j) if callable(c) else c) for j,p in enumerate(row)]
            if prev is not None:self.join(prev,cur,smooth,closed)
            elif caps:self.face(cur[::-1],False)
            prev=cur
        if caps:self.face(prev,False)
    def loft(self,rows,c,n=20,curve=1.,warp=None,r=None,center=(0,0,0),smooth=True):
        M=Euler(r).to_matrix() if r else None
        rings=[]
        for i,row in enumerate(rows):
            z,w,d,y,x=(list(row)+[0,0])[:5]
            ring=[]
            for j in range(n):
                a=T*j/n
                p=V((x+w*power(cos(a),curve),y+d*power(sin(a),curve),z))
                if warp:p=V(warp(p,a,i))
                if r:p=M@p
                ring.append(p+V(center))
            rings.append(ring)
        self.skin(rings,c,True,smooth)
    def ball(self,p,rad,c,n=14,h=9,r=None,curve=1):
        if max(rad)<2.1:n,h=6,3
        elif max(rad)<8.1:n,h=min(n,9),min(h,5)
        x,y,z=rad
        rows=[]
        for j in range(h+1):
            a=(j/h-.5)*pi*.979
            rows.append((z*power(sin(a),curve),x*cos(a)**curve,y*cos(a)**curve))
        self.loft(rows,c,n,curve,r=r,center=p)
    def box(self,p,d,c,b=2,r=None):
        x,y,z=[k*.5 for k in d];b=min(x*.68,y*.68,z*.68,b)
        M=Euler(r).to_matrix() if r else Matrix.Identity(3)
        rings=[]
        for a,h in [(0,-z),(b,-z+b),(b,z-b),(0,z)]:
            loop=[]
            for i,(xx,yy) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))):
                for j in range(3):
                    t=i*pi/2+j*pi/4
                    loop.append(M@V(((x-b)*xx+max(.02,a)*cos(t),(y-b)*yy+max(.02,a)*sin(t),h))+V(p))
            rings.append(loop)
        self.skin(rings,c,True,False)
    def tube(self,points,w,c,n=8,aspect=1,guide=None,twist=0):
        width=max(w) if isinstance(w,(list,tuple)) else w
        if width<2.3:n=min(5,n)
        elif width<6:n=min(6,n)
        elif width<13.:n=min(8,n)
        points=list(map(V,points)); rings=[]
        up=V(guide or (1,0,0))
        for i,p in enumerate(points):
            t=(points[min(i+1,len(points)-1)]-points[max(i-1,0)]).normalized()
            if abs(up.dot(t))>.992:up=V((0,1,0)) if abs(t.y)<.99 else V((0,0,1))
            side=t.cross(up).normalized(); up=side.cross(t).normalized()
            f=w[i] if isinstance(w,(list,tuple)) else w
            ring=[]
            for j in range(n):
                a=T*j/n+twist*i/len(points)
                ring.append(p+f*(up*cos(a)+side*sin(a)*aspect))
            rings.append(ring)
        self.skin(rings,c)
    def cord(self,pts,w,c,n=8,steps=10,aspect=1):
        self.tube(bez(pts,steps),w,c,n,aspect)
    def disc(self,p,w,d,c,n=14):
        self.loft([(-d*.5,w*.94,w*.94),(-d*.4,w,w),(d*.4,w,w),(d*.5,w*.94,w*.94)],c,n,r=(-pi*.5,0,0),center=p)
    def bake(self):
        mesh=bpy.data.meshes.new(self.id+' • cut')
        ori=.001*scale*self.o
        mesh.from_pydata([V(p)-ori for p in self.v],[],self.f)
        mesh.polygons.foreach_set("use_smooth",self.smooth)
        mesh.materials.append(MAT)
        mesh.update()
        ob=bpy.data.objects.new(self.id,mesh);collection.objects.link(ob)
        if self.parent:
            ob.parent=self.parent.obj
            ori-=.001*scale*self.parent.o
        ob.location=ori
        self.obj=ob
        return ob
def bake_cast():
    points=[];faces=[]
    for part in cast:
        off=len(points)
        part.bake();points.extend(part.v)
        faces.extend(tuple(off+k for k in p) for p in part.f)
    print(id,'tri',sum(len(f)-2 for f in faces),flush=True)
    nr=int(os.environ.get("CAST_OCCLUSION","24"))
    if nr:
        scene_tree=BVHTree.FromPolygons(points,faces)
        rays=[]
        for i in range(nr):
            a=i*2.39996322973; d=sqrt((i+.5)/nr)
            rays.append(V((cos(a)*d,sin(a)*d,sqrt(1-d*d))))
    for part in cast:
        mesh=part.obj.data
        attr=mesh.color_attributes.new(name='Patina',type='FLOAT_COLOR',domain='POINT')
        rgba=[]
        for i,v in enumerate(mesh.vertices):
            vis=1.
            if nr and v.normal.length>.5:
                n=v.normal.normalized()
                rot=n.to_track_quat('Z','Y')
                origin=V(part.v[i])+n*.00034
                ao=0.
                for ray in rays:
                    d=scene_tree.ray_cast(origin,rot@ray,.046)[3]
                    if d is not None:ao+=max(0.,1.-d/.046)**1.35
                vis=1.-min(.57,.66*ao/nr)
                if part.id.endswith('_Head'):vis=.48+.52*vis
                if part.id.endswith(('_Eyes','_Lip')):vis=.85+.15*vis
            rgba.extend((*light(part.c[i],vis),.0625*(1+part.finish[i])))
        attr.data.foreach_set('color',rgba)
        mesh.update()
    bpy.ops.object.select_all(action='DESELECT')
    for p in cast:p.obj.select_set(True)
    bpy.context.view_layer.objects.active=cast[0].obj
    bpy.ops.export_scene.gltf(filepath=str(ROOT/(id+'.glb')),use_selection=True,export_format='GLB',
        export_image_format='NONE',export_animations=False,export_normals=True,export_texcoords=False,
        export_tangents=False,export_yup=True,export_vertex_color='ACTIVE',export_materials='EXPORT',
        export_extras=False,export_apply=False,export_copyright='ROOFLINE V7 • Yanhui | After rainfall')
    cast[0].obj.location.x += index*.82-4.1
# stature / build / face width / jaw / complexion / hair / eye / coat / trim / trousers / oxford / accent
DATA={
'xuyao':    (1660,.938,.976,.91,'edb599','482c2b','416350','24777a','bfe5d6','253747','243445','f8a33b'),
'linran':   (1706,.914,.943,.95,'efbc9f','28232a','744633','bf4639','f5d89f','394e68','6a3a31','ffd174'),
'shenheng': (1792,1.015,.989,1.11,'d69f80','323744','443935','29354d','5d7484','263044','271f26','c0a36a'),
'aqi':      (1475,.925,1.084,.97,'f4c0a1','40282c','803f2c','f4a338','fff1c6','386386','842f39','e35347'),
'gubo':     (1674,1.03,1.014,1.02,'c89377','a39d94','594536','464c50','9d8a69','493f39','45322b','e7bb6e'),
'boss':     (1691,1.18,1.096,1.10,'dea783','463836','5e362a','f7ead7','923933','353f4c','302728','f4c46e'),
'florist':  (1548,1.081,1.022,.95,'d59e80','b9b4ab','6c5747','94516a','f0c4a0','454053','633942','fff0c7'),
'worker':   (1777,1.12,1.052,1.17,'ad785c','241e24','452d25','ee7532','ece6be','27445e','544435','fbc651'),
'father':   (1745,1.051,1.007,1.07,'d5a27e','372f2c','573221','7a885e','c6c39a','354653','754737','f7ad46'),
'zhou':     (1774,.986,.963,1.01,'d1987e','202634','553432','343353','beeb68','242943','202234','beeb68'),
'mother':   (1638,.986,1.003,.96,'e9b199','31253a','613b32','596e99','d8ccdf','363752','653f52','eee1a3')}
white='faf0dd'; ink='20202b';metal='9eaaac'; brass='dfac59'
def lerp_table(t,z):
    if z<=t[0][0]:return t[0][1:]
    for a,b in zip(t,t[1:]):
        if z<=b[0]:
            return [mix(x,y,(z-a[0])/(b[0]-a[0])) for x,y in zip(a[1:],b[1:])]
    return t[-1][1:]
def face():
    # Continuous head contours and recessed orbits. All facial detail samples the same
    # surface, so the eyelid, brow and nose bridge remain fitted across physiognomies.
    global head,eyes,mouth
    H=1.145 if child else (1.04 if old else 1.)
    A=fw*H; B=H*(1.015 if man else .975)
    vscale={'linran':.966,'xuyao':.956,'aqi':.91,'father':.935,'boss':.95,'gubo':.968,'worker':1.01,'mother':.956,'zhou':.959}.get(id,.985)
    # Fixed eye line with independent vertical facial thirds.
    def zmap(z):
        if z>106:return 106+(z-106)*(.91 if id=='father' else 1.)
        return 106+(z-106)*vscale
    base=1694-H*235; Y=18+lean
    def P(x,y,z):return V((A*x,Y+B*y,base+zmap(z)*H))
    def ell(p,r,c,n=16,h=9,rot=None,ob=None):
        (ob or head).ball(P(*p),(A*r[0],B*r[1],H*r[2]),c,n,h,r=rot)
    def line(pts,w,c,n=7,ob=None,aspect=1):
        (ob or head).tube([P(*p) for p in pts],w,c,n,aspect)
    def path(pts,w,c,n=7,ob=None,aspect=1,steps=10):
        (ob or head).cord([P(*p) for p in pts],w,c,n,steps,aspect)
    head=Part('Head',P(0,-23,53),chest)
    eyes=Part('Eyes',P(0,65,106),head)
    mouth=Part('Lip',P(0,78,42),head)
    profile=[
    (0,13*jaw,15,52),(4,25*jaw,28,44),(9,34*jaw,43,31),
    (16,42*jaw,53,23),(26,50*jaw,62,16),(38,56*jaw,69.5,11),
    (48,59.5*jaw,75,6),(56,63*mix(jaw,1,.31),79,1),(65,66*mix(jaw,1,.56),80.5,-1),
    (75,70*mix(jaw,1,.85),84,-4),(85,73,87,-7),(94,74,88,-9),(102,74,88,-10),(110,74,88,-10),
    (118,75,89,-10),(125,76,91,-11),(132,77,91,-12),(144,78,89,-13),
    (158,77,87,-14),(172,74,84,-15),(186,69,78,-16),(198,61,70,-16),(209,50,58,-16),(218,35,42,-16),(225,6,10,-16)]
    # Refined edge flow around nostrils, orbital rims, malar pad and chin.
    profile=[(h,*lerp_table(profile,h)) for h in sorted(set([q[0] for q in profile]+[33,42,53,60,63,67,69,71,73,77,80,90,99,113,116]))]
    bridge={'aqi':.72,'gubo':1.22,'mother':.9,'xuyao':.92,'shenheng':1.21,'worker':1.14,'linran':.9,'boss':1.13}.get(id,1.)
    ala_width={'boss':11.,'gubo':9.8,'aqi':7.,'worker':10.9,'linran':7.8,'xuyao':8.5}.get(id,9.)
    # Several residents live by the harbour; cheek padding, jaw mass and skin wear vary.
    cheek_mass={'linran':.95,'xuyao':1.0,'aqi':1.24,'shenheng':.89,'father':1.06,'boss':1.27,'gubo':.81,'florist':.84,'worker':1.18,'mother':1.06,'zhou':.96}[id]
    orbital={'linran':.93,'gubo':1.22,'florist':1.2,'aqi':.91,'zhou':.89}.get(id,1.)
    def relief(x,z):
        X=abs(x)
        orbit=-5.5*orbital*exp(-((X-31)/19)**2-((z-106)/13.)**2)
        brow=(3.43 if man else 1.61)*exp(-((X-29)/26)**2-((z-124)/9)**2)
        cheek=5.23*cheek_mass*exp(-((X-41)/23)**2-((z-84)/17)**2)
        plane=3.1*exp(-(X/26)**2-((z-41)/16)**2)
        chin=(4.3 if man else 2.7)*exp(-(X/22)**2-((z-17)/11)**2)
        filtrum=-1.05*exp(-(X/2.8)**2-((z-52)/8.4)**2)
        nasal_bridge=bridge*10.4*exp(-(X/10.0)**2-((z-91)/28.6)**2)
        tip=(12.4*bridge)*exp(-(X/8.0)**2-((z-73)/8.8)**2)
        ala=7.0*exp(-((X-ala_width)/4.6)**2-((z-68)/4.5)**2)
        labial_fold=-1.75*exp(-((X-20.)/5.1)**2-((z-42.)/5.8)**2)
        chin_fold=-2.3*exp(-(X/16.)**2-((z-28.)/6.)**2)
        ala_crease=-1.95*exp(-((X-ala_width-4.)/4.)**2-((z-69.)/6.)**2)
        age_plane=-(2.08 if old else .72)*exp(-((X-42.)/11.)**2-((z-64.)/14.)**2)
        return orbit+brow+cheek+plane+nasal_bridge+tip+ala+chin+filtrum+labial_fold+chin_fold+ala_crease+age_plane
    def depth(x,z):
        w,d,y=lerp_table(profile,z)
        a=max(.0,1.-abs(x/w)**(2/.87))**.435
        return y+d*a+relief(x,z)*a
    def F(x,z,extra=0):return x,depth(x,z)+extra,z
    def shade(x,z):
        blush=exp(-((abs(x)-45)/19)**2-((z-81)/12)**2)
        warmth=exp(-((z-72)/8.0)**2-((x/13.)**2))
        c=tint(skin,'dc726d',.24*blush+.14*warmth)
        under=exp(-((abs(x)-32)/17)**2-((z-94)/6)**2)
        return tint(c,'885244',under*(.26 if old or id=='shenheng' else .074))
    angles=[T*j/48 for j in range(48)]
    angles += [pi/2+i*pi/96 for i in range(-15,16) if i%4!=0]
    angles.sort()
    grid=[[P(ww*power(cos(a),.87), yy+dd*power(sin(a),.87)+
        relief(ww*power(cos(a),.87),zz)*max(0,power(sin(a),.87)),zz)
        for a in angles] for zz,ww,dd,yy in profile]
    head.skin(grid,lambda p,i,j:shade(p[0]/A,profile[i][0]) if angles[j]<pi else light(skin,.91))
    for s in (-1,1):
        # ear, helix, tragus
        ell((s*74,-6,91),(11,12,21),skin)
        ell((s*78,3,93),(6,5,14),tint(skin,'8b3e38',.42))
        path([(s*75,6,80),(s*90,6,98),(s*81,8,120),(s*69,6,101)],2.9,light(skin,1.04))
        ell((s*75,9,88),(3,3,5),skin)
        if id in ['linran','florist','mother']:
            ell((s*77,5,73),(3.8,3.8,4.2),brass)
            ell((s*77,5,66),(2.4,3.5,5.8),trim)
        # Thin curved eye patch, lid follow-through, directed iris and glints
        cx={'aqi':32.7,'linran':30.4,'shenheng':32.4,'father':30.,'mother':32.1,'zhou':30.8}.get(id,31.)
        we=17.7 if child else (15.85 if man else 16.65)
        he={'aqi':8.4,'linran':7.42,'xuyao':6.92,'zhou':5.85,'boss':4.51,'father':6.7,'shenheng':5.38,'mother':6.12}.get(id,4.92 if old else 5.55)
        tilt={'shenheng':1.65,'xuyao':1.84,'linran':.8,'gubo':-1.3,'boss':.2,'aqi':.2,'worker':.93,'father':-.71,'mother':-.93}.get(id,1.25)
        def E(x,z,ex=0.0):
            q=(x-cx)/we
            return F(s*x,z,1.03+3.2*max(0,1-q*q-((z-106)/9.7)**2)+ex)
        def eyelid(t,top=True):
            return 106+tilt*t+((he if top else -he*.72)*max(0.,1.-t*t)**.76)
        ts=[j/16*1.998-.999 for j in range(17)]
        dome=[]
        for j,t in enumerate(ts):
            x=cx+t*we
            l,u=eyelid(t,False),eyelid(t,True)
            ring=[]
            for q in [0.,.25,.58,.83,1.]:
                shade_eye=tint('faebdf','b47668',.32*abs(t)**4+.12*abs(q-.42))
                ring.append(eyes.vertex(P(*E(x,mix(l,u,q))),shade_eye))
            if dome:
                eyes.join(dome,ring,True,False) if s==1 else eyes.join(ring,dome,True,False)
            dome=ring
        # Two paper-thin lids, shaped around the aperture on the face.
        # Attach dark margins to Eyes; outer fold stays with Head.
        for upper in (True,False):
            d=1 if upper else -1
            rings=[]
            for t in ts:
                x=cx+t*we;z=eyelid(t,upper);st=(1-t*t)**.6
                rt=[]
                for h,dz in [(0.,.01),(.31,.31),(.76,.16),(1.,-.18)]:
                    zz=z+d*h*st*(4.4 if upper else 3.5)
                    ep=E(x,z,.1)
                    pt=P(s*x,mix(ep[1],depth(x*s,zz),h)+dz,zz)
                    c=tint(skin,'863e30',.22*(1.-h))
                    rt.append(head.vertex(pt,c))
                if rings:
                    if s*d<0:head.join(rt,rings,True,False)
                    else:head.join(rings,rt,True,False)
                rings=rt
        edge=tint(hair,'211923',.73)
        for upper in [False,True]:
            radii=[(.63 if upper else .29)+(.82 if upper else .30)*(1-t*t) for t in ts]
            line([E(cx+t*we,eyelid(t,upper),.54) for t in ts],radii,edge if upper else tint(skin,'7b322a',.41),6,eyes)
        # Iris follows curved sclera, clipped top and bottom by aperture
        rad=min(7.7,he*1.24)
        for k,clr in [(1.,edge),(.87,iris),(.48,'211c25')]:
            rr=rad*k
            verts=[]
            for j in range(26):
                a=T*j/26
                x=cx-.8+rr*cos(a);q=(x-cx)/we
                z=clamp(107+rr*sin(a),eyelid(q,False)+.29,eyelid(q,True)-.32)
                verts.append(eyes.vertex(P(*E(x,z,.38+(1.-k)*1.4)),light(clr,1.34-.42*sin(a))))
            mid=eyes.vertex(P(*E(cx-.8,107,.63+(1.-k)*1.4)),clr)
            for j in range(26):
                f=(mid,verts[j],verts[(j+1)%26])
                eyes.face(f[::-1] if s==1 else f)
        ell(E(cx-1.85*s,108.6,1.97),(1.39,1.15,1.38),'fffbef',9,5,ob=eyes)
        if id in ['xuyao','linran','mother','aqi']:
            ell(E(cx+2.1*s,103.8,1.97),(.78,.59,.67),'ffdfa7',7,4,ob=eyes)
        # fold, eyebrows and expression
        ts2=[-1+i/6 for i in range(13)]
        line([F(s*(cx+t*we),eyelid(t)+3.5,1.0) for t in ts2],[.16+.38*(1-t*t) for t in ts2],tint(skin,'542e31',.38),6)
        dz={'shenheng':-4,'linran':2,'aqi':3,'boss':1,'gubo':-2,'worker':-3}.get(id,0)
        brow_pitch={'xuyao':1.6,'linran':-.92,'shenheng':1.3,'aqi':-2.2,'gubo':-2.1,'mother':-2.5,'father':-1.25,'boss':-1.3,'zhou':1.95}.get(id,-.67)
        brow=[F(s*(cx+t*21),124+dz+brow_pitch*t+4.17*(1.-(t-.14)**2),1.2) for t in ts2]
        line(brow,[.29+(2.65 if man else 1.9)*(1.0-t*t)**.31*(1.-t*.36) for t in ts2],light(hair,.79),8,aspect=1.45)
        for i in range(6):
            k=-.85+.26*i
            z=124+dz+brow_pitch*k+4.17*(1.-(k-.14)**2)
            x=s*(cx+k*21)
            line([F(x,z-.8,2),F(x+s*1.7,z+2.8,2.48),F(x+s*4.03,z+3.,2)], [.32,.53,.12],light(hair,1.18),5)
        line([F(s*(cx+t*we),eyelid(t,False)-2.33,1.1)for t in ts2],[.16+.3*(1.-t*t)for t in ts2],light(skin,1.16),5)
        if old:
            # thinning combed eyebrows and shallow marionette folds
            line([F(s*(cx+t*21),125.48+dz+brow_pitch*t+4.0*(1.-(t-.14)**2),2.0) for t in ts2],.49,light(hair,1.15),6)
            path([F(s*21,42,1.3),F(s*24,37,1.4),F(s*24,34,1.55)],.53,tint(skin,'824235',.4),5)
            for j in range(4):
                x=random.uniform(42,54); z=random.uniform(68,91)
                ell(F(x*s,z,1.),(.69,.73,.81),tint(skin,'8b553e',.33),7,4)
        if old or id in ['worker','father','shenheng','boss']:
            wrinkle=tint(skin,'7a4636',.46)
            for j in range(2 if old else 1):
                path([F(s*18,95-j*3,1),F(s*32,90-j*3,1.3),F(s*48,96-j*3,1)],.52,wrinkle,5)
            if old:
                for j in range(2):
                    path([F(s*48,103,1.1),F(s*54,103-j*2,1.3),F(s*60,102-j*4,1.4)],.63,wrinkle,5)
                path([F(s*13,62,1.15),F(s*26,50,1.44),F(s*29,34,1.8)],.76,wrinkle,5)
        if id in ['xuyao','aqi','zhou']:
            for j in range(6):
                x=s*random.uniform(24,46);z=random.uniform(79,89)
                ell(F(x,z,1.),(.79,.68,.79),tint(skin,'8c3931',.48),7,4)
    # nasal tip and nostrils, philtrum and hand-shaped lips
    for s in [-1,1]:
        tx=ala_width*.77
        # The nostrils sit on the underside of the continuous sculpt rather than separate spheres.
        line([F(s*(tx+a),65+.5*cos(a),.85) for a in [-2.2,-1.2,0,1.2,2.2]],[.27,.72,.88,.68,.19],tint(skin,'451f25',.67),6)
    if id in ['gubo','florist','shenheng','father']:
        for j in range(2 if old else 1):
            z=138+8*j
            line([F(7*i,z+1.5*cos(i*.74),.81) for i in range(-5,6)],[.2,.4,.49,.54,.65,.64,.61,.58,.48,.4,.2],tint(skin,'78483e',.23),5)
    lip=tint(skin,'ad474a',.27 if man else .55)
    smile={'xuyao':2.55,'linran':3.5,'shenheng':-1.5,'aqi':1.45,'gubo':.1,'worker':-1.,'zhou':3.,'boss':3.8,'florist':2.4,'father':.08,'mother':-1.}.get(id,1.)
    w={'boss':24,'aqi':16.1,'linran':20.1,'gubo':23.7,'mother':18.,'zhou':21.}.get(id,22 if man else 19.4)
    ts=[j/12.-1. for j in range(25)]
    def meet(t):return 42+smile*t*t+(.64 if id in ['xuyao','zhou'] else .13)*t-.55*sin(abs(t)*pi)
    for k in (-1,1):
        rings=[]
        for t in ts:
            z=meet(t)
            r=(1.-t*t)**.55+.008
            height=k*(4.77 if k<0 else 3.4+1.53*exp(-((abs(t)-.26)/.23)**2))
            ring=[P(*F(t*w,z+q*height*r,.33+offset*r))for q,offset in [(0.,2.93),(.37,3.1),(.73,2.18),(1.,.12),(.7,-.68),(.13,-.68)]]
            rings.append(ring)
        mouth.skin(rings if k>0 else rings[::-1],lambda p,i,j: light(lip,.78 if k>0 else 1.14) if j<3 else tint(lip,skin,.48))
    line([F(t*w,meet(t),.7+3.21*(1.-t*t)**.55)for t in ts],[.16+.52*(1.-t*t)for t in ts],'652f31',6,mouth)
    if id in ['linran','boss','xuyao','zhou']:
        for s in (-1,1):
            ell(F(s*(w+1),42+smile,.75),(.85,.54,.96),tint(skin,'8c4238',.44),7,4)
    if id in ['gubo','worker','boss']:
        for s in (-1,1):
            pts=[F(s*x,57-.009*x*x,4.75) for x in range(1,29,3)]
            line(pts,[2.5,3,4,4.4,4.6,4.3,4.2,3.9,2.9,.9],light(hair,.78),9,aspect=1.34)
        if id=='worker':
            for j in range(57):
                x=random.uniform(-37,37); z=random.uniform(9,22)+.012*x*x
                ell(F(x,z,.58),(.69,.53,.81),tint(skin,hair,.46),6,4)
    head.zone=2
    hairdo(P,ell,path,line)
    head.zone=0
def hairdo(P,ell,path,line):
    # The swept crown follows the ear line, then breaks into separately combed locks.
    raised= id in ['shenheng','gubo','boss','worker','father']
    fr=169 if raised else (148 if child else 151)
    colour_hi=tint(hair, 'dda677' if id in ['xuyao','linran','aqi'] else 'aac4cb', .10 if not old else .24)
    def crown(a,t):
        f=sin(a);x=cos(a);back=(1-f)*.5
        cut=(fr-4*x+4*sin(a*5.1)*sin(a)**4 if f>=.36 else 0)
        bottom=mix(57 if man else 35,fr,clamp((f+.46)/1.08))
        if f>.36:bottom=mix(bottom,cut,clamp((f-.36)*3.2))
        bottom-=max(0,1.-abs(f-.15)*4.7)*25
        phi=mix(math.asin(clamp((bottom-130)/110,-1,1)),pi/2-.012,t)
        width=1.+.012*sin(15*a+phi*2)+.006*sin(25*a)
        return P(x*87*cos(phi)*width-4*t,f*103*cos(phi)*width-14,130+111*sin(phi))
    head.skin([[crown(T*j/44,i/12) for j in range(44)] for i in range(13)],
        lambda p,i,j:light(hair,.78+.26*i/12+.14*sin(j*1.35+i*.11)),caps=False)
    ell((-4,-15,237),(8,8,4),hair,12,6)
    # discreet lower filler to close the irregular hair line
    head.skin([[mix(crown(T*j/44,.0),P(0,-31,135),t) for j in range(44)] for t in [.59,.24,0]],hair,caps=False)
    def lock(ctrl,w,base=hair,thin=.53,n=9):
        pts=bez([P(*p) for p in ctrl],10)
        widths=[max(.52,w*(.68+.59*sin(pi*(.16+i*.078)))*(1-i/10)**.44) for i in range(11)]
        head.tube(pts,widths,base,n,thin)
        # A raised secondary edge catches the grazing light in close-ups.
        if w>10 and ctrl[0][1]>-55:
            finer=[]
            for k,q in enumerate(pts):
                v=V((q.x,q.y+8,(q.z-P(0,0,135).z)*.56)).normalized()
                finer.append(q+v*widths[k]*thin*.86)
            head.tube(finer,[.33,.66,1.02,1.44,1.56,1.35,1.12,.92,.77,.47,.16],tint(base,colour_hi,.42),6)
    # crown strands and combing. Irregular length, part, tilt and taper.
    for j in range(21):
        a=j*T/21
        v=[crown(a+sin(j*.82)*k*.42,k) for k in [.03,.18,.33,.48,.61,.73,.85]]
        head.tube(v,[.15,.71,1.12,1.14,1.09,.74,.26],tint(hair,colour_hi,.55),6)
    for s in [-1,1]:
        if not raised:
            length={'linran':47,'aqi':65,'xuyao':58,'zhou':87,'mother':82,'florist':74}.get(id,89)
            lock([(s*44,43,196),(s*76,39,161),(s*81,27,115),(s*(68+5*s),34,length)],15,light(hair,.92))
            lock([(s*54,32,182),(s*76,46,150),(s*69,37,100),(s*70,43,length-5)],7,tint(hair,colour_hi,.40))
        else:
            lock([(s*59,12,188),(s*73,49,155),(s*76,17,119),(s*72,20,91)],12,colour_hi if old or id=='shenheng' else hair)
    if child:
        # pageboy fringe and two woven braids, ribbon-tied ends
        for j in range(-5,6):
            x=j*11.
            lock([(x*.79+7,22,196),(x+9,84,195+random.uniform(-8,5)),(x+4,91-abs(x)*.29,149),(x-6,87-abs(x)*.25,134+random.uniform(1,13))],12,tint(hair,colour_hi,random.random()*.33))
        for s in [-1,1]:
            ell((s*67,-54,75),(33,32,42),hair)
            for k in range(7):
                t=k/6
                ell((s*(72+11*t+5*(-1)**k),-64+22*t,57-18*k),(22-7*t,22-6*t,21-4*t),light(hair,1.1+.17*sin(k)),12,8,(0,.46*s*(-1)**k,0))
            ell((s*83,-41,-53),(16,15,9),accent)
            for j in [-1,1]:
                ell((s*83+j*16,-38,-56),(14,6,10),accent,12,7,(0,-.27*j,0))
            lock([(s*84,-40,-54),(s*80,-41,-72),(s*96,-39,-91)],15)
            line([(s*52,78,147),(s*65,61,156)],2.5,accent)
            if s<0:
                ell((-59,74,151),(5,4,5),white,10,6)
                ell((-59,77,151),(2,2,2),coat,8,5)
    elif id in ['linran','xuyao','mother','florist']:
        sign=1 if id in ['linran','florist'] else -1
        # The part runs into the hair mass, not a sharp edge across the forehead.
        ell((-3,44,179),(59,41,32),hair,20,10,(.27,.1*sign,0))
        for j in range(3):
            lock([(-sign*25,31,200),(-sign*17,117,161+j*5),(sign*46,92,164+j*3),(sign*65,56,126+j*9)],19,tint(hair,colour_hi,.17*j))
        for j in range(6):
            u=j/5
            lock([(-sign*(36-18*u),32,204-11*u),(-sign*8,105,168+29*u),(sign*(37+16*u),89-16*u,145+26*u),(sign*(42+26*u),73-31*u,135+14*u+6*sin(j*3.1))],14.+6*u,tint(hair,colour_hi,.21+.11*sin(j)))
        for j in range(3):
            lock([(-sign*23,32,199),(-sign*(49+9*j),81-8*j,181),(-sign*(51+7*j),66-7*j,147),(-sign*(45+10*j),71-8*j,131+5*j)],13,tint(hair,colour_hi,j*.11))
        for s in [-1,1]:
            # Planar temple wisps tucked behind the ear.
            lock([(s*63,43,173),(s*74,49,147),(s*74,35,102),(s*65,45,94)],4.7,tint(hair,colour_hi,.58))
        # Character-specific finish: tied field pony, loose bob, chignon
        if id=='xuyao':
            ell((0,-92,183),(39,31,33),accent)
            ell((0,-119,184),(30,25,29),hair)
            for j in range(-4,5):
                u=j/4
                lock([(12*u,-111,183),(46*u,-170,208),(45*u+20,-161,54),(28*u+41,-132,-24+29*u)],22,tint(hair,colour_hi,.1+.22*u*u),.86)
            # Pressure-sealed monitoring headphones, pickup on left boom, steel sliders
            for s in (-1,1):
                for x,y,z,rad,clr in [(83,-4,97,(15,32,40),ink),(95,-4,97,(12,30,37),coat),(103,-4,97,(7,24,29),ink),(107,-4,97,(5,19,21),accent),(110,-4,97,(4,14,16),coat)]:
                    ell((x*s,y,z),rad,clr)
                for k in range(3):
                    head.box(P(114*s,-4+(k-1)*5,97),(1.6,2.25,7+6*(k%2)),trim,.5)
                path([(96*s,1,113),(103*s,0,242),(26*s,0,245),(0,0,246)],6.6,ink,10,aspect=1.8)
                path([(100*s,4,124),(103*s,4,219),(40*s,4,251),(0,4,250)],2.7,accent,8)
                head.box(P(97*s,2,147),(13,15,24),metal,2)
            path([(-98,18,84),(-92,61,53),(-74,93,52),(-48,99,46)],2.4,ink)
            ell((-45,99,46),(11,6,6),ink)
            ell((-38,100,46),(3,5,5),accent)
        elif id=='linran':
            ell((0,-70,91),(76,55,99),hair)
            for j in range(15):
                a=pi*(j/14)
                lock([(57*cos(a),-69*sin(a)-16,187),(96*cos(a),-114*sin(a)-17,128),
                    (90*cos(a),-110*sin(a)-6,13),(69*cos(a)+11,-83*sin(a)+5,8*sin(j)-17)],20,light(hair,.95+.26*sin(3*j)),.73)
            for k in range(2):line([(-46,76,148+k*8),(-68,54,135+k*8)],2.25,accent)
            ell((-69,53,137),(3.78,3.5,3.8),white,9,6)
        else:
            ell((0,-96,170 if old else 134),(49,47,47),hair)
            for j in range(-3,4):
                path([(j*9,-79,152),(j*14,-125,232 if old else 183),(j*15,-167,158 if old else 131),(j*7,-112,108)],5.6,tint(hair,colour_hi,.4),7)
            if old:line([(-55,-103,176),(55,-103,196)],2.8,brass)
    elif id=='zhou':
        ell((0,27,186),(65,47,40),hair,23,12,(.26,-.06,0))
        for j in range(-6,7):
            x=10*j
            lock([(x*.73,-28,213),(x-29,11,253+18*cos(j)),(x-13,96-abs(x)*.33,205),(x+9,90-abs(x)*.46,136+24*random.random())],17,tint(hair,'5b6073',random.random()*.42))
        for k in range(3):
            lock([(-39,5,199),(-39,96,235),(-47+7*k,90,183),(-43+8*k,77,157+k*5)],4.6,accent)
    elif id=='father':
        # windblown, soft rounded fringe; slightly greying edges
        ell((-3,39,177),(63,39,38),hair,21,12,(-.34,.14,0))
        for j in range(11):
            t=j/10
            x=117*t-58
            lock([(x*.58-18,-8,201),(x-15,45,229+6*sin(j)),(x+12,115-.47*abs(x),178+12*cos(j*.5)),(x-1,91-.35*abs(x),139+11*sin(j*1.87))],16,tint(hair,colour_hi,.1+.3*t))
    elif id=='shenheng':
        ell((0,29,184),(59,47,35),hair,22,11,(.08,-.15,0))
        for j in range(6):
            t=j/5.
            lock([(-54,31,172),(-33,92,176+32*t),(9,99,149+60*t),(42+19*t,54-15*t,133+52*t)],13,tint(hair,colour_hi,.09+.38*t))
        for j in range(9):
            t=j/8
            lock([(-36,20,174+25*t),(-27,118-59*t,172+57*t),(41,86-61*t,159+83*t),(67,25-54*t,119+53*t)],18,light(hair,1.01+.18*sin(j*2.71)),.74)
        for s in (-1,1):
            for j in range(6):
                path([(s*55,60-j*3,166+j*4),(s*89,42-j*6,157-j*3),(s*83,4,135-j*5)],1.88,tint(hair,'b0b9c3',.54))
    if id in ['gubo','shenheng','florist']:
        # Thin wire frames. Gu looks over the low rim; Shen wears square titanium.
        sz=24 if id=='gubo' else 23
        thick=1.65 if id in ['gubo','florist'] else 2.
        rz=19.6 if id in ['gubo','florist'] else 14.
        h=96 if old else 105
        q=1 if old else .63
        rim=brass if old else ('536270' if id=='shenheng' else '55382c')
        for s in [-1,1]:
            pts=[]
            for j in range(29):
                a=T*j/28;x=33+sz*power(cos(a),q)
                pts.append((s*x,98-.22*x,h+rz*power(sin(a),q)))
            line(pts,thick,rim)
            line([(s*55,86,h+5),(s*65,73,h+7),(s*80,9,110),(s*79,-12,103)],1.95,rim)
        path([(-11,96,h+4),(0,106,h+11),(11,96,h+4)],1.68,rim)
    if id in ['gubo','worker','boss']:
        # Station peaked cap, port hard hat or baker's cloth cap
        shade=coat if id=='gubo' else (accent if id=='worker' else white)
        band=ink if id=='gubo' else trim
        if id=='gubo':
            ell((0,-7,205),(105,118,52),shade,24,12,(-.125,0,0),None)
            ell((0,-5,173),(91,105,29),ink,24,9)
            ell((0,70,149),(89,71,8),ink,24,8,(-.182,0,0))
            path([(-72,48,168),(0,138,160),(72,48,168)],3.,brass,steps=18)
            ell((0,111,193),(15,4,18),brass)
            ell((0,115,193),(11,3,14),coat)
            for s in [-1,1]:
                line([(s*2,119,190),(s*11,118,197)],2.5,brass)
        elif id=='worker':
            ell((0,-3,184),(99,111,77),shade,24,13)
            ell((0,13,156),(115,141,9),shade,28,8,(-.071,0,0))
            for j in [-1,0,1]:ell((j*36,-8,216-5*abs(j)),(10,92,51),shade,16,10)
            head.box(P(0,111,189),(71,5,18),white)
            head.box(P(0,114,189),(46,2,8),pants)
        else:
            ell((0,-6,201),(102,114,59),shade,24,11,(-.16,.1,.0))
            ell((0,1,169),(95,109,35),shade,24,10)
            line([(87*cos(a),106*sin(a)+7,158+2*sin(a*3)) for a in [j*pi/22 for j in range(23)]],3.1,trim)
            ell((0,111,175),(11,5,14),trim,14,8)
            for j in [-1,0,1]:
                line([(j*4,116,170),(j*4,116,175+(j%2)*4)],1.15,white)
def torso():
    global torso_surface,shoulder,belt,sleeve,hooded
    C=chest
    sleeve={'worker':pants,'florist':'6b3b52','boss':white,'father':'425247','zhou':'302e4a','xuyao':'2c5862','gubo':'4a545c'}.get(id,coat)
    shoulder=(179 if man else 164)*build
    belt=942 if not child else 922
    hooded=id in ['aqi','mother','zhou','linran']
    # Acromion and trapezius slope, natural waist and the abdomen on the older actors.
    w=build
    top=1404 if not child else 1372
    stomach={'boss':36,'gubo':17,'florist':20,'boss':41,'father':12,'worker':8,'shenheng':10,'aqi':9}.get(id,0)
    hem={'aqi':673,'florist':756,'shenheng':786,'xuyao':978,'linran':937,'zhou':909,'mother':772,'worker':894,'gubo':827,'boss':848,'father':809}[id]
    coat_rows=[(650,202,146,4),(750,189,134,5),(815,179,132,4),(885,177,126,3),
        (952,165,119,7),(995,159,114,7),(1046,148,110,4),
        (1125,150,109,5),(1190,162,121,6),(1250,177,127,5),(1305,182,117,0),
        (1352,191,98,-4),(1383,176,81,-4),(1411,125,67,-3),(1422,66,55,-5)]
    track=[]
    for z,ww,dd,y in coat_rows:
        t=exp(-((z-1052)/149)**2)
        adjz=z-(32 if child else 0)*clamp((z-1125)/245.)
        track.append((adjz,ww*w*(1+.018*man),dd*w+stomach*t*.6,y+lean*clamp((z-950)/430.)*.7+stomach*t*.53))
    def shell(z):return (z,*lerp_table(track,z))
    seams=[hem,hem+9,hem+31]+[r[0] for r in track if r[0]>hem+45]
    def sew(p,a,i):
        stretch=.86*sin(11*a+.002*p.z)+.59*sin(19*a-.011*p.z)
        wrinkle=(sin(29*a+.09*p.z)+sin(13*a-.04*p.z))*max(0,1-abs(p.z-1020)/156.)
        offset=(1.2+1.25*sin(a*2+.45))*exp(-((p.z-1165.)/162.)**2)
        k=stretch*1.85+wrinkle*4.05+offset*sin(a*6+.048*p.z+1.2*sin(3*a))
        if i<3:k+=1.1*cos(5.*a+1.36*i)
        return (p.x+cos(a)*k,p.y+sin(a)*k,p.z+sin(a*9+.016*p.z)*(1.2 if i==0 else 3.8))
    def F(x,z,offset=0,side=1):
        _,ww,dd,y=shell(z)
        return V((x,y+side*(offset+dd*max(0.,1.-abs(x/ww)**(2/.85))**.425),z))
    torso_surface=F
    def panel(rings,c,offset=5,side=1,k=8):
        prev=None
        cutrows=[]
        for aa,bb in zip(rings,rings[1:]):
            count=1+int((bb[0]-aa[0])/32.)
            for j in range(count):
                cutrows.append(tuple(mix(a,b,j/count) for a,b in zip(aa,bb)))
        cutrows.append(rings[-1])
        for iz,(z,l,r) in enumerate(cutrows):
            row=[C.vertex(F(mix(l,r,i/k),z,offset,side),c) for i in range(k+1)]
            if prev!=None:
                if side>0:C.join(row,prev,True,False)
                else:C.join(prev,row,True,False)
            prev=row
    def strip(marks,w,c,off=7,side=1):
        # sample path densely enough for the convex end of the coat
        pts=[]
        for a,b in zip(marks,marks[1:]):
            for j in range(6):pts.append(F(mix(a[0],b[0],j/6),mix(a[1],b[1],j/6),off,side))
        pts.append(F(*marks[-1],off,side))
        C.tube(pts,w,c,7,aspect=.42)
    def band(z,h,c,plus=5):
        rings=[]
        for zz in [z,z+3,z+h-3,z+h]:
            _,ww,d,y=shell(zz)
            rings.append((zz,ww+plus,d+plus,y))
        C.loft(rings,c,32,.85)
    def pocket(x,z,ww,hh,c,style=0):
        panel([(z-hh*.5,x-ww*.44,x+ww*.44),(z-hh*.43,x-ww*.5,x+ww*.5),(z+hh*.5,x-ww*.5,x+ww*.5)],c,9)
        panel([(z+hh*.17,x-.48*ww,x+.48*ww),(z+hh*.41,x-.51*ww,x+.51*ww),(z+hh*.52,x-.51*ww,x+.51*ww)],light(c,.82),13)
        for s in [-1,1]:strip([(x+s*ww*.459,z-hh*.4),(x+s*ww*.459,z+hh*.4)],1.38,light(c,1.18),13)
        if style==0:C.disc(F(x,z+hh*.3,15),4.7,3.8,metal)
        else:strip([(x-.3*ww,z+hh*.3),(x+.3*ww,z+hh*.3)],2.75,trim,16.5)
    def circle_patch(x,z,c,form='city',r=24):
        p=F(x,z,22 if id in ['boss','florist'] else 13)
        C.disc(p,r,6.1,light(c,.46),22)
        C.disc(p+V((0,4,0)),r*.87,5.,c,22)
        if form=='city':
            for j,h in enumerate([.57,1.05,.83]):
                C.box(p+V(((j-1)*r*.4,7,(h/2-.47)*r)),(.22*r,2.6,h*r),ink,.5)
        elif form=='wave':
            for j in range(-2,3):
                C.box(p+V((j*6,7,0)),(3.5,3.5,[19,8,17,30,12][j+2]),ink,.7)
        elif form=='star':
            for j in range(5):
                a=T*j/5
                C.ball(p+V((r*.38*cos(a),7,r*.38*sin(a))),(r*.22,2.5,r*.203),white,8,6)
    def shirt_button(x,z,c):C.disc(F(x,z,10),6,6.2,c)
    def straps(c):
        for s in [-1,1]:
            marks=[(s*x,z) for x,z in [(138,997),(132,1100),(127,1230),(105,1338),(102,1383 if not child else 1348)]]
            strip(marks,17,c,12)
            strip([(x-11*s,z) for x,z in marks],1.5,light(c,1.36),19)
            strip([(x+11*s,z) for x,z in marks],1.4,light(c,.53),19)
            C.box(F(s*126,1217,21),(40,14,42),ink,4,r=(0,-.08*s,-.53*s))
            C.box(F(s*126,1217,29),(28,12,27),light(c,1.6),3,r=(0,-.08*s,-.53*s))
            C.box(F(s*127,1218,35),(31,8,7),metal,1,r=(0,-.08*s,-.53*s))
            C.tube([F(s*102,marks[-1][1],15),(s*102,0+lean*.5,top+4),(s*112,-55,top-5),(s*113,-116,1314)],18,c,12,aspect=.5)
    C.loft([shell(z) for z in seams],lambda p,i,j:light(coat,1.+.042*sin(.92*j+i*.7)+.031*sin(j*5.4)),32,.85,sew)
    # Split back storm yoke with inset binding and visible return threading.
    # These pieces do not tap into the gestures or change the speak threshold.
    high=top-38;low=high-66;inset=31. if child else 33.
    for d in (-1,1):
        marks=[(d*2,low+1),(d*52,low+9),(d*101,low+29),(d*145,high-1)]
        if build<.97:marks[-1]=(d*132,high-1)
        C.tube([F(a,b,7,-1) for a,b in marks],[1.88,3.27,2.98,1.77],light(coat,.71),7,aspect=.83)
        C.tube([F(a,b+3.2,8,-1) for a,b in marks],1.29,tint(coat,trim,.39),6,aspect=.84)
        # Shoulder welt and small sleeve dart.
        C.tube([F(d*118,top-40,6),F(d*126,top-72,8),F(d*139,top-112,7),F(d*141,top-149,5)], [1.12,2.1,2.4,1.31],light(coat,.64),6)
        C.tube([F(d*115,top-40,6),F(d*122,top-72,8),F(d*135,top-112,7),F(d*137,top-149,5)], 1.06,tint(coat,trim,.37),5)
    # continuous neck and ribbed crew collar
    neck_hi=1541 if child else 1559
    nw=46 if man else (39 if not child else 41)
    C.loft([(top-70,76,65,lean*.7),(top-7,64,65,lean*.85),(top+50,nw,nw+1,lean),(neck_hi,nw+3,nw+6,lean+3)],light(skin,.9),22)
    neck=58 if man else 55
    crew_col = white if id in ['boss','shenheng'] else (light(coat,.81) if id in ['gubo','florist','aqi','worker'] else pants)
    C.loft([(top-11,83,78,lean*.68),(top+7,74,73,lean*.72),(top+23,neck+6,neck+8,lean*.85),(top+27,neck+4,neck+6,lean*.86)],crew_col,24)
    seamcolor=light(coat,.63)
    band(hem+2,23,seamcolor,3)
    # articulated hips under each coat
    body.loft([(782,113*w,82*w,-5),(805,155*w,107*w,-2),(851,168*w,115*w,-5),
        (916,160*w,108*w,-4),(970,145*w,104*w,-4),(1010,135*w,89*w,-4)],light(pants,.90),24,.84)
    if hem>948:
        body.loft([(934,169*w,119*w,0),(942,171*w,120*w,0),(967,165*w,122*w,1),(978,153*w,115*w,2)],ink,24,.84)
        body.box((0,123*w,955),(69,18,34),metal,4)
        body.box((0,133*w,955),(55,10,21),ink,3)
    # Hand-sewn yoke; keep the seam short and outside the shoulder sockets.
    for s in [-1,1]:
        strip([(s*117,1353-29*child),(s*147,1322-29*child),(s*151,1269-29*child)],2.,light(coat,.78),4.5)
    if hooded:
        C.ball((0,-83+lean*.8,top-44),(137,88,104),light(coat,.76),22,11)
        C.tube([(s*110,-75+lean*.8,top+18-9*s) for s in [-1,-.65,0,.65,1]],24,coat,12)
        for s in [-1,1]:
            C.cord([(s*84,-86+lean,top+28),(s*135,18+lean,top+27),(s*65,99+lean,top-5),(s*15,99+lean,top-66)],27,coat,11,aspect=.71)
            C.cord([(s*69,-73+lean,top+38),(s*111,20+lean,top+38),(s*56,82+lean,top+15),(s*11,99+lean,top-53)],6.5,trim,8)
        if id in ['aqi','zhou']:
            for s in [-1,1]:
                z=top-59
                strip([(s*26,z),(s*35,z-71),(s*31,z-105-7*s)],2.8,trim,15)
                C.box(F(s*31,z-105-7*s,16),(7,6,19),accent,1.5)
    if id in ['linran','xuyao','zhou','aqi','mother','father','worker']:
        marks=[(0,hem+17),(0,1059),(0,1171),(0,1245),(0,1310),(0,top-18)]
        strip(marks,9,light(coat,.5),6)
        strip(marks,2.6,trim,10.5)
        C.box(F(0,top-105,14),(13,8,21),metal,2)
        C.box(F(0,top-126,16),(9,9,24),accent,2)
    if id in ['shenheng','gubo']:
        # Double-faced notch lapels, yoke, rank plates and lanyard
        shirt=white if id=='shenheng' else 'a9b6aa'
        v=1144 if id=='shenheng' else 1228
        panel([(v,-2,2),(1320,-72,72),(1402,-61,61)],shirt)
        for s in [-1,1]:
            def span(z,a,b):return (z,*sorted((a*s,b*s)))
            panel([span(v,1,5),span(1282,46,118),span(1328,57,138),span(1335,58,99),span(1350,61,127),span(1400,54,72)],light(coat,1.4),9)
            strip([(s*4,v),(s*60,1337),(s*58,1398)],2.35,light(coat,1.98),12)
            panel([span(1320,42,43),span(1375,11,64),span(1412,37,60)],light(shirt,.86),11)
            pocket(s*99,973,95,54,light(coat,1.06),1)
            if id=='gubo':
                C.box((s*127,14+lean,1401),(109,51,13),ink,4,r=(0,s*.17,0))
                for i in range(3):C.box((s*(149-i*10),14+lean,1406+i*2),(6,52,5),brass,.7,r=(0,s*.17,0))
        tie='6e3842' if id=='shenheng' else '36332f'
        panel([(v,-5,5),(1321,-17,17),(1372,-10,10),(1389,-19,19)],tie,14)
        C.box(F(0,1356,18),(30,14,24),tie,5)
        C.box(F(0,1277,18),(34,7,6),brass,1)
        for i in range(4):shirt_button(3,1091-i*67,accent if id=='gubo' else light(coat,1.77))
        strip([(5,hem+21),(5,1020),(3,v)],3,light(coat,1.52),8)
        circle_patch(-99,1282,accent,'city',20)
        if id=='shenheng':
            C.box(F(91,1170,18),(73,12,97),ink,5,r=(0,.02,-.36))
            C.box(F(92,1170,25),(63,7,87),white,3,r=(0,.02,-.36))
            C.box(F(92,1201,30),(63,5,19),trim,1,r=(0,.02,-.36))
            C.box(F(108,1167,31),(24,4,26),coat,1,r=(0,.02,-.36))
            for j in range(3):C.box(F(79,1154+j*8,31),(22-2*j,4,3),coat,1,r=(0,.02,-.36))
            C.box(F(91,1221,17),(17,15,24),metal,3)
        else:
            for i in range(3):C.box(F(85,1217+i*11,9),(62,11,7),accent if i!=2 else '984e38',1,r=(0,0,-.36))
            pocket(-83,1145,94,88,light(coat,1.07))
    elif id in ['boss','florist']:
        # Bistro or flower-shop apron: wrapped waist, reinforced lower hem,
        # brass eyelets, a divided pocket and two distinct printed emblems.
        apron=trim if id=='boss' else '384d51'
        for s in [-1,1]:
            C.tube([F(s*91,1227,19),F(s*81,1280,20),F(s*71,1324,20),F(s*64,1367,22),(s*62,91+lean,1390),
                (s*62,-13+lean,1420),(s*80,-81,1322)],13,apron,9,aspect=.41)
        band(979,42,light(apron,.79),8)
        panel([(770,-141,141),(860,-151,151),(974,-159,159),(1024,-159,159),(1110,-108,108),(1230,-106,106),(1262,-101,101)],apron,13)
        strip([(-101,1250),(101,1250)],3.,light(apron,1.55),17)
        strip([(-131,806),(131,806)],4.5,accent,19)
        for s in [-1,1]:
            C.disc(F(s*79,1243,21),8,4,brass)
            x=s*59
            panel([(879,x-53,x+53),(981,x-55,x+55),(1010,x-52,x+52)],light(apron,1.23),22)
            strip([(x-48,1003),(x+48,1003)],3.,light(apron,.64),28)
        circle_patch(0,1150,accent,'star' if id=='florist' else 'city',39)
        if id=='florist':
            for j in range(9):
                x=111*(j%3-1);z=844+(j//3)*55
                C.disc(F(x,z,28),6.,4.,trim,9)
            for s in [-1,1]:
                C.cord([(s*65,-25,1434),(s*111,82,1415),(s*15,120,1340)],22,trim,9,aspect=.65)
            C.ball(F(5,1348,17),(27,19,23),trim)
        else:
            for j in range(3):C.box(F(44-j*21,952,32),(8,9,92),metal,1,r=(0,-.064,0))
    elif id=='worker':
        for s in [-1,1]:
            strip([(s*101,1080),(s*90,1214),(s*93,1334),(s*93,1391)],24,trim,10)
            strip([(s*101,1080),(s*90,1214),(s*93,1334),(s*93,1391)],12,metal,19)
            pocket(s*105,994,105,105,light(coat,.72))
        for z in [1063,1129]:
            band(z,38,trim,9)
            band(z+11,17,metal,11)
        circle_patch(-61,1231,accent)
    elif id=='father':
        for s in [-1,1]:
            pocket(s*89,1199,111,136,light(coat,.82))
            pocket(s*98,974,112,94,coat)
        for i in range(5):shirt_button(-12,1290-i*89,brass)
        panel([(1280,-127,127),(1351,-112,112),(1394,-74,74)],sleeve)
        C.loft([(1376,83,81,4),(1414,89,82,11),(1449,80,76,16)],sleeve,24)
        # A messenger bag and the twin of Aqi's red luggage tag.
        strip([(-116,1384),(-103,1311),(-68,1248),(-20,1162),(74,1051),(158,915)],20,'79503a',23)
        strip([(-116,1384),(-103,1311),(-68,1248),(-20,1162),(74,1051),(158,915)],2.2,'ce9b69',32)
        C.tube([(-116,-63,1368),(-116,0,1411),F(-116,1384,23)],20,'79503a',9,aspect=.49)
        C.tube([(-116,-63,1368),(-72,-119,1287),(-22,-144,1148),(126,-86,927),(155,11,918)],20,'79503a',9,aspect=.49)
        C.box(F(-66,1245,33),(53,11,37),brass,5,r=(0,-.57,.19))
        C.box(F(-66,1245,39),(41,6,21),'694830',2,r=(0,-.57,.19))
        C.box((146,94,841),(130,128,191),'73513c',13,r=(0,.05,-.36))
        C.box((151,137,892),(137,63,89),'976942',10,r=(0,.05,-.36))
        C.box((128,170,854),(28,16,64),'ad3d3a',3,r=(0,.05,-.36))
        C.box((128,181,859),(19,8,32),white,2,r=(0,.05,-.36))
        C.box((131,187,861),(12,4,6),'ad3d3a',1,r=(0,.05,-.36))
    elif id=='xuyao':
        # folded collar, sleeve tape, stethoscope cable, left pocket and shop keys
        C.loft([(1367,91,81,14),(1394,91,80,11),(1434,78,76,11),(1443,81,77,11)],sleeve,24)
        C.loft([(1427,80,76,11),(1431,80,79,11),(1440,81,78,11)],trim,24)
        band(1020,32,sleeve,6)
        panel([(1265,-137,137),(1290,-150,150),(1344,-130,130),(1384,-97,97)],sleeve,4.3)
        strip([(-134,1266),(134,1266)],2.7,trim,9.)
        pocket(-76,1184,113,111,light(coat,.78),1)
        strip([(51,1070),(109,1084),(120,1114)],6.2,sleeve,10)
        strip([(51,1070),(109,1084),(120,1114)],2.1,trim,14)
        C.box(F(54,1070,15),(27,9,13),accent,2,r=(0,-.25,-.16))
        circle_patch(68,1210,accent,'wave',32)
        C.cord([(-71,45,1416),(-161,138,1230),(-161,146,1135),(-76,143,1226)],3.4,ink,steps=15)
        C.box(F(-74,1243,13),(41,23,42),ink,4,r=(0,.03,.2))
        for j in range(3):C.box(F(-74,1249-j*6,26),(30,6,3),metal,1,r=(0,.03,.2))
        beltbag(body,1,'b56635')
        for j in range(3):
            body.cord([(-112,98,975),(-111,156,866),(-82,141,843-j*16)],3.,metal,7)
            body.box((-82+j*14,139,830-j*12),(8,6,42),brass,1)
    elif id=='linran':
        # weather-service rescue jacket and the blue backpack from the schoolyard
        for z in [1101,1161]:band(z,21,trim,5)
        circle_patch(-69,1253,'f4daad','city',26)
        for s in [-1,1]:
            strip([(s*63,1013),(s*119,1082)],6.,light(coat,.52))
            strip([(s*63,1013),(s*119,1082)],2.8,white,12)
        straps('2a3b53')
        backpack('263951','aa5334')
        C.loft([(1356,93,93,7),(1381,96,99,5),(1403,85,94,4),(1430,86,80,3),(1440,81,81,4)],accent,24,.81,lambda p,a,i:(p.x,p.y,p.z+8*cos(3*a+i*.7)))
        C.cord([(63,62,1400),(127,76,1373),(194,0,1290)],18,trim,10,aspect=.5)
        # Stitched emergency service tab and two brass fasteners
        C.box(F(59,1255,10),(69,12,24),'353f54',2,r=(0,0,-.2))
        for j in range(4):
            C.box(F(39+j*13,1256,18),(8,4,12 if j%2 else 7),white,.6,r=(0,0,-.2))
    elif id=='aqi':
        band(742,32,trim,6)
        band(785,10,trim,6)
        straps('a9423a')
        backpack('ab3939','ce5b48')
        for s in [-1,1]:
            pocket(s*92,895,113,118,light(coat,.82))
            for i in range(4):shirt_button(s*26,1232-i*107,'874432')
        circle_patch(72,1191,accent,'star',27)
        C.tube([F(-81,962,13),F(-81,933,23),F(-78,899,25)],2.3,'a9423a',6)
        C.disc(F(-78,879,26),16.,5.,'ad3d3a',15)
        C.disc(F(-78,879,30),11.,4.,white,15)
        C.disc(F(-78,879,33),6.4,3.,coat,13)
    elif id=='zhou':
        for s in [-1,1]:
            strip([(s*12,1131),(s*75,1235),(s*140,1318)],14.,trim,8)
            strip([(s*23,1099),(s*75,1190),(s*145,1276)],6.,trim,7)
            strip([(s*29,989),(s*112,1088)],4.,'8e8aaa')
        band(955,18,accent,7)
        circle_patch(-75,1297,white,'wave',18)
        beltbag(body,-1,'43425f')
    elif id=='mother':
        band(839,48,trim,6)
        for s in [-1,1]:pocket(s*85,943,103,84,light(coat,.82))
        # Hood, knitted collar, quilted cotton swaddle; one grouped pose.
        C.loft([(1379,100,80,18),(1400,98,89,12),(1420,80,85,4),(1439,84,78,7)],trim,24)
        C.ball((6,191,1147),(236,106,103),accent,22,13,r=(.14,-.34,.04))
        C.ball((151,205,1211),(110,109,119),trim,22,13,r=(.22,-.31,0))
        C.ball((177,184,1257),(79,89,85),white,20,11)
        for j in [-1,0,1]:
            x=-105+65*j
            C.cord([(x,168,1206+21*j),(x+57,362,1207+24*j),(x+83,334,1038+28*j),(x+88,177,1016+14*j)],9.,white,10,steps=17)
        C.cord([(47,187,1278),(67,342,1288),(110,350,1074),(132,157,1096)],16.,light(trim,.89),10,steps=15)
def beltbag(C,s,c):
    p=V((s*166,68,886))
    C.box(p,(89,123,139),c,13,r=(0,-s*.08,-s*.57))
    C.box(p+V((s*8,12,38)),(93,121,51),light(c,.82),11,r=(0,-s*.08,-s*.57))
    C.box(p+V((s*37,56,10)),(29,12,59),ink,4,r=(0,-s*.08,-s*.57))
    C.box(p+V((s*40,60,12)),(32,12,22),metal,3,r=(0,-s*.08,-s*.57))
def backpack(c,patch):
    C=chest
    top=1324 if child else 1387
    low=987 if child else 950
    C.loft([(low,124,48,-155),(low+22,148,67,-159),(low+139,145,66,-162),(top-76,138,67,-154),
        (top-29,127,63,-143),(top,85,41,-141)],c,24,.54)
    C.box((0,-229,low+99),(242,67,160),light(c,1.35),16)
    C.box((0,-257,low+157),(235,29,43),patch,8)
    C.box((0,-271,low+143),(49,9,20),brass,2)
    C.box((0,-224,top-112),(72,14,51),patch,4)
    for j in range(4):C.box((-21+j*14,-232,top-109),(7,5,19-6*(j%2)),white,1)
    for s in [-1,1]:
        C.tube([(s*99,-179,low+12),(s*121,-240,low+78),(s*128,-229,top-69),(s*96,-181,top-20)],8.5,ink)
        C.box((s*127,-228,low+211),(23,15,44),brass,3)
    C.cord([(-61,-144,top-16),(-59,-143,top+63),(59,-143,top+63),(61,-144,top-16)],11.,patch)
def legs():
    for s,label in [(-1,'L'),(1,'R')]:
        w=build**.76
        hx=s*85*build
        kx=s*(96 if runner else (104 if man else 92))
        ky=15 if runner else 16+s*22
        ax=s*(106 if runner else (127 if man else 101))
        ay=-16 if runner else (-11+43*s)
        leg=Part(label+'Hip',(hx,-2,864),body) if runner else body
        shin=Part(label+'Knee',(kx,ky,486),leg) if runner else body
        foot=Part(label+'Ankle',(ax,ay,103),shin) if runner else body
        def fold(p,a,i):
            k=1.59*sin(a*9+p.z*.011)+2.6*sin(a*4-p.z*.045)+1.74*cos(8*a+p.z*.025)
            if p.z>740 or p.z<245 or 419<p.z<530:k+=2.0*sin(3*a+p.z*.079)
            return (p.x+cos(a)*k,p.y+sin(a)*k,p.z+sin(2*a+.31*i)*3.6)
        def cut(seq,part):
            p=[]
            for z,x,y,dx,dy in seq:
                p.append((z,x*w,y*w,dy,dx))
            part.loft(p,lambda v,i,j:light(pants,.95+.05*cos(j*1.6+i*.38)),20,.91,fold)
        cut([(425,31,35,kx,ky+1),(442,51,56,kx,ky+3),(468,62,68,kx,ky),(485,65,76,kx,ky),
          (524,63,78,kx,ky-6),(549,68,80,kx,ky-7),(607,70,86,mix(kx,hx,.3),ky*.75),
          (693,79,92,mix(kx,hx,.66),ky*.47),(745,82,99,mix(kx,hx,.88),ky*.2),
          (785,87,108,hx,-2),(828,88,112,hx,1),(871,86,109,hx,0),(901,70,95,hx,-2),(919,53,68,hx,-2)],leg)
        cut([(91,41,51,ax,ay),(123,49,56,ax,ay),(149,57,62,ax,ay),(161,51,59,ax,ay),
            (194,56,66,ax,ay-3),(209,53,60,ax,ay),(281,58,71,mix(ax,kx,.4),mix(ay,ky,.4)-8),
            (345,66,73,mix(ax,kx,.65),mix(ay,ky,.61)-9),(396,61,72,mix(ax,kx,.81),mix(ay,ky,.8)-6),
            (421,67,73,kx,ky-9),(442,60,70,kx,ky-9),(456,60,72,kx,ky-6),
            (499,65,72,kx,ky),(520,54,61,kx,ky),(545,24,32,kx,ky)],shin)
        dark=light(pants,.54); edge=light(pants,1.39)
        leg.cord([(hx+s*83*w,8,844),(hx+s*87*w,ky*.43,726),(kx+s*72*w,ky,602),(kx+s*64*w,ky,486)],2.1,edge,6)
        if id in ['xuyao','worker','zhou','linran','father']:
            # accordion cargo pocket, overstitched thigh bands and knee patches
            x=mix(hx,kx,.47)+s*70*w
            leg.box((x,ky*.57+14,668),(51,136,158),light(pants,1.14),9,r=(0,-s*.061,s*.18))
            leg.box((x+s*6,ky*.57+17,722),(54,141,48),dark,7,r=(0,-s*.061,s*.18))
            leg.box((x+s*28,ky*.57+12,707),(15,26,54),accent if s<0 else ink,3,r=(0,-s*.061,s*.18))
            leg.box((x+s*15,ky*.57+69,685),(21,24,34),metal,3,r=(0,-s*.061,s*.18))
            leg.loft([(559,70*w,83*w,ky-7,kx),(569,71*w,84*w,ky-7,kx),(587,71*w,86*w,ky-6,kx)],dark,19)
            if id in ['worker','zhou','xuyao']:
                shin.ball((kx,ky+57,479),(57,27,70),dark,16,9,curve=.77)
                shin.ball((kx,ky+75,482),(48,16,57),light(pants,.86),16,8,curve=.68)
                for h in range(3):shin.box((kx,ky+92,470+h*14),(54,4,5),edge,1)
        if id in ['worker','zhou','aqi','linran']:
            for z in [231,269] if id=='worker' else [220]:
                shin.loft([(z,58*w,67*w,ay*.76+ky*.24,ax),(z+17,58*w,68*w,ay*.76+ky*.24,ax)],trim,20)
        # Shoes: pitched padded tongues, laces, heel tab, sculpted two-tone toe and sole
        shift=-s*(.044 if runner else .123)
        M=Euler((0,0,shift)).to_matrix()
        def point(x,y,z):return V((ax,ay,0))+M@V((x,y,z))
        def boot(rows,c,curve=.81):
            def last(p,a,i):return p.x*(1+.08*sin(a)),p.y,p.z
            foot.loft(rows,c,22,curve,last,(0,0,shift),(ax,ay,0))
        sole=white if id in ['linran','xuyao','aqi','mother','zhou'] else '201f24'
        boot([(0,47,116,44),(6,53,127,46),(15,55,129,47),(29,54,129,47),(33,51,124,46)],sole)
        boot([(27,54,128,47),(35,55,129,47),(52,53,126,46),(69,50,115,36),(81,48,91,14),(105,45,74,1),(130,46,61,-6),(148,46,60,-6)],shoe)
        boot([(19,55,128,47),(26,56,130,47)],light(sole,.76))
        boot([(110,46,62,-5),(119,49,64,-6),(136,49,63,-6)],light(shoe,.76))
        if child or id=='worker':
            boot([(106,49,64,-7),(162,60,72,-3),(224,64,74,2),(246,65,75,3)],shoe)
            boot([(236,67,78,3),(250,68,78,3)],trim)
            foot.box(point(0,-71,221),(21,10,61),accent,2,r=(0,0,shift))
        else:
            foot.box(point(0,78,92),(56,89,12),light(shoe,1.28),4,r=(-.47,0,shift))
            for j in range(4):
                y=51+17*j
                h=115-9*j
                foot.tube([point(-36,y,h-10),point(0,y+3,h),point(36,y,h-10)],2.9,sole if runner or id=='xuyao' else light(shoe,.57),7)
            foot.box(point(0,-66,110),(23,10,58),accent if runner else light(shoe,.62),3,r=(0,0,shift))
            for k in (-1,1):
                foot.tube([point(k*49,-12,54),point(k*52,13,41),point(k*53,76,58)],4.8,accent if runner else edge,7)
def arms():
    for s,label in [(-1,'L'),(1,'R')]:
        C=chest
        # The arm carrying a prop stays rooted; the other has a greeting hinge.
        carry=s<0 and id in ['xuyao','aqi','gubo','boss','florist','shenheng']
        cradle=id=='mother'
        shoulder_z=1347 if not child else 1318
        S=V((s*shoulder,lean*.57-2,shoulder_z))
        E=V((s*(shoulder+42),3+(40 if carry else 0)+lean*.69,1085 if not child else 1060))
        W=V((s*(shoulder+42),76+lean*.35,836 if not child else 818))
        if not runner and not carry:
            W.y+=(-22 if s<0 else 11)
            E.y+=s*11.
        if runner:
            E.y=2;W.y=44;W.x+=12*s
        elif carry:
            px,pz={'shenheng':(268,1089),'aqi':(160,1101),'gubo':(209,1071),'boss':(141,1084),'xuyao':(176,1109),'florist':(180,1107)}[id]
            W=V((s*px,259+lean*.82,pz))
        elif cradle:
            E=V((s*209,59,1114 if s>0 else 1028))
            W=V((s*69,277,1120 if s>0 else 1055))
        elif id in ['gubo','father','boss']:
            W.z=842;W.y=120 if s>0 else 68
        upper=Part(label+'Arm',S,chest) if runner else chest
        lower=Part('Gesture' if s>0 else 'LForearm',E,upper) if runner or (s>0 and not cradle) else upper
        # Technical outer sleeve with slight compression ripples towards elbow and cuffs.
        size=(.935 if id in ['shenheng','linran','zhou'] else 1.)*build**.5
        def tapered(part,a,b,seq,c):
            centers=[mix(a,b,u) for u,r in seq]
            part.tube(centers,[r*size for u,r in seq],c,16,1.12)
        def along(part,a,b,u,v,r,c):
            tapered(part,a,b,[(u,r-1),(u+.009,r),(v-.009,r),(v,r-1)],c)
        tapered(upper,S,E,[(-.223,18),(-.184,46),(-.10,63),(.046,68),(.213,64),(.369,59),
          (.573,57),(.738,52),(.812,55),(.886,51),(.962,58),(1.026,52),(1.127,40),(1.18,12)],sleeve)
        tapered(lower,E,W,[(-.156,22),(-.105,44),(.02,54),(.128,57),(.189,53),(.291,54),
         (.469,53),(.586,49),(.641,52),(.696,45),(.782,46),(.824,42),(.928,44),(.97,39),(1.017,33)],sleeve)
        along(lower,E,W,.826,1.012,45,light(sleeve,.74))
        if id in ['worker','zhou','linran','gubo','xuyao','aqi','boss']:
            along(upper,S,E,.315,.442,64,trim)
            if id in ['worker','linran','gubo']:along(upper,S,E,.474,.513,61,trim)
            along(lower,E,W,.746,.797,49,trim)
        if id in ['xuyao','linran','worker','zhou']:
            # department seal
            p=mix(S,E,.24)+V((s*57*size,17,0))
            upper.box(p,(19,72,61),light(sleeve,.47),6,r=(0,-.13*s,.26*s))
            for j in [-1,0,1]:
                upper.box(p+V((s*9,j*13,0)),(7,7,37-8*abs(j)),accent,1.4,r=(0,-.13*s,.26*s))
        if id in ['shenheng','father','gubo']:
            for j in range(3):lower.ball(mix(E,W,.78+j*.065)+V((s*43,6,0)),(4.6,6.1,6.1),brass if old else ink,8,5)
        if s>0 and id in ['xuyao','zhou','father','worker']:
            along(lower,E,W,.879,.961,46,ink)
            lower.box(mix(E,W,.913)+V((42,11,0)),(15,42,39),metal,4,r=(0,0,.18))
            lower.box(mix(E,W,.913)+V((49,12,0)),(11,31,29),ink,3,r=(0,0,.18))
            lower.box(mix(E,W,.913)+V((55,12,0)),(3,22,7),trim,1,r=(0,0,.18))
        glove=id in ['worker','zhou']
        color=ink if glove else skin
        # Palm, four flexed fingers with two phalanges and abducted thumb.
        if carry:
            prop(lower,W)
        elif cradle:
            lower.ball(W,(48,26,37),skin,13,8)
            for j in range(4):
                lower.tube([W+V((-s*12,9,24-j*15)),W+V((-s*60,13,27-j*15)),W+V((-s*85,-1,32-j*15))],[11,9,6],skin)
        else:
            lower.loft([(-84,15,31,1),(-70,23,38,4),(-41,25,41,5),(-14,25,31,0),(14,22,28,-3)],color,14,.82,center=W)
            for j,ll in enumerate([54,64,69,61]):
                y=-25+18*j;d=5 if glove else 0
                lower.tube([W+V((s*4,y,-64)),W+V((s*4,y,-87)),W+V((s*-4,y-3,-74-ll*.66)),
                    W+V((-s*17,y-8,-68-ll)),W+V((-s*22,y-10,-66-ll))],[10+d*.3,10,9,8,5],color,8)
                if j==3 and not glove:
                    lower.ball(W+V((-s*14,y+1,-61-ll)),(4,2.6,6),tint(skin,white,.25),7,4)
            lower.tube([W+V((-s*5,17,-16)),W+V((-s*12,37,-41)),W+V((-s*20,47,-68)),W+V((-s*25,44,-85))],[14,13,11,7],color,9)
            if glove:
                lower.box(W+V((s*25,4,-51)),(9,51,28),light(pants,1.33),4)
def prop(C,W):
    def pt(x,y,z):return W+V((x,y,z))
    C.ball(pt(8,34,3),(34,46,28),skin,15,10)
    # palm bends around the lower edge of each held object
    if id in ['xuyao','aqi','florist','gubo','shenheng']:
        for j in range(4):
            z=-21+15*j
            C.tube([pt(-15,39,z),pt(-18,72,z+2),pt(-9,90,z+3),pt(14,93,z+2),pt(19,89,z+3)],[10,9,9,8,5],skin)
            C.ball(pt(11,100,z+2),(6.1,2.1,4.1),tint(skin,white,.27),8,5)
        C.tube([pt(15,29,1),pt(41,39,20),pt(42,65,28),pt(32,77,30)],[14,13,11,7],skin)
    else:
        for j in range(4):
            x=-25+17*j
            C.tube([pt(x,36,0),pt(x+6,86,3),pt(x+12,105,11)],[11,10,6],skin)
    if id=='xuyao':
        # portable field recorder: capsules, VU meter, record button, LCD bars, lanyard
        C.box(pt(23,69,41),(86,44,173),ink,7,r=(.0,.09,0.))
        C.box(pt(28,92,86),(61,6,53),metal,4)
        C.box(pt(28,96,86),(53,4,44),'244755',2)
        for j,h in enumerate([6,14,24,16,29,21,32,14,18,11]):
            C.box(pt(6+j*5,99,69+h*.5),(3.6,2,h),trim if h<27 else accent,.3)
        C.disc(pt(34,95,37),15,8,metal)
        C.disc(pt(34,100,37),11,5,'d14930')
        C.box(pt(62,68,91),(14,30,19),accent,3)
        for j in [-1,1]:
            C.tube([pt(27+21*j,70,118),pt(27+21*j,70,143),pt(27-j*12,70,157)],10.,metal,10)
            C.ball(pt(28-j*11,72,161),(19,19,20),'50505a')
        C.cord([pt(32,57,-31),pt(58,103,-201),pt(-31,91,-159),pt(15,54,-40)],3.,ink,6,steps=13)
    elif id=='aqi':
        # 6.2: pass the letter to Lin Du without hiding the hand or
        # chest. Keep the envelope at the wrist pivot on its own layer.
        C=Part('Envelope',W,C)
        C.box(pt(58,68,32),(175,9,115),white,2)
        C.tube([pt(-29,74,84),pt(58,74,23),pt(145,74,84)],1.8,'c5a581',6)
        C.tube([pt(-29,74,-22),pt(27,74,36)],1.1,'c5a581',6)
        C.tube([pt(145,74,-22),pt(86,74,36)],1.1,'c5a581',6)
        C.disc(pt(58,76,24),13,4.2,accent)
        C.disc(pt(58,79,24),8,3,brass)
        for j in range(3):
            C.box(pt(26+j*14,79,63),(9,3,15-j*4),'865946',.85,r=(0,.13*j,0))
        C.tube([pt(95,82,17),pt(95,82,35),pt(111,82,49),pt(127,82,35),pt(127,82,17),pt(95,82,17)],1.5,'c4703b',6)
        C.box(pt(111,82,23),(6,3,12),'c4703b',.6)
        C.box(pt(115,75,65),(21,4,28),trim,1)
        C.box(pt(115,77,65),(18,3,24),coat,1)
    elif id=='gubo':
        # Analogue set: tuning rail, scale ticks, speaker cloth, leather carrying handle.
        C.box(pt(60,63,53),(204,51,149),'785344',12)
        C.box(pt(60,91,55),(186,11,133),ink,8)
        C.box(pt(60,96,90),(168,9,35),accent,5)
        C.box(pt(60,101,90),(159,5,28),'bd9564',4)
        for j in range(19):C.box(pt(-8+j*7.5,104,95),(2.4,3,11 if j%4 else 19),ink,.5)
        C.box(pt(81,105,89),(4.,4,25),'e5472b',.5)
        for j in range(9):C.box(pt(38,101,4+j*7),(109,5,3.7),'897361',.7)
        for j in range(2):
            C.disc(pt(121,104,15+j*36),16,13,metal)
            C.disc(pt(121,111,15+j*36),12,7,ink)
        C.tube([pt(-8,63,120),pt(-8,63,172),pt(126,63,172),pt(126,63,120)],7.5,ink,9)
    elif id=='shenheng':
        c='4d5964'
        C.box(pt(81,64,38),(221,27,272),c,5)
        C.box(pt(82,79,39),(211,12,257),'ede4d3',3)
        C.box(pt(82,87,153),(91,8,29),metal,3)
        C.box(pt(81,90,147),(61,4,8),ink,1)
        # Contents are abstract at gameplay scale: agency glyph, redaction bars, ruled signature block.
        C.box(pt(42,87,106),(87,4,8),c,.8)
        C.box(pt(139,87,108),(35,4,10),accent,1)
        for j in range(8):
            C.box(pt(16,87,82-j*12),(29,4,3),c,.6)
            ll=[91,73,84,60,101,67,90,43][j]
            C.box(pt(46+ll*.5,87,82-j*12),(ll,4,3.5),ink,.6)
        C.tube([pt(x,87,z) for x,z in [(1,-47),(19,-29),(14,-49),(31,-37),(25,-53),(50,-42),(78,-41)]],1.1,c,6)
        C.box(pt(50,87,-59),(102,4,2),c,.3)
        C.disc(pt(142,88,-42),21,4,'904434')
        C.disc(pt(142,91,-42),17,4,'dbcab8')
    elif id=='florist':
        for j in range(7):
            a=T*j/7
            p=pt(13+64*cos(a),58+48*sin(a),163+27*sin(a*3.))
            C.tube([pt(10-24*cos(a),68,-86),pt(11,64,0),p],3.5,'497654',7)
            C.ball(mix(pt(11,64,0),p,.59)+V((19*cos(a),13*sin(a),0)),(18,10,53),'5c8a51',12,7,(0,.72,a))
            for k in range(6):
                t=T*k/6
                C.ball(p+V((17*cos(t),7*sin(t),16*sin(t))),(12,14,16),white,10,6,r=(0,.33,t))
            C.ball(p+V((0,11,0)),(9,12,10),'e9b556',10,6)
    elif id=='boss':
        C.box(pt(64,55,32),(257,145,14),'644433',5)
        for j in range(2):
            x=-2+125*j
            C.loft([(39,43,43),(45,45,45),(149,52,52),(152,54,54)],white,20,center=pt(x,55,0))
            C.loft([(62,47,47),(106,51,51)],trim,20,center=pt(x,55,0))
            C.loft([(149,55,55),(158,55,55),(161,50,50)],'ead8ac',20,center=pt(x,55,0))
            C.disc(pt(x,105,86),14,4,accent)
            C.tube([pt(x+7,60,151),pt(x+17+7*j,60,224)],4.7,trim,8)
if __name__=='__main__':
    args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for index,(id,c) in enumerate(DATA.items()):
        if args and id not in args:continue
        random.seed(400+index)
        height,build,fw,jaw,skin,hair,iris,coat,trim,pants,shoe,accent=c
        scale=height/1700.
        man=id in ['worker','boss','gubo','zhou','shenheng','father']
        child=id=='aqi';old=id in ['gubo','florist'];runner=id in ['zhou','linran']
        lean=37 if old else (11 if id in ['mother','worker','xuyao'] else 0)
        cast=[]
        collection=bpy.data.collections.new('YH %02d | '%(index+1)+id)
        bpy.context.scene.collection.children.link(collection)
        body=Part('Base');chest=Part('Chest',(0,0,947),body)
        face()
        torso();legs();arms()
        bake_cast()
    if not args:
        for area in bpy.context.screen.areas:
            if area.type=='VIEW_3D':
                area.spaces.active.shading.color_type='VERTEX'
                area.spaces.active.region_3d.view_location=(0,0,.9)
                area.spaces.active.region_3d.view_distance=6.8
                area.spaces.active.region_3d.view_rotation=Euler((pi/2,0,pi)).to_quaternion()
        bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'Yanhui_Ensemble.blend'),compress=True)
