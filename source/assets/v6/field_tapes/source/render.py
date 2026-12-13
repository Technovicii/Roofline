"""Original location foley for 《逆风之城》, no sampled recordings.
Run with a Python containing NumPy, SciPy and an ffmpeg executable on PATH.
A shared tape transport, different mechanisms/air columns at each stop.
"""
from pathlib import Path
from subprocess import run
import numpy as np
from scipy import signal
from math import pi
S=32000
ROOT=Path(__file__).resolve().parents[1]
T=6.50
N=round(S*T)
t=np.arange(N)/S
tau=2*pi
rng=np.random.default_rng(7309)
def noise(lo,hi):
    SOS=signal.butter(3,[lo,hi],fs=S,btype='bandpass',output='sos')
    a=signal.sosfilt(SOS,rng.normal(size=N)); return a/max(.0001,a.std())
def add(a,pan=0):
    global bed
    q=(pan+1)*pi/4
    bed[0]+=np.cos(q)*a
    bed[1]+=np.sin(q)*a
def env(on,length,attack):
    x=np.maximum(0,t-on)
    return np.exp(-x/length)*(1-np.exp(-x/attack))
def bell(on,f,amp,pan,dec=.82,ratio=(1.,2.012,3.03,4.137),attack=.003):
    a=np.zeros(N)
    for i,r in enumerate(ratio):
        if f*r>S*.45: continue
        curve=env(on,dec/(1+.29*i),attack)
        a+=np.sin(tau*f*r*(t-on)+.14*i)*curve/(1+.97*i)
    add(a*amp,pan)
def hit(on,f,amp,pan=0,dec=.13):
    bell(on,f,amp,pan,dec,(1.,1.68,3.11,5.43),.0012)
    add(broad*env(on,.012,.0003)*amp*.5,pan)
def bump(center,span): return np.exp(-((t-center)/span)**2)
def osc(freq): return np.sin(np.cumsum(np.broadcast_to(freq,(N,)))*(tau/S))
def mix(k):
    global bed
    bed=np.zeros((2,N))
    air=noise(130,940)
    for side in [-.85,.85]: add(noise(500,8200)*.0016+noise(60,320)*.009,side)
    hit(.11,590,.074,.26,.015); hit(.16,336,.085,.17,.056)
    if k==0:
        # Toothed escapement, an uneven bearing, and the five-second knock.
        for n in range(23):
            p=.34+n*.255+rng.uniform(-.008,.008)
            hit(p,330+n%2*52,.069 if n%2==0 else .044,.32*np.cos(n),.057)
            hit(p+.036,850,.024,.22,.041)
        for p in [.47,5.47]:
            hit(p,94,.39,-.21,.41); hit(p+.093,265,.23,.14,.27)
            bell(p+.009,1160,.061,.4,.54,(1.,1.0017,2.26))
        add(osc(78+1.1*np.sin(t*5))*.036+air*.014,-.23)
    elif k==1:
        # Wind bridge: unstable flue harmonics over stereo air turbulence.
        for f,c,spread,pan in [(310,2.28,1.37,-.5),(465,3.04,1.58,.4),(620,4.1,1.4,-.18)]:
            wind=bump(c,spread)
            pitch=f*(.985+.015*wind+.004*np.cos(t*7.1)+.002*np.sin(t*11.2))
            add(wind*(.087*osc(pitch)+.026*noise(f*.94,f*1.05)),pan)
        add(.032*air*(.4+bump(1.7,.97)+bump(4.15,1.25)),np.sin(.7*t)*.7)
    elif k==2:
        # Crystalline fractures fan from left to right; deliberately inharmonic.
        for j,when in enumerate([.53,1.28,1.55,2.05,2.9,3.72,4.51,5.09]):
            p=-.86+j*.23
            f=[1110,891,1418,1223,1827,1499,1109,817][j]
            bell(when,f,.14,p,.66,(1.,1.006,2.67,3.57,4.42),.0013)
            for n in range(8):
                start=when+rng.exponential(.12)
                hit(start,rng.uniform(1300,3300),rng.uniform(.009,.034),p,.021)
        add(noise(170,470)*.019)
    elif k==3:
        # Large school observatory bell, two nearly coincident upper modes.
        for u in [.52,2.84]:
            bell(u,207,.24,-.24,2.28,(1.,2.,2.005,2.37,3.06,4.01,5.91,8.3))
            hit(u,529,.057,-.35)
            bell(u+.109,414,.043,.48,2.41,(1.,1.003,2.11))
        add(air*.015+.012*noise(2700,4800)*bump(4.5,.94),.56)
    elif k==4:
        # No artificial speech. Keying click, squelch, two-tone receipt.
        for u in [.41,2.95]:
            hit(u,414,.09,0,.04); hit(u+1.6,410,.15,.1,.05)
            gate=np.clip((t-u)*60,0,1)*np.clip((u+1.6-t)*90,0,1)
            add(gate*noise(290,3100)*(.014+.013*(1.+np.sin(t*32))),.24)
            add(gate*.016*osc(175+11*np.sin(t*2)),-.15)
            for j,f in enumerate([1013.,764.]):
                bell(u+.77+j*.26,f,.17,.03,.148,(1.,3.),.011)
        hit(5.17,241,.109,.08);hit(5.3,492,.075,.04)
    elif k==5:
        # Steel ropes, their partials changing in the after-storm breeze.
        for i,f in enumerate([98.,146.9,123.3,73.4,195.8]):
            when=.24+i*.87
            string=env(when,1.08,.009)
            tone=0.
            for n in range(1,10):
                tone+=osc(f*n*(1.+.00069*n*n+.012*string+.002*np.cos(t*12)))/(n**1.23)
            add(.143*string*tone,.74*np.sin(i*1.3))
            hit(when,488,.06,-.18)
        add(air*.016,.42)
    elif k==6:
        # Platform bells before the carriage wheels accelerate away.
        bell(.38,659,.21,.11,.51,(1.,1.0009,2.02,3.64))
        bell(.76,494,.24,.12,.67,(1.,1.0012,2.02,3.64))
        speed=np.clip((t-1.0)/4.4,0,1)
        rush=bump(3.42,1.66)
        pan=-.72+speed*1.44
        add(rush*(noise(90,1400)*.035+noise(42,190)*.05+osc(119+speed*167)*.036),pan)
        u=1.25
        while u<5.8:
            hit(u,164,.15,-.75+.28*u,.13)
            hit(u+.106,197,.12,-.75+.28*u,.12)
            u+=.61/(1+.27*(u-1.25))
    # Diffuse reflections. A short onset and a feathered end keep seeking clean.
    for delay,gain in [(.039,.115),(.083,.09),(.149,.083),(.209,.049),(.327,.032)]:
        n=int(S*delay)
        bed[:,n:]+=gain*bed[::-1,:-n]
    bed*=np.minimum(1,t/.032)*np.clip((T-t)/.72,0,1)
    bed=signal.sosfilt(signal.butter(2,52,btype='high',fs=S,output='sos'),bed)
    bed=np.tanh(bed*(.106/np.sqrt(np.mean(bed*bed))))*.84
    dst=ROOT/('%02d.ogg'%k)
    run(['ffmpeg','-nostdin','-v','error','-f','f32le','-ar',str(S),'-ac','2','-i','pipe:0','-c:a','libvorbis','-q:a','5','-y',str(dst)],input=bed.T.astype('<f4').tobytes(),check=True)
    print(k,dst.stat().st_size, np.round(20*np.log10([np.max(abs(bed)),np.sqrt(np.mean(bed*bed))]),2))
broad=noise(320,5730)
for k in range(7): mix(k)
