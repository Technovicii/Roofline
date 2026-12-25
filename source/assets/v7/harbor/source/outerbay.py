"""A second shore, visible in long lenses and from roof height.
Staging extents are guaranteed entirely beyond the interactive bay, with
open water between wharves. No flat city cards. Coordinates are in metres.
"""
SEA=(.148,.215,.242); LIME=(.552,.588,.533); BROWN=(.321,.183,.119)
RUST=(.47,.196,.111); BLUEGREY=(.305,.417,.469); VIOLET=(.23,.268,.316)

def inner_quay(p,u,a,d):
 v=Z.cross(u)
 prism(p-Z*1.369,a,d,3.599,1,SLATE,u,v)
 for s in BOTH:
  plate(p-Z*1.292+v*(d*.5+.088)*s,-s*u,Z,a,3.533,13,SEA)
  span(p-u*a*.5+v*d*.5*s+Z*.512,p+u*a*.5+v*d*.5*s+Z*.512,.502,STEEL)
 for n in range(floor(a/7.7)):
  q=p+u*((n+.5)*7.7-a*.5)-v*d*.5
  prism(q-Z*1.15,.619,1.473,3.963,1,SEA,u,v)
def roofline(p,u,w,d,h,k=3,c=SLATE):
 """Gabled and monitor-roof sheds with steel vertical clerestory glazing,
 staggered ridge and an actual serrated gable return at both ends."""
 v=Z.cross(u)
 a=w/k;alt=min(a*.392,5.571)
 prism(p+Z*(h*.5),w,d,h,1,c,u,v)
 for face in BOTH:
  q=p+u*(w*.5+.077)*face
  tiled(q+Z*h*.53,v*face,Z,d*.978,h*.844,5,tint(c,.89),max(2,round(d/6)))
  tiled(q+Z*h*.655+u*.062*face,v*face,Z,d*.832,h*.213,9,FOG,max(2,round(d/5)))
 for j in range(k):
  x=p+u*((j+.5)*a-w*.5)
  l=x-u*a*.5+Z*h;r=x+u*a*.5+Z*h;b=x+u*(a*.233)+Z*(h+alt)
  poly([l-v*d*.5,b-v*d*.5,b+v*d*.5,l+v*d*.5],5,tint(c,.786))
  poly([b-v*d*.5,r-v*d*.5,r+v*d*.5,b+v*d*.5],9,FOG)
  span(b-v*d*.545,b+v*d*.545,.271,SEA)
  for face in BOTH:
   q=x+v*face*(d*.5+.066)
   # Rake and upper triangular spandrels
   poly([l+v*face*d*.5,r+v*face*d*.5,b+v*face*d*.5][::-face],1,c)
   plate(q+Z*h*.59,-u*face,Z,a*.856,h*.742,5,c)
   plate(q+Z*h*.68+v*.068*face,-u*face,Z,a*.748,h*.27,9,FOG)
   span(q-u*(a*.496),q-u*(a*.496)+Z*h,.351,SEA)
   if (j+face)%3!=0:plate(q+Z*h*.249+v*.062*face,-u*face,Z,a*.567,h*.488,12,HULL)
def breakwater_hoist(p,u,h,reach,c=RUST):
 """Paired portal legs, four-sided lattice boom, hoist frame and cabin."""
 v=Z.cross(u)
 for side in BOTH:
  a=p+u*6.291*side
  prism(a+Z*1.963,3.64,14.86,3.17,1,SEA,u,v)
  for sign in BOTH:
   foot=a+v*6.571*sign+Z*3.
   head=p+u*2.317*side+v*3.621*sign+Z*(h-2.)
   span(foot,head,.983,c,1.214)
   span(foot+Z*1.104,p+u*6.291*side-v*6.571*sign+Z*13.42,.463,c)
   span(foot.lerp(head,.719),p-u*2.197*side+v*3.628*sign+Z*(h-2.),.481,BRONZE)
  q=p+u*4.05*side+Z*(h-3.1)
  span(q+v*4.092,q-v*4.092,.589,SEA)
 prism(p+Z*(h-.901),11.8,10.9,2.08,1,SEA,u,v)
 profile(p+Z*h,u,v,[(0.,5.553),(1.997,5.553)],12,0,SLATE)
 prism(p+Z*(h+2.67),15.443,8.01,1.64,1,c,u,v)
 prism(p-u*4.961+Z*(h+5.454),8.117,7.818,5.924,1,SEA,u,v)
 prism(p-u*5.816+Z*(h+6.93),6.726,7.946,.985,1,c,u,v)
 prism(p+u*4.924+Z*(h+5.537),4.217,7.574,4.219,1,LIME,u,v)
 prism(p+u*5.484+Z*(h+6.17),3.23,7.665,1.731,1,HULL,u,v)
 start=p+u*5.617+Z*(h+7.394)
 end=p+u*reach+Z*(h+12.+reach*.107)
 top=p-u*1.579+Z*(h+21.351)
 for side in BOTH:
  rear=p+v*2.954*side-u*6.591+Z*(h+8.068)
  pin=top+v*1.664*side
  span(rear,pin,.597,c)
  span(start+side*v*2.542,pin,.571,c)
  span(pin,end+v*side*1.149,.144,BLACK)
  span(start+v*side*1.75,end+v*side*1.235,.617,c)
  span(start+v*side*1.75+Z*3.516,end+v*side*1.235+Z*2.176,.346,c)
  count=round(abs(reach)/4.526)
  for i in range(count):
   q0=(start+v*side*1.75).lerp(end+v*side*1.235,i/count)+Z*(i%2)*(3.516-1.34*i/count)
   q1=(start+v*side*1.75).lerp(end+v*side*1.235,(i+1)/count)+Z*(1-i%2)*(3.516-1.34*(i+1)/count)
   span(q0,q1,.298,c)
  span(end+side*v*1.12,end+v*side*.52-Z*(h*.627),.119,BLACK)
 prism(end+Z*1.003,2.391,3.525,2.477,1,LIME,u,v)
 prism(end-Z*(h*.637),3.446,2.936,1.591,1,SEA,u,v)
 span(top+v*2.36,top-v*2.36,1.219,SEA)
 span(top,top+Z*3.783,.181,SEA)
