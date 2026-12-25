"""ROOFLINE V7 / two-over-one herringbone, shared by flight & work garments.
Generate offline with Python 3, numpy and Pillow. No external textures.
R,G = slopes in tangent (GL) space; B = wax wear and yarn exposure, neutral .5.
The field is generated on a torus to filter cleanly on the seams.
"""
from pathlib import Path
from PIL import Image
import numpy as np
N=2048
x=np.arange(N,dtype='f')/N; y=x[:,None]
t=2*np.pi
rng=np.random.default_rng(820610)
def dyed(scale):
    vals=rng.standard_normal((scale,scale),dtype='f')
    tex=(x*scale)
    a=tex.astype(np.int32)
    b=(a+1)%scale
    u=tex-a
    u=(u*u*(3.-2.*u)).astype('f')
    q=vals[:,a]+u*(vals[:,b]-vals[:,a])
    return (q[a]+u[:,None]*(q[b]-q[a]))
w=dyed(9)*.52+dyed(17)*.39+dyed(32)*.29+dyed(69)*.14
slub=dyed(145)
p= x*192+.042*np.sin(y*t*5)+.05*slub
q= y*192+.045*np.cos(x*t*6)-.032*slub
f=np.floor(p+.5)
r=np.floor(q+.5)
k=(f + r)%3!=0
sx=(.5+.5*np.cos(t*p))**.45
sy=(.5+.5*np.cos(t*q))**.52
h=np.where(k,sx*(.67+.18*np.sin(t*p/3.)+.15*sy)+.15*sy,sy*(.8+.12*np.cos(t*q/3.)+.08*sx)+.22*sx)
h+=.10*(slub+.62*w)+.038*np.sin(t*(p*3.-2*q))
h+=.13*np.cos(t*(x-y)*6.)+.26*np.sin(t*(x+.08*np.sin(t*y*2.))*6.)
def slope(axis):
    d=np.roll(h,1,axis)-np.roll(h,-1,axis)
    return np.clip(128.+d*(99. if axis else -99.),28.,228.).round().astype('uint8')
# Separated deep and shallow creases make a subtle uneven sheen at 1–3 metres.
b=np.clip(128+22*w+4*slub+13*(h-.61),54.,198.).astype('uint8')
im=Image.fromarray(np.stack([slope(1),slope(0),b],axis=2))
im.save(Path(__file__).resolve().parent.parent/'swallow_weave.png',compress_level=7)
