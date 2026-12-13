"""ROOFLINE • HARBOR WORKS. Original, hand-authored solid models for Godot.

Bake with Blender 4.3+: blender -b --factory-startup --python studio.py
Coordinates in this construction script are metres, Y up, front +Z.
The editable .blend is arranged as a small catalogue; Godot only uses
the local mesh coordinates, never the catalogue's object positions.
"""
import bpy, math, os
from math import sin, cos, pi, tau
from pathlib import Path
from mathutils import Vector as V, Matrix
HERE=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
palette={
 # Finish: 0 matte exterior, 1 bright aluminium, 2 enamel, 3 coated glass,
 # 4 lamp, 5 marker, 6 tintable paint, 7 concrete.
 'rotor':('a2b4b4',8), 'ivory':('e4dfca',2), 'glacier':('b4c6c6',2), 'steel':('7a8e92',1),
 'warm':('a2a79f',1), 'silver':('c9d2cf',1), 'zinc':('58737a',1),
 'walk':('36434a',0), 'rubber':('1e2b30',0), 'cavity':('0f1a20',0),
 'tarmac':('27393e',2), 'black':('273137',1), 'gold':('f09632',2),
 'enamel':('a25332',2), 'oxide':('b2432d',2), 'teal':('53bfb8',2),
 'white':('f0ede2',0), 'petrol':('285060',2), 'marine':('387078',2),
 'coat':('b75d39',6), 'cream':('e1d7bd',0), 'blue':('668a9b',1),
 'pale':('d0d1c0',7), 'concrete':('9c9990',7), 'slate':('5d7078',7),
 'glass':('193c4c',3), 'powder':('d1d6c9',2), 'brass':('ba7651',1),
 'frost':('aac1c1',1), 'green':('445f48',0),
 'lamp':('ffe1a7',4), 'mint':('8ff6dc',4), 'beacon':('ff6630',5),
 'honey':('efa84b',2), 'jade':('469791',2), 'shadow':('334b55',0),
 'gray':('889591',0), 'amber':('eda64d',4), 'sienna':('774634',0),
}
def linear(s):
 def chan(x):
  x=int(x,16)/255
  return x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4
 return [chan(s[i:i+2]) for i in [0,2,4]]
paint=bpy.data.materials.new("Harbor Works • pigments")
paint.use_nodes=True
nodes=paint.node_tree.nodes
attr=nodes.new('ShaderNodeVertexColor');attr.layer_name='Coat';attr.location=(-250,-120)
paint.node_tree.links.new(attr.outputs['Color'],nodes['Principled BSDF'].inputs['Base Color'])
nodes['Principled BSDF'].inputs['Roughness'].default_value=.52
def orient(u,v,w):
 return Matrix((V(u),V(v),V(w))).transposed()
