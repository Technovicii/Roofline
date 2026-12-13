"""Wind-Carved | Western districts. Authoring tool for Blender 4.3.
blender --background --factory-startup --python tideworks.py -- oldtown shipyard observatory
Units are metres; (right, distance, up) = Godot (+X,-Z,+Y). Ctrl-click a
COL_ locator in the outliner to check the collision envelope. All ornament,
letters and architecture are authored here; only the COL_ bounds are invisible.
"""
import bpy, math, sys, random, os
from functools import lru_cache
from math import pi,tau,sin,cos,sqrt
from mathutils import Vector as V, Matrix
from pathlib import Path
BASE=Path(__file__).resolve().parent
DIST=BASE.parent.parent
TEX=DIST.parent.parent/'materials'
FONT=os.environ.get('ROOFLINE_FONT','/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc')
Q=Matrix.Identity(3)
X,Y,Z=[V(a) for a in [(1,0,0),(0,1,0),(0,0,1)]]
def rx(a):return Matrix.Rotation(a,3,'X')
def ry(a):return Matrix.Rotation(a,3,'Y')
def rz(a):return Matrix.Rotation(a,3,'Z')
def ortho(axis):
 z=V(axis).normalized();x=(Y if abs(z.y)<.94 else Z).cross(z).normalized()
 return Matrix((x,z.cross(x),z)).transposed()
@lru_cache(None)
def rgb(s):
 def one(a):
  x=int(a,16)/255
  return x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4
 return V([one(s[i:i+2]) for i in (0,2,4)])
# Prefix selects actual surface, suffix hex (display sRGB) is per-corner pigment.
ink='23323b';dark='131e24';metal='m516169';tin='m94a1a3';brass='mc99755';rust='m9f4f34'
copper='mbc7249';bone='e7ddc7';blue='3d7780';teal='32857f';grey='828989';red='bb482e';gold='eea643'
glass='g325360';oak='wffe2ad';wood='wba9677';cement='cced3d1';amber='!';ice='*';hot='+';bulb='~'
def sycamore_atlas():
 # Hand-built clustered foliage stamp: a whorl of 192 overlapping five-lobed
 # leaves. Stored in the .blend and GLB, opaque cutouts (no alpha sorting).
 import numpy as np
 rng=random.Random(518435)
 size=512
 buf=np.ones((size,size,4),dtype=np.float32)
 buf[:,:,3]=0
 for j in range(216):
  a=rng.random()*tau
  rad=(rng.random()**.7)*.414
  px=int(size*(.5+rad*cos(a)))
  py=int(size*(.5+rad*sin(a)))
  rr=rng.uniform(18,48)
  L=int(rr*1.44)
  x0,x1=max(0,px-L),min(size,px+L)
  y0,y1=max(0,py-L),min(size,py+L)
  yy,xx=np.mgrid[y0:y1,x0:x1]
  xx=(xx-px)/rr;yy=(yy-py)/rr
  a+=rng.uniform(-1.51,1.38)
  u=xx*cos(a)+yy*sin(a);v=yy*cos(a)-xx*sin(a)
  theta=np.arctan2(v,u)
  bound=(.713+.225*np.cos(5*theta)+.052*np.cos(17*theta)+.024*np.sin(39*theta))*(1+.185*np.cos(theta))
  mask=(u*u+v*v)<bound*bound
  g=rng.uniform(.42,.986)
  shape=np.minimum(1.,g*(.93+v*.146+u*.206)+.18*(abs(v)<.027)+.085*(np.cos(5*theta)>.957))
  tmp=buf[y0:y1,x0:x1]
  for i,ratio in enumerate((1.,rng.uniform(.708,1.),rng.uniform(.56,1.))):
   tmp[:,:,i][mask]=shape[mask]*ratio
  tmp[:,:,3][mask]=1.
 img=bpy.data.images.new('SycamoreFiligree',width=size,height=size,alpha=True)
 img.pixels.foreach_set(buf.ravel());img.update();img.pack()
 return img
def upper_rooms():
 # Two shared 512² PBR maps for the inhabited skyline. Independent colour
 # and night emission keep dark sashes around a separately lit apartment.
 import numpy as np
 rng=random.Random(901237)
 size=512
 diffuse=np.ones((size,size,4),dtype=np.float32)
 windows=np.zeros((size,size,4),dtype=np.float32)
 windows[:,:,3]=1.
 yy,xx=np.mgrid[0:64,0:64]
 for iy in range(8):
  for ix in range(8):
   dx=64*ix;dy=64*iy
   base=diffuse[dy:dy+64,dx:dx+64,:3]
   light=windows[dy:dy+64,dx:dx+64,:3]
   wall=rng.uniform(.75,1.)
   plaster=np.ones((64,64),dtype=np.float32)*wall
   plaster*=np.where((xx<2)|(xx==62),.66,1.)
   plaster*=np.where(yy<4,.76,1.)
   plaster*=np.where((yy>48)&(yy<53),.71,1.)
   plaster*=np.where((yy>52)&(yy<55),1.17,1.)
   frame=(xx>=7)&(xx<57)&(yy>=13)&(yy<51)
   plaster[frame]*=.183
   base[:]=plaster[:,:,None]
   on=rng.random()<.33
   drape=rng.randint(0,18)
   tint=rng.choice([(.186,.292,.364),(.109,.246,.315),(.211,.296,.306),(.16,.207,.257)])
   brightness=np.array(rng.choice([(1.,.65,.326),(.561,.8,1.),(1.,.591,.251),(.99,.864,.585)]))*rng.uniform(.41,.94)
   pane=(xx>9)&(xx<54)&(yy>=16)&(yy<48)&((xx<30)|(xx>33))&((yy<38)|(yy>39))
   blinds=pane&((yy>48-drape)|((xx<14)&(yy<38)))
   falloff=.677+yy/67.
   for k in range(3):
    base[:,:,k][pane]=(falloff*tint[k])[pane]
    base[:,:,k][blinds]*=.61
    if on:
     light[:,:,k][pane]=brightness[k]
     light[:,:,k][blinds]*=.19
     light[:,:,k][yy<23]*=.73
   base[10:13,5:59,:]=.962
   base[7:10,6:58,:]=.436
 def image(name,px):
  im=bpy.data.images.new(name,width=size,height=size,alpha=False)
  im.pixels.foreach_set(px.ravel());im.update();im.pack()
  return im
 return image('HillCourt',diffuse),image('WindowCandles',windows)
def surface(key):
 if key in mats:return mats[key]
 label,rough,metallic={'m':('Brushed alloy',.37,.52),'g':('Wet lacquer',.18,.42),'c':('Pitted render',.74,0),
 'w':('Weathered larch',.63,0),'a':('Quay grit',.52,.07),'r':('Ridgeline',.94,0),
 'f':('Inhabited skyline',.54,.09),'l':('Sycamore sprays',.83,.03),'.':('Enamel and linen',.56,.04)}.get(key,('Filament '+key,.32,.12))
 m=bpy.data.materials.new(label);m.use_nodes=True;n=m.node_tree.nodes;link=m.node_tree.links.new
 p=n['Principled BSDF'];p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metallic
 v=n.new('ShaderNodeVertexColor');v.layer_name='Pigment';v.location=(-750,520)
 if key in '!*+~':
  e,power={'!':('ffb65a',2.1),'*':('72e9df',1.75),'+':('ff5329',2.65),'~':('ffedc8',1.35)}[key]
  p.inputs['Base Color'].default_value=(*rgb(e),1)
  p.inputs['Emission Color'].default_value=(*rgb(e),1);p.inputs['Emission Strength'].default_value=power
 elif key=='f':
  front,lamp=upper_rooms()
  diffuse=n.new('ShaderNodeTexImage');diffuse.image=front;diffuse.location=(-780,210)
  emission=n.new('ShaderNodeTexImage');emission.image=lamp;emission.location=(-760,-173)
  mix=n.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.location=(-350,330);mix.inputs[0].default_value=1
  link(diffuse.outputs['Color'],mix.inputs[1]);link(v.outputs['Color'],mix.inputs[2]);link(mix.outputs[0],p.inputs['Base Color'])
  link(emission.outputs['Color'],p.inputs['Emission Color']);p.inputs['Emission Strength'].default_value=.872
 elif key=='l':
  node=n.new('ShaderNodeTexImage');node.image=sycamore_atlas();node.location=(-793,293)
  mix=n.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.location=(-350,330);mix.inputs[0].default_value=1
  link(node.outputs['Color'],mix.inputs[1]);link(v.outputs['Color'],mix.inputs[2]);link(mix.outputs[0],p.inputs['Base Color'])
  cut=n.new('ShaderNodeMath');cut.operation='ROUND';cut.location=(-334,-51)
  link(node.outputs['Alpha'],cut.inputs[0]);link(cut.outputs[0],p.inputs['Alpha'])
 elif key in 'cwar':
  stem={'c':'concrete_floor_02','w':'weathered_planks','a':'asphalt_04','r':'cliff_side'}[key]
  def tex(which,y):
   im=bpy.data.images.load(str(TEX/(stem+'_'+which+'.jpg')),check_existing=True)
   if which=='nor_gl':im.colorspace_settings.name='Non-Color'
   node=n.new('ShaderNodeTexImage');node.image=im;node.location=(-780,y)
   return node.outputs['Color']
  mix=n.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.location=(-350,330);mix.inputs[0].default_value=1
  link(tex('diff',265),mix.inputs[1]);link(v.outputs['Color'],mix.inputs[2]);link(mix.outputs[0],p.inputs['Base Color'])
  if key in 'cw':
   norm=n.new('ShaderNodeNormalMap');norm.inputs['Strength'].default_value=.72;norm.location=(-350,-180)
   link(tex('nor_gl',-120),norm.inputs['Color']);link(norm.outputs[0],p.inputs['Normal'])
 else:link(v.outputs['Color'],p.inputs['Base Color'])
 mats[key]=m;return m
def begin(title):
 global font,mats,rand,collection,group_name,objects,triangles,ncol
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.context.preferences.filepaths.save_version=0
 bpy.context.scene.unit_settings.system='METRIC'
 bpy.context.scene.name=title
 font=bpy.data.fonts.load(FONT)
 mats={};rand=random.Random(title);objects=triangles=ncol=0;group_name=None
def section(name):
 global collection,group_name
 if name==group_name:return
 collection=bpy.data.collections.new(name);bpy.context.scene.collection.children.link(collection);group_name=name
def col(name,p,size):
 global ncol
 ncol+=1
 ob=bpy.data.objects.new('COL_'+str(ncol).zfill(3)+'_'+name,None);collection.objects.link(ob)
 ob.empty_display_type='CUBE';ob.empty_display_size=.5;ob.location=V(p);ob.scale=V(size)
 ob.hide_render=True;ob.show_in_front=False
def new(name,p=(0,0,0)):
 global verts,faces,paints,origin,title
 title=name;origin=V(p);verts=[];faces=[];paints=[]
def finish():
 global objects,triangles
 if not verts:return
 me=bpy.data.meshes.new(title);me.from_pydata(verts,[],faces);me.update()
 o=bpy.data.objects.new(title,me);o.location=origin;collection.objects.link(o)
 keys=sorted(set(a[0] for a in paints))
 for k in keys:me.materials.append(surface(k))
 slots={k:keys.index(k) for k in keys}
 uv=me.uv_layers.new(name='Graindirection')
 co=me.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='CORNER')
 uv=me.uv_layers['Graindirection']
 for polygon,(key,colr,smooth) in zip(me.polygons,paints):
  polygon.material_index=slots[key];polygon.use_smooth=smooth
  nx,ny,nz=polygon.normal
  dim=max([(abs(nz),2),(abs(ny),1),(abs(nx),0)])[1]
  k={'c':.255,'w':.31,'r':.05,'a':.182}.get(key,0)
  c=rgb(colr)*(1.-.25*max(0.,-nz))
  if key=='f':
   pts=[verts[vi] for vi in polygon.vertices]
   axis=1 if dim==0 else 0
   low=min(t[axis] for t in pts);top=max(t.z for t in pts)
   width=max(.1,max(t[axis] for t in pts)-low)
   bays=max(2,round(width/2.745))
   seed=(round(low*7)+round(top*.843))%8
  for i in polygon.loop_indices:
   x,y,z=verts[me.loops[i].vertex_index]
   if k:
    uv.data[i].uv=((x*k,y*k) if dim==2 else ((x*k,z*k) if dim==1 else (y*k,z*k)))
   elif key=='f':
    u=(y if axis else x)
    uv.data[i].uv=((seed+(u-low)*bays/width)/8.,((z-top)/3.287+(seed*5)%8)/8.) if dim!=2 else (.001,.001)
   elif key=='l':
    uv.data[i].uv=((0.,0.),(1.,0.),(1.,1.),(0.,1.))[(i-polygon.loop_start)%4]
   # Top-to-bottom ambient occlusion at the wet foundations.
   ambient=1+min(0,max(-.59,(z+origin.z+1.8)*.022))
   co.data[i].color=(*(c*ambient),1.)
 me.color_attributes.active_color=co
 me.calc_loop_triangles();objects+=1;triangles+=len(me.loop_triangles)
 print(title,len(me.loop_triangles),'tris',len(keys),'materials')
def mesh(vs,fs,m,smooth=False):
 off=len(verts);verts.extend([V(p)-origin for p in vs]);faces.extend([tuple(off+i for i in f) for f in fs])
 key,colr=('.',m) if len(m)==6 else (m[0],m[1:] or 'ffffff')
 paints.extend([(key,colr,smooth)]*len(fs))
def loft(p,loops,m,q=Q,cap=True,smooth=False,close=False):
 n=len(loops[0]);vs=[];fs=[]
 for j,row in enumerate(loops):
  vs.extend([V(p)+q@V(a) for a in row])
  if j or close:
   b=j*n;t=((j-1)%len(loops))*n
   for i in range(n):
    ix=(i+1)%n;fs.append((t+i,t+ix,b+ix,b+i))
 if cap:fs.extend([tuple(reversed(range(n))),tuple(range(b,b+n))])
 mesh(vs,fs,m,smooth)
