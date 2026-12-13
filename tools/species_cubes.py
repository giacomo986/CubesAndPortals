# The man, the woman, the mole-man and the frog-man in cubes of 2 cm, for make_species.py (who a
# player may be) and make_villager_models.py (who lives in the villages).
#
#   flatpak run org.blender.Blender --background --python "$PWD/tools/species_cubes.py" -- OUT_DIR
#
# run by itself draws them at rest, from ahead, aside and behind, as PNGs.
#
# A figure is a dict of bone -> {(x, y, z): colour}, in cubes: x to its right, y
# ahead, z up, the origin between the feet. Each bone's cubes are whole and move
# with it alone; where a limb bends the lower bone has a ball of its own inside
# the upper one, a cube smaller, so an elbow opens on a ball and not on a hole.
#
# The joints, in cubes (the robot's, mods/robot/robot.gltf): ankle 5, knee 20,
# hip 37 (legs at x 5.75), neck 66, shoulder 62 (arms at x 13.25), elbow 47,
# wrist 33. A body keeps within what the smooth ones it replaced took up, so what is
# fitted to them still fits.
import math
import os
import sys

CUBE = 0.02

# sRGB, as the game draws them. A name that begins with tint_ is dyed by the
# player (model_render.cpp); "_dark" and "_light" are its shades, flat once dyed.
COLOURS = {
    "fur": "4d3f38", "fur_dark": "3d312c", "fur_light": "5f4f46", "pink": "d98f8c", "pink_dark": "b96e6e",
    "pink_light": "e8a9a3", "mouth": "3a1c1c", "eye": "14100f", "glint": "f4f1e6", "button": "b7ab95",
    "stitch": "b9a47c", "sole": "2c2622", "steel": "8d9094", "steel_dark": "5d6064", "helmet": "e8b12c",
    "helmet_dark": "c8931d", "band": "5b5346", "lamp": "fff3c4", "rim": "4c463e", "crystal": "cfe3e8",
    "wicker": "a87a45", "wicker_dark": "86602f", "wood": "6b4a30",
    "gold": "f0c33c", "gold_dark": "c99a24", "belly": "c9c56a", "belly_dark": "aeab55", "spot": "3f6f2a",
    "leather": "6a452b", "leather_dark": "523421", "glass": "7fb4cc", "leaf": "3f8f3c", "leaf_dark": "2f7230",
    "petal": "f3b6d2", "strap": "2f2824",
    "skin": "e2a67f", "skin_dark": "d2936c", "skin_light": "ecb692", "stubble": "bd8562", "freckle": "c67f5a",
    "lip": "b8685a", "rose": "c9605c", "white": "f3eee4", "iris": "5b3a22", "cream": "e3d8bd", "cream_dark": "cfc2a3",
    "cream_light": "efe7d2", "boot": "7a4b2d", "boot_dark": "633a22", "boot_light": "8f5c39", "portal": "38cfe0",
}
MOLE = {"tint_1": "46678f", "tint_1_dark": "385475", "tint_1_light": "5678a0",
        "tint_2": "cdb98f", "tint_2_dark": "b5a079", "tint_2_light": "dccba5",
        "tint_3": "6e553c", "tint_3_dark": "58432f", "tint_3_light": "8a6c4d"}
FROG = {"tint_1": "5d9a35", "tint_1_dark": "4a7f2a", "tint_1_light": "72b044",
        "tint_2": "ddd0b4", "tint_2_dark": "c6b898", "tint_2_light": "ebe1ca",
        "tint_3": "73683f", "tint_3_dark": "5d5433", "tint_3_light": "887c4e"}
MAN = {"tint_1": "3f6690", "tint_1_dark": "335578", "tint_1_light": "4f79a5",
       "tint_2": "47525d", "tint_2_dark": "3a434d", "tint_2_light": "64727f",
       "tint_3": "6a4327", "tint_3_dark": "54331c", "tint_3_light": "7f5533"}
WOMAN = {**MAN, "tint_3": "9c4526", "tint_3_dark": "7e341b", "tint_3_light": "b75a35"}
GLOW = {"lamp": 3.0, "portal": 0.6}


def noise(*at):
    """A number in 0..1 that is always the same at the same place."""
    n = 1469598103
    for a in at:
        n = ((n ^ (a & 0xffff)) * 16777619) & 0xffffffff
    n ^= n >> 15
    return (n * 2654435761 & 0xffffffff) / 2**32


