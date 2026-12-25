"""BRAZEN | 锻潮 · station service metalwork / district architecture.
Original hand-specified profiles for ROOFLINE, dimensions in metres, Godot axes.
blender -b -t 2 --factory-startup --python-exit-code 1 -P brazen.py
The .blend is a self-contained library; layout offsets are discarded at runtime.
"""
import bpy
from math import cos,sin,pi,tau,radians,sqrt
from mathutils.bvhtree import BVHTree
from mathutils import Vector as V, Matrix as M
from pathlib import Path
from collections import Counter
here=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
I=M.Identity(3);X,Y,Z=(V(a) for a in ((1,0,0),(0,1,0),(0,0,1)))
O=V((0.,0.,0.))
def rx(a):return M.Rotation(a,3,'X')
def ry(a):return M.Rotation(a,3,'Y')
def rz(a):return M.Rotation(a,3,'Z')
def blender(p):return (p[0],-p[2],p[1])
def rgb(c):
    sr=[int(c[i:i+2],16)/255. for i in (0,2,4)]
    return tuple(v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in sr)
# Base pigment, dielectric roughness, metallic fraction. Values >1 in metal
# channel denote an emissive inlay (1+signal). No lights or transparency.
P={
'coal':('17222a',.66,.16),'belly':('141d21',.84,.03),'rubber':('232b2b',.83,.03),
'strap':('41515a',.57,.47),'iron':('384445',.51,.51),'jade':('356566',.57,.38),
'patina':('639a8c',.62,.37),'oil':('25505c',.39,.33),'blue':('57788a',.48,.31),
'chrome':('b3bbb6',.29,.72),'zinc':('8e9590',.49,.66),'bright':('d6d5bd',.36,.42),
'copper':('bb633e',.42,.68),'russet':('8d452c',.56,.41),'cobalt':('324b5c',.51,.32),
'bronze':('9f6846',.52,.63),'alloy':('dec088',.32,.68),'brass':('d79247',.38,.65),
'glaze':('394e5c',.17,.22),'deep':('243344',.25,.16),'sky':('81918d',.28,.37),
'stone':('a1947e',.80,.02),'plaster':('c2b59e',.84,.02),'lintel':('7d786e',.81,.05),
'brick':('8c5140',.81,.04),'sand':('bd7552',.73,.05),'clay':('975e47',.78,.04),
'tape':('e9e2c8',.67,.06),'amber':('ffc37b',.33,1.56),'gold':('efb654',.55,.26),
'mint':('58ecd9',.42,2.41),'lamp':('d8f3ec',.34,1.39),'red':('b64428',.6,.25)}
paint=bpy.data.materials.new('Station • salt air / copper / satin aluminium')
paint.use_nodes=True
nt=paint.node_tree
a=nt.nodes.new('ShaderNodeVertexColor'); a.layer_name='Pigment'

count=Counter()
# Deterministic cosine-weighted hemisphere, not an artistic key light. Query
# the shell itself only; never bake the scene sun or camera-facing highlights.
samples=18
hemisphere=[V((sqrt((i+.5)/samples)*cos(i*2.39996322973),sqrt((i+.5)/samples)*sin(i*2.39996322973),sqrt(1.-(i+.5)/samples))) for i in range(samples)]
def occlusion(bvh,point,probes,reach):
    shadow=0.
    for axis in probes:
        _,_,_,dist=bvh.ray_cast(point,axis,reach)
        if dist is not None:
            w=max(0.,1.-dist/reach)
            shadow+=w*w*(3.-2.*w)
    return 1.-.52*shadow/samples
class Kit:
    """Profiles share vertices across bevel loops but retain sharp face normals."""
    def __init__(self,name,offset,notes):
        self.name=name;self.pos=offset;self.notes=notes
        self.vert=[];self.faces=[];self.ink=[];self.b=I;self.o=O
    def origin(self,b=I,p=O): self.b=b;self.o=V(p)
    def ring(self,layers,finish,gain=1.,closed=True):
        n=len(layers[0]);start=len(self.vert)
        for pts in layers:
            assert len(pts)==n
            self.vert.extend(blender(self.b@v+self.o) for v in pts)
        if closed:
            self.faces.append(tuple(start+i for i in reversed(range(n))));self.ink.append((finish,gain))
        for layer in range(len(layers)-1):
            a=start+n*layer;b=a+n
            for i in range(n):
                j=(i+1)%n
                self.faces.append((a+i,a+j,b+j,b+i))
                self.ink.append((finish,gain))
        if closed:
            a=start+n*(len(layers)-1)
            self.faces.append(tuple(a+i for i in range(n)));self.ink.append((finish,gain))
    def extrusion(self,p,points,d,f,b=I,g=1.):
        """Counterclockwise front outline, extruded symmetrically along local Z."""
        self.ring([[V(p)+b@V((x,y,z)) for x,y in points] for z in (-d*.5,d*.5)],f,g)
    def block(self,p,sz,f,r=0.,b=I,g=1.,bevel=0.):
        w,h,d=[a/2 for a in sz]; o=V(p);r=min(r,w*.89,h*.89)
        def layer(z,delta):
            a=w-delta;e=h-delta;t=max(0.,r-delta*.57)
            pts=[(-a,-e),(a,-e),(a,e),(-a,e)] if not r else [
                (-a+t,-e),(a-t,-e),(a,-e+t),(a,e-t),(a-t,e),(-a+t,e),(-a,e-t),(-a,-e+t)]
            return [o+b@V((x,y,z)) for x,y in pts]
        c=min(bevel,w*.44,h*.44,d*.73,r*.79 if r else 10.)
        layers=[layer(-d,0),layer(d,0)] if not c else [layer(-d,c),layer(-d+c,0),layer(d-c,0),layer(d,c)]
        self.ring(layers,f,g)
    def box_top(self,p,s,f,r=0.,g=1.,bevel=0.):self.block(p,(s[0],s[2],s[1]),f,r,rx(-pi*.5),g,bevel)
    def cylinder(self,p,r,d,f,n=10,b=I,g=1.,rim=0.):
        v=min(rim,d*.42,r*.42)
        profile=[(-d*.5,r),(d*.5,r)] if not v else [(-d*.5,r-v),(-d*.5+v,r),(d*.5-v,r),(d*.5,r-v)]
        self.ring([[V(p)+b@V((a*cos(i*tau/n),a*sin(i*tau/n),z)) for i in range(n)] for z,a in profile],f,g)
    def bar(self,start,end,w,d,f,up=Z):
        start,end=V(start),V(end); y=(end-start).normalized()
        x=y.cross(up).normalized()
        if x.length<.1:x=y.cross(X).normalized()
        self.block((start+end)*.5,(w,(end-start).length,d),f,b=M((x,y,x.cross(y))).transposed())
    def tube(self,path,r,f,n=8,g=1.):
        path=list(map(V,path));layers=[];x=X
        for i,v in enumerate(path):
            z=(path[min(i+1,len(path)-1)]-path[max(i-1,0)]).normalized()
            if abs(x.dot(z))>.98:x=Y
            y=z.cross(x).normalized();x=y.cross(z).normalized()
            layers.append([v+(x*cos(j*tau/n)+y*sin(j*tau/n))*r for j in range(n)])
        self.ring(layers,f,g)
    def face(self,points,f,g=1.):
        start=len(self.vert)
        self.vert.extend(blender(self.b@V(v)+self.o) for v in points)
        self.faces.append(tuple(start+i for i in range(len(points))));self.ink.append((f,g))
    def ribbon(self,x,y,z,w,h,f,g=1.):
        self.face([(x-w*.5,y-h*.5,z),(x+w*.5,y-h*.5,z),(x+w*.5,y+h*.5,z),(x-w*.5,y+h*.5,z)],f,g)
    def finish(self):
        mesh=bpy.data.meshes.new(self.name);mesh.from_pydata(self.vert,[],self.faces);mesh.update()
        ob=bpy.data.objects.new(self.name,mesh);bpy.context.scene.collection.objects.link(ob)
        ob.location=blender(self.pos);ob['Anchor / profile']=self.notes;mesh.materials.append(paint)
        mesh.uv_layers.new(name='WeatherMeters');mesh.uv_layers.new(name='Metallurgy')
        color=mesh.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='CORNER')
        uv,mm=mesh.uv_layers[:]
        bvh=BVHTree.FromPolygons(self.vert,self.faces)
        reach=min(1.30,max(.081,ob.dimensions.length*.039))
        baked={}
        for poly in mesh.polygons:
            f,gain=self.ink[poly.index];c,r,m=P[f]
            n=poly.normal
            # Local projected metres. Use a fixed orientation for horizontal
            # pieces, and keep every runoff channel vertical on near walls.
            i,j=(0,1) if abs(n.z)>max(abs(n.x),abs(n.y)) else ((1,2) if abs(n.x)>abs(n.y) else (0,2))
            t=rgb(c)
            center=poly.center
            orientation=Z.rotation_difference(n).to_matrix()
            rays=[orientation@q for q in hemisphere]
            for k in poly.loop_indices:
                v=mesh.vertices[mesh.loops[k].vertex_index].co
                uv.data[k].uv=(v[i],v[j]);mm.data[k].uv=(r,1.-m)  # glTF exports v = 1 - Blender_v
                # Inset the sample by a few mm to avoid picking a shared rim.
                delta=center-v
                point=v+n*.00037+delta*min(.08,.011/(delta.length+.0001))
                key=tuple(round(v,5) for v in (*point,*n))
                if key not in baked:baked[key]=occlusion(bvh,point,rays,reach)
                color.data[k].color=(*(q*gain for q in t),baked[key])
        mesh.color_attributes.active_color=color
        mesh.calc_loop_triangles();count[self.name]=len(mesh.loop_triangles)
        print(self.name,count[self.name],'triangles',self.notes)
