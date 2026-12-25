"""ROOFLINE / 昼燕·归潮 / R03-4 articulated gliding suit
Blender 4.3: blender -b --factory-startup --python swallow.py
Seven real pivots with separate tip and air-brake hinges. Metres after export;
design coordinates in millimetres, +Y up. Derived from our R-03 cut library.
"""
import math, sys
from pathlib import Path
from math import sin, cos, pi, tau, atan2
import bpy, bmesh
from mathutils import Vector, Matrix

SRC = Path(__file__).resolve().parent
ROOT = SRC.parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
style='swallow'
bpy.context.scene.name='Lin Du - '+style
bpy.context.scene.unit_settings.system='METRIC'
lib={}
def material(name, code, color, rough=.75, metal=0):
    # Prefix is a stable shader panel ID, not an object-order dependency.
    m=bpy.data.materials.new('P%02d_%s'%(code,name))
    def linear(v):
        x=v/255
        return x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4
    rgb=[linear(int(color[i:i+2],16)) for i in (0,2,4)]
    m.use_nodes=True
    m.diffuse_color=(*rgb,1)
    m.roughness=rough
    m.metallic=metal
    bs=m.node_tree.nodes['Principled BSDF']
    bs.inputs['Base Color'].default_value=(*rgb,1)
    bs.inputs['Metallic'].default_value=metal
    bs.inputs['Roughness'].default_value=rough
    lib[name]=m

def g2b(x):
    return Vector((x[0]*.001,-x[2]*.001,x[1]*.001))
def powr(v,a):
    return math.copysign(abs(v)**a,v)
def axis(a,b):
    return (Vector(b)-Vector(a)).normalized()
def normal_of(p,q,r):
    return (Vector(q)-Vector(p)).cross(Vector(r)-Vector(p)).normalized()
