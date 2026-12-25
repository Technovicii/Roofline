"""North Quay Tidal Office. New geometry, not a dereferenced stock facade.
4.3.2. Godot (+x,+y,-z) from Blender (east,north,metres).
Thick brick buttress walls, recessed arcade, roof within legacy contact.
"""
import math, os, runpy
from pathlib import Path
root=Path(__file__).resolve()
assets=Path(os.getenv("ROOF_ASSETS",root.parents[3]))
out=Path(os.getenv("ROOF_HERO_OUT",root.parent.parent))
local=runpy.run_path(str(assets/"v7/harbor/source/quayside.py"),run_name="dock_toolkit")
globals().update({k:v for k,v in local.items() if not k.startswith("__") and k not in ["root","assets","out"]})
from mathutils import Matrix
scene.name="旧港 | 北堤潮务所 North Quay Tidal Office"
CX=-57.71; CY=103.74; W=12.31; D=9.16; ROOF=9.13
alum=(.36,.38,.365); stone=(.638,.583,.465); ash=(.384,.356,.303)
brick=(.709,.577,.544); dry=(.565,.415,.371); capstone=(.543,.516,.426)
steel=(.205,.307,.305); pale=(.439,.478,.425); mid=(.275,.335,.335)
coal=(.092,.123,.134); oak=(.329,.210,.128); rust=(.438,.236,.143)
glass=(.376,.476,.46); light=(.842,.691,.425)
seed=13674
rand=random.Random(seed)
def b(part):group("North_"+part)
def col(v,f=.11):return tint(v,1.+f*rand.uniform(-1,1))
def box2(p,u,h,w,d,c, bevel=.016):
 rising(p-u.cross(Z)*(d*.5),u,Z,w,h,d,0,col(c,.075),bevel,back=True)
def bond(u,v,o,a0,a1,z0,z1,c=brick,depth=.56,setback=.0):
 if a1-a0<.003 or z1-z0<.003:return
 b("Brick")
 box2(o+u*((a0+a1)/2)+Z*((z0+z1)/2)-v*(depth/2+setback),u,z1-z0,a1-a0,depth,c,.005)
def reveal(p,u,v,w,h,r,f,depth):
 # Three-centred segment is deliberately shallow, brick voussoirs are
 # real wedge solids 31cm deep. Jambs and haunch continue into the wall.
 def arc_point(i):
  t=pi*i/14
  return p+u*(-cos(t)*w*.5)+Z*(h+sin(t)*r)
 ext=[arc_point(i)+u*(-cos(i*pi/14)*.206)+Z*(sin(i*pi/14)*.171+.007) for i in range(15)]
 b("Brick"); shadow=(.482,.335,.276)
 for i in range(14):
  a0=arc_point(i).lerp(arc_point(i+1),.034)
  a1=arc_point(i+1).lerp(arc_point(i),.034)
  q0=ext[i].lerp(ext[i+1],.030)
  q1=ext[i+1].lerp(ext[i],.030)
  c=col(brick,.192)
  if i in [6,7]:c=col(dry)
  poly([a0,a1,q1,q0],4,c)
  poly([a1,a0,a0-v*.302,a1-v*.302],4,shadow)
  poly([q0,q1,q1-v*.302,q0-v*.302],4,c)
  poly([a0,q0,q0-v*.302,a0-v*.302],4,c)
  poly([q1,a1,a1-v*.302,q1-v*.302],4,c)
  top=max(ext[i].z,ext[i+1].z)+.125
  poly([ext[i]-.006*v,ext[i+1]-.006*v,ext[i+1]-.006*v+Z*(top-ext[i+1].z),ext[i]-.006*v+Z*(top-ext[i].z)],4,col(brick,.067))
  poly([ext[i]-.006*v+Z*(top-ext[i].z),ext[i+1]-.006*v+Z*(top-ext[i+1].z),ext[i+1]-.006*v+Z*(f-ext[i+1].z),ext[i]-.006*v+Z*(f-ext[i].z)],4,col(brick,.042))
 b("Brick")
 for sign in BOTH:
  for j in range(max(1,int(h/.078))):
   stride=h/max(1,int(h/.078))
   pos=p+Z*(j+.5)*stride+u*sign*(w*.5+.068)-v*.154
   ww=.133+(.032 if j%2 else .0)
   box2(pos,u,stride-.008,ww,.301,col(brick,.141),.004)
 # Splayed reveal is in front of the old collision, the pane recedes inside.
 for sign in BOTH:
  q=p+u*(sign*w*.5)-v*.018
  a=q-v*depth-u*(sign*.085)
  b("Brick")
  verts=[q,a,a+Z*h,q+Z*h]
  poly(verts if sign<0 else list(reversed(verts)),3,col(dry,.064))
 return [arc_point(i) for i in range(15)]