def station_masonry():
    k=Kit('Arches',(-18,0,0),'Old workshops • 5 radial brick light wells / 18 m, datum at roof top.')
    # Occupies the existing top-floor window zone, BELOW the number placard.
    # Keystones project only 157 mm from a non-walkable vertical surface.
    k.block((0,-3.34,.025),(16.03,2.44,.035),'clay')
    k.block((0,-4.51,.094),(16.18,.136,.142),'stone')
    k.block((0,-4.597,.099),(16.16,.047,.065),'iron')
    for i in range(5):
        x=(i-2)*3.125
        base=-3.055
        arc=lambda a,r,h:(x+cos(a)*r,base+sin(a)*h)
        opening=[(x-1.252,-4.418),(x+1.252,-4.418)]+[arc(a*pi/8.,1.252,.724) for a in range(9)]
        k.face([(u,v,.068) for u,v in opening],'deep')
        k.ribbon(x,-3.764,.070,2.31,1.19,'glaze' if i!=3 else 'bronze',.82 if i==3 else 1.)
        # Recessed bronze transom over fixed lights. Separate sunlit voussoirs.
        for j in range(8):
            a,b=j*pi/8.+.005,(j+1)*pi/8.-.005
            ring=[arc(a,1.22,.682),arc(a,1.46,.876),arc(b,1.46,.876),arc(b,1.22,.682)]
            for h,t in ((0,3),(2,1)):
                ax,ay=ring[h];bx,by=ring[t]
                k.face([(ax,ay,.047),(bx,by,.047),(bx,by,.15),(ax,ay,.15)],'brick',.73)
            k.face([(u,v,.15) for u,v in ring],['brick','sand','clay','sand'][j%4],g=.96 if j%3 else 1.)
        k.block((x,base+.79,.112),(.265,.274,.104),'stone',.026)
        for sign in [-1.,1.]:
            k.block((x+sign*1.34,-3.745,.094),(.24,1.38,.098),'sand')
            k.block((x+sign*1.336,-3.053,.103),(.31,.115,.109),'stone')
            k.ribbon(x+sign*.419,-3.72,.081,.072,1.36,'zinc')
            k.ribbon(x+sign*.78,-3.448,.074,.644,.493,'sky',.76 if (i+sign)%3 else .52)
        k.block((x,base-.028,.089),(2.455,.103,.043),'iron')
        k.ribbon(x,-3.77,.080,2.35,.059,'zinc')
        k.block((x,-4.421,.123),(2.59,.073,.069),'bronze')
    k.finish()
    k=Kit('Louvres',(-18,0,7),'Sea-facing block • recessed curtain wall, paired wind fins and bronze returns.')
    k.block((0,-3.4,.032),(15.97,2.227,.046),'deep')
    for i in range(6):
        x=(i-2.5)*2.57
        k.ribbon(x,-3.347,.071,2.348,1.914,['glaze','sky','deep','glaze'][i%4],.95 if i%2==0 else .78)
        k.ribbon(x-.257,-3.04,.079,1.695,.955,'sky' if i%3 else 'glaze',.68)
        k.block((x+.78,-3.316,.09),(.094,1.956,.055),'iron')
        if i%3==1:
            for j in range(4):
                k.block((x,-2.66-.188*j,.092),(2.299,.067,.115),'zinc',b=rx(-.38))
        for d in [-1.,1.]:
            x1=x+1.209*d
            k.block((x1,-3.399,.109),(.103,2.32,.124),'bronze' if d<0 else 'zinc',b=ry(-d*.34))
    for y in (-2.264,-3.64,-4.477):
        k.block((0,y,.097),(16.132,.126,.115),'stone' if y<-4. else 'iron')
        k.ribbon(0,y+.028,.161,16.069,.042,'chrome')
    k.finish()