I=Matrix.Identity(3)
X=V((1.,0.,0.));Y=V((0.,1.,0.));Z=V((0.,0.,1.))
def Rx(a):return Matrix.Rotation(a,3,'X')
def Ry(a):return Matrix.Rotation(a,3,'Y')
def Rz(a):return Matrix.Rotation(a,3,'Z')
def xyz(v):return (v.x,-v.z,v.y)
class Kit:
 def __init__(self,name,position,details):
  self.name=name; self.tier=0; self.position=V(position)
  self.layers=[([],[],[],[]),([],[],[],[])]
  self.details=details
 def detail(self,on=True): self.tier=int(on)
 def obj(self,vs,fs,mat,fade=1.,smooth=False):
  points,faces,finishes,sm=self.layers[self.tier]
  start=len(points); points.extend([xyz(V(a)) for a in vs])
  faces.extend([[start+j for j in f] for f in fs]);finishes.extend([(mat,fade)]*len(fs)); sm.extend([smooth]*len(fs))
 def ring(self,p,loops,m,rot=I,fade=1.,cap=True,smooth=False):
  vs=[];fs=[];n=len(loops[0])
  for i,loop in enumerate(loops):
   vs.extend([V(p)+rot@V(c) for c in loop])
   if i:
    a=(i-1)*n;b=i*n
    for j in range(n):
     j2=(j+1)%n
     fs.append((a+j,a+j2,b+j2,b+j))
  if cap:fs.extend([tuple(reversed(range(n))),tuple(range(b,b+n))])
  self.obj(vs,fs,m,fade,smooth)
 def box(self,p,size,m,b=0.,rot=I,fade=1.):
  a,h,c=V(size)*.5
  b=min(b,min(a,h,c)*.87)
  def layer(x,y,z,r):
   if r>0:
    return [(x,y,z-r),(x,y,-z+r),(x-r,y,-z),(-x+r,y,-z),(-x,y,-z+r),(-x,y,z-r),(-x+r,y,z),(x-r,y,z)]
   return [(x,y,z),(x,y,-z),(-x,y,-z),(-x,y,z)]
  if b>0:
   loops=[layer(a-b,-h,c-b,b*.40),layer(a,-h+b,c,b),layer(a,h-b,c,b),layer(a-b,h,c-b,b*.40)]
  else:loops=[layer(a,-h,c,0),layer(a,h,c,0)]
  self.ring(p,loops,m,rot,fade)
 def drum(self,p,profile,m,n=12,rot=I,fade=1.,cap=True):
  self.ring(p,[[(r*cos(tau*i/n),h,-r*sin(tau*i/n)) for i in range(n)] for h,r in profile],m,rot,fade,cap)
 def cyl(self,p,r,h,m,n=12,rot=I,fade=1.):
  self.drum(p,[(-h*.5,r),(h*.5,r)],m,n,rot,fade)
 def pipe(self,a,b,r,m,n=8,fade=1.):
  a,b=V(a),V(b);v=b-a
  self.cyl((a+b)*.5,r,v.length,m,n,Y.rotation_difference(v.normalized()).to_matrix(),fade)
 def rail(self,a,b,w,d,m,fade=1.):
  a,b=V(a),V(b);v=b-a
  y=v.normalized()
  z=Z if abs(Z.dot(y))<.94 else X
  x=y.cross(z).normalized(); z=x.cross(y)
  self.box((a+b)*.5,(w,v.length,d),m,rot=orient(x,y,z),fade=fade)
 def finish(self):
  collection=bpy.data.collections.new(self.name)
  bpy.context.scene.collection.children.link(collection)
  for i,(vs,fs,finishes,sm) in enumerate(self.layers):
   if not vs: continue
   name=self.name+('Near' if i else 'Core')
   mesh=bpy.data.meshes.new(name)
   mesh.from_pydata(vs,[],fs)
   mesh.update()
   ob=bpy.data.objects.new(name,mesh);collection.objects.link(ob)
   ob.location=xyz(self.position);ob['Design notes']=self.details
   ob['Distance tier']='Near details' if i else 'Persistent shape'
   mesh.materials.append(paint)
   uv=mesh.uv_layers.new(name='Finish')
   color=mesh.color_attributes.new(name='Coat',type='FLOAT_COLOR',domain='CORNER')
   uv=mesh.uv_layers['Finish']
   for poly in mesh.polygons:
    mat,fade=finishes[poly.index]
    srgb,kind=palette[mat]
    lin=linear(srgb)
    # A restrained baked contact falloff on the undersides of housings.
    dark=fade*(1.0-.27*max(0.,-poly.normal.z))
    for idx in poly.loop_indices:
     color.data[idx].color=(*[q*dark for q in lin],1.)
     uv.data[idx].uv=((kind+.5)/8.,1.-fade)
   mesh.color_attributes.active_color=color
   mesh.calc_loop_triangles()
   print(name,len(vs),'vertices',len(mesh.loop_triangles),'triangles')
