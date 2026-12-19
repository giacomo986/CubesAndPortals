#!/usr/bin/env python3
"""The game's creatures in cubes of 2 cm, built cube by cube in code and put on a model's own bones.

    tools/creature_cubes.py [--out DIR] NAME [NAME ...]      (or: all)

This is how the game's people and monsters are made (docs/MODDING.md, "A creature in cubes"): a concept
first, drawn from ahead, then the shape in three dimensions, with sides and a back of its own. The
creatures are in creatures_*.py, a function each; the concepts in ../CubesAndPortals-extra/concepts.

Only the mesh of the model is replaced: its bones, its clips and whatever it holds or carries (`keep`)
stay as they were. The colours go in one picture beside the model (NAME_cubes.png), so the whole body is
one draw call, and what glows another. Python and PIL, no Blender.

A body is drawn standing at rest, in cubes: x (i) to its right, y (j) ahead, z (k) up, the origin between
the feet. Its joints: ankle 5, knee 20, hip 37 (legs at x 5.75), waist 44, chest 55, neck 66, shoulder 62
(arms at x 13.25), elbow 47, wrist 33, the fingers' end 24.
"""
import glob
import json
import math
import os
import random
import struct
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from species_cubes import Figure, noise   # noqa: E402

REPO = os.path.dirname(HERE)
CUBE = 0.02
PX = 3                  # pixels of the picture to a cube's side
WIDE = 1024             # the picture's width
# Two bones' cubes in one plane flicker: every bone's shell lies out of its grid by a hair of its own (metres).
OUT = {"spine": 2, "thigh_L": 1, "thigh_R": 2, "foot_L": 1, "foot_R": 2, "chest": 3, "head": 5, "upper_arm_L": 6,
       "upper_arm_R": 6, "forearm_L": 7, "forearm_R": 7, "hand_L": 8, "hand_R": 8, "shin_L": 3, "shin_R": 4,
       "arm_L": 6, "arm_R": 6, "leg_L": 1, "leg_R": 2, "arm_L#fore": 7, "arm_R#fore": 7}
WAYS = [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]
TRUNK = ("hips", "spine", "chest")


