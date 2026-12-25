"""South forecourt and arrivals. Original, measured Blender geometry.
Coordinate system is E/N/up, metres. No dynamics, no collision meshes."""
from pathlib import Path
import os
here=Path(__file__).resolve().parent
assets=Path(os.getenv('V7_ASSETS',here.parents[2]))
kit=assets/'v7/station/source/works.py'
src=kit.read_text().split('for part in ')[0]
exec(compile(src.replace("here=Path(__file__).resolve().parent","here=kit.parent"),str(kit),'exec'))
here=Path(__file__).resolve().parent
pal={
 'Brick':((.378,.206,.133),.0,.82),
 'Ashlar':((.623,.467,.321),.0,.83),
 'Iron':((.076,.103,.122),.59,.57),
 'Seal':((.04,.052,.063),.15,.72),
 'Zinc':((.191,.232,.251),.48,.52),
 'Brass':((.361,.212,.101),.6,.46),
 'Timber':((.259,.155,.088),.01,.69),
 'Coffer':((.42,.326,.219),.13,.76),
 'GlassLobby':((.209,.326,.355),.06,.27),
 'GlassClerestory':((.32,.48,.63),.14,.30),
 'Inside':((.095,.079,.071),.01,.91),
 'Lamp':((.78,.534,.22),.0,.38),
 'SlateRoof':((.11,.126,.141),.02,.86),
 'SheetRoof':((.214,.268,.321),.43,.66)
}
group={}
spin=I;anchor=V((0,0,0));base=V((0,0,0))
def tint(k,v=1):
 global VV,FF,TT,UU,active
 active=k
 VV,FF,TT,UU=group.setdefault(k,([],[],[],[]))
 return (0,v)
raw=quad
def quad(a,b,c,d,t,cut=(0,0,1,1)):
 raw(a,b,c,d,t,cut)
 q=(a,b,c,d)
 n=(V(b)-V(a)).cross(V(c)-V(a))
 axis=max(range(3),key=lambda i:abs(n[i]))
 vals=[(v[1],v[2]) if axis==0 else ((v[0],v[2]) if axis==1 else (v[0],v[1])) for v in q]
 sz=1.5 if active=='Ashlar' else (1.62 if active=='Brick' else (2.10 if active in ('Timber','Coffer') else 2.0))
 UU[-8:]=[v/sz for xy in vals for v in xy]
def beam0(a,b,r,m,w=None,sh=1):beam(a,b,r,tint(m,sh),w)
def block(p,s,k,v=1.,rot=I,limit=None):box(p,s,tint(k,v),rot,limit)
def at(u,d,z):return origin+rot@V((u,-d,z))
def slab(lo,hi,bt,top,k,d=.047,th=.162,v=1.):
 if hi-lo<1e-4 or top-bt<1e-4:return
 block(at((lo+hi)*.5,d,(bt+top)*.5),(hi-lo,th,top-bt),k,v,rot)
def arc(c,r,spring,h,j,N,depth):
 theta=j*pi/N
 return at(c+r*cos(theta),depth,spring+h*sin(theta))
