# Cold-chain appliances and the marine fit-out, built in the Blender file.
def fan(p,u,v,r):
 f=u.cross(v)
 cap(p,u,v,r,20,14,SEAL)
 for i in range(6):
  q=tau*i/6.
  right=u*cos(q)+v*sin(q)
  up=-u*sin(q)+v*cos(q)
  blade=[(r*.173,-r*.013),(r*.811,r*.031),(r*.801,r*.360),(r*.229,r*.218)]
  poly([p+right*x+up*y+f*(.009+y*.049) for x,y in blade],0,HULL)
 for rad in [.472,.711]:
  profile(p,u,v,[(.039,.978*rad*r),(.039,rad*r)],20,0,STEEL)
 flange(p,u,v,r,r*.921,.052,20,STEEL)
 for j in [0,1,2]:
  t=j*pi/3.
  q=u*cos(t)+v*sin(t)
  width=max(r*.016,.014)
  plate(p+f*(.042+.003*j),q,-u*sin(t)+v*cos(t),r*1.883,width,0,FOG)
 bolt(p+f*.041,u,v,.149*r,BRONZE,8)
def ventilation():
 for kind in ['Vent','Airbox','Duct']:
  for code,(x,n,z),(w,d,h),rot in survey[kind]:
   p=V((x,n,z))
   group(grid('N7_Chillers',x,n,35))
   for s in BOTH:
    u=X*s;f=-Y*s
    o=p+f*(d*.5+.009)
    if kind=='Duct':
     # Avoid original striped upper lip and all slide clearance below.
     tiled(o+Z*.106,u,Z,w-.239,.912,5,INDIGO,round(w/1.98))
     for a in [-1,1]:
      rising(o+u*a*(w*.5-.581)+Z*.076,u,Z,.624,.559,.048,14,STEEL)
      rising(o+u*a*(w*.5-.581)-Z*.249,u,Z,.582,.089,.048,0,BRONZE)
     continue
    if kind=='Vent':
     tiled(o,u,Z,w-.034,h-.037,5,BLUE,round(w/1.331))
     for k in range(max(2,round(w/1.311))):
      q=o+u*w*((k+.5)/round(w/1.311)-.5)
      rising(q,u,Z,1.02,.553,.039,14,SLATE,.016,HULL)
     a=p+X*s*(w*.5+.013)
     plate(a,Y*s,Z,d-.05,h-.034,1,SLATE)
     for k in [-1,1]:fan(a+Y*.478*k+X*s*.007,Y*s,Z,.286)
     for a in [-1,1]:
      q=p+X*s*(w*.5-.429)+Y*a*(d*.5-.244)+Z*(h*.5+.014)
      if d>1.71:plate(q,X,Y,.348,.224,2,BRONZE)
    else:
     for j in range(3):
      a=o+Z*(-.368+j*.382)
      plate(a+f*.063,u,Z,w-.244,.202,14,SLATE)
      # lip pressings / folded weather guard
      rising(a+Z*.133,u,Z,w-.276,.055,.101,0,STEEL,.009)
     face=p+X*s*(w*.5+.006)
     plate(face,Y*s,Z,d-.181,h-.173,5,INDIGO)
     rising(face+Y*.326*s,Y*s,Z,1.011,.837,.062,2,SLATE,.019)
     rising(face-Y*.646*s,Y*s,Z,.347,.771,.043,14,GUN)
 for code,(x,n,z),(w,d,h),rot in survey['Cooler']:
  group('M7_EastPressure')
  s=1 if x<144 else -1
  u=Y*s;f=X*s;p=V((x,n,z))
  for j,(a,b) in enumerate([(-1.493,-.863),(-.613,.001),(.241,.853),(1.124,1.223)]):
   profile(p,X,Y,[(a,1.129),(b,1.129)],12,5 if j==2 else 2,HULL if j%2==0 else INDIGO,per=2)
  for q in [-.735,.118,.978]:
   profile(p,X,Y,[(q-.116,1.162),(q+.074,1.162)],12,0,STEEL,per=2)
   profile(p,X,Y,[(q-.069,1.169),(q-.028,1.169)],12,1,BRONZE,per=2)
  # Pipes straddle the old 12-sided barrel. Highest power ring untouched.
  for angle in [.72,2.37]:
   v=f*cos(angle)+u*sin(angle)
   a=p+v*1.155
   tube(a-Z*1.347,a+Z*1.09,.051,BRASS,7,False)
   for zz in [-.916,.696]:tube(a+Z*zz,a+Z*(zz+.119),.073,HULL,7,True)
  q=p+f*1.094-Z*.324
  profile(q,u,Z,[(-.074,.249),(.113,.249),(.137,.227)],16,0,BRONZE)
  cap(q+f*.138,u,Z,.224,16,1,BONE)
  for j in range(8):
   r=u*cos(.189+j*.393)+Z*sin(.189+j*.393)
   t=u*(-sin(.189+j*.393))+Z*cos(.189+j*.393)
   plate(q+f*.144+r*.173,r,t,.047,.015,1,GUN)
  span(q+f*.152,q+f*.152+Z*.117-u*.073,.022,RUSSET)
  bolt(q+f*.167,u,Z,.034,STEEL,7)
  q=p+f*1.091+Z*.576
  rising(q-f*.046,u,Z,.459,.268,.093,11,BONE,.021,GUN)
  tube(p+Z*1.596+u*.379,p+Z*1.596-u*.379,.147,BRONZE,10)
  for offset in [.461,1.863,2.559]:
   q=p+Z*1.555+Y*offset*(1 if n< -104.4 else -1)
   tube(q-Y*.051,q+Y*.051,.183,STEEL,10,True)
