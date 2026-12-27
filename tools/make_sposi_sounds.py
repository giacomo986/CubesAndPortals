#!/usr/bin/env python3
"""The sounds of the two worlds of the bride and the groom (games/cimitero, games/wasteland), synthesised: pure
Python to a .wav, then ffmpeg to a mono .ogg, as tools/make_weather_sounds.py. Seeded.

    tools/make_sposi_sounds.py [oscuro|borgo|cimitero|novelli|compagnie|sposa|celebrante|anime|pala|wasteland|predoni|inseguimento|divoratore]
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_weather_sounds import ROOT, RATE, write  # noqa: E402

TAU = 2 * math.pi


def tones(length, parts, attack=.004):
    """Partials (hertz, loudness, how long each rings)."""
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        out.append(min(1, t / attack) * sum(a * math.sin(TAU * f * t) * math.exp(-t / d) for f, a, d in parts))
    return out


def hiss(rng, length, low, high, shape):
    """Noise between two one-pole filters, `shape(t)` its loudness."""
    out, a, b = [], 0.0, 0.0
    for i in range(int(length * RATE)):
        w = rng.uniform(-1, 1)
        a += (w - a) * min(1, TAU * high / RATE)
        b += (a - b) * min(1, TAU * low / RATE)
        out.append((a - b) * shape(i / RATE))
    return out


def mix(*sounds):
    out = [0.0] * max(len(s) for s, *_ in sounds)
    for s, loud, *at in sounds:
        n = int((at[0] if at else 0) * RATE)
        out.extend([0.0] * (n + len(s) - len(out)))
        for i, v in enumerate(s):
            out[n + i] += v * loud
    return out


def bell(f, length):
    return tones(length, ((f * .5, .6, 2.6), (f, 1, 1.8), (f * 1.19, .5, 1.3), (f * 1.5, .35, .9), (f * 2, .6, .9), (f * 2.52, .25, .5),
                          (f * 2.98, .2, .35), (f * 4.1, .12, .2)))


def voice(rng, length, base, vowels, breath=.1, wobble=5, slide=0.0):
    """A murmur: a buzz of harmonics through two moving formants, in syllables."""
    out, ph = [], 0.0
    n = len(vowels)
    for i in range(int(length * RATE)):
        t = i / RATE
        at = min(n - 1e-6, t / length * n)
        k, u = int(at), at % 1
        f1, f2 = vowels[k]
        g1, g2 = vowels[min(n - 1, k + 1)]
        f1, f2 = f1 + (g1 - f1) * u * u, f2 + (g2 - f2) * u * u
        f = base * (1 + .05 * math.sin(k * 2.4) + slide * t / length) * (1 + .012 * math.sin(TAU * wobble * t))
        ph += f / RATE
        v = 0.0
        for h in range(1, 18):
            hz = f * h
            if hz > 3600:
                break
            v += (math.exp(-((hz - f1) / 150) ** 2) + .6 * math.exp(-((hz - f2) / 220) ** 2) + .05) * math.sin(TAU * h * ph) / h ** .3
        out.append((v + breath * rng.uniform(-1, 1)) * math.sin(math.pi * min(1, u * 1.15)) ** .6 * min(1, (length - t) / .05))
    return out


VOWELS = {"a": (760, 1250), "e": (480, 1850), "i": (300, 2250), "o": (480, 900), "u": (320, 720), "m": (240, 1000)}


def say(rng, word, base, length, **more):
    return voice(rng, length, base, [VOWELS[c] for c in word], **more)


def echo(s, delay=.13, loud=.42, times=4):
    return mix(*((s, loud ** n, n * delay) for n in range(times)))


def scrape(rng, length, f):
    """Stone over stone: noise in grains."""
    grain = [rng.uniform(.2, 1) for _ in range(int(length * 60) + 2)]
    return hiss(rng, length, f, f * 5, lambda t: grain[int(t * 60)] * min(1, t / .03) * min(1, (length - t) / .1))


def cimitero():
    r = random.Random(1312)
    fade = lambda n, k=3.0: (lambda t: math.exp(-t * k) * min(1, (n - t) / .03))          # noqa: E731
    return {
        "rintocco": bell(146, 3.6),
        "falce": mix((hiss(r, .7, 500, 5200, lambda t: math.sin(math.pi * t / .7) ** 2), 1), (bell(440, 1.2), .25, .12)),
        "fiamma": mix((hiss(r, 1.6, 200, 2600, lambda t: min(1, t / .08) * math.exp(-t * 2.4)), .9),
                      (tones(2.2, ((523, .5, 1), (659, .4, 1), (784, .4, 1.1), (1046, .25, .8)), .12), .7, .1)),
        "pietra": scrape(r, .5, 160),
        "spettro_say": echo(say(r, "uoou", 210, 1.4, breath=.5, wobble=4, slide=-.25)),
        "spettro_attack": echo(say(r, "iai", 420, .5, breath=.7, slide=.5), .07),
        "spettro_hurt": echo(say(r, "ei", 380, .3, breath=.6, slide=-.4), .06),
        "spettro_death": echo(say(r, "aeuuu", 360, 1.5, breath=.6, slide=-.7)),
        "sposa_pietra_attack": mix((scrape(r, .35, 240), 1), (echo(say(r, "ia", 520, .5, breath=.5, slide=-.3), .05), .7, .05)),
        "sposa_pietra_hurt": mix((tones(.2, ((310, 1, .04), (720, .7, .03), (1490, .5, .02))), 1), (scrape(r, .2, 500), .5)),
        "sposa_pietra_death": mix((scrape(r, 1.3, 120), 1), (hiss(r, 1.2, 60, 900, fade(1.2, 3)), 1.2, .15)),
        "gargoyle_say": mix((say(r, "oaa", 96, .8, breath=.5, wobble=17), 1), (scrape(r, .7, 200), .4)),
        "gargoyle_hurt": mix((say(r, "ae", 120, .3, breath=.5, wobble=17), 1), (scrape(r, .2, 400), .7)),
        "gargoyle_death": mix((say(r, "aou", 110, .9, breath=.5, wobble=15, slide=-.5), 1), (scrape(r, 1.2, 130), .9, .2)),
        "gargoyle_shoot": mix((scrape(r, .3, 300), 1), (hiss(r, .3, 300, 2500, fade(.3, 9)), .6)),
        "becchino_say": say(r, "moamuoem", 92, 1.1, breath=.16, wobble=6, slide=-.1),
        "anima_say": echo(say(r, "umoiua", 230, .8, breath=.32, wobble=5), .09, .5),
        # The fight's: the blade through the air, on bone, on a coffin's lid; what is thrown; the glint before a blow.
        "spada": mix((hiss(r, .26, 900, 7500, lambda t: math.sin(math.pi * min(1, t / .22)) ** 3), 1), (tones(.4, ((1870, .3, .1), (2790, .2, .07))), .22, .05)),
        "spada_forte": mix((hiss(r, .5, 260, 5200, lambda t: math.sin(math.pi * min(1, t / .4)) ** 2), 1), (bell(330, 1.0), .22, .12)),
        "colpo": mix((hiss(r, .16, 200, 3800, fade(.16, 20)), 1), (tones(.22, ((150, 1, .06), (420, .6, .03), (980, .4, .02))), 1)),
        "parata": mix((tones(.5, ((410, .8, .08), (1230, .7, .12), (2210, .4, .1))), 1), (hiss(r, .08, 1500, 8000, fade(.08, 40)), .8)),
        "lume": mix((tones(.3, ((1320, .6, .07), (1980, .4, .05))), .7), (hiss(r, .14, 1200, 6000, fade(.14, 22)), .5)),
        "lampo": tones(.45, ((2637, .6, .12), (3951, .4, .1), (5274, .2, .07)), .002),
        "passo": mix((tones(.2, ((190, 1, .05), (330, .5, .04))), 1), (hiss(r, .2, 400, 3000, fade(.2, 14)), .5)),
        "salto": hiss(r, .3, 500, 4200, lambda t: math.sin(math.pi * min(1, t / .28)) ** 2),
        # The glove: a rush of air with something growling in it; and a hand of light going out, and shutting.
        "guanto": mix((hiss(r, .45, 120, 2600, lambda t: math.sin(math.pi * min(1, t / .4)) ** 2), 1), (say(r, "uo", 62, .42, breath=.5, wobble=27, slide=-.3), .9),
                      (tones(.4, ((55, 1, .16), (110, .5, .1))), .8, .1)),
        "guanto_presa": mix((hiss(r, .3, 700, 6000, lambda t: math.sin(math.pi * min(1, t / .24)) ** 3), .8), (tones(.5, ((233, .6, .16), (349, .5, .14), (466, .3, .1), (739, .25, .08))), .6),
                            (say(r, "oa", 70, .4, breath=.5, wobble=25, slide=.4), .7, .1), (hiss(r, .1, 200, 3000, fade(.1, 34)), 1, .16)),
        "scatto": mix((hiss(r, .28, 300, 6500, lambda t: min(1, t / .03) * math.exp(-t * 11)), 1), (tones(.2, ((90, 1, .05), (180, .4, .03))), .6)),
    }


def wasteland():
    r = random.Random(1933)
    clank = lambda f: tones(.5, ((f, 1, .09), (f * 2.76, .6, .06), (f * 5.4, .35, .03), (f * 1.5, .3, .12)), .001)      # noqa: E731
    fade = lambda n, k=3.0: (lambda t: math.exp(-t * k) * min(1, (n - t) / .03))          # noqa: E731
    out = {
        "chiave": mix((clank(620), 1), (hiss(r, .12, 400, 5000, fade(.12, 30)), .5)),
        "campana": echo(bell(294, 3.4), .31, .3, 3),
        "resa": mix((clank(410), .7), (clank(560), .5, .12), (clank(330), .4, .21), (say(r, "oeo", 170, .5, breath=.4, slide=.3), .8, .05)),
        "urlo": mix((say(r, "maaaea", 98, 1.7, breath=.8, wobble=23, slide=.5), 1), (say(r, "uaaaoa", 147, 1.6, breath=.5, wobble=19, slide=.35), .7, .04)),
        "meccanico_say": say(r, "oaeamoe", 118, 1.0, breath=.2, wobble=5, slide=-.05),
        "moltiplicato_say": mix(*((say(r, "eao", 152 + k * 5, .55, breath=.3), .6, k * .045) for k in range(3))),
        "moltiplicato_hurt": mix((say(r, "ao", 176, .25, breath=.4, slide=-.3), 1), (clank(480), .25)),
        "moltiplicato_death": mix(*((say(r, "aoou", 160 - k * 9, .8, breath=.4, slide=-.5), .6, k * .07) for k in range(3))),
    }
    for who, f in (("man", 88), ("woman", 164)):              # the same three words, each time a little lower
        out["mormorio_" + who] = mix(*((say(r, "iaeo", f * (1 - k * .06), .75, breath=.45, wobble=9), 1 - k * .2, k * .8) for k in range(3)))
    for who, f in (("zio", 74), ("cugina", 150), ("testimone", 96), ("parroco", 84)):
        bubble = hiss(r, .4, 90, 700, lambda t: abs(math.sin(TAU * 13 * t)) * math.exp(-t * 5))
        out[f"invitato_{who}_hurt"] = mix((say(r, "ae", f * 1.3, .32, breath=.7, wobble=21, slide=-.3), 1), (bubble, 1.2))
        out[f"invitato_{who}_death"] = mix((say(r, "aeoum", f * 1.2, 1.5, breath=.6, wobble=11, slide=-.6), 1), (bubble, 1.5, .5), (bubble, 1.2, .9))
    return out


def carillon(notes, bass=None, long=1.1):
    """A music box that has been under the ground: a few teeth of its comb a little flat."""
    parts = []
    for n, (f, at) in enumerate(notes):
        f *= 1 - .006 * (n % 2)
        parts.append((tones(long, ((f, 1, .34), (f * 2.01, .35, .16), (f * 3.98, .16, .07), (f * 5.4, .06, .03)), .002), .8, at))
    if bass:
        parts.append((tones(long, ((bass, 1, .3), (bass * 2, .45, .2), (bass * 3, .12, .1)), .012), 1.1))
    return mix(*parts)


def novelli():
    """The waltz the dead pair turns to, a sound to a beat, and what becomes of them."""
    r = random.Random(1412)
    fade = lambda k: (lambda t: math.exp(-t * k))                                       # noqa: E731
    e, a, c, d, b, g = 659.3, 440.0, 523.3, 587.3, 493.9, 415.3
    bones = lambda n, gap: mix(*((tones(.16, ((f, 1, .022), (f * 2.7, .5, .012), (f * 5.1, .3, .006)), .001), .7, k * gap * (.7 + .6 * r.random())) for k, f in ((k, 420 + 380 * r.random()) for k in range(n))))  # noqa: E731
    return {
        "valzer_1": carillon([(e, 0), (a * 2, .25)], 110),
        "valzer_2": carillon([(d * 2, 0), (c * 2, .25)], 73.4),
        "valzer_3": carillon([(b * 2, 0), (g * 2, .25)], 82.4),
        "valzer_4": carillon([(a * 2, 0), (e, .25)], 110),
        "valzer_p": carillon([(a, 0), (c, .012), (e, .02)], None, .5),
        "novelli_lancio": mix((hiss(r, .5, 700, 5000, lambda t: math.sin(math.pi * min(1, t / .5)) ** 2), .9), (carillon([(e * 2, 0), (a * 4, .07)]), .4)),
        "novelli_divisi": mix((carillon([(e, 0), (d * 1.03, .03), (g, .05)]), .8), (bones(4, .06), .7), (hiss(r, .4, 300, 3000, fade(9)), .5)),
        "novelli_insieme": carillon([(a, 0), (c, .09), (e, .18), (a * 2, .27)]),
        "novelli_crepa": mix((bones(5, .035), .9), (hiss(r, .3, 1500, 7000, fade(18)), .5)),
        "novelli_ginocchio": mix((bones(3, .08), .8), (carillon([(e, .1), (d, .4), (c * .99, .75)], None, 1.3), .7)),
        "novelli_grido": mix((echo(say(r, "aiaea", 240, 1.0, breath=.7, wobble=17, slide=.3), .09), 1), (bell(98, 1.4), .3)),
        "novelli_fine": mix(*((carillon([(f, 0)], bs, 1.6), .8, k * .5) for k, (f, bs) in enumerate(((e, None), (a * 2, 110), (g * 2, None), (b * 2, 82.4), (a * 2, None), (a * 2, 110))))),
    }


def compagnie():
    """Those of the cemetery that come after the pair: mourners, bearers, wax, the ringer, the veil."""
    r = random.Random(1501)
    fade = lambda k: (lambda t: math.exp(-t * k))                                       # noqa: E731
    puff = lambda n: (lambda t: math.sin(math.pi * min(1, t / n)) ** 2)                 # noqa: E731
    wood = lambda f: tones(.35, ((f, 1, .07), (f * 1.6, .6, .05), (f * 2.7, .35, .03)), .001)      # noqa: E731
    creak = lambda n, f: tones_bend(r, n, f)                                            # noqa: E731
    three = lambda word, n, breath, slide, gap: mix(*((echo(say(r, word, f, n, breath=breath, wobble=6, slide=slide), .11), .55, k * gap) for k, f in enumerate((294, 262, 349))))   # noqa: E731
    stamp = mix((tones(.4, ((62, 1, .09), (110, .6, .05))), 1.2), (hiss(r, .3, 80, 900, fade(12)), .8))
    out = {
        "prefica_piange": three("uou", .7, .5, -.2, .34),
        "prefica_respira": mix((hiss(r, 1.2, 900, 6000, lambda t: (t / 1.2) ** 2), 1), (hiss(r, 1.2, 300, 2200, lambda t: (t / 1.2) ** 3), .7)),
        "prefica_lamento": three("aeoau", 2.0, .4, .18, .07),
        "prefica_soffoca": mix(*((say(r, "ei", 330 - k * 40, .22, breath=.9, wobble=30, slide=-.3), .8, k * .19) for k in range(4))),
        "prefica_stoffa": mix((hiss(r, .35, 1200, 7000, lambda t: abs(math.sin(TAU * 31 * t)) * math.exp(-t * 7)), 1), (hiss(r, .1, 300, 2500, fade(30)), .7)),
        "prefica_hurt": echo(say(r, "ai", 340, .3, breath=.6, slide=-.2), .08), "prefica_death": three("aou", 1.6, .6, -.6, .1),
        "portatori_passo": mix((stamp, .7), (wood(150), .3, .05)),
        "portatori_pesta": mix((stamp, 1, .24), (stamp, 1.25, .68), (wood(190), .5, .27), (wood(170), .6, .71)),
        "portatori_carica": mix(*((stamp, .6, k * .13) for k in range(6)), (say(r, "ooa", 66, .9, breath=.8, wobble=19, slide=.4), .9)),
        "portatori_colpo": mix((wood(120), 1.2), (wood(210), .7, .06), (stamp, 1), (hiss(r, .5, 200, 2600, fade(9)), .5)),
        "portatori_coperchio": mix((wood(240), 1), (tones(.6, ((180, 1, .2), (270, .4, .14))), .9), (hiss(r, .3, 500, 4000, puff(.3)), .5, .05)),
        "portatori_aperta": mix((wood(130), 1.2), (creak(.8, 260), .6, .1), (say(r, "aoo", 80, .8, breath=.7, wobble=17), .8, .3)),
        "cerimoniere_accende": mix((hiss(r, .7, 300, 4200, lambda t: min(1, t / .05) * math.exp(-t * 5)), 1), (say(r, "aom", 98, 1.2, breath=.3, wobble=4), .7, .15)),
        "cerimoniere_molle": mix((hiss(r, .3, 80, 900, lambda t: abs(math.sin(TAU * 9 * t)) * math.exp(-t * 7)), 1.3), (tones(.2, ((130, 1, .05),)), .5)),
        "cerimoniere_indurisce": mix(*((tones(.12, ((1400 + 300 * r.random(), .6, .03), (2900, .3, .02)), .001), .8, k * .05 * (1 + r.random())) for k in range(9)), (hiss(r, .5, 2000, 8000, fade(8)), .5)),
        "cerimoniere_rompe": mix((scrape(r, .6, 420), 1), *((tones(.15, ((900 + 700 * r.random(), .8, .04),), .001), .7, .04 * k) for k in range(8)), (stamp, .8)),
        "cerimoniere_braccio": mix((hiss(r, .45, 150, 1600, puff(.45)), 1.2), (hiss(r, .2, 100, 900, fade(12)), 1, .16)),
        "cerimoniere_spruzzo": hiss(r, .8, 200, 3000, lambda t: min(1, t / .05) * (1 - t / .8) * (.6 + .4 * math.sin(TAU * 19 * t))),
        "cerimoniere_cade": mix((say(r, "aoum", 110, 1.8, breath=.4, wobble=5, slide=-.6), 1), (hiss(r, 1.4, 60, 700, lambda t: abs(math.sin(TAU * 5 * t)) * math.exp(-t * 2)), 1.2, .3)),
        "cerimoniere_hurt": hiss(r, .2, 100, 1200, fade(14)), "cerimoniere_death": say(r, "oum", 90, 1.2, breath=.5, slide=-.5),
        "campanaro_fune": creak(.45, 410), "campanaro_cade": mix((say(r, "aiao", 210, .8, breath=.5, wobble=13, slide=-.6), 1), (stamp, .9, .6)),
        "campanaro_hurt": say(r, "ae", 190, .3, breath=.5, wobble=15), "campanaro_death": mix((say(r, "aeou", 180, 1.3, breath=.5, wobble=11, slide=-.6), 1), (bell(196, 1.8), .5, .7)),
        "velo_fruscio": hiss(r, .5, 1500, 7000, lambda t: puff(.5)(t) * (.6 + .4 * math.sin(TAU * 11 * t))),
        "velo_gonfia": mix((hiss(r, 1.1, 600, 4200, lambda t: (t / 1.1) ** 1.5), 1), (echo(say(r, "au", 392, 1.0, breath=.7, slide=.3)), .6, .1)),
        "velo_tuffo": mix((hiss(r, .5, 700, 6500, puff(.45)), 1.1), (say(r, "ia", 494, .4, breath=.8, slide=-.3), .5)),
        "velo_avvolge": mix((hiss(r, .4, 900, 5000, fade(8)), .9), (carillon([(659.3, 0), (622.3, .12)], None, .8), .6)),
        "velo_strappo": mix((hiss(r, .5, 1800, 9000, lambda t: abs(math.sin(TAU * 43 * t)) * math.exp(-t * 5)), 1.2), (echo(say(r, "ei", 523, .4, breath=.7, slide=-.4)), .5)),
        "velo_hurt": hiss(r, .2, 1500, 8000, fade(16)), "velo_death": mix((hiss(r, 1.2, 1200, 6000, lambda t: puff(1.2)(t)), .9), (echo(say(r, "aeu", 440, 1.1, breath=.7, slide=-.5)), .7)),
    }
    return out


def organ(f, long, loud=1.0, soft=False):
    """A pipe of a church organ: it comes in slowly, and stops."""
    n = int(long * RATE)
    stops = ((.5, .35), (1, 1), (2, .5), (3, .16), (4, .2)) if not soft else ((1, 1), (2, .3), (4, .1))
    out = [0.0] * n
    for k, a in stops:
        w = TAU * f * k / RATE
        for i in range(n):
            out[i] += a * math.sin(w * i)
    up, down = .03 * RATE, .09 * RATE
    return [v * loud * min(1, i / up, (n - i) / down) for i, v in enumerate(out)]


# Eight bars in four, in A minor, with a wedding march's step: chords, and the tune over them (a note, its beats).
CHORDS = ((110, 220, 261.6, 329.6), (73.4, 220, 293.7, 349.2), (82.4, 207.7, 246.9, 329.6), (110, 220, 261.6, 329.6),
          (87.3, 220, 261.6, 349.2), (130.8, 196, 261.6, 329.6), (73.4, 174.6, 246.9, 293.7), (82.4, 207.7, 246.9, 329.6))
TUNE = ((440, 1), (659.3, .75), (659.3, .25), (659.3, 2), (698.5, 1), (659.3, .75), (587.3, .25), (587.3, 2), (659.3, 1), (493.9, .75), (523.3, .25), (587.3, 2),
        (523.3, 1), (493.9, .75), (493.9, .25), (440, 2), (440, 1), (698.5, .75), (698.5, .25), (880, 2), (784, 1), (659.3, .75), (659.3, .25), (523.3, 2),
        (587.3, 1), (698.5, .75), (659.3, .25), (587.3, 1), (493.9, 1), (659.3, 1), (415.3, 1), (493.9, 2))


def march(beat, drums):
    """The tune, going round without a seam: what still rings at its end is at its beginning."""
    r = random.Random(9)
    whole = int(32 * beat * RATE)
    parts = []
    for n, chord in enumerate(CHORDS):
        at = n * 4 * beat
        parts.append((organ(chord[0], 3.9 * beat), .8, at))
        for f in chord[1:]:
            if drums:                       # repeated, quick, as strings do
                parts += [(organ(f, .22 * beat * 2, 1, True), .22, at + k * beat / 2) for k in range(8)]
            else:
                parts.append((organ(f, 3.8 * beat, 1, True), .22, at))
        if drums:
            hit = mix((tones(.5, ((52, 1.4, .14), (88, .7, .07))), 1), (hiss(r, .3, 60, 1400, lambda t: math.exp(-t * 16)), .5))
            parts += [(hit, 1.5, at), (hit, .9, at + 2 * beat), (hit, .7, at + 3.5 * beat), (bell(chord[1] * 2, 2.6), .35, at)]
        elif n % 2 == 0:
            parts.append((bell(chord[1], 3.2), .3, at))
    at = 0.0
    for f, long in TUNE:
        parts.append((organ(f, long * beat * .94), .55, at))
        at += long * beat
    out = mix(*parts)
    for i in range(whole, len(out)):
        out[i - whole] += out[i]
    return out[:whole]


def sposa():
    """The bride: her scythe, her roses, the bell nobody rang for her, and the march."""
    r = random.Random(1822)
    fade = lambda k: (lambda t: math.exp(-t * k))                                       # noqa: E731
    puff = lambda n: (lambda t: math.sin(math.pi * min(1, t / n)) ** 2)                 # noqa: E731
    steel = lambda f, n: tones(n, ((f, 1, n * .35), (f * 1.51, .6, n * .28), (f * 2.76, .5, n * .2), (f * 4.07, .3, n * .12)), .002)       # noqa: E731
    stamp = mix((tones(.5, ((58, 1.3, .12), (101, .7, .06))), 1.2), (hiss(r, .4, 70, 1200, fade(11)), .9))
    links = lambda n, gap: mix(*((steel(900 + 900 * r.random(), .16), .6, k * gap * (.6 + .7 * r.random())) for k in range(n)))            # noqa: E731
    sob = lambda word, f, n, slide: echo(say(r, word, f, n, breath=.45, wobble=6, slide=slide), .12)                                       # noqa: E731
    return {
        "sposa_falce": mix((hiss(r, .42, 500, 4200, puff(.4)), 1.2), (steel(1180, .7), .22, .08)),
        "sposa_lancio": mix(*((hiss(r, .2, 400, 3600, puff(.2)), 1, k * .16) for k in range(5)), (steel(980, .9), .2)),
        "sposa_gira": mix(*((hiss(r, .17, 500, 3800, puff(.17)), 1, k * .14) for k in range(2))),
        "sposa_para": mix((steel(1560, 1.1), 1), (steel(2093, .8), .5, .012), (hiss(r, .1, 2000, 9000, fade(40)), .7)),
        "sposa_ribatte": mix((steel(784, 1.6), 1), (steel(1175, 1.4), .8, .02), (steel(1568, 1.2), .6, .04), (stamp, .6)),
        "sposa_svanisce": mix((hiss(r, .8, 1500, 7500, lambda t: puff(.8)(t) * (.5 + .5 * abs(math.sin(TAU * 13 * t)))), 1), (sob("ua", 520, .6, .3), .35)),
        "sposa_cala": mix((stamp, 1.2), (steel(420, .8), .6), (hiss(r, .5, 200, 2600, fade(8)), .6)),
        "sposa_strappa": mix((scrape(r, .35, 700), 1), (steel(1320, .6), .4, .2)),
        "sposa_batte": mix((stamp, 1), (bell(147, 2.4), .8)),
        "sposa_catena": mix((links(9, .06), 1), (hiss(r, .5, 300, 2400, puff(.5)), .5)),
        "sposa_catene": mix((links(26, .055), 1), (stamp, .8, 1.3), (bell(98, 2.2), .5, 1.3)),
        "sposa_invoca": mix((sob("aeoa", 392, 1.5, .22), .8), (sob("aeoa", 494, 1.5, .22), .5, .05), (bell(98, 2), .4, .8)),
        "sposa_rose": hiss(r, .7, 1200, 6000, lambda t: puff(.7)(t) * (.5 + .5 * abs(math.sin(TAU * 9 * t)))),
        "sposa_rovi": mix((scrape(r, .3, 320), 1), (hiss(r, .4, 150, 2000, fade(10)), 1.1), *((tones(.06, ((700 + 600 * r.random(), 1, .015),), .001), .5, .02 * k) for k in range(9))),
        "sposa_grido": mix((sob("aia", 466, 1.6, .35), 1), (sob("aia", 622, 1.6, .35), .5, .04), (bell(110, 2.4), .5), (hiss(r, 1.4, 700, 5000, puff(1.4)), .4)),
        "sposa_crolla": mix((sob("aou", 440, .9, -.45), .9), (steel(600, .7), .3, .1), (stamp, .5, .3)),
        "sposa_piange": mix(*((sob("uo", 392 - k * 24, .5, -.2), .7, k * .5) for k in range(3))),
        "sposa_libera": carillon([(659.3, 0), (880, .1), (1046.5, .2), (1318.5, .34)], 220, 1.8),
        "sposa_nome": mix(*((organ(f, 3.4, .5, True), .5, k * .16) for k, f in enumerate((220, 277.2, 329.6, 440, 554.4))), (bell(440, 3.2), .5, .7)),
        "sposa_campana": mix((bell(98, 5), 1), (bell(196, 5), .7), (bell(233, 4), .25), (stamp, .3)),
        "sposa_morte": mix((tones(3.2, ((49, 1, 1.6), (73.4, .7, 1.3), (98, .4, 1))), 1), (hiss(r, 2.6, 60, 700, puff(2.6)), .9), (bell(73.4, 3), .5, .4)),
        "sposa_tema": march(.62, False), "sposa_tema_2": march(.46, True),
    }


def choir(rng, f, long, swell):
    """Four who hold one "a", never quite together; `swell(t)` how loud."""
    n = int(long * RATE)
    out = [0.0] * n
    for _ in range(4):
        base, wob, at, ph = f * (1 + rng.uniform(-.006, .006)), rng.uniform(4.4, 5.6), rng.uniform(0, 6), 0.0
        tops = [(h, math.exp(-((f * h - 700) / 260) ** 2) + .55 * math.exp(-((f * h - 1150) / 260) ** 2) + .25 * math.exp(-((f * h - 2700) / 400) ** 2) + .3 / h ** 2)
                for h in range(1, 9) if f * h < 3400]
        for i in range(n):
            ph += TAU * base * (1 + .006 * math.sin(TAU * wob * i / RATE + at)) / RATE
            out[i] += sum(a * math.sin(h * ph) for h, a in tops)
    return [v * swell(i / RATE) for i, v in enumerate(out)]


def anime():
    """A soul that goes up (rise.luau: off the ground at 1.9 seconds, turned to light at 7.8)."""
    r = random.Random(777)
    swell = lambda on: (lambda t: min(1, max(0, t - on) / 2.2) * (.45 + .55 * min(1, t / 7.8) ** 2) * min(1, max(0, 11 - t) / 3))      # noqa: E731
    parts = [(choir(r, f, 11, swell(on)), loud) for f, on, loud in ((146.8, 0, .5), (220, .3, .5), (293.7, 1.2, .5), (370, 2.4, .45), (440, 3.6, .4), (587.3, 5.0, .35))]
    parts += [(bell(f, 3.0), .5, at) for f, at in ((587.3, .1), (880, 1.9), (740, 3.0), (987.8, 4.0), (880, 4.9), (1174.7, 5.7), (1480, 6.4), (1760, 7.0))]
    parts += [(bell(146.8, 4), 1.2, 0), (bell(293.7, 3.2), 1.1, 7.75), (hiss(r, 2.6, 2500, 9000, lambda t: min(1, t / 1.0) ** 2 * math.exp(-max(0, t - 1) * 2.4)), .9, 6.8)]
    parts += [(tones(1.4, ((f, .6, .4), (f * 2, .25, .2))), .35, 7.9 + k * .13) for k, f in enumerate((2349, 1760, 1480, 1175, 1480, 1760, 2349, 2960))]
    return {"ascesa": mix(*parts)}


def pala():
    """The gravedigger's shovel: the flat of it on somebody, and earth thrown aside."""
    r = random.Random(41)
    return {
        "pala_colpo": mix((tones(.7, ((392, .9, .2), (1010, .8, .16), (1730, .5, .1), (2890, .3, .06)), .001), .9),
                          (tones(.2, ((120, 1.2, .06), (240, .5, .04))), 1), (hiss(r, .1, 300, 4000, lambda t: math.exp(-t * 40)), .8)),
        "scavo": mix((scrape(r, .35, 420), 1), (hiss(r, .5, 150, 1800, lambda t: math.exp(-t * 9)), 1.1, .16),
                     (hiss(r, .5, 200, 2600, lambda t: math.sin(math.pi * min(1, t / .5)) ** 2), .7, .4), (tones(1.2, ((880, .4, .4), (1318, .3, .35), (1760, .2, .3))), .5, .55)),
    }


