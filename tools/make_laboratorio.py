#!/usr/bin/env python3
"""What moves in the engineer's laboratory (games/laboratorio), in cubes: Dado, the helper, whole and in pieces; the Scarti,
the small ones l'Ospite sheds; and what its big tentacles, its eye in the wall, its jaws and its golden core are put
together from (tentacoli.luau).

    tools/make_laboratorio.py [NAME ...]    (needs Python and PIL; all of them without a name)

Drawn as creature_cubes.py says: x to its right, y ahead, z up, the origin between the feet. A body here has a few joints
of its own (JOINTS) and its clips are written below, turns in degrees about its own x (forward and back), y and z."""
import json
import math
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import make_veicoli as V  # noqa: E402
from species_cubes import noise  # noqa: E402

V.OUT = os.path.join(os.path.dirname(HERE), "games", "laboratorio", "mods", "laboratorio")
V.COLOURS = {"ivory": "e9e2cf", "ivory_dark": "c9bfa6", "ivory_light": "f7f2e4", "pip": "23262e", "eye": "7fe9ff", "eye_soft": "3aa7c4", "teal": "2e7a80",
             "teal_dark": "1f565b", "teal_light": "55a8ac", "steel": "8f969d", "steel_dark": "565c64", "steel_light": "bcc3c9", "rubber": "2a2c31",
             "rubber_light": "43464d", "brass": "b0823e", "brass_dark": "7c5a28", "brass_light": "dcb066", "lamp": "ffd27a", "patch": "a8623c", "patch_dark": "7d4527",
             "red": "b8412f", "wire": "c98a3a", "void": "2b1a3d", "void_dark": "1b1027", "void_light": "432a5f", "void_top": "5a3a7c", "violet": "7a35c8",
             "violet_dark": "4d1f86", "violet_light": "c58cff", "vein": "9b4dff", "sucker": "8a46e6", "white": "ece4f8", "iris": "d45cff", "iris_ring": "ff9be6",
             "pupil": "09060d", "gum": "5a1660", "gap": "12061c", "tooth": "e8dcbc", "tooth_dark": "b3a584", "gold": "ffc23a", "gold_light": "fff0a8",
             "gold_dark": "d98a1c", "tape": "3a3430", "tape_light": "6a6058", "rust": "8a4a28", "rust_dark": "54301f", "rust_light": "b3683a", "iron": "5d5650", "iron_dark": "3f3a37",
             "iron_light": "7a7068", "warn": "b48a32", "warn_dark": "7d5f27", "warn_light": "cfa648", "soot": "2c2523", "hemp": "e07a26", "hemp_dark": "a8521a", "hemp_light": "f59a45",
             # the pieces of worlds along the road out
             "earth": "5a4030", "earth_dark": "3c2a20", "earth_light": "755642", "turf": "4c7a35", "turf_dark": "36592a", "turf_light": "679a48",
             "dead": "4a5240", "dead_dark": "343b2f", "dead_light": "616b52", "tomb": "8a8d92", "tomb_dark": "5c6066", "tomb_light": "b0b4b8",
             "sand": "b5663c", "sand_dark": "8a4627", "sand_light": "d6905c", "road": "3a3836", "road_dark": "2c2a29", "road_light": "4c4a47",
             "basalt": "2b2426", "basalt_dark": "1b1618", "basalt_light": "40363a", "lava": "ff7a1e", "lava_hot": "ffc648", "marble": "d9d4c4",
             "marble_dark": "b2ab98", "marble_light": "f2eee2", "wall": "d8c3a0", "wall_dark": "b69c78", "wall_light": "ecdcc0", "tile": "a8452f",
             "tile_dark": "7e3122", "tile_light": "c96447", "trunk": "5e4128", "trunk_dark": "432d1c", "trunk_light": "7a5838", "leaf": "3f8a3a",
             "leaf_dark": "2c662a", "leaf_light": "5fae50", "water": "3f8fd0", "window": "ffcf70"}
V.GLOW = ("eye", "lamp", "violet_light", "vein", "iris", "iris_ring", "sucker", "gold", "gold_light", "gold_dark", "lava", "lava_hot", "water", "window")



# --------------------------------------------------------------- Dado: a die on a square body, .03 to a cube, 1.3 m high
HEAD, CHEST = 26, 11                     # where they begin, up


def paint(name, share=.12):
    def colour(i, j, k):
        n = noise(i, j, k)
        return name + "_dark" if n < share else name + "_light" if n > .9 else name
    return colour


def pips(f, bone, face, at, where):
    """The dots of a die on one side: `face` puts (u, v) on it."""
    for u, v in where:
        for a in range(3):
            for b in range(3):
                f.put(bone, at, face(u + a, v + b))


def testa(f, bone="a", up=0):
    lo, hi = -9, 9
    f.box(bone, paint("ivory"), (lo, hi), (lo, hi), (up, up + 18))
    f.rounded({"ivory", "ivory_dark", "ivory_light"}, 3)
    m, a, b = -2, -7, 4                                     # middle, one side, the other
    ks = {m: up + 7, a: up + 2, b: up + 13}
    pips(f, bone, lambda u, v: (hi - 1, u, v), "pip", [(p, ks[q]) for p in (a, b) for q in (a, b)] + [(m, ks[m])])
    pips(f, bone, lambda u, v: (lo, u, v), "pip", [(a, ks[a]), (b, ks[b])])
    pips(f, bone, lambda u, v: (u, lo, v), "pip", [(p, ks[q]) for p in (a, b) for q in (a, b)])
    pips(f, bone, lambda u, v: (u, v, up + 17), "pip", [(p, q) for p in (a, b) for q in (a, m, b)])
    # The face: three on a slant, two of them his eyes and the third, low, what he speaks from.
    for u in (-7, 3):
        for n in range(4):
            for k in range(4):
                f.put(bone, "eye" if 0 < n < 3 or 0 < k < 3 else "eye_soft", (u + n, hi - 1, up + 9 + k))
    f.box(bone, "pip", (-2, 2), (hi - 1, hi), (up + 3, up + 5))
    f.box(bone, "patch", (4, 8), (hi - 1, hi), (up + 1, up + 4))
    f.box(bone, "steel_light", (4, 5), (hi, hi + 1), (up + 1, up + 2))


def antenna(f, bone="a", x=0, up=0):
    f.box(bone, "steel_dark", (x - 2, x + 2), (-2, 2), (up, up + 2))
    f.box(bone, "steel_light", (x - 1, x + 1), (-1, 1), (up + 2, up + 9))
    f.ball(bone, "lamp", (x, 0, up + 11), (2.2, 2.2, 2.2))


def busto(f, bone="a", up=0):
    f.box(bone, paint("teal"), (-8, 8), (-6, 6), (up, up + 14))
    f.rounded({"teal", "teal_dark", "teal_light"}, 3)
    f.box(bone, "steel_dark", (-5, 5), (6, 7), (up + 3, up + 11))
    f.box(bone, "steel", (-4, 4), (6, 8), (up + 4, up + 10))
    for n, c in enumerate(("lamp", "brass", "brass_dark")):
        f.box(bone, c, (-3 + n * 2, -1 + n * 2), (8, 9), (up + 7, up + 9))
    f.box(bone, "steel_dark", (-3, 3), (-3, 3), (up + 14, up + 16))
    f.box(bone, paint("brass"), (-5, 5), (-10, -6), (up + 2, up + 12))              # his battery, on his back
    f.box(bone, "wire", (-1, 1), (-9, -7), (up + 12, up + 14))


