#!/usr/bin/env python3
"""l'Orco Tarantolone heard (mods/ogre, docs/SPOSI_E_ORCO.it.md section 3). Pure Python to a .wav, then ffmpeg to a
mono .ogg at 22050 Hz beside mods/ogre/init.luau, so core.play_sound / core.sound_loop find them as "ogre:<name>".
Seeded.

The loops are exactly as long as two cycles of his clips and are restarted with them, so each is written to the
sample, and every note's tail that runs past the end is wrapped round to the start: the loop has no seam.

    valzer      12.0 s, 90 bpm in 3/4 (beat 2/3 s, bar 2 s): an oom-pah-pah folk waltz in F, tuba on 1, accordion
                chords on 2 and 3, an accordion tune; a low church bell on the 1 of every bar (0, 2, 4, 6, 8, 10 s).
    tarantella  8.0 s, 120 bpm 4/4 (beat 0.5 s): frantic, A minor; tambourine on every eighth, a mandolin tune in
                triplets, accordion stabs; a big drum and a bell clang on the 4th beat of every bar
                (1.5, 3.5, 5.5, 7.5 s), when he stamps.
    breakdance  8.0 s, 120 bpm 4/4: boom-bap, kick on 1 and the "and" of 2, snare on 2 and 4, hats, a funky bass,
                scratches (2.75-3.25 and 6.75-7.25 s); a heavy hit on the 4th beat of every bar (1.5, 3.5, 5.5,
                7.5 s) and a crash at 7.5 s.
    tamburi     4.0 s, 120 bpm: heard from afar and while he idles; deep festival drums on every beat (accented on
                0 and 2 s), a distant tolling bell at 0 and 2 s. Mid-low, so it carries quiet.
    festa       8.0 s, 120 bpm: a cheerful village feast polka in C major, bass and offbeat chords, accordion tune,
                a light tambourine.

    pestone     ~1 s: his double-foot stamp, a huge low thump, the ground rumbling, debris falling.
    onda        ~1.2 s: the shockwave along the ground, a low rushing whoosh with rumble.
    campana     ~2.2 s: the bell on his head struck by a player, a loud bronze clang that rings.
    spazzata    ~0.8 s: a huge arm sweep whoosh.
    rotola      ~1.5 s: his heavy body rolling and tumbling over rubble.
    risata      ~1.5 s: a deep giant's belly laugh, "oh oh oh" (formant voice).
    ahi         ~0.5 s: a deep hurt grunt.
    sospiro     ~1.5 s: a sniffle and a deep sad sigh, when he gives up.
    crollo      ~1.2 s: a ruin wall collapsing, stone and timber.

    tools/make_ogre_sounds.py
"""
import math
import os
import random
import struct
import subprocess
import tempfile
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mods", "ogre")
TAU = 2 * math.pi


# ---------------------------------------------------------------- tools

def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def lowpass(xs, cut):
    """One pole; `cut` the corner in Hz, a number or a function of the sample's index."""
    out, y = [], 0.0
    for n, x in enumerate(xs):
        c = cut(n) if callable(cut) else cut
        a = 1 - math.exp(-TAU * c / RATE)
        y += a * (x - y)
        out.append(y)
    return out


def highpass(xs, cut):
    return [x - l for x, l in zip(xs, lowpass(xs, cut))]


def bandpass(xs, f, q):
    """RBJ band-pass (0 dB peak); `f` a number or a function of the sample's index."""
    out, x1, x2, y1, y2 = [], 0.0, 0.0, 0.0, 0.0
    for n, x in enumerate(xs):
        fc = f(n) if callable(f) else f
        w = TAU * min(fc, RATE * .45) / RATE
        al = math.sin(w) / (2 * q)
        a0 = 1 + al
        y = (al * x - al * x2 + 2 * math.cos(w) * y1 - (1 - al) * y2) / a0
        x2, x1, y2, y1 = x1, x, y1, y
        out.append(y)
    return out


def add(buf, t, xs, gain=1.0, wrap=True):
    """Mix xs into buf from t seconds; a loop wraps what runs past its end to its start."""
    k0, n = int(round(t * RATE)), len(buf)
    for i, x in enumerate(xs):
        k = k0 + i
        if wrap:
            buf[k % n] += gain * x
        elif 0 <= k < n:
            buf[k] += gain * x


