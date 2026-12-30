#!/usr/bin/env python3
"""Pepe's bomb number one hundred, made of cubes, held by its neck as the others are: a piece of every bomb before it, and gold
in all the seams between them.

    tools/make_bomba_cento.py        (needs Python and PIL)

mods/miccia/cento.luau has it in his hand, and cento_fx.luau on the ground."""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import make_veicoli as V  # noqa: E402
from creatures_nemici import noise  # noqa: E402

V.OUT = os.path.join(HERE, "..", "mods", "miccia")
V.COLOURS.update({
    "brick": "8c3a30", "mortar": "b9a79a", "crust": "c98a3c", "cheese": "f3cf63", "petal": "e88fb2", "petal_b": "f7c3d6", "stave": "7a5230", "hoop": "55585f",
    "marble": "1b1822", "marble_b": "4a3f66", "sand": "d9bd82", "oil": "14120f", "cloud": "f4f6fb", "sky": "a9cdf0", "moss": "6d7f4a", "grave": "8b8f8a",
    "tar": "34343a", "stripe": "f0ece0", "white": "dfe6ea", "portal": "6ec8ff", "foam": "5f8f9c", "plank": "9c7a4c", "gold": "ffc94a", "neck": "5d6268", "fuse": "dccfa8",
    "ember": "ff9a2e", "spark": "ffe38a"})
V.GLOW = set(V.GLOW) | {"gold", "ember", "spark"}
R, DOWN = 11, -14
KIND = [                                                 # two colours, and how they lie
    ("brick", "mortar", lambda i, j, k: k % 4 == 0 or (i + j + (k // 4) * 3) % 7 == 0), ("cheese", "crust", lambda i, j, k: noise(i, j, k) < .3),
    ("petal", "petal_b", lambda i, j, k: (i + 2 * k) % 5 < 2), ("stave", "hoop", lambda i, j, k: k % 7 < 2), ("marble", "marble_b", lambda i, j, k: noise(i // 2, j // 2, k // 2) < .25),
    ("sand", "oil", lambda i, j, k: noise(i // 2, j // 2, k // 2) < .22), ("cloud", "sky", lambda i, j, k: noise(i // 3, j // 3, k // 2) < .4),
    ("grave", "moss", lambda i, j, k: noise(i // 2, j // 2, k) < .4), ("tar", "stripe", lambda i, j, k: (i - k) % 6 < 2), ("white", "portal", lambda i, j, k: i % 6 == 0),
    ("foam", "plank", lambda i, j, k: (k + i // 5) % 5 < 2)]
SEEDS = []
for n in range(len(KIND)):                               # evenly over a ball
    up = 1 - 2 * (n + .5) / len(KIND)
    turn = n * 2.39996
    SEEDS.append((math.cos(turn) * math.sqrt(1 - up * up), math.sin(turn) * math.sqrt(1 - up * up), up))


def patch(i, j, k):
    x, y, z = i + .5, j + .5, k - DOWN + .5
    r = math.sqrt(x * x + y * y + z * z) or 1
    near = sorted(((x * a + y * b + z * c) / r, n) for n, (a, b, c) in enumerate(SEEDS))[::-1]
    if near[0][0] - near[1][0] < .075:
        return "gold"
    a, b, odd = KIND[near[0][1]]
    return b if odd(i, j, k) else a


def cento(f):
    for i in range(-R, R):
        for j in range(-R, R):
            for k in range(-R, R):
                d = math.dist((i + .5, j + .5, k + .5), (0, 0, 0))
                if d <= R - .1 and d > R - 3:
                    f.put("a", patch(i, j, k + DOWN), (i, j, k + DOWN))
    f.box("a", "neck", (-3, 3), (-3, 3), (DOWN + R - 2, 3))
    f.box("a", "gold", (-3, 3), (-3, 3), (DOWN + R, DOWN + R + 1))
    at = [(0, 0, 3), (0, 0, 5), (0, 1, 7), (0, 2, 9), (0, 4, 10), (0, 6, 10), (0, 8, 9), (0, 9, 7), (0, 10, 5), (0, 12, 4), (0, 14, 5), (0, 15, 7)]
    for i, j, k in at:                                   # a long one: three can hold it
        f.box("a", "fuse", (i - 1, i + 1), (j - 1, j + 1), (k, k + 2))
    f.box("a", "ember", (-1, 1), (14, 16), (8, 10))
    for i, j, k in ((0, 16, 9), (-2, 14, 9), (0, 15, 10)):
        f.put("a", "spark", (i, j, k))


if __name__ == "__main__":
    V.write("cento_held", cento, .0146, False)