def chiller():
 k=Kit('Chiller',(0,0,0),'Dock compressor • intake cone, seven airfoils, safety grille, copper feed and service latch')
 # Origin is the bottom of the pressure case, .12 m above the surface.
 k.box((0,.605,0),(2.05,1.21,1.72),'powder',.044)
 k.box((0,1.225,0),(2.095,.067,1.765),'silver')
 k.box((0,.083,0),(2.055,.071,1.732),'zinc')
 for x in (-.68,.68): k.box((x,-.058,0),(.225,.124,1.694),'rubber')
 # Left return-air plenum: a shallow charcoal sheet, retained through LOD.
 k.box((-1.026,.665,.0),(.013,.764,1.386),'tarmac')
 k.box((-.21,.625,.865),(1.485,.88,.028),'cavity')
 k.box((.72,.619,.873),(.397,.93,.041),'zinc')
 k.box((.72,.626,.891),(.346,.87,.02),'glacier')
 k.box((.72,.91,.909),(.28,.146,.027),'rubber')
 k.box((.72,.91,.926),(.17,.027,.006),'mint')
 k.cyl((-.278,1.267,.018),.590,.036,'rubber',20)
 k.detail()
 for i in range(9):
  k.box((-1.042,.351+i*.077,0),(.045,.019,1.306),'zinc',rot=Rz(-.32))
 for v in (-.64,.64):k.box((-1.069,.663,v),(.024,.712,.024),'silver')
 k.box((-1.073,.708,.387),(.011,.166,.339),'ivory')
 k.box((-1.081,.749,.387),(.011,.046,.284),'oxide')
 for v in [.281,.383,.485]:k.box((-1.084,.681,v),(.01,.035,.067),'walk')
 for i in range(11):
  k.box((-.21,.268+i*.071,.899),(1.4,.025,.093),'steel',rot=Rx(.39))
 for x in (-.785,-.2,.372):k.box((x,.623,.947),(.02,.80,.022),'zinc')
 for z in (-.36,.36):
  k.box((1.031,.647,z),(.022,.982,.696),'zinc')
  for i in range(8):k.box((1.047,.362+i*.082,z),(.049,.027,.614),'glacier',rot=Rz(.27))
 for x in (-.98,.557,.881):
  for y in (.213,1.047):
   k.cyl((x,y,.918),.021,.019,'silver',6,Rx(pi/2))
 k.box((.75,.58,.917),(.052,.171,.029),'black')
 k.box((.74,.36,.917),(.24,.077,.012),'gold')
 for x in (.7,.77):k.box((x,.36,.926),(.025,.074,.009),'rubber',rot=Rz(-.4))
 for x in (-.708,-.42,.43,.70):
  k.box((x,1.256,-.835),(.058,.026,.067),'rubber')
 hub=V((-.278,1.288,.018))
 k.drum(hub,[(0,.592),(.036,.568),(.036,.520),(.008,.508)],'steel',28,cap=False)
 for i in range(7):
  r=Ry(i*tau/7)
  # Actual twisted airfoils rather than a flat rotor decal.
  orig=[V(p) for p in [(.087,.019,-.05),(.225,.013,-.13),(.433,.008,-.21),(.481,.006,-.10),(.47,.020,-.036),(.33,.025,.03),(.12,.024,.047)]]
  q=[hub+r@v for v in orig]
  k.obj(q,[tuple(reversed(range(len(q))))],'rotor')
 k.drum(hub,[(.010,.108),(.052,.104),(.064,.087)],'silver',14)
 for j in range(6):
  d=Ry(j*pi/6)@X*.548
  k.rail(hub-d+Y*.049,hub+d+Y*.049,.012,.014,'warm')
 for n in [.17,.256,.34,.431,.514]:
  k.drum(hub,[(.049,n+.006),(.057,n+.006),(.057,n-.006)],'warm',20,cap=False)
 for j in [0,1]:
  x=.573+j*.2
  k.pipe((x,1.27,-.418),(x,1.27,.515),.046,'brass')
  for z in (-.33,.43): k.cyl((x,1.27,z),.057,.048,'rubber',8,Rx(pi/2))
 for j in range(7): k.box((-.18,.464+j*.079,-.872),(1.35,.024,.028),'zinc')
 k.finish()
def valve():
 k=Kit('Tank',(4,0,0),'Old Northbank tower • tapered chime, galvanized compression rings and access cage')
 for xx in (-.78,.78):
  for zz in (-.78,.78):
   k.box((xx,.64,zz),(.17,1.28,.17),'enamel')
   k.box((xx,.075,zz),(.24,.15,.24),'rubber')
 k.drum((0,0,0),[(1.02,1.15),(1.132,1.275),(3.411,1.275),(3.529,1.18)],'steel',20)
 for h in [1.11,1.5,2.26,3.06,3.45]:k.drum((0,h,0),[(-.043,1.307),(.043,1.307)],'black',20,cap=False)
 k.drum((0,0,0),[(3.501,1.31),(3.57,1.314),(3.66,.29)],'silver',24)
 k.cyl((0,3.738,0),.23,.23,'black',12)
 k.detail()
 for i in range(16):
  a=Ry(i*pi/8)
  k.box(a@V((0,2.25,1.277)),(.016,2.19,.02),'zinc',rot=a)
 for i in range(9):k.pipe((-.275,.24+i*.38,1.49),(.275,.24+i*.38,1.49),.031,'silver')
 for s in (-1.,1.):
  k.pipe((s*.27,.025,1.49),(s*.27,3.784,1.49),.039,'brass')
  k.rail((-.78,.18,s*.78),(.78,1.16,s*.78),.088,.092,'enamel')
  k.rail((s*.78,.18,-.78),(s*.78,1.16,.78),.088,.092,'steel')
  for y in [1.39,2.62,3.47]:
   k.box((s*.27,y,1.365),(.058,.044,.249),'silver')
 k.box((0,2.874,-1.282),(.698,.169,.032),'ivory')
 for a in range(-1,2):
  k.box((a*.122,2.874,-1.304),(.067,.146,.023),'enamel',rot=Rz(.35))
 k.finish()