def mainsail():
    k=Kit('Mainsail',(34,0,-45),'District landmark • steel diagrid harness / vertical maintenance cages, 20 × 100 m reference.')
    # Each V bears on a spandrel. Strong stepped silhouette, no floating signs.
    # No optical noise from hundreds of tiny slats on a 300 m landmark.
    for side in range(4):
        k.origin(ry(side*pi*.5))
        for sign in [-1.,1.]:
            x=8.59*sign
            k.extrusion((0,0,10.49),[(min(x-1.31,x-.76),-73.),(x+1.31,-73.),(x+.62,2.93),(x-.62,2.93)],1.21,'cobalt')
            k.block((x,-33.33,11.219),(.45,73.34,.432),'alloy')
            k.block((x,-8.1,11.247),(.509,16.21,.557),'amber')
            k.bar((x,-6.,10.29),(x,5.27,6.),.86,.96,'zinc',up=X)
        for j in range(3):
            y=-3.5-21*j
            target=7.73 if j%2 else -7.73
            k.bar((target,y,10.807),(-target,y-20.9,10.807),.77,.97,'stone')
            k.bar((-target,y,10.54),(target,y-20.9,10.54),.59,.62,'zinc')
            k.block((0,y,10.68),(16.16,.95,1.2),'oil')
            k.ribbon(0,y-.12,11.315,15.87,.26,'bright')
    k.finish()
    k=Kit('SignalClock',(73,0,-45),'Clock dock • riveted dial on the four original high-rise landmarks.')
    for side in range(4):
        k.origin(ry(side*pi*.5))
        for z,d,r,f in [(11.64,1.23,6.84,'cobalt'),(12.33,.55,6.24,'alloy'),(12.66,.34,5.76,'oil')]:
            k.cylinder((0,-13.,z),r,d,f,24)
        for j in range(12):
            a=j*pi/6.
            k.block((4.774*sin(a),-13.+4.774*cos(a),12.935),(.414 if j%3 else .746,1.03 if j%3 else 1.51,.178),'amber',b=rz(-a))
        k.bar((0,-13.,13.01),(-2.88,-11.4,13.01),.678,.17,'bright')
        k.bar((0,-13.,13.13),(3.25,-10.91,13.13),.414,.18,'bright')
        k.cylinder((0,-13.,13.25),.645,.26,'copper',12)
    k.finish()

def coping():
    k=Kit('Coping',(-10,0,14),'Standing seam lead cap • nominal 3 m, weather cleats and folded lock.')
    k.box_top((0,.045,0),(2.83,.019,.369),'zinc',.022)
    for side in [-1.,1.]:
        k.block((0,.018,side*.184),(2.83,.071,.014),'iron')
        k.block((0,-.012,side*.156),(2.827,.058,.011),'bronze')
    for x in (-1.297,.171,1.297):
        k.box_top((x,.056,0),(.092,.014,.39),'strap')
        for s in [-1.,1.]:
            k.block((x,.014,s*.19),(.093,.107,.023),'bronze')
            k.face([(x+s*.019*cos(q*tau/6.),.011+.019*sin(q*tau/6.),s*.205) for q in range(6)],'bright')
    k.finish()
    k=Kit('Drain',(-6,0,14),'Heel-proof corner strainer • 396 × 306 mm, at existing drainage print.')
    k.box_top((0,.003,0),(.395,.007,.304),'bronze',.032)
    k.box_top((0,.0066,0),(.327,.004,.242),'belly',.024)
    for x in range(-4,5):k.face([(x*.034+u,.011,v) for u,v in [(-.008,.129),(.008,.129),(.008,-.129),(-.008,-.129)]],'zinc')
    for z in [-.131,.131]:k.box_top((0,.009,z),(.33,.004,.02),'alloy')
    for x in [-.177,.177]:
        for z in [-.117,.117]:k.face([(x+.009*cos(t*tau/6.),.009,z-.009*sin(t*tau/6.)) for t in range(6)],'chrome')
    k.finish()

def compressor():
    k=Kit('Service',(-3,0,14),'Condenser overhaul • fluted return, service gauges, pressure lines, stamped cover.')
    # Top-right inspection panel nests beside the existing fan cage.
    k.box_top((.697,1.254,0),(.569,.018,1.467),'strap',.047)
    k.box_top((.697,1.266,0),(.524,.024,1.43),'zinc',.039,bevel=.008)
    for x in (.461,.901):
        k.box_top((x,1.299,.301),(.035,.061,.605),'strap',.009)
    for j in range(8):
        k.block((.681,1.339,.049+j*.069),(.461,.016,.038),'jade',b=rx(-.28))
    for x in (.481,.896):
        for z in (-.652,.66):k.cylinder((x,1.282,z),.017,.009,'chrome',6,rx(-pi*.5))
    for x in (.573,.773):
        k.cylinder((x,1.306,-.143),.084,.041,'iron',12,rx(-pi*.5))
        k.cylinder((x,1.332,-.143),.069,.016,'tape',12,rx(-pi*.5))
        k.bar((x,1.344,-.143),(x-.041,1.344,-.166 if x<.7 else -.118),.01,.005,'red',up=Y)
        k.tube([(x,1.271,-.346),(x,1.31,-.346),(x,1.331,-.379),(x,1.331,-.54),(x,1.31,-.576),(x,1.266,-.576)],.022,'copper',8)
    # Front sill and tubing do not compete with the green status indicator.
    k.block((-.212,.184,.907),(1.581,.071,.084),'bronze',.023)
    for x in (-.927,.484):
        k.block((x,.643,.927),(.061,.851,.066),'iron',.019)
        for y in (.318,.981):k.cylinder((x,y,.968),.021,.021,'chrome',6)
    for z in (-.417,.376):
        k.block((1.039,.622,z),(.068,1.023,.08),'copper')
    k.finish()

def return_line():
    k=Kit('Return',(.7,0,14),'Raked heat return • bent supply / discharge tubing over preexisting feet.')
    for j in range(2):
        x=j*.46
        # Swept arc over the original box pipe. Same 3.22 m endpoints and feet.
        path=[(x,0.,-1.60),(x,.366,-1.60)]
        for i in range(1,5):
            a=i*pi/8.;path.append((x,.366+.194*sin(a),-1.406-.194*cos(a)))
        for i in range(5):
            a=i*pi/8.;path.append((x,.366+.194*cos(a),1.426+.194*sin(a)))
        path.extend([(x,.04,1.62),(x,.0,1.62)])
        k.tube(path,.087,'bronze' if j else 'zinc',10)
        for z in (-1.6,1.62):
            k.cylinder((x,.027,z),.153,.054,'iron',10,rx(-pi*.5))
            k.cylinder((x,.116,z),.108,.137,'strap',8,rx(-pi*.5))
        for z in (-1.17,.06,1.17):
            k.cylinder((x,.56,z),.118,.128,'iron',10)
            k.cylinder((x,.56,z),.124,.072,'patina',10)
            k.block((x,.468,z),(.294,.057,.142),'zinc',.012)
        k.cylinder((x,.56,.601),.091,.157,'red' if j else 'tape',10)
    k.finish()

