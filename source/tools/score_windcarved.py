"""Synthesize the original Wind-Carved score. No samples, text-to-music or external audio.
Run from the game source using Python/NumPy/SciPy and FFmpeg (libvorbis).
"""
from pathlib import Path
import math, subprocess
import numpy as np
from scipy.signal import butter, sosfilt

ROOT=Path(__file__).resolve().parents[1]
DEST=ROOT/'assets/v6/story_audio'
DEST.mkdir(parents=True,exist_ok=True)
RATE=44100
rng=np.random.default_rng(619036)
TAU=2*np.pi

def pitch(m): return 440.*2.**((m-69)/12.)

def piano(m,h,vel):
    sample=int(RATE*h)
    t=np.arange(sample,dtype=np.float64)/RATE
    f=pitch(m)
    y=np.zeros_like(t)
    for k,weight in enumerate([1.,.29,.19,.11,.062,.037,.022,.014],1):
        if f*k>5800: break
        frequency=f*k*math.sqrt(1+.00015*k*k)
        p=TAU*frequency*t
        y+=weight*np.exp(-t*(.77+.24*k)*(1+max(0,m-58)*.011))*(.54*np.sin(p)+.46*np.sin(p*(1+.00052*k)+.06*k))
    e=(1-np.exp(-t*300))*np.minimum((h-t)*17.,1.)
    y+=.035*vel*rng.normal(0.,1.,sample)*np.exp(-t*91.)*np.minimum(1.,t*950)
    return vel*y*e

def glass(m,h,vel):
    t=np.arange(int(RATE*h))/RATE
    f=pitch(m); y=np.zeros_like(t)
    for k,w,e in [(1.,1.,1.3),(2.006,.44,2.3),(2.78,.17,3.8),(4.02,.115,4.8),(7.2,.032,6.8)]:
        y+=w*np.sin(TAU*f*k*t+.17*np.sin(17.9*t))*np.exp(-t*e)
    return y*vel*np.minimum(t*272,1)*np.minimum((h-t)*17.,1.)

def clouds(m,h,vel,swell=1.0):
    t=np.arange(int(h*RATE),dtype=np.float64)/RATE
    f=pitch(m); y=np.zeros_like(t)
    for detune,p in [(-.0031,.2),(-.0012,.44),(.0015,1.9),(.0038,3.3)]:
        ph=TAU*f*(1+detune)*t+.45*np.sin(TAU*(4.3+p*.17)*t)+p
        for k,w in [(1.,.60),(2.,.26),(3.,.145),(4.,.064),(5.,.037)]:
            y+=w*np.sin(k*ph+p*k*.14)
    e=np.sin(np.pi/2*np.minimum(t/(1.36*swell),1.))**2
    e*=np.sin(np.pi/2*np.minimum((h-t)/(1.77*swell),1.))**2
    y*=.24*vel*(.89+.11*np.sin(.69*t+.7))*e
    return y

def warm_bass(m,h,vel):
    t=np.arange(int(h*RATE),dtype=np.float64)/RATE
    ph=TAU*pitch(m)*t
    e=np.minimum(t*45,1.)*np.exp(-t*1.23)*np.minimum((h-t)*7.,1.)
    return vel*e*(.77*np.sin(ph)+.21*np.sin(2*ph)+.08*np.sin(3*ph))

def drum(kind,vel):
    t=np.arange(int(RATE*.43))/RATE
    if kind=='bass':
        signal=(np.sin(TAU*(39*t+.90*(1-np.exp(-28*t))))+.20*np.sin(TAU*85*t))*np.exp(-t*11.)
    else:
        high=kind=='hat'
        b=sosfilt(butter(2,[3200.,8500.] if high else [370.,3100.],btype='bandpass',fs=RATE,output='sos'),rng.normal(0.,1.,len(t)))
        signal=b*np.exp(-t*(40. if high else 13.))*.9
        if not high: signal+=.4*np.sin(TAU*171*t)*np.exp(-19*t)
    return signal*vel*np.minimum(t*190,1)

def add(a,at,y,pan=0):
    n=a.shape[0]
    loc=int(at*RATE)%n
    amp=np.array([np.sqrt((1.-pan)/2.),np.sqrt((1.+pan)/2.)])
    run=min(len(y),n-loc)
    a[loc:loc+run]+=y[:run,None]*amp
    if run<len(y): a[:len(y)-run]+=y[run:,None]*amp

