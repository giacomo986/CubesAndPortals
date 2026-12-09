#!/usr/bin/env python3
"""Pictures for mods/oil's blocks, drawn by rule into assets/textures on the
16 grid and doubled to 32 px, as tools/make_block_textures.py draws its own.

The pump greenish iron with a valve wheel, the tank pale steel with a gauge,
the refinery brick under a copper band with a firebox (glowing when lit),
asphalt dark with grit, tar black and glossy; the drill pipe's and the duct's
faces (their icons are tools/make_held_models.py's, so their faces go to
_top/_side/_bottom).

From a fixed seed, so running it again makes the same files.

    python3 tools/make_oil_textures.py
"""
import os
import random

from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


def save(img, name):
    img.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, name + ".png"))


def noisy(colour, rng, lo=0.9, hi=1.06):
    img = Image.new("RGB", (16, 16))
    for y in range(16):
        for x in range(16):
            img.putpixel((x, y), shade(colour, rng.uniform(lo, hi)))
    return img


def frame(img, colour, rng):
    """A bevelled metal frame round the face, lit top-left."""
    for y in range(16):
        for x in range(16):
            if x == 0 or y == 0:
                img.putpixel((x, y), shade(colour, 1.3))
            elif x == 15 or y == 15:
                img.putpixel((x, y), shade(colour, 0.55))
            elif x in (1, 14) or y in (1, 14):
                img.putpixel((x, y), shade(colour, rng.uniform(0.78, 0.86)))
    for x, y in ((2, 2), (13, 2), (2, 13), (13, 13)):   # rivets
        img.putpixel((x, y), shade(colour, 1.4))


def pump(rng):
    body, dark, wheel = (78, 104, 88), (40, 52, 46), (180, 40, 30)
    side = noisy(body, rng)
    frame(side, body, rng)
    for y in range(2, 14):        # the riser up the middle
        for x in (7, 8):
            side.putpixel((x, y), shade(dark, 1.0 if x == 7 else 0.8))
    for x, y in ((5, 5), (6, 4), (7, 4), (8, 4), (9, 4), (10, 5), (10, 6), (10, 7), (9, 8), (8, 8),
                 (7, 8), (6, 8), (5, 7), (5, 6), (6, 6), (9, 6)):   # the valve wheel and its spokes
        side.putpixel((x, y), shade(wheel, rng.uniform(0.9, 1.1)))
    for x in range(3, 13):       # a gauge plate low down
        side.putpixel((x, 11), shade(dark, 0.9))
    save(side, "oil_pump_side")
    top = noisy(body, rng)
    frame(top, body, rng)
    for y in range(16):
        for x in range(16):
            d = ((x - 7.5) ** 2 + (y - 7.5) ** 2) ** 0.5
            if d < 2.5:
                top.putpixel((x, y), (16, 14, 12))         # the bore
            elif d < 4.0:
                top.putpixel((x, y), shade(dark, 1.2 if x + y < 15 else 0.8))
    save(top, "oil_pump_top")
    bottom = noisy(shade(body, 0.7), rng)
    frame(bottom, shade(body, 0.7), rng)
    save(bottom, "oil_pump_bottom")


def tank(rng):
    steel, band, glass, oil = (160, 166, 172), (112, 118, 126), (170, 210, 225), (30, 26, 22)
    side = noisy(steel, rng, 0.93, 1.04)
    for y in range(16):
        for x in range(16):
            k = 1.0 + 0.12 * (1 - abs(x - 5) / 8)        # the curve, lit from the left
            side.putpixel((x, y), shade(side.getpixel((x, y)), k))
    for y in (0, 1, 14, 15):
        for x in range(16):
            side.putpixel((x, y), shade(band, 1.15 if y in (0, 14) else 0.85))
    for x in range(0, 16, 3):
        side.putpixel((x, 1), shade(steel, 1.35))
        side.putpixel((x, 14), shade(steel, 1.35))
    for y in range(3, 13):       # the gauge: glass, the level dark below it
        side.putpixel((11, y), shade(band, 0.8))
        side.putpixel((13, y), shade(band, 0.8))
        side.putpixel((12, y), oil if y >= 8 else glass)
    save(side, "oil_tank_side")
    top = noisy(steel, rng, 0.93, 1.04)
    for y in range(16):
        for x in range(16):
            d = ((x - 7.5) ** 2 + (y - 7.5) ** 2) ** 0.5
            if 5.5 < d < 6.6:
                top.putpixel((x, y), shade(band, 0.9))
            elif d < 2.2:
                top.putpixel((x, y), shade(band, 1.1 if x < 8 else 0.85))
            if x in (0, 15) or y in (0, 15):
                top.putpixel((x, y), shade(band, 0.9))
    save(top, "oil_tank_top")
    save(noisy(shade(steel, 0.7), rng), "oil_tank_bottom")