def mottled(colour, much=0.3):
    """The colour, with patches of its two shades."""
    def at(i, j, k):
        v = noise(i // 2, j // 2, k // 2)
        return colour + ("_dark" if v < much * 0.6 else "_light" if v > 1 - much * 0.4 else "")
    return at


class Figure:
    def __init__(self):
        self.bones = {}
        self.hidden = {}        # bone -> cubes of something else that cover the faces against them (armour's wearer)

    def put(self, bone, colour, *at):
        for c in at:
            self.bones.setdefault(bone, {})[c] = colour(*c) if callable(colour) else colour

    def box(self, bone, colour, x, y, z):
        self.put(bone, colour, *((i, j, k) for i in range(*x) for j in range(*y) for k in range(*z)))

    def tube(self, bone, colour, z, low, high=None, power=3.0, where=None):
        """A rounded column from z[0] up to z[1]: the middle and the half widths
        (x, y, rx, ry) at its two ends."""
        high = high or low
        for k in range(*z):
            t = (k + 0.5 - z[0]) / (z[1] - z[0])
            cx, cy, rx, ry = (a + (b - a) * t for a, b in zip(low, high))
            for i in range(math.floor(cx - rx), math.ceil(cx + rx)):
                for j in range(math.floor(cy - ry), math.ceil(cy + ry)):
                    if (abs((i + 0.5 - cx) / rx) ** power + abs((j + 0.5 - cy) / ry) ** power <= 1
                            and (not where or where(i, j, k))):
                        self.put(bone, colour, (i, j, k))

    def ball(self, bone, colour, c, r, power=2.0, where=None):
        for i in range(math.floor(c[0] - r[0]), math.ceil(c[0] + r[0])):
            for j in range(math.floor(c[1] - r[1]), math.ceil(c[1] + r[1])):
                for k in range(math.floor(c[2] - r[2]), math.ceil(c[2] + r[2])):
                    if (sum(abs((a + 0.5 - b) / q) ** power for a, b, q in zip((i, j, k), c, r)) <= 1
                            and (not where or where(i, j, k))):
                        self.put(bone, colour, (i, j, k))

    def paint(self, bone, colour, where):
        for c in self.bones.get(bone, {}):
            if where(*c):
                self.put(bone, colour, c)

    def front(self, bone, i, k, back=False):
        """How far ahead (or back) a bone's cubes come at (x, z)."""
        js = [c[1] for c in self.bones[bone] if c[0] == i and c[2] == k]
        return (min(js) if back else max(js)) if js else None

    def on_front(self, bone, colour, *at, out=0, back=False):
        """Paints the foremost cubes at (x, z); `out` lays so many more on them."""
        new = []
        for i, k in at:
            j = self.front(bone, i, k, back)
            if j is not None:
                new += [(i, j - n if back else j + n, k) for n in range(1 if out else 0, out + 1)]
        self.put(bone, colour, *new)

    def mirror(self):
        """The right limbs' cubes on the left ones, too."""
        for bone in [b for b in self.bones if b.endswith("_R")]:
            for (i, j, k), colour in self.bones[bone].items():
                self.put(bone[:-1] + "L", colour, (-1 - i, j, k))

    def quads(self):
        """The faces that show, side by side ones of a colour made one: for each
        a bone, a colour and its corners, anticlockwise from outside."""
        out = []
        for bone, cubes in self.bones.items():
            for axis in range(3):
                u, v = (axis + 1) % 3, (axis + 2) % 3
                for way in (1, -1):
                    layers = {}
                    for c, colour in cubes.items():
                        n = list(c)
                        n[axis] += way
                        if tuple(n) not in cubes and tuple(n) not in self.hidden.get(bone, ()):
                            layers.setdefault(c[axis], {})[c[u], c[v]] = colour
                    for at, face in layers.items():
                        while face:
                            a, b = min(face)
                            colour = face[a, b]
                            w = h = 1
                            while face.get((a, b + h)) == colour:
                                h += 1
                            while all(face.get((a + w, b + n)) == colour for n in range(h)):
                                w += 1
                            for m in range(w):
                                for n in range(h):
                                    del face[a + m, b + n]
                            corners = []
                            for p, q in ((a, b), (a + w, b), (a + w, b + h), (a, b + h)):
                                co = [0, 0, 0]
                                co[axis], co[u], co[v] = at + (way > 0), p, q
                                corners.append(tuple(co))
                            out.append((bone, colour, corners if way > 0 else corners[::-1]))
        return out


def both(x):
    return x, -1 - x


# Cubes of two bones, or of a body and what it wears, may come as far out as one
# another: two faces in one plane, which flicker. So a shell lies out of its grid
# by a hair for its bone (metres; no two that meet have the same) and by more for
# what it is, the later put on the further out.
BONE_OUT = {"spine": 1, "thigh_L": 1, "foot_L": 1, "neck": 1, "thigh_R": 2, "foot_R": 2, "chest": 2, "upper_arm_L": 3,
            "upper_arm_R": 3, "forearm_L": 4, "forearm_R": 4, "hand_L": 5, "hand_R": 5, "wag_1": 6, "wag_2": 7,
            "wag_3": 6, "wag_4": 7, "sway_medal": 3, "sway_scarf_a": 3, "sway_scarf_b": 4}
WORN_OUT = (("leggings", "helmet", "_cap", "_tophat", "_headphones", "gear_helm", "gear_great_helm"),
            ("boots", "greaves", "chestplate", "_armor", "_mail"),
            ("belt", "sash", "hood", "jetpack", "backpack", "armpack"),
            ("gloves", "gauntlets", "amulet", "scarf", "bowtie"),
            ("medal", "_style_", "_short", "_long", "_bob", "_ponytail", "_beard", "_lamp", "_goggles", "_glasses", "_hat",
             "_crown", "_lily"))


def outward(name, bone):
    """How far out of its grid a bone's shell lies in the model of that name, in metres."""
    worn = max((n for n, words in enumerate(WORN_OUT, 1) if any(w in name.lower() for w in words)), default=0)
    return 0.0015 * worn + 0.0002 * BONE_OUT.get(bone, 0)


def lifted(figure, name, size=CUBE):
    """The figure's quads, each bone's shell moved `outward`: every point of it
    by the sides of the cubes it belongs to, so faces stay joined. Points on a
    quad's side that move otherwise than its corners become corners, too."""
    def way(cubes, p, cell):
        """Which way a shell's point goes: the open sides of the cubes round it,
        of those that hang together with `cell`."""
        sides, todo = [set(), set(), set()], [cell]
        for c in todo:
            for a in range(3):
                n = list(c)
                n[a] = 2 * p[a] - 1 - c[a]      # across the point
                if tuple(n) not in cubes:
                    sides[a].add(n[a] - c[a])
                elif tuple(n) not in todo:
                    todo.append(tuple(n))
        return tuple(sum(a) for a in sides)

    for bone, colour, corners in figure.quads():
        cubes, far = figure.bones[bone], outward(name, bone) / size
        axis = next(a for a in range(3) if len({c[a] for c in corners}) == 1)
        low = [min(c[a] for c in corners) for a in range(3)]
        high = [max(c[a] for c in corners) for a in range(3)]
        inner = next(n for n in (low[axis], low[axis] - 1)        # which side of it its cubes are
                     if (*low[:axis], n, *low[axis + 1:]) in cubes
                     and (*low[:axis], 2 * low[axis] - 1 - n, *low[axis + 1:]) not in cubes)
        ring = []
        for a, b in zip(corners, corners[1:] + corners[:1]):
            steps = max(abs(q - p) for p, q in zip(a, b))
            for n in range(steps):
                p = tuple(x + (y - x) // steps * n for x, y in zip(a, b))
                cell = tuple(inner if d == axis else min(p[d], high[d] - 1) for d in range(3))
                ring.append((p, way(cubes, p, cell), n == 0))
        yield bone, colour, [tuple(x + far * w for x, w in zip(p, out)) for m, (p, out, corner) in enumerate(ring)
                             if corner or far and (out != ring[m - 1][1] or out != ring[(m + 1) % len(ring)][1])]


# ------------------------------------------------------------- the mole-man
def mole():
    f = Figure()
    fur, pink = mottled("fur", 0.5), mottled("pink", 0.35)
    denim, shirt, boot = mottled("tint_1"), mottled("tint_2"), mottled("tint_3")

    # A boot with a thick sole, trousers turned up over it, a patch on the knee.
    f.tube("foot_R", "sole", (0, 1), (5.75, 3, 4.6, 7.2), power=4)
    f.tube("foot_R", boot, (1, 4), (5.75, 3, 4.4, 7.0), (5.75, 2.6, 4.2, 6.4), power=4)
    f.tube("foot_R", boot, (4, 8), (5.75, 0.3, 3.9, 4.2), power=3.5)
    f.tube("shin_R", "tint_1_dark", (7, 10), (5.75, 0, 4.7, 4.9), power=4)
    f.tube("shin_R", denim, (10, 20), (5.75, 0, 4.2, 4.5), (5.75, 0, 4.4, 4.7), power=3.5)
    f.ball("shin_R", "tint_1_dark", (5.75, 0, 20.2), (3.7, 4.0, 3.9))
    f.tube("thigh_R", denim, (20, 37), (5.75, 0, 4.5, 4.8), (5.6, 0, 4.9, 5.6), power=3.5)
    f.on_front("thigh_R", "tint_3", *((x, k) for x in range(4, 8) for k in range(21, 26) if (x, k) != (4, 25)))
    f.on_front("thigh_R", "stitch", (3, 22), (3, 24), (8, 21), (8, 23), (5, 26), (7, 26), (4, 20), (6, 20))

    # A round belly in dungarees; the shirt over the shoulders.
    f.tube("hips", denim, (34, 44), (0, 0, 9.8, 7.4), (0, 0.3, 11.2, 8.8), power=3)
    f.tube("spine", denim, (44, 54), (0, 0.4, 11.5, 9.2), (0, 0.3, 11.2, 8.8), power=2.8)
    f.tube("chest", shirt, (54, 62), (0, 0.2, 10.9, 8.5), (0, 0, 10.4, 7.0), power=2.8)
    f.tube("chest", shirt, (62, 67), (0, 0, 10.2, 6.6), (0, 0, 6.0, 4.8), power=2.8)
    f.paint("spine", shirt, lambda i, j, k: k >= 49 and abs(i + 0.5) > 7.5 + (54 - k) * 0.5)
    f.paint("chest", denim, lambda i, j, k: j > 2 and abs(i + 0.5) < 7 and k < 60)
    f.paint("spine", "tint_1_dark", lambda i, j, k: k == 44)          # the waist's seam
    f.paint("chest", fur, lambda i, j, k: j > 2 and k >= 62 and abs(i + 0.5) < (k - 60) * 0.9)
    for s in (0, 1):      # the straps, over the shoulders to the seat
        for x in (5, 6, 7):
            i = both(x)[s]
            f.on_front("chest", denim, *((i, k) for k in range(58, 65)), out=1)
            f.on_front("chest", denim, *((i, k) for k in range(54, 65)), out=1, back=True)
            ks = [(k, [c[1] for c in f.bones["chest"] if c[0] == i and c[2] == k]) for k in range(64, 68)]
            for k, js in ks:
                f.put("chest", denim, *((i, j, k) for j in js))
        for x in (5, 6, 7):
            f.on_front("chest", "button", *((both(x)[s], k) for k in (58, 59)))
    # The bib's pocket, its stitches, a patch on it.
    pocket = [(x, k) for x in range(-5, 5) for k in range(48, 55)]
    f.on_front("spine", denim, *((x, k) for x, k in pocket if k < 54), out=1)
    f.on_front("chest", "tint_1_dark", *((x, 54) for x in range(-5, 5)), out=1)
    f.on_front("spine", "stitch", *((x, 52) for x in range(-5, 5, 2)))
    f.on_front("spine", "tint_3", *((x, k) for x in range(0, 4) for k in range(48, 52)))
    f.on_front("spine", "stitch", (-1, 49), (-1, 51), (4, 48), (4, 50))
    f.on_front("hips", "tint_1_dark", *((-1, k) for k in range(35, 43)))
    f.on_front("hips", "stitch", *((x, 41) for x in (-8, -6, 5, 7)))

    # A short sleeve, a furry arm, a great pink hand to dig with.
    f.ball("upper_arm_R", shirt, (12.9, 0, 61.5), (4.2, 4.5, 4.4), power=2.6)
    f.tube("upper_arm_R", shirt, (53, 62), (13.4, 0, 4.2, 4.5), (13.1, 0, 4.1, 4.4))
    f.paint("upper_arm_R", "tint_2_dark", lambda i, j, k: k == 53)
    f.tube("upper_arm_R", fur, (47, 53), (13.3, 0, 3.3, 3.5))
    f.ball("forearm_R", "fur_dark", (13.25, 0, 47.2), (2.6, 2.8, 2.8))
    f.tube("forearm_R", fur, (38, 47), (13.25, 0, 3.4, 3.6), (13.3, 0, 3.4, 3.6))
    f.tube("forearm_R", pink, (33, 38), (13.25, 0, 3.4, 4.2), (13.25, 0, 3.7, 3.9))
    f.tube("hand_R", pink, (27, 33), (13.2, 0.8, 3.2, 5.2), (13.25, 0.4, 3.4, 4.7), power=3.5)
    for n, y in enumerate((-4, -1, 2, 4)):      # four fingers, with nails
        w = 2
        f.box("hand_R", pink, (11, 15), (y, y + w), (24 - (n in (1, 2)), 27))
        f.box("hand_R", "pink_light", (11, 14), (y, y + w), (23 - (n in (1, 2)), 24 - (n in (1, 2))))
    f.box("hand_R", pink, (10, 13), (5, 8), (27, 31))       # a thumb, ahead
    f.box("hand_R", "pink_light", (10, 13), (6, 8), (26, 27))

    # A mole's head: one wedge of velvet from the nape to a long, thin snout
    # that points ahead and a little down, bare and pink only at its end; no
    # ears to be seen, the eyes two pinpricks lost in the fur.
    f.tube("neck", fur, (63, 68), (0, 0, 5.2, 5.0))
    f.ball("head", fur, (0, -0.6, 74.5), (9.2, 8.6, 8.4), power=2.5)
    wedge = ((-1, 74.2, 9.2, 8.2), (4, 73.6, 8.2, 7.3), (8, 72.8, 6.3, 5.5), (12, 71.8, 4.3, 3.7), (16, 70.5, 2.7, 2.5),
             (21, 69.2, 1.7, 1.7))     # along y: how high its middle is, its half width and height
    for (y0, *at0), (y1, *at1) in zip(wedge, wedge[1:]):
        for j in range(y0, y1):
            z, rx, rz = (a + (b - a) * (j + 0.5 - y0) / (y1 - y0) for a, b in zip(at0, at1))
            for i in range(-10, 10):
                for k in range(60, 86):
                    if abs((i + 0.5) / rx) ** 2.3 + abs((k + 0.5 - z) / rz) ** 2.3 <= 1:
                        f.put("head", pink if j + 2.4 * noise(i, k) > 17 else fur, (i, j, k))
    f.box("head", "pink_light", (-1, 1), (20, 23), (68, 70))      # the tip, its nostrils at the sides
    f.put("head", "pink_dark", (-2, 20, 68), (1, 20, 68))
    f.paint("head", "mouth", lambda i, j, k: 7 <= j < 13 and k == (70 if j < 10 else 69)
            and abs(i + 0.5) > 1.5)
    for s in (0, 1):
        f.on_front("head", "fur_light", *((both(x)[s], k) for x in (4, 5, 6) for k in (75, 76, 77, 78)))
        f.on_front("head", "eye", (both(5)[s], 77), (both(5)[s], 76))
    f.mirror()
    return f


def mole_lamp():
    """A miner's helmet, its lamp lit."""
    f = Figure()
    shell = mottled("helmet", 0.25)
    shell = (lambda m: lambda *c: m(*c).replace("_light", ""))(shell)
    f.tube("head", shell, (80, 81), (0, 1.0, 12.2, 12.6), power=2.4)
    f.tube("head", "band", (81, 83), (0, 0.4, 10.4, 10.2), power=2.5)
    f.ball("head", shell, (0, 0.4, 82), (10.4, 10.2, 8.8), power=2.3, where=lambda i, j, k: k >= 83)
    f.paint("head", "helmet_dark", lambda i, j, k: k >= 83 and i in (-1, 0))     # a ridge
    for i in range(-4, 4):
        for k in range(80, 89):
            r = math.hypot(i + 0.5, k + 0.5 - 84.5)
            if r < 2.6:
                f.box("head", "lamp", (i, i + 1), (9, 13), (k, k + 1))
            elif r < 4.1:
                f.box("head", "rim", (i, i + 1), (8, 13), (k, k + 1))
    return f


def rings(f, middles, z, y, r, frame, deep):
    """A round glass in a frame before each eye."""
    for cx in middles:
        for i in range(math.floor(cx - r - 1), math.ceil(cx + r + 1)):
            for k in range(math.floor(z - r - 1), math.ceil(z + r + 1)):
                d = math.hypot(i + 0.5 - cx, k + 0.5 - z)
                if d < r - 1:
                    f.box("head", "glint" if (i + k) % 5 == 0 else "glass", (i, i + 1), (y, y + deep), (k, k + 1))
                elif d < r:
                    f.box("head", frame, (i, i + 1), (y, y + deep + 1), (k, k + 1))


def mole_goggles():
    f = Figure()
    f.tube("head", "strap", (76, 78), (0, 0.4, 10.4, 10.3), power=2.8,
           where=lambda i, j, k: abs((i + .5) / 9.4) ** 2.8 + abs((j + .1) / 9.2) ** 2.8 > 0.95)
    rings(f, (5, -5), 77, 9, 3.4, "steel_dark", 2)
    return f


def mole_glasses():
    f = Figure()
    rings(f, (5, -5), 77, 10, 3.2, "gold_dark", 0)
    f.box("head", "gold_dark", (-2, 2), (10, 11), (79, 80))
    for s in (0, 1):
        f.box("head", "gold_dark", (8, 11) if s == 0 else (-11, -8), (10, 11), (77, 78))
        f.box("head", "gold_dark", (10, 11) if s == 0 else (-11, -10), (-1, 10), (77, 78))
    for c in [c for c, v in f.bones["head"].items() if v in ("glass", "glint")]:
        del f.bones["head"][c]
    return f


def gerla(f):
    """What a villager carries: a basket on the back, crystals and a pick in it."""
    weave = (lambda i, j, k: "wicker_dark" if (i + j + k // 2) % 3 == 0 else "wicker")
    f.tube("chest", weave, (46, 62), (0, -13, 5.2, 3.8), (0, -13.5, 6.6, 4.6), power=3)
    f.paint("chest", "wood", lambda i, j, k: j < -9 and k == 61)
    for i, j, k in ((-3, -14, 64), (0, -12, 65), (-1, -15, 63), (-5, -13, 63)):
        f.box("chest", "crystal", (i, i + 2), (j, j + 2), (61, k + 1))
    f.box("chest", "wood", (3, 4), (-14, -13), (61, 71))
    f.box("chest", "steel", (-1, 8), (-14, -13), (70, 72))
    f.put("chest", "steel_dark", (-2, -14, 69), (-2, -14, 70), (8, -14, 69), (8, -14, 70))


# ------------------------------------------------------------- the frog-man
def frog():
    f = Figure()
    skin, shirt, cloth = mottled("tint_1", 0.4), mottled("tint_2"), mottled("tint_3", 0.4)
    belly = (lambda i, j, k: "belly_dark" if noise(i // 2, j // 2, k // 2) < 0.2 else "belly")

    # A webbed foot of three long toes, a thin shin, trousers rolled at the knee.
    f.tube("foot_R", skin, (0, 4), (5.9, 1, 3.4, 4.6), (5.9, 0, 3.0, 3.8), power=3)
    f.tube("foot_R", skin, (4, 6), (5.9, 0, 2.7, 2.9))
    f.box("foot_R", "tint_1_dark", (3, 9), (4, 8), (0, 1))
    for x0, lean, end in ((5, 0, 13), (8, 0.35, 11), (2, -0.35, 11)):
        for y in range(3, end):
            x = round(x0 + lean * (y - 3))
            f.box("foot_R", skin, (x, x + 2), (y, y + 1), (0, 2 if y > 6 else 3))
        x = round(x0 + lean * (end - 3))
        f.box("foot_R", "tint_1_light", (x - (lean < 0), x + 2 + (lean > 0)), (end - 1, end + 1), (0, 2))
    f.tube("shin_R", skin, (5, 14), (5.9, 0, 2.6, 2.8), (5.9, 0, 2.9, 3.1))
    f.tube("shin_R", "tint_3_dark", (12, 15), (5.8, 0, 4.7, 5.0), power=4)
    f.tube("shin_R", cloth, (15, 20), (5.8, 0, 4.3, 4.6), (5.8, 0, 4.4, 4.7), power=3.5)
    f.ball("shin_R", "tint_3_dark", (5.8, 0, 20.2), (3.7, 4.0, 3.9))
    f.tube("thigh_R", cloth, (20, 37), (5.8, 0, 4.5, 4.8), (5.6, 0, 4.9, 5.4), power=3.5)
    f.on_front("thigh_R", "tint_3_dark", *((x, k) for x in range(4, 9) for k in (30,)))
    f.on_front("thigh_R", "tint_3_light", *((x, k) for x in range(4, 9) for k in range(22, 26)))

    # A pear of a body: a shirt, a fisher's waistcoat open over it, a belt.
    f.tube("hips", cloth, (34, 44), (0, 0, 9.6, 6.6), (0, 0.2, 10.6, 8.0), power=3)
    f.tube("hips", "leather", (43, 46), (0, 0.2, 10.9, 8.4), power=3)
    f.on_front("hips", "steel", *((x, k) for x in range(-2, 2) for k in (43, 44, 45)), out=1)
    f.on_front("hips", "leather_dark", (-1, 44), (0, 44))
    f.tube("spine", shirt, (46, 55), (0, 0.4, 10.0, 8.0), (0, 0.3, 9.9, 7.4), power=2.8)
    f.tube("chest", shirt, (55, 62), (0, 0.2, 9.9, 7.2), (0, 0, 9.8, 6.0), power=2.8)
    f.tube("chest", shirt, (62, 67), (0, 0, 9.6, 5.8), (0, 0, 6.4, 5.0), power=2.8)
    f.paint("chest", belly, lambda i, j, k: j > 1 and k >= 61 and abs(i + 0.5) < (k - 59) * 0.8)
    for bone, z, low, high in (("hips", (40, 43), (0, 0.4, 11.4, 9.0), None),
                               ("spine", (43, 55), (0, 0.4, 11.4, 9.2), (0, 0.3, 10.9, 8.4)),
                               ("chest", (55, 62), (0, 0.2, 10.9, 8.2), (0, 0, 10.3, 7.0)),
                               ("chest", (62, 66), (0, 0, 10.2, 6.8), (0, 0, 7.6, 6.0))):
        f.tube(bone, cloth, z, low, high, power=2.8,
               where=lambda i, j, k: j < 0 or abs(i + 0.5) > 2.4 + max(0, k - 58) * 0.45)
    for s in (0, 1):      # its pockets, flaps and studs
        for bone, xs, ks in (("spine", range(4, 9), range(44, 50)), ("chest", range(4, 8), range(56, 60))):
            at = [(both(x)[s], k) for x in xs for k in ks]
            f.on_front(bone, cloth, *at, out=1)
            f.on_front(bone, "tint_3_dark", *((both(x)[s], ks[-1]) for x in xs))
            f.on_front(bone, "button", (both(xs[len(xs) // 2])[s], ks[-2]))
    # The strap of a creel, from his left shoulder to his right hip.
    for bone in ("chest", "spine"):
        for back in (False, True):
            for k in range(46, 65):
                x = round((54.5 - k) * 0.95)
                f.on_front(bone, "leather", *((x + n, k) for n in (-1, 0, 1)
                                              if (k < 55) == (bone == "spine")), out=1, back=back)

    # A sleeve rolled at the elbow, a long arm, four fingers with round pads.
    f.ball("upper_arm_R", shirt, (12.9, 0, 61.5), (3.7, 3.9, 4.0), power=2.6)
    f.tube("upper_arm_R", shirt, (50, 62), (13.4, 0, 3.7, 3.9), (13.1, 0, 3.6, 3.8))
    f.tube("upper_arm_R", "tint_2_dark", (48, 51), (13.35, 0, 4.0, 4.2))
    f.ball("forearm_R", "tint_1_dark", (13.25, 0, 47.2), (2.6, 2.7, 2.8))
    f.tube("forearm_R", skin, (33, 47), (13.25, 0, 2.5, 2.8), (13.25, 0, 2.9, 3.1))
    f.tube("hand_R", skin, (28, 33), (13.25, 0.4, 2.5, 4.0), (13.25, 0.2, 2.6, 3.0), power=3.5)
    for y, low in ((-3, 25), (0, 24), (3, 25)):
        f.box("hand_R", skin, (12, 14), (y, y + 2), (low, 28))
        f.box("hand_R", "tint_1_light", (12, 15), (y - (y < 0), y + 2 + (y > 0)), (low - 1, low + 1))
    f.box("hand_R", skin, (11, 13), (4, 6), (28, 31))
    f.box("hand_R", "tint_1_light", (11, 13), (5, 7), (27, 29))

    # A wide flat head, a mouth from ear to ear, gold eyes bulging at its corners.
    f.tube("neck", skin, (63, 68), (0, 0, 5.0, 4.8))
    f.paint("neck", belly, lambda i, j, k: j > 1)
    f.tube("head", belly, (66, 71), (0, 1.2, 7.4, 7.2), (0, 1.0, 10.2, 9.6), power=2.6)
    f.paint("head", skin, lambda i, j, k: j < -2)
    f.tube("head", skin, (71, 76), (0, 1.0, 10.5, 10.0), (0, 0.8, 10.2, 9.4), power=2.6)
    f.tube("head", skin, (76, 79), (0, 0.4, 9.8, 8.8), (0, 0, 8.2, 7.2), power=2.6)
    f.paint("head", "mouth", lambda i, j, k: j > 0 and k == (72 if abs(i + 0.5) > 8 else 71))
    f.paint("head", "tint_1_light", lambda i, j, k: j > 1 and k == (73 if abs(i + 0.5) > 8 else 72))
    f.on_front("head", "eye", (2, 75), (-3, 75))
    for s in (0, 1):
        cx = 6.5 if s == 0 else -6.5
        f.ball("head", skin, (cx, 4.5, 78), (3.8, 4.4, 4.0), power=2.8)
        for x in range(5, 9):      # the eye, set in it and looking ahead
            for k in range(76, 81):
                if (x, k) not in ((8, 80), (8, 76), (5, 80), (5, 76)):
                    f.put("head", "gold" if k > 76 else "gold_dark", *((both(x)[s], j, k) for j in (8, 9)))
        for x in (6, 7):
            f.put("head", "eye", *((both(x)[s], 9, k) for k in (77, 78, 79)))
        f.put("head", "glint", (6 if s == 0 else -8, 9, 79))
    for i, j in ((-3, -2), (3, -5), (0, -6), (-7, -4), (6, -1)):      # spots
        f.paint("head", "spot", lambda a, b, c, i=i, j=j: c > 74 and math.hypot(a - i, b - j) < 1.6)
    f.mirror()
    for i, k in ((11, 43), (14, 38), (13, 41)):
        f.paint("forearm_R", "spot", lambda a, b, c, i=i, k=k: abs(a - i) + abs(c - k) < 2)
        f.paint("forearm_L", "spot", lambda a, b, c, i=i, k=k: abs(a + 1 + i) + abs(c - k - 1) < 2)
    return f


def frog_hat():
    """A fisher's cloth hat, its brim down over the brow."""
    f = Figure()
    cloth = mottled("tint_3", 0.4)
    f.tube("head", cloth, (79, 90), (0, -0.5, 8.6, 8.4), (0, -0.5, 7.0, 6.8), power=2.8)
    f.tube("head", "tint_3_dark", (83, 85), (0, -0.5, 8.9, 8.7), power=2.8)
    f.tube("head", "tint_3_light", (90, 91), (0, -0.5, 5.6, 5.4), power=2.6)
    f.tube("head", cloth, (82, 83), (0, 0.3, 11.0, 11.0), power=2.4)
    for k, r in ((81, 12.4), (80, 13.0)):
        f.tube("head", "tint_3_dark" if k == 80 else cloth, (k, k + 1), (0, 0.3, r, r), power=2.4,
               where=lambda i, j, c, r=r: math.hypot(i + 0.5, j + 0.2) > r - 2.2 and (c > 80 or j < 4))
    return f


def frog_crown():
    f = Figure()
    for k in range(78, 85):
        for i in range(-5, 5):
            for j in range(-9, 1):
                r, a = math.hypot(i + 0.5, j + 4.5), math.atan2(j + 4.5, i + 0.5)
                if r < 5.2 and (r > 3.6 or k < 80) and (k < 81 or math.cos(5 * (a - math.pi / 2)) > (k - 81) * 0.3):
                    f.put("head", "gold_dark" if k == 78 else "gold", (i, j, k))
    f.put("head", "petal", *((i, 0, 80) for i in (-1, 0)))
    return f


def frog_lily():
    f = Figure()
    f.tube("head", lambda i, j, k: "leaf_dark" if i == 0 or j == -1 or abs(i) == abs(j) else "leaf", (82, 83),
           (0, -0.5, 11, 11), power=2, where=lambda i, j, k: not (i > 2 and abs(j) < i * 0.3))
    f.tube("head", "leaf_dark", (79, 82), (0, -0.5, 3, 3))
    for x, y in ((2, 0), (-3, 0), (0, 2), (0, -3), (-1, 2), (-1, -3), (2, -1), (-3, -1)):
        f.box("head", "petal", (x, x + 1), (y - 1, y), (83, 86))
    f.box("head", "petal", (-2, 2), (-3, 1), (83, 84))
    f.box("head", "gold", (-1, 1), (-2, 0), (84, 85))
    return f


def creel(f):
    """What a villager carries: a wicker creel at the back of the right hip."""
    weave = (lambda i, j, k: "wicker_dark" if (i + j + k) % 2 else "wicker")
    f.tube("hips", weave, (34, 41), (5, -10.5, 4.4, 3.2), (5, -10.5, 3.8, 3.0), power=3)
    f.tube("hips", "wood", (41, 42), (5, -10.5, 4.4, 3.4), power=3)
    f.box("hips", "leather", (4, 6), (-9, -7), (41, 47))


# ------------------------------------------------------------ the two humans
def human(woman=False):
    """Somebody who walks between worlds: a canvas jacket open over a pale
    shirt, a belt with a pouch, boots, a splinter of portal at the neck. The
    hair of the head is a style; under it the body's own is cropped."""
    f = Figure()
    skin, cream, boot = mottled("skin", 0.25), mottled("cream", 0.25), mottled("boot")
    jacket, cloth = mottled("tint_1"), mottled("tint_2")
    w = 0.5 if woman else 0.0       # how much slighter a limb is

    f.tube("foot_R", "sole", (0, 1), (5.75, 2.6, 4.3 - w, 6.6 - w), power=4)
    f.tube("foot_R", boot, (1, 4), (5.75, 2.6, 4.1 - w, 6.4 - w), (5.75, 2.2, 4.0 - w, 5.8 - w), power=4)
    f.tube("foot_R", boot, (4, 8), (5.75, 0.2, 3.8 - w, 4.2 - w), power=3.5)
    f.on_front("foot_R", "boot_dark", *((x, k) for x in (4, 5, 6, 7) for k in (5, 7)))
    if woman:       # boots to below the knee, laced, their tops turned down
        f.tube("shin_R", boot, (6, 17), (5.75, 0, 3.5, 3.9), (5.75, 0, 4.1, 4.4), power=3.5)
        f.tube("shin_R", "boot_light", (15, 18), (5.75, 0, 4.7, 5.0), power=3.5)
        f.on_front("shin_R", "boot_dark", *((x, k) for x in (4, 5, 6, 7) for k in (9, 11, 13)))
        f.tube("shin_R", cloth, (18, 20), (5.75, 0, 3.9, 4.2), power=3.5)
    else:           # trousers turned up over them
        f.tube("shin_R", "tint_2_light", (7, 10), (5.75, 0, 4.7, 4.9), power=4)
        f.tube("shin_R", cloth, (10, 20), (5.75, 0, 4.1, 4.4), (5.75, 0, 4.3, 4.6), power=3.5)
    f.ball("shin_R", "tint_2_dark", (5.75, 0, 20.2), (3.6 - w, 3.9 - w, 3.8))
    f.tube("thigh_R", cloth, (20, 37), (5.75, 0, 4.4 - w, 4.7 - w), (5.5, 0, 4.8, 5.4 - w), power=3.5)
    if woman:
        f.on_front("thigh_R", "tint_2_dark", *((x, k) for x in range(4, 8) for k in range(20, 25)))
    f.on_front("thigh_R", "tint_2_dark", *((8, k) for k in range(30, 36)))     # a pocket's edge

    # The trunk: trousers, belt, shirt, and the jacket a cube outside them.
    belt, hem = (41, 48) if woman else (39, 42)
    f.tube("hips", cloth, (34, 44), (0, 0, 9.6, 6.2), (0, 0, 8.4 if woman else 9.5, 5.9), power=3)
    f.tube("hips", "leather", (belt, belt + 3), (0, 0, 9.2 if woman else 10.2, 6.8), power=3)
    f.on_front("hips", "steel", *((x, k) for x in range(-2, 2) for k in range(belt, belt + 3)), out=1)
    f.on_front("hips", "leather_dark", (-1, belt + 1), (0, belt + 1))
    f.box("hips", "leather", (6, 10), (4, 8), (belt - 5, belt))
    f.box("hips", "leather_dark", (6, 10), (4, 9), (belt - 2, belt))
    f.put("hips", "steel", (7, 8, belt - 3), (8, 8, belt - 3))
    waist = 7.7 if woman else 9.2
    f.tube("spine", cream, (44, 50), (0, 0, waist + 0.4, 5.8), (0, 0, waist + 0.2, 5.8), power=2.8)
    f.tube("spine", cream, (50, 55), (0, 0, waist + 0.2, 5.8), (0, 0.2, 9.0, 6.2), power=2.8)
    f.tube("chest", cream, (55, 62), (0, 0.4 if woman else 0.2, 9.1, 6.6), (0, 0, 9.2, 5.6), power=2.8)
    f.tube("chest", cream, (62, 66), (0, 0, 9.0, 5.4), (0, 0, 5.6, 4.6), power=2.8)
    f.paint("chest", skin, lambda i, j, k: j > 0 and k >= 62 and abs(i + 0.5) < (k - 60) * 0.9)
    opening = (lambda i, j, k: j < 0 or abs(i + 0.5) > 2.8 + max(0, k - 58) * 0.4)
    if not woman:
        f.tube("hips", jacket, (hem, 44), (0, 0.1, 10.6, 7.3), power=2.8, where=opening)
    f.tube("spine", jacket, (max(hem, 44), 55), (0, 0.1, 9.4 if woman else 10.5, 7.1), (0, 0.2, 10.2, 7.3),
           power=2.8, where=opening)
    f.tube("chest", jacket, (55, 62), (0, 0.5 if woman else 0.2, 10.3, 7.8 if woman else 7.5), (0, 0, 10.2, 6.6),
           power=2.8, where=opening)
    f.tube("chest", jacket, (62, 66), (0, 0, 10.6, 6.4), (0, 0, 8.8, 5.8), power=2.8, where=opening)
    f.tube("chest", "tint_1_light", (65, 68), (0, -0.4, 6.6, 6.2), (0, -0.8, 6.0, 5.8), power=2.6,
           where=lambda i, j, k: math.hypot(i + 0.5, j + 0.5) > 4.6 and (j < 1 or abs(i + 0.5) > 3.5 + (67 - k) * 0.4))
    f.paint("spine" if woman else "hips", "tint_1_dark",
            lambda i, j, k: k == hem and opening(i, j, k) and abs(i + 0.5) > 3)
    for s in (0, 1):      # the jacket's edges, and a pocket on each breast
        for bone, ks in (("hips", range(hem, 44)), ("spine", range(max(hem, 44), 55)), ("chest", range(55, 59))):
            f.on_front(bone, "tint_1_light", *((both(3)[s], k) for k in ks))
        f.on_front("chest", jacket, *((both(x)[s], k) for x in (5, 6, 7) for k in (57, 58, 59, 60)), out=1)
        f.on_front("chest", "tint_1_dark", *((both(x)[s], 60) for x in (5, 6, 7)))
        f.on_front("chest", "button", (both(6)[s], 59))
        if not woman:
            f.on_front("spine", "tint_1_dark", *((both(x)[s], 44 + x // 2) for x in (5, 6, 7, 8)))
    f.on_front("chest", "leather_dark", *((both(x)[s], 59 + x) for s in (0, 1) for x in (1, 2, 3, 4)))    # the cord
    f.on_front("chest", "portal", *((i, k) for i in (-1, 0) for k in (57, 58, 59)), (-1, 56), out=1)

    # A sleeve turned back above the wrist, a hand of four fingers and a thumb.
    f.ball("upper_arm_R", jacket, (12.7, 0, 60.5), (4.1 - w, 4.1 - w, 4.3), power=2.4)
    f.tube("upper_arm_R", jacket, (47, 61), (13.3, 0, 3.7 - w, 3.9 - w), (13.1, 0, 3.8 - w, 4.0 - w))
    f.ball("forearm_R", "tint_1_dark", (13.25, 0, 47.2), (2.9 - w, 3.1 - w, 3.0))
    f.tube("forearm_R", jacket, (38, 47), (13.25, 0, 3.5 - w, 3.7 - w), (13.3, 0, 3.6 - w, 3.8 - w))
    f.tube("forearm_R", "tint_1_light", (36, 39), (13.25, 0, 4.0 - w, 4.2 - w))
    f.tube("forearm_R", skin, (33, 36), (13.25, 0, 2.5 - w / 2, 2.8 - w / 2))
    f.tube("hand_R", skin, (28, 33), (13.5, 0.3, 2.0, 3.3 - w), (13.5, 0.1, 2.1, 2.9 - w / 2), power=3.5)
    for y, low in ((-3, 25), (-2, 24), (-1, 24), (0, 24), (1, 24), (2, 25)):
        if not (woman and y == -3):
            f.box("hand_R", "skin_dark" if y in (-2, 1) else skin, (12, 15), (y, y + 1), (low, 28))
    f.box("hand_R", skin, (12, 14), (3, 5), (28, 31))
    f.box("hand_R", "skin_light", (12, 14), (4, 5), (27, 29))

    # The head: a flat face, a jaw narrowing to the chin (hers more).
    jaw = 4.2 if woman else 5.4
    f.tube("neck", skin, (62, 69), (0, -0.4, 3.8 - w, 3.8 - w))
    f.tube("head", skin, (67, 72), (0, 1.0, jaw, 5.6), (0, 0.2, 7.4, 7.2), power=4)
    f.tube("head", skin, (72, 83), (0, 0, 8.0, 7.7), power=4.5)
    f.tube("head", skin, (83, 86), (0, -0.2, 7.5, 7.2), (0, -0.3, 6.0, 5.8), power=3.5)
    cropped = (lambda i, j, k: k >= 83 or (j < 4 and k >= 79) or (j < -2 and k >= 71 + max(0, j + 5)))
    f.paint("head", lambda i, j, k: "tint_3_dark" if noise(i, j, k) < 0.5 else "tint_3", cropped)
    for s in (0, 1):
        f.box("head", skin, (-9, -8) if s else (8, 9), (-2, 1), (74, 78))
        side = (lambda *at, s=s: [(both(x)[s], k) for x, k in at])
        f.on_front("head", "white", *side(*((x, k) for x in (2, 5) for k in (75, 76, 77))))
        f.on_front("head", "iris", *side((3, 75), (4, 75), (3, 76), (4, 76), (3, 77), (4, 77)))
        f.on_front("head", "eye", *side((3, 76), (4, 76), (4, 77)))
        f.on_front("head", "tint_3_dark", *side(*((x, 78) for x in range(2, 6 + woman))))
        f.on_front("head", "tint_3_dark", *side(*((x, 80 + woman - (woman and x > 4)) for x in range(2, 6)),
                                                *(() if woman else ((3, 81), (4, 81), (5, 81)))), out=1)
        f.on_front("head", "glint", (3 if s == 0 else -5, 77))
        if woman:
            f.on_front("head", "freckle", *side((2, 73), (4, 74), (5, 72), (6, 74)))
    if not woman:
        f.paint("head", "stubble", lambda i, j, k: j > -2 and k < 72 and noise(i, j, k) < 0.6)
    f.on_front("head", "skin_light", *((x, k) for x in (-1, 0) for k in (73, 74, 75, 76)), out=1)
    f.on_front("head", "skin_light", *((x, k) for x in (-1, 0) for k in (73, 74 - woman)), out=1)
    f.on_front("head", "skin_dark", *((x, 73) for x in (-2, 1)), out=1)
    f.on_front("head", "rose" if woman else "lip", *((x, 70) for x in range(-2, 2)))
    f.on_front("head", "rose" if woman else "lip", *((-1, 69), (0, 69)) if woman else ((-3, 71), (2, 71)))
    f.on_front("head", "skin_dark" if woman else "stubble", *((-3, 71), (2, 71)) if woman else ((-4, 71), (3, 71)))
    f.mirror()
    return f


def woman():
    return human(True)


def lock(i, j, k):
    """Hair: its colour runs down a strand and changes now and then."""
    v = noise(i, j, (k + 7 * (i & 3)) // 5)
    return "tint_3_dark" if v < 0.28 else "tint_3_light" if v > 0.78 else "tint_3"


def crown(f, low=72, brow=82, fringe=0):
    """Hair over the skull and behind it down to `low`, the face and the ears
    left free; `fringe` combs it down on the left of the brow."""
    f.ball("head", lock, (0, -0.4, 77), (9.6, 9.8, 10.2), power=3.6,
           where=lambda i, j, k: k >= (brow - (fringe * (6.5 + i) / 9 if i < 3 else 0) if j > 4 else 79 if j > 1
                                       else 78 if j > -3 else low))


def hair_short():
    f = Figure()
    crown(f)
    for i in range(-8, 8):      # tousled
        for j in range(-8, 8):
            up = int(noise(i // 2, j // 2, 5) * 1.99)
            at = f.bones["head"]
            tops = [k for (a, b, k) in at if (a, b) == (i, j)]
            if tops and max(tops) >= 85:
                f.box("head", lock, (i, i + 1), (j, j + 1), (max(tops) + 1, max(tops) + 1 + up))
    for i, n in ((-7, 1), (-6, 2), (-5, 1), (-2, 1), (-1, 2), (0, 1), (3, 1), (4, 2), (5, 1)):
        f.box("head", lock, (i, i + 1), (8, 10), (82 - n, 85))
    for s in (0, 1):            # sideburns
        f.box("head", lock, (8, 9) if s == 0 else (-9, -8), (1, 3), (74, 80))
    return f


def beard(f=None):
    """The beard alone: what is left of that style under a helmet."""
    f = f or Figure()
    f.tube("head", lock, (64, 72), (0, 2.2, 4.6, 5.0), (0, 0.8, 8.4, 8.0), power=3.4,
           where=lambda i, j, k: j > -1 and not (k in (70, 71) and abs(i + 0.5) < 3 and j > 4))
    f.box("head", lock, (-4, 4), (7, 10), (71, 73))             # moustache
    for s in (0, 1):
        f.box("head", lock, (8, 9) if s == 0 else (-9, -8), (0, 4), (70, 79))
    return f


def hair_beard():
    return beard(hair_short())


def hair_long(low=60):
    f = Figure()
    crown(f, fringe=2)
    f.tube("head", lock, (low, 74), (0, -5.6, 7.6, 3.2), (0, -4.6, 9.4, 5.2), power=3)
    for s in (0, 1):
        f.box("head", lock, (8, 10) if s == 0 else (-10, -8), (-5, 5), (low + 4, 82))
        f.box("head", lock, (7, 9) if s == 0 else (-9, -7), (4, 9), (low + 6, 85))
    return f


def hair_bob():
    return hair_long(68)


def hair_ponytail():
    f = Figure()
    crown(f, fringe=5)
    for s in (0, 1):            # a lock before each ear
        f.box("head", lock, (8, 9) if s == 0 else (-9, -8), (3, 6), (70 if s else 73, 81))
    f.ball("head", "tint_1", (0, -11, 79), (2.2, 2, 2.4))         # the ribbon
    for k in range(56, 81):     # the tail, out behind and down
        t = (81 - k) / 25
        y, r = -13 - 2.5 * math.sin(t * math.pi * 0.8), 1.4 + 2.6 * math.sin(min(1, t * 1.15) * math.pi) ** 0.7 if t < 0.87 else 1.4
        f.tube("head", lock, (k, k + 1), (0.5 * math.sin(t * 5), y, r, r * 0.9), power=2.2)
    return f


def cap(a):
    """The robot's baseball cap in the body's own cubes, square enough in plan
    to go over a square head of hair; `a` is WEARS' "cap" (make_species.py)."""
    f = Figure()
    cx, cy = (round(c / CUBE) for c in a["c"])
    z, rx, ry, h = (a[k] / CUBE for k in ("z", "rx", "ry", "h"))
    z, h = round(z), round(h)
    for k in range(h):
        t = ((k + 0.5) / h) ** 3.4
        w = (1 - t) ** (1 / 3.4)
        f.tube("head", "tint_3" if k == 0 else "tint_1", (z + k, z + k + 1), (cx, cy, rx * w, ry * w), power=3)
    f.box("head", "tint_3", (cx - 1, cx + 1), (cy - 1, cy + 1), (z + h, z + h + 1))
    peak = math.floor(cy + ry)
    for j in range(peak - 2, peak + 5):
        w = round(rx * 0.8) - (1 if j == peak + 3 else 3 if j == peak + 4 else 0)
        f.box("head", "tint_3", (cx - w, cx + w), (j, j + 1), (z - (j > peak + 1), z + 1))
    up = [(x, k) for x in range(-3, 3) for k in range(z + 2, z + 6)]      # the emblem: two portals on a cube
    f.on_front("head", "Emblem_Cube", *((cx + x, k) for x, k in up))
    f.on_front("head", "Emblem_Blue", *((cx + x, k) for x in (1, 2) for k in (z + 3, z + 4)))
    f.on_front("head", "Emblem_Orange", *((cx + x, k) for x in (-3, -2) for k in (z + 3, z + 4)))
    f.on_front("head", "Emblem_Dark", *((cx + x, k) for x in (-1, 0) for k in (z + 2, z + 5)))
    if a.get("back"):
        f.bones["head"] = {(2 * cx - 1 - i, 2 * cy - 1 - j, k): c for (i, j, k), c in f.bones["head"].items()}
    return f


SPECIES = {
    "human": (human, MAN, {"short": hair_short, "long": hair_long, "beard": hair_beard, "beard_bare": beard}, lambda f: None),
    "woman": (woman, WOMAN, {"ponytail": hair_ponytail, "long": hair_long, "bob": hair_bob}, lambda f: None),
    "mole": (mole, MOLE, {"lamp": mole_lamp, "goggles": mole_goggles, "glasses": mole_glasses}, gerla),
    "frog": (frog, FROG, {"hat": frog_hat, "crown": frog_crown, "lily": frog_lily}, creel),
}


def mesh(rig, name, figure, tints, offset=(0, 0, 0), bones=None, size=CUBE, prefix=""):
    """The figure as a mesh object bound to `rig`: each cube to its bone, whole;
    only `bones`' when given. `size` is a cube's side in the scene, `prefix` goes
    before the materials' names."""
    import bpy
    slot, verts, faces, fmat, groups = {}, [], [], [], {}
    me = bpy.data.meshes.new(name)
    for bone, colour, corners in lifted(figure, name, size):
        if bones is not None and bone not in bones:
            continue
        if colour not in slot:
            slot[colour] = len(slot)
            hexa = tints.get(colour) or COLOURS[colour]
            rgb = tuple(int(hexa[n:n + 2], 16) / 255 for n in (0, 2, 4))   # drawn as it is written
            m = bpy.data.materials.get(prefix + colour) or bpy.data.materials.new(prefix + colour)
            m.use_nodes = True
            node = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            node.inputs["Base Color"].default_value = (*rgb, 1)
            node.inputs["Metallic"].default_value = 0
            node.inputs["Roughness"].default_value = 0.85
            if colour in GLOW:
                node.inputs["Emission Color"].default_value = (*rgb, 1)
                node.inputs["Emission Strength"].default_value = GLOW[colour]
            m.diffuse_color = (*rgb, 1)
            me.materials.append(m)
        n = len(verts)
        verts += [tuple(a * size + o for a, o in zip(c, offset)) for c in corners]
        faces.append(tuple(range(n, len(verts))))
        fmat.append(slot[colour])
        groups.setdefault(bone, []).extend(range(n, len(verts)))
    me.from_pydata(verts, [], faces)
    me.polygons.foreach_set("material_index", fmat)
    me.polygons.foreach_set("use_smooth", [False] * len(faces))
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    for bone, at in groups.items():
        ob.vertex_groups.new(name=bone).add(at, 1.0, "REPLACE")
    if rig is not None:
        ob.parent = rig
        ob.matrix_parent_inverse = rig.matrix_world.inverted()
        ob.modifiers.new("rig", "ARMATURE").object = rig
    print(f"{name}: {len(faces)} faces, {len(verts)} corners")
    return ob


def faces(out, who, style=None):
    """The head alone, from ahead, aside and between."""
    look(out, (who,), ((0, None), (-40, None), (-90, None), (-40, style or 0)), 1.0, 1.52, f"{who}_face")


def look(out, whos=None, turns=((0, 0), (-35, None), (-90, 1), (180, 2)), wide=3.3, high=1.0, name=None):
    """Each one at rest with each of its styles, and as a villager."""
    import bpy
    from mathutils import Euler
    bpy.ops.wm.read_homefile(use_empty=True)
    scene = bpy.context.scene
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    scene.render.engine = next((e for e in engines if "EEVEE" in e), "CYCLES")
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.rotation_euler = 2.6, Euler((math.radians(50), 0, math.radians(-35)))
    scene.collection.objects.link(sun)
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = (1500, 1000) if name is None else (1800, 560)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", wide * (1 if name is None else 2.6)
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    sky = next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND")
    sky.inputs["Color"].default_value = (0.55, 0.6, 0.68, 1)
    for who, (body, tints, styles, load) in SPECIES.items():
        if whos and who not in whos:
            continue
        for m in list(bpy.data.materials):
            bpy.data.materials.remove(m)
        made = []
        for n, (turn, style) in enumerate(turns):
            figure = body()
            if turn == 180:
                load(figure)
            obs = [mesh(None, who, figure, tints, bones=None if name is None else {"head", "neck", "chest"})]
            if style is not None:
                obs.append(mesh(None, who, list(styles.values())[style](), tints))
            for o in obs:
                o.rotation_euler = Euler((0, 0, math.radians(180 + turn)))
                o.location.x = (n - 1.5) * (0.82 if name is None else 0.66)
            made += obs
        for m in bpy.data.materials:      # Blender takes a colour as linear, the game as it is
            node = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            rgb = node.inputs["Base Color"].default_value
            node.inputs["Base Color"].default_value = (*(c ** 2.2 for c in rgb[:3]), 1)
        cam.location, cam.rotation_euler = (0, -6, high), Euler((math.radians(89), 0, 0))
        scene.render.filepath = os.path.join(out, f"{name or who}.png")
        bpy.ops.render.render(write_still=True)
        for o in made:
            bpy.data.objects.remove(o)


if __name__ == "__main__":
    to, *heads = sys.argv[sys.argv.index("--") + 1:]     # OUT_DIR [a species whose head alone to draw]
    faces(to, *heads) if heads else look(to)