def practice():
    k=Kit('StartApron',(-22,0,21),'Practice apron • twin flush slot drains on the OUTSIDE of the old launch stripes.')
    for s in [-1.,1.]:
        x=s*1.823
        # Each grate is flush to within 8 mm. The old painted/checker marks stay above.
        for j in range(5):
            z=-5.034+2.471*j
            k.box_top((x,.001,z),(.388,.004,2.447),'iron',.044)
            k.box_top((x,.003,z),(.308,.004,2.398),'belly',.042)
            for ff in [-1.,1.]:
                k.box_top((x+ff*.154,.005,z),(.025,.005,2.422),'zinc')
                k.box_top((x+ff*.078,.005,z),(.019,.005,2.392),'bronze')
            for i in range(19):
                zz=z-1.077+.11965*i
                k.box_top((x,.006,zz),(.289,.005,.054),'strap' if i%3 else 'iron')
            for ff in [-1.,1.]:
                k.box_top((x,.006,z+ff*1.159),(.333,.005,.078),'bronze',.019)
                for dx in [-.113,.113]:
                    k.cylinder((x+dx,.009,z+ff*1.159),.017,.003,'bright',6,rx(-pi*.5))
        # Brass inlaid step-outs are flush with the original slab.
        for z in (-5.92,-1.03,3.84):
            k.box_top((x+s*.369,.001,z),(.341,.004,.556),'strap',.05)
            k.box_top((x+s*.369,.004,z),(.314,.004,.517),'bronze',.046)
            k.box_top((x+s*.369,.006,z),(.243,.002,.423),'iron',.032)
            for d in [-.115,-.04,.035,.11]:
                k.box_top((x+s*.369,.008,z+d),(.196,.003,.026),'zinc')
    k.finish()
    k=Kit('LoadWall',(-14,0,21),'Training wall • service raceway, rain hoods, fluted shields, cast feet.')
    for s in [-1.,1.]:
        k.origin(ry(s*pi*.5))
        # Local front normal points out the matching side; retain clear copy
        # at 2.72 m and all lettering/navigation marks underneath.
        k.block((0,4.39,.263),(11.44,.248,.046),'coal',.046)
        for x in (-4.52,-2.264,0.,2.264,4.52):
            k.block((x,4.391,.281),(2.186,.191,.04),'bronze',.038)
            for i in [-1,0,1]:
                k.block((x,4.39+.055*i,.307),(2.093,.027,.027),'zinc',b=rx(-.42))
            k.block((x,.685,.257),(2.148,.61,.036),'lintel',.049)
            k.block((x,.699,.269),(2.038,.504,.035),'stone',.044)
            for p in [-.916,.916]:
                k.block((x+p,.718,.294),(.084,.687,.029),'iron',.022)
                for y in [.47,.961]: k.cylinder((x+p,y,.32),.024,.022,'chrome',6)
            k.block((x,1.273,.268),(2.20,.038,.047),'zinc')
        for x in [-3.24,3.24]:
            k.block((x,3.932,.303),(1.863,.044,.132),'zinc',.02,b=rx(.19))
            for dx in [-.85,.85]:
                k.block((x+dx,3.832,.299),(.066,.142,.117),'bronze')
        # The raceway drops to a service latch OUTSIDE the typography.
        k.tube([(-5.59,.36,.288),(-5.59,3.57,.288),(-5.544,3.656,.288),(-5.477,3.686,.288),
                (-4.36,3.686,.288),(-4.26,3.74,.288),(-4.17,3.83,.288),(-4.12,3.83,.288)],.022,'copper')
        k.block((-5.37,1.445,.276),(.278,.341,.071),'oil',.048)
        for j in range(3):k.ribbon(-5.37,1.361+j*.045,.314,.165,.019,'bright')
        for x in [-5.4,-2.255,.28,2.255,5.4]:
            k.extrusion((x,.181,.289),[(-.31,-.174),(.31,-.174),(.31,-.018),(.174,.174),(-.174,.174),(-.31,-.018)],.065,'strap')
            k.block((x,.126,.327),(.549,.047,.05),'chrome')
            for dx in [-.129,.129]:k.cylinder((x+dx,.238,.338),.038,.041,'bronze',6)
    k.finish()
    k=Kit('VaultShoe',(-9,0,21),'Modular vault • bolted end bumpers clear of body copy and the teal top rail.')
    # Nominal size 2 × 1 × .52 m; every visible feature follows the size of
    # the existing painted obstacle, no invisible extension into the lane.
    for sign in [-1.,1.]:
        k.origin(ry(sign*pi*.5))
        k.block((0,.487,1.003),(.483,.812,.045),'iron',.038)
        k.block((0,.485,1.029),(.377,.627,.023),'bronze',.031)
        for y in range(5):k.block((0,.318+y*.085,1.047),(.289,.044,.027),'rubber',.02)
        for z in [-.182,.182]:
            k.cylinder((z,.845,1.04),.024,.021,'chrome',6)
        k.origin(ry(pi*.5*(sign+1.)))
        for x in [-.931,.931]:
            k.block((x,.498,.282),(.127,.829,.052),'zinc',.033)
            k.block((x,.49,.31),(.085,.617,.019),'iron',.023)
            for y in [.152,.839]:k.cylinder((x,y,.313),.029,.014,'bright',6)
        k.block((0,.032,.272),(2.02,.059,.055),'strap')
        k.ribbon(0,.074,.282,1.725,.019,'bronze')
    k.finish()
    k=Kit('TensionGate',(-5,0,21),'Practice slide gate • three-piece compression hardware outside the aperture.')
    for sign in [-1.,1.]:
        x=sign*1.12
        for z in [-.313,.313]:
            k.cylinder((x+sign*.1,.889,z),.049,.462,'zinc',8,rx(-pi*.5))
            for y in [.557,.705,1.058]:
                k.cylinder((x+sign*.1,y,z),.063,.078,'bronze',8,rx(-pi*.5))
        k.block((x+sign*.146,1.366,0),(.072,.331,.71),'iron')
        for z in [-.308,.309]:
            for y in [1.268,1.462]:k.cylinder((x+sign*.189,y,z),.028,.033,'chrome',6,ry(pi*.5))
        for front in [-1.,1.]:
            k.block((x,1.054,front*.371),(.227,.063,.053),'zinc',.014)
            k.block((x+sign*.132,1.342,front*.386),(.067,.311,.044),'copper',.015)
    k.finish()

