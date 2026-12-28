#!/usr/bin/env python3
"""What Tobia does when he is thrown into the last enemy's core (games/soglia, strada_schermo.luau): clips "noc_*".

    tools/make_nocciolo_clips.py        (needs nothing but Python; after tools/make_buggy_clips.py)

Only a skeleton that moves, soglia/nocciolo_tobia.gltf, worn by the body and the faces that are there already
(core.render.model's last argument), whose files have no room left. Places as in make_buggy_clips.py: to the right, up,
ahead, from between his feet, in metres. On the core's side he hangs on, its face WALL ahead of him.

When each of them strikes, for the sparks, is in HITS below and in strada_schermo.luau.
"""
import json
import math
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_buggy_clips import SOLE, TAU, Body, add, ease, mix, stands  # noqa: E402
from make_fight_clips import ROOT  # noqa: E402

SOGLIA = f"{ROOT}/games/soglia/mods/soglia"
WALL = .42
GRIP_L, GRIP_R = (-.26, 1.00, WALL - .04), (.26, 1.04, WALL - .04)
TOE_L, TOE_R = (-.17, .14, WALL - .12), (.17, .24, WALL - .12)
MIDDLE = .55                                                  # what he turns over about


def bump(t, a, b):
    """Up and down again between those two."""
    return math.sin(max(0.0, min(1.0, (t - a) / (b - a))) * math.pi)


def turned(p, pitch=0.0, roll=0.0):
    """The whole of a pose, over about his middle: back, and to the left, in degrees."""
    c, s = math.cos(math.radians(pitch)), math.sin(math.radians(pitch))
    d, r = math.cos(math.radians(roll)), math.sin(math.radians(roll))

    def way(v):
        x, u, a = v
        u, a = u * c + a * s, a * c - u * s
        return (x * d - u * r, u * d + x * r, a)

    def place(v):
        x, u, a = way((v[0], v[1] - MIDDLE, v[2]))
        return (x, u + MIDDLE, a)
    out = dict(p)
    for k, v in p.items():
        if k == "seat" or k.startswith(("hand_", "foot_")):
            out[k] = place(v)
        elif k.startswith(("elbow_", "knee_")):
            out[k] = way(v)
    h = tuple(p.get("hips", (0,))) + (0, 0)
    out["hips"] = (h[0] + pitch, h[1], h[2] + roll)
    for s_, x in (("L", -1), ("R", 1)):
        f = tuple(p.get("sole_" + s_, (0, -x * 14))) + (0, 0)
        out["sole_" + s_] = (f[0] + pitch, f[1], f[2] + roll)
    return out


def hangs(**more):
    """On the side of it, by hands and toes."""
    return stands(**{"seat": (0, .50, -.02), "hips": (6,), "chest": (-4,), "neck": (2,), "head": (4,), "hand_L": GRIP_L, "hand_R": GRIP_R,
                     "elbow_L": (-1, -.6, -.3), "elbow_R": (1, -.6, -.3), "foot_L": TOE_L, "foot_R": TOE_R,
                     "knee_L": (-1, .3, .5), "knee_R": (1, .3, .5), "sole_L": (38, 18), "sole_R": (38, -18), **more})


# ---------------------------------------------------------------- on the way
def tetto(t):
    """On the buggy's roof, his feet apart, a hand on his lapel and the other where it is to be thrown."""
    b, c = math.sin(t * TAU), math.sin(t * 2 * TAU + .7)
    return stands(seat=(.03 * b, .44 + .010 * c, -.04), hips=(-4, 24, 3 * b), spine=(-2, -6, -3 * b), chest=(4, -10, -3 * b), neck=(4, -4), head=(8, -4, 2 * b),
                  hand_R=(.20, 1.16 + .012 * c, .46), elbow_R=(1, -.6, 0), hand_L=(-.07, .92, .19), elbow_L=(-1, -.3, -.1),
                  foot_L=(-.21, SOLE, .13), foot_R=(.21, SOLE, -.13), knee_L=(-.7, .2, 1), knee_R=(.8, .2, .8), sole_L=(0, 20), sole_R=(0, -34))


def palla(t):
    """A ball of himself, knees to his chin, going over forwards."""
    p = stands(seat=(0, .38, -.10), hips=(-30,), spine=(-24,), chest=(-24,), neck=(-14,), head=(-16,),
               foot_L=(-.09, .26, .20), foot_R=(.09, .26, .20), knee_L=(-.2, 1, .6), knee_R=(.2, 1, .6), sole_L=(-20, 8), sole_R=(-20, -8),
               hand_L=(-.05, .44, .36), hand_R=(.05, .46, .36), elbow_L=(-1, -.2, .2), elbow_R=(1, -.2, .2))
    return turned(p, -360 * t)