def tones_bend(rng, length, f):
    """A creak: a rasp whose pitch goes up and comes back."""
    out, ph = [], 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        ph += f * (.7 + .5 * math.sin(math.pi * t / length)) * (1 + .05 * rng.uniform(-1, 1)) / RATE
        saw = (ph % 1) * 2 - 1
        out.append(saw * (.4 + .6 * (math.sin(TAU * 26 * t) > -.2)) * math.sin(math.pi * t / length) * .7)
    return out


def predoni():
    """The wasteland's six: chains, a toll's bell, seats, a rifle far off, drums, and oil."""
    r = random.Random(1977)
    fade = lambda k: (lambda t: math.exp(-t * k))                                       # noqa: E731
    clank = lambda f: tones(.5, ((f, 1, .09), (f * 2.76, .6, .06), (f * 5.4, .35, .03), (f * 1.5, .3, .12)), .001)      # noqa: E731
    skin = lambda f, n=.4: mix((tones(n, ((f, 1, .12), (f * 1.6, .5, .06), (f * 2.3, .25, .04)), .001), 1), (hiss(r, .06, 400, 5000, fade(50)), .5))      # noqa: E731

    def engine(length, low, high):
        out, ph = [], 0.0
        for i in range(int(length * RATE)):
            t = i / RATE
            ph += (low + (high - low) * t / length) / RATE
            out.append((((ph % 1) * 2 - 1) * .6 + math.sin(TAU * ph * .5) * .6 + rng_() * .2) * min(1, t / .05, (length - t) / .1) * .6)
        return out

    def rng_():
        return r.uniform(-1, 1)
    gulp = hiss(r, .5, 70, 700, lambda t: abs(math.sin(TAU * 8 * t)) * math.exp(-t * 4))
    return {
        "trainati_motore": engine(1.0, 48, 60), "trainati_accelera": mix((engine(1.2, 50, 150), 1), *((clank(900 + 90 * k), .25, .1 * k) for k in range(8))),
        "trainati_catena": mix((hiss(r, .7, 1500, 8000, lambda t: math.sin(math.pi * t / .7) ** 2), .8), *((clank(1100 + 200 * r.random()), .3, .05 * k) for k in range(10))),
        "trainati_groviglio": mix((clank(300), 1), (clank(420), .8, .1), (clank(250), .9, .23), *((clank(900 + 300 * r.random()), .35, .3 + .06 * k) for k in range(8)), (say(r, "oao", 150, .6, breath=.4), .8, .2)),
        "casellante_campana": mix(*((bell(880, .6), .6, k * .28) for k in range(4))),
        "casellante_passo": mix((clank(170), .8), (tones_bend(r, .3, 300), .3, .05)), "casellante_sbarra": mix((hiss(r, .6, 300, 3000, lambda t: math.sin(math.pi * t / .6) ** 2), 1), (clank(220), .5, .5)),
        "casellante_paga": mix((clank(1500), .6), (bell(1318, .8), .5, .12), (tones_bend(r, .4, 500), .4, .3)),
        "casellante_scontrino": mix(*((hiss(r, .05, 1800, 7000, fade(30)), .8, k * .06) for k in range(12))),
        "casellante_say": say(r, "oeaeio", 108, 1.0, breath=.4, wobble=9), "casellante_cade": mix((clank(130), 1.2), (clank(190), 1, .2), (clank(90), 1.2, .5), (hiss(r, 1.0, 100, 2000, fade(4)), .8, .3)),
        "esattore_hurt": say(r, "ae", 118, .3, breath=.7, wobble=21, slide=-.3), "esattore_death": mix((say(r, "aeoum", 104, 1.4, breath=.6, wobble=11, slide=-.6), 1), (gulp, 1.2, .5)),
        "fila_passo": mix((clank(240), .4), (clank(310), .3, .12), (hiss(r, .3, 200, 1500, fade(9)), .5)),
        "fila_parola": say(r, "ei", 190, .2, breath=.9), "fila_morde": mix((clank(520), .9), (say(r, "ao", 90, .4, breath=.8, wobble=23), 1)),
        "fila_stacca": mix((clank(360), 1), (clank(200), .7, .1), (say(r, "aou", 140, .6, breath=.6, slide=-.4), .8, .05)), "fila_attacca": mix((clank(420), .8), (clank(560), .8, .08), (clank(740), .8, .16)),
        "fila_fermata": mix((bell(988, .7), .8), (bell(784, .9), .8, .3)),
        "palo_specchio": tones(.7, ((1975, .5, .2), (2960, .35, .16), (3951, .2, .1)), .05), "palo_sparo": echo(mix((hiss(r, .5, 200, 7000, fade(13)), 1.2), (tones(.4, ((70, 1, .08), (140, .5, .05))), 1)), .24, .4, 4),
        "palo_cavo": mix((tones(.9, ((130, 1, .3), (262, .6, .2), (530, .4, .1)), .002), 1), (hiss(r, .3, 900, 7000, fade(14)), .8)), "palo_cade": mix((tones_bend(r, 1.2, 160), .8), (clank(110), 1.3, 1.0), (clank(170), 1, 1.15), (hiss(r, 1.0, 100, 1600, fade(4)), 1, 1.0)),
        "tamburo_grave": skin(74, .5), "tamburo_medio": skin(128), "tamburo_piatto": mix((hiss(r, .6, 3000, 9000, fade(8)), .7), (clank(1700), .3)), "tamburo_clic": tones(.09, ((1650, 1, .02), (2900, .5, .012)), .001),
        "tamburo_muto": mix((skin(60, .5), .8), (say(r, "uo", 140, .5, breath=.4), .8, .1), (clank(300), .4, .05)),
        "spurgo_passo": mix((gulp, .7), (tones(.2, ((58, 1, .07),)), .9)), "spurgo_conato": mix((say(r, "uou", 72, .9, breath=.7, wobble=17), 1), (gulp, 1.3, .2), (gulp, 1.2, .55)),
        "spurgo_getto": hiss(r, .9, 90, 1500, lambda t: min(1, t / .05) * (1 - t / .9) * (.6 + .4 * math.sin(TAU * 14 * t))), "spurgo_scivola": mix((hiss(r, .7, 200, 1800, lambda t: math.sin(math.pi * t / .7)), .9), (say(r, "aea", 130, .6, breath=.4, slide=.4), .8)),
        "spurgo_fuoco": hiss(r, 1.4, 150, 2600, lambda t: min(1, t / .06) * math.exp(-t * 2)), "spurgo_sgonfia": mix((tones_bend(r, 1.4, 190), .5), (hiss(r, 1.6, 300, 3000, fade(1.8)), 1), (gulp, 1, 1.0)),
    }


