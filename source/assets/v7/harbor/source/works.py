# Auxiliary authoring functions executed by quayside.py inside Blender.

def terminal():
 """Steamship-era ribs below three existing western slabs. Only the upper
 spandrels are infilled; the wide sightline, running gap and clear height stay open."""
 group('M7_WestTerminal')
 for n,h,w,d,count in [(-77.1,7.5,15,6.2,5),(-89.4,9.04,20,11,7),(-100.56,11.3,16.2,10.9,6)]:
  for side in BOTH:
   f=Y*side;z=h-.55
   k=n+(d*.5-.747)*side
   a=V((-132-(w*.5-.75)*side,k,z))
   b=V((-132+(w*.5-.75)*side,k,z))
   if n>-80:apron_arch(a,b,-f,1.34,TEAL,BRONZE,16)
   elif n>-96:apron_arch(a,b,-f,1.78,BRONZE,TEAL,18)
   for j in range(count):
    # Suspended panels just below girder heel, distinct pane and metal sill.
    p=V((-132+((j+.5)/count-.5)*(w-1.65),n+side*(d*.5-.54),z-.427))
    u=-X*side;wid=(w-1.66)/count-.061
    if n>-80 and side==1:continue
    plate(p,u,Z,wid,.855,9 if j%3 else 6,FOG)
    plate(p-f*.035,-u,Z,wid,.855,9,PAPER)
    frame(p-f*.064,u,Z,wid,.883,1,TEAL,.084,.137)
    if j%2:span(p-Z*.438,p+Z*.352,.048,BRONZE)
   # Coved edge channel follows the old grab edge and doesn't add a shelf.
   p=V((-132,n+side*d*.5,h-.276))
   tiled(p+f*.025,-X*side,Z,w-.47,.295,2,HULL,count)
   rising(p-Z*.184,-X*side,Z,w-.429,.077,.095,0,BRONZE,.012)
  for j in range(count+1):
   x=-132.+(w-1.62)*(j/count-.5)
   # Riveted ceiling hoops are shallow to keep overhead sightlines legible.
   a=V((x,n-d*.5+.372,h-.704));b=V((x,n+d*.5-.372,h-.704))
   span(a,b,.111,TEAL,.144)
   if n>-82:
    for k in range(3):
     xx=(a.lerp(b,(k+.5)/3))-Z*.094
     rising(xx,X,-Y,.091,(d-.92)/3-.19,.048,0,BRASS)
  if n!=-100.56:
   for sx in BOTH:
    for sn in BOTH:
     p=V((-132+sx*(w*.5-.75),n+sn*(d*.5-.75),0))
     for i,u,f,o,_ in walls(p.x,p.y,.422,.422):
      for z in [.732,h-1.79]:
       plate(o+Z*z+f*.016,u,Z,.407,1.093,5,tint(TEAL,1.24))
       rising(o+Z*(z-.479),u,Z,.481,.144,.067,2,BRONZE)
 group('N7_WestLobby')
 for x in [-140.1,-123.9]:
  for s in BOTH:
   # Granite base and clerestory transom; retain inactive ticket windows.
   p=V((x+s*1.6,-90,0));f=X*s;u=Y*s
   tiled(p+Z*.635+f*.016,u,Z,7.929,1.237,7,HULL,5)
   for j in range(4):
    q=p+u*(j-1.5)*1.858
    plate(q+Z*2.187+f*.078,u,Z,1.794,1.559,6 if j in (0,2) else 4,STEEL)
    rising(q+Z*3.533,u,Z,1.793,.448,.052,2,BLUE,.023)
    rising(q+Z*4.961,u,Z,1.753,1.068,.044,9,FOG)
    span(q+Z*4.437+f*.104,q+Z*5.481+f*.104,.041,BRASS)
   for y in [-93.785,-86.215]:
    r=V((x+1.657*s,y,0))
    span(r+Z*.119,r+Z*3.953,.116,BRONZE)
   p=V((x,-90+s*4.,0));f=Y*s;u=-X*s
   tiled(p+Z*1.983+f*.014,u,Z,3.195,3.959,3,(.828,.593,.442),2,3)
   rising(p+Z*2.579,u,Z,2.259,.718,.059,2,TEAL,.021)
   for j in [-.249,.249]:rising(p+Z*(2.579+j)+f*.059,u,Z,2.071,.068,.038,0,BRONZE)
   rising(p+Z*1.56,u,Z,1.951,.839,.093,12,BLUE,.012)
   rising(p+Z*1.139,u,Z,2.062,.066,.145,0,BRASS,.025)
 for x in [-138.6,-125.4]:
  for z in [.336,1.177,5.57]:
   rising(V((x,-74.16,z)),X,Z,.877,.307,.089,2,BRASS,.027)
  for n in [-74.6]:
   rising(V((x-.405,n,3.42)),-Y,Z,.657,3.76,.044,5,BRONZE)
   rising(V((x+.405,n,3.42)),Y,Z,.657,3.76,.044,5,BRONZE)
 # Existing passenger hall to the southeast: deep coffered canopy with no new columns.
 group('M7_CoachBays')
 for n in [-25.29,-38.71]:
  a=V((-56.733,n,5.61));b=V((-43.267,n,5.61))
  apron_arch(a,b,-Y,1.133,TEAL,BRONZE,14)
 for i in range(6):
  x=-55.59+i*2.237
  q=V((x,-29.631,5.536))
  span(q-Y*3.953,q+Y*3.953,.123,BRONZE,.258)
  for j in range(3):
   plate(q-Y*(j-1)*2.214-Z*.039,X,-Y,1.993,2.027,5,HULL)
  for n in [-25.,-39.]:
   s=1 if n>-30 else -1
   plate(V((x,n+.027*s,5.839)),-X*s,Z,1.954,.297,2,TEAL)
 # Cast collars on major additional columns, never blocking the passage under them.
 for code,(x,n,z),(w,d,h),rot in survey['Column']:
  if not (h>3.17 and w<.69 and abs(z-.5*h)<.32):continue
  group(grid('N7_Piers',x,n,46))
  for zz in [.763,h-.518]:
   prism((x,n,zz),w+.073,d+.073,.116,1,BRONZE)
  for xx in BOTH:
   plate(V((x+xx*(w*.5+.014),n,h*.5)),Y*xx,Z,d-.041,h-1.596,5,tint(STEEL,.74))

