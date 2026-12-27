#!/usr/bin/env python3
"""The sounds of the engineer's laboratory (games/laboratorio): locks and doors, the tape, Dado's voice of clicks, the machine, and
what l'Ospite does with its tentacles. Pure Python, seeded; then ffmpeg to .ogg.

    tools/make_laboratorio_sounds.py [NAME ...]"""
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import make_ospite_sounds as S  # noqa: E402

S.OUT = os.path.join(os.path.dirname(HERE), "games", "laboratorio", "mods", "laboratorio")
RATE = S.RATE
rng = random.Random(1)


def make(seconds, fn):
    return [fn(i / RATE) for i in range(int(seconds * RATE))]


def tone(t, f, fall=8.0, shape=math.sin):
    return shape(2 * math.pi * f * t) * math.exp(-t * fall)


def hiss(seconds, cut, env):
    xs = S.lowpass([rng.uniform(-1, 1) for _ in range(int(seconds * RATE))], cut)
    return [x * env(i / RATE) for i, x in enumerate(xs)]


def mix(*parts):
    out = [0.0] * max(int(at * RATE) + len(xs) for at, _, xs in parts)
    for at, k, xs in parts:
        for i, x in enumerate(xs):
            out[int(at * RATE) + i] += x * k
    return out


def sweep(seconds, f0, f1, fall=0.0, buzz=0.0):
    out, ph = [], 0.0
    for i in range(int(seconds * RATE)):
        t = i / RATE
        ph += 2 * math.pi * (f0 + (f1 - f0) * t / seconds) / RATE
        out.append((math.sin(ph) + buzz * math.sin(3 * ph) / 2) * math.exp(-t * fall) * min(1, t * 60, (seconds - t) * 40))
    return out


def clank(f, fall=14):
    return make(.5, lambda t: sum(tone(t, f * k, fall * (1 + n * .4)) / (n + 1) for n, k in enumerate((1, 2.76, 5.4, 8.9))))


def rumble(seconds, low=90):
    return hiss(seconds, low, lambda t: min(1, t * 3) * min(1, (seconds - t) * 1.2))


def growl(seconds, f, bend=.7):
    xs = S.lowpass([rng.uniform(-1, 1) for _ in range(int(seconds * RATE))], 900)
    out, ph = [], 0.0
    for i, x in enumerate(xs):
        t = i / RATE
        ph += 2 * math.pi * f * (1 - (1 - bend) * t / seconds) * (1 + .05 * math.sin(t * 40)) / RATE
        out.append((math.tanh(3 * math.sin(ph)) * .7 + x * 1.4) * min(1, t * 12) * min(1, (seconds - t) * 4) * (.75 + .25 * math.sin(2 * math.pi * 21 * t)))
    return out


def beeps(notes, each=.07):
    return mix(*((n * each, 1, sweep(each * .9, f, f * 1.03, 6, .5)) for n, f in enumerate(notes)))


