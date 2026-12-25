"""Architecture variants under the registered Old Port roofs.
Spliced by ferry_works_d.py only at the two elevations and public canopy.
The old solid faces and walkable top surfaces remain where the runner expects.
"""

def section_fascia(o,u,v,shape,dep,palette,top=False):
 # Closed masonry/timber profile. Bevel corners are aligned to the panels
 # rather than pasted on. Locals: a=along frontage, b=height.
 g("Roof" if top else "Wood")
 face=[o+u*a+Z*b for a,b in shape]
 back=[q-v*dep for q in face]
 poly(face,2,palette)
 poly(back[::-1],2,palette)
 for j in range(len(face)):
  k=(j+1)%len(face)
  poly([face[k],face[j],back[j],back[k]],2,tint(palette,.81))

def tea_workfront(o,u,v,long):
 # This is a timber workers' counter, not the masonry ticket office.
 # Three adjoining modules have unlike width, height, and roof datum.
 for a,b in [(-4.50,-2.56),(-2.56,1.659),(1.659,4.50)]:
  masonry(o,u,v,a,b,0.,.49,.338,SAND,tag="Stone")
  masonry(o,u,v,a,b,.493,.985,.326,WOOD,tag="Wood")
  g("Stone");sill(o+u*(.5*(a+b))+Z*.978,u,v,b-a-.027)
 # One narrow hinged delivery door with a clerestory, beside a broad
 # recessed service opening and a shorter glazed dining bay.
 for a,b in [(-4.50,-4.37),(-3.13,-2.61),(-2.61,-2.44),(1.52,1.705),(4.28,4.50)]:
  masonry(o,u,v,a,b,.99,3.239,.418,WOOD,tag="Wood")
 for a,b,h0,h1 in [(-4.37,-3.13,2.49,3.242),(-3.13,-2.61,2.26,3.243),(-2.44,1.52,2.67,3.244),(1.705,4.28,2.315,3.246)]:
  masonry(o,u,v,a,b,h0,h1,.431,WOOD,tag="Wood")
 # Angled return planes provide real depth to the service wall, with the
 # counter and a low kick board on the old solid outline.
 for side in BOTH:
  a=o+u*(-.46+1.98*side)+Z*1.078
  b=a-v*.381-u*.205*side
  g("Wood")
  ret=[a,b,b+Z*1.517,a+Z*1.517]
  poly(ret if side<0 else ret[::-1],1,tint(WOOD,.71))
  edge(a+Z*.754-v*.047,u,.135,1.63,.178,GREEN,.013)
 g("Wood")
 edge(o+u*(-.467)+Z*1.099-v*.011,u,4.047,.113,.183,EDGE,.018)
 edge(o+u*(-.467)+Z*.966-v*.018,u,4.106,.108,.191,GREEN,.015)
 edge(o+u*(-.449)+Z*2.556-v*.136,u,3.620,.156,.288,WOOD,.014)
 frame(o+u*(-.46)+Z*1.119,u,v,3.738,1.366,0.,.416,GREEN,"tea")
 frame(o+u*(-3.757)+Z*.99,u,v,1.209,1.381,0.,.061,MALT,"gate")
 frame(o+u*(-3.755)+Z*2.403,u,v,1.182,.504,0.,.181,WOOD,"service")
 frame(o+u*2.991+Z*1.011,u,v,2.565,1.261,0.,.302,WOOD,"service")
 # Solid panel keeps old warehouse collision legible below the closed
 # door. Glazed wall looks through a recessed shelf, not a traversable void.
 for j in range(2):
  g("Wood")
  edge(o+u*(-.453)+Z*(1.384+j*.367)-v*.566,u,3.51,.044,.438,tint(WOOD,.67))
  g("Sign")
  for k in range(6):
   if (j+k)%4==2:continue
   p=o+u*(-1.81+k*.411)+Z*(1.41+j*.368)-v*.428
   r=.04+.012*(k%3)
   profile(p,X,Y,[(.0,r*.71),(.019,r),(.112 if j else .089,r*.814),(.126 if j else .107,r*.581)],8,0,patina(KAOLIN if k%2 else GREEN,.17))
 # The scooped-in low annex and tall offset tea hatch have different
 # eaves. Everything sits below the same deliberately flat walkable top.
 section_fascia(o+v*.088,u,v,[(-4.493,2.557),(-2.576,2.482),(-2.576,2.845),(-4.493,3.108)],.454,GREEN,True)
 section_fascia(o+v*.107,u,v,[(-2.581,2.794),(1.697,2.663),(1.697,3.203),(.917,3.392),(-2.581,3.224)],.447,IRON,True)
 section_fascia(o+v*.083,u,v,[(1.703,2.414),(4.491,2.298),(4.491,2.674),(1.703,2.939)],.388,GREEN,True)
 g("Iron")
 for a,b in [(-4.48,-2.586),(-2.564,1.682),(1.724,4.46)]:
  y1=2.521 if a< -3. else 2.765 if a<0 else 2.384
  y2=y1-.126
  q=o+u*a+v*.119+Z*y1;r=o+u*b+v*.119+Z*y2
  tube(q,r,.031,IRON,9,True)
  for j in range(4):
   t=q.lerp(r,(j+.5)/4.)
   cap(t+v*.011,u,Z,.017,7,0,EDGE)
 g("Wood")
 edge(o+Z*3.42-v*.07,u,8.998,.342,.179,GREEN,.012)
 g("Iron")
 for a in [-4.38,-2.63,1.68,4.378]:
  p=o+u*a+Z*.22+v*.043
  tube(p,p+Z*2.104,.033,IRON,9,True)
  for h in [.486,1.244,1.926]:tube(p+Z*h,p+Z*(h+.048),.045,EDGE,9,True)
 plaque(o+u*(-.475)+Z*3.037+v*.148,u,v,"渡口茶社",2.57,GREEN,KAOLIN,.353)
 lights(o+u*(-2.092)+Z*2.745-v*.016,u,v)
 lights(o+u*1.36+Z*2.679-v*.018,u,v)
 g("Iron")
 for a in [-1.78,-.62,.54,1.19]:
  p=o+u*a-v*.029+Z*2.512
  span(p,p+v*.119+Z*.245,.038,IRON,.046)