def inseguimento():
    """The chase after Tobia: his machine, its horn, the harpoon, the rope, and what the road beats time with."""
    r = random.Random(1979)
    fade = lambda k: (lambda t: math.exp(-t * k))                                       # noqa: E731
    clank = lambda f, n=.6: tones(n, ((f, 1, .1), (f * 2.76, .6, .06), (f * 5.4, .3, .03), (f * 1.5, .3, .14)), .001)      # noqa: E731
    boom = lambda n=.5: [math.sin(TAU * (44 * t + 9 * (1 - math.exp(-t * 22)))) * math.exp(-t * 7) for t in (i / RATE for i in range(int(n * RATE)))]   # noqa: E731

    def round_(length, f, rough, seed):
        """An engine that goes round without a seam: whole turns of it in the length."""
        q, out, low = random.Random(seed), [], 0.0
        n = int(length * RATE)
        grit = [q.uniform(-1, 1) for _ in range(n)]
        for i in range(n):
            t = i / RATE
            ph = f * t
            low += (grit[i] - low) * .12
            beat = .72 + .28 * math.sin(TAU * f / 4 * t)
            out.append((((ph % 1) * 2 - 1) * .5 + math.sin(TAU * ph / 2) * .7 + math.sin(TAU * ph * 1.5) * .25 + low * rough) * beat * .5)
        return out

    def drums(bars=4, beat=.30):
        """Eight to the bar at a hundred beats and all of them on scrap; a bass with rust on it below."""
        long = bars * 8 * beat
        n = int(long * RATE)
        out = [0.0] * n

        def lay(s, at, loud):
            k = int(at * RATE)
            for i, v in enumerate(s):
                out[(k + i) % n] += v * loud
        for b in range(bars):
            for k in range(8):
                at = (b * 8 + k) * beat
                if k in (0, 3, 6) or b == bars - 1 and k == 7:
                    lay(boom(), at, 1.3)
                if k in (2, 6):
                    lay(clank(190), at, .55)
                    lay(hiss(r, .22, 500, 6000, fade(18)), at, .8)
                lay(clank(1300 + 260 * (k % 3), .12), at, .13 + .08 * (k % 2))
                if k % 2:
                    lay(hiss(r, .06, 4000, 9000, fade(60)), at + beat / 2, .35)
                f = (41.2, 41.2, 49, 36.7)[b] * (2 if k in (3, 7) else 1)
                m = int(beat * .92 * RATE)
                lay([math.tanh(2.6 * (((f * i / RATE) % 1) * 2 - 1 + .5 * math.sin(TAU * f * .5 * i / RATE))) * math.exp(-i / RATE * 3.2) for i in range(m)], at, .34)
        for b, f in ((1, 220), (3, 196)):
            lay(mix((say(r, "oo", f / 2, 1.6, breath=.2, wobble=3), .5), (tones(1.8, ((f, .5, .8), (f * 1.5, .3, .6)), .05), .5)), b * 8 * beat, .5)
        return out
    horn = [sum(math.tanh(3 * math.sin(TAU * f * i / RATE)) for f in (138.6, 174.6, 207.6)) / 3 * min(1, i / RATE / .05, (1.5 - i / RATE) / .25) for i in range(int(1.5 * RATE))]
    return {
        "camion_motore": round_(2.0, 34, 2.2, 5), "camion_clacson": echo(horn, .3, .35, 3),
        "camion_frena": mix((hiss(r, 1.3, 900, 5000, lambda t: min(1, t / .06) * (1 - t / 1.3) * (.6 + .4 * math.sin(TAU * 31 * t))), 1), (tones_bend(r, 1.2, 420), .5), (clank(120), 1, .1)),
        "camion_getta": mix((clank(150), 1), (clank(260), .7, .12), (hiss(r, .5, 200, 2600, fade(7)), .6), (say(r, "oa", 130, .3, breath=.5), .4)),
        "arpione_spara": mix((hiss(r, .3, 300, 7000, fade(16)), 1), (tones(.25, ((95, 1, .05), (190, .5, .03)), .001), 1.2), (hiss(r, .5, 1500, 8000, lambda t: math.sin(math.pi * t / .5) ** 2), .4, .08)),
        "arpione_prende": mix((clank(330), 1.1), (clank(505), .7, .02), (tones(.8, ((82, .8, .3), (123, .4, .2)), .002), .8, .05)),
        "corda_strappa": mix((tones(.5, ((210, 1, .1), (317, .7, .08), (640, .4, .05)), .001), 1), (hiss(r, .4, 700, 7000, fade(12)), .9), (hiss(r, .4, 2000, 9000, lambda t: math.sin(math.pi * t / .4) ** 3), .5, .1)),
        "lamiera_urto": mix((clank(105), 1.3), (clank(173), 1, .04), (clank(410), .5, .1), (hiss(r, .5, 200, 5000, fade(9)), 1)),
        "buggy_parte": mix(*((clank(260 + 30 * k, .1), .4, k * .11) for k in range(5)), (hiss(r, .5, 80, 900, lambda t: abs(math.sin(TAU * 9 * t))), .8), (round_(1.0, 58, 2, 8), .9, .55)),
        "inseguimento": drums(),
    }


