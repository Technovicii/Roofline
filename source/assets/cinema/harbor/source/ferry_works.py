"""ROOFLINE Old Harbor / berth 07, measured real approach.
Blender (x=east, y=north, z=m); Godot z equals -y. No game bodies.
Reuses existing scanned materials; geometry clustered into seven meshes.
"""
from pathlib import Path
import os,math,runpy
src=Path(__file__).resolve()
assetroot=Path(os.getenv("ROOF_ASSETS",src.parents[3]))
target=Path(os.getenv("ROOF_HARBOR_OUT",src.parent.parent))
old=runpy.run_path(str(assetroot/"v7/harbor/source/quayside.py"),run_name="harbor_tools")
globals().update({k:v for k,v in old.items() if not k.startswith("__")})
from mathutils import Matrix
scene.name="旧港 | 泊位七号 · 渡口前场与水工"
randomizer=random.Random(713)
RUST=(.425,.247,.145); IRON=(.342,.384,.367); EDGE=(.593,.584,.491)
MALT=(.424,.332,.224); SAND=(.582,.543,.427); INK=(.139,.176,.166)
COAL=(.137,.151,.162); PALE=(.746,.728,.613); RED=(.638,.312,.179)
WOOD=(.632,.473,.367); GREEN=(.264,.434,.356); HONEY=(.901,.65,.309)
GLASS=(.432,.505,.473); BRICK=(.716,.65,.571); PUMP=(.751,.631,.532)
GO=(.613,.735,.609); KAOLIN=(.838,.81,.704)
def g(part):group("Ferry_"+part)
def patina(c,m=.108):return tint(c,1.+randomizer.uniform(-m,m))
def edge(p,u,w,h,d,c,b=.008):
 p=V(p)
 rising(p-u.cross(Z)*(d*.5),u,Z,w,h,d,0,patina(c),b,back=True)
def masonry(o,u,v,x0,x1,y0,y1,d,color,offset=.0,tag="Brick"):
 if x1-x0<.003 or y1-y0<.003:return
 g(tag)
 edge(o+u*(.5*(x1+x0))+Z*(.5*(y1+y0))-v*(d*.5-offset),u,x1-x0,y1-y0,d,color,.005)
def ev(p,u,d):
 k=Path('/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc')
 cu=bpy.data.curves.new("sign relief","FONT")
 cu.body=d[0];cu.size=d[1];cu.align_x='CENTER';cu.space_character=1.047
 if k.is_file():cu.font=bpy.data.fonts.load(str(k),check_existing=True)
 o=bpy.data.objects.new("temporary type",cu);scene.collection.objects.link(o)
 o.location=p;o.rotation_euler=Matrix((u,Z,u.cross(Z))).transposed().to_euler()
 dp=bpy.context.evaluated_depsgraph_get();ob=o.evaluated_get(dp);me=ob.to_mesh()
 me.calc_loop_triangles()
 for tr in me.loop_triangles:
  ps=[ob.matrix_world@me.vertices[j].co for j in tr.vertices]
  if (ps[1]-ps[0]).cross(ps[2]-ps[0]).length>1e-8:poly(ps,1,d[2])
 ob.to_mesh_clear();bpy.data.objects.remove(o,do_unlink=True);bpy.data.curves.remove(cu)
def plaque(p,u,v,s,w,c=GREEN,color=KAOLIN,text_size=.211):
 g("Iron")
 edge(p,u,w,.366 if text_size<.25 else .419,.06,c,.016)
 edge(p+v*.043,u,w-.059,.289 if text_size<.25 else .344,.023,INK,.009)
 for a in BOTH:
  for b in BOTH:bolt(p+u*a*(w*.5-.065)+v*.049+Z*b*.109,u,Z,.018,EDGE)
 g("Sign");ev(p+v*.058-Z*(text_size*.38),u,(s,text_size,color))
def lights(p,u,v):
 # Rear mounting pad, cast wall arm and milky lens below the drip edge.
 g("Iron")
 edge(p,u,.139,.178,.055,INK,.014)
 tube(p+v*.025,p+v*.199+Z*.096,.024,IRON,9,True)
 p=p+v*.212+Z*.055
 profile(p,X,Y,[(-.12,.132),(-.104,.149),(-.033,.168),(.026,.139),(.053,.093)],12,1,COAL)
 g("Sign");profile(p,X,Y,[(-.208,.083),(-.191,.121),(-.124,.129)],12,4,HONEY)
 cap(p-Z*.21,-X,Y,.086,12,0,HONEY)
 g("Iron");tube(p-Z*.213-u*.108,p-Z*.211+u*.108,.008,IRON,7)
