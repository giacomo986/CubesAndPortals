#!/usr/bin/env python3
"""The Morsalto (games/secca), Captain Vela's flying ship, in the six parts she is bettered by: her hull (scafo), masts and
sails (vele), guns (cannoni), engines and propellers (motori), figurehead (prua) and stern castle (cabina). Each is made in
three levels, morsalto_<part>_<level>. And, of the same first level in cubes twice as big and burnt colours, a wreck
(relitto) and its torn rigging (relitto_vele).

    tools/make_morsalto.py [where to write [vele 3]]            (needs Python, numpy and PIL; all of it: two minutes)

There is one ship, the same in the Shoal, in the last battle and in the add-on: made here, copied by
tools/share_models.py, and to ../CubesAndPortals-addons/morsalto by hand. She is steered from ONE place, astern on the
cabin's roof (POOP up, WHEEL and HELM ahead), whatever her parts: a stair goes up to it on each side.

Cubes of an eighth of a node. All parts are cut out of ONE lattice: a cube belongs to one part only, whatever the levels
of the others (OWNS), so that no two faces of hers ever lie in one another -- which flickered. In what is written her
middle is 0, her bow to -z, her right to +x, her keel at 0 and her deck DECK up. What stands on the deck (masts, wheel,
stairs, barrels, hatch, cabin) is where the add-on's morsalto/init.luau and layout.luau have it: move it there too.

In here: a ahead, r to her right, z up, in nodes."""
import math
import multiprocessing
import os
import sys

import numpy as np

import cubes

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(HERE), "games", "secca", "mods", "secca")
H = .125
PX = 2
DECK = 4.0
POOP = 7.5                                 # the cabin's roof, which is the deck she is steered from
WHEEL, HELM = -11.0, -11.44                # how far ahead her wheel is, and whoever has it: the mods have the same
STAIR = (1.75, 3.0)                        # the stairs, from their inner side to the bulwark: six steps of half a node
LO = np.array((-17.0, -9.0, -3.5))
HI = np.array((21.5, 9.0, 25.0))
N = tuple(int(round(v)) for v in (HI - LO) / H)
PAL = {
    "plank0": (128, 86, 52), "plank1": (112, 73, 43), "plank2": (142, 98, 61), "plank3": (98, 64, 39), "low0": (80, 54, 36), "low1": (70, 46, 30), "low2": (91, 62, 41),
    "deck0": (166, 126, 80), "deck1": (152, 114, 71), "deck2": (178, 138, 91), "deck3": (141, 104, 64), "caulk": (92, 66, 43), "beam": (76, 49, 31), "beam2": (63, 41, 27),
    "rail": (98, 65, 40), "gold": (205, 158, 66), "gold2": (166, 122, 48), "port": (28, 23, 22), "lid": (128, 50, 42), "lid2": (106, 40, 34), "iron": (76, 80, 86),
    "iron2": (112, 118, 124), "iron3": (56, 59, 65), "patch": (122, 126, 126), "patch2": (143, 112, 74), "brass": (186, 137, 62), "brass2": (138, 96, 44), "brass3": (216, 172, 92),
    "roof": (122, 54, 44), "roof2": (98, 43, 36), "door": (62, 41, 27), "bone": (230, 223, 205), "bone2": (190, 180, 156), "bone3": (152, 140, 116),
    "mast": (96, 63, 40), "mast2": (82, 53, 34), "yard": (74, 50, 33), "rope": (172, 146, 98), "rope2": (138, 114, 74), "black": (34, 32, 35), "moss": (74, 96, 72),
    "sail0": (221, 208, 178), "sail1": (210, 195, 163), "sail2": (230, 219, 193), "seam": (186, 170, 136), "sew0": (168, 105, 79), "sew1": (143, 138, 120), "sew2": (183, 154, 92),
    "sew3": (111, 135, 132), "red": (150, 52, 44), "red2": (128, 42, 37), "clean0": (238, 230, 210), "clean1": (228, 219, 196), "cloth0": (64, 98, 128), "cloth1": (54, 84, 113),
    "cloth2": (77, 114, 144), "dark0": (52, 50, 62), "dark1": (45, 43, 54), "dark2": (62, 59, 73), "glass": (255, 211, 107), "lamp": (255, 192, 77), "core": (69, 200, 255),
    "core2": (185, 240, 255), "eye": (120, 224, 255), "cap": (90, 28, 30)}
GLOW = ("glass", "lamp", "core", "core2", "eye")
NAMES = list(PAL)
IX = {n: i + 1 for i, n in enumerate(NAMES)}
RGB = np.array([(0, 0, 0)] + [PAL[n] for n in NAMES], float)
GLOWS = [IX[n] for n in GLOW]


noise = cubes.noise


def clamp(v, a=0., b=1.):
    return max(a, min(b, v))


def lerp(a, b, t):
    return a + (b - a) * t


def cell(v, axis):
    return int(math.floor((v - LO[axis]) / H + 1e-6))


