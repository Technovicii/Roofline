"""Tidal Gate | the outer harbour. Called from tidal_gate.py only.
All frontage origins p denote the quay-wall datum. East x, north y, up z.
No dependency on the running game or the weather simulation.
"""
def shore(p,u,w,d,nm):
 f=u.cross(Z);v=-f
 group("P8_"+nm)
 prism(p+v*d*.5-Z*1.347,w,d,4.79,13,FELS,u,v)
 tiled(p+f*.12-Z*.746,u,Z,w,3.572,13,WET,round(w/6))
 span(p-u*w*.5+Z*1.01,p+u*w*.5+Z*1.01,1.166,SALT,.592)
 k=round(w/8)
 for j in range(k):
  o=p+u*w*((j+.5)/k-.5)+f*.41
  span(o-Z*2.19,o+Z*1.881,.631,VIRON,.877)
  if j%4==3:
   prism(o+Z*1.827,1.082,.97,.7,1,WET)
   group("L8_"+nm)
   prism(o+Z*2.424,.681,.722,.562,6,SUN)
   group("P8_"+nm)

def aisle(p,u,w,d,h,count,c,tag,tall=False):
 # Carved bulk warehouses; quadrangular masonry, shallow hipped roofs,
 # ribbed buttresses, separate half-glazed loading bays and clerestories.
 f=u.cross(Z);v=-f
 group('P8_'+tag)
 prism(p+v*d*.5+Z*(h/2),w,d,h,3,c,u,v)
 for i in BOTH:
  o=p+u*i*(.5*w+.1)+v*.5*d
  for j in range(round(h/4.7)):
   z=2.97+j*4.61
   tiled(o+Z*z,v*i,Z,d*.903,2.265,9,FELS,round(d/6))
 a=w/count
 for j in range(count):
  o=p+u*((j+.5)*a-w*.5)
  span(o+f*.347-u*a*.486,o+f*.347-u*a*.486+Z*h,.678,SALT if tall else ROSY,.892)
  tiled(o+f*.08+Z*(h*.488),u,Z,a-.879,h*.931,3,tint(c,rng.uniform(.72,1.14)),2,max(1,round(h/5)))
  plate(o+f*.241+Z*3.101,u,Z,a*.718,4.78,12,WET if j%2 else VIRON)
  span(o-u*.368*a+f*.312+Z*5.395,o+u*.368*a+f*.312+Z*5.395,.462,BRONZE)
  for k in range(round((h-6.5)/4.61)):
   z=8.149+k*4.61
   if tall and k==round((h-6.5)/4.61)-1:
    lancet(o+f*.292+Z*(z-1.61),u,min(3.3,a*.61),4.281,CREAM,False,2,.225)
   else:
    plate(o+f*.263+Z*z,u,Z,a*.739,2.49,9,tint(STEEL,rng.uniform(.269,.849)))
    if (k*4+j*7)%11<3:
     group("L8_"+tag)
     plate(o+f*.316+Z*(z+.32),u,Z,a*.571,1.314,6,tint(LEMON,rng.uniform(.274,.778)))
     group("P8_"+tag)
    plate(o+f*.352+Z*z,u,Z,.227,2.5,7,FELS)
    if (k+j)%3==1:
     plate(o+f*.386+Z*(z-.44),u,Z,a*.77,.233,1,SALT)
 for z,c0,b in [(1.011,FELS,.62),(5.764,SALT,.363),(h-.48,CREAM,.594)]:
  span(p-u*w*.506+f*.304+Z*z,p+u*w*.506+f*.304+Z*z,1.286,c0,b)
 length=w*.5+.58
 elev=6.173 if tall else 2.739
 for s in BOTH:
  a0=p+v*(d*.5+(d*.5+.81)*s)+Z*h
  a1=p+v*d*.5+Z*(h+elev)
  poly([a0-u*length,a0+u*length,a1+u*(length-3.594),a1-u*(length-3.594)][::-s],5,FERRO if tall else VIRON)
  tri=[p+u*s*length+v*y+Z*h for y in [-.81,d+.81]]+[p+u*s*(length-3.594)+v*d*.5+Z*(h+elev)]
  poly(tri[::s],5,ROOF if tall else WET)
  if s==-1:
   for k in range(1,int(w/5.)):
    q=k/int(w/5.)-.5
    span(a0+u*q*length*2,a1+u*q*(length-3.594)*2,.246,tint(WET,1.36))
 for j in range(int(w/21)):
  base=p+u*(j-int(w/21)*.5+.44)*21.+v*d*.576+Z*h
  span(base,base+Z*(elev+3.27),1.844,OXIDE,1.567)
  prism(base+Z*(elev+3.26),2.017,1.974,.74,7,SALT)
