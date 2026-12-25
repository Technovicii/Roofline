"""ROOFLINE/Street Works. blender --background --factory-startup --python workbench.py
Original shop hardware. Units in m, looking down +Y. Green/amber jewels,
carriages and balance rockers are independent exchangeable pieces.
"""
from pathlib import Path
import bpy, math, random
from mathutils import Vector, Matrix
from math import cos,sin,pi,tau
dest=Path(__file__).resolve().parent.parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
rng=random.Random(37219)
brass='#ce9449'; bronze='#754027';bright='#fad689'; edge='#b79162';slate='#293844';iron='#536371';bark='#693726';bone='#efdda8';red='#b34528';glass='#7fcfbc';black='#101920';green='#21494b';blue='#244052';chrome='#c5c9be'
def linear(h):
 return [((int(h[i:i+2],16)/255+.055)/1.055)**2.4 for i in (1,3,5)]
verts=[]; faces=[];colors=[]; smooth=[]
def face(points,shade,sm=False):
 faces.append(tuple(points));colors.append(shade);smooth.append(sm)
def finish(name,pos):
 print(name,flush=True)
 m=bpy.data.meshes.new(name+'_CNC')
 m.from_pydata(verts,[],faces);m.update()
 ob=bpy.data.objects.new(name,m);scene.collection.objects.link(ob)
 ob.location=pos
 uv=m.uv_layers.new(name='Weather')
 col=m.color_attributes.new(name='patina',type='BYTE_COLOR',domain='CORNER')
 uv=m.uv_layers.active
 for poly,tint,sm in zip(m.polygons,colors,smooth):
  tint3=linear(tint)
  metal=tint in (brass,bronze,bright,edge,iron,chrome)
  poly.use_smooth=sm
  for i in poly.loop_indices:
   v=m.vertices[m.loops[i].vertex_index].co
   val=(.93+.05*cos(v.x*32+v.z*9)+sin(v.x*231+v.y*149+v.z*73)*.035)*(.86+.14*min(1,abs(v.y)*12))
   col.data[i].color=[min(1,a*val) for a in tint3]+[1.]
   uv.data[i].uv=(.91 if metal else .15, .4 if tint in (brass,bright,chrome) else .67)
 m.color_attributes.active_color=col
 verts.clear();faces.clear();smooth.clear();colors.clear()
 return ob
def ringmesh(rings,color,seg=0,caps=True,sm=False):
 n=len(rings[0]);v=len(verts)
 for ring in rings:verts.extend(ring)
 if caps:face(reversed(range(v,v+n)),color)
 for j in range(len(rings)-1):
  b=v+j*n
  for i in range(n):
   f=b+(i+1)%n
   face((b+i,f,f+n,b+i+n),seg[j] if seg else color,sm)
 if caps:
  b=v+(len(rings)-1)*n
  face(range(b,b+n),color)
def round_plate(x,y,z,w,h,depth,color,r=.012):
 # local +Z extrusion, mapped to the forward normal -Y.
 r=min(w*.22,h*.22,r); b=min(depth*.23,.005,r*.48)
 rings=[]
 for d,s in ((0,b),(b,0),(depth-b,0),(depth,b)):
  ring=[]
  for i,(sx,sz) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]):
   for part in range(4):
    angle=(i+part/3)*pi/2
    ring.append((x+sx*(w/2-r)+(r-s)*cos(angle),-y-d,z+sz*(h/2-r)+(r-s)*sin(angle)))
  rings.append(ring)
 ringmesh(rings,color)
def turn(p,axis,profile,c,n=24,seg=None,cap=True):
 base=Vector(p);axis=Vector(axis).normalized()
 u=axis.orthogonal().normalized();v=axis.cross(u)
 rings=[[base+axis*t+r*(cos(tau*i/n)*u+sin(tau*i/n)*v) for i in range(n)] for t,r in profile]
 ringmesh(rings,c,seg,cap,sm=n>10)
def rod(p,q,rad,c,n=10):
 p=Vector(p);v=Vector(q)-p
 turn(p,v,[(0,rad),(v.length,rad)],c,n)
def pin(x,y,z,r,d,c,n=24):
 turn((x,-y,z),(0,-1,0),[(0,r*.88),(.23*d,r),(.76*d,r),(d,r*.86)],c,n)
def cable(a,b,r,c):rod((a[0],-a[1],a[2]),(b[0],-b[1],b[2]),r,c)
def disc(x,z,r,y=.106,mark=True,clock=False):
 pin(x,y,z,r,.037,brass,40)
 pin(x,y+.032,z,r*.9,.013,black,40)
 pin(x,y+.04,z,r*.83,.009,bone,40)
 for j in range(24):
  a=j*tau/24
  if not clock and cos(a)<-.24:continue
  cable((x+r*.775*sin(a),y+.051,z+r*.775*cos(a)),(x+r*(.58 if j%2==0 else .69)*sin(a),y+.051,z+r*(.58 if j%2==0 else .69)*cos(a)),.0025 if j%2 else .0037,black)
 pin(x,y+.05,z,.014,.01,bronze)
 if mark:
  cable((x,y+.052,z),(x+r*.43,y+.052,z+r*.52),.005,red)
