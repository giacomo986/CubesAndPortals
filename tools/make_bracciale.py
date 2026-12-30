#!/usr/bin/env python3
"""Bruno's gadget, off his wrist: the cuff he opened his portals with, made of cubes, held in the hand.

    tools/make_bracciale.py        (needs Python and PIL)

mods/miccia/bracciale.luau is what it does."""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import make_veicoli as V  # noqa: E402

V.OUT = os.path.join(HERE, "..", "mods", "miccia")
V.COLOURS.update({"steel": "8c9094", "steel_d": "5b6066", "copper": "c46a3c", "copper_d": "8a4526", "strap": "5a3a26", "screen": "63c4f2", "ray": "d8f5ff", "home": "ffd27a",
                  "wire": "2b2d33"})
V.GLOW = set(V.GLOW) | {"screen", "ray", "home"}
R, HIGH, UP = 9, 9, -4                                   # cubes: the ring outside, how wide a cuff, where its middle is against the fist


def cuff(f):
    for i in range(-R, R):
        for j in range(-R, R):
            d = math.hypot(i + .5, (j + .5) * 1.12)
            if not R - 2.6 < d <= R - .1:
                continue
            for k in range(HIGH):
                edge = k in (0, HIGH - 1)
                f.put("a", "copper" if edge else "copper_d" if k in (1, HIGH - 2) and (i + j) % 4 == 0 else "strap" if j > 3 else "steel" if (k + (i // 4)) % 3 else "steel_d", (i, j, k + UP))
    f.box("a", "steel_d", (-6, 6), (-R - 1, -R + 3), (UP - 1, UP + HIGH + 1))      # the dial's box, on the front
    f.box("a", "copper", (-6, 6), (-R - 2, -R - 1), (UP - 1, UP + HIGH + 1))
    for i in range(-5, 5):                               # its screen: a door with the light on
        for k in range(HIGH):
            door = -2 <= i < 2 and k < 7
            f.put("a", "home" if door else "ray" if (abs(i + .5) < 3 and k < 8) else "screen", (i, -R - 2, k + UP))
    f.box("a", "wire", (6, 8), (-R + 1, -R + 3), (UP + 2, UP + 7))
    f.box("a", "copper", (-8, -6), (-R, -R + 2), (UP + 3, UP + 6))                  # the knob


def icon():
    """The bag's square of it, drawn from its cubes: seen from the front and a little above."""
    from PIL import Image
    cells = {}

    class Grid:                                          # what cuff() draws on
        def put(self, _, colour, at):
            cells[at] = colour

        def box(self, _, colour, xs, ys, zs):
            for i in range(*xs):
                for j in range(*ys):
                    for k in range(*zs):
                        cells[(i, j, k)] = colour
    cuff(Grid())
    big = 256
    out, depth = Image.new("RGBA", (big, big)), {}
    ca, sa, ce, se = math.cos(.62), math.sin(.62), math.cos(.42), math.sin(.42)
    size = 9.4
    faces = {"top": (0, 0, 1, 1.0), "front": (0, -1, 0, .82), "side": (1, 0, 0, .62)}
    for (i, j, k), colour in cells.items():
        rgb = [int(V.COLOURS[colour][n:n + 2], 16) for n in (0, 2, 4)]
        for nx, ny, nz, shade in faces.values():
            if (i + nx, j + ny, k + nz) in cells:
                continue
            light = 1.0 if colour in V.GLOW else shade
            steps = 14
            for a in range(steps):
                for b in range(steps):
                    u, v = a / steps, b / steps
                    x, y, z = (i + u, j + v, k + 1) if nz else (i + u, j, k + v) if ny else (i + 1, j + u, k + v)
                    right, away = x * ca + y * sa, -x * sa + y * ca
                    px, py, far = int(big / 2 + right * size), int(big / 2 - ((z - .5) * ce + away * se) * size), away * ce - z * se
                    if 0 <= px < big and 0 <= py < big and far < depth.get((px, py), 1e9):
                        depth[px, py] = far
                        out.putpixel((px, py), tuple(int(c * light) for c in rgb) + (255,))
    box = out.getbbox()
    side = max(box[2] - box[0], box[3] - box[1]) + 8
    square = Image.new("RGBA", (side, side))
    square.paste(out.crop(box), ((side - box[2] + box[0]) // 2, (side - box[3] + box[1]) // 2))
    square.resize((32, 32), Image.LANCZOS).save(os.path.join(HERE, "..", "assets", "textures", "miccia_bracciale.png"))


if __name__ == "__main__":
    V.write("bracciale_held", cuff, .0095, False)
    icon()
