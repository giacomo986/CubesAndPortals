#!/usr/bin/env python3
"""The sounds of the two worlds of the bride and the groom (games/cimitero, games/wasteland), synthesised: pure
Python to a .wav, then ffmpeg to a mono .ogg, as tools/make_weather_sounds.py. Seeded.

    tools/make_sposi_sounds.py [cimitero|novelli|wasteland]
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


GAMES = {"cimitero": cimitero, "novelli": novelli, "wasteland": wasteland}

if __name__ == "__main__":
    for game in sys.argv[1:] or GAMES:
        for name, samples in GAMES[game]().items():
            write(samples, os.path.join(ROOT, "games", *(("cimitero", "mods", "cimitero") if game == "novelli" else (game, "mods", game)), name + ".ogg"))