def wheel(x,z,r,y=.11):
 pin(x,y,z,.049,.055,iron)
 for j in range(6):
  a=j*tau/6
  cable((x,y+.066,z),(x+r*cos(a),y+.066,z+r*sin(a)),.009,brass)
 turn((x,-y-.066,z),(0,-1,0),[(-.009,r-.01),(-.013,r),(-.006,r+.011),(.007,r+.011),(.013,r),(.009,r-.01),(-.009,r-.01)],red,40,cap=False)
 pin(x,y+.058,z,.03,.03,bright,6)
def rocker_arm():
 cable((0,.014,0),(.29,.014,0),.012,brass)
 cable((0,.014,0),(-.29,.014,0),.012,brass)
 pin(0,.014,0,.038,.024,bright,12)
 cable((0,.017,0),(0,.017,.085),.006,red)
 for s in [-1,1]:
  x=.263*s
  pin(x,0,0,.018,.025,bronze)
  for j in range(3):
   a=j*tau/3
   cable((x,.014,0),(x+.087*cos(a),.014+.087*sin(a),-.152),.0028,edge)
  turn((x,-.014,-.199),(0,0,1),[(0,.019),(.01,.054),(.037,.087),(.044,.09),(.048,.093),(.051,.089),(.042,.082),(.021,.053),(.011,.01)],brass,30)
  if s==-1:
   for j in range(28):
    a=j*2.39;r=.011*math.sqrt(j)
    turn((x+cos(a)*r,-.014+sin(a)*r,-.177),(0,0,1),[(0,.018),(.03,.014),(.048-r*.44,.003)],rng.choice([green,bark,bronze]),6)
def shell(n):
 tone=[bark,green,red,blue,green,slate][n]
 round_plate(0,-.024,0,.91,.658,.064,black,.045)
 round_plate(0,.025,0,.89,.64,.047,tone,.043)
 round_plate(0,.07,0,.847,.595,.015,edge,.031)
 round_plate(0,.081,0,.831,.582,.018,slate if n!=0 else bark,.028)
 round_plate(0,.096,-.018,.792,.43,.012,black,.012)
 for x in [-.41,.41]:
  for z in [-.277,.277]:
   pin(x,.076,z,.016,.023,bronze,6)
   pin(x,.095,z,.011,.008,chrome)
   cable((x-.006,.103,z-.006),(x+.006,.103,z+.006),.0026,slate)
 # brass numbered notches and a raised signal bezel
 for i in range(n+1):
  round_plate(-.332+.028*i,.11,.244,.009,.038,.006,bright)
 pin(.339,.096,.243,.045,.035,brass)
 pin(.339,.13,.243,.034,.012,black)
 for j in range(9):
  round_plate(.003+.028*j,.099,.246,.012,.035,.011,black)
 # knurled bottom hinge
 cable((-.36,.108,-.261),(.36,.108,-.261),.011,bronze)
 for x in [-.28,.23]:
  cable((x,.108,-.261),(x+.084,.108,-.261),.017,brass)
 if n==0:
  round_plate(0,.11,-.035,.035,.335,.028,brass)
  round_plate(0,.103,-.212,.78,.04,.215,bronze)
  for i in range(7):
   a=(i-3)*.139
   cable((.08*sin(a),.142,.095+.08*cos(a)),(.105*sin(a),.142,.095+.105*cos(a)),.0028,bright)
 elif n==1:
  for x in [-.248,0,.248]:
   disc(x,.086,.087,mark=False)
   pin(x,.108,-.113,.039,.026,bronze)
   for side in [-1,1]:
    cable((x+.086*side,.125,-.203),(x+.086*side,.125,.169),.011,bronze)
 elif n==2:
  disc(0,.045,.131,mark=False)
  # Saddle clamps bridge over the existing service pipe. Two fasteners per side.
  for side in [-1,1]:
   x=.363*side
   round_plate(x,-.305,0,.094,.524,.049,iron)
   for z in [-.208,.208]:
    pin(x,-.262,z,.039,.018,bronze,12)
    cable((x,-.251,z),(x,-.016,z),.031,iron)
    pin(x,-.052,z,.046,.029,brass,12)

  for side in [-1,1]:
   channel=.248*side
   for j in range(7):round_plate(channel,.108,.042*j-.133,.16,.013,.017,bronze)
   round_plate(channel,.126,-.015,.024,.32,.01,iron)
  for x in [-.074,0,.074]:pin(x,.11,-.159,.025,.034,bright)
 elif n==3:
  # Stand the two speakers above the light rail. Spun bell mouths and
  # crossed safety wires are separate from the seven response lamps.
  for x in [-.188,.188]:
   z=.055
   turn((x,-.107,z),(0,-1,0),[(0,.044),(.065,.061),(.084,.103),(.114,.144),(.121,.151),(.128,.151),(.134,.145),(.114,.133),(.085,.095),(.075,.048)],brass,40,[bronze,bronze,brass,brass,bright,bright,brass,bronze,bronze])
   pin(x,.181,z,.05,.012,black)
   for k in range(8):
    a=k*tau/8
    cable((x,.218,z),(x+.145*cos(a),.235,z+.145*sin(a)),.003,edge)
   turn((x,-.215,z),(0,-1,0),[(0,.052),(.004,.055),(.007,.055),(.008,.049),(.005,.049),(0,.052)],bronze,32,cap=False)
   pin(x,.218,z,.026,.008,brass)
   pin(x,.225,z,.014,.007,black)
  round_plate(0,.105,-.179,.62,.083,.044,slate,.028)
  for j in range(7):
   pin(-.234+.078*j,.147,-.179,.028,.025,brass)
   pin(-.234+.078*j,.169,-.179,.025,.008,black)
 elif n==4:
  for j in range(4):
   x=-.276+.184*j
   round_plate(x,.114,-.012,.147,.328,.017,iron)
   round_plate(x,.131,-.028,.043,.243,.017,black)
   pin(x,.142,.119,.024,.02,bright)
   for u in range(5):round_plate(x+.047,.132,.042*u-.109,.024,.008,.01,bone)
   pin(x,.143,-.025,.021,.017,bronze)
 else:
  for x in [-.193,.193]:
   disc(x,-.006,.171,mark=False,clock=True)

   pin(x,.167,-.006,.015,.011,bronze)