ALL = {
    "serratura": lambda: mix((0, 1, clank(420)), (.16, .8, clank(300, 9)), (.16, .7, hiss(.12, 2600, lambda t: math.exp(-t * 40)))),
    "porta": lambda: mix((0, 1, rumble(1.6, 240)), (0, .5, sweep(1.5, 70, 110, 0, .8)), (1.35, 1.4, clank(120, 6)), (0, .6, hiss(.5, 5000, lambda t: math.exp(-t * 8)))),
    "pezzo": lambda: beeps((523, 659, 988)),
    "preso": lambda: beeps((440, 660)),
    "sbagliato": lambda: beeps((233, 185), .14),
    "bersaglio": lambda: mix((0, 1, clank(740, 12)), (.05, .4, beeps((880,)))),
    "scatto": lambda: mix((0, 1, clank(210, 26)), (0, .8, hiss(.09, 3800, lambda t: math.exp(-t * 60)))),
    "portale": lambda: mix((0, 1, sweep(.32, 240, 900, 5, .3)), (0, .5, hiss(.3, 3000, lambda t: math.exp(-t * 14)))),
    "gelo": lambda: mix((0, 1, hiss(.7, 7000, lambda t: math.exp(-t * 6))), *((.03 * n, .3, make(.3, lambda t, n=n: tone(t, 2100 + 370 * (n * 5 % 7), 14))) for n in range(8))),
    # Dado: a square, exact voice. One beat of it, played over and over while he speaks.
    "dado_parla": lambda: beeps((392, 392, 523, 440), .055),
    "dado_ferma": lambda: mix((0, 1, sweep(.8, 520, 90, 1.5, .8)), (.25, 1, clank(260)), (.45, .8, clank(340)), (.62, .6, clank(190))),
    "dado_torna": lambda: beeps((330, 440, 554, 659, 880), .08),
    "ripara": lambda: mix((0, .8, clank(600, 30)), (.12, .6, clank(520, 30)), (.05, .3, hiss(.2, 6000, lambda t: math.exp(-t * 18)))),
    "dado_colpo": lambda: sweep(.16, 900, 420, 8, .9),
    # The tape: hiss and a voice under it that is nearly words, then the cut.
    "nastro": lambda: mix((0, .12, hiss(1.1, 5200, lambda t: 1)), (0, 1, make(1.1, lambda t: sum(math.sin(2 * math.pi * f * t + 2 * math.sin(2 * math.pi * 5.1 * t)) / (n + 1)
                          for n, f in enumerate((118, 236, 590, 1180))) * max(0, math.sin(2 * math.pi * 3.7 * t)) ** .7 * .5))),
    "nastro_taglio": lambda: mix((0, 1, sweep(.35, 700, 40, 2, .9)), (.33, 1.2, clank(330, 20)), (.4, .3, hiss(1.2, 5200, lambda t: math.exp(-t * 2)))),
    "leva": lambda: mix((0, 1, clank(95, 5)), (.05, 1, rumble(1.0, 200)), (.3, .6, clank(140, 7))),
    "braccio": lambda: mix((0, 1, sweep(1.0, 60, 240, 0, .7)), (.85, 1.3, clank(330, 5)), (.85, .7, make(.9, lambda t: tone(t, 660, 4) + tone(t, 990, 5)))),
    "macchina": lambda: mix((0, 1, sweep(2.4, 45, 420, 0, .8)), (2.3, 2.2, hiss(1.4, 2600, lambda t: math.exp(-t * 3))), (2.3, 2, sweep(1.2, 160, 28, 1.6, .6))),
    "spegne": lambda: mix((0, 1, sweep(2.2, 240, 24, .6, .8)), (.4, .5, clank(110, 5))),
    "crollo": lambda: mix((0, 1, rumble(2.2, 170)), *((.12 + .17 * n, .7, clank(90 + 23 * (n * 3 % 5), 8)) for n in range(8))),
    "avviso": lambda: beeps((370, 294, 370, 294), .13),
    "allarme": lambda: make(1.5, lambda t: math.tanh(3 * math.sin(2 * math.pi * (430 * t + 90 / math.pi * -math.cos(2 * math.pi * t / 1.5)))) * min(1, t * 30, (1.5 - t) * 12)),
    "urlo": lambda: growl(1.7, 74, .55),
    "ferita": lambda: mix((0, 1, growl(.6, 120, .5)), (0, .6, make(.5, lambda t: tone(t, 1240, 9) + tone(t, 1860, 11)))),
    "tentacolo": lambda: mix((0, 1, hiss(.7, 1300, lambda t: math.sin(math.pi * min(1, t / .7)) ** 2)), (0, .6, growl(.6, 60, .8))),
    "pianta": lambda: mix((0, 1.4, hiss(.35, 700, lambda t: math.exp(-t * 12))), (0, 1, sweep(.4, 90, 38, 5, .5))),
    "spuntone": lambda: mix((0, 1, sweep(.22, 160, 620, 5, .9)), (.02, 1, hiss(.25, 2400, lambda t: math.exp(-t * 16)))),
    "raggio": lambda: mix((0, 1, make(2.6, lambda t: math.tanh(2 * math.sin(2 * math.pi * 96 * t) + 1.4 * math.sin(2 * math.pi * 143 * t)) * min(1, t * 8, (2.6 - t) * 5)))),
    "carica": lambda: sweep(1.0, 200, 1200, 0, .4),
    "morso": lambda: mix((0, 1, growl(.35, 150, .6)), (.2, 1.5, clank(170, 16)), (.2, 1, hiss(.2, 1800, lambda t: math.exp(-t * 20)))),
    "nocciolo": lambda: make(.4, lambda t: tone(t, 1320, 10) + .6 * tone(t, 1980, 12) + .4 * tone(t, 2640, 14)),
    "scarto": lambda: mix((0, 1, growl(.32, 210, .7)), (0, .3, beeps((1400, 900, 1700), .05))),
    "scarto_giu": lambda: mix((0, 1, growl(.4, 180, .4)), *((.05 * n, .5, clank(500 + 210 * (n * 3 % 5), 26)) for n in range(6))),
    "generatore": lambda: mix((0, 1.6, hiss(1.0, 3200, lambda t: math.exp(-t * 5))), (0, 1, sweep(1.1, 300, 30, 2, .9)), (.1, .8, clank(240, 6))),
    "rotto": lambda: mix((0, 1, hiss(.5, 2200, lambda t: math.exp(-t * 9))), *((.04 * n, .6, clank(260 + 90 * (n % 3), 16)) for n in range(4))),
    "sparo_p": lambda: mix((0, 1.4, hiss(.22, 3400, lambda t: math.exp(-t * 26))), (0, 1, sweep(.14, 220, 60, 10))),
    "dado_spara": lambda: mix((0, 1, sweep(.16, 1500, 320, 9, .5)), (0, .5, hiss(.1, 5200, lambda t: math.exp(-t * 40)))),
    # The entrance: ten jerks of rusty iron, then what it says while it is stuck (portone.luau's times); and when it gives.
    "portone": lambda: mix((0, 1.1, rumble(3.6, 210)),
                           *((.25 * n, .75, S.lowpass(sweep(.2 + .02 * (n % 3), 330 + 47 * (n * 3 % 5), 170 + 20 * (n % 4), 4, 1.6), 1700)) for n in range(10)),
                           *((.25 * n + .02, .5, clank(105 + 17 * (n * 2 % 5), 13)) for n in range(10)),
                           (2.5, .8, S.lowpass(growl(1.2, 92, 1.5), 700)), (2.6, .5, sweep(1.1, 420, 760, 0, 1.2))),
    # The platform out of the pit (layout.luau's L.LIFT): a winch under load, teeth going by, slower at the end.
    "piattaforma": lambda: mix((0, 1.2, rumble(6.4, 150)), (0, .5, make(6.4, lambda t: math.tanh(2 * math.sin(2 * math.pi * 52 * t) + math.sin(2 * math.pi * 78.5 * t)) * min(1, t * 2, (6.4 - t) * 3))),
                               *((.34 * n, .6, clank(128 + 19 * (n * 3 % 4), 15)) for n in range(18)), (0, .7, hiss(1.8, 1900, lambda t: math.exp(-t * 1.8)))),
    # A shock out of the coil, along the rope and into it.
    "scarica": lambda: mix((0, 1.1, hiss(.3, 5200, lambda t: math.exp(-t * 14) * (1 if math.sin(2 * math.pi * 47 * t) > -.2 else .2))), (0, .8, make(.34, lambda t: math.tanh(4 * math.sin(2 * math.pi * 100 * t)) * math.exp(-t * 9)))),
    "portone_botto": lambda: mix((0, 2.4, hiss(1.2, 1100, lambda t: math.exp(-t * 5))), (0, 2, sweep(.6, 120, 30, 4)), (.0, 1.3, clank(88, 4)), (.03, .9, clank(143, 5)),
                                 (.22, .7, clank(97, 8)), (.4, .35, clank(118, 10)), (.1, .5, rumble(1.6, 190))),
    # The fourth axis put out of true: everything hums, bends and comes back.
    "disturbo": lambda: mix((0, 1, make(2.3, lambda t: math.sin(2 * math.pi * 58 * t + 9 * math.sin(2 * math.pi * 1.7 * t)) * min(1, t * 3, (2.3 - t) * 3))),
                            (0, .5, make(2.3, lambda t: math.sin(2 * math.pi * 640 * t + 60 * math.sin(2 * math.pi * 2.3 * t)) * max(0, math.sin(2 * math.pi * 6.5 * t)) * min(1, t * 2, (2.3 - t) * 3))),
                            (0, 1, rumble(2.3, 130)), *((.3 + .37 * n, .4, sweep(.25, 1500 - 170 * n, 240, 5, .9)) for n in range(5))),
    # Pepe's bang.
    "botto": lambda: mix((0, 2.2, hiss(1.1, 1300, lambda t: math.exp(-t * 5))), (0, 1.8, sweep(.7, 105, 26, 4)), (.02, .7, hiss(.2, 5200, lambda t: math.exp(-t * 24)))),
    "sparo_f": lambda: mix((0, 1.8, hiss(.5, 2100, lambda t: math.exp(-t * 11))), (0, 1.2, sweep(.25, 130, 36, 8))),
    "sparo_m": lambda: mix((0, 1.2, hiss(.12, 3000, lambda t: math.exp(-t * 38))), (0, 1, sweep(.09, 260, 90, 14))),
    "motore": lambda: mix((0, 1, make(1.0, lambda t: math.tanh(2 * math.sin(2 * math.pi * 62 * t)) * .6 + .3 * math.sin(2 * math.pi * 31 * t)))),
}

if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        rng.seed(name)
        S.save(name, ALL[name]())
