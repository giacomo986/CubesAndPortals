#!/usr/bin/env python3
"""The blocks of the engineer's laboratory (games/laboratorio), 32 x 32, always the same.

    tools/make_laboratorio_textures.py          (needs Python and PIL)

Steel plates gone dull, dark tiles, brass for the machine and gold for its lights, violet where the world is cracked.
What the first laboratory had (games/lab/textures) is linked, not made again."""
import os
import random

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "games", "laboratorio", "textures")
KEYS = {"pista": (214, 40, 40), "inferno": (240, 110, 30), "arena": (150, 160, 170), "arpg": (80, 170, 225), "chambers": (235, 235, 240),
        "backrooms": (222, 202, 96), "parkour": (120, 205, 90)}


def tone(c, k):
    return tuple(max(0, min(255, round(v * k))) for v in c)


def tile(base, grain=.06, seed=1):
    rnd = random.Random(seed)
    im = Image.new("RGB", (32, 32))
    for y in range(32):
        for x in range(32):
            im.putpixel((x, y), tone(base, 1 + rnd.uniform(-grain, grain)))
    return im, ImageDraw.Draw(im)


def plate(base, seed, rivets=True, half=False):
    im, d = tile(base, .05, seed)
    d.line((0, 0, 31, 0), fill=tone(base, 1.18))
    d.line((0, 0, 0, 31), fill=tone(base, 1.12))
    d.line((0, 31, 31, 31), fill=tone(base, .66))
    d.line((31, 0, 31, 31), fill=tone(base, .72))
    if half:
        d.line((0, 15, 31, 15), fill=tone(base, .7))
        d.line((0, 16, 31, 16), fill=tone(base, 1.14))
    if rivets:
        for x, y in ((3, 3), (27, 3), (3, 27), (27, 27)):
            d.rectangle((x, y, x + 1, y + 1), fill=tone(base, 1.3))
            d.point((x + 1, y + 2), fill=tone(base, .6))
    return im, d


def net():
    """Wire netting in a frame: what stops a body and nothing else."""
    im = Image.new("RGBA", (32, 32), (150, 156, 164, 0))
    for y in range(32):
        for x in range(32):
            if (x + y) % 8 == 0 or (x - y) % 8 == 0:
                im.putpixel((x, y), (*tone((168, 174, 182), .8 if (x + y) % 8 else 1.05), 255))
            if x in (0, 31) or y in (0, 31):
                im.putpixel((x, y), (*tone((112, 118, 126), 1.1 if x == 0 or y == 0 else .8), 255))
    return im