def celebrante():
    """The one who says the vows from the end to the beginning: the choir, the organ and himself, played backwards."""
    r = random.Random(1666)
    fade = lambda k: (lambda t: math.exp(-t * k))                                       # noqa: E731
    puff = lambda n: (lambda t: math.sin(math.pi * min(1, t / n)) ** 2)                 # noqa: E731
    stamp = mix((tones(.8, ((41, 1.5, .2), (62, 1, .12), (101, .6, .06))), 1.3), (hiss(r, .6, 60, 1100, fade(8)), 1))
    steel = lambda f, n: tones(n, ((f, 1, n * .35), (f * 1.51, .6, n * .28), (f * 2.76, .5, n * .2)), .002)        # noqa: E731
    back = lambda s: list(s)[::-1]                                                      # noqa: E731
    links = mix(*((steel(700 + 700 * r.random(), .16), .5, k * .05) for k in range(8)))
    word = lambda w, f, n: back(echo(say(r, w, f, n, breath=.35, wobble=3, slide=-.1), .1))                        # noqa: E731
    chord = lambda fs, n, k: mix(*((choir(r, f, n, k), .4) for f in fs))                # noqa: E731
    return {
        "celebrante_say": mix((word("oaeu", 74, 1.1), 1), (word("oaeu", 111, 1.1), .5, .02)),
        "celebrante_turibolo": mix((hiss(r, .7, 200, 2200, puff(.7)), 1.3), (links, .6), (steel(392, .9), .3, .2)),
        "celebrante_schianto": mix((stamp, 1.3), (bell(65.4, 3), .9), (links, .5, .05)),
        "celebrante_piove": mix((chord((146.8, 174.6), 1.4, lambda t: puff(1.4)(t)), .8), (hiss(r, 1.2, 400, 2400, puff(1.2)), .6)),
        "celebrante_cera": mix(*((hiss(r, .22, 200, 1500, fade(16)), .9, k * .07 * r.uniform(.6, 1.4)) for k in range(4))),
        "celebrante_fiamma": mix((hiss(r, .7, 300, 3200, puff(.7)), 1.1), (word("ua", 220, .5), .4)),
        "celebrante_passo": mix((stamp, .7), (links, .2)),
        "celebrante_corre": mix((word("aou", 82, 1.0), 1.1), (stamp, .7, .1), (stamp, .8, .5), (stamp, .9, .85)),
        "celebrante_muro": mix((stamp, 1.5), (stamp, 1, .12), (hiss(r, 1.8, 80, 1600, fade(2.4)), 1.2), *((stamp, .5, .3 + k * .17) for k in range(4))),
        "celebrante_voto": back(mix((chord((110, 164.8, 220, 261.6), 2.4, lambda t: min(1, t * 3) * math.exp(-t * 1.1)), 1), (bell(110, 2.4), .5))),
        "celebrante_spezza": mix((bell(233, 2.6), .9), (bell(247, 2.6), .8, .01), (hiss(r, .5, 1500, 9000, fade(9)), 1), (steel(1480, .9), .6, .03), (word("ao", 98, .9), .8, .15)),
        "celebrante_si": mix(*((organ(f, 2.6, .5, True), .45, k * .1) for k, f in enumerate((220, 277.2, 329.6, 440))), (bell(880, 2.4), .4, .3)),
        "celebrante_spegne": mix((hiss(r, .5, 900, 6000, fade(8)), 1), (bell(1175, 1.6), .6), (bell(784, 1.8), .5, .08), (word("a", 104, .4), .7)),
        "celebrante_capovolge": mix((back(mix((stamp, 1.4), (hiss(r, 2.2, 60, 1500, fade(1.6)), 1.2), (bell(55, 2.4), 1))), 1.2), (stamp, 1.3, 2.3), (bell(55, 3), .8, 2.3)),
        "celebrante_rovescia": mix((hiss(r, 4.4, 40, 700, lambda t: min(1, t / 1.6) * (1 if t < 3.9 else math.exp(-(t - 3.9) * 6))), 1.5), (organ(41.2, 4.4, .5, True), .7), (word("aou", 58, 1.9), 1.0, .2),
                                   (steel(98, 2.2), .6, 1.9), *((stamp, .5 + .1 * k, .55 + k * .42) for k in range(8))),
        "celebrante_atterra": mix((stamp, 1.7), (stamp, 1.2, .07), (bell(41.2, 4), 1.1), (hiss(r, 2.2, 60, 1800, fade(1.9)), 1.4)),
        "celebrante_cade": mix((word("aoeu", 62, 3.2), 1.2), (hiss(r, 3.4, 100, 1700, puff(3.4)), .9), *((bell(196 * 2 ** (-k / 6), 1.8), .4, k * .22) for k in range(12)), (stamp, 1.2, 3.0)),
        "corista_canta": mix((choir(r, 523.3, 1.4, puff(1.4)), .6), (choir(r, 659.3, 1.4, puff(1.4)), .3, .05)),
        "corista_nota": mix((choir(r, 622.3, .9, lambda t: min(1, t * 20) * math.exp(-t * 2.2)), 1), (choir(r, 659.3, .9, lambda t: min(1, t * 20) * math.exp(-t * 2.2)), .8), (bell(1318, .8), .3)),
        "corista_fiato": back(hiss(r, .7, 600, 4000, fade(4))),
        "corista_cade": mix((say(r, "ia", 587, .6, breath=.4, slide=-.5), .9), (hiss(r, .5, 500, 3000, fade(7)), .6)),
        # The great blows of his own cathedral, and what is struck in it to get at him.
        "celebrante_litania": mix((back(mix((chord((73.4, 110, 146.8, 174.6), 2.6, lambda t: min(1, t * 2) * math.exp(-t * .7)), 1.1), (word("aeou", 73.4, 2.2), .8))), 1), (stamp, .9, 2.2)),
        "celebrante_colonna": mix((hiss(r, 1.1, 150, 3400, lambda t: min(1, t * 14) * math.exp(-t * 2.6)), 1.4), (stamp, 1.1), (bell(98, 1.6), .5)),
        "celebrante_campanone": mix((stamp, 1.6), (bell(49, 6), 1.3), (bell(98.4, 5), .9), (bell(147, 4), .5), (bell(233, 3), .3), (hiss(r, 1.4, 80, 1600, fade(3)), .9)),
        "celebrante_fischio": mix((hiss(r, 1.9, 120, 900, puff(1.9)), 1.1), (steel(196, 1.6), .5, .3), (bell(65.4, 2), .5, .2)),
        "celebrante_oscilla": mix((hiss(r, 1.3, 200, 2600, puff(1.3)), 1.5), (stamp, .8, .5), (steel(262, 1), .4, .4)),
        "celebrante_sole": mix((organ(55, 6, .5, True), .9), (organ(58.3, 6, .5, True), .7), (hiss(r, 6, 80, 900, lambda t: t / 6), .7)),
        "celebrante_libera": mix((back(hiss(r, .5, 300, 4000, fade(5))), .9), (stamp, 1.7, .5), (hiss(r, 2.6, 60, 2600, fade(1.7)), 1.5, .5), (bell(36.7, 5), 1.2, .5), (chord((146.8, 155.6, 220, 233), 2.4, fade(1.6)), .6, .5)),
        "punto_colpo": mix((steel(740, .5), .7), (hiss(r, .12, 1500, 8000, fade(26)), .6), (stamp, .4)),
        "punto_rotto": mix((bell(311, 1.8), .8), (bell(466, 1.5), .5, .05), (hiss(r, .7, 900, 9000, fade(6)), 1), (stamp, .9)),
        "duomo_lastra": mix((hiss(r, .4, 2500, 10000, fade(9)), .9), *((bell(1500 + 260 * k, .5), .25, .03 * k) for k in range(5))),
        "duomo_porta": mix((stamp, 1.3), (hiss(r, 2.4, 60, 900, puff(2.4)), 1.2), (bell(65.4, 4), .8, .2), (stamp, 1.2, 2.1)),
        "celebrante_tema": back(march(.58, False)), "celebrante_tema_2": back(march(.42, True)),
    }


