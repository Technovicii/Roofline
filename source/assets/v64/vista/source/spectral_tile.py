"""Looping, two-swell directional normal tile; no external texture.
python3 spectral_tile.py [output directory]
"""
import numpy as np
from build_headlands import OUT, save
rng=np.random.default_rng(644201)
n=256
x,z=np.meshgrid(np.fft.fftfreq(n)*n,np.fft.fftfreq(n)*n)
k=np.sqrt(x**2+z**2)+1.e-9
sx,sz=x/k,z/k
angle=np.arctan2(x,z)
swell=(sx*.22+sz*.97)**6+.17*(sx*.87-sz*.45)**4+.055
amp=np.exp(-80/(k*k)-k*k/4200)*np.sqrt(swell)/k**1.67
h=np.fft.fft2(rng.normal(size=(n,n)))*amp
def slope(s):
    a=np.fft.ifft2(h*1j*s).real
    return np.rint(127.5+41*a/np.std(a)).clip(0,255).astype(np.uint8)
d=np.stack((slope(x),slope(z),slope(k**2*1j),np.full((n,n),255,dtype='uint8')),axis=2)
save(OUT/'chop.png',n,n,d.tobytes())
