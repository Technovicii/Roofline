"""Ferry forecourt in metres / near rather than across-water details.
Inventory data is read back from the V7 archive; preserve sight lines at
the tea-house south face and along the central catwalk at Crane 02.
"""
METAL=(.083,.143,.151); JADE=(.117,.294,.265); SATIN=(.345,.326,.292)
LAMP=(.772,.601,.335); CHINA=(.922,.887,.765); RED=(.543,.15,.054)
def escutcheon(p,u,v,r,detail=True):
 f=u.cross(v)
 profile(p,u,v,[(.0,r*.9),(.009,r),(.027,r),(.042,r*.861),(.043,r*.678),(.027,r*.624)],14,0,BRASS)
 cap(p+f*.031,u,v,r*.671,14,1,METAL)
 if detail:
  for s in BOTH:
   span(p+f*.042+u*s*r*.73,p+f*.042+v*s*r*.73,.014,BRONZE)
  cap(p+f*.063,u,v,r*.23,8,0,BRONZE)
def waterline(q,r,c=JADE):
 # Turned ceramic tea caddy. Coated lid, neck, rim band and foot.
 profile(q,X,Y,[(0.,r*.71),(.012,r*.811),(.019,r*.937),(r*1.937,r),(r*2.123,r*.713),(r*2.352,r*.732)],11,1,c)
 profile(q,X,Y,[(r*2.187,r*.911),(r*2.632,r*.902),(r*2.64,r*.021)],11,0,BRONZE)
 for d in (.388,1.614):profile(q,X,Y,[(r*d,r*1.019),(r*(d+.11),r*1.019)],11,1,CREAM)
def clasp(p,u,v,w,h,c):
 f=u.cross(v)
 rising(p,u,v,w,h,.019,2,c,.007)
 for j in BOTH:
  bolt(p+u*j*w*.371+f*.019,u,v,min(.018,w*.127),STEEL)
def teapot(p,u,r):
 v=Z.cross(u)
 profile(p,X,Y,[(.0,r*.624),(.161*r,r*.591),(.47*r,r*.849),(.84*r,r),(1.17*r,r*.944),(1.48*r,r*.726),(1.58*r,r*.641)],12,1,CHINA)
 profile(p,X,Y,[(1.58*r,.65*r),(1.7*r,.734*r),(1.966*r,.336*r),(2.027*r,.349*r),(2.16*r,.167*r)],12,1,JADE)
 cap(p+Z*(2.168*r),X,Y,r*.17,9,0,BRONZE)
 # Woven handle and lifting spout.
 points=[p+u*r*(.63+.935*cos(k*pi/9.))+Z*r*1.123+Z*r*(.656*sin(k*pi/9.)+.90) for k in range(1,9)]
 points[0]=p+u*r*.763+Z*r*1.29
 points[-1]=p-u*r*.763+Z*r*1.29
 for a,b in zip(points,points[1:]):tube(a,b,.112*r,BRONZE,6)
 a=p+u*r*.854+Z*r*.741
 b=a+u*r*.43+Z*r*.208
 tube(a,b,r*.334,CHINA)
 tube(b,b+u*r*.419+Z*r*.527,r*.232,CHINA,8,True)
def crockery(a,u,f,count=3):
 # Small porcelain set on a bronze tray, mounted on the original shallow sill.
 q=a+f*.168-Z*.013
 rising(q,u,-f,.629,.129,.013,1,METAL,.004)
 teapot(q-u*.174+Z*.014,u,.055)
 for j in range(count):
  p=q+u*(j*.099+.031)+Z*.014
  profile(p,X,Y,[(0.,.018),(.015,.027),(.059,.038),(.062,.03),(.032,.022)],9,1,CHINA)
  cap(p+Z*.051,X,Y,.031,9,1,OXIDE)
