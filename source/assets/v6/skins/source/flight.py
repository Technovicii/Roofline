"""WIND-CARVED  /  Type R-03 collapsible flight wing & grapnel.
Open in stock Blender 4.3: blender -b --factory-startup --python flight.py -- wings
Use 'cable' instead of 'wings' to produce the 1m tether along game -Z.
Original geometry; dimensions in millimeters. Uses the same local Y-up
cut pattern helpers as windcarved.py. No external art or plug-ins.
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
style=sys.argv[-1] if '--' in sys.argv else 'wings'
assert style in ('wings','cable')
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
material('Ripstop',6,'E1D9BA',.73)
material('Vent',7,'398A93',.63)
material('Yarn',8,'E7BC4E',.68)
material('Edge',9,'79603B',.69)
material('Stripe',10,'F3EDE0',.62)
material('Tint',11,'BA4228',.67)
material('Carbon',12,'132937',.64)
if style=='cable':
    c=pivot('FlightCord',None,(0,0,0))
    c.tube([(0,0,0),(0,0,-951)],7.7,'Copper',14)
    for phase in [0,pi]:
        c.tube([(7.1*cos(phase+tau*j/14),7.1*sin(phase+tau*j/14),-941*j/180)for j in range(181)],1.8,'Wire',4)
    for j in range(4):
        h=-7-245*j
        c.tube([(0,0,h+7),(0,0,h+5),(0,0,h-5),(0,0,h-7)],[8,12,12,8],'Clip',10)
        c.tube([(0,0,h+2),(0,0,h-2)],13,'Brass',10)
    c.tube([(0,0,-906),(0,0,-921),(0,0,-962),(0,0,-987),(0,0,-1000)],[8,16,18,13,1],'Clip',14)
    for t in (0,pi/2,pi,3*pi/2):
        c.tube([(r*sin(t),r*cos(t),-z)for r,z in [(8,982),(15,976),(24,965),(31,947),(34,929)]],[6,8,9,6,1.6],'Brass',8)
    c.tube([(0,0,-928),(0,0,-939)],18,'Signal',12)
else:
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
        # Scalloped trailing vanes, laid in overlapping copper-edged fans.
        for i in range(1,11):
            u=vertex(i,.82);v=vertex(i+1,.82)
            a=vertex(i,1);b=vertex(i+1,1)
            h=136-5*i
            end=(a+b)*.5+Vector((s*(i*6+28),-38,h))
            wing.panel([u+Vector((0,6,0)),v+Vector((0,5,0)),b+Vector((s*39,-19,h*.64)),end,a+Vector((s*21,-20,h*.56))],
                (0,1,.1),'Tint' if i%3==0 else 'Signal',5)
            wire(wing,[u+Vector((0,15,0)),a+Vector((0,10,0)),end],3.6,'Clip')
        # The double chevron on the messenger bag repeats at scale.
        for row in (0,1):
            pts=[vertex(i,u,24) for i,u in [(2,.25+.24*row),(3,.51+.24*row),(4,.27+.24*row),(5,.12+.24*row)]]
            wing.band(pts,[17,32,23,5],3,'Vent' if row else 'Tint',(0,1,0))
collection=bpy.data.collections.new('ROOFLINE / Wind-Carved / R-03')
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
    export_copyright='ROOFLINE / Wind-Carved / R-03')