def sill(p,u,v,w):
 g("Stone")
 edge(p+v*.017,u,w,.112,.221,SAND,.025)
 a=p-v*.109+Z*.098;b=p+v*.134+Z*.064
 plate((a+b)*.5,u,(b-a).normalized(),w-.03,(b-a).length,1,patina(EDGE))
 edge(b-Z*.045,u,w,.035,.019,INK,.006)
def archline(q,u,v,w,h,r,top,d,tint0):
 b=lambda i:q+u*(-.5*w*cos(pi*i/12))+Z*(h+r*sin(pi*i/12))
 g("Brick")
 for j in range(12):
  a=b(j);b2=b(j+1)
  c=a+u*(-.152*cos(pi*j/12))+Z*(.046+.119*sin(pi*j/12))
  e=b2+u*(-.152*cos(pi*(j+1)/12))+Z*(.046+.119*sin(pi*(j+1)/12))
  m=patina(tint0,.15)
  aa=a.lerp(b2,.042);bb=b2.lerp(a,.042);cc=c.lerp(e,.034);ee=e.lerp(c,.034)
  poly([aa,bb,ee,cc],4,m)
  poly([bb,aa,aa-v*d,bb-v*d],4,tint(m,.78))
  poly([cc,ee,ee-v*d,cc-v*d],4,tint(m,.88))
  poly([aa,cc,cc-v*d,aa-v*d],4,m)
  poly([ee,bb,bb-v*d,ee-v*d],4,m)
  # Back the crown with brick up to the continuous spandrel.
  if max(c.z,e.z)<top:
   c=c-v*.005;e=e-v*.005
   poly([c,e,V((e.x,e.y,top)),V((c.x,c.y,top))],4,tint(m,.87))
def frame(q,u,v,w,h,r,depth,material,mode):
 q=q-v*depth
 g("Wood" if mode in ["tea","service"] else "Iron")
 for s in BOTH:edge(q+u*s*(w*.5-.076)+Z*h*.5,u,.079,h,.104,material)
 for f in [0.,.41,1.]:
  edge(q+Z*(.061+f*(h-.089)),u,w-.095,.067,.101,material)
 if mode=="gate" or mode=="panel":
  g("Iron")
  edge(q+Z*h*.51-v*.033,u,w-.199,h-.082,.082,INK,.019)
  for j in range(7):
   a=q+Z*(.105+(h-.21)*(j+.5)/7.)
   edge(a,u,w-.188,(h-.21)/7.-.011,.052,patina(material,.15),.009)
  for s in BOTH:
   pp=q+u*s*(w/2-.132)+Z*h*.5
   span(pp-Z*h*.445,pp+Z*h*.445,.068,INK,.077)
   for k in BOTH:
    g("Iron");bolt(pp+v*.042+Z*k*h*.372,u,Z,.025,RUST)
  return
 # The low double shutter is recessed behind the thickness of the real jamb.
 planks=4 if mode=="tea" else 3
 width=w-.174
 for j in range(planks-1):
  pp=q+u*width*((j+1)/planks-.5)+Z*h*.49
  edge(pp,u,.041,h-.116,.072,material,.005)
 g("Glass")
 for j in range(planks):
  for k,(low,high) in enumerate([(.09,.39),(.455,.94)]):
   pp=q+u*width*((j+.5)/planks-.5)+Z*h*(low+high)*.5-v*.038
   tone=(.52,.43,.266) if ((mode=="tea" and j==0) or (mode=="ticket" and j==planks-1)) and k==0 else GLASS
   plate(pp,u,Z,width/planks-.037,h*(high-low),1,patina(tone,.08))
 if r>.005:
  def a(i):return q+u*(-.5*width*cos(pi*i/8.))+Z*(h+.93*r*sin(pi*i/8.))-v*.048
  for i in range(8):
   poly([q+Z*h-v*.048,a(i+1),a(i)],0,GLASS)
 for side in BOTH:
  if (side<0 and mode=="tea") or (side>0 and mode=="ticket") or mode=="plant":
   g("Wood" if mode=="tea" else "Iron")
   p=q+u*side*w*.394+Z*h*.736+v*.065
   edge(p,u,w*.199,h*.43,.054,material,.005)
   for j in range(5):
    pp=p+Z*(j-2)*h*.066+v*.035
    span(pp-u*w*.086,pp+u*w*.086,.039,patina(material,.27),.068)