def freight():
 k=Kit('Freight',(9,0,0),'Short sea freight unit • pressed panels, welded corners, four locking bars')
 k.box((0,1.03,0),(4.149,2.06,2.299),'coat',.034)
 for z in (-1.155,1.155):
  for y in (.093,2.004):k.box((0,y,z),(4.20,.11,.094),'tarmac')
  k.box((0,1.84,z),(3.83,.07,.06),'coat',fade=.79)
 k.box((2.068,1.05,0),(.026,1.919,.041),'rubber')
 k.detail()
 for s in (-1,1):
  for j in range(14):
   x=(j-6.5)*.274
   # Only the three visible faces of each pressed channel. Ends tuck
   # into the painted beams. No duplicate hidden wall under the wall.
   section=[(-.058,1.146),(-.038,1.195),(.038,1.195),(.058,1.146)]
   vert=[V((x+a,y,s*b)) for y in [.14,1.962] for a,b in section]
   faces=[(i,i+1,i+5,i+4) for i in range(3)]
   if s<0:faces=[tuple(reversed(f)) for f in faces]
   k.obj(vert,faces,'coat',.83)
  for xx in (-2.,2.):
   for h in (.093,2.00):k.box((xx,h,s*1.158),(.145,.142,.124),'steel')
  for z in (.53,.91):
   k.pipe((2.105,.12,s*z),(2.105,1.98,s*z),.032,'silver')
   for y in (.198,.845,1.89):k.box((2.113,y,s*z),(.078,.067,.115),'zinc')
  k.box((2.17,.86,s*.698),(.046,.056,.34),'silver')
  for i in range(4):k.box((2.092,.32+i*.449,s*1.081),(.068,.106,.173),'rubber')
 for i in range(12):
  k.box((.27*(i-5.5),2.061,-.26),(.093,.031,1.40),'coat',fade=.81)
 k.finish()
def workshop():
 k=Kit('Annex',(15,0,0),'Clad rooftop stairwell • folded drip edge, mechanical service door and swaged ladder')
 k.box((0,1.24,0),(3.5,2.48,3.35),'coat',.032)
 k.box((0,.123,0),(3.54,.221,3.394),'tarmac')
 k.box((0,2.511,0),(3.76,.120,3.61),'silver')
 k.box((-.65,1.049,1.699),(1.038,2.088,.049),'cavity')
 k.box((-.65,1.028,1.722),(.922,1.995,.060),'petrol')
 k.box((-.65,2.205,1.746),(.67,.137,.151),'rubber')
 k.box((-.65,2.19,1.827),(.51,.066,.042),'lamp')
 k.box((.82,1.4,1.714),(.961,.748,.084),'rubber')
 k.detail()
 for s in (-1.,1.):
  for xx in (-1.66,1.66):
   k.box((xx,1.211,s*1.679),(.101,2.328,.04),'warm')
  for n in range(7):
   u=-1.5+n*.50
   k.box((1.751*s,1.256,u),(.011,2.322,.016),'walk')
  for n in range(8):
   u=-1.45+n*.416
   k.box((u,1.256,1.674*s),(.015,2.322,.013),'shadow')
 for i in range(7):k.box((.82,1.137+i*.084,1.772),(.852,.032,.085),'steel',rot=Rx(.33))
 for s in (-1,1):
  for y in (.272,1.42,2.371):k.box((-1.813,y,.27*s),(.217,.068,.076),'black')
  k.pipe((-1.91,.052,.27*s),(-1.91,2.771,.27*s),.034,'zinc')
  k.pipe((-1.91,2.771,.27*s),(-1.758,2.56,.27*s),.035,'zinc')
 for i in range(8):k.pipe((-1.91,.206+i*.34,-.27),(-1.91,.206+i*.34,.27),.033,'silver')
 for i in range(3):
  k.box((-1.076,.393+i*.659,1.766),(.063,.119,.036),'steel')
 k.box((-.37,1.12,1.766),(.088,.227,.036),'rubber')
 k.pipe((-.38,1.135,1.804),(-.528,1.135,1.804),.025,'silver')
 k.box((-.65,.227,1.764),(.794,.242,.022),'steel')
 for i in range(5):k.box((-.65,.193+i*.029,1.778),(.68,.014,.008),'walk')
 k.finish()