def luggage():
    k=Kit('TransitCase',(0,0,21),'Retrieval • IP-rated hard case, paired closing tongues, webbing, thermal label.')
    k.box_top((0,-.023,0),(.819,.467,.596),'oil',.056,bevel=.016)
    for y,w,t,d,f in [(-.232,.84,.056,.609,'rubber'),(.187,.862,.055,.626,'iron'),(.222,.865,.023,.632,'bronze'),(.269,.852,.087,.626,'strap')]:
        k.box_top((0,y,0),(w,t,d),f,.055,bevel=.009)
    k.box_top((0,.311,0),(.704,.017,.502),'jade',.048,bevel=.005)
    for s in [-1.,1.]:
        x=.264*s
        # Cyan textile webbing repeats the pickup identity on all sides.
        k.box_top((x,.324,0),(.09,.018,.579),'mint',.007)
        k.box_top((x,-.255,0),(.09,.019,.574),'mint',.007)
        for t in [-1.,1.]:
            k.block((x,.031,t*.314),(.091,.59,.021),'mint',.009)
            k.block((x,.106,t*.328),(.126,.174,.012),'iron',.018)
            k.block((x,.122,t*.337),(.069,.128,.014),'chrome',.009)
            k.block((s*.356,-.073,t*.301),(.054,.26,.021),'cobalt',.019)
            k.cylinder((x,.104,t*.348),.017,.01,'bronze',6)
        for z in (-.184,.184):k.block((s*.417,-.042,z),(.023,.304,.054),'strap',.011)
        k.block((s*.417,-.038,0),(.018,.145,.225),'coal')
        k.block((s*.429,-.029,0),(.021,.046,.206),'mint')
        k.block((0,-.023,.301*s),(.348,.203,.017),'belly',.017)
        k.block((0,-.023,.313*s),(.321,.176,.013),'tape',.011)
        k.origin(ry(pi*.5*(s+1.)))
        k.ribbon(-.046,.035,.322,.189,.017,'russet')
        for n in range(21):
            k.ribbon(-.133+n*.013,-.048,.323,.004 if n%3 else .009,.079 if n%5 else .098,'coal')
        k.origin()
    for x in (-.118,.118):
        k.box_top((x,.327,0),(.073,.052,.105),'rubber',.019)
        k.cylinder((x,.349,0),.037,.102,'bronze',10)
    k.tube([(-.121,.334,0),(-.121,.383,0),(-.11,.395,0),(-.088,.402,0),(.088,.402,0),(.11,.395,0),(.121,.383,0),(.121,.334,0)],.019,'chrome')
    k.cylinder((0,.402,0),.027,.155,'mint',10,ry(pi*.5))
    k.finish()
    k=Kit('DockCradle',(2,0,21),'Delivery • return tray around the unchanged amber downward marker.')
    k.box_top((0,.225,0),(.867,.112,.699),'iron',.059,bevel=.012)
    k.box_top((0,.274,0),(.804,.043,.616),'bronze',.051)
    for s in (-1.,1.):
        k.block((s*.38,.38,0),(.108,.241,.671),'strap',.012)
        k.block((0,.38,s*.301),(.795,.242,.103),'oil',.025)
        k.block((0,.402,s*.356),(.591,.078,.016),'belly',.019)
        for x in (-.319,.319):
            k.block((x,.364,s*.354),(.066,.173,.021),'zinc',.021)
            k.cylinder((x,.376,s*.371),.016,.022,'bright',6)
        for j in range(5):k.block(((j-2)*.108,.405,s*.367),(.055,.042,.015),'amber',.007)
        for t in (-1.,1.):
            k.block((s*.38,.377,t*.289),(.112,.264,.103),'bronze',.022)
    k.finish()

def f9_blocks():
    for var,name in enumerate(['Cistern','Exchange']):
        k=Kit(name,(10+var*15,0,21),'Canal-side infill • 12 m reference frontage, fixed to existing cell buildings, no roof enlargement.')
        # Local +Z is the side facing the player. Both side returns are narrower
        # than the smallest alley gap; no projection into the forward lane.
        for side in [0,1,-1]:
            k.origin(ry(side*pi*.5))
            mid=2.92*side if side else 0.
            half=2.83 if side else 5.64
            n=2 if side else 4
            if not side:
                for x in [-5.52,5.52]:
                    k.block((x,-5.68,6.24),(.45,10.9,.62),'stone' if var else 'cobalt')
                    k.block((x,-5.74,6.63),(.14,10.8,.19),'bronze' if var else 'zinc')
            k.block((mid,-5.28,6.069),(half*2.,9.63,.125),'brick' if var else 'iron')
            for j in range(3):
                y=-2.09-j*3.15
                k.block((mid,y-1.41,6.219),(2*half,.204,.443),'plaster' if var else 'jade')
                k.ribbon(mid,y-1.46,6.44,2.*half,.058,'bronze' if var else 'chrome')
                for i in range(n):
                    x=mid+(i-(n-1)*.5)*2.627
                    k.ribbon(x,y,6.146,2.377,2.312,'deep')
                    warm=(i+3*j+var*2)%7==0
                    k.ribbon(x,y,6.158,2.21,2.124,'alloy' if warm else 'glaze',.75 if j==2 else 1.)
                    k.ribbon(x-.59,y+.283,6.168,.961,1.261,'amber' if warm else 'sky',.55 if i%3 else .79)
                    k.ribbon(x,y+.22,6.177,.094,1.89,'iron')
                    k.ribbon(x,y-.422,6.176,2.297,.095,'bronze')
                    if var and ((i+j)%3==0):
                        for a in range(3):k.block((x,y+.81-a*.29,6.257),(2.427,.133,.247),'russet',b=rx(-.42))
                if not side and var==0:
                    k.block((0,y-.86,6.418),(9.966,.139,.128),'chrome')
                    for x in [-4.97,0.,4.97]:k.block((x,y-1.116,6.392),(.094,.48,.198),'zinc')
            if not side:
                # A copper downpipe set into one return. On the opposite variant
                # this becomes the reinforced mullion of an exposed lift tower.
                if var:
                    k.block((2.619,-5.51,6.348),(.169,10.381,.232),'copper')
                    for j in range(5):k.block((2.619,-1.277-j*2.133,6.422),(.251,.135,.222),'iron')
                else:
                    for x in [-.866,.866]:k.block((x,-5.606,6.561),(.176,10.472,.659),'oil')
                    k.block((0,-5.66,6.542),(1.584,10.435,.322),'glaze')
                    for j in range(3):
                        y=-.7-j*3.291
                        k.bar((-.79,y,6.77),(.79,y-3.291,6.77),.118,.153,'bronze')
                        k.bar((.79,y,6.77),(-.79,y-3.291,6.77),.118,.153,'bronze')
        k.finish()
    k=Kit('Joint',(5,0,21),'Deck expansion strips • 8.6 × 8 m reference, 5 mm flush service leaves inside tape clearance.')
    for s in (-1.,1.):
        # Dark edge fillet never crosses the running direction or the old
        # glowing jump markers. Short metal ribs hint at speed, not a route.
        x=s*3.48
        k.box_top((x,.001,0),(.651,.002,7.951),'strap',.058)
        k.box_top((x,.0028,0),(.563,.0017,7.905),'zinc',.042)
        for j in range(4):
            z=-2.966+1.973*j
            k.box_top((x,.004,z),(.485,.0013,1.837),'iron',.065)
            k.box_top((x-s*.093,.005,z),(.218,.001,1.684),'strap',.04)
            for h in range(4):
                k.box_top((x+s*.114,.005,z-.494+h*.33),(.104,.001,.125),'bronze' if h%3 else 'chrome',.018)
        k.box_top((x-s*.438,.002,0),(.037,.002,7.887),'iron')
    k.finish()
    k=Kit('Clasp',(4,0,14),'Reinforced plate • mounted behind existing chevrons, never covers openings or aperture.')
    for s in [-1.,1.]:
        x=s*.342
        k.block((x,.5,.006),(.107,.35,.009),'strap',.019)
        k.block((x,.5,.011),(.077,.276,.008),'iron',.018)
        for y in (.409,.591):
            k.block((x,y,.018),(.044,.041,.009),'bronze',.007)
        k.block((s*.232,.5,.011),(.013,.409,.013),'zinc')
    k.block((0,.726,.011),(.793,.037,.017),'zinc')
    k.block((0,.284,.009),(.773,.027,.011),'iron')
    k.finish()