class Body(Figure):
    """A creature: bone -> {(i, j, k): the colour's name}, and what its colours are. Each cube's shade is a little
    its own, but for the `plain` ones; `glow` are those that shine."""

    def __init__(self, colours, plain=(), glow=(), seed=1):
        super().__init__()
        self.colours, self.plain, self.glow = dict(colours), set(plain) | set(glow), set(glow)
        self.rng = random.Random(seed)
        self.arm_x = 13.25

    def put(self, bone, colour, *at):
        for c in at:
            col = colour
            while callable(col):        # a pattern: the colour by the place, which may be a pattern again
                col = col(*c)
            self.bones.setdefault(bone, {})[c] = col

    # ---- tools
    def side(self, s, x):
        """The x of the right side, on the side s (1 right, -1 left)."""
        return x if s > 0 else -1 - x

    def both(self, bone, colour, x, y, z):
        """A box on each side, given for the right. A bone ending in "_" gets R or L."""
        for s, end in ((1, "R"), (-1, "L")):
            self.box(bone + end if bone.endswith("_") else bone, colour, x if s > 0 else (-x[1], -x[0]), y, z)

    def all(self, bones=None):
        return [(b, c, col) for b in (bones or list(self.bones)) for c, col in self.bones.get(b, {}).items()]

    def shows(self, bone, c, others=()):
        """The ways in which a cube is open."""
        return [w for w in WAYS if not any((c[0] + w[0], c[1] + w[1], c[2] + w[2]) in self.bones.get(b, ())
                                           for b in (bone, *others))]

    def dye(self, bones, colour, where, only=None):
        """Colours the cubes there are, all round: `where(i, j, k)`, of the colours `only`."""
        for b, c, old in self.all(bones):
            if where(*c) and (only is None or old in only):
                self.put(b, colour, c)

    def over(self, bones, colour, where, up=False):
        """A layer one cube thick laid on what there is, all round (and on top, with `up`): straps, a vest, a hem."""
        new = []
        for b, c, _ in self.all(bones):
            if where(*c):
                for w in self.shows(b, c, bones):
                    if w[2] == 0 or up and w[2] > 0:
                        new.append((b, tuple(p + q for p, q in zip(c, w))))
        for b, c in new:
            self.put(b, colour, c)

    def rounded(self, colours, axes=3, where=lambda *c: True):
        """Corners (axes 3), or edges too (2), taken off what has those colours."""
        for b, c in [(b, c) for b, c, col in self.all() if col in colours and where(*c)
                     and len({next(a for a in range(3) if w[a]) for w in self.shows(b, c)}) >= axes]:
            del self.bones[b][c]

    def stains(self, on, colour, count, r, where=lambda *c: True):
        """Blots of a colour on cubes that show and have the colour `on`."""
        there = sorted((c, b) for b, c, col in self.all() if col == on and where(*c) and self.shows(b, c))
        for at, _ in self.rng.sample(there, min(count, len(there))):
            for c, b in there:
                if math.dist(c, at) < r * self.rng.uniform(.6, 1.1):
                    self.put(b, colour, c)

    def strands(self, base, others, bones=("head",), long=.14):
        """Hair's colour runs down a column and changes now and then."""
        tone = {}
        for b, c, col in sorted(self.all(bones), key=lambda a: a[1]):
            if col == base:
                if c[:2] not in tone or self.rng.random() < long:
                    tone[c[:2]] = self.rng.choice((base, base, *others))
                self.put(b, tone[c[:2]], c)

    def tuft(self, colour, base, step, length, width=4, bone="head", tip=None, curl=1.6):
        """A lock, a spike or a horn from `base` along `step`, thinning to one cube."""
        n_all = round(length * 2)
        for n in range(n_all):
            t = n / n_all
            at = [b + s * n / 2 for b, s in zip(base, step)]
            at[2] += curl * t * t * (1 if step[2] > -.3 else -.6)
            w = max(1.0, width * (1 - t) ** .8)
            lo = [math.floor(a - w / 2 + .5) for a in at]
            for i in range(round(w)):
                for j in range(round(w)):
                    for k in range(round(w)):
                        c = (lo[0] + i, lo[1] + j, lo[2] + k)
                        if c not in self.bones.get(bone, ()):
                            self.put(bone, tip if tip and t > .7 else colour, c)

    def limb(self, bone, colour, a, b, r0, r1=None, bend=(0, 0, 0)):
        """A round limb from a to b, r0 thick at a and r1 at b; `bend` is how far its middle goes aside."""
        n = max(1, round(math.dist(a, b) * 1.5))
        for s in range(n + 1):
            t = s / n
            r = r0 + ((r0 if r1 is None else r1) - r0) * t
            self.ball(bone, colour, [p + (q - p) * t + c * 4 * t * (1 - t) for p, q, c in zip(a, b, bend)], (r, r, r))

    def ragged(self, bone, low, deep, colours=None):
        """A torn hem: the columns that reach down to `low` end at their own height."""
        mine = self.bones[bone]
        for at in sorted({(c[0] // 2, c[1] // 2) for c, v in mine.items() if c[2] == low and (not colours or v in colours)}):
            n = self.rng.choice((0, 0, 1, 2, 2, 3, deep))
            for c in [c for c, v in mine.items() if (c[0] // 2, c[1] // 2) == at and c[2] < low + n
                      and (not colours or v in colours)]:
                del mine[c]

    def cut(self, bone, where):
        for c in [c for c in self.bones.get(bone, {}) if where(*c)]:
            del self.bones[bone][c]

    # ---- a body's parts, to be dressed further
    def legs(self, cloth, boot, sole, cuff=None, top=8, w=0.0, toe=0.0, knee=None):
        """Right leg and foot; mirror() makes the other. `top`: where the boot ends; `w`: how much stouter."""
        x = 5.75
        self.tube("foot_R", sole, (0, 1), (x, 2.6 + toe / 2, 4.3 + w, 6.8 + toe / 2), power=4)
        self.tube("foot_R", boot, (1, 4), (x, 2.6 + toe / 2, 4.1 + w, 6.5 + toe / 2), (x, 2.0, 4.0 + w, 5.6), power=4)
        self.tube("foot_R", boot, (4, 7), (x, .3, 3.8 + w, 4.3 + w), power=3.5)
        if top > 7:
            self.tube("shin_R", boot, (6, top), (x, 0, 3.9 + w, 4.2 + w), (x, 0, 4.2 + w, 4.5 + w), power=3.5)
        self.tube("shin_R", cloth, (max(6, top - 1), 20), (x, 0, 4.0 + w, 4.3 + w), (x, 0, 4.3 + w, 4.6 + w), power=3.5)
        if cuff:
            self.tube("shin_R", cuff, (top, top + 3), (x, 0, 4.8 + w, 5.1 + w), power=3.6)
        self.ball("shin_R", knee or cloth, (x, 0, 20.2), (3.7 + w, 4.0 + w, 3.8))
        self.tube("thigh_R", cloth, (20, 37), (x, 0, 4.4 + w, 4.7 + w), (5.5, 0, 4.8 + w, 5.5 + w), power=3.5)

    def trunk(self, top, low, belt=None, w=0.0, d=0.0, belly=0.0, waist=0.0):
        """Hips in `low`, the rest in `top`, up to the shoulders; `w` wider, `d` deeper, `belly` ahead, `waist` slimmer."""
        self.tube("hips", low, (34, 44), (0, 0, 9.7 + w, 6.2 + d), (0, belly * .3, 9.6 + w - waist, 6.2 + d + belly * .5), power=3)
        self.tube("spine", top, (44, 55), (0, belly * .4, 9.8 + w - waist, 6.5 + d + belly * .6),
                  (0, .2 + belly * .2, 10.0 + w, 6.8 + d + belly * .3), power=2.9)
        self.tube("chest", top, (55, 62), (0, .2 + belly * .2, 10.0 + w, 6.9 + d + belly * .3), (0, 0, 10.0 + w, 6.1 + d), power=2.9)
        self.tube("chest", top, (62, 67), (0, 0, 9.8 + w, 5.9 + d), (0, 0, 5.8, 4.8), power=2.8)
        if belt:
            self.tube("hips", belt, (41, 44), (0, belly * .3, 10.4 + w - waist, 7.0 + d + belly * .5), power=3)

    def arms(self, sleeve, skin, to=36, cuff=None, w=0.0, glove=None, shoulder=0.0, fist=False):
        """Right arm and hand; the sleeve ends at z `to`."""
        x = self.arm_x = 13.25 + max(0, w) * .8
        up = sleeve if to < 62 else skin
        self.ball("upper_arm_R", up, (x - .6, 0, 60.6 + shoulder * .3), (4.2 + w + shoulder, 4.3 + w + shoulder, 4.4 + shoulder * .6), power=2.4)
        self.tube("upper_arm_R", lambda i, j, k: sleeve if k >= to else skin, (47, 61), (x, 0, 3.6 + w, 3.8 + w),
                  (x - .1, 0, 3.8 + w, 4.1 + w))
        self.ball("forearm_R", skin if to > 47 else sleeve, (x, 0, 47.2), (2.9 + w, 3.1 + w, 3.0))
        if to > 36:
            self.tube("forearm_R", skin, (33, 47), (x, 0, 2.6 + w * .6, 2.9 + w * .6), (x, 0, 3.2 + w, 3.4 + w))
        else:
            self.tube("forearm_R", skin, (33, 36), (x, 0, 2.5 + w * .6, 2.8 + w * .6))
        if to < 47:
            self.tube("forearm_R", sleeve, (to, 47), (x, 0, 3.4 + w, 3.6 + w), (x, 0, 3.5 + w, 3.7 + w))
        if cuff:
            bone = "forearm_R" if to < 46 else "upper_arm_R"
            self.tube(bone, cuff, (to, to + 3), (x, 0, 4.1 + w, 4.3 + w))
        hand, g = glove or skin, (.5 if glove else 0) + w * .4
        self.tube("hand_R", hand, (28, 34), (x + .2, .3, 2.1 + g, 3.4 + g), (x, .1, 2.3 + g, 3.0 + g), power=3.5)
        if glove:
            self.tube("forearm_R", glove, (33, 38), (x, 0, 3.4 + w, 3.7 + w), (x, 0, 4.0 + w, 4.3 + w))
        a, b = math.floor(x - 1.2 - g), math.floor(x + 1.8 + g)
        for n, y in enumerate((-3, -1, 1, 3) if w > .8 or glove else (-3, -1, 1)):
            wide = 2 if not (n == 3) else 1
            self.box("hand_R", hand, (a, b), (y, y + wide), (24 + (n in (0, 3)), 28))
            if n:      # the gap between two fingers, seen from its outer side
                self.cut("hand_R", lambda i, j, k, y=y: k < 27 and j == y - 1 and i == b - 1 and noise(j, k) < 2)
        self.box("hand_R", hand, (a, b - 1), (3 + round(g), 5 + round(g)), (27, 31))

    def skull(self, skin, jaw=5.4, rx=8.4, top=87, ears=True):
        self.tube("neck", skin, (62, 69), (0, -.4, 3.9, 3.9))
        self.tube("head", skin, (67, 72), (0, 1.0, jaw, 5.6), (0, .2, rx - .7, 7.3), power=4)
        self.tube("head", skin, (72, 83), (0, 0, rx, 7.8), power=5)
        self.tube("head", skin, (83, top), (0, -.2, rx - .4, 7.4), (0, -.3, rx - 2.2, 5.8), power=3.5)
        if ears:
            x = round(rx)
            self.both("head", skin, (x, x + 2), (-2, 1), (74, 79))
            self.both("head", skin, (x, x + 1), (-2, 2), (75, 78))

    def eyes(self, iris="iris", white="white", lash="lash", brow="brow", sad=0, thick=2, pupil="pupil", glint="glint",
             heavy=False):
        """Five wide and four high, on the flat of the face; `sad` lifts the brows' inner ends (negative: a scowl)."""
        for s in (1, -1):
            at = [(self.side(s, x), k) for x in range(2, 7) for k in range(75, 79)]
            self.on_front("head", white, *at)
            self.on_front("head", iris, *((self.side(s, x), k) for x in (3, 4, 5) for k in range(75, 79)))
            if pupil:
                self.on_front("head", pupil, *((self.side(s, x), k) for x in (3, 4) for k in (76, 77)))
            self.on_front("head", lash, *((self.side(s, x), 79) for x in range(2, 7)))
            if heavy:
                self.on_front("head", lash, *((self.side(s, x), 78) for x in range(2, 7)))
            if brow:
                for x in range(1, 8):
                    k = 80 + round(sad * (4 - x) / 4)
                    self.on_front("head", brow, *((self.side(s, x), k + n) for n in range(thick)), out=1)
        if glint:
            self.on_front("head", glint, (4, 78 - heavy), (-4, 78 - heavy))

    def nose(self, colour, big=0):
        self.on_front("head", colour, *((x, k) for x in (-1, 0) for k in range(73, 77 + big)), out=1)
        self.on_front("head", colour, *((x, k) for x in range(-2, 2) for k in (73, 74)), out=1)
        self.on_front("head", colour, (-1, 73), (0, 73), (-1, 74), (0, 74), out=1)

    def hair(self, colour, low=72, brow=82, out=0.0, where=lambda *c: True):
        """Hair over the skull and behind it down to `low`, the face and the ears left free."""
        self.ball("head", colour, (0, -.5, 77), (9.6 + out, 9.8 + out, 11 + out), power=3.6,
                  where=lambda i, j, k: where(i, j, k) and k >= (brow if j > 4 else 80 if j > 1 else 79 if j > -3 else low)
                  and (i, j, k) not in self.bones["head"])

    def teeth(self, gap, tooth, k=69, wide=4, high=3, uneven=True):
        """An open mouth with two rows of teeth."""
        self.on_front("head", gap, *((x, z) for x in range(-wide, wide) for z in range(k, k + high)))
        for x in range(-wide, wide):
            if x % 2 and not (uneven and noise(x, k) < .2):
                self.on_front("head", tooth, (x, k + high - 1))
            elif not x % 2 and not (uneven and noise(x, k, 5) < .3):
                self.on_front("head", tooth, (x, k))

    def skirt(self, colour, z, low, high, slit=None, fold=0.0, power=3.0, thin=1.6, where=lambda *c: True):
        """Cloth hanging open below the hips, half of it on each leg: a coat's tails, an apron, a robe. (x, y, rx, ry)
        at both ends; `slit(i, j, k)` is left out."""
        for bone, way in (("thigh_R", 1), ("thigh_L", -1)):
            part = Figure()
            part.tube(bone, colour, z, low, high, power=power, where=lambda i, j, k: (i >= 0) == (way > 0) and where(i, j, k)
                      and not (slit and slit(i, j, k)))
            inner = Figure()
            inner.tube(bone, colour, z, (*low[:2], low[2] - thin, low[3] - thin), (*high[:2], high[2] - thin, high[3] - thin), power=power)
            knee = {}
            for c, col in part.bones.get(bone, {}).items():
                if c not in inner.bones.get(bone, ()):
                    knee[c] = col
            for c, col in knee.items():
                self.put(bone, col, c)

    def done(self):
        """bone -> {cube: rgb} and which of those shine."""
        table, out = {}, {}

        def rgb(name, shade=1.0):
            h = self.colours[name]
            return tuple(min(255, round(int(h[n:n + 2], 16) * shade)) for n in (0, 2, 4))
        for bone, cells in self.bones.items():
            out[bone] = {}
            for c, name in without_crumbs(cells, 4, bone).items():
                out[bone][c] = table.setdefault((name, n := 1 if name in self.plain else int(noise(*c) * 3)), rgb(name, (.93, 1, 1.06)[n]))
        shine = {rgb(name) for name in self.glow}
        return out, lambda colour, i, k: colour in shine


def without_crumbs(cells, least, bone=""):
    """Without the pieces smaller than that which hang on nothing."""
    left, kept = set(cells), {}
    while left:
        piece, todo = [], [left.pop()]
        while todo:
            c = todo.pop()
            piece.append(c)
            for w in WAYS:
                n = (c[0] + w[0], c[1] + w[1], c[2] + w[2])
                if n in left:
                    left.discard(n)
                    todo.append(n)
        if len(piece) >= least:
            kept.update((c, cells[c]) for c in piece)
    return kept


GUNNER = {"hips": "hips", "spine": "chest", "chest": "chest", "neck": "chest", "head": "head", "thigh": "leg", "shin": "leg",
          "foot": "leg", "upper_arm": "arm", "forearm": "arm#fore", "hand": "arm#fore"}


def merged(bones, names):
    """The robot's bones made the fewer ones of another skeleton. "arm#fore" is a part of `arm` with a frame of its own."""
    out = {}
    for bone, cells in bones.items():
        stem, side = (bone[:-2], bone[-2:]) if bone[-2:] in ("_L", "_R") else (bone, "")
        name, _, part = names.get(stem, stem).partition("#")
        out.setdefault(name + side + ("#" + part if part else ""), {}).update(cells)
    return out


def straight(f, body):
    """A figure on fewer bones, its arms hanging as drawn. `sides`: what that skeleton calls the right and the left."""
    bones, glow = body.done()
    right, left = f.get("sides", ("_R", "_L"))
    names = {**{k: v.partition("#")[0] for k, v in GUNNER.items()}, **f.get("names", {})}
    out = {}
    for name, cells in merged(bones, names).items():
        out.setdefault(name[:-2] + {"_R": right, "_L": left}[name[-2:]] if name[-2:] in ("_R", "_L") else name, {}).update(cells)
    return out, glow, {}


def gunner(f, body):
    """A figure on a soldier's bones, its arms bent to hold a gun: `hands` are where the two hands are (metres, the
    first the right one's), `shoulders` how far out and how high the arms' joints."""
    bones, glow = body.done()
    out, size = merged(bones, GUNNER), f["size"]
    frames = {}
    for side, hand in zip((1, -1), f.get("hands", ((.12, .27, 1.13), (-.04, .41, 1.13)))):
        x, z = f.get("shoulders", (.22, 1.4))
        s = (side * x, 0.0, z)
        upper, fore = 15 * size, 17 * size
        v = [b - a for a, b in zip(s, hand)]
        far = math.sqrt(sum(c * c for c in v))
        d = [c / far for c in v]
        far = min(far, (upper + fore) * .999)
        along = (upper ** 2 - fore ** 2 + far ** 2) / (2 * far)
        pole = (side * .6, -.35, -1.0)
        dot = sum(a * b for a, b in zip(pole, d))
        pole = [a - dot * b for a, b in zip(pole, d)]
        n = math.sqrt(sum(c * c for c in pole))
        off = math.sqrt(max(0, upper ** 2 - along ** 2))
        elbow = [a + along * b + off * c / n for a, b, c in zip(s, d, pole)]
        wrist = [a + far * b for a, b in zip(s, d)]
        mid = side * body.arm_x * size
        for part, a, b, joint in (("", s, elbow, 62), ("#fore", elbow, wrist, 47)):
            frames["arm" + ("_R" if side > 0 else "_L") + part] = hung(a, b, (mid, 0.0, joint * size))
    return out, glow, frames


# Another skeleton's bones by the robot's: the bone, and the one its far end is at (None: it only moves with its start).
MIXAMO = {"hips": ("Hips", None), "spine": ("Spine01", None), "chest": ("Spine", None), "neck": ("neck", None), "head": ("Head", None),
          "thigh_R": ("RightUpLeg", "RightLeg"), "shin_R": ("RightLeg", "RightFoot"), "foot_R": ("RightFoot", None),
          "upper_arm_R": ("RightArm", "RightForeArm"), "forearm_R": ("RightForeArm", "RightHand"),
          "hand_R": ("RightHand", "RightForeArm")}
MIXAMO.update({a[:-1] + "L": tuple(b and b.replace("Right", "Left") for b in c) for a, c in MIXAMO.items() if a[-1] == "R"})


def rest(path):
    """Where a model's bones are at rest: name -> (to its right, ahead, up), metres."""
    doc, bins = load(path)
    acc = doc["accessors"][doc["skins"][0]["inverseBindMatrices"]]
    v = doc["bufferViews"][acc["bufferView"]]
    out = {}
    for n, joint in enumerate(doc["skins"][0]["joints"]):
        m = struct.unpack_from("<16f", bins[v["buffer"]], v.get("byteOffset", 0) + acc.get("byteOffset", 0) + 64 * n)
        a, q = [[m[c * 4 + r] for c in range(3)] for r in range(3)], m[12:15]
        det = sum(a[0][i] * (a[1][(i + 1) % 3] * a[2][(i + 2) % 3] - a[1][(i + 2) % 3] * a[2][(i + 1) % 3]) for i in range(3))
        at = [-sum((a[(c + 1) % 3][(r + 1) % 3] * a[(c + 2) % 3][(r + 2) % 3]
                    - a[(c + 1) % 3][(r + 2) % 3] * a[(c + 2) % 3][(r + 1) % 3]) / det * q[c] for c in range(3)) for r in range(3)]
        out[doc["nodes"][joint]["name"]] = (at[0], -at[2], at[1])
    return out


def posed(f, body):
    """A figure on a skeleton that rests in another pose (arms held out, legs apart): each limb is turned to lie from
    its joint to the next. `turned` is -1 for a skeleton that looks the other way. `held`: where the right hand holds
    what is drawn upright on the bone "held", its handle round the middle, its edge ahead (the place in cubes, how far it
    leans away from the arm's line, how far it is turned about it, degrees)."""
    bones, glow = body.done()
    held = bones.pop("held", None)
    at, size = rest(os.path.join(REPO, f["model"] + ".gltf")), f["size"]
    rows = {"upper_arm": (62, 47), "forearm": (47, 33), "hand": (33, 25), "thigh": (37, 20), "shin": (20, 5), "foot": (5, 0)}
    out, frames, way = {}, {}, f.get("turned", 1)
    upright = ((way, 0, 0), (0, way, 0), (0, 0, 1))
    for bone, cells in bones.items():
        name, end = f.get("bones", MIXAMO)[bone]
        out.setdefault(name, {}).update(cells)
        stem, side = bone[:-2], 1 if bone.endswith("_R") else -1
        a = at[name]
        if stem not in rows or end == "upright":
            frames[name] = upright, (a[0], a[1], 0)
            continue
        top, low = rows[stem]
        mid = side * body.arm_x * size if top > 37 and "arm" in stem or stem == "hand" else \
            side * sum(abs(c[0] + .5) for c in cells) / len(cells) * size
        pivot = (mid, 0.0, top * size)
        if end is None:
            frames[name] = upright, [p - q for p, q in zip(a, pivot)]
        elif stem == "hand":            # goes on the way the forearm goes
            frames[name] = hung(a, [2 * p - q for p, q in zip(a, at[end])], pivot, turned=way)
        else:
            frames[name] = hung(a, at[end], pivot, (top - low) * size, way)
    if held:
        grip, *angles = f["held"]
        (st, ct), (sa, ca) = ((math.sin(v), math.cos(v)) for v in map(math.radians, angles))
        hand, start = frames["RightHand"]
        turn = lambda v: [sum(hand[m][r] * v[m] for m in range(3)) for r in range(3)]     # noqa: E731
        out["RightHand#held"] = held
        frames["RightHand#held"] = ([turn(v) for v in ((ca, -sa, 0), (-ct * sa, -ct * ca, -st), (st * sa, st * ca, -ct))],
                                    [p + q * size for p, q in zip(start, turn(grip))])
    return out, glow, frames


def hung(a, b, pivot, length=None, turned=1):
    """The frame of a limb drawn hanging from `pivot`, when it goes from a to b: its three directions and its origin.
    With the length it was drawn at it is drawn out, or in, to reach b."""
    down = [q - p for p, q in zip(a, b)]
    n = math.sqrt(sum(c * c for c in down))
    d = [c / n for c in down]
    # An arm held out sideways keeps its front ahead, one that goes ahead or hangs is turned about the shoulders' line.
    ahead = [0, turned, 0] if abs(d[0]) > .9 else [0, -d[2] * turned, d[1] * turned]
    dot = sum(p * q for p, q in zip(ahead, d))
    ahead = [p - dot * q for p, q in zip(ahead, d)]
    n = math.sqrt(sum(c * c for c in ahead))
    ahead = [c / n for c in ahead]
    up = [-c for c in d]
    right = [ahead[1] * up[2] - ahead[2] * up[1], ahead[2] * up[0] - ahead[0] * up[2], ahead[0] * up[1] - ahead[1] * up[0]]
    if length:
        up = [c * math.dist(a, b) / length for c in up]
    axes = (right, ahead, up)
    return axes, [a[r] - sum(axes[m][r] * pivot[m] for m in range(3)) for r in range(3)]


def quads(cubes, glows, longest=96):
    """The faces that show, those side by side in one plane made one whatever their colours:
    (axis, way, at, a, b, w, h, glow, the colours, row by row)."""
    out = []
    for axis in range(3):
        u, v = (axis + 1) % 3, (axis + 2) % 3
        for way in (1, -1):
            layers = {}
            for c, colour in cubes.items():
                n = list(c)
                n[axis] += way
                if tuple(n) not in cubes:
                    layers.setdefault(c[axis], {})[c[u], c[v]] = (colour, glows(colour, (c[0] + .5) , (c[2] + .5) ))
            for at, face in layers.items():
                for a, b in sorted(face):
                    if (a, b) not in face:
                        continue
                    g = face[a, b][1]
                    w = h = 1

                    def same(x, y):
                        return (x, y) in face and face[x, y][1] == g
                    while h < longest and same(a, b + h):
                        h += 1
                    while w < longest and all(same(a + w, b + n) for n in range(h)):
                        w += 1
                    out.append((axis, way, at, a, b, w, h, g,
                                [[face[a + m, b + n][0] for m in range(w)] for n in range(h)]))
                    for m in range(w):
                        for n in range(h):
                            del face[a + m, b + n]
    return out


def picture(all_quads):
    """Every quad's colours in one picture, with a border of its own edge about each. Returns it and the corners."""
    order = sorted(range(len(all_quads)), key=lambda n: (-all_quads[n][1][6], -all_quads[n][1][5]))
    places, x, y, tall = {}, 0, 0, 0
    for n in order:
        w, h = all_quads[n][1][5] * PX + 2, all_quads[n][1][6] * PX + 2
        if x + w > WIDE:
            x, y, tall = 0, y + tall, 0
        places[n] = (x, y)
        x, tall = x + w, max(tall, h)
    im = Image.new("RGB", (WIDE, y + tall))
    px = im.load()
    for n, (x, y) in places.items():
        _, (_, _, _, _, _, w, h, _, colours) = all_quads[n]
        for q in range(h * PX + 2):
            row = colours[min(h - 1, max(0, (q - 1) // PX))]
            for p in range(w * PX + 2):
                px[x + p, y + q] = row[min(w - 1, max(0, (p - 1) // PX))]
    return im, places


def load(path):
    with open(path) as fh:
        doc = json.load(fh)
    return doc, [open(os.path.join(os.path.dirname(path), b["uri"]), "rb").read() for b in doc["buffers"]]


def write(model, bones, glow, out_dir, keep=(), size=CUBE, strength=1.0, frames=None):
    """The model again with these cubes for a body. `keep`: the names of its materials, or of the bones whose
    pieces stay, e.g. what a hand holds. `frames`: a bone's own place (rotation 3x3, origin) when its cubes are
    not drawn straight on the model's axes."""
    doc, bins = load(model)
    stem = os.path.splitext(os.path.basename(model))[0]
    joints = [doc["nodes"][j].get("name") for j in doc["skins"][0]["joints"]]
    lists = []
    for bone, cubes in bones.items():
        if not cubes:
            continue
        if bone.partition("#")[0] not in joints:
            sys.exit(f"{model} has no bone {bone}; it has {joints}")
        lists += [(bone, q) for q in quads(cubes, glow)]
    im, places = picture(lists)
    data, views, accessors = bytearray(), [], []

    def view(raw, target=None):
        data.extend(bytes(-len(data) % 4))
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw), **({"target": target} if target else {})})
        data.extend(raw)
        return len(views) - 1

    moved, seen = {}, {}

    def carry(n):
        """An accessor of the old file, its bytes copied to the new one; equal bytes once."""
        if n is None or n in moved:
            return moved.get(n)
        acc = dict(doc["accessors"][n])
        v = doc["bufferViews"][acc["bufferView"]]
        wide = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}[acc["componentType"]] * \
            {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[acc["type"]]
        step, at = v.get("byteStride", wide), v.get("byteOffset", 0) + acc.get("byteOffset", 0)
        raw = b"".join(bins[v["buffer"]][at + m * step:at + m * step + wide] for m in range(acc["count"]))
        if raw not in seen:
            seen[raw] = view(raw)
        acc.pop("byteOffset", None)
        acc["bufferView"] = seen[raw]
        accessors.append(acc)
        moved[n] = len(accessors) - 1
        return moved[n]

    def new(raw, kind, typ, count, **more):
        accessors.append({"bufferView": view(raw, more.pop("target", 34962)), "componentType": kind, "type": typ,
                          "count": count, **more})
        return len(accessors) - 1

    prims, materials = [], []
    cell = size 
    for lit in (False, True):
        mine = [n for n, (_, q) in enumerate(lists) if q[7] == lit]
        if not mine:
            continue
        pos, nrm, uv, jnt, idx = [], [], [], [], []
        for n in mine:
            bone, (axis, way, at, a, b, w, h, _, _) = lists[n]
            hair = OUT.get(bone, 4) * .0002
            joint = joints.index(bone.partition("#")[0])
            x, y = places[n]
            first = len(pos)
            corners = [((a, b), (0, 0)), ((a + w, b), (w, 0)), ((a + w, b + h), (w, h)), ((a, b + h), (0, h))]
            for (p, q), (s, t) in corners if way > 0 else corners[::-1]:
                c = [0, 0, 0]
                # As far over its own sides, too, or the corners of the body would stand open by that hair.
                c[axis], c[(axis + 1) % 3], c[(axis + 2) % 3] = (
                    (at + (way > 0)) * cell + way * hair, p * cell + (hair if p > a else -hair),
                    q * cell + (hair if q > b else -hair))
                d = [0, 0, 0]
                d[axis] = way
                if frames and bone in frames:       # cubes on axes of their own: i, j, k are its three directions
                    axes, origin = frames[bone]
                    c, d = ([sum(axes[m][r] * v[m] for m in range(3)) + o for r, o in enumerate(to)]
                            for v, to in ((c, origin), (d, (0, 0, 0))))
                    long_ = math.sqrt(sum(v * v for v in d))
                    d = [v / long_ for v in d]
                pos.append((c[0], c[2], -c[1]))
                nrm.append((d[0], d[2], -d[1]))
                uv.append(((x + 1 + s * PX) / im.width, (y + 1 + t * PX) / im.height))
                jnt.append(joint)
            idx += [first, first + 1, first + 2, first, first + 2, first + 3]
        if len(pos) > 65535:
            sys.exit(f"{model}: {len(pos)} corners, more than 65535")
        count = len(pos)
        prims.append({"attributes": {
            "POSITION": new(struct.pack(f"<{count * 3}f", *(v for p in pos for v in p)), 5126, "VEC3", count,
                            min=[min(p[n] for p in pos) for n in range(3)], max=[max(p[n] for p in pos) for n in range(3)]),
            "NORMAL": new(struct.pack(f"<{count * 3}f", *(v for p in nrm for v in p)), 5126, "VEC3", count),
            "TEXCOORD_0": new(struct.pack(f"<{count * 2}H", *(round(v * 65535) for p in uv for v in p)), 5123, "VEC2",
                              count, normalized=True),
            "JOINTS_0": new(b"".join(bytes((j, 0, 0, 0)) for j in jnt), 5121, "VEC4", count),
            "WEIGHTS_0": new(bytes((255, 0, 0, 0)) * count, 5121, "VEC4", count, normalized=True)},
            "indices": new(struct.pack(f"<{len(idx)}H", *idx), 5123, "SCALAR", len(idx), target=34963),
            "material": len(materials)})
        materials.append({"name": stem + ("_glow" if lit else "_cubes"), "doubleSided": False,
                          "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0,
                                                   "roughnessFactor": .9},
                          **({"emissiveFactor": [strength] * 3, "emissiveTexture": {"index": 0}} if lit else {})})

    # What stays of the old mesh, whole primitives of it or, of a primitive, the triangles on a kept bone.
    for mesh in doc["meshes"]:
        for prim in mesh["primitives"]:
            mat = doc["materials"][prim["material"]] if "material" in prim else {"name": "plain"}
            whole = mat["name"] in keep
            names = [b for b in joints if b in keep]
            if not whole and not names:
                continue
            at = prim["attributes"]

            def read(n):
                acc = doc["accessors"][n]
                v = doc["bufferViews"][acc["bufferView"]]
                kind = {5121: "B", 5123: "H", 5125: "I", 5126: "f"}[acc["componentType"]]
                many = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[acc["type"]]
                wide = struct.calcsize("<" + kind * many)
                step, o = v.get("byteStride", wide), v.get("byteOffset", 0) + acc.get("byteOffset", 0)
                return [struct.unpack_from("<" + kind * many, bins[v["buffer"]], o + m * step) for m in range(acc["count"])]
            ids = [n[0] for n in read(prim["indices"])]
            if not whole:
                jn, wt = read(at["JOINTS_0"]), read(at["WEIGHTS_0"])
                first = [joints[j[max(range(4), key=lambda m: w[m])]] for j, w in zip(jn, wt)]
                ids = [n for t in range(0, len(ids), 3) if all(first[q] in names for q in ids[t:t + 3]) for n in ids[t:t + 3]]
            if not ids:
                continue
            used = sorted(set(ids))
            new_at = {n: m for m, n in enumerate(used)}
            attributes = {}
            for name in ("POSITION", "NORMAL", "JOINTS_0", "WEIGHTS_0"):
                got = [read(at[name])[n] for n in used] if name != "POSITION" else None
                if name == "POSITION":
                    allpos = read(at[name])
                    got = [allpos[n] for n in used]
                kind, typ = ("B", 5121) if name == "JOINTS_0" else ("f", 5126)
                if name == "WEIGHTS_0" and doc["accessors"][at[name]]["componentType"] != 5126:
                    top = 255 if doc["accessors"][at[name]]["componentType"] == 5121 else 65535
                    got = [tuple(v / top for v in g) for g in got]
                raw = struct.pack(f"<{len(got) * len(got[0])}{kind}", *(v for g in got for v in g))
                more = {"min": [min(g[n] for g in got) for n in range(3)], "max": [max(g[n] for g in got) for n in range(3)]} \
                    if name == "POSITION" else {}
                attributes[name] = new(raw, typ, "VEC4" if len(got[0]) == 4 else "VEC3", len(got), **more)
            if "baseColorTexture" in mat.get("pbrMetallicRoughness", {}):
                sys.exit(f"{model}: what is kept has a picture of its own ({mat['name']})")
            prims.append({"attributes": attributes, "material": len(materials),
                          "indices": new(struct.pack(f"<{len(ids)}H", *(new_at[n] for n in ids)), 5123, "SCALAR", len(ids),
                                         target=34963)})
            materials.append(mat)

    for anim in doc.get("animations", []):
        for s in anim["samplers"]:
            s["input"], s["output"] = carry(s["input"]), carry(s["output"])
    for skin in doc["skins"]:
        skin["inverseBindMatrices"] = carry(skin["inverseBindMatrices"])
    doc["meshes"] = [{"name": doc["meshes"][0].get("name", stem), "primitives": prims}]
    first = True
    for node in doc["nodes"]:
        if "mesh" in node:
            if first and "skin" in node:
                node["mesh"], first = 0, False
            else:
                del node["mesh"]
                node.pop("skin", None)
    if first:
        sys.exit(f"{model}: no node with a skinned mesh")
    doc["materials"] = materials
    doc["accessors"], doc["bufferViews"] = accessors, views
    doc["textures"] = [{"source": 0, "sampler": 0}]
    doc["samplers"] = [{"magFilter": 9729, "minFilter": 9729, "wrapS": 33071, "wrapT": 33071}]
    doc["images"] = [{"uri": stem + "_cubes.png", "mimeType": "image/png"}]
    # A server sends no file over 1 MiB: a longer one goes on in NAME_2.bin, and so on.
    files = []
    for v in views:
        raw = bytes(data[v["byteOffset"]:v["byteOffset"] + v["byteLength"]])
        if not files or len(files[-1][1]) + len(raw) + 4 > 1 << 20:
            files.append((f"{stem}_{len(files) + 1}.bin" if files else stem + ".bin", bytearray()))
        files[-1][1].extend(bytes(-len(files[-1][1]) % 4))
        v["buffer"], v["byteOffset"] = len(files) - 1, len(files[-1][1])
        files[-1][1].extend(raw)
    doc["buffers"] = [{"uri": uri, "byteLength": len(raw)} for uri, raw in files]
    for stale in ("extensionsUsed", "extensionsRequired"):
        doc.pop(stale, None)
    os.makedirs(out_dir, exist_ok=True)
    im.save(os.path.join(out_dir, stem + "_cubes.png"), optimize=True)
    files += [(stem + ".gltf", json.dumps(doc, separators=(",", ":")).encode())]
    for uri, raw in files:
        path = os.path.join(out_dir, uri)
        if os.path.islink(path):        # it shared another model's file (the brute the zombie's): from now on its own
            os.remove(path)
        with open(path, "wb") as fh:
            fh.write(raw)
    sizes = {uri: len(raw) for uri, raw in files}
    sizes[stem + "_cubes.png"] = os.path.getsize(os.path.join(out_dir, stem + "_cubes.png"))
    print(f"{out_dir}/{stem}: {len(lists)} faces, {sum(map(len, bones.values()))} cubes,",
          ", ".join(f"{uri} {n // 1024} KiB" for uri, n in sizes.items()))
    if max(sizes.values()) > 1 << 20:
        sys.exit(f"{stem}: a file over 1 MiB, which a server does not send")


def write_rigid(model, bones, glow, out_dir, size=CUBE, strength=1.0):
    """A model with no bones, made from nothing but these cubes: what a platform game's creature is, moved and
    turned whole by its mod. Its face (j, ahead) to the model's +z, as the rigid models' are, its feet at 0."""
    stem = os.path.splitext(os.path.basename(model))[0]
    cubes = {}
    for part in bones.values():
        cubes.update(part)
    lists = quads(cubes, glow)
    im, places = picture(list(enumerate(lists)))
    data, views, accessors = bytearray(), [], []

    def new(raw, kind, typ, count, target=34962, **more):
        data.extend(bytes(-len(data) % 4))
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw), "target": target})
        data.extend(raw)
        accessors.append({"bufferView": len(views) - 1, "componentType": kind, "type": typ, "count": count, **more})
        return len(accessors) - 1

    prims, materials = [], []
    for lit in (False, True):
        mine = [n for n, q in enumerate(lists) if q[7] == lit]
        if not mine:
            continue
        pos, nrm, uv, idx = [], [], [], []
        for n in mine:
            axis, way, at, a, b, w, h, _, _ = lists[n]
            x, y = places[n]
            first = len(pos)
            corners = [((a, b), (0, 0)), ((a + w, b), (w, 0)), ((a + w, b + h), (w, h)), ((a, b + h), (0, h))]
            for (p, q), (s, t) in corners if way > 0 else corners[::-1]:
                c = [0, 0, 0]
                c[axis], c[(axis + 1) % 3], c[(axis + 2) % 3] = (at + (way > 0)) * size, p * size, q * size
                d = [0, 0, 0]
                d[axis] = way
                # i, j, k to the model's -x, +z, +y: turned half round about up, so ahead is +z.
                pos.append((-c[0], c[2], c[1]))
                nrm.append((-d[0], d[2], d[1]))
                uv.append(((x + 1 + s * PX) / im.width, (y + 1 + t * PX) / im.height))
            idx += [first, first + 1, first + 2, first, first + 2, first + 3]
        if len(pos) > 65535:
            sys.exit(f"{model}: {len(pos)} corners, more than 65535")
        count = len(pos)
        prims.append({"attributes": {
            "POSITION": new(struct.pack(f"<{count * 3}f", *(v for p in pos for v in p)), 5126, "VEC3", count,
                            min=[min(p[m] for p in pos) for m in range(3)], max=[max(p[m] for p in pos) for m in range(3)]),
            "NORMAL": new(struct.pack(f"<{count * 3}f", *(v for p in nrm for v in p)), 5126, "VEC3", count),
            "TEXCOORD_0": new(struct.pack(f"<{count * 2}H", *(round(v * 65535) for p in uv for v in p)), 5123, "VEC2",
                              count, normalized=True)},
            "indices": new(struct.pack(f"<{len(idx)}H", *idx), 5123, "SCALAR", len(idx),
                           target=34963),
            "material": len(materials)})
        materials.append({"name": stem + ("_glow" if lit else "_cubes"), "doubleSided": False,
                          "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0,
                                                   "roughnessFactor": .9},
                          **({"emissiveFactor": [strength] * 3, "emissiveTexture": {"index": 0}} if lit else {})})
    doc = {"asset": {"version": "2.0", "generator": "tools/creature_cubes.py"}, "scene": 0,
           "scenes": [{"nodes": [0]}], "nodes": [{"name": stem, "mesh": 0}],
           "meshes": [{"name": stem, "primitives": prims}], "materials": materials, "accessors": accessors,
           "bufferViews": views, "buffers": [{"uri": stem + ".bin", "byteLength": len(data)}],
           "textures": [{"source": 0, "sampler": 0}],
           "samplers": [{"magFilter": 9729, "minFilter": 9729, "wrapS": 33071, "wrapT": 33071}],
           "images": [{"uri": stem + "_cubes.png", "mimeType": "image/png"}]}
    if len(data) > 1 << 20:
        sys.exit(f"{stem}: a file over 1 MiB, which a server does not send")
    os.makedirs(out_dir, exist_ok=True)
    im.save(os.path.join(out_dir, stem + "_cubes.png"), optimize=True)
    with open(os.path.join(out_dir, stem + ".bin"), "wb") as fh:
        fh.write(data)
    with open(os.path.join(out_dir, stem + ".gltf"), "w") as fh:
        json.dump(doc, fh, separators=(",", ":"))
    print(f"{out_dir}/{stem}: {len(lists)} faces, {len(cubes)} cubes, {stem}.bin {len(data) // 1024} KiB, "
          f"{stem}_cubes.png {os.path.getsize(os.path.join(out_dir, stem + '_cubes.png')) // 1024} KiB")


# Every name the game may pick for a body that is not one of a mod's own: a creature of a platform game plays
# its one loop whatever it does.
LOOP_NAMES = ("idle", "walk", "run", "jump_loop", "fly_hover", "swim", "swim_idle", "slide")


def flip(v, ahead=1):
    """Cubes' i, j, k to the model's x, y, z. Ahead +1 puts j (ahead) on +z, as write_rigid's; -1 on -z, as a model
    out of Blender is (and write's): the way an entity of a mod (core.ecs.model) faces."""
    return (-v[0], v[2], v[1]) if ahead > 0 else (v[0], v[2], -v[1])


def quaternion(axis, degrees, ahead=1):
    """(x, y, z, w) of a turn about an axis given in cubes (i, j, k), in the model's own axes."""
    a = flip(axis, ahead)
    n = math.sqrt(sum(v * v for v in a)) or 1.0
    h = math.radians(degrees) / 2
    return tuple(v / n * math.sin(h) for v in a) + (math.cos(h),)


def mul(q, r):
    x1, y1, z1, w1 = q
    x2, y2, z2, w2 = r
    return (w1 * x2 + x1 * w2 + y1 * z2 - z1 * y2, w1 * y2 - x1 * z2 + y1 * w2 + z1 * x2,
            w1 * z2 + x1 * y2 - y1 * x2 + z1 * w2, w1 * w2 - x1 * x2 - y1 * y2 - z1 * z2)


def bins(data, views, stem):
    """The buffer cut into files a server sends, none over 1 MiB: NAME.bin, then NAME_2.bin and so on."""
    files = []
    for v in views:
        raw = bytes(data[v["byteOffset"]:v["byteOffset"] + v["byteLength"]])
        if not files or len(files[-1][1]) + len(raw) + 4 > 1 << 20:
            files.append((f"{stem}_{len(files) + 1}.bin" if files else stem + ".bin", bytearray()))
        files[-1][1].extend(bytes(-len(files[-1][1]) % 4))
        v["buffer"], v["byteOffset"] = len(files) - 1, len(files[-1][1])
        files[-1][1].extend(raw)
    return files


def write_animated(model, bones, glow, out_dir, rig, size=CUBE, strength=1.0):
    """A model of cubes on bones of its own, made with no model to start from and no Blender. `rig`:
    "joints", [(bone, parent or None, pivot in cubes)], the first the root, and either
      "length" and "keys": one loop, played under every name the game picks from movement (LOOP_NAMES): keys is
        bone -> a function of the time 0..1 round the loop giving ([(axis in cubes, degrees), ...], (di, dj, dk) in
        cubes) -- a platform game's creature that walks, flaps or chomps; or
      "clips": [(name, seconds, loops, keys)], each clip its own: keys is bone -> a function of the seconds into the
        clip, or one function of the seconds giving the whole body {bone: (turns, move[, (si, sj, sk)])}, the third
        how much the bone is grown along i, j and k (an eye shut is one squashed). A bone a clip leaves out stands at
        rest in it, so no clip leaves another's pose behind. A boss with a dozen clips (l'Ospite, ospite_clips.py).
    "ahead": +1 (the default) faces +z, as write_rigid's; -1 faces -z, as an entity of a mod (core.ecs.model).
    "fps": keys a second, 24 by default. A channel that does not change is two keys."""
    stem = os.path.splitext(os.path.basename(model))[0]
    ahead, fps = rig.get("ahead", 1), rig.get("fps", 24)
    joints = [j[0] for j in rig["joints"]]
    pivot = {j[0]: j[2] for j in rig["joints"]}
    parent = {j[0]: j[1] for j in rig["joints"]}

    def place(c):           # cubes to the model's metres
        return tuple(v * size for v in flip(c, ahead))
    lists = []
    for bone, cubes in bones.items():
        if bone not in pivot:
            sys.exit(f"{model}: cubes on {bone}, which the rig has not")
        lists += [(bone, q) for q in quads(cubes, glow)]
    im, places = picture(lists)
    data, views, accessors = bytearray(), [], []

    def new(raw, kind, typ, count, target=34962, **more):
        data.extend(bytes(-len(data) % 4))
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw), **({"target": target} if target else {})})
        data.extend(raw)
        accessors.append({"bufferView": len(views) - 1, "componentType": kind, "type": typ, "count": count, **more})
        return len(accessors) - 1

    prims, materials = [], []
    for lit in (False, True):
        mine = [n for n, (_, q) in enumerate(lists) if q[7] == lit]
        if not mine:
            continue
        pos, nrm, uv, jnt, idx = [], [], [], [], []
        for n in mine:
            bone, (axis, way, at, a, b, w, h, _, _) = lists[n]
            hair = (joints.index(bone) + 1) * .0002     # two bones' faces in one plane would flicker
            x, y = places[n]
            first = len(pos)
            corners = [((a, b), (0, 0)), ((a + w, b), (w, 0)), ((a + w, b + h), (w, h)), ((a, b + h), (0, h))]
            for (p, q), (s, t) in corners if way > 0 else corners[::-1]:
                c = [0, 0, 0]
                c[axis], c[(axis + 1) % 3], c[(axis + 2) % 3] = (
                    (at + (way > 0)) * size + way * hair, p * size + (hair if p > a else -hair),
                    q * size + (hair if q > b else -hair))
                d = [0, 0, 0]
                d[axis] = way
                pos.append(flip(c, ahead))
                nrm.append(flip(d, ahead))
                uv.append(((x + 1 + s * PX) / im.width, (y + 1 + t * PX) / im.height))
                jnt.append(joints.index(bone))
            idx += [first, first + 1, first + 2, first, first + 2, first + 3]
        if len(pos) > 65535:
            sys.exit(f"{model}: {len(pos)} corners, more than 65535")
        count = len(pos)
        prims.append({"attributes": {
            "POSITION": new(struct.pack(f"<{count * 3}f", *(v for p in pos for v in p)), 5126, "VEC3", count,
                            min=[min(p[m] for p in pos) for m in range(3)], max=[max(p[m] for p in pos) for m in range(3)]),
            "NORMAL": new(struct.pack(f"<{count * 3}f", *(v for p in nrm for v in p)), 5126, "VEC3", count),
            "TEXCOORD_0": new(struct.pack(f"<{count * 2}H", *(round(v * 65535) for p in uv for v in p)), 5123, "VEC2",
                              count, normalized=True),
            "JOINTS_0": new(b"".join(bytes((j, 0, 0, 0)) for j in jnt), 5121, "VEC4", count),
            "WEIGHTS_0": new(bytes((255, 0, 0, 0)) * count, 5121, "VEC4", count, normalized=True)},
            "indices": new(struct.pack(f"<{len(idx)}H", *idx), 5123, "SCALAR", len(idx), target=34963),
            "material": len(materials)})
        materials.append({"name": stem + ("_glow" if lit else "_cubes"), "doubleSided": False,
                          "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0,
                                                   "roughnessFactor": .9},
                          **({"emissiveFactor": [strength] * 3, "emissiveTexture": {"index": 0}} if lit else {})})

    # The bones: node 0 the mesh, then a node a joint, each at its pivot from its parent's.
    nodes = [{"name": stem, "mesh": 0, "skin": 0}]
    rest = {}
    for n, b in enumerate(joints):
        at = place(pivot[b])
        up = place(pivot[parent[b]]) if parent[b] else (0.0, 0.0, 0.0)
        rest[b] = tuple(p - q for p, q in zip(at, up))
        nodes.append({"name": b, "translation": list(rest[b])})
    for b in joints:
        if parent[b]:
            nodes[joints.index(parent[b]) + 1].setdefault("children", []).append(joints.index(b) + 1)
    inverse = b"".join(struct.pack("<16f", 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, *(-v for v in place(pivot[b])), 1)
                       for b in joints)
    ibm = new(inverse, 5126, "MAT4", len(joints), target=None)

    # The clips, a key every 1/fps s; in a loop the last the first again.
    if "clips" in rig:
        clips, every = rig["clips"], True
    else:
        length = rig["length"]
        clips = [(None, length, True, {b: (lambda k: lambda s: k(s / length))(k) for b, k in rig["keys"].items()})]
        every = False
    sampled = []
    for name, secs, loops, keys in clips:
        steps = max(4, round(secs * fps))
        times = [secs * n / steps for n in range(steps + 1)]
        frames = [keys(s) if callable(keys) else {b: k(s) for b, k in keys.items()}
                  for s in (times[0 if loops and n == steps else n] for n in range(steps + 1))]
        sampled.append((name, secs, times, frames))

    def pose(got, b):
        g = got.get(b)
        if g is None:
            return (), (0, 0, 0), (1, 1, 1)
        return g[0], g[1], (tuple(g[2]) if len(g) > 2 else (1, 1, 1))
    moving = joints if every else [b for b in joints if any(b in got for *_, frames in sampled for got in frames)]
    scaled = {b for b in moving for *_, frames in sampled for got in frames
              if max(abs(v - 1) for v in pose(got, b)[2]) > 1e-6}
    animations = []
    for name, secs, times, frames in sampled:
        t_all = new(struct.pack(f"<{len(times)}f", *times), 5126, "SCALAR", len(times), target=None, min=[0.0], max=[secs])
        t_ends = new(struct.pack("<2f", 0.0, secs), 5126, "SCALAR", 2, target=None, min=[0.0], max=[secs])
        channels, samplers = [], []
        for b in moving:
            rots, moves, sizes, prev = [], [], [], None
            for got in frames:
                turns, move, grow = pose(got, b)
                q = (0.0, 0.0, 0.0, 1.0)
                for axis, deg in turns:
                    q = mul(q, quaternion(axis, deg, ahead))
                if prev and sum(u * v for u, v in zip(prev, q)) < 0:      # the short way round, key to key
                    q = tuple(-v for v in q)
                rots.append(prev := q)
                moves.append(tuple(r + v for r, v in zip(rest[b], place(move))))
                sizes.append(tuple(abs(v) for v in flip(grow, ahead)))
            node = joints.index(b) + 1
            for path, vals in (("rotation", rots), ("translation", moves), ("scale", sizes)):
                if path == "scale" and b not in scaled:
                    continue
                t_in = t_all
                if all(max(abs(u - v) for u, v in zip(val, vals[0])) < 1e-6 for val in vals):
                    vals, t_in = [vals[0], vals[0]], t_ends
                samplers.append({"input": t_in, "output": new(struct.pack(f"<{len(vals) * len(vals[0])}f", *(v for val in vals for v in val)),
                                                              5126, f"VEC{len(vals[0])}", len(vals), target=None),
                                 "interpolation": "LINEAR"})
                channels.append({"sampler": len(samplers) - 1, "target": {"node": node, "path": path}})
        if name is None:
            animations = [{"name": n, "channels": channels, "samplers": samplers} for n in LOOP_NAMES]
        else:
            animations.append({"name": name, "channels": channels, "samplers": samplers})

    files = bins(data, views, stem)
    doc = {"asset": {"version": "2.0", "generator": "tools/creature_cubes.py"}, "scene": 0,
           "scenes": [{"nodes": [0, 1]}], "nodes": nodes,
           "skins": [{"joints": list(range(1, len(joints) + 1)), "inverseBindMatrices": ibm, "skeleton": 1}],
           "animations": animations,
           "meshes": [{"name": stem, "primitives": prims}], "materials": materials, "accessors": accessors,
           "bufferViews": views, "buffers": [{"uri": uri, "byteLength": len(raw)} for uri, raw in files],
           "textures": [{"source": 0, "sampler": 0}],
           "samplers": [{"magFilter": 9729, "minFilter": 9729, "wrapS": 33071, "wrapT": 33071}],
           "images": [{"uri": stem + "_cubes.png", "mimeType": "image/png"}]}
    os.makedirs(out_dir, exist_ok=True)
    im.save(os.path.join(out_dir, stem + "_cubes.png"), optimize=True)
    files += [(stem + ".gltf", json.dumps(doc, separators=(",", ":")).encode())]
    for uri, raw in files:
        path = os.path.join(out_dir, uri)
        if os.path.islink(path):
            os.remove(path)
        with open(path, "wb") as fh:
            fh.write(raw)
    sizes = {uri: len(raw) for uri, raw in files}
    print(f"{out_dir}/{stem}: {len(lists)} faces on {len(joints)} bones, {len(animations)} clips,",
          ", ".join(f"{uri} {n // 1024} KiB" for uri, n in sizes.items()))
    if max(sizes.values()) > 1 << 20:
        sys.exit(f"{stem}: a file over 1 MiB, which a server does not send")