def stain(im, colour, seed, n=5, r=5):
    rnd = random.Random(seed)
    for _ in range(n):
        cx, cy, s = rnd.randrange(32), rnd.randrange(32), rnd.uniform(1.5, r)
        for y in range(32):
            for x in range(32):
                if (x - cx) ** 2 + ((y - cy) * .7) ** 2 < s * s * rnd.uniform(.5, 1.1):
                    a = im.getpixel((x, y))
                    im.putpixel((x, y), tuple((p * 2 + q) // 3 for p, q in zip(a, colour)))
    return im


def glow(base, inner, seed, wide=6):
    im, d = plate(base, seed, False)
    d.rectangle((wide - 1, wide - 1, 32 - wide, 32 - wide), fill=tone(base, .5))
    for n in range(4):
        d.rectangle((wide + n, wide + n, 31 - wide - n, 31 - wide - n), fill=tone(inner, .7 + .12 * n))
    return im


def lock(colour, on, seed):
    im, d = plate((84, 88, 96), seed)
    d.ellipse((6, 6, 25, 25), fill=tone((84, 88, 96), .5))
    d.ellipse((8, 8, 23, 23), fill=colour if on else tone(colour, .42))
    hole = (255, 250, 225) if on else (16, 16, 20)
    d.ellipse((13, 11, 18, 16), fill=hole)
    d.polygon([(15, 14), (16, 14), (18, 21), (13, 21)], fill=hole)
    return im


def crack(seed, back):
    im, d = plate(back, seed, False)
    rnd = random.Random(seed)
    for _ in range(3):
        x, y = rnd.randrange(32), 0
        while y < 32:
            nx, ny = x + rnd.randint(-6, 6), y + rnd.randint(3, 8)
            d.line((x, y, nx, ny), fill=(120, 40, 190), width=4)
            d.line((x, y, nx, ny), fill=(214, 140, 255), width=1)
            x, y = nx, ny
    return im


def all_of():
    steel, dark, brass = (142, 150, 158), (62, 68, 78), (176, 130, 62)
    yield "pannello", stain(plate(steel, 2, half=True)[0], (110, 104, 92), 3, 3)
    yield "pannello_scuro", plate((88, 96, 106), 4, half=True)[0]
    im, d = plate(steel, 5, half=True)
    d.rectangle((0, 20, 31, 24), fill=(46, 122, 128))
    d.line((0, 20, 31, 20), fill=(80, 168, 172))
    yield "pannello_riga", im
    im, d = tile(dark, .07, 6)
    for a in (0, 16):
        d.line((0, a, 31, a), fill=tone(dark, .6))
        d.line((a, 0, a, 31), fill=tone(dark, .6))
        d.line((0, a + 1, 31, a + 1), fill=tone(dark, 1.22))
    yield "pavimento", im
    yield "soffitto", plate((74, 80, 90), 8, False)[0]
    im, d = tile((34, 38, 44), .05, 9)
    for a in range(0, 32, 4):
        d.line((0, a, 31, a), fill=(98, 104, 112))
        d.line((a, 0, a, 31), fill=(78, 84, 92))
    yield "griglia", im
    for n, k in (("a", 1.0), ("b", .84), ("c", .70)):
        im, d = plate(tone((104, 112, 124), k), 10 + ord(n))
        d.rectangle((12, 12, 19, 19), outline=tone(brass, .8))
        yield "anello_" + n, im
    im, d = plate((150, 34, 28), 14, False)
    for a in range(-32, 32, 12):
        d.line((a, 31, a + 31, 0), fill=(255, 92, 60), width=4)
    yield "anello_rosso", im
    im, d = plate(tone(steel, .8), 15)
    d.rectangle((0, 12, 31, 19), fill=(28, 28, 30))
    for a in range(-8, 40, 8):
        d.polygon([(a, 19), (a + 4, 19), (a + 11, 12), (a + 7, 12)], fill=(222, 176, 44))
    yield "porta", im
    for k, c in KEYS.items():
        yield "serratura_" + k, lock(c, False, 16)
        yield "accesa_" + k, lock(c, True, 16)
        im, d = plate((112, 88, 62), 18, False, True)
        d.rectangle((3, 2, 28, 12), fill=tone(c, .85))
        d.rectangle((3, 2, 28, 3), fill=tone(c, 1.1))
        yield "banco_" + k, im
    yield "banco", plate((112, 88, 62), 18, False, True)[0]
    yield "crepa", crack(21, (44, 40, 56))
    yield "crepa_muro", crack(22, (112, 118, 128))
    im, d = tile((36, 58, 50), .05, 23)
    rnd = random.Random(5)
    for _ in range(9):
        x, y = rnd.randrange(32), rnd.randrange(32)
        d.line((x, y, x + rnd.randint(-9, 9), y + rnd.randint(-2, 2)), fill=(50, 76, 67))
    yield "lavagna", im
    im, d = tile((104, 78, 54), .07, 24)
    for a in (7, 15, 23, 31):
        d.line((0, a, 31, a), fill=(72, 52, 36))
    yield "legno", im
    yield "cenere", stain(plate((66, 64, 66), 25, half=True)[0], (18, 14, 14), 26, 12, 8)
    yield "coperta", tile((74, 92, 112), .09, 27)[0]
    im, d = plate(brass, 30)
    stain(im, (70, 130, 112), 31, 3, 4)
    yield "braccio", im
    im, d = plate(tone(brass, .7), 32)
    d.rectangle((0, 12, 31, 14), fill=tone(brass, 1.2))
    d.rectangle((0, 18, 31, 20), fill=tone(brass, 1.2))
    yield "braccio_giunto", im
    yield "braccio_luce", glow(tone(brass, .8), (70, 60, 50), 33, 8)
    yield "braccio_acceso", glow(tone(brass, .95), (255, 214, 110), 34, 8)
    yield "braccio_rotto", stain(plate(tone(brass, .55), 35)[0], (20, 16, 18), 36, 9, 6)
    yield "presa", lock((120, 96, 60), False, 37)
    yield "presa_accesa", lock((255, 206, 96), True, 38)
    yield "schermo_braccio", plate((120, 128, 138), 39, half=True)[0]
    im, d = plate((190, 184, 170), 40, False)
    for r, c in ((13, (190, 50, 40)), (9, (236, 232, 220)), (5, (190, 50, 40))):
        d.ellipse((16 - r, 16 - r, 15 + r, 15 + r), fill=c)
    yield "bersaglio", im
    im, d = plate((190, 184, 170), 40, False)
    for r, c in ((13, (60, 160, 80)), (9, (236, 246, 224)), (5, (90, 220, 110))):
        d.ellipse((16 - r, 16 - r, 15 + r, 15 + r), fill=c)
    yield "bersaglio_ok", im
    yield "quadrante", glow((58, 62, 70), (60, 64, 70), 42, 7)
    yield "quadrante_giallo", glow((58, 62, 70), (255, 190, 60), 43, 7)
    yield "quadrante_verde", glow((58, 62, 70), (60, 120, 70), 44, 7)
    yield "quadrante_acceso", glow((58, 62, 70), (110, 255, 130), 45, 7)
    yield "pulsante", glow((90, 62, 58), (200, 60, 44), 46, 9)
    yield "tasto", glow((80, 84, 92), (120, 124, 132), 47, 9)
    yield "tasto_giusto", glow((80, 84, 92), (150, 235, 160), 48, 9)
    yield "tasto_falso", glow((80, 84, 92), (200, 70, 60), 49, 9)
    yield "lampada", glow((120, 124, 130), (255, 236, 200), 50, 3)
    yield "lampada_rossa", glow((90, 92, 98), (255, 80, 60), 51, 8)
    yield "nastro", plate((92, 74, 60), 52, False)[0]
    yield "leva", plate((172, 52, 44), 53, False)[0]
    yield "appendiabiti", tile((96, 70, 48), .07, 54)[0]
    yield "rete", net()
    yield "sotto", plate((60, 66, 74), 58, False)[0]
    yield "sgabello", tile((70, 52, 44), .08, 59)[0]
    yield "scala", tile((150, 154, 160), .06, 55)[0]
    im, d = tile((158, 140, 116), .06, 60)
    for y in (0, 8, 16, 24):
        d.line((0, y, 31, y), fill=(120, 104, 84))
        for x in range(4 if y % 16 else 12, 32, 16):
            d.line((x, y, x, y + 7), fill=(120, 104, 84))
    d.line((3, 2, 11, 12, 9, 19, 18, 29), fill=(70, 58, 48))
    yield "toppa", im
    yield "calcinacci", stain(tile((132, 122, 110), .1, 61)[0], (84, 76, 68), 62, 6, 5)
    yield "macerie", stain(plate((104, 104, 106), 56)[0], (50, 48, 50), 57, 8, 6)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    n = 0
    for name, im in all_of():
        im.save(f"{OUT}/laboratorio_{name}.png")
        n += 1
    for name in sorted(os.listdir(os.path.join(ROOT, "games", "lab", "textures"))):
        to = f"{OUT}/{name}"
        if not os.path.lexists(to):
            os.symlink(f"../../lab/textures/{name}", to)
    print(n, "pictures")