def elevations(x,n,w,d,h,usage):
 tea=usage=="tea";plant=usage=="pump"
 p=V((x,n,0)); parapet=.273 if tea else .321
 for k,(u,v,long,dep) in enumerate([(X,-Y,w,d),(Y,X,d,w),(-X,Y,w,d),(-Y,-X,d,w)]):
  o=p+v*dep*.5
  # Three uses have different fenestration, facade construction and roof edge.
  tag="Wood" if tea else "Brick"
  shade=WOOD if tea else PUMP if plant else BRICK
  g("Stone")
  edge(o+Z*.242-v*.105,u,long,.484,.226,INK if tea else SAND,.019)
  edge(o+Z*.523-v*.074,u,long,.129,.19,SAND,.014)
  maxrow= [(.59,2.62 if tea else 2.79)] if not plant else [(.59,3.03),(3.031,4.974)]
  for row,(lo,hi) in enumerate(maxrow):
   bays=([-2.73,0.,2.69] if long>7.6 else [-1.69,1.23]) if not plant else [-3.96,-1.303,1.35,4.10]
   if tea and k in [1,3]:bays=[-2.89,-.94,1.02,2.99]
   cursor=-long*.5
   oldbottom=lo
   for j,u0 in enumerate(bays):
    reserve=tea and k==0 and abs(u0)<.01
    wide=1.72 if tea and k%2 else 2.246 if tea else 1.24 if not plant else 1.49
    mode=("tea" if not reserve else "panel") if tea else "plant" if plant else "ticket"
    if (plant and k==0 and j==2 and row==0) or (k==0 and j==0 and not tea and not plant):
     wide=1.934 if plant else 1.407
     mode="gate"
    rad=.157 if not tea else 0.
    if plant and row==1:rad=.106
    sill_h=(.528 if plant and mode=="gate" else lo+.313+.09*((j+row)%2))
    if tea:sill_h=1.195
    opening_h=min(1.882 if mode=="gate" else 1.144 if tea or not plant else 1.397,hi-sill_h-rad-.241)
    half=wide*.50
    extra=.164 if rad>0 else 0.
    masonry(o,u,v,cursor,u0-half-extra,lo,hi,.51,shade,tag=tag)
    masonry(o,u,v,u0-half-extra,u0+half+extra,lo,sill_h,.49,shade,tag=tag)
    end=sill_h+opening_h+rad+.185 if rad>0 else sill_h+opening_h
    masonry(o,u,v,u0-half-extra,u0+half+extra,end,hi,.48,shade,tag=tag)
    q=o+u*u0+Z*sill_h
    if rad>0:
     archline(q,u,v,wide,opening_h,rad,end,.22,shade)
     for s in BOTH:
      pin=q+u*s*half
      b=pin-v*.293-u*s*.072
      g("Brick")
      vs=[pin,b,b+Z*opening_h,pin+Z*opening_h]
      poly(vs if s<0 else vs[::-1],1,tint(shade,.78))
      edge(pin+u*s*.08+Z*opening_h*.5-v*.119,u,.159,opening_h,.233,shade,.006)
    else:
     g("Wood");span(q-u*half,q+u*half,.087,INK,.137)
    if mode!="gate":sill(q+Z*.013,u,v,wide+.149)
    if not reserve:
     frame(q,u,v,wide,opening_h,rad,.305 if not tea else .181,GREEN if tea else COAL if plant else MALT,mode)
    else:
     # Existing fog device kept in front of a quiet flush backing.
     g("Wood")
     edge(q+Z*opening_h*.50-v*.144,u,wide,opening_h,.241,WOOD,.013)
     for j0 in range(5):
      a=q+u*(j0-2)*wide*.191+Z*opening_h*.50-v*.017
      edge(a,u,.013,opening_h-.06,.011,INK,.003)
    cursor=u0+half+extra
   masonry(o,u,v,cursor,long/2,lo,hi,.48,shade,tag=tag)
  masonry(o,u,v,-long*.5,long*.5,maxrow[-1][1],h-.237,.529,shade,tag=tag)
  for s in BOTH:
   if tea:
    g("Wood");edge(o+u*s*(long*.5-.081)+Z*1.617-v*.047,u,.147,3.109,.17,GREEN,.01)
   else:
    g("Brick")
    for j in range(round((h-.68)/.181)):
     step=(h-.68)/round((h-.68)/.181)
     a=o+u*s*(long*.5-.147)+Z*(.592+(j+.5)*step)-v*.038
     edge(a,u,.23+(.071 if j%2 else 0),step-.009,.139,patina(shade,.13),.01)
  if tea:
   g("Wood")
   for j in range(round(long/.218)):
    step=long/round(long/.218)
    a=o+u*(step*(j+.5)-long*.5)+Z*.825-v*.012
    edge(a,u,step-.012,.499,.042,patina(WOOD,.238),.005)
  g("Stone" if not tea else "Wood")
  edge(o+Z*(h-.19)-v*.069,u,long,.145,.212,GREEN if tea else SAND,.02)
  g("Iron");edge(o+Z*(h-.069)-v*.08,u,long+.02,.132,.16,IRON,.018)
  # Existing playable roof height still plain and flush. Only rain shield
  # side returns and the fascia are articulated.
  for s in BOTH:
   if k in [0,2] and (plant or tea or s==1):
    a=o+u*s*(long*.5-.281)+Z*.28+v*.036
    b=a+Z*(h-.59)
    tube(a,b,.036,INK,9,True)
    tube(b,b+Z*.157+v*.038,.046,IRON,9)
    for u0 in [.33,.64]:
     pp=a.lerp(b,u0)
     tube(pp-Z*.033,pp+Z*.045,.055,EDGE,9,True)
  if (k in [0,3] and tea) or (k in [0,1] and not tea):
   title="渡口茶社" if tea else "北堤水工  ·  泵站" if plant else "售票  ·  港務處"
   plaque(o+Z*(h-.459)+v*.079,u,v,title,min(long*.71,2.56),text_size=.339 if tea else .211)
   lights(o+u*(-long*.5+.315)+Z*(2.25 if tea else 2.47)+v*.01,u,v)
 g("Roof")
 prism(p+Z*(h-.163),w,d,.326,4,IRON)
 rows=round(w/.62)
 for j in range(rows):
  step=w/rows
  a=p+X*(step*(j+.5)-w*.5)+Z*(h+.004)
  plate(a,X,Y,step-.009,d-.132,1,patina(IRON,.211))
  prism(a+X*(.5*step-.008)-Z*.007,.026,d-.143,.026,2,EDGE)
 if plant:
  # Three separate intake louvers interleaved with the iron shutters.
  for j in range(3):
   a=V((x+(j-1)*.869,n-d*.5-.061,4.537))
   u=X;v=-Y
   g("Iron");edge(a,u,.746,.32,.092,INK,.012)
   for m in range(4):edge(a+v*.046+Z*((m-1.5)*.062),u,.62,.027,.038,IRON,.004)
