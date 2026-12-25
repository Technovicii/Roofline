"""One seamless physical field for the existing horizontal Quay grit and
Pitted render UVs. No photographic or online inputs. Output is data, not sRGB.
XY: tangent normal RG, Z: mineral value, W: local roughness.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates,gaussian_filter
from PIL import Image
root=Path(__file__).resolve().parent.parent
rng=np.random.default_rng(180286)
N=1024
v,u=np.mgrid[0:N,0:N]/float(N)
def grain(a,b=None):
 b=b or a
 return map_coordinates(rng.normal(size=(a,b)),[a*v,b*u],order=1,mode='grid-wrap')
def smooth(a,x,y):return np.clip((a-x)/(y-x),0,1)
def dist(x):return abs(((x+.5)%1.)-.5)
def blur(x,s):return gaussian_filter(x,s,mode='wrap')
pore=grain(N)*.32+grain(241)*.33+grain(96)*.24+grain(35)*.13
salt=grain(23)*.5+grain(75)*.25+grain(150)*.3
debris=smooth(grain(280)+grain(189)*.46+grain(578)*.35,1.14,1.91)
trowel=grain(622,19)*.18+grain(106,17)*.6+grain(53,8)*.21
age=grain(7)*.45+grain(13)*.28+grain(39)*.21+grain(81)*.14
# Staggered stone returns: contact cracks and one-sided millimetre lips.
row=v*4;col=u*3+.5*(np.floor(row)%2)
joints=np.minimum(dist(row)*.75,dist(col))
grout=1.-smooth(joints-salt*.00178,.003,.009)
rim=np.exp(-joints*54)
chip=blur(smooth(1.126-joints*11+age*.17+debris*.14+pore*.22,1.084,1.36),1.42)
incr=.018*np.sin(127.*np.floor(row)+53.*np.floor(col)%3)
wet=1.-smooth(age+.071*salt+.041*pore+.146*chip,-.064,.12)
moss=1.-smooth(age-.064*salt+.124*pore,-.41,-.17)
h=.056*pore+.103*debris+.018*trowel-.226*grout-.089*rim-.074*chip+.04*salt+incr
dry=.52+.071*pore+.044*age-.176*grout-.039*rim+.057*debris+.034*salt-.071*chip+.024*trowel+incr
value=np.clip(dry*(1.-.116*wet-.062*moss),0,1)
rough=np.clip(.635-.305*wet-.087*moss+.055*debris+.11*rim+.054*salt+.069*pore,.183,.862)
g=blur(h,.9)
gx=.5*(np.roll(g,-1,axis=1)-np.roll(g,1,axis=1))
gy=.5*(np.roll(g,-1,axis=0)-np.roll(g,1,axis=0))
n=np.stack([-gx*3.92,gy*3.92,np.ones_like(u)],axis=-1)
n=.5+.5*n/np.linalg.norm(n,axis=-1,keepdims=True)
field=np.stack([n[:,:,0],n[:,:,1],value,rough],axis=-1)
Image.fromarray(np.uint8(255*field+.5)).save(root/'TideSlab.png')
