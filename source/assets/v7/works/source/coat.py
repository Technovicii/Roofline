"""Verdigris: seamless 1 m tile, packed tangent slopes (RG) + finish variation (B).
Offline asset build only. Requires Python 3, numpy, Pillow. No external inputs.
"""
from pathlib import Path
import numpy as np
from PIL import Image
rng=np.random.default_rng(735619)
size=512
F=np.fft.fftfreq(size)
y,x=np.meshgrid(F,F,indexing='ij')
def band(dx,dy):
    weight=np.exp(-((x*dx)**2+(y*dy)**2)*6.)
    plane=np.fft.ifft2(np.fft.fft2(rng.normal(size=x.shape))*weight).real
    return plane/(np.std(plane)+1.e-5)
def step(a,lo,hi):
    t=np.clip((a-lo)/(hi-lo),0.,1.);return t*t*(3.-2.*t)
def grad(h,axis):
    return (np.roll(h,-1,axis)-np.roll(h,1,axis))*.5
# Tempered sheet: directional rolling, water traces, salt freckles, occasional
# hairline abrasion. IFFT loops exactly and all height taps use wrapped edges.
pore=band(1.3,1.4);wave=band(9.,11.);drip=band(5.,63.)*.77+band(43.,75.)*.86+.26*band(2.,24.)
brush=band(16.,.9)
oxide=step(drip+.42*wave+.21*pore,1.22,1.83)
etch=step(.43*wave+pore,1.75,2.42)*step(drip,.16,.91)
scratch=np.zeros_like(x)
for _ in range(232):
    a,b=rng.integers(0,size,size=2)
    length=int(rng.uniform(3,88))
    vx,vy=np.cos(q:=rng.uniform(0.,np.pi)),np.sin(q)
    for i in range(length):
        X,Y=a+i*vx,b+i*vy
        for u in range(2):
            for v in range(2):
                scratch[(int(Y)+v)%size,(int(X)+u)%size]+=np.sin(np.pi*i/length)*(1-abs(X-int(X)-u))*(1-abs(Y-int(Y)-v))
height=.09*pore+.07*brush+.09*wave-.32*scratch-.21*etch+.19*oxide
n=np.stack((-grad(height,1),grad(height,0),np.ones_like(height)),axis=2)
n/=np.linalg.norm(n,axis=2)[:,:,None]
v=.5-.24*oxide+.06*brush-.06*etch+.14*scratch+.04*wave+.07*drip+.037*pore
out=np.concatenate((n[:,:,:2]*.5+.5,v[:,:,None]),axis=2)
Image.fromarray(np.rint(255.*np.clip(out,0.,1.)).astype(np.uint8)).save(Path(__file__).resolve().parents[1]/'Verdigris.png',optimize=True)
