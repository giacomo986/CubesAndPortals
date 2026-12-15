#!/usr/bin/env python3
"""The sounds of games/arpg's fighting, loot and spells, synthesised.

A character's own doings, heard where they happen (arpg_game's client plays
them as its fx, projectiles and messages arrive):

  slash       a blade's swish and a blow landing: air, a thud, a short ring
  bash        a heavy blow: a low swish and a deep crunching thud
  whirl       a spin: the swish twice round
  war_cry     a roar: a low growl through two vowels, and a rumble
  leap        a body thrown up: a rising swish
  bow         a bowstring let go: a pluck and the arrow's air
  arrow_hit   an arrow striking: a short wooden thunk
  fire_cast   a fireball leaving the hand: a whoosh with crackle
  fire_burst  a fireball bursting: a low puff and crackle
  nova        frost round the body: a cold rush and glassy tinkles
  zap         lightning: a buzz and a crack
  blink       a teleport: a glide up through a shimmer
  drink       a potion drunk: two gulps and a sparkle
  gold        gold taken: coins clinking
  pickup      a thing taken into the bag: a soft leather pat
  drop_item   a thing falling to the ground: a thud
  drop_gold   gold falling to the ground: coins spilling
  drop_unique a unique or set thing falling: a bright chime over the thud
  levelup     a new level: a rising arpeggio of bells
  quest       a quest handed in: two bright chords
  portal      a town portal opening: a hum rising through a shimmer
  nomana      not enough mana: two low dull blips
  boom        a trap going off: an explosion
  spikes      spikes out of the floor: a metal scrape
  gas         gas out of a vent: a hiss

Pure Python to a .wav, then ffmpeg to a mono .ogg at 44.1 kHz, each at its own
level (not all to the same peak: a coin is quieter than an explosion). Seeded,
so a rerun writes the same files.

    python3 tools/make_arpg_sounds.py   # games/arpg/mods/arpg_game/<name>.ogg
"""
import math
import os
import random
import struct
import subprocess
import sys
import tempfile
import wave

RATE = 44100
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "games", "arpg", "mods", "arpg_game")
TAU = 2.0 * math.pi


def n(length):
    return int(length * RATE)


def silence(length):
    return [0.0] * n(length)


def mix(into, sound, at=0.0, loud=1.0):
    start = n(at)
    if len(into) < start + len(sound):
        into += [0.0] * (start + len(sound) - len(into))
    for i, s in enumerate(sound):
        into[start + i] += s * loud
    return into


def env(t, length, attack, release):
    a = t / attack if attack > 0 else 1.0
    r = (length - t) / release if release > 0 else 1.0
    return max(0.0, min(1.0, a, r))


def noise(rng, length):
    return [rng.uniform(-1.0, 1.0) for _ in range(n(length))]


def svf(source, freq, q=0.7, mode="band"):
    """A state-variable filter whose centre may move: freq is a number or a function of t."""
    out, low, band = [], 0.0, 0.0
    damp = 1.0 / q
    for i, x in enumerate(source):
        f = freq(i / RATE) if callable(freq) else freq
        k = 2.0 * math.sin(math.pi * min(f, RATE / 6) / RATE)
        low += k * band
        high = x - low - damp * band
        band += k * high
        out.append(band if mode == "band" else low if mode == "low" else high)
    return out


def resonate(source, pitches, decay):
    """Two-pole resonators, one a pitch, summed: what a struck thing rings with."""
    out = [0.0] * len(source)
    for f, gain in pitches:
        w = TAU * f / RATE
        a1, a2 = 2.0 * decay * math.cos(w), -decay * decay
        y1 = y2 = 0.0
        for i, x in enumerate(source):
            y = x + a1 * y1 + a2 * y2
            y2, y1 = y1, y
            out[i] += y * gain
    return out


def burst(rng, length, sharp):
    return [rng.uniform(-1.0, 1.0) * math.exp(-i / RATE * sharp) for i in range(n(length))]


def tone(length, f, decay, partials=((1.0, 1.0),), attack=0.002):
    """A struck tone: partials (ratio, gain) of f dying at `decay` a second (higher ones faster)."""
    out = []
    for i in range(n(length)):
        t = i / RATE
        a = min(1.0, t / attack) if attack > 0 else 1.0
        out.append(a * sum(g * math.sin(TAU * f * r * t) * math.exp(-t * decay * (0.6 + 0.4 * r))
                           for r, g in partials))
    return out


BELL = ((1.0, 1.0), (2.0, 0.5), (2.76, 0.35), (5.4, 0.15))
COIN = ((1.0, 1.0), (1.83, 0.7), (2.61, 0.5), (3.9, 0.3))