def ticket_port(o,u,v,long):
 # Deep masonry arch with a working-height closed booking wicket; no
 # invitation to walk through the original sealed solid building.
 for x0,x1 in [(-3.25,-2.229),(.467,1.23),(2.675,3.25)]:
  masonry(o,u,v,x0,x1,0.,3.172,.531,BRICK)
 masonry(o,u,v,-2.229,.467,0.,.558,.499,SAND,tag="Stone")
 masonry(o,u,v,1.23,2.675,0.,2.106,.50,BRICK)
 masonry(o,u,v,-2.229,.467,2.889,3.17,.49,BRICK)
 masonry(o,u,v,1.23,2.675,3.101,3.17,.49,BRICK)
 p=o+u*(-.87)+Z*.554
 for f in [1.15,1.35]:
  g("Brick")
  for sign in BOTH:
   a=p+u*(f*sign)+Z*.83-v*.019
   edge(a,u,.275 if f<1.2 else .188,1.667,.399 if f<1.2 else .224,SAND,.035)
 archline(p,u,v,2.075,1.623,.461,2.89,.315,SAND)
 # Voussoir faces are set out in depth, including a distinct heel stone.
 g("Stone")
 for i in range(15):
  a=(i+.5)*pi/15
  aa=p+u*(-cos(a)*1.131)+Z*(1.629+sin(a)*.516)
  t=(-u*cos(a)+Z*sin(a)).normalized()
  b=(t-v*.028).normalized()
  if abs(t.dot(u))>.13:
   profile(aa,u,Z,[(0.,.034),(.018,.051),(.049,.021)],7,3,SAND)
  if i==7:edge(aa+Z*.061+v*.016,u,.167,.273,.239,SAND,.022)
 frame(p+Z*.084,u,v,1.99,1.599,.421,.448,COAL,"ticket")
 for j in range(3):
  a=p+u*((j-1)*.603)+Z*.747+v*.031
  g("Iron");edge(a,u,.549,.06,.072,IRON,.008)
  g("Stone");sill(a+Z*.043,u,v,.526)
  g("Wood");edge(a+Z*.635-v*.043,u,.546,.069,.088,WOOD,.006)
 # A shallow folded stone oriel is a reading desk upper bay, not another
 # flat wall. All exposed base corners are above 2.12m.
 g("Stone")
 a=o+u*1.951+Z*2.117
 ring2=[a+u*(-.717)-v*.027,a+u*(-.557)+v*.222,a+u*(-.281)+v*.337,a+u*.281+v*.337,a+u*.558+v*.221,a+u*.714-v*.026]
 for j in range(5):
  c=ring2[j];d=ring2[j+1]
  axis=(d-c).normalized()
  extent=(d-c).length
  q=(c+d)*.5
  g("Stone");edge(q+Z*.066,axis,extent+.012,.136,.093,SAND,.012)
  edge(q+Z*.828,axis,extent+.014,.115,.121,SAND,.016)
  edge(q+Z*.936,axis,extent+.021,.085,.125,EDGE,.019)
  g("Iron");edge(q+axis*(-extent*.472)+Z*.434,axis,.048,.674,.061,IRON,.009)
  g("Glass");plate(q+Z*.476-axis.cross(Z)*.053,axis,Z,extent-.067,.68,4,GLASS)
  g("Iron");edge(q+Z*.281,axis,extent-.024,.053,.064,IRON,.007)
 g("Stone")
 for side in BOTH:
  s=o+u*(1.951+side*.537)+Z*2.122
  span(s+v*.243+Z*.054,s-v*.037-Z*.045,.082,SAND,.114)
  edge(s-Z*.063-v*.062,u,.18,.079,.126,SAND,.012)
 # A separated arch hood with converging canted iron brackets, up above
 # the normal door path; no newly closed deck or player access.
 g("Iron")
 for f in [-1.18,1.18]:
  q=p+u*f+Z*1.885-v*.019
  span(q,q+v*.269+Z*.337,.081,IRON,.094)
  cap(q+v*.034,u,Z,.04,9,0,RUST)
 for z in [2.798,2.889]:
  q=o+u*(-.867)+Z*z+v*.222
  edge(q,u,2.496,.083,.145,IRON,.018)
 plaque(o+u*(-2.639)+Z*2.352+v*.082,u,v,"售票",.977,GREEN,KAOLIN,.241)
 lights(o+u*(-2.49)+Z*2.702+v*.025,u,v)
 g("Stone");edge(o+Z*3.146-v*.035,u,6.499,.235,.172,SAND,.021)