def vault():
 k=Kit('Vault',(0,0,6),'Vault block • bright grab rail, chamfered porcelain core and rubberised inserts; normalized to w × h × .52 m')
 k.box((0,.484,0),(.994,.968,.518),'slate',.029)
 k.box((0,.522,.261),(.862,.786,.009),'petrol')
 k.box((0,.522,-.261),(.862,.786,.009),'petrol')
 k.box((0,1.0,0),(1.012,.07,.559),'teal')
 k.box((0,.935,0),(1.005,.037,.55),'rubber')
 k.detail()
 for sg in (-1.,1.):
  for x in (-.36,.36):
   k.box((x,.51,sg*.276),(.029,.563,.018),'ivory',rot=Rz(-.085))
   k.box((x+.037,.51,sg*.276),(.009,.564,.018),'jade',rot=Rz(-.085))
  for y in (.105,.867):
   k.box((0,y,sg*.268),(.872,.016,.010),'steel')
   for x in (-.407,.407):k.cyl((x,y,sg*.282),.012,.018,'silver',6,Rx(pi/2))
  for kx in (-.25,.25):k.box((kx,.29,sg*.268),(.008,.252,.008),'tarmac')
  for n in range(5):
   k.box((-.15+.029*n,.182,sg*.271),(.017,.052,.008),'gold' if n%2==0 else 'rubber',rot=Rz(-.215))
 k.finish()
def lowpass():
 k=Kit('SlideGate',(4,0,6),'Clearance arch • anti-impact fluorescent rubber, gate dial and light strip')
 for x in [-1.12,1.12]:
  k.box((x,.73,0),(.21,1.46,.724),'tarmac')
  k.box((x,.295,0),(.23,.438,.745),'gold')
  k.box((x,.081,0),(.25,.154,.759),'rubber')
 k.box((0,1.35,0),(2.58,.5,.75),'petrol',.032)
 k.box((0,1.118,0),(2.559,.072,.78),'teal')
 k.box((0,1.567,0),(2.598,.067,.761),'warm')
 k.detail()
 for s in (-1.,1.):
  k.box((0,1.315,.376*s),(1.43,.264,.032),'tarmac')
  k.box((0,1.166,.391*s),(2.011,.022,.027),'mint')
  for x in (-.988,.988):
   k.box((x,1.356,.391*s),(.072,.26,.034),'ivory',rot=Rz(.32))
   k.box((x+.109,1.356,.391*s),(.032,.26,.034),'gold',rot=Rz(.32))
  for x in (-1.12,1.12):
   for i in range(3):k.box((x,.184+i*.125,.373*s),(.177,.045,.013),'rubber',rot=Rz(-.28))
   k.box((x,.672,s*.367),(.173,.234,.020),'black')
   k.box((x,.681,s*.374),(.143,.052,.017),'steel')
   k.box((x,.955,s*.367),(.127,.14,.033),'zinc')
   k.cyl((x,.955,s*.394),.032,.026,'silver',8,Rx(pi/2))
 for i in range(7):k.box((-.75+i*.25,1.605,0),(.126,.027,.63),'gold' if i%2==0 else 'rubber',rot=Ry(.37))
 k.finish()
