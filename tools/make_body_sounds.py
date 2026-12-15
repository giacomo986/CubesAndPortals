#!/usr/bin/env python3
"""What the players' bodies and the villages' mole and toad sound like, synthesised:
no recording, no sample, no licence.

  mods/robot/<body>_step_dirt, _step_stone, _step_wood   its feet on each ground
                    <body>_hurt, _death, _say            a blow, the last one, its call
  mods/villagers/mole_*, toad_*                          the same for the two villagers

The client asks for them by these names (body_sounds, src/client/main.cpp). The
fox's and the lizard's are beside them, made by the add-ons' own script with the
same throat. Pure Python to a .wav, then ffmpeg to a mono .ogg. Seeded by name.

    tools/make_body_sounds.py [robot human woman mole frog villagers ...]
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
MODS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mods")
rng = random.Random(0)

VOWELS = {"a": (730, 1150, 2440), "e": (500, 1840, 2480), "i": (290, 2250, 2950), "o": (520, 880, 2400),
          "u": (320, 800, 2240), "m": (250, 1050, 2200), "x": (520, 1450, 2450)}


class Voice:
    def __init__(self, pitch, size=1.0, breath=0.15, rough=0.015, dull=1.0):
        self.pitch, self.size = pitch, size   # Hz; how much shorter the throat is than a man's
        self.breath, self.rough = breath, rough   # air in it; how unsteady
        self.dull = dull   # under 1, a softer pulse


def say(v, marks, wobble=0.0):
    """`marks`: (seconds, vowel, pitch, loudness) the voice passes through, the
    first at 0; pitch is times the voice's own."""
    n = int(marks[-1][0] * RATE)
    out, at, phase, drift, shake = [], 0, 0.0, 0.0, 1.0
    y = [[0.0, 0.0] for _ in range(4)]
    coef = [(0, 0, 0)] * 4
    soft = last = 0.0
    for i in range(n):
        t = i / RATE
        while at < len(marks) - 2 and t >= marks[at + 1][0]:
            at += 1
        a, b = marks[at], marks[at + 1]
        k = min((t - a[0]) / (b[0] - a[0]), 1)
        k = k * k * (3 - 2 * k)
        loud = a[3] + (b[3] - a[3]) * k
        if i % 64 == 0:
            f = [x + (z - x) * k for x, z in zip(VOWELS[a[1]], VOWELS[b[1]])] + [3500]
            for j, (hz, wide) in enumerate(zip(f, (80, 100, 150, 250))):
                c = -math.exp(-2 * math.pi * wide / RATE)
                d = 2 * math.exp(-math.pi * wide / RATE) * math.cos(2 * math.pi * min(hz * v.size, 9000) / RATE)
                coef[j] = (1 - d - c, d, c)
            drift += 0.04 * (rng.uniform(-1, 1) - drift)
        hz = v.pitch * (a[2] + (b[2] - a[2]) * k) * (1 + drift * 0.12 + wobble * math.sin(2 * math.pi * 5.5 * t))
        phase += hz / RATE
        if phase >= 1:
            phase -= 1
            shake = 1 + rng.uniform(-1, 1) * v.rough * 6
        # The throat opens, shuts quicker than it opened, and stays shut.
        g = 0.5 * (1 - math.cos(math.pi * phase / 0.42)) if phase < 0.42 else math.cos(math.pi / 2 * (phase - 0.42) / 0.18) if phase < 0.6 else 0
        g *= shake
        air = rng.uniform(-1, 1) * v.breath * (0.3 + g) * 0.12
        s = (g - last) * RATE / 9000 + air
        last = g
        soft += v.dull * (s - soft)
        s = soft
        for j, (c0, c1, c2) in enumerate(coef):
            s = c0 * s + c1 * y[j][0] + c2 * y[j][1]
            y[j][1], y[j][0] = y[j][0], s
        out.append(s * loud)
    return norm(out)


