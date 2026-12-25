"""Old Harbour / storm paint, original procedural trim sheet. Python3: numpy Pillow scipy.
u goes right, v goes up. All slots boxed by 6 px edge bleed. Exports albedo
as sRGB, ORM and tangent normals as non-colour. No image or font downloads.
Run next to quayside.py. Units of visual scale indicated by each plate.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter as blur, zoom, maximum_filter
from PIL import Image
out=Path(__file__).resolve().parent.parent
seed=np.random.default_rng(740031)
N=244
def noise(h,w=None):
 w=w or h
 a=seed.normal(0,1,(h,w))
 return zoom(a,(N/h,N/w),order=1)
y,x=np.mgrid[N-1:-1:-1,0:N]/(N-1.)
t=np.minimum(np.minimum(x,1-x),np.minimum(y,1-y))
def band(f,width,edge=.002):
 return np.clip((width+edge-np.abs(f))/edge,0,1)
def vec(a):return a[...,None] if isinstance(a,np.ndarray) and a.ndim==2 else a
def mix(a,b,f):return a+(np.asarray(b)-a)*vec(np.clip(f,0,1))
def dist(f):return abs((f+.5)%1-.5)
def grain():
 return (.51*noise(7)+.3*noise(34)+.15*noise(78)+.18*noise(N))
def rim(r=.046):
 return np.maximum(band(x-r,.009),np.maximum(band(x-(1-r),.009),np.maximum(band(y-r,.009),band(y-(1-r),.009))))
def rgb(v):return np.array(v,dtype=float)/255.
def rgbfill(v):return np.ones((N,N,3))*rgb(v)
def stack(k):
 pore=grain()
 flake=noise(24)*.42+noise(118)*.3+noise(N)*.1
 broad=noise(5)
 tape=noise(5,88)*.44+noise(8,188)*.23
 salt=noise(15,110)*.27+noise(42,138)*.14
 age=np.clip(pore*.42+flake*.44+salt*.26+np.exp(-y*9)*.39+np.exp(-t*50)*.47-.29,0,1)
 punch=np.sqrt((abs(x-.5)-.431)**2+(abs(y-.5)-.431)**2)
 b=rgbfill([202,211,206]); h=pore*.065; r=.39+.072*pore; m=np.ones_like(y)*.82;ao=np.ones_like(y)
 if k==0: # electrogalvanized fittings
  b*=vec(1+pore*.119+tape*.116)
  m=m-.42*age
  r+=.16*age;h+=.081*salt
 elif k in [1,2,10]: # pigmented enamel, welded brow, red primer
  bar=(k==2)*(band(t-.023,.005)+band(t-.05,.002)*.6)
  fastener=(k==2)*(band(punch,.017))
  oxide=np.clip(age*(4.1 if k==10 else 1.8)-(.55 if k==10 else .84),0,1)
  edge=np.exp(-t*65)
  b=rgbfill([235,231,218]); b*=vec(.98+.069*pore+.036*tape)
  b=mix(b,rgb([194,113,63])*(1+vec(flake)*.28),oxide)
  b=mix(b,rgb([86,82,78]),bar*.85+age*.12+edge*.33)
  b=mix(b,rgb([228,223,210]),fastener*.8)
  h=h*.45-.11*oxide-.08*bar+.26*fastener
  m=m*.03+.13*fastener+.33*band(oxide-.55,.12)
  r=.548+.11*age+.15*oxide+.032*tape-.1*fastener
  ao=ao-.14*bar-.09*edge
 elif k in [3,7]: # six-course salt brick / four-course granite
  rows=6 if k==3 else 4
  v=y*rows
  u=x*(3 if k==3 else 2)+(np.floor(v)%2)*.5
  joints=np.minimum(dist(u)*1.95,dist(v))
  grout=band(joints+flake*.004,.022,.009)
  randombrick=np.sin(34*np.floor(u)+78*np.floor(v)+5)*.6+.34*np.cos(21*np.floor(u)+19*np.floor(v))
  b=rgbfill([211,190,163] if k==3 else [214,214,209])*vec(1.+randombrick*.10+.061*pore)
  b=mix(b,rgb([87,91,86]),grout*.80+np.exp(-joints*12)*.16)
  ao=ao-.19*grout-.09*np.exp(-joints*22)
  h=.087*pore+.039*randombrick-.19*grout-.08*np.exp(-joints*18)
  m*=0;r=.811+.05*pore
 elif k in [4,6,9]: # reflective cold / linen blinds / clerestory. No painted light directions.
  b=rgbfill([89,139,160] if k!=6 else [180,158,124])
  m=m*.09; h*=.085;r=.22+.062*age+.03*tape
  join=band(dist(x*4),.016)
  panels=np.cos(np.floor(8*x)*6.5+18)*.36+np.sin(np.floor(x*8)*5.7)*.49
  blind=np.clip((y-.32-.32*panels-.18*np.floor(2*x)+.049*noise(2,3))*20,0,1)
  if k==6:blind=np.clip((y-.098-.10*panels)*21,0,1)
  if k==9:blind=np.zeros_like(y)
  b=mix(b,rgb([193,181,148]),blind*(.55 if k==6 else .24))
  b*=vec(1.+.16*panels+.047*tape+.14*blind*np.sin(2*np.pi*y*20)-join*.29)
  edge=np.exp(-t*32)
  b*=vec(1.-.36*edge+.05*salt-.11*age)
  frame=band(y-.77,.019) if k==9 else join*.26
  b=mix(b,rgb([34,48,56]),frame)
  h+=.125*frame+.052*blind*np.sin(2*np.pi*y*20); r+=.08*blind
  m+=frame*.39
 elif k==5: # galvanized standing seam / panel
  rib=band(dist(x*9),.093,.055)
  bead=band(dist(x*9)-.124,.039)
  b=rgbfill([214,223,216])*vec(.97+.047*tape+.067*pore+.11*bead-.194*rib-.21*age)
  ao=ao-.15*rib
  r=.49+.098*age+.04*salt;m=m*.23+.16*bead
  h=.032*pore-.301*rib+.12*bead
 elif k==8: # roofing felt. Two staggered runs.
  pitch=y*3
  seam=np.minimum(dist(x*2+.34*np.floor(pitch)),dist(pitch))
  line=band(seam,.013,.012)
  b=rgbfill([203,207,198])*vec(.972+.106*pore+.065*broad-.22*line)
  ao=ao-.117*line
  r=.662+.133*pore; m=m*0;h=.08*pore-.136*line
 elif k==11: # painted oxide / diagonal industrial stripe plate
  stripe=band(dist((x-.21*y)*4),.215)
  b=mix(rgbfill([51,63,67]),rgb([238,189,81]),stripe)
  b=mix(b,rgb([121,102,91]),np.clip(age*1.9-.4,0,1))
  m=m*.089;r=.61+.1*age;h=.065*pore
 elif k==12: # roll-down shutter
  line=band(dist(y*12),.101,.015); bead=band(dist(y*12-.108),.06)
  b=rgbfill([191,205,199])*vec(1+pore*.062-.208*line+.064*bead-.19*age)
  ao=ao-.18*line;r=.47+.08*tape+.09*age;m=m*.32;h=.031*pore-.2*line+.083*bead
 elif k==13: # wet lower margin below the tide ledge
  salinity=np.clip((.47+.014*noise(3,7)+pore*.021-y)*14+.154,0,1)
  b=mix(rgbfill([183,179,157]),rgb([79,96,83]),salinity)
  b*=vec(1.+.12*pore+.17*tape-.29*age)
  m=m*.02;r=.811-.409*salinity+.06*salt;h=.135*pore+.087*age
 elif k==14: # perforated grill, no alpha
  row=y*18.
  hole=band(((dist(x*17+.5*np.floor(row)))**2+dist(row)**2)**.5,.266,.067)
  lip=band(t-.039,.011)
  b=rgbfill([187,194,191])*vec(.98-.68*hole+.078*lip+.07*pore)
  ao=ao-.37*hole;m=m*.54;r=.41+.29*hole+.11*age
  h=.042*pore-.226*hole+.14*lip
 else: # treadplate with crossed oblong punches
  u=x*11;v=y*11;row=np.floor(v)
  sgn=(-1)**((row+np.floor(u))%2)
  a=u%1-.5;c=v%1-.5
  metal=band(((a+c*sgn)**2*8+(a-c*sgn)**2)**.5,.45,.09)
  b=rgbfill([195,195,185])*vec(.933+.129*metal+.069*pore-.156*age)
  m=m*.85;r=.512+.10*age-.161*metal;h=.044*pore+.204*metal
 gy,gx=np.gradient(blur(h,.82))
 n=np.stack([-gx*2.04,gy*2.04,np.ones_like(x)],axis=-1)
 n=.5+.5*n/np.linalg.norm(n,axis=-1,keepdims=True)
 orm=np.stack([ao,r,m],axis=-1)
 return [np.pad(np.uint8(np.clip(a*255+.5,0,255)),((6,6),(6,6),(0,0)),mode='edge') for a in (b,orm,n)]
tiles=[stack(k) for k in range(16)]
for i,key in enumerate(['Base','ORM','Normal']):
 atlas=np.vstack([np.hstack([tiles[k][i] for k in range(j,j+4)]) for j in range(0,16,4)])
 Image.fromarray(atlas).save(out/('HarbourCoats_'+key+'.png'),optimize=False,compress_level=5)
 print(key,atlas.shape)