def ariete(t):
    """Head first, as if off a diving board."""
    f = math.sin(t * TAU)
    return stands(seat=(0, .55, -.06), hips=(-88, 0, 3 * f), spine=(4,), chest=(6,), neck=(12,), head=(20,),
                  hand_L=(-.07, .60, .86), hand_R=(.07, .60, .86), elbow_L=(-1, 0, .2), elbow_R=(1, 0, .2),
                  foot_L=(-.08, .55 + .07 * f, -.52), foot_R=(.08, .55 - .07 * f, -.52), knee_L=(0, -1, 0), knee_R=(0, -1, 0), sole_L=(-80, 0), sole_R=(-80, 0))


# ---------------------------------------------------------------- against the core
def bussa(t):
    """He knocks, three times; waits; puts an ear to it."""
    raised = ease(t, 0, .10) * (1 - ease(t, .44, .54))
    knock = max(bump(t, .12, .20), bump(t, .23, .31), bump(t, .34, .42))
    listens = ease(t, .54, .66) * (1 - ease(t, .92, 1))
    hand = mix(GRIP_R, (.10, 1.20, .24), raised)
    hand = add(hand, (0, 0, (WALL - .27) * knock))
    hand = mix(hand, (.24, 1.25, .08), listens)
    return hangs(hand_R=hand, elbow_R=(1, -.4 + .3 * listens, -.3), hips=(6 - 8 * listens,), chest=(-4 - 6 * listens, 10 * listens),
                 neck=(2, 26 * listens), head=(6 - 4 * knock, 34 * listens, 8 * listens))


def pugni(t):
    """One after the other, chin down, as he was taught at school."""
    a, b = bump(t, .06, .40), bump(t, .56, .90)
    guard_l, guard_r = (-.14, 1.12, .20), (.14, 1.12, .20)
    return stands(seat=(.02 * (a - b), .49 - .015 * (a + b), -.10), hips=(-8, -10 * b + 10 * a), spine=(-4, 10 * a - 10 * b), chest=(-4, 16 * a - 16 * b), neck=(-4, -14 * a + 14 * b), head=(2,),
                  hand_R=add(guard_r, (-.08, .02, .28), a), hand_L=add(guard_l, (.08, .02, .28), b), elbow_R=(.8, -.8, -.4), elbow_L=(-.8, -.8, -.4),
                  foot_L=(-.15, SOLE, .12), foot_R=(.15, SOLE, -.20), knee_L=(-.4, .2, 1), knee_R=(.4, .2, 1))


def testata(t):
    """Hanging on with both hands: back as far as they let him, and in with his forehead."""
    k = ease(t, 0, .46) - ease(t, .50, .60) * 1.55 + .55 * ease(t, .72, 1)
    jolt = .02 * math.sin((t - .6) * 60) * (1 - ease(t, .60, .80)) if t > .6 else 0
    return hangs(seat=(0, .50 + jolt, -.02 - .12 * k), hips=(6 + 12 * k,), spine=(8 * k,), chest=(-4 + 14 * k,), neck=(2 + 12 * k,), head=(4 + 18 * k + 10 * jolt,))


def strappa(t):
    """Both hands on a block of it, both feet against it: it holds, it gives, and over his shoulder it goes."""
    pull, gives, back = ease(t, .05, .30), ease(t, .52, .70), ease(t, .82, 1)
    k = pull * (1 - back)
    shake = .012 * math.sin(t * 60) * pull * (1 - ease(t, .50, .54))
    hold = (.0, .86, WALL)
    hands = mix(mix(hold, (0, .88, WALL - .05), pull), (0, 1.46, -.02), gives)
    hands = mix(hands, hold, back)
    wide = .10 + .05 * gives * (1 - back)
    return hangs(seat=(shake, .46, -.02 - .13 * k + .04 * gives * (1 - back)), hips=(6 + 16 * k,), spine=(10 * k,), chest=(-4 + 12 * k + 10 * gives * (1 - back),), neck=(-4 * k,), head=(6 - 10 * k + 18 * gives * (1 - back), 0, shake * 200),
                 hand_L=add(hands, (-wide + shake, 0, 0)), hand_R=add(hands, (wide + shake, 0, 0)), foot_L=(-.17, .24, WALL - .10), foot_R=(.17, .28, WALL - .10))


def tacco(t):
    """On the top of it, his hands behind his back: a heel, brought down with all the calm in the world."""
    up, down = ease(t, .10, .44), ease(t, .48, .58)
    k = up * (1 - down)
    j = bump(t, .56, .72)
    return stands(seat=(-.05 * up * (1 - ease(t, .7, 1)), .53 - .03 * j, 0), hips=(4 * k,), chest=(4, 0, 2 * k), neck=(-6,), head=(-10 + 8 * j,),
                  hand_L=(-.05, .60, -.20), hand_R=(.05, .62, -.20), elbow_L=(-1, 0, -.5), elbow_R=(1, 0, -.5),
                  foot_R=(.11, SOLE + .30 * k, .14 * k), sole_R=(22 * k, -14), knee_R=(.2, .5, 1))