def tea_front():
 # Existing east-facing parcel counter, opposite the west-facing tea shop.
 for x,n,w,d,h,tea in [(10.,-2.,8.,9.,3.61,True),(-10.2,5.4,5.9,6.5,3.27,False)]:
  tag='W8_Tea' if tea else 'W8_Counter'
  group(tag)
  for i,u,f,o,a in walls(x,n,w,d):
   if i not in ([3,2] if tea else [1,0]):continue
   count=max(2,round(a/2.31));pitch=a/count
   zh=min(1.87,.413*h);lower=h*.559-zh*.5;upper=lower+zh
   # Header, weep slots, sheltered rain lip and copper drip tube.
   if i%2:
    span(o+f*.158-u*(a*.5-.087)+Z*(upper+.159),o+f*.158+u*(a*.5-.087)+Z*(upper+.159),.084,METAL,.039)
    tube(o+f*.183-u*(a*.5-.073)+Z*(upper+.101),o+f*.183+u*(a*.5-.073)+Z*(upper+.101),.024,BRONZE,8,True)
   for j in range(count):
    xx=(j+.5)*pitch-a*.5
    q=o+u*xx+Z*lower
    # Powdercoated jamb cover and a returned yellow metal lip.
    for s in BOTH:
     y=q+u*s*pitch*.353
     rising(y+f*.111+Z*zh*.491,u,Z,.049,zh-.022,.059,1,METAL,.011,BRONZE)
     rising(y+f*.176+Z*zh*.491,u,Z,.012,zh-.041,.009,0,BRASS)
     t=y+f*.133-Z*.113+u*s*.08
     span(t-Z*.148,t+f*.048+Z*.074,.064,METAL,.034)
     clasp(t-Z*.118,u,Z,.116,.14,BRONZE)
    # Distinct clerestories: two panes above, side pivot and catches below.
    if i%2:
     points=[-.224,.224] if (j%2 or not tea) else [-.177,.177]
     sill=zh*(.679 if j%2 else .728)
     rising(q+f*.133+Z*sill,u,Z,pitch*.731,.058,.042,1,METAL,.009)
     rising(q+f*.119+Z*zh*.343,u,Z,.052,zh*.68,.067,1,BRONZE,.013)
     for t in points:
      x1=q+u*t*pitch+Z*(zh*.5+sill*.5)+f*.121
      rising(x1,u,Z,.033,zh-sill-.02,.059,0,BRONZE,.009)
     # Bronze pendant pivots hold the upper panes.
     for s in BOTH:
      pos=q+u*s*pitch*.282+Z*(sill-.071)+f*.166
      clasp(pos,u,Z,.109,.146,SATIN)
      tube(pos+f*.037+Z*.031,pos+f*.037-Z*.057,.012,BRASS,7,True)
     if (j+int(tea))%3==0:
      # Timber transom blinds on the shaded bay, showing actual thickness.
      for k in range(5):
       v=(Z-f*.347).normalized()
       p=q+Z*(sill+.059+k*.068)+f*.144+u*pitch*.245
       if sill+.136+k*.068<zh:plate(p,u,v,.177*pitch,.051,1,tint(CREAM,.74+.061*(k%2)))
    # Back of a mechanical parcel slide, or a tea service window.
    if i%2:
     p=q+f*.081-Z*.059
     rising(p,u,Z,pitch*.729,.091,.154,0,BRONZE,.013)
     if tea:
      if j in [1,3]:crockery(q-u*.259,u,f,3)
      elif j!=2:
       for k in range(5):
        y=q+u*(.131*k-.317)-Z*.013+f*.164
        r=.039 if k%2 else .056
        waterline(y,r,[OXIDE,JADE,CHINA,WET,DARKRED][k])
        plate(y+Z*r+f*(r+.003),u,Z,r*.781,r*.98,1,CREAM)
      if j==2:
       p=q+f*.091+Z*.269
       rising(p,u,Z,1.12,.422,.069,2,JADE,.012)
       frame(p+f*.067,u,Z,1.131,.43,0,BRONZE,.027,.021,.005)
       escutcheon(p+f*.09-u*.401,u,Z,.134)
       for k in range(6):
        tube(p+u*(.115*k-.133)+Z*.122+f*.094,p+u*(.115*k-.133)-Z*.121+f*.094,.011,BRASS,6)
     else:
      p=q+f*.119+Z*.163
      if j==0:
       for k in range(3):
        r=p+u*(k-1)*.312
        rising(r,u,Z,.287,.284,.068,1,JADE if k==1 else DARKRED,.017)
        rising(r+f*.071+Z*.029,u,Z,.196,.047,.028,1,COAL,.009)
        plate(r+f*.072-Z*.075,u,Z,.113,.039,2,CREAM)
      elif j==1:
       for k in range(5):plate(p+f*.021+u*(k-2)*.157,u,Z,.13,.25,1,tint(CHINA,.59+k*.065))
      else:escutcheon(p+f*.064,u,Z,.122)
    # Air inlet and casting on the solid lower dado, not a new interaction.
    if j%2==0 and i%2:
     p=o+u*(xx+.083)+Z*.687+f*.077
     rising(p,u,Z,.751,.319,.049,14,METAL,.009)
     frame(p+f*.047,u,Z,.782,.358,0,BRONZE,.043,.042,.006)
     for k in range(4):
      rose=p+f*.093+Z*(.094-.063*k)
      span(rose-u*.301,rose+u*.301,.04,STEEL,.028)