def borgo():
    """The village that stands still: a shadow of ink, a saint of glass, a man with a clock for a face; and the minute that goes on at last."""
    r = random.Random(1107)
    fade = lambda k: (lambda t: math.exp(-t * k))                                       # noqa: E731
    puff = lambda n: (lambda t: math.sin(math.pi * min(1, t / n)) ** 2)                 # noqa: E731
    glass = lambda f, n=.7: tones(n, ((f, 1, n * .3), (f * 2.32, .6, n * .22), (f * 4.25, .35, n * .14), (f * 6.6, .2, n * .08)), .001)      # noqa: E731
    tick = lambda f=2100: mix((tones(.05, ((f, 1, .008), (f * 1.7, .6, .005), (320, .8, .012)), .0005), 1), (hiss(r, .02, 1500, 9000, fade(200)), .6))      # noqa: E731
    back = lambda s: list(s)[::-1]                                                      # noqa: E731
    wet = lambda n, k: hiss(r, n, 70, 900, lambda t: abs(math.sin(TAU * 7 * t)) * math.exp(-t * k))        # noqa: E731
    break_ = mix(*((glass(900 + 2400 * r.random(), .5), .4, .03 * k * r.random() * 2) for k in range(14)), (hiss(r, .4, 2000, 9000, fade(9)), .9))
    chord = lambda fs, n, k: mix(*((choir(r, f, n, k), .4) for f in fs))                # noqa: E731
    return {
        "ombra_sorge": mix((wet(.9, 2.5), 1.3), (back(echo(say(r, "ou", 110, .8, breath=.9), .07)), .7)),
        "ombra_eco": mix((back(hiss(r, .7, 200, 3400, fade(5))), 1), (back(tones(.7, ((174, 1, .2), (261, .5, .16)))), .7)),
        "ombra_colpo": mix((hiss(r, .3, 200, 4200, lambda t: math.sin(math.pi * min(1, t / .25)) ** 3), 1), (wet(.3, 9), .8)),
        "ombra_vuota": mix((wet(.35, 8), 1), (hiss(r, .3, 500, 2600, puff(.3)), .5)),
        "ombra_hurt": mix((wet(.3, 8), 1), (say(r, "eo", 150, .3, breath=1, slide=-.4), .7)), "ombra_death": mix((wet(1.4, 1.8), 1.3), (echo(say(r, "aou", 140, 1.3, breath=.9, slide=-.6)), .9)),
        "vetrata_luce": mix((chord((523.3, 659.3, 784), 1.6, puff(1.6)), 1), *((glass(f, 1.2), .3, .1 * k) for k, f in enumerate((1046, 1318, 1568, 2093)))),
        "vetrata_chiude": mix((back(glass(1318, .6)), .8), (break_, 1.2, .55), (tones(.4, ((90, 1, .1),)), 1, .55)),
        "vetrata_schegge": mix(*((glass(1700 + 300 * k, .4), .6, .06 * k) for k in range(3)), (hiss(r, .4, 1200, 8000, puff(.35)), .8)),
        "vetrata_suona": mix((glass(1567, .8), .8), (glass(2349, .6), .4, .02)),
        "vetrata_crepa": mix((break_, .9), (glass(700, .9), .8)), "vetrata_hurt": mix((glass(1100, .4), .8), (break_[:int(.2 * RATE)], .5)),
        "vetrata_death": mix((break_, 1.2), (break_, 1, .3), (break_, .9, .9), (chord((392, 466), 1.6, fade(1.6)), .8), (tones(.5, ((70, 1.3, .15),)), 1, .9)),
        "orologiaio_tic": tick(), "orologiaio_say": mix(*((tick(1900 + 300 * (k % 2)), .9, k * .25) for k in range(4))),
        "orologiaio_carica": mix(*((tick(1500 + 160 * k), 1, k * .3) for k in range(4)), *((tones(.12, ((500 + 30 * k, .6, .03),), .001), .4, k * .06) for k in range(20))),
        "orologiaio_affondo": mix((hiss(r, .35, 400, 6500, puff(.3)), 1), (tones(.9, ((587, .7, .3), (1480, .5, .2), (2217, .3, .1)), .001), .7)),
        "orologiaio_bolla": mix((back(bell(196, 1.2)), .8), (hiss(r, 1.4, 60, 700, puff(1.4)), .8), *((tick(900), .7, 1.0 + k * .32) for k in range(3))),
        "orologiaio_riavvolge": mix((back(mix(*((tick(1200 + 100 * k), 1, k * k * .006) for k in range(12)))), 1.2), (back(tones(.8, ((330, .6, .3), (495, .4, .2)))), .7)),
        "orologiaio_hurt": mix((tones(.4, ((730, .8, .08), (1910, .5, .06)), .001), 1), (tick(), .8)),
        "orologiaio_death": mix(*((tones(.5, ((300 + 500 * r.random(), .7, .1), (1900 * r.random() + 700, .5, .06)), .001), .6, .09 * k) for k in range(14)), (bell(130, 2.4), .8, 1.0)),
        "tempo_fermo": mix((back(hiss(r, .6, 100, 5000, fade(5))), 1), (bell(98, 3.2), 1.2, .55), (bell(147, 2.8), .6, .58), (tones(2.4, ((55, 1, 1.4),), .02), .8, .55)),
        "tempo_riparte": mix((back(bell(147, 1.4)), .9), (tick(), 1, 1.2), (tick(), 1, 1.4), (hiss(r, .4, 200, 6000, puff(.4)), .8, 1.1)),
        "borgo_strappo": mix((hiss(r, 2.2, 80, 2600, puff(2.2)), 1), (back(chord((130.8, 196, 311), 2.0, fade(1.4))), 1), (tones(1.4, ((41, 1.4, .6),)), 1, 1.4)),
        "borgo_vento": mix((hiss(r, 7, 60, 420, lambda t: math.sin(math.pi * t / 7) * (.7 + .3 * math.sin(t * 2.1))), 1.2), (chord((98, 146.8), 7, lambda t: math.sin(math.pi * t / 7) ** 2), .35)),
        "borgo_foglio": mix((hiss(r, .35, 1500, 8000, lambda t: abs(math.sin(TAU * 13 * t)) * math.exp(-t * 7)), 1), (glass(1318, 1.0), .35, .1), (glass(1760, 1.0), .3, .2)),
        "borgo_lettera": mix((hiss(r, .2, 900, 6000, fade(16)), .9), (tones(.3, ((240, 1, .05), (520, .5, .04)), .001), 1, .12), (bell(1046, 1.2), .4, .25)),
        "borgo_ricordo": mix((back(bell(523, 1.4)), .6), (chord((261.6, 392, 493.9), 3.4, puff(3.4)), .8, .3)),
        "borgo_ponte": mix((scrape(r, .6, 150), 1), (tones(.4, ((110, 1, .1), (165, .5, .08))), .9, .4), (glass(784, .8), .3, .4)),
        "borgo_orologio": mix(*((tick(700), 1.4, k * .55) for k in range(5)), (scrape(r, 1.6, 90), .8, .4), (bell(98, 5), 1.2, 2.9), (bell(146.8, 4.6), .9, 2.92), (bell(196, 4), .7, 3.5), (chord((196, 246.9, 293.7, 392), 4.5, puff(4.5)), 1.1, 3.2)),
    }