class Cut:
    def __init__(self,name,parent,at):
        self.name=name; self.parent=parent; self.at=at
        self.verts=[]; self.faces=[]; self.fm=[]; self.uv=[]; self.smooth=[]
    def part(self,verts,faces,color,smooth=False,uvs=None):
        off=len(self.verts)
        self.verts.extend(g2b(v) for v in verts)
        for i,f in enumerate(faces):
            self.faces.append(tuple(j+off for j in f))
            self.fm.append(color[i] if type(color)==list else color)
            self.smooth.append(smooth)
            self.uv.extend(uvs[i] if uvs is not None else
                [(self.verts[off+j][0]*3.7 + self.verts[off+j][1]*.81,self.verts[off+j][2]*3.9+self.verts[off+j][1]*2.7) for j in f])
    def wrap(self,rows,cols,mat,smooth=True,caps=True):
        faces=[]; materials=[]; uv=[]
        for k in range(len(rows)-1):
            for j in range(cols):
                a=k*cols+j; b=k*cols+(j+1)%cols
                faces.append([a,a+cols,b+cols,b])
                materials.append(mat(k,j) if callable(mat) else mat)
                u=j/cols; v=k/(len(rows)-1)
                u1=(j+1)/cols; v1=(k+1)/(len(rows)-1)
                uv.append([(u,v),(u,v1),(u1,v1),(u1,v)])
        if caps:
            faces += [list(range(cols)),list(reversed(range((len(rows)-1)*cols,len(rows)*cols)))]
            materials += [materials[0],materials[-1]]
            for d in [1,-1]:
                uv.append([(.5+.5*sin(j*tau/cols),.5+.5*cos(j*tau/cols)) for j in (range(cols) if d>0 else reversed(range(cols)))])
        self.part([v for row in rows for v in row],faces,materials,smooth,uv)
    def profile(self,rows,mat,segments=16,ex=.88,warp=None,pos=(0,0,0)):
        # row: y, half-width, half-depth, forward offset[, lateral offset]
        shell=[]
        for k,row in enumerate(rows):
            y,rx,rz,z,*xx=row
            points=[]
            for j in range(segments):
                ang=j*tau/segments
                x=powr(sin(ang),ex)*rx+(xx[0] if xx else 0.)
                zz=-powr(cos(ang),ex)*rz+z
                p=(x,y,zz)
                if warp:p=warp(k,ang,*p)
                points.append(Vector(p)+Vector(pos))
            shell.append(points)
        self.wrap(shell,segments,mat)
    def tube(self,pts,rad,mat,sides=6):
        rings=[]
        for i,p in enumerate(pts):
            tangent=axis(pts[max(0,i-1)],pts[min(i+1,len(pts)-1)])
            if i==0:
                guess=Vector((0,1,0)) if abs(tangent.y)<.88 else Vector((0,0,1))
                left=tangent.cross(guess).normalized()
            else:
                left=(left-left.dot(tangent)*tangent).normalized()
            down=tangent.cross(left).normalized()
            r=rad[i] if type(rad)==list else rad
            rings.append([Vector(p)+r*(left*cos(tau*k/sides)-down*sin(tau*k/sides)) for k in range(sides)])
        self.wrap(rings,sides,mat)
    def block(self,p,size,mat,rot=(0,0,0)):
        from mathutils import Euler
        transform=Euler(rot).to_matrix()
        pts=[Vector(p)+transform@Vector((x*size[0]/2,y*size[1]/2,z*size[2]/2))
             for y in (-1,1) for x,z in ((-1,-1),(1,-1),(1,1),(-1,1))]
        self.wrap([pts[:4],pts[4:]],4,mat,False)
    def band(self,pts,width,deep,mat,n=(0,0,1)):
        rings=[]
        for i,p in enumerate(pts):
            tangent=axis(pts[max(0,i-1)],pts[min(i+1,len(pts)-1)])
            left=tangent.cross(Vector(n)).normalized()
            up=left.cross(tangent).normalized()
            r=width[i] if type(width)==list else width
            rings.append([Vector(p)+left*(s*r/2)+up*(v*deep/2) for s,v in ((-1,-1),(1,-1),(1,1),(-1,1))])
        self.wrap(rings,4,mat,False)
    def panel(self,poly,normal,mat,deep=2.5):
        # Low, shaped sewn-on applique, optional depth.
        n=Vector(normal).normalized()
        if normal_of(*poly[:3]).dot(n)<0: poly=poly[::-1]
        p=[Vector(x) for x in poly]
        V=p+[x-n*deep for x in p]
        l=len(poly)
        F=[list(range(l)),list(reversed(range(l,l*2)))]
        for j in range(l):
            i=(j+1)%l
            F.append([j,j+l,i+l,i])
        self.part(V,F,mat,False)
    def bake(self,collection,bones):
        data=bpy.data.meshes.new(self.name+'_TPL')
        data.from_pydata(self.verts,[],self.faces)
        mats=list(dict.fromkeys(self.fm))
        for m in mats: data.materials.append(lib[m])
        uv=data.uv_layers.new(name='Cut')
        for p,f,s in zip(data.polygons,self.fm,self.smooth):
            p.material_index=mats.index(f)
            p.use_smooth=s
        for i,t in enumerate(self.uv):
            uv.data[i].uv=t
        # Keep laminated foil edges crisp, cloth panel edges blended.
        bm=bmesh.new(); bm.from_mesh(data)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        for e in bm.edges:
            if e.calc_face_angle(0)>1.05:e.smooth=False
        bm.to_mesh(data);bm.free();data.update()
        o=bpy.data.objects.new(self.name,data);collection.objects.link(o)
        if self.parent: o.parent=bones[self.parent]
        o.location=g2b(self.at);o['mount']=self.name
        bones[self.name]=o
        return sum(len(x)-2 for x in self.faces)

parts=[]
def pivot(name,parent,at):
    p=Cut(name,parent,at);parts.append(p);return p
def seg(arm,center,rad,w,h,material,n=12,axis=(1,0,0)):
    d=Vector(axis).normalized();p=Vector(center)
    arm.tube([p-d*w*.5,p-d*w*.37,p+d*w*.37,p+d*w*.5],[rad-h,rad,rad,rad-h],material,n)
def loop(part,p,a,b,rx,ry,width,mat,n=28,ns=6):
    p=Vector(p);a=Vector(a);b=Vector(b)
    part.tube([p+a*(rx*cos(tau*j/n))+b*(ry*sin(tau*j/n)) for j in range(n+1)],width,mat,ns)
def wire(part,pts,rad=2.1,mat='Piping',n=6):
    part.tube(pts,rad,mat,n)
