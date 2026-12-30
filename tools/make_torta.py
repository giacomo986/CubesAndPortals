"""Pepe's cheesecake with a wick in it (mods/miccia, the Backrooms' meeting): cubes
of two centimetres, as the two boys are made of, on a plate. It stands on a
table 0.75 high in the cell under its own, so its foot is at -0.25.

    python3 tools/make_torta.py
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gltf_boxes  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
S, FOOT = 0.02, -0.25
PLATE, CRUST, CRUST2 = (0.90, 0.92, 0.95), (0.70, 0.44, 0.20), (0.60, 0.36, 0.15)
CHEESE, HOLE, CREAM, POWDER = (0.98, 0.80, 0.30), (0.86, 0.62, 0.16), (1.0, 0.95, 0.80), (0.16, 0.15, 0.17)
WICK, EMBER = (0.86, 0.81, 0.66), (1.0, 0.60, 0.18)


def main():
    rng = random.Random(7)
    cubes = {}
    R = 11
    for x in range(-14, 14):
        for z in range(-14, 14):
            d = math.hypot(x + 0.5, z + 0.5)
            if d < 13.6:
                cubes[x, 0, z] = PLATE
            if d >= R:
                continue
            rim = d > R - 1.3
            for y in range(1, 9):
                if y == 1 or rim and y <= 6:
                    c = CRUST if rng.random() < 0.7 else CRUST2
                elif y == 5:
                    c = POWDER                       # the layer that is not in the recipe
                else:
                    c = CHEESE if rng.random() < 0.93 else HOLE
                if y <= 7 or not rim:
                    cubes[x, y, z] = c
    # What runs down the side of it.
    for _ in range(11):
        a = rng.random() * 2 * math.pi
        x, z = int(math.floor(math.cos(a) * (R + 0.2))), int(math.floor(math.sin(a) * (R + 0.2)))
        for y in range(rng.randint(3, 6), 8):
            cubes[x, y, z] = CHEESE
    # Eight dabs of cream round the top, and the wick in the middle.
    for k in range(8):
        a = k * math.pi / 4 + 0.2
        cx, cz = round(math.cos(a) * 7.2), round(math.sin(a) * 7.2)
        for dx in (-1, 0):
            for dz in (-1, 0):
                cubes[cx + dx, 9, cz + dz] = CREAM
        cubes[cx - 1, 10, cz - 1] = CREAM
    for x, y, z in ((0, 9, 0), (0, 10, 0), (0, 11, 0), (1, 11, 0), (1, 12, 0), (1, 13, 0), (1, 13, 1), (1, 14, 1)):
        cubes[x, y, z] = WICK
    cubes[1, 15, 1] = EMBER

    # Only the faces that can be seen, and a row of one colour is one of them.
    parts = {}
    for n in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)):
        run = 2 if n[0] else 0                       # which way the rows go
        face = {at: c for at, c in cubes.items() if (at[0] + n[0], at[1] + n[1], at[2] + n[2]) not in cubes}

        def step(at, by):
            return tuple(v + (by if k == run else 0) for k, v in enumerate(at))

        for at, c in sorted(face.items()):
            if face.get(step(at, -1)) == c:
                continue
            end = at
            while face.get(step(end, 1)) == c:
                end = step(end, 1)
            lo = (0.5 + at[0] * S, FOOT + at[1] * S, 0.5 + at[2] * S)
            hi = (0.5 + (end[0] + 1) * S, FOOT + (end[1] + 1) * S, 0.5 + (end[2] + 1) * S)
            parts.setdefault(c, []).extend(v for v in gltf_boxes.box(lo, hi) if v[1] == n)
    out = [(c, t, (0.9, 0.4, 0.1)) if c == EMBER else (c, t) for c, t in parts.items()]
    path = os.path.join(ROOT, "mods", "miccia", "torta.gltf")
    gltf_boxes.write(path, out, "make_torta.py")
    print(path, os.path.getsize(path), "bytes")


main()