def stack(p,h,r,c):
 profile(p,X,Y,[(0.,r*1.27),(h*.207,r*1.204),(h*.874,r*.651),(h*.955,r*.63),(h*.976,r*.735),(h,r*.735),(h,r*.47),(h-.82,r*.47)],12,3,c)
 cap(p+Z*(h-.74),X,Y,r*.536,12,7,DARK)
 for t in [.214,.657,.905,.94]:
  r1=r*(1.204-.553*(t-.207)/.667)+.128
  profile(p,X,Y,[(h*t-.512,r1+.14),(h*t+.642,r1+.14)],12,1,CREAM if t>.9 else VIRON)

def customs():
 # West bank. Layered industrial terrace, barrel-vault admiralty backed by
 # a tall copper observatory, flight of open cut infill stairs and town.
 tag='Customs';p=V((-228.,106.,0.));u=Y;v=-X;f=X
 shore(p,u,148.,95.,tag)
 group('P8_'+tag)
 port=p+v*27.+u*8.
 prism(port+Z*1.779,136.,34.,3.6,7,FELS,u,v)
 for s in BOTH:
  aisle(port+u*s*39.2-v*9.,u,51.,20.,26.4 if s==1 else 21.7,9,ROSY,tag,True)
  for j in range(6):
   q=port+u*s*(18.+j*7.986)-v*12.95+Z*2.91
   profile(q,X,Y,[(0.,1.52),(.78,1.51),(1.045,1.14),(13.,.786),(13.6,1.11),(14.97,1.322)],8,7,SALT,pi/8)
  prism(port+u*s*39.2-v*11.31+Z*18.65,52.,6.,1.97,7,CREAM,u,v)
  prism(port+u*s*39.2-v*11.31+Z*18.,52.49,6.581,.59,1,BRONZE,u,v)
  q=port+u*s*60.+v*1.447
  profile(q,X,Y,[(0.,9.12),(30.8,8.07),(31.571,9.45),(33.066,9.45),(34.,7.856),(38.,7.856)],8,7,ROSY,pi/8)
  radial_tent(q,37.,8.971,17.26,FERRO)
  for j in range(8):
   d=rz(j*pi/4)@X
   plate(q+d*7.39+Z*35.3,Z.cross(d),Z,4.754,2.917,9,VIRON)
 for i in range(13):
  a=port+f*(16.53+i*.791)+Z*(3.58-i*.199)
  prism(a,49.-i*.711,.891,.273,7,FELS,u,v)
 prism(port+Z*17.,34.,33.,33.4,3,OXIDE,u,v)
 for j in range(-2,3):
  q=port+u*j*6.362+f*16.74
  lancet(q+Z*5.36,u,5.07,13.121,CREAM,j==0,3,.442)
  lancet(q+Z*21.068,u,4.346,10.22,CREAM,False,3,.319)
 for z in [4.94,19.241,31.8,33.943]:prism(port+Z*z,35.3,34.7,.844,7,SALT,u,v)
 # Drum, copper dome, ring walk, ribs, rectangular clerestory and weather vane.
 profile(port,X,Y,[(33.,17.41),(34.76,18.26),(36.088,18.26),(36.72,16.137),(47.,16.137),(47.89,17.22),(49.,17.22),(49.875,16.45)],20,7,CREAM,pi/20)
 for j in range(20):
  d=rz(j*pi/10)@X;a=Z.cross(d)
  q=port+d*16.051
  plate(q+Z*42.,a,Z,3.903,8.19,9,VIRON)
  span(q+a*2.297+Z*36.,q+a*2.297+Z*48.5,.682,CREAM)
  if j%3:
   group('L8_'+tag)
   plate(q+f*.005+d*.106+Z*42.3,a,Z,2.451,6.316,9,tint(LEMON,.52))
   group('P8_'+tag)
 dome=[(49.84+18.8*sin(j*pi/16),16.46*cos(j*pi/16)) for j in range(8)]
 profile(port,X,Y,dome,20,5,ROOF)
 for j in range(10):
  d=rz(j*pi/5)@X
  for (a,r),(b,t) in zip(dome,dome[1:]):span(port+d*r+Z*a,port+d*t+Z*b,.456,BRONZE)
 profile(port,X,Y,[(67.8,4.),(68.51,4.52),(69.53,4.59),(70.,3.36),(76.,3.36)],10,9,STEEL)
 radial_tent(port,76.,4.81,9.842,FERRO)
 # Older inland district.
 tag='Ledger'
 q=V((-298.,-34.,0.))
 shore(q,u,176.,75.,tag)
 for j,(xp,z,h,w,d,c) in enumerate([(-12.,-61.,36.,44.,22.,ROSY),(-38.,-42.,49.,73.,24.,UMBER),(-4.,-5.,28.,60.,29.,OXIDE),(-16.,46.,47.,31.,23.,WET),(-36.,26.,31.,37.,15.,ROSY)]):
  aisle(q+u*z+X*xp,u,w,d,h,round(w/6.2),c,tag,j in [0,3])
 stack(q+u*48.+v*61.,79.,3.71,OXIDE)
 stack(q+u*33.+v*61.,57.,4.64,DARKRED)
 # West stair houses wrap the anchor without obscuring its through gate.
 q=V((-216.,257.,0.));u=X;v=Y
 tag='CustomsNorth'
 shore(q,u,113.,58.,tag)
 aisle(q+u*26.+v*9.,u,52.,22.,24.8,8,ROSY,tag,True)
 aisle(q-u*27.+v*14.,u,49.,23.,31.5,9,DARKRED,tag)
 aisle(q+v*39.,u,94.,15.,41.4,15,WET,tag)
 for j in range(3):
  stack(q+u*(j-1)*24.+v*40.5,[61.,89.,68.][j],[3.6,4.8,3.6][j],OXIDE)
