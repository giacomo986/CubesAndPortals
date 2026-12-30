#!/usr/bin/env python3
"""The door of the arena's broom closet, made of cubes: grey iron, two cells tall, a grille, a wheel for a handle, and
the dents of who has knocked from inside. The top half draws nothing: the bottom wears all of it.

    tools/make_ripostiglio.py        (needs Python and PIL)

mods/miccia/arena.luau puts it there."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import make_veicoli as V  # noqa: E402
from creatures_nemici import noise  # noqa: E402

V.OUT = os.path.join(HERE, "..", "mods", "miccia")
V.COLOURS.update({"iron": "74737c", "iron_dark": "5b5963", "iron_light": "8f8e98", "gap": "17141a", "warn": "c9973f", "rusty": "7c4a34"})
W, H, D = 40, 80, 7            # cubes of 2.5 cm


def plate(i, j, k):
    if noise(i // 2, j // 2, k // 3 + 7) > .9 and k < 22:
        return "rusty"
    return "iron_dark" if noise(i // 3, j, k // 3) < .28 else "iron"


def porta(f):
    f.box("a", "iron_dark", (0, W), (1, D - 1), (0, H))
    for i in range(2, W - 2):
        for k in range(2, H - 2):
            f.put("a", plate, (i, D - 1, k), (i, 0, k))
    for a, b in ((0, 3), (W - 3, W)):
        f.box("a", "iron_light", (a, b), (0, D), (0, H))
    for a, b in ((0, 3), (H - 3, H), (38, 41)):
        f.box("a", "iron_light", (0, W), (0, D), (a, b))
    f.box("a", "gap", (10, W - 10), (0, D), (58, 70))                            # the grille
    for i in range(12, W - 10, 4):
        f.box("a", "iron_light", (i, i + 2), (0, D), (58, 70))
    for i in range(3, W - 3):                                                    # stripes, along the foot
        for k in range(6, 12):
            f.put("a", "warn" if (i + k) // 4 % 2 else "gap", (i, D - 1, k), (i, 0, k))
    for x, z in ((12, 26), (25, 30), (20, 20), (28, 48), (14, 47)):              # knocked from inside: bulges
        f.ball("a", "iron_light", (x, D - .5, z), (3, 1.6, 3))
        f.ball("a", "iron_light", (x, .5, z), (3, 1.6, 3))


def alto(f):
    f.box("a", "iron_dark", (18, 20), (2, 4), (4, 6))


def turned(make):
    """A block's model is its cell: x and depth from its corner, up from its floor. The door stands along x."""
    def made(f):
        make(f)
        f.bones = {bone: {(i, j - D, k): c for (i, j, k), c in cubes.items()} for bone, cubes in f.bones.items()}
    return made


if __name__ == "__main__":
    for name, make in (("ripostiglio", turned(porta)), ("ripostiglio_alto", turned(alto))):
        V.write(name, make, .025, False)
