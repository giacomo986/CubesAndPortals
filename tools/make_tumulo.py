#!/usr/bin/env python3
"""The turned earth of the cemetery, made of cubes: a fresh heap as long as a grave, a gravedigger's shovel left standing
in it with a lantern on its handle, the corner of a box showing; the same dug open; and a clod of it.

    tools/make_tumulo.py        (needs Python and PIL)

games/cimitero/mods/cimitero/scavi.luau lays them, mucchi.luau lights the lantern: where it hangs is said in both."""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import make_veicoli as V  # noqa: E402
from creatures_nemici import noise  # noqa: E402
from make_veicoli import bar  # noqa: E402

V.OUT = os.path.join(HERE, "..", "games", "cimitero", "mods", "cimitero")
V.COLOURS.update({"earth": "6b4a35", "earth_dark": "5a3d2c", "earth_light": "7c5840", "damp": "47301f", "root": "a98f68", "stone": "8d8794",
                  "brass": "c9973f", "brass_dark": "8f6726", "hole": "120d10", "flame": "ffd27a", "flame_dark": "ff9c3a"})
V.GLOW = V.GLOW + ("flame", "flame_dark")
LONG, WIDE, HIGH = 25, 15, 13                    # half as long, half as wide, how high, in cubes of 4 cm


