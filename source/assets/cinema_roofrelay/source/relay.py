"""ROOFLINE — independent street code plates, roof hatches and service cabinet. Blender 4.3."""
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
def cap(x,z,y,d,r=.012):
 pin(x,y,z,r,d,brass,10)
 cable((x-r*.7,y+d,z-r*.27),(x+r*.7,y+d,z+r*.27),.0025,black)
def grid(x,z,value,depth,scale=1.):
 pattern={1:[(0,0)],2:[(-1,1),(1,-1)],3:[(-1,1),(0,0),(1,-1)],4:[(-1,1),(1,1),(-1,-1),(1,-1)],5:[(-1,1),(1,1),(0,0),(-1,-1),(1,-1)]}
 for i,j in pattern[value]:
  pin(x+.035*scale*i,depth,z+.03*scale*j,.011*scale,.004,bone,12)
def cabinet(d):
 tone=[green,red,blue][d]
 back=[.313,.216,.237][d]
 for dx in [-.306,.306]:
  round_plate(dx,-back,.0,.084,.243,back+.008,iron)
  for dz in [-.128,.128]:pin(dx,-back,dz,.051,.035,bronze,10)
 round_plate(0,-.024,0,.79,.406,.055,black,.042)
 round_plate(0,.022,0,.762,.391,.042,tone,.037)
 round_plate(0,.061,0,.731,.363,.017,brass,.032)
 round_plate(0,.076,0,.718,.352,.011,slate,.03)
 round_plate(0,.071,.19,.817,.022,.115,iron,.012)
 for dx in [-.34,.34]:
  for dz in [-.155,.155]:cap(dx,dz,.085,.012)
 if d==0:
  for j in range(5):
   x=.124*(j-2)
   pin(x,.089,0,.053,.023,black)
   pin(x,.112,0,.046,.021,brass)
   pin(x,.133,0,.036,.01,bone if j%2==0 else slate)
   for s in [-1,1]:
    round_plate(x,.087,.091*s,.081,.009,.01,bronze)
    cap(x,.122*s,.091,.012,.009)
 elif d==1:
  for j in range(12):
   x=.051*(j-5.5)
   round_plate(x,.087,0,.043,.172,.027,black)
   round_plate(x,.11,0,.034,.14,.019,bright if j in (2,3,7,8) else iron)
   round_plate(x,.085,-.114,.012,.021,.012,brass)
 else:
  for j in range(6):
   x=(j%3-1)*.163;z=.068 if j<3 else -.068
   round_plate(x,.088,z,.142,.117,.021,black)
   if j<5:
    round_plate(x,.109,z,.132,.106,.022,green if j%2==0 else bronze)
    grid(x,z,j+1,.131,.83)
 pin(.298,.094,.117,.037,.026,bronze)
 pin(.298,.116,.117,.03,.011,black)
def hatch(d):
 turn((0,0,0),(0,-1,0),[(0,.552),(.011,.56),(.024,.553),(.029,.506),(.035,.501),(.035,.475),(.024,.457),(.023,.448)],iron,64,[iron,iron,slate,brass,edge,bronze,black])
 pin(0,.022,0,.448,.014,green if d==0 else blue,56)
 for i in range(16):
  a=tau*i/16
  cap(.525*cos(a),.525*sin(a),.029,.011,.014)
 if d==0:
  for j in range(5):
   x=(j-2)*.142
   round_plate(x,.036,0,.134,.497,.008,black)
   cable((x,.056,-.28),(x,.056,.28),.012,bronze)
   for z in [-.255,.255]:
    round_plate(x,.039,z,.051,.043,.035,brass)
    cap(x,z,.074,.011,.012)
   pin(x,.038,.316,.027,.012,black)
  for z in [-.183,.183]:round_plate(0,.04,z,.701,.018,.011,iron)
 else:
  pin(0,.035,0,.357,.015,bone,52)
  pin(0,.05,0,.322,.011,slate,52)
  pin(0,.059,0,.18,.003,black,40)
  for j in range(12):
   a=pi*.5-j*tau/12
   pin(.269*cos(a),.062,.269*sin(a),.045,.011,brass,18)
   pin(.269*cos(a),.072,.269*sin(a),.037,.009,black,18)
   cable((.332*cos(a),.052,.332*sin(a)),(.354*cos(a),.052,.354*sin(a)),.004,black)
  for i in range(36):
   a=i*tau/36
   cable((.361*cos(a),.036,.361*sin(a)),(.39*cos(a),.036,.39*sin(a)),.004,brass)
 pin(0,.038,-.396,.045,.026,bronze)
 pin(0,.062,-.396,.036,.01,black)
