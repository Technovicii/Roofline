"""Generate original seamless chapter scores with Python 3, NumPy and ffmpeg."""
from pathlib import Path
import io
import subprocess
import sys
import wave
import numpy as np

R = 24000
L = 16.0
N = int(L * R)
t = np.arange(N)/R
root = Path(__file__).resolve().parents[1] / "assets/audio/campaign"
root.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(703)
scores = [
    (43, (0, 7, 12, 15, 17), 0.56, 0.39),
    (48, (0, 4, 7, 9, 14), 0.48, 0.22),
    (39, (0, 5, 7, 13, 15), 0.33, 0.76),
    (42, (0, 3, 7, 10, 14), 0.80, 0.42),
    (45, (0, 7, 12, 16, 19), 0.65, 0.55),
    (45, (0, 3, 7, 14, 15), 0.64, 0.72),  # Rail.
    (41, (0, 2, 7, 10, 14), 0.76, 0.84),  # Foundry.
    (47, (0, 5, 7, 9, 16), 0.42, 0.36),   # Wind piers.
    (38, (0, 7, 12, 14, 21), 0.47, 0.34), # Polar array.
]

def sin(freq, shift=0.0):
    return np.sin(2*np.pi*freq*t + shift)

def hz(midi):
    return round(440*2**((midi-69)/12)*L)/L

first = int(sys.argv[1]) if len(sys.argv)>1 else 1
for chapter,(root_note, scale, brightness, machine) in enumerate(scores):
    rgb = rng.normal(size=N)
    f = np.fft.rfftfreq(N,1/R)
    air = np.fft.irfft(np.fft.rfft(rgb) / np.sqrt(1+(f/(260+180*brightness))**4), n=N)
    air /= np.std(air)
    bed = (air*.009 + sin(hz(root_note-12))*.029) * (0.6 + .3*sin(2/L))
    stereo = [bed.copy(),bed.copy()]
    for i,interval in enumerate(scale[:4]):
        for c in range(2):
            freq = hz(root_note+interval)
            sigma = (int(phase := i+c+chapter) % 7) / 7
            drift = sin((i+1)/L,sigma) * (.24+brightness*.38)
            blend = .56 + .31*sin((i%2+1)/L,sigma)
            stereo[c] += (sin(freq, phase+drift) + (brightness*.23)*sin(freq*2, i*.4+drift)) * blend * (.027-i*.004)
    for beat in range(8):
        t0 = ((beat * 2.0 + 0.13*(beat % 2)) + .28) % L
        dur = t - t0
        dt = np.maximum(dur,0)
        note = scale[(beat*3 + chapter) % len(scale)]
        freq = hz(root_note+note+(12 if beat%4 else 24))
        env = np.minimum(dt*90,1)*np.exp(-dt*(1.9+machine*.35))
        atom = (np.sin(2*np.pi*freq*dt)+.23*np.sin(2*np.pi*freq*2.006*dt)) * env
        volume = (.015 + brightness*.021) * (1.0 if beat%2==0 else .69)
        stereo[(beat+chapter)%2] += atom*volume
        stereo[(beat+chapter+1)%2] += atom*volume*.64
    y = np.stack(stereo,axis=-1)
    buf = io.BytesIO()
    with wave.open(buf, "wb") as writer:
        writer.setparams((2,2,R,0,"NONE","not compressed"))
        writer.writeframes(np.int16(np.clip(y,-1,1)*(32767*2.4)).astype("<i2").tobytes())
    if chapter+1 < first: continue
    subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-f","wav","-i","-",
                    "-c:a","libvorbis","-q:a","3",str(root / f"chapter_{chapter+1}.ogg")],
                    input=buf.getvalue(),check=True)
