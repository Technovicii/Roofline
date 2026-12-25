#!/usr/bin/env python3
"""Make the original quiet mono near-field ambiences. Requires ffmpeg."""
from array import array
import math
from pathlib import Path
import random
import subprocess
import sys


RATE = 24000
LENGTH = 14
TAIL = round(RATE * .42)
OUT = Path(__file__).resolve().parents[1] / "assets/v64/places"
TAU = math.tau


def write_loop(name, kind):
    rng = random.Random(61417 + kind * 707)
    drift = center = hiss = 0.
    count = RATE * LENGTH
    raw = array("f")
    splashes = [(.66, .21), (3.81, .16), (5.09, .21), (8.66, .14), (11.72, .19), (13.85, .13)]
    for i in range(count + TAIL):
        t = i / RATE
        noise = rng.uniform(-1., 1.)
        drift += (noise - drift) * .013
        center += (noise - center) * .075
        hiss += (noise - hiss) * .29
        if kind == 0:  # West ford: thin water against distant timber.
            churn = .48 + .15 * math.sin(TAU * .56 * t + .3) + .07 * math.sin(TAU * 1.21 * t)
            drop = min(.72, sum(.65 * math.exp(-abs(t - start) / width) for start, width in splashes))
            value = (hiss - .51 * center) * (churn + .5 * drop) + center * .33 * churn + drift * .28
        elif kind == 1:  # Seven Berth: softer swell and short sand/rope frictions.
            swell = .24 + .42 * ((1. + math.sin(TAU * .29 * t - .7)) * .5) ** 2
            grain = max(0., math.sin(TAU * .29 * t + .82)) ** 6
            rope = math.sin(TAU * (132 * t + .6 * math.sin(TAU * .74 * t))) * grain * .013
            value = (center * .53 + drift * .88) * swell + (hiss - center) * .24 * grain + rope
        elif kind == 2:  # Service vent: low motor with broad, unfussy air noise.
            swell = .37 + .075 * math.sin(TAU * .45 * t) + .03 * math.sin(TAU * 1.7 * t)
            phase = TAU * (88 * t + .08 * math.sin(TAU * .77 * t))
            blades = math.sin(phase) * .017 + math.sin(2 * phase + .2) * .004
            value = (center + drift * .8) * swell + blades
        elif kind == 3:  # Shallow drip below the salt loading windows.
            ribbon = .4 + .09 * math.sin(TAU * .81 * t)
            taps = max(0., math.sin(TAU * (.94 * t + .26 * math.sin(TAU * .34 * t)))) ** 15
            value = (hiss - .7 * center) * ribbon + (hiss-center) * .68 * taps + drift*.21
        elif kind == 4:  # Pump room: subdued motor and intermittent suction.
            phase = TAU * (69 * t + .035*math.sin(TAU * 1.14*t))
            thump = .6 + .4 * math.sin(TAU * 4.26*t-.4)
            bubbling = .6 + .4 * math.sin(TAU * (.44*t+.2*math.sin(TAU*.22*t)))
            value = .038*math.sin(phase)*thump + .012*math.sin(2*phase) + (.3*drift + .23*center)*bubbling
        else:  # Rainfall on glass, plus soft drops from the lower gutter.
            tinkle = max(0., math.sin(TAU * (1.69*t+.23*math.sin(TAU*.45*t)))) ** 20
            diffuse = .39 + .05*math.sin(TAU*.31*t) + .06*math.sin(TAU*.17*t+.3)
            value = (hiss-.62*center)*diffuse + center*.27 + tinkle*.29*(hiss-center)
        raw.append(value)

    for i in range(TAIL):
        slope = .5 + .5 * math.cos(math.pi * i / (TAIL - 1))
        raw[i] = raw[i + count] * slope + raw[i] * (1 - slope)
    raw = raw[:count]
    # Blend both immediate neighbours toward the same seam value. The
    # broader overlap above retains the natural motion of the swell.
    delta = (raw[-1] - raw[0]) * .5
    for i in range(RATE // 200):
        softness = .5 + .5 * math.cos(math.pi * i / (RATE // 200 - 1))
        raw[i] += delta * softness
        raw[-1-i] -= delta * softness
    rms = math.sqrt(sum(x*x for x in raw) / count)
    gain = min(.103 / rms, .72 / max(map(abs, raw)))
    pcm = array("h", (round(x * gain * 32767.) for x in raw))
    if sys.byteorder != "little":
        pcm.byteswap()
    OUT.mkdir(parents=True, exist_ok=True)
    subprocess.run([
        "ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "pipe:0",
        "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "5", str(OUT / (name + ".ogg")),
    ], input=pcm.tobytes(), check=True)
    print(f"{name}: {LENGTH}s, RMS {20*math.log10(rms*gain):.2f} dBFS, seam {abs(raw[0]-raw[-1])*gain:.5f}")


if __name__ == "__main__":
    names = ("west-timber", "seven-berth", "service-vent", "salt-rill", "pump-beat", "rain-eaves")
    requested = sys.argv[1:] or names
    for name in requested:
        if name not in names:
            sys.exit(f"Unknown cue: {name}")
        write_loop(name, names.index(name))