def flashing(p,u,v,w,dep,base,cover=False):
 b("Stone")
 box2(p-v*(dep*.19),u,.121,w,dep,base,.023)
 # weathered sill cap slopes away from the glass, then forms a drip edge
 q=p-v*(dep*.63)
 roll=[q+Z*.087,q+v*dep+Z*.036,q+v*dep+Z*.012,q+v*dep*.95-Z*.011,q+v*dep*.84-Z*.013,q+v*dep*.81+Z*.008,q+Z*.038]
 for j in range(len(roll)-1):
  a,c=roll[j],roll[j+1]
  poly([a-u*w*.51,a+u*w*.51,c+u*w*.51,c-u*w*.51],5,col(capstone))
def casement(o,u,v,w,y,he,arc,op):
 p=o+Z*y
 bottom=y-.02
 reveal(p,u,v,w,he,arc,y+he+arc+.406,.47)
 flashing(p+Z*.009,u,v,w+.224,.267,stone)
 # Opaque depth stack behind real panes; some lights have inset open
 # shutters and visible diagonal brace. Window texture is not the wall.
 f=p-v*.422
 hw=.5*(w-.165); cols=3 if w>2 else 2
 b("Frame")
 for s in BOTH:box2(f+u*s*(hw-.006)+Z*(he*.51),u,he+.096,.075,.085,steel,.01)
 for k in range(4):
  pos=f+Z*(.08+k*(he-.10)/3)
  box2(pos,u,.056,hw*2+.06,.089,steel,.009)
 # Introduce radial ironwork under the brick spring.
 ng=8
 def arch(i):return f+u*(-cos(pi*i/ng)*hw)+Z*(he+sin(pi*i/ng)*arc*.77)
 for i in range(ng):
  span(arch(i),arch(i+1),.045,steel,.05,0)
  b("Glass")
  poly([f+Z*he-v*.012,arch(i+1)-v*.012,arch(i)-v*.012],3,col(glass,.12))
  b("Frame")
  if i==ng//2:span(f+Z*he,arch(i),.027,steel,.046)
 for k in range(1,cols):
  box2(f+u*((k/cols-.5)*hw*2)+Z*(he*.53),u,he,.046,.069,steel,.007)
 for j in range(cols):
  for k in range(3):
   b("Glass")
   tone=col((.54,.432,.266) if op=="office" and j+k in [1,2] else glass,.23)
   plate(f-v*.013+u*(hw*((2*j+1)/cols-1))+Z*((k+.5)*he/3+.04),u,Z,2*hw/cols-.017,he/3-.013,3,tone)
 if op in ["left","right","shut"]:
  for s in (BOTH if op=="shut" else [-1 if op=="left" else 1]):
   b("Frame")
   q=f+u*(s*hw*.511)+v*.114+Z*(he*.541)
   box2(q,u,he*.892,hw-.034,.044,col(coal),.009)
   for k in [-1,1]:span(q+u*k*(hw*.44)-Z*he*.44+v*.028,q+u*k*(hw*.44)+Z*he*.42+v*.028,.025,pale,.015)
   span(q-u*(hw*.437)-Z*he*.413+v*.033,q+u*(hw*.435)+Z*he*.403+v*.033,.042,mid,.023)
 if op=="office":
  b("Interior")
  for j in [-1,0,1]:
   p1=f-v*.049+Z*(.135+.065*(j+1))+u*(j*.226)
   plate(p1,u,Z,.238,.117,1,col(oak,.22))