def secs(s):
    return [0.0] * int(round(s * RATE))


def noise(rng, s):
    return [rng.uniform(-1, 1) for _ in range(int(s * RATE))]


def save(name, xs, loop=False):
    if not loop:                                         # a one-shot dies out in its last 60 ms: no click at its end
        k = int(.06 * RATE)
        xs = xs[:-k] + [x * (1 - (i + 1) / k) for i, x in enumerate(xs[-k:])]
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
                    "-c:a", "libvorbis", "-q:a", "3", os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(tmp)
    print(f"{name}.ogg  {len(xs)} samples  {len(xs) / RATE:.3f} s")


# ---------------------------------------------------------------- instruments

def tuba(f, dur):
    out = []
    for i in range(int((dur + .15) * RATE)):
        t = i / RATE
        env = min(1, t / .03) * math.exp(-t / .5) * (1 if t < dur else math.exp(-(t - dur) / .04))
        v = sum(a * math.sin(TAU * f * k * t) for k, a in ((1, 1), (2, .55), (3, .3), (4, .15), (5, .07)))
        out.append(v * env)
    return out


def reed(freqs, dur, bright=1.0, rng=None):
    """Accordion: two detuned reeds a note, odd-heavy harmonics, a little tremolo."""
    out = []
    phs = [(rng.random() * TAU if rng else 0.0) for _ in freqs]
    for i in range(int((dur + .06) * RATE)):
        t = i / RATE
        env = min(1, t / .015) * (1 if t < dur else math.exp(-(t - dur) / .02)) * (1 + .08 * math.sin(TAU * 6 * t))
        v = 0.0
        for f, ph in zip(freqs, phs):
            for det in (.998, 1.003):
                for k in range(1, 8):
                    if f * k > 5000:
                        break
                    v += math.sin(TAU * f * det * k * t + ph * k) * (1 / k if k % 2 else .45 / k) * bright ** (k - 1)
        out.append(v * env)
    return out


def bell(f, dur, strike=1.0, rng=None, damp=1.0):
    """A church bell: hum, prime, minor tierce, quint, nominal and up, the higher dying sooner."""
    parts = [(.5, 1.0, 2.6), (1.0, .8, 1.8), (1.19, .6, 1.4), (1.5, .35, 1.0), (2.0, .5, .8), (2.52, .25, .5),
             (3.0, .2, .35), (4.17, .15, .2), (5.43, .1, .12)]
    rng = rng or random.Random(1)
    phs = [rng.random() * TAU for _ in parts]
    out = []
    for i in range(int(dur * RATE)):
        t = i / RATE
        v = 0.0
        for (r, a, tau), ph in zip(parts, phs):
            if f * r < RATE * .45:
                v += a * math.exp(-t / (tau * damp)) * math.sin(TAU * f * r * t * (1 + .0015 * math.sin(TAU * 1.3 * t)) + ph)
        out.append(v * min(1, t / .002))
    hit = lowpass(noise(rng, .04), 3500)
    for i, x in enumerate(hit):
        out[i] += strike * .8 * x * math.exp(-i / RATE / .008)
    return out


def drum(f0, f1, tau, s, body=.6, slap=.5, rng=None, cut=900):
    """A drum or kick: a sine falling from f0 to f1, a second mode, and a slap of noise."""
    rng = rng or random.Random(2)
    out, ph = [], 0.0
    nz = lowpass(noise(rng, s), cut)
    for i in range(int(s * RATE)):
        t = i / RATE
        f = f1 + (f0 - f1) * math.exp(-t / .035)
        ph += TAU * f / RATE
        v = math.sin(ph) * math.exp(-t / tau) + body * math.sin(1.6 * ph) * math.exp(-t / (tau * .5))
        v += slap * nz[i] * math.exp(-t / .03)
        out.append(v * min(1, t / .001))
    return out


def snare(rng, s=.25):
    nz = highpass(noise(rng, s), 900)
    return [1.1 * x * math.exp(-i / RATE / .07) + .5 * math.sin(TAU * 185 * i / RATE) * math.exp(-i / RATE / .04)
            for i, x in enumerate(nz)]


def hat(rng, s=.06, tau=.015):
    nz = highpass(highpass(noise(rng, s), 5000), 5000)
    return [x * math.exp(-i / RATE / tau) for i, x in enumerate(nz)]