def awning():
 p=V((10.,-7.33,2.642));w=7.61;l=1.64
 u=X;v=V((0,1,.11536)).normalized();normal=u.cross(v)
 g("Roof");prism(p,w,l,.119,0,GREEN,u,v)
 for j in range(15):
  step=w/15.
  a=p+u*(step*(j+.5)-w*.5)+normal*.066
  plate(a,u,v,step-.009,l-.022,0,patina(GREEN,.18))
  span(a+u*step*.49+v*(l/2-.02),a+u*step*.49-v*(l/2-.02),.022,IRON,.016)
 g("Iron")
 for s in [-3.36,-2.12,-.06,2.07,3.41]:
  a=p+u*s+v*(l*.457)-Z*.087
  b=p+u*s-v*(l*.468)-Z*.073
  span(a,b,.074,INK,.078)
  span(a-Z*.39,b,.078,IRON,.066)
  plate(a-Z*.367-Y*.036,X,Z,.171,.258,1,RUST)
 tube(p-u*(w*.5-.035)-v*l*.48,p+u*(w*.5-.035)-v*l*.48,.059,IRON,11,True)
def arch_truss(a,b,z,length,shallow):
 p=V((a,b,z)); u=X
 g("Iron")
 spans=8
 def chord(i,low):
  t=i/spans
  return p+u*((t-.5)*length)-Z*((.143 if low else .03)+shallow*(abs(2*t-1.)**1.6 if low else 0))
 for j in range(spans):
  a0=chord(j,False);b0=chord(j+1,False);c0=chord(j,True);d0=chord(j+1,True)
  span(a0,b0,.111,IRON,.153);span(c0,d0,.084,INK,.152)
  span(a0,d0 if j%2 else c0,.058,IRON,.067)
  span(a0+Y*.049,c0+Y*.049,.023,RUST,.049) if j%2 else None
  for p0 in [c0,a0]:
   plate(p0-Y*.09,X,Z,.103,.146,1,IRON)
   bolt(p0-Y*.098,X,Z,.023,EDGE)