def leaf(o,u,v,w,y,h,arc,raised=False):
 p=o+Z*y
 reveal(p,u,v,w,h,arc,y+h+arc+.406,.46)
 f=p-v*.338
 b("Frame")
 box2(f+Z*(h*.491),u,h-.05,w-.192,.091,coal,.017)
 for j in range(2):
  q=f+u*(2*j-1)*w*.241+Z*(h*.48)+v*.041
  for k in range(4):
   t=q+u*(k-1.5)*w*.107
   box2(t,u,h*.909,w*.104,.027,col(steel,.19),.004)
  for k in BOTH:
   box2(q+Z*k*h*.328+v*.033,u,.11,w*.463,.038,mid,.009)
   for m in [-1,0,1]: bolt(q+Z*k*h*.328+v*.06+u*m*w*.147,u,Z,.021,rust)
  box2(q+Z*.14+v*.036,u,.135,w*.467,.04,capstone,.015)
 b("Glass")
 top=f-v*.059+Z*h
 for i in range(10):
  def ar(k):return top+u*((-.5*w+.078)*cos(pi*k/10))+Z*(arc*.87*sin(pi*k/10))
  poly([top,ar(i+1),ar(i)],3,(.254,.321,.332))
 b("Frame")
 for k in range(5):box2(top+u*(k-2)*w*.153+Z*.079,u,.156,.026,.066,steel,.005)
 if not raised:flashing(p,u,v,w+.18,.242,ash)
def label(content,o,u,size,c):
 curve=bpy.data.curves.new("cast lettering","FONT")
 curve.body=content;curve.size=size;curve.align_x='CENTER';curve.space_character=1.12
 path=Path('/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed.ttf')
 if path.is_file():curve.font=bpy.data.fonts.load(str(path))
 obj=bpy.data.objects.new("temporary",curve);scene.collection.objects.link(obj)
 obj.location=o
 obj.rotation_euler=Matrix((u,Z,u.cross(Z))).transposed().to_euler()
 dp=bpy.context.evaluated_depsgraph_get();eq=obj.evaluated_get(dp);me=eq.to_mesh()
 me.calc_loop_triangles()
 for t in me.loop_triangles:
  poly([obj.matrix_world@me.vertices[j].co for j in t.vertices],1,c)
 eq.to_mesh_clear()
 bpy.data.objects.remove(obj,do_unlink=True)
 bpy.data.curves.remove(curve)
def gutter(u,v,o,face,edge,span_width):
 b("Roof")
 for k in [-.5,0,.5]:
  q=o+u*(k*span_width*.663)-v*.159+Z*8.89
  box2(q,u,.114,span_width*.329,.261,mid,.017)
 b("Frame")
 for i in range(7):
  p=o+u*(i/6.-.5)*(span_width-.51)-v*.051+Z*8.84
  box2(p,u,.129,.047,.334,steel,.008)
 # Downpipes align to pier and are visual only; don't add footholds.
 q=o+u*(span_width*.448*edge)-v*.004
 path=[q+Z*8.889,q+Z*8.618+v*.069,q+Z*8.45+v*.042,q+Z*.31+v*.047,q+Z*.19+v*.12]
 for a,c in zip(path,path[1:]):tube(a,c,.043,steel,10,True,0)
 for i in range(5):
  p=q+Z*(1.302+1.573*i)+v*.053
  tube(p-Z*.042,p+Z*.046,.059,pale,10,True,0)
