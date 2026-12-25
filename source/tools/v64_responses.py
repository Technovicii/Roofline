#!/usr/bin/env python3
"""Offline synthesis of original audio for the three visible response instruments."""
from pathlib import Path
import sys
import wave
import numpy as np

SR = 32000
TAU = 2 * np.pi
ROOT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / "assets/v64/response"
ROOT.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(6431)
t = np.arange(int(SR * 1.38)) / SR

def add(signal, at, hz, gain, decay, metallic=0):
    local = np.maximum(t-at, 0)
    body = np.sin(TAU*hz*local)
    body += metallic*np.sin(TAU*hz*2.17*local)*np.exp(-local*4.1)
    ring = (1-np.exp(-local*900))*np.exp(-local*decay)
    return signal+gain*body*ring

def contact(signal, at, gain, decay, cutoff):
    local=np.maximum(t-at, 0)
    noise=rng.normal(size=t.size)
    smooth=np.convolve(noise, np.hanning(cutoff)/np.hanning(cutoff).sum(), mode="same")
    return signal+gain*smooth*(1-np.exp(-local*1850))*np.exp(-local*decay)

for name in ("market","harbor","station"):
    y=np.zeros(t.size)
    if name=="market":
        # Three modes of a small cast-metal bell, not a music cue.
        y=contact(y,.015,.11,75,9)
        for hz,gain,decay,metal in ((486.,.31,6.8,.39),(711.,.14,9.1,.27),(1231.,.072,17.,.13)):
            y=add(y,.022,hz,gain,decay,metal)
    elif name=="harbor":
        # Pin then latch: low wooden thump and two short steel modes.
        for at,gain in ((.012,1.),(.213,.57)):
            y=contact(y,at,.21*gain,70,17)
            y=add(y,at,136.,.24*gain,15.2,.46)
            y=add(y,at,313.,.13*gain,22,.66)
        y=add(y,.227,609.,.075,21,.17)
    else:
        # Contactors pick up, then a low transformer hum runs down.
        for at,gain in ((.018,1.),(.123,.82),(.281,.68)):
            y=contact(y,at,.25*gain,44,5)
            y=add(y,at,312.,.14*gain,31,.33)
        y=add(y,.289,101.,.14,6.4,.31)
        y=add(y,.325,202.,.085,11.2,.13)
    y*=np.minimum(1., np.maximum(0., (t[-1]-t)*19.))
    y*= .61/max(.001,float(abs(y).max()))
    assert np.isfinite(y).all() and y[0]==0 and y[-1]==0
    with wave.open(str(ROOT / (name+".wav")), "wb") as w:
        w.setparams((1,2,SR,len(y),"NONE","not compressed"))
        w.writeframes(np.round(y*32767).astype("<i2").tobytes())
    print(name, len(y), "samples", round(float(np.sqrt(np.mean(y*y))),4), "RMS")