material('Copper',1,'D9975A',.43,.53)
material('Wire',2,'F4BA80',.45,.35)
material('Clip',3,'233E46',.36,.48)
material('Signal',4,'F84E20',.64)
material('Brass',5,'E3AA5D',.32,.69)
material('Ripstop',6,'F9EBC6',.73)
material('Vent',7,'109998',.63)
material('Yarn',8,'E7BC4E',.68)
material('Edge',9,'79603B',.69)
material('Stripe',10,'F3EDE0',.62)
material('Tint',11,'B8482B',.67)
material('Carbon',12,'132937',.64)
material('EL',13,'9BFDD8',.28,.22)
material('Socket',14,'0E2537',.42,.63)
material('Line',15,'E8A464',.37,.46)
mount=pivot('Harness',None,(0,0,0))
mount.profile([(-137,44,30,-20),(-123,57,37,-13),(-78,67,32,-9),(-40,73,39,-8),(6,90,39,-9),(36,65,37,-7),
              (48,30,30,-9)],lambda k,j:'Carbon' if k in (0,3,5) else 'Clip',18,.65)
mount.tube([(-118,-6,0),(-99,1,0),(-67,-5,0),(0,-6,7),(67,-5,0),(99,1,0),(118,-6,0)],
    [16,21,15,19,15,21,16],'Brass',16)
for s in [-1,1]:
    mount.tube([(s*22,-115,-4),(s*52,-76,0),(s*94,-2,1)],[9,14,11],'Clip',12)
    mount.band([(s*24,-111,23),(s*38,-75,29),(s*41,-52,31)],12,6,'Signal')
for r,width,mat,z in [(35,11,'Carbon',31),(29,12,'Brass',38),(20,11,'Clip',46),(10,11,'Yarn',53)]:
    seg(mount,(0,-15,z),r,width,3,mat,24,(0,0,1))
def camber(t,u):
    return 53*sin(u*pi)*(1-.48*t)+18*sin(t*pi*.8)-51*u+93*t*t
# Airfoil stations: root-to-tip distance, leading edge, chord.
stations=[(0,33,247),(141,-32,406),(302,-84,569),(462,-89,619),(626,-67,592),
      (804,-5,548),(953,83,510),(1091,180,473),(1187,270,403),(1299,390,314),
      (1399,534,203),(1485,666,112),(1519,736,39)]
