#!/usr/bin/env python3
"""Pictures for the sandbox's blocks that were a flat colour: the trader's
stall, the mirror, the pocket door, the tool bench, the trophy shelf and the
wilds' mud, mushroom stem and caps. Drawn by rule on the 16 grid and doubled
to 32 px into assets/textures, as tools/make_block_textures.py draws its own.

The mirror is a box (its glass a sixteenth thick against the back of its
cell): its faces are mirrors_mirror_front/_side/_top/_bottom, and its plain
file is the icon tools/make_held_models.py renders.

From a fixed seed, so running it again makes the same files.

    python3 tools/make_more_block_textures.py
"""
import os
import random

from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


def save(img, name):
    img.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, name + ".png"))


def planks(colour, rng, rows=4, vertical=False):
    """Boards with dark seams and a little grain, the timber's way."""
    img = Image.new("RGB", (16, 16))
    h = 16 // rows
    tones = [rng.uniform(0.88, 1.08) for _ in range(rows)]
    for y in range(16):
        for x in range(16):
            a, b = (x, y) if vertical else (y, x)
            row = a // h
            k = tones[row] * rng.uniform(0.94, 1.04)
            if a % h == h - 1:
                k = 0.62
            elif (b + row * 5) % 16 == 0:
                k *= 0.75                               # a board's end
            img.putpixel((x, y), shade(colour, k))
    return img