def platform():
    k=Kit('Plateway',(10,0,9),'Echo walk • riveted stringers and wire trays aligned to the actual slope.')
    for s in [-1.,1.]:
        # The 8 m slab is instantiated only above a matching existing surface.
        # Anti-slip strips sit inboard of the edge lights, outside the centre.
        x=s*1.12
        k.box_top((x,.0009,0),(.241,.0036,7.924),'iron',.059)
        k.box_top((x,.0031,0),(.211,.002,7.887),'zinc',.035)
        for j in range(6):
            z=-3.271+j*1.303
            k.box_top((x,.0046,z),(.188,.0016,1.252),'strap' if j%2 else 'iron',.043)
            k.box_top((x,.006,z-.551),(.138,.0014,.041),'bronze')
            for r in range(3):
                k.box_top((x,.006,z+.133+.154*r),(.117,.0014,.047),'zinc')
        # Outer angles remain under the floor. Upper edge and jumps unchanged.
        k.block((s*2.04,-.279,0),(.09,.078,7.92),'bronze')
        k.block((s*1.938,-.42,0),(.204,.11,7.888),'strap')
        for j in range(4):
            z=-3.+j*2.
            k.bar((s*2.049,-.09,z-.961),(s*2.049,-.451,z+.961),.067,.078,'zinc',up=X)
            k.block((s*2.046,-.286,z-.928),(.141,.388,.107),'oil')
    k.finish()
    k=Kit('ApronLatch',(4,0,9),'Echo station • spring-loaded ribbed end guards and service bolts clear of core text.')
    for s in [-1.,1.]:
        x=s*.354
        k.block((x,.491,.004),(.121,.406,.007),'iron',.018)
        k.block((x,.5,.009),(.091,.354,.006),'strap',.011)
        for i in range(4):k.block((x,.391+i*.069,.013),(.068,.03,.004),'zinc' if i%3 else 'bronze')
        for y in (.349,.639):
            k.block((s*.406,y,.012),(.021,.032,.016),'bright',.006)
        k.block((s*.436,.511,.01),(.01,.501,.014),'bronze')
    k.block((0,.738,.005),(.814,.021,.009),'zinc')
    k.finish()

def hoist():
    k=Kit('Cabin',(5,0,-9),'Tower crane • glazed operator cabin, brake rail, protected service landing, head pulley.')
    # References the original operator cab and slewing platform.
    k.cylinder((0,19.34,0),1.332,.168,'coal',16,rx(-pi*.5))
    k.cylinder((0,19.293,0),1.353,.092,'bronze',16,rx(-pi*.5))
    for j in range(14):
        t=j*tau/14.
        k.cylinder((1.24*cos(t),19.191,1.24*sin(t)),.083,.128,'zinc',6,rx(-pi*.5))
    for sign in (-1.,1.):
        k.origin(ry(pi*.5*(1.-sign)))
        x=1.62*sign
        k.block((x,20.834,1.214),(1.74,1.668,.064),'iron',.124)
        k.block((x,20.991,1.252),(1.53,1.124,.024),'glaze',.111)
        k.block((x-.153*sign,20.987,1.287),(.07,1.184,.057),'gold')
        k.block((x,20.216,1.281),(1.674,.251,.093),'bronze',.051)
        k.block((x,21.617,1.267),(1.781,.098,.198),'zinc')
        k.block((x-.614*sign,20.493,1.322),(.059,.36,.04),'chrome',.014)
        k.bar((x+.07*sign,20.473,1.284),(x+.68*sign,21.165,1.284),.049,.048,'strap')
        for xx in [-2.23,-1.01,.137,.773]:
            k.block((xx*sign,20.473,1.49),(.078,1.026,.071),'gold')
        for y in [20.502,20.967]:
            k.block((-.701*sign,y,1.49),(3.049,.084,.095),'gold')
        k.block((-.761*sign,20.095,1.484),(3.15,.163,.093),'bronze')
        k.block((-1.218*sign,20.437,.737),(1.736,.858,.097),'coal')
        for j in range(4):k.block((-1.224*sign,20.182+j*.163,.804),(1.529,.073,.196),'zinc',b=rx(-.33))
        for j in range(4):
            k.block(((-8.754+j*.773)*sign,21.083,1.015),(.119,1.645,.114),'strap')
        for j in range(3):
            k.block(((-8.347+j*.773)*sign,21.128,1.023),(.506,.752,.085),'gold',.036,b=rz(-sign*.239))
        # Two real guide sheaves sit in the old head frame behind the wire pair.
        k.cylinder((15.016*sign,22.043,.753),.393,.203,'strap',12)
        k.cylinder((15.016*sign,22.043,.868),.264,.119,'gold',12)
        k.cylinder((15.016*sign,22.043,.939),.113,.077,'chrome',8)
        k.bar((14.052*sign,21.935,.838),(15.022*sign,22.551,.838),.129,.17,'bronze')
        k.bar((16.008*sign,21.935,.838),(15.022*sign,22.551,.838),.129,.17,'bronze')
        # Steel seizure guard, not a player hook.
        k.block((15.018*sign,11.007,.294),(.823,.691,.068),'iron',.129)
        for q in [-.239,0,.239]:
            k.block(((15.018+q)*sign,11.007,.347),(.125,.472,.056),'gold',b=rz(.28))
    k.origin()
    k.block((-1.208,20.435,0),(1.754,.85,1.456),'cobalt',.115)
    k.cylinder((-.951,20.915,0),.516,.116,'zinc',12,rx(-pi*.5))
    for x in (-1.833,-.621):
        k.block((x,20.912,0),(.096,.135,1.311),'bronze')
    k.origin(ry(pi*.5))
    k.block((0,20.881,2.535),(2.326,1.557,.096),'coal',.133)
    for x in [-.538,.538]:
        k.block((x,20.954,2.601),(.967,1.247,.059),'glaze',.069)
        k.bar((x+.311,20.454,2.649),(x-.118,21.309,2.649),.049,.044,'zinc')
    k.block((0,20.197,2.63),(2.174,.19,.138),'gold')
    k.finish()

