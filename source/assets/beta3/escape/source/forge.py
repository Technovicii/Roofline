"""CUTWATER / a modular kit for the four Sky Pursuit districts.

Blender 4.3: blender -b --factory-startup --python forge.py
The .blend is the editable catalogue, each named object in it is one GPU batch.
+X is the OUTSIDE of a building; +Y is forward, +Z is up. During glTF export,
+Y becomes -Z so the in-game transform only needs to turn once on the left bank.
"""
import bpy
from pathlib import Path
from math import sin, cos, pi, radians
from mathutils import Vector as V
from random import Random
from functools import lru_cache
OUT=Path(__file__).resolve().parent.parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
rng=Random(1347)
slate='304455';iron='22313D';chalk='D6D2C7';salt='98A1A4';rust='D76933';warning='FFA745';dark='14212E'
red='B9402B';char='20303C';zinc='7D919D';bronze='B7693C';copper='65A9A5';sky='94C4D3';ice='B7E0E6'
steel='506477';glass='2B4C64';dust='BEBBB4';silver='BFCCCE';gold='E6A33F';leaf='708C46'
@lru_cache(None)
def rgb(s):
    return tuple((int(s[k:k+2],16)/255.)**2.2 for k in (0,2,4))

mat=bpy.data.materials.new('Cutwater | baked enamel, patina and window light')
mat.use_nodes=True
shader=mat.node_tree.nodes.get('Principled BSDF')
shader.inputs['Roughness'].default_value=.51
att=mat.node_tree.nodes.new('ShaderNodeVertexColor')
att.layer_name='Finish'
mat.node_tree.links.new(att.outputs['Color'],shader.inputs['Base Color'])
class Kit:
    def __init__(self,name):
        self.name=name;self.v=[];self.f=[];self.co=[];self.uv=[];self.smooth=[]
    def shape(self,verts,faces,c,smooth=0,e=0):
        start=len(self.v); self.v.extend(verts)
        for k,idx in enumerate(faces):
            self.f.append(tuple(start+i for i in idx))
            dye=c[k%len(c)] if isinstance(c,(list,tuple)) else c
            self.co.append(rgb(dye));self.uv.append((e,.5))
            self.smooth.append(k<smooth)
    def box(self,x,y,z,w,d,h,c,b=0,e=0):
        a=w*.5;f=d*.5;b=min(a*.84,f*.84,b)
        vs= [(-a,-f),(a,-f),(a,f),(-a,f)] if not b else [(-a+b,-f),(a-b,-f),(a,-f+b),(a,f-b),(a-b,f),(-a+b,f),(-a,f-b),(-a,-f+b)]
        self.sweep([(x+u,y+v) for u,v in vs],z-h*.5,z+h*.5,c,e=e)
    def sweep(self,profile,lo,hi,c,smooth=0,e=0):
        n=len(profile);vs=[(x,y,z) for z in (lo,hi) for x,y in profile]
        fs=[(k,(k+1)%n,(k+1)%n+n,k+n) for k in range(n)]
        fs+=[tuple(reversed(range(n))),tuple(range(n,2*n))]
        self.shape(vs,fs,c,smooth=smooth,e=e)
    def tube(self,p,q,r,c,n=6,r2=None,e=0,square=False):
        p=V(p);q=V(q);axis=(q-p).normalized()
        t=V((0,0,1)) if abs(axis.z)<.93 else V((1,0,0))
        i=axis.cross(t).normalized();j=axis.cross(i)
        a=pi*.25 if square else 0
        rim=[i*cos(2*pi*k/n+a)+j*sin(2*pi*k/n+a) for k in range(n)]
        if r2 is None:r2=r
        faces=[(k,(k+1)%n,(k+1)%n+n,k+n) for k in range(n)]+[tuple(reversed(range(n))),tuple(range(n,2*n))]
        self.shape([tuple(p+r*u) for u in rim]+[tuple(q+r2*u) for u in rim],faces,c,n if n>=7 else 0,e)
    def strut(self,p,q,w,c,e=0):
        self.tube(p,q,.707*w,c,4,e=e,square=True)
    def cyl(self,x,y,z,r,h,c,n=10,r2=None,e=0):
        self.tube((x,y,z-h*.5),(x,y,z+h*.5),r,c,n,r2,e)
    def emit(self,offset):
        mesh=bpy.data.meshes.new(self.name+'Mesh')
        mesh.from_pydata(self.v,[],self.f);mesh.update()
        mesh.materials.append(mat)
        co=mesh.color_attributes.new(name='Finish',type='FLOAT_COLOR',domain='CORNER')
        uv=mesh.uv_layers.new(name='SignalAndFinish')
        for poly in mesh.polygons:
            k=poly.index; poly.use_smooth=self.smooth[k]
            # Subtle variation on each separate plate, and darkening on unlit undersides.
            tone=rng.uniform(.965,1.03)*(.67 if poly.normal.z<-.75 else 1.)
            col=tuple(v*tone for v in self.co[k])+(1.,)
            for loop in poly.loop_indices:
                co.data[loop].color=col
                uv.data[loop].uv=self.uv[k]
        obj=bpy.data.objects.new(self.name,mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.location=offset
        mesh.calc_loop_triangles()
        print('CUTWATER', self.name, len(mesh.loop_triangles),'triangles')
        return obj

def deck():
    k=Kit('Switchyard')
    k.box(0,0,.115,12.3,12.4,.27,'6E7881',.14)
    k.box(0,0,-.19,12.22,12.27,.27,slate)
    k.box(0,0,-.36,12.35,12.36,.09,iron)
    for x in (-6.,6.):
        k.box(x,0,.34,.22,12.4,.26,dust)
        k.box(x,0,.52,.27,12.4,.10,zinc)
        k.box(x,0,-.97,.16,12.28,.12,steel)
    for y in (-6.08,6.08):
        k.box(0,y,.32,11.92,.22,.25,salt)
        k.box(0,y,.49,12,.24,.11,slate)
    # Paired downpipes and mounting saddles on the inboard facade.
    for y in (-4.57,4.57):
        for dy in (-.16,.16):
            k.cyl(-6.19,y+dy,-7.35,.11,15.35,bronze if dy<0 else zinc,6)
        for z in (-.6,-4.35,-8.14):
            k.box(-6.22,y,z,.23,.74,.16,iron)
    # Setback penthouse with access slots, rain flashings, and lintel light.
    k.box(2.51,1.54,1.42,4.18,6.70,2.43,salt,.13)
    k.box(2.51,1.54,2.66,4.46,7.01,.21,slate,.13)
    k.box(.41,1.4,1.42,.065,6.18,1.38,dark)
    for j in range(6):
        k.box(.348,-1.+j*.955,1.50,.072,.81,1.09,[glass,'C0936F',glass,glass,'47778D',glass][j])
    k.box(.20,1.44,2.19,.42,6.30,.115,silver)
    k.box(2.33,-1.844,1.33,1.39,.113,2.12,iron)
    k.box(2.33,-1.942,2.32,1.41,.24,.094,'FFE7A0',e=.43)
    k.box(-3.75,-3.08,.68,2.34,3.03,.80,'555D60',.12)
    k.box(-3.75,-3.08,1.11,2.42,3.16,.14,zinc,.12)
    for i in range(2):
        k.cyl(-3.75,-3.77+1.35*i,1.23,.58,.14,iron,10)
        k.cyl(-3.75,-3.77+1.35*i,1.29,.49,.06,steel,10)
        k.cyl(-3.75,-3.77+1.35*i,1.36,.13,.1,dark,6)
    k.box(-4.37,1.77,.44,.23,5.86,.32,'A7673D')
    k.box(-4.87,1.77,.38,.17,5.86,.20,zinc)
    k.emit((0,0,0))

def hvac():
    k=Kit('Exchanger')
    # Screened water drums. A shallow service bridge and shaded louvers.
    for x in [-2.4,-.65]:
        k.cyl(x,1.7,1.60,.71,2.5,silver,12)
        k.cyl(x,1.7,2.93,.71,.18,salt,12,.43)
        k.cyl(x,1.7,3.055,.20,.11,bronze,8)
        for z in [.68,2.54]:
            k.cyl(x,1.7,z,.74,.14,steel,12)
    k.box(.25,-3.65,1.21,4.52,2.28,1.89,chalk,.17)
    k.box(.25,-3.65,2.20,4.67,2.44,.19,iron,.13)
    k.box(.25,-4.82,1.30,3.96,.103,1.35,dark)
    for y in [.86,1.13,1.40,1.67]:k.box(.25,-4.91,y,3.93,.17,.11,zinc)
    k.tube((-2.4,1.7,3.23),(-2.4,-2.74,3.22),.145,bronze,8)
    k.cyl(-2.4,-2.74,1.81,.145,2.89,bronze,8)
    for x in [1.73,3.56]:
        k.cyl(x,3.55,3.07,.31,.68,iron,8)
        k.cyl(x,3.55,4.06,.19,1.44,silver,8)
        k.cyl(x,3.55,4.8,.21,.17,rust,8)
    k.emit((17,0,0))

def crane():
    k=Kit('Shipwright')
    # Compact port hammerhead crane, cab forward, striped boom, suspended pulley block.
    ox,oy=-1.46,.32
    def p(x,y,z):return (ox+x,oy+y,z)
    def rail(a,b,w,c):k.strut(p(*a),p(*b),w,c)
    k.box(ox,oy,.64,3.52,3.13,.81,iron,.24)
    k.cyl(ox,oy,1.16,1.41,.37,'9D5030',10)
    for x in (-1.,1.):
        for y in (-.87,.87):
            rail((x,y,1.25),(x*.59,y*.67,7.72),.235,rust)
        for i in range(3):
            side=1 if i%2==0 else -1
            rail((x*(1.-i*.14),side*(.87-i*.1),1.35+2.1*i),(x*(.86-i*.14),-side*(.77-i*.1),3.45+i*2.1),.17,'DC7131')
    for y in (-.87,.87):
        for i in range(3):
            side=1 if i%2==0 else -1
            rail((side*(1.-i*.14),y*(1-i*.11),1.35+i*2.1),(-side*(.86-i*.14),y*(.89-i*.11),3.45+i*2.1),.15,'DF8545')
    for z in (3.35,5.52,7.70):
        k.box(ox,oy,z,2.35-z*.077,2.14-z*.071,.20,'913D25')
    k.box(ox,oy,7.83,3.4,2.60,.41,rust)
    k.box(ox-.94,oy-.83,8.66,1.62,1.60,1.60,'E2C4A1',.13)
    k.box(ox-.95,oy-.85,8.76,1.71,1.67,1.03,glass,.10)
    k.box(ox-.95,oy-.85,9.46,1.92,1.83,.17,rust,.13)
    for y in [-.40,.40]:rail((-4.97,y,9.70),(8.20,y,9.70),.23,rust)
    # Cab window trimmers, switchgear ladder and bolted outriggers.
    for x in [-1.62,-.88,-.24]:
        rail((x,-1.70,8.20),(x,-1.70,9.40),.082,steel)
    for y in [-.22,-1.46]:
        rail((-1.86,y,8.19),(-1.86,y,9.41),.090,steel)
    for y in [-.21,.21]:
        rail((-1.07,y,1.47),(-.64,y,7.64),.073,steel)
    for j in range(9):
        x=-1.07+j*.046
        rail((x,-.235,1.77+j*.61),(x,.235,1.77+j*.61),.076,gold)
    rail((-4.97,0,10.56),(8.20,0,10.56),.19,'E58B49')
    for i in range(13):
        lo=-4.97+i*1.015
        rail((lo,0.,9.7+.86*(i%2)),(lo+1.015,0.,9.7+.86*((i+1)%2)),.158,chalk if i in [0,5,12] else rust)
    rail((-.46,0,9.8),(.29,0,13.11),.24,rust)
    rail((1.63,0,9.8),(.29,0,13.11),.24,rust)
    for x in [-4.91,4.02,8.03]:
        rail((.29,0,13.11),(x,0,10.62),.072,steel)
    for i in range(3): k.box(ox+6.84+i*.49,oy,9.27,.42,1.92,1.56,'828D92')
    k.box(ox+6.28,oy,9.89,.24,1.95,1.02,'E8BC66')
    for x in [-4.72,-4.46]:
        rail((x,0.,9.61),(x,0.,5.01),.064,dark)
    k.box(ox-4.59,oy,5.11,.55,.52,.84,warning,.07)
    k.cyl(ox+.29,oy,13.24,.16,.28,'FF8055',8,e=.74)
    k.emit((34,0,0))

def radio():
    k=Kit('Apogee')
    ox,oy=-1.35,.84
    k.box(ox,oy,.55,3.28,3.28,.62,steel,.14)
    for i in range(3):
        a=2*pi*i/3;b=a+2*pi/3
        def p(a,r,z):return (ox+r*cos(a),oy+r*sin(a),z)
        k.strut(p(a,1.44,.7),p(a,.25,12.60),.21,zinc)
        for j in range(5):
            topa=a if j%2 else b
            k.strut(p(topa,1.44-.23*j,.7+j*2.38),p(a if j%2==0 else b,1.21-.23*j,3.08+j*2.38),.115,'566D7A')
    k.cyl(ox,oy,12.57,.19,5.10,iron,8)
    for j in range(3):
        z=8.91+1.43*j
        k.cyl(ox,oy,z,1.55-.25*j,.23,dark,12)
        k.cyl(ox,oy,z+.16,1.54-.25*j,.114,ice,12,e=.55)
    k.cyl(ox,oy,15.13,.15,.38,'FF5C49',8,e=.8)
    for sign in [-1,1]:
        p=V((ox-.42,oy+sign*1.35,5.77+sign*.89))
        q=V((-1,sign*.61,.4)).normalized()
        k.tube((ox,oy,p.z),p,.198,iron)
        k.tube(p,p+q*.61,.42,chalk,14,1.16)
        k.tube(p+q*.59,p+q*.685,1.19,zinc,14)
        k.tube(p+q*.688,p+q*.73,1.078,'626E81',14)
        k.tube(p+q*.71,p+q*1.51,.074,iron)
        k.tube(p+q*1.36,p+q*1.67,.20,dust,7)
    for sign in [-1,1]:
        k.box(ox+sign*.73,oy,12.99,.25,.54,2.29,'D0DEDB')
    k.emit((51,0,0))

def refinery():
    k=Kit('Oxide')
    for i,(x,y,h) in enumerate([(-2.68,1.21,9.4),(-.42,-2.92,12.61)]):
        col='B6462C' if i else 'C16034'
        k.cyl(x,y,.86,1.17,1.22,slate,12,.88)
        k.cyl(x,y,(h+1.4)*.5,.89,h-1.4,col,14,.61)
        k.cyl(x,y,h-.92,.661,.87,chalk,14,.64)
        k.cyl(x,y,h-2.80,.726,.87,chalk,14,.69)
        k.cyl(x,y,h-.04,.69,.14,dark,14)
        k.cyl(x,y,h+.12,.53,.21,iron,14)
        for j in [0,1]:
            z=h-2.12-3.54*j
            k.cyl(x,y,z,1.03,.17,steel,12)
            k.cyl(x,y,z+.52,1.02,.066,gold,12)
        for sign in [-1,1]:
            k.cyl(x-.82,y+sign*.19,(h-1.4)*.5,.059,h-2.25,zinc,5)
        k.cyl(x-.77,y,h-2.0,.11,.31,'FF803D',6,e=.74)
    for j in [0,1]:
        x=2.24+1.25*j
        k.cyl(x,3.42,3.86,.46,2.70,'B1B4AE',9)
        k.cyl(x,3.42,5.40,.46,.45,zinc,9,.23)
        k.cyl(x,3.42,4.64,.48,.27,copper,9)
        k.tube((x,3.42,5.68),(x,-3.01,5.68),.18,'CD993E',6)
        k.cyl(x,-3.01,3.06,.19,5.52,steel,6)
    k.emit((0,19,0))

def garden():
    k=Kit('Conservatory')
    # Asymmetrical conservatory with a segmented canopy and potted juniper cypresses.
    k.box(-1.51,.69,.62,3.18,7.21,.61,'8B9A92')
    k.box(-1.51,.69,1.71,2.86,6.97,1.85,'4E857D')
    roof=[(-2.97,-2.87,2.61),(-.07,-2.87,2.61),(-1.49,-2.87,3.97),
          (-2.97,4.18,2.61),(-.07,4.18,2.61),(-1.49,4.18,3.97)]
    k.shape(roof,[(0,1,2),(5,4,3),(0,2,5,3),(2,1,4,5),(1,0,3,4)],'87B0A9')
    for j in range(6):
        y=-2.89+j*1.422
        for x in [-2.97,-.07]:
            k.box(x,y,1.65,.11,.14,2.24,chalk)
            k.strut((x,y,2.64),(-1.49,y,4.005),.14,chalk)
    k.box(-1.49,.64,4.025,.18,7.42,.18,silver)
    for i,(x,y) in enumerate([(-5.,4.7),(-4.82,2.62),(-4.66,.9),(-4.20,-.91),(4.26,-3.8),(2.02,-3.91)]):
        k.box(x,y,.66,1.44,1.36,.87,bronze,.1)
        z=3.86+rng.uniform(-.18,1.32)
        k.cyl(x,y,1.49,.13,1.14,iron,5)
        low=1.57
        for j in range(4):
            top=low+(z-1.57)*.25
            r=[.64,.79,.58,.32,.03]
            k.tube((x+.06*sin(i*7+j),y,low),(x+.08*sin(i*7+j+1),y,top),r[j],['435F45','50815C','85A757','A6AC58'][j],7,r[j+1])
            low=top
    k.emit((17,19,0))

def crown():
    k=Kit('Skyline')
    # Stepped parapets for both distant rings.
    k.box(0,0,.24,12.11,12.09,.51,slate)
    k.box(.79,-.31,1.7,8.8,7.7,2.78,steel,.31)
    k.box(.79,-.31,2.43,8.87,7.79,.43,glass,.31)
    k.box(1.16,.26,3.76,6.48,6.24,1.62,'526371')
    k.box(1.16,.26,4.66,6.69,6.42,.2,salt)
    k.cyl(3.,-1.31,6.31,.103,3.25,zinc,5)
    k.cyl(3.,-1.31,7.96,.14,.20,'FF8148',5,e=.55)
    k.emit((34,19,0))

def gantry():
    k=Kit('Threshold')
    # Deep mechanical splines, captive boltheads, cable trays and clamp plates.
    for sign in (-1,1):
        x=sign*5.9
        k.box(x,0,1.93,.55,.71,7.40,iron,.059)
        # Underslung struts tie the paired portal uprights to the roof slab.
        k.box(sign*4.91,0,-.35,2.47,1.02,.29,iron)
        for face in [-.44,.44]:
            k.strut((sign*3.96,face,-1.62),(sign*5.92,face,-.33),.189,steel)
        k.box(sign*4.44,0,-.53,.36,1.06,.28,bronze)
        k.box(x,.01,.02,.84,1.08,1.12,zinc,.10)
        k.box(x,0,.49,.87,1.10,.15,slate,.068)
        k.box(x+sign*.31,0,2.68,.13,.63,4.22,bronze,.029)
        for q in (-1.,1.):
            k.box(x+q*.183,0,2.73,.085,.77,4.56,chalk)
        for h in (.82,4.47,5.27):
            k.box(x,0,h,.70,.86,.31,steel,.053)
            for q in [-1.,1.]:
                k.tube((x+q*.24,-.436,h),(x+q*.24,-.493,h),.072,silver,6)
        k.box(x,0,5.83,.74,.86,.21,rust,.07)
        k.box(x,0,6.04,.36,.46,.22,ice,.084,e=.69)
        k.strut((x,.052,4.16),(sign*4.71,.052,5.43),.23,steel)
        k.strut((x,-.22,4.37),(sign*4.87,-.22,5.43),.132,rust)
    k.box(0,0,5.39,11.77,.73,.52,slate,.049)
    k.box(0,0,5.085,11.81,.82,.113,iron)
    k.box(0,0,5.68,11.78,.78,.12,zinc)
    k.box(0,-.351,5.35,10.59,.11,.26,dark)
    for i in range(7):
        x=-4.53+i*1.51
        k.box(x,0,5.4,.10,.85,.72,'ABA498')
        k.box(x,0,5.76,.19,.77,.12,rust)
    for i in [-1,1]:
        k.box(i*3.87,-.43,5.362,.82,.062,.114,'FFE0A1',e=.43)
    k.emit((51,19,0))
def soffit():
    # Inside the exact 8.6 x 8 metre slab. This replaces its solid box
    # below the horizontal deck, with no increase in the playable outline.
    k=Kit('Dripline')
    k.box(0,0,-.92,8.44,7.63,1.06,'182836')
    k.box(0,0,-1.371,8.49,7.91,.186,slate,.049)
    k.box(0,0,-.492,8.56,7.94,.216,'384C55',.028)
    for sign in (-1,1):
        y=3.913*sign
        k.box(0,y,-.60,8.45,.15,.074,'9B9B90')
        k.box(0,y,-1.251,8.49,.13,.103,steel)
        # Rainwater conduit is seated behind the vertical galvanized straps.
        k.tube((-4.13,3.854*sign,-.891),(4.13,3.854*sign,-.891),.113,'925838',7)
        for i in range(6):
            x=-3.78+i*1.51
            k.box(x,y,-.899,.128,.159,.574,'607580')
        for i in range(3):
            x=-2.84+i*2.84
            k.box(x,3.905*sign,-.867,.53,.176,.362,iron)
            k.box(x,3.96*sign,-.863,.39,.071,.073,'9FC9C4',e=.18)
        k.box(sign*4.22,0,-.99,.133,7.76,.26,'526670')
    k.emit((0,37,0))
deck();hvac();crane();radio();refinery();garden();crown();gantry();soffit()
bpy.context.scene.unit_settings.system='METRIC'
bpy.context.scene.unit_settings.scale_length=1.
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_location=(23,8,3.4)
        area.spaces.active.region_3d.view_distance=55.
        area.spaces.active.shading.color_type='VERTEX'
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'source'/'Cutwater.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(OUT/'Cutwater.glb'),export_format='GLB',export_materials='EXPORT',
                          export_animations=False,export_yup=True,export_vertex_color='ACTIVE',export_texcoords=True,export_tangents=False,export_normals=True,
                          export_extras=False,export_lights=False,export_cameras=False,export_force_sampling=False)
