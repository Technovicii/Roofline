"""ROOFLINE Cloudline workshop / Blender 4.3.2. Modelling primitives
adapted from tideworks.py for the Yun Tai station. Units: east, north, up.
"""
import bpy, math, sys, random, os
from functools import lru_cache
from math import pi,tau,sin,cos,sqrt
from mathutils import Vector as V, Matrix
from pathlib import Path
BASE=Path(__file__).resolve().parent
DIST=BASE.parent
TEX=Path(os.environ.get('YUNTAI_MATERIALS',str(BASE.parents[2]/'materials')))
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
def ginkgo_atlas():
 # Hand-built clustered foliage stamp: a whorl of 216 overlapping split fan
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
  theta=np.arctan2(v,u+.263)
  bound=.99-.17*np.exp(-120*theta*theta)+.06*np.cos(7*theta)+.036*np.sin(26*theta)+.018*np.sin(63*theta)
  mask=(((u+.263)**2+v*v < bound*bound) & (np.abs(theta)<1.09)) | ((np.abs(v)<.031)&(u<-.184)&(u>-.81))
  g=rng.uniform(.42,.986)
  shape=np.minimum(1.,g*(.91+v*.137+u*.268)+.18*(abs(v)<.027)+.156*(np.cos(28*theta)>.883))
  tmp=buf[y0:y1,x0:x1]
  for i,ratio in enumerate((1.,rng.uniform(.708,1.),rng.uniform(.56,1.))):
   tmp[:,:,i][mask]=shape[mask]*ratio
  tmp[:,:,3][mask]=1.
 img=bpy.data.images.new('GinkgoFans',width=size,height=size,alpha=True)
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
def chequer_plate():
 import numpy as np
 size=512
 y,x=np.mgrid[0:size,0:size]
 i,j=x//32,y//32
 u,v=x%32-15.5,y%32-15.5
 v=v*(1-2*((i+j)%2))
 a,b=(u+v)/1.414214,(u-v)/1.414214
 bump=np.exp(-((a/13)**4+(b/3.32)**2))
 weather=np.random.default_rng(31116).normal(.0,.022,(size,size))
 scuff=sum(np.sin(tau*(x*k+y*((k+2)%5))/size+k)*.0074 for k in range(1,10))
 grain=.72+bump*.114+weather+scuff
 seams=np.where((x<3)|(y<3)|(x>510)|(y>510),.51,1.)
 albedo=np.clip(grain*seams,0.,1.)
 def image(name,r,g,b,data=False):
  ar=np.stack([r,g,b,np.ones_like(r)],axis=2).astype("float32")
  img=bpy.data.images.new(name,width=size,height=size,alpha=False,is_data=data)
  img.pixels.foreach_set(ar.ravel());img.update();img.pack()
  return img
 h=bump*.784+weather*.33+seams*.22+scuff
 vx=np.roll(h,1,1)-np.roll(h,-1,1)
 vy=np.roll(h,1,0)-np.roll(h,-1,0)
 vz=(1+vx**2+vy**2)**-.5
 return image('PlateMineral',albedo,albedo*.985,albedo*.968),image('PlatePress',vx*vz*.5+.5,vy*vz*.5+.5,vz*.5+.5,True)
def ceramic():
 # Original translucent-looking glazed ceramic atlas: the existing pitted
 # render still works on exposed masonry, but read as moss in the laundry.
 import numpy as np
 rng=np.random.default_rng(31417)
 size=256
 y,x=np.mgrid[0:size,0:size]
 u,v=x%32,y%32
 q=rng.uniform(.819,1.0,(8,8))[y//32,x//32]
 tint=rng.uniform(.975,1.0,(8,8))[y//32,x//32]
 brush=.017*np.sin(tau*(x*13+y*17)/size)+.009*np.cos(tau*(x*36-y*53)/size)
 edge=np.minimum.reduce([u,v,31-u,31-v]).astype(float)
 arch=np.sin(np.pi*u/31.)*np.sin(np.pi*v/31.)
 seam=np.clip((edge+.27)*.5,0.,1.)
 albedo=np.clip((.788+.172*arch+brush)*q*(.491+.509*seam),0,1.)
 def image(name,r,g,b,data=False):
  pixels=np.stack([r,g,b,np.ones_like(r)],axis=2).astype("float32")
  img=bpy.data.images.new(name,width=size,height=size,alpha=False,is_data=data)
  img.pixels.foreach_set(pixels.ravel());img.update();img.pack()
  return img
 height=.245*seam+.06*arch+.33*brush
 nx=np.roll(height,1,1)-np.roll(height,-1,1)
 ny=np.roll(height,1,0)-np.roll(height,-1,0)
 nz=(1+nx**2+ny**2)**-.5
 return image('Porcelain',albedo*tint,albedo,albedo*(1.975-tint)),image('GlazedSeam',nx*nz*.5+.5,ny*nz*.5+.5,nz*.5+.5,True)


def surface(key):
 if key in mats:return mats[key]
 label,rough,metallic={'t':('Salt-fired tile',.471,.08),'p':('Embossed iron plate',.456,.43),'m':('Brushed alloy',.37,.52),'g':('Wet lacquer',.18,.42),'c':('Pitted render',.74,0),
 'w':('Weathered larch',.63,0),'a':('Quay grit',.52,.07),'r':('Ridgeline',.94,0),
 'f':('Inhabited skyline',.54,.09),'l':('Ginkgo fans',.83,.03),'.':('Enamel and linen',.56,.04)}.get(key,('Filament '+key,.32,.12))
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
  node=n.new('ShaderNodeTexImage');node.image=ginkgo_atlas();node.location=(-793,293)
  mix=n.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.location=(-350,330);mix.inputs[0].default_value=1
  link(node.outputs['Color'],mix.inputs[1]);link(v.outputs['Color'],mix.inputs[2]);link(mix.outputs[0],p.inputs['Base Color'])
  cut=n.new('ShaderNodeMath');cut.operation='ROUND';cut.location=(-334,-51)
  link(node.outputs['Alpha'],cut.inputs[0]);link(cut.outputs[0],p.inputs['Alpha'])
 elif key in ('p','t'):
  patina,bump=chequer_plate() if key=='p' else ceramic()
  shade=n.new('ShaderNodeTexImage');shade.image=patina;shade.location=(-740,225)
  mix=n.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.location=(-329,286);mix.inputs[0].default_value=1
  link(shade.outputs['Color'],mix.inputs[1]);link(v.outputs['Color'],mix.inputs[2]);link(mix.outputs[0],p.inputs['Base Color'])
  grain=n.new('ShaderNodeTexImage');grain.image=bump;grain.location=(-710,-200)
  norm=n.new('ShaderNodeNormalMap');norm.inputs['Strength'].default_value=.802;norm.location=(-374,-115)
  link(grain.outputs['Color'],norm.inputs[1]);link(norm.outputs['Normal'],p.inputs['Normal'])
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
 return ob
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
  k={'c':.255,'w':.31,'r':.05,'a':.182,'p':.3125,'t':.3531}.get(key,0)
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