def shade():
    k=Kit('Silica',(-12,0,-5),'Solar station • etched cell busbars, extrusion caps and under-panel cable carry.')
    for x in [-1.43,1.43]:
        k.block((x,-.352,.122),(.134,.687,.118),'iron',b=rx(-.34))
        k.block((x,-.648,.229),(.399,.063,.457),'zinc',.022,b=rx(-.34))
        k.bar((x,-.59,.22),(x,-.089,.472),.059,.078,'bronze',up=X)
    # Registered to a single tilted module, orientation shared with the old panel.
    for i in range(6):
        mid=(i-2.5)*.61
        for j in range(3):
            x=mid-.003;z=(j-1)*.466
            k.box_top((x,.062,z),(.545,.012,.44),'deep',.043)
            k.box_top((x,.069,z),(.498,.003,.408),'glaze' if (i+j)%4 else 'cobalt',.039)
        for s in [-1.,1.]:k.box_top((mid+.093*s,.072,0),(.008,.002,1.36),'zinc')
    for sign in [-1.,1.]:
        k.block((sign*1.834,0,0),(.053,.153,1.537),'zinc')
        k.block((0,-.078,.561*sign),(3.51,.088,.069),'iron')
    k.tube([(-1.412,-.092,.5),(-1.346,-.131,.419),(-1.188,-.185,.194),
            (-.774,-.209,.025),(-.661,-.171,-.277),(-.51,-.11,-.494)],.018,'coal')
    k.finish()
    k=Kit('Orangery',(-4,0,-5),'Glasshouse • folded ridge lights, eave gutter, bronze window locks and standing seam clerestories.')
    for sign in [-1.,1.]:
        k.origin(ry(pi*.5*(1.-sign)))
        k.block((0,2.046,1.819),(4.042,.091,.137),'bronze',.028)
        k.block((0,.242,1.811),(3.844,.041,.073),'gold')
        for j in range(4):
            x=(j-1.5)*.95
            k.block((x,1.119,1.822),(.114,.105,.046),'strap',.018)
            k.block((x,1.081,1.848),(.052,.133,.03),'alloy',.008)
            k.block((x,1.587,1.77),(.029,.918,.031),'zinc')
            k.block((x,2.453,1.088),(.754,.038,.911),'glaze',b=rx(.37))
        for j in range(5):
            x=(j-2)*.95
            k.bar((x,2.167,1.767),(x,2.875,0.),.056,.087,'bronze',up=X)
            k.bar((x,1.972,1.831),(x+.231 if j!=4 else x-.231,1.81,1.831),.047,.052,'patina')
        for a in (-1.,1.):
            k.tube([(1.85*a,1.987,1.822),(1.85*a,1.87,1.854),(1.85*a,.24,1.854),
                    (1.85*a,.129,1.891),(1.85*a,.086,1.93)],.041,'copper')
        k.origin(ry(sign*pi*.5))
        for x in [-1.71,1.71]:
            k.bar((x*.56,2.097,1.929),(x,1.655,1.929),.059,.066,'bronze')
        k.block((0,2.105,1.943),(3.572,.121,.107),'strap')
    k.finish()

def bridges():
    k=Kit('Splice',(17,0,9),'Highline • paired channel girders, joint bars, under-slung shield, fishplate bolts.')
    # Local +Y sits just above the host strip. No tread crosses the existing gap.
    for s in [-1.,1.]:
        x=s*.807
        k.box_top((x,.007,0),(.19,.004,5.933),'iron',.019)
        k.box_top((x,.012,0),(.125,.009,5.879),'zinc',.013)
        for j in range(4):
            z=-2.208+j*1.473
            k.box_top((x,.016,z),(.104,.005,1.392),'strap',.012)
            k.box_top((x,.019,z-.46),(.109,.004,.215),'bronze',.025)
            k.cylinder((x,.026,z-.46),.028,.009,'bright',6,rx(-pi*.5))
        k.block((s*1.044,-.146,0),(.076,.129,5.976),'iron')
        k.block((s*1.049,-.291,0),(.125,.059,5.976),'bronze')
        for j in range(3):
            z=-1.994+j*1.994
            k.bar((s*1.076,-.063,z-.934),(s*1.076,-.294,z+.934),.061,.076,'zinc',up=X)
            k.block((s*1.087,-.179,z-.929),(.067,.304,.173),'strap',.023)
            for y in [-.09,-.269]:k.cylinder((s*1.117,y,z-.93),.041,.041,'bright',6,ry(pi*.5))
            k.block((s*.92,-.179,z-.934),(.209,.25,.144),'iron')
    k.finish()

def lightswell():
    k=Kit('Attic',(-37,0,0),'Outer skyline • pinched fins, recessed maintenance galleries, framed oversail.')
    # Tall mid-ring returns only, upper 14 m. No interior direction signs.
    for i in [-1,0,1]:
        k.origin(ry(i*pi*.5))
        for x in [-5.39,5.39]:
            k.block((x,-5.27,6.328),(.349,14.19,.927),'stone')
            k.ribbon(x,-5.419,6.824,.154,13.23,'bronze')
        for y in [-.97,-5.82,-11.67]:
            k.block((0,y,6.28),(10.65,.34,.692),'oil')
            k.ribbon(0,y+.062,6.646,10.34,.12,'zinc')
        k.block((2.04,-5.73,6.138),(2.073,11.42,.401),'glaze')
        k.ribbon(2.04,-5.69,6.371,.102,11.21,'alloy')
        k.bar((-5.36,-8.69,6.47),(1.027,-.649,6.47),.25,.406,'bronze')
        k.bar((1.027,-.649,6.47),(5.36,-6.74,6.47),.25,.406,'zinc')
        k.bar((-5.36,1.79,6.239),(5.36,1.79,6.239),.266,.63,'iron')
    k.finish()
    k=Kit('ReturnLow',(.7,0,19),'Economy • identical pressure-line axis, no near clamps, five-sided profile.')
    for j in range(2):
        x=j*.46
        k.tube([(x,.0,-1.6),(x,.42,-1.6),(x,.56,-1.451),(x,.56,1.47),(x,.42,1.62),(x,0.,1.62)],.087,'bronze' if j else 'zinc',5)
    k.finish()

