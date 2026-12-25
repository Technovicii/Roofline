"""Yuntai clock office, original architectural model. Metres (E,N,up).
Blender 4.3.2 with actual modelled voussoirs, deep reveals, cast sections and plate joints.
"""
from pathlib import Path
import os
here=Path(__file__).resolve().parent
assets=Path(os.environ.get('ROOFLINE_BASE_ASSETS',here.parents[2]))
kit=assets/'v7/station/source/works.py'
src=kit.read_text().split('for part in ')[0]
exec(compile(src.replace("here=Path(__file__).resolve().parent","here=kit.parent"),str(kit),'exec'))
here=Path(__file__).resolve().parent
import math
# Shared quantitative geometry: [id,x0,x1,Godot z0,z1,low,top].
phys=Path(os.environ.get('HERO_RUNTIME',assets.parent/'game/v7/casting_house.gd'))
plans=ast.literal_eval(re.search(r'const PLATES := (\[.*?\n\])',phys.read_text(),re.S)[1])
palette={
 "Brick":([.605,.563,.526],.0,.90),
 "Ashlar":([.59,.48,.37],.0,.85),
 "Stucco":([.62,.56,.43],.0,.89),
 "Iron":([.079,.147,.14],.48,.62),
 "Coping":([.143,.189,.193],.23,.82),
 "Pane":([.214,.363,.397],.05,.28),
 "Glow":([.91,.62,.275],.0,.52),
 "Amber":([.55,.348,.156],.21,.61),
 "Door":([.101,.095,.069],.15,.66),
 "Aged":([.432,.438,.418],.33,.73),
}
identity=Matrix.Identity(3)
groups={}
def use(key):
 global VV,FF,TT,UU
 VV,FF,TT,UU=groups.setdefault(key,([],[],[],[]))
def hue(key,shade=1):return (0,shade)
def bend(p,q):
 # Explicit metre-based surface UVs for brick, rust and stone, even on endgrain.
 n=(V(q[1])-V(q[0])).cross(V(q[2])-V(q[0]))
 k=max(range(3),key=lambda i:abs(n[i]))
 uv=[(v[1],v[2]) if k==0 else ((v[0],v[2]) if k==1 else (v[0],v[1])) for v in q]
 tile=1.62 if p=="Brick" else (1.50 if p=="Ashlar" else 2.0)
 UU[-8:]=[v/tile for xy in uv for v in xy]
def q0(a,b,c,d,t,cut=(0,0,1,1)):
 raw(a,b,c,d,t,cut)
 bend(working,(a,b,c,d))
raw=quad
quad=q0
spin=identity;base=V((0,0,0));anchor=V((0,0,0))
def paint(k,scale=1.):
 global working
 working=k;use(k)
 return hue(k,scale)
def wallbox(v,du,width,depth,hh,z,k,scale=1.):
 box(place(v,du,z),(width,depth,hh),paint(k,scale),orientation)
def place(v,du,z):
 return face+orientation@V((v,-du,z))
def panel(v0,v1,z0,z1,k,du=0.,depth=.17,tone=1.):
 if min(v1-v0,z1-z0)<.001:return
 wallbox((v0+v1)*.5,du,v1-v0,depth,z1-z0,(z0+z1)*.5,k,tone)
def segment(a,b,d,k,depth=None):
 beam(a,b,d,paint(k),depth)
def arcpoint(c,z,r,h,a,d):
 return place(c+cos(a)*r,d,z+sin(a)*h)
def arch(c,z,r,h,w,d,k,rows=16):
 # Inside edge and face per independent masonry block; no tiled arch decal.
 for j in range(rows):
  a=pi*j/rows+.008;b=pi*(j+1)/rows-.008
  g=paint(k,.94+(j*7%9)*.012)
  out=lambda a:arcpoint(c,z,r+w,h+w,a,d)
  inn=lambda a:arcpoint(c,z,r,h,a,d)
  back=lambda a,d0:arcpoint(c,z,r,h,a,d0)
  quad(inn(b),inn(a),out(a),out(b),g)
  quad(inn(a),inn(b),back(b,d-.34),back(a,d-.34),paint("Ashlar",.895))