def face(origin,u,w,side):
 v=u.cross(Z);o=origin
 north=side=="north"; west=side=="west"
 baycenters=([-4.20,-.96,2.08,4.53] if north else [-4.25,-1.45,1.46,4.27] if side=="south" else [-2.66,0.,2.61])
 width=[2.09 if (north and i==3) or (west and i==1) else 1.51 if w>10 else 1.62 for i,_ in enumerate(baycenters)]
 b("Stone")
 box2(o+Z*.276-v*.134,u,.552,w,.274,ash,.021)
 for i in range(int(w/.54)+1):
  part=w/(int(w/.54)+1)
  off=((i+.5)/(int(w/.54)+1)-.5)*w
  box2(o+u*off+Z*.565-v*.085,u,.107,part-.013,.256,col(stone,.17),.013)
 bond(u,v,o,-w/2,w/2,.588,.704)
 # Three storeys, openings cut into the actual wall geometry.
 for row,span_z in enumerate([(.704,3.115),(3.115,5.716),(5.716,8.321)]):
  low,high=span_z
  lip=low+(.031 if row==0 else .313)
  cursor=-w*.5
  for k,bay in enumerate(baycenters):
   opening=width[k]+(.288 if row==0 and ((north and k==3) or (west and k==1)) else 0)
   x0,x1=bay-opening*.5-.21,bay+opening*.5+.21
   bond(u,v,o,cursor,x0,low,high)
   access=row==0 and ((north and k in [0,3]) or (side=="south" and k in [1,2]) or (west and k==1))
   floor=low-(.081 if access else -.039) if row==0 else lip+.012*((k%2)*2-1)
   h=(1.371 if access else 1.082) if row==0 else (1.282 if row==1 else 1.347)
   rise=.303 if access else .287 if row!=2 else .271
   if not access:bond(u,v,o,x0,x1,low,floor)
   # vertical flanking bands meet the independent brick rings
   for s in BOTH:
    a=bay+s*opening*.5
    b1=bay+s*(opening*.5+.21)
    bond(u,v,o,min(a,b1),max(a,b1),floor,floor+h,depth=.507,setback=.003)
   if access:leaf(o+u*bay,u,v,opening,floor,h,rise,row!=0)
   else:casement(o+u*bay,u,v,opening,floor,h,rise,["","","office","left","right","shut"][(k+row*2+(1 if north else 0))%6])
   z_top=floor+h+rise+.406
   bond(u,v,o,x0,x1,z_top,high)
   cursor=x1
  bond(u,v,o,cursor,w*.5,low,high)
 # Compress the bays with projecting load paths at corners. Alternate
 # quoins return into corners, so they read in a grazing moving camera.
 for s in BOTH:
  lane=w*.5-.217
  b("Brick")
  for j in range(39):
   h=(.667+(j+.5)*.194)
   q=o+u*s*lane+Z*h-v*.042
   box2(q,u,.186,.366+(.054 if j%2==0 else -.042),.172,col(dry,.146),.006)
  b("Stone")
  box2(o+u*s*lane+Z*.767-v*.038,u,.227,.399,.223,col(stone),.017)
  box2(o+u*s*lane+Z*8.244-v*.043,u,.231,.421,.241,col(stone),.019)
 for h in [3.082,5.672,8.47]:
  b("Stone")
  for i in range(4):
   q=o+u*((i+.5)/4-.5)*(w-.033)+Z*h-v*.073
   box2(q,u,.081,(w-.046)/4,.188,capstone,.009)
 # Corbelled cornice + flashings stop at the registered roof grip.
 bond(u,v,o,-w*.5,w*.5,8.32,8.858)
 for j in range(round(w/.285)):
  count=round(w/.285)
  off=(j+.5)/count-.5
  q=o+u*(off*(w-.18))+Z*8.616-v*.052
  b("Brick")
  box2(q,u,.218,.158,.167,col(dry),.008)
  b("Stone")
  box2(q+v*.023+Z*.143,u,.080,.226,.198,col(stone),.011)
 b("Stone")
 box2(o+Z*8.851-v*.067,u,.191,w,.217,capstone,.018)
 b("Roof")
 box2(o+Z*9.018-v*.114,u,.219,w,.227,mid,.018)
 for j in range(round(w/.79)):
  count=round(w/.79)
  p=o+u*((j+.5)/count-.5)*(w-.12)+Z*9.02
  b("Frame"); box2(p,u,.198,.022,.013,steel,.002)
 gutter(u,v,o,side,1 if side in ["north","east"] else -1,w)
 # Lead weather runs from below sills and cracked seams, not uniform haze.
 if north or west:
  h=2.821 if north else 5.54
  q=o+Z*h+u*(-.431 if north else .01)
  b("Frame")
  box2(q,u,.298,2.072,.083,coal,.026)
  box2(q+v*.047,u,.231,1.998,.018,steel,.015)
  for s in BOTH:bolt(q+v*.063+u*s*.89,u,Z,.024,rust)
  b("Interior")
  label("NORTH QUAY  /  04" if north else "TIDAL OFFICE",q+v*.059-Z*.049,u,.144,light)
 if north:
  # Rest the original meter/caged lights on backed bearing blocks.
  for x,h,w1,h1 in [(-62.45,1.20,.443,.639),(-61.4833,4.785,.35,.485),(-57.71,6.981,.35,.485)]:
   b("Stone")
   p=o+X*(x-CX)+Z*h+v*(.12 if h>2 else .157)-v*.137
   box2(p,u,h1,w1,.273,ash,.030)
   if h<2:
    b("Frame")
    box2(p+v*.14,u,h1-.046,w1-.04,.083,coal,.021)
 o=origin
 if side in ["west","east"]:
  # Cast tie-rod roses record the floor beam positions; behind brick piers.
  for s in BOTH:
   for h in [2.72,5.343,7.894]:
    b("Frame");p=o+u*s*(w*.402)+Z*h-v*.018
    profile(p,u,Z,[(0.,.132),(.019,.119),(.039,.104),(.043,.044)],12,0,rust)
    cap(p+v*.043,u,Z,.047,11,0,col(pale))
    bolt(p+v*.053,u,Z,.027,coal)