def norm(s, to=1.0):
    peak = max(1e-9, max(abs(x) for x in s))
    return [x * to / peak for x in s]


def noise(seconds, low, high, env):
    """Hiss between two frequencies."""
    a, b = 1 - math.exp(-2 * math.pi * high / RATE), 1 - math.exp(-2 * math.pi * low / RATE)
    out, p, p2, q = [], 0.0, 0.0, 0.0
    for i in range(int(seconds * RATE)):
        p += a * (rng.uniform(-1, 1) - p)
        p2 += a * (p - p2)
        q += b * (p2 - q)
        out.append((p2 - q) * env(i / RATE))
    return norm(out)


def ring(seconds, tones):
    """Something solid struck: (Hz, loudness, how quickly it dies)."""
    return norm([sum(g * math.sin(2 * math.pi * f * i / RATE) * math.exp(-i / RATE * d) for f, g, d in tones)
                 for i in range(int(seconds * RATE))])


def thump(hz=75, seconds=0.16):
    """A weight coming down: a low tone that drops, and the scuff on top."""
    body = [math.sin(2 * math.pi * hz * (t + 0.02 * (1 - math.exp(-t * 60)))) * math.exp(-t * 28)
            for t in (i / RATE for i in range(int(seconds * RATE)))]
    return mix(body, (noise(seconds, 200, 1800, lambda t: math.exp(-t * 60)), 0, 0.5))


def mix(base, *more):
    """(samples, from second, loudness) over `base`."""
    out = list(base)
    for s, at, g in more:
        d = int(at * RATE)
        out += [0.0] * (d + len(s) - len(out))
        for i, x in enumerate(s):
            out[d + i] += x * g
    return out


def swish(seconds=0.3, low=500, high=3500):
    return noise(seconds, low, high, lambda t: math.sin(math.pi * min(t / seconds, 1)) ** 2)


def cry(v, vowel="a", high=1.6, seconds=0.32):
    """Struck: the blow, then the voice jumps and drops."""
    voice = say(v, [(0, "x", high * 0.8, 0), (0.025, vowel, high, 1), (seconds * 0.5, vowel, high * 0.85, 0.7), (seconds, "x", high * 0.6, 0)])
    return mix([0.0], (thump(95), 0, 0.7), (voice, 0.03, 1))


def last(v, vowels="ao", high=1.5, seconds=1.1):
    return say(v, [(0, "x", high * 0.9, 0), (0.05, vowels[0], high, 1), (seconds * 0.35, vowels[0], high * 0.8, 0.8),
                   (seconds * 0.75, vowels[1], high * 0.5, 0.35), (seconds, "x", high * 0.42, 0)], wobble=0.02)


def write(mod, name, samples, peak):
    k = int(0.004 * RATE)   # no click at either end
    samples = norm(samples, peak)
    samples = [s * min(i / k, (len(samples) - 1 - i) / k, 1) for i, s in enumerate(samples)]
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        tmp = f.name
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(s * 32767)) for s in samples))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-ac", "1", "-ar", str(RATE), "-map_metadata", "-1",
                    os.path.join(MODS, mod, name + ".ogg")], check=True)
    os.unlink(tmp)
    print(f"{mod}/{name}.ogg  {len(samples) / RATE:.2f} s")


SAY, CRY, STEP = 0.5, 0.75, 0.55   # how loud each is, at its loudest


