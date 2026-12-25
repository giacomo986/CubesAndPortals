#!/usr/bin/env python3
"""The Lantern, the sentinel of the Secca (games/secca): an anglerfish as big as a harbour, made of wrecks, whose lure is a
lighthouse. Cubes of half a node, in the pieces that move: what does not (corpo), the lower jaw (mandibola), the tail
(coda), a fin (pinna_l, pinna_r), the lure's arm (braccio), the lighthouse (faro), its light (lume), a length of the chains
that hold it (catena), the heart (nocciolo).

    tools/make_lanterna.py            (needs Python, numpy and PIL)

Its nose is to the model's -z, its middle at 0. Each piece turns about a point of its own (PIVOTS), which is its model's 0:
lanterna.luau has the same ones. Every face is painted in a picture, two pixels to a cube, darker where cubes crowd round
it. Also written: schiena.luau, how high its back is at every node, for the blocks one walks on up there."""
import json
import math
import os
import struct
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(HERE), "games", "secca", "mods", "secca")
rng = np.random.default_rng(3)
NOI = rng.random((64, 64, 64))
PAL = {"wood0": (92, 66, 46), "wood1": (74, 53, 39), "wood2": (112, 84, 58), "wood3": (58, 44, 36), "beam": (42, 33, 29), "moss": (52, 84, 72),
       "bone": (206, 192, 160), "bone2": (164, 150, 124), "sail": (152, 142, 124), "sail2": (112, 106, 98), "iron": (64, 68, 76), "red": (156, 40, 34),
       "white": (216, 208, 192), "stone": (90, 92, 94), "lamp": (255, 214, 130), "eye": (150, 224, 232), "gold": (255, 186, 60), "throat": (92, 34, 28), "rust": (124, 74, 46),
       "flesh": (128, 52, 34), "coat": (146, 96, 54), "coat2": (112, 72, 42), "lining": (190, 160, 116), "brass": (188, 142, 66)}
NAMES = list(PAL)
IX = {n: i + 1 for i, n in enumerate(NAMES)}
RGB = np.array([(0, 0, 0)] + [PAL[n] for n in NAMES], float)
GLOWS = {IX["lamp"], IX["gold"], IX["eye"]}
H = .5
PX = 2


def noise(i, j, k):
    return NOI[np.mod(i, 64), np.mod(j, 64), np.mod(k, 64)]