def salto(t):
    """Up, knees to his chest, and down on it with both feet."""
    crouch, air, land = bump(t, 0, .24), bump(t, .18, .72), bump(t, .70, .94)
    y = .62 * air
    tuck = .16 * air
    arms = ease(t, .16, .30) * (1 - ease(t, .66, .76))
    return stands(seat=(0, .53 - .14 * crouch - .18 * land + y, -.04 * (crouch + land)), hips=(-14 * crouch - 18 * land,), spine=(-10 * crouch - 12 * land,), chest=(6 * arms - 8 * land,), head=(4 - 10 * air + 10 * land,),
                  hand_L=mix((-.30, .56 - .1 * land, -.02), (-.40, 1.42 + y, .04), arms), hand_R=mix((.30, .56 - .1 * land, -.02), (.40, 1.42 + y, .04), arms),
                  foot_L=(-.12, SOLE + y + tuck, .06 * air), foot_R=(.12, SOLE + y + tuck, .06 * air), knee_L=(-.5, .4, 1), knee_R=(.5, .4, 1))


def sdoppia(t):
    """Struck: thrown off it with his arms wide, his head back, laughing; and there are two of him."""
    out, home = ease(t, 0, .22), ease(t, .66, 1)
    k = out * (1 - home)
    ha = math.sin(t * 7 * TAU) * k
    p = hangs()
    return hangs(seat=(0, .50 + .10 * k, -.02 - .22 * k), hips=(6 + 14 * k,), spine=(8 * k + 2 * ha,), chest=(-4 + 14 * k + 3 * ha,), neck=(2 + 10 * k,), head=(4 + 22 * k + 5 * ha, 0, 6 * ha),
                 hand_L=mix(p["hand_L"], (-.60, 1.24 + .05 * ha, -.12), k), hand_R=mix(p["hand_R"], (.60, 1.24 - .05 * ha, -.12), k),
                 foot_L=mix(TOE_L, (-.30, .20, .06), k), foot_R=mix(TOE_R, (.30, .28, .10), k))


def tutti(t):
    """The last, all together: both fists up behind his head, a breath, and down."""
    up, down = ease(t, 0, .50), ease(t, .78, .92)
    k = up * (1 - down)
    held = .008 * math.sin(t * 70) * k
    hands = mix(mix((0, 1.02, WALL - .06), (0, 1.52, -.16), up), (0, .92, WALL), down)
    return hangs(seat=(held, .50 + .05 * k - .03 * down, -.02 - .10 * k), hips=(6 + 12 * k - 10 * down,), spine=(8 * k - 8 * down,), chest=(-4 + 14 * k - 14 * down,), neck=(8 * k,), head=(4 + 12 * k - 8 * down,),
                 hand_L=add(hands, (-.05, 0, 0)), hand_R=add(hands, (.05, 0, 0)), elbow_L=(-1, .2, 0), elbow_R=(1, .2, 0))


# ---------------------------------------------------------------- and out of it
def stella(t):
    """A star of himself, over and over."""
    f = math.sin(t * 2 * TAU)
    p = stands(seat=(0, .55, 0), chest=(8,), neck=(6,), head=(12, 0, 6 * f), hand_L=(-.56, 1.24 + .04 * f, .04), hand_R=(.56, 1.24 - .04 * f, .04),
               elbow_L=(-.2, -1, 0), elbow_R=(.2, -1, 0), foot_L=(-.32, .16, .03 * f), foot_R=(.32, .16, -.03 * f), sole_L=(0, 30), sole_R=(0, -30))
    return turned(p, 0, 360 * t)


def atterra(t):
    """Down on his truck, deep, on one hand; up; he dusts a shoulder, sets his bow tie straight, and was never away."""
    down, rise = ease(t, 0, .07), ease(t, .20, .38)
    low = down * (1 - rise)
    dust = ease(t, .40, .46) * (1 - ease(t, .58, .64))
    pat = math.sin(t * 90) * dust
    bow = ease(t, .64, .70) * (1 - ease(t, .88, .96))
    twist = math.sin(t * 70) * bow
    right = mix(mix((.27, .52, .05), (.16, .06, .26), low), (-.18 + .03 * pat, 1.04 + .02 * pat, .15), dust)
    right = mix(right, (.035 + .012 * twist, .97, .17), bow)
    left = mix(mix((-.27, .52, .05), (-.52, .80, -.22), low), (-.035 + .012 * twist, .97, .17), bow)
    return stands(seat=(0, .53 - .27 * low, -.06 * low), hips=(-26 * low,), spine=(-18 * low,), chest=(4 - 12 * low, 0, 4 * dust), neck=(-4 * low + 4 * bow,), head=(4 - 8 * low, 24 * dust, 3 * twist),
                  hand_R=right, hand_L=left, elbow_R=(1, -.9, .1), elbow_L=(-1, -.5, -.1), foot_L=(-.15 - .04 * low, SOLE, .13 * low), foot_R=(.13 + .06 * low, SOLE, -.16 * low),
                  knee_L=(-.5, .4, 1), knee_R=(.6, .3, 1))


