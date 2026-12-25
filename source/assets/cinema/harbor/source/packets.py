"""Steam packet, pilot and sail rig models; moored outside the playable districts.
A shared set of measured hull sections gives the steamers their sheer & camber.
"""
def hull(p,u,v,nm,l,b,h,c,deck):
 group('P8_'+nm)
 # Transverse cross section: keel, boot stripe, clinker planks, rubbing edge.
 shapes=[(-.5,.17,.051),(-.46,.731,.032),(-.344,.938,.016),(-.198,1.,.016),(.164,1.,.0),(.323,.891,.054),(.412,.69,.099),(.476,.268,.186),(.5,.021,.212)]
 for s in BOTH:
  points=[]
  for i,(x,y,rise) in enumerate(shapes):
   def poi(yaw,amt,z):return p+u*(l*x*yaw)+v*(.5*s*b*y*amt)+Z*(z+h*rise)
   points.append([poi(.928,.671,-h*.49),poi(.972,.867,h*.131),poi(.998,.99,h*.338),poi(1.,1.,h*.927),poi(1.,1.,h),poi(1.,0.,h*1.034)])
  for i,(a,bb) in enumerate(zip(points,points[1:])):
   for j,(t,material) in enumerate([(10,OXIDE),(10,DARKRED),(2,c),(1,CREAM),(8,deck)]):
    poly([a[j],bb[j],bb[j+1],a[j+1]][::-s],t,material)
   if 1<=i<=5:
    span(a[3],bb[3],b*.021,VIRON,b*.019)
    if l>34.:
     for k in range(3):
      g=a[2].lerp(a[3],.624).lerp(bb[2].lerp(bb[3],.624),(k+.5)/3)+v*(b*.011*s)
      cap(g,-u*s,Z,b*.0162,7,1,STEEL)
  for k,end in [(-1,points[0]),(1,points[-1])]:
   a=end
   for j in range(4):
    poly([a[j],a[j]-v*(a[j]-p).dot(v),a[j+1]-v*(a[j+1]-p).dot(v),a[j+1]][::s*k],1,c)
def packet(p,u,tag):
 v=Z.cross(u)
 hull(p,u,v,tag,113.,17.7,10.7,VIRON,FELS)
 group('P8_'+tag)
 # Lifeboat gallery, stepped steering bridge, paired steam funnels.
 for i,(x,w,d,z,h) in enumerate([(-2.,66.,15.8,10.91,3.214),(-2.73,56.,13.21,14.12,3.),(4.69,37.,12.92,17.17,3.161),(18.78,8.,14.41,20.31,3.628)]):
  q=p+u*x+Z*z
  prism(q+Z*h*.5,w,d,h,1,SALT,u,v)
  prism(q+Z*(h-.16),w+.893,d+.821,.338,1,VIRON,u,v)
  for s in BOTH:
   cnt=round(w/3.677)
   for j in range(cnt):
    a=q+v*s*(.5*d+.141)+u*w*((j+.5)/cnt-.5)+Z*h*.591
    plate(a,-s*u,Z,w/cnt*.844,h*.494,9,DARK if i!=0 else HULL)
    if (j+3*i)%7<2:
     group('L8_'+tag);plate(a+v*.062*s,-s*u,Z,w/cnt*.652,h*.341,6,tint(LEMON,.51));group('P8_'+tag)
   tiled(q+u*s*(w*.5+.12)+Z*h*.58,v*s,Z,d*.893,h*.544,9,DARK,4)
 for j in BOTH:
  a=p-u*3.+u*j*7.438+Z*20.
  # Shafts stand on a rectangular coaming, crowned with broad soot black rings.
  prism(a+Z*.684,7.,6.,1.71,1,FELS,u,v)
  profile(a,u,v,[(1.,3.018),(1.669,3.018),(1.89,2.736),(8.7,2.736)],14,1,OXIDE)
  profile(a,u,v,[(8.68,2.791),(9.682,2.791)],14,1,CREAM)
  profile(a,u,v,[(9.641,2.804),(12.783,2.814),(12.78,2.153),(10.87,2.153)],14,10,COAL)
  cap(a+Z*11.,u,v,2.263,14,1,DARK)
  for s in BOTH:
   span(a+v*s*2.711+Z*6.7,a+v*s*6.794+Z*.23,.187,COAL)
 for x,h in [(-36.4,35.67),(33.2,38.67)]:
  q=p+u*x+Z*10.72
  span(q,p+u*x+Z*h,.547,FELS)
  span(p+u*x+Z*(h-4.2)-v*4.,p+u*x+Z*(h-4.2)+v*4.,.289,FELS)
  for s in BOTH:
   a=p+u*x+Z*(h-3.91)+v*s*4.
   span(q+v*s*6.,a,.124,COAL)
   span(q+v*s*6.+u*13.1,a,.136,COAL)
   span(q+v*s*6.-u*11.02,a,.136,COAL)
  group('L8_'+tag);prism(p+u*x+Z*h,.75,.65,.74,6,LEMON);group('P8_'+tag)
 for s in BOTH:
  a=p-u*36.4+v*s*3.98+Z*31.47
  b=p+u*33.2+v*s*3.98+Z*34.47
  wire(a,b,1.432,.076,COAL,8)
  for j in range(4):
   q=p+v*s*7.967+u*(j*9.07-19.04)+Z*15.063
   prism(q,7.8,1.615,1.302,2,OXIDE,u,v)
   prism(q+Z*.749,7.533,1.724,.514,1,SALT,u,v)
   for k in BOTH:span(q+u*k*2.541,q+u*k*2.541+Z*2.861-v*s*1.849,.236,FELS)

