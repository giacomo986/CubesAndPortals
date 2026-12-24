#!/usr/bin/env python3
"""The cemetery's block and item pictures (games/cimitero/textures), drawn by rule: 16x16 doubled to the
32 px every pack here uses, seeded, so running it again makes the same files.

    python3 tools/make_cimitero_textures.py [court]    (these two alone)
"""
import os
import random
import sys

from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "games", "cimitero", "textures")
N = 16


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


def speckle(base, spread, rng, fleck=None, odds=.06):
    im = Image.new("RGB", (N, N))
    for y in range(N):
        for x in range(N):
            c = fleck if fleck and rng.random() < odds else base
            im.putpixel((x, y), shade(c, 1 + rng.uniform(-spread, spread)))
    return im


def blobs(im, colour, count, size, rng):
    for _ in range(count):
        cx, cy, r = rng.randrange(N), rng.randrange(N), rng.uniform(1, size)
        for y in range(N):
            for x in range(N):
                dx, dy = min(abs(x - cx), N - abs(x - cx)), min(abs(y - cy), N - abs(y - cy))
                if dx * dx + dy * dy <= r * r:
                    im.putpixel((x, y), shade(colour, 1 + rng.uniform(-.1, .1)))
    return im


def stones(base, joint, rows, wide, rng, spread=.1):
    """Courses of cut stone, each a shade of its own, lit along the top and dark below."""
    im = Image.new("RGB", (N, N), joint)
    high = N // rows
    for r in range(rows):
        off = (wide // 2) * (r % 2)
        tone = {}
        for y in range(high - 1):
            for x in range(N):
                b = (x + off) // wide % (N // wide)
                if (x + off) % wide == wide - 1:
                    continue
                k = tone.setdefault(b, rng.uniform(.88, 1.1)) * (1 + rng.uniform(-spread, spread) * .6)
                k *= 1.14 if y == 0 else .88 if y == high - 2 else 1
                im.putpixel((x, r * high + y), shade(base, k))
    return im


def slab(base, joint, rng, half=False):
    im = speckle(base, .07, rng)
    for i in range(N):
        for x, y in ((i, 0), (0, i)) + (((i, 8), (8 if i < 8 else 4, i)) if half else ()):
            im.putpixel((x, y), shade(joint, rng.uniform(.9, 1.1)))
    return im


def planks(base, rng, rows=4):
    im = Image.new("RGB", (N, N))
    for y in range(N):
        tone = random.Random(y // (N // rows) + rng.randrange(1)).uniform(.88, 1.08)
        for x in range(N):
            k = tone * (1 + rng.uniform(-.06, .06)) * (.62 if y % (N // rows) == 0 else 1)
            im.putpixel((x, y), shade(base, k))
    return im


def skulls(rng):
    im = blobs(speckle((78, 70, 78), .12, rng), (58, 52, 62), 6, 2, rng)
    art = ("..####..", ".######.", "########", "#..##..#", "#..##..#", "###..###", ".######.", ".#.##.#.")
    for ox, oy in ((0, 0), (8, 0), (4, 8), (12, 8)):
        k = rng.uniform(.88, 1.08)
        for y, row in enumerate(art):
            for x, ch in enumerate(row):
                im.putpixel(((ox + x) % N, oy + y), shade((214, 206, 188), k * (1.05 - y * .03)) if ch == "#" else
                            (34, 28, 40) if 2 < y < 6 and 0 < x < 7 else im.getpixel(((ox + x) % N, oy + y)))
    return im


def bones(rng):
    im = speckle((92, 84, 88), .14, rng)
    for y in range(0, N, 4):
        x = rng.randrange(4)
        while x < N:
            c, n = shade((208, 199, 178), rng.uniform(.85, 1.05)), rng.randrange(5, 8)
            for i in range(n):
                im.putpixel(((x + i) % N, y + 1), c)
                im.putpixel(((x + i) % N, y + 2), shade(c, .78))
            for i in (0, n - 1):
                im.putpixel(((x + i) % N, y), c)
                im.putpixel(((x + i) % N, y + 3), shade(c, .7))
            x += n + 1
    return im


def glass(c, rng):
    im = Image.new("RGB", (N, N))
    for y in range(N):
        for x in range(N):
            lead = x in (0, 15) or y in (0, 15) or (x + y) % 16 == 8 or (x - y) % 16 == 8
            im.putpixel((x, y), (38, 32, 48) if lead else shade(c, 1.12 - (x + y) * .012 + rng.uniform(-.05, .05)))
    return im


def lantern(c, rng):
    im = Image.new("RGB", (N, N))
    for y in range(N):
        for x in range(N):
            rim = min(x, y, 15 - x, 15 - y)
            d = ((x - 7.5) ** 2 + (y - 7.5) ** 2) ** .5
            im.putpixel((x, y), (50, 44, 62) if rim == 0 or (x in (7, 8) and rim < 3) else shade(c, 1.25 - d * .06 + rng.uniform(-.03, .03)))
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    rng = random.Random(1312)
    t = {}
    t["erba_top"] = blobs(speckle((84, 88, 98), .16, rng, (120, 116, 140)), (70, 66, 84), 5, 2, rng)
    earth = blobs(speckle((80, 62, 66), .14, rng, (120, 108, 112), .03), (62, 48, 54), 6, 2, rng)
    t["erba_side"] = earth.copy()
    for x in range(N):
        for y in range(rng.randrange(2, 5)):
            t["erba_side"].putpixel((x, y), shade((84, 88, 98), rng.uniform(.85, 1.15)))
    t["erba_bottom"] = t["erba"] = earth
    t["erba"] = t["erba_side"]
    t["terra"] = earth
    t["ghiaia"] = blobs(blobs(speckle((118, 112, 126), .12, rng), (92, 88, 104), 9, 1.6, rng), (146, 140, 152), 8, 1.4, rng)
    t["lastra"] = slab((142, 136, 154), (92, 86, 104), rng, True)
    t["lastra_scura"] = slab((104, 98, 120), (66, 62, 80), rng, True)
    t["mezza"], t["gradino"] = t["lastra"], t["lastra_scura"]
    t["pietra"] = stones((122, 118, 138), (74, 70, 88), 2, 16, rng)
    t["pietra_scura"] = stones((84, 80, 100), (52, 48, 64), 2, 8, rng)
    t["mattoni"] = stones((126, 120, 142), (78, 72, 92), 4, 8, rng)
    t["mattoni_rotti"] = blobs(stones((112, 108, 128), (66, 62, 80), 4, 8, rng), (62, 74, 70), 4, 2.4, rng)
    t["marmo"] = speckle((226, 222, 234), .03, rng)
    x = 3.0
    for y in range(N):
        x += rng.uniform(-1.2, 1.6)
        for d in (0, 7):
            t["marmo"].putpixel((int(x + d) % N, y), (186, 180, 204))
    t["marmo_scuro"] = stones((150, 142, 168), (100, 94, 116), 2, 16, rng, .05)
    t["stele"] = t["marmo"].copy()
    for y in (3, 6, 8, 10, 12):
        for x in range(2 + (y == 3) * 2, 14 - (y == 3) * 2 - rng.randrange(3)):
            if x % 4 != 1:
                t["stele"].putpixel((x, y), (96, 88, 118))
    t["lapide"] = blobs(speckle((160, 154, 172), .07, rng), (110, 124, 116), 3, 2, rng)
    for y in (4, 6, 8):
        for x in range(4, 12):
            if (x + y) % 5:
                t["lapide"].putpixel((x, y), (104, 98, 118))
    t["lapide_rotta"] = t["croce"] = blobs(speckle((156, 150, 168), .08, rng), (112, 126, 118), 4, 1.8, rng)
    t["ossa"], t["teschio"] = bones(rng), skulls(rng)
    slate = Image.new("RGB", (N, N))
    for y in range(N):
        for x in range(N):
            k = random.Random(((x + (y // 4 % 2) * 2) // 4) * 31 + y // 4).uniform(.85, 1.15)
            slate.putpixel((x, y), shade((72, 68, 98), k * (.6 if y % 4 == 3 or (x + (y // 4 % 2) * 2) % 4 == 3 else 1)))
    t["ardesia"] = slate
    t["assi"], t["panca"], t["bara"] = planks((122, 90, 80), rng), planks((116, 82, 74), rng, 2), planks((126, 80, 66), rng, 2)
    for x, y in ((7, 5), (8, 5), (7, 6), (8, 6), (7, 7), (8, 7), (7, 8), (8, 8), (6, 6), (9, 6)):
        t["bara"].putpixel((x, y), (206, 172, 110))
    trunk = Image.new("RGB", (N, N))
    for x in range(N):
        k = rng.uniform(.75, 1.15)
        for y in range(N):
            trunk.putpixel((x, y), shade((96, 80, 82), k * rng.uniform(.9, 1.1)))
    t["tronco"] = trunk
    t["cipresso"] = blobs(blobs(speckle((44, 74, 70), .2, rng), (30, 54, 54), 9, 1.8, rng), (62, 98, 88), 7, 1.2, rng)
    t["tappeto"] = speckle((156, 38, 70), .08, rng)
    for i in range(0, N, 4):
        for d in range(4):
            t["tappeto"].putpixel(((i + d) % N, (i + d) % N), (196, 120, 70))
    t["bronzo"] = blobs(speckle((198, 140, 80), .06, rng), (110, 150, 128), 4, 2.4, rng)
    metal = speckle((66, 62, 78), .1, rng, (96, 90, 110))
    for n in ("ferro", "ringhiera_x", "ringhiera_z", "palo", "braciere"):
        t[n] = metal
    t["braciere_acceso"] = metal.copy()
    for y in range(7):
        for x in range(N):
            t["braciere_acceso"].putpixel((x, y), shade((150, 215, 255), rng.uniform(.8, 1.15)))
    for n, c in (("viola", (170, 96, 236)), ("blu", (86, 130, 245)), ("rosso", (235, 66, 96)), ("oro", (255, 204, 110))):
        t["vetro_" + n] = glass(c, rng)
    t["lanterna"], t["lanterna_piccola"] = lantern((214, 192, 255), rng), lantern((190, 168, 246), rng)
    t["candela"] = speckle((246, 228, 190), .05, rng)
    t["fiamma"] = speckle((190, 140, 255), .2, rng, (240, 220, 255), .2)
    t["fiore"] = speckle((176, 130, 226), .14, rng, (226, 196, 250), .15)
    t["acqua"] = blobs(speckle((36, 38, 62), .1, rng), (50, 54, 84), 5, 2, rng)
    for name, im in t.items():
        im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, f"cimitero_{name}.png"))
    # The items, with a clear ground.
    for name, blade, edge in (("pala", (120, 114, 134), (176, 170, 190)), ("pala_affilata", (150, 142, 178), (224, 196, 255))):
        im = Image.new("RGBA", (N, N))
        for i in range(9):
            im.putpixel((2 + i, 13 - i), (128, 94, 76, 255))
            im.putpixel((2 + i, 14 - i), (92, 66, 56, 255))
        for x, y in ((1, 12), (2, 12), (3, 14), (3, 15)):
            im.putpixel((x, y), (92, 66, 56, 255))
        for y in range(1, 8):
            for x in range(9, 15):
                if abs((x - 11.5) - (4 - y)) < 5 and (x - 9) + (7 - y) > 1:
                    rim = x == 14 or y == 1
                    im.putpixel((x, y), (*(edge if rim else shade(blade, rng.uniform(.92, 1.08))), 255))
        im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, f"cimitero_{name}.png"))
    im = Image.new("RGBA", (N, N))
    for y in range(4, 13):
        for x in range(2, 14):
            im.putpixel((x, y), (*shade((238, 228, 206), rng.uniform(.95, 1.03)), 255))
    for x in range(4, 12):
        im.putpixel((x, 7), (110, 60, 120, 255))
        if x < 10:
            im.putpixel((x, 9), (150, 130, 150, 255))
    for x, y in ((7, 3), (8, 2), (9, 1), (10, 1), (11, 2)):
        im.putpixel((x, y), (190, 60, 90, 255))
    im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, "cimitero_cartellino.png"))
    im = Image.new("RGBA", (N, N))
    for i in range(10):
        for k, c in ((0, (232, 226, 240)), (1, (150, 144, 172))):
            im.putpixel((5 + i, 10 - i + k), (*c, 255))
    for x, y in ((3, 9), (4, 10), (5, 12), (6, 13), (4, 11)):
        im.putpixel((x, y), (214, 172, 96, 255))
    for x, y in ((3, 12), (2, 13), (1, 14)):
        im.putpixel((x, y), (92, 40, 62, 255))
    im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, "cimitero_promessa.png"))
    print(len(t) + 4, "pictures in", os.path.relpath(OUT))


def veil():
    """The bride's veil, in the bag."""
    im = Image.new("RGBA", (N, N))
    for y in range(4, 15):
        w = 3 + (y - 4) // 3
        for x in range(8 - w, 8 + w):
            im.putpixel((x, y), (*((214, 206, 232) if (x + y // 3) % 3 == 0 else (244, 240, 252)), 235 if y < 14 or x % 2 else 0))
    for x in range(5, 11):
        im.putpixel((x, 3), (217, 192, 138, 255))
        im.putpixel((x, 2), ((255, 246, 238) if x % 2 else (230, 184, 79)) + (255,))
    im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, "cimitero_velo_sposa.png"))


def court():
    """The court of the wedding's own two: black roses in their leaves, and the chains that shut it."""
    rng = random.Random(77)
    im = blobs(speckle((34, 38, 44), .22, rng), (24, 28, 34), 7, 2.4, rng)
    for cx, cy in ((3, 4), (11, 2), (7, 9), (13, 11), (2, 13)):
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                d = dx * dx + dy * dy
                if d < 6:
                    c = (150, 44, 92) if d == 0 else (96, 30, 70) if (dx + dy) % 2 else (62, 22, 54)
                    im.putpixel(((cx + dx) % N, (cy + dy) % N), shade(c, rng.uniform(.9, 1.1)))
    im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, "cimitero_rosa.png"))
    im = Image.new("RGB", (N, N))
    for y in range(N):
        for x in range(N):
            im.putpixel((x, y), shade((206, 170, 255) if y % 4 < 2 else (134, 84, 220), rng.uniform(.9, 1.1)))
    im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, "cimitero_catene.png"))


if __name__ == "__main__":
    if sys.argv[1:] == ["veil"]:
        veil()
        sys.exit()
    if sys.argv[1:] != ["court"]:
        main()
    court()
    veil()