def box(p,size,m,q=Q,b=0):
 a,d,h=V(size)*.5
 if b<=0:
  lo=[(-a,-d,-h),(a,-d,-h),(a,d,-h),(-a,d,-h)]
  mesh([V(p)+q@V((x,y,z)) for z in (-h,h) for x,y,_ in lo],[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],m)
  return
 b=min(a*.88,d*.88,h*.88,b)
 def loop(a,d,h,r):
  return [(-a+r,-d,h),(a-r,-d,h),(a,-d+r,h),(a,d-r,h),(a-r,d,h),(-a+r,d,h),(-a,d-r,h),(-a,-d+r,h)]
 loft(p,[loop(a-b,d-b,-h,b*.44),loop(a,d,-h+b,b),loop(a,d,h-b,b),loop(a-b,d-b,h,b*.44)],m,q)
def lathe(p,prof,m,n=16,q=Q,cap=True,close=False,smooth=False):
 loft(p,[[(r*cos(tau*i/n),r*sin(tau*i/n),h) for i in range(n)] for h,r in prof],m,q,cap,smooth,close)
def cyl(p,r,h,m,n=12,q=Q,b=0):
 a=h*.5;b=min(b,r*.65,a*.77)
 lathe(p,[(-a,r-b),(-a+b,r),(a-b,r),(a,r-b)] if b else [(-a,r),(a,r)],m,n,q)
def ring(p,r,w,h,m,n=24,q=Q):
 a=h*.5
 lathe(p,[(-a,r),(a,r),(a,r-w),(-a,r-w)],m,n,q,False,True)
def beam(a,b,w,m,depth=None):
 v=V(b)-V(a);box((V(a)+V(b))*.5,(w,depth or w,v.length),m,ortho(v))
def pole(a,b,r,m,n=7):
 v=V(b)-V(a);cyl((V(a)+V(b))*.5,r,v.length,m,n,ortho(v))
def flex(points,r,m,n=6):
 for a,b in zip(points,points[1:]):pole(a,b,r,m,n)
def span(a,b,drop,r,m,n=9):
 points=[V(a).lerp(V(b),i/n)-Z*drop*4*i/n*(1-i/n) for i in range(n+1)]
 flex(points,r,m,5);return points
def letters(p,text,width,height,m=bone,yaw=0):
 c=bpy.data.curves.new('Letterpress','FONT');c.font=font;c.body=text;c.resolution_u=2;c.fill_mode='FRONT'
 o=bpy.data.objects.new('Typeface',c);collection.objects.link(o)
 me=o.to_mesh();v=[i.co.copy() for i in me.vertices];fs=[tuple(f.vertices) for f in me.polygons]
 mnx=min(a.x for a in v);mny=min(a.y for a in v);dx=max(a.x for a in v)-mnx;dy=max(a.y for a in v)-mny
 s=min(width/dx,height/dy);q=rz(yaw)
 mesh([V(p)+q@V(((a.x-mnx-dx*.5)*s,0,(a.y-mny-dy*.5)*s)) for a in v],fs,m)
 o.to_mesh_clear();bpy.data.objects.remove(o,do_unlink=True);bpy.data.curves.remove(c)
def plaque(p,text,w,h,base,m=bulb,yaw=0):
 p=V(p);r=rz(yaw)
 box(p,(w,.155,h),base,r,.045)
 for s in (-1,1):box(p+r@V((0,-.085,s*(h*.5-.058))),(w-.085,.02,.024),brass,r)
 letters(p-r@Y*.093,text,w-.19,h*.68,m,yaw)
def export(name):
 for screen in bpy.data.screens:
  for a in screen.areas:
   if a.type=='VIEW_3D':
    a.spaces.active.shading.color_type='VERTEX'
    a.spaces.active.region_3d.view_location=(0.,40.,4.);a.spaces.active.region_3d.view_distance=34.
 bpy.ops.file.make_paths_relative()
 bpy.ops.wm.save_as_mainfile(filepath=str(BASE/(name+'.blend')),compress=True,relative_remap=True)
 bpy.ops.export_scene.gltf(filepath=str(DIST/(name+'.glb')),export_format='GLB',export_vertex_color='ACTIVE',
  export_normals=True,export_texcoords=True,export_animations=False,export_cameras=False,export_lights=False,export_yup=True,export_extras=False)
 print("EXPORTED",name,"objects",objects,"triangles",triangles,"collider nodes",ncol,flush=True)

# Physical set. The playable finish and its COL_ envelope share one invocation,
# with all embellishments (rivets, paint, brass medallions) inset or <=12 mm.
def landing(i):
 d=40*i
 new('WindRose_%02d'%i,(0,d,0))
 cyl((0,d,.003),.802,.009,brass,48)
 cyl((0,d,.008),.734,.003,ink,48)
 ring((0,d,.011),.697,.023,.003,ice,48)
 ring((0,d,.011),.552,.014,.003,copper,40)
 for k in range(8):
  a=rz(k*pi/4);p=V((0,d,.011))
  box(p+a@Y*.603,(.029,.084,.004),amber if k==0 else brass,a)
  cyl(p+a@Y*.77,.014,.004,dark,6)
 # The albatross seal, split left and right in enamel and aged copper.
 for s in (-1,1):
  for j in range(3):
   p=V((0,d+.26-j*.15,.011))
   beam(p,p+V((s*(.455-.083*j),-.19,0)),.043,bulb if j==0 else brass,.005)
 finish()
def rail(x,a,b,z,colr=metal):
 for j in range(3):
  d=a+(b-a)*j*.5
  box((x,d,z+.47),(.076,.085,.94),colr)
  box((x,d,z+.075),(.13,.14,.15),tin)
 for h,r in [(.45,.022),(.92,.043)]:pole((x,a,z+h),(x,b,z+h),r,colr)
 col('Rail',(x,(a+b)/2,z+.472),(.095,b-a+.07,.944))
def floor(x,a,b,w,kind,h=0,cat=False):
 skin,trim,stripe={'pier':('wffeacf',rust,bone),'tile':('cfffaee','8b7056',brass),'shop':('ceaf0e8',teal,gold),
 'yard':('ac7d6df',metal,gold),'station':('cf7f2e3','m6f898e','f4b64a'),'slip':('m708b92',gold,ink)}[kind]
 l=b-a;d=(a+b)*.5;depth=.38 if cat else .73
 p=(x,d,h-depth*.5);size=(w,l,depth)
 box(p,size,skin);col('Deck',p,size)
 box((x,d,h-depth+.04),(w+.045,l,.093),trim)
 for s in (-1,1):
  k=x+s*(w*.5-.087)
  box((k,d,h-.046),(.175,l,.097),trim)
  if not cat:
   k-=s*.22
   box((k,d,h+.003),(.068,l-.12,.007),stripe)
   for j in range(int(l/3)):
    dd=a+1.23+j*3.0
    box((k+s*.22,dd,h+.005),(.128,.54,.006),ice if kind in ('slip','yard') else bulb)
   box((x+s*(w/2-.3),d,h-depth-.236),(.28,l-.1,.475),ink)
   if kind in ('yard','slip'):
    for j in range(int(l/3)):
     dd=a+1.53+j*3.0
     beam((x+s*(w/2-.246),dd-1.5,h-1.15),(x+s*(w/2-.246),dd+1.5,h-2.68),.135,rust)
     beam((x+s*(w/2-.246),dd-1.5,h-2.68),(x+s*(w/2-.246),dd+1.5,h-1.15),.135,metal)
    box((x+s*(w/2-.246),d,h-2.67),(.25,l-.1,.198),tin)
 step={'pier':.86,'tile':2.1,'shop':4.2,'station':1.5,'yard':3.25,'slip':1.53}[kind]
 for j in range(1,int(l/step)+1):
  dd=a+j*step
  if dd<b-.12:box((x,dd,h+.001), (w-.79,.019,.004),ink if kind!='tile' else '8d7f6a')
 if kind in ('station','tile','yard','slip') and not cat:
  for xx in (-1.65,1.65):
   if w<4.6:continue
   box((x+xx,d,h+.001),(.019,l-.085,.003),ink if kind!='tile' else '8d7f6a')
   if kind in ('yard','slip'):
    for j in range(int(l/step)):
     box((x+xx,a+.7+j*step,h+.004),(.075,.54,.005),gold)
 if cat:return
 if kind in ('tile','shop','station'):
  # Thick masonry foundation and ribbon windows. Do not extend into jump gaps.
  box((x,d,-11.85),(w-.92,l-.72,22.2), 'c9ca7a7' if kind!='tile' else 'cddd2b9')
  for z in (-3,-6.5,-10):
   box((x,d,z),(w-.57,l-.63,1.38),glass)
   box((x,d,z-.73),(w-.35,l-.38,.164),tin)
  for xx in range(-3,4):
   if abs(xx)<w/2-.32:
    for dd in (a+.273,b-.273):box((x+xx,dd,-6.1),(.11,.14,10.3),metal)
 else:
  for xx in (-1,1):
   box((x+xx*(w*.5-.7),d,-13),(.68,.88,24.6),rust if kind=='pier' else metal)
   for sign in (-1,1):
    beam((x+xx*(w*.5-.7),d,-6.12),(x+xx*(w*.5-.7),d+sign*(l*.5-.276),-1),.36,metal)
def gap(d,w,side,kind):
 # Separate low-speed route, visually carried by side brackets; same-height top.
 x=side*(w*.5-.89)
 floor(x,d-1.5,d+1.5,1.77,kind,cat=True)
 for s in (-1,1):
  box((-.88*side,d+s*1.618,-.079),(w-1.86,.228,.17),gold)
  for i in range(9):
   xx=-.88*side+(i-4)*(w-2.4)/9
   box((xx,d+s*1.62,.008),(.187,.144,.008),ink,rz(-.43))
  box((-.88*side,d+s*1.5,-.39),(w-1.83,.08,.17),metal)
def vault(x,d,w,h,kind):
 if kind=='tile':
  box((x,d,h*.5),(w,.52,h), 'cd5ad83',b=.042)
  box((x,d,h-.069),(w+.018,.568,.138), 'fedcb0',b=.021)
  for k in range(5):box((x-w*.43+k*w*.215,d-.267,h*.42),(.067,.022,h*.73),'b5805e')
 else:
  box((x,d,h*.48),(w-.06,.58,h*.951),metal,b=.043)
  box((x,d,h-.069),(w,.61,.138),gold if kind!='shop' else teal,b=.024)
  for n in (-1,1):
   box((x,d+n*.287,h*.46),(w-.36,.038,.39),ink)
   for j in range(4):box((x,d+n*.326,h*.305+j*.088),(w-.48,.065,.038),tin,rx(-n*.22))
   for s in (-1,1):
    box((x+s*(w*.5-.19),d+n*.317,h*.57),(.111,.051,h*.74),gold)
    box((x+s*(w*.5-.19),d+n*.354,h*.73),(.089,.031,.14),bulb)
 col('Vault',(x,d,h*.5),(w,.61,h))
def under(x,d,w):
 for s in (-1,1):
  xx=x+s*(w*.5-.16)
  box((xx,d,1.12),(.32,.72,2.24),metal)
  box((xx,d,.17),(.384,.79,.34),rust)
  box((xx,d-.364,1.02),(.124,.032,.54),ice)
  col('Post',(xx,d,1.12),(.335,.755,2.24))
 box((x,d,1.747),(w,.765,1.115),tin,b=.08)
 for s in (-1,1):
  box((x,d+s*.386,1.76),(w-.37,.052,.58),ink)
  box((x,d+s*.399,1.27),(w-.18,.042,.131),gold)
  for j in range(int(w/.19)-4):box((x-w*.5+.44+.19*j,d+s*.423,1.76),(.069,.051,.508),metal)
 box((x,d,2.332),(w-.64,.59,.081),dark)
 col('Slide',(x,d,1.777),(w,.827,1.176))
def route(scene):
 section('01  /  playable roofs and mechanical inlays')
 kinds={'oldtown':['shop','pier','shop','station','shop','pier','tile'],
 'shipyard':['yard','slip','yard','yard','slip','yard','slip'],
 'observatory':['tile','tile','pier','tile','pier','tile','tile']}[scene]
 # V=low wall, G=broken deck, S=slide under a service duct.
 actions={'oldtown':'VGSVGV','shipyard':'GVGSGV','observatory':'VGVSGV'}[scene]
 start=-10
 for i,kind in enumerate(kinds):
  before=actions[i-1] if i else ' ';after=actions[i] if i<6 else ' '
  d=40*i;c=d+20;end=c-(1.5 if after=='G' else 0) if i<6 else 250
  new('Course_%02d'%i,(0,d,0))
  floor(0,start,end,9,kind)
  if i and before!='G':box((0,start,-.088),(8.66,.167,.18),metal)
  if i==6:
   rail(-4.377,247.23,249.87,0);rail(4.377,247.23,249.87,0)
  if after=='G':gap(c,9,-1 if i==1 else 1,kind)
  if after=='V':vault(.73 if i%2 else -.67,c,4.8 if scene!='shipyard' else 5.7,.83 if kind!='tile' else .73,kind)
  if after=='S':under(.692,c,5.27)
  if scene=='shipyard' and i in (0,3,4):
   rail(4.345,d+5,d+13,0,red);rail(-4.345,d-6,d+4,0)
  if scene=='observatory' and i in (0,1,3,5):rail(-4.335 if i%2 else 4.335,d-4,d+6,0,brass)
  finish()
  if i:landing(i)
  start=c+(1.5 if after=='G' else 0)


# -------------------  TIDEWHEEL, OLD TOWN  -------------------------------
def bearing(p,r):
 p=V(p)
 for rad,w,depth,m in [(r,.137*r,.119*r,rust),(.93*r,.034*r,.142*r,brass),(.86*r,.038*r,.109*r,metal),(.303*r,.105*r,.194*r,copper)]:
  ring(p,rad,w,depth,m,48,rx(pi/2))
 for i in range(32):
  a=ry(tau*i/32)
  box(p+a@Z*r*1.024,(r*.103,r*.103,.096*r),brass if i%8==0 else rust,a)
 for i in range(8):
  a=ry(tau*i/8)
  box(p+a@Z*r*.534,(r*.109,r*.092,r*.615),rust,a)
  box(p+a@Z*r*.545-Y*.047*r,(r*.035,.014*r,.53*r),brass,a)
  cyl(p+a@Z*r*.914-Y*.096*r,.029*r,.13*r,metal,8,rx(pi*.5))
  cyl(p+a@Z*r*.247-Y*.099*r,.021*r,.049*r,tin,8,rx(pi*.5))
  q=ry(tau*(i+.5)/8)
  box(p+q@Z*r*.903-Y*.074*r,(r*.149,r*.01,.027*r),amber,q)
 cyl(p,.204*r,.211*r,metal,24,rx(pi/2))
 cyl(p-Y*.124*r,.153*r,.1*r,brass,20,rx(pi/2),b=.04)
 ring(p-Y*.182*r,.131*r,.018*r,.025*r,amber,24,rx(pi/2))
 cyl(p-Y*.184*r,.10*r,.081*r,ink,8,rx(pi/2))
