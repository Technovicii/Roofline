"""North Parade • 三面回潮 / near-wall hangers. Blender 4.3.2.
Metres. Surveyed Old Port and three dedicated grip-box sizes in Godot.
Real sheet steel, brick and original trim. Never a runtime procedural mesh.
"""
from pathlib import Path
import os,runpy
RACK=Path(__file__).resolve().parent
assets=RACK.parents[2]
legacy=Path(os.environ.get("ROOF_ASSETS",assets))/"v7"/"harbor"
surfaces=Path(os.environ.get("ROOF_SURFACES",assets/"cinema"/"surfaces"))
old=runpy.run_path(str(legacy/"source"/"quayside.py"),run_name="original_dock")
globals().update({k:v for k,v in old.items() if not k.startswith("__")})
scene.name="北堤 · 装卸吊架 | free roof approach"
FERRO=(.279,.421,.437); RED=(.773,.166,.067); SEA=(.126,.217,.234)
BEIGE=(.94,.851,.67); PAINT=(.963,.667,.313); IRON=(.846,.783,.695)
BRICK=(.974,.916,.85); MOSS=(.204,.282,.231); LEAD=(.241,.263,.276)
FLAME=(.823,.591,.209); PITCH=(.026,.045,.048); ZINC=(.681,.72,.706)
CABLE=(.517,.376,.233); LENS=(.911,.796,.464); CHART=(.338,.441,.471)
def target(n):group("Rack_"+n)
def axle(p,u,r=.079):
 f=u.cross(Z)
 profile(p,u,Z,[(0.,r),(.021,r*1.018),(.036,r*.85),(.036,r*.638)],12,0,SLATE)
 cap(p+f*.038,u,Z,r*.719,9,0,BRONZE)
 bolt(p+f*.041,u,Z,.478*r,STEEL)
def cheek(o,u,w,k,fore):
 # Full-depth load-bearing edge: angle rail, channel web, return gussets,
 # collar plate, pin shoe. Chamfers match the collision lip, not the paint.
 f=u.cross(Z)
 target("Oxide")
 rising(o-Z*.229-f*.037,u,Z,w-.014,.352,.014,1,IRON,.004)
 for z,h,c in [(-.047,.071,SEA),(-.388,.051,FERRO)]:
  rising(o-Z*(-z)-f*.057,u,Z,w-.017,h,.054,1,c,.01)
 target("Trim")
 rising(o-Z*.096-f*.046,u,Z,w-.045,.026,.042,0,BRONZE,.009)
 for s in BOTH:
  q=o+u*s*(w*.5-.161)
  rising(q-Z*.22-f*.029,u,Z,.227,.279,.042,2,LEAD,.012)
  for z in [-.168,-.273]:
   bolt(q+f*.016+Z*z,u,Z,.031,STEEL)
 for j in range(3):
  q=o+u*(j-1)*w*.245-Z*.222
  for s in BOTH:
   rising(q+u*.087*s-f*.024,u,Z,.059,.231,.032,0,SALMON,.009)
  rising(q-f*.011,u,Z,.131,.104,.019,14,BLACK,.007)
  if fore and j<k+1:
   target("Lamps");plate(q+f*.014,u,Z,.107,.052,1,LENS);target("Trim")
  else:axle(q+f*.011,u,.045)
 target("Oxide")
 rising(o-Z*.02-f*.053,u,Z,w-.033,.039,.056,1,BEIGE,.007)
 target("Trim")
 for i in range(8):
  p=o+u*w*((i+.5)/8.-.5)-Z*.049+f*.001
  plate(p,u,Z,.171,.029,1,CANARY if i%2==0 else GUN)
