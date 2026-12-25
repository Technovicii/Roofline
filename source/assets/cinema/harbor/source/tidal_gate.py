"""Old Harbour | The King's Weir, custom portal, fixed lift truss & causeways.
Author in Blender 4.3.2. Coordinates east, north, up as used by Quayside.
The skyline lies entirely outside the surveyed interactive rectangle.
W8 and E8 are scoped near-field machinery, gallery and fascia finishes.
Uses the existing project trim atlas and the Blender helpers in its authoring file.
Run from within the source checkout. A detached overlay can specify V7_REAL_BASE.
"""
from pathlib import Path
import os,runpy
home_gate=Path(__file__).resolve().parent
v7_path=Path(os.environ.get("V7_REAL_BASE",home_gate.parents[2]/"v7"/"harbor"/"source"))
orig=runpy.run_path(str(v7_path/"quayside.py"),run_name='coats07')
globals().update({k:v for k,v in orig.items() if not k.startswith("__")})
scene.name='旧港 · 远潮门 | ship canal & foundry'
rng.seed(4157)
VIRON=(.068,.095,.11); SALT=(.745,.683,.584); WET=(.22,.29,.29)
ROSY=(.468,.32,.228); CREAM=(.842,.688,.49)
FELS=(.337,.388,.390); DARK=(.042,.067,.084); PEARL=(.879,.817,.683)
OAK=(.256,.092,.052); OXIDE=(.372,.141,.072); DARKRED=(.249,.102,.067)
FERRO=(.095,.225,.228); ROOF=(.137,.346,.32); UMBER=(.335,.244,.189)
COAL=(.032,.048,.057); SUN=(.923,.517,.149); LEMON=(.906,.728,.404)

def radial_tent(p,start,r,h,c,steps=8):
 # Flared foot, bell-like hip, narrowing crown, lightning vane.
 profile(p,X,Y,[(start-.36,1.06*r),(start+.22,1.06*r),(start+h*.132,r*.78),(start+h*.267,r*.707),(start+h*.80,r*.17),(start+h,r*.055)],steps,5,c,pi/steps)
 for j in range(steps):
  d=rz(tau*j/steps+pi/steps)@X
  a=p+d*r*1.064+Z*(start+.225)
  b=p+d*r*.709+Z*(start+h*.267)
  e=p+d*r*.048+Z*(start+h)
  span(a,b,.06*r,BRONZE);span(b,e,.047*r,BRONZE)
 tube(p+Z*(start+h-.15),p+Z*(start+h+max(1.65,r*.67)),r*.051,BRASS,6,True)
def lancet(p,u,w,h,c,lit=False,step=4,drip=.226,solid=True):
 # A high pointed aperture with twin leaf arrises and dark clerestory glazing.
 f=u.cross(Z)
 r=w*.5; spring=h-.614*w
 if solid:
  plate(p+Z*spring*.5,u,Z,w,spring,9,DARK if not lit else tint(CREAM,.623))
  for s in BOTH:
   for i in range(step):
    a=i/step;b=(i+1)/step
    va=p+u*s*r*(1.-a*a*.764-a*.236)+Z*(spring+.614*w*a)
    vb=p+u*s*r*(1.-b*b*.764-b*.236)+Z*(spring+.614*w*b)
    poly([p+Z*spring,va,vb][::s],4,VIRON if not lit else CREAM)
  if lit:
   for j in (-1,1):
    plate(p+u*j*.223*w+f*.055+Z*spring*.51,u,Z,w*.29,spring*.832,6,tint(LEMON,.829))
 for s in BOTH:
  q=p+u*s*r+f*.11
  span(q,q+Z*spring,drip,c,drip*1.41)
  for i in range(step):
   a=i/step;b=(i+1)/step
   va=p+u*s*r*(1.-a*a*.764-a*.236)+Z*(spring+.614*w*a)+f*.11
   vb=p+u*s*r*(1.-b*b*.764-b*.236)+Z*(spring+.614*w*b)+f*.11
   span(va,vb,drip,c,drip*1.1)
 span(p+f*.121-Z*.082-u*r*1.13,p+f*.121-Z*.082+u*r*1.13,drip*1.18,c,drip*1.311)

def taper(p,w,d,levels,c,t=7):
 for (z1,m1),(z2,m2) in zip(levels,levels[1:]):
  a=[p+X*x*m1+Y*y*m1+Z*z1 for x,y in corners(w*.5,d*.5)]
  b=[p+X*x*m2+Y*y*m2+Z*z2 for x,y in corners(w*.5,d*.5)]
  for k in range(4):poly([a[k],a[(k+1)%4],b[(k+1)%4],b[k]],t,tint(c,.8 if k%2 else 1))
 poly(b,t,c)