def refinery(rng, lit):
    brick, mortar, copper = (150, 96, 70), (196, 186, 170), (200, 120, 70)
    fire = (255, 170, 60) if lit else (40, 30, 26)
    side = Image.new("RGB", (16, 16))
    for y in range(16):
        for x in range(16):
            row = y // 4
            if y % 4 == 3 or (x + (2 if row % 2 else 0)) % 8 == 7:
                c = shade(mortar, rng.uniform(0.85, 1.0))
            else:
                c = shade(brick, rng.uniform(0.85, 1.08))
            side.putpixel((x, y), c)
    for y in (0, 1, 2):           # the copper band round the top
        for x in range(16):
            side.putpixel((x, y), shade(copper, (1.3, 1.0, 0.7)[y] * rng.uniform(0.95, 1.05)))
    for x in range(1, 16, 4):
        side.putpixel((x, 1), shade(copper, 1.45))
    for y in range(9, 14):        # the firebox, an iron door with a grate
        for x in range(4, 12):
            edge = y in (9, 13) or x in (4, 11)
            if edge:
                side.putpixel((x, y), (54, 54, 58))
            elif (x + y) % 2 == 0:
                side.putpixel((x, y), shade(fire, rng.uniform(0.85, 1.1)) if lit else (24, 22, 22))
            else:
                side.putpixel((x, y), shade(fire, 0.7) if lit else (34, 30, 28))
    name = "oil_refinery_lit" if lit else "oil_refinery"
    save(side, name + "_side")
    top = noisy(copper, rng, 0.85, 1.05)
    for y in range(16):
        for x in range(16):
            if x in (0, 15) or y in (0, 15):
                top.putpixel((x, y), shade(copper, 0.65))
            for cx, cy in ((4.5, 4.5), (10.5, 10.5)):   # two columns' caps
                d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
                if d < 1.6:
                    top.putpixel((x, y), (30, 24, 20) if not lit else (120, 70, 40))
                elif d < 2.8:
                    top.putpixel((x, y), shade(copper, 1.25 if x < cx else 0.8))
    save(top, name + "_top")
    bottom = Image.new("RGB", (16, 16))
    for y in range(16):
        for x in range(16):
            bottom.putpixel((x, y), shade(brick, 0.8 if y % 4 == 3 else rng.uniform(0.85, 1.0)))
    save(bottom, name + "_bottom")


def asphalt(rng):
    base = (46, 46, 50)
    img = noisy(base, rng, 0.85, 1.1)
    for _ in range(22):
        x, y = rng.randrange(16), rng.randrange(16)
        img.putpixel((x, y), shade((120, 118, 112), rng.uniform(0.7, 1.1)))
    for _ in range(10):
        x, y = rng.randrange(16), rng.randrange(16)
        img.putpixel((x, y), shade(base, 0.6))
    save(img, "oil_asphalt")


def tar(rng):
    base = (38, 34, 32)
    img = noisy(base, rng, 0.8, 1.05)
    for _ in range(7):           # glossy blisters: a light pixel, a shadow under it
        x, y = rng.randrange(1, 15), rng.randrange(1, 14)
        img.putpixel((x, y), shade(base, 2.1))
        img.putpixel((x + 1, y), shade(base, 1.5))
        img.putpixel((x, y + 1), shade(base, 0.55))
    save(img, "oil_tar")


def drill_pipe(rng):
    steel, dark = (120, 120, 126), (70, 70, 76)
    side = Image.new("RGB", (16, 16))
    for y in range(16):
        for x in range(16):
            k = 0.75 + 0.5 * (1 - abs(x - 6) / 9)        # round, lit from the left
            c = dark if y in (0, 1, 14, 15) else steel
            side.putpixel((x, y), shade(c, k * rng.uniform(0.95, 1.04)))
    save(side, "oil_drill_pipe_side")
    top = Image.new("RGB", (16, 16))
    for y in range(16):
        for x in range(16):
            d = ((x - 7.5) ** 2 + (y - 7.5) ** 2) ** 0.5
            top.putpixel((x, y), (18, 16, 15) if d < 4 else shade(steel, rng.uniform(0.85, 1.05)))
    save(top, "oil_drill_pipe_top")
    save(top, "oil_drill_pipe_bottom")


def duct(rng):
    copper = (186, 112, 70)
    side = Image.new("RGB", (16, 16))
    for y in range(16):
        for x in range(16):
            k = 0.8 + 0.4 * (1 - abs(y - 6) / 9)
            c = shade(copper, k * rng.uniform(0.93, 1.05))
            if x in (0, 7, 8, 15):                       # the seams where lengths join
                c = shade(copper, 0.65)
            side.putpixel((x, y), c)
    save(side, "oil_duct_side")
    save(side, "oil_duct_top")
    save(side, "oil_duct_bottom")


def main():
    rng = random.Random(1907)
    pump(rng)
    tank(rng)
    refinery(rng, False)
    refinery(rng, True)
    asphalt(rng)
    tar(rng)
    drill_pipe(rng)
    duct(rng)


main()
