"""Bake a seamless RGBA data texture: RG relief vector, B mineral pigment,
A rust/weather mask. All inputs synthetic. Optional/offline; never run at game startup.

Requires NumPy + Pillow. Run from the source folder:
    python tools/industry_finish.py [path_to_output.png]
The A channel is data, not opacity; preserve all channels on Godot import.
"""
import numpy as np
from PIL import Image
from pathlib import Path
import sys

rng = np.random.default_rng(87521442)
N = 512
f = np.fft.fftfreq(N)


def field(x, y=None):
    """Circular spectral smoothing, no wrap seam at any frequency."""
    density=np.exp(-2.*np.pi**2*((x*f[None,:])**2+((y or x)*f[:,None])**2))
    g=np.fft.ifft2(np.fft.fft2(rng.standard_normal((N,N)))*density).real
    return g/g.std()


def norm(v):
    return (v-v.mean())/v.std()


def smooth(a,b,v):
    v=np.clip((v-a)/(b-a),0.,1.)
    return v*v*(3.-2.*v)


# Large capillary patterns, small aggregate and radial chips.
raw = field(.09)
stone = field(.61)
coarse = field(2.2)
bloom = field(8.9)
cloud = field(34.,29.)
scrape = field(.42,14.)
fibre = field(.8,3.6)
runs = field(3.2,30.)
inclusions=smooth(1.18,2.9,norm(1.4*stone+coarse*.63+raw*.28+field(.26)))
soot=norm(.56*field(1.8)+field(4.6)*.49+bloom+cloud*.82+fibre*.27+.41*raw+.22*stone)
spalls=smooth(1.0,1.35,soot)
scars=np.zeros_like(field(1.0))
for j in range(310):
    u = int(rng.uniform(0,N))
    v = int(rng.uniform(0,N))
    l = int(rng.uniform(4,36))
    a = rng.normal(0,.14) if j%6 else rng.uniform(0,np.pi)
    dy = np.arange(-l,l)
    dx = np.round(dy*np.sin(a)+rng.normal(0,.16,len(dy))).astype(int)
    scars[(v+np.round(dy*np.cos(a)).astype(int))%N,(u+dx)%N]=rng.uniform(.18,1.)*(1.-(dy/l)**2)
relief = raw*.034+.042*stone+.14*coarse+.23*bloom+.14*fibre+.048*scrape-.29*spalls-.54*inclusions-.21*scars
slope_x=(np.roll(relief,1,1)-np.roll(relief,-1,1))*.90
slope_y=(np.roll(relief,-1,0)-np.roll(relief,1,0))*.90
pigment=norm(.12*raw+.19*stone+.18*coarse+.19*bloom+.14*field(17.)+.14*cloud+.13*fibre-.55*inclusions-.48*spalls+.58*scars)
weather=norm(.23*raw+.35*stone+.27*coarse+.38*bloom+.55*cloud+.19*fibre+.31*runs+.17*scrape+.35*spalls-.52*scars)
rgba=np.stack([.5+slope_x,.5+slope_y,.51+.16*pigment,.51+.17*weather],axis=2)
out = Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1] / "game/campaign/industry_finish.png"
Image.fromarray(np.uint8(np.rint(np.clip(rgba,.004,.998)*255))).save(out,optimize=True)