def swish(rng, length, f0, f1, loud=1.0, q=1.6):
    """Air cut by something swung: band-passed noise swept f0 -> f1, swelling in the middle."""
    src = noise(rng, length)
    out = svf(src, lambda t: f0 + (f1 - f0) * (t / length), q)
    return [s * loud * math.sin(math.pi * min(1.0, i / RATE / length)) ** 1.5 for i, s in enumerate(out)]


def thud(rng, f, length, loud=1.0, sharp=60.0):
    body = resonate(burst(rng, length, sharp), ((f, 1.0), (f * 1.6, 0.4)), 0.999)
    return [s * loud * 0.02 for s in body]


def crackle(rng, length, rate, loud=1.0):
    """Pops scattered in time, thinning out: fire."""
    out = silence(length)
    t = 0.0
    while t < length:
        k = n(t)
        amp = loud * rng.uniform(0.3, 1.0) * (1.0 - t / length)
        for j in range(n(0.004)):
            if k + j < len(out):
                out[k + j] += amp * rng.uniform(-1, 1) * (1 - j / n(0.004))
        t += rng.expovariate(rate)
    return svf(out, 3500, 0.8, "high")


# ------------------------------------------------------------------ the sounds

def slash(rng):
    out = swish(rng, 0.16, 900, 3800, 1.0)
    mix(out, thud(rng, 140, 0.25, 1.2, 70), 0.11)
    mix(out, svf(burst(rng, 0.12, 40), 1200, 0.8), 0.11, 0.8)
    mix(out, tone(0.25, 2350, 22, ((1.0, 1.0), (1.37, 0.6))), 0.11, 0.12)
    return out


def bash(rng):
    out = swish(rng, 0.22, 400, 1600, 1.0)
    mix(out, thud(rng, 85, 0.45, 1.8, 35), 0.17)
    mix(out, svf(burst(rng, 0.25, 25), 700, 0.6), 0.17, 1.0)
    mix(out, crackle(rng, 0.15, 120, 0.4), 0.18)
    return out


def whirl(rng):
    out = swish(rng, 0.24, 600, 2600, 1.0)
    mix(out, swish(rng, 0.26, 700, 3000, 1.0), 0.2)
    mix(out, thud(rng, 120, 0.25, 0.8, 60), 0.38)
    return out


def war_cry(rng):
    length = 1.0
    src, ph = [], 0.0
    for i in range(n(length)):
        t = i / RATE
        f = 120 + 25 * math.sin(math.pi * t / length) - 20 * t + rng.uniform(-3, 3)
        ph += f / RATE
        saw = 2.0 * (ph % 1.0) - 1.0
        src.append(saw * env(t, length, 0.06, 0.35) + rng.uniform(-0.15, 0.15))
    # "a" opening to "o": the formants move.
    v = [a + b for a, b in zip(svf(src, lambda t: 750 - 250 * t, 6.0),
                               svf(src, lambda t: 1200 - 400 * t, 7.0))]
    rumble = svf(noise(rng, length), 90, 0.7, "low")
    return [a + b * 2.0 * env(i / RATE, length, 0.05, 0.5) for i, (a, b) in enumerate(zip(v, rumble))]


def leap(rng):
    out = swish(rng, 0.38, 300, 2400, 1.0, 1.2)
    return out


def bow(rng):
    # The string: Karplus-Strong, short-lived.
    period = int(RATE / 165)
    buf = [rng.uniform(-1, 1) for _ in range(period)]
    string = []
    for i in range(n(0.3)):
        x = buf[i % period]
        nxt = buf[(i + 1) % period]
        buf[i % period] = 0.5 * (x + nxt) * 0.985
        string.append(x * math.exp(-i / RATE * 9))
    out = svf(string, 900, 0.7, "low")
    mix(out, thud(rng, 260, 0.12, 0.6, 120), 0.0)
    mix(out, swish(rng, 0.2, 2500, 1200, 0.6, 2.0), 0.02)
    return out


def arrow_hit(rng):
    out = thud(rng, 320, 0.18, 1.0, 90)
    mix(out, svf(burst(rng, 0.06, 80), 2000, 0.8), 0.0, 0.5)
    return out


def fire_cast(rng):
    out = swish(rng, 0.45, 300, 1400, 1.0, 0.9)
    rumble = svf(noise(rng, 0.45), 160, 0.7, "low")
    mix(out, [s * 2.5 * env(i / RATE, 0.45, 0.05, 0.25) for i, s in enumerate(rumble)])
    mix(out, crackle(rng, 0.45, 70, 0.5))
    return out


