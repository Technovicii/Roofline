"""The close fitting-out pass: pressed stanchions and pilot-house signal cloth.
No simulation, bodies, anchors or state; cloth deformation lives on the GPU.
"""
def pennant(p,length,height,number,swallow=True):
 # Folded, stitched fabric. The luff is anchored; weight is recoverable from
 # the first slot's UV. No alpha texture and no camera-facing mesh.
 p=V(p)
 warm=number%2==0
 cols=(RUSSET,PAPER,BRASS) if warm else (INDIGO,BONE,TEAL)
 width=12;rows=6
 def at(i,j):
  x=i/width;z=j/rows
  tail=.213*x*x*(1.-abs(z*2.-1.)) if swallow else 0.
  return p+V(((x-tail)*length,
    .141*sin(x*8.3+number*.79)*x+.162*x,
    (z-.5)*height*(1.-(.12 if swallow else .846)*x)-x*x*.064-.082*sin(x*2.715)))
 for i in range(width):
  for j in range(rows):
   pattern=(j in [2,3]) if number%3==0 else (i in [4,5,6]) if number%3==1 else (i//3+j//3)%2==1
   c=cols[2] if i==0 else cols[1] if pattern else cols[0]
   ids=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)]
   poly([at(a,b) for a,b in ids],0,c,[(a/width,b/rows) for a,b in ids])
def lamps_and_flags():
 # Gaff locations correspond to existing static masts, not playable roof edges.
 for k,x in enumerate([-6.67,6.67]):
  group('T7_Island')
  pennant((x+.044,-6.68,5.476 if x<0 else 5.624),.746 if x<0 else 1.566,.457 if x<0 else .698,k+1,x>0)
  group('N7_IslandShops')
  p=V((x,-6.696,5.132))
  tube(p,p+Z*.956,.047,BRONZE,7,True)
  for y in [.146,.814,.912]:tube(p+Z*y,p+Z*(y+.055),.081,BRASS,8,True)
  # Bracket bole underneath each original harbour lantern standard.
  for s in BOTH:
   q=p-Z*1.055+X*s*.119
   profile(q,X,Y,[(0.,.097),(.112,.131),(.127,.093)],8,0,BRONZE)
   tube(q,q-Z*.229-X*s*.051,.04,BRONZE,6)
 group('T7_Island')
 pennant((-9.927,5.481,16.863),2.669,.956,2,True)
 group('T7_Lighthouse')
 pennant((117.116,160.,49.035),3.576,1.205,3,True)
 group('T7_Sheaves')
 for j,x in enumerate([110.55,123.45]):
  pennant((x+.081,113.,34.412),2.929,1.183,j,False)
  group('M7_Spreader')
  tube((x,113.,33.021),(x,113.,35.151),.073,STEEL,7,True)
  group('T7_Sheaves')
def posts():
 # Pressed steel webs and collars on the existing entrance columns.
 for code,(x,n,z),(w,d,h),rot in survey['Column']:
  if not (h>3.17 and w<.69 and abs(z-.5*h)<.32):continue
  if not ((abs(x+132)<27. and -108.<n< -54.) or (abs(x-117)<11. and 46.<n<131.) or abs(x)<81 and abs(n)<64):continue
  group(grid('N7_Piers',x,n,46))
  for side in BOTH:
   u=-X*side
   o=V((x,n+side*d*.5,0))
   # The post still reads as a square column, with a cap and load plate.
   tiled(o+Y*side*.011+Z*(h*.5+.114),u,Z,w-.071,h-1.794,2,TEAL,1,max(1,round(h/2.26)))
   for zz in [.378,h-.485]:
    rising(o+Z*zz,u,Z,w+.039,.308,.052,2,HULL,.018)
    rising(o+Z*(zz+.107),u,Z,w+.051,.046,.072,0,BRONZE,.015)
   for s in BOTH:
    rising(o+Z*(h*.5+.113)+u*s*(w*.5-.047),u,Z,.046,h-1.627,.047,0,STEEL)
    for zz in [.29,h-.528]:
     cap(o+u*s*(w*.5-.077)+Y*side*.069+Z*zz,u,Z,.031,6,0,STEEL)
  if x< -119. and n< -54.:
   for s in BOTH:
    # Corner kick plates wrap around the original post bases.
    q=V((x+s*w*.5,n,.342))
    rising(q,Y*s,Z,d+.063,.253,.055,2,HULL,.021)
    rising(q+Z*(h-.941),Y*s,Z,d+.071,.19,.044,2,STEEL)