class Part:
    """What one part is made of, and which of it moves: bone 0 is fixed."""

    def __init__(self):
        self.g = np.zeros(N, np.uint8)
        self.b = np.zeros(N, np.uint8)
        self.bones = []                       # (at, along, turns) of each: see write()
        self.bone = 0

    def moves(self, at, along, turns=None, slides=None):
        self.bones.append((at, along, turns, slides))
        self.bone = len(self.bones)

    def fixed(self):
        self.bone = 0

    def put(self, where, m, only=None):
        """`where`: slices, then a mask in them or None; `only`: over what is there (True) or over nothing (False)."""
        s, mask = where
        g = self.g[s]
        mask = np.ones(g.shape, bool) if mask is None else mask
        if only is not None:
            mask = mask & ((g > 0) == only)
        g[mask] = m[mask] if isinstance(m, np.ndarray) else IX[m] if m else 0
        self.b[s][mask] = self.bone

    def box(self, a, r, z, m, only=None):
        s = tuple(slice(max(int(round((lo - LO[n]) / H)), 0), min(int(round((hi - LO[n]) / H)), N[n])) for n, (lo, hi) in enumerate((a, r, z)))
        self.put((s, None), m, only)

    def both(self, a, r, z, m, only=None):
        self.box(a, r, z, m, only)
        self.box(a, (-r[1], -r[0]), z, m, only)

    def near(self, p, q, r):
        p, q = np.array(p, float), np.array(q, float)
        lo = np.maximum(np.floor((np.minimum(p, q) - r - LO) / H).astype(int), 0)
        hi = np.minimum(np.ceil((np.maximum(p, q) + r - LO) / H).astype(int) + 1, N)
        s = tuple(slice(a, max(a, b)) for a, b in zip(lo, hi))
        ax = [LO[n] + (np.arange(s[n].start, s[n].stop) + .5) * H for n in range(3)]
        return s, np.meshgrid(*ax, indexing="ij")

    def bar(self, p, q, r0, r1, m, only=None, square=False, ends=True):
        """A round bar (or one with square corners), thick r0 at p and r1 at q."""
        s, (x, y, z) = self.near(p, q, max(r0, r1) + H)
        p, d = np.array(p, float), np.array(q, float) - np.array(p, float)
        t = ((x - p[0]) * d[0] + (y - p[1]) * d[1] + (z - p[2]) * d[2]) / max((d * d).sum(), 1e-9)
        c = np.clip(t, 0, 1)
        e = (x - p[0] - c * d[0], y - p[1] - c * d[1], z - p[2] - c * d[2])
        far = np.max(np.abs(e), 0) if square else np.sqrt(sum(v * v for v in e))
        mask = far < r0 + (r1 - r0) * c
        if not ends:
            mask &= (t >= 0) & (t <= 1)
        self.put((s, mask), m, only)

    def ring(self, at, along, r, thick, long, m, only=None):
        """A hoop round `at`: `along` is the axis (0 ahead, 1 right, 2 up) it goes round."""
        s, g = self.near(at, at, r + long + H)
        e = [g[n] - at[n] for n in range(3)]
        o = [e[n] for n in range(3) if n != along]
        far = np.sqrt(o[0] ** 2 + o[1] ** 2)
        self.put((s, (np.abs(far - r) < thick) & (np.abs(e[along]) < long)), m, only)

    def disc(self, at, along, r, long, m, only=None):
        self.ring(at, along, 0, r, long, m, only)

    def rope(self, p, q, m="rope", sag=0., only=False):
        """One cube thick, every cube against the last by a face."""
        p, q = np.array(p, float), np.array(q, float)
        n = int(np.linalg.norm(q - p) / H * 3) + 2
        last = None
        for k in range(n + 1):
            v = p + (q - p) * k / n
            v[2] -= sag * 4 * (k / n) * (1 - k / n)
            c = [cell(v[i], i) for i in range(3)]
            if last is None:
                last = list(c)
            for i in range(3):
                last[i] = c[i]
                if all(0 <= last[j] < N[j] for j in range(3)) and (only is None or not self.g[tuple(last)]):
                    self.g[tuple(last)] = IX[m if sum(last) // 2 % 2 else m + "2" if m + "2" in IX else m]
                    self.b[tuple(last)] = self.bone

    def coil(self, a, r, z, wide=.28):
        for n in range(2):
            self.ring((a, r, z + .06 + n * H), 2, wide - n * .05, .08, .07, "rope" if n else "rope2")


A, R, Z = np.meshgrid(*[LO[n] + (np.arange(N[n]) + .5) * H for n in range(3)], indexing="ij")
I, J, K = np.meshgrid(*[np.arange(n) for n in N], indexing="ij")


def wide(a, z):
    """Half her width `a` ahead and `z` up: 0 where there is none of her."""
    ahead, aft = np.clip((a - 4) / 9, 0, 1), np.clip((-9 - a) / 4, 0, 1)
    keel = 3.75 * ahead ** 2.2 + 2.25 * aft ** 1.3
    side = 3.35 * (1 - ahead ** 2.1) ** .75 * (1 - .14 * aft)
    return np.where(z < keel, 0, side * np.minimum(1, .42 + .58 * (np.maximum(z - keel, 0) / 2.5) ** .6))


def rim(a):
    """The top of her rail, rising to both ends."""
    return DECK + 1 + 1.25 * np.clip((a - 5.5) / 7, 0, 1) ** 1.4 + 1.0 * np.clip((-6.5 - a) / 3, 0, 1)


def one_wide(a, z):
    return float(wide(np.array(a, float), np.array(z, float)))


def keel_at(a):
    ahead, aft = clamp((a - 4) / 9), clamp((-9 - a) / 4)
    return 3.75 * ahead ** 2.2 + 2.25 * aft ** 1.3


W = wide(A, Z)
RIM = np.where(A < -9.3, DECK + .4, rim(A))                                      # astern of the deck the cabin's walls go on
GUNS = (-6.62, -3.87, -1.12, 1.62, 4.37)
MASTS = ((5.5, 21.0), (-1.5, 23.5), (-7.25, 16.5))


def tones(row, long, names, salt=0):
    """Boards: a tone for each length of each row."""
    shift = (noise(row, 5, salt) * 50).astype(int)
    t = noise((I + shift) // long, row, salt + 7)
    out = np.zeros(N, np.uint8)
    for n, name in enumerate(names):
        out[(t >= n / len(names))] = IX[name]
    butt = (I + shift) % long == 0
    return out, butt


# ---------------------------------------------------------------- the hull
def scafo(level):
    p = Part()
    g = p.g
    body = (np.abs(R) < W) & (Z < RIM) & (A > -13) & (A < 13)
    within = np.abs(R) < W                                                        # her width alone: where the rail rises there is no wall across
    inner = body.copy()
    for axis, way in ((0, 1), (0, -1), (1, 1), (1, -1)):
        inner &= np.roll(within, way, axis) & np.roll(within, 2 * way, axis)
    under = np.roll(body, 1, 2) & np.roll(body, 2, 2)
    hollow = inner & (under | (Z > DECK))
    shell = body & ~hollow
    side = J >= N[1] // 2
    row = K // 3 + side * 40
    names = {1: (("plank0", "plank1", "plank2", "plank3"), ("low0", "low1", "low2")), 2: (("plank0", "plank1", "plank2", "plank3"), ("low0", "low1", "low2")),
             3: (("dark0", "dark1", "dark2"), ("dark1", "dark0"))}[level]
    up, butt = tones(row, 22, names[0])
    low, _ = tones(row, 22, names[1], 3)
    g[shell] = np.where(Z < 1.3 + .25 * np.sin(A * .7), low, up)[shell]
    outer = shell & (np.abs(R) > W - .2)
    g[outer & butt & (K % 3 == 1)] = IX["iron3" if level < 3 else "gold2"]                                       # the nails where two boards meet
    if level == 1:
        g[outer & (Z < 1.1) & (noise(I // 3, J // 3, K // 2) > .72)] = IX["moss"]
        for s, a, z, l, h, m in ((1, 6.5, 2.0, 1.5, .9, "patch"), (1, -8.1, 2.5, 1.25, .75, "patch2"), (-1, 3.0, 1.1, 1.6, .75, "patch"), (-1, -6.0, 1.2, 1.25, 1., "patch2"),
                                 (1, .2, 1.2, 1.25, .75, "patch"), (-1, 8.0, 2.75, 1.1, .8, "patch")):
            on = outer & (R * s > 0) & (np.abs(A - a - l / 2) < l / 2) & (np.abs(Z - z - h / 2) < h / 2)
            g[on] = IX[m]
            rim_ = on & ((np.abs(A - a - l / 2) > l / 2 - .13) | (np.abs(Z - z - h / 2) > h / 2 - .13))
            g[rim_ & ((I + K) % 3 == 0)] = IX["iron3"]
    # The deck, in narrow boards along her, its beams under it.
    floor = body & (np.abs(Z - DECK + H) < H) & (np.abs(R) < W - .12)
    boards, ends = tones(J // 2 + 90, 26, ("deck0", "deck1", "deck2", "deck3"), 11)
    g[floor] = np.where(ends, IX["deck3"], boards)[floor]
    # Wales: beams that stand out along her sides; ribs across them.
    for z, m, out in ((1.35, "beam", .13), (2.95, "gold" if level != 2 else "brass", .13), (3.8, "beam", .25)):
        wale = (np.abs(Z - z) < .13) & (np.abs(R) >= W) & (np.abs(R) < W + out) & (W > .3) & (A > -13) & (A < 12.4)
        g[wale] = IX[m]
    ribs = (np.mod(I, 22) < 2) & (np.abs(R) >= W) & (np.abs(R) < W + .13) & (W > .5) & (Z > .3) & (Z < 1.3) & (A > -12) & (A < 11)
    g[ribs] = IX["beam2"]
    # Over the deck: boards low down, posts and a cap; a broad rail on it.
    over = shell & (Z > DECK) & (A > -9.2)
    gap = over & (Z > DECK + .5) & (Z < RIM - .2) & (A < 9.8)
    g[gap & ~(np.mod(I, 5) < 2)] = 0
    g[gap & (np.mod(I, 5) < 2)] = IX["rail"]
    cap = (np.abs(Z - RIM + .06) < .13) & (np.abs(np.abs(R) - W + .12) < .25) & (W > .3) & (A > -9.2) & (A < 12.3)
    g[cap] = IX["rail"]
    g[cap & (np.mod(I, 40) < 3)] = IX["gold" if level != 2 else "brass"]
    # Stem, keel and rudder.
    for i in range(cell(-11, 0), cell(12.9, 0)):
        a = LO[0] + (i + .5) * H
        k = keel_at(a)
        p.box((a - .06, a + .06), (-.19, .19), (k - .45, k + .15), "beam")
    p.box((-13.5, -12.6), (-.13, .13), (.6, 3.5), "low1")
    p.box((-13.6, -13.4), (-.13, .13), (.5, 3.0), "beam")
    for z in (1.1, 1.9, 2.7):
        p.box((-13.6, -12.5), (-.25, .25), (z, z + .13), "iron")
    # The gun ports: dark, framed, under red lids held open by a chain.
    for a in GUNS:
        for s in (1, -1):
            w = one_wide(a, 2.25)
            port = (np.abs(A - a) < .44) & (np.abs(Z - 2.25) < .44) & (R * s > w - .7) & (R * s < w + .13)
            frame = (np.abs(A - a) < .6) & (np.abs(Z - 2.25) < .6) & (np.abs(R) >= W - .13) & (np.abs(R) < W + .13) & (R * s > 0)
            g[frame] = IX["beam2" if level < 3 else "gold2"]
            g[port] = 0
            g[port & (R * s < w - .55)] = IX["port"]
            for n in range(6):
                p.box((a - .5, a + .5), tuple(sorted((s * (w + n * H), s * (w + n * H + H)))), (2.87 + n * .06, 3.0 + n * .06), "lid" if n % 3 else "lid2")
            p.box((a - .06, a + .06), tuple(sorted((s * (w + .5), s * (w + .75)))), (3.12, 3.25), "iron2")
    # On deck: the hatch, the wheel and its binnacle, barrels, a chest, coils, pins in the rail, shot.
    p.box((1.5, 3.5), (-1, 1), (DECK, DECK + .25), "beam")
    p.box((1.75, 3.25), (-.75, .75), (DECK, DECK + .13), "port")
    p.box((1.75, 3.25), (-.75, .75), (DECK + .13, DECK + .25), None)
    for n in np.arange(-.62, .7, .375):
        p.box((1.75, 3.25), (n, n + H), (DECK + .13, DECK + .25), "rail")
    for n in np.arange(1.87, 3.2, .375):
        p.box((n, n + H), (-.75, .75), (DECK + .13, DECK + .25), "rail")
    wheel(p, level)
    stairs(p, level)
    for a, r, m in ((6.75, 2.25, 0), (5.75, -2.25, 0), (-4.25, -2.25, 0)):
        p.bar((a, r, DECK + .1), (a, r, DECK + .62), .36, .5, "plank2", ends=False)
        p.bar((a, r, DECK + .62), (a, r, DECK + 1.13), .5, .38, "plank2", ends=False)
        s, (x, y, z) = p.near((a, r, DECK), (a, r, DECK + 1.2), .6)
        some = p.g[s] == IX["plank2"]
        p.g[s][some & (noise(np.floor(x / H).astype(int), np.floor(y / H).astype(int), 9) > .6)] = IX["plank0"]
        for h in (.25, .87):
            p.g[s][some & (np.abs(z - DECK - h) < .08)] = IX["iron" if level != 2 else "brass2"]
        p.disc((a, r, DECK + 1.06), 2, .3, .07, "deck3")
    for a, r in ((4.4, 2.5), (-2.6, 2.6), (.4, -2.6)):
        p.coil(a, r, DECK)
    for a in (-5.6, -.4, 4.9):                                                    # pins, each with its rope round it
        for s in (1, -1):
            w = one_wide(a, DECK) - .37
            for n in range(4):
                q = a + n * .375
                p.box((q, q + H), tuple(sorted((s * (w - .0), s * (w + H)))), (DECK + .5, DECK + 1.0), "rope2" if n % 2 else "rope")
    for s in (1, -1):                                                             # shot in a rack by the hatch
        for n in range(4):
            p.bar((1.7 + n * .5, s * 1.3, DECK + .13), (1.7 + n * .5, s * 1.3, DECK + .14), .17, .17, "iron3")
    p.box((-9.1, -8.4), (1.9, 2.8), (DECK, DECK + .5), "plank1")                  # a chest by the cabin, under the stair
    p.box((-9.1, -8.4), (1.9, 2.8), (DECK + .5, DECK + .75), "plank0")
    p.box((-9.1, -8.3), (2.0, 2.12), (DECK, DECK + .75), "iron")
    p.box((-9.1, -8.3), (2.6, 2.72), (DECK, DECK + .75), "iron")
    p.box((-8.4, -8.3), (2.25, 2.5), (DECK + .37, DECK + .62), "gold")
    if level == 2:                                                                # shod with iron: a belt of plates, riveted, and corners of brass
        belt = (Z > 1.5) & (Z < 1.75) | (Z > 3.05) & (Z < 3.65)
        plate = belt & (np.abs(R) >= W) & (np.abs(R) < W + .13) & (W > .4) & (A > -12.6) & (A < 11.6) & (g == 0)
        g[plate] = np.where(noise(I // 13, K // 5, side * 9) > .5, IX["iron"], IX["iron2"])[plate]
        g[plate & (np.mod(I, 13) == 0)] = IX["iron3"]
        g[plate & (np.mod(I, 13) % 5 == 2) & (K % 3 == 0)] = IX["brass"]
        foot = (Z < 1.1) & (np.abs(R) >= W) & (np.abs(R) < W + .13) & (W > .3) & (A > 3) & (A < 12.6) & (g == 0)
        g[foot] = np.where((I + K) % 6 == 0, IX["iron3"], IX["iron2"])[foot]
    if level == 3:                                                                # veins of crystal between her boards
        for z0, amp, ph in ((1.8, .35, 0), (3.35, .16, 2)):
            line = z0 + amp * np.sin(A * 1.1 + ph + side * 1.5) + .18 * np.sin(A * 3.1 + ph)
            vein = outer & (np.abs(Z - line) < .1) & (np.abs(R) > .3)
            g[vein & (g != IX["port"])] = IX["core"]
            g[vein & (noise(I // 3, 4, 4) > .72) & (g == IX["core"])] = IX["core2"]
        for a in (-10.5, -8, -5.2, -2.5, .3, 3, 5.8, 8.2):
            for s in (1, -1):
                w = one_wide(a, .8)
                if w > .6:
                    p.bar((a, s * w, .75), (a - .5, s * (w + .55), .45), .2, .06, "core")
    p.g[:] = g
    return p


def spokes(p, at, level):
    p.ring(at, 0, .62, .09, .08, "rail" if level < 3 else "gold")
    for n in range(8):
        o = n * math.tau / 8
        p.rope(at, (at[0], at[1] + .95 * math.cos(o), at[2] + .95 * math.sin(o)), "gold" if n % 2 else "brass", only=False)
    p.disc(at, 0, .2, .13, "brass")


def wheel(p, level):
    """On the cabin's roof, where whoever steers is seen from astern and sees over the waist."""
    a, z = WHEEL, POOP
    p.box((a + .14, a + .64), (-.25, .25), (z, z + .75), "beam")
    p.box((a + .24, a + .54), (-.13, .13), (z + .75, z + 1.5), "beam")
    spokes(p, (a, 0, z + 1.45), level)
    p.box((a - .13, a + .37), (1.2, 1.7), (z, z + .75), "plank1" if level < 3 else "dark1")       # the binnacle, its needle lit
    p.box((a - .13, a + .37), (1.2, 1.7), (z + .75, z + .87), "brass")
    p.box((a, a + .25), (1.32, 1.57), (z + .87, z + 1.), "core" if level > 1 else "glass")
    p.box((a - .88, a - .13), (-.75, .75), (z, z + H), "beam")                                    # a grating to stand on
    for n in range(5):
        p.box((a - .75, a - .25), (-.63 + n * .25, -.5 + n * .25), (z, z + H), "deck2")


def stairs(p, level):
    """From the deck up to the wheel, one on each side of the door: the same steps layout.luau and morsalto/init.luau have solid."""
    tread, nose = ("deck0", "deck2"), {1: "deck3", 2: "brass", 3: "core"}[level]
    shine = {1: "rail", 2: "brass2", 3: "gold"}[level]
    r0, r1 = STAIR
    for s in (1, -1):
        def across(a, b):
            return tuple(sorted((s * a, s * b)))
        p.box((-9.25, -5.62), across(r0, r1), (DECK + .13, POOP + 1.0), None)                   # nothing else is in the way
        for n in range(1, 7):
            top, a = DECK + .5 * n, -5.75 - .5 * n
            p.box((a - .5, a), across(r0, r1), (top - .13, top), tread[n % 2])
            p.box((a - .12, a), across(r0, r1), (top - .13, top), nose)
            p.box((a - .25, a - .12), across(r0, r1), (top - .5, top - .13), "low1" if level < 3 else "dark1")
        for i in range(cell(-9.25, 0), cell(-6.12, 0)):                                         # what carries them, at each side
            a = LO[0] + (i + .5) * H
            up = DECK - 5.75 - a
            for r in (r0 - .13, r1 - .13):
                p.box((a - .06, a + .06), across(r, r + .13), (max(DECK, up - .72), up - .05), "beam")
        for r in (r0 - .13, r1 - .13):                                                          # hand rails
            for n in (1, 3, 5):
                top, a = DECK + .5 * n, -6.0 - .5 * n
                p.box((a - .06, a + .07), across(r, r + .13), (top, top + .95), "rail")
            p.bar((-6.3, s * (r + .06), DECK + 1.5), (-9.3, s * (r + .06), POOP + .85), .1, .1, shine, square=True)
            p.box((-6.45, -6.2), across(r - .06, r + .19), (DECK, DECK + 1.62), "beam")         # the post at its foot, with a knob
            p.disc((-6.32, s * (r + .06), DECK + 1.72), 2, .16, .1, shine)


# ---------------------------------------------------------------- masts and sails
def sail(p, a, z, half, belly, level, salt, phase, swing):
    """A square sail hung `a` ahead: its foot and head at z, its half width at both."""
    p.moves((a + .12, 0, z[1] + .25), (0, 1, 0), (swing, phase))
    rnd = np.random.default_rng(salt)
    patches = [(rnd.uniform(-.8, .7), rnd.uniform(.12, .8), rnd.integers(4), rnd.uniform(.35, .85)) for _ in range(8 if level == 1 else 0)]
    k0, k1 = cell(z[0], 2), cell(z[1] + .1, 2)
    was = {}
    for k in range(k0, k1):
        zz = LO[2] + (k + .5) * H
        t = (zz - z[0]) / (z[1] - z[0])
        w = lerp(half[0], half[1], t)
        for j in range(cell(-w, 1), cell(w, 1) + 1):
            r = LO[1] + (j + .5) * H
            u = r / w
            if abs(u) > 1 or t < .11 * (1 - u * u):
                continue
            if level == 1 and t < .16 and noise(j // 2, salt, 1) > .62 + t * 2:   # the foot is in rags
                continue
            deep = belly * (1 - (.6 if level < 3 else .35) * u * u) * math.sin(clamp(t * .85 + .15) * math.pi) ** .8
            i = cell(a + .12 + deep, 0)
            panel = int(math.floor((r + 20) / .75))
            if level == 1:
                m = f"sail{int(noise(panel, k // 11, salt) * 3)}"
                if j % 6 == 0:
                    m = "seam"
            elif level == 2:
                m = f"clean{panel % 2}" if panel % 4 < 2 else "red" if (k // 9) % 2 else "red2"
            else:
                m = f"cloth{int(noise(panel, k // 11, salt) * 3)}"
                if (abs(u) > .93 or t > .96) and level == 3:
                    m = "core"
            for q, b, c, e in patches:
                x, y = abs(r - q * w), abs(zz - lerp(z[0], z[1], b))
                if x < e and y < e * .8:
                    m = f"sew{c}"
                    if (x > e - .13 or y > e * .8 - .13) and (j + k) % 3 == 0:
                        m = "caulk"
            if level < 3 and abs(t - .8) < .012 + H / 2 / (z[1] - z[0]):          # the reef: a band, with its ties
                m = "seam" if j % 5 else "rope2"
            if level == 2 and z[0] < 6.5 and half[0] > 4.5:                       # her skull, on the mainsail
                m = emblem(r, zz - lerp(z[0], z[1], .52), m)
            before = was.get(j, i)
            for q in range(min(i, before), max(i, before) + 1):
                p.g[q, j, k] = IX[m]
                p.b[q, j, k] = p.bone
            was[j] = i
    p.fixed()
    for s in (1, -1):                                                             # the yard, its irons, its footrope, and a sheet at each clew
        p.bar((a, 0, z[1] + .28), (a, s * (half[1] + .75), z[1] + .28), .2, .11, "yard")
        for n in np.arange(.8, half[1], 1.1 if level == 1 else 1.6):
            p.ring((a, s * n, z[1] + .28), 1, .19, .07, .07, "rope" if level < 3 else "gold")
        if level == 1:
            p.rope((a - .25, s * .4, z[1] + .1), (a - .25, s * (half[1] + .5), z[1] + .1), "rope", sag=.45)
    p.ring((a, 0, z[1] + .28), 0, .3, .09, .35, "iron")


def emblem(r, z, m):
    x = abs(r)
    if x ** 2 + (z - .35) ** 2 < 1.1 or (x < .62 and -1.25 < z < 0):
        if (x - .42) ** 2 + (z - .25) ** 2 < .085 or (x < .13 and -.45 < z < -.15) or (z < -.75 and int(x / H) % 2 and z > -1.25):
            return "cap"
        return "bone"
    for s in (1, -1):                                                             # two guns crossed under it
        if abs(z + .95 - s * r * .55) < .16 and .7 < x < 1.9:
            return "cap"
    return m


def flag(p, a, top, long, level, phase, skull):
    p.moves((a - .3, 0, top - 1), (0, 0, 1), (12, phase))
    for n in range(int(long / H)):
        r = .2 * math.sin(n * .34) * min(1, n / 6)
        for k in range(int((1.7 - (.12 if n > long / H - 5 else 0)) / H)):
            zz = top - 1.9 + k * H
            q = (cell(a - .3 - n * H, 0), cell(r, 1), cell(zz, 2))
            nxt = cell(.2 * math.sin((n + 1) * .34) * min(1, (n + 1) / 6), 1)
            m = "black" if level < 3 else "cloth1"
            if skull:
                x, y = abs(n * H - long * .5), zz - (top - .95)
                if x * x + y * y < .17 and not (abs(x - .16) < .08 and abs(y) < .1) or (x < .2 and -.6 < y < -.3 and n % 2):
                    m = "bone"
            if level == 3 and k in (0, 12):
                m = "core"
            for j in range(min(q[1], nxt), max(q[1], nxt) + 1):
                p.g[q[0], j, q[2]] = IX[m]
                p.b[q[0], j, q[2]] = p.bone
    p.fixed()


def vele(level):
    p = Part()
    wood = "mast" if level < 3 else "dark0"
    for n, (a, top) in enumerate(MASTS):
        p.bar((a, 0, DECK - .1), (a, 0, top), .45, .2, wood, ends=False)
        p.bar((a, 0, DECK), (a, 0, DECK + .3), .62, .55, "beam2", ends=False)
        for z in np.arange(DECK + 1.1, top - 1, 1.6 if level == 1 else 2.4):       # hoops
            t = (z - DECK) / (top - DECK)
            p.ring((a, 0, z), 2, lerp(.45, .2, t) + .03, .09, .1, {1: "rope", 2: "brass", 3: "gold"}[level])
        p.bar((a, 0, top), (a, 0, top + .25), .22, .22, "gold", ends=False)
    for a, zs in ((5.5, (12.5,)), (-1.5, (13.5, 20.0))):                          # tops, where one stands and looks out
        for z in zs:
            p.disc((a, 0, z), 2, 1.12, .12, "yard")
            p.ring((a, 0, z + .12), 2, 1.06, .08, .08, "rail")
            for n in range(12):
                o = n * math.tau / 12
                p.box((a + 1.04 * math.cos(o) - .06, a + 1.04 * math.cos(o) + .06), (1.04 * math.sin(o) - .06, 1.04 * math.sin(o) + .06), (z + .1, z + .8), "rail")
            p.ring((a, 0, z + .85), 2, 1.05, .1, .08, "rail" if level < 3 else "gold")
    if level == 3:
        for a, top in MASTS[:2]:
            p.bar((a, 0, top + .25), (a, 0, top + 1.0), .32, .06, "core")
    square = [(6.0, (6.0, 12.0), (4.25, 3.75), 1.25), (6.0, (14.0, 18.5), (3.25, 2.5), 1.0), (-1.0, (6.0, 13.0), (4.75, 4.25), 1.5), (-1.0, (15.0, 19.5), (3.5, 2.75), 1.0)]
    for n, (a, z, half, belly) in enumerate(square):
        sail(p, a, z, half, belly, level, 20 + n, (0., .7, 1.9, 2.7)[n], (2.4, 3.2, 2.2, 3.0)[n])
    if level > 1:                                                                 # one more on each, higher: more sail to go faster
        sail(p, 6.0, (19.0, 20.6), (2.1, 1.5), .3, level, 30, 1.4, 3.4)
        sail(p, -1.0, (20.9, 22.9), (2.2, 1.5), .3, level, 31, 3.3, 3.4)
    # The bowsprit and its stay sails; the spanker, on its slanted yard astern.
    p.bar((11.3, 0, 5.0), (19.6, 0, 10.0), .3, .13, wood)
    for t in (.3, .55, .8) if level < 3 else ():
        c = [lerp(u, v, t) for u, v in zip((11.3, 0, 5.0), (19.6, 0, 10.0))]
        p.bar(c, (c[0] + .2, 0, c[2] + .12), .34 - t * .12, .34 - t * .12, "rope")
    cloth = {1: ("sail0", "sail1", "sail2"), 2: ("clean0", "clean1", "red"), 3: ("cloth0", "cloth1", "cloth2")}[level]

    def flat(at, along, phase, swing, inside, salt):
        p.moves(at, along, (swing, phase))
        j = cell(.01, 1)
        for i in range(N[0]):
            a = LO[0] + (i + .5) * H
            for k in range(cell(7, 2), cell(20, 2)):
                z = LO[2] + (k + .5) * H
                e = inside(a, z)
                if e is None or p.g[i, j, k]:
                    continue
                strip = int(math.floor((z + a * .35) / .9))
                m = cloth[int(noise(strip, salt, 2) * 3)] if level != 2 else cloth[2] if strip % 4 == 0 else cloth[strip % 2]
                if e < .13:
                    m = "core" if level == 3 else "rope2"
                elif level == 1 and abs((z + a * .35) / .9 % 1 - .5) < .07:
                    m = "seam"
                elif level == 1 and noise(int(a * 1.3) + salt, int(z * 1.1), 8) > .87:
                    m = f"sew{(int(a) + int(z)) % 4}"
                p.g[i, j, k] = IX[m]
                p.b[i, j, k] = p.bone
        p.fixed()

    def tri(v):
        """How deep inside a triangle (a, z): None outside."""
        def f(a, z):
            d = []
            for n in range(3):
                (x0, y0), (x1, y1) = v[n], v[(n + 1) % 3]
                d.append(((x1 - x0) * (z - y0) - (y1 - y0) * (a - x0)) / math.hypot(x1 - x0, y1 - y0))
            d = [-q for q in d] if sum(d) < 0 else d
            return min(d) if min(d) > 0 else None
        return f

    def jib(low, high, tack, clew, end, salt, rail=True):
        """A sail hung by rings a hand under its stay (low to high), from `tack` back to 7.4; a line from its
        fore corner to the bowsprit at `end`, a sheet each side from its after one down to the rail, or one to
        the stay below (a model holds 16384 faces, and a slanting rope is all faces)."""
        up = (high[1] - low[1]) / (high[0] - low[0])
        z = lambda a: low[1] + (a - low[0]) * up - .32
        body = tri(((low[0] - .5, z(low[0] - .5)), (7.4, z(7.4)), clew))

        def inside(a, zz):
            e = body(a, zz)
            return None if e is None or a > tack else min(e, tack - a + .01)     # no farther out than it is a cell or two high
        p.rope((low[0], 0, low[1]), (high[0], 0, high[1]))
        flat((low[0], 0, low[1]), (high[0] - low[0], 0, high[1] - low[1]), 1.2, 3.0, inside, salt)
        for a in np.arange(7.9, tack, 1.7):
            p.box((a - .07, a + .07), (-.09, .16), (z(a) - .06, z(a) + .42), {1: "rope", 2: "brass", 3: "gold"}[level])
        p.rope((tack - .1, 0, z(tack) - .1), (end[0], 0, end[1]))
        for s in (1, -1) if rail else ():
            p.rope((clew[0], s * .06, clew[1] + .1), (7.7, s * (one_wide(7.7, 3.9) - .1), 5.05), "rope", sag=.25)
        if not rail:
            p.rope((clew[0], 0, clew[1] + .1), (clew[0], 0, clew[1] - 1.0))
    if level == 1:
        jib((19.5, 10.2), (5.5, 20.4), 18.2, (7.9, 8.4), (18.3, 9.2), 5)
    else:                                                                         # two, each on its own
        jib((17.3, 8.75), (5.5, 17.4), 16.0, (7.9, 8.4), (16.3, 8.0), 5)
        jib((19.5, 10.2), (5.5, 20.4), 17.2, (7.6, 16.9), (18.6, 9.4), 6, rail=False)
    # Over the head of whoever steers.
    p.bar((-7.6, 0, 10.6), (-11.8, 0, 15.2), .16, .1, "yard")
    p.bar((-7.6, 0, 9.8), (-12.1, 0, 10.8), .16, .1, "yard")

    def spanker(a, z):
        if a > -7.75 or a < -11.9:
            return None
        t = (-7.6 - a) / 4.4
        low, high = 10.05 + .98 * t, 10.5 + 4.6 * t
        return min(z - low, high - z, a + 11.95) if low < z < high else None
    flat((-7.6, 0, 10.0), (0, 0, 1), 3.4, 3.0, spanker, 7)
    # What holds the masts: stays along her, shrouds down to boards outside the rail, with steps across.
    p.rope((5.3, 0, 20.4), (-1.4, 0, 22.6))
    p.rope((-1.8, 0, 21.0), (-7.2, 0, 16.2))
    p.rope((19.4, 0, 9.7), (14.8, 0, 6.6))
    for a, top, back in ((5.5, 12.4, 1.2), (-1.5, 13.4, 1.6), (-7.25, 13.0, -2.0)):              # the last mast's lead ahead: beside it are the stairs
        for s in (1, -1):
            feet = [a - back + n * .93 for n in range(2 if level == 2 and a < -5 else 3)]     # level 2 is at the faces' limit
            w = max(one_wide(f, 3.9) for f in feet) + .55
            p.box((feet[0] - .3, feet[-1] + .3), tuple(sorted((s * (w - .38), s * (w + .12)))), (3.95, 4.12), "beam")
            for f in feet:
                p.box((f - .06, f + .06), tuple(sorted((s * w, s * (w + H)))), (4.12, 4.6), "iron")
                p.rope((f, s * (w + .06), 4.6), (a + (f - a) * .1, s * .5, top), "rope")
            for z in np.arange(5.4, top - .6, (1.0, 2.4, 2.4)[level - 1]):
                t = (z - 4.6) / (top - 4.6)
                r = lerp(w + .06, .5, t)
                p.rope((lerp(feet[0], a + (feet[0] - a) * .1, t), s * r, z), (lerp(feet[-1], a + (feet[-1] - a) * .1, t), s * r, z), "rope2", only=False)
    if level == 1:
        p.bar((-1.5, 0, 9.4), (-1.5, 0, 10.6), .5, .5, "iron", ends=False)        # the mast was broken once: a splint
        for z in (9.4, 10.0, 10.6):
            p.ring((-1.5, 0, z), 2, .52, .09, .1, "rope")
    flag(p, 5.5, 20.9, 2.0, level, .4, False)
    flag(p, -1.5, 23.4, 3.0, level, 2.2, True)
    flag(p, -7.25, 16.4, 1.75, level, 4.1, False)
    return p


# ---------------------------------------------------------------- guns
def cannoni(level):
    p = Part()
    for s in (1, -1):
        p.moves((0, 0, 0), (0, 1, 0), None, -.42 * s)                             # they spring back when they fire: along her width
        for a in GUNS:
            w = one_wide(a, 2.25)

            def c(out, da=0., dz=0.):
                return (a + da, s * (w + out), 2.25 + dz)
            if level == 1:
                p.bar(c(-.5), c(1.05), .26, .19, "iron", ends=False)
                for out, r in ((-.3, .3), (.15, .27), (.6, .25)):
                    p.disc(c(out), 1, r, .07, "iron3")
                p.disc(c(1.08), 1, .29, .1, "iron2")
                p.disc(c(1.16), 1, .13, .07, "port")
            elif level == 2:
                for d in (-.21, .21):
                    p.bar(c(-.5, d), c(1.45, d), .23, .16, "brass", ends=False)
                    for out in (.1, .5, .9):
                        p.disc(c(out, d), 1, .23, .07, "brass2")
                    p.disc(c(1.5, d), 1, .23, .1, "brass3")
                    p.disc(c(1.6, d), 1, .1, .06, "port")
                p.box((a - .3, a + .3), tuple(sorted((s * (w + .2), s * (w + .35)))), (2.0, 2.56), "iron3")
            else:
                p.bar(c(-.5), c(1.75), .2, .12, "core", ends=False)
                for out, r in ((-.1, .36), (.35, .34), (.8, .31), (1.25, .28)):
                    p.ring(c(out), 1, r - .1, .13, .09, "gold")
                for d, e in ((.27, 0), (-.27, 0), (0, .27), (0, -.27)):
                    p.rope(c(-.3, d, e), c(1.3, d * .75, e * .75), "iron3")
                p.bar(c(1.7), c(2.1), .2, .05, "core2")
    p.fixed()
    # Two swivel guns on the rail forward, two more astern of the second level, on the rail about the wheel.
    for a in (8.6, -11.9)[:1 if level == 1 else 2]:
        for s in (1, -1):
            w = one_wide(a, DECK + .5) - .12 if a > 0 else 3.05
            z = float(rim(np.array(a))) + .06 if a > 0 else POOP + .86
            m = {1: "iron", 2: "brass", 3: "gold"}[level]
            p.box((a - .06, a + .06), tuple(sorted((s * (w - .06), s * (w + .07)))), (z, z + .37), "iron3")
            p.bar((a - .1, s * (w - .5), z + .47), (a + .1, s * (w + .9), z + .47), .15, .1, m)
            if level == 3:
                p.disc((a + .1, s * (w + .95), z + .47), 1, .1, .07, "core2")
    return p


# ---------------------------------------------------------------- engines and propellers
PROPS = ((-8.25, 5.3, 1.8, 2.0), (-14.25, 1.8, 2.0, 1.5))


def motori(level):
    p = Part()
    metal, light, dark = {1: ("iron", "iron2", "iron3"), 2: ("brass", "brass3", "brass2"), 3: ("dark2", "gold", "dark0")}[level]
    fat = {1: 1.0, 2: 1.15, 3: 1.15}[level]
    for s in (1, -1):
        r, z = s * 1.75, -1.5
        p.bar((-5.8, r, z), (2.2, r, z), .9 * fat, .9 * fat, metal, ends=False)
        p.bar((2.2, r, z), (3.7, r, z), .9 * fat, .3, light, ends=False)
        s_, (x, y, zz) = p.near((-6.2, r, z), (4, r, z), 1.4)
        some = p.g[s_] > 0
        o = np.arctan2(zz - z, y - r)
        i = np.floor((x + 40) / H).astype(int)
        p.g[s_][some & (i % 9 == 0)] = IX[dark]                                   # plates, rivets, windows on the crystal
        p.g[s_][some & (i % 9 == 4) & (np.floor(o * 5).astype(int) % 2 == 0)] = IX[light]
        slit = some & (np.abs(np.mod(x + 40, 2.0) - 1) < .4) & (np.abs(np.mod(o + math.pi / 6, math.pi / 3) - math.pi / 6) < .16) & (x < 2)
        p.g[s_][slit] = IX["core"]
        for a in (-5.2, -2.6, 0., 2.0):
            p.ring((a, r, z), 0, .9 * fat + .02, .12, .14, "brass" if level < 3 else "gold")
        p.bar((3.4, r, z), (4.0, r, z), .28, .06, "core")
        p.ring((-6.0, r, z), 0, .82 * fat, .16, .3, light)                        # the mouth, and what comes out of it
        p.disc((-5.9, r, z), 0, .68, .1, "core")
        for n in range(9 + 4 * level):
            f = n / (9 + 4 * level)
            q = .62 * fat * (1 - f) ** .8 * (1 if n % 4 else .8)
            p.disc((-6.2 - n * H, r, z), 0, max(q, .08), .07, "core2" if f < .25 else "core")
        for a in (-3.7, .8):                                                      # what holds them to the keel
            p.box((a, a + .9), tuple(sorted((r - .2 * s, r + .25 * s))), (-.8, .7), "beam2")
            p.box((a - .1, a + 1.), tuple(sorted((r - .35 * s, r + .4 * s))), (-.75, -.55), "iron3")
            p.bar((a + .45, r, -.4), (a + .45, s * .15, .3), .12, .12, "iron3")
        for n, d in enumerate((-.35, .1)):                                        # pipes
            p.rope((-5, r + s * (.95 * fat), z + d), (2, r + s * (.95 * fat), z + d), "brass2" if level < 3 else "core", only=None)
        if level > 1:                                                             # scoops at the sides; at the third, wings of crystal
            p.bar((-1.0, r + s * 1.2, z), (1.4, r + s * 1.2, z), .42, .3, light if level == 2 else "dark1", ends=False)
            p.disc((1.45, r + s * 1.2, z), 0, .24, .08, "core")
        if level == 3:
            for n in range(9):
                p.box((-4.6 + n * .33, -1.4 + n * .1), tuple(sorted((r + s * (1.05 + n * H * 1.5), r + s * (1.05 + (n + 1.1) * H * 1.5)))), (-1.62 + n * .06, -1.5 + n * .06), "core" if n % 3 == 2 else "gold")
    if level > 1:                                                                 # a third under the keel
        p.bar((-5.0, 0, -2.3), (1.0, 0, -2.3), .55, .55, metal, ends=False)
        p.bar((1.0, 0, -2.3), (1.9, 0, -2.3), .55, .1, "core", ends=False)
        for a in (-4.6, -3, -1.4, .2):
            p.ring((a, 0, -2.3), 0, .56, .1, .12, light)
        for n in range(12):
            p.disc((-5.1 - n * H, 0, -2.3), 0, .42 * (1 - n / 13), .07, "core2" if n < 4 else "core")
        p.box((-2.5, -1.7), (-.2, .2), (-2., -.4), "iron3")
    blades = {1: 4, 2: 6, 3: 6}[level]
    for a, r0, z, long in PROPS:
        for s in (1, -1):
            r = s * r0
            if long == 2.0:                                                       # out on an arm from the hull
                p.bar((a - .75, s * 2.6, z + .1), (a - .75, r, z), .24, .2, "beam")
                p.rope((a - .75, s * 3.4, 3.4), (a - .75, r, z + .25), "iron3")
                p.rope((a - 1.6, s * 2.9, 1.6), (a - .8, r, z - .1), "iron3")
                p.bar((a - 1.3, r, z), (a - .2, r, z), .42, .5, metal, ends=False)
                p.ring((a - .55, r, z), 0, .5, .08, .12, light)
                p.disc((a - 1.35, r, z), 0, .25, .1, "core")
            else:
                p.bar((a + .15, r, z), (a + 1.9, r, z), .22, .22, metal, ends=False)
            if level > 1:                                                         # a hoop round the blades
                p.ring((a, r, z), 0, long + .32, .13, .3, "brass" if level == 2 else "gold")
                p.ring((a, r, z), 0, long + .32, .07, .14, "brass3" if level == 2 else "core")
                for n in range(3):
                    o = math.pi / 2 + n * math.tau / 3
                    q = (a - .5 if long == 2.0 else a + .5)
                    p.rope((q, r, z), (a + (.25 if long < 2 else -.25), r + (long + .3) * math.cos(o), z + (long + .3) * math.sin(o)), "iron3")
            p.moves((a, r, z), (1, 0, 0), ("spin", s))
            p.bar((a - .15, r, z), (a + .45, r, z), .3, .1, "brass2" if level < 3 else "gold", ends=False)
            s_, (x, y, zz) = p.near((a, r, z), (a, r, z), long + .3)
            q, o = np.hypot(y - r, zz - z), np.arctan2(zz - z, y - r)
            turn = np.mod(o + (x - a) * 1.6, math.tau / blades) - math.tau / blades / 2
            chord = (.2 + (.24 if blades == 4 else .1) * np.sin(np.clip(q / long, 0, 1) * math.pi * .8)) / np.maximum(q, .2)
            blade = (q > .2) & (q < long) & (np.abs(turn) < chord) & (np.abs(x - a) < .13)
            p.put((s_, blade), "brass" if level < 3 else "core", only=False)
            p.put((s_, blade & (q > long - .25)), "brass3" if level < 3 else "core2")
            p.put((s_, blade & (q < .55)), "brass2" if level < 3 else "gold")
            p.fixed()
    return p


# ---------------------------------------------------------------- the skull at her bow
def prua(level):
    p = Part()
    g = p.g
    x, y, z = A - 13.8, np.abs(R), Z - 4.95
    head = (y / 1.4) ** 2.15 + (np.abs(x) / 1.4) ** 2.2 + (np.abs(z) / 1.4) ** 2.2 < 1
    g[head] = IX["bone"]
    cheek = (y < 1.15) & (x > -.6) & (x < 1.2) & (z > -1.75) & (z < -.6)
    g[cheek] = IX["bone"]
    brow = ((y - .62) ** 2 / .42 + (z - .42) ** 2 / .06 < 1) & (x > .7) & (x < 1.38)
    g[brow] = IX["bone2"]
    socket = ((y - .6) ** 2 + (z + .05) ** 2 < .2) & (x > .55)
    g[socket] = 0
    g[socket & (x < .72)] = IX["port"]
    lit = ((y - .6) ** 2 + (z + .05) ** 2 < (.05 if level == 1 else .1)) & (x > .55) & (x < .95)
    g[lit] = IX["eye"]
    g[(y < .2 - (z + .3) * .4) & (z > -.72) & (z < -.3) & (x > .6)] = 0
    g[(y < .3) & (z > -.75) & (z < -.25) & (x > .5) & (x < .65)] = IX["port"]
    mouth = (y < 1.) & (z > -1.35) & (z < -1.1) & (x > .7) & (x < 1.2)
    g[mouth] = IX["port"]
    teeth = (y < .95) & (z > -1.65) & (z < -.85) & (np.abs(x - 1.2) < .1)
    g[teeth & (J % 3 != 0) & ~mouth] = IX["bone"]
    g[teeth & (J % 3 == 0)] = IX["bone3"]
    some = g == IX["bone"]
    g[some & (noise(I // 2, J // 2, K // 2) > .84)] = IX["bone2"]
    crack = (np.abs(R - .35 - .2 * np.sin(Z * 4)) < .08) & (z > .5) & some
    if level == 1:
        g[crack] = IX["bone3"]
        p.box((13.0, 14.0), (-1.45, -1.25), (5.2, 5.7), "iron")                   # mended with a plate
    for s in (1, -1):                                                             # rails back to the hull, knees between them
        prev = None
        for n in range(13):
            t = n / 12
            a = lerp(13.2, 8.4, t)
            r = s * max(lerp(1.1, one_wide(8.4, 3.6) + .2, t ** .8), one_wide(a, 3.6) + .2)
            hi, lo = (a, r, lerp(5.4, 5.35, t) - .35 * math.sin(t * math.pi)), (a, r, lerp(3.9, 3.5, t) - .3 * math.sin(t * math.pi))
            if prev:
                p.bar(prev[0], hi, .13, .13, "gold")
                p.bar(prev[1], lo, .13, .13, "gold")
            if n % 2 == 1:
                p.rope(lo, hi, "gold2")
            prev = (hi, lo)
        a, w = 7.5, one_wide(7.5, 3.0) + .3                                       # an anchor at the cathead, its chain
        p.box((a - .1, a + .1), tuple(sorted((s * (w - .3), s * (w + .4)))), (4.0, 4.25), "beam")
        m = "iron" if level < 3 else "gold"
        p.box((a - .07, a + .07), tuple(sorted((s * (w + .13), s * (w + .3)))), (1.8, 3.9), m)
        p.box((a - .6, a + .6), tuple(sorted((s * (w + .13), s * (w + .3)))), (3.3, 3.45), "beam")
        for q in (-1, 1):
            p.bar((a, s * (w + .2), 1.85), (a + q * .7, s * (w + .2), 2.15), .1, .1, m)
            p.bar((a + q * .7, s * (w + .2), 2.1), (a + q * .62, s * (w + .2), 2.5), .16, .05, m)
        p.ring((a, s * (w + .2), 4.0), 1, .16, .07, .07, "iron2")
    if level > 1:                                                                 # a ram of iron under the jaw, and tusks
        m, edge = ("iron", "iron2") if level == 2 else ("dark2", "gold")
        p.bar((11.2, 0, 2.2), (17.2, 0, 2.6), .62, .1, m)
        for a in (12.2, 13.4, 14.6):
            p.ring((a, 0, 2.2 + (a - 11.2) * .066), 0, .62 - (a - 11.2) * .087, .11, .12, edge)
        p.bar((12.6, 0, 3.4), (13.4, 0, 2.6), .22, .22, "iron3")
        for s in (1, -1):
            prev = None
            for n in range(7):
                t = n / 6
                c = (14.6 + 1.9 * t, s * (1.05 + .55 * math.sin(t * 2.2)), 3.65 - .35 * math.sin(t * math.pi) + t * t * 1.1)
                if prev:
                    p.bar(prev, c, .24 - t * .15, .22 - t * .15, "bone2" if level == 2 else "core")
                prev = c
        p.ring((13.6, 0, 5.9), 2, 1.12, .12, .14, "brass" if level == 2 else "gold")   # a band round the brow
    if level == 3:                                                                # horns, and a crown
        for s in (1, -1):
            prev = None
            for n in range(9):
                t = n / 8
                c = (13.6 - 1.4 * math.sin(t * 2.4), s * (1.25 + 1.2 * math.sin(t * 1.9)), 5.6 + 2.6 * t)
                if prev:
                    p.bar(prev, c, .34 - t * .28, .32 - t * .28, "core" if n > 3 else "bone3")
                prev = c
        for n in range(8):
            o = n * math.tau / 8
            p.bar((13.6 + .95 * math.cos(o), .95 * math.sin(o), 6.1), (13.6 + 1.05 * math.cos(o), 1.05 * math.sin(o), 6.75), .15, .06, "gold")
    return p


# ---------------------------------------------------------------- the captain's cabin
def cabina(level):
    p = Part()
    g = p.g
    wood = ("plank0", "plank1", "plank2") if level < 3 else ("dark0", "dark1", "dark2")
    out = np.clip((-11 - A) / 2, 0, 1)
    low = DECK - .8 * out
    half = 2.95 + .12 * np.clip((Z - 4) / 3, 0, 1)
    room = (A > -13.6) & (A < -9.3) & (Z >= low) & (Z < 7.1) & (np.abs(R) < half)
    within = (A > -13.35) & (A < -9.55) & (Z >= low + .25) & (Z < 6.85) & (np.abs(R) < half - .25)
    shell = room & ~within
    boards, _ = tones(K // 3 + 7, 18, wood, 21)
    g[shell] = boards[shell]
    across = noise(J // 14, K // 3, 5)
    ends = shell & ((A > -9.55) | (A < -13.35))
    g[ends] = np.choose((across * 3).astype(int), [IX[w] for w in wood])[ends]
    post = shell & (np.abs(R) > half - .3) & ((A > -9.6) | (A < -13.3) | (np.abs(A + 11.45) < .16))
    g[post] = IX["beam"]
    edge, shine = ("gold2", "gold") if level != 2 else ("brass2", "brass3")
    for s in (1, -1):                                                             # windows with their bars; sills
        for a in (-12.5, -10.5):
            w = shell & (R * s > 0) & (np.abs(A - a) < .6) & (np.abs(Z - 5.65) < .7) & (np.abs(R) > 2.5)
            g[w] = IX["glass"]
            g[w & ((np.abs(np.abs(A - a) - .54) < .08) | (np.abs(np.abs(Z - 5.65) - .63) < .08))] = IX[edge]
            g[w & ((np.abs(A - a) < .07) | (np.abs(Z - 5.75) < .06))] = IX["beam"]
            r = tuple(sorted((s * 2.95, s * 3.3)))
            p.box((a - .75, a + .75), r, (4.8, 4.95), "beam")
            p.box((a - .75, a + .75), r, (6.4, 6.52), shine)
    for r in (-2.0, -.7, .7, 2.0):
        w = ends & (A < -13) & (np.abs(R - r) < .5) & (np.abs(Z - 5.55) < .8)
        g[w] = IX["glass"]
        g[w & ((np.abs(np.abs(R - r) - .44) < .08) | (np.abs(np.abs(Z - 5.55) - .73) < .08))] = IX[edge]
        g[w & ((np.abs(R - r) < .07) | (np.abs(Z - 5.6) < .06))] = IX["beam"]
    # The gallery astern, on brackets, with its rail; scrolls of gold at the corners.
    p.box((-14.6, -13.5), (-2.9, 2.9), (4.25, 4.4), "beam")
    for r in np.arange(-2.75, 2.8, .5):
        p.box((-14.6, -14.47), (r - .06, r + .07), (4.4, 5.0), "rail")
    p.box((-14.65, -14.4), (-2.95, 2.95), (5.0, 5.12), shine)
    for s in (1, -1):
        p.both((-14.6, -13.6), (2.8, 2.93), (4.95, 5.12), shine)
        for n in range(5):
            p.bar((-14.4 + n * .16, s * 2.2, 4.25 - n * .22), (-14.3 + n * .16, s * 2.2, 4.05 - n * .22), .13, .13, "beam2")
        for z in (4.3, 5.5, 6.7):
            p.ring((-13.7, s * 3.05, z), 1, .2, .08, .1, shine)
        p.box((-13.75, -13.6), tuple(sorted((s * 2.95, s * 3.12))), (3.4, 7.1), shine)
    p.box((-13.75, -13.55), (-2.2, 2.2), (3.35, 4.1), "lid" if level < 3 else "cloth0")   # her name's board
    p.box((-13.85, -13.7), (-2.2, 2.2), (3.35, 3.47), shine)
    p.box((-13.85, -13.7), (-2.2, 2.2), (4.0, 4.12), shine)
    for n in range(9):
        if n != 4:
            p.box((-13.85, -13.7), (-1.9 + n * .44, -1.68 + n * .44), (3.6, 3.87), shine)
    # The door, its lantern.
    p.box((-9.4, -9.2), (-.75, .75), (DECK, 6.25), "door")
    for r in (-.37, 0, .37):
        p.box((-9.22, -9.2), (r - .06, r + .06), (DECK, 6.25), "beam2")
    p.both((-9.35, -9.15), (.75, .9), (DECK, 6.4), shine)
    p.box((-9.35, -9.15), (-.9, .9), (6.25, 6.4), shine)
    p.box((-9.2, -9.05), (.4, .55), (5.0, 5.15), shine)
    p.both((-9.35, -9.2), (1.1, 1.85), (5.1, 6.2), shine)
    p.both((-9.32, -9.18), (1.22, 1.73), (5.22, 6.08), "glass")
    p.both((-9.32, -9.16), (1.42, 1.54), (5.22, 6.08), "beam")
    # The roof: tiles hanging out all round; on it the deck she is steered from, its rail open where the stairs come up.
    tile = (Z > 6.9) & (Z < 7.4) & (np.abs(R) < 3.6 - (Z - 6.9) * .7) & (A > -14.2 + (Z - 6.9) * .7) & (A < -8.7 - (Z - 6.9) * .7)
    tile &= ~((np.abs(R) < 2.9) & (A > -13.4) & (A < -9.5) & (Z < 7.25))
    tile &= ~((np.abs(R) > STAIR[0] - .15) & (A > -9.25))
    g[tile] = np.where((J // 2 + I // 2) % 2 == 0, IX["roof" if level < 3 else "cloth0"], IX["roof2" if level < 3 else "cloth1"])[tile]
    top = (Z > POOP - .25) & (Z < POOP) & (np.abs(R) < 3.13) & (A > -13.75) & (A < -9.25)
    deck, ends_ = tones(J // 2 + 30, 16, ("deck0", "deck1", "deck2"), 31)
    g[top] = np.where(ends_, IX["deck3"], deck)[top]
    lip = top & ((np.abs(R) > 3.0) | (A < -13.62) | (A > -9.38))
    g[lip] = IX["beam" if level < 3 else "gold2"]
    side, bow = 3.0, STAIR[0]
    for a in np.arange(-13.5, -9.4, .5):
        p.both((a, a + H), (side, side + H), (POOP, POOP + .7), "rail")
    for r in np.arange(-2.75, 2.8, .5):
        p.box((-13.62, -13.5), (r, r + H), (POOP, POOP + .7), "rail")
    for r in np.arange(-1.75, 1.8, .5):
        p.box((-9.5, -9.38), (r, r + H), (POOP, POOP + .7), "rail")
    p.box((-13.75, -13.5), (-side - H, side + H), (POOP + .7, POOP + .85), "rail")
    p.box((-9.5, -9.25), (-bow, bow), (POOP + .7, POOP + .85), "rail")
    p.both((-13.75, -9.25), (side - H, side + H), (POOP + .7, POOP + .85), "rail")
    for a, r in ((-13.75, side - H), (-9.5, side - H), (-9.5, bow - .25)):                      # posts at the corners and by the stairs
        p.both((a, a + .25), (r, r + .25), (POOP, POOP + 1.1), shine)

    def lantern(a, r, z, tall):
        p.box((a - .12, a + .13), (r - .12, r + .13), (z, z + tall), "iron")
        p.disc((a, r, z + tall + .06), 2, .55, .07, "brass" if level < 3 else "gold")
        p.bar((a, r, z + tall + .15), (a, r, z + tall + 1.15), .36, .42, "lamp" if level < 3 else "core", ends=False)
        for n in range(6):
            o = n * math.tau / 6
            p.rope((a + .47 * math.cos(o), r + .47 * math.sin(o), z + tall + .1), (a + .47 * math.cos(o), r + .47 * math.sin(o), z + tall + 1.2), "brass2", only=None)
        p.bar((a, r, z + tall + 1.2), (a, r, z + tall + 1.7), .58, .1, "brass" if level < 3 else "gold", ends=False)
    if level < 3:
        lantern(-13.9, 0, POOP, 1.9)
    if level > 1:
        lantern(-13.9, 2.7, POOP + .3, .9)
        lantern(-13.9, -2.7, POOP + .3, .9)
        a, r = -10.3, -1.35                                                        # a spyglass on a post, in the corner by the port stair
        p.box((a - .19, a + .19), (r - .19, r + .19), (POOP, POOP + .9), "beam" if level < 3 else "dark1")
        p.bar((a - .85, r, POOP + 1.0), (a + .45, r, POOP + 1.45), .14, .2, "brass" if level < 3 else "gold")
        p.bar((a + .4, r, POOP + 1.43), (a + .85, r, POOP + 1.58), .25, .25, "brass3", ends=False)
        p.disc((a + .85, r, POOP + 1.59), 0, .18, .08, "core")
        p.ring((a, r, POOP + 1.28), 0, .24, .08, .1, "iron3")
    if level == 3:                                                                # a star of crystal in rings of gold
        c = (-13.9, 0, 11.0)
        p.bar((-13.9, 0, POOP), (-13.9, 0, 10.0), .2, .12, "gold2")
        p.bar(c, c, .5, .5, "core2")
        for n in range(3):
            p.ring(c, n, 1.05 + n * .14, .08, .08, "gold")
    return p


PARTS = {"scafo": scafo, "cabina": cabina, "prua": prua, "cannoni": cannoni, "motori": motori, "vele": vele}
OWNS = list(PARTS)                                                                # who keeps a cube that two would have: the first


def fleet():
    """Every part at every level, no cube in two parts."""
    made = {(n, l): PARTS[n](l) for n in PARTS for l in (1, 2, 3)}
    taken = np.zeros(N, bool)
    for n in OWNS:
        mine = np.zeros(N, bool)
        for l in (1, 2, 3):
            q = made[n, l]
            q.g[taken] = 0
            mine |= q.g > 0
        taken |= mine
    return made


# ---------------------------------------------------------------- to a model
KINDS = {IX[n]: cubes.PLAIN for n in NAMES}
for names, kind in ((("plank0", "plank1", "plank2", "plank3", "low0", "low1", "low2", "dark0", "dark1", "dark2"), cubes.boards(0, 3)), (("deck0", "deck1", "deck2", "deck3"), cubes.boards(0, 2)),
                    (("roof", "roof2", "lid", "lid2"), cubes.boards(0, 2)), (("beam", "beam2", "rail", "door", "yard", "patch2"), cubes.boards(0)), (("mast", "mast2"), cubes.boards(2)),
                    (("sail0", "sail1", "sail2", "seam", "sew0", "sew1", "sew2", "sew3", "red", "red2", "clean0", "clean1", "cloth0", "cloth1", "cloth2", "black", "cap"), cubes.CLOTH),
                    (("gold", "gold2", "iron", "iron2", "iron3", "patch", "brass", "brass2", "brass3"), cubes.METAL), (("bone", "bone2", "bone3"), cubes.BONE), (("moss", "rope", "rope2", "caulk"), cubes.ROUGH)):
    KINDS.update({IX[n]: kind for n in names})


def write(stem, g, bones, moving, about, h=H, rgb=RGB):
    cubes.write(OUT, stem, cubes.quads(g, GLOWS, bones, about), LO, h, rgb, KINDS, PX, moving, "make_morsalto.py")


def burnt(made):
    """What the Lantern has left of ships like her: the same lines, twice as coarse, black and in holes."""
    grey = RGB.mean(1, keepdims=True)
    dull = (RGB * .45 + grey * .55) * .42 * np.array((1.12, .98, .88)) + 3
    for n in GLOW + ("gold", "gold2"):
        dull[IX[n]] *= .5
    small = [n // 2 for n in N]
    i, j, k = np.meshgrid(*[np.arange(n) for n in small], indexing="ij")
    for stem, names in (("relitto", ("scafo", "cabina", "prua")), ("relitto_vele", ("vele",))):
        g = np.zeros(small, np.uint8)
        for n in names:
            q = made[n, 1].g[:small[0] * 2, :small[1] * 2, :small[2] * 2].reshape(small[0], 2, small[1], 2, small[2], 2).transpose(0, 2, 4, 1, 3, 5).reshape(*small, 8)
            g = np.where(g > 0, g, q.max(-1))
        rag = noise(i // 5, j // 4, k // 4)
        if stem == "relitto_vele":
            cloth = np.isin(g, [IX[n] for n in NAMES if n.startswith(("sail", "sew", "seam", "black"))])
            g[cloth & (rag > .5)] = 0
        else:
            low = k * 2 * H + LO[2]
            g[(rag > .87) & (low < 3.4)] = 0
            g[(rag > .8) & (low > 6.5)] = 0
        write(stem, g, np.zeros(small, np.uint8), [], g, H * 2, np.clip(dull, 0, 255))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    made = fleet()
    base = np.zeros(N, np.uint8)
    for n in PARTS:
        base |= made[n, 1].g

    def one(key):
        if key == "burnt":
            return burnt(made)
        q = made[key]
        write("morsalto_%s_%d" % key, q.g, q.b, q.bones, np.maximum(base, q.g))
    # Several at once where the system can share what is made already.
    jobs = [multiprocessing.get_context("fork").Process(target=one, args=(k,)) for k in ("burnt", *made) if len(sys.argv) < 4 or k == (sys.argv[2], int(sys.argv[3]))]
    for at in range(0, len(jobs), 4):
        for j in jobs[at:at + 4]:
            j.start()
        for j in jobs[at:at + 4]:
            j.join()
            assert j.exitcode == 0