def fire_burst(rng):
    puff = svf(burst(rng, 0.6, 9), 260, 0.7, "low")
    out = [s * 2.5 for s in puff]
    mix(out, svf(burst(rng, 0.3, 14), 1400, 0.7), 0.0, 0.6)
    mix(out, crackle(rng, 0.55, 90, 0.6), 0.03)
    return out


def nova(rng):
    rush = swish(rng, 0.5, 3500, 900, 1.0, 1.0)
    out = rush
    for k in range(14):
        f = rng.uniform(2200, 5200)
        mix(out, tone(0.5, f, rng.uniform(6, 12)), rng.uniform(0.02, 0.45), rng.uniform(0.04, 0.1))
    return out


def zap(rng):
    length = 0.4
    out = []
    ph = 0.0
    for i in range(n(length)):
        t = i / RATE
        ph += (70 + rng.uniform(-25, 25)) / RATE
        sq = 1.0 if (ph % 1.0) < 0.5 else -1.0
        out.append(sq * 0.35 * env(t, length, 0.003, 0.2) * (0.5 + 0.5 * rng.random()))
    out = svf(out, 1800, 0.5)
    mix(out, svf(burst(rng, 0.08, 50), 5000, 0.6, "high"), 0.0, 1.4)
    mix(out, crackle(rng, length, 220, 0.8))
    return out


def blink(rng):
    length = 0.4
    out, ph = [], 0.0
    for i in range(n(length)):
        t = i / RATE
        f = 380 * (4.0 ** (t / length))
        ph += f / RATE
        out.append((math.sin(TAU * ph) + 0.3 * math.sin(TAU * ph * 2.01)) * env(t, length, 0.03, 0.15))
    mix(out, swish(rng, length, 1500, 6000, 0.6, 3.0))
    for k in range(6):
        mix(out, tone(0.25, rng.uniform(2500, 4500), 15), rng.uniform(0.1, 0.3), 0.06)
    return out


def drink(rng):
    out = []
    for at, f in ((0.0, 240), (0.2, 210)):
        g = []
        for i in range(n(0.14)):
            t = i / RATE
            g.append(math.sin(TAU * (f - 500 * t) * t) * env(t, 0.14, 0.01, 0.08))
        mix(out, svf(g, 600, 0.8, "low"), at, 1.0)
        mix(out, svf(burst(rng, 0.08, 40), 400, 1.5), at, 0.5)
    for k in range(5):
        mix(out, tone(0.3, rng.uniform(1800, 3200), 12), 0.36 + k * 0.03, 0.07)
    return out


def coins(rng, count, span, loud=1.0):
    out = silence(span + 0.3)
    for k in range(count):
        at = rng.uniform(0, span) if k else 0.0
        f = rng.uniform(2600, 4200)
        mix(out, tone(0.3, f, 18, COIN), at, loud * rng.uniform(0.5, 1.0))
    return out


def gold(rng):
    return coins(rng, 4, 0.14)


def pickup(rng):
    out = svf(burst(rng, 0.12, 45), 700, 1.0)
    mix(out, thud(rng, 180, 0.12, 0.5, 90), 0.0)
    mix(out, svf(burst(rng, 0.03, 200), 3000, 1.0), 0.07, 0.4)
    return out


def drop_item(rng):
    out = thud(rng, 110, 0.3, 1.0, 50)
    mix(out, svf(burst(rng, 0.1, 50), 900, 0.8), 0.0, 0.5)
    mix(out, thud(rng, 140, 0.15, 0.3, 90), 0.09)
    return out


def drop_gold(rng):
    out = thud(rng, 120, 0.2, 0.4, 70)
    mix(out, coins(rng, 10, 0.4))
    return out


def drop_unique(rng):
    out = drop_item(rng)
    for k, f in enumerate((1046.5, 1318.5, 1568.0, 2093.0)):
        mix(out, tone(1.4, f, 2.5, BELL), 0.05 + k * 0.07, 0.35)
    mix(out, swish(rng, 0.8, 4000, 8000, 0.3, 3.0), 0.05)
    return out


def levelup(rng):
    out = []
    notes = (523.25, 659.25, 783.99, 1046.5, 1318.5)
    for k, f in enumerate(notes):
        mix(out, tone(1.6, f, 1.8, BELL), k * 0.09, 0.4)
    for f in (523.25, 659.25, 783.99):
        mix(out, tone(1.5, f * 0.5, 1.2, ((1.0, 1.0), (2.0, 0.3))), 0.45, 0.3)
    mix(out, swish(rng, 1.2, 3000, 9000, 0.25, 3.0), 0.3)
    return out