def steps(mod, who, weight, foot, loud=STEP):
    """Its feet on the three grounds: `weight` is (Hz, seconds) of it coming
    down, `foot` what the foot itself sounds like, over that."""
    hz, seconds = weight
    scuff = noise(seconds, 250, 1600, lambda t: math.exp(-t * 34))
    knock = ring(0.09, ((820, 1, 60), (1730, 0.5, 90), (2900, 0.25, 130)))
    board = ring(0.14, ((190, 1, 32), (410, 0.6, 45), (760, 0.3, 70)))
    heel = thump(hz, seconds)
    write(mod, f"{who}_step_dirt", mix(heel, (scuff, 0, 0.5), (foot, 0.01, 0.35)), loud * 0.9)
    write(mod, f"{who}_step_stone", mix(heel, (knock, 0, 0.45), (foot, 0.01, 0.7)), loud)
    write(mod, f"{who}_step_wood", mix(heel, (board, 0, 0.8), (foot, 0.01, 0.5)), loud)


def square(marks, seconds, duty=0.5):
    """A machine's beep: a pulse wave through (second, Hz), jumping between
    them, each with its own short fade."""
    out, phase = [], 0.0
    for i in range(int(seconds * RATE)):
        t = i / RATE
        k = max(j for j, m in enumerate(marks) if m[0] <= t)
        end = marks[k + 1][0] if k + 1 < len(marks) else seconds
        phase = (phase + marks[k][1] / RATE) % 1
        out.append((math.tanh(6 * (math.sin(2 * math.pi * phase) + 1 - 2 * duty))) *
                   min((t - marks[k][0]) / 0.004, (end - t) / 0.012, 1))
    return norm(soften(out, 3800))


def soften(s, hz):
    a, y, out = 1 - math.exp(-2 * math.pi * hz / RATE), 0.0, []
    for x in s:
        y += a * (x - y)
        out.append(y)
    return out


def sweep(f0, f1, seconds, env=lambda t: 1):
    """A motor's whine from one speed to another."""
    out, phase = [], 0.0
    for i in range(int(seconds * RATE)):
        k = i / (seconds * RATE)
        phase += f0 * (f1 / f0) ** k / RATE
        out.append((math.sin(2 * math.pi * phase) + 0.5 * math.sin(4 * math.pi * phase) + 0.25 * math.sin(6 * math.pi * phase)) * env(i / RATE))
    return norm(out)


def croak(hz, rate, seconds, vowels="oa", size=1.0):
    """A frog's: a throat that opens and shuts `rate` times a second."""
    v = Voice(hz, size, 0.1, 0.03)
    s = say(v, [(0, vowels[0], 0.9, 0), (0.03, vowels[0], 1, 1), (seconds * 0.7, vowels[1], 1.12, 0.9), (seconds, vowels[1], 0.9, 0)])
    return norm([x * max(0.0, math.sin(math.pi * rate * i / RATE)) ** 2 for i, x in enumerate(s)])


def robot():
    plate = ring(0.16, ((640, 1, 38), (1510, 0.6, 50), (2470, 0.4, 70), (3900, 0.2, 100)))   # a foot of tin
    steps("robot", "robot", (70, 0.16), mix(plate, (sweep(260, 420, 0.07), 0.0, 0.12)))
    clank = ring(0.3, ((410, 1, 14), (977, 0.8, 18), (1730, 0.5, 25), (2650, 0.35, 34)))
    write("robot", "robot_hurt", mix(thump(80), (clank, 0, 0.8), (square([(0, 880), (0.07, 590)], 0.17), 0.05, 0.35)), CRY)
    write("robot", "robot_death", mix(clank, (square([(0, 780), (0.12, 620), (0.26, 440)], 0.42), 0.08, 0.35),
                                      (sweep(520, 45, 1.0, lambda t: 1 - t), 0.45, 0.6), (clank, 1.35, 0.5)), CRY)
    write("robot", "robot_say", square([(0, 660), (0.09, 990), (0.18, 825)], 0.32), SAY * 0.6)


def human():
    v = Voice(128, 1.0, 0.16, 0.02)
    steps("robot", "human", (78, 0.15), noise(0.1, 500, 2600, lambda t: math.exp(-t * 50)))   # a boot
    write("robot", "human_hurt", cry(v, "a", 1.55, 0.3), CRY)
    write("robot", "human_death", last(v, "ao", 1.6, 1.1), CRY)
    write("robot", "human_say", say(v, [(0, "e", 1.1, 0), (0.05, "e", 1.3, 1), (0.18, "i", 1.45, 0.9), (0.34, "i", 1.15, 0)]), SAY)   # ehi!


