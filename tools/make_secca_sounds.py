#!/usr/bin/env python3
"""The sounds of the Secca (games/secca), synthesised as tools/make_sposi_sounds.py's are. Seeded.

    tools/make_secca_sounds.py [name...]"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_sposi_sounds import RATE, ROOT, TAU, bell, echo, hiss, mix, say, scrape, tones, write  # noqa: E402

r = random.Random(77)


def thud(f, n, k):
    return [math.sin(TAU * (f * t + 7 * (1 - math.exp(-t * 14)))) * math.exp(-t * k) for t in (i / RATE for i in range(int(n * RATE)))]


def clank(f, n=.6):
    return tones(n, ((f, 1, .1), (f * 2.76, .6, .06), (f * 5.4, .3, .03), (f * 1.5, .3, .14)), .001)


def fade(k):
    return lambda t: math.exp(-t * k)


def groan(length, f, dirt=.4):
    """Timber under a weight, and a throat as long as a ship."""
    out, ph, a = [], 0.0, 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        u = t / length
        ph += f * (1 + .35 * math.sin(math.pi * u) - .3 * u) * (1 + .05 * math.sin(TAU * 6.3 * t) + .02 * math.sin(TAU * 21 * t)) / RATE
        a += (r.uniform(-1, 1) - a) * .12
        v = sum(math.sin(TAU * ph * h) / h ** .7 for h in (1, 2, 3.02, 4.05, 6.1))
        out.append(math.tanh(v * 1.2 + a * dirt * 8 * (.5 + .5 * math.sin(TAU * 14 * t))) * min(1, t / .25, (length - t) / .8))
    return out


def round_(s, over):
    """A loop: its last `over` seconds faded into its first."""
    n = int(over * RATE)
    head, tail = s[:n], s[-n:]
    return [tail[i] * math.sqrt(1 - i / n) + head[i] * math.sqrt(i / n) for i in range(n)] + s[n:-n]


def sea():
    s = hiss(r, 9, 40, 420, lambda t: .75 + .25 * math.sin(TAU * t / 4))
    low = hiss(r, 9, 12, 90, lambda t: 1.6)
    hull = mix(*((groan(1.6, 70 + 30 * r.random(), .15), .12, .4 + 2.1 * k) for k in range(4)))
    return round_(mix((s, .8), (low, 1.2), (hull, 1))[:9 * RATE], 1)


def drums():
    """Four slow beats to a bar, two bars: skins, and a chain dragged on the third."""
    b = .62
    out = [([0.0] * int(8 * b * RATE), 1)]
    for k in range(8):
        out.append((thud(46 if k % 4 else 38, .55, 6), 1.3 if k % 4 == 0 else .75, k * b))
        if k % 4 == 2:
            out.append((clank(118, .5), .25, k * b))
        if k in (3, 7):
            out.append((thud(58, .3, 11), .7, (k + .5) * b))
    return mix(*out)[:int(8 * b * RATE)]


def screamed():
    """Vela's: a hiss that comes up, a voice that breaks, a ring of glass after."""
    rise = hiss(r, .5, 1800, 9000, lambda t: (t / .5) ** 2)
    v = say(r, "iaaaaei", 690, 2.0, breath=.35, wobble=11, slide=.25)
    w = say(r, "aaaaai", 1035, 1.9, breath=.3, wobble=13, slide=.2)
    return echo(mix((rise, .5), (v, 1, .3), (w, .55, .34), (tones(2.4, ((2093, .3, 1.2), (2637, .22, 1), (3136, .16, .8))), .5, .5)), .19, .45, 4)