def main():
    from creatures import CREATURES
    args = sys.argv[1:]
    out = args[args.index("--out") + 1] if "--out" in args else None
    names = [a for a in args if a not in ("--out", out)]
    if not names:
        sys.exit(__doc__)
    for name in CREATURES if names == ["all"] else names:
        f = CREATURES[name]
        body = f["make"]()
        bones, glow, *frames = globals()[f["rig"]](f, body) if "rig" in f else body.done()
        if f.get("rigid") or "loop" in f or "anim" in f:      # the whole model made anew: no bones, or bones of its own
            path = os.path.join(REPO, f["model"] + ".gltf")
            where = os.path.join(out, name) if out else os.path.dirname(path)
            if "loop" in f or "anim" in f:
                write_animated(path, bones, glow, where, f["loop"] if "loop" in f else f["anim"](), f.get("size", CUBE),
                               f.get("strength", 1.0))
            else:
                write_rigid(path, bones, glow, where, f.get("size", CUBE), f.get("strength", 1.0))
            continue
        # The same creature may live in more games, each copy with clips of its own.
        for model in (f["model"], *(() if out else f.get("also", ()))):
            path = os.path.join(REPO, model + ".gltf")
            write(path, bones, glow, os.path.join(out, name) if out else os.path.dirname(path), f.get("keep", ()),
                  f.get("size", CUBE), frames=frames and frames[0])
            if not out:
                link(path)


def link(path):
    """The games that have this model as a link to it get links to its new files, too."""
    stem, real = os.path.splitext(os.path.basename(path))[0], os.path.realpath(path)
    for other in glob.glob(os.path.join(REPO, "games", "*", "mods", "*", stem + ".gltf")):
        if os.path.islink(other) and os.path.realpath(other) == real:
            for new in (stem + "_2.bin", stem + "_3.bin", stem + "_cubes.png"):
                to = os.path.join(os.path.dirname(other), new)
                if os.path.exists(os.path.join(os.path.dirname(real), new)) and not os.path.lexists(to):
                    os.symlink(os.path.join(os.path.dirname(os.readlink(other)), new), to)


if __name__ == "__main__":
    main()