def moving(n):
 if n==0:rocker_arm()
 elif n==2:cable((0,0,0),(0,0,.087),.006,red)
 elif n==5:cable((0,0,0),(0,0,.109),.005,red)
 else:
  pin(0,0,0,.026,.008,glass)
def tea_chest():
 # Fine rolled rims on the existing five bays. The decorative wrap follows
 # the market artist's original tea shop, never another shop or its fixtures.
 for x in [-.335,.335]:
  turn((x,-.107,-.414),(0,0,1),[(0,.048),(.01,.046),(.02,.024),(.06,.023),(.066,.038),(.091,.037)],brass,18)
  round_plate(x,-.105,-.406,.11,.016,.252,bark,.008)
 for x in (-1.441,-.482,.482,1.441):
  round_plate(x,-.08,.464,.042,1.69,.031,bark)
  for z in [-.383,.135,.728,1.241]:
   round_plate(x,-.05,z,.045,.051,.014,bronze)
   pin(x,-.036,z,.009,.007,brass,8)
 for y in [-.408,.13,.728]:
  round_plate(0,-.093,y,4.54,.046,.136,bark)
  round_plate(0,.042,y+.012,4.53,.004,.004,brass)
  round_plate(0,.042,y-.013,4.53,.004,.004,bronze)
 for j in range(-2,3):
  x=.958*j
  for k,dh in enumerate([0.,.59,1.186]):
   if j==0 and k==0:continue
   h=-.187+dh
   enamel=['#4f311e','#9e5e2f','#294443','#7b2f22','#234744','#4b3427'][(3*k+j)%6]
   if k==0:enamel='#204c44' if j<0 else '#963626'
   # Three kick bands; a rolled collar and a recessed porcelain top.
   profile=[(-.224,.146),(-.214,.165),(-.195,.166),(-.19,.163),(-.184,.163),(-.18,.167),(-.173,.166),(-.169,.164),(.117,.164),(.123,.167),(.129,.167),(.135,.164),(.157,.164),(.161,.17),(.171,.176),(.179,.172),(.206,.172),(.211,.176),(.217,.176),(.227,.172),(.241,.169),(.249,.159),(.249,.115),(.244,.103)]
   color=[bronze,brass,bronze,enamel,brass,edge,bronze,enamel,bronze,brass,bronze,enamel,bronze,brass,bronze,enamel,bronze,brass,edge,enamel,brass,enamel,bronze]
   turn((x,.137,h),(0,0,1),profile,enamel,28,color)
   # Layered printed label follows the actual curvature of the cylinder.
   def wrap(rad,a,z):
    return (x+sin(a)*rad,.137-cos(a)*rad,h+z)
   def ribbon(rad,ang,lo,hi,c):
    a=ang*.1
    for i in range(-10,10):
     v=len(verts)
     verts.extend([wrap(rad,a*i,lo),wrap(rad,a*(i+1),lo),wrap(rad,a*(i+1),hi),wrap(rad,a*i,hi)])
     face([v,v+1,v+2,v+3],c)
   ribbon(.1655,.95,-.137,.094,bronze)
   ribbon(.1664,.92,-.129,.086,'#dec18f')
   ribbon(.1674,.885,-.113,-.109,'#9e6a47')
   ribbon(.1674,.885,.067,.071,'#9e6a47')
   # Barley and herb sprig in dark ink; a red koji seal at the right edge.
   stem=[]
   for r in range(7):stem.append((-.24+.092*r,-.089+.022*r))
   for (ang,z),(other,end) in zip(stem,stem[1:]):
    rod(wrap(.169,ang,z),wrap(.169,other,end),.0028,green,5)
   for r in range(1,6):
    ang,z=stem[r]
    side=1 if r%2 else -1
    pts=[(ang,z),(ang+.12*side,z+.03),(ang+.39*side,z+.053),(ang+.24*side,z+.011)]
    v=len(verts)
    verts.extend([wrap(.171,a,u) for a,u in pts])
    face([v,v+1,v+2,v+3] if side<0 else [v+3,v+2,v+1,v],green)
   turn(wrap(.169,.61,-.066),(sin(.61),-cos(.61),0),[(0,.019),(.003,.019)],red,10)
   for ix in [-1,1]:
    rod(wrap(.174,.61+.035*ix,-.075),wrap(.174,.61+.035*ix,-.057),.002,bone,4)
   if k<2:
    pin(x,.044,h+.17,.021,.009,brass,16)
    pin(x,.051,h+.17,.01,.008,bronze,8)