def climbing():
 k=Kit('BankWall',(9,0,8),'Wall-run panel • sandwich concrete, folded cassette edges and cast shoes')
 k.box((0,2.30,0),(.498,4.6,11.50),'slate',.032)
 k.box((0,4.642,0),(.547,.128,11.589),'walk',.022)
 for s in (-1.,1.):
  k.box((.253*s,1.882,0),(.017,.409,11.47),'petrol')
  k.box((.258*s,2.122,0),(.019,.064,11.47),'teal')
  k.box((.262*s,.195,0),(.042,.178,11.46),'rubber')
  k.box((0,2.24,s*5.699),(.527,4.471,.092),'tarmac')
 k.detail()
 for s in (-1.,1.):
  for j in range(6):
   z=-5.641+j*2.255
   k.box((s*.252,2.301,z),(.024,4.548,.032),'steel')
   k.box((s*.253,2.301,z+.026),(.021,4.548,.014),'walk')
   for y in [.411,1.286,3.047,4.149]:
    k.box((s*.252,y,z-.075),(.013,.077,.077),'zinc')
    k.cyl((s*.266,y,z-.075),.021,.021,'silver',5,Rz(pi/2))
  for i in range(8): k.box((s*.266,1.881,-4.3+i*1.24),(.021,.297,.14),'ivory',rot=Rx(-.43))
  k.box((s*.257,4.085,0),(.051,.068,11.48),'steel')
  for z in (-3.24,3.24):
   k.box((s*.269,3.851,z),(.073,.152,1.696),'walk',.019)
   k.box((s*.315,3.831,z),(.036,.074,1.543),'lamp')
  for z in (-5.248,5.248):
   k.box((s*.258,2.94,z),(.029,.694,.38),'petrol')
   for n in range(3):k.box((s*.278,2.776+n*.152,z),(.013,.063,.292),'gold',rot=Rx(-.27))
 for s in [-1.,1.]:
  for j in range(12): k.box((0,.28+j*.346,s*5.754),(.357,.152,.026),'honey' if j%4==1 else 'steel',rot=Rz(-.295))
 k.finish()
