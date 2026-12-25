"""ROOFLINE | V7 beta · The cableworks, the ferry and the light.
Blender 4.3.2: blender -b --factory-startup --python quayside.py
X=east, Y=north, Z=metres. survey.json is an authoring-time survey of fixed
V6.4 harbour volumes; the new GLB never contains gameplay markers or bodies.
The .blend embeds the trim set. In game a single shared ORM material replaces
the GLB placeholder to avoid importing/packing duplicate copies of the maps.
"""
import bpy, json, math, random, itertools, collections
from pathlib import Path
from math import sin, cos, tau, pi, sqrt, atan2, ceil, floor
from mathutils import Vector as V, Matrix as M
here=Path(__file__).resolve().parent
survey=json.loads((here/'survey.json').read_text(encoding="utf-8"))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene=bpy.context.scene
scene.unit_settings.system='METRIC'
scene.name='旧港 | Quayside • east x / north y / up z'
rng=random.Random(1705)
X,Y,Z=(V(v) for v in [(1,0,0),(0,1,0),(0,0,1)])
BOTH=(-1,1)
W=V((0,0,0))
def rz(theta):return M.Rotation(theta,3,'Z')
# Colour values are linear multipliers on the albedo trim, not lightmaps.
GUN=(.122,.163,.179); HULL=(.245,.308,.322); STEEL=(.655,.68,.637)
SALMON=(.82,.203,.081); TANGERINE=(.815,.26,.087); RUSSET=(.51,.127,.046)
CANARY=(.89,.52,.16); BRONZE=(.678,.366,.13); BRASS=(.902,.64,.318)
PAPER=(.96,.933,.862); BONE=(.81,.803,.703); SLATE=(.347,.389,.407)
BLUE=(.157,.348,.404); TEAL=(.126,.326,.316); INDIGO=(.173,.268,.366)
SEAL=(.062,.087,.104); BLACK=(.041,.052,.061); FOG=(.674,.788,.824)
PORTS=(GUN,TEAL,INDIGO,STEEL,SLATE)
def tint(c,m=1.):return tuple(min(1.,max(.001,a*m)) for a in c)
def idnum(label):return int(label.split('_')[1])
def yaw(rot):return atan2(2.*rot[1]*rot[3],1.-2*rot[1]**2)
def corners(w,h):return [(-w,-h),(w,-h),(w,h),(-w,h)]
def grid(category,x,y,step=32):
 return '%s_%02d_%02d'%(category,int(floor(x/step)+12),int(floor(y/step)+12))
def group(name):
 global batch
 batch=groups.setdefault(name, [[], [], [], [], {}])