def framed(c,l,r,s,h,doors=False,stone=True,pier=False):
 # Smooth cut arch made of individual ashlar voussoirs with real recessed soffit.
 pad=.156 if stone else .12
 if pier:pad=.244
 for j in range(17):
  a=lambda rr,hh,j,d:arc(c,rr,s,hh,j,17,d)
  a0,a1=a(r,h,j+.028,.118),a(r,h,j+.972,.118)
  b0,b1=a(r+pad,h+pad,j+.028,.118),a(r+pad,h+pad,j+.972,.118)
  quarry="Ashlar" if stone else "Brick"
  quad(a1,a0,b0,b1,tint(quarry,.96+(j*7%8)*.011))
  quad(a0,a1,a(r,h,j+.972,-.246),a(r,h,j+.028,-.246),tint(quarry,.8))
 for u in (-1,1):
  x=c+u*(r+pad*.5)
  slab(x-pad*.5,x+pad*.5,l,s,quarry,-.061,.369,.97)
  slab(x-pad*.78,x+pad*.78,s-.11,s+.035,"Ashlar",.071,.31,1.09)
 if pier:
  return
 slab(c-r,c+r,l,s,"Inside",-.42,.042)
 slab(c-r+.03,c+r-.03,l+.039,s-.005,"GlassLobby",-.19,.016)
 for k in range(17):
  u,v=arc(c,r,s,h,k,17,-.19),arc(c,r,s,h,k+1,17,-.19)
  quad(at(c,-.19,s-.01),u,v,at(c-.001,-.19,s-.01),tint('GlassLobby',1.))
  u,v=arc(c,r,s,h,k,17,-.46),arc(c,r,s,h,k+1,17,-.46)
  quad(at(c,-.46,s-.01),u,v,at(c-.001,-.46,s-.01),tint('Inside',1.))
  beam0(arc(c,r,s,h,k,17,-.15),arc(c,r,s,h,k+1,17,-.15),.034,"Iron",.058)
 for v in [-.53,0.,.53]:
  x=c+v*r
  slab(x-.019,x+.019,l,s+h*(1-v*v)**.5,"Iron",-.143,.076)
 slab(c-r,c+r,s-.055,s+.011,"Iron",-.16,.076)
 slab(c-r,c+r,l+.029,l+.085,"Iron",-.16,.076)
 slab(c-r-.132,c+r+.132,l-.095,l+.012,"Ashlar",.108,.64,.983)
 # Floors, horizontal skylight reveal and cut-through interior ticket desk.
 slab(c-r+.029,c+r-.029,l+.332,l+.429,"Timber",-.28,.14)
 for v in (-1,1):
  x=c+v*r*.63
  slab(x-.063,x+.063,l+.325,s-.044,"Lamp",-.401,.023,.727 if doors else .95)
 if doors:
  for v in (-1,1):
   x=c+v*.179
   slab(x-.023,x+.023,l+.79,l+1.09,"Brass",-.081,.046)
def infill(c,r,s,h,top,key):
 for j in range(24):
  a=c+r*(j/12-1.);b=c+r*((j+1)/12-1.)
  f=lambda x:s+h*max(0.,1-((x-c)/r)**2)**.5
  if max(f(a),f(b))>top:raise ValueError((c,s,h,top))
  quad(at(a,.035,f(a)-.009),at(b,.035,f(b)-.009),at(b,.035,top),at(a,.035,top),tint(key,.975))
def facade(x,y,width,angle,sources,style):
 global origin,rot
 origin=V((x,y,0.));rot=R(angle)
 cursor=-width*.5
 for c,r,low,s,h,mode in sources:
  slab(cursor,c-r,0.,3.43,style,.014,.32)
  slab(c-r,c+r,0.,low,"Ashlar",.018,.32,.84)
  framed(c,low,r,s,h,mode=='gate')
  infill(c,r,s,h,3.39,style)
  cursor=c+r
 slab(cursor,width*.5,0.,3.43,style,.018,.32)
 for a,b,d,th,k in [(0,.244,.08,.33,"Ashlar"),(.247,.318,.105,.27,"Ashlar"),(3.202,3.272,.084,.245,"Brass"),(3.3,3.459,.122,.261,"Ashlar"),(3.46,3.509,.153,.248,"Iron")]:
  slab(-width*.5,width*.5,a,b,k,d,th)
 for x in (-width*.5+.17,width*.5-.17):
  slab(x-.163,x+.163,.312,3.287,"Ashlar",.101,.29,.924)