def divoratore():
    """The Road Eater: a hundred and eighty metres of engines, its roar, its fire, what it is torn by, and the end of it."""
    r = random.Random(1906)
    fade = lambda k: (lambda t: math.exp(-t * k))                                       # noqa: E731
    clank = lambda f, n=.6: tones(n, ((f, 1, .1), (f * 2.76, .6, .06), (f * 5.4, .3, .03), (f * 1.5, .3, .14)), .001)      # noqa: E731
    thud = lambda f, n, k: [math.sin(TAU * (f * t + 7 * (1 - math.exp(-t * 14)))) * math.exp(-t * k) for t in (i / RATE for i in range(int(n * RATE)))]        # noqa: E731

    def engines(length, seed):
        """Four of them out of step, whole turns of each in the length."""
        q, out, low = random.Random(seed), [], 0.0
        for i in range(int(length * RATE)):
            t = i / RATE
            low += (q.uniform(-1, 1) - low) * .06
            v = sum((((f * t + k * .23) % 1) * 2 - 1) * (.6 + .4 * math.sin(TAU * g * t + k)) for k, (f, g) in enumerate(((23, 1), (29, 1.5), (34.5, 2), (46, 3))))
            out.append(math.tanh(v * .5 + low * 3.2) * .6)
        return out

    def roar(length, f):
        """A horn, a throat and a gearbox at once."""
        out, ph, a = [], 0.0, 0.0
        for i in range(int(length * RATE)):
            t = i / RATE
            u = t / length
            ph += f * (1 + .5 * math.sin(math.pi * min(1, u * 1.4)) - .35 * u) * (1 + .03 * math.sin(TAU * 17 * t)) / RATE
            a += (r.uniform(-1, 1) - a) * .3
            v = sum(math.sin(TAU * ph * h) / h ** .6 for h in (1, 1.5, 2, 3, 4.02, 5))
            out.append(math.tanh(v * 1.5 + a * 2.4 * (.6 + .4 * math.sin(TAU * 23 * t))) * min(1, t / .12, (length - t) / .7))
        return out
    torn = mix((clank(92, .9), 1.3), (clank(151), 1, .06), (clank(233), .8, .15), (hiss(r, .9, 500, 5200, lambda t: math.sin(math.pi * min(1, t / .8)) * (.5 + .5 * math.sin(TAU * 27 * t))), 1), (thud(48, .8, 5), 1.2, .1))
    burn = mix((hiss(r, 1.1, 90, 1500, lambda t: min(1, t / .05) * math.exp(-t * 2.2) * (.75 + .25 * math.sin(TAU * 13 * t))), 1.5), (thud(60, .5, 7), .8))
    fall = mix(*((clank(80 + 190 * r.random(), .7), .5 + .6 * r.random(), .12 * k + .1 * r.random()) for k in range(30)), *((thud(40 + 5 * k, .9, 4), 1.2, .55 * k) for k in range(7)))
    return {
        "verme_motore": engines(2.0, 3), "verme_ruggito": echo(roar(2.2, 52), .28, .35, 3),
        "verme_sotto": mix((hiss(r, 2.4, 25, 190, lambda t: min(1, t / 1.8) * min(1, (2.4 - t) / .1)), 2.4), *((clank(90 + 20 * k, .3), .25, .3 * k) for k in range(7))),
        "verme_sfonda": mix((thud(36, 1.6, 2.6), 1.6), (hiss(r, 1.8, 60, 2400, fade(2.4)), 1.4), (torn, .8, .05)),
        "verme_fiamma": burn, "verme_strappo": torn,
        "verme_braccio": mix((tones_bend(r, .6, 190), .7), (hiss(r, .5, 900, 6000, lambda t: math.sin(math.pi * t / .5) ** 2), .5), (clank(140), 1, .42)),
        "verme_mastica": mix(*((clank(100 + 25 * k), 1.1, k * .17) for k in range(4)), (thud(55, .4, 8), 1)),
        "verme_muore": mix((roar(3.4, 44), .9), (fall, 1, .8), (hiss(r, 3, 60, 700, lambda t: math.exp(-t) * min(1, t / .3)), 1, 2.2)),
    }