def waiting():
 # Curving cast feet on existing timber seats; no new street furniture.
 for code,(x,n,z),(w,d,h),rot in survey['Bench']:
  if abs(w-2.645)>.02 or abs(d-.679)>.01 or abs(z-.309)>.01:continue
  q=rz(yaw(rot));u=q@X;v=q@Y;orig=V((x,n,0))
  group(grid('D7_Fittings',x,n,42))
  for s in BOTH:
   p=orig+u*1.05*s
   rising(p+Z*.019,u,v,.174,.677,.057,2,SLATE,.018)
   # Curved external cheek of the casting. Keep inside existing seat width.
   side=p+u*s*.072
   pts=[(-.263,.085),(-.109,.124),(-.038,.206),(-.032,.322),(.038,.409),(.217,.48),(.283,.60),(.296,.87)]
   vv=[side+v*dd+Z*ht for dd,ht in pts]
   for a,b in zip(vv,vv[1:]):span(a,b,.047,BRONZE,.031)
   prism(p+Z*.423,.211,.61,.069,0,SLATE,u,v)
   for z0 in [.653,.841]:
    plate(p+v*.355+Z*z0,-u,Z,.127,.144,2,BRONZE)
    plate(p+v*.223+Z*z0,u,Z,.116,.133,2,BRONZE)
    for i in [-1,1]:
     a=p+Z*z0+v*(.367 if i>0 else .213)
     cap(a,-u*i,Z,.028,6,0,BRASS)
   for k in [-1,1]:
    plate(orig+u*s*1.211+v*k*.145+Z*.532,u,v,.072,.196,0,BRONZE)
   # Brass edge of the varnished wood along both projecting ends.
   for k in [-1,1]:
    plate(orig+u*s*1.325+v*.29+Z*(.752+.096*k),v*s,Z,.105,.134,2,BRONZE)
  span(orig+u*1.071-v*.25+Z*.374,orig-u*1.071-v*.25+Z*.374,.073,HULL,.084)
 for code,(x,n,z),(w,d,h),rot in survey['Planter']:
  group(grid('D7_Fittings',x,n,42))
  p=V((x,n,0.));r=w/1.74
  profile(p,X,Y,[(.088,r*.733),(.386,r*.894),(.493,r*.936)],12,7,INDIGO,per=3)
  for h,r1 in [(.087,.747),(.477,.959)]:
   profile(p,X,Y,[(h,r*r1),(h+.028,r*r1)],12,0,BRASS)
  # Folded leaves emerge from the surveyed pot and stay close to its body.
  for j in range(17):
   v=rz(j*2.39994)@X
   u=v.cross(Z);base=p+Z*.655+v*r*.166
   height=.189+(.32+.29*sin(j*7.73))*.727
   tip=base+v*(r*(.49+.61*abs(sin(j*3.54))))+Z*height
   mid=base.lerp(tip,.58)+Z*(height*.317)
   for s in BOTH:
    side=mid+u*(s*.076)-Z*.041
    col=(.233,.398,.195) if j%2 else (.467,.496,.238)
    corners=[base,mid,tip,side]
    poly([corners[0],corners[1],corners[3]][::s],1,tint(col,1-.13*s))
    poly([corners[1],corners[2],corners[3]][::s],1,tint(col,1+.13*s))
def island_fit():
 group('N7_IslandShops')
 # Copper cap, jaw clamp and actual rolled ribs on the existing string.
 for k in range(11):
  t=(k+1)/12.
  p=V((-6.68+13.36*t,-6.699,5.12-.56*4*t*(1-t)))
  if k%3==1:
   q=p-Z*.402
   for j in range(9):
    u=rz(j*tau/9)@X
    aa=[q+Z*z+u*r for z,r in [(-.314,.148),(-.231,.23),(-.095,.276),(.093,.276),(.231,.231),(.314,.149)]]
    for a,b in zip(aa,aa[1:]):span(a,b,.012,BRONZE,.019)
   profile(q,X,Y,[(.287,.185),(.369,.106),(.393,.044)],9,0,BRONZE)
   profile(q,X,Y,[(-.439,.044),(-.381,.129),(-.296,.177)],9,0,BRONZE)
  else:
   profile(p,X,Y,[(-.195,.127),(-.177,.124),(-.104,.051),(-.063,.051)],9,0,BRONZE)
 # Return hem on the 13-lane canvas awning. No text or marking overlap.
 for j in range(13):
  x=10.+7.63*((j+.5)/13.-.5)
  u=X;v=Z
  col=PAPER if j%2 else SALMON
  a=V((x,-8.177,2.444))
  plate(a,u,v,.552,.224,1,col)
  edge=[a+u*(-.287+.574*k/6.)-Z*(.104+.043*sin(pi*k/6.)) for k in range(7)]
  for m,n in zip(edge,edge[1:]):span(m,n,.023,BRONZE,.019)
 for q in [(6.67,-6.7),(-6.67,-6.7)]:
  p=V((q[0],q[1],0))
  for h in [1.161,2.748,3.539]:
   profile(p,X,Y,[(h,.107),(h+.047,.127),(h+.096,.105)],9,0,BRASS)