def opening(c,l,s,r,h,key,door=False,lamp=False):
 # Set into the masonry by 0.47m. No pretending locked rooms are playable.
 depth=.175
 pad=.24 if door else .2
 for side in (-1,1):
  x=c+side*(r+pad*.5)
  panel(x-pad*.5,x+pad*.5,l,s,"Ashlar",depth,.60)
  panel(x-pad*.42,x+pad*.42,l,s,"Stucco",depth+.302,.041,.835)
  wallbox(c+side*(r+.074),depth+.34,.19,.12,.13,s+.050,"Ashlar",1.04)
 arch(c,s,r,h,pad,depth+.341,"Ashlar",17 if door else 13)
 # Enclosed reveal face behind the sheet, plus an inner shallow protruding trim.
 for j in range(16):
  a=pi*j/16;b=pi*(j+1)/16
  g=paint("Door" if door else ("Amber" if lamp else "Coping"),.723)
  for d0 in [-.38]:
   quad(place(c,d0,s-.002),arcpoint(c,s,r,h,a,d0),arcpoint(c,s,r,h,b,d0),place(c-.003,d0,s-.002),g)
  for d0 in [-.224]:
   tint=paint("Pane",.91)
   quad(place(c,d0,s),arcpoint(c,s,r,h,a,d0),arcpoint(c,s,r,h,b,d0),place(c-.003,d0,s),tint)
  segment(arcpoint(c,s,r,h,a,-.187),arcpoint(c,s,r,h,b,-.187),.058,"Iron")
 panel(c-r,c+r,l,s,"Door",-.43,.04,.98 if door else .87)
 panel(c-r+.043,c+r-.043,l+.07,s-.036,"Pane",-.219,.011)
 for f in (-1,0,1):
  xx=c+f*r*.54
  panel(xx-.033,xx+.033,l+.042,s+h*(1-(f*.54)**2)**.5-.019,"Iron",-.171,.089)
  if lamp:
   # Interior shade and upright fixtures show behind, not an opaque emissive pane.
   panel(xx+.064,xx+.184,l+.38,s-.19,"Glow",-.36,.016,1.)
 for zz in (l+.051,l+(s-l)*.55,s+.024):
  panel(c-r-.014,c+r+.014,zz-.036,zz+.036,"Iron",-.155,.11)
 panel(c-r-.113,c+r+.113,l-.12,l,"Ashlar",.12,.93,1.09)
 if door:
  for side in (-1,1):
   panel(c+side*.38-.057,c+side*.38+.057,1.1,1.36,"Amber",-.107,.13)