def shipping():
 # Corrugated skins don't replace the existing cream/turquoise edge markings.
 for kind in ('Freight','Cargo'):
  for label,(x,y,z),(w,d,h),rot in survey[kind]:
   if h<.701 or min(w,d)<.875:continue
   num=idnum(label)
   if num==60:continue # original ice chest carries a camera-specific finish
   q=rz(yaw(rot));o=V((x,y,z))
   group(grid('N7_Pallet',x,y,32))
   colour={644:INDIGO,654:SALMON,676:BLUE,677:RUSSET,678:INDIGO,679:RUSSET,718:RUSSET,839:SALMON,872:BLUE,1096:RUSSET,1100:INDIGO}.get(num,(TEAL,RUSSET,BLUE,INDIGO)[num%4])
   for s in BOTH:
    u=q@X*s;f=u.cross(Z);p=o+f*(d*.5)
    if kind=='Freight':
     tiled(p+f*.024,u,Z,w-.297,h*.724,5,tint(colour,1.19),max(1,round(w/2.165)))
     for j in BOTH:
      rising(p+u*j*(w*.5-.224)+f*.021-Z*h*.119,u,Z,.165,min(.191,.22*h),.033,2,SLATE)
     p=o+u*(w*.5+.016)
     tiled(p,-f,Z,d-.274,h*.753,5,colour,max(1,round(d/1.98)))
     if d>2.:
      plate(p+u*.077+Z*h*.182-f*(d*.5-.514),-f,Z,.528,.168,11,BONE)
     continue
    # Double-head locking rods pulled against the original outer door posts.
    for j in BOTH:
     k=p+u*j*(w*.25-.054)
     plate(k-f*.012,u,Z,w*.5-.194,h-.477,5,tint(colour,1.183))
     a=p+u*j*w*.247+f*.057
     tube(a-Z*(h*.5-.254),a+Z*(h*.5-.254),.032,STEEL,6)
     for zz in [-h*.311,h*.302]:
      rising(a+Z*zz-f*.051,u,Z,.148,.077,.088,2,BRONZE)
     rising(a+u*j*.167-Z*.153+f*.019,u,Z,.364,.074,.052,0,BRASS)
    span(p-Z*(h*.5-.169),p+Z*(h*.5-.169),.051,GUN)
    p=o+u*(w*.5-.023)
    tiled(p,-f,Z,d-.237,h-.42,5,tint(colour,1.143),max(2,round(d/2.747)))
    for j in BOTH:
     a=p-f*j*(d*.5-.51)+u*.049
     plate(a+Z*(h*.5-.471),-f,Z,.529,.169,11,PAPER)
     plate(a+Z*(h*.5-.681),-f,Z,.53,.128,14,STEEL)
   if kind=='Cargo':
    group(grid('D7_ContainerSeams',x,y,47))
    tiled(o+Z*(h*.5-.016),q@X,q@Y,w-.607,d-.581,5,tint(colour,1.22),max(2,round(w/2.219)),max(2,round(d/2.49)))