def truss(a,b,h,d,n,c):
 # Box lattice infills; robust longitudinal chords survive subpixel reduction.
 u=(b-a).normalized();v=Z.cross(u)
 span(a,b,d,VIRON,.84)
 span(a+Z*h,b+Z*h,d,c,.72)
 for s in BOTH:
  aa=a+v*d*.49*s;bb=b+v*d*.49*s
  for j in range(n):
   q=aa.lerp(bb,j/n)
   t=aa.lerp(bb,(j+1)/n)
   span(q+Z*h*(j%2),t+Z*h*(1-j%2),.419,c)
   if j%4==0:span(q,q+Z*h,.512,VIRON)
def gantry(o,u,w,d,h,tag):
 f=u.cross(Z);v=-f
 group("P8_"+tag)
 for s in BOTH:
  p=o+u*w*.47*s
  prism(p+Z*2.45,d+8.,6.34,3.4,1,FELS,v,-u)
  for i in BOTH:
   a=p+v*(d*.5*i)+Z*3.
   b=p+v*(d*.19*i)+Z*(h-.971)
   span(a,b,2.69,OXIDE,2.25)
   span(a+Z*6.,p-v*(d*.213*i)+Z*(h*.685),.834,DARKRED)
   span(a+Z*6.,p-v*(d*.19*i)+Z*(h*.351),.675,BRONZE)
   for j in [.16,.208,.26]:
    q=a.lerp(b,j)
    prism(q,2.877,2.824,1.014,1,CREAM,u,v)
  span(p+v*d*.258+Z*h,p-v*d*.258+Z*h,4.6,OXIDE,4.06)
 for i in BOTH:
  q=o+v*(d*.172*i)+Z*h
  truss(q-u*w*.611,q+u*w*.58,7.16,3.611,22,OXIDE)
  span(q-u*w*.611+Z*8,q+u*w*.58+Z*8,.441,CREAM)
 for j in range(7):
  a=o+u*w*(j/6.-.5)+Z*(h+5.74)
  span(a-v*d*.16,a+v*d*.16,.828,DARKRED)
 m=o+u*w*.191+Z*(h+8.)
 prism(m,14.,d*.492,4.62,5,FELS,u,v)
 prism(m-Z*9.317,12.,d*.251,3.82,9,BONE,u,v)
 for i in BOTH:
  for j in BOTH:span(m+u*i*4.+v*j*2.,m+u*i*3.441+v*j*.925-Z*34.,.239,COAL)
 prism(m-Z*34.,9.,3.,1.872,1,OXIDE,u,v)
 for i in BOTH:
  for j in range(6):
   a=o+u*w*(j/5.-.5)+v*i*d*.17+Z*(h+7.)
   span(a,a+Z*4.367,.226,FELS)
   group('L8_'+tag);prism(a+Z*4.68,.711,.73,1.032,6,SUN);group('P8_'+tag)