def roof():
 p=V((CX,CY,ROOF))
 # No positive parapet at player's surveyed grip edge. Roofing top
 # coincides with the legacy contact plane. No extra collision is added.
 b("Roof");prism(p-Z*.158,W,D,.316,5,mid)
 cw=(W-.22)/10
 for i in range(10):
  q=p+X*((i+.5)/10-.5)*(W-.22)
  prism(q-Z*.018,cw-.015,D-.21,.040,3,col(mid,.21))
  for j in [0,1,2]:
   r=q+X*(cw/2-.009)+Y*(j-1)*2.95-Z*.003
   prism(r,.024,2.943,.029,4,col(pale,.063))
   for s in BOTH:prism(r+Y*s*1.406,.031,.109,.032,3,steel)
 for k in (-1,1):
  p1=p+Y*(D/2-.143)*k+X*(-2.75 if k<0 else 3.32)
  b("Frame");cap(p1+Z*.01,X,Y,.124,12,4,coal)
  for i in range(5):
   prism(p1+X*(i-2)*.036+Z*.017,.014,.223,.012,0,pale)
 # twin functional skylight/vent housings keep low, outside the tested
 # west-to-east roof crossing and both routes through the north wall.
 for y in [-3.72,3.75]:
  r=p+X*1.957+Y*y
  b("Roof");prism(r-Z*.008,2.485,.413,.044,0,col(mid))
  b("Frame");prism(r+Z*.009,2.501,.383,.032,3,steel)
  for k in range(16):
   q=r+X*(k-7.5)*.147
   prism(q+Z*.021,.112,.331,.008,0,col(coal,.223))
 # Flush roof access seal; handles baked into shallow stops, not obstacles.
 p2=p+X*3.642-Y*1.93
 b("Frame");prism(p2+Z*.006,1.251,1.16,.028,0,steel)
 prism(p2+Z*.012,1.101,1.042,.018,0,col(mid,.12))
 for s in BOTH:
  prism(p2+X*s*.45+Y*.484+Z*.021,.062,.191,.012,0,pale)
  prism(p2+X*s*.174-Y*.391+Z*.018,.115,.057,.009,0,rust)

face(V((CX,CY+D*.5,0)),-X,W,"north")
face(V((CX,CY-D*.5,0)),X,W,"south")
face(V((CX-W*.5,CY,0)),-Y,D,"west")
face(V((CX+W*.5,CY,0)),Y,D,"east")
roof()