def relay():
 k=Kit('Relay',(-9,0,0),'Marine-band tower • four-foot lattice, stepped ceramic antennae, twin dishes and service decks; 31.5 m standard')
 k.box((0,.77,0),(3.65,1.54,3.65),'concrete',.058)
 k.box((0,1.51,0),(3.74,.09,3.74),'tarmac')
 for j in range(4):
  R=Ry(j*pi/2)
  for i in range(12):
   a=1.72-.119*i; b=a-.119; y=1.56+i*2.016; yy=y+2.016
   m='oxide' if (i//2)%2==0 else 'ivory'
   p,q,r,s=[R@V(u) for u in [(-a,y,a),(a,y,a),(-b,yy,b),(b,yy,b)]]
   k.pipe(p,r,.135-i*.006,m,7)
   k.rail(p,q,.130,.096,m)
   k.rail(p,s,.091,.091,m)
   k.rail(q,r,.091,.091,m)
 for i,y in enumerate([7.608,15.672,21.72]):
  r=[2.439,1.957,1.473][i]
  k.drum((0,y,0),[(-.49,r*.60),(-.185,r),(.15,r)],'petrol',16)
  k.cyl((0,y+.152,0),r+.012,.068,'lamp',16)
  k.cyl((0,y+.239,0),r+.027,.097,'oxide',16)
  for j in range(12):
   a,b=tau*j/12,tau*(j+1)/12
   u,v=Ry(a)@X*r,Ry(b)@X*r
   k.pipe(u+Y*(y+.24),u+Y*(y+1.057),.039,'silver',5)
   k.rail(u+Y*(y+1.057),v+Y*(y+1.057),.064,.065,'ivory')
 for i in range(6):
  k.cyl((0,26.01+1.01*i,0),.24-.021*i,1.02,'oxide' if i%2==0 else 'ivory',10)
 k.cyl((0,31.435,0),.142,.224,'beacon',10)
 for i in range(4):
  a=Ry(i*pi/2)
  for y,thick in [(18,.917),(23.64,.666)]:
   k.box(a@V((0,y,thick)),(.26,1.77,.143),'ivory',.046,a)
   k.box(a@V((0,y,thick+.074)),(.084,.54,.033),'gray',rot=a)
 for y,j in [(9.,-1),(12.,1),(17.6,-1)]:
  o=V((j*(1.66-.038*y),y,.836))
  r=Rz(-j*1.35)@Rx(.28)
  k.drum(o,[(0,.18),(.136,.408),(.286,.613),(.316,.644)],'powder',18,r)
  k.drum(o,[(.317,.60),(.324,.666)],'glacier',18,r)
  k.cyl(o+r@Y*.567,.051,.526,'black',8,r)
  k.cyl(o+r@Y*.843,.093,.161,'gold',8,r)
 k.finish()
def skyline():
 # All skyline kit origins are on the old roof-cap centre. Width and depth
 # are 20 m in local coordinates. Height stays independent of tower width.
 k=Kit('Lantern',(-42,0,-24),'Skyline signature • north gate; an open skybridge, stepped ribs and mast')
 k.box((0,.63,0),(19.97,1.26,19.9),'shadow')
 k.box((0,1.42,0),(19.58,.384,19.65),'lamp')
 for s in (-1.,1.):
  k.box((s*6.29,7.85,0),(5.83,13.45,15.65),'glass',.76)
  for z in (-1.,1.):
   k.box((s*7.894,5.085,z*7.833),(.744,21.78,.32),'steel')
   k.box((s*7.90,5.308,z*8.05),(.23,21.64,.1),'amber')
   k.box((s*4.124,9.11,z*7.901),(.359,15.76,.249),'ivory')
  k.box((s*6.2,15.089,0),(6.099,.86,15.448),'silver')
  k.box((s*6.2,15.685,0),(6.179,.326,15.47),'lamp')
  k.box((s*7.91,17.397,0),(.749,3.13,15.45),'petrol')
  k.box((s*7.92,21.15,5.1),(.37,10.21,.37),'zinc')
  k.box((s*7.92,26.386,5.1),(.55,.49,.55),'beacon')
 k.box((0,13.616,0),(9.9,2.821,11.275),'glass')
 k.box((0,11.982,0),(9.9,.531,11.412),'lamp')
 for x in [-2.81,-1.403,0.,1.403,2.81]:
  k.box((x,13.662,5.718),(.239,2.82,.21),'silver')
 k.finish()
 k=Kit('Spire',(-15,0,-24),'Skyline • nested octagonal crown and off-axis navigation blade')
 k.drum((0,0,0),[(0,9.2),(2.2,9.2),(5.65,6.99),(8.35,6.87)],'glass',8)
 k.cyl((0,2.227,0),9.331,.452,'steel',8)
 k.cyl((0,2.52,0),9.2,.227,'lamp',8)
 k.cyl((0,8.443,0),6.994,.46,'silver',8)
 for i in range(4):
  a=Ry(i*pi*.5); k.rail(a@V((9.1,.1,0)),a@V((5.85,10.455,0)),.46,.767,'steel')
 k.drum((0,0,0),[(8.66,4.21),(13.91,2.22)],'petrol',8)
 k.cyl((0,13.954,0),2.32,.467,'lamp',8)
 k.box((0,18.991,0),(.30,10.021,.30),'steel')
 k.box((0,24.21,0),(.386,.569,.386),'beacon')
 k.finish()
 k=Kit('Shale',(11,0,-24),'Skyline • stair-step service roof with an offset glazing ribbon')
 k.box((0,2.649,0),(16.478,5.298,16.20),'shadow')
 k.box((0,4.66,0),(16.639,.798,16.299),'glass')
 k.box((0,5.426,0),(16.754,.368,16.54),'steel')
 k.box((-2.1,7.29,-.5),(10.045,3.48,12.973),'glass')
 k.box((-2.1,9.121,-.5),(10.132,.27,13.089),'lamp')
 k.box((-3.3,10.027,-1.),(6.65,1.7,10.569),'steel')
 k.finish()
def export():
 file=HERE.parent/'HarborWorks.glb'
 bpy.context.scene.render.engine='BLENDER_EEVEE_NEXT'
 bpy.context.scene.unit_settings.system='METRIC'
 for screen in bpy.data.screens:
  for area in screen.areas:
   if area.type=='VIEW_3D':
    area.spaces.active.shading.color_type='VERTEX'
    area.spaces.active.region_3d.view_distance=50.
    area.spaces.active.region_3d.view_location=(0,4,5)
 bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'HarborWorks.blend'),compress=True)
 bpy.ops.export_scene.gltf(filepath=str(file),export_format='GLB',export_vertex_color='ACTIVE',
  export_normals=True,export_texcoords=True,export_animations=False,export_cameras=False,
  export_lights=False,export_yup=True,export_extras=False)
if __name__=='__main__':
 chiller();valve();freight();workshop();vault();lowpass();climbing();relay();skyline();export()