def pier(p):
 # Octagonal cut-water pier with groynes and a separate tide-stained toe.
 profile(p,X,Y,[(-3.,19.),(.6,18.9),(1.8,18.7),(2.05,18.2),(3.81,17.61),(4.38,18.),(5.25,18.),(5.96,16.26),(6.,.062)],12,13,WET,pi/12)
 for z,r,h,c in [(.4,19.12,.71,FELS),(4.78,18.23,.69,SALT)]:
  profile(p,X,Y,[(z,r-.19),(z+.08,r),(z+h,r),(z+h+.26,r-.48)],12,7,c,pi/12)
 for j in range(12):
  d=rz(j*tau/12)@X
  tube(p+d*18.65-Z*2.68,p+d*18.62+Z*2.67,.663,VIRON,7,True)

def portal(x,n,kind):
 # 4 tower shafts surround the operating chamber; the arch is an actual void.
 p=V((x,n,0.)); core='C8_'+kind;fine='P8_'+kind;light='L8_'+kind
 group(core);pier(p)
 taper(p,25.,21.8,[(5.4,1.07),(9.,1.016),(18.6,1.)],FELS)
 for y in BOTH:
  wall=p+Y*y*10.97
  for j in range(-2,3):
   lancet(wall+X*4.17*j+Z*6.07,-X*y,2.53,7.74,SALT,False,3,.267)
 for z,d,w,h,c in [(6.,24.3,28.1,.74,STEEL),(14.8,22.9,26.2,1.,SALT),(17.23,23.21,26.83,2.07,VIRON),(18.88,24.71,27.82,.94,CREAM)]:
  prism(p+Z*z,w,d,h,7,c)
 for y in BOTH:
  o=p+Y*(9.67*y)
  taper(o,22.85,6.24,[(19.,1.091),(39.63,1.),(64.35,.962),(75.82,.928)],ROSY,3)
  for z,wd,d,h,c in [(22.15,25.,7.5,1.,CREAM),(36.95,23.7,6.7,.6,SALT),(56.3,22.82,6.87,1.02,CREAM),(65.6,23.9,7.8,1.,FELS),(73.19,23.7,7.32,1.5,CREAM)]:
   prism(o+Z*z,wd,d,h,7,c)
  for s in BOTH:
   a=o+X*s*9.82
   profile(a,X,Y,[(19.,4.12),(22.4,4.12),(24.77,3.38),(55.42,3.01),(57.,3.56),(60.5,3.39),(65.,2.95),(79.,2.945),(80.2,3.45),(83.5,3.21),(87.17,2.676)],8,7,SALT,pi/8)
   profile(a,X,Y,[(82.15,3.292),(83.22,3.245),(83.75,2.832)],8,1,VIRON,pi/8)
   profile(a,X,Y,[(83.77,2.979),(86.672,2.763),(86.979,3.07)],8,9,VIRON,pi/8)
   radial_tent(a,87.,3.448,13.754,FERRO)
   group(fine)
   for z,r in [(23.,4.34),(37.,3.67),(55.56,3.67),(65.6,3.52),(78.4,3.31),(80.,3.58)]:
    profile(a,X,Y,[(z-.31,r-.47),(z,r),(z+.661,r),(z+1.02,r-.37)],8,7,CREAM,pi/8)
   for d in [X*s,Y*y]:
    u=Z.cross(d)
    for z,h,r in [(25.,10.64,3.166),(38.16,14.32,3.10),(58.81,5.914,3.438),(67.35,9.66,2.87)]:
     plate(a+d*r+Z*(z+h*.5),u,Z,1.066,h,9,VIRON)
     for i in BOTH:span(a+d*r+u*i*.63+Z*z,a+d*r+u*i*.63+Z*(z+h-.03),.19,CREAM)
   group(light)
   for d in [X*s,Y*y]:
    plate(a+d*2.825+Z*85.35,Z.cross(d),Z,1.17,1.72,6,SUN)
   group(core)
  f=Y*y;u=Z.cross(f)
  h=o+f*3.484
  group(fine)
  for z,height in [(24.212,11.64),(38.77,15.62),(57.61,7.232),(66.55,5.763)]:
   for j in range(-1,2):
    lancet(h+u*j*4.016+Z*z,u,3.19,height,CREAM,(j+y)%3==0,3,.315)
    if height>8:
     span(h+u*j*4.016+Z*z+f*.2,h+u*j*4.016+Z*(z+height-1.05)+f*.2,.177,BRASS)
     span(h+u*(j*4.016-1.56)+Z*(z+height*.59)+f*.25,h+u*(j*4.016+1.56)+Z*(z+height*.59)+f*.25,.206,BRASS)
  group(core)
 for xx in BOTH:
  # Through portal, lined in stone. Load transfers through the spandrel.
  q=p+X*xx*10.21;u=Y*xx
  for j in range(-7,7):
   a=j;b=j+1
   ha=41.03-.179*a*a;hb=41.03-.179*b*b
   poly([q+u*a+Z*ha,q+u*b+Z*hb,q+u*b+Z*45,q+u*a+Z*45],7,FELS)
   if xx>0:poly([q+u*a+Z*ha-X*xx*20.42,q+u*b+Z*hb-X*xx*20.42,q+u*b+Z*hb,q+u*a+Z*ha],7,DARK)
   span(q+u*a+Z*ha,q+u*b+Z*hb,.66,SALT)
  for j in (-1,1):span(q+u*6.92*j+Z*19,q+u*6.92*j+Z*32.85,.63,SALT)
  for j in range(3):
   span(q+u*6.51+Z*(44.8+j*7.34),q-u*6.51+Z*(52.14+j*7.34),.556,FERRO)
   span(q-u*6.51+Z*(44.8+j*7.34),q+u*6.51+Z*(52.14+j*7.34),.556,FERRO)
  for z in [45.,56.7,64.,66.9,72.91]:span(q+u*6.92+Z*z,q-u*6.92+Z*z,.646,VIRON)
 prism(p+Z*43.31,20.49,13.5,4.53,5,WET)
 prism(p+Z*70.,21.,14.23,6.35,9,FERRO)
 prism(p+Z*79.92,18.76,20.29,15.37,3,OXIDE)
 for z,r,c in [(74.,21.3,SALT),(85.7,20.,FELS),(87.36,21.62,SALT),(88.,22.11,FERRO)]:prism(p+Z*z,r,r,.917,7,c)
 for y in BOTH:
  o=p+Y*(y*10.26)+Z*80.
  u=-X*y
  if kind=="Winder":
   # This bank carries the winding motor house; the other keeps the dial.
   plate(o,u,Z,12.31,10.64,14,VIRON)
   for i in range(-3,4):
    a=o+u*i*1.735+Y*y*.212
    span(a-Z*4.216,a+Z*4.216,.279,BRONZE)
    if i<3:
     for j in (-1,1):
      group(light)
      plate(a+u*.868+Z*j*3.201,u,Z,1.162,1.306,6,tint(LEMON,.37 if j<0 else .69))
      group(core)
   for j in range(-2,3):
    a=o+Z*j*.781+Y*y*.467
    span(a-u*5.636,a+u*5.636,.563,FERRO,.351)
   continue
  cap(o,u,Z,4.65,24,2,GUN)
  profile(o,u,Z,[(0.,4.988),(.634,4.795),(.712,4.236),(.277,4.127)],24,0,BRASS)
  group(light);cap(o+Y*y*.343,u,Z,4.172,24,0,LEMON);group(fine)
  for i in range(12):
   t=i*pi/6;d=u*sin(t)+Z*cos(t)
   span(o+d*3.991+Y*y*.43,o+d*3.16+Y*y*.43,.264,COAL)
  for t,l in [(-1.09,2.55),(.97,3.372)]:span(o+Y*y*.53,o+(u*sin(t)+Z*cos(t))*l+Y*y*.53,.42,VIRON)
  group(core)
 for x in BOTH:
  for i in range(-1,2):lancet(p+X*x*9.45+Y*i*4.183+Z*74.995,Y*x,2.72,9.637,SALT,False,3)
 # stepped copper roof, high signal crown
 taper(p,22.12,22.12,[(88.12,1.),(90.96,.818),(92.874,.77),(101.,.32)],ROOF,5)
 profile(p,X,Y,[(100.25,5.56),(101.171,5.56),(101.52,4.69),(105.2,4.69),(105.99,5.2)],8,9,VIRON,pi/8)
 radial_tent(p,105.86,5.663,12.5,ROOF)
 for j in range(8):
  d=rz(tau*j/8)@X
  span(p+d*4.486+Z*101.12,p+d*4.486+Z*105.64,.417,BRASS)
  group(light)
  plate(p+d*4.411+Z*103.42,Z.cross(d),Z,2.259,2.614,6,SUN)
  group(core)