def braccio(f, bone="a", x=0, top=0):
    f.ball(bone, "steel_dark", (x, 0, top - 2), (2.6, 2.6, 2.6))
    f.box(bone, "rubber", (x - 1, x + 1), (-1, 1), (top - 9, top - 3))
    f.box(bone, paint("ivory"), (x - 2, x + 2), (-2, 2), (top - 14, top - 8))
    for s in (-2, 1):
        f.box(bone, "steel", (x + s, x + s + 1), (-2, 2), (top - 17, top - 14))


def gamba(f, bone="a", x=0, top=11):
    f.box(bone, "steel_dark", (x - 2, x + 2), (-2, 2), (top - 3, top))
    f.box(bone, "rubber", (x - 1, x + 1), (-1, 1), (top - 8, top - 3))
    f.box(bone, paint("ivory"), (x - 3, x + 3), (-4, 5), (top - 11, top - 8))
    f.box(bone, "rubber_light", (x - 3, x + 3), (4, 5), (top - 11, top - 10))


def dado(f):
    testa(f, "head", HEAD)
    antenna(f, "head", 5, HEAD + 18)
    busto(f, "body", CHEST)
    for s, e in ((1, "R"), (-1, "L")):
        braccio(f, "arm_" + e, s * 11, CHEST + 13)
        gamba(f, "leg_" + e, s * 4, CHEST)


def cannone(f, bone="a", x=0, top=0):
    """The welding arm, over a forearm: it points where the hand does, its sight on what is up when the arm is raised."""
    f.box(bone, paint("steel"), (x - 4, x + 4), (-4, 4), (top - 17, top - 7))
    f.rounded({"steel", "steel_dark", "steel_light"}, 2)
    f.box(bone, "brass", (x - 4, x + 4), (-4, 4), (top - 9, top - 8))
    f.box(bone, "rubber", (x - 3, x + 3), (-3, 3), (top - 20, top - 17))
    f.box(bone, "steel_dark", (x - 2, x + 2), (-2, 2), (top - 23, top - 20))
    f.box(bone, "eye", (x - 1, x + 1), (-1, 1), (top - 24, top - 22))
    for s in (-5, 4):
        f.box(bone, "eye", (x + s, x + s + 1), (-1, 1), (top - 15, top - 10))
    f.box(bone, "pip", (x - 1, x + 1), (4, 7), (top - 14, top - 9))
    f.box(bone, "eye", (x - 1, x + 1), (5, 7), (top - 15, top - 14))


def armato(f):
    dado(f)
    cannone(f, "arm_L", -11, CHEST + 13)


def corpo_armato(f):
    corpo(f)
    g = type(f)(V.COLOURS, (), V.GLOW)
    cannone(g, "a", 0, 14)
    f.bones["a"].update({(-20 + j, -5 + k - 2, i + 4): c for (i, j, k), c in g.bones["a"].items()})


def canna(f):
    f.box("a", paint("steel"), (-4, 4), (-4, 4), (6, 14))
    f.rounded({"steel", "steel_dark", "steel_light"}, 2)
    f.box("a", "rubber", (-3, 3), (-3, 3), (14, 17))
    f.box("a", "steel_dark", (-2, 2), (-2, 2), (17, 21))
    f.box("a", "brass", (-5, 5), (-5, 5), (4, 6))


def cella(f):
    f.box("a", "steel_dark", (-4, 4), (-4, 4), (2, 5))
    f.box("a", "eye", (-3, 3), (-3, 3), (5, 13))
    for x in (-4, 3):
        for y in (-4, 3):
            f.box("a", "steel_light", (x, x + 1), (y, y + 1), (5, 13))
    f.box("a", "steel_dark", (-4, 4), (-4, 4), (13, 16))
    f.box("a", "brass_light", (-1, 1), (-1, 1), (16, 18))


def mirino(f, bone="a", up=4):
    f.box(bone, "pip", (-3, 3), (-5, 5), (up, up + 6))
    f.box(bone, "brass", (-4, 4), (4, 6), (up - 1, up + 7))
    f.box(bone, "eye", (-2, 2), (5, 7), (up + 1, up + 5))
    f.box(bone, "red", (-1, 1), (-3, -1), (up + 6, up + 7))


def spazzino(f, sight=False):
    """What sweeps the workshop: a low drum on wheels, two lamps for eyes, a brush in front that turns."""
    for i in range(-10, 10):
        for j in range(-10, 10):
            d = math.hypot(i + .5, j + .5)
            for k in range(3, 10):
                if d < (10 if k < 8 else 8.5):
                    f.put("body", "brass" if k == 5 and d > 9 else paint("ivory") if k > 5 else "steel_dark", (i, j, k))
    for x in (-5, 3):
        f.box("body", "pip", (x - 1, x + 3), (9, 10), (6, 9))
        f.box("body", "eye", (x, x + 2), (10, 11), (6, 9))
    for x in (-9, 7):
        for y in (-6, 3):
            f.box("body", "rubber", (x, x + 2), (y, y + 4), (0, 4))
    f.box("body", "steel_light", (-7, -6), (-7, -6), (10, 18))
    f.box("body", "lamp", (-8, -5), (-8, -5), (18, 20))
    for n in range(8):
        a = n / 8 * 2 * math.pi
        f.limb("brush", "wire" if n % 2 else "patch", (0, 13, 2), (6 * math.cos(a), 13 + 6 * math.sin(a), 1), .8, .8)
    if sight:
        mirino(f, "body", 11)


def corpo(f):
    """What is left on the floor when he goes to pieces: the trunk on its back, a leg here, an arm there."""
    busto(f)
    f.bones["a"] = {(i, k - 7, -j + 6): c for (i, j, k), c in f.bones["a"].items()}
    lay = {}
    for x, y, make in ((13, 4, braccio), (-15, -5, braccio), (6, -14, gamba), (-7, 13, gamba)):
        g = type(f)(V.COLOURS, (), V.GLOW)
        make(g, "a", 0, 14)
        for (i, j, k), c in g.bones["a"].items():
            lay[(x + (k - 7 if x > 0 else j), y + (j if x > 0 else k - 7), i + 3)] = c
    f.bones["a"].update(lay)


def batteria(f):
    f.box("a", paint("brass"), (-5, 5), (-3, 3), (0, 11))
    f.box("a", "steel_dark", (-6, 6), (-4, 4), (3, 5))
    f.box("a", "lamp", (-2, 2), (3, 4), (6, 9))
    for x in (-3, 1):
        f.box("a", "steel_light", (x, x + 2), (-1, 1), (11, 13))