def arch(q,u,length,bow,tag,shade):
 # Segmental cast-iron truss under a verified ceiling datum.
 f=u.cross(Z)
 group(tag)
 span(q-u*length*.5,q+u*length*.5,.166,shade,.114)
 span(q-u*length*.5-Z*.069,q+u*length*.5-Z*.069,.178,BRONZE,.027)
 def at(j):return q+u*(length*j/20.)-Z*(.163+bow*(j*.1)**4)
 for j in range(-10,10):
  a,b=at(j),at(j+1)
  span(a,b,.114,shade,.076)
  span(a-Z*.051,b-Z*.051,.143,BRONZE,.025)
  if abs(j)>=6 and abs(j)<10 and j%2==0:
   span(a+Z*.021,q+u*length*j/20.,.065,JADE,.067)
   d=1 if j>0 else -1
   k=a.lerp(q+u*length*j/20.,.5)+f*.059
   escutcheon(k,u,Z,.066,False)
  if abs(j)>=7 and abs(j)<10:
   x=1 if j>=0 else -1
   span(a+Z*.04,q+u*length*(j+x)/20.,.042,METAL,.033)
 for j in BOTH:
  p=q+u*j*length*.455-Z*.053
  clasp(p+f*.081,u,Z,.242,.159,BRONZE)
def lamp(q,u,v,nm):
 group(nm)
 # Pendant clamshell with bronze retaining cage, anchored on the ceiling.
 profile(q,X,Y,[(-.231,.297),(-.196,.313),(-.166,.284),(-.122,.279),(-.097,.162),(.073,.134)],12,1,METAL)
 profile(q,X,Y,[(-.237,.305),(-.213,.322),(-.191,.296)],12,0,BRASS)
 for j in range(8):
  d=rz(j*pi*.25)@X
  span(q+d*.293-Z*.21,q+d*.177-Z*.341,.014,BRONZE)
  span(q+d*.188-Z*.337,q-Z*.389,.011,BRONZE)
 group("E8_Gallery")
 profile(q,X,Y,[(-.363,.104),(-.315,.168),(-.229,.269)],12,6,tint(LAMP,.84))
 cap(q-Z*.362,X,-Y,.112,12,6,LAMP)
 group(nm)
def canopies():
 for x,n,w,d,t,nm in [(.89,1.09,4.28,3.12,3.226,'W8_Ribbon'),(-9.,4.,8.86,11.42,3.27,'W8_Gallery')]:
  group(nm)
  p=V((x,n,t-.07))
  for u,l,f,j in [(X,w,-Y,d),(Y,d,X,w),(-X,w,Y,d),(-Y,d,-X,w)]:
   q=p+f*j*.5
   arch(q,u,l,.409 if nm=='W8_Ribbon' else .462,nm,METAL)
   for s in BOTH:
    a=q+u*s*l*.5
    # Faceted copper capital and pressed pier block.
    for h,width,depth,c in [(-.11,.456,.108,JADE),(-.204,.421,.076,BRONZE),(-.345,.381,.192,METAL),(-.468,.412,.045,BRONZE)]:
     rising(a+f*(width*.5-.052)+Z*h,u,Z,width,depth,.057,1,c,.012)
    if f==X or f==-Y:
     a=q+u*s*(l*.5-.167)
     for k in [.282,.721,1.245]:
      b=a-Z*k+f*.18
      bolt(b,u,Z,.024,BRASS)
   # Routed copper supply duct just behind the lower flange.
   if nm=='W8_Ribbon' or f==X:
    tube(q-u*(l*.5-.225)-f*.127-Z*.031,q+u*(l*.5-.225)-f*.127-Z*.031,.031,BRONZE,7)
  # Coarse parallel ceiling blades, backed by original stone.
  for j in range(int(d/.57)):
   l=w-.183 if n<2 or j<5 else 2.561
   a=p+Y*(d*((j+.5)/int(d/.57)-.5))+X*(.5*w-l*.5-.119)
   span(a-X*l*.5,a+X*l*.5,.069,JADE,.124)
   span(a-Z*.072-X*l*.5,a-Z*.072+X*l*.5,.087,BRONZE,.034)
  if nm=='W8_Ribbon':lamp(p,X,Y,nm)
  else:
   for k in [-3.672,.62,3.921]:lamp(p+Y*k+X*3.,X,Y,nm)