def platform(x,h,w,k):
 t=V((x,109.54,h))
 # Gliding and pulling continue over the unbroken central metre.
 # A dark recess below the grate: hand and boot do not disappear in cutouts.
 target("Oxide")
 prism(t-Z*.238,w-.116,2.335,.352,1,IRON)
 for j in range(10):
  a=t+Y*((j-4.5)*.212)
  rising(a-Z*.066,X,Y,w-.298,.206,.063,1,tint(IRON,.831+.152*sin(k+j)),.006)
 target("Trim")
 for j in range(2):
  a=t+Y*(j*1.036-.518)
  for i in [-1,1]:
   q=a+X*i*(w*.25-.047)
   plate(q+Z*.003,X,Y,.5*w-.264,.971,15,tint(HULL,.889+.149*sin(j+i)))
   for side in BOTH:
    v=q+X*side*(.25*w-.167)
    plate(v+Z*.006,X,Y,.073,.949,0,BRONZE)
    for r in BOTH:cap(v+Y*.412*r+Z*.011,X,Y,.023,7,0,STEEL)
 for i in BOTH:
  # Recessed standing seam around the weathering tray.
  a=t+X*i*(w*.5-.096)
  b=t+Y*i*1.118
  rising(a-Z*.036,X,Y,.191,2.432,.041,2,SALMON,.005)
  rising(b-Z*.028,X,Y,w-.377,.196,.031,1,GUN,.007)
  for m in range(6):
   p=b+X*((m-2.5)*(w-.378)/6.)
   plate(p+Z*.007,X,Y,.301,.114,11,PAPER)
  plate(a+Z*.008,X,Y,.084,1.809,1,TANGERINE)
  for v in BOTH:
   q=a+Y*v*1.027
   cap(q+Z*.008,X,Y,.058,10,0,GUN)
   cap(q+Z*.013,X,Y,.034,7,0,STEEL)
  cheek(t+X*w*i*.5,Y*i,2.44,k,i==-1)
 cheek(t+Y*1.22,-X,w,k,True)
 # Twin offset underslung rolled-steel ledgers. West meter and sightline clear.
 for s in BOTH:
  p=t+X*(w*.5-.329)*s-Y*1.222-Z*.408
  a=p+Y*2.156
  b=p-Z*(.381 if k==0 else 1.161)
  target("Oxide")
  rising(p-Z*(.273 if k==0 else .709)-Y*.042,-X,Z,.298,.676 if k==0 else 1.488,.192,1,IRON,.012)
  span(p,a,.193,FERRO,.106)
  span(b,a,.123,FERRO,.12)
  target("Trim")
  span(b+Z*.061,a+Z*.066,.154,BRONZE,.023)
  for i in [0.18,0.5,0.768]:
   u=p.lerp(a,i);v=b.lerp(a,i)
   span(u,v,.064,STEEL,.065)
  for n,q in enumerate([a,b]):
   prism(q,.244,.239,.216,2,LEAD)
   for r in BOTH:axle(q+X*.127*r,Y*r,.078)
  # Drain spout and pick-up cleat attached to the front beam.
  if k!=0:
   q=p+Y*1.961-Z*.059
   tube(q,q-Z*.211,.071,CABLE,9)
   tube(q-Z*.21,q-Z*.264+Y*.118,.078,SLATE,9,True)
def windows():
 # North wall of the existing tenement. The appliance sits at x=-62.45;
 # do not issue a plate beyond the street reader's backing.
 center=V((-57.71,108.32,0))
 u=-X;f=Y
 target("Brick")
 for j in [0,1]:
  o=center+f*.114+Z*(3.137+j*2.655)
  plate(o,u,Z,11.981,.328,3,BRICK)
 for j in range(7):
  p=center+u*((j-3)*1.886666667)
  a=.368 if j in [0,6] else .293
  plate(p+f*.121+Z*4.48,u,Z,a,8.54,3,BRICK)
 for j in range(6):
  p=center+u*((j-2.5)*1.886666667)
  q=p+f*.089
  target("Brick")
  if j in [1,4,5]:
   plate(q+Z*1.494,u,Z,1.689,2.356,3,BRICK)
  for row in [0,1]:
   a=q+Z*(4.39+row*2.655)
   target("Trim")
   for side in BOTH:
    b=a+u*side*.753
    rising(b+f*.033,u,Z,.073,2.07,.058,1,tint(TEAL,.91),.007)
    rising(a+Z*side*.969+f*.042,u,Z,1.54,.066,.061,0,SATIN,.009)
   rising(a+f*.024,u,Z,.059,1.853,.084,1,GUN,.008)
   rising(a+Z*.23+f*.028,u,Z,1.435,.063,.091,0,BRONZE,.009)
   if (j+row)%3==1:
    for m in range(6):
     b=a+Z*(.366+.107*m)+f*.034
     plate(b,u,(Z-f*.246).normalized(),1.314,.078,1,tint(PAPER,.639+.091*(m%2)))
   for t in BOTH:bolt(a+f*.123+u*(.64*t)+Z*.233,u,Z,.028,BRASS)
 for x in [-63.48,-60.47,-56.081,-51.924]:
  target("Trim")
  p=V((x,108.519,.72))
  tube(p,p+Z*7.88,.051,SLATE,8)
  for i in range(5):
   q=p+Z*(.387+i*1.687)
   tube(q,q+Z*.111,.077,BRONZE,9)
   rising(q-Y*.141+Z*.047,u,Z,.237,.134,.076,2,LEAD,.012)
 for s in BOTH:
  # Bronze tie rod bolts against a lime wash spandrel.
  p=center+X*5.927*s+Y*.062
  for j in range(3):axle(p+Y*.073+Z*(3.777+1.759*j),u,.126)
GUN=(.141,.159,.157); SATIN=(.336,.414,.425)
windows()
for k,(x,h,w) in enumerate([(-62.415,3.10,2.77),(-58.04,5.33,3.),(-53.15,7.57,2.74)]):
 platform(x,h,w,k)
