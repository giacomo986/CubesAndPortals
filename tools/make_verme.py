#!/usr/bin/env python3
"""The Road Eater (il Divoratore di strade), the wasteland's sentinel, made of cubes: trucks, tankers and a bus grown into
one worm. Drawn after ../CubesAndPortals-extra/concepts/divoratore_*.png.

    tools/make_verme.py [NAME ...]        (needs Python and PIL; all of them without a name)

Every piece has its origin on the worm's middle line and its way ahead to the model's -z, so that
games/wasteland/mods/wasteland/verme.luau can lay them along the line it moves on. The mouth is a throat, two rings of
teeth that turn, and eight cabs with a bulldozer's blade that open and shut like petals about their hinge."""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import make_veicoli as V  # noqa: E402
from creatures_nemici import noise  # noqa: E402
from make_veicoli import bar, wheel, worn  # noqa: E402

V.COLOURS.update({"gum": "5c1c1a", "gum_dark": "3a1112", "gum_light": "7d2822", "tooth": "a59c8d", "tooth_dark": "6f685e", "oil": "17151b", "band": "a8322a",
                  "band_dark": "7f231d", "gold": "b98a3a", "gold_dark": "8f6726", "lava": "ff7a24", "lava_light": "ffd05a", "lava_dark": "e0481a", "hole": "141216",
                  "grey": "87827a", "grey_dark": "5f5b56"})
V.GLOW = V.GLOW + ("lava", "lava_light", "lava_dark")
RUSTY = worn("grey", .5, -15)                    # sand lies on what is under its middle line
METAL = worn("steel", .38, -99)


def ring(f, colour, j0, j1, inner, outer, where=None):
    """Round the middle line, from j0 to j1; the radii may be said by how far along."""
    for j in range(j0, j1):
        a, b = (inner(j) if callable(inner) else inner), (outer(j) if callable(outer) else outer)
        m = math.ceil(b) + 1
        for i in range(-m, m):
            for k in range(-m, m):
                d = math.hypot(i + .5, k + .5)
                if a <= d < b and (where is None or where(i, j, k)):
                    f.put("a", colour, (i, j, k))


