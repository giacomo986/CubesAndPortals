#!/usr/bin/env python3
"""The kart's engine: a small two-stroke, synthesised at five speeds.

A two-stroke fires once a turn, so its note is the revs over 60: 50 a second
at a 3000 tick-over, 233 at 14000. One loop pitched from idle to the top
sounds like a recording played fast -- its pipe's ring and its hiss go up with
it, where a real engine's stay put. So there are five loops, each made at its
own revs (RPMS), and track_game plays them together, each pitched only a
little (at most about 1.25 either way) and faded into its neighbours with the
revs (engine1 .. engine5, core.sound_loop_gain / sound_loop_pitch).

Each loop: a sharp pressure pulse a firing, none quite like the last (a
little earlier or later, stronger or weaker; at tick-over now and then one
missing, the two-stroke's burble), rung through fixed resonances -- the
expansion chamber's boom, the silencer's honk, the metal's ring-ding -- with
a rasp of noise after each firing; the higher the revs, the more of the
upper ones (the pipe "on the pipe"). Each tone and firing lands in a ring
(tools/make_loop_sounds.py), a whole number of firings in the loop, and the
filters go round it twice, so there is no seam.

    tools/make_kart_engine.py            # engine1..5.ogg to track_core and inferno_track
    tools/make_kart_engine.py --preview FILE.wav
                                         # a rev from idle to the top and back, mixed as
                                         # track_game mixes them, to hear before the game
"""
import math
import os
import random
import shutil
import struct
import sys
import wave

from make_loop_sounds import RATE, ROOT, TAU, ring_add, whole, write

RPMS = (3000, 5000, 7500, 10500, 14000)
LENGTH = 2.0


def resonate(ring, freq, q, gain):
    """`ring` through a two-pole band pass at freq (round the ring twice, so
    its start is settled), scaled by gain."""
    w = TAU * freq / RATE
    alpha = math.sin(w) / (2 * q)
    b0, a1, a2 = alpha / (1 + alpha), -2 * math.cos(w) / (1 + alpha), (1 - alpha) / (1 + alpha)
    n = len(ring)
    out = [0.0] * n
    x1 = x2 = y1 = y2 = 0.0
    for _ in range(2):
        for i in range(n):
            x = ring[i]
            y = b0 * (x - x2) - a1 * y1 - a2 * y2
            x2, x1, y2, y1 = x1, x, y1, y
            out[i] = y * gain
    return out


def loop(rpm, rng):
    n = int(LENGTH * RATE)
    fire = whole(rpm / 60.0, LENGTH)
    count = round(fire * LENGTH)
    period = RATE / fire
    hi = (rpm - RPMS[0]) / (RPMS[-1] - RPMS[0])    # 0 at tick-over, 1 at the top
    pulse = [0.0] * n
    rasp = [0.0] * n
    rough = 0.35 - 0.25 * hi                       # firing to firing, rougher slow
    for j in range(count):
        if hi < 0.2 and rng.random() < 0.07:       # a missed firing at tick-over
            continue
        start = int(j * period + rng.gauss(0, 0.025 * period))
        amp = max(0.2, rng.gauss(1.0, rough))
        # the pressure pulse: up in a few samples, down over a fifth of a turn
        rise, fall = 4, max(8, int(0.2 * period))
        shape = [i / rise for i in range(rise)] + [math.exp(-3.0 * i / fall) for i in range(int(fall * 2.5))]
        ring_add(pulse, start, [v * amp for v in shape])
        # the rasp: a breath of noise after it
        tau = 0.35 * period
        ring_add(rasp, start, [rng.uniform(-1, 1) * amp * math.exp(-i / tau) for i in range(int(tau * 4))])
    # no DC: the pulses' mean taken off
    mean = sum(pulse) / n
    pulse = [v - mean for v in pulse]
    # the resonances, fixed whatever the revs; the upper ones come in as they rise
    body = [0.0] * n
    for freq, q, g in ((140.0, 1.2, 1.0), (330.0, 2.5, 0.55 + 0.6 * hi),
                       (780.0, 3.5, 0.25 + 0.55 * hi), (1900.0, 5.0, 0.08 + 0.25 * hi)):
        for i, v in enumerate(resonate(pulse, freq, q, g)):
            body[i] += v
    for freq, q, g in ((1200.0, 0.9, 0.10 + 0.12 * hi), (3200.0, 1.5, 0.05 + 0.10 * hi)):
        for i, v in enumerate(resonate(rasp, freq, q, g)):
            body[i] += v
    # a little of the bare pulse for the bite; then a soft clip, as a pipe saturates
    out = [math.tanh(1.6 * (b + 0.05 * p)) for b, p in zip(body, pulse)]
    # the clip is lopsided: its offset and the rumble under the firing taken
    # off (a high pass at 35 Hz, round the ring twice)
    mean = sum(out) / n
    hp = prev = 0.0
    c = math.exp(-TAU * 35.0 / RATE)
    for _ in range(2):
        for i in range(n):
            x = out[i] - mean
            hp = c * (hp + x - prev)
            prev = x
            out[i] = hp
    peak = max(abs(v) for v in out) or 1.0
    return [v / peak for v in out]


