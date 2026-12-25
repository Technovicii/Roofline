"""ROOFLINE / 昼燕: original synthetic cloth, thermal and brake cues.
No extracted game or commercial sound recordings. Offline, 44.1 kHz mono.
"""
from pathlib import Path
import random, wave, struct
from math import sin, cos, exp, pi, tanh
ROOT = Path(__file__).resolve().parent.parent
SR=44100
def sculpt(kind, length, seed):
    r=random.Random(seed)
    lop=bed=detail=0.0
    out=[]
    for j in range(round(length*SR)):
        t=j/SR
        u=t/length
        hiss=r.uniform(-1,1)
        lop+=.107*(hiss-lop)
        bed+=.025*(hiss-bed)
        detail+=.39*(hiss-detail)
        breeze=lop-bed
        k=1.-exp(-t*74)
        if kind=='sail':
            y=(2.3*breeze+.26*(detail-lop))*k*exp(-u*3.1)
            for centre,pitch in ((.018,181),(.057,265),(.145,371),(.166,522)):
                v=t-centre
                if v>0:
                    y+=(.31*sin(2*pi*pitch*v)+.37*hiss)*exp(-38*v)*(1-exp(-v*880))
            y+=.21*k*sin(2*pi*(99*t+190*t*t))*exp(-u*5)
        elif kind=='lift':
            y=(2.3*breeze+.42*bed)*sin(pi*u)**1.45
            y+=sin(pi*u)**2*(.11*sin(2*pi*(245*t+220*t*t))+.045*sin(2*pi*(486*t+426*t*t)))
        elif kind=='crown':
            # The little brass reed settles after the elastic line. Quieter
            # than the deploying hinge; no high electronic confirmation beep.
            y=(1.32*breeze+.08*(detail-lop))*k*exp(-u*4.5)
            for t0,base,power in ((.009,490,.18),(.041,657,.13),(.044,981,.042)):
                v=t-t0
                if v>0:
                    ring=sin(2*pi*(base*v+1.35*(1-exp(-v*11.))))
                    y+=(ring*power+.081*hiss*exp(-v*119))*exp(-v*16)*(1-exp(-v*195))
            y+=.08*bed*sin(pi*u)**2
        else:
            y=2.2*breeze*k*exp(-u*2.4)*(.76+.13*sin(2*pi*27*t))
            y+=k*.21*sin(2*pi*(208*t-158*t*t))*exp(-u*4.)
            y+=.18*(detail-lop)*exp(-((t-.14)/.04)**2)
        out.append(tanh(y)*min(1,(1-u)*12))
    scale=25900./max(abs(v) for v in out)
    with wave.open(str(ROOT/(kind+'.wav')),'wb') as out_wav:
        out_wav.setparams((1,2,SR,len(out),'NONE','none'))
        out_wav.writeframes(struct.pack('<%dh'%len(out),*(round(v*scale) for v in out)))
for i,(cue,span) in enumerate((('sail',.45),('lift',.92),('flare',.37),('crown',.315))):sculpt(cue,span,8603+i)