SOUNDS = {
    "mare": sea, "tamburi": drums, "vela_urlo": screamed,
    "ruggito": lambda: echo(mix((groan(2.8, 41, .7), 1), (groan(2.4, 62, .5), .6, .15)), .31, .4, 3),
    "arriva": lambda: mix((groan(2.2, 34, .6), 1), (hiss(r, 2.2, 30, 260, lambda t: (t / 2.2) ** 2 * min(1, (2.2 - t) / .1)), 2)),
    "scossa": lambda: mix((hiss(r, 1.8, 20, 170, lambda t: min(1, t / .8) * min(1, (1.8 - t) / .3)), 2.6), *((clank(80 + 60 * r.random(), .4), .35, .2 * k) for k in range(8))),
    "morso": lambda: mix((thud(34, 1.6, 2.6), 1.6), *((clank(90 + 120 * r.random(), .7), .8, .05 * k) for k in range(9)), (scrape(r, 1.2, 180), 1.1, .1), (groan(1.6, 46, .7), .7, .1)),
    "scafo": lambda: mix((thud(52, .7, 6), 1.3), (scrape(r, .5, 300), .8), *((tones(.3, ((170 + 90 * r.random(), 1, .05), (420, .5, .03))), .6, .06 * k) for k in range(5))),
    "zanne_sotto": lambda: mix((hiss(r, 1.3, 30, 300, lambda t: (t / 1.3) * min(1, (1.3 - t) / .08)), 2.2), (scrape(r, 1.2, 90), .6)),
    "zanne": lambda: mix((thud(44, .8, 5), 1.3), (hiss(r, .7, 200, 3600, fade(6)), 1), *((tones(.35, ((240 + 200 * r.random(), 1, .06), (610, .5, .04))), .6, .03 * k) for k in range(6))),
    "catena_colpo": lambda: mix((clank(410), 1), (clank(560), .6, .04), (hiss(r, .3, 900, 6000, fade(12)), .7)),
    "catena_rompe": lambda: echo(mix((clank(300, .9), 1.2), (clank(210, .9), 1, .05), *((clank(380 + 340 * r.random(), .4), .6, .12 + .07 * k) for k in range(9)), (thud(60, .6, 6), 1)), .21, .3, 3),
    "faro_trova": lambda: mix((tones(1.4, ((220, .7, .7), (330, .5, .6), (441, .4, .5), (662, .2, .4)), .05), 1), (hiss(r, .5, 700, 5000, fade(8)), .4)),
    "faro_spento": lambda: mix((hiss(r, 1.8, 300, 5200, fade(2.6)), 1.1), (tones(1.6, ((392, .6, .5), (294, .5, .7), (196, .5, .9))), .8), (clank(700, .4), .5)),
    "faro_acceso": lambda: mix((hiss(r, .7, 200, 2600, lambda t: min(1, t / .1) * math.exp(-t * 4)), .9), (bell(262, 3.4), .55, .25), (tones(3.2, ((523, .4, 1.4), (659, .35, 1.4), (784, .3, 1.5)), .2), .6, .3)),
    # It has heard something: its timbers turn, and a note that goes up as a question does.
    "ascolta": lambda: mix((groan(1.5, 52, .5), .9), (tones(1.3, ((147, .6, .6), (220, .35, .5)), .2), .7, .2), (scrape(r, .9, 120), .5, .1)),
    # A dash: the sails crack full, and the mist goes by.
    "scatto": lambda: mix((hiss(r, .75, 300, 4200, lambda t: min(1, t / .06) * math.exp(-t * 4.5)), 1.5), (thud(88, .35, 11), .9), (hiss(r, .12, 1500, 9000, fade(34)), 1.2, .02), (scrape(r, .4, 260), .35, .1)),
    # The grapples: four thrown, four that bite wood, and the ropes drawn tight.
    "rampini": lambda: mix(*((hiss(r, .5, 600, 3800, lambda t: math.sin(math.pi * min(1, t / .5)) ** 2), .5, .12 * k) for k in range(4)), *((clank(520 + 90 * r.random(), .5), .7, .75 + .13 * k) for k in range(4)),
                          *((thud(120, .2, 20), .6, .76 + .13 * k) for k in range(4)), (scrape(r, 1.1, 140), .8, 1.3), (groan(1.2, 74, .3), .5, 1.3)),
    # Its tail, coming up out of the mist; and coming down.
    "coda": lambda: mix((hiss(r, 1.7, 60, 900, lambda t: (t / 1.7) * min(1, (1.7 - t) / .2)), 1.8), (groan(1.6, 58, .6), .8), *((clank(150 + 90 * r.random(), .4), .25, .3 + .2 * k) for k in range(5))),
    "coda_batte": lambda: echo(mix((thud(30, 1.4, 3), 1.8), (hiss(r, 1.2, 80, 2600, fade(3.4)), 1.5), *((clank(110 + 140 * r.random(), .5), .5, .04 * k) for k in range(7)), (scrape(r, .7, 200), .7, .05)), .23, .35, 3),
    "scotta": lambda: mix((hiss(r, .7, 1200, 8000, fade(5)), 1), (thud(90, .3, 12), .6)),
    # Somebody a long way off, saying a name.
    "voce": lambda: echo(mix((say(r, "eaeoa", 238, 1.5, breath=.55, wobble=4, slide=-.12), 1), (say(r, "aoeia", 178, 1.5, breath=.6, wobble=5, slide=-.1), .5, .25)), .27, .5, 5),
    "vela_say": lambda: say(r, "eaoeia", 262, 1.35, breath=.16, wobble=6, slide=-.08),
}

if __name__ == "__main__":
    for name in sys.argv[1:] or SOUNDS:
        write(SOUNDS[name](), os.path.join(ROOT, "games", "secca", "mods", "secca", name + ".ogg"))