def column(x,y,h):
 p=V((x,y,0))
 g("Stone");prism(p+Z*.192,.313,.313,.379,0,SAND)
 g("Iron")
 profile(p+Z*.35,X,Y,[(0,.145),(.118,.147),(.14,.119),(.19,.128),(h-.525,.098),(h-.453,.124),(h-.401,.139)],12,0,IRON)
 prism(p+Z*(h-.046),.313,.309,.092,1,IRON)
 for s in BOTH:
  for j in BOTH:
   cap(p+X*.103*s+Y*.103*j+Z*.374,X,Y,.022,7,0,RUST)
def shelters():
 # West roof remains 3.85; the new trusses fit beneath its old deck.
 for x in [-13.426,-4.574]:
  for n in [-1.71,9.71]:column(x,n,3.27)
 g("Iron")
 for x in [-13.426,-4.574]:
  a=V((x,-1.71,3.221));b=V((x,9.71,3.221))
  span(a,b,.133,IRON,.16)
  for n in [-1.71,9.71]:
   d=1 if n<1 else -1
   pp=V((x,n,2.911))
   span(pp,pp+Y*d*.449+Z*.301,.074,IRON,.12)
 for n in [-1.71,9.71]:arch_truss(-9.,n,3.239,8.854,.421)
 for j in range(16):
  n=-1.713+.701*j
  a=V((-13.426,n,3.225)); b=V((-4.574,n,3.225))
  g("Wood");span(a,b,.089,WOOD,.169)
 for n in [-1.35,2.53,6.409,9.38]:
  a=V((-4.76,n,3.21));g("Iron");tube(a,a-Z*.144,.016,INK,7)
  g("Sign");profile(a-Z*.151,X,Y,[(-.168,.11),(-.098,.187),(-.041,.209)],14,1,HONEY)
 # Public centre canopy is open, its four existing column bases support a
 # riveted lightweight iron truss rather than the same frame as the houses.
 for x in [-1.25,3.03]:
  for n in [-.47,2.65]:column(x,n,3.226)
 g("Roof")
 p=V((.89,1.09,3.423))
 prism(p,4.827,3.7,.392,3,IRON)
 for j in range(10):
  xx=.89+(j-4.5)*.467
  plate(V((xx,1.09,3.622)),X,Y,.445,3.647,0,patina(IRON,.183))
  prism(V((xx+.222,1.09,3.619)),.021,3.646,.021,1,RUST)
 for n in [-.47,2.65]:
  arch_truss(.89,n,3.182,4.28,.382)
 for x in [-1.25,3.03]:
  g("Iron")
  span(V((x,-.524,3.123)),V((x,2.704,3.123)),.158,IRON,.096)
 for n in [-.816,2.979]:
  f=-Y if n<0 else Y;u=X if n<0 else -X
  plaque(V((.89,n,3.405)),u,f,"七號泊位  ·  FERRY",3.055,INK)
 g("Iron")
 for n in [.143,1.966]:
  a=V((.89,n,3.222))
  tube(a,a-Z*.14,.017,INK,7)
  g("Sign");profile(a-Z*.149,X,Y,[(-.15,.102),(-.092,.153),(-.046,.168)],12,1,HONEY)
