#!/usr/bin/env python3
"""The Lantern, the sentinel of the Secca (games/secca): an anglerfish as big as a harbour, made of wrecks, whose lure is a
lighthouse. Cubes of a quarter of a node, in the pieces that move: what does not (corpo, and corpo_a, _b... for the game
draws no model as big), the lower jaw (mandibola), the tail (coda), a fin (pinna_l, pinna_r), the lure's arm (braccio), the
lighthouse (faro), its light (lume), a length of the chains that hold it (catena), the heart (nocciolo).

    tools/make_lanterna.py [where to write [corpo faro]]            (needs Python, numpy and PIL; all of it: a minute)

Its nose is to the model's -z, its middle at 0. Each piece turns about a point of its own (PIVOTS), which is its model's 0:
forma.luau has the same ones. How a face is painted: cubes.py. Also written: schiena.luau, how high its back is at every
node, for the blocks one walks on up there, and corpo.luau, which models its body is."""
import math
import os
import sys

import numpy as np

import cubes

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(HERE), "games", "secca", "mods", "secca")
ONLY = sys.argv[2:]
W3, W0, UP, ACROSS = cubes.boards(0, 3), cubes.boards(0), cubes.boards(2), cubes.boards(2, 3)
CLOTH, METAL, BONE, ROUGH, PLAIN, BRICK = cubes.CLOTH, cubes.METAL, cubes.BONE, cubes.ROUGH, cubes.PLAIN, cubes.BRICK
PAL = {"wood0": (108, 78, 54, W3), "wood1": (86, 62, 45, W3), "wood2": (134, 101, 69, W3), "wood3": (66, 50, 41, W3), "pale0": (146, 128, 102, W3), "pale1": (122, 106, 85, W3),
       "tar0": (52, 45, 43, W3), "tar1": (62, 52, 48, W3), "teal0": (62, 104, 100, W3), "teal1": (50, 84, 84, W3), "rose0": (138, 58, 46, W3), "rose1": (112, 48, 40, W3),
       "chalk0": (176, 166, 144, W3), "chalk1": (150, 140, 120, W3), "slat0": (96, 72, 52, ACROSS), "slat1": (74, 56, 44, ACROSS),
       "beam": (50, 39, 34, W0), "beam2": (72, 55, 44, W0), "mast": (98, 72, 50, UP), "moss": (58, 92, 74, ROUGH), "weed": (70, 104, 58, ROUGH), "weed2": (46, 78, 56, ROUGH),
       "bone": (214, 200, 166, BONE), "bone2": (170, 154, 124, BONE), "shell": (186, 178, 158, ROUGH), "shell2": (120, 116, 108, ROUGH), "gum": (92, 44, 40, ROUGH), "gum2": (70, 36, 35, ROUGH),
       "sail": (164, 153, 132, CLOTH), "sail2": (124, 116, 104, CLOTH), "sail3": (142, 84, 66, CLOTH), "seam": (92, 84, 74, CLOTH), "rope": (158, 130, 86, ROUGH), "rope2": (122, 98, 64, ROUGH),
       "iron": (74, 79, 88, METAL), "iron2": (54, 57, 65, METAL), "rust": (134, 80, 48, METAL), "rust2": (104, 62, 42, METAL), "brass": (192, 146, 70, METAL),
       "red": (164, 46, 38, BRICK), "white": (220, 212, 196, BRICK), "stone": (104, 106, 106, BRICK), "roof": (132, 40, 36, W0), "dark": (26, 24, 26, PLAIN), "glass": (44, 62, 70, PLAIN),
       "flesh": (134, 56, 40, ROUGH), "throat": (92, 34, 30, ROUGH), "vein": (168, 74, 48, ROUGH), "pupil": (14, 20, 24, PLAIN), "lens": (26, 78, 86, PLAIN),
       "lamp": (255, 214, 130, PLAIN), "eye": (150, 224, 232, PLAIN), "eye2": (84, 168, 184, PLAIN), "gold": (255, 186, 60, PLAIN), "gold2": (255, 138, 40, PLAIN), "ember": (168, 58, 24, PLAIN), "window": (214, 150, 70, PLAIN)}
NAMES = list(PAL)
IX = {n: i + 1 for i, n in enumerate(NAMES)}
RGB = np.array([(0, 0, 0)] + [PAL[n][:3] for n in NAMES], float)
KINDS = {IX[n]: PAL[n][3] for n in NAMES}
GLOWS = [IX[n] for n in ("lamp", "eye", "eye2", "gold", "gold2", "ember", "window")]
H = .25
noise = cubes.noise