def quest(rng):
    out = []
    for at, chord in ((0.0, (587.33, 739.99, 880.0)), (0.22, (783.99, 987.77, 1174.66))):
        for f in chord:
            mix(out, tone(1.3, f, 2.2 if at else 5, BELL), at, 0.3)
    return out


def portal(rng):
    length = 1.3
    out, ph1, ph2 = [], 0.0, 0.0
    for i in range(n(length)):
        t = i / RATE
        f = 110 * (2.0 ** (t / length * 1.5))
        ph1 += f / RATE
        ph2 += f * 1.502 / RATE
        out.append((math.sin(TAU * ph1) + 0.5 * math.sin(TAU * ph2)) * env(t, length, 0.25, 0.4) * 0.6)
    mix(out, swish(rng, length, 600, 3500, 0.8, 1.5))
    for k in range(10):
        mix(out, tone(0.4, rng.uniform(1500, 4000), 8), rng.uniform(0.3, 1.0), 0.06)
    return out


def nomana(rng):
    out = []
    for at in (0.0, 0.13):
        b = []
        for i in range(n(0.1)):
            t = i / RATE
            b.append(math.sin(TAU * 196 * t) * env(t, 0.1, 0.005, 0.06))
        mix(out, svf(b, 500, 0.7, "low"), at)
    return out


def boom(rng):
    length = 1.3
    low = svf(burst(rng, length, 3.2), lambda t: 900 * math.exp(-t * 4) + 70, 0.8, "low")
    out = [s * 3.0 for s in low]
    mix(out, svf(burst(rng, 0.15, 30), 2500, 0.7), 0.0, 1.0)
    mix(out, crackle(rng, 0.9, 60, 0.6), 0.05)
    return out


def spikes(rng):
    out = svf(burst(rng, 0.35, 10), lambda t: 2500 + 6000 * t, 4.0)
    mix(out, tone(0.4, 1750, 9, ((1.0, 1.0), (2.3, 0.5), (3.7, 0.3))), 0.0, 0.25)
    mix(out, thud(rng, 150, 0.15, 0.5, 80), 0.0)
    return out


def gas(rng):
    length = 1.1
    h = svf(noise(rng, length), 5000, 0.6, "high")
    return [s * env(i / RATE, length, 0.08, 0.6) for i, s in enumerate(h)]


# How loud each one is written, as its peak: the loudest are the rare and big.
SOUNDS = {
    "slash": (slash, 0.70), "bash": (bash, 0.80), "whirl": (whirl, 0.70), "war_cry": (war_cry, 0.80),
    "leap": (leap, 0.55), "bow": (bow, 0.60), "arrow_hit": (arrow_hit, 0.50), "fire_cast": (fire_cast, 0.60),
    "fire_burst": (fire_burst, 0.75), "nova": (nova, 0.70), "zap": (zap, 0.60), "blink": (blink, 0.45),
    "drink": (drink, 0.45), "gold": (gold, 0.45), "pickup": (pickup, 0.45), "drop_item": (drop_item, 0.55),
    "drop_gold": (drop_gold, 0.50), "drop_unique": (drop_unique, 0.75), "levelup": (levelup, 0.80),
    "quest": (quest, 0.75), "portal": (portal, 0.50), "nomana": (nomana, 0.30), "boom": (boom, 0.90),
    "spikes": (spikes, 0.60), "gas": (gas, 0.45),
}


def write(samples, path, peak_at):
    # A click at either end is a sound cut: 3 ms in, 10 ms out.
    for i in range(min(len(samples), n(0.003))):
        samples[i] *= i / n(0.003)
    for i in range(min(len(samples), n(0.01))):
        samples[-1 - i] *= i / n(0.01)
    peak = max(1e-6, max(abs(s) for s in samples))
    k = peak_at / peak
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        name = tmp.name
    with wave.open(name, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s * k)) * 32767)) for s in samples))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", name, "-ac", "1", "-ar", str(RATE),
                    "-c:a", "libvorbis", "-q:a", "4", path], check=True)
    os.unlink(name)
    print("wrote", os.path.relpath(path, ROOT))


if __name__ == "__main__":
    only = set(sys.argv[1:])
    for seed, (name, (make, peak)) in enumerate(SOUNDS.items()):
        if only and name not in only:
            continue
        write(make(random.Random(1000 + seed)), os.path.join(OUT, name + ".ogg"), peak)
