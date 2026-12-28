#!/usr/bin/env python3
"""Vela's long scream and the sunk fleet's crews (games/soglia, secca.luau and secca_flotta.luau): clips "url_*".

    tools/make_flotta_clips.py        (needs nothing but Python; then tools/share_models.py)

Hers go into soglia/vela.gltf, the crews' into soglia/cannoniere.gltf, each with a file of its own beside it, for the others
have no room left. Places as in make_buggy_clips.py: to the right, up, ahead, from between the feet, in metres.
"url_fiato" is not played by the clock: its time is how much breath she has in, 0 to 3.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_buggy_clips import SOLE, TAU, add, ease, mix, stands  # noqa: E402
from make_nocciolo_clips import SOGLIA, bump  # noqa: E402
from make_risorti_clips import Own  # noqa: E402

FEET = {"foot_L": (-.20, SOLE, .16), "foot_R": (.20, SOLE, -.16), "knee_L": (-.4, .3, 1), "knee_R": (.4, .3, 1)}


def full(k, t=0.0):
    """How she is with that much breath in: chest out, arms behind her, head back, up on her toes."""
    q = .008 * math.sin(t * 90) * k
    return dict(seat=(q, .49 + .05 * k, -.02 - .05 * k), hips=(-4 + 14 * k,), spine=(-6 + 18 * k,), chest=(-6 + 22 * k,), neck=(-6 + 14 * k,), head=(-8 + 28 * k,),
                hand_L=mix((-.24, .60, .24), (-.52, .80, -.34), k), hand_R=mix((.24, .60, .24), (.52, .80, -.34), k), elbow_L=(-1, .1, -.5), elbow_R=(1, .1, -.5),
                foot_L=(-.20, SOLE + .02 * k, .16), foot_R=(.20, SOLE + .03 * k, -.16), knee_L=(-.4, .3, 1), knee_R=(.4, .3, 1), sole_L=(-14 * k, 8), sole_R=(-20 * k, -8))


def fiato(t):
    return stands(**full(ease(t, 0, 1), t * 3))


def urlo(t):
    """All of it out: thrown forward from the waist, arms flung back, shaking to the end of it."""
    out, over = ease(t, 0, .10), ease(t, .78, 1)
    a = full(1)
    k = out * (1 - over)
    q = .014 * math.sin(t * 160) * k
    b = dict(seat=(q, .43, .06), hips=(-26 + q * 200,), spine=(-14,), chest=(-10,), neck=(6,), head=(26 + q * 300, 0, q * 200),
             hand_L=(-.50, .74 + q, -.42), hand_R=(.50, .74 - q, -.42), elbow_L=(-1, .3, -.4), elbow_R=(1, .3, -.4),
             foot_L=(-.22, SOLE, .30), foot_R=(.20, SOLE, -.30), knee_L=(-.3, .3, 1), knee_R=(.3, .3, 1), sole_L=(0, 8), sole_R=(-24, -8))
    c = dict(seat=(0, .44, .02), hips=(-22,), spine=(-16,), chest=(-12,), neck=(-4,), head=(-14,), hand_L=(-.16, .46, .22), hand_R=(.16, .46, .22), elbow_L=(-1, 0, -.2), elbow_R=(1, 0, -.2),
             foot_L=(-.22, SOLE, .22), foot_R=(.20, SOLE, -.22), knee_L=(-.3, .3, 1), knee_R=(.3, .3, 1), sole_L=(0, 8), sole_R=(-8, -8))

    def pad(v):
        return tuple(v) + (0,) * (3 - len(v))
    p = {}
    for key in a:
        x, y, z = a[key], b[key], c[key]
        if key.startswith("sole"):
            p[key] = tuple(round(x[i] + (y[i] - x[i]) * out + (z[i] - y[i]) * over, 4) for i in range(2))
        else:
            p[key] = mix(mix(pad(x), pad(y), out), pad(z), over)
    return stands(**p)


def ordina(t):
    """An arm straight up; and down, at them."""
    up, down = ease(t, 0, .34), ease(t, .46, .60)
    back = ease(t, .86, 1)
    k = up * (1 - back)
    hand = mix(mix((.27, .52, .05), (.20, 1.52, -.04), up), (.10, .98, .66), down)
    hand = mix(hand, (.27, .52, .05), back)
    return stands(seat=(0, .51 - .06 * down * (1 - back), .05 * down * (1 - back)), hips=(4 * k - 16 * down * (1 - back), 8 * k), spine=(4 * k - 10 * down * (1 - back),), chest=(6 * k - 8 * down * (1 - back), -8 * k),
                  neck=(4 * k,), head=(10 * k,), hand_R=hand, elbow_R=(1, .2, -.2), hand_L=(-.24, .60, -.06), elbow_L=(-1, .2, -.6), **FEET)


def esulta(t):
    """A fist at the sky, twice, and her weight from one foot to the other."""
    h = abs(math.sin(t * TAU))
    w = math.sin(t * TAU)
    return stands(seat=(.04 * w, .49 + .02 * h, 0), hips=(2, 0, 4 * w), spine=(4,), chest=(8 + 4 * h, 6 * w), neck=(6,), head=(14 + 4 * h, 0, -6 * w),
                  hand_R=(.20, 1.16 + .34 * h, .06), elbow_R=(1, -.2, 0), hand_L=(-.26, .58, .02), elbow_L=(-1, .3, -.5), foot_L=(-.17, SOLE + .05 * max(0, w), .04), foot_R=(.17, SOLE + .05 * max(0, -w), -.04))


def spara(t):
    """The match held out to the gun, an ear covered; and the kick of it."""
    out, kick = ease(t, 0, .30), bump(t, .42, .80)
    back = ease(t, .84, 1)
    k = out * (1 - back)
    return stands(seat=(0, .50 - .05 * k, -.02 - .10 * kick), hips=(-10 * k + 26 * kick,), spine=(-8 * k + 14 * kick,), chest=(-4 * k + 10 * kick, 14 * k), neck=(0, -8 * k), head=(4 - 8 * kick, -14 * k),
                  hand_R=mix((.27, .52, .05), (.16, .74 + .26 * kick, .56 - .20 * kick), k), hand_L=mix((-.27, .52, .05), (-.24, 1.20, .02), k), elbow_L=(-1, .2, .2), elbow_R=(1, -.2, -.4),
                  foot_L=(-.18, SOLE, .20), foot_R=(.18, SOLE, -.18), knee_L=(-.3, .3, 1), knee_R=(.3, .3, 1))


def saluta(t):
    """At attention, a hand to his brow; and it stays there."""
    k = ease(t, 0, .22)
    b = .004 * math.sin(t * TAU)
    return stands(seat=(0, .53 + b, 0), hips=(2 * k,), spine=(3 * k,), chest=(4 * k,), neck=(2,), head=(3 * k,), hand_R=mix((.27, .52, .05), (.17, 1.24, .15), k), elbow_R=(1, .1 * k, .1),
                  hand_L=(-.24, .50, .0), foot_L=(-.09, SOLE, 0), foot_R=(.09, SOLE, 0))


VELA = (("url_fiato", 3.0, fiato, 60, False), ("url_urlo", 1.8, urlo, 60, False), ("url_ordina", 1.2, ordina, 40, False), ("url_esulta", 1.2, esulta, 36, True))
CREWS = (("url_spara", 1.0, spara, 34, False), ("url_saluta", 2.0, saluta, 40, False))


def main():
    for who, clips in (("vela", VELA), ("cannoniere", CREWS)):
        m = Own(f"{SOGLIA}/{who}.gltf", f"flotta_{who}.bin", "url_")
        for one in clips:
            m.write(*one)
        m.save()
        print(who, [len(b) for b in m.bins])


if __name__ == "__main__":
    main()