def tender(p,u,tag):
 # An open afterdeck for a mounted cable reel, with a separate, forward
 # wheelhouse and a short offset stack. Not a clone of the passenger liner.
 v=Z.cross(u)
 hull(p,u,v,tag,76.,17.69,7.53,DARKRED,FELS)
 group('P8_'+tag)
 for a,b,c,d,e in [(5.2,29.,14.7,7.62,4.71),(9.5,18.,11.43,12.34,3.6),(13.3,9.,12.32,15.91,4.758)]:
  q=p+u*a+Z*d
  prism(q+Z*e*.5,b,c,e,1,CREAM,u,v)
  prism(q+Z*(e-.132),b+.612,c+.731,.384,1,FERRO,u,v)
  for s in BOTH:
   tiled(q+v*s*(c*.5+.034)+Z*e*.573,-u*s,Z,b*.895,e*.541,9,VIRON,max(1,round(b/4)))
   tiled(q+u*s*(b*.5+.053)+Z*e*.567,v*s,Z,c*.877,e*.572,9,VIRON,4)
   group('L8_'+tag)
   for j in [-1,1]:
    plate(q+v*s*(c*.5+.122)+Z*e*.57+u*j*b*.253,-u*s,Z,b*.184,e*.33,6,tint(LEMON,.56))
   group('P8_'+tag)
 a=p-u*4.79+Z*12.14
 profile(a,u,v,[(0.,2.178),(6.372,2.298)],11,2,OXIDE)
 profile(a,u,v,[(6.172,2.31),(9.718,2.31),(9.72,1.735),(8.51,1.735)],11,10,DARK)
 for j in BOTH:
  a=p+u*14.+Z*20.71+v*j*5.436
  span(a,a-u*6.33+Z*6.4,.507,FERRO)
  span(a-u*6.33+Z*6.4,a-u*11.2,.452,WET)
 o=p-u*19.+Z*13.9
 profile(o,-u,Z,[(-4.62,4.91),(4.62,4.91)],14,5,BRONZE)
 for j in BOTH:
  a=o+v*j*4.89
  cap(a,-u*j,Z,5.326,14,1,VIRON)
  for k in range(8):
   span(a+v*j*.157,a+v*j*.157+(u*sin(k*pi/4)+Z*cos(k*pi/4))*4.849,.338,OXIDE)
  span(a+v*j*.291,a+v*j*.291-Z*6.2,1.28,STEEL)
  a=p+u*22.+v*j*4.66+Z*7.68
  span(a,a+Z*16.31,.436,FERRO)
  span(a+Z*16.31,a+u*10.632,.14,DARK)
  span(a+Z*16.31,a-u*11.+Z*13.15,.14,DARK)
  span(a+Z*14.527-v*1.73,a+Z*14.527+v*1.73,.251,WET)
  group("L8_"+tag);prism(a+Z*16.55,.83,.82,.92,6,SUN);group("P8_"+tag)

def sailboat(p,u,tag,ht,c):
 v=Z.cross(u)
 hull(p,u,v,tag,ht*.912,ht*.248,ht*.109,c,ROSY)
 group('P8_'+tag)
 a=p+u*ht*.055+Z*ht*.098;b=p+u*ht*.055+Z*ht
 span(a,b,.006*ht,BRONZE)
 for s in BOTH:
  span(p+u*s*ht*.395+Z*ht*.118,b,.003*ht,BLACK)
  # Sail panels follow a shallow belly curve and billow on their luff.
  d=p+u*ht*.055+Z*(ht*(.182 if s<0 else .15))
  if s<0:span(d,d+u*s*.451*ht,.009*ht,BRONZE)
  def xyz(j,k):
   t=j/7.;r=k/5.
   xvis=s*ht*(1.-t)*(.455 if s<0 else .292)*(r*.98+.02)
   yvis=ht*(1.-t)*(.103*sin(r*pi*.601)+.027*sin(r*pi))
   return d+u*xvis+v*yvis+Z*ht*(.77 if s<0 else .681)*t
  for j in range(7):
   for k in range(5):
    ring=[xyz(j,k),xyz(j,k+1),xyz(j+1,k+1)]
    if j<6:ring.append(xyz(j+1,k))
    col=c if s<0 and j==2 else tint(PEARL,.906+.072*sin(k*2.+j*2.6))
    poly(ring,1,col)
    poly([z-v*.021 for z in reversed(ring)],1,col)
 group('L8_'+tag)
 prism(b,.46,.46,.59,6,LEMON)

packet(V((245.,207.,-2.1)),X,"CapeSwan")
tender(V((198.,-241.,-2.1)),-X,"TideRunner")
for j,(x,n,t,h,c) in enumerate([(-162.,-199.,.15,26.,FERRO),(-279.,-149.,.98,24.,DARKRED),(-224.,-168.,1.52,41.,OXIDE),(139.,-212.,.49,26.,ROOF),(237.,-189.,-.45,31.,FERRO),(112.,289.,.128,23.,WET),(-33.,347.,1.71,37.,OXIDE),(-222.,-21.,1.68,22.,DARKRED)]):
 sailboat(V((x,n,-2.1)),rz(t)@X,'Peninsula'+str(j),h,c)