def lattice(p,q,h,width,count,nm,c,frame=True):
 # Riveted arched Warren truss. Compression chord meets pier capital.
 u=(q-p).normalized();front=u.cross(Z);mid=.5*(p+q)
 group('C8_'+nm)
 span(p,q,width,VIRON,1.516,2)
 span(p+Z*.812,q+Z*.812,width-.71,FELS,.207,8)
 for s in BOTH:
  a=p+front*width*.49*s;b=q+front*width*.49*s
  span(a,b,.87,c,2.17)
  span(a+Z*1.031,b+Z*1.031,.976,CREAM,.182)
  x0=lambda t:a.lerp(b,t/count)
  arch=lambda t:x0(t)-Z*(h*(.307+.693*(1.-t*2./count)**2)+.322)
  for i in range(count):
   span(arch(i),arch(i+1),.816,c,1.01)
   span(x0(i),arch(i),.559,c)
   if i<count/2:span(x0(i),arch(i+1),.485,c)
   else:span(arch(i),x0(i+1),.485,c)
   if i%2==0:
    group('P8_'+nm)
    if s>0:span(arch(i),arch(i)-front*width*.982*s,.847,WET)
    for z in [1.664,2.19]:span(x0(i)+Z*z,x0(i+2)+Z*z,.137,FERRO)
    for j in range(4):span(x0(i+j*.5)+Z*.96,x0(i+j*.5)+Z*2.31,.138,FERRO)
    if frame:
     a1=x0(i)+Z
     span(a1,a1+Z*3.506,.213,FERRO)
     span(a1+Z*3.506,a1+Z*3.742-front*s*1.576,.176,FERRO)
     group('L8_'+nm)
     prism(a1+Z*3.633-front*s*1.494,.711,.792,.513,0,SUN)
    group('C8_'+nm)
  span(x0(count),arch(count),.557,c)

