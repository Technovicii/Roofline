"""Original deterministic short foley; regenerate with Python 3 + NumPy."""
import wave
from pathlib import Path
import numpy as np
here=Path(__file__).resolve().parent.parent
sr=24000

def lp(noise,alpha):
    out=np.zeros_like(noise); acc=0.
    for i,v in enumerate(noise):
        acc+=alpha*(v-acc);out[i]=acc
    return out

def write(path,data):
    peak=float(np.max(np.abs(data)))
    assert 0.0<peak
    scaled=(.58*np.tanh(1.3*data/peak)*32767).astype('<i2')
    with wave.open(str(here/path),'wb') as f:
        f.setparams((1,2,sr,len(scaled),'NONE','not compressed'))
        f.writeframes(scaled.tobytes())

for family in ['tile','metal','salt','timber']:
    for variant in range(3):
        r=np.random.default_rng(5309+['tile','metal','salt','timber'].index(family)*129+variant*31)
        n=round(sr*({'tile':.180,'metal':.230,'salt':.185,'timber':.198}[family]))
        t=np.arange(n)/sr
        raw=r.standard_normal(n)
        lows=lp(raw,.046)
        mids=lp(raw,.24)-lows
        bright=raw-lp(raw,.32)
        bite=np.minimum(t/.0028,1)*np.exp(-t*(23+variant*2.))
        bump=(np.sin((61+variant*9)*t*2*np.pi)*np.exp(-t*36.)+lows)*bite*.39
        rubber=.49*mids*bite + np.roll(mids,350+variant*42)*np.minimum(t/.02,1)*np.exp(-t*55.)*.16
        if family=='tile':
            tail=.18*mids*np.exp(-t*20)+.08*np.sin((292+variant*27)*t*2*np.pi)*np.exp(-t*47)
        elif family=='metal':
            tail=.18*bright*np.exp(-t*41)
            for j,hz in enumerate([289,522,1048,1961]):
                tail += .13/(1+j*.3)*np.sin(hz*(1+.042*variant)*t*2*np.pi)*np.exp(-t*(21+j*11))
        elif family=='salt':
            tail=.018*bright*np.exp(-t*12)
            for n_click in range(37):
                a=r.uniform(.004,.112)
                ht=r.uniform(1700,5500)
                at=t-a
                tail+=r.uniform(.035,.175)*np.exp(-np.maximum(0,at)*r.uniform(110,370))*np.sin(2*np.pi*ht*np.maximum(0,at))*(at>0)
        else:
            tail=.12*mids*np.exp(-t*11)+.15*np.sin((190+variant*16)*t*2*np.pi)*np.exp(-t*26)+.11*np.sin((376+variant*11)*t*2*np.pi)*np.exp(-t*31)
        write(f'{family}_{variant+1}.wav',(bump+rubber+tail)*np.clip((t[-1]-t)*35,0,1)*np.clip(t*400,0,1))
