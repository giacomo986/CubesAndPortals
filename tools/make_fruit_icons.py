#!/usr/bin/env python3
"""The slot icons of the pumpkin, the watermelon and its slice.

A slot shows an item's own file (mod_name.png) and otherwise the block's
texture: a pumpkin was a square of orange stripes and a melon one of green
ones, and nobody could tell what they were. Their blocks read name_top, _bottom
and _side, so what is written here changes the slots alone.

32x32, a few flat tones lit from the upper left, outlined dark like the rest of
assets/textures. The slice was tools/make_voxel_blocks.py's, which no longer
writes it. The same files at every run.

    python3 tools/make_fruit_icons.py
"""
import math
import os

from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures")
SIZE = 32
OUTLINE = (30, 24, 20, 255)

ORANGE = [(140, 62, 14), (184, 88, 18), (222, 120, 26), (244, 152, 44), (255, 190, 92)]
STEM = [(58, 74, 28), (88, 112, 40), (128, 152, 60)]
LIGHT_GREEN = [(58, 112, 34), (84, 146, 44), (112, 178, 58), (146, 206, 82), (190, 232, 128)]
DARK_GREEN = [(18, 52, 24), (24, 68, 30), (32, 86, 38), (44, 104, 48), (74, 132, 72)]
FLESH = [(176, 28, 40), (212, 42, 50), (236, 66, 68), (250, 104, 98)]


def tone(ramp, light):
    """`light` from 0 to 1 as one of the ramp's flat colours."""
    return ramp[max(0, min(len(ramp) - 1, int(light * len(ramp))))]


def lit(x, y):
    """How much light the point (x, y) of a unit ball seen from in front takes."""
    z = math.sqrt(max(0.0, 1.0 - x * x - y * y))
    return max(0.0, min(0.999, 0.42 + 0.58 * (-0.52 * x - 0.60 * y + 0.61 * z) - 0.10 * (1.0 - z)))


def picture():
    return Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))


def put(img, x, y, c):
    if 0 <= x < SIZE and 0 <= y < SIZE:
        img.putpixel((x, y), tuple(c[:3]) + (255,))


def outlined(img):
    px = img.load()
    full = [(x, y) for x in range(SIZE) for y in range(SIZE) if px[x, y][3]]
    for x, y in full:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if 0 <= x + dx < SIZE and 0 <= y + dy < SIZE and not px[x + dx, y + dy][3]:
                px[x + dx, y + dy] = OUTLINE
    return img


def pumpkin():
    img = picture()
    cx, cy = 15.5, 18.5
    # Its ribs from the outermost in, each in front of the one before.
    ribs = [(-9.0, 5.0, 8.0), (9.0, 5.0, 8.0), (-5.0, 5.2, 9.6), (5.0, 5.2, 9.6), (0.0, 4.2, 10.4)]
    for off, rx, ry in ribs:
        for y in range(SIZE):
            row = [x for x in range(SIZE) if ((x - cx - off) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0]
            for x in row:
                # Lit as a part of the whole fruit, and a little as a ball of its own; the
                # groove between it and the one behind is the end of its row, towards that.
                whole = lit((x - cx) / 14.2, (y - cy) / 10.6)
                k = 0.7 * whole + 0.3 * lit((x - cx - off) / rx * 0.95, (y - cy) / ry * 0.95)
                groove = (x == row[0] and off <= 0.0 or x == row[-1] and off >= 0.0) and abs(off) < 9.0
                put(img, x, y, ORANGE[0 if whole < 0.62 else 1] if groove else tone(ORANGE, k))
    # The dip the stem comes out of, and the stem, bent to the right.
    for x, y in ((13, 9), (14, 10), (15, 10), (16, 10), (17, 10), (18, 9)):
        put(img, x, y, ORANGE[0])
    for y, x0, x1 in ((9, 14, 17), (8, 14, 17), (7, 14, 17), (6, 15, 18), (5, 16, 19), (4, 17, 20), (3, 17, 20)):
        for x in range(x0, x1 + 1):
            put(img, x, y, STEM[2] if x == x0 else STEM[0] if x == x1 else STEM[1])
    return outlined(img)


def melon():
    img = picture()
    cx, cy, rx, ry, lean = 15.5, 17.0, 13.6, 11.2, math.radians(-18)
    for y in range(SIZE):
        for x in range(SIZE):
            dx, dy = x - cx, y - cy
            u = (dx * math.cos(lean) + dy * math.sin(lean)) / rx
            v = (-dx * math.sin(lean) + dy * math.cos(lean)) / ry
            if u * u + v * v > 1.0:
                continue
            # Which way round the fruit: the stripes run from end to end and close up there.
            round_ = math.asin(max(-1.0, min(1.0, v / math.sqrt(max(1e-6, 1.0 - u * u)))))
            wave = 0.085 * math.sin(u * 15.0) + 0.05 * math.sin(u * 27.0 + 1.0)
            band = math.cos((round_ + wave) * 7.4 + 0.5)
            put(img, x, y, tone(DARK_GREEN if band > 0.25 else LIGHT_GREEN, lit(dx / 14.6, dy / 12.6)))
    # Its stalk, at the end that is up.
    for x, y, c in ((28, 11, 1), (29, 10, 1), (29, 9, 2), (28, 8, 2)):
        put(img, x, y, STEM[c])
    return outlined(img)


def slice_():
    img = picture()
    cx, cy, r, lean = 15.0, 9.5, 15.0, math.radians(-14)
    for y in range(SIZE):
        for x in range(SIZE):
            dx, dy = x - cx, y - cy
            u, v = dx * math.cos(lean) + dy * math.sin(lean), -dx * math.sin(lean) + dy * math.cos(lean)
            d = math.hypot(u, v)
            if v < 0.0 or d > r:
                continue
            across = u / r
            if d > r - 1.4:
                c = DARK_GREEN[1 if across > 0.2 else 2]
            elif d > r - 2.9:
                c = LIGHT_GREEN[2 if across > 0.2 else 3]
            elif d > r - 4.0:
                c = (236, 240, 200)
            else:
                c = FLESH[3 if v < 1.2 else 2 if d < 7.5 else 1]
            put(img, x, y, c)
    for u, v in ((-7.4, 3.2), (-3.4, 6.6), (0.2, 3.0), (3.8, 6.6), (7.4, 3.2)):
        x = cx + u * math.cos(lean) - v * math.sin(lean)
        y = cy + u * math.sin(lean) + v * math.cos(lean)
        put(img, round(x), round(y), (36, 18, 18))
        put(img, round(x), round(y) + 1, (36, 18, 18))
    return outlined(img)


if __name__ == "__main__":
    for name, draw in (("plants_pumpkin", pumpkin), ("plants_melon", melon), ("plants_melon_slice", slice_)):
        draw().save(os.path.join(OUT, name + ".png"))
        print(name + ".png")