def tidewheel():
 section('02  /  Tidal governor · dawn')
 for name,p,r in [('TideWheelL',(-11.77,9.84,4.43),6.18),('TideWheelR',(10.06,12.35,2.9),5.02),('TideWheelTop',(0,17.15,13.98),8.08)]:
  new(name,p);bearing(p,r);finish()
 new('GovernorFrame',(0,9,4))
 for s in (-1,1):
  for d in (-5.4,4.2,19.16):
   x=6.14*s
   for dx in (-.73,.73):box((x+dx,d,1.9),(.35,.53,40.2),rust)
   for i in range(-4,6):
    z=4*i
    beam((x-.71*s,d,z),(x+.71*s,d,z+2),.22,metal)
    beam((x+.71*s,d,z+2),(x-.71*s,d,z+4),.22,metal)
    box((x,d,z),(1.98,.86,.26),brass)
   box((x+s*.467,d-.37,5.4),(.128,.138,10.8),brass)
   box((x,d,22.01),(1.72,.66,.23),hot)
  for z in (-1.27,7.92,19.95):
   box((s*6.39,6.8,z),(1.38,24.85,.37),metal)
   for i in range(7):box((s*6.39,-4.4+i*3.61,z+.21),(1.44,.155,.11),rust)
  x=s*5.113
  for i in range(3):
   pole((x+s*.23*i,-6,-2.6+i*.48),(x+s*.23*i,19.78,-2.6+i*.48),.18,copper)
  for z in (1.75,2.67,5.53):
   box((s*5.23,4.22,z),(.15,.58,.27),amber)
  for i in range(4):
   beam((s*5.46,19.22,i*5+1),(s*12.9,19.22,i*5+6),.357,rust)
  for d in (-4.7,3.52,19.66):
   beam((s*5.8,d,4.31),(s*2.94,d,7.83),.47,metal)
  # Lanterns and guide drums at the throat of the tower.
  for d in (-3.4,2.32,16.5):
   box((s*4.996,d,.22),(.64,.74,1.86),ink,b=.05)
   cyl((s*4.996,d,1.26),.327,.26,copper)
   cyl((s*4.996,d,1.53),.203,.313,bulb)
   cyl((s*4.996,d,1.72),.293,.138,tin)
  # Round observation hut on each rotor axle
  x=-11.77 if s<0 else 10.06;d=9.84 if s<0 else 12.35;z=4.43 if s<0 else 2.9
  pole((x,d,z),(x,d+6,z),.67,metal,12)
  box((x,d+4.4,-1.5),(4.1,3.9,22.4),ink)
  box((x,d+5.,10.22),(5.,4.8,1.73),glass)
  box((x,d+5.,11.3),(5.39,5.19,.43),red)
  for dx in [-2.37,-.79,.79,2.37]:box((x+dx,d+2.58,10.22),(.102,.14,1.73),bronze())
 for d in (-4.7,3.52,19.66):box((0,d,8.12),(13.28,.93,.74),metal)
 for z in (13.94,17.37,21.49):
  box((0,19.68,z),(26.9,1.28,.6),rust)
  box((0,18.96,z),(26.95,.22,.14),brass)
 pole((0,17.96,13.98),(0,20.8,13.98),.83,ink,16)
 plaque((0,3.005,8.16),'回湾  ·  防潮塔',4.56,.92,'27414a',bulb)
 for d in (-3.,18.9):
  for s in (-1,1):span((s*6.07,d,13.7),(s*14.3,d+9.1,7.2),2,.05,ink)
 finish()
def bronze():return brass
def rows(p,angle,w,nr,nf,base,m):
 # Slab tenement with steel shutters, weathered tile lintels and a roof tank.
 q=rz(angle);p=V(p)
 def B(x,y,z,wx,dy,h,c):box(p+q@V((x,y,z)),(wx,dy,h),c,q)
 high=nf*2.91
 B(0,4.64,high*.5-8,w,9.19,high+16,base)
 B(0,4.64,high+.112,w+.52,9.71,.23,m)
 B(.18*w,5.134,high+1.18,w*.41,3.72,2.37,base)
 B(.18*w,5.134,high+2.451,w*.427,3.89,.166,m)
 for f in range(nf):
  z=2.91*f+1.424
  B(0,-.112,z-.995,w+.2,.36,.204,m)
  for j in range(nr):
   x=w*((j+.5)/nr-.5); ww=w/nr*.76
   g=rand.choice([glass,glass,glass,'g51727b','g694e3a','dbaa63',amber])
   B(x,-.063,z,ww,.21,1.58,g)
   B(x,-.199,z,.092,.103,1.61,ink)
   B(x,-.184,z+.36,ww,.087,.08,m)
   if (j+2*f)%5==0:
    B(x+.15,-.49,z+.89,ww*1.17,1.24,.111,rand.choice([red,teal,blue,gold]))
    B(x+.15,-.52,z-.85,ww*1.17,1.21,.14,grey)
    B(x+.15,-1.03,z-.38,ww*1.17,.087,.75,m)
    B(x+.15,-1.04,z+.036,ww*1.17,.103,.077,tin)
  if f%2:
   B(w*.463,-.22,z,.39,.62,1.38,'b5ae99')
   for k in range(4):B(w*.463,-.552,z-.42+k*.225,.32,.05,.071,ink)
 for s in (-1,1):
  B(s*(w*.5-.12),-.206,high*.5,.131,.178,high,copper)
 # Wrapped return-wall strips and staircase facing player
 for s in (-1,1):
  for f in range(nf):
   B(s*(w*.5+.009),4.89,2.91*f+1.3,.06,7.16,1.36,glass)
  for j in range(4):B(s*(w*.5+.062),1.724+j*2.03,high*.5,.18,.24,high,m)
 if rand.random()<.65:
  pp=p+q@V((-w*.292,2.372,high))
  cyl(pp+Z*1.45,1.287,2.53,'m8b7160',10)
  for z in (.54,1.42,2.53):cyl(pp+Z*z,1.331,.097,ink,10)
  lathe(pp,[(2.709,1.47),(3.3,.21)],rust,10)
 else:
  pp=p+q@V((-w*.28,2.04,high))
  pole(pp,pp+Z*5.09,.057,tin)
  for z in (3.68,4.44,4.82):box(pp+Z*z,(2.61,.054,.051),metal,q)
def washline(a,b,drop=1.44,cloth=True):
 line=span(a,b,drop,.018,ink,12)
 for i in range(1,11):
  p=line[i];v=(line[i+1]-p)
  if cloth:
   if i%4==0:continue
   m=rand.choice([bone,'e9c79e','627682','a3b9b6','bf644d','7a929a'])
   t=min(.83,.76/v.length);v*=t
   h=rand.uniform(.57,1.14)
   mesh([p,p+v,p+v+V((0,-.103,-h*.53)),p+v+V((.065,.189,-h)),
         p+V((.055,.149,-h*.967)),p+V((-.062,-.076,-h*.37))],[(0,5,2,1),(5,4,3,2)],m)
   for end in (p,p+v):box(end,(.043,.063,.104),wood)
  else:
   cyl(p-Z*.069,.053,.14,ink,6)
   cyl(p-Z*.169,.067,.112,amber if i%3 else bulb,7)