# Contrasting timetable / entrance rooms, in the original 7×5m bounds.
slate_h=3.60
for s in (-1,1):
 x=s*15.5
 block((x,-21.5,slate_h-.062),(7.,5.,.124),"Zinc",.82)
 for u in range(17):
  xx=x-3.365+u*.42
  block((xx,-21.5,slate_h+.004),(.029,4.81,.008),"Seal")
 if s<0:
  front=[(-1.77,1.145,1.07,1.89,.31,"office"),(1.307,1.317,.071,1.986,.693,"gate")]
 else:
  front=[(-1.405,1.515,.059,1.994,.457,"gate"),(1.421,.901,.792,1.938,.231,"office")]
 facade(x,-24.,7.,0.,front,"Brick")
 # Door leaves initially sit on the existing collision plane, not inside
 # a false walkable niche. Outer rough stone and steel rails are stepped
 # farther toward the player, so the entrance has actual parallax.
 c,r0,h0=(-1.405,1.507,2.478) if s>0 else (1.307,1.307,2.67)
 if s<0:
  for side in S:
   t=c+side*(r0+.083)
   slab(t-.112,t+.112,.059,2.128,"Ashlar",.119,.221,.97)
   slab(t-.078,t+.078,.278,2.149,"Ashlar",.223,.112,1.032)
   slab(t-.149,t+.149,.0,.149,"Ashlar",.149,.247,.898)
  for i in range(13):
   a0=arc(c,r0,1.986,.693,i,13,.229);a1=arc(c,r0,1.986,.693,i+1,13,.229)
   b0=arc(c,r0+.09,1.986,.786,i,13,.229);b1=arc(c,r0+.09,1.986,.786,i+1,13,.229)
   q0=arc(c,r0,1.986,.693,i,13,.118);q1=arc(c,r0,1.986,.693,i+1,13,.118)
   quad(a1,a0,b0,b1,tint("Ashlar",.947+(i%3)*.035))
   quad(a0,a1,q1,q0,tint("Ashlar",.791))
  # Lower ticket serving hatch is deliberately unlike the taller entrance.
  slab(-2.987,-.618,1.052,1.143,"Timber",.168,.311,.842)
  block((x-1.77,-24.022,1.587),(1.85,.048,.086),"Iron",.78)
  for i in range(5):
   z=1.42+i*.079
   block((x-1.772,-24.019,z),(.774,.051,.019),"Iron",.93)
 else:
  # Tall side lighting, solid center leaves, and industrial cap channel.
  for t in (c-r0-.084,c+r0+.084):
   slab(t-.068,t+.068,.117,2.574,"Zinc",.122,.211,.909)
   slab(t-.043,t+.043,.139,2.603,"Iron",.222,.097,1.06)
  slab(c-r0-.164,c+r0+.164,2.57,2.702,"Zinc",.105,.341,1.07)
  for side in S:
   t=c+side*.470
   slab(t-.431,t+.431,.074,1.212,"Iron",.014,.063)
   slab(t-.410,t+.410,.104,.183,"Zinc",.067,.088)
   slab(t-.022,t+.022,.211,2.093,"Timber",.102,.091,.730)
  # Narrow closed engineers' bay: long flat-profile iron panel and louvres.
  slab(2.44,3.459,.329,2.835,"Zinc",.039,.172,.858)
  for i in range(7):
   slab(2.558,3.306,1.069+i*.132,1.134+i*.132,"Iron",.146,.102,.84)
  for t in (2.43,3.394):
   slab(t-.041,t+.041,.282,2.938,"Iron",.146,.104,1.021)
 facade(x,-19.,7.,pi,[(-1.57,1.183,.632,2.066,.507,"gate"),(1.44,1.144,.707,2.036,.548,"office")],"Brick")
 facade(x-3.5,-21.5,5.,-pi*.5,[(-.87,1.043,.73,2.072,.613,"office"),(1.03,.52,.431,2.058,.414,"gate")],"Brick")
 if s<0:
  facade(x+3.5,-21.5,5.,pi*.5,[(.0,1.352,.702,2.128,.62,"office")],"Brick")
 else:
  facade(x+3.5,-21.5,5.,pi*.5,[(.72,1.011,1.097,2.095,.359,"office")],"Brick")
  slab(-2.435,-.401,.217,3.254,"Iron",.031,.213)
  for i in range(12):
   slab(-2.364,-.437,.52+i*.194,.644+i*.194,"Zinc",.129,.139,.912 if i%3==0 else .987)
  for t in (-2.415,-.442):
   slab(t-.042,t+.042,.24,3.242,"Zinc",.156,.144,1.04)
 # Tapped plates reach the original enamel sign backing, shifted
 # out past the coping. Plate and lettering remain the original meshes.
 for q in (-1,1):
  xx=x+q*1.761
  block((xx,-24.221,3.012),(.192,.12,.516),"Iron")
  block((xx,-24.279,3.006),(.156,.093,.466),"Brass",.804)
 # Real cut-air rain lip and a rear drip channel. No deep overhang over nearby playable roofs.
 for side in [-1,1]:
  block((x+side*3.33,-21.5,3.558),(.24,4.92,.078),"Iron")
  for a in [0.,.68,3.1]:
   block((x+side*3.4,-23.79,a+.064),(.14,.34,.129),"Brass",.81)
  pipe((x+side*3.41,-23.79,.142),(x+side*3.41,-23.79,3.462),.052,tint("Zinc"),10)