# ------------------------------------------------- the mix, as track_game does

def revs(k):
    """The revs at a fraction k of the kart's top speed (track_game: rpm)."""
    return RPMS[0] + (RPMS[-1] - RPMS[0]) * min(1.0, max(0.0, k)) ** 0.8


def mix(rpm):
    """For each loop: its gain and its pitch at these revs (track_game: mix)."""
    gains = [0.0] * len(RPMS)
    if rpm <= RPMS[0]:
        gains[0] = 1.0
    elif rpm >= RPMS[-1]:
        gains[-1] = 1.0
    else:
        i = max(j for j, r in enumerate(RPMS) if r <= rpm)
        t = (rpm - RPMS[i]) / (RPMS[i + 1] - RPMS[i])
        gains[i], gains[i + 1] = math.cos(t * math.pi / 2), math.sin(t * math.pi / 2)   # equal power
    return [(g, rpm / r) for g, r in zip(gains, RPMS)]


def preview(loops, path):
    """Idle 1 s, up to the top in 4 s, held 1.5 s, let off down in 2.5 s, idle 1 s."""
    def k_at(t):
        if t < 1.0:
            return 0.0
        if t < 5.0:
            return (t - 1.0) / 4.0
        if t < 6.5:
            return 1.0
        if t < 9.0:
            return 1.0 - (t - 6.5) / 2.5
        return 0.0
    total = 10.0
    pos = [0.0] * len(loops)
    out = []
    for s in range(int(total * RATE)):
        v = 0.0
        for i, (g, p) in enumerate(mix(revs(k_at(s / RATE)))):
            ring = loops[i]
            n = len(ring)
            a = pos[i]
            i0 = int(a)
            fr = a - i0
            if g > 0:
                v += g * (ring[i0 % n] * (1 - fr) + ring[(i0 + 1) % n] * fr)
            pos[i] = (a + p) % n
        out.append(v)
    peak = max(abs(v) for v in out) or 1.0
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(v / peak * 0.8 * 32767)) for v in out))
    print("wrote", path)


if __name__ == "__main__":
    loops = [loop(r, random.Random(70 + i)) for i, r in enumerate(RPMS)]
    if len(sys.argv) == 3 and sys.argv[1] == "--preview":
        preview(loops, sys.argv[2])
        sys.exit(0)
    for i, samples in enumerate(loops):
        name = f"engine{i + 1}.ogg"
        first = os.path.join(ROOT, "games", "track", "mods", "track_core", name)
        write(samples, first)
        copy = os.path.join(ROOT, "games", "inferno", "mods", "inferno_track", name)
        if os.path.lexists(copy):
            os.unlink(copy)
        shutil.copyfile(first, copy)
        print("wrote", os.path.relpath(first, ROOT), "and", os.path.relpath(copy, ROOT))
