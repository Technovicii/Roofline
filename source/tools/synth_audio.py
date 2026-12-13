"""Generate original game sounds with Python 3 and NumPy; no network or samples."""
from pathlib import Path
import wave
import numpy as np

R = 24000
rng = np.random.default_rng(2718)
out = Path(__file__).resolve().parents[1] / "assets/audio"

def timeline(d):
    return np.arange(round(R*d)) / R

def noise(n, high=4500, low=130):
    w = rng.normal(size=n)
    f = np.fft.rfftfreq(n, 1/R)
    w = np.fft.irfft(np.fft.rfft(w) / np.sqrt(1+(f/high)**6) * (f / (low+f)), n=n)
    return w/(np.std(w)+1e-6)

def tone(t, freq, fall=0.0, phase=0.0):
    return np.sin(2*np.pi*(freq*t + fall*t*t/2) + phase)

def save(name, y):
    y = np.tanh(y)
    if y.ndim == 1:
        y = y[:, None]
    with wave.open(str(out/f"{name}.wav"), "wb") as f:
        f.setparams((y.shape[1],2,R,0,"NONE","not compressed"))
        f.writeframes(np.int16(np.clip(y, -1, 1)*32767).astype("<i2").tobytes())

t = timeline(12)
common = noise(len(t), 160, 15)
swell = .50 + .25*tone(t, 1/12) + .13*tone(t, 5/12, phase=1.4)
stereo = []
for i in range(2):
    stereo.append((common*.053 + noise(len(t), 510, 45)*.027)*swell
                  + .015*(tone(t, 56, phase=i*.39) + .28*tone(t, 109+2/12, phase=i*.6)))
save("city_air", np.stack(stereo, 1))

for i in range(1, 4):
    t = timeline(.27)
    thump = tone(t, 112+7*i,-225) * np.exp(-31*t)
    heel = noise(len(t), 1700+i*290, 100)*np.exp(-35*t)
    toe_t = np.maximum(t-.038,0)
    grit = noise(len(t), 5500, 800)*np.exp(-41*toe_t)*(t>.038)
    save(f"shoe_{i}", (.3*thump+.18*heel+.07*grit)*np.minimum(t*400,1))

for name, d, low, high, strength, strike in [
    ("roll",.51,150,1700,.31,68),("slide",.64,260,4700,.24,82),
    ("grip",.32,360,3850,.22,128),("wall",.29,310,5750,.33,115),
    ("land",.24,80,1800,.37,73),("jump",.26,240,4300,.22,105)]:
    t = timeline(d)
    env = np.sin(np.pi*np.minimum(1,t/d))**1.4 if name == "slide" else np.exp(-t*(9 if name == "roll" else 18))
    y = noise(len(t),high,low)*strength*env
    y += .22*tone(t,strike,-140)*np.exp(-35*t)
    if name in ("grip","roll","wall"):
        for delay in ([.052,.19] if name == "roll" else [.085]):
            s = np.maximum(t-delay,0)
            y += noise(len(t),1800,230)*np.exp(-26*s)*(t>delay)*.11
    save(name,y*np.minimum(t*320,1)*np.minimum(1,(d-t)*140))

for name, freqs in [("split",[494,740,988]),("archive",[392,523,659,1047])]:
    t = timeline(.77)
    y = np.zeros(len(t))
    for i, hz in enumerate(freqs):
        delay=.057*i
        s=np.maximum(t-delay,0)
        y+=(.17*tone(s,hz)+.041*tone(s,hz*2.006))*np.exp(-9*s)*np.minimum(s*155,1)
    save(name,y*np.minimum((.77-t)*45,1))