def spans():
 left,right=-144.,18.;n=215.
 portal(left,n,'Belvedere');portal(right,n,'Winder')
 p=V((left+10.,n,68.3));q=V((right-10.,n,68.3))
 lattice(p,q,7.86,10.,20,'Express',FERRO,False)
 # Through-girder maintenance gallery, wind weathering.
 for s in BOTH:
  a=p+Y*4.72*s+Z*1.32;b=q+Y*4.72*s+Z*1.32
  for i in range(20):
   xa=a.lerp(b,i/20.)
   xb=a.lerp(b,(i+1)/20.)
   span(xa,xa+Z*3.42,.45,WET)
   span(xa,xb+Z*3.372,.213,FERRO)
   plate((xa+xb)*.5-Y*.16*s+Z*1.638,-X*s,Z,7.17,3.48,9,STEEL)
  span(a+Z*3.59,b+Z*3.59,.64,FERRO,.71)
 prism((p+q)*.5+Z*5.41,142.,10.86,1.,5,WET)
 # Horizontal lifting floor, ca. 23 m clear over water, hauled by four
 # outboard cable drums. Cables are read against the opening, not a decal.
 a=V((left+11.,n,27.6));b=V((right-11.,n,27.6))
 lattice(a,b,8.,12.,16,'Lift',DARKRED)
 for x,s in [(left,1.),(right,-1.)]:
  for d in BOTH:
   q=V((x+10.1*s,n+5.91*d,63.))
   for i in range(3):
    f=q+X*(.57*i*s)
    span(f,f-Z*35.5,.25,GUN)
   profile(q+Y*d*.145,X,Z,[(-.73,2.64),(.16,2.636),(.19,1.895),(-.77,1.811)],16,1,OXIDE)
   for j in range(6):
    span(q,q+(X*cos(j*pi/3)+Z*sin(j*pi/3))*2.,.29,STEEL)
   span(q+Z*.78,q-X*s*3.76+Z*4.5,.719,FERRO)
   span(q+Z*.78,q+X*s*3.14+Z*4.5,.719,FERRO)
 # Suspension leads dissipate thrust toward anchor houses.
 for x,s,side,gap in [(left,-1.,'Firth',137.),(right,1.,'Lock',36.)]:
  a=V((x+11.36*s,n,19.65));b=a+X*s*gap
  k=18 if s<0 else 8
  lattice(a,b,10.3,12.3,k,'Tow'+side,FERRO)
  for d in BOTH:
   q=a+Y*d*6.231
   peak=q+Z*58.13
   cable=lambda t:q+X*s*gap*t+Z*(1.769+56.36*(1.-t)**1.816)
   for i in range(k):
    x1=cable(i/k);x2=cable((i+1)/k)
    for z in [0,1.383]:span(x1+Z*z,x2+Z*z,.713,FERRO)
    span(x1,x1+Z*1.62,.453,CREAM)
    if i>0:span(x1,q+X*s*gap*i/k,.22,STEEL)
  group('C8_'+side+'Anchor')
  b=b-Z*19.65
  pier(b)
  taper(b,24.,19.1,[(5.,1.23),(12.,1.),(19.5,.898),(22.,.902)],FELS)
  prism(b+Z*22.14,22.3,18.5,.93,7,CREAM)
  for y in BOTH:
   q=b+Y*y*8.456
   for i in BOTH:
    r=q+X*i*9.
    profile(r,X,Y,[(4.8,3.92),(18.91,3.268),(20.73,3.374),(21.63,3.974),(24.19,3.497),(24.476,3.681)],8,7,ROSY)
    radial_tent(r,24.76,4.021,12.691,FERRO)
   for i in range(-1,2):lancet(q+Y*y*1.704+X*i*4.121+Z*6.527,-X*y,3.439,10.72,CREAM,False,3,.29)
  # Enclosed stair turret lands on the quay; machinery hall connects the span.
  start=b+Z*16.1+Y*7.79
  end=b+Z*16.1+Y*46.62+X*14.0*(s>0)
  span(start,end,8.44,WET,5.2)
  for i in BOTH:
   ua=(end-start).normalized()
   tiled((start+end)*.5+i*ua.cross(Z)*4.329+Z*.26,ua*i,Z,(end-start).length-.78,2.371,9,STEEL,7)
  q=b+Y*49.+X*14.0*(s>0)
  prism(q-Z*1.05,32.,28.,4.1,13,FELS)
  prism(q+Z*12.,17.22,13.32,23.22,3,ROSY)
  for i in BOTH:
   for j in range(-1,2):
    lancet(q+X*i*8.69+Y*j*3.86+Z*2.,Y*i,2.51,14.6,SALT)
  for i in BOTH:
   for j in [-1,0,1]:
    lancet(q+Y*i*6.737+X*j*4.583+Z*3.776,-X*i,3.475,9.127,SALT,False,3)
    plate(q+Y*i*6.772+X*j*4.583+Z*20.589,-X*i,Z,3.318,3.419,9,FERRO)
   span(q+Y*i*6.781+Z*18.-X*8.62,q+Y*i*6.781+Z*18.+X*8.62,.612,CREAM)
  taper(q,18.,14.,[(23.55,1.083),(26.7,.647),(30.54,.189)],FERRO,5)
  group('L8_'+side+'Anchor')
  for i in BOTH:prism(b+Z*24.367+X*9.*i-Y*8.11,2.1,1.03,.811,6,SUN)