for s,side in [(-1,'Port'),(1,'Starboard')]:
    wing=pivot(side,'Harness',(s*105,0,5))
    def vertex(i,u,d=0):
        l,z,h=stations[i]
        return Vector((s*l,camber(i/12,u)+d,z+h*u))
    # Each chamber is a curved, closed foil, several meters across but
    # only a few millimeters at the cut trailing edge.
    for i in range(12):
        rows=[]
        for v in [0,.23,.5,.77,1]:
            ring=[]
            for j in range(24):
                u=(1-cos(tau*j/24))/2
                p=vertex(i,u).lerp(vertex(i+1,u),v)
                p.y+=(7+sin(pi*v)*8)*sin(tau*j/24)
                ring.append(p)
            rows.append(ring)
        def color(k,j):
            if i==11:return 'Signal'
            if j in (0,1,22,23):return 'Clip' if i<8 else 'Signal'
            if j in (2,21):return 'Yarn'
            if j in (10,11,12,13):return 'Tint' if i<8 else 'Carbon'
            if i==6:return 'Signal' if k==0 else 'Stripe'
            if i>=7:return 'Vent' if i<10 else 'Yarn'
            if i==0:return 'Vent'
            return 'Ripstop' if j in range(3,10) else 'Stripe'
        wing.wrap(rows,24,color)
    for i in range(0,12):
        chord=[vertex(i,j/12,10*sin(pi*j/12))for j in range(13)]
        wire(wing,chord,3.4,'Edge',6)
        wire(wing,[vertex(i,0,3),vertex(i,.10,21),vertex(i,.14,24)],4,'Carbon')
    wire(wing,[vertex(i,0,4)for i in range(13)],[19,22,22,22,19,17,15,13,12,9,8,6,3],'Carbon',12)
    wire(wing,[vertex(i,1)for i in range(13)],4,'Copper')
    wire(wing,[vertex(i,.63,16) for i in range(9)],6,'Clip',8)
    wire(wing,[(s*5,0,5),vertex(2,.33,29),vertex(4,.48,29),vertex(7,.63,29)],[13,11,9,6],'Clip',10)
    wire(wing,[(s*4,-63,0),vertex(2,.23,-25),vertex(5,.2,-11)],[9,7,5],'Brass',10)
    for i in [0,2,5,8]:
        seg(wing,vertex(i,0,14),25-i,34,4,'Brass',14,(0,1,0))
        seg(wing,vertex(i,0,34),18-i,15,2,'Clip',10,(0,1,0))
    # Chordwise signal traces sit slightly proud of the layered foil.
    wire(wing,[vertex(i,.43,20) for i in range(1,10)],2.95,"EL",6)
    wire(wing,[vertex(i,.075,19) for i in range(3,12)],2.9,"Line",6)
    for i in (2,5,8):
        for m in range(2):
            wire(wing,[vertex(i,.14+m*.10,20),vertex(i,.18+m*.10,20)],3.3,'EL')
    # The segmented feathers pivot on a separate mechanical plain bearing.
    hinge = Vector((s*620,-19,561))
    brake = pivot(side+'Brake',side,hinge)
    for i in (1,3,5,7,9):
        pt=vertex(i,.96,-8)
        seg(wing,pt,10,28,3,'Socket',10)
        seg(wing,pt,11,9,2,'Line',10)
    # Scalloped trailing vanes, laid in overlapping copper-edged fans.
    for i in range(1,11):
        u=vertex(i,.82)-hinge;v=vertex(i+1,.82)-hinge
        a=vertex(i,1)-hinge;b=vertex(i+1,1)-hinge
        h=136-5*i
        end=(a+b)*.5+Vector((s*(i*6+28),-38,h))
        brake.panel([u+Vector((0,6,0)),v+Vector((0,5,0)),b+Vector((s*39,-19,h*.64)),end,a+Vector((s*21,-20,h*.56))],
            (0,1,.1),'Tint' if i%3==0 else 'Signal',5)
        wire(brake,[u+Vector((0,15,0)),a+Vector((0,10,0)),end],3.6,'Clip')
    # The double chevron on the messenger bag repeats at scale.
    for row in (0,1):
        pts=[vertex(i,u,24) for i,u in [(2,.25+.24*row),(3,.51+.24*row),(4,.27+.24*row),(5,.12+.24*row)]]
        wing.band(pts,[17,32,23,5],3,'Vent' if row else 'Tint',(0,1,0))

    # Feathered tip with carbon socket, locator and embossed identification.
    hub=Vector((s*1399,99.656,605.05))
    tip=pivot(side+'Tip',side,hub)
    def wingtip(table):
        return [Vector((s*a,b,c)) for a,b,c in table]
    skin=wingtip([(0,0,0),(75,46,61),(171,135,166),(230,132,222),(186,75,205),(98,8,122),(32,-5,54)])
    tip.panel(skin,(.32*s,.54,-.78),'Carbon',7)
    tip.panel(wingtip([(28,11,23),(154,117,144),(202,120,192),(97,51,80)]),(.36*s,.53,-.76),'Vent',3)
    wire(tip,wingtip([(0,2,0),(75,50,61),(171,137,166),(230,135,222)]),5,'EL',8)
    wire(tip,wingtip([(40,-2,55),(98,10,122),(186,77,205),(230,135,222)]),4.5,'Line',8)
    seg(wing,hub,13,32,4,'Socket',16,(0,0,1))
    seg(wing,hub,7.5,40,3,'Brass',12,(0,0,1))
    for stripe in range(3):
        a=50+stripe*23
        wire(tip,wingtip([(a, a*.70, a*.84-6),(a+16, a*.70+8,a*.84+6)]),3.5,'Signal')
collection=bpy.data.collections.new('ROOFLINE / Day Swallow / R03-4')
bpy.context.scene.collection.children.link(collection)
bones={}
print('TRIANGLES:',sum(p.bake(collection,bones) for p in parts))
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.shading.color_type='MATERIAL'
        area.spaces.active.region_3d.view_location=(0,.2,0)
        area.spaces.active.region_3d.view_distance=3.1
bpy.ops.wm.save_as_mainfile(filepath=str(SRC/(style+'.blend')),compress=True)
bpy.ops.export_scene.gltf(filepath=str(ROOT/(style+'.glb')), export_format='GLB',export_image_format='NONE',
    export_animations=False,export_normals=True,export_texcoords=True,export_tangents=False,
    export_yup=True,export_materials='EXPORT',export_extras=False,export_apply=False,
    export_copyright='ROOFLINE / Day Swallow / R03-4')