def grip():
 # Deck plating. The lip and central sling paint belong to the playable deck;
 # all new elements stay within 25 mm of solid tops and out of the air lane.
 group("W8_Grip")
 for s in BOTH:
  for j in range(5):
   n=109.536+2.132*j
   q=V((117.+s*1.386,n,19.006))
   for k in BOTH:
    plate(q+X*k*.273,X,Y,.519,1.999,15,tint(STEEL,.723+.085*sin(5.*j+k)))
   for k in range(6):
    a=q+Y*(k*.311-.778)
    for d in BOTH:cap(a+X*d*.445+Z*.015,X,Y,.031,6,0,BRONZE)
   for k in BOTH:
    a=q+X*k*.523
    plate(a+Z*.007,X,Y,.042,2.049,0,BRONZE)
  for n in (110.647,119.04):
   q=V((117.+5.33*s,n,19.065))
   for j in range(4):
    profile(q,X,Y,[(.071+j*.046,.229),(.081+j*.046,.235),(.091+j*.046,.232)],14,1,CREAM,per=3)
  # Tang cleats on the original uprights; the west motor plate remains clear.
  x=117.+s*6.45
  for k in BOTH:
   u=-X*k
   for h in [19.437,20.567,21.852]:
    q=V((x,113.+k*.781,h))
    prism(q-Y*k*.081,.813,.171,.159,1,OXIDE)
    clasp(q,u,Z,1.127,.176,METAL)
    for j in BOTH:bolt(q+X*j*.329+Y*k*.042,u,Z,.043,BRASS)
   a=V((x+s*.661,113.+k*.397,19.191))
   tube(a,a+Z*4.694,.046,OXIDE,9)
   for j in range(4):
    h=a+Z*(.609+j*1.13)
    tube(h,h+Z*.079,.073,BRONZE,9,True)
 # Recessed keeper on the upper inclined deck; do not overlay approach paint.
 for s in BOTH:
  for j in range(10):
   q=V((117.+1.324*s,90.34+j*1.127,9.75+(90.34+j*1.127-90.02)*7.11/11.5))
   u=X;v=V((0,11.5,7.11)).normalized()
   f=u.cross(v)
   plate(q+f*.009,u,v,.203,.536,15,STEEL)
   for k in BOTH:cap(q+f*.017+v*.211*k,u,v,.025,6,0,BRASS)
def grate():
 # Perimeter storm gutter, open slots, spliced flange and countersunk screws.
 group("W8_Spillway")
 for s in BOTH:
  for j in range(10):
   q=V((2.103*s,-15.61+.903*j,.011))
   if -13.89<q.y< -12.42:continue
   rising(q,X,Y,.19,.874,.011,2,METAL,.004)
   for k in range(10):
    a=q+Y*(k*.086-.387)+Z*.014
    plate(a,X,Y,.136,.058,1,COAL)
    plate(a+Z*.003-Y*.029,X,Y,.136,.009,0,STEEL)
   for k in BOTH:cap(q+Z*.013+Y*.391*k+X*.071*s,X,Y,.013,7,0,BRONZE)
  for j in range(5):
   q=V((3.514*s,-16.257+j*.38,.008))
   rising(q,X,Y,.208,.342,.008,1,tint(FELS,.623),.003)
   for a in [-1,0,1]:
    for b in [-1,0,1]:
     cap(q+X*.059*a+Y*.096*b+Z*.015,X,Y,.022,7,0,BRONZE)
canopies()
tea_front()
grip()
grate()