def tambourine(rng, accent=1.0):
    s = .12
    jingles = [(rng.uniform(5200, 9800), rng.random() * TAU) for _ in range(6)]
    nz = highpass(noise(rng, s), 4000)
    out = []
    for i in range(int(s * RATE)):
        t = i / RATE
        v = .7 * nz[i] + .25 * sum(math.sin(TAU * f * t + p) for f, p in jingles)
        out.append(accent * v * math.exp(-t / .035) * min(1, t / .002))
    return out


def crash(rng, s=1.6):
    nz = highpass(highpass(noise(rng, s), 3000), 2500)
    return [x * math.exp(-i / RATE / .55) * min(1, i / 30) for i, x in enumerate(nz)]


def pluck(f, s, rng, bright=.5):
    """Karplus-Strong string."""
    n = max(2, int(RATE / f))
    line = [rng.uniform(-1, 1) for _ in range(n)]
    line = lowpass(line, 2000 + 6000 * bright)
    out, k, prev = [], 0, 0.0
    for _ in range(int(s * RATE)):
        x = line[k]
        line[k] = .996 * .5 * (x + prev)
        prev = x
        out.append(x)
        k = (k + 1) % n
    return out


def mandolin(f, s, rng):
    a, b = pluck(f, s + .1, rng, .8), pluck(f * 1.004, s + .1, rng, .8)
    return [(x + y) * (1 if i < s * RATE else math.exp(-(i - s * RATE) / (.02 * RATE))) for i, (x, y) in enumerate(zip(a, b))]


def funk_bass(f, s):
    out = []
    for i in range(int((s + .03) * RATE)):
        t = i / RATE
        v = sum(math.sin(TAU * f * k * t) / k * math.exp(-t * k * 9) for k in range(1, 12) if f * k < 4000)
        v += .8 * math.sin(TAU * f * t)
        out.append(v * min(1, t / .004) * (1 if t < s else math.exp(-(t - s) / .01)))
    return out


# ---------------------------------------------------------------- voice

def voice(f0s, formants, s, rng, breath=.15, sub=.3):
    """A glottal buzz at f0s(t) through parallel formant resonators; formants a list of (f, q, gain)."""
    n = int(s * RATE)
    src, ph = [], 0.0
    for i in range(n):
        t = i / RATE
        f = f0s(t)
        ph += f / RATE
        frac = ph % 1.0
        pulse = (frac * 2 - 1) - (math.sin(TAU * frac) * .3)   # saw-ish buzz
        pulse += sub * math.sin(TAU * ph * .5)                  # a sub-octave: the size of him
        src.append(pulse + breath * rng.uniform(-1, 1))
    out = [0.0] * n
    for f, q, g in formants:
        for i, y in enumerate(bandpass(src, f, q)):
            out[i] += g * y
    return out


O_VOWEL = [(330, 5, 1.0), (620, 6, .7), (2000, 8, .15)]      # "o", lowered for a giant
A_VOWEL = [(560, 5, 1.0), (900, 6, .6), (2100, 8, .15)]
U_VOWEL = [(260, 5, 1.0), (560, 6, .5), (1900, 8, .1)]


# ---------------------------------------------------------------- loops

def valzer():
    rng = random.Random(81)
    L, beat, bar = 12.0, 2 / 3, 2.0
    buf = secs(L)
    # F major: I V V I IV V, back to I at the top
    chords = [(41, (57, 60, 65)), (36, (55, 58, 64)), (36, (55, 58, 64)), (41, (57, 60, 65)), (46, (58, 62, 65)),
              (36, (55, 58, 64))]
    tune = [(72, 1), (69, 1), (72, 1), (70, 2), (67, 1), (76, 1), (74, 1), (72, 1), (69, 3),
            (70, 1), (74, 1), (77, 1), (76, 2), (72, 1)]
    for b, (root, chord) in enumerate(chords):
        t = b * bar
        add(buf, t, tuba(hz(root), .45), .9)
        for k in (1, 2):
            add(buf, t + k * beat, reed([hz(m) for m in chord], .22, .8, rng), .16)
        add(buf, t, bell(hz(31), 4.0, .4, rng, 1.0), .75)       # low church bell on every 1
    t = 0.0
    for m, beats in tune:
        add(buf, t, reed([hz(m)], beats * beat - .06, .9, rng), .32)
        t += beats * beat
    assert abs(t - L) < 1e-6
    return buf