def roofworks():
 for category in ['Roof','Deck','Clockhouse','NorthShed','BoardingRoof','WestLookout']:
  for label,(x,n,z),(w,d,h),rot in survey[category]:
   top=z+h*.5
   num=idnum(label)
   if min(w,d)<3.69 or top<2.504 or abs(rot[0])+abs(rot[2])>.001:continue
   q=rz(yaw(rot));u=q@X;v=q@Y
   p=V((x,n,top))
   # Working drain returns inset INSIDE the fixed ledge, never covering chevrons.
   group(grid('D7_Drains',x,n,34))
   if category=='WestLookout' or abs(x-117.)<.1:continue
   for s in BOTH:
    a=p+u*s*(w*.5-.558)+Z*.007
    y0=d*.5-.683
    count=max(2,round((d-1.493)/1.97))
    length=2*y0/count
    for j in range(count):
     o=a+v*((j+.5)*length-y0)
     plate(o,u,v,.34,length-.045,2,HULL)
     plate(o+Z*.005,u,v,.208,length-.198,14,GUN if (j+num)%5 else STEEL)
    # Grounded copper scupper, flush and within the fascia width.
    c=p+u*s*(w*.5+.018)+v*(d*.5-.557)-Z*.196
    plate(c,s*v,Z,.358,.231,2,BRONZE)
   if min(w,d)>6.7:
    # Inspection hatch offset to rear service side. Never a new objective.
    a=p+u*(w*.5-1.629)+v*(-d*.5+1.523)+Z*.007
    plate(a,u,v,1.273,1.064,2,SLATE)
    plate(a+Z*.004,u,v,1.092,.854,15,STEEL)
    for s in BOTH:plate(a+Z*.008+u*s*.433,u,v,.056,.233,0,GUN)
 # Sloped surfaces preserve all luminous run edges and clear lower crossings.
 from mathutils import Quaternion
 for label,(x,n,z),(w,d,h),rot in survey['Ramp']:
  if min(w,d)<2.05 or abs(h-.31)>.01:continue
  a,b,c,r=rot
  q=Quaternion((r,a,-c,b)).to_matrix();u=q@X;v=q@Y;f=q@Z
  if f.z<.70 or f.z>.997:continue
  group(grid('D7_Grip',x,n,39))
  p=V((x,n,z))+f*(h*.5+.005)
  amount=max(3,round(d/.86))
  for s in BOTH:
   for j in range(0,amount,2):
    q=p+u*(w*.5-.498)*s+v*(d*((j+.5)/amount-.5))
    plate(q,v,-u,d/amount*.668,.163,15,STEEL)
    plate(q+f*.007,v,-u,.055,.227,0,BRONZE)
 # Original centre plaza and lighthouse landing. Service-cover assembly,
 # pavers below the primary lift, and clean, parallel grated deck channels.
 for x,n,top,w,d in [(0.,0.,0.,32.,48.),(-132,-82.,0.,17.,42.),(117.,149.647,14.2,12.74,11.47),(117.,114.21,19.,5.11,11.43),(144.,-103.,11.4,11.13,11.41),(117.,61.,0.,11.53,32.)]:
  group(grid('D7_Forecourt',x,n,36))
  p=V((x,n,top))
  for s in BOTH:
   if x==0.:
    # Slab-infill flanking the ferry island; 2.0 m open area on axis.
    for v in [-20,-16,-12,-8,8,12,16,20]:
     a=p+V((2.107*s,v,0.0072))
     for j in range(4):
      q=a+Y*(j-1.5)*.994
      plate(q,X,Y,.179,.963,2,BRONZE)
      plate(q+Z*.003,X,Y,.101,.842,14,GUN)
    for v in [-21.15,15.27]:
     a=V((5.796*s,v,.0071))
     cap(a,X,Y,.526,16,2,SLATE)
     cap(a+Z*.004,X,Y,.393,16,15,HULL)
     for j in range(6):cap(a+Z*.006+rz(j*tau/6)@X*.461,X,Y,.032,6,0,STEEL)
   else:
    u=1.96 if top==19. else w*.5-.744
    a=p+X*(s*u)+Z*.0059
    count=max(2,round((d-.678)/1.48))
    for j in range(count):
     o=a+Y*(d-.756)*((j+.5)/count-.5)
     plate(o,X,Y,.197,(d-.861)/count-.07,2,HULL)
     plate(o+Z*.004,X,Y,.094,(d-.861)/count-.155,14,GUN)