def stall(rng):
    wood, red, white = (170, 130, 80), (190, 40, 36), (236, 232, 220)
    top = Image.new("RGB", (16, 16))
    for y in range(16):
        for x in range(16):
            c = red if (x // 3) % 2 == 0 else white      # the awning's stripes
            k = 0.75 if x in (0, 15) or y in (0, 15) else rng.uniform(0.92, 1.05)
            top.putpixel((x, y), shade(c, k))
    save(top, "trade_stall_top")
    side = planks(wood, rng)
    for x in range(16):                                    # the awning's edge, scalloped
        for y in range(3):
            if y < 2 or x % 3 != 1:
                side.putpixel((x, y), shade(red if (x // 3) % 2 == 0 else white, 0.95))
    for x in range(1, 15):                                 # the counter
        side.putpixel((x, 8), shade(wood, 1.3))
        side.putpixel((x, 9), shade(wood, 0.55))
    for x, y, c in ((4, 6, (230, 190, 60)), (5, 6, (230, 190, 60)), (10, 6, (80, 150, 60)),
                    (11, 6, (200, 60, 50)), (11, 5, (200, 60, 50))):   # wares on it
        side.putpixel((x, y), c)
    save(side, "trade_stall_side")
    save(planks(shade(wood, 0.8), rng), "trade_stall_bottom")


def mirror(rng):
    glass, frame = (196, 214, 226), (150, 152, 160)
    front = Image.new("RGB", (16, 16))
    for y in range(16):
        for x in range(16):
            if x in (0, 15) or y in (0, 15):
                c = shade(frame, 1.25 if x == 0 or y == 0 else 0.7)
            else:
                c = shade(glass, 1.0 - 0.012 * y + rng.uniform(-0.02, 0.02))
                if 3 <= (x + y) - 9 <= 4 or (x + y) - 15 == 0:  # two streaks of light across it
                    c = shade(c, 1.18)
            front.putpixel((x, y), c)
    save(front, "mirrors_mirror_front")
    edge = Image.new("RGB", (16, 16))
    for y in range(16):
        for x in range(16):
            edge.putpixel((x, y), shade(frame, rng.uniform(0.85, 1.05)))
    for f in ("side", "top", "bottom"):
        save(edge, f"mirrors_mirror_{f}")


def pocket_door(rng):
    """A door of wood round a ruby, in a ring of portal frame (its recipe)."""
    wood, frame, ruby, glow = (120, 82, 50), (70, 40, 100), (200, 30, 70), (190, 120, 240)
    img = Image.new("RGB", (16, 16))
    for y in range(16):
        for x in range(16):
            if x in (0, 15) or y in (0, 15):
                c = shade(frame, rng.uniform(0.8, 1.0))
            elif x in (1, 14) or y in (1, 14):
                c = shade(glow, rng.uniform(0.75, 0.95))
            else:
                c = shade(wood, (0.65 if x in (5, 10) else rng.uniform(0.88, 1.06)))
            img.putpixel((x, y), c)
    for x, y in ((7, 6), (8, 6), (6, 7), (7, 7), (8, 7), (9, 7), (6, 8), (7, 8), (8, 8), (9, 8), (7, 9), (8, 9)):
        img.putpixel((x, y), shade(ruby, 1.25 if (x, y) in ((7, 7), (7, 6)) else rng.uniform(0.85, 1.0)))
    img.putpixel((11, 9), (220, 200, 90))                  # the knob
    save(img, "pocket_door")


def bench(rng):
    wood, iron = (138, 96, 52), (110, 112, 118)
    top = planks(shade(wood, 1.1), rng, rows=4, vertical=True)
    for x in range(2, 7):                                  # a vice at one end
        for y in range(2, 5):
            top.putpixel((x, y), shade(iron, 1.15 if y == 2 else 0.9))
    for x, y in ((10, 10), (11, 11), (12, 12), (11, 10), (12, 11)):   # a stain of oil
        top.putpixel((x, y), shade(wood, 0.55))
    save(top, "tools_bench_top")
    side = planks(wood, rng)
    for x in range(16):
        for y in range(16):
            if x in (0, 1, 14, 15) and y > 3:              # the legs
                side.putpixel((x, y), shade(wood, 0.7 if x in (1, 14) else 0.85))
            if 1 < x < 14 and y in (0, 1, 2):              # the top's thickness
                side.putpixel((x, y), shade(wood, 1.2 if y == 0 else 1.0))
    for x in range(5, 11):                                 # a drawer and its pull
        side.putpixel((x, 5), shade(wood, 0.55))
        side.putpixel((x, 9), shade(wood, 0.55))
    side.putpixel((7, 7), shade(iron, 1.2))
    side.putpixel((8, 7), shade(iron, 1.2))
    save(side, "tools_bench_side")
    save(planks(shade(wood, 0.75), rng), "tools_bench_bottom")


def shelf(rng):
    wood, gold = (150, 105, 60), (240, 196, 70)
    side = Image.new("RGB", (16, 16))
    for y in range(16):
        for x in range(16):
            if x in (0, 15) or y in (0, 15) or y == 7 or y == 8:
                c = shade(wood, 1.15 if y in (0, 7) else 0.8)  # the frame and the shelf across it
            else:
                c = shade(wood, rng.uniform(0.45, 0.55))       # the dark back between
            side.putpixel((x, y), c)
    for x, y in ((4, 4), (4, 5), (5, 5), (3, 5), (4, 6), (10, 12), (11, 12), (10, 13), (10, 14), (11, 11),
                 (9, 11)):                                     # a cup on each shelf
        side.putpixel((x, y), shade(gold, rng.uniform(0.85, 1.1)))
    save(side, "trophies_trophy_shelf_side")
    save(planks(wood, rng), "trophies_trophy_shelf_top")
    save(planks(shade(wood, 0.8), rng), "trophies_trophy_shelf_bottom")


def wilds(rng):
    mud = Image.new("RGB", (16, 16))
    for y in range(16):
        for x in range(16):
            mud.putpixel((x, y), shade((72, 56, 40), rng.uniform(0.8, 1.1)))
    for _ in range(9):                                     # wet glints
        x, y = rng.randrange(16), rng.randrange(16)
        mud.putpixel((x, y), (112, 96, 76))
    save(mud, "wilds_mud")
    stem = Image.new("RGB", (16, 16))
    for y in range(16):
        for x in range(16):
            k = rng.uniform(0.9, 1.04) * (0.9 if x % 4 == 1 else 1.0)   # fibres up it
            stem.putpixel((x, y), shade((214, 206, 190), k))
    save(stem, "wilds_mushroom_stem")
    for name, cap, spot in (("red_cap", (190, 40, 36), (240, 236, 226)), ("brown_cap", (140, 104, 76), None)):
        img = Image.new("RGB", (16, 16))
        for y in range(16):
            for x in range(16):
                img.putpixel((x, y), shade(cap, rng.uniform(0.86, 1.08)))
        if spot:
            for cx, cy in ((3, 3), (11, 2), (7, 8), (13, 11), (2, 12)):
                for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
                    img.putpixel(((cx + dx) % 16, (cy + dy) % 16), shade(spot, rng.uniform(0.92, 1.0)))
        save(img, f"wilds_{name}")


def main():
    rng = random.Random(2612)
    stall(rng)
    mirror(rng)
    pocket_door(rng)
    bench(rng)
    shelf(rng)
    wilds(rng)


main()