def jetty():
 # Same 7.6 x 12m deck, no top-level cross braces or decorative rails
 # masquerading as barriers. All iron below deck or flush with affordance.
 y0=24.; y1=36.; w=7.6
 g("Wood");prism(V((0,30,-.131)),w,12.,.262,0,WOOD)
 for j in range(45):
  dy=12./45
  a=V((0.,y0+dy*(j+.5),.003))
  gap=(.0,.73,-.73)[j%3]
  g("Wood")
  for s in BOTH:
   hh=(w/2-gap*s)*.5
   b=a+X*(gap+s*hh)
   plate(b,X,Y,2*hh-.009,dy-.011,0,patina(WOOD,.245))
  for x in [-3.388,-1.632,1.632,3.388]:
   g("Iron");cap(a+X*x+Z*.001,X,Y,.019,6,1,patina(IRON,.215))
 for s in BOTH:
  x=s*3.656
  g("Iron")
  for h,d in [(-.162,.224),(-.975,.131)]:
   a=V((x,24,h));b=V((x,36,h))
   span(a,b,.182,IRON,d)
   span(a+X*s*.061,b+X*s*.061,.081,RUST,.074)
  for j in range(9):
   n=y0+12*j/9
   a=V((x,n,-.173 if j%2 else -.975)); b=V((x,n+12/9.,-.975 if j%2 else -.173))
   span(a,b,.123,IRON,.142)
   c=a+X*s*.105
   edge(c,Y*s,.215,.237,.019,IRON,.021)
   for z in [-.071,.071]:
    bolt(c+X*s*.018+Z*z,Y*s,Z,.022,EDGE)
  for n in [25.68,34.32]:
   a=V((x,n,-1.772))
   g("Stone");prism(a-Z*.113,.492,.527,2.258,3,SAND)
   prism(a+Z*.621,.581,.61,.243,2,EDGE)
   g("Iron");prism(a+Z*.853,.394,.326,.178,2,IRON)
   span(a+Z*.632, a-X*s*.613+Z*1.589,.119,IRON,.107)
   # Flanged drainage channel and shoe just below the traversable surface.
   tube(a-X*s*.053+Z*1.54,a+X*s*.24+Z*1.19,.069,INK,9,True)
  g("Iron")
  for j in range(8):
   a=V((x-s*.011,24.35+j*1.61,.004))
   plate(a,X,Y,.142,.377,0,patina(EDGE,.09) if j in [0,7] else IRON)
 for n in [24.085,35.915]:
  g("Stone")
  prism(V((0,n,-.416)),7.57,.336,.72,4,EDGE)
  g("Iron");plate(V((0,n,.005)),X,Y,7.52,.137,0,IRON)
def floorworks():
 # Weathered setts split the concourse into cargo margins and a stone
 # central strip. Wall drains follow the low edges; no artificial mirror.
 for lo,hi,min_n,max_n in [(-7.0,5.89,-18.25,-7.29),(-4.46,4.49,3.04,23.98)]:
  g("Stone")
  w=hi-lo;L=max_n-min_n
  nm=round(L/.74);nx=round(w/.91)
  for j in range(nm):
   dn=L/nm
   off=(.206 if j%2 else -.13)
   cuts=[lo]+[lo+i*w/nx+off for i in range(1,nx)]+[hi]
   for i,(x0,x1) in enumerate(zip(cuts,cuts[1:])):
    p=V(((x0+x1)*.5,min_n+dn*(j+.5),.009))
    color=patina((.701,.69,.632) if abs(p.x)<3.6 else (.55,.568,.529),.183)
    plate(p,X,Y,x1-x0-.015,dn-.016,1,color)
 for signed in BOTH:
  x=4.94*signed
  for a,b in [(4.07,22.69),(-16.98,-8.12)]:
   g("Iron")
   c=V((x,(a+b)*.5,.010))
   plate(c,X,Y,.219,b-a,0,INK)
   for y in range(round((b-a)/.13)):
    d=(b-a)/round((b-a)/.13)
    p=V((x,a+d*(y+.5),.012))
    plate(p,X,Y,.214,.048,1,patina(IRON,.245))