CLIPS = (("noc_tetto", 2.0, tetto, 16, True), ("noc_palla", .5, palla, 16, False), ("noc_ariete", .4, ariete, 6, True),
         ("noc_bussa", 2.0, bussa, 50, True), ("noc_pugni", .6, pugni, 18, True), ("noc_testata", .9, testata, 26, True),
         ("noc_strappa", 1.2, strappa, 36, True), ("noc_tacco", 1.0, tacco, 24, True), ("noc_salto", 1.0, salto, 28, True),
         ("noc_sdoppia", .7, sdoppia, 28, False), ("noc_tutti", 1.0, tutti, 30, False), ("noc_stella", .6, stella, 16, False),
         ("noc_atterra", 2.4, atterra, 90, False))
# Where in the clip it lands, 0..1.
HITS = {"noc_bussa": .16, "noc_pugni": .23, "noc_testata": .60, "noc_strappa": .58, "noc_tacco": .58, "noc_salto": .72, "noc_tutti": .92}


def bare(source, target):
    """His skeleton alone, and a crumb of him for there to be a skin."""
    with open(source) as f:
        doc = json.load(f)
    skin = doc["skins"][0]
    a = doc["accessors"][skin["inverseBindMatrices"]]
    v = doc["bufferViews"][a["bufferView"]]
    size = 64 * a["count"]
    with open(os.path.join(os.path.dirname(source), doc["buffers"][v["buffer"]]["uri"]), "rb") as f:
        f.seek(v.get("byteOffset", 0) + a.get("byteOffset", 0))
        binds = f.read(size)
    hips = skin["joints"].index(next(i for i, n in enumerate(doc["nodes"]) if n.get("name") == "hips"))
    parts = ((binds, {**a, "byteOffset": 0}), (struct.pack("<9f", 0, .5, 0, .001, .5, 0, 0, .501, 0), {"componentType": 5126, "count": 3, "type": "VEC3", "min": [0, .5, 0], "max": [.001, .501, 0]}),
             (struct.pack("<9f", *((0, 0, 1) * 3)), {"componentType": 5126, "count": 3, "type": "VEC3"}),
             (bytes((hips, 0, 0, 0) * 3), {"componentType": 5121, "count": 3, "type": "VEC4"}),
             (struct.pack("<12f", *((1, 0, 0, 0) * 3)), {"componentType": 5126, "count": 3, "type": "VEC4"}),
             (struct.pack("<4H", 0, 1, 2, 0), {"componentType": 5123, "count": 3, "type": "SCALAR"}))
    data, views, accessors = bytearray(), [], []
    for raw, said in parts:
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw)})
        accessors.append({**said, "bufferView": len(views) - 1})
        data.extend(raw)
    nodes = [{k: x for k, x in n.items() if k != "extras"} for n in doc["nodes"]]
    out = {"asset": {"version": "2.0", "generator": "tools/make_nocciolo_clips.py"}, "scene": 0, "nodes": nodes, "animations": [],
           "scenes": [next(s for s in doc["scenes"] if s.get("nodes"))],
           "meshes": [{"name": "briciola", "primitives": [{"attributes": {"POSITION": 1, "NORMAL": 2, "JOINTS_0": 3, "WEIGHTS_0": 4}, "indices": 5}]}],
           "skins": [{**skin, "inverseBindMatrices": 0}], "accessors": accessors, "bufferViews": views,
           "buffers": [{"uri": os.path.basename(target)[:-5] + ".bin", "byteLength": len(data)}]}
    with open(target[:-5] + ".bin", "wb") as f:
        f.write(data)
    with open(target, "w") as f:
        json.dump(out, f)


def main():
    path = f"{SOGLIA}/nocciolo_tobia.gltf"
    bare(f"{SOGLIA}/tobia.gltf", path)
    m = Body(path)
    m.touched.add(0)
    for one in CLIPS:
        m.write(*one)
    m.save()
    print("nocciolo_tobia", len(m.bins[0]))


if __name__ == "__main__":
    main()