def tarantella():
    rng = random.Random(82)
    L, beat = 8.0, .5
    buf = secs(L)
    for k in range(16 * 2):                                      # tambourine on every eighth
        add(buf, k * .25, tambourine(rng, 1.0 if k % 2 == 0 else .6), .35)
    # A minor: Am E Am E, mandolin in eighth-note triplets
    bars = [(45, (57, 60, 64)), (40, (56, 59, 64)), (45, (57, 60, 64)), (40, (56, 59, 62))]
    runs = [[69, 72, 76, 74, 72, 71, 72, 71, 69, 71, 72, 74],
            [76, 75, 76, 71, 72, 74, 76, 74, 72, 71, 68, 71],
            [69, 72, 76, 81, 79, 77, 76, 77, 76, 74, 72, 74],
            [76, 77, 76, 74, 72, 71, 72, 71, 69, 68, 71, 64]]
    for b, ((root, chord), run) in enumerate(zip(bars, runs)):
        t0 = b * 2.0
        for k in (0, 2):
            add(buf, t0 + k * beat, tuba(hz(root), .2), .5)
        for k in (1, 3):
            add(buf, t0 + k * beat + .25, reed([hz(m) for m in chord], .1, .8, rng), .1)
        for k, m in enumerate(run):
            add(buf, t0 + k * beat / 3, mandolin(hz(m), beat / 3, rng), .22)
        hit = t0 + 3 * beat                                      # the stamp
        add(buf, hit, drum(110, 42, .45, 1.2, .5, .9, rng), 1.3)
        add(buf, hit, bell(hz(55), 1.6, 1.4, rng, .6), .55)
    return buf


def breakdance():
    rng = random.Random(83)
    L, beat = 8.0, .5
    buf = secs(L)
    for b in range(4):
        t0 = b * 2.0
        for k in [0, 1.5] + ([2.75] if b % 2 else [2.5]):                    # kick
            add(buf, t0 + k * beat, drum(150, 48, .18, .4, .3, .4, rng), .9)
        for k in (1, 3):                                                     # snare on 2 and 4
            add(buf, t0 + k * beat, snare(rng), .7)
        for k in range(8):
            add(buf, t0 + k * .25, hat(rng, .06, .03 if k % 2 else .015), .25)
        add(buf, t0 + 3 * beat, drum(90, 34, .5, 1.0, .5, .8, rng), 1.4)     # the heavy hit on 4
    add(buf, 7.5, crash(rng), .45)
    # funky bass, E minor pentatonic, in sixteenths with rests
    riff = [(0, 40, 1.5), (1.5, 40, .5), (2.5, 52, .5), (3, 50, .5), (4, 43, 1), (6, 45, .5), (7, 47, .75),
            (8, 40, 1.5), (9.5, 40, .5), (10.5, 43, .5), (11, 45, .5), (12, 38, 1.5), (14, 47, .5), (15, 50, .5)]
    sx = beat / 4
    for rep in range(2):
        for at, m, ln in riff:
            add(buf, rep * 4.0 + at * sx, funk_bass(hz(m), ln * sx), .5)
    for at in (2.75, 6.75):                                                  # scratches
        s = .5
        n = int(s * RATE)
        nz = noise(rng, s)
        out, ph = [], 0.0
        for i in range(n):
            t = i / RATE
            rate = math.sin(TAU * 4 * t)                                     # back, forth, back, forth
            ph += 320 * abs(rate) * (1 + .5 * t) / RATE
            gate = 1 if (t % .125) < .09 else .1
            v = (2 * (ph % 1) - 1) * .6 + .5 * nz[i]
            out.append(v * abs(rate) * gate * math.sin(math.pi * t / s))
        out = bandpass(out, lambda i: 500 + 1800 * abs(math.sin(TAU * 4 * i / RATE)), 1.5)
        add(buf, at, out, .7)
    return buf


def tamburi():
    rng = random.Random(84)
    L = 4.0
    buf = secs(L)
    for k in range(8):
        acc = 1.0 if k % 4 == 0 else (.75 if k % 2 == 0 else .55)
        # a big festival drum: low, but with body at 100-200 Hz so a quiet loop still carries
        add(buf, k * .5, drum(140, 72, .3, .9, .8, .6, rng, 600), acc)
        add(buf, k * .5, drum(70, 45, .4, .9, .3, .0, rng), .5 * acc)
    for t in (0.0, 2.0):
        b = lowpass(bell(hz(43), 4.0, .2, rng, 1.3), 1200)                  # far off: the highs gone
        add(buf, t, b, .55)
    return buf


