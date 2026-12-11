#!/usr/bin/env python3
"""Bag icons for mods/oil's cube blocks: each drawn as a cube three quarters
from above, as the furnace's icon is, out of the block's own faces
(assets/textures/oil_<name>_top/_side.png) -- the top lit, the two sides
darker, a dark outline round it. A slot shows a block's own file
(oil_<name>.png) when there is one and otherwise only its top face, flat.

The pump, the refinery, the tank (glass, so a little of the far side shows
through), asphalt and tar. The drill pipe's and the duct's icons are
tools/make_held_models.py's.

    python3 tools/make_oil_icons.py
"""
import os

from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures")
SIZE = 32
SUB = 4                       # samples a pixel, each way
OUTLINE = (30, 24, 20, 255)
LIGHT = {"top": 1.0, "left": 0.82, "right": 0.62}

# The cube on the 32 grid: the top's corners and how far the sides go down.
CX, Y0 = 16.0, 2.5
W, H, D = 13.0, 6.8, 14.5     # half width, top's half height, side height
TOP, RIGHT, BOTTOM, LEFT = (CX, Y0), (CX + W, Y0 + H), (CX, Y0 + 2 * H), (CX - W, Y0 + H)


def solve(p, o, a, b):
    """u, v with p = o + u*a + v*b."""
    det = a[0] * b[1] - a[1] * b[0]
    px, py = p[0] - o[0], p[1] - o[1]
    return (px * b[1] - py * b[0]) / det, (a[0] * py - a[1] * px) / det


def faces():
    # name, origin, u axis, v axis (v down the texture)
    return [
        ("top", LEFT, (TOP[0] - LEFT[0], TOP[1] - LEFT[1]), (BOTTOM[0] - LEFT[0], BOTTOM[1] - LEFT[1])),
        ("left", LEFT, (BOTTOM[0] - LEFT[0], BOTTOM[1] - LEFT[1]), (0, D)),
        ("right", BOTTOM, (RIGHT[0] - BOTTOM[0], RIGHT[1] - BOTTOM[1]), (0, D)),
    ]


def sample(tex, u, v):
    w, h = tex.size
    return tex.getpixel((min(w - 1, int(u * w)), min(h - 1, int(v * h))))


def icon(top, side, see_through=0.0):
    top = Image.open(os.path.join(OUT, top)).convert("RGBA")
    side = Image.open(os.path.join(OUT, side)).convert("RGBA")
    img = Image.new("RGBA", (SIZE, SIZE))
    for y in range(SIZE):
        for x in range(SIZE):
            acc, n = [0.0, 0.0, 0.0, 0.0], 0
            for sy in range(SUB):
                for sx in range(SUB):
                    p = (x + (sx + 0.5) / SUB, y + (sy + 0.5) / SUB)
                    for name, o, a, b in faces():
                        u, v = solve(p, o, a, b)
                        if 0 <= u < 1 and 0 <= v < 1:
                            c = sample(top if name == "top" else side, u, v)
                            k = LIGHT[name]
                            # Glass: lighter where the far side would show.
                            k *= 1.0 + see_through * (1 - v)
                            acc[0] += min(255, c[0] * k)
                            acc[1] += min(255, c[1] * k)
                            acc[2] += min(255, c[2] * k)
                            acc[3] += 255
                            break
                    n += 1
            if acc[3] >= 255 * n * 0.5:
                cover = acc[3] / 255
                img.putpixel((x, y), tuple(int(c / cover) for c in acc[:3]) + (255,))
    # The outline: every empty pixel beside a full one.
    out = img.copy()
    for y in range(SIZE):
        for x in range(SIZE):
            if img.getpixel((x, y))[3] == 0 and any(
                    0 <= x + dx < SIZE and 0 <= y + dy < SIZE and img.getpixel((x + dx, y + dy))[3] > 0
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), OUTLINE)
    return out


for name, see in (("pump", 0.0), ("refinery", 0.0), ("tank", 0.12), ("asphalt", 0.0), ("tar", 0.0)):
    icon(f"oil_{name}_top.png", f"oil_{name}_side.png", see).save(os.path.join(OUT, f"oil_{name}.png"))
print("5 oil icons")