def oscuro():  # heard in both worlds: copied by hand to the wasteland
    """Death's door (oscuro.luau): the air torn under a low choir, and shut with a stone's weight."""
    r = random.Random(26)
    long = 3.4
    low = choir(r, 55, long, lambda t: min(1, t / 1.3) * min(1, (long - t) / 1.2))
    fifth = choir(r, 82.4, long, lambda t: min(1, t / 1.5) * min(1, (long - t) / 1.0))
    tear = hiss(r, 1.7, 70, 2300, lambda t: (t / 1.7) ** 2 * (.7 + .3 * math.sin(TAU * 19 * t)))
    suck = hiss(r, .95, 120, 3400, lambda t: (t / .95) ** 3)
    return {
        "oscuro_apre": mix((tear, 1.1), (low, .8), (fifth, .5, .2), (tones(1.9, ((36, 1.5, .7), (54, .7, .5))), 1.3, 1.45), (bell(73.4, 2.2), .35, 1.5)),
        "oscuro_chiude": mix((suck, 1), (tones(2.0, ((33, 1.6, .7), (49, .9, .5), (98, .3, .3))), 1.4, .93), (bell(98, 2.4), .4, .95)),
    }


def pubblico():
    """The race's public (pista.luau): a bomb thrown, and a tin of paint that goes off."""
    r = random.Random(47)
    clank = lambda f, n=.6: tones(n, ((f, 1, .1), (f * 2.76, .6, .06), (f * 5.4, .3, .03), (f * 1.5, .3, .14)), .001)      # noqa: E731
    thud = lambda f, n, k: [math.sin(TAU * (f * t + 7 * (1 - math.exp(-t * 14)))) * math.exp(-t * k) for t in (i / RATE for i in range(int(n * RATE)))]        # noqa: E731
    return {
        "bomba_lancia": mix((hiss(r, .4, 500, 4200, lambda t: math.sin(math.pi * t / .4) ** 2), .9), (hiss(r, .7, 2600, 9000, lambda t: .35 * math.exp(-t * 3)), .8, .1)),
        "bomba_scoppia": mix((thud(44, 1.3, 3.4), 1.7), (hiss(r, 1.2, 60, 3200, lambda t: min(1, t / .01) * math.exp(-t * 4.2)), 1.6), (clank(210, .8), .5, .04),
                             (clank(330, .6), .35, .16), (clank(270, .6), .25, .34)),
    }


GAMES = {"oscuro": oscuro, "borgo": borgo, "cimitero": cimitero, "novelli": novelli, "compagnie": compagnie, "sposa": sposa, "celebrante": celebrante, "anime": anime, "pala": pala, "wasteland": wasteland, "predoni": predoni, "inseguimento": inseguimento, "divoratore": divoratore, "pubblico": pubblico}

if __name__ == "__main__":
    for game in sys.argv[1:] or GAMES:
        home = {"oscuro": "cimitero", "borgo": "cimitero", "novelli": "cimitero", "compagnie": "cimitero", "sposa": "cimitero", "celebrante": "cimitero", "anime": "cimitero", "pala": "cimitero", "predoni": "wasteland", "inseguimento": "wasteland", "divoratore": "wasteland", "pubblico": "wasteland"}.get(game, game)
        for name, samples in GAMES[game]().items():
            write(samples, os.path.join(ROOT, "games", *((home, "mods", home)), name + ".ogg"))