objects=[]
for n in range(6):
 base=(n%3*1.036,0,-(n//3)*.805)
 shell(n)
 objects.append(finish('Unit%d'%n,base))
 pin(0,0,0,.03,.025,glass)
 objects.append(finish('Lens%d'%n,Vector(base)+Vector((.339,-.139,.243))))
 if n in (0,2,5):
  for j in range(2 if n==5 else 1):
   moving(n)
   objects.append(finish('Dial%d_%d'%(n,j),Vector(base)+Vector((0,-.204,.095) if n==0 else ((0,-.166,.045) if n==2 else (-.193+.386*j,-.164,-.006)))))
 if n==0:
  tea_chest()
  objects.append(finish("TeaChest0",base))
  for j in range(3):
   h=.046+.017*j
   turn((0,0,0),(0,0,1),[(0,.021),(.008,.023),(h*.72,.02),(h*.82,.009),(h,.013)],brass,18)
   pin(0,.021,h*.46,.009,.004,bright,12)
   objects.append(finish('Part0_%d'%j,Vector(base)+Vector((.072*j-.072,-.232,-.193))))
 elif n==1:
  for j in range(3):
   wheel(0,0,.079,0)
   pin(0,.072,.079,.011,.021,bright)
   objects.append(finish('Part1_%d'%j,Vector(base)+Vector((-.248+.248*j,-.11,-.113))))
   cable((0,0,0),(0,0,.049),.004,red)
   objects.append(finish('Dial1_%d'%j,Vector(base)+Vector((-.248+.248*j,-.16,.086))))
 elif n==2:
  for j in range(2):
   pin(0,0,0,.045,.059,brass)
   cable((0,.03,-.02),(0,.105,.016),.013,chrome)
   cable((-.054,.105,.016),(.054,.105,.016),.024,red)
   for side in [-1,1]:cable((.058*side,.105,.016),(.062*side,.105,.016),.023,bronze)
   objects.append(finish('Part2_%d'%j,Vector(base)+Vector((-.248+.496*j,-.127,-.107))))
 elif n==3:
  for j in range(7):
   pin(0,0,0,.02,.016,bright)
   objects.append(finish('Part3_%d'%j,Vector(base)+Vector((-.234+.078*j,-.175,-.179))))
 elif n==4:
  for j in range(4):
   cable((0,0,0),(0,.12,0),.011,chrome)
   cable((-.039,.12,0),(.039,.12,0),.021,red)
   objects.append(finish('Part4_%d'%j,Vector(base)+Vector((-.276+j*.184,-.15,-.025))))
 elif n==5:
  for j in range(2):
   cable((0,0,0),(0,0,.073),.007,black)
   objects.append(finish('Part5_%d'%j,Vector(base)+Vector((-.193+.386*j,-.16,-.006))))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(dest/'source'/'StreetWorks.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(dest/'StreetWorks.glb'),export_format='GLB',export_yup=True,export_vertex_color='ACTIVE',export_materials='NONE',export_extras=True)
print('Built %d component meshes, %d polygons'%(len(objects),sum(len(x.data.polygons) for x in objects)))
