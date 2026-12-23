#!/usr/bin/env python3
"""The three songs of the dance-off with the ogre (mods/ogre/ballo.luau), and the keys that fall on their tunes.

Played by the instruments of tools/make_ogre_sounds.py: mods/ogre/ballo_valzer.ogg, ballo_tarantella.ogg and
ballo_break.ogg, 24 s each with 2 s for the last note to die out in. Each opens on the rhythm alone, takes its tune
at 3 s, fills out in the middle and ends on a last chord. The tempo and the bars are those of his dances, which his
clips and the player's keep.

The keys come from the tune written here, so that they cannot part from it: mods/ogre/ballo_songs.luau is written by
this too. A high note is on the top row (W), a low one on the bottom (D).

    tools/make_ballo_songs.py            all of it
    tools/make_ballo_songs.py --keys     the keys alone
"""
import math
import multiprocessing
import os
import random
import sys

from make_ogre_sounds import (OUT, RATE, TAU, add, bell, crash, drum, funk_bass, hat, hz, lowpass, noise, pluck,
                              bandpass, reed, save, secs, snare, tambourine, tuba)

LEN, TAIL = 24.0, 2.0
QUIET, LAST = 3.0, 23.0      # no key before or after (ballo.luau QUIET)
_ = None                     # the note before goes on
R = 0                        # silence

# ---------------------------------------------------------------- the tunes, a bar a line, a slot a note

# 90 bpm in 3/4, two slots a beat. F major.
VALZER = [
    [R, _, _, _, _, _], [R, _, _, _, 72, _],
    [77, _, _, _, 76, _], [72, _, _, _, 69, _], [70, _, 72, _, 74, _], [72, _, _, _, 72, _],
    [74, _, 77, _, 82, _], [81, _, _, 79, 77, _], [76, 77, 79, _, 76, 74], [72, 77, 81, _, 77, _],
    [79, 77, 76, 74, 72, 76], [77, _, 81, _, _, _],
]
VALZER_CHORDS = ["F", "C7", "F", "F", "C7", "F", "Bb", "F", "C7", "F", "C7", "F"]

# 120 bpm, three slots a beat. A minor.
TARANTELLA = [
    [R, _, _, _, _, _, _, _, _, _, _, _], [R, _, _, _, _, _, 64, 68, 71, 76, 74, 71],
    [69, 72, 76, 76, 75, 76, 77, 76, 74, 76, _, 72], [74, 72, 71, 72, 71, 69, 68, 69, 71, 64, _, 64],
    [69, 72, 76, 76, 75, 76, 77, 76, 74, 76, _, 72], [71, 72, 74, 72, 71, 68, 69, _, _, 69, _, 76],
    [77, 76, 77, 81, _, 77, 76, 75, 76, 81, _, 76], [74, 73, 74, 76, _, 71, 72, 71, 72, 76, _, 69],
    [77, 76, 77, 81, _, 77, 76, 75, 76, 81, _, 76], [74, 76, 74, 71, 74, 71, 68, 71, 74, 76, _, _],
    [81, 80, 81, 76, 77, 76, 74, 76, 74, 71, 68, 71], [69, 72, 76, 81, _, 76, 81, _, _, _, _, _],
]
TARANTELLA_CHORDS = [("Am", "Am"), ("Am", "E"), ("Am", "Am"), ("E", "E"), ("Am", "Am"), ("E", "Am"), ("Dm", "Am"),
                     ("E", "Am"), ("Dm", "Am"), ("E", "E"), ("Am", "E"), ("Am", "Am")]

# 120 bpm, two slots a beat. E minor, the blue note in it.
BREAK = [
    [R, _, _, _, _, _, _, _], [R, _, _, _, 64, _, 67, R],
    [64, R, 64, 67, _, 69, _, 67], [71, _, 69, 67, _, 64, _, R], [64, R, 64, 67, _, 69, _, 67], [64, 67, _, 69, 70, 69, 67, R],
    [76, _, 74, _, 71, _, 69, 71], [74, _, 71, 69, _, 67, 64, R], [76, _, 74, _, 71, _, 69, 71], [67, 69, 70, 71, _, 74, _, 76],
    [76, 76, R, 74, 76, R, 71, 74], [76, 74, 71, R, 76, _, _, _],
]
CHORDS = {"F": (41, (57, 60, 65)), "C7": (36, (55, 58, 64)), "Bb": (46, (58, 62, 65)), "Am": (45, (57, 60, 64)),
          "E": (40, (56, 59, 64)), "Dm": (38, (57, 62, 65))}