elevations(-10.20,5.4,5.9,6.5,3.27,"ticket")
elevations(10.,-2.,8.,9.,3.61,"tea")
elevations(4.,48.,13.28,11.86,5.7,"pump")
awning();shelters();jetty();floorworks()
packs={
 "Brick":(assetroot/"cinema/surfaces","brick_",1.521),
 "Iron":(assetroot/"cinema/surfaces","oxide_",1.493),
 "Roof":(assetroot/"cinema/surfaces","oxide_",1.461),
 "Wood":(assetroot/"v64/harbor","quay_weathered_planks_",1.345),
 "Stone":(assetroot/"materials","concrete_floor_02_",1.21)
}
mods={"Wood":(0.,.653),"Stone":(.0,.672),"Brick":(.0,.83),"Iron":(.46,.53),"Roof":(.519,.583),"Glass":(.21,.342),"Sign":(.0,.60)}
for key,(vs,faces,unused,cols,inds) in groups.items():
 part=key.split("_",1)[1]
 folder,base_name,period=packs.get(part,(None,"",1.0))
 data=[];polygon=[];pigment=[];seen=set();i0=0
 for face in faces:
  pts=[V(vs[j]) for j in face]
  N=(pts[1]-pts[0]).cross(pts[-1]-pts[0])
  ids=tuple(sorted(set(face)))
  if len(face)==len(ids) and ids not in seen and N.length>1e-8:
   seen.add(ids);polygon.append(face)
   N.normalize()
   u=(Z if abs(N.z)<.85 else Y).cross(N).normalized();v=N.cross(u)
   if part=="Wood" and abs(N.z)>.85:u,v=X,Y
   if part=="Wood" and abs(N.z)<=.85:u,v=v,u
   j=math.floor(pts[0].dot(u)/period);k=math.floor(pts[0].dot(v)/period)
   for f,p in enumerate(pts):
    data.append((p.dot(u)/period-j,p.dot(v)/period-k))
    wet=1.-.121*max(0.,1.-abs(p.z)/.65)
    tint0=cols[i0+f]
    pigment.append(tuple(x*wet for x in tint0[:3])+(tint0[3],))
  i0+=len(face)
 mesh=bpy.data.meshes.new(key);mesh.from_pydata(vs,[],polygon)
 uv=mesh.uv_layers.new(name="Materials at metre scale")
 uv.data.foreach_set("uv",list(itertools.chain.from_iterable(data)))
 color=mesh.color_attributes.new(name="Patina",type="BYTE_COLOR",domain="CORNER")
 mesh.color_attributes.active_color=color
 color.data.foreach_set("color",list(itertools.chain.from_iterable(pigment)))
 ma=bpy.data.materials.new(key);ma.use_nodes=True;ma.use_backface_culling=True
 nodes=ma.node_tree.nodes;connect=ma.node_tree.links.new
 bs=nodes.get("Principled BSDF")
 bs.inputs["Metallic"].default_value=mods[part][0]
 bs.inputs["Roughness"].default_value=mods[part][1]
 c=nodes.new("ShaderNodeVertexColor");c.layer_name="Patina"
 connect(c.outputs[0],bs.inputs["Base Color"])
 if folder:
  ts=[]
  for name in ["diff","nor_gl","rough"]:
   fp=folder/(base_name+name+".jpg")
   if not fp.is_file():ts.append(None);continue
   t=nodes.new("ShaderNodeTexImage");t.image=bpy.data.images.load(str(fp),check_existing=True)
   if name!="diff":t.image.colorspace_settings.name="Non-Color"
   t.image.pack();ts.append(t.outputs[0])
  if ts[0]:
   m=nodes.new("ShaderNodeMixRGB");m.inputs[0].default_value=1.;m.blend_type="MULTIPLY"
   connect(c.outputs[0],m.inputs[1]);connect(ts[0],m.inputs[2]);connect(m.outputs[0],bs.inputs["Base Color"])
  if ts[1]:
   n=nodes.new("ShaderNodeNormalMap");n.inputs["Strength"].default_value=.556
   connect(ts[1],n.inputs[1]);connect(n.outputs[0],bs.inputs["Normal"])
  if ts[2]:connect(ts[2],bs.inputs["Roughness"])
 if part=="Sign":bs.inputs["Emission Strength"].default_value=.297;connect(c.outputs[0],bs.inputs["Emission Color"])
 mesh.materials.append(ma)
 if mesh.validate(verbose=True):raise RuntimeError(key)
 mesh.update()
 obj=bpy.data.objects.new(key,mesh);scene.collection.objects.link(obj)
 print("FERRY",key,len(vs),sum(len(f)-2 for f in polygon))
bpy.ops.wm.save_as_mainfile(filepath=str(src.parent/"FerryWorks.blend"),compress=True)
for obj in scene.objects:
 for ma in obj.data.materials:ma.use_nodes=False;ma.diffuse_color=(1,1,1,1)
bpy.ops.export_scene.gltf(filepath=str(target/"FerryWorks.glb"),export_format='GLB',export_animations=False,export_image_format='NONE',export_vertex_color='ACTIVE',export_tangents=True,export_cameras=False,export_lights=False)
