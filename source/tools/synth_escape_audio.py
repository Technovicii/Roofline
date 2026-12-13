"""Original synthesized escape sound effects; standard library only."""
import array, math, sys, wave
from pathlib import Path
RATE=24000
OUT=Path(__file__).resolve().parents[1]/"assets"/"audio"
TAU=2*math.pi

def write(name,seconds,signal):
    values=array.array("h",(round(32767*max(-1.,min(1.,signal(i/RATE)))) for i in range(round(seconds*RATE))))
    if sys.byteorder!="little": values.byteswap()
    with wave.open(str(OUT/(name+".wav")),"wb") as stream:
        stream.setparams((1,2,RATE,0,"NONE","not compressed"))
        stream.writeframes(values.tobytes())

def swell(t,seconds,rise=.008):
    return max(0.,min(1.,t/rise,(seconds-t)/.028))*math.exp(-max(0.,t)*6.7)

def chime(t,phrase):
    return sum(g*swell(t-start,n)*(.8*math.sin(TAU*(pitch*(t-start)+bend*(t-start)**2))
       +.19*math.sin(TAU*2.03*pitch*(t-start))) for start,n,pitch,bend,g in phrase if start<=t<=start+n)

def pulse(t):
    low=0.
    for i in range(9):
        due=((i+8)*2/3)%6
        d=(t-due)%6
        for delay,amp in [(0,.24),(.15,.13)]:
            x=d-delay
            if 0<=x<.40:
                low+=amp*math.sin(TAU*(51*x+1.8*(1-math.exp(-18*x))))*swell(x,.40,.015)
    return low+.022*math.sin(TAU*64*t)*(.60+.40*math.cos(TAU*t*4/6))
write("escape_pulse",6,pulse)
write("escape_pickup",.39,lambda t:chime(t,[(0,.26,523,9,.24),(.075,.26,784,-5,.23),(.15,.22,1046,0,.17)]))
write("escape_threat",.53,lambda t:chime(t,[(0,.25,219,-62,.22),(.13,.36,165,-33,.25)]))
write("escape_caught",.75,lambda t:chime(t,[(0,.5,178,-81,.34),(.18,.5,100,-22,.24)]))