def hall(p,u,w,d,h,tag,cr):
 # Partially open arched shipbuilding shed. Deep, glazed wedge sections,
 # curved corrugated roof and heavy lateral truss ribs; no scenery cards.
 f=u.cross(Z);v=-f;r=w*.5
 group('P8_'+tag)
 center=p+Z*h;rear=center+v*d
 aa=[center+(u*cos(j*pi/16)+Z*.79*sin(j*pi/16))*r for j in range(17)]
 for j,(a,b) in enumerate(zip(aa,aa[1:])):
  for k in range(4):
   poly([a+v*d*k/4,a+v*d*(k+1)/4,b+v*d*(k+1)/4,b+v*d*k/4],9 if (j in [5,6,9,10] and k!=1) else 5,cr)
  poly([center+v*4.,a+v*4.,b+v*4.],9,STEEL)
  poly([rear,b+v*d,a+v*d],9,WET)
  span(a,b,.821,CREAM)
  span(a+v*4.,b+v*4.,.392,FERRO)
  if j%2:span(center+v*3.728,a+v*3.694,.415,DARK)
 span(center-u*r,center+u*r,1.476,CREAM,1.247)
 span(center-u*r+v*4,center+u*r+v*4,1.065,WET)
 plate(rear-Z*h*.5,-u,Z,w,h,5,DARKRED)
 plate(center+v*7.714-Z*h*.5,u,Z,w,h,5,COAL)
 for k in range(6):
  a=center-u*(k/5.-.5)*w*.974
  plate(a+v*7.423-Z*h*.634,u,Z,w*.151,h*.653,12,tint(WET,.447))
  plate(a+v*7.273-Z*h*.219,u,Z,w*.151,h*.133,9,STEEL)
  if k%3!=1:
   group('L8_'+tag)
   plate(a+v*7.12-Z*h*.22,u,Z,w*.106,h*.053,6,tint(LEMON,.517))
   group('P8_'+tag)
 for i in BOTH:
  o=p+u*i*r
  for j in range(8):
   q=o+v*d*((j+.5)/8.)
   plate(q+Z*h*.5,v*i,Z,d/8.,h,5,cr)
   plate(q+u*i*.207+Z*(h*.673),v*i,Z,d/8.-.62,h*.204,9,FELS)
   span(q-v*d/16.,q-v*d/16.+Z*h,.816,SALT)
  span(o-Z*1.,o+Z*h,1.381,WET)
  span(o+u*i*1.628,o+u*i*.323+Z*h,1.309,BRONZE)
  span(o+v*d+Z*h,o+Z*h,.912,FERRO)
  span(o+v*d+Z*(h*.53),o+Z*(h*.53),.812,FELS)
  for j in range(3):
   a=o+u*i*(j+.5)*.38+Z*(1.14+j*1.22)
   prism(a,2.4,2.9,.41,1,CREAM,u,v)
