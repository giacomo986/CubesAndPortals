#!/usr/bin/env python3
"""Lisandra calls the dead up, and they throw themselves at the last enemy's core (games/soglia, cimi.luau and cimi_schermo.luau).

    tools/make_risorti_clips.py        (needs nothing but Python; after tools/make_sposi_boss.py lisandra)

Hers, "evoca_*", go into soglia/lisandra.gltf with a file of their own, evoca.bin, for the others have no room left. The
dead's, "ris_*", are on a skeleton alone, soglia/risorti.gltf, worn by every one of them (core.render.model's last argument):
the skeleton, the squire, the spectre, the gargoyle and the bride of stone have the same bones by the same names. Places as in
make_buggy_clips.py: to the right, up, ahead, from between the feet, in metres. On the core's side its face is WALL ahead.

When each strikes, for the sparks, is in HITS below and in cimi_schermo.luau.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_buggy_clips import SOLE, TAU, Body, add, ease, mix, stands  # noqa: E402
from make_nocciolo_clips import SOGLIA, WALL, bare, bump, hangs, strappa, tutti  # noqa: E402

GRAVES = f"{os.path.dirname(os.path.dirname(os.path.abspath(__file__)))}/games/cimitero/mods/cimitero"


# ---------------------------------------------------------------- Lisandra
# The scythe stands planted ahead of her: her hands are one over the other on its shaft.
SHAFT_L, SHAFT_R = (-.03, .86, .30), (.03, .97, .30)


def pianta(t):
    """The scythe up over her head in both hands, and its heel into the ground; down on a knee behind it."""
    up, down = ease(t, 0, .36), ease(t, .42, .56)
    low = ease(t, .56, 1)
    k = up * (1 - down)
    jolt = .03 * math.sin((t - .56) * 50) * (1 - ease(t, .56, .8)) if t > .56 else 0
    hand_l, hand_r = mix((-.12, .80, .24), (-.05, 1.36, .12), up), mix((.14, .92, .24), (.05, 1.52, .12), up)
    return kneel(low, seat=(0, .53 + .04 * k - .05 * down * (1 - low), -.05 * down), hips=(8 * k - 10 * down * (1 - low),), chest=(8 * k - 8 * down * (1 - low) + 60 * jolt,),
                 head=(16 * k - 14 * down,), hand_L=mix(hand_l, SHAFT_L, down), hand_R=mix(hand_r, SHAFT_R, down))


def kneel(low, **more):
    """From on her feet (0) to on one knee (1), over whatever else she does."""
    p = stands(**more)
    seat = p["seat"]
    p["seat"] = mix(seat, (0, .335, -.06), low)
    p["foot_L"], p["foot_R"] = mix((-.12, SOLE, .06), (-.13, SOLE, .20), low), mix((.12, SOLE, -.08), (.11, SOLE + .03, -.36), low)
    p["knee_L"], p["knee_R"] = (-.35, .5, 1), mix((.3, .2, 1), (.25, -.7, .8), low)
    p["sole_R"] = (-52 * low, -10)
    for s in "LR":
        h = p["hand_" + s]
        p["hand_" + s] = (h[0], h[1] - .19 * low, h[2] - .02 * low)
        p["elbow_" + s] = ((-1 if s == "L" else 1), -.5, -.2)
    return p


def prega(t):
    """On her knee behind it, her forehead to the shaft, breathing; what comes to her comes in waves."""
    b, c = math.sin(t * TAU), math.sin(t * 2 * TAU)
    return kneel(1, seat=(0, .53 + .010 * b, 0), hips=(-8 + b,), spine=(-8 + 2 * b,), chest=(-8 + 3 * b, 0, .8 * c), neck=(-8 - 2 * b,), head=(-16 - 3 * b, 1.5 * c),
                 hand_L=add(SHAFT_L, (0, .006 * b, 0)), hand_R=add(SHAFT_R, (0, .006 * b, 0)))


def scossa(t):
    """Struck while she is at it: thrown to a side, one hand only on the shaft; and back to it."""
    k = ease(t, 0, .18) * (1 - ease(t, .42, 1))
    return kneel(1, seat=(-.10 * k, .53, -.05 * k), hips=(-8 + 10 * k, 14 * k, 12 * k), spine=(-8 + 8 * k, 10 * k, 8 * k), chest=(-8 + 10 * k, 12 * k, 6 * k), neck=(-8 + 8 * k,), head=(-16 + 18 * k, -22 * k, 10 * k),
                 hand_L=mix(SHAFT_L, (-.48, .62, .10), k), hand_R=SHAFT_R)


def chiama(t):
    """Up from her knee, her arms coming up with the dead, until she is on her toes with her head thrown back."""
    rise, wide = ease(t, 0, .45), ease(t, .12, .80)
    held = .010 * math.sin(t * 60) * wide
    toes = ease(t, .45, .80)
    low = 1 - rise
    left = mix((-.03, .86, .30), (-.30, .70, .26), ease(t, 0, .2))
    right = mix((.03, .97, .30), (.30, .70, .26), ease(t, 0, .2))
    p = kneel(low, seat=(0, .53 + .05 * toes, .02 * toes), hips=(-6 + 12 * wide,), spine=(-6 + 12 * wide,), chest=(-6 + 18 * wide,), neck=(-6 + 14 * wide,), head=(-12 + 30 * wide, 0, held * 200),
              hand_L=mix(left, (-.50, 1.34 + held, .08), wide), hand_R=mix(right, (.50, 1.34 - held, .08), wide))
    p["elbow_L"], p["elbow_R"] = (-.6, -1, -.2), (.6, -1, -.2)
    if low < .02:
        p["foot_L"], p["foot_R"] = (-.12, SOLE + .06 * toes, .06), (.12, SOLE + .06 * toes, -.08)
        p["sole_L"], p["sole_R"] = (-26 * toes, 12), (-26 * toes, -12)
    return p


def guida(t):
    """One arm straight out at the core, the other drawing them on behind her: again, and again."""
    b, c = math.sin(t * TAU), math.cos(t * TAU)
    sweep = .5 - .5 * c
    return stands(seat=(0, .50 + .012 * b, .05), hips=(-6, 22), spine=(-4 - 2 * b, 8), chest=(-2 - 3 * b, 12 + 4 * b), neck=(4, -18), head=(6 + 2 * b, -20),
                  hand_R=(.10, 1.13 + .02 * b, .56 + .02 * b), elbow_R=(1, -.6, 0), hand_L=mix((-.52, .74, -.26), (-.36, 1.36, .10), sweep), elbow_L=(-1, -.3, -.4),
                  foot_L=(-.16, SOLE, -.24), foot_R=(.13, SOLE, .20), knee_L=(-.5, .2, 1), knee_R=(.3, .4, 1), sole_L=(-8, 34), sole_R=(0, -6))


def congeda(t):
    """A hand to her heart, and down in the curtsy she was taught for another day; and up, after them with her eyes."""
    k = ease(t, .10, .38) * (1 - ease(t, .58, .82))
    heart = ease(t, .04, .24) * (1 - ease(t, .90, 1))
    eyes = ease(t, .70, .92)
    return stands(seat=(0, .53 - .13 * k, -.03 * k), hips=(-10 * k,), spine=(-14 * k,), chest=(-12 * k + 6 * eyes,), neck=(-10 * k + 8 * eyes,), head=(-14 * k + 20 * eyes,),
                  hand_R=mix((.27, .52, .05), (-.05, .96 - .10 * k, .19 + .06 * k), heart), elbow_R=(1, -.5, .1),
                  hand_L=mix((-.27, .52, .05), (-.50, .56, -.06), k), elbow_L=(-1, -.2, -.6),
                  foot_L=mix((-.11, SOLE, 0), (-.10, SOLE, .14), k), foot_R=mix((.11, SOLE, 0), (.06, SOLE + .04, -.26), k), knee_L=(-.4, .5, 1), knee_R=(.6, .2, .8), sole_R=(-36 * k, -14 - 14 * k))


HERS = (("evoca_pianta", 1.0, pianta, 40, False), ("evoca_prega", 2.4, prega, 32, True), ("evoca_scossa", .6, scossa, 20, False),
        ("evoca_chiama", 1.6, chiama, 48, False), ("evoca_guida", 1.1, guida, 24, True), ("evoca_congeda", 3.0, congeda, 60, False))


# ---------------------------------------------------------------- the dead
def esce(t):
    """Out of the ground: a hand, and the other; both flat on the edge of it; the whole of him hauled up; and on his feet, not
    quite straight, for it has been a while."""
    one, two, slap = ease(t, 0, .14), ease(t, .10, .24), ease(t, .24, .34)
    haul, knee, up = ease(t, .36, .62), ease(t, .56, .72), ease(t, .70, .92)
    deep = 1.22 - .24 * ease(t, .10, .34) - .62 * haul - .36 * up
    shake = math.sin(t * 90) * (1 - ease(t, .5, .7))
    claw = math.sin(t * 46) * .05
    edge_l, edge_r = (-.34, .05, .24), (.34, .05, .26)
    reach_l = mix((-.16, -.40, .10), (-.18 + claw, .34, .12), two)
    reach_r = mix((.16, -.40, .10), (.15 - claw, .46, .12), one)
    hand_l, hand_r = mix(reach_l, edge_l, slap), mix(reach_r, edge_r, slap)
    lurch = bump(t, .74, 1)
    hand_l, hand_r = mix(hand_l, (-.30, .46, .16), up), mix(hand_r, (.32, .60, .20), up)
    back = haul * (1 - up)
    return stands(seat=(.012 * shake, .53 - deep, -.05 * haul * (1 - up)), hips=(-18 * back - 6 * up, 0, 6 * lurch), spine=(-10 * back - 4 * up, 0, 2 * shake), chest=(-8 * back - 4, 0, -4 * lurch),
                  neck=(16 * back + 6 * (1 - haul),), head=(20 * (1 - up) + 4 * up, 0, 8 * lurch + 3 * shake),
                  hand_L=hand_l, hand_R=hand_r, elbow_L=(-1, .5 * slap * (1 - up) - .3, -.6), elbow_R=(1, .5 * slap * (1 - up) - .3, -.6),
                  foot_L=mix((-.10, SOLE - deep, 0), (-.16, SOLE, .20), knee), foot_R=mix((.10, SOLE - deep, -.04), (.13, SOLE, -.10), up),
                  knee_L=(-.5, .5, 1), knee_R=(.3, .1, 1), sole_R=(-40 * knee * (1 - up), -12))


def corre(t):
    """Not running so much as falling forwards and never getting there: arms ahead, the head lower than the shoulders."""
    a = t * TAU
    s, c = math.sin(a), math.cos(a)

    def foot(p, x):
        lift = max(0.0, math.cos(p))
        return (x, SOLE + .20 * lift, -.06 + .32 * math.sin(p)), (-46 * max(0.0, -math.sin(p)) * (1 if lift > 0 else .6), -10 if x > 0 else 10)
    fl, sl = foot(a, -.10)
    fr, sr = foot(a + math.pi, .10)
    return stands(seat=(.02 * s, .47 + .035 * abs(c), .02), hips=(-26, 10 * s, 5 * s), spine=(-14, -6 * s), chest=(-10, -12 * s, -5 * s), neck=(18, 4 * s), head=(20, 4 * s, 9 * s),
                  hand_L=(-.17, .88 - .10 * s, .56 - .08 * s), hand_R=(.17, .92 + .10 * s, .56 + .08 * s), elbow_L=(-1, -.8, 0), elbow_R=(1, -.8, 0),
                  foot_L=fl, foot_R=fr, sole_L=sl, sole_R=sr, knee_L=(-.2, .3, 1), knee_R=(.2, .3, 1))


def salto(t):
    """Down on his haunches, and off: all claws, his legs left behind."""
    low, off = bump(t, 0, .22), ease(t, .14, .30)
    near = ease(t, .74, 1)
    f = math.sin(t * 5 * TAU) * off
    return stands(seat=(0, .53 - .20 * low, 0), hips=(-22 * low - 44 * off * (1 - near) - 4 * near,), spine=(-10 * low + 10 * off,), chest=(-8 * low + 14 * off,), neck=(8 + 10 * off,), head=(10 + 18 * off, 0, 5 * f),
                  hand_L=mix((-.30, .40, -.20), (-.32 + .02 * f, 1.18, .40), off), hand_R=mix((.30, .40, -.20), (.32 + .02 * f, 1.26, .40), off), elbow_L=(-1, .2, -.4), elbow_R=(1, .2, -.4),
                  foot_L=mix((-.14, SOLE, 0), mix((-.16, .12 + .06 * f, -.52), (-.17, .24, .26), near), off), foot_R=mix((.14, SOLE, -.06), mix((.16, .20 - .06 * f, -.46), (.17, .30, .26), near), off),
                  knee_L=(-.5, .2, 1), knee_R=(.5, .2, 1), sole_L=(-60 * off * (1 - near), 8), sole_R=(-60 * off * (1 - near), -8))


def graffia(t):
    """Hanging on it with his feet and never with both hands: each comes down over the other, all the way from behind his ear."""
    def claw(u):
        up, down = ease(u, .45, .92), ease(u, 0, .22)
        return up if u > .45 else 1 - down
    a, b = claw(t), claw((t + .5) % 1)
    tw = a - b
    far = WALL - .03
    return hangs(seat=(.02 * tw, .50, -.03), hips=(4, 6 * tw), spine=(2, 6 * tw, -3 * tw), chest=(-2, 12 * tw, -4 * tw), neck=(4, -8 * tw), head=(12, -8 * tw, 6 * tw),
                 hand_R=mix((.16, .70, far), (.30, 1.42, .10), a), hand_L=mix((-.16, .70, far), (-.30, 1.42, .10), b), elbow_R=(1, .1, -.5), elbow_L=(-1, .1, -.5))


def morde(t):
    """Both arms round as much of it as there is, and his teeth in it: he worries it as a dog does a sleeve."""
    back, snap = ease(t, 0, .30), ease(t, .34, .44)
    k = back * (1 - snap)
    held = ease(t, .44, .5) * (1 - ease(t, .92, 1))
    w = math.sin((t - .44) * 5 * TAU) * held
    return hangs(seat=(0, .52, .02 - .05 * k), hips=(2 + 8 * k, 4 * w), spine=(2 + 8 * k, 6 * w), chest=(-8 + 16 * k, 8 * w), neck=(-6 + 18 * k, 10 * w), head=(-4 + 26 * k, 16 * w, 12 * w),
                 hand_L=(-.42, .98, WALL - .06), hand_R=(.42, 1.04, WALL - .06), elbow_L=(-1, .1, -.6), elbow_R=(1, .1, -.6))


def scava(t):
    """On the top of it, on hands and knees: he digs. It is a thing he knows from the other side."""
    a = t * TAU
    s, c = math.sin(a), math.cos(a)

    def hand(p, x):
        return (x, .16 + .20 * max(0.0, math.cos(p)), .34 + .17 * math.sin(p))
    return stands(seat=(.015 * s, .34, -.16), hips=(-62, 0, 5 * s), spine=(-8, 0, 4 * s), chest=(-4, 0, 6 * s), neck=(24,), head=(24, 0, 8 * s),
                  hand_L=hand(a, -.12), hand_R=hand(a + math.pi, .12), elbow_L=(-1, .6, -.3), elbow_R=(1, .6, -.3),
                  foot_L=(-.15, SOLE + .02, -.44), foot_R=(.15, SOLE + .02, -.44), knee_L=(-.3, -.5, 1), knee_R=(.3, -.5, 1), sole_L=(-60, 8), sole_R=(-60, -8))


def pesta(t):
    """On the top of it, on his knees: both fists together, as high as they go, and down."""
    up, down = ease(t, 0, .46), ease(t, .50, .60)
    k = up * (1 - down)
    j = .02 * math.sin((t - .6) * 60) * (1 - ease(t, .6, .8)) if t > .6 else 0
    hands = mix((0, .20, .36), (0, 1.36, -.06), k)
    return stands(seat=(0, .32 + .05 * k + j, -.10), hips=(-34 + 34 * k,), spine=(-16 + 24 * k,), chest=(-12 + 24 * k,), neck=(10 + 6 * k,), head=(14 + 10 * k,),
                  hand_L=add(hands, (-.05, 0, 0)), hand_R=add(hands, (.05, 0, 0)), elbow_L=(-1, .2, 0), elbow_R=(1, .2, 0),
                  foot_L=(-.15, SOLE + .02, -.40), foot_R=(.15, SOLE + .02, -.40), knee_L=(-.3, -.4, 1), knee_R=(.3, -.4, 1), sole_L=(-60, 8), sole_R=(-60, -8))


def anima(t):
    """Done: he looks at his hands, that are light; opens them; and his face goes up."""
    look, wide = ease(t, 0, .22), ease(t, .36, .72)
    b = math.sin(t * 2 * TAU)
    l, r = mix((-.30, .60, .10), (-.12, .92, .30), look), mix((.30, .60, .10), (.12, .92, .30), look)
    return stands(seat=(0, .53 + .01 * b, 0), hips=(6 * wide,), spine=(-4 * look + 10 * wide,), chest=(-4 * look + 14 * wide,), neck=(-14 * look + 24 * wide,), head=(-16 * look + 34 * wide,),
                  hand_L=mix(l, (-.52, .92 + .03 * b, .06), wide), hand_R=mix(r, (.52, .92 + .03 * b, .06), wide), elbow_L=(-.6, -1, -.2), elbow_R=(.6, -1, -.2),
                  foot_L=(-.07, .04, -.03), foot_R=(.07, .09, -.10), sole_L=(-44, 6), sole_R=(-50, -6))


THEIRS = (("ris_esce", 1.8, esce, 60, False), ("ris_corre", .5, corre, 20, True), ("ris_salto", 1.0, salto, 34, False),
          ("ris_graffia", .7, graffia, 26, True), ("ris_morde", 1.1, morde, 40, True), ("ris_scava", .4, scava, 16, True), ("ris_pesta", .9, pesta, 28, True),
          ("ris_strappa", 1.2, strappa, 36, True), ("ris_tutti", 1.0, tutti, 30, False), ("ris_anima", 3.0, anima, 40, False))
# Where in the clip it lands, 0..1.
HITS = {"ris_graffia": .12, "ris_morde": .44, "ris_scava": .5, "ris_pesta": .60, "ris_strappa": .58, "ris_tutti": .92}


class Own(Body):
    """A model of the game's whose files are full: these clips go into another, that is made again every time."""
    def __init__(self, path, uri, mark="evoca_"):
        super().__init__(path)
        d, names = self.doc, [b["uri"] for b in self.doc["buffers"]]
        if uri in names:
            k = names.index(uri)
            assert k == len(names) - 1
            first = next(i for i, v in enumerate(d["bufferViews"]) if v["buffer"] == k)
            assert all(v["buffer"] == k for v in d["bufferViews"][first:])
            d["accessors"] = [a for a in d["accessors"] if a["bufferView"] < first]
            del d["bufferViews"][first:]
            d["animations"] = [a for a in d["animations"] if not a["name"].startswith(mark)]
            self.bins[k] = bytearray()
        else:
            d["buffers"].append({"uri": uri, "byteLength": 0})
            self.files.append(os.path.join(os.path.dirname(path), uri))
            self.bins.append(bytearray())


def main():
    her = Own(f"{SOGLIA}/lisandra.gltf", "evoca.bin")
    for one in HERS:
        her.write(*one)
    her.save()
    print("lisandra", [len(b) for b in her.bins])
    path = f"{SOGLIA}/risorti.gltf"
    bare(f"{GRAVES}/scheletro.gltf", path)
    m = Body(path)
    m.touched.add(0)
    for one in THEIRS:
        m.write(*one)
    m.save()
    print("risorti", len(m.bins[0]))


if __name__ == "__main__":
    main()