def build_face(key,origin,rot,length,bays,rules):
 global face,orientation
 face=V(origin);orientation=R(rot)
 cursor=-length*.5
 for n,(c,r,low,spring,archrise,role) in enumerate(bays):
  left=c-r;right=c+r
  panel(cursor,left,0.,6.754,"Brick",-.009,.284,.946+(n%3)*.024)
  panel(left,right,0.,low,"Ashlar",.121,.414,.944)
  opening(c,low,spring,r,archrise,key,role=="door",role in ("door","ticket"))
  # Profiled brick spandrels meet the actual ring edge.
  for j in range(22):
   x=left+(right-left)*j/22;x2=left+(right-left)*(j+1)/22
   upper=lambda u:spring+archrise*max(0.,1-((u-c)/r)**2)**.5
   quad(place(x,.109,upper(x)-.018),place(x2,.109,upper(x2)-.018),place(x2,.109,3.78),place(x,.109,3.78),paint("Brick",.98))
  # Upper floor has different vertical rhythm, inside the same structural bay.
  split=r*(.72 if role=="door" else .71)
  z1=4.04;z2=5.84;ri=.38
  panel(left,c-split,3.78,6.754,"Brick",-.003,.276)
  panel(c+split,right,3.78,6.754,"Brick",-.003,.276)
  panel(c-split,c+split,3.78,z1,"Brick",-.003,.276)
  opening(c,z1,z2,split,ri,key,lamp=role=="ticket")
  for j in range(14):
   x=c-split+2*split*j/14;x2=c-split+2*split*(j+1)/14
   cap=lambda u:z2+ri*max(0.,1-((u-c)/split)**2)**.5
   quad(place(x,.116,cap(x)),place(x2,.116,cap(x2)),place(x2,.116,6.754),place(x,.116,6.754),paint("Brick",.918))
  cursor=right
 panel(cursor,length*.5,0.,6.754,"Brick",-.021,.311)
 # Base plinth with shallow stepped footing and spring line footing.
 panel(-length*.5,length*.5,0.,.29,"Ashlar",.055,.431,.86)
 panel(-length*.5,length*.5,.29,.416,"Ashlar",.12,.37,1.02)
 panel(-length*.5,length*.5,3.699,3.762,"Amber",.083,.212,.84)
 panel(-length*.5,length*.5,3.762,3.888,"Ashlar",.122,.33,1.05)
 panel(-length*.5,length*.5,6.635,6.79,"Ashlar",.06,.247,.94)
 panel(-length*.5,length*.5,6.771,6.895,"Iron",.134,.305)
 panel(-length*.5,length*.5,6.89,7.032,"Ashlar",.137,.399)
 for i,p in enumerate(rules):
  for za,zb,w1,d1,k in [(0.04,.51,.62,.42,"Ashlar"),(.49,3.5,.475,.37,"Ashlar"),(3.492,3.756,.62,.45,"Ashlar"),(3.835,6.49,.449,.238,"Ashlar"),(6.487,6.785,.614,.39,"Ashlar")]:
   panel(p-w1*.5,p+w1*.5,za,zb,k,.116,d1,.9+i%2*.11)
build_face("South",(35.,26.,0.),0.,16.,[(-5.35,1.44,.55,2.36,.92,"ticket"),(-2.35,1.14,.71,2.23,.77,"window"),(.0,1.17,.405,2.4,1.03,"door"),(2.61,1.03,.71,2.23,.77,"window"),(5.27,1.36,.55,2.36,.9,"ticket")],[-7.64,-3.73,-1.47,1.49,3.89,7.66])
build_face("West",(27.,34.,0.),-pi*.5,16.,[(-5.4,1.37,.66,2.35,.84,"ticket"),(-2.49,1.027,.63,2.28,.83,"window"),(.196,1.269,.4,2.46,1.03,"door"),(3.225,1.395,.58,2.42,.891,"ticket"),(6.18,1.16,.7,2.28,.85,"window")],[-7.64,-3.92,-1.29,1.75,4.84,7.66])
build_face("East",(43.,34.,0.),pi*.5,16.,[(-5.42,1.55,.68,2.38,.86,"window"),(-1.76,1.54,.59,2.45,.87,"ticket"),(1.99,1.57,.58,2.45,.86,"ticket"),(5.65,1.41,.7,2.30,.86,"window")],[-7.65,-3.6,.15,3.83,7.64])
# Flat copper/bitumen roof and technical clock podium. Keep dual-clock UI and original tower.
box((35,34,7.012),(16.008,16.007,.076),paint("Coping"))
box((36,36,8.902),(10.,8.,.096),paint("Coping"))
for north in (-1,1):
 for x in range(31,42):
  for zz in (7.21,8.68):
   box((x,36+north*3.97,zz),(.97,.158,.22),paint("Ashlar",.93+x%3*.074))
  if x<41:
   box((x+.5,36+north*3.96,7.977),(.145,.171,1.49),paint("Iron"))
 for y in range(32,41):
  box((36+north*4.934,y,7.98),(.12,.992,1.78),paint("Brick"))
  if y<40:box((36+north*4.98,y+.5,7.98),(.14,.159,1.6),paint("Ashlar"))
 for zz,th in [(7.24,.21),(8.63,.18),(8.837,.18)]:
  box((36+north*4.977,36,zz),(.156,8.16,th),paint("Ashlar"))
  box((36,36+north*4.007,zz),(10.04,.171,th),paint("Ashlar"))