photos={
 "Brick":(assets/"cinema/surfaces","brick_",1.52),
 "Stone":(assets/"materials","concrete_floor_02_",1.82),
 "Frame":(assets/"cinema/surfaces","oxide_",1.31),
 "Roof":(assets/"cinema/surfaces","oxide_",1.73)
}
mods={"Brick":(.0,.87),"Stone":(.0,.79),"Frame":(.46,.53),"Roof":(.57,.62),"Glass":(.31,.232),"Interior":(.12,.71)}
origin=V((CX,CY,0))
for name,(verts,polys,unused,colors,indices) in groups.items():
 namepart=name.split("_",1)[1]; mtl,rgh=mods[namepart]
 mat=bpy.data.materials.new(name);mat.use_nodes=True;mat.use_backface_culling=True
 nodes=mat.node_tree.nodes; links=mat.node_tree.links
 bs=nodes.get("Principled BSDF")
 bs.inputs["Metallic"].default_value=mtl
 bs.inputs["Roughness"].default_value=rgh
 cl=nodes.new("ShaderNodeVertexColor");cl.layer_name="Patina"
 if namepart in photos:
  folder,slug,dims=photos[namepart]
  def tex(kind,dataset=False):
   path=folder/(slug+kind+".jpg")
   if not path.is_file():return None
   t=nodes.new("ShaderNodeTexImage");t.image=bpy.data.images.load(str(path),check_existing=True)
   if dataset:t.image.colorspace_settings.name='Non-Color'
   t.image.pack();return t
  c=tex("diff")
  if c:
   t=nodes.new("ShaderNodeMixRGB");t.blend_type='MULTIPLY'; t.inputs[0].default_value=1.
   links.new(c.outputs["Color"],t.inputs[1]);links.new(cl.outputs["Color"],t.inputs[2]);links.new(t.outputs[0],bs.inputs["Base Color"])
  n=tex("nor_gl",True)
  if n:
   bn=nodes.new("ShaderNodeNormalMap");bn.inputs["Strength"].default_value=.52
   links.new(n.outputs["Color"],bn.inputs["Color"]);links.new(bn.outputs[0],bs.inputs["Normal"])
  r=tex("rough",True)
  if r:links.new(r.outputs["Color"],bs.inputs["Roughness"])
 else:
  dims=1.
  links.new(cl.outputs["Color"],bs.inputs["Base Color"])
 # Coincident corner return faces are discarded before normals and UVs.
 cleaned=[]; pigment=[]; keyed=set(); flat_at=0
 for surf in polys:
  key=tuple(sorted(set(surf)))
  pts=[V(verts[j]) for j in surf]
  nz=(pts[1]-pts[0]).cross(pts[-1]-pts[0]).length
  if len(key)==len(surf) and key not in keyed and nz>1e-9:
   keyed.add(key);cleaned.append(surf);pigment.extend(colors[flat_at:flat_at+len(surf)])
  flat_at+=len(surf)
 polys,colors=cleaned,pigment
 uv=[]
 for poly_i in polys:
  pts=[V(verts[i]) for i in poly_i]
  n=(pts[1]-pts[0]).cross(pts[-1]-pts[0]).normalized()
  u=(Z if abs(n.z)<.84 else Y).cross(n).normalized();v=n.cross(u)
  if n.length<.1:u,v=X,Z
  a=math.floor(pts[0].dot(u)/dims)
  b0=math.floor(pts[0].dot(v)/dims)
  uv.extend([(p.dot(u)/dims-a,p.dot(v)/dims-b0) for p in pts])
 mesh=bpy.data.meshes.new(name)
 mesh.from_pydata([V(a)-origin for a in verts],[],polys)
 uvmap=mesh.uv_layers.new(name="Coursing")
 uvmap.data.foreach_set("uv",list(itertools.chain.from_iterable(uv)))
 c=mesh.color_attributes.new(name="Patina",type='BYTE_COLOR',domain='CORNER')
 mesh.color_attributes.active_color=c
 payload=[]
 for i,poly_i in enumerate(polys):
  for j,vi in enumerate(poly_i):
   xx,yy,z=verts[vi]
   r,g,b0,a=colors[len(payload)//4]
   wet=max(0.,1.-z/1.8)
   drip=max(0.,cos(xx*8.669+yy*1.381))**7.0*.21*(.51+.49*cos(z*1.987))
   soot=1.-wet*.27-drip if namepart in ("Brick","Stone") else 1.
   payload.extend([r*soot,g*soot,b0*soot,a])
 c.data.foreach_set("color",payload)
 mesh.materials.append(mat)
 if mesh.validate(verbose=True):raise AssertionError(name)
 mesh.update()
 obj=bpy.data.objects.new(name,mesh);obj.location=origin;scene.collection.objects.link(obj)
 print("HERO",name,len(verts),sum(len(f)-2 for f in polys))
bpy.ops.wm.save_as_mainfile(filepath=str(root.parent/"NorthParade.blend"),compress=True)
for o in scene.objects:
 for m in o.data.materials:
  m.use_nodes=False;m.diffuse_color=(1,1,1,1)
bpy.ops.export_scene.gltf(filepath=str(out/"NorthParade.glb"),export_format='GLB',export_animations=False,export_cameras=False,export_lights=False,
 export_yup=True,export_normals=True,export_tangents=True,export_image_format='NONE',export_vertex_color='ACTIVE')