def ballast(p,u,count,scale=1):
 v=Z.cross(u)
 for i in range(count):
  q=p+u*i*12.34
  h=(18.+(i%2)*4.49+(i//3)*1.9)*scale
  profile(q,u,v,[(.1,5.34),(h-2.567,5.34),(h-.02,4.137),(h+.51,2.014),(h+.51,.069)],14,1,LIME,per=2)
  for j,c in [(1.398,HULL),(h-4.469,STEEL),(h-3.014,RUST)]:
   profile(q,u,v,[(j,5.387),(j+.787,5.387)],14,1,c,per=2)
  prism(q+Z*(h+1.499),2.951,3.501,2.139,1,SLATE,u,v)
  for s in BOTH:span(q+Z*h+u*1.018*s,p+u*i*12.34+u*1.018*s+Z*(29.*scale),.269,SEA)
 for j in [27.549,29.621]:
  a=p+Z*(j*scale);b=a+u*(count-1)*12.34
  span(a,b,.612,SEA,1.091)
 for j in range((count-1)*4):
  a=p+Z*((27.549+2.072*(j%2))*scale)+u*j*3.085
  b=p+Z*((27.549+2.072*(1-j%2))*scale)+u*(j+1)*3.085
  span(a,b,.334,INDIGO)
def rotunda(p,u,scale,clock=False):
 v=Z.cross(u);h=25.8*scale;r=7.246*scale
 prism(p+Z*(h*.5),r*2.,r*2.,h,1,LIME,u,v)
 for s in BOTH:
  for f in [u*s,v*s]:
   a=Z.cross(f)
   for z in [.248,.46,.66]:
    plate(p+f*(r+.077)+Z*h*z,a,Z,r*1.614,h*.139,9,HULL)
   for j in BOTH:span(p+f*r+a*j*(r-.962),p+f*r+a*j*(r-.962)+Z*h,.539,STEEL)
   if clock:
    q=p+f*(r+.083)+Z*h*.852
    cap(q,a,Z,r*.396,12,1,LIME)
    flange(q,a,Z,r*.45,r*.381,.174,12,GUN)
    span(q+f*.165,q+f*.165+a*r*.189+Z*r*.208,.21,HULL)
    span(q+f*.165,q+f*.165-a*r*.229,.21,HULL)
 prism(p+Z*(h+.331),r*2.18,r*2.18,.864,1,SEA,u,v)
 profile(p+Z*h,u,v,[(.781,r*.91),(1.17,r*.952),(r*.38,r*.871),(r*.766,r*.779),(r*.995,r*.541),(r*1.167,r*.171)],16,0,TEAL,per=2)
 for i in range(8):
  a=u*sin(i*pi/4.)+v*cos(i*pi/4.)
  span(p+Z*(h+.85)+a*r*.957,p+Z*(h+r*.762)+a*r*.795,.261,BRONZE)
  span(p+Z*(h+r*.762)+a*r*.795,p+Z*(h+r*1.173)+a*r*.173,.209,BRONZE)
 profile(p+Z*h,u,v,[(r*1.091,r*.156),(r*1.465,r*.163),(r*1.603,r*.037)],10,0,STEEL)
 span(p+Z*(h+r*1.339),p+Z*(h+r*1.61+4.71),.198,STEEL)
def depot(p,u):
 # Moulded vaulted train shed with vertical trusses beneath a barrel vault.
 v=Z.cross(u);d=22.;r=13.71
 prism(p+Z*6.046,2*r,d,12.,1,LIME,u,v)
 aa=[p+Z*(12.+.773*r*sin(j*pi/12.))+u*r*cos(j*pi/12.) for j in range(13)]
 for j,(a,b) in enumerate(zip(aa,aa[1:])):
  poly([a-v*d*.5,a+v*d*.5,b+v*d*.5,b-v*d*.5],5,BLUEGREY)
  for s in BOTH:
   q=p+v*s*d*.5+Z*11.736
   poly([q,a+v*s*d*.5,b+v*s*d*.5][::-s],9,HULL)
   span(a+v*s*d*.506,b+v*s*d*.506,.363,STEEL)
   if j%2:span(q+v*s*.132,a+v*s*d*.506,.151,LIME)
 for s in BOTH:
  tiled(p+v*s*(d*.5+.101)+Z*6.007,-u*s,Z,25.922,10.996,9,HULL,5)
  for i in range(-2,3):
   span(p+u*i*5.+v*s*(d*.5+.28),p+u*i*5.+v*s*(d*.5+.28)+Z*11.871,.66,LIME)
def outerbay():
 # Dry dock sits to the right of the island lantern in the classic jump shot.
 group('V7_Breakwater')
 p=V((219.,254.,0));u=rz(-.133)@X;v=Z.cross(u)
 inner_quay(p,u,121.,41.)
 breakwater_hoist(p-u*28.-v*8.531,-u,22.7,32.,RUST)
 breakwater_hoist(p+u*38.-v*7.67,-u,28.5,39.,SEA)
 roofline(p+u*7.719+v*5.,u,37.,18.,9.1,4,BLUEGREY)
 roofline(p-u*29.+v*10.,u,33.,12.,8.1,3,BROWN)
 # Step back from the harbour horizon to keep the sun and lighthouse clear.
 group('V7_ExpressPackets')
 p=V((-17.,264.,0));u=rz(.046)@X;v=Z.cross(u)
 inner_quay(p,u,172.,46.)
 depot(p+u*3.,u)
 rotunda(p-u*26.,u,1.182,True)
 rotunda(p+u*27.,u,.759)
 roofline(p-u*58.+v*4.61,u,38.,25.,11.7,5,SLATE)
 roofline(p+u*57.+v*3.,u,39.,18.,8.47,3,LIME)
 roofline(p+u*.61+v*16.,u,87.,9.,23.709,4,SEA)
 for s in BOTH:
  for j in range(3):
   o=p+u*s*(24.06+j*13.457)-v*14.497
   prism(o+Z*3.947,12.94,6.21,7.94,1,SLATE,u,v)
   tiled(o-v*3.163+Z*4.816,u,Z,12.46,4.61,9,PAPER,2)
 # West ferry settlement. Elevated rear blocks leave the suspension bridge towers visible.
 group('V7_WestCustomhouse')
 p=V((-268.,-53.,0));u=rz(-pi*.5+.07)@X;v=Z.cross(u)
 inner_quay(p,u,159.,54.)
 ballast(p-u*67.+v*1.082,u,4,.77)
 depot(p-u*16.,u)
 rotunda(p+v*4.17+u*11.,u,1.471,True)
 roofline(p+u*44.,u,48.,26.,10.9,5,SLATE)
 for j in range(6):
  o=p+u*(j-2.5)*21.327+v*18.53
  roofline(o,u,18.04,14.2,[17.,25.,14.,31.,23.,26.7][j],2,(SEA,RUST,SLATE,BLUEGREY,LIME,VIOLET)[j])
 # Grain silos, galleries and a rail store back the east refrigeration district.
 group('V7_GrainElevator')
 p=V((258.,-75.,0));u=rz(pi*.5-.062)@X;v=Z.cross(u)
 inner_quay(p,u,164.,43.)
 ballast(p-u*47.,u,6,1.103)
 roofline(p-u*34.+v*13.,u,72.,12.,8.783,5,BROWN)
 roofline(p+u*48.-v*1.273,u,46.81,28.716,12.616,4,BLUEGREY)
 breakwater_hoist(p+u*11.7-v*12.114,u,18.94,28.776,SEA)
 # South repair ward under the seaward rail flyover.
 group('V7_SouthFoundry')
 p=V((-38.,-251.,0));u=rz(pi+.0611)@X;v=Z.cross(u)
 inner_quay(p,u,177.,42.)
 for j in range(3):
  q=p+u*(j-1)*43.+v*7.
  roofline(q,u,39.3,20.,9.4+j*3.371,4,BLUEGREY if j==2 else BROWN)
  r=V((q.x,q.y,0))+v*8.6
  h=[32.,46.,38.][j]
  profile(r,X,Y,[(1.,4.2),(h-2.,1.82),(h,2.166),(h,1.23)],12,3,RUST,per=2)
  for v0 in [h-7.,h-4.]:profile(r,X,Y,[(v0,2.387),(v0+.73,2.362)],12,1,BONE)
 breakwater_hoist(p-u*27.-v*10.,-u,22.1,29.437,RUST)
 # This assertion catches accidental off-axis reach into the playable map.
 for key,(verts,*_) in groups.items():
  if not key.startswith('V7_'):continue
  assert all(abs(x)>222 or abs(y)>206 for x,y,z in verts),key