def ribbon_forms():
 # Public maintenance deck is still the four-corner 3.619m contact.
 # Under the deck, the five bowed frames are visible over the public lane.
 # The old thickness is read at the outer rim. The ribs are load-bearing
 # models whose ends sit directly on retained columns and spring plates.
 for x in [-1.25,3.03]:
  for n in [-.47,2.65]:column(x,n,3.223)
 g("Roof")
 p=V((.89,1.09,3.540))
 prism(p,4.827,3.70,.158,3,IRON)
 for j in range(12):
  x=-1.448+j*.419
  a=V((x,1.09,3.623))
  plate(a,X,Y,.403,3.682,0,patina(IRON,.191))
  g("Iron");edge(a+X*.202-Z*.066,Y,3.683,.113,.032,IRON,.003);g("Roof")
 for side in BOTH:
  q=p+X*side*2.342
  g("Iron")
  span(q-Y*1.843-Z*.191,q+Y*1.843-Z*.191,.145,IRON,.192)
  span(q-Y*1.849-Z*.008,q+Y*1.849-Z*.008,.153,INK,.211)
  span(q-Y*1.849-Z*.301,q+Y*1.849-Z*.301,.12,IRON,.21)
  for i in range(8):
   n=-.729+.451*i
   a=q+Y*(n-1.09)-Z*.272
   b=a+Y*.321+Z*.252
   span(a,b,.054,IRON,.084)
   bolt(a+X*side*.112,Y*side,Z,.017,EDGE)
 for n in [-.512,.27,1.09,1.912,2.689]:
  g("Iron")
  def at(j):
   t=j*pi/18.
   return V((.89-2.133*cos(t),n,2.618+.665*sin(t)))
  for j in range(18):
   a,b=at(j),at(j+1)
   span(a,b,.107,IRON,.134)
   span(a-Y*.051,b-Y*.051,.046,EDGE,.059)
   if j%3==0:
    q=a+Z*.038
    span(q,V((q.x,n,3.245)),.039,INK,.045)
    bolt(q-Y*.082,X,Z,.023,EDGE)
  for side in BOTH:
   q=at(0 if side<0 else 18)
   tube(q,q+Z*.368,.081,IRON,9,True)
   t=q+Y*.064+Z*.102
   edge(t,X,.262,.248,.155,IRON,.024)
   for z in [-.059,.059]:bolt(t-Z*z-Y*.07,X,Z,.024,RUST)
 for n in [-.82,2.989]:
  u=X if n<0 else -X;v=-Y if n<0 else Y
  plaque(V((.89,n,3.365)),u,v,"七號泊位  ·  FERRY",2.636,INK,KAOLIN,.223)
 for n in [.399,1.943]:
  a=V((.89,n,3.227));g("Iron");tube(a,a-Z*.109,.015,INK,7)
  g("Sign");profile(a-Z*.126,X,Y,[(-.153,.093),(-.105,.155),(-.058,.174)],14,0,HONEY)