def foundry():
 u=-Y;v=X
 tag='DryDock'
 p=V((226.,103.,0.))
 shore(p,u,163.,119.,tag)
 hall(p-u*29.+v*21.,u,53.,78.,33.5,tag,FERRO)
 hall(p+u*26.+v*41.,u,46.,59.,26.7,tag,WET)
 aisle(p-u*67.+v*12.,u,19.,57.,16.2,4,OXIDE,tag)
 stack(p+u*57.+v*71.,72.14,4.6,OXIDE)
 stack(p+u*69.+v*71.,64.,4.4,OXIDE)
 gantry(p+v*19.-u*1.,u,123.,24.,62.,'YardGoliath')
 # East granaries: concrete silos, rear winding machine and gantry chutes.
 tag='Granary'
 q=V((291.,-61.,0.))
 shore(q,u,141.,89.,tag)
 aisle(q+u*39.+v*38.,u,35.,23.,55.4,5,FELS,tag)
 for j in range(5):
  r=q+u*(j*13.69-53.)+v*19.
  h=40.+(j%2)*4.
  profile(r,X,Y,[(.61,6.69),(h-3.36,6.69),(h-1.87,6.71),(h,5.76),(h+1.,1.042)],16,7,SALT,per=2)
  for z in [h-11.6,h-10.4,h-4.84]:
   profile(r,X,Y,[(z,6.734),(z+.653,6.734)],16,1,DARKRED,per=2)
  prism(r+Z*45.1,3.717,4.4,11.947,5,FERRO,u,v)
  for s in BOTH:
   span(r+u*s*1.827+Z*47.,r+u*s*1.827+Z*51.5,.424,BRONZE)
 truss(q-u*56.+v*19.+Z*49.33,q+u*21.+v*19.+Z*49.33,3.61,3.52,24,WET)
 truss(q+u*21.+v*19.+Z*49.33,q+u*38.+v*36.+Z*49.33,3.61,3.52,6,WET)
 # Deep-water cooling tower on the inland side of the southern foundry.
 tag='Steam'
 p=V((8.,-282.,0.));u=-X;v=-Y
 shore(p,u,144.,95.,tag)
 for j,(shift,r,h) in enumerate([(-41.3,24.,62.4),(7.,20.,53.6)]):
  o=p+u*shift+v*42.
  bands=[(h*t,r*(.609+.39*(1.-t*1.478)**2)) for t in [0.,.10,.22,.32,.439,.543,.68,.79,.903,.98,1.]]
  profile(o,X,Y,bands,24,7,FELS if j else SALT)
  profile(o,X,Y,[(h-.71,bands[-1][1]+.27),(h+.854,bands[-1][1]+.496),(h+.854,bands[-1][1]-.683),(h-1.79,bands[-1][1]-.714)],24,1,VIRON)
  cap(o+Z*(h-1.59),X,Y,bands[-1][1]-.86,24,1,COAL)
  for i in range(24):
   d=rz(tau*i/24)@X
   span(o+Z*.44+d*(r+1.39),o+Z*h*.22+d*(bands[2][1]-.11),.901,FELS)
  for k in [7,9]:
   z,r0=bands[k]
   profile(o,X,Y,[(z-.99,r0+.25),(z+.19,r0+.25)],24,1,DARKRED)
 aisle(p+u*39.+v*8.,u,49.,17.,31.,7,WET,tag)
 stack(p+u*53.+v*48.,85.11,5.812,OXIDE)
 stack(p+u*39.+v*48.,76.,5.919,OXIDE)
 # Lamps on the river stand free from the player and restore the reflected horizon.
 tag='Smelter';q=V((-190.,-228.,0.));u=-X;v=-Y
 shore(q,u,112.,87.,tag)
 aisle(q+u*33.+v*9.,u,34.,25.,29.91,6,OXIDE,tag,True)
 hall(q-u*16.+v*7.,u,53.,68.,23.4,tag,WET)
 for i in range(3):stack(q+u*(20.+i*12.36)+v*56.,[62.,87.,74.5][i],4.17,OXIDE)

customs()
foundry()
