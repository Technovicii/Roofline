#!/usr/bin/env python3
"""Original looping sound for three districts, regenerated offline."""
import sys
from pathlib import Path
import subprocess
import numpy as np
S=24000
D=24
N=D*S
T=np.arange(N)/S
F=np.fft.rfftfreq(N,1/S)
R=np.random.default_rng(6404)
P=2*np.pi
def n(h,w):
    phase=R.uniform(0,P,len(F))
    spec=(F/(F+.12*h))**2 / (1+(abs(F-h)/w)**8)
    a=np.fft.irfft(spec*np.exp(1j*phase),n=N)
    return a/a.std()
def wave(c,p=0):return np.sin(P*T*c/D+p)
def pulse(v,start,duration,pan,signal):
    k=np.arange(round(duration*S))
    at=(round(start*S)+k)%N
    env=np.sin(np.pi*k/(len(k)-1))**2
    x=signal(k/S)*env
    v[at,0]+=x*np.sqrt((1-pan)/2)
    v[at,1]+=x*np.sqrt((1+pan)/2)
out=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/"assets/v64/ambience"
out.mkdir(parents=True,exist_ok=True)
for name,layers,side in [
 ("market",[(.022,250,210),(.015,750,645),(.008,1750,1050)],.006),
 ("harbor",[(.021,170,155),(.019,460,420),(.015,1300,800)],.014),
 ("station",[(.018,190,154),(.014,520,480),(.008,2200,1600)],.010)]:
    mono=sum(g*n(a,b) for g,a,b in layers)
    lr=side*(n(650,480)+.32*n(180,130))
    v=np.column_stack((mono+lr,mono-lr))
    if name=="market":
        v*= (.90+.11*wave(3,1)+.15*wave(5))[:,None]
        for j,x in enumerate([1.6,3.8,6,10.4,15.3,18.1,21.3]):
            f=731*(.92 if j%3==0 else 1.)
            pulse(v,x,.19+.04*(j%2),[-.72,.56,.32][j%3],lambda t:.051*(np.sin(P*(f*t+125*t*t))+.26*np.sin(P*f*2.38*t))*np.exp(-4*t))
    elif name=="harbor":
        v*= (.75+.24*wave(5)+.19*wave(7,.8)+.12*wave(11,2))[:,None]
        for j,x in enumerate([.3,5.2,9.9,14.7,20.2]):
            pulse(v,x,.47,[-.64,.62,-.32][j%3],lambda t:.018*np.sin(P*(158*t-24*t*t))*(1+.18*np.sin(P*23*t)))
    else:
        v*= (.77+.13*wave(4,1)+.11*wave(7))[:,None]
        v+=((.013*wave(71*D)+.004*wave(142*D,2))*(.83+.14*wave(2)))[:,None]*[.93,.72]
        for j,x in enumerate([3.1,8.2,12.6,17.2,22.4]):
            pulse(v,x,.22,[-.5,.57][j%2],lambda t:.018*(np.sin(P*312*t)+.31*np.sin(P*585*t))*(1+.43*np.sin(P*40*t)))
    v-=v.mean(axis=0)
    v*=.115/np.sqrt(np.mean(v*v))
    v=.67*np.tanh(v/.67)
    assert np.isfinite(v).all() and abs(v).max()<.60
    pcm=np.asarray(np.round(v*32767),dtype="<i2")
    subprocess.run(["ffmpeg","-loglevel","error","-y","-f","s16le","-ar",str(S),"-ac","2","-i","pipe:","-c:a","libvorbis","-q:a","4",str(out/(name+".ogg"))],input=pcm.tobytes(),check=True)