def soil(i, j, k):
    """Big damp lumps of one colour, and a pebble here and there."""
    if noise(i // 2, j // 2, k // 2 + 40) > .985:
        return "stone"
    n = (noise(i // 5, j // 5, k // 4) * 2 + noise(i // 2, j // 2, k // 2)) / 3
    return "damp" if n < .24 else "earth_dark" if n < .45 else "earth_light" if n > .74 else "earth"


def heap(f, top):
    """Lumpy, steeper at its sides; `top(i, j, h)` may take some of it off."""
    for i in range(-WIDE - 4, WIDE + 4):
        for j in range(-LONG - 4, LONG + 4):
            a = (i + .5) / (WIDE + 2.5 * (noise(j // 4, 3, 1) - .5))
            b = (j + .5) / (LONG + 3 * (noise(i // 4, 5, 2) - .5))
            d = a * a + abs(b) ** 2.6
            if d >= 1:
                continue
            h = HIGH * (1 - d) ** .55 * (.88 + .24 * noise(i // 5, j // 5, 9)) + 1.2 * noise(i // 3, j // 3, 4)
            for k in range(max(1, round(top(i, j, h)))):
                f.put("a", soil, (i, j, k))


def clods(f, near, far, many):
    """Round it, where the shovel threw them."""
    for n in range(many):
        a = n * 2.39996
        r = near + (far - near) * noise(n, 1, 6)
        x, y, s = math.cos(a) * r * .72, math.sin(a) * r * 1.1, 1 + 1.7 * noise(n, 2, 8)
        f.ball("a", soil, (x, y, s * .5), (s, s, s))


def tumulo(f):
    heap(f, lambda i, j, h: h)
    clods(f, 21, 29, 26)
    for x, y, z, tx, ty, tz in ((-9, -4, 8, -16, -8, 3), (7, 3, 10, 13, 9, 7), (-4, 14, 8, -11, 19, 4)):
        bar(f, "a", "root", (x, y, z), (tx, ty, tz), .6)
    # A box's corner, bound in brass, where the earth has slid off it.
    for i in range(1, 14):
        for j in range(-19, -7):
            for k in range(5, 15):
                edge = (i in (1, 13)) + (j in (-19, -8)) + (k in (5, 14))
                f.put("a", "brass" if edge >= 2 else "wood_dark" if k == 11 or (i % 4 == 0) else "wood", (i, j, k + (i - 1) // 5))
    f.box("a", "brass_dark", (6, 9), (-20, -18), (9, 13))
    # The shovel, standing in it, a little aslant: its way up is said again in mucchi.luau.
    foot, head = (-3, 12, 8), (-7, 15, 41)
    bar(f, "a", "wood", foot, head, 1.3)
    bar(f, "a", "wood_dark", (-13, 15, 41), (-1, 15, 41), 1.3)                   # the handle
    for i in range(-5, 6):
        for k in range(6, 17):
            f.put("a", "steel_light" if abs(i) == 5 or k == 16 else "steel" if noise(i // 2, k // 2, 12) > .3 else "rust", (i - 3, 12, k))
    # The lantern on the end of the handle.
    x, y = -14, 15
    bar(f, "a", "black", (x, y, 40), (x, y, 36), .6)
    f.box("a", "brass_dark", (x - 3, x + 4), (y - 3, y + 4), (34, 36))
    f.box("a", "brass", (x - 2, x + 3), (y - 2, y + 3), (36, 37))
    f.box("a", "flame", (x - 2, x + 3), (y - 2, y + 3), (27, 34))
    for a in (-3, 3):
        for b in (-3, 3):
            f.box("a", "brass_dark", (x + a, x + a + 1), (y + b, y + b + 1), (26, 35))
    f.box("a", "brass_dark", (x - 3, x + 4), (y - 3, y + 4), (25, 27))


def spoglio(f):
    """Nobody's: no shovel, no lantern, no box. Only a bit of stovepipe coming up out of it: somebody breathes down there."""
    heap(f, lambda i, j, h: h)
    clods(f, 21, 27, 18)
    for x, y, z, tx, ty, tz in ((-9, -4, 8, -16, -8, 3), (-4, 14, 8, -11, 19, 4)):
        bar(f, "a", "root", (x, y, z), (tx, ty, tz), .6)
    bar(f, "a", "steel", (4, -9, 6), (4, -9, 21), 1.6)
    bar(f, "a", "steel", (4, -9, 21), (9, -9, 23), 1.6)
    f.box("a", "steel_light", (2, 7), (-11, -6), (15, 16))
    f.box("a", "rust", (9, 11), (-11, -6), (21, 26))
    f.box("a", "black", (10, 11), (-10, -7), (22, 25))


def aperto(f):
    """Dug: the earth thrown to both sides, dark in the middle, the box open and empty, the lantern out."""
    def rim(i, j, h):
        d = math.hypot((i + .5) / 11, (j + .5) / 20)
        return h * .75 if d > 1 else 1
    heap(f, rim)
    for i in range(-10, 10):
        for j in range(-19, 19):
            if math.hypot((i + .5) / 10, (j + .5) / 19) < 1:
                f.put("a", "hole" if math.hypot((i + .5) / 8, (j + .5) / 16) < 1 else "damp", (i, j, 1))
    clods(f, 21, 33, 34)
    f.box("a", "wood", (-5, 6), (-7, 3), (2, 8))
    f.cut("a", lambda i, j, k: -4 <= i < 5 and -6 <= j < 2 and 3 < k < 8)
    f.box("a", "hole", (-4, 5), (-6, 2), (3, 4))
    for i in (-5, 5):
        for j in (-7, 2):
            f.box("a", "brass", (i, i + 1), (j, j + 1), (2, 8))
    for i in range(-5, 6):                                                       # its lid, thrown back
        for n in range(10):
            f.put("a", "brass" if i in (-5, 5) or n == 9 else "wood", (i, 3 + n // 3, 8 + n))


def zolla(f):
    f.ball("a", soil, (0, 0, 0), (3.4, 2.8, 2.6))
    f.put("a", "root", (3, 0, 1), (4, 0, 1), (4, 1, 2))


def laid(make):
    """A block's model begins at its cell's corner: half a metre over, both ways."""
    def made(f):
        make(f)
        f.bones = {bone: {(i + 12, j - 12, k): c for (i, j, k), c in cubes.items()} for bone, cubes in f.bones.items()}
    return made


if __name__ == "__main__":
    for name, make in (("tumulo", laid(tumulo)), ("tumulo_spoglio", laid(spoglio)), ("tumulo_aperto", laid(aperto)), ("zolla", zolla)):
        V.write(name, make, .04, False)