# ------------------------------------------------------------- the Scarti: dogs of cubes that are not all there
def scarto(f, share=1.0):
    def bit(i, j, k):
        return noise(i // 3, j // 3, k // 3 + 5) < share

    def skin(i, j, k):
        n = noise(i // 2, j // 2, k // 2)
        return "vein" if abs(math.sin(i * .5 + k * .35)) < .08 and n < .8 else "void_dark" if n < .25 else "void_top" if k > 17 and n > .5 else "void_light" if n > .8 else "void"
    f.ball("body", skin, (0, -4, 15), (6.5, 12, 6), power=2.6)
    f.ball("body", skin, (0, 6, 17), (7.5, 7, 7), power=2.6)
    for y in range(-13, 10, 4):                                                 # a ridge, each block apart from the next
        f.box("body", "violet", (-1, 1), (y, y + 2), (21 + (y > 0), 25 + (y > 0)))
    f.box("head", skin, (-5, 5), (10, 20), (15, 23))
    f.box("head", "gap", (-4, 4), (14, 20), (14, 16))
    for x in (-4, -1, 2):
        f.box("head", "tooth", (x, x + 1), (18, 20), (12, 15))
    f.ball("head", "iris", (0, 20, 20), (2.4, 1.6, 2.4))                        # one eye, in the middle
    f.box("head", "pupil", (0, 1), (21, 22), (19, 21))
    f.box("jaw", skin, (-4, 4), (11, 19), (9, 12))
    for x in (-3, 0, 2):
        f.box("jaw", "tooth", (x, x + 1), (17, 19), (12, 14))
    for e, x, y in (("leg_FR", 5, 6), ("leg_FL", -6, 6), ("leg_BR", 5, -11), ("leg_BL", -6, -11)):
        f.box(e, skin, (x - 1, x + 2), (y - 1, y + 3), (5, 14))
        f.box(e, "violet_dark", (x - 1, x + 2), (y, y + 4), (0, 3))             # and nothing between shin and foot
        f.box(e, "violet_light", (x, x + 1), (y + 1, y + 2), (3, 5))
    f.limb("tail", skin, (0, -15, 17), (0, -24, 23), 2, 1)
    f.box("tail", "violet_light", (-1, 1), (-28, -26), (24, 26))
    if share < 1:
        for b in list(f.bones):
            f.cut(b, lambda i, j, k: not bit(i, j, k))


# --------------------------------------------------------- what l'Ospite is put together from, here
def segmento(f):
    """A link of a great tentacle: along y, one long; suckers under."""
    def skin(i, j, k):
        n = noise(i // 2, j // 2, k // 2)
        return "sucker" if k < -4 and j % 4 < 2 and (i // 2) % 2 == 0 else "void_dark" if n < .24 else "void_top" if k > 4 and n > .55 else "void_light" if n > .82 else "void"
    for j in range(-9, 9):
        r = 7.4 if j % 6 < 4 else 6.6
        for i in range(-8, 8):
            for k in range(-8, 8):
                if abs((i + .5) / r) ** 2.8 + abs((k + .5) / r) ** 2.8 <= 1:
                    f.put("a", skin, (i, j, k))
    f.box("a", "vein", (-1, 1), (-7, -1), (7, 8))
    f.box("a", "violet_light", (-1, 1), (4, 7), (7, 10))


def punta(f):
    f.limb("a", lambda i, j, k: "void_dark" if noise(i, j, k) < .3 else "void", (0, -9, 0), (0, 3, 0), 6.5, 4)
    f.limb("a", lambda i, j, k: "violet_light" if j > 14 else "violet", (0, 3, 0), (0, 20, 0), 3.6, .8)
    for s in (-1, 1):
        f.limb("a", "violet_dark", (s * 4, 0, 0), (s * 7, 10, 2), 2, .8)


def occhio(f):
    """Looking along y."""
    f.ball("a", "white", (0, 0, 0), (14, 14, 14))
    for (i, j, k) in list(f.bones["a"]):
        d = math.hypot(i + .5, k + .5)
        if j > 0 and d < 9:
            f.put("a", "pupil" if abs(i + .5) < 1.5 + .5 * max(0, 5 - abs(k + .5)) and abs(k + .5) < 7 else "iris" if d < 7 else "iris_ring", (i, j, k))
        elif noise(i, j, k) < .06:
            f.put("a", "vein", (i, j, k))


def palpebra(f):
    """Half of what shuts over the eye: the upper; the other is this one upside down."""
    f.ball("a", lambda i, j, k: "void_dark" if noise(i // 2, j // 2, k // 2) < .3 else "void_light" if noise(i, j, k) > .85 else "void",
           (0, 0, 0), (17, 17, 17), where=lambda i, j, k: k >= 0 and math.dist((i + .5, j + .5, k + .5), (0, 0, 0)) > 14.6)
    f.over(("a",), "violet", lambda i, j, k: k == 0)


def fauci(f):
    """Half a mouth, the upper: it opens along y."""
    f.ball("a", lambda i, j, k: "void_dark" if noise(i // 2, j // 2, k // 2) < .3 else "void_top" if noise(i, j, k) > .88 else "void", (0, 0, 0), (18, 24, 12),
           power=2.4, where=lambda i, j, k: k >= 0)
    f.cut("a", lambda i, j, k: k < 6 and abs(i + .5) < 14 and j > -16)
    f.dye(("a",), "gum", lambda i, j, k: k <= 7 and abs(i + .5) < 15 and j > -17)
    for n in range(-7, 8):
        a = n * .2
        f.tuft("tooth", (15 * math.sin(a), 3 + 17 * math.cos(a), 5), (0, 0, -1), 9 if n % 2 else 6, 3.4, "a", tip="tooth_dark", curl=0)


def nocciolo(f):
    """The golden core: one cube, turning, in a broken shell of others."""
    f.box("a", lambda i, j, k: "gold_light" if noise(i, j, k) > .6 else "gold", (-5, 5), (-5, 5), (-5, 5))
    for i in (-8, 5):
        for j in (-8, 5):
            for k in (-8, 5):
                f.box("a", "gold_dark", (i, i + 3), (j, j + 3), (k, k + 3))


def bobina(f):
    for a in range(-9, 9):
        for b in range(-9, 9):
            d = math.hypot(a + .5, b + .5)
            if d < 9 and not (3.4 < d < 7.4 and int((math.atan2(b + .5, a + .5) + math.pi) / (2 * math.pi) * 6) % 2):
                f.box("a", "tape" if d > 7.2 else "steel_light" if d < 3.4 else "steel", (a, a + 1), (b, b + 1), (0, 3))


# ------------------------------------------------------------- the engineer's station: ahead is towards who sits at it
def keys(f, xs, y, z, colour, every=3):
    """A row of keys, two cubes wide each."""
    for x in range(xs[0], xs[1] - 1, every):
        f.box("a", colour, (x, x + 2), (y, y + 2), (z, z + 1))


def consolle(f):
    """The desk, 8.2 m of it: drawers below, a sloping board of switches at the back, two small screens, a keyboard."""
    w = 82
    f.box("a", "steel_dark", (-w, w), (-11, 11), (0, 2))
    for x in range(-w, w, 41):
        f.box("a", "steel", (x + 1, x + 40), (-10, 10), (2, 19))
        for k in (3, 11):
            f.box("a", "steel_light", (x + 4, x + 37), (10, 11), (k, k + 7))
            f.box("a", "steel_dark", (x + 17, x + 24), (11, 12), (k + 4, k + 5))
    f.box("a", "patch_dark", (-w, w), (-11, 14), (19, 21))
    f.box("a", "patch", (-w + 1, w - 1), (-10, 13), (21, 22))
    # The board: three steps up, away from the chair.
    for n in range(3):
        f.box("a", "ivory_dark", (-w + 2, w - 2), (-10, -1 - 3 * n), (22 + 2 * n, 24 + 2 * n))
    for x in range(-w + 5, w - 8, 9):
        lit = noise(x, 1, 2)
        f.box("a", "teal", (x, x + 2), (-4, -2), (24, 25))
        f.box("a", "red" if lit < .3 else "pip", (x + 4, x + 6), (-4, -2), (24, 25))
        f.box("a", "lamp" if lit > .55 else "brass_dark", (x, x + 2), (-7, -5), (26, 27))
        f.box("a", "eye" if lit < .2 else "steel_dark", (x + 4, x + 6), (-7, -5), (26, 27))
        f.box("a", "steel_light", (x + 2, x + 3), (-10, -8), (28, 31))
    # Two screens on feet, their glass dark: what is on them is drawn live.
    for x in (-46, 46):
        f.box("a", "ivory_dark", (x - 6, x + 6), (-9, 1), (28, 30))
        f.box("a", "ivory", (x - 13, x + 13), (-9, 3), (30, 50))
        f.box("a", "ivory_dark", (x - 9, x + 9), (-13, -9), (33, 47))
        f.box("a", "pip", (x - 11, x + 11), (3, 4), (33, 48))
        f.box("a", "red", (x + 9, x + 11), (3, 4), (31, 32))
    # The keyboard, in the middle, and what is lying about.
    f.box("a", "ivory_dark", (-20, 20), (3, 12), (22, 23))
    for n, y in enumerate((4, 7, 10)):
        keys(f, (-18, 18), y - (n == 2), 23, "ivory_light" if n else "teal_light")
    f.box("a", "red", (15, 18), (9, 11), (23, 24))
    f.box("a", "teal", (28, 32), (6, 10), (22, 27))                # a mug, what was in it dry by now
    f.box("a", "patch_dark", (29, 31), (7, 9), (26, 27))
    f.box("a", "teal", (32, 34), (7, 9), (23, 26))
    f.box("a", "ivory_light", (-38, -27), (2, 11), (22, 23))       # sheets, one over the other
    f.box("a", "ivory", (-36, -26), (4, 13), (23, 24))
    for y in (6, 8, 10):
        f.box("a", "steel", (-34, -29), (y, y + 1), (24, 25))
    f.limb("a", "brass", (66, 2, 22), (66, 2, 40), 1.2)             # the lamp
    f.limb("a", "brass", (66, 2, 40), (60, 9, 46), 1.2)
    f.box("a", "teal_dark", (55, 64), (6, 14), (43, 47))
    f.box("a", "lamp", (56, 63), (7, 13), (42, 43))


def armadio(f):
    """A cabinet of the computer, 2 m wide: four fit under the screen."""
    f.box("a", "steel_dark", (-20, 20), (-10, 10), (0, 2))
    f.box("a", "steel", (-20, 20), (-10, 10), (2, 41))
    for x in (-19, 1):
        f.box("a", "teal", (x, x + 18), (10, 11), (4, 20))
        for k in range(6, 19, 2):
            f.box("a", "teal_dark", (x + 2, x + 16), (11, 12), (k, k + 1))
        f.box("a", "pip", (x, x + 18), (10, 11), (22, 39))
        for k in (26, 31, 36):
            f.box("a", "steel_dark", (x, x + 18), (11, 12), (k, k + 1))


def registratore(f):
    """The recorder: a cabinet 2.1 m tall, its two reels put on it apart, for they turn."""
    f.box("a", "steel_dark", (-21, 21), (-21, 20), (0, 3))
    f.box("a", "ivory", (-21, 21), (-21, 20), (3, 84))
    f.box("a", "teal", (-19, 19), (20, 21), (5, 30))
    for k in range(8, 28, 3):
        f.box("a", "teal_dark", (-16, 16), (21, 22), (k, k + 1))
    f.box("a", "pip", (-19, 19), (20, 21), (33, 82))
    f.box("a", "steel", (-18, 18), (21, 22), (34, 45))              # the heads and the keys under the reels
    f.box("a", "steel_light", (-6, 6), (22, 24), (40, 45))
    f.box("a", "tape", (-17, 17), (22, 23), (46, 47))
    for x, c in ((-15, "red"), (-10, "ivory"), (-5, "ivory"), (0, "ivory"), (5, "ivory"), (10, "lamp")):
        f.box("a", c, (x, x + 4), (22, 24), (35, 38))
    for x in (-15, 9):
        f.box("a", "lamp", (x, x + 6), (22, 23), (40, 44))          # two dials
        f.box("a", "red", (x + 3, x + 4), (23, 24), (40, 43))
    f.box("a", "steel_light", (-21, 21), (-21, 20), (84, 86))


def rullo(f):
    """One reel, on edge, turning about what is ahead of it."""
    for a in range(-10, 10):
        for b in range(-10, 10):
            d = math.hypot(a + .5, b + .5)
            if d >= 10:
                continue
            hole = 3.6 < d < 8.4 and int((math.atan2(b + .5, a + .5) + math.pi) / (2 * math.pi) * 6) % 2
            f.box("a", "tape" if d < 7.4 else "tape_light", (a, a + 1), (0, 1), (b, b + 1))
            if not hole:
                f.box("a", "brass" if d < 2 else "steel_light", (a, a + 1), (1, 2), (b, b + 1))


def megaschermo(f):
    """The frame of the big screen, 9.6 m by 5.6, its middle at 0; the glass is dark, what is on it is drawn live."""
    w, h = 96, 56
    f.box("a", "pip", (-w, w), (0, 2), (-h, h))
    for a, b, c, d in ((-w, w, h - 4, h), (-w, w, -h, -h + 6), (-w, -w + 4, -h, h), (w - 4, w, -h, h)):
        f.box("a", "steel", (a, b), (0, 5), (c, d))
    for x in range(-w + 6, w - 6, 23):
        f.box("a", "steel_dark", (x, x + 3), (5, 6), (-h + 2, -h + 4))
    f.box("a", "eye", (w - 12, w - 9), (5, 6), (-h + 2, -h + 4))
    f.box("a", "red", (w - 18, w - 15), (5, 6), (-h + 2, -h + 4))
    for x in (-60, 60):
        f.box("a", "steel_dark", (x - 5, x + 5), (0, 4), (h, h + 8))


# name: (what makes it, metres to a cube, its joints)
DADO = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, CHEST)), "head": ("body", (0, 0, HEAD)), "arm_L": ("body", (-11, 0, CHEST + 11)),
        "arm_R": ("body", (11, 0, CHEST + 11)), "leg_L": ("root", (-4, 0, CHEST)), "leg_R": ("root", (4, 0, CHEST))}
SPAZZINO = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, 4)), "brush": ("body", (0, 13, 2))}
SCARTO = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, 13)), "head": ("body", (0, 10, 18)), "jaw": ("head", (0, 11, 12)), "tail": ("body", (0, -14, 17)),
          "leg_FR": ("body", (5, 7, 13)), "leg_FL": ("body", (-6, 7, 13)), "leg_BR": ("body", (5, -10, 13)), "leg_BL": ("body", (-6, -10, 13))}


