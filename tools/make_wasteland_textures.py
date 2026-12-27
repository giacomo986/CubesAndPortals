#!/usr/bin/env python3
"""The wasteland's block and item pictures (games/wasteland/textures), drawn by rule with the cemetery's
brushes (make_cimitero_textures.py). Seeded, so running it again makes the same files.

    python3 tools/make_wasteland_textures.py
"""
import math
import os
import random

from PIL import Image

from make_cimitero_textures import N, blobs, glass, lantern, planks, shade, speckle, stones

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "games", "wasteland", "textures")
RUST, DARK = (150, 82, 44), (96, 50, 34)


def seen_through(im, pane, crack=255):
    """A pane's picture says itself how much of it is glass: whole, whatever is drawn after it would show through a wall."""
    out = im.convert("RGBA")
    for y in range(N):
        for x in range(N):
            r, g, b = im.getpixel((x, y))
            rim = x in (0, 15) or y in (0, 15)
            if rim or max(r, g, b) < 50:
                a = 255
            elif max(r, g, b) < 60:                                      # knocked out: nothing there
                a = 0
            elif min(r, g, b) > 230:
                a = crack
            else:
                a = min(255, pane + (50 if (x + y) % 11 < 2 else 0))
            out.putpixel((x, y), (r, g, b, a))
    return out


