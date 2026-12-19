#!/usr/bin/env python3
"""l'Ospite heard: its arrival out of the breach (a rumble, the air drawn in, a boom and its roar); its orb thrown (a wet whoosh with a purr under it) and bursting (a slap of goo, droplets falling
after it, a thump). Pure Python to a .wav, then ffmpeg to a mono .ogg in games/lab/mods/lab_core. Seeded.

    tools/make_ospite_sounds.py
"""
import math
import os
import random
import struct
import subprocess
import tempfile
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "games", "lab", "mods", "lab_core")


def lowpass(xs, cut):
    """One pole; `cut` the corner in Hz, a number or a function of the sample's index."""
    out, y = [], 0.0
    for n, x in enumerate(xs):
        c = cut(n) if callable(cut) else cut
        a = 1 - math.exp(-2 * math.pi * c / RATE)
        y += a * (x - y)
        out.append(y)
    return out


def save(name, xs):
    peak = max(abs(x) for x in xs) or 1
    xs = [x / peak * .85 for x in xs]
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as fh:
        tmp = fh.name
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", round(x * 32767)) for x in xs))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-ac", "1", "-ar", str(RATE), "-map_metadata", "-1",
                    os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(tmp)
    print(f"{name}.ogg  {len(xs) / RATE:.2f} s")


def splash():
    rng = random.Random(73)
    n = int(.6 * RATE)
    noise = [rng.uniform(-1, 1) for _ in range(n)]
    # the slap: noise closing from bright to dull as it dies
    slap = lowpass(noise, lambda i: 4000 * math.exp(-i / RATE / .08) + 350)
    out = [s * math.exp(-i / RATE / .11) * min(1, i / 40) for i, s in enumerate(slap)]
    for i in range(n):                                   # the thump
        t = i / RATE
        out[i] += .9 * math.sin(2 * math.pi * (55 + 60 * math.exp(-t / .03)) * t) * math.exp(-t / .07)
    for _ in range(9):                                   # droplets: little falling bloops
        at, f0, long = rng.uniform(.06, .42), rng.uniform(700, 1400), rng.uniform(.03, .06)
        amp, ph = rng.uniform(.15, .35), 0.0
        for i in range(int(long * RATE)):
            t = i / RATE
            ph += 2 * math.pi * f0 * (1 - .55 * t / long) / RATE
            k = int(at * RATE) + i
            if k < n:
                out[k] += amp * math.sin(ph) * math.sin(math.pi * t / long)
    return out


def throw():
    rng = random.Random(74)
    n = int(.45 * RATE)
    noise = [rng.uniform(-1, 1) for _ in range(n)]
    hiss = lowpass(noise, lambda i: 300 + 2200 * (i / n))
    hiss = [h - l for h, l in zip(hiss, lowpass(hiss, 250))]
    out = []
    for i in range(n):
        t = i / RATE
        env = math.sin(math.pi * min(1, t / .45)) ** 1.5
        purr = math.sin(2 * math.pi * (95 + 25 * t) * t + 2 * math.sin(2 * math.pi * 23 * t))
        out.append(env * (1.3 * hiss[i] + .45 * purr * math.exp(-t / .25)))
    return out


def arrive():
    """Its arrival, 6 s, with the breach (lab: "arrive"): a rumble rising out of the floor with crackles in it and the
    air drawn in, a boom at 2.9 s when it comes through, its roar, the rumble dying away."""
    rng = random.Random(75)
    n, flash = int(6.0 * RATE), 2.9
    noise = [rng.uniform(-1, 1) for _ in range(n)]
    low = lowpass(lowpass(noise, 90), 90)
    suck = lowpass(noise, lambda i: 200 + 2500 * min(1, i / (flash * RATE)) ** 2)
    suck = [a - b for a, b in zip(suck, lowpass(suck, 150))]
    out = []
    for i in range(n):
        t = i / RATE
        rise = min(1, t / flash) ** 1.6 if t < flash else math.exp(-(t - flash) / 1.4)
        v = 7 * low[i] * (.2 + .8 * rise) + .8 * suck[i] * (min(1, t / flash) ** 3 if t < flash else 0)
        v += .25 * math.sin(2 * math.pi * (32 + 18 * min(1, t / flash)) * t) * rise
        if t >= flash:                                   # the boom
            d = t - flash
            v += 1.6 * math.sin(2 * math.pi * (38 + 90 * math.exp(-d / .05)) * d) * math.exp(-d / .5)
            v += .9 * noise[i] * math.exp(-d / .08)
        out.append(v)
    for _ in range(70):                                  # crackles, thicker as it comes
        at = flash * rng.random() ** .6 + (rng.random() * 2.5 if rng.random() < .25 else 0)
        k0 = int(at * RATE)
        for i in range(int(.006 * RATE)):
            if k0 + i < n:
                out[k0 + i] += rng.uniform(-1, 1) * .8 * math.exp(-i / (.0015 * RATE))
    roar = lowpass([0.0] * 0 + [math.fsum(math.sin(2 * math.pi * f * (i / RATE) * (1 + .03 * math.sin(2 * math.pi * 5 * i / RATE)))
                                         for f in (88, 131, 177, 263)) for i in range(int(1.8 * RATE))], 700)
    k0 = int((flash + .12) * RATE)
    for i, v in enumerate(roar):
        t = i / RATE
        env = min(1, t / .12) * math.exp(-max(0, t - .4) / .6)
        if k0 + i < n:
            out[k0 + i] += .55 * v * env * (.8 + .4 * rng.random())
    return out


if __name__ == "__main__":
    save("ospite_splash", splash())
    save("ospite_throw", throw())
    save("ospite_arrive", arrive())
