#!/usr/bin/env python3
"""The kart's own sounds besides its engine (tools/make_kart_engine.py), synthesised.

- start.ogg: getting in -- the starter whirring and chugging the engine round,
  then a few firings that catch, rev and settle to the engine loop's tick-over.
  Played once, where the kart is (track_game's mount).
- skid.ogg: tyres sliding -- a squeal over a hiss of rubber, made to go round
  (core.sound_loop): track_game keeps one going for each kart that slides.

Both go to games/track's track_core and a copy to the Inferno's inferno_track,
as engine.ogg does (a sound a mod offers is a file in it). Pure Python to a
.wav, then ffmpeg to a mono .ogg, seeded: the same files every run.

    tools/make_kart_sounds.py
"""
import math
import os
import random
import shutil

from make_loop_sounds import RATE, ROOT, TAU, crossfaded, write


def start(rng, length=1.6):
    """The starter for 0.55 s, then the catch: firings from 8 to 34 a second
    over 0.4 s, a rev, and down to the loop's 30 a second at 60 Hz."""
    n = int(length * RATE)
    out = [0.0] * n
    crank = int(0.55 * RATE)
    # The starter: a whine at 180 Hz under a chug, the engine turned over
    # against its compression eleven times a second.
    for i in range(crank):
        t = i / RATE
        chug = 0.55 + 0.45 * max(0.0, math.sin(TAU * 11.0 * t)) ** 3
        whine = math.sin(TAU * 180.0 * t) * 0.18 + math.sin(TAU * 360.0 * t) * 0.06
        out[i] += (whine + rng.uniform(-1, 1) * 0.25) * chug * min(1.0, t / 0.05)
    # The firings: each a thump at the exhaust's note and a breath of noise,
    # as the loop's are, coming faster as it catches.
    t, phase = 0.55, 0.0
    while t < length - 0.05:
        u = (t - 0.55) / (length - 0.55)
        rate = 8.0 + 60.0 * min(1.0, u / 0.35) if u < 0.55 else 30.0 + 38.0 * max(0.0, 1.0 - (u - 0.55) / 0.3)
        rate = max(rate, 30.0)
        amp = rng.uniform(0.75, 1.0) * (1.0 if u < 0.85 else (1.0 - u) / 0.15 * 0.6 + 0.4)
        start_i = int(t * RATE)
        for i in range(int(0.03 * RATE)):
            if start_i + i >= n:
                break
            e = math.exp(-i / (0.006 * RATE))
            out[start_i + i] += (math.sin(TAU * 95.0 * i / RATE) * 0.8 + rng.uniform(-1, 1) * 0.35) * e * amp
        t += 1.0 / rate
    # And the hum of its harmonics coming up with the revs.
    for i in range(crank, n):
        u = (i - crank) / (n - crank)
        f = 60.0 * (1.0 + 0.5 * math.sin(math.pi * min(1.0, u / 0.7)))
        phase += TAU * f / RATE
        hum = 0.3 * math.sin(phase) + 0.18 * math.sin(2 * phase) + 0.1 * math.sin(3 * phase)
        out[i] += hum * min(1.0, u * 6.0) * (1.0 - 0.6 * max(0.0, u - 0.8) / 0.2)
    lp = 0.0
    for i in range(n):
        lp += (out[i] - lp) * 0.3
        out[i] = lp
    return out


def skid(rng, length=2.0):
    """A squeal near 1 kHz that wavers, over rubber's hiss -- noise with its
    bottom and its top taken off."""
    def squeal(count):
        out = []
        lp = hp_in = hp = 0.0
        phase = 0.0
        wob = rng.uniform(0, TAU)
        for i in range(count):
            t = i / RATE
            white = rng.uniform(-1.0, 1.0)
            lp += (white - lp) * 0.35
            hp = 0.97 * (hp + lp - hp_in)
            hp_in = lp
            f = 980.0 + 70.0 * math.sin(TAU * 3.1 * t + wob) + 35.0 * math.sin(TAU * 7.3 * t)
            phase += TAU * f / RATE
            tone = math.sin(phase) * 0.45 + math.sin(2.02 * phase) * 0.12
            flutter = 0.8 + 0.2 * math.sin(TAU * 13.0 * t + wob)
            out.append((tone * flutter + hp * 0.9) * 0.8)
        return out
    return crossfaded(squeal, length, fade=0.5)


if __name__ == "__main__":
    # The start's peak at 0.24 (0.85 before, 2026-12-06): with the recorded
    # engine (tools/make_kart_engine.py) it was 17 dB over the tick-over that
    # follows it; now a few dB over, so the catch is heard and does not bang.
    for name, samples, level in (("start", start(random.Random(61)), 0.24), ("skid", skid(random.Random(67)), 0.85)):
        first = os.path.join(ROOT, "games", "track", "mods", "track_core", name + ".ogg")
        write(samples, first, level=level)
        copy = os.path.join(ROOT, "games", "inferno", "mods", "inferno_track", name + ".ogg")
        if os.path.lexists(copy):
            os.unlink(copy)
        shutil.copyfile(first, copy)
        print("wrote", os.path.relpath(copy, ROOT))