# --------------------------------------------------------------- the head, .125 to a cube: its mouth is 7 metres across
def gola(f):
    """The throat: red rings going down to the fire."""
    def wide(j):
        return 13 + (j + 34) / 40 * 16
    ring(f, lambda i, j, k: ("gum_dark", "gum", "gum_light")[(j // 5) % 3], -34, 6, lambda j: wide(j // 5 * 5), 31)
    ring(f, "hole", -35, -34, 0, 31)


def collo(f):
    """What the throat is in: a drum of plates, a great cog, the frame the petals hang from."""
    ring(f, RUSTY, -30, 0, 32, 34)
    ring(f, "steel_dark", 0, 6, 29, 35.5)
    ring(f, "gold_dark", 2, 5, 35, 36.2, lambda i, j, k: int((math.atan2(k + .5, i + .5) + math.pi) * 12) % 3 == 0)
    ring(f, METAL, -22, -14, 34, 38, lambda i, j, k: int((math.atan2(k + .5, i + .5) + math.pi) / (2 * math.pi) * 48) % 2 == 0)
    ring(f, "steel_dark", -20, -16, 34, 36)
    ring(f, METAL, -40, -30, 20, lambda j: 34 - (-30 - j) * 1.2)
    for n in range(8):
        a = n * math.pi / 4
        x, z = math.cos(a), math.sin(a)
        for j in range(-12, 6):
            for w in range(-3, 4):
                for r in range(34, 38):
                    f.put("a", "steel" if abs(w) < 3 else "steel_dark", (round(x * r - z * w), j, round(z * r + x * w)))


def denti(f):
    """A ring of an excavator's teeth, their points to the middle: drawn twice, turning against each other."""
    ring(f, lambda i, j, k: "steel_dark" if (i + k) % 4 else "steel", -3, 3, 25, 28)
    for n in range(18):
        a = n * math.pi / 9
        x, z = math.cos(a), math.sin(a)
        for r in range(14, 27):
            wide = (r - 13) * .16 + .4
            for w in range(-math.ceil(wide), math.ceil(wide) + 1):
                if abs(w) <= wide:
                    for j in range(-1, 2):
                        f.put("a", "tooth" if r < 19 else "rust_light" if (r + w) % 5 == 0 else "tooth_dark", (round(x * r - z * w), j + (27 - r) // 4, round(z * r + x * w)))


def cuore(f):
    """What burns down there: an engine as big as a car, alight in every crack."""
    f.ball("a", lambda i, j, k: ("lava", "lava_light", "lava_dark", "rust_dark", "steel_dark")[int(noise(i // 3, j // 3, k // 3) * 4.99)], (0, 0, 0), (11, 9, 11))
    for s in (-1, 1):                                                           # its cylinders, in a V
        for j in range(-7, 8, 5):
            bar(f, "a", "steel_dark", (s * 6, j, 6), (s * 13, j, 13), 2.6)
            bar(f, "a", "lava_light", (s * 13, j, 13), (s * 14, j, 14), 1.8)
    for s in (-1, 1):
        bar(f, "a", "rust", (s * 9, 0, -6), (s * 15, -3, -13), 2)
    ring(f, "steel_light", 8, 10, 3, 6)
    ring(f, "red", 10, 12, 4, 7)


# --------------------------------------------------------------- a petal, .1 to a cube: a cab and its blade. The hinge at 0, outward +k, ahead +j
def benna(f):
    f.box("a", RUSTY, (-12, 12), (-22, 4), (0, 19))                              # the cab, lying on its back about the mouth
    f.box("a", "steel_dark", (-13, 13), (-20, 2), (19, 21))
    f.box("a", METAL, (-14, 14), (4, 7), (-1, 20))
    f.box("a", "hole", (-7, 7), (7, 8), (3, 16))                                 # its grille, looking ahead
    for i in range(-7, 7, 2):
        f.box("a", "steel_light", (i, i + 1), (8, 9), (3, 16))
    f.box("a", "steel", (-8, 8), (7, 9), (2, 3))
    f.box("a", "steel", (-8, 8), (7, 9), (16, 17))
    for s in (-11, 11):
        f.box("a", "steel_dark", (s - 3, s + 3), (7, 9), (12, 18))
        f.box("a", "lamp", (s - 2, s + 2), (9, 10), (13, 17))
    f.box("a", METAL, (-15, 15), (4, 10), (-4, -1))                              # the bumper, on the mouth's lip
    for s in (-9, 8):                                                            # pistons to the blade
        bar(f, "a", "steel_light", (s, -8, 20), (s, 0, 31), 1.3)
        bar(f, "a", "steel_dark", (s, -14, 14), (s, -8, 21), 2)
    for k in range(20, 42):                                                      # the blade: hollow, looking ahead
        j = round(1 + ((k - 30) / 11) ** 2 * 7)
        for i in range(-17, 17):
            f.put("a", "rust_dark" if k in (20, 41) or i in (-17, 16) else RUSTY, (i, j, k), (i, j - 1, k))
        for i in (-17, 16):
            for q in range(j, 11):
                f.put("a", "steel_dark", (i, q, k))
    for i in range(-17, 17):
        if (i + 17) // 3 % 2 == 0:
            for k in range(42, 45):
                f.put("a", "tooth", (i, 9, k), (i, 8, k))


# --------------------------------------------------------------- the body, .1 to a cube: each piece eight metres long, its middle line at 0
def ruote(f):
    """One of its axles, the wheels at both ends: divora.luau puts three under every piece, and they turn."""
    bar(f, "a", "steel_dark", (-13, 0, 0), (13, 0, 0), 1.6)
    for s in (-1, 1):
        wheel(f, "a", s * 15, 0, 0, 8, 6, "rust")
        for n in range(5):                                                       # spokes, so that it is seen to go round
            q = math.radians(n * 72)
            for d in (2, 2.6, 3.2, 3.8):
                f.put("a", "band" if n else "steel_light", (s * 15 + (2 if s > 0 else -3), round(math.cos(q) * d - .5), round(math.sin(q) * d - .5)))


def bones(f, hook=True):
    """What every piece rides on: a truck's frame, a coupling behind. Its wheels are apart (ruote)."""
    f.box("a", "steel_dark", (-7, 7), (-40, 38), (-19, -14))
    for s in (-1, 1):
        f.box("a", METAL, (s * 9 - 2, s * 9 + 2), (-38, 36), (-17, -12))
        f.box("a", RUSTY, (s * 14 - 4, s * 14 + 4), (-8, 8), (-21, -12))         # tanks and boxes hung on its sides
        for j in range(-37, -4):
            f.put("a", "rust", *((s * 15 + w, j, -10) for w in range(-4, 4)))
        for j in range(14, 36):
            f.put("a", "rust", *((s * 15 + w, j, -9) for w in range(-4, 4)))
    if hook:
        ring_at(f, 0, -43, -15)


def ring_at(f, x, y, z):
    for n in range(24):
        a = n * math.pi / 12
        for r in (3, 4):
            f.put("a", "steel_dark", (x, y + round(math.cos(a) * r), z + round(math.sin(a) * r)), (x - 1, y + round(math.cos(a) * r), z + round(math.sin(a) * r)))


def cab(f, y, up=0, lean=0):
    """A truck's cab, nose ahead."""
    def at(j):
        return round((j - y) * lean)
    for j in range(y - 16, y):
        for i in range(-13, 13):
            for k in range(-12, 16):
                edge = i in (-13, 12) or k in (-12, 15) or j in (y - 16, y - 1)
                if not edge:
                    continue
                pane = 3 < k < 12 and (j == y - 1 and abs(i + .5) < 11 or i in (-13, 12) and y - 12 < j < y - 3)
                f.put("a", "hole" if pane else "rust_dark" if k == 2 else RUSTY(i, j, k), (i, j, k + up + at(j)))
    f.box("a", RUSTY, (-11, 11), (y, y + 9), (-12 + up, 0 + up))
    f.box("a", "steel_light", (-7, 7), (y + 9, y + 10), (-10 + up, -2 + up))
    for s in (-1, 1):
        f.box("a", "lamp", (s * 9 - 2, s * 9 + 1), (y + 9, y + 10), (-7 + up, -3 + up))
        bar(f, "a", "steel_light", (s * 14, y - 18, -8), (s * 14, y - 18, 24), 1.8)
        bar(f, "a", "steel_dark", (s * 14, y - 18, 24), (s * 14, y - 21, 29), 1.8)
        for k in range(2, 16, 3):
            f.put("a", "hole", *((s * 14 + w, y - 16, k) for w in (-1, 0)))


def tank(f, y0, y1, z=4):
    r = 17
    for j in range(y0, y1):
        end = min(j - y0, y1 - 1 - j)
        q = r - (2.6 if end == 0 else 1.2 if end == 1 else 0)
        for i in range(-19, 19):
            for k in range(-19, 19):
                d = math.hypot(i + .5, k + .5)
                if d < q and (d > q - 2 or end < 2):
                    drip = abs(i) > 9 and abs(j - (y0 + y1) // 2) < 5 + noise(j, 1, 3) * 3 and -12 + noise(j, 5, 9) * 14 < k < 9
                    f.put("a", "oil" if drip else RUSTY(i, j, k), (i, j, k + z))
    for y in (y0 + 8, y1 - 10):                                                  # its red bands
        for j in range(y, y + 3):
            for i in range(-20, 20):
                for k in range(-20, 20):
                    if r <= math.hypot(i + .5, k + .5) < r + 1.2:
                        f.put("a", "band" if noise(i // 2, j, k // 2) < .8 else "band_dark", (i, j, k + z))
    m = (y0 + y1) // 2
    f.tube("a", "steel_dark", (z + r - 1, z + r + 4), (0, m, 6, 6), power=2)     # the hatch
    f.tube("a", "steel", (z + r + 4, z + r + 5), (0, m, 7, 7), power=2)
    for n in range(36):                                                          # the ring a harpoon takes
        a = n * math.pi / 18
        for q in (5, 6):
            for s in (-1, 1):
                f.put("a", "band", (s * (r + 2) - (s < 0), m + round(math.cos(a) * q), z + round(math.sin(a) * q)))


def cisterna(f):
    bones(f)
    tank(f, -38, 12)
    cab(f, 30, 4, .12)


def telaio(f):
    """The same with its cistern torn off it: ribs, pipes, sparks to come."""
    bones(f)
    cab(f, 30, 4, .12)
    for y in (-30, -8):
        for a in range(200, 341, 6):
            x, z = math.cos(math.radians(a)) * 17, math.sin(math.radians(a)) * 17
            f.box("a", "band_dark", (round(x) - 1, round(x) + 1), (y, y + 3), (round(z) + 3, round(z) + 5))
    for n, (x, y) in enumerate(((-6, -26), (4, -18), (9, -4), (-10, -2), (0, 6))):
        bar(f, "a", ("rust", "steel_dark", "steel_light")[n % 3], (x, y, -14), (x + (n % 3 - 1) * 5, y - 3 + n * 2, -2 + n * 2), 1.4)
    f.box("a", "oil", (-6, 6), (-34, 10), (-14, -13))


def cassone(f):
    """A tipper full of what it has eaten, stacks along its back."""
    bones(f)
    cab(f, 32, 2)
    f.box("a", worn("gold", .5, -99), (-17, 17), (-39, 12), (-11, 16))
    f.cut("a", lambda i, j, k: -15 <= i < 15 and -37 <= j < 10 and k > 8)
    f.box("a", "rust_dark", (-18, 18), (-40, 13), (15, 18))
    f.cut("a", lambda i, j, k: -15 <= i < 15 and -37 <= j < 10 and k > 14)
    for j in range(-36, 12, 8):
        for s in (-18, 17):
            f.box("a", "steel_dark", (s, s + 1), (j, j + 2), (-11, 16))
    f.ball("a", lambda i, j, k: ("rust", "steel_dark", "red_dark", "blue_dark", "steel")[int(noise(i // 4, j // 4, k // 4) * 4.99)], (0, -13, 10), (14, 22, 12))
    for n, (x, y) in enumerate(((-9, -28), (8, -20), (-7, -6), (9, 2))):
        bar(f, "a", "steel_light", (x, y, 14), (x * 1.3, y - 6, 30 + n % 2 * 4), 2.2)
        bar(f, "a", "hole", (x * 1.3, y - 6, 30 + n % 2 * 4), (x * 1.3, y - 6.5, 31 + n % 2 * 4), 1.6)


def coda(f):
    """A school bus, last: what is left of a caravan. A hook on a chain drags behind."""
    f.box("a", "steel_dark", (-7, 7), (-40, 38), (-19, -14))
    gold = worn("gold", .45, -99)
    f.box("a", gold, (-16, 16), (-40, 22), (-14, 18))
    f.cut("a", lambda i, j, k: -14 <= i < 14 and -38 <= j < 20 and -12 <= k < 16)
    for j in range(-36, 18):
        if (j + 36) % 9 < 6:
            f.cut("a", lambda i, q, k, j=j: q == j and i in (-16, -15, 14, 15) and 3 < k < 12)
    f.box("a", "steel_dark", (-17, 17), (-38, 20), (-4, -2))
    for j in range(-36, 18):
        if (j + 36) % 9 >= 6:
            f.box("a", "steel_dark", (-17, -16), (j, j + 1), (2, 13))
            f.box("a", "steel_dark", (16, 17), (j, j + 1), (2, 13))
    f.box("a", RUSTY, (-15, 15), (-39, 21), (18, 20))
    for j in range(-30, 16, 9):                                                  # its seats, empty
        f.box("a", "seat", (-12, -3), (j, j + 2), (-12, 2))
        f.box("a", "seat_dark", (3, 12), (j, j + 2), (-12, 2))
    f.box("a", gold, (-12, 12), (22, 36), (-14, 2))
    f.box("a", "steel_light", (-8, 8), (36, 37), (-11, -2))
    for s in (-1, 1):
        f.box("a", "lamp", (s * 10 - 2, s * 10 + 2), (36, 37), (-8, -3))
        bar(f, "a", "steel_light", (s * 13, -36, 16), (s * 13, -42, 30), 2)
    for n in range(6):
        bar(f, "a", "steel_dark" if n % 2 else "steel", (0, -40 - n * 5, -12), (0, -45 - n * 5, -12 - n % 2), 1.3)
    for a in range(0, 230, 8):
        q = math.radians(a - 90)
        f.box("a", "tooth_dark", (-2, 2), (round(-78 + math.cos(q) * 8), round(-76 + math.cos(q) * 8)), (round(-13 + math.sin(q) * 8), round(-11 + math.sin(q) * 8)))


def tanica(f):
    """A cistern by itself, torn off: it rolls, and it burns."""
    tank(f, -25, 25, 0)


def braccio(f):
    """A crane's arm with a grab at its end, from the hinge up: it picks off what walks on the worm's back. Its length to +k."""
    f.tube("a", "steel_dark", (-3, 5), (0, 0, 7, 7), power=2)
    for k in range(4, 58):                                                       # a lattice
        w = 5 - k * .04
        for x in (-1, 1):
            for y in (-1, 1):
                f.put("a", "gold" if noise(k // 4, x, y) > .35 else "rust", (round(x * w), round(y * w), k))
        q = (k % 10) / 10 * 2 * w - w
        f.put("a", "gold_dark", (round(q), round(w), k), (round(-q), round(-w), k), (round(w), round(q), k), (round(-w), round(-q), k))
    f.box("a", "red_dark", (-5, 5), (-5, 5), (58, 64))
    for s in (-1, 1):                                                            # the grab, open
        for n in range(16):
            x = s * (4 + math.sin(n / 15 * math.pi) * 9)
            f.box("a", "tooth" if n > 11 else "steel_dark", (round(x) - 2, round(x) + 2), (-5, 5), (63 + n, 65 + n))
    f.box("a", "lamp", (-1, 1), (5, 7), (59, 62))


ALL = {"verme_gola": (gola, .125), "verme_collo": (collo, .125), "verme_denti": (denti, .125), "verme_cuore": (cuore, .125), "verme_benna": (benna, .1),
       "verme_cisterna": (cisterna, .1), "verme_telaio": (telaio, .1), "verme_cassone": (cassone, .1), "verme_coda": (coda, .1), "verme_tanica": (tanica, .1),
       "verme_braccio": (braccio, .1), "verme_ruote": (ruote, .1)}

if __name__ == "__main__":
    for name, (make, size) in ALL.items():
        if len(sys.argv) < 2 or name in sys.argv[1:]:
            V.write(name, make, size, False)