# Crafted west-side gangway and attached lay-by. One exact-width solid deck per collider.
for nm,x0,x1,z0,z1,lo,hi in plans:
 y0,y1=-z1,-z0
 t=paint("Aged_"+nm)
 box(((x0+x1)*.5,(y0+y1)*.5,(hi+lo)*.5),(x1-x0,y1-y0,hi-lo),t)
 for yy in [y0+.06,y1-.06]:
  box(((x0+x1)*.5,yy,hi-.102),(x1-x0,.08,.26),paint("Iron"))
 for j in range(max(2,int((x1-x0)/.29))):
  x=x0+(j+.5)*(x1-x0)/max(2,int((x1-x0)/.29))
  box((x,(y0+y1)*.5,hi+.002),(.049,y1-y0-.23,.008),paint("Iron",.77))
 for yy in [y0+.168,y1-.168]:
  for s in [.17,.49,.83]:
   x=x0+(x1-x0)*s
   box((x,yy,hi+.005),(.23,.129,.013),paint("Amber",1.13))
# West-wall shallow brackets from doorway pier to under-gangway beams.
for yy in (36.19,37.695):
 segment((26.93,yy,5.11),(23.77,yy,6.798),.158,"Iron",.237)
 segment((26.93,yy,5.22),(25.45,yy,5.997),.176,"Iron",.253)
 box((26.93,yy,5.10),(.30,.42,.56),paint("Ashlar",.879))
# Two knees transfer the outer landing load to the roof wall line. The outer edge
# is a downward exit, not a false guard rail. The shoulder uses two flush sills.
for x in (20.28,24.33):
 segment((x,39.68,5.38),(x,38.682,6.734),.134,"Iron",.211)
 box((x,39.65,5.218),(.357,.384,.27),paint("Ashlar"))
for y in (37.29,37.494):
 box((24.46,y,6.702),(4.67,.089,.256),paint("Iron"))

materials={}
for name,(color,metal,rough) in palette.items():
 m=bpy.data.materials.new(name+"_PBR")
 m.diffuse_color=(*color,1.);m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs["Base Color"].default_value=(*color,.43 if name=="Pane" else 1.)
 p.inputs["Metallic"].default_value=metal;p.inputs["Roughness"].default_value=rough
 if name=="Pane":
  p.inputs["Alpha"].default_value=.43
  m.surface_render_method='DITHERED'
 if name=="Glow":
  p.inputs['Emission Color'].default_value=(*color,1.)
  p.inputs['Emission Strength'].default_value=1.33
 m.use_backface_culling=name!="Pane"
 materials[name]=m
for name,(verts,faces,colors,uv) in groups.items():
 mesh=bpy.data.meshes.new(name)
 mesh.from_pydata(verts,[],faces);mesh.update()
 mesh.uv_layers.new(name="MetreUV").data.foreach_set("uv",uv)
 vc=mesh.color_attributes.new(name="Tint",type="BYTE_COLOR",domain="CORNER");vc.data.foreach_set("color",colors);mesh.color_attributes.active_color=vc
 mesh.materials.append(materials["Aged"] if name.startswith("Aged_") else materials[name])
 obj=bpy.data.objects.new(name,mesh);bpy.context.scene.collection.objects.link(obj)
# Saved source does not inherit unrelated images or the old clock batch.
for img in list(bpy.data.images):
 for m in list(bpy.data.materials):
  if m not in materials.values():bpy.data.materials.remove(m)
 if not img.users:bpy.data.images.remove(img)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(here/'CastingHouse.blend'),compress=True,relative_remap=False)
bpy.ops.export_scene.gltf(filepath=str(here.parent/'CastingHouse.glb'),export_format='GLB',export_materials='EXPORT',export_vertex_color='ACTIVE',export_image_format='NONE',export_normals=True,export_texcoords=True,export_cameras=False,export_lights=False,export_animations=False,export_yup=True)
print('HERO mesh',len(groups),'triangles',sum(len(v[1])*2 for v in groups.values()))