class Grid:
    def __init__(self, lo, hi):
        self.o = np.array(lo, float)
        self.n = tuple(int(round((b - a) / H)) for a, b in zip(lo, hi))
        self.g = np.zeros(self.n, np.uint8)
        self.ax = [self.o[i] + (np.arange(self.n[i]) + .5) * H for i in range(3)]

    def bar(self, p, q, r0, r1, m):
        p, q = np.array(p, float), np.array(q, float)
        r = max(r0, r1) + H
        lo = np.maximum(((np.minimum(p, q) - r - self.o) / H).astype(int), 0)
        hi = np.minimum(((np.maximum(p, q) + r - self.o) / H).astype(int) + 1, self.n)
        if (hi <= lo).any():
            return
        s = tuple(slice(a, b) for a, b in zip(lo, hi))
        x, y, z = np.meshgrid(*[a[c] for a, c in zip(self.ax, s)], indexing="ij")
        d = q - p
        t = np.clip(((x - p[0]) * d[0] + (y - p[1]) * d[1] + (z - p[2]) * d[2]) / max((d * d).sum(), 1e-6), 0, 1)
        e = np.sqrt((x - p[0] - t * d[0]) ** 2 + (y - p[1] - t * d[1]) ** 2 + (z - p[2] - t * d[2]) ** 2)
        self.g[s][e < r0 + (r1 - r0) * t] = IX[m]

    def sheet(self, a, b, c, d, m0, m1, holes=.2, seed=0):
        """A torn sail between the edges a-b and c-d."""
        a, b, c, d = (np.array(v, float) for v in (a, b, c, d))
        n = int(max(np.linalg.norm(c - a), np.linalg.norm(d - b), 1) / H * 1.6)
        k = int(max(np.linalg.norm(b - a), np.linalg.norm(d - c), 1) / H * 1.6)
        for u in range(n + 1):
            for v in range(k + 1):
                f, g = u / n, v / k
                if noise(u // 5 + seed, v // 7, 3) * (.35 + g) > 1 - holes:
                    continue
                p = (a + (c - a) * f) * (1 - g) + (b + (d - b) * f) * g
                i = tuple(((p - self.o) / H).astype(int))
                if all(0 <= i[q] < self.n[q] for q in range(3)) and not self.g[i]:
                    self.g[i] = IX[m0 if (v // 6) % 2 else m1]


# ---------------------------------------------------------------- the shape: x ahead, y to its left, z up
XS = [-62, -50, -32, -12, 8, 24, 36, 43]


def hh(x): return np.interp(x, XS, [1.5, 5, 10, 17, 22, 22, 17, 9])
def hw(x): return np.interp(x, XS, [1, 3, 8, 14, 18, 18.5, 15, 9])


ZM, LX, BASE, TOP = -2., 60, 6, 29
def top(x): return ZM + x * .42
def low(x): return ZM - x * .40


PIVOTS = {"corpo": (0, 0, 0), "mandibola": (-2, 0, ZM), "coda": (-46, 0, 0), "pinna_l": (0, 15, -7), "pinna_r": (0, -15, -7),
          "braccio": (12, 0, 20), "faro": (LX, 0, 45), "lume": (LX, 0, 45), "catena": (0, 0, 0), "nocciolo": (-8, 0, -3)}


def hull():
    f = Grid((-90, -34, -34), (75, 34, 61))
    g = f.g
    x, y, z = np.meshgrid(*f.ax, indexing="ij")
    xe = np.where(z < ZM, x - 5, x)
    rad = (np.abs(y / hw(xe)) ** 2.4 + np.abs(z / hh(xe)) ** 2.4) ** (1 / 2.4)
    inn = (np.abs(y / np.maximum(hw(xe) - 2, .1)) ** 2.4 + np.abs(z / np.maximum(hh(xe) - 2, .1)) ** 2.4) ** (1 / 2.4)
    body = (rad < 1) & (xe > -62) & (xe < 43)
    hollow = (inn < 1) & (x > -12)
    mouth = (x > 0) & (z < top(x)) & (z > low(x))
    ii, jj, kk = np.meshgrid(*[np.arange(n) for n in f.n], indexing="ij")
    half = (jj > f.n[1] // 2)
    row = kk // 3
    seg = (ii + (noise(row, 5, half * 9) * 40).astype(int)) // 16
    tone = noise(seg, row, half * 7)
    col = np.select([tone < .28, tone < .5, tone < .74], [IX["wood0"], IX["wood1"], IX["wood2"]], IX["wood3"]).astype(np.uint8)
    slow = np.sin(x * .16 + 1) + np.sin(z * .23) + np.sin((x + z) * .11 + y * .1)
    col[(slow > 1.35) & (noise(ii // 2, jj // 2, kk // 2) > .35)] = IX["moss"]
    col[(kk % 3 == 0) & (noise(ii // 4, row, 11) > .55)] = IX["wood3"]
    shell = body & ~mouth & ~hollow
    g[shell] = col[shell]
    g[shell & (tone > .955) & (rad > .9)] = 0
    back = body & hollow & ~mouth & (x < 0)
    g[back & (x < -10)] = IX["throat"]
    lining = (inn >= 1) & (inn < 1.05) & body & ~mouth & (x > -12)
    g[lining] = np.where(noise(ii // 3, jj // 3, kk // 3) < .4, IX["throat"], IX["flesh"])[lining]
    ribs = lining & (ii % 14 < 3)                                                # what it is hung on, inside
    g[ribs] = IX["wood0"]
    rib = (np.mod(ii, 18) < 3) & (rad >= 1) & (rad < 1 + 1.1 / np.maximum(hh(xe), 3)) & (xe > -58) & (xe < 41) & ~mouth
    g[rib] = IX["beam"]
    lip = body & ~hollow & (x > 1) & ((np.abs(z - top(x)) < 1.3) | (np.abs(z - low(x)) < 1.3)) & ~mouth
    g[lip] = IX["beam"]
    # A field of portholes along its flanks: what were ships.
    ports = shell & (rad > .93) & (np.mod(ii, 26) < 4) & (np.abs(np.mod(kk, 34) - 14) < 2) & (np.abs(y) > hw(xe) * .7) & (x < 14)
    g[ports] = IX["iron"]
    R = np.random.default_rng(7)

    def edge(xx, zz, off=0): return float(hw(xx - off)) * max(0, 1 - abs(zz / float(hh(xx - off))) ** 2.4) ** (1 / 2.4)
    jaw = Grid((-90, -34, -34), (75, 34, 61))                                     # the lower teeth go with the jaw
    lower = (z < ZM - .5) & (z < low(np.maximum(x, -2))) & (x > -2 + (ZM - z) * .55)
    jaw.g[lower] = g[lower]
    g[lower] = 0
    for s in (-1, 1):
        for n, xx in enumerate(np.arange(9, 41, 3.1)):
            z0 = top(xx)
            y0 = edge(xx, z0) - 1
            long = 4.5 + R.random() * 5 + (xx > 30) * 2
            f.bar((xx, s * y0, z0 + 1), (xx + 1.5, s * (y0 - 1.5), z0 - long), 1.05, .3, "bone" if n % 3 else "bone2")
        for n, xx in enumerate(np.arange(12, 47, 3.4)):
            z0 = low(xx)
            y0 = edge(xx, z0, 5) - 1
            long = 6 + R.random() * 6 + (xx > 34) * 3
            jaw.bar((xx, s * y0, z0 - 1), (xx + 2.5, s * (y0 - 1), z0 + long), 1.25, .3, "bone" if n % 4 else "rust")
    for yy in np.arange(-6, 6.1, 4):
        xf = 41.5 - abs(yy) * .25
        f.bar((xf - 1, yy, 12), (xf + 1, yy * .9, 4 + R.random() * 3), 1.3, .3, "bone")
        jaw.bar((xf + 3.5, yy + 1, -12), (xf + 6, yy, -4 + R.random() * 5), 1.5, .3, "bone")
    for s in (-1, 1):                                                             # the eyes, great portholes
        for r0, m, out in ((4.6, "iron", 0), (3.5, "eye", 1.0), (1.5, "beam", 3.6)):
            f.bar((25, s * 15, 13), (25, s * (17 + out), 13), r0, r0, m)
    prev = None                                                                   # masts and sails down its back
    for n, xx in enumerate((-46, -37, -28, -19)):
        z0 = float(hh(xx)) - 1
        long = (9, 14, 18, 20)[n]
        a, b = (xx, 4.5 * (-1) ** n, z0), (xx - 6, (n % 2 - .5) * 9, z0 + long)
        f.bar(a, b, 1.0, .5, "beam")
        c = [a[i] + (b[i] - a[i]) * .7 for i in range(3)]
        f.bar((c[0], c[1] - 5, c[2]), (c[0], c[1] + 5, c[2] + 1), .55, .4, "wood2")
        f.sheet((c[0], c[1] - 4.5, c[2]), (c[0] + 1.5, c[1] - 3.5, c[2] - 6), (c[0], c[1] + 4.5, c[2] + 1), (c[0] + 1.5, c[1] + 3.5, c[2] - 5), "sail", "sail2", .3, n)
        prev = (a, b)
    tail = Grid((-90, -34, -34), (75, 34, 61))
    behind = x < -46
    tail.g[behind] = g[behind]
    g[behind] = 0
    prev = None
    for n in range(7):
        t = -1.05 + n * .35
        a, b = (-58, 0, t * 3), (-60 - 24 * math.cos(t), (n % 2) * 1.5, 24 * math.sin(t))
        tail.bar(a, b, 1.0, .45, "beam")
        if prev:
            tail.sheet(prev[0], prev[1], a, b, "sail2", "sail", .34, n + 20)
        prev = (a, b)
    fins = {}
    for s, name in ((1, "pinna_l"), (-1, "pinna_r")):
        w = Grid((-90, -34, -34), (75, 34, 61))
        prev = None
        for n in range(5):
            a, b = (2 - n * 3, s * 15.5, -7 - n * .5), (4 - n * 8, s * (31 - n * .8), -17 + n * 2.2)
            w.bar(a, b, .95, .45, "beam")
            if prev:
                w.sheet(prev[0], prev[1], a, b, "sail", "sail2", .3, n + 40 + s)
            prev = (a, b)
        fins[name] = w
    f.bar((9, -4.5, 19), (15, -4.5, 21), 2.2, 1.6, "iron")
    f.bar((9, 4.5, 19), (15, 4.5, 21), 2.2, 1.6, "iron")
    return {"corpo": f, "mandibola": jaw, "coda": tail, **fins}


def lure():
    arm = Grid((4, -6, 14), (70, 6, 56))
    pts = [(12, 0, 20), (17, 0, 33), (26, 0, 44), (39, 0, 49), (52, 0, 49), (LX, 0, 45)]
    for n, (a, b) in enumerate(zip(pts, pts[1:])):
        for dy, dz in ((-.8, 0), (.8, .3), (0, -.8)):
            arm.bar((a[0], dy + a[1], a[2] + dz), (b[0], dy + b[1], b[2] + dz), 1.05 - n * .1, .95 - n * .1, ("beam", "wood1", "wood3")[n % 3])
        arm.bar((a[0] - .3, 0, a[2]), (a[0] + .3, 0, a[2]), 2.1, 2.1, "iron")
    house = Grid((LX - 8, -8, -4), (LX + 8, 8, 44))
    for n in range(int((TOP - BASE) / H)):
        zz = BASE + n * H + .25
        q = n * H / (TOP - BASE)
        house.bar((LX, 0, zz), (LX, 0, zz + .01), 3.7 - 1.5 * q, 3.7 - 1.5 * q, "red" if int(n * H / 4.6) % 2 else "white")
        a = n * .3
        for r in (4.4, 4.0):
            house.bar((LX + math.cos(a) * (r - 1.5 * q), math.sin(a) * (r - 1.5 * q), zz), (LX + math.cos(a) * (r - .4 - 1.5 * q), math.sin(a) * (r - .4 - 1.5 * q), zz), .5, .5, "iron")
    for n, zz in enumerate((9, 14, 19.5, 25)):                                    # its windows
        a = n * 1.9
        house.bar((LX + math.cos(a) * 2, math.sin(a) * 2, zz), (LX + math.cos(a) * 3.6, math.sin(a) * 3.6, zz + .6), .75, .75, "beam")
    house.bar((LX, 0, BASE - 3), (LX, 0, BASE), 1.5, 5, "stone")
    house.bar((LX, 0, BASE - 7), (LX, 0, BASE - 3), .5, 2, "stone")
    house.bar((LX, 0, TOP), (LX, 0, TOP + .5), 3.6, 3.6, "iron")
    house.bar((LX, 0, TOP + 1), (LX, 0, TOP + 4), 1.2, 1.2, "iron")
    for a in range(6):
        c, s = 2.4 * math.cos(a * 1.047), 2.4 * math.sin(a * 1.047)
        house.bar((LX + c, s, TOP), (LX + c, s, TOP + 4.5), .3, .3, "iron")
    house.bar((LX, 0, TOP + 4.6), (LX, 0, TOP + 8), 3.1, .5, "red")
    light = Grid((LX - 4, -4, TOP), (LX + 4, 4, TOP + 6))
    light.bar((LX, 0, TOP + 1.2), (LX, 0, TOP + 3.8), 1.9, 1.9, "lamp")
    link = Grid((-2, -2, -2), (2, 2, 16))
    for i in range(14):
        a, b = np.array((0, 0, i)), np.array((0, 0, i + .7))
        o = np.array((0, .5, 0)) if i % 2 else np.array((.5, 0, 0))
        link.bar(a - o, b - o, .4, .4, "iron")
        link.bar(a + o, b + o, .4, .4, "iron")
    heart = Grid((-13, -5, -8), (-3, 5, 2))
    heart.bar((-9, 0, -3), (-7, 0, -3), 3.2, 3.2, "gold")
    return {"braccio": arm, "faro": house, "lume": light, "catena": link, "nocciolo": heart}


def rest():
    """A tooth of wrecks, which bites up out of the mist; the jacket on the old ship, its sleeves too long for a robot;
    the lamp's burner, the tenth piece of the machine, as it is held (its length to -z)."""
    R = np.random.default_rng(11)
    tooth = Grid((-5, -5, 0), (5, 5, 16))
    tooth.bar((0, 0, 0), (1.2, 0, 15), 2.4, .3, "bone")
    for a in range(5):
        c, s = math.cos(a * 1.26), math.sin(a * 1.26)
        tooth.bar((c * 2.6, s * 2.6, 0), (c * 1.2, s * 1.2, 7 + 5 * R.random()), 1.1, .3, ("beam", "wood0", "rust", "wood1", "bone2")[a])
    for zz in (3, 6.5):
        tooth.bar((-1.6, -2.6, zz), (1.6, 2.6, zz + 1), .5, .5, "iron")
    coat = Grid((-4, -7, 3), (4, 7, 16))                                          # x ahead, z up, in tenths of a node
    x, y, z = np.meshgrid(*coat.ax, indexing="ij")
    body = (np.abs(y) < 3 + (13 - z) * .06) & (x < 2.5) & (x > -2.6) & (z > 5) & (z < 13)
    coat.g[body & ~((np.abs(y) < 2.4) & (np.abs(x) < 2) & (z < 12.6))] = IX["coat"]
    coat.g[body & (np.abs(y) < .6) & (x > 1.9)] = IX["lining"]                    # open down the front
    coat.g[body & (z < 5.6)] = IX["coat2"]
    coat.g[(np.abs(y) < 2.2) & (np.abs(y) > 1.3) & (x < 2) & (x > -2.4) & (z > 12.4) & (z < 14)] = IX["coat2"]
    for s in (-1, 1):
        sleeve = (np.abs(y * s - 3.9) < 1.05) & (np.abs(x) < 1.15) & (z > 3.4) & (z < 12.8)
        coat.g[sleeve & ~((np.abs(y * s - 3.9) < .6) & (np.abs(x) < .7) & (z < 5))] = IX["coat"]
        coat.g[sleeve & (z < 4.4)] = IX["coat2"]
        coat.g[sleeve & (z > 8) & (z < 9)] = IX["lining"]                         # a patch at the elbow
    burner = Grid((-1, -4, -4), (12, 4, 4))
    x, y, z = np.meshgrid(*burner.ax, indexing="ij")
    r = np.sqrt(y ** 2 + z ** 2)
    burner.g[(r < 1.2) & (x < 5)] = IX["iron"]
    burner.g[(r < 3) & (np.abs(x - 5) < .8)] = IX["brass"]
    burner.g[(r < 3) & (r > 2) & (np.abs(x - 10) < .8)] = IX["brass"]
    burner.g[(r < 1.8) & (x > 5.8) & (x < 10.6)] = IX["lamp"]
    for a in range(4):
        burner.g[(np.abs(y - 2.4 * math.cos(a * 1.571 + .785)) < .55) & (np.abs(z - 2.4 * math.sin(a * 1.571 + .785)) < .55) & (x > 5) & (x < 10.6)] = IX["brass"]
    return {"lanterna_dente": tooth, "giacca": coat, "chiave_faro_held": burner}


# ---------------------------------------------------------------- to a model
def quads(grid):
    """The faces that show, side by side in one plane made one: axis, way, at, a, b, w, h, glowing, and each cube's colour in it."""
    g = np.pad(grid.g, 2)
    full = g > 0
    out = []
    for axis in range(3):
        u, v = (axis + 1) % 3, (axis + 2) % 3
        for way in (1, -1):
            open_ = full & ~np.roll(full, -way, axis)
            ahead = np.roll(full, -way, axis)
            # How crowded the air before the face is: its own light.
            crowd = np.zeros(g.shape, np.float32)
            for du in (-1, 0, 1):
                for dv in (-1, 0, 1):
                    crowd += np.roll(np.roll(ahead, du, u), dv, v)
            crowd += 1.5 * np.roll(ahead, -way, axis) + np.roll(ahead, -2 * way, axis) if g.shape[axis] > 8 else 0
            shade = 1 - .62 * np.minimum(crowd / 8, 1)
            layers = np.unique(np.nonzero(open_)[axis])
            for at in layers:
                mask = np.take(open_, at, axis)
                cols = np.take(g, at, axis)
                sh = np.take(shade, at, axis)
                if axis == 1:                                                     # take() leaves them z before x: u is z, v is x
                    mask, cols, sh = mask.T, cols.T, sh.T
                lit = np.isin(cols, list(GLOWS))
                for a, b in np.argwhere(mask):
                    if not mask[a, b]:
                        continue
                    k = lit[a, b]
                    h = 1
                    while h < 60 and mask[a, b + h] and lit[a, b + h] == k:
                        h += 1
                    w = 1
                    while w < 60 and mask[a + w, b:b + h].all() and (lit[a + w, b:b + h] == k).all():
                        w += 1
                    out.append((axis, way, at - 2, a - 2, b - 2, w, h, bool(k), cols[a:a + w, b:b + h].copy(), sh[a:a + w, b:b + h].copy()))
                    mask[a:a + w, b:b + h] = False
    return out


SIZE = {"giacca": .1, "chiave_faro_held": .03}                                  # these two are made ten times and thirty times too big


def write(stem, grid, pivot):
    """A model, or two halves of one where it has more corners than sixteen bits can name."""
    qs = quads(grid)
    if len(qs) > 16000:
        def ahead(q): return q[2] if q[0] == 0 else q[4] if q[0] == 1 else q[3]
        qs.sort(key=ahead)
        half = len(qs) // 2
        one(stem, grid, pivot, qs[:half])
        one(stem + "_a", grid, pivot, qs[half:])
    else:
        one(stem, grid, pivot, qs)


def one(stem, grid, pivot, qs):
    wide = 1024 if len(qs) > 3000 else 256
    order = sorted(range(len(qs)), key=lambda n: (-qs[n][6], -qs[n][5]))
    places, x, y, tall = {}, 0, 0, 0
    for n in order:
        w, h = qs[n][5] * PX + 2, qs[n][6] * PX + 2
        if x + w > wide:
            x, y, tall = 0, y + tall, 0
        places[n] = (x, y)
        x, tall = x + w, max(tall, h)
    im = np.zeros((y + tall, wide, 3), np.uint8)
    R = np.random.default_rng(5)
    for n, (px, py) in places.items():
        _, _, _, _, _, w, h, lit, cols, sh = qs[n]
        c = RGB[cols]                                                             # w, h, 3
        k = sh * (0.9 + .2 * R.random(sh.shape)) if not lit else np.ones(sh.shape)
        big = np.repeat(np.repeat(c * k[..., None], PX, 0), PX, 1)
        if not lit:                                                               # each cube's own edge
            big[::PX, :] *= .86
            big[:, ::PX] *= .86
        big = np.pad(np.clip(big, 0, 255).astype(np.uint8), ((1, 1), (1, 1), (0, 0)), mode="edge")
        im[py:py + h * PX + 2, px:px + w * PX + 2] = big.transpose(1, 0, 2)
    Image.fromarray(im).save(os.path.join(OUT, stem + ".png"))
    height, width = im.shape[:2]
    bins, views, accessors = [bytearray()], [], []

    def new(raw, kind, typ, count, **more):
        if len(bins[-1]) + len(raw) + 4 > 1 << 20:
            bins.append(bytearray())
        data = bins[-1]
        data.extend(bytes(-len(data) % 4))
        views.append({"buffer": len(bins) - 1, "byteOffset": len(data), "byteLength": len(raw)})
        data.extend(raw)
        accessors.append({"bufferView": len(views) - 1, "componentType": kind, "type": typ, "count": count, **more})
        return len(accessors) - 1

    prims, materials = [], []
    piv = np.array(pivot, float)
    for lit in (False, True):
        pos, nrm, uv, idx = [], [], [], []
        for n, (axis, way, at, a, b, w, h, shines, _, _) in enumerate(qs):
            if shines != lit:
                continue
            px, py = places[n]
            first = len(pos)
            corners = [((a, b), (0, 0)), ((a + w, b), (w, 0)), ((a + w, b + h), (w, h)), ((a, b + h), (0, h))]
            for (p, q), (s, t) in corners if way > 0 else corners[::-1]:
                c, d = [0, 0, 0], [0, 0, 0]
                c[axis], c[(axis + 1) % 3], c[(axis + 2) % 3] = at + (way > 0), p, q
                d[axis] = way
                e = (grid.o + np.array(c) * H - piv) * SIZE.get(stem, 1)
                pos.append((-e[1], e[2], -e[0]))                                  # ahead is -z, its left is -x
                nrm.append((-d[1], d[2], -d[0]))
                uv.append(((px + 1 + s * PX) / width, (py + 1 + t * PX) / height))
            idx += [first, first + 1, first + 2, first, first + 2, first + 3]
        if not pos:
            continue
        assert len(pos) < 65536, (stem, len(pos))
        P = np.array(pos, np.float32)
        att = {"POSITION": new(P.tobytes(), 5126, "VEC3", len(P), min=P.min(0).tolist(), max=P.max(0).tolist()),
               "NORMAL": new(np.array(nrm, np.float32).tobytes(), 5126, "VEC3", len(P)),
               "TEXCOORD_0": new(np.round(np.array(uv) * 65535).astype(np.uint16).tobytes(), 5123, "VEC2", len(P), normalized=True)}
        prims.append({"attributes": att, "indices": new(np.array(idx, np.uint16).tobytes(), 5123, "SCALAR", len(idx)), "material": len(materials)})
        materials.append({"name": stem + ("_glow" if lit else "_cubes"), "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": .9},
                          **({"emissiveFactor": [1, 1, 1], "emissiveTexture": {"index": 0}} if lit else {})})
    names = [stem + ("" if n == 0 else f"_{n + 1}") + ".bin" for n in range(len(bins))]
    for name, data in zip(names, bins):
        open(os.path.join(OUT, name), "wb").write(data)
    doc = {"asset": {"version": "2.0", "generator": "make_lanterna.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": stem, "mesh": 0}],
           "meshes": [{"primitives": prims}], "materials": materials, "textures": [{"source": 0, "sampler": 0}], "images": [{"uri": stem + ".png"}],
           "samplers": [{"magFilter": 9728, "minFilter": 9728, "wrapS": 33071, "wrapT": 33071}],
           "buffers": [{"uri": n, "byteLength": len(d)} for n, d in zip(names, bins)], "bufferViews": views, "accessors": accessors}
    json.dump(doc, open(os.path.join(OUT, stem + ".gltf"), "w"), separators=(",", ":"))
    print(stem, len(qs), "faces", im.shape, [len(b) for b in bins], os.path.getsize(os.path.join(OUT, stem + ".png")))


def back(f):
    """Its back, a node at a time: the highest cube of the hull there is along the middle, as a node's top in halves."""
    g = f.g > 0
    rows = []
    for x in range(-44, 42):
        i = int((x - f.o[0]) / H)
        row = []
        for y in range(-14, 14):
            j = int((y - f.o[1]) / H)
            limit = int((float(hh(x)) + 2 - f.o[2]) / H)
            tops = [np.max(np.nonzero(g[a, b, :limit])[0], initial=-1) for a in (i, i + 1) for b in (j, j + 1)]
            t = (np.sort(tops)[1] + 1) * H + f.o[2]
            row.append(round(t * 2) if t > 0 and t > float(hh(x)) * .55 else -1)
        rows.append(row)
    text = ["--!strict", "-- Written by tools/make_lanterna.py: how high the Lantern's back is, in half nodes over its middle, by nodes ahead of it",
            "-- (from FROM on) and to its left (from SIDE on); -1 where it falls away.", "return { FROM = -44, SIDE = -14, UP = {"]
    text += ["    { " + ", ".join(map(str, r)) + " }," for r in rows]
    open(os.path.join(OUT, "schiena.luau"), "w").write("\n".join(text) + "\n} }\n")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    parts = {**hull(), **lure()}
    back(parts["corpo"])
    for name, grid in parts.items():
        write("lanterna_" + name, grid, PIVOTS[name])
    for name, grid in rest().items():
        write(name, grid, (0, 0, 0))