def wheel(q,u,r,hub=BRONZE):
 f=u.cross(Z)
 cap(q+f*.025,u,Z,r*.96,16,14,GUN)
 flange(q,u,Z,r,r*.78,.127,16,hub)
 for j in range(6):
  v=u*cos(j*pi/3.)+Z*sin(j*pi/3.)
  span(q+f*.065+v*r*.16,q+f*.065+v*r*.812,r*.116,BRASS,r*.12)
 profile(q,u,Z,[(0,r*.327),(.141,r*.327),(.169,r*.266)],12,0,STEEL)
 cap(q+f*.169,u,Z,r*.268,12,1,RUSSET)
 bolt(q+f*.173,u,Z,r*.114,STEEL)
def derrick():
 """Distinct truss flanges, two sheave-head rigs, suspended brake blocks.
 No hard geometry over the ascent spine, in front of the lip or inside the flyout."""
 group('H7_TwinSheaves')
 for side in BOTH:
  x=117+6.45*side
  # Red lead paired sole plates, bright zinc inside the web
  for y in [112.349,113.651]:
   v=Y*(1 if y>113. else -1.);u=-X*(1 if y>113. else -1.)
   for j in range(9):
    z=3.997+3.5*j
    o=V((x,y,z))
    plate(o,u,Z,1.17,3.092,2,SALMON)
    for ss in BOTH:rising(o+u*ss*.547,u,Z,.088,3.11,.079,0,BRASS)
   rising(V((x,y,1.073)),u,Z,1.258,1.801,.123,11,PAPER,.032,GUN)
  # The existing solitary strut now reads as a rolled I-section with twin rails.
  for s in BOTH:
   p=V((x+s*.632,113.,16.208));f=X*s;u=Y*s
   for n in [-.558,.558]:prism(p+u*n+f*.088,.149,.165,32.373,1,RUSSET)
   for j in range(9):
    q=V((x+s*.659,113.,3.948+j*3.5))
    plate(q,u,Z,.968,3.013,5,TANGERINE)
   if s==-side:
    tube((p+f*.17+u*.219)-Z*15.73,(p+f*.17+u*.219)+Z*15.468,.065,STEEL,7)
    for k in range(10):
     q=V((x+s*.817,113.+s*.219,1.078+k*3.294))
     tube(q,q+Z*.111,.11,GUN,8,True)
  for n in (85.,112.93,131.306):
   z=24.672 if n!=112.93 else 30.437
   q=V((x,n,z))
   prism(q,1.193,1.465,1.281,1,GUN)
   for j in BOTH:
    wheel(q+X*j*.618,Y*j,.669 if n!=112.93 else .932)
  for j in BOTH:
   dx=.447*j
   p=V((x+dx,84.,24.339))
   for z,col in [(24.339,GUN),(26.33,RUSSET)]:
    span((x+dx,84.,z),(x+dx,132.,z),.181,col,.101)
   # Cable tracks along truss, split at the central pylon, never crossing the aperture.
   for n in [85.441,131.168]:
    span((x+dx,113.,32.216),(x+dx,n,25.497),.083,BRONZE)
    wire((x+dx,113.,32.113),(x+dx,n,25.249),.913,.033,SEAL,6)
  for j in range(13):
   y=84.037+j*3.99
   span((x-.556,y,24.387),(x+.557,y,24.387),.126,BRONZE)
   span((x-.507,y,26.331),(x+.508,y,26.331),.118,STEEL)
   if j%2==0:
    for xx in BOTH:
     span((x+xx*.447,y,24.345),(x-xx*.447,y,26.334),.104,TANGERINE)
 group('M7_Spreader')
 for side in BOTH:
  x=117+5.7*side
  for q,u,f,o,w in walls(x,85.,1.877,4.6):
   o+=Z*23.449
   tiled(o+f*.041,u,Z,w-.079,1.785,2,HULL,round(w/1.4))
   rising(o+Z*.534,u,Z,w-.092,.204,.058,11,PAPER)
   if q%2==0:rising(o,u,Z,w*.71,.637,.069,14,SEAL,.019)
   for j in BOTH:
    rising(o+u*j*(w*.5-.063),u,Z,.109,1.897,.129,1,BRONZE)
  for k in [91.8,96.7]:
   h=9+(k-90)*.61
   span((x,k,h-.156),(x,94.,h-1.62),.093,GUN)
  # Reinforced concrete legs and red-lead gussets, all below original deck.
  x=117+side*4.52
  for n in [109.41,118.6]:
   for y in BOTH:
    u=X*y;f=u.cross(Z)
    for a,b in [(1.609,7.371),(8.097,13.389),(14.1,17.909)]:
     p=V((x,n,(a+b)*.5))+f*.541
     tiled(p,u,Z,1.002,b-a,2,SALMON,1,2)
     for j in BOTH:rising(p+u*j*.436,u,Z,.116,b-a,.046,0,BRONZE)
  if side<0:continue
  for j in (-4.548,-2.33,0,2.33,4.548):
   for n in (108.403,120.017):
    s=1 if n>115. else -1
    rising(V((117+j,n,18.476)),-X*s,Z,.298,.856,.083,2,HULL)
 for x in [117-6.45,117+6.45]:
  for j in range(5):
   p=V((x,119.737+2.827*j,25.324))
   # triangular stamped junctions in the launch frame
   for s in BOTH:
    u=Y*s;f=X*s
    for z,d in [(24.451,1.),(26.168,-1.)]:
     q=V((x, p.y, z))+f*.097
     poly([q-u*.397,q+u*.397,q+u*.031+Z*.607*d][::int(d)],2,BRONZE)
 group('N7_CleatDetails')
 for side in BOTH:
  x=117+side*5.574;y=119.09;f=-Y
  p=V((x,y-.148,19.886))
  for j in range(8):
   q=V((cos(j*tau/8.+.014),0,sin(j*tau/8.+.014)))
   r=V((cos((j+1)*tau/8.+.014),0,sin((j+1)*tau/8.+.014)))
   a=p+q*.489+f*.037;b=p+r*.489+f*.037
   tube(a,(a+b)*.5+(q+r)*.081,.019,BONE,6);tube((a+b)*.5+(q+r)*.081,b,.019,BONE,6)
  for j in range(4):
   q=p+V((cos(j*pi/2),0,sin(j*pi/2)))*.506+f*.071
   bolt(q,X,Z,.041,BRASS)
  for n in [110.647,119.04]:
   p=V((117.+5.33*side,n,19.194))
   for i in range(16):
    q=p+V((cos(tau*i/16.),sin(tau*i/16.),0))*.228
    tube(q,q+Z*.14,.016,BRONZE,5)