class Grid:
    def __init__(self, lo, hi, h=H):
        self.o, self.h = np.array(lo, float), h
        self.n = tuple(int(round((b - a) / h)) for a, b in zip(lo, hi))
        self.g = np.zeros(self.n, np.uint8)
        self.ax = [(self.o[i] + (np.arange(self.n[i]) + .5) * h).astype(np.float32) for i in range(3)]

    def part(self, lo, hi):
        """The cubes between two corners: where they are in the lattice, and their middles."""
        a = np.maximum(((np.array(lo, float) - self.o) / self.h).astype(int), 0)
        b = np.minimum(((np.array(hi, float) - self.o) / self.h).astype(int) + 1, self.n)
        s = tuple(slice(p, max(p, q)) for p, q in zip(a, b))
        return s, np.meshgrid(*[v[c] for v, c in zip(self.ax, s)], indexing="ij")

    def bar(self, p, q, r0, r1, m, over=True):
        p, q = np.array(p, float), np.array(q, float)
        r = max(r0, r1) + self.h
        s, (x, y, z) = self.part(np.minimum(p, q) - r, np.maximum(p, q) + r)
        if not x.size:
            return
        d = q - p
        t = np.clip(((x - p[0]) * d[0] + (y - p[1]) * d[1] + (z - p[2]) * d[2]) / max((d * d).sum(), 1e-6), 0, 1)
        e = np.sqrt((x - p[0] - t * d[0]) ** 2 + (y - p[1] - t * d[1]) ** 2 + (z - p[2] - t * d[2]) ** 2)
        here = e < r0 + (r1 - r0) * t
        if not over:
            here &= self.g[s] == 0
        self.g[s][here] = IX[m]

    def disc(self, at, along, r, long, m, inner=0., over=True):
        """A cylinder, or a ring, from `at` on along one axis."""
        lo, hi = np.array(at, float) - r - self.h, np.array(at, float) + r + self.h
        lo[along], hi[along] = min(at[along], at[along] + long), max(at[along], at[along] + long) - self.h * .5
        s, v = self.part(lo, hi)
        u, w = (along + 1) % 3, (along + 2) % 3
        e = (v[u] - at[u]) ** 2 + (v[w] - at[w]) ** 2
        here = (e < r * r) & (e >= inner * inner)
        if not over:
            here &= self.g[s] == 0
        self.g[s][here] = IX[m]

    def box(self, a, r, z, m):
        s, _ = self.part((a[0] + .01, r[0] + .01, z[0] + .01), (a[1] - .01 - self.h * .5, r[1] - .01 - self.h * .5, z[1] - .01 - self.h * .5))
        self.g[s] = IX[m]

    def rope(self, p, q, m="rope", sag=0., over=False):
        """One cube thick, every cube against the last by a face."""
        p, q = np.array(p, float), np.array(q, float)
        n = int(np.linalg.norm(q - p) / self.h * 3) + 2
        last = None
        for k in range(n + 1):
            v = p + (q - p) * k / n
            v[2] -= sag * 4 * (k / n) * (1 - k / n)
            c = [int(t) for t in np.floor((v - self.o) / self.h)]
            last = last or list(c)
            for i in range(3):
                last[i] = c[i]
                if all(0 <= last[j] < self.n[j] for j in range(3)) and (over or not self.g[tuple(last)]):
                    self.g[tuple(last)] = IX[m if sum(last) // 2 % 2 else m + "2" if m + "2" in IX else m]

    def sheet(self, a, b, c, d, m0, m1, holes=.2, seed=0, flat=None):
        """A torn sail between the edges a-b and c-d, sewn of strips; `flat`: all at one place along that axis."""
        a, b, c, d = (np.array(v, float) for v in (a, b, c, d))
        n = int(max(np.linalg.norm(c - a), np.linalg.norm(d - b), 1) / self.h * 1.5)
        k = int(max(np.linalg.norm(b - a), np.linalg.norm(d - c), 1) / self.h * 1.5)
        u, v = np.meshgrid(np.arange(n + 1), np.arange(k + 1), indexing="ij")
        f, g = (u / n)[..., None], (v / k)[..., None]
        p = (a + (c - a) * f) * (1 - g) + (b + (d - b) * f) * g
        if flat is not None:
            p[..., flat[0]] = flat[1]
        torn = noise(u // 9 + seed, v // 12, 3) * (.3 + v / k) > 1 - holes
        torn |= (noise(u // 3 + seed, v // 4, 4) * (.2 + v / k) > 1.02 - holes * .7) | (v / k > .97 - .2 * noise(u // 4, seed, 5))
        i = np.floor((p - self.o) / self.h).astype(int)
        ok = ~torn & ((i >= 0) & (i < np.array(self.n))).all(-1)
        strip = np.where(u % 18 == 0, IX["seam"], np.where(noise(u // 18, v // 26, seed) > .86, IX["sail3"], np.where(noise(u // 18, v // 40, seed + 1) > .5, IX[m0], IX[m1])))
        i, strip = i[ok], strip[ok]
        free = self.g[tuple(i.T)] == 0
        self.g[tuple(i[free].T)] = strip[free]


# ---------------------------------------------------------------- the shape: x ahead, y to its left, z up
XS = [-62, -50, -32, -12, 8, 24, 36, 43]


def hh(x): return np.interp(x, XS, [1.5, 5, 10, 17, 22, 22, 17, 9]).astype(np.float32)
def hw(x): return np.interp(x, XS, [1, 3, 8, 14, 18, 18.5, 15, 9]).astype(np.float32)


ZM, LX, BASE, TOP = -2., 60, 6, 29
def top(x): return ZM + x * .42
def low(x): return ZM - x * .40


def edge(xx, zz, off=0):
    """How far from its middle its side is, there."""
    return float(hw(xx - off)) * max(0, 1 - abs(zz / float(hh(xx - off))) ** 2.4) ** (1 / 2.4)


def edge_up(xx, yy):
    return float(hh(xx)) * max(0, 1 - abs(yy / float(hw(xx))) ** 2.4) ** (1 / 2.4)


PIVOTS = {"corpo": (0, 0, 0), "mandibola": (-2, 0, ZM), "coda": (-46, 0, 0), "pinna_l": (0, 15, -7), "pinna_r": (0, -15, -7),
          "braccio": (12, 0, 20), "faro": (LX, 0, 45), "lume": (LX, 0, 45), "catena": (0, 0, 0), "nocciolo": (-8, 0, -3)}
# What ships it is made of: a piece of each, in what was left of its paint.
SCHEMES = [("wood0", "wood1", "wood2", "wood3"), ("tar0", "tar1", "wood3", "tar0"), ("teal0", "teal1", "teal0", "wood1"), ("wood2", "wood0", "pale1", "wood1"),
           ("rose0", "rose1", "wood1", "rose0"), ("pale0", "pale1", "pale0", "wood2"), ("slat0", "slat1", "slat0", "slat1"), ("chalk0", "chalk1", "pale0", "chalk0")]
LO, HI = (-90, -34, -30), (62, 34, 42)


def tooth(f, p, q, r, m, bend):
    """Curved, on a gum: from its root to its point, bent that way."""
    p, q, bend = (np.array(v, float) for v in (p, q, bend))
    f.bar(p - (q - p) * .05, p + (q - p) * .03, r * 1.3, r * 1.3, "gum2")
    f.bar(p + (q - p) * .03, p + (q - p) * .09, r * 1.22, r * 1.05, "gum")
    last = p
    for n in range(1, 6):
        t = n / 5
        at = p + (q - p) * t + bend * 4 * t * (1 - t)
        f.bar(last, at, r * (1 - (t - .2) * .8), r * (1 - t * .8), m)
        last = at


def hull():
    f = Grid(LO, HI)
    g = f.g
    s, (x, y, z) = f.part((-62, -21, -27), (49, 21, 27))
    v = g[s]
    xe = np.where(z < ZM, x - 5, x)
    long = (xe > -62) & (xe < 43)
    # It tapers by a step at every board and a half, and in there where nobody looks closely it is made of bigger cubes: a
    # tenth of the faces, for the same shape.
    xe = np.floor(xe / 1.5) * 1.5 + .75
    W, T = hw(xe), hh(xe)
    ay, az = np.abs(y), np.abs(z)
    rad = ((ay / W) ** 2.4 + (az / T) ** 2.4) ** (1 / 2.4)
    inn = ((np.abs(np.floor(y) + .5) / np.maximum(W - 2, .1)) ** 2.4 + (np.abs(np.floor(z) + .5) / np.maximum(T - 2, .1)) ** 2.4) ** (1 / 2.4)
    hollow = (inn < 1) & (x > -12)
    mouth = (x > 0) & (z < top(x)) & (z > low(x))
    # Which wreck each cube of its skin is of.
    near = long & (rad > .84) & (rad < 1.12)
    P = np.argwhere(near)
    px, py, pz = x[near], y[near], z[near]
    turn = np.arctan2(pz / T[near], ay[near] / W[near]) * 16
    left = py > 0
    R = np.random.default_rng(23)
    pieces = [(a * 9.5 - 58 + R.uniform(-3, 3), b * 11 - 22 + R.uniform(-3, 3), side) for side in (0, 1) for a in range(11) for b in range(5)]
    best, second, which = np.full(len(px), 1e9, np.float32), np.full(len(px), 1e9, np.float32), np.zeros(len(px), int)
    for n, (a, b, side) in enumerate(pieces):
        far = np.where(left == bool(side), np.abs(px - a) * .8 + np.abs(turn - b) * 1.15, 1e6)
        second = np.minimum(second, np.maximum(far, best))
        which = np.where(far < best, n, which)
        best = np.minimum(best, far)
    of = R.integers(0, len(SCHEMES), len(pieces))
    of[R.random(len(pieces)) < .3] = 0
    lift = R.integers(0, 3, len(pieces))
    flank = pz < T[near] * .62                                                    # its back is walked on: nothing stands out of it there
    skin = rad[near] < 1 + np.where(flank, lift[which], 0) * H / np.maximum(T[near], 4) * 1.4
    row = np.floor(np.where(np.abs(turn) > 14, py, pz) / (3 * H)).astype(int)
    seg = np.floor(px / 6 + noise(row, 5, which)).astype(int)
    tone = noise(seg, row, which)
    lut = np.array([[IX[m] for m in names] for names in SCHEMES])
    col = lut[of[which], np.clip((tone * 4).astype(int), 0, 3)]
    flaked = noise(np.floor(px * 1.3).astype(int), np.floor(pz * 2).astype(int), which) * .6 + noise(np.floor(px * 4).astype(int), np.floor(pz * 4).astype(int), 7) * .4
    col = np.where(flaked > .68, lut[0][np.clip((tone * 4).astype(int), 0, 3)], col)
    slow = np.sin(px * .16 + 1) + np.sin(pz * .23) + np.sin((px + pz) * .11 + py * .1)
    grown = slow + (noise(np.floor(px * 2).astype(int), np.floor(py * 2).astype(int), np.floor(pz * 2).astype(int)) - .5) * 1.6 + np.clip(-pz / 14, 0, 1) * .5
    col = np.where(grown > 1.75, np.where(noise(np.floor(px * 4).astype(int), np.floor(py * 4).astype(int), np.floor(pz * 4).astype(int)) > .5, IX["moss"], IX["weed2"]), col)
    # A strap of iron over the joins, bolted; here and there a net thrown over it all.
    join = second - best
    bolt = (np.floor(px * 4).astype(int) + np.floor(pz * 4).astype(int)) % 7 == 0
    col = np.where((join < .55) & (which % 3 != 1), np.where(bolt, IX["rust"], IX["iron2"]), np.where((join < .4), IX["beam"], col))
    net = (np.floor((px + pz) * 2.8).astype(int) % 7 == 0) | (np.floor((px - pz) * 2.8).astype(int) % 7 == 0)
    thrown = np.sin(px * .13 + left * 2.1) + np.sin(pz * .19 + px * .05 + left) > 1.25
    col = np.where(net & thrown & flank, IX["rope2"], col)
    skins, cols = np.zeros(x.shape, bool), np.full(x.shape, IX["beam"], np.uint8)
    skins[near], cols[near] = skin, col
    body = long & ((rad < .9) | skins)
    shell = body & ~mouth & ~hollow
    v[shell] = cols[shell]
    gone = np.zeros(x.shape, bool)                                                # a board missing
    gone[near] = (tone > .966) & flank & (join > 1)
    v[shell & gone & (rad > .94)] = 0
    v[body & hollow & ~mouth & (x < -10)] = IX["throat"]
    i, j, k = (np.floor(c * 4).astype(np.int32) for c in (x, y, z))
    lining = (inn >= 1) & (inn < 1.1) & body & ~mouth & (x > -12)
    v[lining] = np.where(noise(i // 5, j // 5, k // 5) < .4, IX["throat"], np.where(noise(i // 2, j // 3, k // 3) > .9, IX["vein"], IX["flesh"]))[lining]
    v[lining & (np.mod(x + 90, 7) < 1.5)] = IX["bone2"]                           # what it is hung on, inside
    # Its gills: what is hot in there shows.
    for a in (1, -3, -7):
        slit = shell & (np.abs(x - a - z * .14 - 1) < .36) & (z > -8) & (z < 9.5 - a * .2) & (ay > W * .5)
        v[slit & (rad > .9)] = 0
        v[slit & (rad > .87) & (rad <= .9)] = IX["ember"]
        v[shell & (np.abs(np.abs(x - a - z * .14 - 1) - .65) < .3) & (z > -8.5) & (z < 10 - a * .2) & (ay > W * .5) & (rad > .95)] = IX["beam2"]
    rib = (np.mod(x + 90, 9) < 1.5) & (rad >= .97) & (rad < 1 + 1.1 / np.maximum(T, 3)) & (xe > -58) & (xe < 41) & ~mouth & long
    v[rib] = np.where(np.mod(np.floor(np.arctan2(z, y) * T * 1.4).astype(int), 11) < 2, IX["rope"], np.where((np.mod(np.floor(np.arctan2(z, y) * T * 1.4).astype(int), 5) == 0) & (np.mod(x + 90, 9) > .5) & (np.mod(x + 90, 9) < 1), IX["rust"], IX["beam"]))[rib]
    lip = body & ~hollow & (x > 1) & ((np.abs(z - top(x)) < 1.3) | (np.abs(z - low(x)) < 1.3)) & ~mouth
    v[lip] = np.where(np.mod(x, 5) < 1.2, np.where(np.mod(i, 2) == 0, IX["rope"], IX["rope2"]), IX["beam2"])[lip]
    R = np.random.default_rng(7)
    jaw = Grid(LO, HI)                                                            # the lower teeth go with the jaw
    lower = (z < ZM - .5) & (z < low(np.maximum(x, -2))) & (x > -2 + (ZM - z) * .55)
    jaw.g[s][lower] = v[lower]
    v[lower] = 0
    for sd in (-1, 1):
        for n, xx in enumerate(np.arange(9, 41, 3.1)):
            z0 = top(xx)
            y0 = edge(xx, z0) - 1
            far = 4.5 + R.random() * 5 + (xx > 30) * 2
            tooth(f, (xx, sd * y0, z0 + .6), (xx + 1.5, sd * (y0 - 1.5), z0 - far), 1.05, "bone" if n % 3 else "bone2", (.5, sd * .5, 0))
        for n, xx in enumerate(np.arange(12, 47, 3.4)):
            z0 = low(xx)
            y0 = edge(xx, z0, 5) - 1
            far = 6 + R.random() * 6 + (xx > 34) * 3
            tooth(jaw, (xx, sd * y0, z0 - .6), (xx + 2.5, sd * (y0 - 1), z0 + far), 1.25, "bone" if n % 4 else "rust", (.7, sd * .6, 0))
    for yy in np.arange(-6, 6.1, 4):
        xf = 41.5 - abs(yy) * .25
        tooth(f, (xf - 1, yy, 12), (xf + 1, yy * .9, 4 + R.random() * 3), 1.25, "bone", (.7, 0, 0))
        tooth(jaw, (xf + 3.5, yy + 1, -12), (xf + 6, yy, -4 + R.random() * 5), 1.4, "bone", (.8, 0, 0))
    for sd in (-1, 1):
        eye(f, sd)
        flank_things(f, sd, R)
    grown_on(f, jaw, R)
    for n, xx in enumerate((-46, -37, -28, -19)):                                 # masts and sails down its back
        z0 = float(hh(xx)) - 1
        far = (9, 14, 18, 20)[n]
        a, b = np.array((xx, 4.5 * (-1) ** n, z0)), np.array((xx - 6, (n % 2 - .5) * 9, z0 + far))
        f.bar(a, b, .85, .45, "mast")
        for t in (.12, .3, .5, .86):
            c = a + (b - a) * t
            f.disc((c[0], c[1], c[2]), 2, 1.05 - t * .35, .35, "iron" if n % 2 else "rope")
        c = a + (b - a) * .7
        f.bar((c[0], c[1] - 5, c[2]), (c[0], c[1] + 5, c[2] + 1), .5, .35, "beam2")
        for t in (-4, -2, 2, 4):
            f.disc((c[0], c[1] + t, c[2] + .5 + t * .1), 1, .65, .3, "rope")
        f.sheet((c[0], c[1] - 4.5, c[2]), (c[0] + 1.5, c[1] - 3.5, c[2] - 6), (c[0], c[1] + 4.5, c[2] + 1), (c[0] + 1.5, c[1] + 3.5, c[2] - 5), "sail", "sail2", .3, n)
        for t in (-1, 1):
            f.rope((b[0], b[1], b[2] - .5), (xx + 1, t * edge(xx, z0 * .75), z0 * .8), "rope", sag=.6)
            f.rope((c[0], c[1] + t * 4.8, c[2]), (b[0], b[1], b[2] - .3), "rope")
        if n == 2:
            f.disc((c[0] - .8, c[1], c[2] + 2), 2, 1.6, .3, "beam2")
            f.disc((c[0] - .8, c[1], c[2] + 3), 2, 1.6, .25, "beam2", 1.3)
            for o in range(8):
                f.bar((c[0] - .8 + 1.45 * math.cos(o * .785), c[1] + 1.45 * math.sin(o * .785), c[2] + 2), (c[0] - .8 + 1.45 * math.cos(o * .785), c[1] + 1.45 * math.sin(o * .785), c[2] + 3), .16, .16, "beam2")
    for sd in (-1, 1):                                                            # where the lure's arm comes out of its head
        f.bar((9, sd * 4.5, 19), (15, sd * 4.5, 21), 2.2, 1.6, "iron2")
        f.disc((10, sd * 4.5, 19.6), 0, 2.4, .5, "rust")
        f.disc((13.5, sd * 4.5, 20.4), 0, 2.1, .5, "rust")
    tail = Grid(LO, HI)
    cut = int((-46 - f.o[0]) / H)
    tail.g[:cut] = g[:cut]
    g[:cut] = 0
    prev = None
    for n in range(7):
        t = -1.05 + n * .35
        a, b = (-58, 0, t * 3), (-60 - 24 * math.cos(t), 0, 24 * math.sin(t))
        tail.bar(a, b, .95, .4, "beam2")
        for q in (.25, .5, .75):
            c = [a[i] + (b[i] - a[i]) * q for i in range(3)]
            tail.bar((c[0] - .2, c[1], c[2]), (c[0] + .2, c[1], c[2]), 1.0 - q * .3, 1.0 - q * .3, "rope")
        if prev:
            tail.sheet(prev[0], prev[1], a, b, "sail2", "sail", .3, n + 20, flat=(1, .125 + (n % 2) * .25))
        prev = (a, b)
    fins = {}
    for sd, name in ((1, "pinna_l"), (-1, "pinna_r")):
        w = Grid(LO, HI)
        prev = None
        for n in range(5):
            a, b = (2 - n * 3, sd * 15.5, -7 - n * .5), (4 - n * 8, sd * (31 - n * .8), -17 + n * 2.2)
            w.bar(a, b, .9, .4, "beam2")
            for q in (.3, .62):
                c = [a[i] + (b[i] - a[i]) * q for i in range(3)]
                w.disc((c[0], c[1], c[2]), 1, 1.05 - q * .4, .4, "rope")
            if prev:
                w.sheet(prev[0], prev[1], a, b, "sail", "sail2", .28, n + 40 + sd)
            prev = (a, b)
        w.disc((-4, sd * 14.6, -7.6), 1, 2.6, sd * 1.4, "iron2")                  # what it turns on
        w.disc((-4, sd * 15.9, -7.6), 1, 1.2, sd * .5, "rust")
        fins[name] = w
    return {"corpo": f, "mandibola": jaw, "coda": tail, **fins}


def eye(f, sd):
    """A great porthole, under a brow of beams."""
    a, z0 = 25, 13
    def out(y): return sd * y
    f.disc((a, out(12), z0), 1, 4.9, sd * 5, "iron2")
    f.disc((a, out(17), z0), 1, 5.0, sd * .5, "rust", 3.9)
    f.disc((a, out(17.5), z0), 1, 4.5, sd * .25, "iron", 4.0)
    for n in range(12):
        o = n * math.tau / 12
        f.disc((a + 4.4 * math.cos(o), out(17.5), z0 + 4.4 * math.sin(o)), 1, .36, sd * .5, "brass")
    f.disc((a, out(17), z0), 1, 3.9, sd * .25, "lens")
    for r, m, y in ((3.7, "eye2", 17.25), (3.2, "eye", 17.5), (2.4, "eye", 17.75), (1.9, "eye2", 18.0)):
        f.disc((a, out(y - .25 if sd > 0 else y - .25), z0), 1, r, sd * .25, m)
    s, (x, y, z) = f.part((a - 3, min(out(17.5), out(18.5)), z0 - 4), (a + 3, max(out(17.5), out(18.5)), z0 + 4))
    slit = ((x - a) / .7) ** 2 + ((z - z0) / 3.0) ** 2 < 1
    f.g[s][slit & (np.abs(y) > 17.5) & (np.abs(y) < 18.25)] = IX["pupil"]
    s, (x, y, z) = f.part((a - 5, min(out(16.8), out(18.6)), z0 - 5), (a + 5, max(out(16.8), out(18.6)), z0 + 6))
    lid = ((x - a) ** 2 + (z - z0) ** 2 < 4.7 ** 2) & (z > z0 + 1.5 - (x - a) * .3) & (np.abs(y) > 17) & (np.abs(y) < 18.4)
    f.g[s][lid] = np.where(np.floor((z + x * .3) / .75) % 2 == 0, IX["wood1"], IX["wood0"])[lid]
    f.bar((18.5, out(16.4), 18.6), (33, out(16.2), 13.6), 1.25, .95, "beam2")
    f.bar((18, out(15.6), 20), (31, out(15.6), 16), .9, .7, "wood3")
    for t in (.15, .45, .8):
        f.bar((18.5 + 14.5 * t, out(16.4), 18.6 - 5 * t), (18.9 + 14.5 * t, out(16.4), 18.5 - 5 * t), 1.5 - t * .3, 1.5 - t * .3, "rope")


def flank_things(f, sd, R):
    """What is still to be seen of the ships in its sides: ports, guns, a stern with its windows lit, a bow."""
    for n, (a, z) in enumerate([(-40, 2), (-33, 5), (-33, -3), (-26, 7), (-24, -6), (-17, 9), (-13, -9), (8, 14), (14, 17), (12, -14), (19, -15)]):
        y = edge(a, z, 5 if z < ZM else 0)
        if y < 3:
            continue
        f.disc((a, sd * (y - 1.2), z), 1, 1.25, sd * 1.7, "brass" if n % 3 == 0 else "rust")
        f.disc((a, sd * (y - .4), z), 1, .85, sd * .7, "window" if noise(n, sd + 1, 3) > .45 else "glass")
        f.box((a - .12, a + .12), sorted((sd * (y + .2), sd * (y + .5))), (z - .8, z + .8), "iron2")
    for n, (a, z) in enumerate([(-36, -1), (-29.5, 0.5), (-20, -2.5)]):           # guns, run out and left so
        y = edge(a, z)
        f.box((a - 1.25, a + 1.25), sorted((sd * (y - 1.5), sd * (y + .25))), (z - 1.25, z + 1.25), "beam2")
        f.box((a - .8, a + .8), sorted((sd * (y - 1.5), sd * (y + .3))), (z - .8, z + .8), "dark")
        f.box((a - 1.1, a + 1.1), sorted((sd * (y + .2), sd * (y + 1.6))), (z + 1.3, z + 1.6), "rose0")
        droop = -(n % 3) * .5
        f.bar((a, sd * (y - 1), z), (a, sd * (y + 2.4), z + droop), .62, .45, "iron")
        f.bar((a, sd * (y + 2.2), z + droop), (a, sd * (y + 2.45), z + droop), .66, .66, "iron2")
    if sd > 0:                                                                    # a stern
        a0, a1, z0 = -17, -9, 4.5
        y = edge(-13, 7) - .5
        f.box((a0, a1), (y - 3, y + 1.6), (z0, z0 + 5.5), "teal0")
        for z in (z0 - .25, z0 + 2.5, z0 + 5.25):
            f.box((a0 - .4, a1 + .4), (y - 3, y + 2), (z, z + .5), "brass" if z > z0 + 2 else "beam2")
        for n in range(4):
            for z in (z0 + .75, z0 + 3.25):
                a = a0 + .75 + n * 1.85
                f.box((a, a + 1.25), (y + 1, y + 1.7), (z, z + 1.5), "window" if noise(n, int(z), 5) > .3 else "glass")
                f.box((a + .5, a + .75), (y + 1.4, y + 1.85), (z, z + 1.5), "beam2")
        for a in (a0 + .25, a1 - .25):
            f.bar((a, y + 1.5, z0 + 5.5), (a, y + 1.5, z0 + 7.2), .2, .2, "iron")
            f.bar((a, y + 1.5, z0 + 7.2), (a, y + 1.5, z0 + 7.9), .5, .5, "window")
    else:                                                                         # a bow, as if she were coming out of it
        s, (x, y, z) = f.part((-22, -27, -3), (-4, -8, 12))
        at, way = np.array((-14, -10.5, 5.5)), np.array((.62, -.78))
        u = (x - at[0]) * way[0] + (y - at[1]) * way[1]
        w = -(x - at[0]) * way[1] + (y - at[1]) * way[0]
        h = z - at[2]
        t = np.clip(u / 13, 0, 1)
        wide = 3.6 * (1 - t ** 1.8) * np.clip((h + 5.5 - 3 * t ** 2) / 5, 0, 1) ** .55
        inside = (u > -3) & (u < 13) & (np.abs(w) < wide) & (h < 1.6 + 1.8 * t)
        cut = (u > 0) & (np.abs(w) < wide - .5) & (h > .7 + 1.5 * t)
        row = np.floor(h / .75).astype(int)
        m = np.where(h > .9 + 1.7 * t, IX["brass"], np.where(row == -1, IX["chalk0"], np.where(row % 2 == 0, IX["rose0"], IX["rose1"])))
        m = np.where(noise(np.floor(x * 3).astype(int), np.floor(y * 3).astype(int), row) > .8, IX["wood1"], m)
        f.g[s][inside & ~cut] = m[inside & ~cut]
        tip = (at[0] + way[0] * 11.5, at[1] + way[1] * 11.5, at[2] + 2.6)
        f.bar(tip, (tip[0] + way[0] * 5, tip[1] + way[1] * 5, tip[2] + 2.4), .45, .25, "mast")
        f.bar((tip[0] + way[0] * .6, tip[1] + way[1] * .6, tip[2] - 2.2), (tip[0] + way[0] * 1.8, tip[1] + way[1] * 1.8, tip[2] - .3), .75, .5, "bone")
    a, z = (-31, 7.5) if sd > 0 else (-38, 4)                                     # an anchor on its chain
    y = sd * (edge(a, z) + .5)
    for n in range(6):
        f.disc((a, y, z - n * .75), 1 if n % 2 else 0, .45, .25, "iron", .18)
    y += sd * .2
    f.bar((a, y, z - 4.4), (a, y, z - 8.4), .32, .32, "iron")
    f.bar((a - 1.2, y, z - 5), (a + 1.2, y, z - 5), .26, .26, "iron")
    f.bar((a, y, z - 8.4), (a + 1.9, y, z - 7), .35, .3, "iron")
    f.bar((a, y, z - 8.4), (a - 1.9, y, z - 7), .35, .3, "iron")


def grown_on(f, jaw, R):
    """Barnacles in heaps on its flanks and its belly, weed hanging from its ribs and its lips."""
    for _ in range(46):
        a, sd, z = R.uniform(-44, 36), R.choice((-1, 1)), R.uniform(-15, 4)
        for _ in range(R.integers(4, 12)):
            aa, zz = a + R.normal(0, 1.6), z + R.normal(0, 1.2)
            y = edge(aa, zz, 5 if zz < ZM else 0)
            if y < 2:
                continue
            w = jaw if zz < low(max(aa, -2)) and zz < ZM - .5 and aa > -2 + (ZM - zz) * .55 else f
            if zz > low(aa) - .5 and zz < top(aa) + .5 and aa > 0:
                continue
            r = R.uniform(.3, .62)
            w.bar((aa, sd * (y - .2), zz), (aa, sd * (y + .45), zz), r, r * .7, "shell" if R.random() < .6 else "shell2")
            if r > .45:
                w.bar((aa, sd * (y + .35), zz), (aa, sd * (y + .7), zz), .16, .16, "dark")
    for _ in range(95):
        rib = R.integers(5, 15) * 9 - 90 + .75
        sd, z = R.choice((-1, 1)), R.uniform(-9, 6)
        if rib > 1 and low(rib) - 2 < z < top(rib) + 1:
            z = top(rib) + 1.5
        y = edge(rib, z, 5 if z < ZM else 0) + 1.1
        if y < 3 or z < ZM and rib > -4:
            continue
        a = rib + R.uniform(-.7, .7)
        f.rope((a, sd * y, z), (a + R.uniform(-.8, .8), sd * (y + R.uniform(-.2, .4)), z - R.uniform(1.5, 5)), "weed" if R.random() < .7 else "moss")
    for a in np.arange(6, 45, 1.7):
        for sd in (-1, 1):
            z = low(a) - 1.4
            y = edge(a, z, 5)
            if y > 2 and R.random() < .75:
                jaw.rope((a, sd * (y + .3), z), (a + R.uniform(-.6, .6), sd * (y + .2), z - R.uniform(1.5, 5.5)), "weed")


def lure():
    arm = Grid((4, -6, 14), (70, 6, 56))
    pts = [(12, 0, 20), (13.5, 0, 27), (17, 0, 34), (22, 0, 40.5), (29, 0, 45.5), (38, 0, 48.6), (47, 0, 49.4), (54, 0, 48.2), (LX, 0, 45)]
    for n, (a, b) in enumerate(zip(pts, pts[1:])):
        for q in range(3):                                                        # three spars, twisted together
            def off(m):
                o = m * .9 + q * math.tau / 3
                return .75 * math.cos(o), .75 * math.sin(o)
            (y0, z0), (y1, z1) = off(n), off(n + 1)
            r = 1.0 - n * .055
            arm.bar((a[0], y0, a[2] + z0), (b[0], y1, b[2] + z1), r, r - .05, ("beam2", "mast", "wood3")[q])
        c = [(p + q) / 2 for p, q in zip(a, b)]
        d = np.array(b, float) - a
        d /= np.linalg.norm(d)
        for at, r, m in ((a, 2.0, "iron2"), (c, 1.8, "rope")):
            arm.bar(np.array(at) - d * .35, np.array(at) + d * .35, r - n * .05, r - n * .05, m)
        arm.bar(np.array(a) - d * .12, np.array(a) + d * .12, 2.25 - n * .05, 2.25 - n * .05, "rust")
    for a, b in zip(pts[1:], pts[2:]):
        arm.rope((a[0], 1.6, a[2] - 1.2), (b[0], 1.6, b[2] - 1.2), "rope", sag=1.1)
    house = Grid((LX - 8, -8, -4), (LX + 8, 8, 44))
    s, (x, y, z) = house.part((LX - 6, -6, BASE), (LX + 6, 6, TOP))
    q = (z - BASE) / (TOP - BASE)
    r = np.sqrt((x - LX) ** 2 + y ** 2)
    wall = (r < 3.7 - 1.5 * q) & (z < TOP)
    band = np.floor((z - BASE) / 4.6).astype(int) % 2
    worn = noise(np.floor(x * 4).astype(int), np.floor(y * 4).astype(int), np.floor(z * 4).astype(int)) * .4 + noise(np.floor(x).astype(int), np.floor(y).astype(int), np.floor(z).astype(int)) * .6 > .8
    house.g[s][wall] = np.where(worn, IX["stone"], np.where(band == 1, IX["red"], IX["white"]))[wall]
    for zz in np.arange(BASE + 4.6, TOP - 1, 4.6):
        house.disc((LX, 0, zz - .15), 2, 3.95 - 1.5 * (zz - BASE) / (TOP - BASE), .4, "stone")
    for n in range(int((TOP - BASE) / H)):                                        # a rail up round it
        zz = BASE + n * H + .1
        t = n * H / (TOP - BASE)
        a = n * .15
        house.bar((LX + math.cos(a) * (4.15 - 1.5 * t), math.sin(a) * (4.15 - 1.5 * t), zz), (LX + math.cos(a + .15) * (4.15 - 1.5 * t), math.sin(a + .15) * (4.15 - 1.5 * t), zz + H), .2, .2, "iron")
        if n % 6 == 0:
            house.bar((LX + math.cos(a) * (3.4 - 1.5 * t), math.sin(a) * (3.4 - 1.5 * t), zz), (LX + math.cos(a) * (4.15 - 1.5 * t), math.sin(a) * (4.15 - 1.5 * t), zz), .16, .16, "iron2")
    for n, zz in enumerate((9, 14, 19.5, 25)):                                    # its windows
        a = n * 1.9
        t = 3.7 - 1.5 * (zz - BASE) / (TOP - BASE)
        for m, r0, off in (("stone", .95, .1), ("window" if n % 2 else "dark", .6, .25)):
            for dz in (-.4, 0, .4):
                house.bar((LX + math.cos(a) * 1.6, math.sin(a) * 1.6, zz + dz), (LX + math.cos(a) * (t + off - .3), math.sin(a) * (t + off - .3), zz + dz), r0, r0, m)
    house.bar((LX, 0, BASE - 3), (LX, 0, BASE), 1.5, 5, "stone")
    house.bar((LX, 0, BASE - 7), (LX, 0, BASE - 3), .5, 2, "stone")
    for n in range(16):                                                           # what it was torn up with
        a, L = n * 2.4, 1.5 + noise(n, 3, 3) * 3
        house.bar((LX + math.cos(a) * 2.6, math.sin(a) * 2.6, BASE - 2), (LX + math.cos(a) * 3, math.sin(a) * 3, BASE - 2 - L), .4, .15, ("stone", "weed2", "beam2")[n % 3])
    house.disc((LX, 0, TOP - .5), 2, 2.9, .5, "stone")
    house.disc((LX, 0, TOP), 2, 3.6, .5, "iron2")
    for n in range(16):                                                           # the gallery
        o = n * math.tau / 16
        house.bar((LX + 3.4 * math.cos(o), 3.4 * math.sin(o), TOP + .3), (LX + 3.4 * math.cos(o), 3.4 * math.sin(o), TOP + 1.4), .16, .16, "iron")
    house.disc((LX, 0, TOP + 1.4), 2, 3.6, .25, "rust", 3.2)
    house.disc((LX, 0, TOP + .5), 2, 1.4, .5, "brass")
    for n in range(8):
        c, sn = 2.4 * math.cos(n * math.tau / 8), 2.4 * math.sin(n * math.tau / 8)
        house.bar((LX + c, sn, TOP), (LX + c, sn, TOP + 4.6), .2, .2, "iron")
    house.disc((LX, 0, TOP + 4.5), 2, 3.0, .35, "iron2")
    house.bar((LX, 0, TOP + 4.8), (LX, 0, TOP + 7.2), 2.9, .7, "roof")
    house.disc((LX, 0, TOP + 5), 2, 3.0, .25, "rust", 2.6)
    house.bar((LX, 0, TOP + 7.2), (LX, 0, TOP + 7.8), .55, .45, "brass")
    house.bar((LX, 0, TOP + 7.8), (LX, 0, TOP + 9.4), .16, .16, "iron")
    house.bar((LX - .9, 0, TOP + 8.8), (LX + 1.1, 0, TOP + 8.8), .16, .16, "iron")
    light = Grid((LX - 4, -4, TOP), (LX + 4, 4, TOP + 6))
    light.bar((LX, 0, TOP + 1.4), (LX, 0, TOP + 3.6), 1.7, 1.7, "lamp")
    for zz in (1.2, 2.4, 3.6):
        light.disc((LX, 0, TOP + zz), 2, 2.0, .25, "gold")
    link = Grid((-2, -2, -2), (2, 2, 16))
    for i in range(14):
        a, b = np.array((0, 0, i - .15)), np.array((0, 0, i + .85))
        o = np.array((0, .5, 0)) if i % 2 else np.array((.5, 0, 0))
        for p, q in ((a - o, b - o), (a + o, b + o), (a - o, a + o), (b - o, b + o)):
            link.bar(p, q, .27, .27, "iron" if i % 5 else "rust")
    heart = Grid((-14, -6, -9), (-2, 6, 3))
    s, (x, y, z) = heart.part((-13, -5, -8), (-3, 5, 2))
    ball = ((x + 8) / 1.15) ** 2 + y ** 2 + (z + 3) ** 2
    veins = np.sin(x * 1.7 + 1) * np.sin(y * 1.9) + np.sin(z * 2.1 + x)
    heart.g[s][ball < 3.1 ** 2] = np.where(np.abs(veins) < .18, IX["ember"], np.where(veins > .5, IX["gold"], IX["gold2"]))[ball < 3.1 ** 2]
    for n in range(3):                                                            # caged
        o = n * math.pi / 3
        off = np.abs(-math.sin(o) * y + math.cos(o) * (z + 3))
        heart.g[s][(ball < 3.6 ** 2) & (ball > 3.2 ** 2) & (off < .3)] = IX["iron2"]
    heart.g[s][(ball < 3.6 ** 2) & (ball > 3.1 ** 2) & (np.abs(x + 8) < .3)] = IX["rust"]
    return {"braccio": arm, "faro": house, "lume": light, "catena": link, "nocciolo": heart}


def rest():
    """A tooth of wrecks, which bites up out of the mist;
    the lamp's burner, the tenth piece of the machine, as it is held (its length to -z; made thirty times too big)."""
    R = np.random.default_rng(11)
    bite = Grid((-5, -5, 0), (5, 5, 16))
    tooth(bite, (0, 0, -1), (1.6, 0, 15), 2.5, "bone", (-1, 0, 0))
    for a in range(5):
        c, s = math.cos(a * 1.26), math.sin(a * 1.26)
        bite.bar((c * 2.7, s * 2.7, 0), (c * 1.4, s * 1.4, 7 + 5 * R.random()), .85, .25, ("beam2", "wood0", "rust", "mast", "bone2")[a])
    for zz in (3, 6.5):
        for n in range(18):
            o = n * math.tau / 18
            bite.bar((2.5 * math.cos(o), 2.5 * math.sin(o), zz), (2.5 * math.cos(o + .35), 2.5 * math.sin(o + .35), zz), .3, .3, "rope", over=True)
    for n in range(14):
        o, zz = n * 2.4, R.uniform(0, 3)
        bite.bar((2.6 * math.cos(o), 2.6 * math.sin(o), zz), (3 * math.cos(o), 3 * math.sin(o), zz), .5, .3, "shell")
    burner = Grid((-1, -4, -4), (12, 4, 4))
    x, y, z = np.meshgrid(*burner.ax, indexing="ij")
    r = np.sqrt(y ** 2 + z ** 2)
    burner.g[(r < 1.2) & (x < 5)] = IX["iron"]
    burner.g[(r < 1.5) & (x < 4.5) & (np.mod(x, 1.5) < .5)] = IX["rust"]
    burner.g[(r < 3) & (np.abs(x - 5) < .8)] = IX["brass"]
    burner.g[(r < 3) & (r > 2) & (np.abs(x - 10) < .8)] = IX["brass"]
    burner.g[(r < 1.8) & (x > 5.8) & (x < 10.6)] = IX["lamp"]
    for a in range(4):
        burner.g[(np.abs(y - 2.4 * math.cos(a * 1.571 + .785)) < .45) & (np.abs(z - 2.4 * math.sin(a * 1.571 + .785)) < .45) & (x > 5) & (x < 10.6)] = IX["brass"]
    return {"lanterna_dente": bite, "chiave_faro_held": burner}


# ---------------------------------------------------------------- to a model
def write(stem, grid, pivot, size=1.):
    """A model, or as many as it takes: how many."""
    g = grid.g[:, ::-1]                                                           # cubes.py has its right where this has its left
    qs = cubes.quads(g, GLOWS)
    at = grid.o + np.array((0, grid.n[1] * grid.h, 0)) - np.array(pivot, float)
    at = np.array((at[0], -at[1], at[2])) * size

    def ahead(q): return q[2] if q[0] == 0 else q[4] if q[0] == 1 else q[3]
    qs.sort(key=ahead)
    # Not too many faces for one model, nor too much to paint for one picture.
    faces, area, cuts = 0, 0, [0]
    for k, q in enumerate(qs):
        size_of = (q[5] * 4 + 5) * (q[6] * 4 + 5)
        if faces + 1 > cubes.MOST or area + size_of > 2.7e6:
            cuts.append(k)
            faces, area = 0, 0
        faces, area = faces + 1, area + size_of
    cuts.append(len(qs))
    n = len(cuts) - 1
    for k in range(n):
        cubes.write(OUT, stem + ("" if k == 0 else "_" + "abcdefgh"[k - 1]), qs[cuts[k]:cuts[k + 1]], at, grid.h * size, RGB, KINDS, 4, generator="make_lanterna.py", colours=112)
    return n


def back(f):
    """Its back, a node at a time: the highest cube of the hull there is along the middle, as a node's top in halves."""
    g = f.g > 0
    rows = []
    many = int(1 / H)
    for x in range(-44, 42):
        i = int((x - f.o[0]) / H)
        row = []
        for y in range(-14, 14):
            j = int((y - f.o[1]) / H)
            limit = int((float(hh(x)) + 2 - f.o[2]) / H)
            tops = [np.max(np.nonzero(g[a, b, :limit])[0], initial=-1) for a in range(i, i + many) for b in range(j, j + many)]
            t = (np.sort(tops)[len(tops) // 4 + 1] + 1) * H + f.o[2]
            row.append(round(t * 2) if t > 0 and t > float(hh(x)) * .55 else -1)
        rows.append(row)
    text = ["--!strict", "-- Written by tools/make_lanterna.py: how high the Lantern's back is, in half nodes over its middle, by nodes ahead of it",
            "-- (from FROM on) and to its left (from SIDE on); -1 where it falls away.", "return { FROM = -44, SIDE = -14, UP = {"]
    text += ["    { " + ", ".join(map(str, r)) + " }," for r in rows]
    open(os.path.join(OUT, "schiena.luau"), "w").write("\n".join(text) + "\n} }\n")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    if not ONLY or set(ONLY) & {"corpo", "mandibola", "coda", "pinna_l", "pinna_r"}:
        parts = hull()
        back(parts["corpo"])
    else:
        parts = {}
    parts.update(lure())
    if os.environ.get("LOOK"):
        np.savez_compressed(os.path.join(OUT, "look.npz"), rgb=RGB, **{k: v.g for k, v in parts.items()})
    many = {}
    for name, grid in parts.items():
        if ONLY and name not in ONLY:
            continue
        many[name] = write("lanterna_" + name, grid, PIVOTS[name])
    if not ONLY:
        text = "--!strict\n-- Written by tools/make_lanterna.py: the models that each piece of the Lantern is; the big ones are more than one.\nlocal made: { [string]: { string } } = {\n"
        for name, n in many.items():
            text += f"    {name} = {{ " + ", ".join(f'"{name}{"" if k == 0 else "_" + "abcdefgh"[k - 1]}"' for k in range(n)) + " },\n"
        open(os.path.join(OUT, "corpo.luau"), "w").write(text + "}\nreturn made\n")
    if not ONLY or "resto" in ONLY:
        for name, grid in rest().items():
            write(name, grid, (0, 0, 0), .03 if name == "chiave_faro_held" else 1.)
