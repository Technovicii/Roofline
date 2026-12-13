"""Original procedural ambient underscore for V5 Demo 2, no sampled recordings.

Thirty-two-bar looping arrangements. Requires NumPy and ffmpeg; source has no runtime
dependency on either. Old chapter masters are not rewritten.
"""
from pathlib import Path
import subprocess
import numpy as np

RATE = 32_000
OUT = Path(__file__).resolve().parents[1] / "assets/audio/campaign"
SONGS = [
    {
        "chapter": 10, "bpm": 124, "seed": 125, "warmth": .86,
        "roots": [43,43,40,40,36,36,38,38],
        "chords": [(0,7,11,14),(0,7,11,16),(0,7,10,14),(0,7,10,15),
                   (0,7,11,14),(0,7,11,16),(0,7,9,12),(0,7,10,14)],
        "motif": [[(0,16),(1.5,19),(2.5,21),(3.5,19)],[(.5,16),(2,14),(3.25,11)],
                  [(.5,15),(1.75,19),(3,22)],[(.5,24),(1.5,22),(3,19)],
                  [(0,19),(1,16),(2.5,14)],[(1,16),(2,19),(3.5,23)],
                  [(.5,19),(1.5,16),(2.5,12)],[(1,14),(2,12),(3,9)]],
        "partials": [(1,1,3.3),(2.002,.27,6.9),(3.016,.15,10.8),(4.18,.047,16.)],
    },
    {
        "chapter": 11, "bpm": 132, "seed": 355, "warmth": .56,
        "roots": [40,40,41,41,38,38,35,35],
        "chords": [(0,7,10,14),(0,7,10,12),(0,7,11,14),(0,7,11,16),
                   (0,7,10,17),(0,7,10,14),(0,7,10,13),(0,7,11,13)],
        "motif": [[(0,12),(1,19),(2.5,22),(3,19)],[(.5,14),(1.5,19),(3,24)],
                  [(0,16),(1,19),(2.5,23),(3,19)],[(.5,14),(1.5,19),(2.5,23)],
                  [(0,17),(1,15),(2.5,19),(3,22)],[(.5,17),(1.5,19),(3,14)],
                  [(0,13),(1,19),(2,22),(3.5,19)],[(.5,13),(1.5,19),(3,23)]],
        "partials": [(1,1,5.1),(2.757,.21,9.8),(4.083,.11,15.),(6.21,.07,32.)],
    },
    {
        "chapter": 12, "bpm": 144, "seed": 583, "warmth": .41,
        "roots": [35,35,43,43,40,40,42,42],
        "chords": [(0,7,12,15),(0,7,12,17),(0,7,11,16),(0,7,11,14),
                   (0,7,12,14),(0,7,12,15),(0,7,10,14),(0,7,10,17)],
        "motif": [[(0,19),(1.5,22),(2.75,24)],[(0,27),(1.75,26),(3.5,19)],
                  [(.5,16),(1,19),(2.5,23),(3.5,26)],[(1,23),(2,19),(3.25,14)],
                  [(0,19),(1.5,22),(2.75,24)],[(0,26),(1,27),(2.75,31)],
                  [(.5,17),(1.5,22),(2.5,24)],[(.5,22),(1.5,19),(3,14)]],
        "partials": [(1,1,3.8),(1.501,.18,6.9),(2.004,.22,9.1),(3.09,.08,17.)],
    },
]

def hz(midi):
    return 440 * 2**((midi - 69) / 12)