spans()
if (home_gate/'shore.py').exists():
 exec(compile((home_gate/'shore.py').read_text(),str(home_gate/'shore.py'),'exec'),globals())

if (home_gate/'packets.py').exists():
 exec(compile((home_gate/'packets.py').read_text(),str(home_gate/'packets.py'),'exec'),globals())

exec(compile((home_gate/'frontage.py').read_text(),str(home_gate/'frontage.py'),'exec'),globals())

def export_gate():
 # Identify any volume projecting into the extant airborne playable district.
 for key,(vs,*_) in groups.items():
  if not vs: continue
  if key.startswith(('W8_','E8_')):
   for x,n,z in vs:
    if key=='W8_Grip':
     assert 109.<x<125 and 90.<n<121 and 9.<z<25,(key,x,n,z)
     assert not (110.98<x<114.1 and 112.30<n<113.66 and 19.037<z<21.8),(key,x,n,z)
    else:
     assert -14.1<x<14.2 and -16.83<n<10.27 and 0.0<z<3.40001,(key,x,n,z)
     assert not (8.35<x<11.61 and n< -6.29 and n> -8.26 and .13<z<2.53),(key,x,n,z)
   continue
  assert min(v[1] for v in vs)>192. or max(v[1] for v in vs)<-192. or min(v[0] for v in vs)>210. or max(v[0] for v in vs)<-210.,key
 # Strip internal coplanar caps at the meeting ends of plate girders.
 for key,(vs,fs,uv,cols,idx) in groups.items():
  counts=collections.Counter(tuple(sorted(f)) for f in fs)
  if not any(n>1 for n in counts.values()):continue
  nf=[];nu=[];nc=[];start=0
  for f in fs:
   last=start+len(f)
   if counts[tuple(sorted(f))]==1:
    nf.append(f);nu.extend(uv[start:last]);nc.extend(cols[start:last])
   start=last
  fs[:]=nf;uv[:]=nu;cols[:]=nc
 exec(compile((home_gate/'export_gate.py').read_text(),str(home_gate/'export_gate.py'),'exec'),globals())
export_gate()