def woman():
    v = Voice(222, 1.16, 0.2, 0.012)
    steps("robot", "woman", (98, 0.12), ring(0.05, ((1250, 1, 90), (2350, 0.5, 120))))   # a lighter heel
    write("robot", "woman_hurt", cry(v, "a", 1.6, 0.27), CRY)
    write("robot", "woman_death", last(v, "ao", 1.65, 1.05), CRY)
    write("robot", "woman_say", say(v, [(0, "e", 1.1, 0), (0.05, "e", 1.25, 1), (0.17, "i", 1.5, 0.9), (0.34, "i", 1.2, 0)]), SAY)


def claws(count, hz=2600):
    """Nails on the ground, one after the other."""
    out = [0.0] * 10
    for k in range(count):
        f = hz * rng.uniform(0.85, 1.2)
        out = mix(out, (ring(0.03, ((f, 1, 170), (f * 1.7, 0.4, 230))), 0.012 * k + rng.uniform(0, 0.004), rng.uniform(0.6, 1)))
    return out


def sniff():
    """Two quick breaths in through a long nose."""
    return mix(swish(0.09, 1200, 5000), (swish(0.12, 1400, 5600), 0.13, 0.9))


def moles(mod, who, v):
    steps(mod, who, (64, 0.17), mix(claws(3), (noise(0.12, 200, 900, lambda t: math.exp(-t * 30)), 0, 0.8)))   # a padded paw that digs
    write(mod, f"{who}_hurt", cry(v, "i", 1.7, 0.22), CRY)
    write(mod, f"{who}_death", last(v, "iu", 1.7, 0.9), CRY)
    write(mod, f"{who}_say", mix(sniff(), (say(v, [(0, "m", 1, 0), (0.05, "u", 1.1, 0.9), (0.14, "i", 1.4, 1), (0.24, "m", 1.1, 0)]), 0.3, 0.9)), SAY)


def frogs(mod, who, hz, size):
    slap = mix(noise(0.07, 700, 4200, lambda t: math.exp(-t * 70)), (noise(0.05, 900, 5000, lambda t: math.exp(-t * 80)), 0.035, 0.5))
    steps(mod, who, (88, 0.12), slap)   # a wet, wide foot
    write(mod, f"{who}_hurt", mix([0.0], (thump(95), 0, 0.6), (croak(hz * 1.9, 48, 0.24, "ai", size), 0.02, 1)), CRY)
    write(mod, f"{who}_death", mix(croak(hz * 1.7, 40, 0.3, "ae", size), (croak(hz * 1.2, 27, 0.35, "ao", size), 0.34, 0.8),
                                   (croak(hz * 0.8, 16, 0.5, "ou", size), 0.75, 0.6)), CRY)
    write(mod, f"{who}_say", mix(croak(hz, 34, 0.2, "oa", size), (croak(hz * 1.25, 38, 0.3, "oe", size), 0.26, 1)), SAY)


def mole():
    moles("robot", "mole", Voice(265, 1.3, 0.35, 0.02, 0.7))


def frog():
    frogs("robot", "frog", 150, 1.15)


def villagers():
    """The village's own: the forager is older and lower than the player's mole,
    the fisher is a toad, bigger and deeper than the frog."""
    moles("villagers", "mole", Voice(205, 1.18, 0.45, 0.03, 0.6))
    frogs("villagers", "toad", 96, 0.95)


if __name__ == "__main__":
    for make in (robot, human, woman, mole, frog, villagers):
        if len(sys.argv) < 2 or make.__name__ in sys.argv[1:]:
            rng.seed(make.__name__)
            make()