def render(name,bpm,chords,motif,style):
    beat=60/bpm
    duration=beat*32
    result=np.zeros((round(duration*RATE),2),dtype=np.float64)
    motifs={'dawn':.94,'street':.64,'silver':.50,'glass':.65,'records':.38,'storm':.33,'coda':.83}
    depth=motifs[style]
    for bar in range(8):
        a=bar*4*beat
        chord=chords[bar//2]
        for i,m in enumerate(chord):
            add(result,a+(i*.12-.27),clouds(m,5.75*beat,.028+(.008 if style=='glass' else 0),.75 if style=='storm' else 1.),(-.53+i*.34))
        bass=chord[0]-12
        if style in ['street','silver','storm']:
            for k,where in enumerate((0,1.5,2.5,3.33) if style=='storm' else (0,1.5,2.75)):
                add(result,a+where*beat,warm_bass(bass+(12 if k==2 else 0),beat*1.22,.072 if style=='storm' else .052))
            for n in range(8):
                add(result,a+n*.5*beat,drum('hat',.028 if n%2 else .019),(-1)**n*.35)
            for t in (0.,1.5,2.75) if style=='storm' else (0.,2.):
                add(result,a+t*beat,drum('bass',.128 if style=='storm' else .088))
            for t in (1.,3.):
                add(result,a+t*beat,drum('snare',.055 if style=='storm' else .036),.17)
        else:
            add(result,a,warm_bass(bass,2.9*beat,.042),-.11)
        if style in ['silver','glass','street']:
            for k,t in enumerate((.24,1.28,2.22,3.44)):
                add(result,a+t*beat,glass(chord[(k+bar)%len(chord)]+12,beat*1.9,.031+(.011 if style=='glass' else 0)),(-1)**k*.46)
        if bar in (0,2,4,6):
            for j,(point,note) in enumerate(motif[bar//2]):
                stem=glass if style=='glass' and j%2 else piano
                add(result,a+point*beat,stem(note,3.65*beat,depth*.091*(1-.076*j)),(-.22+.12*j))
    # Short asymmetric cross-channel reflections with cyclic addressing. Both
    # reflections and sustain wrap with the bar grid; no dead-air on repeat.
    dry=result.copy()
    for d,mix in [(.092,.16),(.217,.12),(.359,.08),(.573,.055),(.803,.032)]:
        result+=np.roll(dry[:,::-1],round(RATE*d),axis=0)*mix
    # Guard low bass and peaks while preserving dynamic balance by theme.
    result=sosfilt(butter(2,32,btype='highpass',fs=RATE,output='sos'),np.concatenate((result[-4410:],result)),axis=0)[4410:]
    result=np.tanh(result*1.21)*.90
    encode(name,result)

def encode(name,a):
    raw=np.clip(a*32767,-32767,32767).astype('<i2').tobytes()
    subprocess.run(['ffmpeg','-hide_banner','-loglevel','error','-y','-f','s16le','-ar',str(RATE),'-ac','2','-i','-',
                    '-c:a','libvorbis','-q:a','4','-metadata','artist=ROOFLINE original score',
                    '-metadata',f'title=Wind-Carved / {name}',str(DEST/f'{name}.ogg')],input=raw,check=True)
    print(name,round(len(a)/RATE,2),'s',round(float(np.max(np.abs(a))),3),'peak')

# Motif: rising fourth and step down, then left unresolved until the coda.
first=[[(.56,69),(1.52,74),(2.69,72)],[(0.,65),(1.21,69),(3.,67)],[(.63,69),(1.54,74),(3.23,77)],[(.5,72),(1.41,69),(2.64,67)]]
light=[[(0.,72),(1.34,76),(2.63,74)],[(.43,67),(1.71,72),(3.,71)],[(.3,72),(1.32,76),(3.26,79)],[(.26,74),(1.53,72),(3.48,67)]]
minor=[[50,57,65,72],[46,53,60,69],[53,60,65,69],[48,55,62,67]]
major=[[48,55,64,71],[45,52,60,67],[53,60,69,76],[55,62,67,74]]
high=[[54,61,69,76],[50,57,64,73],[57,64,69,76],[52,59,64,71]]
low=[[50,57,65,72],[45,52,60,67],[46,53,60,69],[48,55,62,67]]
render('dawn',79,minor,first,'dawn')
render('street',101,minor,first,'street')
render('silver',127,high,light,'silver')
render('glass',76,high,light,'glass')
render('records',71,low,first,'records')
render('storm',140,low,first,'storm')
render('coda',82,major,light,'coda')
# A non-speech tape start, quieter than the ambience.
t=np.arange(int(RATE*1.3))/RATE
h=sosfilt(butter(2,[300,3200],btype='bandpass',fs=RATE,output='sos'),rng.normal(0,1,len(t)))
click=.095*np.sin(2400*t)*np.exp(-125*t)
y=.022*h*np.minimum(t*33,1)*np.exp(-t*2.1)+click
encode('tape',np.column_stack((y*.88,y)))