# Portal: ashlar foundation and imposts wrap the two original solid piers.
origin=V((0.,-11.85,0.));rot=I
for s in (-1,1):
 x=s*5.99
 for a,b,sx,sy in [(0,.784,1.119,1.114),(.784,1.02,1.135,1.137),(1.02,4.644,1.11,1.091),(4.644,4.795,1.132,1.142),(4.795,5.07,1.187,1.174),(5.07,8.17,1.124,1.113),(8.17,8.222,1.177,1.167)]:
  block((x,-11.295,(a+b)*.5),(sx,sy,b-a),"Ashlar",.887+(a==4.644)*.174)
 for z in [1.12,1.713,2.3,2.886,3.474,4.067]:
  block((x,-11.874,z),(.991,.035,.024),"Seal",.74)
 for z in (4.764,7.99):
  block((x,-11.852,z),(.977,.124,.216),"Brass",.862)
# Matched structural planes at the original entrance framing. This low shallow
# segmental arch is overhead; its inner edge is at 4.63–5.29 metres.
framed(0.,4.59,5.427,4.634,.65,pier=True)
infill(0.,5.427,4.634,.65,5.646,"Ashlar")
for z,w,mat in ((5.552,.191,"Iron"),(5.627,.081,"Brass")):
 slab(-5.428,5.428,z,z+w,mat,.159,.285)
for i in range(18):
 x=(i-8.5)*.616
 block((x,-11.768,5.425),(.123,.59,.228),"Ashlar",.822+(i%3)*.046)
for s in (-1,1):
 # Short knee braces transfer the overhead canopy load to the original
 # masonry piers, above the player's maximum standing/jump clearance.
 for y in (-12.71,-11.60):
  beam0((s*5.721,y,4.68),(s*4.882,y,5.618),.168,"Iron",.212)
  block((s*5.741,y,4.74),(.184,.332,.488),"Zinc",.88)
# Continental stained-glass clerestory: reduce the wagon-wheel mesh into
# structural ribs with thick edge angles and wider high panels.
N=54;fw=24.5;spring=12.352;rise=8.063;fan_y=-5.62
def crown(j,fac=1.,shift=.0,dy=0):
 a=j*pi/N
 return (fw*cos(a)*fac,fan_y+dy,spring+rise*sin(a)*fac+shift)