def patchbox():
 for x in [-.32,.32]:
  round_plate(x,-.252,0,.087,.455,.261,iron)
  for z in [-.185,.185]:cable((x,-.248,z),(x,-.016,z),.034,bronze)
 for i,(w,h,c) in enumerate([(.951,.63,black),(.94,.618,blue),(.897,.582,brass),(.875,.561,slate)]):
  round_plate(0,-.018+i*.025,0,w,h,.028,c,.034)
 for x in [-.403,.403]:
  for z in [-.243,.243]:cap(x,z,.087,.017,.016)
 for j in range(6):
  x=(j%3-1)*.228;z=.111 if j<3 else -.111
  round_plate(x,.085,z,.22,.214,.014,bronze)
  round_plate(x,.1,z,.21,.205,.014,black)
 for s in [-1,1]:
  cable((.386*s,.092,-.142),(.386*s,.092,.142),.017,iron)
  for z in [-.145,.145]:pin(.386*s,.092,z,.037,.026,brass)
 pin(.361,.097,.222,.034,.024,bronze)
 pin(.361,.117,.222,.028,.008,black)
def part(name,local=(0,0,0)):
 return finish(name,base+Vector((local[0],-local[2],local[1])))
for d in range(3):
 base=Vector((d*1.33,0,1.2))
 cabinet(d);part("Card%d"%d)
 pin(0,0,0,.024,.011,green,20);part("Read%d"%d,(.298,.117,.126))
 base=Vector((d*1.33,0,0))
 if d<2:hatch(d)
 else:patchbox()
 part("Plate%d"%d)
 pin(0,0,0,.029 if d<2 else .022,.013,green,20)
 part("Lit%d"%d,(0,-.396,.071) if d<2 else (.361,.222,.126))
 if d==0:
  for j in range(5):
   x=.142*(j-2)
   round_plate(0,-.009,0,.127,.451,.019,bark,.014)
   for k in range(7):round_plate(0,.009,(k-3)*.056,.109,.018,.006,edge,.005)
   for z in [-.2,.2]:cap(0,z,.011,.011)
   part("Leaf%d"%j,(x,0,.068))
   pin(0,0,0,.023,.01,bright,16);part("Vent%d"%j,(x,.316,.049))
 elif d==1:
  for j in range(12):
   a=pi*.5-j*tau/12
   pin(0,0,0,.028,.009,bright,16);part("Tick%d"%j,(.269*cos(a),.269*sin(a),.08))
  cable((0,0,-.061),(0,0,.237),.012,red);pin(0,-.016,0,.047,.043,brass,12)
  part("Arrow",(0,0,.09))
 else:
  for j in range(5):
   round_plate(0,0,0,.196,.189,.031,brass)
   round_plate(0,.03,0,.18,.171,.015,green if j%2==0 else bronze)
   grid(0,0,j+1,.046,1.42)
   part("Tile%d"%(j+1),((j%3-1)*.228,.111 if j<3 else -.111,.114))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(dest/'source'/'RelayCards.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(dest/'RelayCards.glb'),export_format='GLB',export_yup=True,export_vertex_color='ACTIVE',export_materials='NONE',export_extras=True)
print("RelayCards",len(scene.objects),"pieces",sum(len(o.data.polygons) for o in scene.objects),"faces")