def quat(turn):
    """Degrees about x (its front going down is minus), then up, then along: ahead is the model's -z."""
    out = (0, 0, 0, 1)
    for deg, axis in zip((turn + (0, 0, 0))[:3], ((1, 0, 0), (0, 1, 0), (0, 0, 1))):
        s, c = math.sin(math.radians(deg) / 2), math.cos(math.radians(deg) / 2)
        x, y, z, w = *(a * s for a in axis), c
        a, b, d, e = out
        out = (e * x + a * w + b * z - d * y, e * y - a * z + b * w + d * x, e * z + a * y - b * x + d * w, e * w - a * x - b * y - d * z)
    return out


def walk(n, wide, arms):
    s = math.sin(n / 8 * 2 * math.pi)
    return {"leg_R": (wide * s,), "leg_L": (-wide * s,), "arm_R": (-arms * s,), "arm_L": (arms * s,), "body": (0, 5 * s), "up": abs(math.cos(n / 8 * 2 * math.pi)) * .04}


def lope(n, wide):
    a = n / 8 * 2 * math.pi
    s, c = math.sin(a), math.sin(a + 1.2)
    return {"leg_FR": (wide * s,), "leg_FL": (wide * c,), "leg_BR": (-wide * c,), "leg_BL": (-wide * s,), "body": (6 * s,), "head": (-8 * s,), "tail": (0, 18 * c), "up": .05 * (1 + s)}