# Eight UV islands may span a metre or two. Trims remain in their atlas;
# the two new physical maps use exact dimensions independent of platform size.
def physical(verts,faces,meters):
 uv=[]
 for face in faces:
  pts=[V(verts[i]) for i in face]
  n=(pts[1]-pts[0]).cross(pts[-1]-pts[0]).normalized()
  u=(Z if abs(n.z)<.84 else Y).cross(n).normalized()
  v=n.cross(u)
  a=math.floor(pts[0].dot(u)/meters)
  b=math.floor(pts[0].dot(v)/meters)
  uv.extend([(p.dot(u)/meters-a,p.dot(v)/meters-b) for p in pts])
 return uv
def scanned(n,k):
 m=bpy.data.materials.new('North Parade | '+n)
 m.use_backface_culling=True;m.use_nodes=True
 tree=m.node_tree
 bs=tree.nodes.get("Principled BSDF")
 if n=="Lamps":
  bs.inputs["Emission Color"].default_value=(.923,.549,.198,1.)
  bs.inputs["Emission Strength"].default_value=1.52
  return m
 def im(file,data,level):
  t=tree.nodes.new('ShaderNodeTexImage')
  t.location=(-815,level)
  t.image=bpy.data.images.load(str(file))
  if data:t.image.colorspace_settings.name='Non-Color'
  t.image.pack()
  t.image.filepath_raw=("//../../../v7/harbor/" if n=="Trim" else "//../../surfaces/")+file.name
  return t
 col=tree.nodes.new('ShaderNodeVertexColor');col.layer_name='Paint'
 col.location=(-831,578)
 mixed=tree.nodes.new("ShaderNodeMixRGB")
 mixed.location=(-456,439);mixed.inputs[0].default_value=1.;mixed.blend_type="MULTIPLY"
 if n=="Trim":
  a,b,c=[legacy/('HarbourCoats_'+k+'.png') for k in ['Base','Normal','ORM']]
 else:
  a,b,c=[surfaces/(k+'_'+j+'.jpg') for j in ['diff','nor_gl','rough']]
 color=im(a,False,276)
 norm=im(b,True,-97)
 rough=im(c,True,-358)
 mapn=tree.nodes.new('ShaderNodeNormalMap');mapn.location=(-347,-97)
 split=tree.nodes.new('ShaderNodeSeparateColor');split.location=(-301,-395)
 tree.links.new(color.outputs[0],mixed.inputs[1]);tree.links.new(col.outputs[0],mixed.inputs[2])
 tree.links.new(mixed.outputs[0],bs.inputs["Base Color"])
 tree.links.new(norm.outputs[0],mapn.inputs[1]);tree.links.new(mapn.outputs[0],bs.inputs['Normal'])
 tree.links.new(rough.outputs[0],split.inputs[0])
 tree.links.new(split.outputs[1 if n=="Trim" else 0],bs.inputs['Roughness'])
 if n=="Trim":tree.links.new(split.outputs[2],bs.inputs['Metallic'])
 else:bs.inputs['Metallic'].default_value=.37 if n=="Oxide" else 0.
 return m
for key,(verts,faces,tex,col,idx) in groups.items():
 material=key[5:]
 if material in ['Oxide','Brick']:tex=physical(verts,faces,1.31 if material=='Oxide' else 1.52)
 origin=V((-57.71,108.32,0))
 mesh=bpy.data.meshes.new(key)
 mesh.from_pydata([tuple(V(v)-origin) for v in verts],[],faces)
 uv=mesh.uv_layers.new(name="Measured");uv.data.foreach_set("uv",list(itertools.chain.from_iterable(tex)))
 vc=mesh.color_attributes.new(name="Paint",type='BYTE_COLOR',domain='CORNER')
 mesh.color_attributes.active_color=vc
 vc.data.foreach_set('color',list(itertools.chain.from_iterable(col)))
 m=scanned(material,material.lower());mesh.materials.append(m)
 if mesh.validate(verbose=True):raise AssertionError(key)
 mesh.update()
 o=bpy.data.objects.new(key,mesh);o.location=origin;scene.collection.objects.link(o)
 print("RACK",key,len(verts),sum(len(f)-2 for f in faces))
bpy.ops.wm.save_as_mainfile(filepath=str(RACK/'FreightRack.blend'),compress=True)
for o in scene.objects:
 m=o.data.materials[0];m.use_nodes=False;m.diffuse_color=(1.,1.,1.,1.)
bpy.ops.export_scene.gltf(filepath=str(RACK.parent/'FreightRack.glb'),export_format='GLB',export_extras=False,export_yup=True,export_normals=True,export_tangents=True,export_vertex_color='ACTIVE',export_animations=False,export_cameras=False,export_lights=False,export_materials='EXPORT',export_image_format='NONE')