def stairwell():
    k=Kit('DripEdge',(-10,0,28),'Utility annex • forged lintels, corner posts, barge roof, elevated service plinths.')
    for side in [-1.,1.]:
        k.origin(ry(pi*.5*(side+1.)))
        for u in [-1.63,1.63]:
            k.block((u,1.235,1.707),(.154,2.281,.052),'strap')
            k.block((u,.337,1.729),(.18,.198,.063),'bronze',.024)
            k.block((u,2.263,1.729),(.18,.198,.063),'bronze',.024)
        k.block((0,2.376,1.713),(3.483,.071,.075),'zinc')
        k.block((0,2.521,1.814),(3.763,.114,.029),'iron')
        k.ribbon(0,2.491,1.834,3.701,.027,'alloy')
        k.origin(ry(pi*.5*side))
        k.block((0,2.527,1.889),(3.613,.119,.022),'iron')
        k.ribbon(0,2.49,1.909,3.56,.032,'copper')
        k.block((0,.314,1.767),(3.278,.116,.058),'strap')
        for x in [-1.446,1.446]:
            k.block((x,1.325,1.78),(.056,2.174,.071),'copper')
            for y in [.504,1.723,2.246]: k.block((x,y,1.797),(.116,.059,.092),'chrome')
    k.origin()
    for dx in [-1.246,-.063]:
        k.block((dx,1.139,1.711),(.082,2.261,.063),'iron')
        k.block((dx,.552,1.745),(.062,.53,.046),'alloy')
    k.block((-.653,2.315,1.768),(1.421,.089,.211),'zinc',b=rx(.125))
    for q in range(6):
        x=-1.393+q*.531
        k.box_top((x,2.58,.816),(.044,.023,.995),'zinc')
    k.finish()

def live_material():
    """Retain the channel packing as editable Blender nodes; no linked files.
    Generated after the compact runtime export so no duplicate PNG is in GLB.
    """
    tree=paint.node_tree
    bs=tree.nodes.get('Principled BSDF')
    tree.links.new(a.outputs['Color'],bs.inputs['Base Color'])
    bs.location=(620,140)
    tree.nodes.get('Material Output').location=(945,140)
    a.location=(-876,564)
    def node(kind,name,x,y):
        t=tree.nodes.new('ShaderNode'+kind);t.label=name;t.location=(x,y);return t
    def link(src,dst):tree.links.new(src,dst)
    def calc(op,name,x,y,first,second):
        n=node('Math',name,x,y);n.operation=op;n.width=153
        for i,v in enumerate((first,second)):
            if isinstance(v,float):n.inputs[i].default_value=v
            else:link(v,n.inputs[i])
        return n.outputs[0]
    spec=node('UVMap','R / 1−M (negative = marker)',-1176,118)
    spec.uv_map='Metallurgy'
    sep=node('SeparateXYZ','Physical attributes',-950,118)
    link(spec.outputs[0],sep.inputs[0])
    metal=calc('SUBTRACT','Metal fraction',-707,166,1.,sep.outputs['Y'])
    select=calc('GREATER_THAN','Select marker glass',-516,145,metal,1.)
    m=node('MixRGB','Enamel uses M=.16',-263,194)
    link(select,m.inputs[0]);link(metal,m.inputs[1]);m.inputs[2].default_value=(.16,.16,.16,1.)
    link(m.outputs[0],bs.inputs['Metallic'])
    pulse=calc('SUBTRACT','Signal intensity',-706,-21,0.,sep.outputs['Y'])
    link(calc('MAXIMUM','Marker mask',-514,-55,pulse,0.),bs.inputs['Emission Strength'])
    link(a.outputs['Color'],bs.inputs['Emission Color'])
    weather=node('UVMap','Metric chart',-1392,-425);weather.uv_map='WeatherMeters'
    pic=node('TexImage','Rolled steel • 1 metre',-1168,-395)
    pic.image=bpy.data.images.load(str(here.parent/'Verdigris.png'))
    pic.image.colorspace_settings.name='Non-Color'
    pic.image.pack()
    pic.image.filepath='//../Verdigris.png'
    link(weather.outputs[0],pic.inputs['Vector'])
    split=node('SeparateColor','RG slope / B salt',-839,-405)
    link(pic.outputs[0],split.inputs[0])
    comb=node('CombineColor','Tangent normal',-606,-408)
    for j in range(2):link(split.outputs[j],comb.inputs[j])
    comb.inputs[2].default_value=1.
    nm=node('NormalMap','Satin rolled finish',-338,-434)
    nm.uv_map='WeatherMeters';nm.inputs['Strength'].default_value=.52
    link(comb.outputs[0],nm.inputs['Color']);link(nm.outputs[0],bs.inputs['Normal'])
    residue=calc('SUBTRACT','Oxidised areas',-604,-692,.5,split.outputs[2])
    scuff=calc('MULTIPLY','Variation',-350,-700,residue,.16)
    link(calc('ADD','Finish roughness',177,-128,sep.outputs['X'],scuff),bs.inputs['Roughness'])

def export():
    scene=bpy.context.scene
    scene.unit_settings.system='METRIC';scene.render.engine='BLENDER_EEVEE_NEXT'
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=='VIEW_3D':
                s=area.spaces.active;s.shading.color_type='VERTEX';s.region_3d.view_distance=47.
                s.region_3d.view_location=(0.,-12.,0.)
    print('TOTAL',len(count),'meshes,',sum(count.values()),'triangles')
    # Export active RGBA before wiring RGB in the editor material: Blender
    # otherwise drops alpha, which here holds AO, not transparency.
    bpy.ops.export_scene.gltf(filepath=str(here.parent/'Brazen.glb'),export_format='GLB',
        export_vertex_color='ACTIVE',export_normals=True,export_texcoords=True,export_animations=False,
        export_cameras=False,export_lights=False,export_yup=True,export_extras=False)
    live_material()
    bpy.ops.wm.save_as_mainfile(filepath=str(here/'Brazen.blend'),compress=True,relative_remap=False)
if __name__=='__main__':
    station_masonry();mainsail();coping();compressor();return_line()
    practice();luggage();f9_blocks();platform();hoist();shade();bridges();lightswell();stairwell();export()
