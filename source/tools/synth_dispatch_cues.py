"""Original short courier UI cues. Python 3 standard library; no samples."""
from array import array
from math import exp, pi, sin
from pathlib import Path
import sys
import wave

RATE = 24_000
OUT = Path(__file__).resolve().parents[1]/"assets"/"audio"
SCORES = {
    "dispatch_pickup": [(0, 587.33, .15, .50), (.064, 783.99, .19, .39)],
    "dispatch_deliver": [(0, 659.25, .22, .48), (.064, 880.0, .24, .44), (.130, 1174.66, .35, .38)],
    "dispatch_fail": [(0, 392.0, .23, .47), (.106, 293.66, .33, .38)],
}

def note(t, hz, duration):
    if t <= 0 or t >= duration:
        return 0.
    env = min(1., t/.010) * exp(-t*9.2) * min(1., (duration-t)/.035)
    return env * (sin(2*pi*hz*t) + .16*sin(2*pi*hz*2.005*t) + .034*sin(2*pi*hz*3.03*t))

for kind, tones in SCORES.items():
    track = array("h")
    duration = max(start+dur for start, _, dur, _ in tones) + .025
    for i in range(round(duration * RATE)):
        t = i/RATE
        track.append(round(21_000*sum(note(t-start, f, dur)*v for start,f,dur,v in tones)))
    if sys.byteorder != "little":
        track.byteswap()
    with wave.open(str(OUT / (kind+".wav")), "wb") as f:
        f.setparams((1,2,RATE,0,"NONE","not compressed"))
        f.writeframes(track.tobytes())