groups={}
def poly(pts,t,c,uv=None):
 # Weld vertices only *within* one neighbourhood object. Loops keep their
 # own UVs, hard edges and independent colour tints at material boundaries.
 vert,face,tex,col,idx=batch
 pairs=uv or [(0,0),(1,0),(1,1),(0,1)][:len(pts)]
 ring=[]
 for p,(u,v) in zip(pts,pairs):
  key=tuple(round(n,5) for n in p)
  if key not in idx:idx[key]=len(vert);vert.append(key)
  ring.append(idx[key])
 if len(set(ring))!=len(ring):raise ValueError(('degenerate',pts))
 face.append(ring)
 tex.extend([((t%4+.026+.948*u)*.25,(3-t//4+.026+.948*v)*.25) for u,v in pairs])
 col.extend([(*c,1.)]*len(ring))
def plate(p,u,v,w,h,t,c,uv=None):
 p=V(p);a=u*(w*.5);b=v*(h*.5)
 poly([p-a-b,p+a-b,p+a+b,p-a+b],t,c,uv)
def tiled(p,u,v,w,h,t,c,tilesx,tilesy=1,spread=.06):
 a=w/tilesx;b=h/tilesy
 for j in range(tilesy):
  for i in range(tilesx):
   plate(V(p)+u*(a*(i+.5)-w*.5)+v*(b*(j+.5)-h*.5),u,v,a,b,t,tint(c,1.+rng.uniform(-spread,spread)))
def rising(p,u,v,w,h,depth,t,c,bevel=0.,edge=None,back=False):
 # Wall frame extrusion, including reveal returns and rolled face lip.
 p=V(p);d=u.cross(v);edge=edge or c;b=min(w*.42,h*.42,depth*.96,bevel)
 ring=lambda z,o:[p+u*x+v*y+d*z for x,y in corners(w*.5-o,h*.5-o)]
 aa=ring(0.,0.);bb=ring(depth-b,0.)
 for i in range(4):
  j=(i+1)%4
  poly([aa[i],aa[j],bb[j],bb[i]],1,tint(edge,.82))
 if b>0:
  cc=ring(depth,b)
  for i in range(4):
   j=(i+1)%4
   poly([bb[i],bb[j],cc[j],cc[i]],0,tint(edge,1.18))
  bb=cc
 poly(bb,t,c)
 if back:poly(aa[::-1],t,c)
def prism(p,w,d,h,t,c,u=X,v=Y):
 rising(V(p)-u.cross(v)*(h*.5),u,v,w,d,h,t,c,back=True)
def span(a,b,width,c,depth=None,t=1):
 a=V(a);b=V(b);axis=(b-a).normalized()
 u=(Z if abs(axis.z)<.92 else X).cross(axis).normalized()
 v=axis.cross(u).normalized()
 prism((a+b)*.5,width,depth or width,(a-b).length,t,c,u,v)
def profile(p,u,v,sections,count,t,c,phase=0,per=1):
 """Sweep a profile (height, radius). Ascending sections face outward.
 Decreasing radius forms an upward lip. per faces share a trim tile."""
 p=V(p);axis=u.cross(v)
 vectors=[u*cos(tau*i/count+phase)+v*sin(tau*i/count+phase) for i in range(count)]
 for (a,r),(b,s) in zip(sections,sections[1:]):
  for i,x in enumerate(vectors):
   j=(i+1)%count;y=vectors[j]
   l=(i%per)/per;h=l+1./per
   poly([p+x*r+axis*a,p+y*r+axis*a,p+y*s+axis*b,p+x*s+axis*b],t,c,[(l,0),(h,0),(h,1),(l,1)])
def cap(p,u,v,r,k,t,c):
 a=[(cos(tau*i/k),sin(tau*i/k)) for i in range(k)]
 pp=[V(p)+u*(x*r)+v*(y*r) for x,y in a]
 uv=[(.5+.49*x,.5+.49*y) for x,y in a]
 for j in range(1,k-1):poly([pp[0],pp[j],pp[j+1]],t,c,[uv[0],uv[j],uv[j+1]])
def tube(a,b,r,c,k=7,cover=False,t=0):
 a=V(a);b=V(b);d=(b-a).normalized()
 u=(Z if abs(d.z)<.98 else X).cross(d).normalized();v=d.cross(u)
 profile(a,u,v,[(0,r),((b-a).length,r)],k,t,c)
 if cover:cap(b,u,v,r,k,t,c);cap(a,u,-v,r,k,t,c)
def flange(p,u,v,r,s,z,k,c,t=0):
 profile(p,u,v,[(0,r),(z,r),(z,s),(0,s)],k,t,c)
def bolt(p,u,v,r,c,k=6):
 profile(p,u,v,[(0.,r),(.56*r,r)],k,0,tint(c,.73))
 cap(V(p)+u.cross(v)*(.56*r),u,v,r,k,0,c)
def frame(p,u,v,w,h,t,c,rail=.075,depth=.044,brow=.015):
 for s in BOTH:
  rising(p+u*(s*(w-rail)*.5),u,v,rail,h,depth,t,c,brow)
  rising(p+v*(s*(h-rail)*.5),u,v,w-2*rail,rail,depth,t,c,brow)
def wire(a,b,sag,r,c,num=9):
 pts=[V(a).lerp(V(b),t/num)-Z*sag*(4.*t*(num-t)/(num*num)) for t in range(num+1)]
 for a,b in zip(pts,pts[1:]):tube(a,b,r,c,5,False,1)
def walls(x,n,w,d):
 for i in range(4):
  u=rz(i*pi*.5)@X;f=u.cross(Z);a,b=(d,w) if i%2 else (w,d)
  yield i,u,f,V((x,n,0))+f*(b*.5),a

# Six principal survey types plus the fixed forms around the two terminals.
def town():
 for kind in ['Warehouse','Sheath','Dwelling']:
  for code,(x,n,z),(w,d,height),rot in survey[kind]:
   num=idnum(code)
   if kind=='Warehouse':w+=.08;d+=.08;h=height+.4
   elif kind=='Sheath':w+=.07;d+=.07;h=height+.41
   else:h=height+.319
   old=kind=='Warehouse';home=kind=='Dwelling'
   col=(INDIGO,TEAL,RUSSET,BLUE,SLATE)[num%5]
   brick=( (.76,.51,.365), (.61,.395,.233), (.85,.678,.407), (.569,.551,.475) )[num%4]
   main=grid('M7_Houses',x,n,29)
   fine=grid('N7_Sills',x,n,24)
   if abs(x)<16. and abs(n)<12.:main='H7_IslandShops';fine='N7_IslandShops'
   for i,u,f,o,a in walls(x,n,w,d):
    # Local v is always OUT from the wall. Physical silhouettes stay as surveyed.
    tr=lambda q,v,y:o+q*u+f*v+Z*y
    group(main)
    if old:
     jcount=max(2,round(a/2.31));pitch=a/jcount
     zc=h*.559;zh=min(h*.413,1.87);lower=zc-zh*.5;upper=zc+zh*.5
     tiled(tr(0,.012,(lower+.23)*.5),u,Z,a-.075,lower-.22,3,brick,jcount)
     tymp=h-.41-upper
     if tymp>.09:tiled(tr(0,.016,upper+tymp*.5),u,Z,a-.06,tymp,5,tint(col,1.4),jcount)
     for j in range(jcount):
      xx=(j+.5)*pitch-a*.5
      # Recessed glazing. The live iceboxes behind this shop remain untouched.
      if num==56:
       plate(tr(xx,.057,zc),u,Z,.783*pitch,zh-.059,6 if (j+i)%3==1 else 4,tint(PAPER,.61 if (j+i)%3 else .78))
      else:
       plate(tr(xx,.057,zc),u,Z,.783*pitch,zh-.059,6 if (j*3+num+i)%7<2 else 4,tint(PAPER,.72+(num*7+j*3+i)%6*.05))
      for s in BOTH:
       plate(tr(xx+pitch*.45*s,.018,zc),u,Z,.103*pitch,zh,1,tint(col,1.33))
      # Strong sill line with shaped drip guard on the head.
      rising(tr(xx,.052,upper-.019),u,Z,.854*pitch,.097,.054 if (not i%2 and upper>h-1.244 and num!=39) else .095,0,BRONZE)
      if j%2==0 and h>4.15 and i%2:
       rising(tr(xx,.016,lower*.55),u,Z,pitch*.59,.346,.045,14,HULL)
      group(fine)
      # Splayed window reveals: the outer jamb is rolled metal. Old signs
      # are in front at shallow depth; limit proud trim under their plates.
      clearance=.063 if (not i%2 and upper>h-1.244 and num!=39) else .119
      for s in BOTH:
       rising(tr(xx+s*pitch*.412,.04,zc),u,Z,.057*pitch,zh,clearance,0,STEEL,.013,SLATE)
      # Each drip sill returns to the backing wall, so it has a visible underside.
      rising(tr(xx,.054,lower-.032),u,Z,.879*pitch,.091,.13,0,BRASS,.024,HULL)
      if i%2 and tymp>.713:
       # Segmental lintels in the old Port streets, using actual wedge returns.
       sill=tr(xx,.044,upper+.003)
       span(sill-u*pitch*.46+f*.054,sill+u*pitch*.46+f*.054,.133,SLATE,.11)
       points=[tr(xx+pitch*(j*.111-.444),.113,upper+.028+.284*(1.-((j-4)*.25)**2)) for j in range(9)]
       for ri,(aa,bb) in enumerate(zip(points,points[1:])):
        e=(bb-aa).normalized()
        rising((aa+bb)*.5-f*.089,e,f.cross(e),(aa-bb).length*.98,.105,.137,1,BONE if ri in [3,4] else STEEL,.017,HULL)
      if (j+num+i)%4==1 and i%2:
       # Flush louvres over one lower pane, folded towards the frame.
       for k in range(4):
        q=tr(xx-pitch*.202,.065,lower+.144+k*.113)
        v=(Z-f*.512).normalized()
        plate(q+f*.037,u,v,pitch*.323,.126,1,tint(col,1.111))
        span(q-u*pitch*.163+f*.068-Z*.041,q+u*pitch*.163+f*.068-Z*.041,.025,BRONZE)
      if i%2 and j==(num%jcount):
       for s in BOTH:bolt(tr(xx+s*pitch*.328,.098,lower+.097),u,Z,.039,BRONZE)
      group(main)
     # Shaped kick-plate, capped corner posts and an under-fascia.
     rising(tr(0,.005,.315),u,Z,a-.161,.12,.06,1,SEAL)
     rising(tr(0,.024,h-.3),u,Z,a-.035,.114,.068,1,INDIGO,.018)
    elif home:
     cnt=max(3,round((a-1.)/1.85));kw=(a-.99)/cnt;L=2 if h>7.59 else 1
     lh=(h-3.82)/L
     tiled(tr(0,.011,1.61),u,Z,a-.1,2.159,3,tint(brick,1.12),cnt,2)
     for j in range(cnt):
      xx=(j+.5)*kw-(a-.99)*.5
      if (j+i)%3:
       wj=kw-.236
       plate(tr(xx,.035,1.398),u,Z,wj,1.712,12 if j%3 else 9,STEEL if j%3 else PAPER)
       plate(tr(xx,.037,2.441),u,Z,wj,.316,14,SLATE)
       rising(tr(xx,.034,.716),u,Z,wj,.071,.034,0,BRONZE)
      for l in range(L):
       zz=2.925+lh*(l+.5)
       plate(tr(xx,.052,zz),u,Z,kw-.062,lh,6 if (l*4+j*3+num+i)%7<2 else 4,tint(PAPER,.63+(l*2+j+num)%5*.072))
       if not (j+l+i)%4:
        plate(tr(xx,.067,zz-.26*lh),u,Z,kw-.078,lh*.36,12,BONE)
     for l in range(1,L):rising(tr(0,.038,2.926+lh*l),u,Z,a-.844,.174,.112,0,BLUE,.022)
     for k in [-1,1]:
      plate(tr(k*(a*.5-.246),.027,h*.5+1.019),u,Z,.409,h-3.61,5,col)
     rising(tr(0,.018,h-.42),u,Z,a,.256,.076,0,tint(col,1.6),.018)
    else:
     k=max(2,round(a/3.6));levels=max(1,round((h-1.)/3.45));pitch=(a-.91)/k
     # Ribbed aluminium skins / continuous clerestory / granite base.
     tiled(tr(0,.001,(h-.4)*.5),u,Z,a-.027,h-.41,5,tint(col,1.6),k,levels)
     tiled(tr(0,.086,.54),u,Z,a-.13,.93,7,SLATE,k)
     for level in range(levels):
      hh=1.03+(h-1.54)*((level+.5)/levels)
      for j in range(k):
       xx=(a-.91)*((j+.5)/k-.5)
       plate(tr(xx,.067,hh),u,Z,pitch-.118,1.344,9 if (j+i+level+num)%5 else 6,tint(PAPER,.66+.058*((j+3*level)%5)))
       if j==0 or j==k-1:
        rising(tr(xx,.057,hh),u,Z,.056,1.344,.061,0,BRASS)
      # Cleat below the roof lip. Keep the outer flange within 9 cm
      # of the wall to clear an approaching shoulder on mantle.
      rising(tr(0,.049,hh+.809),u,Z,a-.355,.107,.037,0,HULL)
      if level>0:
       for j in range(k):
        if (j+i+num)%3==0:
         rising(tr((a-.91)*((j+.5)/k-.5),.019,hh-1.095),u,Z,pitch*.71,.36,.049,14,GUN)
    # Corner channels are drainage, not giant hanging pipes.
    for s in BOTH:
     rising(tr(s*(a*.5-.102),.012,(h-.338)*.5),u,Z,.186,h-.38,.066,1,BRONZE if home else SLATE)
    group(fine)
    if i%2==0:
     xx=a*.5-.234;zmin=.36
     tube(tr(xx,.095,zmin),tr(xx,.095,h-.239),.063,STEEL,8,True)
     for k in range(max(2,round(h/2.))):
      q=zmin+.18+(h-.94)*k/max(1,round(h/2.)-1)
      tube(tr(xx,.095,q),tr(xx,.095,q+.105),.087,BRONZE if home else HULL,8,True)
     span(tr(xx,.104,.411),tr(xx,.025,.149),.118,GUN)
    if home and i%2==0:
     for j in range(4):
      xx=(a-1.2)*(j/3.-.5)
      tube(tr(xx,.051,3.46),tr(xx,.739,2.869),.025,BRONZE,6,False)
      rising(tr(xx,.046,3.455),u,Z,.137,.213,.092,2,BRASS)

def collar(o,u,f,h,mode=0):
 """Cast stanchion foot and capital. Existing square post remains the core."""
 tr=lambda a,b,c:o+u*a+f*b+Z*c
 plate(tr(0,.172,h*.5),u,Z,.303,h-.28,5,tint(TEAL,1.06))
 rising(tr(0,.144,.281),u,Z,.365,.482,.052,2,GUN)
 rising(tr(0,.142,.528),u,Z,.386,.081,.067,0,BRONZE,.014)
 rising(tr(0,.15,h-.174),u,Z,.377,.243,.066,2,BRONZE)
 if mode:
  for s in BOTH:rising(tr(.117*s,.16,h*.5),u,Z,.034,h-.84,.037,0,BRASS)

def apron_arch(a,b,v,rise,t,g,slats=8):
 """Segmental iron glazing-bar arch supporting the lip, with light spandrels.
 Ends are original post tops. Arch crown is flush underneath the existing lintel."""
 u=(b-a).normalized()
 pts=[a.lerp(b,j/slats)-Z*(.073+rise*(j*2./slats-1.)**2) for j in range(slats+1)]
 for i,(x,y) in enumerate(zip(pts,pts[1:])):
  span(x,y,.087,t,.143)
  if i in (1,2,slats-2,slats-1):
   z=a.lerp(b,i/slats)
   if (z-x).length>.10:span(x,z,.041,g,.053)
   if (z-x).length>.20:bolt(x+v*.067,u,Z,.044,BRASS)
 for x,y in [(a,b),(b,a)]:
  q=x-Z*(rise+.073)
  # Hinged spring plate on the post, no side occlusion of the doorway
  rising(q+v*.154,u,Z,.186,.237,.049,2,BRONZE)
def clock():
 p=V((-9.98,5.482,3.85))
 group('H7_TideClock')
 # Clock gallery and lime-washed flaring base of the signal island.
 profile(p,X,Y,[(.022,1.89),(.289,1.961),(.393,1.961),(.529,1.877)],24,7,SLATE,per=3)
 profile(p,X,Y,[(.537,1.877),(4.491,1.55)],24,7,BONE,per=3)
 for j in [.586,2.104,4.446,6.801]:
  r=1.9-.078*j if j<6 else 1.476
  profile(p,X,Y,[(j-.072,r),(j-.04,r+.074),(j+.037,r+.074),(j+.087,r)],24,0,BRONZE,per=2)
 for i in range(4):
  u=rz(pi*i*.5)@X;f=u.cross(Z)
  for z in [1.347,3.26]:
   o=p+f*(1.94-.078*z)+Z*z
   frame(o-f*.037,u,Z,.499,.893,1,GUN,.065,.081,.013)
   plate(o+f*.015,u,Z,.365,.766,6,FOG)
   rising(o+Z*.135,u,Z,.377,.054,.061,0,BRASS)
  # The original face owns clock digits/arms. Only a stepped surround.
  q=p+f*1.471+Z*5.62
  profile(q,u,Z,[(-.36,1.04),(.013,1.04),(.111,.981),(.111,.906),(.046,.882)],24,0,BRASS,per=3)
  for r in [-1,1]:
   for z in [4.71,6.527]:
    bolt(p+u*(r*.827)+f*1.235+Z*z,u,Z,.052,BRONZE)
 for j in range(12):
  r=rz(j*tau/12)@X
  span(p+r*1.395+Z*6.709,p+r*1.994+Z*7.24,.108,BRONZE,.171)
  span(p+r*1.649+Z*9.894,p+r*.273+Z*11.159,.058,CANARY,.049)
  tube(p+r*1.279+Z*7.598,p+r*1.279+Z*9.889,.028,STEEL,6)
 for z,r,m in [(7.529,1.279,BRASS),(8.765,1.28,GUN),(9.633,1.294,BRASS),(9.927,1.65,BRASS),(11.132,.319,BRASS)]:
  profile(p,X,Y,[(z-.053,r),(z+.053,r)],24,0,m)
 profile(p,X,Y,[(7.566,1.932),(7.63,1.932)],24,0,BRASS)
 for z in [7.815,8.031]:profile(p,X,Y,[(z-.018,1.934),(z+.018,1.934)],24,0,BRONZE)
 group('M7_Arcade')
 # Original ferry kiosk. Open bay underneath, brass ticket-portico arches.
 for y in [-.47,2.65]:
  a=V((-1.245,y,3.217));b=V((3.025,y,3.217))
  apron_arch(a,b,-Y,.546,TEAL,BRONZE,12)
  span(a-Z*.043,b-Z*.043,.104,BRONZE,.287)
 for s in BOTH:
  x=.89+s*2.129
  a=V((x,-.47,3.217));b=V((x,2.65,3.217))
  apron_arch(a,b,X,.472,BRONZE,BRASS,10)
  for i in range(4):
   plate(V((x,-.03+i*.742,3.45))+s*X*.3,Y*s,Z,.688,.309,14,SLATE)
  # Tiny wing emblems each side of original live text
  for j in range(3):
   rising(V((.89+s*2.225,-.797,3.46+.08*j)),X,Z,.287-.053*j,.041,.046,0,BRASS)
 for y in [-.825,2.974]:
  span((.89-2.413,y,3.274),(.89+2.413,y,3.274),.052,BRASS,.128)
 # Port Authority shelters flank the promenade.
 for x in [-13.426,-4.574]:
  apron_arch(V((x,-1.71,3.256)),V((x,9.71,3.256)),X,.604,TEAL,BRONZE,12)
 for n in [-1.711,9.71]:
  apron_arch(V((-13.426,n,3.256)),V((-4.574,n,3.256)),-Y,.729,BRONZE,TEAL,12)
 # Weatherboards and copper flashing on the continuous canopy.
 for q,u,f,o,a in walls(-9.,4.,9.4,12):
  tiled(o+f*.033+Z*3.451,u,Z,a-.057,.245,2,tint(TEAL,1.3),round(a/2.))
  rising(o+Z*3.36,u,Z,a,.074,.094,0,BRONZE)
 # Canvas tensioning loops on tea room awning outer hem.
 for x in [6.31,13.69]:
  tube((x,-6.569,3.189),(x,-8.096,2.586),.024,GUN,7)
  span((x,-6.569,2.269),(x,-7.969,2.548),.067,BRONZE,.042)
 for i in range(9):
  x=6.603+i*.846
  v=V((0,.9934,.1148)).normalized()
  plate(V((x,-7.335,2.756)),X,v,.78,1.562,1,PAPER if i%2 else TANGERINE)
 # Pressed skirts on the existing supply poles beneath the lanterns
 for s in BOTH:
  p=V((s*6.67,-6.70,0.))
  profile(p,X,Y,[(.033,.144),(.25,.144),(.34,.111),(.934,.11),(.996,.089)],12,1,GUN,per=3)
  for z in [.07,.193,.934,3.613,4.98]:
   profile(p,X,Y,[(z,.124),(z+.067,.124)],10,0,BRONZE)
  for i in range(2):
   tube(p-Z*.016+Z*(3.773+.807*i),p+X*s*.84+Z*(3.773+.807*i),.036,BRASS,7,True)
 for c,(x,n,z),(w,d,h),rot in survey['IBeam']:
  if h<2.2 or h>11. or w>.36 or d>.36:continue
  group(grid('N7_CastPosts',x,n,29))
  for i,u,f,o,a in walls(x,n,0,0):
   collar(o+Z*(z-h*.5),u,f,h,abs(x)<14. and abs(n)<9.)

def portlight(o,u,r,detail=True):
 f=u.cross(Z)
 profile(o,u,Z,[(-r*.388,r*1.117),(.06,r*1.116),(.131,r*.979),(.131,r*.902),(.044,r*.821)],16,0,BRONZE,per=2)
 cap(o+f*.068,u,Z,r*.892,16,4,tint(FOG,.497))
 if detail:
  flange(o+f*.077,u,Z,r*.878,r*.796,.049,20,BRASS)
  for j in range(8):
   q=o+(u*cos(tau*j/8.+.214)+Z*sin(tau*j/8.+.214))*r*.952+f*.136
   bolt(q,u,Z,.035,STEEL)
  for s in BOTH:
   span(o-u*.749*r+Z*r*.262*s+f*.101,o+u*.749*r+Z*r*.262*s+f*.101,.031,HULL)
def beacon():
 p=V((117,160,14.2))
 group('H7_SignalMasonry')
 for i,u,f,o,a in walls(117,160,8.6,8.6):
  o=o+Z*14.2
  tiled(o+f*.031+Z*2.69,u,Z,8.28,5.364,7,(.55,.552,.476),5,4)
  tiled(o+f*.045+Z*.405,u,Z,8.28,.81,7,SLATE,5)
  for h,w,c in [(.886,.13,SLATE),(3.484,.065,BRONZE),(5.304,.237,SLATE)]:
   rising(o+Z*h,u,Z,8.314,w,.138,1,c,.027)
  for s in BOTH:
   for j in range(9):
    rising(o+u*s*(4.281 if j%2 else 4.196)+Z*(.309+.607*j),u,Z,.318 if j%2 else .495,.591,.171,10,SLATE if j%2 else HULL,.031)
   portlight(o+f*.115+u*2.88*s+Z*2.5,u,.683,True)
   if i!=0:
    frame(o+f*.039+u*s*1.279+Z*2.519,u,Z,1.36,1.781,1,BRONZE,.09,.092,.019)
    plate(o+f*.055+u*s*1.279+Z*2.519,u,Z,1.25,1.65,6 if i==2 else 12,STEEL)
  if i==0:
   # Grouted stone wicket, blind transom, ribs and curved pair of hood brackets.
   for s in BOTH:
    for j in range(5):
     rising(o+u*s*1.175+Z*(.288+j*.578),u,Z,.27,.564,.207,1,BONE,.018)
    rising(o+u*.55*s+Z*1.416+f*.128,u,Z,1.026,2.724,.043,5,TEAL)
    rising(o+u*s*.411+Z*.667+f*.171,u,Z,.635,1.102,.065,2,BLUE,.028,BRONZE)
    for j in range(3):
     rising(o+u*s*.411+Z*(.486+j*.161)+f*.237,u,Z,.413,.061,.03,14,GUN)
    span(o+f*.205+u*s*1.279+Z*2.347,o+f*1.066+u*s*1.279+Z*2.857,.067,BRONZE,.086)
    tube(o+u*1.311*s+Z*3.505+f*.151,o+u*1.311*s+Z*2.969+f*1.163,.028,STEEL,6,False)
   frame(o+Z*4.23+f*.113,u,Z,6.932,1.334,0,BRASS,.064,.161,.023)
   for x in [-3.21,-1.627,0.,1.627,3.21]:
    rising(o+u*x+Z*5.131,u,Z,.101,.366,.156,1,BRONZE)
   tiled(o+Z*2.989+f*.594,u,-f,3.06,1.386,5,BLUE,2)
 # Red lead and limewash under the original bands & optical glass.
 for j in range(5):
  a=5.48+j*3.76;r=4.917-j*.37
  profile(p,X,Y,[(a+.133,r+.023),(a+3.677,r-.325)],24,1,PAPER if j%2 else SALMON,per=2)
  profile(p,X,Y,[(a+.031,r+.092),(a+.078,r+.112),(a+.179,r+.043)],24,0,BRONZE,per=3)
  for i in range(4):
   u=rz(i*pi*.5)@X;f=u.cross(Z)
   portlight(p+Z*(a+1.88)+f*(r-.041),u,.506,j<2)
   # True masonry window lintels above circular scuttles
   o=p+Z*(a+1.88)+f*(r-.066)
   profile(o,u,Z,[(-.21,.694),(-.066,.678)],16,7,HULL,per=2)
   # Drain down the stairwell side. It never crosses a porthole.
   if i%2==0:
    v=rz(i*pi*.5+.557)@X
    tube(p+Z*a+v*(r+.099),p+Z*(a+3.755)+v*(r-.271),.067,SLATE,7,False)
    for s in [.315,2.68]:
     q=p+Z*(a+s)+v*(r+.098-s*.0984)
     tube(q,q+Z*.089,.092,BRASS,8,False)
 profile(p,X,Y,[(24.185,3.438),(24.47,3.755),(24.919,4.913),(25.048,5.089)],24,1,INDIGO,per=2)
 for k in range(24):
  r=rz(k*tau/24.)@X
  if k%2==0:span(p+r*3.116+Z*23.939,p+r*4.926+Z*25.076,.177,BRONZE,.227)
  span(p+r*3.179+Z*31.137,p+r*.851+Z*33.291,.075,BRONZE,.095)
 for z,r,c in [(25.177,5.092,BRONZE),(25.381,5.086,BRASS),(26.146,4.835,HULL),(26.617,4.835,HULL),(30.585,3.519,BRASS),(31.029,3.486,BRONZE)]:
  profile(p,X,Y,[(z-.04,r),(z+.04,r)],24,0,c,per=2)
 profile(p,X,Y,[(31.149,3.17),(33.317,.784)],18,10,SALMON)
 for i in range(12):
  r=rz(i*tau/12.)@Y
  span(p+r*2.964+Z*29.922,p+r*3.376+Z*30.54,.085,BRASS)
 profile(p,X,Y,[(33.338,.82),(33.703,.636),(34.123,.198)],18,0,BRASS)
 group('M7_IslandSeaWall')
 # The actual plinth, landing and undercroft. No geometry in the gliding lane.
 for i,u,f,o,a in walls(117,156,12.17,21.92):
  tiled(o+Z*5.503+f*.023,u,Z,a-.106,12.761,7,HULL,round(a/2.591),6)
  tiled(o-Z*.662+f*.047,u,Z,a-.107,2.899,13,HULL,round(a/2.266))
  for z in [2.58,6.84,10.688]:rising(o+Z*z,u,Z,a-.034,.307,.11,0,SLATE)
 for i,u,f,o,a in walls(117,155,15.8,28):
  tiled(o+Z*13.844+f*.023,u,Z,a-.561,.402,2,INDIGO,round(a/2.148))
  for j in range(round(a/3.29)):
   x=a*(j+.5)/round(a/3.29)-a*.5
   rising(o+Z*13.647+u*x,u,Z,.255,.553,.135,0,BRONZE,.023)
 for s in BOTH:
  # Existing lower 'catch' platform vertical face; it stays visible as a landing.
  x=117+s*4.516
  rising(V((x,137.003,7.522)),X,Z,.754,6.476,.114,5,RUSSET,.027)
  for z in [5.216,7.979,10.549]:
   prism((x,137.403,z),.958,1.025,.241,1,GUN)
   rising(V((x,136.891,z)),X,Z,.668,.143,.054,11,PAPER)
  span((x,137.4,8.88),(x,140.146,11.32),.26,BRONZE)
  for zz in [13.184,13.64]:
   span((117+4.813*s,140.773,zz),(117+7.022*s,140.773,zz),.081,BRASS)

def main():
 exec(compile((here/"works.py").read_text(encoding="utf-8"),str(here/"works.py"),"exec"),globals())
 exec(compile((here/"fittings.py").read_text(encoding="utf-8"),str(here/"fittings.py"),"exec"),globals())
 ventilation()
 shipping()
 roofworks()
 exec(compile((here/"outerbay.py").read_text(encoding="utf-8"),str(here/"outerbay.py"),"exec"),globals())
 outerbay()
 exec(compile((here/"details.py").read_text(encoding="utf-8"),str(here/"details.py"),"exec"),globals())
 lamps_and_flags()
 waiting()
 island_fit()
 posts()
 terminal()
 derrick()
 town()
 clock()
 beacon()
 exec(compile((here/'ship.py').read_text(encoding="utf-8"),str(here/'ship.py'),'exec'),globals())
if __name__=='__main__':main()