for j in range(N):
 for off,r,mat,w,depth in [(0.,1.003,"Iron",.349,1.14),(.206,1.003,"Zinc",.17,1.18),(-.234,.991,"Brass",.118,.625),(-.01,.915,"Iron",.116,.38)]:
  beam0(crown(j,r,off),crown(j+1,r,off),w,mat,depth)
 # Upper window interior. Three distinct glass folds, never stuck screen-plane.
 for k,(ra,rb) in enumerate(((.245,.534),(.534,.744),(.744,.977))):
  a,b,c,d=crown(j,ra,dy=.043*k),crown(j+1,ra,dy=.043*k),crown(j+1,rb,dy=.043*k),crown(j,rb,dy=.043*k)
  quad(d,c,b,a,tint("GlassClerestory",.82+.058*((j//3+k)%4)))
  if k<2:beam0(crown(j,rb,dy=-.102),crown(j+1,rb,dy=-.102),.136,"Iron",.093)
for j in range(0,N+1,3):
 beam0(crown(j,.135,dy=-.147),crown(j,1.002,dy=-.147),.245 if j%6==0 else .123,"Iron",.228 if j%6==0 else .093)
 if j%6==0 and j not in (0,N):
  cross=crown(j,.755,dy=-.293)
  pipe(V(cross)+V((0,-.078,0)),V(cross)+V((0,.028,0)),.085,tint("Brass",.968),10)
# Large tie beam at the spring: upper window thrust is tied, not hung
# on a decoration. Keep the independent clock and its old elevation.
for dz,h,d,m in [(0,.145,.844,'Iron'),(.193,.204,.93,'Iron'),(.316,.086,1.005,'Brass'),(1.059,.203,.843,'Iron'),(1.214,.061,.978,'Zinc')]:
 block((0.,fan_y-.063,11.157+dz),(49.0,d,h),m)
for n in range(18):
 x=(n-9)*2.72
 beam0((x,fan_y,11.25),(x+1.36,fan_y,12.17),.168,"Iron",.18)
 beam0((x+1.36,fan_y,12.17),(x+2.72,fan_y,11.25),.168,"Iron",.18)
 block((x+.062,fan_y-.39,11.31),(.22,.11,.416),"Brass",.86)
for s in (-1,1):
 x=s*24.49
 for z,w,h,m in [(11.361,.62,1.28,'Iron'),(12.024,.979,.083,'Brass'),(12.224,.801,.328,'Iron'),(12.414,.87,.075,'Zinc')]:
  block((x,fan_y,z),(w,1.14,h),m)
 for f in (.19,.46,.73):
  block((x,fan_y-.589,11.0+f),(.118,.069,.143),"Brass")
# Shallow interior vault lining backed by the existing collision canopy.
# Bands grow from arch and crossbeams, beams transition from transom to aisles.
def vault(u):return 4.035-.139*(abs(u)/4.18)**2
for j in range(20):
 x=-4.18+j*.418;x2=x+.418
 for k,(a,b) in enumerate(((-9.96,-4.12),(-4.12,1.77),(1.77,7.69),(7.69,13.64),(13.64,19.59),(19.59,25.55))):
  quad((x,b-.044,vault(x)),(x2,b-.044,vault(x2)),(x2,a+.044,vault(x2)),(x,a+.044,vault(x)),tint("Coffer",.902+.057*((k+j)%4)))
 for y in (-9.91,-4.12,1.77,7.69,13.64,19.59,25.54):
  beam0((x,y,vault(x)-.069),(x2,y,vault(x2)-.069),.134,"Iron",.082)
 if j%4==0 and j not in (0,20):
  beam0((x,-9.87,vault(x)-.025),(x,25.54,vault(x)-.025),.069,"Timber",.058)
# Trim where the tunnel joins the original steel channels, no collision.
for s in (-1,1):
 for z,w,h,m in [(3.909,.242,.079,'Iron'),(3.981,.188,.064,'Brass')]:
  block((s*4.15,7.75,z),(w,35.27,h),m)
 for y in (-8.31,-1.52,4.43,10.47,16.36,22.32):
  for x in (1.62,3.101):
   if s<0 and x==3.101:continue
   block((s*x,y,4.083),(.51,.244,.085),"Iron")
   block((s*x,y,4.029),(.35,.135,.036),"Lamp",.67)
# Existing roof remains a full flat 7×5m collar. These measured inserts
# add only small rooflets; the same world points drive their actual supports.
measure=Path(os.getenv("CANOPY_GD",str(assets.parent/'game/v7/canopy_crowns.gd')))
plank=ast.literal_eval(re.search(r'const ROOFS := (\[.*?\n\])',measure.read_text(),re.S)[1])
crowns=[]
for name,coords,faces,_ in plank:
 verts=[V((v[0],-v[2],v[1])) for v in coords]
 center=sum(verts,V((0.,0.,0.)))/len(verts)
 es=[]
 for indices in faces:
  p=[verts[k] for k in indices]
  n=(p[1]-p[0]).cross(p[2]-p[0]).normalized()
  mid=sum(p,V((0.,0.,0.)))/len(p)
  if n.dot(mid-center)<0:indices=list(reversed(indices))
  es.append(indices)
 crowns.append((name,verts,es))
 x=(-15.5 if name=="West" else 15.5)
 # Clipped eave flashing and ridge cap use small intersecting actual parts,
 # no decorative surface extends far enough to fake a walkable foothold.
 for idx in range(4):
  a,b=verts[idx],verts[(idx+1)%4]
  a=a.lerp(center,.009);b=b.lerp(center,.009)
  if name=="East" and idx==0:
   a.y-=.084;b.y-=.084
  beam0(a,b,.101,"Iron",.053,.78)
 rr=verts[4].lerp(verts[5],.033);ss=verts[4].lerp(verts[5],.967)
 beam0(rr,ss,.095,"Zinc",.078,.85)
 if name=="West":
  # Slate lower kick flashing built against the genuine hipped planes.
  for i in range(4):
   a,b=verts[i],verts[(i+1)%4]
   head=verts[4 if i in (0,3) else 5]
   tail=verts[5 if i in (1,2) else 4]
   for k in (.084,.231,.392,.623,.818):
    l=a.lerp(head,k);r=b.lerp(tail,k)
    beam0(l,r,.028,"Seal",.010,.85)
  for sign in S:
   # Rolled rainwater gutter follows the lower eaves.
   a=V((x+sign*2.648,-22.993,3.596));b=V((x+sign*2.648,-20.03,3.596))
   pipe(a,b,.066,tint("Iron",.905),10)
 else:
  # Asymmetrical zinc saw profile. Gable monitor is narrow, high and
  # set back behind steel blade sections, rather than more front glass.
  for yy in (-21.747,-19.916):
   for yy0 in [-.002,.002]:
    # Arranged on the solid gable face, not a new volume.
    y=yy+yy0
    for j in range(7):
     a=12.985+j*.489
     top=3.60+1.17*max(.0,min((a-12.84)/(16.81-12.84),(18.16-a)/(18.16-16.81)))
     if top<3.871:continue
     block((a,y,(top+3.655)*.5),(.081,.032,top-3.697),"Iron",.89)
    for j in range(4):
     a=15.294+j*.369
     block((a,y,3.948),(.311,.019,.237),"GlassLobby",.789)
     block((a,y-.019,4.075),(.331,.021,.046),"Zinc",.93)
   for sign in [1,-1]:
    beam0((16.81,yy,4.77),(12.84 if sign<0 else 18.16,yy,3.60),.088,"Iron",.073,.84)
  for i in range(12):
   t=(i+.02)/12
   a=verts[0].lerp(verts[4],t);b=verts[3].lerp(verts[5],t)
   beam0(a,b,.049,"Zinc",.021,.919)
mat={}
for name, (color,metal,rough) in pal.items():
 mat[name]=bpy.data.materials.new(name+'_material')
 m=mat[name];m.use_nodes=True;m.diffuse_color=(*color,1)
 p=m.node_tree.nodes.get('Principled BSDF')
 a=.43 if name=="GlassClerestory" else (.36 if name=="GlassLobby" else 1.)
 p.inputs['Base Color'].default_value=(*color,a);p.inputs['Alpha'].default_value=a
 p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=rough
 m.use_backface_culling=name not in ('GlassClerestory','GlassLobby')
 if name=="Lamp":
  p.inputs['Emission Color'].default_value=(*color,1.)
  p.inputs['Emission Strength'].default_value=1.18
for name,(v,f,c,uv) in group.items():
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(v,[],f);mesh.update()
 mesh.uv_layers.new(name="ProjectMeter").data.foreach_set("uv",uv)
 vc=mesh.color_attributes.new(name="Tint",type="BYTE_COLOR",domain="CORNER");vc.data.foreach_set("color",c);mesh.color_attributes.active_color=vc
 mesh.materials.append(mat[name])
 o=bpy.data.objects.new(name,mesh);bpy.context.scene.collection.objects.link(o)
for name,verts,faces in crowns:
 key="TicketCrown_"+name
 mesh=bpy.data.meshes.new(key);mesh.from_pydata(verts,[],faces);mesh.update()
 uv=mesh.uv_layers.new(name="RoofMetres")
 for f in mesh.polygons:
  for k in f.loop_indices:
   p=mesh.vertices[mesh.loops[k].vertex_index].co
   uv.data[k].uv=(p.x/1.54,-p.y/1.54)
 mesh.materials.append(mat["SlateRoof" if name=="West" else "SheetRoof"])
 ob=bpy.data.objects.new(key,mesh);bpy.context.scene.collection.objects.link(ob)
for m in list(bpy.data.materials):
 if m not in mat.values():bpy.data.materials.remove(m)
for im in list(bpy.data.images):
 if not im.users:bpy.data.images.remove(im)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(here/'Forecourt.blend'),compress=True,relative_remap=False)
bpy.ops.export_scene.gltf(filepath=str(here.parent/'Forecourt.glb'),export_format='GLB',export_materials='EXPORT',export_vertex_color='ACTIVE',export_image_format='NONE',export_normals=True,export_texcoords=True,export_cameras=False,export_lights=False,export_animations=False,export_yup=True)
print('FORECOURT',len(group),sum(2*len(v[1]) for v in group.values()))