def festa():
    rng = random.Random(85)
    L, beat = 8.0, .5
    buf = secs(L)
    # C major polka: C G C F | C G7 C C
    bars = [(36, (60, 64, 67)), (43, (59, 62, 67)), (36, (60, 64, 67)), (41, (60, 65, 69)),
            (36, (60, 64, 67)), (43, (59, 62, 65)), (36, (60, 64, 67)), (36, (60, 64, 67))]
    for b, (root, chord) in enumerate(bars):
        t0 = b * 1.0
        add(buf, t0, tuba(hz(root), .2), .7)
        add(buf, t0 + beat, tuba(hz(root + 7 if root < 40 else root - 5), .2), .55)
        for k in (.25, .75):
            add(buf, t0 + k, reed([hz(m) for m in chord], .12, .8, rng), .12)
        for k in range(4):
            add(buf, t0 + k * .25, tambourine(rng, 1 if k % 2 == 0 else .5), .12)
    tune = [(72, .25), (76, .25), (79, .5), (79, .25), (77, .25), (74, .5),
            (72, .25), (76, .25), (79, .25), (84, .25), (81, .5), (77, .5),
            (76, .25), (79, .25), (84, .5), (83, .25), (79, .25), (77, .5),
            (76, .25), (74, .25), (72, .5), (72, 1.0)]
    t = 0.0
    for m, ln in tune:
        add(buf, t, reed([hz(m)], ln - .04, .9, rng), .3)
        t += ln
    assert abs(t - L) < 1e-6
    return buf


# ---------------------------------------------------------------- one-shots

def pestone():
    rng = random.Random(91)
    buf = secs(1.1)
    for at, g in ((0.0, 1.0), (.09, .85)):                       # two feet
        add(buf, at, drum(95, 28, .35, 1.0, .5, 1.0, rng, 400), g, False)
    rum = lowpass(lowpass(noise(rng, 1.1), 80), 80)
    add(buf, 0, [6 * x * min(1, i / 400) * math.exp(-i / RATE / .4) for i, x in enumerate(rum)], 1, False)
    for _ in range(40):                                          # debris
        at = .05 + .8 * rng.random() ** 1.6
        tick = bandpass(noise(rng, .03), rng.uniform(900, 3500), 3)
        add(buf, at, [x * math.exp(-i / RATE / .006) for i, x in enumerate(tick)],
            .5 * math.exp(-at / .4) + .1, False)
    return buf


def onda():
    rng = random.Random(92)
    n = int(1.2 * RATE)
    nz = noise(rng, 1.2)
    rush = bandpass(nz, lambda i: 150 + 900 * math.sin(math.pi * min(1, i / n)) ** 2, .8)
    low = lowpass(lowpass(nz, 70), 70)
    out = []
    for i in range(n):
        t = i / RATE
        env = min(1, t / .08) * math.exp(-t / .55)
        out.append(env * (1.4 * rush[i] + 7 * low[i] + .5 * math.sin(TAU * (45 - 12 * t) * t)))
    return out


def campana():
    return bell(hz(43), 2.3, 1.6, random.Random(93), .7)


def spazzata():
    rng = random.Random(94)
    n = int(.8 * RATE)
    nz = noise(rng, .8)
    sw = bandpass(nz, lambda i: 250 + 1400 * math.sin(math.pi * i / n) ** 2, 1.2)
    out = []
    for i in range(n):
        t = i / RATE
        env = math.sin(math.pi * t / .8) ** 2
        out.append(env * (sw[i] + .35 * math.sin(TAU * 75 * t) * math.sin(math.pi * t / .8)))
    return out