def even(long, poses):
    return [(long * n / (len(poses) - 1), p) for n, p in enumerate(poses)]


WORK = {"arm_R": (82, 0, 10), "arm_L": (74, 0, -10), "body": (-14,), "head": (-16,)}
CLIPS = {
    "dado": {
        "idle": even(2.4, [{}, {"body": (0, 0, 0), "head": (0, 9), "up": .015}, {"head": (0, 9, 4)}, {"head": (0, -8), "up": .015}, {}]),
        "walk": even(.62, [walk(n, 34, 26) for n in range(9)]),
        "run": even(.42, [walk(n, 48, 40) for n in range(9)]),
        "talk": even(1.2, [{"arm_R": (24, 0, 8)}, {"arm_R": (58, 0, 14), "head": (4, 6)}, {"arm_R": (30, 0, 8), "arm_L": (36, 0, -10), "head": (-3, -5)}, {"arm_R": (24, 0, 8)}]),
        "ripara": even(.5, [WORK, {**WORK, "arm_R": (62, 0, 6), "head": (-20, 8)}, WORK]),
        # The arm of the machine that is broken: held up with both hands, shaking.
        "regge": even(.24, [{"arm_R": (168, 0, 8), "arm_L": (168, 0, -8), "head": (24,), "body": (4, 0, 1), "leg_R": (-8,), "leg_L": (10,)},
                            {"arm_R": (164, 0, 10), "arm_L": (172, 0, -6), "head": (24, 2), "body": (4, 0, -1.5), "leg_R": (-8,), "leg_L": (10,), "up": -.012},
                            {"arm_R": (168, 0, 8), "arm_L": (168, 0, -8), "head": (24,), "body": (4, 0, 1), "leg_R": (-8,), "leg_L": (10,)}]),
        "lampada": even(1.6, [{"arm_R": (92, 0, 0), "head": (0, 14), "body": (0, 8)}, {"arm_R": (96, 0, 4), "head": (0, -14), "body": (0, -8)}, {"arm_R": (92, 0, 0), "head": (0, 14), "body": (0, 8)}]),
        "lancia": even(.7, [{}, {"arm_R": (-70, 0, 10), "body": (8, -24)}, {"arm_R": (130, 0, 0), "body": (-16, 22)}, {}]),
        "paura": even(.5, [{"arm_R": (140, 0, -26), "arm_L": (140, 0, 26), "head": (-18, 4), "up": -.05, "leg_R": (16,), "leg_L": (-16,)},
                           {"arm_R": (144, 0, -22), "arm_L": (136, 0, 30), "head": (-18, -4), "up": -.05, "leg_R": (16,), "leg_L": (-16,)},
                           {"arm_R": (140, 0, -26), "arm_L": (140, 0, 26), "head": (-18, 4), "up": -.05, "leg_R": (16,), "leg_L": (-16,)}]),
        "saluta": even(.9, [{"arm_R": (160, 0, 10)}, {"arm_R": (160, 0, 40), "head": (0, 0, 8)}, {"arm_R": (160, 0, 10)}]),
        "seduto": even(2.2, [{"leg_R": (88,), "leg_L": (88,), "up": -.27}, {"leg_R": (92,), "leg_L": (84,), "up": -.27, "head": (-6, 10)}, {"leg_R": (88,), "leg_L": (88,), "up": -.27}]),
        "death": even(.6, [{}, {"body": (-30, 0, 14), "head": (-40,)}, {"body": (-86,), "head": (-20, 40), "up": -.25}]),
    },
    "scarto": {
        "idle": even(1.2, [{}, {"head": (6, 10), "tail": (0, 20), "up": .02}, {"head": (-4, -10), "tail": (0, -20)}, {}]),
        "walk": even(.5, [lope(n, 30) for n in range(9)]),
        "run": even(.34, [lope(n, 46) for n in range(9)]),
        # Low, the mouth open, shaking: it is about to jump.
        "punta": even(.24, [{"body": (-12,), "head": (20,), "jaw": (-30,), "leg_FR": (34,), "leg_FL": (34,), "leg_BR": (-20,), "leg_BL": (-20,), "up": -.10, "tail": (30, 14)},
                            {"body": (-12, 3), "head": (22,), "jaw": (-36,), "leg_FR": (34,), "leg_FL": (34,), "leg_BR": (-20,), "leg_BL": (-20,), "up": -.12, "tail": (30, -14)},
                            {"body": (-12,), "head": (20,), "jaw": (-30,), "leg_FR": (34,), "leg_FL": (34,), "leg_BR": (-20,), "leg_BL": (-20,), "up": -.10, "tail": (30, 14)}]),
        "salto": even(.6, [{"body": (16,), "jaw": (-40,), "leg_FR": (70,), "leg_FL": (70,), "leg_BR": (-60,), "leg_BL": (-60,)}, {"body": (0,), "jaw": (-44,), "leg_FR": (50,), "leg_FL": (50,), "leg_BR": (-40,), "leg_BL": (-40,)},
                           {"body": (-14,), "jaw": (-6,), "leg_FR": (20,), "leg_FL": (20,), "leg_BR": (20,), "leg_BL": (20,)}]),
        "hurt": even(.3, [{}, {"body": (10, 0, 14), "head": (30, 20), "jaw": (-30,)}, {}]),
        "death": even(.7, [{}, {"body": (14, 0, 30), "up": .1, "jaw": (-40,)}, {"body": (0, 0, 88), "up": -.22, "leg_FR": (40,), "leg_BR": (-40,)}]),
    },
}
CLIPS["scarto_vago"] = CLIPS["scarto"]
CLIPS["dado_armato"] = {**CLIPS["dado"], "spara": even(.45, [{"arm_L": (90,), "head": (0, 4)}, {"arm_L": (112,), "body": (6, 8), "head": (0, -4)}, {"arm_L": (90,), "head": (0, 4)}, {"arm_L": (90,), "head": (0, 4)}])}
SPIN = [{"brush": (0, 90 * n), "body": (0, 0, 1.5 * (-1) ** n)} for n in range(5)]
CLIPS["spazzino"] = {"idle": even(2.0, SPIN), "walk": even(.5, SPIN), "run": even(.3, SPIN), "death": even(.5, [{}, {"body": (20,)}])}
CLIPS["spazzino_mirino"] = CLIPS["spazzino"]
# ------------------------------------------- the entrance: two leaves of rusty iron whose teeth bite into each other
def anta(side):
    """The leaf on the left (-1) or on the right (1) of the middle, .0625 to a cube: 2.5 m and its teeth, 4 m high."""
    def eaten(i, j, k):                  # bare iron with rust come through it in patches, and run down from the bolts
        n = .55 * noise(i // 6, 3, k // 6) + .37 * noise(i // 3, 7, k // 4) + .08 * noise(i, j, k)
        name = "rust" if n > .42 or noise(i, 11, k // 14) > .82 else "iron"
        shade = noise(i // 2, 13, k // 3)      # in small scabs, not grain by grain
        return name + "_dark" if shade < .2 else name + "_light" if shade > .9 else name

    def edge(k):                         # the bite: flat tips, slanting sides
        return max(-4, min(4, 10 - abs((k % 16) * 1.0 - 8) * 2.5))

    def make(f):
        for k in range(64):
            e = round(edge(k))
            for i in range(-40, 40):
                if (i >= e) != (side > 0):
                    continue
                far = i - e if side > 0 else e - 1 - i      # from the teeth
                for j in range(-5, 5):
                    colour = "soot" if far == 0 else paint("iron", .3) if far < 3 else eaten
                    if 4 <= far < 9 and (i + k) % 10 < 5 and noise(i // 3, 5, k // 3) > .3:
                        colour = paint("warn", .25)         # what is left of a painted warning
                    f.put("a", colour, (i, j, k))
        lo, hi = (13, 38) if side > 0 else (-38, -13)
        for k in (5, 29, 54):                               # three straps, bolted through
            for front in (-7, 5):
                f.box("a", paint("iron", .08), (lo, hi), (front, front + 2), (k, k + 5))
                f.box("a", "rust_dark", (lo, hi), (front, front + 2), (k, k + 1))
                for i in range(lo + 2, hi - 1, 5):
                    out = -8 if front < 0 else 7
                    f.box("a", "iron_light", (i, i + 2), (out, out + 1), (k + 1, k + 3))
        u = 24 * side                                       # a brace across, from strap to strap
        for a in range(24):
            for front in (-6, 5):
                f.box("a", paint("iron", .3), (u - 10 + a * 20 // 24, u - 6 + a * 20 // 24), (front, front + 1), (32 + a, 33 + a))
    return make


# ------------------------------- along the road out: pieces of other worlds, torn off and adrift, .5 m to a cube
def zolla(f, top, under, r=15, deep=17, seed=1):
    """A clod: flat on top at 0, ragged round, coming to broken points underneath."""
    for i in range(-r - 3, r + 4):
        for j in range(-r - 3, r + 4):
            d = math.hypot(i, j) / (r + 3.5 * (noise(i // 4, seed, j // 4) - .5) * 2)
            if d >= 1:
                continue
            low = -max(2, round(deep * (1 - d) ** .8 * (.55 + .8 * noise(i // 3, seed + 5, j // 3))))
            for k in range(low, 0):
                f.put("a", top if k == -1 else under, (i, j, k))


def on(f, colour, x, y, z):              # a box standing on it, never past its rim
    f.box("a", colour, x, y, z)


def isola_borgo(f):
    zolla(f, paint("tomb", .3), paint("earth"), 14, 16, 3)
    for x, y, h in ((-10, -3, 9), (3, 3, 7)):
        on(f, paint("wall"), (x, x + 8), (y, y + 7), (0, h))
        for n in range(5):
            on(f, paint("tile"), (x - 1 + n, x + 9 - n), (y - 1, y + 8), (h + n, h + n + 1))
        for u in (x + 1, x + 5):
            f.box("a", "window", (u, u + 2), (y - 1, y), (3, 6))
            f.box("a", "window", (u, u + 2), (y + 7, y + 8), (3, 6))
    on(f, paint("tomb"), (-3, 2), (-11, -6), (0, 20))      # the bell tower
    on(f, "pip", (-2, 1), (-12, -5), (14, 18))
    on(f, "gold_dark", (-1, 0), (-9, -8), (15, 17))
    for n in range(3):
        on(f, paint("tile"), (-4 + n, 3 - n), (-12 + n, -5 - n), (20 + n * 2, 22 + n * 2))


def isola_cimitero(f):
    zolla(f, paint("dead"), paint("earth", .3), 14, 18, 7)
    for n, (x, y) in enumerate(((-9, -6), (-4, -8), (2, -8), (7, -5), (-9, 0), (8, 1))):
        on(f, paint("tomb"), (x, x + 3), (y, y + 1), (0, 4 + n % 2))
        on(f, paint("tomb"), (x + 1, x + 2), (y, y + 1), (4, 6 + n % 2))
    on(f, paint("tomb", .4), (-5, 5), (3, 11), (0, 8))
    for n in range(4):
        on(f, paint("tomb"), (-6 + n, 6 - n), (2, 12), (8 + n, 9 + n))
    f.box("a", "pip", (-2, 2), (2, 4), (0, 6))
    f.box("a", "eye_soft", (-1, 1), (3, 4), (1, 4))
    for k in range(13):                                     # a dead tree
        on(f, paint("trunk"), (9 - k // 5, 11 - k // 5), (6, 8), (k, k + 1))
    for a in range(6):
        on(f, "trunk_dark", (8 - a, 9 - a), (6, 7), (10 + a // 2, 11 + a // 2))
        on(f, "trunk_dark", (9 + a // 2, 10 + a // 2), (7 + a, 8 + a), (9 + a, 10 + a))


def isola_canyon(f):
    def strata(i, j, k):
        return ("sand_dark", "sand", "sand_light", "sand", "sand_dark", "sand_light")[(k + round(2 * noise(i // 6, 4, j // 6))) % 6]
    zolla(f, paint("sand", .2), strata, 16, 19, 11)
    for i in range(-19, 20):                                # the road, cut off at both ends
        for j in range(-4, 3):
            if (i, j, -1) in f.bones["a"]:
                f.put("a", "warn_light" if j == -1 and i % 6 < 3 else paint("road"), (i, j, -1))
    for r, k0, k1 in ((6, 0, 7), (5, 7, 13), (3, 13, 17)):
        for i in range(-r, r):
            for j in range(-r // 2 - 1, r // 2 + 1):
                if noise(i, k0, j) > .1:
                    f.box("a", strata, (i - 5, i - 4), (j + 9, j + 10), (k0, k1 + (i * 7 + j) % 3))
    on(f, paint("rust"), (4, 12), (-3, 1), (1, 4))          # a truck that will not get there
    on(f, paint("rust"), (9, 12), (-3, 1), (4, 6))
    on(f, "eye_soft", (12, 13), (-2, 0), (4, 5))
    for x in (5, 10):
        for y in (-4, 1):
            on(f, "rubber", (x, x + 2), (y, y + 1), (0, 2))
    on(f, paint("leaf"), (8, 10), (-11, -9), (0, 8))
    on(f, paint("leaf"), (5, 8), (-11, -9), (3, 5))
    on(f, paint("leaf"), (5, 6), (-11, -9), (5, 7))


def isola_inferno(f):
    def crust(i, j, k):
        return "lava" if noise(i // 2, k // 3, j // 2) < .13 else paint("basalt")
    zolla(f, paint("basalt"), crust, 14, 20, 17)
    for i in range(-7, 8):
        for j in range(-6, 7):
            if math.hypot(i, j * 1.2) < 6.5 + 2 * noise(i // 2, 2, j // 2):
                f.put("a", "lava_hot" if noise(i // 2, 9, j // 2) > .6 else "lava", (i, j, -1))
    for k in range(-22, 0):                                 # and it pours off the edge
        for j in range(-2, 2):
            f.put("a", "lava_hot" if (k + j) % 5 == 0 else "lava", (13 + (1 if k < -3 else 0), j, k))
    for i in range(7, 15):
        for j in range(-2, 2):
            f.put("a", "lava", (i, j, -1))
    for a in range(0, 180, 3):                              # an arch of black teeth
        x, z = math.cos(math.radians(a)) * 9, math.sin(math.radians(a)) * 12
        f.box("a", paint("basalt"), (round(x) - 1, round(x) + 1), (7, 10), (round(z) - 1, round(z) + 2))
    for x, h in ((-11, 8), (-9, 5), (10, 6), (0, 3)):
        for k in range(h):
            f.box("a", paint("basalt"), (x, x + max(1, 3 - k // 3)), (-9, -9 + max(1, 3 - k // 3)), (k, k + 1))


def isola_santuario(f):
    zolla(f, paint("marble", .2), paint("tomb"), 13, 15, 23)
    for n in range(8):
        a = n / 8 * 2 * math.pi
        x, y, h = round(math.cos(a) * 9), round(math.sin(a) * 9), (14, 14, 6, 14, 3, 14, 14, 9)[n]
        on(f, paint("marble"), (x - 1, x + 2), (y - 1, y + 2), (0, 1))
        on(f, paint("marble"), (x, x + 1), (y - 1, y + 2), (1, h))
        on(f, paint("marble"), (x - 1, x + 2), (y, y + 1), (1, h))
        if h == 14:
            on(f, paint("marble"), (x - 1, x + 2), (y - 1, y + 2), (h, h + 2))
    on(f, paint("marble"), (-3, 3), (-3, 3), (0, 3))
    f.ball("a", "gold", (0, 0, 7), (2.4, 2.4, 2.4))
    f.box("a", "gold_light", (-1, 1), (-1, 1), (9, 13))


def isola_laboratorio(f):
    zolla(f, paint("steel", .3), paint("iron", .3), 13, 13, 29)
    for k in range(12):                                     # a corner of a white room
        for u in range(-11, 9):
            if noise(u // 3, 1, k // 3) * 12 > k - 4:
                f.box("a", "teal" if k == 4 else paint("ivory", .06), (u, u + 1), (8, 10), (k, k + 1))
            if noise(u // 3, 6, k // 3) * 12 > k - 4:
                f.box("a", "teal" if k == 4 else paint("ivory", .06), (-11, -9), (u, u + 1), (k, k + 1))
    f.box("a", "lamp", (-4, 0), (7, 8), (7, 9))
    on(f, paint("steel"), (-7, -2), (4, 7), (0, 4))
    f.box("a", "eye", (-6, -3), (3, 4), (2, 4))
    for n in range(26):                                     # what tore it off
        f.put("a", "vein", (-10 + n, round(3 * math.sin(n * .9)) - 3, -1), (-10 + n, round(3 * math.sin(n * .9)) - 4, -1))


def isola_bosco(f):
    zolla(f, paint("turf"), paint("earth"), 15, 18, 31)
    for x, y, h in ((-8, 3, 7), (5, 7, 9), (-3, -9, 6), (9, -5, 7)):
        on(f, paint("trunk"), (x, x + 2), (y, y + 2), (0, h))
        f.ball("a", paint("leaf"), (x + 1, y + 1, h + 3), (4.6, 4.6, 4))
    for i in range(-3, 18):                                 # a brook that ends in nothing
        j0 = round(2 * math.sin(i * .5))
        for j in range(j0 - 1, j0 + 2):
            if (i, j, -1) in f.bones["a"]:
                f.put("a", "water", (i, j, -1))
                edge = i
    for k in range(-16, 0):
        for j in range(-1, 2):
            f.put("a", "water", (edge + 1, j + round(2 * math.sin(edge * .5)), k))


def lastra(f):
    """A slab of somebody else's road."""
    f.box("a", paint("void"), (-17, 17), (-7, 8), (-2, 0))
    for x in (-17, 15):
        f.box("a", "vein", (x, x + 2), (-7, 8), (0, 1))


def fune(name, r):
    """A length of rope or cable, along y and one long: three strands wound twice round, so one begins as the last ends."""
    def make(f):
        for j in range(-40, 40):
            for s in range(3):
                a = (j / 40 + s / 3) * 2 * math.pi
                x, z = r * math.cos(a), r * math.sin(a)
                f.box("a", name if s else name + "_light" if j % 4 else name + "_dark", (round(x) - 1, round(x) + 1), (j, j + 1), (round(z) - 1, round(z) + 1))
    return make


def rampino(f):
    """The grapnel it ends in: a shank along y and three claws bent back."""
    f.limb("a", "iron_dark", (0, -10, 0), (0, 12, 0), 1.6, 1.6)
    f.box("a", "iron_light", (-3, 3), (-12, -8), (-3, 3))
    for s in range(3):
        c, d = math.cos(s * 2 * math.pi / 3), math.sin(s * 2 * math.pi / 3)
        f.limb("a", "iron", (0, 12, 0), (8 * c, 8, 8 * d), 1.6, 1.4)
        f.limb("a", "iron_light", (8 * c, 8, 8 * d), (11 * c, -1, 11 * d), 1.4, .7)


def bobina_scossa(f):
    """The coil out of a dead arm of the machine: copper wound on a core that is still alive."""
    f.limb("a", "eye", (0, 0, -9), (0, 0, 10), 1.8, 1.8)
    for s in range(150):
        a = s / 150 * 7 * 2 * math.pi
        r = 5.2
        f.limb("a", "wire" if s % 5 else "brass_light", (r * math.cos(a), r * math.sin(a), -7 + s / 150 * 14), (r * math.cos(a), r * math.sin(a), -6.9 + s / 150 * 14), 1.1, 1.1)
    for k in (-10, 8):
        for a in range(-7, 7):
            for b in range(-7, 7):
                if math.hypot(a + .5, b + .5) < 7:
                    f.box("a", "steel_dark" if math.hypot(a + .5, b + .5) > 5 else "steel", (a, a + 1), (b, b + 1), (k, k + 2))
    f.box("a", "steel_light", (-2, 2), (-2, 2), (-13, 13))


def piattaforma(n):
    """A ring of the floor kept in the pit, two cubes to a block, its top at 0: plates, a hazard edge, lamps, beams under."""
    r0, r1 = ((5.5, 11), (11, 16), (16, 22.5))[n - 1]

    def make(f):
        for x in range(-23, 24):
            for y in range(-23, 24):              # ahead is -z: the block at z - y
                r = math.hypot(x, y)
                if not r0 <= r < r1 or abs(x) <= 1 and abs(y - 8) <= 1:
                    continue
                edge = r < r0 + 1 or r >= r1 - 1
                spoke = abs((math.atan2(y, x) * 5 / math.pi) % 1 - .5) < .5 * 1.1 / max(r, 1) * 5 / math.pi
                for i in range(2):
                    for j in range(2):
                        a, b = 2 * x - 1 + i, 2 * y - 1 + j
                        seam = (a // 4 + b // 4) % 2
                        top = ("warn" if (a + b) // 2 % 2 else "soot") if edge else "rubber_light" if seam else "steel_dark"
                        f.box("a", top, (a, a + 1), (b, b + 1), (-1, 0))
                        f.box("a", "rust_dark" if noise(a, b, 3) < .3 else "iron_dark", (a, a + 1), (b, b + 1), (-2, -1))
                        if edge or spoke:
                            f.box("a", "lava" if edge and noise(a, b, 9) < .22 else "iron", (a, a + 1), (b, b + 1), (-4, -2))
        for i in range(20):
            a = i / 20 * 2 * math.pi
            x, y = round(2 * (r0 + r1) / 2 * math.cos(a)), round(2 * (r0 + r1) / 2 * math.sin(a))
            if not (abs(x) <= 4 and abs(y - 16) <= 4):
                f.box("a", "lamp", (x, x + 1), (y, y + 1), (-1, 0))
    return make


ISLES = {"isola_borgo": isola_borgo, "isola_cimitero": isola_cimitero, "isola_canyon": isola_canyon, "isola_inferno": isola_inferno,
         "isola_santuario": isola_santuario, "isola_laboratorio": isola_laboratorio, "isola_bosco": isola_bosco}
ALL = {"lastra": (lastra, .125, None), "corda": (fune("hemp", 1.2), 1 / 80, None), "cavo": (fune("iron", 1.2), 1 / 80, None), "rampino": (rampino, .025, None),
       "bobina_scossa": (bobina_scossa, .03, None), **{f"piattaforma{n}": (piattaforma(n), .5, None) for n in (1, 2, 3)},
       **{name: (make, .5, None) for name, make in ISLES.items()}, "portone_a": (anta(-1), .0625, None), "portone_b": (anta(1), .0625, None), "dado": (dado, .03, DADO), "scarto": (scarto, .04, SCARTO), "scarto_vago": (lambda f: scarto(f, .42), .04, SCARTO),
       "dado_testa": (testa, .03, None), "dado_corpo": (corpo, .03, None),
       "pezzo_antenna": (antenna, .03, None), "pezzo_braccio": (lambda f: braccio(f, "a", 0, 18), .03, None), "pezzo_gamba": (gamba, .03, None), "pezzo_busto": (busto, .03, None),
       "pezzo_batteria": (batteria, .03, None), "segmento": (segmento, .0625, None), "punta": (punta, .0625, None), "occhio": (occhio, .06, None),
       "palpebra": (palpebra, .06, None), "fauci": (fauci, .08, None), "nocciolo": (nocciolo, .05, None), "bobina": (bobina, .014, None),
       "consolle": (consolle, .05, None), "armadio": (armadio, .05, None), "registratore": (registratore, .025, None), "rullo": (rullo, .025, None),
       "megaschermo": (megaschermo, .05, None), "dado_armato": (armato, .03, DADO), "dado_corpo_armato": (corpo_armato, .03, None),
       "arma_canna": (canna, .03, None), "arma_cella": (cella, .03, None), "arma_mirino": (mirino, .03, None),
       "spazzino": (spazzino, .035, SPAZZINO), "spazzino_mirino": (lambda f: spazzino(f, True), .035, SPAZZINO)}


def clips_on(stem, joints, size):
    """The clips written on a model just made."""
    path = f"{V.OUT}/{stem}.gltf"
    doc = json.load(open(path))
    data = bytearray(open(f"{V.OUT}/{stem}.bin", "rb").read())
    node = {n.get("name"): i for i, n in enumerate(doc["nodes"])}

    def new(vals, typ, count, **more):
        data.extend(bytes(-len(data) % 4))
        raw = struct.pack(f"<{len(vals)}f", *vals)
        doc["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw)})
        data.extend(raw)
        doc["accessors"].append({"bufferView": len(doc["bufferViews"]) - 1, "componentType": 5126, "type": typ, "count": count, **more})
        return len(doc["accessors"]) - 1
    doc["animations"] = []
    for name, keys in CLIPS[stem].items():
        times = [t for t, _ in keys]
        at = new(times, "SCALAR", len(times), min=[times[0]], max=[times[-1]])
        anim = {"name": name, "channels": [], "samplers": []}
        for b in joints:
            if b == "root":
                rest = doc["nodes"][node["root"]].get("translation", [0, 0, 0])
                vals, path_, typ = [v for _, p in keys for v in (rest[0], rest[1] + p.get("up", 0), rest[2])], "translation", "VEC3"
            else:
                vals, path_, typ = [v for _, p in keys for v in quat(tuple(p.get(b, ())))], "rotation", "VEC4"
            anim["samplers"].append({"input": at, "output": new(vals, typ, len(keys)), "interpolation": "LINEAR"})
            anim["channels"].append({"sampler": len(anim["samplers"]) - 1, "target": {"node": node[b], "path": path_}})
        doc["animations"].append(anim)
    doc["buffers"][0]["byteLength"] = len(data)
    open(f"{V.OUT}/{stem}.bin", "wb").write(data)
    json.dump(doc, open(path, "w"), separators=(",", ":"))


def made(name):
    make, size, joints = ALL[name]
    if joints:
        names = list(joints)
        V.joints_of = lambda _: [(b, names.index(up) if up else -1, (x * size, z * size, -y * size), (0, 0, 0, 1)) for b, (up, (x, y, z)) in joints.items()]
    V.write(name, make, size, bool(joints))
    if joints:
        clips_on(name, joints, size)


if __name__ == "__main__":
    for one in sys.argv[1:] or ALL:
        made(one)