def render(s):
    bars = 32
    beat = 60 / s["bpm"]
    loop = round(RATE * beat * bars * 4)
    beat = loop / (RATE * bars * 4)
    mix = np.zeros((loop, 2), dtype=np.float64)
    rng = np.random.default_rng(s["seed"])
    chapter = s["chapter"]

    def add(y, start, gain, pan=0):
        i = np.arange(len(y)) + round(start * RATE)
        gains = np.sqrt((1 + np.array([-1, 1]) * pan) * .5)
        np.add.at(mix, i % loop, (gain * y)[:, None] * gains[None, :])

    def oscillator(f, t, phase=0):
        return np.sin(2 * np.pi * f * t + phase)

    def notes(bar, root, bk):
        idx = bar % 8
        part = bar // 8
        pad_balance = [1., .86, 1.18, .97][part]
        for j, interval in enumerate(s["chords"][idx]):
            t = np.arange(round(beat * 5.2 * RATE)) / RATE
            # A soft crossfade overlaps harmonies over the seam, with no click.
            rise = np.sin(np.pi / 2 * np.clip(t / (beat * .80), 0, 1))**2
            fall = np.sin(np.pi / 2 * np.clip((beat * 5.2 - t) / (beat * 1.36), 0, 1))**2
            f = hz(root + interval)
            vib = .19 * oscillator(.52 + j*.057, t)
            carrier = oscillator(f, t, vib) + .35 * oscillator(f * 1.0018, t, j*.89)
            carrier += .14 * s["warmth"] * oscillator(2*f, t, vib * 1.6)
            add(carrier * rise * fall, bk - beat * .68, [.034,.017,.015,.012][j] * pad_balance, [-.04,-.43,.36,.21][j])
        for j, (when, interval) in enumerate(s["motif"][idx]):
            # Establish the landmark motif, open out in the middle, pull
            # back to an airy bridge, then return with a counterpoint.
            if part == 0 and idx < 4 and j % 2 == 1:
                continue
            if part == 2 and j == 1:
                continue
            if part == 3 and idx == 7 and j > 1:
                continue
            t = np.arange(int(1.46 * RATE)) / RATE
            f = hz(root + interval + (12 if part == 2 and j == 0 else 0))
            y = sum(oscillator(f * h, t) * a * np.exp(-t * d) for h, a, d in s["partials"])
            y *= np.minimum(t * 360, 1) * np.clip((1.46 - t) * 14, 0., 1.)
            pan = [-.32,.19,-.12,.39][j]
            v = [.033,.028,.024,.022][j] * [.75, 1., .63, 1.08][part]
            start = bk + when * beat
            add(y, start, v, pan)
            add(y, start + beat * .75, v * .24, -pan)
            add(y, start + beat * 1.50, v * .08, pan)
            if part == 3 and j == 0:
                echo = oscillator(hz(root + s["chords"][idx][2] + 12),t) * np.exp(-t * 5.0) * np.minimum(1, t * 145)
                add(echo, start + beat * .375, .013, -.62 if idx % 2 else .60)

    def groove(bar, root, bk):
        part = bar // 8
        strength = [.66, 1., .40, .92][part]
        for when in ([0,2.75] if chapter == 10 else [0,2.5] if chapter == 11 else [0,1.5,2.75]):
            t = np.arange(int(.22 * RATE)) / RATE
            kick = np.sin(2*np.pi*(43*t+4.4*(1-np.exp(-26*t)))) * np.exp(-t * 19) * np.minimum(1,220*t)
            add(kick, bk + when*beat, .045 * strength)
        for j, when in enumerate([.5,1.5,2.5,3.5]):
            if part == 2 and j % 2 == 0:
                continue
            t = np.arange(int(.115*RATE)) / RATE
            noise = rng.uniform(-1, 1, t.shape)
            noise[1:] -= noise[:-1].copy() * .7
            if chapter == 11:
                noise = noise*.24 + oscillator(1840 + 220 * (j%2), t)*.15
            add(noise * np.exp(-t * (62 if chapter == 11 else 45)) * np.minimum(1, 900*t),
                bk + when*beat, .016 if j in (1,3) else .010, [-.30,.21,-.16,.37][j])
        for j, when in enumerate([0.,1.75,2.75] if chapter != 12 else [0.,.75,1.75,2.5,3.25]):
            t = np.arange(int(.32*RATE)) / RATE
            f = hz(root - 12 + (7 if j == 3 else 0))
            e = np.minimum(t*60, 1) * np.exp(-t*8.9) * np.clip((.32-t)*23,0,1)
            add((oscillator(f,t) + .42*oscillator(2*f,t) + .12*oscillator(3*f,t)) * e,
                bk + when*beat, (.057 if j==0 else .036) * strength)

    for bar in range(bars):
        root = s["roots"][bar%8]
        notes(bar, root, bar*4*beat)
        groove(bar, root, bar*4*beat)

    f = np.fft.rfftfreq(loop, 1/RATE)
    q = np.arange(loop) / loop
    for c in range(2):
        bed = np.fft.irfft(np.fft.rfft(rng.normal(size=loop))
                            * np.minimum(1, f / 28) / np.sqrt(1+(f/210)**4), n=loop)
        mix[:,c] += bed / max(.001, np.std(bed)) * (.004 + .0025*oscillator(3,q,c*.7)) * (1 if chapter<12 else 1.50)
    mix -= mix.mean(axis=0)
    peak = abs(mix).max()
    print(f"{chapter}: {loop/RATE:.3f}s peak source {peak:.3f} seam {abs(mix[-1]-mix[0]).max():.6f}")
    assert abs(mix[-1]-mix[0]).max() < .012
    pcm = np.int16(np.clip(mix/peak*.62,-1,1)*32767).astype("<i2")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "2",
                    "-i", "pipe:0", "-c:a", "libvorbis","-q:a","4", str(OUT/f"chapter_{chapter}.ogg")],
                   input=pcm.tobytes(),check=True)

if __name__ == "__main__":
    for song in SONGS:
        render(song)