def rotola():
    rng = random.Random(95)
    buf = secs(1.6)
    rum = lowpass(lowpass(noise(rng, 1.6), 110), 110)
    add(buf, 0, [5 * x * min(1, i / 2000) * math.exp(-max(0, i / RATE - 1.1) / .15) for i, x in enumerate(rum)], 1, False)
    t = 0.0
    while t < 1.3:                                               # thuds as he turns over
        add(buf, t, drum(80, 35, .18, .5, .4, .8, rng, 500), rng.uniform(.5, 1), False)
        t += rng.uniform(.18, .32)
    for _ in range(60):                                          # rubble crunching under him
        at = rng.uniform(0, 1.35)
        g = bandpass(noise(rng, .04), rng.uniform(600, 2500), 2)
        add(buf, at, [x * math.exp(-i / RATE / .008) for i, x in enumerate(g)], rng.uniform(.2, .5), False)
    return buf


def risata():
    rng = random.Random(96)
    buf = secs(1.6)
    for k, (at, f) in enumerate(((0.0, 82), (.45, 76), (.9, 68))):
        s = .4 if k < 2 else .6
        v = voice(lambda t, f=f, s=s: f * (1 + .06 * math.exp(-t / .05)) * (1 - .12 * t / s), O_VOWEL, s, rng, .25, .4)
        h = bandpass(noise(rng, .06), 500, 1)                     # the "h"
        add(buf, at, [x * .6 * math.sin(math.pi * i / len(h)) for i, x in enumerate(h)], 1, False)
        add(buf, at + .04, [x * min(1, i / 300) * math.exp(-i / RATE / (s * .5)) for i, x in enumerate(v)], 1, False)
    return buf


def ahi():
    rng = random.Random(97)
    s = .5
    v = voice(lambda t: 95 - 50 * t / s, A_VOWEL, s, rng, .45, .5)
    return [x * min(1, i / 120) * math.exp(-i / RATE / .14) for i, x in enumerate(v)]


def sospiro():
    rng = random.Random(98)
    buf = secs(1.6)
    for at in (0.0, .16):                                        # sniff, sniff
        sn = bandpass(noise(rng, .1), 2500, 1.2)
        add(buf, at, [x * math.sin(math.pi * i / len(sn)) ** 2 for i, x in enumerate(sn)], .3, False)
    s = 1.2
    v = voice(lambda t: 78 - 25 * t / s, [(f * (1 - .2 * 0), q, g) for f, q, g in A_VOWEL], s, rng, 1.6, .2)
    air = bandpass(noise(rng, s), lambda i: 900 - 450 * i / (s * RATE), 1.0)
    sig = [(.45 * a + .55 * b) * math.sin(math.pi * min(1, i / (s * RATE))) ** 1.2 * math.exp(-i / RATE / .9)
           for i, (a, b) in enumerate(zip(v, air))]
    add(buf, .35, sig, 1, False)
    return buf


def crollo():
    rng = random.Random(99)
    buf = secs(1.25)
    crack = bandpass(noise(rng, .08), 1800, 1.5)                 # the crack
    add(buf, 0, [x * math.exp(-i / RATE / .015) for i, x in enumerate(crack)], 1.2, False)
    for _ in range(4):                                           # timber splitting
        at = rng.uniform(0, .25)
        f = rng.uniform(350, 800)
        add(buf, at, [math.sin(TAU * f * i / RATE) * rng.uniform(.5, 1) * math.exp(-i / RATE / .03)
                      for i in range(int(.12 * RATE))], .4, False)
    rum = lowpass(lowpass(noise(rng, 1.25), 120), 120)
    add(buf, .05, [5 * x * min(1, i / 600) * math.exp(-i / RATE / .45) for i, x in enumerate(rum)], 1, False)
    for _ in range(26):                                          # stones landing
        at = .08 + .9 * rng.random() ** 1.3
        add(buf, at, drum(rng.uniform(90, 200), rng.uniform(45, 80), .07, .2, .3, 1.0, rng, 1500),
            rng.uniform(.3, .8) * math.exp(-at / .7), False)
    for _ in range(70):                                          # grit and pebbles
        at = .05 + 1.0 * rng.random() ** 1.5
        g = bandpass(noise(rng, .03), rng.uniform(1200, 4000), 3)
        add(buf, at, [x * math.exp(-i / RATE / .005) for i, x in enumerate(g)], .4 * math.exp(-at / .6), False)
    return buf


if __name__ == "__main__":
    for fn in (valzer, tarantella, breakdance, tamburi, festa):
        save(fn.__name__, fn(), loop=True)
    for fn in (pestone, onda, campana, spazzata, rotola, risata, ahi, sospiro, crollo):
        save(fn.__name__, fn())