def sheet(c, rng, rust=2, rivets=True):
    """Painted sheet iron: ribs, rivets, rust running down from the seams."""
    im = Image.new("RGB", (N, N))
    for y in range(N):
        for x in range(N):
            k = (1.08, 1.0, .94, .84)[x % 4] * rng.uniform(.95, 1.05) * (.72 if y == 15 else 1.1 if y == 0 else 1)
            im.putpixel((x, y), shade(c, k))
    for _ in range(rust):
        x, y, n = rng.randrange(N), rng.choice((0, 1, 7)), rng.randrange(3, 8)
        for i in range(n):
            for d in range(2 if i < n // 2 else 1):
                im.putpixel(((x + d) % N, (y + i) % N), shade(RUST if i else DARK, rng.uniform(.85, 1.15)))
    if rivets:
        for x in (2, 13):
            for y in (2, 13):
                im.putpixel((x, y), shade(c, .55))
    return im


def drum(c, rng):
    im = Image.new("RGB", (N, N))
    for y in range(N):
        for x in range(N):
            k = (1.12 - abs(x - 5) * .055) * rng.uniform(.95, 1.05) * (.6 if y in (4, 11) else 1.2 if y in (5, 12) else 1)
            im.putpixel((x, y), shade(c, k))
    return blobs(im, RUST, 2, 1.8, rng)


def put(im, pixels, c):
    for x, y in pixels:
        im.putpixel((x, y), c)


def main():
    os.makedirs(OUT, exist_ok=True)
    rng = random.Random(1933)
    t = {}
    sand = speckle((222, 178, 116), .05, rng, (240, 204, 144), .06)
    for y in range(N):                                   # the wind's ripples
        for x in range(N):
            w = (y + round(1.4 * math.sin(x * .785))) % 8
            sand.putpixel((x, y), shade(sand.getpixel((x, y)), .93 if w == 0 else 1.04 if w == 1 else 1))
    t["sabbia"] = sand
    for n, c in (("roccia", (182, 94, 58)), ("roccia_chiara", (212, 140, 88)), ("roccia_scura", (140, 68, 48))):
        im = speckle(c, .06, rng)
        for y in range(N):
            k = random.Random(y // 3 * 7 + len(n)).uniform(.88, 1.1) * (.86 if y % 5 == 4 else 1)
            for x in range(N):
                im.putpixel((x, y), shade(im.getpixel((x, y)), k))
        for _ in range(3):
            x, y = rng.randrange(N), rng.randrange(N)
            for i in range(rng.randrange(2, 5)):
                im.putpixel((x, (y + i) % N), shade(c, .6))
        t[n] = im
    tar = speckle((78, 72, 72), .1, rng, (112, 102, 96), .08)
    t["asfalto"] = blobs(tar.copy(), (150, 122, 90), 1, 1.6, rng)
    t["asfalto_rotto"] = blobs(tar.copy(), (206, 164, 108), 4, 2.4, rng)
    x = 8
    for y in range(N):
        x = (x + rng.choice((-1, 0, 1))) % N
        t["asfalto_rotto"].putpixel((x, y), (40, 36, 38))
    t["asfalto_riga"] = tar.copy()
    for y in range(N):
        for x in range(5, 11):
            if rng.random() < .84:
                t["asfalto_riga"].putpixel((x, y), shade((226, 196, 112), rng.uniform(.85, 1.05)))
    t["cemento"] = blobs(speckle((166, 154, 136), .06, rng), (196, 164, 118), 3, 2, rng)
    t["intonaco"] = blobs(speckle((212, 192, 156), .04, rng), (168, 128, 92), 2, 2.2, rng)
    for n, c, r in (("lamiera", (172, 164, 152), 2), ("lamiera_scura", (92, 84, 80), 2), ("lamiera_bianca", (228, 218, 198), 1),
                    ("lamiera_rossa", (180, 62, 42), 2), ("lamiera_blu", (74, 118, 146), 2), ("lamiera_gialla", (220, 166, 56), 2)):
        t[n] = sheet(c, rng, r)
    t["ruggine"] = blobs(blobs(sheet(RUST, rng, 0), DARK, 5, 2, rng), (188, 112, 58), 4, 1.6, rng)
    tyre = Image.new("RGB", (N, N))
    for y in range(N):
        for x in range(N):
            tyre.putpixel((x, y), shade((58, 54, 56), (.62 if y % 8 in (0, 7) else 1.15 if (x + y % 8) % 4 == 0 else .9) * rng.uniform(.93, 1.07)))
    t["gomma_side"], t["gomma"] = tyre, tyre
    top = speckle((52, 48, 50), .08, rng)
    for y in range(N):
        for x in range(N):
            d = ((x - 7.5) ** 2 + (y - 7.5) ** 2) ** .5
            if d < 3.6:
                top.putpixel((x, y), shade((150, 140, 128) if d > 1.4 else (70, 64, 62), rng.uniform(.9, 1.1)))
            elif 5 < d < 6:
                top.putpixel((x, y), (78, 72, 72))
    t["gomma_top"] = t["gomma_bottom"] = top
    t["trave"] = planks((122, 94, 70), rng, 2)
    t["assi"], t["assi_bianche"], t["assi_grigie"] = (planks((158, 118, 78), rng), planks((236, 226, 204), rng), planks((178, 162, 140), rng))
    blobs(t["assi_bianche"], (186, 168, 140), 2, 1.3, rng)
    t["tegole"] = stones((136, 74, 58), (82, 44, 38), 4, 4, rng)
    eng = sheet((112, 106, 102), rng, 1)
    for y in range(3, 13, 2):
        for x in range(3, 13):
            eng.putpixel((x, y), (60, 56, 56))
    put(eng, ((6, 1), (7, 1), (8, 1), (9, 1)), (206, 90, 52))
    t["motore"] = eng
    box = planks((166, 124, 76), rng)
    for i in range(N):
        for x, y in ((i, 0), (i, 15), (0, i), (15, i), (i, i)):
            box.putpixel((x, y), shade((120, 84, 52), rng.uniform(.9, 1.1)))
    t["cassa"] = box
    bench = planks((142, 104, 70), rng)
    put(bench, [(x, 5) for x in range(3, 10)] + [(3, 4), (3, 6), (9, 4), (10, 4), (10, 6), (9, 6)], (178, 178, 180))
    put(bench, [(12, y) for y in range(8, 14)], (206, 80, 50))
    t["banco"] = bench
    t["barile"], t["barile_rosso"] = drum((92, 120, 106), rng), drum((190, 60, 40), rng)
    for y, row in enumerate(("..##..", ".####.", "##..##", ".####.")):          # a flame, near enough
        for x, ch in enumerate(row):
            if ch == "#":
                t["barile_rosso"].putpixel((5 + x, 6 + y), (250, 206, 90))
    pump = sheet((190, 64, 44), rng, 1)
    put(pump, [(x, y) for x in range(4, 12) for y in range(3, 7)], (52, 50, 54))
    put(pump, [(13, y) for y in range(4, 14)], (36, 34, 36))
    t["pompa"] = pump
    high = sheet((232, 222, 200), rng, 1)
    put(high, [(x, y) for x in range(3, 13) for y in range(4, 9)], (46, 50, 52))
    put(high, ((4, 6), (5, 6), (7, 6), (8, 6), (10, 6), (11, 6)), (240, 190, 90))
    t["pompa_alta"] = high
    sign = sheet((228, 180, 66), rng, 2)
    put(sign, [(x, y) for x in range(3, 13) for y in (4, 8, 12) if (x * y) % 5], (150, 44, 34))
    t["insegna"] = sign
    flag = speckle((164, 42, 34), .08, rng)
    for y in range(N):                                   # one face, three times: the raiders' banner
        for x in range(N):
            if (x % 5 in (1, 3) and y in (5, 6)) or (x % 5 in (1, 2, 3) and y == 9):
                flag.putpixel((x, y), (240, 226, 196))
    t["stendardo"] = flag
    t["passatoia"] = speckle((190, 58, 62), .07, rng)
    for y in range(N):
        for x in (1, 14):
            t["passatoia"].putpixel((x, y), (228, 180, 104))
    t["sedile"] = planks((134, 72, 56), rng, 2)
    t["osso"] = blobs(speckle((232, 218, 188), .05, rng), (202, 180, 144), 3, 1.5, rng)
    c = Image.new("RGB", (N, N))
    for y in range(N):
        for x in range(N):
            c.putpixel((x, y), shade((96, 140, 80), (1.12, 1.0, .8, .95)[x % 4] * rng.uniform(.94, 1.06)))
    for y in range(1, N, 4):
        for x in range(0, N, 4):
            c.putpixel((x, (y + x) % N), (240, 228, 180))
    t["cactus"] = c
    t["fiori_secchi"] = blobs(blobs(speckle((150, 116, 78), .16, rng), (222, 150, 138), 7, 1.5, rng), (244, 220, 196), 6, 1.1, rng)
    t["altare"] = stones((236, 228, 212), (186, 172, 150), 2, 16, rng, .04)
    t["tavolo"] = speckle((240, 234, 222), .03, rng)
    for x in range(0, N, 2):
        t["tavolo"].putpixel((x, 14), (206, 190, 170))
    cake = speckle((248, 236, 226), .03, rng)
    for y in (5, 10):
        for x in range(N):
            cake.putpixel((x, y), (226, 140, 140))
            if x % 3 == 0:
                cake.putpixel((x, y + 1), (226, 140, 140))
    t["torta"] = blobs(cake, (120, 136, 92), 2, 1.6, rng)
    page = planks((142, 90, 66), rng, 2)
    for y in range(2, 14):
        for x in range(3, 13):
            page.putpixel((x, y), shade((246, 236, 208), rng.uniform(.96, 1.02)))
    for y in (4, 6, 8, 10, 12):
        for x in range(4, 9 + rng.randrange(3)):
            page.putpixel((x, y), (92, 74, 74))
        page.putpixel((11, y), (186, 60, 54) if y in (6, 10) else (92, 130, 92))
    t["lista"] = page
    t["olio"] = blobs(blobs(speckle((44, 36, 42), .12, rng), (66, 50, 80), 4, 2, rng), (96, 70, 62), 3, 1.2, rng)
    t["lampada"] = lantern((255, 214, 130), rng)
    t["faro"], t["faro_acceso"] = lantern((190, 186, 172), rng), lantern((255, 236, 180), rng)
    pane = Image.new("RGB", (N, N))
    for y in range(N):
        for x in range(N):
            rim = x in (0, 15) or y in (0, 15)
            pane.putpixel((x, y), (96, 88, 82) if rim else shade((150, 190, 194), 1.2 if (x + y) % 11 < 2 else .95))
    t["vetro"] = pane
    broken = pane.copy()
    for a in range(5):
        x, y = 8.0, 7.0
        dx, dy = rng.uniform(-1, 1), rng.uniform(-1, 1)
        while 0 < x < 15 and 0 < y < 15:
            broken.putpixel((int(x), int(y)), (236, 240, 236))
            x, y = x + dx, y + dy
            if abs(dx) + abs(dy) < .3:
                break
    t["vetro_rotto"] = blobs(broken, (52, 48, 50), 2, 2, rng)
    t["vetro_chiesa"] = glass((246, 186, 92), rng)
    t["fuoco"] = speckle((255, 150, 50), .16, rng, (255, 226, 120), .25)
    t["palo"] = planks((134, 106, 80), rng, 2)
    t["scala"] = t["trave"]
    t["catena"] = t["rete"] = t["spuntone"] = blobs(speckle((124, 114, 106), .1, rng), RUST, 5, 1.6, rng)
    t["isolatore"] = speckle((150, 200, 194), .06, rng)
    t["campana"] = blobs(speckle((190, 138, 70), .06, rng), (122, 150, 118), 3, 2, rng)
    t["croce"] = t["panca"] = t["assi_bianche"]
    t["nastro"] = speckle((244, 230, 222), .04, rng)
    t["barattoli"] = sheet((190, 182, 170), rng, 3, False)
    t["candela"] = speckle((250, 232, 192), .05, rng)
    t["sterpaglia"] = blobs(speckle((176, 140, 84), .2, rng), (124, 94, 56), 6, 1.2, rng)
    t["sasso"] = t["roccia"]
    for name, im in t.items():
        if name.startswith("vetro"):
            im = seen_through(im, {"vetro": 70, "vetro_rotto": 60, "vetro_chiesa": 205}[name], 225)
        im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, f"wasteland_{name}.png"))
    # The items, with a clear ground.
    im = Image.new("RGBA", (N, N))
    for i in range(9):
        for d, k in ((0, 1.1), (1, .8)):
            im.putpixel((3 + i, 12 - i + d), (*shade((172, 166, 160), k), 255))
    put(im, ((11, 4), (12, 4), (10, 3), (10, 2), (11, 1), (13, 4), (14, 3), (14, 2), (11, 5), (12, 5), (10, 4), (13, 5)), (196, 190, 184, 255))
    put(im, ((2, 13), (3, 13), (2, 14), (1, 13), (1, 14)), (190, 62, 42, 255))
    im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, "wasteland_chiave.png"))
    im = Image.new("RGBA", (N, N))
    for y in range(2, 15):
        for x in range(3, 13):
            im.putpixel((x, y), (*shade((244, 232, 202), rng.uniform(.95, 1.03)), 255))
    for y in (4, 7, 9, 11):
        put(im, [(x, y) for x in range(5, 10)], (96, 76, 76, 255))
    put(im, ((11, 7), (11, 9)), (186, 60, 54, 255))
    im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, "wasteland_lista_invitati.png"))
    im = Image.new("RGBA", (N, N))
    for y in range(N):
        for x in range(N):
            d = ((x - 7.5) ** 2 + (y - 8.5) ** 2) ** .5
            if 3.4 < d < 5.4:
                im.putpixel((x, y), (*shade((246, 198, 84), 1.15 - (x + y) * .02), 255))
    put(im, ((7, 2), (8, 2), (7, 1), (8, 1)), (220, 244, 250, 255))
    im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, "wasteland_fede.png"))
    # The world's key, given at the end: gold, with a red stone in its ring.
    gold, deep, light = (226, 178, 88, 255), (164, 116, 52, 255), (250, 222, 150, 255)
    im = Image.new("RGBA", (N, N))
    for y in range(N):
        for x in range(N):
            d = ((x - 10.5) ** 2 + (y - 4.5) ** 2) ** .5
            if 2.3 < d < 4.3:
                im.putpixel((x, y), light if x + y < 13 else gold if x + y < 17 else deep)
            elif d < 1.3:
                im.putpixel((x, y), (232, 96, 52, 255) if x + y < 15 else (168, 52, 36, 255))
    for i in range(7):
        put(im, ((7 - i, 8 + i),), light if i < 6 else gold)
        put(im, ((8 - i, 8 + i),), deep)
    put(im, ((4, 13), (5, 14), (5, 13), (2, 11), (1, 10), (1, 11)), gold)
    im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, "wasteland_chiave_mondo.png"))
    # What the raiders carry: a pipe wrench, a crowbar, a length of chain.
    steel, dark, red = (190, 184, 176, 255), (112, 104, 98, 255), (178, 59, 59, 255)
    im = Image.new("RGBA", (N, N))
    for i in range(8):
        put(im, ((2 + i, 13 - i), (3 + i, 13 - i)), red if i < 7 else dark)
    put(im, ((10, 5), (11, 5), (10, 4), (11, 4), (11, 3), (12, 3), (12, 2), (13, 2), (13, 3), (9, 4), (9, 3)), steel)
    put(im, ((8, 3), (8, 2), (9, 1), (10, 1), (11, 1)), dark)
    im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, "wasteland_giratubi.png"))
    im = Image.new("RGBA", (N, N))
    for i in range(10):
        put(im, ((2 + i, 13 - i), (3 + i, 13 - i)), (150, 92, 58, 255) if i % 4 == 2 else dark)
    put(im, ((12, 3), (13, 3), (13, 4), (14, 4), (14, 5), (14, 6)), steel)
    im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, "wasteland_piede.png"))
    im = Image.new("RGBA", (N, N))
    for i, (x, y) in enumerate(((3, 2), (5, 3), (7, 4), (9, 5), (10, 7), (11, 9), (11, 11))):
        put(im, ((x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)), steel if i % 2 else dark)
    put(im, [(x, y) for x in range(10, 14) for y in range(12, 15)], (196, 147, 74, 255))
    im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, "wasteland_catena_arma.png"))
    im = Image.new("RGBA", (N, N))
    for i in range(9):
        put(im, ((2 + i, 12 - i), (3 + i, 12 - i)), steel if i > 5 else dark)
    put(im, [(x, y) for x in range(6, 10) for y in range(9, 14)], red)
    put(im, ((6, 10), (7, 10), (8, 10), (9, 10)), (196, 147, 74, 255))
    put(im, ((12, 3), (13, 2), (13, 1), (12, 2), (14, 2), (11, 2)), (255, 160, 60, 255))
    im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, "wasteland_lanciafiamme.png"))
    print(len(t) + 8, "pictures in", os.path.relpath(OUT))


if __name__ == "__main__":
    main()