def notes(tune, slot):
    """(slot's number, midi, seconds) of every note."""
    flat, out = [n for bar in tune for n in bar], []
    for i, n in enumerate(flat):
        if n:
            j = i + 1
            while j < len(flat) and flat[j] is None:
                j += 1
            out.append((i, n, (j - i) * slot))
    return out


def keys(tune, slot, quick=0):
    """A letter a slot. `quick` slots a beat, where they are too quick for all: the beat's, and the last after a hold."""
    taken = []
    flat = [n for bar in tune for n in bar]
    for i, n, _s in notes(tune, slot):
        if QUIET - 1e-6 <= i * slot <= LAST + 1e-6 and (not quick or i % quick == 0 or (i % quick == 2 and flat[i - 1] is None)):
            taken.append((i, n))
    # The rows share the tune's notes out evenly, a note always on the same one.
    order = sorted(n for _i, n in taken)
    row = {n: "dsaw"[min(3, (order.index(n) + order.count(n) // 2) * 4 // len(order))] for n in set(order)}
    out = ["."] * len(flat)
    for i, n in taken:
        out[i] = row[n]
    return "".join(out)


# ---------------------------------------------------------------- the playing

def put(buf, t, xs, gain):
    add(buf, t, xs, gain, wrap=False)


def hall(xs, wet):
    """A small square with houses round it: four echoes that feed themselves, dulled."""
    out = list(xs)
    for ms, back in ((29.7, .74), (37.1, .71), (41.1, .69), (43.7, .67)):
        n = int(ms / 1000 * RATE)
        line, dull, k = [0.0] * n, 0.0, 0
        for i, x in enumerate(xs):
            y = line[k]
            dull += .45 * (y - dull)
            line[k] = x + dull * back
            out[i] += wet * y
            k = (k + 1) % n
    return out


def strings(f, s, rng):
    """A mandolin's pair. pluck()'s string is a whole number of samples long, and out of tune up high beside the
    accordion: here it is read a little faster or slower, to the note."""
    n = int(s * RATE)
    out = [0.0] * n
    for g in (f, f * 1.003):
        step = g * (int(RATE / g) + .5) / RATE
        xs = pluck(g, s * step + .01, rng, .8)
        for i in range(n):
            k = i * step
            j = int(k)
            out[i] += (xs[j] + (xs[j + 1] - xs[j]) * (k - j)) * min(1, (n - i) / (.02 * RATE))
    return out


def lead(f, dur):
    """The break dance's voice: two saws a hair apart, a filter that shuts on each note."""
    out, a, b = [], 0.0, 0.0
    for i in range(int((dur + .05) * RATE)):
        t = i / RATE
        vib = 1 + (.006 * math.sin(TAU * 5.5 * t) if t > .18 else 0)
        a, b = (a + f * vib / RATE) % 1, (b + f * 1.006 * vib / RATE) % 1
        env = min(1, t / .005) * (.45 + .55 * math.exp(-t / .15)) * (1 if t < dur else math.exp(-(t - dur) / .015))
        out.append((a + b - 1) * env)
    return lowpass(lowpass(out, lambda i: 900 + 4500 * math.exp(-i / RATE / .12)), 6000)


def scratch(rng, s=.45):
    nz, out, ph = noise(rng, s), [], 0.0
    for i, x in enumerate(nz):
        t = i / RATE
        rate = abs(math.sin(TAU * 4 * t))
        ph += 320 * rate * (1 + .5 * t) / RATE
        out.append(((2 * (ph % 1) - 1) * .6 + .5 * x) * rate * (1 if t % .125 < .09 else .1) * math.sin(math.pi * t / s))
    return bandpass(out, lambda i: 500 + 1800 * abs(math.sin(TAU * 4 * i / RATE)), 1.5)


def ballo_valzer():
    rng, buf, beat = random.Random(181), secs(LEN + TAIL), 2 / 3
    for b, name in enumerate(VALZER_CHORDS):
        root, chord = CHORDS[name]
        t, full, last = b * 2.0, b >= 6, b == 11
        put(buf, t, tuba(hz(root), .45), .8)
        if b % 2 == 0:
            put(buf, t, bell(hz(41), 3.0, .3, rng, .8), .28)
        for k in (1, 2):
            if last and k == 2:
                break
            put(buf, t + k * beat, reed([hz(m) for m in chord], .9 if last else .2, .8, rng), .2 if last else .13)
            put(buf, t + k * beat, tambourine(rng, .6), .16 if full else .07)
            if full and not last:
                put(buf, t + k * beat, tuba(hz(root + (7 if k == 1 else 12)), .2), .3)
        if full:                                             # the strings under it, an arpeggio
            for k, m in enumerate((chord[0], chord[1], chord[2], chord[1] + 12, chord[2], chord[1])):
                if not last or k < 2:
                    put(buf, t + k * beat / 2, strings(hz(m), .3, rng), .16)
    put(buf, 12.0, crash(rng), .16)
    for i, m, s in notes(VALZER, beat / 2):
        t = i * beat / 2
        s = min(s, 1.0) if t > 22.5 else s - .05
        put(buf, t, reed([hz(m)], s, .9, rng), .36)
        if t >= 12:                                          # and a second voice a third or so below
            chord = CHORDS[VALZER_CHORDS[int(t / 2 + 1e-6)]][1]
            under = max(c + o for c in chord for o in (0, 12) if c + o < m - 2)
            put(buf, t, reed([hz(under)], s, .7, rng), .16)
            put(buf, t, strings(hz(m), min(s, .5), rng), .2)
    put(buf, 22 + beat, tuba(hz(41), .9), .9)
    put(buf, 22 + beat, bell(hz(53), 2.4, .5, rng, .8), .4)
    return hall(buf, .10)


def ballo_tarantella():
    rng, buf, beat = random.Random(182), secs(LEN + TAIL), .5
    for b, pair in enumerate(TARANTELLA_CHORDS):
        t0 = b * 2.0
        for k in range(4):
            t = t0 + k * beat
            if t > 23.1:
                break
            root, chord = CHORDS[pair[k // 2]]
            for j, a in enumerate((1.0, .45, .7)):           # the tamburello, in threes
                put(buf, t + j * beat / 3, tambourine(rng, a), .34 if b >= 6 else .26)
            if b >= 1:
                put(buf, t, tuba(hz(root if k % 2 == 0 else root + 7), .2), .55)
                put(buf, t + beat * 2 / 3, reed([hz(m) for m in chord], .09, .8, rng), .11)
            if b >= 6:
                put(buf, t, drum(120, 60, .12, .3, .4, .5, rng), .45)
        hit = t0 + (2 if b == 11 else 3) * beat              # where he stamps, and the last of all
        put(buf, hit, drum(110, 42, .45, 1.2, .5, .9, rng), .95)
        put(buf, hit, bell(hz(57), 1.8, 1.0, rng, .6), .3)
    put(buf, 12.0, crash(rng), .2)
    put(buf, 20.0, crash(rng), .2)
    for i, m, s in notes(TARANTELLA, beat / 3):
        t = i * beat / 3
        s = min(s, .9)
        first = i % 3 == 0
        put(buf, t, strings(hz(m), s, rng), .75 if first else .55)
        if 12 <= t < 16 or t >= 20:
            put(buf, t, reed([hz(m)], s - .03, .9, rng), .2)
        if t >= 16:
            put(buf, t, strings(hz(m - 12), s, rng), .25)
    put(buf, 23.0, reed([hz(m) for m in (57, 60, 64, 69)], .8, .9, rng), .2)
    return hall(buf, .09)


def ballo_break():
    rng, buf, beat = random.Random(183), secs(LEN + TAIL), .5
    riff = [(0, 40, 1.5), (1.5, 40, .5), (2.5, 52, .5), (3, 50, .5), (4, 43, 1), (6, 45, .5), (7, 47, .75),
            (8, 40, 1.5), (9.5, 40, .5), (10.5, 43, .5), (11, 45, .5), (12, 38, 1.5), (14, 47, .5), (15, 50, .5)]
    for b in range(12):
        t0, last = b * 2.0, b == 11
        for k in (0, 1.5, 2.75 if b % 2 else 2.5):
            if not (last and k > 2):
                put(buf, t0 + k * beat, drum(150, 48, .18, .4, .3, .4, rng), .8)
        for k in (1, 3):
            if not (last and k == 3):
                put(buf, t0 + k * beat, snare(rng), .6)
        for k in range(8 if b < 6 else 16):
            step = .25 if b < 6 else .125
            if not (last and k * step > 1.0):
                put(buf, t0 + k * step, hat(rng, .06, .03 if k % 2 else .015), .2)
        if b == 1 or (b >= 2 and b % 2 == 0):
            for at, m, ln in riff if b > 1 else riff[8:]:
                put(buf, t0 + (at if b > 1 else at - 8) * beat / 2, funk_bass(hz(m), ln * beat / 2), .5)
        if 6 <= b < 11:                                      # brass off the beat
            for at in (.75, 1.75):
                put(buf, t0 + at, reed([hz(m) for m in ((52, 59, 64, 67) if b % 2 == 0 else (50, 57, 62, 66))], .1, 1.0, rng), .1)
        if b % 2 == 1 and b < 11:                            # his heavy hit, on the bar's last beat
            put(buf, t0 + 1.5, drum(90, 34, .5, 1.0, .5, .8, rng), .8)
    for t in (4.0, 12.0, 20.0):
        put(buf, t, crash(rng), .3)
    for t in (.5, 1.5, 7.5, 15.5):
        put(buf, t, scratch(rng), .55)
    for i, m, s in notes(BREAK, beat / 2):
        t = i * beat / 2
        s = min(s, .5)
        put(buf, t, lead(hz(m), s - .04), .7)
        if t >= 12:
            put(buf, t, lead(hz(m - 12), s - .04), .3)
    for m in (40, 52):
        put(buf, 23.0, funk_bass(hz(m), .8), .5)
    put(buf, 22.0, funk_bass(hz(40), .4), .5)
    put(buf, 23.0, drum(90, 34, .5, 1.2, .5, .8, rng), 1.2)
    put(buf, 23.0, crash(rng), .4)
    return hall(buf, .05)


SONGS = [(ballo_valzer, VALZER, 1 / 3, 0, 2), (ballo_tarantella, TARANTELLA, .5 / 3, 3, 3), (ballo_break, BREAK, .25, 0, 2)]


def write_keys():
    lines = ["--!strict", "-- Written by tools/make_ballo_songs.py: do not edit. Each song's keys, one a note of its tune: a letter a slot,",
             '-- "." for none; `slot` its seconds, `beat` how many slots a beat has.', "return {"]
    for fn, tune, slot, quick, beat in SONGS:
        k = keys(tune, slot, quick)
        assert len(k) * slot - LEN < 1e-6 < len(k) * slot, fn.__name__
        played = [i for i, c in enumerate(k) if c != "."]
        print(fn.__name__, len(played), "keys", {c: k.count(c) for c in "wasd"}, "nearest", round(min(
            b - a for a, b in zip(played, played[1:])) * slot, 3), "s")
        lines.append(f'    {fn.__name__} = {{ slot = 24/{len(k)}, beat = {beat}, keys = "{k}" }},')
    with open(os.path.join(OUT, "ballo_songs.luau"), "w") as fh:
        fh.write("\n".join(lines + ["}"]) + "\n")


def record(fn):
    save(fn.__name__, fn())


if __name__ == "__main__":
    write_keys()
    if "--keys" not in sys.argv:
        with multiprocessing.Pool(3) as pool:
            pool.map(record, [s[0] for s in SONGS])