def tenements():
 section('03  /  Port terraces and drying lines')
 for side in (-1,1):
  for k,ds in enumerate([[-8,8,26,44,62,80],[96,115,134,152,170],[188,207,226,245,263]]):
   new('Rookeries_%s_%d'%('W' if side<0 else 'E',k),(side*13,ds[len(ds)//2],0))
   for d in ds:
    if (side<0 and 81<d<166) or (side>0 and 169<d<227):continue
    x=rand.uniform(10,15.5) if d>24 else rand.uniform(16.,21.)
    h0=rand.uniform(-9.0,-3.2);n=rand.randint(3,6)
    if d in (44,62,80,96,115,134,226,245):x+=2.3
    rows((side*x,d,h0),-side*pi/2+rand.uniform(-.073,.073),rand.uniform(12,16.87),5,n,
         rand.choice(['cc59275','ca9c0b9','ce6d6ab','cdebc94','cdbc8b8']),rand.choice(['52656d','744f3e','658083']))
    if d in (26,62,152,170,226):washline((side*(x-.8),d-6.8,4.1),(side*(x-3.8),d+6.68,6.1),1.02)
   finish()
 for i,d in enumerate((31,47,70,91,147,168,222,233)):
  new('Festival_%s'%i,(0,d,5))
  for s in (-1,1):
   cyl((s*6.1,d,1),.102,12.04,copper,7)
   box((s*6.1,d,6.749),(.13,1.125,.148),ink)
   for dz in (6.4,6.8):span((s*6.1,d,dz),(s*12.37,d+8,dz+1.53),.8,.024,ink)
  washline((-6.1,d-.48,6.66),(6.1,d+.48,6.98),1.07,i in (2,4,5))
  span((-6.1,d+.5,6.81),(6.1,d-.48,6.5),1.43,.024,ink)
  finish()
 # Lower quarters tumbling towards the water and far ferries.
 district_skyline('oldtown')
def district_skyline(scene):
 section('10  /  submerged lowlands and city parallax')
 for s in (-1,1):
  new(('West' if s<0 else 'East')+'Loft',(s*85,120,-12))
  for k in range(3):
   for j in range(23):
    d=rand.uniform(-8.,8.)-73+17.8*j
    x=s*(rand.uniform(29.,40.)+k*34.)
    if scene=='oldtown' and s>0 and 149<d<242:x+=95
    if scene=='shipyard':x+=s*20.5
    if scene=='observatory':x+=2
    w=rand.uniform(7,17.1);dp=rand.uniform(7,18.3)
    h=rand.uniform(-13.11,7.2)+k*rand.uniform(3.7,13.8)
    if scene=='observatory':h=h*.30-11.
    m=rand.choice(['617381','78858e','626b73','5b7482','b59575','91a0a0'])
    box((x,d,(h-47)*.5),(w,dp,h+47),'f'+m)
    if not (j+2*k)%4:
     box((x+w*.23,d,h+1.847),(w*.454,dp*.752,4.08),'f'+m)
     box((x+w*.23,d,h+3.976),(w*.476,dp*.768,.231),tin)
    if (j+3*k)%6==2:
     cyl((x+w*.23,d+dp*.21,h+1.454),w*.119,3.13,'m87776b',8)
     cyl((x+w*.23,d+dp*.21,h+3.069),w*.137,.234,metal,8)
    box((x,d,h-.47),(w+.57,dp+.41,.53),metal)
    box((x-w*.11,d,h+.796),(w*.457,dp*.61,1.95),ink)
    if j%5==1:
     box((x,d,h+4.65),(.237,.234,8.42),metal)
     box((x,d,h+8.97),(.32,.32,.31),hot)
    for i in range(2 if scene!='observatory' else 4):
     z=h-rand.uniform(1.14,4.87)-4.53*i
     ww=rand.uniform(.135,.63)*w
     color=rand.choice([glass,glass,amber,'b59574',ice]) if scene!='observatory' else rand.choice([amber,bulb,'d6ae77'])
     if i==0 and j%3==1:
      box((x,d-dp*.5-.052,h-.704),(ww,.098,.112),color)
      box((x-s*w*.5,d,h-.704),(.137,ww,.121),color)
  finish()
 new('BaySoundings',(0,140,-29))
 box((0,140,-29),(1936,1936,1.74),'g36566b')
 for i in range(228):
  x=rand.uniform(-165,165);d=rand.uniform(-45,312)
  box((x,d,-28.117),(rand.uniform(.8,12.4),rand.uniform(.1,1.02),.04),rand.choice(['g4e6a76','g46606c','g597885']))
 finish()


def terrace(s,d,l=8.75,w=4.1,skin='shop'):
 x=s*(4.5+w*.5)
 floor(x,d-l*.5,d+l*.5,w,skin)
 return x
def awning(s,d,length,h,base,m2=bone):
 # A faltering striped canvas, scalloped front apron, sewn valleys.
 n=11;start=d-length*.5
 for i in range(n):
  edge=start+length*i/n;y2=edge+length/n
  m=base if i%3!=1 else m2
  pts=[]
  for y,dh in [(edge,0),((edge+y2)/2,-.086),(y2,0)]:
   pts.extend([(s*8.7,y,h+.8+dh),(s*6.49,y,h+.25+dh),(s*4.51,y,h+dh),(s*4.53,y,h-.24+dh)])
  mesh(pts,[(j,j+1,j+5,j+4) for j in [0,1,2,4,5,6]],m)
 for y in [start+.127,d,start+length-.127]:
  pole((s*8.57,y,h+.725),(s*4.57,y,h-.053),.048,metal)
  pole((s*8.27,y,h-.88),(s*5.82,y,h+.217),.038,copper)
 for y in [start+.07,start+length-.07]:
  box((s*4.84,y,h*.5),(.111,.11,h),brass)
  col('StallPost',(s*4.84,y,h*.5),(.111,.11,h))
 pole((s*4.51,start,h),(s*4.51,start+length,h),.046,wood)
 pole((s*6.44,start+.3,h+.166),(s*6.44,start+length-.3,h+.166),.035,bulb)
def lantern(x,d,h):
 p=V((x,d,h))
 lathe(p,[(-.32,.13),(-.245,.204),(-.08,.269),(.079,.269),(.245,.204),(.32,.13)],red,9)
 for sign in (-1,1):
  cyl(p+Z*sign*.323,.144,.087,brass,9)
  cyl(p+Z*sign*.227,.237,.036,amber,9)
 cyl(p-Z*.496,.032,.238,gold,6)
def stall(s,d,caption,paint,mode):
 new('Shop_'+mode,(s*6,d,0))
 terrace(s,d,9.2,4.3,'pier')
 awning(s,d,7.2,3.14,paint)
 x=s*8.48
 box((x,d,2.2),(.62,8.99,4.4),'cebd1ac')
 col('Backroom',(x,d,2.2),(.62,8.99,4.4))
 for j in (-1,0,1):
  y=d+j*2.245
  box((s*8.104,y,1.93),(.14,2.018,2.76),glass)
  for z in (1.037,2.126):box((s*8.019,y,z),(.152,2.03,.087),tin)
  for dy in (-.97,0,.97):box((s*8.02,y+dy,1.93),(.121,.099,2.802),wood)
 for h in (.158,.705,1.211):
  box((s*7.36,d,h),(1.26,6.98,.114),wood)
 col('Shelf',(s*7.36,d,.63),(1.26,6.98,1.29))
 for j in range(8):
  y=d-2.995+j*.849
  box((s*7.42,y,.934),(.745,.768,.365),paint)
  box((s*7.04,y,1.002),(.036,.23,.102),bone)
  box((s*7.38,y,.428),(.733,.789,.386),oak)
 # At eye level in a three-quarter view, with a second hanging sign facing the path.
 plaque((s*4.394,d+.43,2.81),caption,4.12,.84,paint,bulb,-s*pi/2)
 plaque((s*6.037,d-3.74,2.99),caption,2.98,.76,ink,amber)
 for y in (d-2.69,d+2.69):lantern(s*4.651,y,2.513)
 for j in range(3):
  y=d+(j-1)*1.68;x=s*5.49
  box((x,y,.412),(1.2,1.567,.824),wood,b=.032)
  box((x,y,.859),(1.32,1.653,.104),oak,b=.019)
  box((x-s*.609,y,.46),(.072,1.228,.458),paint)
  col('Counter',(x,y,.45),(1.32,1.651,.9))
  if mode=='Flowers':
   for i in range(2):
    p=V((x-s*.14,y+(.69*i-.341),.914))
    lathe(p,[(0,.159),(.041,.165),(.356,.26),(.397,.231)],rand.choice([teal,blue,red]),8)
    for k in range(6):
     q=rz(tau*(k+.3)/6);top=p+q@X*rand.uniform(.13,.29)+Z*rand.uniform(.564,.933)
     pole(p+Z*.25,top,.013,'607449',5)
     for h in (-.19,-.128):
      box(top+q@V((0,.047,h)),(.037,.167,.016),'819b5e',q@rx(.42))
     lathe(top,[(-.067,.024),(.019,.111),(.053,.068)],bone if j!=2 else 'fac07c',6)
     cyl(top+Z*.05,.034,.026,gold,6)
  elif mode=='Soy':
   if j==1:
    for k in (-1,1):
     p=V((s*5.014,y+.187*k,.907))
     lathe(p,[(0,.075),(.234,.094),(.266,.111)],bone,12)
     cyl(p+Z*.269,.118,.019,red,12)
     pole(p+Z*.279,p+Z*.403+Y*.042,.012,oak,6)
    box((s*5.7,y,.985),(.324,.739,.13),ink,b=.017)
    for k in range(6):cyl((s*5.7,y-.301+k*.118,1.063),.039,.044,tin,6)
   else:
    for k in range(3):
     p=V((x,y,.992+.21*k))
     cyl(p,.412,.193,'e7ab64',16)
     for z in (-.08,.08):ring(p+Z*z,.426,.023,.027,wood,16)
    for k in range(6):
     p=V((x+.23*cos(k*tau/6),y+.23*sin(k*tau/6),1.534))
     lathe(p,[(-.01,.075),(.029,.112),(.093,.086),(.141,.019)],bone,8)
  else:
   box((x,y,1.213),(.854,1.211,.601),paint,b=.046)
   for k in range(5):box((x-s*.43,y-.412+k*.182,1.312),(.017,.119,.204),bone)
 finish()
def radio(x,d,z,s):
 p=V((x,d,z))
 box(p,(.35,.86,.518),ink,b=.041)
 box(p-X*s*.177,(.029,.785,.411),tin)
 for i in (-1,1):
  q=p+Y*i*.189-X*s*.206
  cyl(q,.146,.044,ink,16,ry(pi/2))
  ring(q-X*s*.031,.117,.017,.023,brass,16,ry(pi/2))
  cyl(q-X*s*.047,.039,.033,bone,8,ry(pi/2))
 for j in range(4):box(p+Y*(.212-.13*j)+Z*.275,(.181,.093,.094),red if not j else tin)
def station():
 section('05  /  Platform No. 2 and the vanished local')
 new('StationShell',(0,120,0))
 # Track well and old switch poles. No bridge across the path's jump gaps.
 box((-7.85,120,-1.371),(5.32,106,.55),'a70797a')
 col('Ballast',(-7.85,120,-1.371),(5.32,106,.55))
 for i in range(83):box((-7.85,68.66+i*1.25,-1.032),(3.14,.28,.14),wood)
 for x in (-8.644,-7.056):
  box((x,120,-.882),(.13,105,.16),tin)
  col('Railway',(x,120,-.977),(.155,105,.351))
 for y in (86,100.7,127.41,144,160):
  box((-10.437,y,2.69),(.262,.246,8.47),metal)
  box((-8.57,y,6.86),(4.24,.18,.177),tin)
  beam((-10.437,y,5.03),(-8.24,y,6.86),.154,metal)
 for x in (-8.37,-7.33):pole((x,80,6.754),(x,162,6.754),.021,ink)
 # Sawtooth steel and clouded roof glass
 for d in (105,112.5,120,127.5,135):
  for s in (-1,1):
   x=s*4.861;z=5.85
   box((x,d,2.46),(.235,.49,6.72),metal)
   box((x,d,.349),(.47,.67,.872),tin)
   beam((x,d,3.41),(2.542*s,d,z+.44),.171,metal)
   beam((x,d,3.89),(6.97*s,d,z-.7),.183,rust)
   beam((s*7.81,d,4.97),(0,d,7.18),.215,metal)
   for j in range(5):
    t=1.44*j
    beam((s*t,d,6.98-t*.274),(s*(t+.75),d,5.9-(t+.75)*.128),.089,tin)
    beam((s*(t+.75),d,5.9-(t+.75)*.128),(s*(t+1.46),d,6.98-(t+1.46)*.274),.084,tin)
   beam((s*7.81,d,4.97),(0,d,5.997),.135,tin)
   box((s*3.804,d,5.21),(1.186,.178,.125),bulb)
 for s in (-1,1):
  for i in range(6):
   x=1.293*i+.62
   if i in (1,4):continue
   box((s*x,120,7.31-.282*x),(1.366,31.2,.124),glass if i==2 else 'm597580',ry(s*.274))
  box((s*7.816,120,4.99),(.16,31.27,.438),rust)
  for j in range(12):box((s*4.15,105.91+2.54*j,5.014),(.19,1.9,.142),bulb)
 plaque((-.12,105.09,4.964),'雁回旧站  ·  ２',5.55,.947,'26535a',bulb)
 plaque((.18,127.44,4.89),'回湾  →  北岸',4.81,.84,'26535a',bulb)
 for y in (110.47,124.87):
  box((-4.92,y,3.97),(.191,2.41,.9),tin)
  box((-4.92,y-1.17,4.14),(1.34,.235,.247),tin)
 for i in range(4):
  d=109+i*7.26
  for j in range(5):box((-4.02,d+j*.88,.007),(.201,.516,.007),gold)
 finish()
 new('BroadcastRoom',(6,120,1))
 terrace(1,120,16,5.91,'station')
 box((9.16,120,1.841),(1.35,16.11,3.781),'c9ea996')
 col('StationRear',(9.16,120,1.841),(1.35,16.11,3.781))
 for j in (-1,1):
  box((6.58,120+4.11*j,1.78),(4.08,.187,3.55),blue)
  col('RadioWall',(6.58,120+4.11*j,1.78),(4.08,.187,3.55))
 box((6.48,120,3.71),(4.68,8.8,.323),ink)
 col('RadioRoof',(6.48,120,3.71),(4.68,8.8,.323))
 box((6.62,120,3.534),(.42,6.3,.053),bulb)
 for j in range(6):
  y=116.89+j*1.231
  box((8.452,y,2.06),(.127,1.123,2.373),glass)
  for z in (1.51,2.5):box((8.364,y,z),(.071,1.18,.074),brass)
 box((5.067,120,.504),(1.047,4.53,1.025),wood,b=.045)
 col('RadioBench',(5.067,120,.504),(1.047,4.53,1.025))
 box((5.067,120,1.063),(1.199,4.61,.105),oak)
 radio(4.848,120,1.374,1)
 for k in range(7):box((5.193,118.36+.096*k,1.206),(.473,.084,.184),rand.choice([red,metal,bone]))
 plaque((4.46,120,3.17),'广播室',3.17,.672,blue,amber,-pi/2)
 for j in (-1,1):
  p=V((4.73,120+j*3.199,2.79))
  lathe(p,[(-.136,.084),(.089,.136),(.343,.346)],'a6bcbc',12,ry(-pi/2))
  cyl(p-X*.342,.257,.021,dark,12,ry(-pi/2))
  cyl(p-X*.36,.085,.042,brass,12,ry(-pi/2))
 finish()
 # Independent local transform, not tied to the rail mesh. Runtime handles only travel.
 new('GhostTrain',(-7.85,120,0))
 for j in (-1,1):
  x=-7.85;d=120+j*7.692
  box((x,d,1.06),(3.332,15.021,2.84),'cfd8d0',b=.282)
  box((x,d,2.598),(3.334,14.96,.412),blue,b=.137)
  box((x,d,.152),(3.391,14.87,.42),teal)
  box((x,d,.419),(3.35,14.837,.087),amber)
  for i in range(10):
   y=d+(i-4.5)*1.394
   if i in (1,8):
    box((x,y,1.139),(3.397,1.208,2.311),teal)
    box((x,y,1.557),(3.42,.975,.843),bulb)
    box((x,y,1.128),(3.46,.064,2.241),ink)
   else:
    box((x,y,1.557),(3.369,1.232,1.079),metal,b=.028)
    box((x,y,1.557),(3.396,1.089,.95),bulb,b=.034)
    box((x,y,1.714),(3.404,1.097,.067),brass)
  for y in (d-4.24,d+4.24):
   box((x,y,2.901),(2.28,2.651,.361),tin,b=.068)
   box((x,y,-.483),(2.139,3.38,.497),ink)
   for i in (-1,1):cyl((x,y+i*.883,-.455),.378,2.162,metal,12,ry(pi/2))
  y=d+j*7.51
  box((x,y,1.581),(2.761,.062,1.178),glass)
  box((x,y,1.581),(.097,.118,1.213),tin)
  for s in (-1,1):cyl((x+s*1.23,y,.648),.143,.191,bulb,12,rx(pi/2))
  plaque((x,y+j*.088,2.268),'北岸',.946,.312,ink,amber,0 if j<0 else pi)
 finish()


def room7():
 section('06  /  Stairwell 3 · fourth floor')
 new('LetterToAHouse',(-6,240,1))
 terrace(-1,240,11,6.41,'tile')
 def wall(p,s,c):
  box(p,s,c);col('Apartment',p,s)
 for d in (234.54,245.46):wall((-7.75,d,1.96),(6.46,.13,3.92),'ceecf9d')
 wall((-10.86,240,1.97),(.18,10.94,3.94),'cf6dac6')
 wall((-7.736,240,4.039),(6.396,11,.242),'ccebaa3')
 box((-7.74,240,3.927),(6.44,10.84,.154),oak)
 for d in (234.72,236.3,243.677,245.27):
  wall((-4.655,d,1.92),(.239,.184,3.84),wood)
 for d in (235.49,244.421):box((-4.666,d,1.86),(.054,1.53,3.688),glass)
 for d in (238.41,241.66):
  box((-10.727,d,2.17),(.136,2.912,2.43),glass)
  box((-10.61,d,2.17),(.145,.069,2.45),wood)
  box((-10.65,d,2.63),(.114,2.9,.081),wood)
 box((-4.593,240,3.696),(.265,10.9,.489),wood)
 plaque((-4.444,240,3.616),'七号楼   三单元   ４０１',5.679,.729,'38696b',bulb,pi/2)
 plaque((-7.69,234.389,2.869),'０７  ·  回湾里',4.706,1.31,'8f5035',bulb)
 # Folded curtains, two traces of old furniture, a corkboard and an envelope.
 for s in (-1,1):
  d=240+s*3.09
  p=(-4.912,d,3.38)
  pts=[];fs=[]
  for j in range(10):
   for i in range(13):
    jx=i/12.;t=j/9.
    pts.append((p[0]+.087*cos(jx*8*pi)-.14*t+.358*t*t,p[1]+s*(.751*jx-.38*t+.043*sin(3*pi*t)),p[2]-3.09*t+.021*sin(6*pi*jx)))
    n=len(pts)-1
    if i and j:fs.append((n-14,n-13,n,n-1))
  mesh(pts,fs,'f9e6ce',True)
 for p,size in [((-8.653,241.925,.003),(2.82,2.11,.012)),((-9.16,237.9,.003),(2.164,1.147,.012))]:box(p,size,'f4d8ad')
 box((-4.881,238.74,.516),(.572,3.02,1.03),wood)
 col('Sill',(-4.881,238.74,.516),(.572,3.02,1.03))
 box((-4.881,238.74,1.061),(.841,3.214,.077),oak)
 box((-4.631,239.18,1.104),(.221,.341,.011),bone,rz(.14))
 cyl((-4.631,239.18,1.113),.032,.009,red,8)
 box((-4.371,244.337,1.84),(.116,1.894,1.475),wood)
 for i in range(7):
  y=243.647+(i%4)*.423;z=2.145-(i//4)*.592
  box((-4.301,y,z),(.035,.345,.442),bone if i!=4 else gold,rx((i%3-1)*.112))
  for j in range(4):box((-4.279,y,z+.086-j*.066),(.014,.265,.017),ink)
  cyl((-4.267,y,z+.184),.021,.03,red,7,ry(pi/2))
 finish()
 new('XuyaoWorkshop',(6,240,2))
 terrace(1,240,10.4,5.63,'pier')
 wall((9.766,240,2.18),(.397,10.48,4.42),'c82776a')
 wall((7.21,240,4.43),(5.748,10.44,.323),metal)
 for d in (234.88,245.12):wall((7.21,d,2.118),(5.79,.17,4.27),teal)
 for d in (235.02,239.99,244.98):
  box((4.764,d,2.18),(.18,.18,4.365),metal)
  col('Post',(4.764,d,2.18),(.18,.18,4.365))
  box((6.74,d,4.135),(4.24,.23,.297),tin)
 for d in (237.54,242.46):
  box((6.054,d,4.096),(.133,3.83,.108),bulb)
  box((8.94,d,1.607),(1.158,4.481,3.134),ink)
  col('Storage',(8.94,d,1.607),(1.158,4.481,3.134))
  for i in range(3):
   z=.541+i*.997
   box((8.19,d,z-.48),(.455,4.472,.117),oak)
   for j in range(6):box((8.146,d-1.784+.711*j,z),(.475,.619,rand.uniform(.47,.86)),rand.choice([rust,blue,oak,metal,teal]))
 plaque((4.356,239.77,3.616),'许遥  /  修理间',4.92,.856,'2f5452',ice,-pi/2)
 plaque((7.22,234.726,3.139),'修理・录音',4.49,1.034,'2b363f',amber)
 box((4.934,239.379,.483),(.971,5.739,.965),oak,b=.058)
 col('Desk',(4.934,239.379,.483),(.971,5.739,.965))
 radio(4.734,238.514,1.227,1)
 box((4.816,240.964,1.754),(.175,2.64,1.347),ink,b=.036)
 for i in range(37):
  box((4.716,239.8+i*.064,1.759),(.042,.037,.154+abs(.79*sin(i*.248)*cos(i*1.128))),ice if i%5 else amber)
 for i in range(3):
  x=5.716+.656*i;d=237.437+2.518*i
  ring((x,d,2.66),.472,.076,.064,brass,18,ry(pi/2))
  pole((x,d,3.109),(x,d,4.31),.024,ink)
  for j in range(8):
   p=V((x,d,2.66));pole(p,p+rx(j*tau/8)@Z*.427,.017,tin,5)
 for s in (-1,1):
  for dx in (-1.,1.):box((7.24+dx,240+4.796*s,5.55),(.122,.131,2.049),tin)
  box((7.24,240+4.796*s,6.52),(2.16,.166,.156),brass)
 finish()
def notice():
 new('MoveOutAnnouncements',(6,160,1))
 terrace(1,160,8.,3.25)
 box((6.341,160,1.718),(.438,7.56,3.437),'cdbb89c')
 col('Bulletin',(6.341,160,1.718),(.438,7.56,3.437))
 for d in (157.,163.):
  box((5.973,d,1.718),(.193,.19,3.438),metal)
  box((5.938,d,3.484),(.662,.39,.231),bulb)
 box((6.11,160,3.478),(1.067,7.858,.241),teal)
 for j in range(4):
  d=157.654+1.485*j
  box((6.103,d,1.87),(.064,1.29,1.807),bone,rx(.036*(j%3-1)))
  letters((6.033,d,2.436),'撤离公告' if j!=3 else '回湾名录',1.1,.28,red,-pi/2)
  for i in range(6):box((6.046,d,2.17-i*.185),(.021,rand.uniform(.715,1.1),.039),grey)
 for j in range(12):
  pos=(4.364+rand.uniform(-.37,.37),159.+rand.uniform(-1.3,1.3),.011)
  box(pos,(rand.uniform(.044,.154),.109,.005),rand.choice([oak,bone,wood]),rz(rand.random()*pi))
 finish()
def little_port():
 new('OldJetty',(0,200,0))
 terrace(-1,200,8.,3.29,'pier')
 for d in (197.,203.):
  box((-5.477,d,1.614),(.195,.196,3.436),wood)
  col('WharfSign',(-5.477,d,1.614),(.195,.196,3.436))
 plaque((-5.459,200,2.49),'南栈  |  东堤',6.26,1.06,'975138',bone,pi/2)
 for i in range(6):
  d=197.1+i*1.02
  box((-6.534,d,.437),(1.245,.948,.88),wood,b=.051)
  col('Crate',(-6.534,d,.437),(1.245,.948,.88))
  for y in (-.321,.321):box((-6.534,d+y,.454),(1.272,.063,.908),tin)
 for j in range(3):
  x=14.3+j*17.67;d=210.4-j*23.4;h=-18.3+.536*j
  box((x,d,h-4.637),(11,39,9.274),rust)
  box((x,d,h),(11.4,38.94,.532),ink)
  for k in range(3):
   box((x,d-12,h+1.45+k*2.81),(9.437-1.73*k,9.496,2.81),bone)
   box((x,d-12,h+2.09+k*2.81),(9.471-1.73*k,9.512,1.05),glass)
  for k in range(3):
   box((x+2.941*(k-1),d+4,h+1.63),(2.787,14.633,3.23),[red,wood,teal][k])
  cyl((x,d-12,h+12),.212,9.,metal,7)
  box((x,d-12,h+15),(4.56,.207,.175),metal)
 finish()
def oldtown():
 begin('01  /  Return Bay')
 route('oldtown');tidewheel();tenements()
 section('04  /  Breakfast steam · the last market day')
 stall(-1,40,'回湾花市','27736a','Flowers')
 stall(1,80,'陈记  ·  豆浆','b84429','Soy')
 stall(1,40,'海味铺','446d8a','Fish')
 stall(-1,80,'回湾面馆','9f5731','Noodles')
 station();notice();little_port();room7()
 promenade('oldtown')
 port_weather()
 export('oldtown')
def execute():
 names=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['oldtown','shipyard','observatory']
 for name in names:
  if name in ('oldtown','shipyard','observatory'):globals()[name]()

# -------------------  STEEL FOREST · SHIPYARD  -------------------------
orange='d25e35';enamel='d68a31';navy='334f60';seafoam='799995';oil='g182b33'
def jib(p,length,a,m=orange):
 # Counterbalanced hammerhead crane; hoist hung from a travelling block.
 p=V(p);q=rz(a)
 def at(x,y,z):return p+q@V((x,y,z))
 def B(x,y,z,w,d,h,c):box(at(x,y,z),(w,d,h),c,q)
 def R(a,b,w,c):beam(at(*a),at(*b),w,c)
 steps=int(length/2.8)
 # Battered lattice trunk
 for s in (-1,1):
  for r in (-1,1):
   R((s*1.34,r*1.34,-29),(s*1.34,r*1.34,0),.377,m)
  for k in range(7):
   h=-k*4.03
   R((s*1.34,-1.34,h),(s*1.34,1.34,h-4),.201,metal)
   R((-1.34,s*1.34,h),(1.34,s*1.34,h-4),.197,m)
   B(0,0,h,3.12,3.12,.262,metal) if s==1 else None
  R((s*1.34,s*1.34,-12),(s*5.53,s*5.53,-28),.571,m)
  B(s*1.547,-1.34,-4,.113,.165,6.8,amber)
 cyl(p,.5*4.045,.819,ink,16)
 cyl(p+Z*.567,1.826,.419,m,16)
 B(0,0,1.078,5.11,3.67,.466,tin)
 for s in (-1,1):
  R((-9,s*.974,1.73),(length,s*.974,1.73),.264,m)
  R((-9,s*.974,3.27),(length,s*.974,3.27),.192,m)
  R((-3,s*.974,1.73),(-.9,s*.378,8.47),.269,m)
  R((2,s*.974,1.73),(-.9,s*.378,8.47),.269,m)
  for dx in (-9,length*.55,length*.998):
   pole(at(-.9,s*.378,8.47),at(dx,s*.974,3.27),.063,ink,5)
  for j in range(-3,steps):
   x=j*length/steps;x2=x+length/steps
   R((x,s*.974,1.73),((x+x2)*.5,s*.974,3.27),.137,m)
   R(((x+x2)*.5,s*.974,3.27),(x2,s*.974,1.73),.137,m)
   if s==1:
    B(x,0,1.73,.15,2.13,.15,metal)
    if not j%3:B(x,-1.01,1.69,.767,.18,.165,amber)
 B(-.9,0,8.47,.647,1.044,.376,hot)
 B(length,0,2.47,.32,2.175,1.878,hot)
 B(-7.01,0,1.78,4.27,3.12,3.42,ink)
 for k in range(4):B(-8.46+k*.961,0,2.2,.796,3.224,2.56,grey)
 B(3.6,-1.043,.505,3.137,2.495,2.441,orange)
 B(3.706,-1.069,.562,3.069,2.594,1.327,glass)
 for dx in (-1.371,.032,1.451):B(3.6+dx,-2.366,.562,.147,.167,1.41,m)
 B(3.61,-2.398,-.312,2.122,.266,.151,bulb)
 # Lifting tackle and steel snatch hook.
 x=length*.71
 B(x,0,1.775,2.47,2.511,.766,ink)
 low=min(10.,max(3.,p.z-5.7))
 for s in (-1,1):
  for r in (-1,1):pole(at(x+s*.776,r*.68,1.48),at(x+s*.44,r*.52,-low),.045,ink)
 B(x,0,-low,1.48,1.438,.647,enamel)
 B(x,0,-low-.31,1.557,1.453,.114,amber)
 pts=[at(x,0,-low-.21)]
 for i in range(10):
  t=i*.53;pts.append(at(x+.427*sin(t),0,-low-1.23+.467*cos(t)))
 flex(pts,.116,metal)
def container(p,m=teal,q=Q,detailed=True):
 p=V(p)
 def B(x,y,z,w,d,h,c):box(p+q@V((x,y,z)),(w,d,h),c,q)
 B(0,0,0,2.542,6.161,2.632,m)
 for s in (-1,1):
  for z in (-1.226,1.226):
   B(0,s*3.09,z,2.61,.138,.15,ink)
   B(s*1.262,0,z,.087,6.17,.143,tin)
  for t in (-1,1):
   B(s*.581,t*3.079,.024,1.05,.143,2.28,m)
   B(s*.831,t*3.162,.03,.065,.07,2.29,tin)
   B(s*.331,t*3.163,-.61,.35,.035,.117,bone)
  if detailed:
   for k in range(18):B(s*1.292,-2.79+k*.328,0,.07,.169,2.37,m)
   B(s*1.335,-1.729,.06,.067,1.446,.648,bone)
   for k in range(5):B(s*1.372,-2.169+k*.064,.089,.017,.034,.412,ink)
  else:
   for k in range(5):B(s*1.281,-2.693+k*1.322,0,.048,.212,2.328,m)
def tall_cranes():
 section('02  /  Mobile and tower lifting equipment')
 locs=[(-18.12,24.8,9.8,30.71,.343),(20.43,58.16,12.74,38.12,pi+.561),
 (-28.49,81.4,17.68,34.92,.815),(14.87,109.55,9.723,34.12,pi-.474),(-16.82,129.54,10.31,28.25,.24),
 (23.26,176.17,14.23,36.5,pi+.434),(-20.21,203.1,8.622,32.768,.515),(20.48,257.4,14.4,42.71,pi-.464)]
 for i,(x,d,h,L,a) in enumerate(locs):
  p=(x,d,h);new('Jib_%02d'%i,p);jib(p,L,a,orange if i%3!=2 else enamel);finish()
 # Massive two-legged portal cranes framing the basin.
 for idx,(d,h,span0) in enumerate([(16.8,12.8,14.7),(94.16,16.39,11.84),(182.73,20.43,17.02)]):
  new('Goliath_%02d'%idx,(0,d,h));s0=span0
  for s in (-1,1):
   for r in (-1,1):
    a=V((s*(s0+4.5),d+r*4.5,-25));b=V((s*s0,d+r*1.11,h))
    beam(a,b,1.36,orange,1.8)
    beam(a-X*(s*.719),b-X*(s*.719),.19,brass,.33)
    for j in range(3):
     p=a.lerp(b,.57+.124*j)
     box(p,(1.77,2.25,.713),bone)
     box(p-X*s*.909,(.17,1.469,.423),amber)
   box((s*(s0+2),d,h-16.81),(2.53,8.15,2.55),metal)
   for k in range(3):
    z=h-k*5.341
    beam((s*(s0+.61*k),d-1.48-k*.53,z),(s*(s0+.61*k+.55),d+2.08+k*.53,z-5.34),.631,orange)
   beam((s*s0,d,h-5.37),(s*(s0-6.38),d,h),.766,orange)
  box((0,d,h),(2*s0+14.0,3.684,3.223),orange,b=.178)
  for z in (h-1.438,h+1.465):box((0,d,z),(2*s0+14.26,3.9,.373),ink)
  for k in range(18):
   x=(k-8.5)*(2*s0+12.67)/17
   box((x,d,h),(.177,3.88,2.77),rust)
   if k%3==0:box((x,d-1.92,h-1.765),(.956,.249,.149),bulb)
  box((s0*.671,d-2.3,h-1.428),(5.185,2.436,3.898),ink)
  box((s0*.671,d-2.32,h-1.446),(5.221,2.549,1.841),glass)
  plaque((-.45,d-1.998,h),'雁回造船  /  '+str(idx+1).zfill(2),11.937,2.12,'993c27',bulb)
  for s in (-1,1):
   x=s*8.62
   box((x,d,h-2.115),(3.94,3.871,.88),metal)
   for r in (-1,1):
    for t in (-1,1):
     pole((x+r*1.32,d+t*1.419,h-2.3),(x+r*.981,d+t*2.18,2.42),.046,ink)
   box((x,d,2.345),(2.835,6.328,.491),enamel)
   box((x,d,2.023),(2.84,6.341,.144),hot)
   container((x,d,.68),teal if s>0 else rust)
  finish()
def storm_bridge():
 section('03  /  Suspension viaduct and storm markings')
 new('CableStay',(0,169,0))
 for s in (-1,1):
  for d in (147.4,190.2):
   p=(s*5.188,d,1.335)
   box(p,(1.142,1.516,42.5),'c759099')
   box((s*5.188,d-.81,14.65),(.626,.151,15.948),orange)
   box((s*5.188,d-.912,14.65),(.075,.087,15.948),amber)
   box((s*5.188,d,22.63),(.81,1.087,.314),hot)
   for z in (4.88,10.48,18.96):box((s*5.188,d,z),(1.283,1.73,.51),ink)
   beam((s*5.188,d,8.28),(s*2.729,d,11.306),.553,ink)
  for a,b,drop in [((s*5.,128,-.49),(s*5.,147.4,21.23),1.81),((s*5.,147.4,21.23),(s*5.,190.2,21.23),15.47),((s*5.,190.2,21.23),(s*5.,212.7,-.49),2.23)]:
   pts=span(a,b,drop,.151,tin,18)
   for p in pts[1::2]:
    pole(p,(s*4.592,p.y,-1.24),.046,tin)
    box((s*4.65,p.y,.63),(.127,.139,.724),ice)
 for d in (147.4,190.2):
  box((0,d,11.48),(10.6,1.28,.977),metal)
  box((0,d,19.81),(10.6,1.28,.874),metal)
  for s in (-1,1):beam((s*4.83,d,11.81),(-s*4.83,d,19.56),.339,red)
 finish()
 new('WetDeckTrim',(0,120,0))
 for j in range(35):
  d=j*7.1
  if min(abs(d-k) for k in (20,100,180))<3.4:continue
  for s in (-1,1):
   x=4.65*s
   pole((x,d,-.817),(x,d,1.31),.073,metal)
   box((x,d,1.24),(.177,.263,.411),amber if j%4 else hot)
   box((x,d,1.524),(.277,.284,.129),ink)
   box((x,d,.384),(.212,.185,.494),red)
   # Water flowing across deck joints
   p=(rand.uniform(.61,3.83)*s,d+rand.uniform(-1.1,1.1),.004)
   ring(p,rand.uniform(.2,.479),.015,.002,'g63838d',11)
   for q in range(4):
    dx=rand.uniform(-.261,.269);size=rand.uniform(.092,.627)
    box((p[0]+dx,p[1]+rand.uniform(-.38,.41),.007),(.055,size,.002),'g456470',rz(.114))
 for s in (-1,1):
  for j in range(4):
   d=5.+68*j
   x=s*5.296
   for n in range(3):pole((x,d,-1.98-.421*n),(x,d+44,-1.98-.421*n),.168,[rust,tin,metal][n],9)
   for k in range(6):box((x,d+k*8,-2.44),(.713,.168,1.394),ink)
 finish()
def dry_docks():
 section('04  /  Dry docks and container yards')
 for s in (-1,1):
  for i in range(3):
   d=14.+i*86+9.*s
   x=s*(34.61 if i!=1 else 29.37)
   new('BulkCarrier_%d_%d'%(s,i),(x,d,-12))
   # Hexagonal bull nose and a pronounced knuckle at the waterline.
   def hull(w,l,z):
    return [(-w,-l+3,z),(-w*.71,-l,z),(w*.71,-l,z),(w,-l+3,z),(w,l-11,z),(w*.69,l-3,z),(0,l,z),(-w*.69,l-3,z),(-w,l-11,z)]
   loft((x,d,0),[hull(5.3,28.72,-29),hull(8.71,32.33,-20),hull(9.1,34,-10.811)],rust)
   loft((x,d,0),[hull(9.1,34,-10.817),hull(9.25,34.16,-8.13)],navy)
   loft((x,d,0),[hull(9.24,34.18,-8.131),hull(9.34,34.26,-7.81)],seafoam)
   for k in range(4):
    box((x,d-22,-6.33+k*2.916),(15.42-k*2.112,12.941,2.942),bone)
    box((x,d-22,-5.748+k*2.916),(15.49-k*2.112,13.09,.972),glass if k<3 else amber)
   for n in range(2):
    cyl((x+5.991*(n-.5),d-25.892,6.83),1.424,6.087,red,10)
    cyl((x+5.991*(n-.5),d-25.892,9.45),1.46,1.53,ink,10)
   pole((x,d-20,2.41),(x,d-20,14.13),.171,tin)
   box((x,d-20,13.74),(.56,.54,.57),hot)
   for z in (8.42,10.34,12.17):box((x,d-20,z),(5.48,.133,.173),metal)
   for j in range(5):
    y=d-11.821+j*7.35
    for k in range(-2,3):
     h=rand.randint(1,4);m=rand.choice([teal,red,enamel,navy,tin])
     for t in range(h):
      box((x+k*2.973,y,-6.43+t*2.76),(2.73,6.35,2.701),m)
   finish()
  new('PortInventory_%d'%s,(s*13,109,-6))
  for j in range(9):
   d=5+j*29.4
   if s<0 and j in (2,3):continue
   x=s*11.38
   box((x,d,-8.94),(8.99,17.75,2.369),metal)
   box((x,d,-8.01),(9.236,17.939,.515),orange)
   for z in (-1,1):box((x,d+z*7.66,-18),(3.61,1.511,18.),metal)
   for k in range(rand.randint(1,4)):
    container((x,d+3.684,-6.403+k*2.672),rand.choice([red,navy,teal,gold,rust]),Q,k>1)
   for k in range(rand.randint(1,4)):
    box((x,d-3.18,-6.37+k*2.692),(5.77,6.08,2.667),rand.choice([teal,orange,'7d6248',tin]))
   for k in (-1,1):box((x,d+7.487*k,-7.61),(8.43,.194,.202),amber)
  finish()


def lifebuoy(p,s):
 p=V(p)
 ring(p,.364,.124,.081,red,24,ry(pi/2))
 for j in range(4):
  q=rx(j*pi/2+.67)
  box(p+q@Z*.308,(.114,.131,.134),bone,q)
def shelter(s,d,theme):
 heading,paint,sign={'Refuge':('高地避难所',teal,ice),'Store':('旧港广播站',navy,bulb),'Dispatch':('转运站  /  集合点',orange,amber)}[theme]
 new(theme,(s*6,d,0))
 terrace(s,d,12.1,6.14,'yard')
 def B(x,y,z,w,l,h,m,solid=False,b=0):
  p=(s*x,d+y,z);box(p,(w,l,h),m,b=b)
  if solid:col('Hub',p,(w,l,h))
 B(10.,0,2.111,.49,11.65,4.22,'a94a9b1',True)
 B(7.285,0,4.235,6.439,12.053,.353,paint,True,.147)
 B(7.312,0,4.479,6.57,12.24,.119,ink)
 for a in (-1,1):
  B(7.37,a*5.682,2.029,5.57,.44,4.09,paint,True)
  B(7.39,a*5.912,2.144,5.29,.167,2.466,glass)
  for j in range(6):B(5.04+.947*j,a*6.004,2.144,.137,.097,2.719,tin)
  B(4.801,a*5.7,1.918,.319,.534,3.837,tin)
  B(4.556,a*5.65,2.1,.137,.467,1.222,sign)
  B(4.446,a*4.876,.747,.489,.653,1.51,red,True,.065)
  B(4.444,a*4.876,1.437,.501,.661,.101,bone)
  lifebuoy((s*4.74,d+a*5.363,2.36),s)
  B(6.39,a*2.58,4.003,.23,4.113,.104,bulb)
  B(7.43,a*3.66,4.822,2.82,2.52,.706,metal)
  for j in range(5):B(5.985,a*3.66,4.626+j*.093,.064,2.15,.038,ink)
 for j in range(4):
  y=-3.915+2.61*j
  B(9.704,y,2.19,.258,2.41,2.81,glass)
  B(9.539,y,2.652,.153,2.477,.141,tin)
  B(9.539,y,2.19,.153,.146,2.871,tin)
 plaque((s*4.144,d,3.64),heading,5.926,.972,paint,sign,-s*pi/2)
 plaque((s*7.261,d-6.123,3.452),heading,4.735,.912,ink,bulb)
 if theme=='Refuge':
  # Steel chairs, thermal foil blankets, lanterns and water tanks
  for y in (-2.4,1.4):
   B(7.787,y,.433,1.726,3.146,.427,navy,True,.136)
   B(7.787,y-.74,.692,1.677,1.677,.223,'e1be78',False,.087)
   B(7.787,y+1.038,.799,1.533,.639,.311,bone,False,.087)
   for i in (-1,1):
    for j in (-1,1):B(7.787+i*.747,y+j*1.377,.211,.107,.147,.422,tin)
  for j in range(4):
   y=-2.47+j*1.312
   cyl((s*5.334,d+y,.539),.449,1.081,teal,12,b=.028)
   for z in (.119,.89):ring((s*5.334,d+y,z),.47,.054,.151,bone,12)
   col('Barrel',(s*5.334,d+y,.539),(.87,.87,1.08))
  for k in (0,pi/2):box((s*6.54,d+.13,4.972),(.191,.442,1.741),ice,rx(k))
 elif theme=='Store':
  B(5.44,-.188,.496,1.396,6.102,1.01,wood,True)
  radio(s*5.089,d-.413,1.279,s)
  for j in range(3):
   y=1.687+.731*j
   for k in range(1+j%2):
    B(5.493,y,1.268+k*.575,.739,.647,.564,'b89771')
    B(5.112,y,1.331+k*.575,.037,.376,.228,bone)
    B(5.493,y,1.552+k*.575,.768,.171,.02,orange)
   for k in range(3):B(8.34,y-2.71, .447+k*.913,1.311,.71,.897,rand.choice([wood,bronze(),metal]),True)
  for j in range(6):B(5.334,-2.74+.216*j,1.28,.614,.19,.553,rand.choice([teal,red,ink,bone]))
  cyl((s*7.72,d,7.78),.143,7.02,tin)
  for z in (7.647,8.76,9.827):
   B(7.72,0,z,.14,3.51,.131,metal)
   B(7.72,-1.741,z,.258,.231,.287,hot)
 else:
  B(6.982,1.391,1.569,.21,4.431,3.144,ink,True)
  for j in range(4):
   for k in range(16):
    B(6.869,-.413+k*.238,2.671-j*.633,.063,.147,.273,rand.choice([sign,amber,ink,ink,ink,ink,ink]))
  for z in (.444,.99):B(6.71,-3.227,z,1.511,2.871,.144,tin)
  B(6.712,-3.227,.581,1.337,2.836,1.061,metal,True)
  radio(s*6.275,d-3.87,1.329,s)
  for j in range(4):
   y=-.76+j*.979
   B(5.089,y,.448,.181,.189,.917,orange,True)
   B(5.089,y,.793,.221,.214,.176,bone)
  B(5.089,.738,.851,.073,3.017,.086,amber,True)
 finish()
def fork():
 section('06  /  Relays of light')
 new('Fork',(0,240,2))
 for s in (-1,1):
  x=5.63*s
  for d in (233.04,245.81):
   box((x,d,1.197),(1.423,1.669,18.35),orange)
   box((x-s*.732,d,3.983),(.109,1.258,5.321),amber if s<0 else ice)
   beam((x,d,3.52),(s*2.323,d,7.249),.723,metal)
   for z in (.77,3.254,7.07,10.429):box((x,d,z),(1.696,1.899,.267),ink)
   box((x,d,10.573),(.423,.574,.362),hot)
  box((x,239.43,7.644),(1.128,14.413,.867),metal)
  for j in range(5):
   d=234.81+j*2.422
   box((x,d,-.519),(1.644,1.615,.872),metal)
   box((x,d,.294),(1.278,1.221,.954),navy)
   box((x,d,.847),(1.049,.811,.212),ice if s>0 else amber)
  for d in (235.632,242.86):
   box((x,d,3.148),(.962,.772,6.361),ink)
   lifebuoy((s*5.126,d,2.183),s)
 for d in (233.04,245.81):
  box((0,d,7.246),(12.27,1.162,.872),ink)
  box((0,d,6.849),(10.48,1.196,.177),bulb)
 for s,text in [(-1,'北岸  /  联络点'),(1,'东岸  /  档案室')]:
  box((s*2.718,245.395,6.329),(.136,.153,1.404),tin)
  plaque((s*2.718,245.3,5.303),text,5.151,1.519,teal if s>0 else '9f5226',ice if s>0 else amber)
  for j in range(5):
   box((s*(.721+j*.822),245.354,4.227),(.561,.141,.121),ice if s>0 else amber)
 for s in (-1,1):
  for d in (227.,248.91):
   container((s*8.281,d,1.45),orange if s<0 else teal)
 finish()
def shipyard():
 begin('04  /  The steel forest')
 route('shipyard')
 tall_cranes();storm_bridge();dry_docks()
 section('05  /  The three distress calls')
 shelter(1,40,'Refuge');shelter(-1,120,'Store');shelter(1,200,'Dispatch')
 fork();district_skyline('shipyard')
 promenade('shipyard')
 export('shipyard')

# -------------------  WHITE RIDGE · UNIVERSITY  -------------------------
limestone='cf8e7ce';lily='f3e8d2';verdigris='m5b8c83';patina='m386f6e';slate='435563';bark='594336'
def refractor(p,r,q):
 # Equatorial fork, field corrector, gold focus cell and finder scope.
 def at(x,y,z):return V(p)+q@V((x*r,y*r,z*r))
 tilt=.567;v=V((0.,-cos(tilt),sin(tilt)));R=q@rx(pi/2-tilt)
 base=at(0,0,.237)
 cyl(at(0,0,.06),r*.234,.25*r,metal,20)
 cyl(at(0,0,.184),r*.263,.039*r,brass,20)
 for s in (-1,1):
  box(at(s*.196,0,.284),(.067*r,.157*r,.336*r),lily,q,.024*r)
  cyl(at(s*.204,0,.383),r*.131,r*.126,brass,20,q@ry(pi/2))
  cyl(at(s*.276,0,.383),r*.078,r*.064,metal,16,q@ry(pi/2))
  ring(at(s*.309,0,.383),r*.06,r*.012,r*.007,ice,16,q@ry(pi/2))
 center=at(0,0,.383);ax=q@v
 def cell(t,w,h,m,n=22,b=0):cyl(center+ax*(r*t),r*w,r*h,m,n,R,r*b)
 cell(.293,.144,1.281,'ecdfc2',28,.007)
 for i in (-.281,-.131,.124,.316,.617,.767,.912):
  cell(i,.159,.034,brass)
  cell(i-.021,.162,.009,ink)
 cell(-.419,.11,.137,metal,16);cell(-.531,.067,.122,brass,14)
 cell(.934,.18,.266,patina,32,.009)
 cell(.842,.197,.061,lily,28,.007)
 cell(1.048,.201,.071,brass,32,.007)
 cell(1.087,.186,.011,slate,28)
 cell(1.094,.159,.011,'g172b37',28)
 ring(center+ax*(1.103*r),r*.159,.006*r,.011*r,ice,32,R)
 ring(center+ax*(1.104*r),r*.114,.013*r,.01*r,'g365874',32,R)
 cyl(center+ax*(1.113*r)+R@V((-.056*r,.059*r,0)),r*.029,r*.004,bulb,12,R)
 for s in (-1,1):
  off=q@V((s*.172*r,0,0));pole(center+off+ax*.136*r,center+off+ax*.833*r,.015*r,brass)
 off=R@Y*(.213*r)
 pole(center+off-ax*r*.32,center+off+ax*r*.5,.034*r,metal,10)
 pole(center+off+ax*r*.43,center+off+ax*r*.562,.047*r,brass,12)
def dome(p,r,yaw,id):
 # Slit cut in two geometrically modelled hemisphere leaves. Not a sky decal.
 new('Equatorial_%d'%id,p);q=rz(yaw);p=V(p)
 def at(x,y,z):return p+q@V((x*r,y*r,z*r))
 cyl(p-Z*1.124*r,r*.948,2.25*r,limestone,40)
 for z,w,h,m in [(-.945,1.014,.093,slate),(-.886,.965,.033,brass),(-.557,.959,.299,glass),(-.402,.991,.037,patina),
  (-.377,.968,.019,amber),(-.138,1.023,.103,lily),(-.078,1.039,.019,brass),(-.027,1.032,.085,patina)]:
  cyl(p+Z*z*r,r*w,r*h,m,48)
 for i in range(24):
  a=rz(tau*i/24)
  box(p+a@V((0,-.959*r,-.562*r)),(.019*r,.049*r,.335*r),lily,a)
  if not i%3:
   box(p+a@V((0,-.966*r,-.722*r)),(.116*r,.037*r,.021*r),bulb,a)
  if not i%2:box(p+a@V((0,-.974*r,-.256*r)),(.046*r,.032*r,.153*r),verdigris,a)
 for s in (-1,1):
  for i in range(15):
   start=.26+i*.048;end=.26+(i+1)*.048
   pts=[];fs=[]
   for j in range(25):
    a=pi*j/24
    for t in (start,end):
     rr=sqrt(1-t*t)
     pts.append(at(s*t,-rr*cos(a),rr*sin(a)))
    if j:
     n=len(pts);face=(n-4,n-3,n-1,n-2)
     fs.append(face if s>0 else tuple(reversed(face)))
   mesh(pts,fs,[verdigris,'m69968a','m88a695','m54867d','m73a49a'][i%5],True)
   if i%2==0:
    rr=sqrt(1-start*start)
    flex([at(s*start,-rr*cos(pi*j/22),rr*sin(pi*j/22)) for j in range(23)],r*(.016 if not i else .007),brass if not i else patina,5)
  # Wrapped and lit lips of the aperture and end caps
  for i in range(12):
   a=pi*i/12;b=pi*(i+1)/12
   if i<5:beam(at(s*.249,-.962*cos(a),.962*sin(a)),at(s*.249,-.962*cos(b),.962*sin(b)),r*.009,bulb)
  cyl(at(s*.986,0,.008),r*.194,.106*r,patina,24,q@ry(pi/2))
  cyl(at(s*1.042,0,.008),r*.142,.023*r,brass,20,q@ry(pi/2))
  ring(at(s*1.065,0,.008),r*.113,r*.016,r*.023,ice,20,q@ry(pi/2))
 for i in range(17):
  # Inner curved back screen in dark optical flock
  a=pi*.537+pi*.463*i/17;b=pi*.537+pi*.463*(i+1)/17
  mesh([at(x,-.933*cos(t),.933*sin(t)) for t in (a,b) for x in (-.321,.321)],[(0,1,3,2)],dark)
 refractor(p,r,q)
 finish()
def starwalk():
 section('04  /  White Ridge observatory and cloud terrace')
 dome((17.94,252.49,4.61),8.45,-.355,1)
 dome((-19.81,188.2,5.1),6.476,.602,2)
 dome((32.66,201.7,3.36),4.196,-.516,3)
 new('MeridianTerrace',(0,240,0))
 # A small lookout, planisphere engraved into the marble, and brass railwork.
 terrace(1,240,14.7,3.72,'tile');terrace(-1,240,14.7,3.72,'tile')
 for side in (-1,1):
  rail(8.033*side,232.94,247.14,0,brass)
  for j in range(5):
   d=233.56+j*3.164
   x=8.08*side
   cyl((x,d,.958),.143,.357,brass)
   cyl((x,d,1.169),.126,.154,bulb)
  for i in range(16):
   t=(i/15.-.5)*pi*.933
   p=V((side*5.84*cos(t),240+5.84*sin(t),.009))
   box(p,(.321 if i%3==0 else .172,.041,.006),brass,rz(side*t))
 ring((0,240,.006),5.588,.033,.008,brass,64)
 ring((0,240,.007),5.492,.017,.01,'a08153',64)
 for x in (-4.,4.):
  box((x,249.58,.36),(.239,.276,.732),brass)
  cyl((x,249.58,.872),.138,.233,amber,10)
 for z in (.39,.732):pole((-4.,249.58,z),(4.,249.58,z),.039,brass)
 col('EndRail',(0,249.58,.371),(8.166,.242,.742))
 for i in range(7):
  p=V(((-2.54,-1.826,-.85,.52,1.79,2.53,3.57)[i],240+(2.198,1.833,2.083,2.733,2.213,2.873,2.456)[i],.009))
  if i:beam(previous,p,.025,brass,.005)
  cyl(p,.087 if i in (2,5) else .054,.008,bulb if i%2 else brass,8)
  previous=p
 bench(-6.397,241.18,1)
 # Pedestal binoculars
 for d in (235.14,244.013):
  x=-6.86
  cyl((x,d,.083),.329,.157,patina,14)
  cyl((x,d,.691),.093,1.273,brass,12)
  cyl((x,d,1.289),.147,.217,metal,12)
  for k in (-1,1):
   cyl((x,d+k*.127,1.407),.104,.483,patina,12,ry(pi/2+.113))
   cyl((x-.192,d+k*.127,1.379),.113,.148,brass,14,ry(pi/2+.113))
  col('Viewer',(x,d,.722),(.391,.469,1.444))
 for x in (4.694,8.41):
  box((x,231.76,1.882),(.168,.177,3.79),wood)
  box((x,231.76,3.837),(.224,.227,.196),bulb)
 plaque((6.55,231.671,3.119),'白岭天文台',4.184,1.092,patina,bulb)
 finish()
def bench(x,d,sgn):
 for k in range(5):box((x-.24+.12*k,d,.421),(.109,2.891,.083),oak)
 for k in range(3):box((x-sgn*(.272+k*.018),d,.628+.149*k),(.091,2.891,.117),oak,ry(-sgn*.111))
 for j in (-1,1):
  y=d+1.116*j
  box((x,y,.331),(.728,.092,.131),metal)
  beam((x-.237,y,0),(x+.113,y,.352),.081,metal)
  beam((x+.237,y,0),(x-.113,y,.352),.081,metal)
  beam((x-sgn*.236,y,.32),(x-sgn*.347,y,1.029),.073,metal)
 col('Bench',(x,d,.216),(.64,2.891,.432))
 col('Seatback',(x-sgn*.311,d,.689),(.116,2.891,.664))
def clocktower():
 new('WestBellTower',(-13.26,125,3))
 x=-13.26;d=125.
 box((x,d,-5.7),(9.18,9.18,31.2),limestone)
 for i in range(4):
  q=rz(i*pi/2)
  def A(u,v,z):return V((x,d,z))+q@V((u,v,0))
  for j in range(3):
   for u in (-2.66,0,2.66):
    box(A(u,-4.61,-1.7+j*3.212),(1.921,.168,2.182),glass,q)
    box(A(u,-4.713,-1.31+j*3.212),(1.936,.074,.072),bone,q)
    box(A(u,-4.713,-1.7+j*3.212),(.073,.089,2.211),bone,q)
  for u in (-4.16,4.16):box(A(u,-4.656,3.11),(.57,.396,13.82),bone,q)
  box(A(0,-4.656,7.875),(7.24,.28,1.24),red,q)
  letters(A(0,-4.81,7.899),'白 岭 学 堂',5.21,.826,bulb,i*pi/2)
 box((x,d,9.683),(9.758,9.756,.615),lily)
 box((x,d,12.91),(7.215,7.215,6.113),'cf1d5a7')
 box((x,d,15.91),(7.93,7.93,.614),patina)
 for i in range(4):
  q=rz(i*pi/2);p=V((x,d,12.954))-q@Y*3.699
  cyl(p,2.44,.194,brass,32,q@rx(pi/2))
  cyl(p-q@Y*.109,2.281,.073,ink,32,q@rx(pi/2))
  ring(p-q@Y*.16,2.184,.087,.043,bulb,36,q@rx(pi/2))
  for k in range(12):
   R=q@ry(k*tau/12)
   box(p+R@V((0,-.181,1.836)),(.113,.062,.347),bulb,R)
  for a,l in ((-.931,1.239),(.799,1.681)):
   R=q@ry(a)
   box(p+R@V((0,-.247,l*.432)),(.114,.079,l),amber,R)
  cyl(p-q@Y*.312,.179,.131,brass,10,q@rx(pi/2))
 for z,w in [(16.38,6.116),(17.76,4.268)]:
  lathe((x,d,z),[(-.131,w),(.13,w),(1.668,w*.469)],patina,4,rz(pi/4))
 lathe((x,d,19.02),[(0,2.036),(3.37,.209)],verdigris,8)
 cyl((x,d,23.148),.064,2.49,brass)
 box((x+.894,d,24.241),(1.782,.039,.618),orange)
 finish()
def academy():
 section('02  /  School before the long night')
 clocktower()
 for j,(s,d,w) in enumerate([(-1,12,34),(1,38,47.73),(-1,82,51.49),(1,112,36.91),(1,150,23.7)]):
  x=s*(12.08 if j!=2 else 9.573);n=int(w/3.442)
  new('Cloister_%d'%j,(x,d,0));q=rz(-s*pi/2)
  def A(u,v,z):return V((x,d,z))+q@V((u,v,0))
  def B(u,v,z,wx,wy,wz,m):box(A(u,v,z),(wx,wy,wz),m,q)
  B(0,4.182,-3.68,w,8.364,22.86,'cdeb993' if j!=2 else 'cf1daac')
  for k in range(3):
   h=-2.183+k*3.586
   B(0,-.173,h-1.449,w+.32,.523,.264,lily)
   B(0,-.753,h+1.181,w+.61,1.571,.186,patina)
   for i in range(n):
    u=(i+.5)*w/n-w*.5
    B(u,-.081,h,2.725,.173,2.278,glass if i%7 else 'dfad73')
    for v in (-.855,.855):B(u+v,-.226,h,.062,.12,2.29,lily)
    B(u,-.207,h+.453,2.776,.117,.106,lily)
    B(u,-.227,h-1.167,2.89,.416,.104,bone)
    B(u-1.53,-1.371,h,.199,.234,3.617,red)
    if k==1:
     B(u,-1.407,h-.764,3.825,.114,.089,lily)
     for du in (-.842,.063,.879):B(u+du,-1.407,h-1.194,.071,.07,.893,bone)
   for u in (-1.,1.):
    B(u*w*.5,4.156,h,.133,6.973,2.183,glass)
    for v in (1.22,2.65,4.12,5.62,7.17):B(u*(w*.5+.109),v,h,.097,.126,2.223,bone)
  for s2 in (-1,1):
   box(A(0,4.181+s2*2.64,8.31),(w+.84,5.938,.286),red if not j%2 else patina,q@rx(-s2*.351))
  B(0,4.183,9.341,w+1.041,.472,.368,'743e2b')
  for u in (-w*.331,.041*w,w*.322):
   B(u,4.1,9.61,.767,1.451,2.003,'caa846e')
   B(u,4.1,10.578,1.063,1.741,.25,ink)
  finish()
 new('SchoolGate',(-6,120,.7))
 terrace(-1,120,16.1,3.51,'tile')
 for d in (113.02,127.02):
  box((-6.81,d,2.381),(.583,.61,4.789),red)
  col('Gatepost',(-6.81,d,2.381),(.583,.61,4.789))
  for z in (.253,4.403):box((-6.81,d,z),(.825,.83,.527),bone)
  box((-6.81,d,4.897),(.947,.952,.201),patina)
 box((-6.81,120,4.299),(.25,14.01,.593),red)
 plaque((-6.63,120,4.278),'白岭中学  ·  西门',7.264,1.061,patina,bulb,pi/2)
 bench(-5.51,116.04,1);bench(-5.51,123.96,1)
 # A kite caught on a long line, a pair of satchels left at the school gate.
 p=V((-8.47,118.75,8.678));q=rz(.454)@ry(.251)@rx(.041)
 vs=[p+q@V(t) for t in ((0,0,1.175),(-.829,0,.17),(0,0,-1.369),(.829,0,.17),(0,-.24,.17))]
 for k,m in enumerate([red,bone,gold,teal]):mesh(vs,[(k,(k+1)%4,4)],m)
 for j in range(4):pole(vs[4],vs[j],.026,wood,5)
 span(vs[4],(-6.814,114,4.48),.519,.012,wood)
 tail=span(vs[2],(-9.13,120.34,5.49),.321,.024,teal,6)
 for j in (1,3,5):box(tail[j],(.386,.056,.119),[red,bone,gold][j//2],ry((-1)**(j//2)*.428))
 for d in (115.49,124.39):
  box((-5.476,d,.747),(.263,.554,.598),teal if d<120 else red,b=.071)
  box((-5.344,d,.732),(.126,.447,.341),wood,b=.033)
  box((-5.267,d,.872),(.051,.148,.137),brass)
 finish()

# Sycamores. Crown silhouettes are intentionally broken into many tilted
# sprays around tapered boughs. Fall litter is modelled below ankle height.
orchre=('b34a21','df742e','e49032','ebac45','f4c465','cf6727','99441e')
def foliage(p,r,m):
 loops=[];q=rz(rand.random()*tau)@ry(rand.uniform(-.37,.37))
 for h,width in ((-.52,.47),(-.143,1.),(.191,.88),(.54,.394)):
  row=[]
  for j in range(7):
   a=tau*j/7+rand.uniform(-.139,.117)
   rad=rand.uniform(.81,1.15)*width*r
   row.append((cos(a)*rad,sin(a)*rad*.87,(h+rand.uniform(-.094,.097))*r))
  loops.append(row)
 loft(p,[[V(v)*.59 for v in loop] for loop in loops],m,q,smooth=True)
 for j in range(25):
  a=rand.uniform(0,tau);e=rand.uniform(-.911,.84)
  q=rz(a+pi*.5)@rx(pi*.5+e)@rz(rand.uniform(-1.813,1.473))
  x=p+V((cos(a)*r*.795*cos(e),sin(a)*r*.749*cos(e),sin(e)*r*.631))
  s=r*rand.uniform(.41,.827)
  pts=[x+q@V(v)*s for v in ((-1,-1,.024),(1,-1,-.116),(1,1,.099),(-1,1,-.07))]
  mesh(pts,[(0,1,2,3)],'l'+rand.choice([m,'ffd77c','ff9938','f5bd39']))
def tree(x,d,h,scale,index):
 p=V((x,d,h));q=rz(rand.random()*tau)
 def at(x,y,z):return p+scale*(q@V((x,y,z)))
 def twig(a,b,r0,r1,mat):
  direction=b-a;lathe(a,[(0,r0*scale),(direction.length,r1*scale)],mat,7,ortho(direction))
 axis=[at(0,0,-.163),at(-.183,.149,1.98),at(.036,-.418,3.65),at(.417,.183,5.75),at(.32,-.137,6.846)]
 for k in range(4):twig(axis[k],axis[k+1],.326-.069*k,.256-.069*k,bark)
 for i in range(8):
  a=i*tau/8+rand.uniform(-.27,.29)
  mid=at(cos(a)*1.626,sin(a)*1.61,3.671+i*.307)
  top=at(cos(a)*2.438,sin(a)*2.434,4.537+i*.312)
  low=axis[1 if i<4 else 2]
  twig(low,mid,.149,.11,bark)
  twig(mid,top,.112,.043,'795339')
  tip=mid+q@V((-.792*sin(a),.847*cos(a),.699))*scale
  twig(mid,tip,.069,.023,'735442')
  foliage(top,rand.uniform(1.096,1.629)*scale,orchre[rand.randint(1,5)])
  if i%2:foliage(tip,rand.uniform(.918,1.2)*scale,orchre[(i+index)%len(orchre)])
 foliage(axis[-1],1.776*scale,orchre[3])
def autumn():
 section('03  /  Amber sycamores and fallen leaves')
 for s in (-1,1):
  for k in range(3):
   new('GoldCanopy_%d_%d'%(s,k),(s*6,34+67*k,3.3))
   for j in range(4):
    d=-4.+j*17.88+k*68+(4.63 if s>0 else 1.125)+rand.uniform(-.691,.789)
    if (s<0 and 110<d<130) or (s>0 and 176<d<186):continue
    x=s*rand.uniform(6.21,8.678)
    h=rand.uniform(-1.23,-.19)
    tree(x,d,h,rand.uniform(.929,1.366),j)
    box((x,d,h-.681),(2.751,2.669,1.312),'r948361')
   finish()
 for k in range(3):
  new('October_%d'%k,(0,34+k*71,.01))
  for i in range(436):
   d=rand.uniform(-5.,69.232)+k*70
   if min(abs(d-y) for y in (60.,180.))<1.63:continue
   s=rand.choice([-1,1]);x=s*(4.17-(rand.random()**1.788)*3.569)
   q=rz(rand.uniform(0,tau))@rx(rand.uniform(-.143,.21))
   size=rand.uniform(.039,.127);p=V((x,d,.011))
   vs=[p+(q@V(a))*size for a in ((0,-1.,.048),(-.68,-.41,.026),(-.43,-.143,.079),(-.581,.642,.117),
            (0,1.151,.25),(.523,.17,.257),(.83,-.192,.201),(.108,-.147,.197))]
   mesh(vs,[(j,(j+1)%7,7) for j in range(7)],rand.choice(orchre))
  finish()
def gardenwall():
 new('AutumnWall',(0,120,0))
 for s in (-1,1):
  for d0,d1 in [(2.7,15.1),(29,50),(68,91),(108,129),(144,164),(193,207),(223,231)]:
   if s<0 and d0 in (108,223):continue
   x=4.694*s;d=(d0+d1)*.5;l=d1-d0
   box((x,d,-2.418),(.477,l,6.138),'cd8a684')
   box((x,d,.671),(.571,l,.137),lily)
   col('GardenWall',(x,d,-2.409),(.558,l,6.295))
   for dd in (d0,d1):
    box((x,dd,.366),(.666,.622,.774),limestone)
    box((x,dd,.814),(.721,.684,.175),patina)
    cyl((x,dd,1.097),.153,.433,brass,10)
    lathe((x,dd,1.507),[(-.262,.111),(-.225,.203),(.173,.239),(.244,.139)],bulb,8)
    lathe((x,dd,1.735),[(-.047,.309),(.149,.043)],patina,8)
    col('Lamp',(x,dd,.977),(.435,.426,1.842))
   for i in range(int(l/2.076)):
    y=d0+1.22+i*2.049
    box((x-s*.237,y,.357),(.097,1.457,.312),'ae6d4d')
    for j in range(3):box((x-s*.284,y+.41*(j-1),.356),(.047,.131,.311),bone)
 finish()
def foothills():
 section('09  /  Ridge, pine islands and horizon')
 for s in (-1,1):
  new('Cliffs_%d'%s,(s*12,108,-4.71))
  n=98;vs=[];faces1=[]
  for j in range(n):
   d=-16.+j*3.071
   h=-1.774-.53*cos(d*.149)-1.968*max(0.,sin(.083*d))
   u=min(1,max(0,(d-156)/44))
   for a,b in [(4.656,h-.274),(8.3,h-.422),(15.7,h-1.081),(22.3,h-1.448-13*u),(28.9,h-8.77-12*u),(42.7,-27.9)]:
    vs.append((s*(a+rand.uniform(-.61,.65)),d+rand.uniform(-.33,.29),b+rand.uniform(-.287,.264)))
   for i in range(5):
    if j==0:continue
    t=(j-1)*6+i
    f=(t,t+1,t+7,t+6)
    faces1.append(f if s>0 else tuple(reversed(f)))
  mesh(vs,faces1,'rf7ab75' if s>0 else 'rd9d7be')
  for j in range(34):
   d=1.+j*5.537
   x=s*rand.uniform(16,25)
   if (x<0 and d>178.) or (x>0 and d>172.):continue
   y=rand.uniform(-6.18,-4.39)
   r=rand.uniform(.796,1.446)
   cyl((x,d,y+2.82*r),r*.14,r*5.828,bark,6)
   for z in range(3):
    lathe((x,d,y+r*(2.874+z*1.62)),[(0,r*(2.06-.292*z)),(r*3.688,.15)],['475849','576346','6b7152'][z],7)
  finish()
 new('FoldedMountain',(0,311,-9.86))
 for band in range(3):
  pts=[];rows=[]
  for j in range(244):
   a=tau*j/243.
   dist=224.+band*50.+12.*sin(13*a+band)
   z=rand.uniform(-2.,3.8)+(9.+band*4.)+sin(a*7.+band*.431)*8.4+7.32*cos(a*3.813+band)*sin(a*8)+7*sin(a*4+1)+3*sin(a*18.72)+2.*cos(a*28)
   x=dist*cos(a);d=dist*sin(a)+114.61
   pts.extend([(x,d,z),(x*.76,d*.86,-23.45),(x*.65,d*.7,-41.)])
   if j:
    t=3*(j-1)
    rows.extend([(t,t+3,t+4),(t,t+4,t+1),(t+1,t+4,t+5,t+2)])
  mesh(pts,rows,['625864','756772','827788'][band])
 finish()
def observatory():
 begin('05  /  At an altitude of six years')
 route('observatory');academy();autumn();gardenwall();foothills();starwalk()
 district_skyline('observatory')
 promenade('observatory')
 export('observatory')


# Optional tactile detours with a surveyed flat deck at +1.20 m. Stairs are
# twelve hundred millimetres total rise, 6 x 200, matching the curb sweep.
def promenade(scene):
 section('07  /  Acoustic balcony · alternate routes')
 x,d,start,end,skin,caption,base,lit={
   'oldtown':(12.,188.,173.,200.,'pier','旧潮汐台','754231',amber),
   'shipyard':(-11.,73.,54.4,87.6,'yard','吊装平台',navy,ice),
   'observatory':(-12.,219.,211.,229.,'tile','云海观景台',patina,bulb)}[scene]
 s=1 if x>0 else -1
 new('ListeningTerrace',(x,d,1.2))
 # Island landing and two independent step bridges.
 floor(x,d-4.68,d+4.68,7.066,skin,1.2,True)
 for which,y in enumerate((start,end)):
  # walkable side galleries
  if which==0:floor(x,y-1.547,d-4.68,3.19,skin,1.2,True)
  else:floor(x,d+4.68,y+1.547,3.19,skin,1.2,True)
  length=abs(x)-1.595-4.5
  n=6;run=length/n
  for j in range(n):
   h=.2*(j+1);xx=s*(4.5+run*(j+.5))
   box((xx,y,h-.215),(run,3.091,.43),{'pier':oak,'yard':metal,'tile':limestone}[skin])
   col('Step',(xx,y,h-.215),(run,3.091,.43))
   box((xx-s*(run*.5-.051),y,h+.003),(.092,3.046,.007),gold if j%3 else lit)
   for r in (-1,1):box((xx,y+r*1.491,h-.263),(run-.01,.108,.658),base)
  for r in (-1,1):
   beam((4.47*s,y+r*1.371,-.711),(x,y+r*1.371,.536),.23,metal)
   yy=y+r*1.502
   for xx in (5.617,abs(x)-2.24):
    z=.54+1.2*(xx-4.5)/length
    box((s*xx,yy,z),(.082,.084,1.07),brass)
   pole((s*4.536,yy,1.086),(s*(abs(x)-1.718),yy,2.242),.041,brass)
  # Handrail split into low collision segments for angular fidelity.
  for j in range(4):
   xx=s*(4.5+length*(j+.5)/4);z=1.08+1.2*(j+.5)/4
   for r in (-1,1):col('Rail',(xx,y+r*1.502,z-.493),(length*.25,.089,1.182))
  side=1 if which==0 else -1
  xx=s*5.345;yy=y-1.831*side
  box((xx,yy,.972),(.157,.171,2.937),brass)
  col('Marker',(xx,yy,.972),(.157,.171,2.937))
  plaque((xx,yy,2.13),caption,2.167,.583,base,lit,-s*.649)
  # Herringbone brass at the turn-in.
  for k in range(3):
   for r in (-1,1):
    beam((s*(3.18+.321*k),y+r*.318,.009),(s*(3.473+.321*k),y,.009),.054,brass,.006)
  for r in (-1,1):
   pole((x+1.373*r,y,-24.473),(x+1.373*r,y,.882),.248,metal)
   beam((x+1.373*r,y,-4.832),(x+1.373*r,y+side*3.686,.599),.199,metal)
  rail(x+s*1.492,y-1.442 if not which else d+4.697,d-4.722 if not which else y+1.442,1.2,base)
  if which==0:rail(x-s*1.489,y+1.568,d-4.708,1.2,base)
  else:rail(x-s*1.489,d+4.722,y-1.572,1.2,base)
 # A skilled runner can jump the service crates instead of taking the stairs.
 xx=s*6.783
 box((xx,d,.117),(1.866,2.335,1.076),base,b=.06)
 col('LandingCrate',(xx,d,.117),(1.866,2.335,1.076))
 for r in (-1,1):
  box((xx,d+r*.976,.12),(1.871,.147,1.153),brass)
  box((xx+s*.836,d,.658),(.081,1.821,.009),lit)
 beam((s*4.35,d,-.571),(x-s*3.3,d,-.071),.278,metal)
 rail(x+s*3.381,d-4.505,d+4.505,1.2,brass)
 for r in (-1,1):
  for b in (-1,1):
   xx=x+r*2.774;yy=d+3.497*b
   box((xx,yy,-10.834),(.414,.419,23.165),metal)
   cyl((xx,yy,1.538),.169,.631,brass)
   cyl((xx,yy,1.911),.131,.249,lit)
   col('Marker',(xx,yy,1.583),(.286,.286,.782))
   beam((xx,yy,.848),(x-r*.371,yy,-4.32),.183,tin)
  box((x,d+r*4.132,.677),(7.24,.157,.311),ink)
 ring((x,d,1.207),1.25,.046,.011,brass,32)
 ring((x,d,1.209),1.424,.018,.007,lit,32)
 for j in range(20):
  q=rz(j*tau/20)
  p=V((x,d,1.209))+q@X*1.619
  box(p,(.207 if j%5==0 else .099,.045,.008),brass,q)
 finish()
 if scene=='oldtown':
  new('SalvagedGear',(17.614,d+2.739,2.45))
  p=V((17.614,d+2.739,2.45))
  bearing(p,2.523)
  for r in (-1,1):box(p+V((r*1.78,.849,-10)),(.454,.638,26.),rust)
  pole(p+Y*.042,p+Y*2.641,.29,bronze())
  box(p+Y*1.242,(4.511,.523,.546),rust)
  finish()
 elif scene=='shipyard':
  new('TackleCabin',(x-3.347,d,1.2))
  for k in (-1,1):
   y=d+k*4.143
   box((x-3.992,y,5.841),(.515,.569,13.87),orange)
   for z in (2.23,8.642,12.89):box((x-3.992,y,z),(.622,.713,.414),bulb)
  box((x-3.992,d,12.521),(.727,9.544,.87),orange)
  for k in (-1,1):pole((x-3.992,d+k*2.715,12.653),(x-3.992,d+k*.731,5.841),.069,ink)
  box((x-3.992,d,5.655),(.926,1.927,.791),enamel)
  ring((x-3.992,d,4.782),.698,.181,.277,brass,16,ry(pi/2))
  finish()
 else:
  new('CloudSeat',(x,d,1.2))
  for r in (-1,1):
   xx=x-.416;yy=d+r*3.91
   cyl((xx,yy,1.342),.393,.264,patina,14)
   cyl((xx,yy,1.889),.089,1.194,brass)
   ring((xx,yy,2.537),.366,.042,.093,brass,20,rx(.446))
   ring((xx,yy,2.537),.326,.029,.113,brass,20,ry(1.311))
   cyl((xx,yy,2.53),.151,.281,bulb)
   col('Armillary',(xx,yy,2.051),(.551,.561,1.682))
  finish()
def port_weather():
 section('08  /  Ferries and decommissioning')
 new('WreckingCrane',(28,207,7.44));jib((28.,207.,7.44),26.11,pi+.741,orange);finish()
 new('Weathering',(27,215,3.74))
 for x,d in ((32.,189.),(19.,222.)):
  cyl((x,d,-4.),1.52,34.31,'ce2c3a6',16)
  for z in (-2.,3.,8.):cyl((x,d,z),1.548,2.2,red,16)
  cyl((x,d,13.3),1.714,.411,metal,16)
  ring((x,d,13.532),1.543,.233,.169,amber,16)
  for k in range(8):box((x,d-1.528,11.937-k*1.111),(.727,.173,.087),metal)
 for j in range(8):
  x=21.498+j*5.926;d=183.74+j*4.106;z=5.148+sin(j*.74)*1.638
  p=V((x,d,z))
  for r in (-1,1):
   mesh([p,p+V((.13,.116,-.091)),p+V((.293,.369*r,.127)),p+V((.38,.691*r,-.063))],[(0,1,2),(1,3,2)],bone)
 finish()
if __name__=='__main__':execute()
