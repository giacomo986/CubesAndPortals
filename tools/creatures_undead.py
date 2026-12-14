"""The dead, the deep's two, the legion and the village's helper in cubes (creature_cubes.py), after the sheets
undead and legion."""
import math

from creature_cubes import TRUNK, Body
from creatures_village import buttons, collar, laces, pockets
from species_cubes import noise

LIMBS = [b + s for b in ("upper_arm_", "forearm_", "thigh_", "shin_") for s in "RL"]
ARMS, LEGS = LIMBS[:4], LIMBS[4:]
HANDS = ("hand_R", "hand_L")


def feet(f, skin, nail=None):
    """The right foot bare in place of its boot, toes apart."""
    f.bones["foot_R"] = {}
    f.tube("foot_R", skin, (0, 3), (5.75, 2.4, 3.8, 6), (5.75, 1.6, 3.4, 5), power=3.5)
    f.tube("foot_R", skin, (3, 7), (5.75, .2, 3.1, 3.8), power=3)
    f.cut("foot_R", lambda i, j, k: j > 6 and i in (4, 6, 8))
    if nail:
        f.dye(("foot_R",), nail, lambda i, j, k: j > 7 and k == 1)


def claws(f, colour, long=3):
    for s in "RL":
        tips = {(c[0], c[1]) for c in f.bones["hand_" + s] if c[2] == min(k for _, _, k in f.bones["hand_" + s]) + 1}
        low = min(c[2] for c in f.bones["hand_" + s])
        inner = min(abs(x + .5) for x, _ in tips) + .5
        for x, y in tips:
            if abs(x + .5) < inner + 1:
                f.box("hand_" + s, colour, (x, x + 1), (y, y + 1), (low - long + 1, low + 1))


def holes(f, bones, cloth, under, count, r, where=lambda *c: True, edge=None):
    """Tears: the cloth's outer cubes go and what is under shows, darker round the edge."""
    shown = [(c, b) for b, c, col in f.all(bones) if col in cloth and where(*c) and f.shows(b, c)]
    for at, _ in f.rng.sample(sorted(shown), min(count, len(shown))):
        for c, b in shown:
            d = math.dist((c[0], c[1], c[2] * .8), (at[0], at[1], at[2] * .8))
            if d < r:
                f.put(b, under, c)
            elif edge and d < r + 1 and noise(*c) < .7:
                f.put(b, edge, c)


def ribs(f, x, k, bone, gore="gore", colour="bone"):
    """Ribs in a wound, 6 wide and 7 high, on both faces."""
    for back in (False, True):
        for i in range(x, x + 6):
            for z in range(k, k + 7):
                if abs(i + .5 - x - 3) + abs(z + .5 - k - 3.5) * .8 < 4.3:
                    f.on_front(bone, colour if z % 2 else gore, (i, z), back=back)


def skull_face(f, eye, glint, hole="hole", scowl=-1.2):
    """Deep sockets with an eye alight in each, a hole for the nose."""
    for s in (1, -1):
        f.on_front("head", hole, *((f.side(s, x), k) for x in range(1, 7) for k in range(75, 80)))
        f.on_front("head", eye, *((f.side(s, x), k) for x in range(2, 6) for k in range(76, 79)))
        f.on_front("head", glint, *((f.side(s, x), 77) for x in (3, 4)))
    f.on_front("head", hole, (-1, 74), (0, 74), (-1, 73), (0, 73), (-2, 72), (1, 72), (-1, 72), (0, 72))


def brows(f, colour, k=81, scowl=-1.4):
    for s in (1, -1):
        for x in range(1, 8):
            z = k + round(scowl * (4 - x) / 4)
            f.on_front("head", colour, (f.side(s, x), z), (f.side(s, x), z + 1), out=1)


def cheeks(f, colour):
    for s in (1, -1):
        f.on_front("head", colour, *((f.side(s, x), k) for x, k in ((5, 73), (6, 73), (6, 72), (5, 72), (5, 71), (6, 74))))
        f.dye(("head",), colour, lambda i, j, k: abs(i + .5) > 6 and 1 < j < 6 and 69 <= k < 73)


DEAD = {"hole": "2b2320", "bone": "ddd0ae", "gore": "6d1c1c", "gore_dark": "471212", "gap": "2a0f10", "tooth": "e2d6a6",
        "sole": "2c2622"}


def zombie():
    f = Body({**DEAD, "skin": "8a9f58", "skin_dark": "6c8043", "skin_light": "a3b56e", "eye": "d8756a", "glint": "f6c8b8",
              "brow": "5d6e3a", "hair": "43332a", "hair_dark": "30241d", "shirt": "3f8a78", "shirt_dark": "2f6d5f",
              "shirt_light": "57a18e", "denim": "4c688a", "denim_dark": "3a516e", "denim_light": "6a86a6", "belt": "4a3526",
              "shoe": "4b443d", "shoe_dark": "37312c", "lace": "b5aa96", "scalp": "b88f78"}, ("eye", "glint"), seed=31)
    f.legs("denim", "shoe", "sole", top=8, w=-.1)
    f.trunk("shirt", "denim", "belt", w=-.3)
    f.arms("shirt", "skin", to=50, w=-.2)
    f.mirror()
    # One foot bare and its leg torn off higher, the other in a shoe.
    feet(f, "skin", "skin_dark")
    f.tube("shin_R", "skin", (5, 14), (5.75, 0, 3.2, 3.6), power=3)
    f.cut("shin_R", lambda i, j, k: k < 14 and f.bones["shin_R"][(i, j, k)] in ("denim", "shoe"))
    f.ragged("shin_R", 14, 4, ("denim",))
    laces(f, "lace", (3, 4))
    f.on_front("foot_L", "lace", *((x, k) for x in range(-8, -4) for k in (3, 5)))
    pockets(f, "denim", "denim_dark")
    collar(f, "shirt_dark", "skin", open_=59)
    for s in "RL":
        f.ragged("upper_arm_" + s, 50, 4, ("shirt",))
    f.skirt("shirt", (36, 42), (0, 0, 10.6, 7.2), (0, 0, 10.4, 7))
    f.over(("hips",), "shirt", lambda i, j, k: k >= 40)
    for s in "RL":
        f.ragged("thigh_" + s, 36, 6, ("shirt",))
    holes(f, LEGS, ("denim",), "skin", 7, 2.6, lambda i, j, k: 15 < k < 34, "denim_light")
    holes(f, (*TRUNK, *ARMS), ("shirt",), "skin", 9, 2.2, edge="shirt_dark")
    ribs(f, -8, 46, "spine")
    ribs(f, 3, 47, "spine")
    f.stains("shirt", "gore", 5, 1.8)
    f.stains("shirt", "shirt_dark", 16, 2.2)
    f.stains("shirt", "shirt_light", 10, 1.8)
    f.stains("denim", "denim_dark", 14, 2.2)
    f.skull("skin", jaw=5.8)
    skull_face(f, "eye", "glint")
    brows(f, "brow")
    cheeks(f, "skin_dark")
    f.teeth("gap", "tooth", k=68, wide=4, high=4)
    f.hair("hair", low=72, brow=84, where=lambda i, j, k: not (i > 1 and j > -2 and k > 82 - j))
    f.stains("skin", "scalp", 1, 3.5, lambda i, j, k: k > 85)
    for base, step, n in (((-7, 6, 86), (-.2, .4, -.9), 7), ((-4, 7, 87), (.1, .4, -.9), 6), ((-1, 7, 88), (.2, .4, -.8), 4),
                          ((-6, 0, 88), (-.5, .1, .7), 6), ((-2, -4, 89), (-.1, -.4, .8), 6), ((4, -5, 88), (.5, -.3, .7), 6),
                          ((8, -5, 84), (.9, -.2, .3), 5), ((-8, -4, 84), (-.9, -.3, .3), 5), ((0, -9, 84), (0, -.9, .2), 5)):
        f.tuft("hair", base, step, n, 3)
    f.strands("hair", ("hair_dark",))
    f.stains("skin", "skin_dark", 34, 2)
    f.stains("skin", "skin_light", 24, 1.8)
    f.stains("skin", "gore", 12, 1.3, lambda i, j, k: k < 66)
    return f


def runner():
    f = Body({**DEAD, "skin": "8f8b89", "skin_dark": "716c6b", "skin_light": "a7a3a0", "vein": "6a5560", "eye": "f1de8a",
              "glint": "fffbe0", "brow": "5d5857", "shirt": "cfc4ad", "shirt_dark": "ab9d84", "cloth": "34302f",
              "cloth_dark": "262322", "cloth_light": "464140", "blood": "7b1e1b", "blood_dark": "561311", "nail": "3d2f2b"},
             ("eye", "glint"), seed=32)
    f.legs("cloth", "skin", "skin", top=7, w=-.5)
    f.trunk("shirt", "cloth", "cloth_dark", w=-1, waist=.8, d=-.4)
    f.arms("skin", "skin", to=62, w=-.6)
    f.box("hand_R", "skin", (12, 14), (-3, 4), (22, 25))
    f.cut("hand_R", lambda i, j, k: k < 25 and j in (-2, 0, 2))
    feet(f, "skin", "skin_dark")
    f.tube("shin_R", "skin", (5, 13), (5.75, 0, 2.9, 3.3), power=3)
    f.cut("shin_R", lambda i, j, k: k < 13 and f.bones["shin_R"][(i, j, k)] == "cloth")
    f.mirror()
    claws(f, "nail", 2)
    for s in "RL":
        f.ragged("shin_" + s, 13, 6, ("cloth",))
    holes(f, LEGS, ("cloth",), "skin", 7, 2.6, lambda i, j, k: k < 33, "cloth_light")
    pockets(f, "cloth", "cloth_light")
    # The vest: torn at the neck and the hem, soaked.
    f.dye(("chest",), "skin", lambda i, j, k: k > 60 and (abs(i + .5) < (k - 58) * .8 and j > 0 or k > 63 and abs(i + .5) < 6 or abs(i + .5) > 9))
    f.skirt("shirt", (35, 42), (0, 0, 10, 6.8), (0, 0, 9.6, 6.4))
    f.over(("hips",), "shirt", lambda i, j, k: k >= 40)
    for s in "RL":
        f.ragged("thigh_" + s, 35, 7, ("shirt",))
    f.stains("shirt", "shirt_dark", 20, 2.2)
    f.stains("shirt", "blood", 6, 3.2)
    f.stains("shirt", "blood_dark", 8, 1.6)
    for x in (-4, 2, 6):           # runs down
        f.dye(("chest", "spine"), "blood", lambda i, j, k: i == x and j > 0 and k > 44 + x % 5 * 3)
    for b in ("chest",):           # the collar bones
        f.on_front(b, "skin_dark", *((f.side(s, x), 62 + x // 5) for s in (1, -1) for x in range(1, 8)))
    f.skull("skin", jaw=5.2, top=89)
    skull_face(f, "eye", "glint")
    brows(f, "brow")
    cheeks(f, "skin_dark")
    f.on_front("head", "gap", *((x, k) for x in range(-4, 4) for k in range(66, 72)))     # it screams
    f.on_front("head", "tooth", *((x, 71) for x in (-4, -2, 0, 1, 3)), *((x, 66) for x in (-3, -1, 1, 2)), (-4, 70), (3, 70))
    for n, (x, z) in enumerate(((-4, 85), (3, 86), (6, 83))):
        f.on_front("head", "vein", *((x + i, z - i // 2) for i in range(3)))
    f.stains("skin", "vein", 12, 1, lambda i, j, k: k > 80)
    f.dye((*HANDS, "forearm_R", "forearm_L"), "blood", lambda i, j, k: k < 36 and noise(i, j, k // 3) < .3, ("skin",))
    f.stains("skin", "skin_dark", 40, 1.9)
    f.stains("skin", "skin_light", 26, 1.7)
    f.dye((*ARMS, *LEGS), "skin_dark", lambda i, j, k: (j - k // 4) % 5 == 0 and noise(i, k // 3) < .5, ("skin",))     # sinews
    return f


def lurker():
    f = Body({**DEAD, "skin": "d3d2c8", "skin_dark": "aeaca2", "skin_light": "e8e8e0", "eye": "57d6d8", "glint": "d6ffff",
              "brow": "aaa89e", "moss": "4a5430", "moss_dark": "353d22", "moss_light": "616c3f", "cap": "3fc4c6",
              "cap_light": "9af2ee", "stalk": "cfe2d6", "slime": "8fd8d2", "flesh": "b08a82"}, ("stalk",), ("eye", "glint", "cap", "cap_light"), seed=33)
    f.legs("skin", "skin", "skin", top=7, w=-1)
    feet(f, "skin", "skin_dark")
    f.ball("shin_R", "flesh", (5.75, 2.4, 20.5), (2.2, 1.8, 2.2))
    f.trunk("skin", "skin", w=-1.2, waist=1.6, d=-.8)
    f.arms("skin", "skin", to=62, w=-.8)
    f.mirror()
    claws(f, "skin_light", 2)
    # Ribs, belly and spine in relief.
    for n in range(4):
        for s in (1, -1):
            f.on_front("spine" if n < 2 else "chest", "skin_dark", *((f.side(s, x), 49 + 3 * n + (x - 3) // 3) for x in range(3, 9)))
            f.on_front("spine" if n < 2 else "chest", "skin_dark", *((f.side(s, x), 49 + 3 * n - (x - 3) // 3) for x in range(2, 9)), back=True)
    for k in range(38, 66, 2):
        b = "hips" if k < 44 else "spine" if k < 55 else "chest"
        f.on_front(b, "skin_light", (-1, k), (0, k), out=1, back=True)
    f.on_front("spine", "skin_dark", (0, 45), (-1, 45))
    # Moss and weed hang round its hips and over one shoulder.
    f.over(("hips",), "moss", lambda i, j, k: k >= 37)
    f.skirt(lambda i, j, k: "moss_dark" if (i + (k // 5)) % 3 == 0 else "moss", (19, 40), (0, 0, 10.8, 7.8), (0, 0, 9.8, 6.8))
    for s in "RL":
        f.ragged("thigh_" + s, 19, 14, ("moss", "moss_dark"))
    f.over(("chest", "spine"), "moss", lambda i, j, k: abs(k - 57 + (i + .5) * -.8) < 3.4 + noise(i, 3) * 2, up=True)
    for x in range(-9, 9, 2):
        k = 54 + x * .8
        f.over(("chest", "spine"), "moss_dark", lambda i, j, z: i == x and k - 5 - 4 * noise(x) < z < k)
    for s in "RL":
        f.over(("upper_arm_" + s,), "moss", lambda i, j, k: 48 + 3 * noise(i, j) < k < 53 or k > 62, up=True)
    f.stains("moss", "moss_light", 16, 1.6)
    f.skull("skin", jaw=5, top=90)
    skull_face(f, "eye", "glint")
    brows(f, "brow", scowl=-.8)
    cheeks(f, "skin_dark")
    f.teeth("gap", "tooth", k=68, wide=4, high=4)

    def mushroom(bone, x, y, z, high=3, r=2.6):
        f.box(bone, "stalk", (x, x + 1), (y, y + 1), (z, z + high))
        f.tube(bone, "cap", (z + high, z + high + 1), (x + .5, y + .5, r, r), power=2.2)
        f.tube(bone, "cap_light", (z + high + 1, z + high + 2), (x + .5, y + .5, r - 1, r - 1), power=2.2)
    for x, y, z, h, r in ((-6, 1, 88, 3, 2.6), (6, -1, 88, 4, 2.8), (2, -6, 87, 3, 2.2), (-3, -4, 89, 2, 1.8)):
        mushroom("head", x, y, z, h, r)
    for s in (1, -1):
        mushroom("head", f.side(s, 9), -3, 81, 2, 1.8)
        for x, y, z, h, r in ((12, 1, 64, 4, 2.8), (15, -2, 62, 3, 2.2), (9, -3, 64, 3, 2)):
            mushroom("upper_arm_R" if s > 0 else "upper_arm_L", f.side(s, x), y, z, h, r)
    for x, z, back in ((-4, 59, 0), (5, 55, 0), (-6, 56, 1), (4, 59, 1), (0, 52, 1)):          # shelves on its chest and back
        y = 6 if not back else -9
        f.tube("chest" if z >= 55 else "spine", "cap", (z, z + 1), (x + .5, y + 1.5, 2.4, 2.4), power=2.2)
        f.tube("chest" if z >= 55 else "spine", "cap_light", (z + 1, z + 2), (x + .5, y + 1.5, 1.4, 1.4), power=2.2)
    f.stains("skin", "skin_dark", 36, 1.8)
    f.stains("skin", "slime", 22, 1.2)
    for s in (1, -1):
        f.dye(LIMBS, "slime", lambda i, j, k: noise(i, j, 7) < .06 and noise(k // 6) < .6, ("skin",))
    return f


def crystal(f, bone, base, step, long, width=3):
    f.tuft("gem", base, step, long, width, bone, tip="gem_light", curl=0)


def deep_guardian():
    f = Body({**DEAD, "stone": "5d5f58", "stone_dark": "474943", "stone_light": "74766d", "iron": "6e6079", "iron_dark": "50465b",
              "iron_light": "8f809b", "crack": "352e3e", "gem": "8d3fe0", "gem_light": "cf9bff", "eye": "b04dff", "glint": "f3dcff",
              "belt": "54392a", "buckle": "a49aab", "cloth": "57355f", "cloth_dark": "432748"}, ("buckle",),
             ("gem", "gem_light", "eye", "glint"), seed=34)
    f.legs("stone", "stone", "stone_dark", top=7, w=.4)
    f.trunk("iron", "stone", w=.8, d=.8)
    f.arms("stone", "stone", to=40, w=.6, shoulder=.6)
    f.mirror()
    for s, way in (("R", 1), ("L", -1)):
        x = 5.75 * way
        f.tube("shin_" + s, "iron", (6, 18), (x, 0, 5, 5.4), (x, 0, 5.2, 5.6), power=3)
        f.over(("shin_" + s,), "iron_light", lambda i, j, k: k in (6, 17))
        f.ball("shin_" + s, "iron_light", (x, 2.2, 21), (4.6, 4.4, 4))
        f.tube("foot_" + s, "iron", (2, 6), (x, 1.4, 4.8, 6.4), (x, .4, 4.6, 5), power=3.4)
        # Arms: a great pauldron in plates, a bracer, crystals growing out of both.
        b = "upper_arm_" + s
        f.ball(b, "iron", (14 * way, 0, 60), (6.6, 6.8, 6.4), where=lambda i, j, k: k >= 56)
        f.tube(b, "iron_dark", (55, 56), (14 * way, 0, 6.4, 6.6), power=2.4)
        f.tube(b, "iron", (52, 55), (14.4 * way, 0, 5.6, 6), power=2.4)
        f.box(b, "iron_light", (8, 10) if way > 0 else (-10, -8), (-5, 6), (62, 69))
        f.tube("forearm_" + s, "iron", (35, 45), (13.8 * way, 0, 4.2, 4.6), (13.8 * way, 0, 5, 5.2), power=3)
        f.over(("forearm_" + s,), "iron_light", lambda i, j, k: k in (35, 44))
        for base, step, n, w in (((15, 1, 64), (.35, 0, .95), 9, 4), ((19, -1, 61), (.75, -.1, .6), 7, 3), ((17, -4, 62), (.4, -.5, .8), 6, 3)):
            crystal(f, b, (base[0] * way, *base[1:]), (step[0] * way, *step[1:]), n, w)
        for base, step, n in (((18, 0, 42), (.6, 0, .8), 6), ((18, 2, 39), (.8, .2, .5), 4)):
            crystal(f, "forearm_" + s, (base[0] * way, *base[1:]), (step[0] * way, *step[1:]), n, 3)
    # The breastplate, its halves swelling, plates on the belly; a cuirass behind too.
    f.over(("chest",), "iron", lambda i, j, k: 56 <= k < 65 and j > 0 and 1 < abs(i + .5) < 9)
    f.over(("chest", "spine"), "iron_light", lambda i, j, k: k == 65 or k == 54 and abs(i + .5) < 9)
    f.dye(("spine", "chest"), "iron_dark", lambda i, j, k: i in (-1, 0) and j > 0 and k > 48 or k in (47, 51) and j > 0, ("iron",))
    f.dye(("spine",), "stone", lambda i, j, k: j < 0 and k < 48)
    f.over(("hips",), "belt", lambda i, j, k: 40 <= k < 44)
    f.box("hips", "buckle", (-3, 3), (8, 10), (40, 45))
    # Faulds: three rows of plates each side, a torn loin cloth ahead and behind.
    for n in range(3):
        z = 38 - 4 * n
        f.skirt("iron_light" if n % 2 else "iron", (z - 4, z), (0, 0, 13 + n * .5, 9 + n * .4), (0, 0, 12 + n * .5, 8.4 + n * .4), thin=1.8,
                slit=lambda i, j, k: abs(i + .5) < 5)
    f.skirt(lambda i, j, k: "cloth_dark" if i % 3 == 0 else "cloth", (21, 40), (0, 0, 9, 9), (0, 0, 9, 8.6), where=lambda i, j, k: abs(i + .5) < 5)
    for s in "RL":
        f.ragged("thigh_" + s, 21, 8, ("cloth", "cloth_dark"))
    f.skull("stone", jaw=6, ears=False)
    skull_face(f, "eye", "glint")
    f.on_front("head", "hole", *((x, k) for x in range(-4, 4) for k in (69, 70, 71) if k == 70 or x % 2))
    # A helmet open on the face, cheek plates, a crown with five crystals.
    f.tube("head", "iron", (69, 83), (0, -.3, 10, 9.4), power=3.4, where=lambda i, j, k: not (j > 2 and abs(i + .5) < 6.5)
           and (i, j, k) not in f.bones["head"])
    f.tube("head", "iron", (82, 88), (0, -.2, 10.2, 9.8), power=3)
    f.tube("head", "iron", (88, 90), (0, -.2, 8.6, 8.2), power=2.8)
    f.over(("head",), "iron_light", lambda i, j, k: k in (83, 84))
    f.box("head", "iron_light", (-1, 1), (8, 10), (79, 84))
    for n in range(12):
        a = n * math.pi / 6 + math.pi / 2
        x, y = 10 * math.cos(a), 9.6 * math.sin(a)
        if n % 2:
            f.tuft("iron_light", (x, y, 87), (0, 0, 1), 5, 3, curl=0)
        else:
            crystal(f, "head", (x, y, 86), (0, 0, 1), 12 if n == 0 else 7, 4 if n == 0 else 3)
    f.stains("iron", "iron_light", 20, 1.7)
    f.stains("iron", "iron_dark", 22, 1.7)
    f.stains("stone", "stone_dark", 22, 1.9)
    f.stains("stone", "stone_light", 14, 1.6)
    for n in range(16):          # cracks run over the plates
        there = sorted(c for c, col in f.bones["chest"].items() if col == "iron" and f.shows("chest", c))
        c = f.rng.choice(there)
        for _ in range(7):
            near = [d for d in there if d != c and max(abs(p - q) for p, q in zip(c, d)) == 1]
            if not near:
                break
            f.put("chest", "crack", c)
            c = f.rng.choice(near)
    return f


def legion_zombie():
    f = Body({**DEAD, "skin": "7f8a76", "skin_dark": "636d5c", "skin_light": "98a28e", "eye": "7cf03c", "glint": "e4ffc8",
              "brow": "59624f", "coat": "5c6440", "tail": "5c6440", "coat_dark": "454c2f", "coat_light": "727b52", "button": "8e7c50",
              "belt": "553a26", "brass": "c19a48", "brass_dark": "94712f", "wrap": "b3a68a", "wrap_dark": "93866b",
              "boot": "503726", "boot_dark": "3a2719", "iron": "59605f", "iron_dark": "434948", "rust": "7d4c2c"},
             (), ("eye", "glint"), seed=35)
    f.legs("coat", "boot", "boot_dark", "coat_dark", top=12, w=.1)
    f.trunk("coat", "coat", "belt", w=.2, d=.3)
    f.arms("coat", "skin", to=48, w=.1)
    f.mirror()
    laces(f, "wrap_dark", (4, 6, 8, 10))
    f.on_front("hips", "brass", *((x, k) for x in range(-3, 3) for k in (41, 42, 43)), out=1)
    f.on_front("hips", "belt", (-1, 42), (0, 42))
    collar(f, "coat_light", "skin")
    f.skirt("tail", (32, 41), (0, 0, 11, 8), (0, 0, 10.4, 7.2), slit=lambda i, j, k: j > 0 and i in (-1, 0))
    for s in "RL":
        f.ragged("thigh_" + s, 32, 5, ("tail",))
        f.ragged("upper_arm_" + s, 48, 5, ("coat",))
    f.over(("chest",), "coat_light", lambda i, j, k: j > 0 and 56 <= k < 61 and 3 < abs(i + .5) < 8)
    f.dye(("chest",), "coat_dark", lambda i, j, k: j > 6 and k == 60, ("coat_light",))
    buttons(f, "button", (46, 50, 54))
    # A bandolier of brass over the right shoulder, all round; bandages on an arm and a leg.
    f.over(TRUNK, "belt", lambda i, j, k: abs(k - 53 - (i + .5) * 1.05) < 2.8 and k > 44, up=True)
    f.over(("chest", "spine"), lambda i, j, k: "brass" if (i + k) % 3 else "brass_dark",
           lambda i, j, k: j > 0 and abs(k - 53 - (i + .5) * 1.05) < 1.8 and k > 45 and (i - k) % 2 == 0)
    band = (lambda i, j, k: "wrap_dark" if (k * 2 + i) % 5 == 0 else "wrap")
    f.over(("forearm_L", "upper_arm_L"), band, lambda i, j, k: 38 <= k < 50)
    f.over(("thigh_L",), band, lambda i, j, k: 24 <= k < 31 and abs(i + .5) > 1)
    f.box("forearm_L", "wrap", (-18, -17), (0, 2), (31, 39))
    holes(f, LEGS, ("coat",), "skin", 8, 2.4, lambda i, j, k: 14 < k < 32, "coat_light")
    holes(f, (*TRUNK, *ARMS), ("coat",), "gore", 8, 1.5, edge="coat_dark")
    f.dye(None, "coat", lambda *c: True, ("tail",))
    f.stains("coat", "coat_dark", 26, 2.2)
    f.stains("coat", "coat_light", 16, 1.8)
    f.stains("coat", "rust", 8, 1.4)
    f.skull("skin", jaw=5.4)
    skull_face(f, "eye", "glint")
    brows(f, "brow")
    cheeks(f, "skin_dark")
    f.teeth("gap", "tooth", k=68, wide=4, high=4)
    f.stains("skin", "skin_dark", 30, 1.8)
    f.stains("skin", "skin_light", 18, 1.6)
    f.stains("skin", "gore", 8, 1.2)
    # A steel helmet, dented and rusty, its strap hanging.
    f.tube("head", "iron_dark", (82, 83), (0, .4, 12.4, 12.8), power=2.4)
    f.tube("head", "iron", (83, 87), (0, 0, 11, 11.2), (0, 0, 10.6, 10.8), power=2.5)
    f.ball("head", "iron", (0, 0, 86), (10.6, 10.8, 7.6), power=2.3, where=lambda i, j, k: k >= 87)
    f.over(("head",), "belt", lambda i, j, k: k == 84)
    f.both("head", "belt", (9, 10), (2, 4), (67, 83))
    f.stains("iron", "rust", 12, 2)
    f.stains("iron", "iron_dark", 14, 1.8)
    return f


def legion_demon():
    f = Body({**DEAD, "skin": "b32a24", "skin_dark": "8a1c1a", "skin_light": "cf4636", "eye": "ffd23c", "glint": "fff6c4",
              "brow": "6c1413", "horn": "d8c69c", "horn_dark": "a99366", "strap": "3d2f2a", "strap_light": "57443b",
              "cloth": "4c4039", "cloth_dark": "382e29", "hoof": "4f4238", "hoof_dark": "372d26", "steel": "9ea2a5"},
             ("horn",), ("eye", "glint"), seed=36)
    f.legs("skin", "skin", "skin", top=7, w=.1)
    for b in ("foot_R", "foot_L"):
        f.bones[b] = {}
    f.tube("foot_R", "hoof", (0, 5), (5.75, 2, 4.4, 6), (5.75, 1, 3.6, 4.4), power=2.8)      # a cloven hoof
    f.cut("foot_R", lambda i, j, k: j > 2 and i == 5)
    f.tube("foot_R", "skin", (5, 8), (5.75, 0, 3.4, 3.8), power=2.8)
    f.ball("shin_R", "skin", (5.75, -1, 13), (4.5, 5, 5), power=2.4)          # calf and thigh
    f.ball("thigh_R", "skin", (5.9, 1, 29), (5, 5.6, 8), power=2.4)
    f.trunk("skin", "skin", w=.2, waist=.8, d=.2)
    f.ball("chest", "skin", (5, 3.4, 59), (5, 4.6, 4.2), power=2.4)
    f.ball("chest", "skin", (5, -3.4, 59), (5, 4, 5), power=2.4)
    f.arms("skin", "skin", to=62, w=.5, shoulder=.6)
    f.ball("upper_arm_R", "skin", (13.6, .8, 54.5), (4.6, 5, 4.6), power=2.3)
    f.mirror()
    claws(f, "horn_dark", 3)
    # Belly muscles, straps crossed on chest and back with a ring.
    f.dye(("chest", "spine"), "skin_dark", lambda i, j, k: j > 0 and (i in (-1, 0) and 46 < k < 62 or k in (46, 50, 54) and abs(i + .5) < 5
                                                                  or k == 55 and abs(i + .5) < 9) or j < 0 and i in (-1, 0), ("skin",))
    for s in (1, -1):
        f.over(("chest", "spine"), "strap", lambda i, j, k: abs(k - 55 - s * (i + .5) * .95) < 1.9 and k > 46, up=True)
    for y in (9, -11):
        f.box("chest", "steel", (-2, 2), (y, y + 1), (53, 57))
    f.over(("hips",), "strap", lambda i, j, k: 40 <= k < 44)
    f.on_front("hips", "steel", *((x, k) for x in range(-3, 3) for k in (40, 41, 42, 43)), out=1)
    f.on_front("hips", "strap", (-1, 41), (0, 41), (-1, 42), (0, 42))
    f.skirt(lambda i, j, k: "cloth_dark" if (i + k // 6) % 4 == 0 else "cloth", (17, 41), (0, 0, 11.6, 8.8), (0, 0, 10.6, 7.8),
            slit=lambda i, j, k: k < 17 + abs(i + .5) * 1.1 + 2)
    for s in "RL":
        f.ragged("thigh_" + s, 24, 5, ("cloth", "cloth_dark"))
    # Spikes on shoulders, forearms and down the back.
    for way, s in ((1, "R"), (-1, "L")):
        for base, step, n, w in (((14, 0, 63), (.4, 0, .9), 8, 4), ((17, 1, 61), (.8, .1, .6), 6, 3), ((16, -3, 62), (.6, -.4, .7), 5, 3), ((11, 0, 64), (.2, 0, 1), 4, 3)):
            f.tuft("horn", (base[0] * way, *base[1:]), (step[0] * way, *step[1:]), n, w, "upper_arm_" + s)
        for k, n in ((44, 5), (41, 4), (38, 3)):
            f.tuft("horn", (17 * way, -1, k), (.8 * way, -.1, .6), n, 2, "forearm_" + s)
        f.tuft("horn", (14 * way, -4, 49), (.1 * way, -.9, .4), 4, 3, "upper_arm_" + s)
    for k in (46, 50, 54, 58, 62):
        f.tuft("horn", (0, -7, k), (0, -.85, .5), 4, 3, "chest" if k >= 55 else "spine", curl=0)
    f.skull("skin", jaw=5.6, ears=False)
    for way in (1, -1):
        f.tuft("skin", (8.5 * way, -1, 77), (.8 * way, -.3, .55), 6, 4)          # pointed ears
        # Horns: out, up, then in.
        for n in range(44):
            t = n / 43
            x, z = 5.5 + 5.4 * math.sin(t * 2.5), 86 + 17 * t
            y, r = 1 - 3 * math.sin(t * 3), 2.7 * (1 - t) ** .7 + .5
            f.ball("head", "horn_dark" if n % 6 < 2 else "horn", (x * way, y, z), (r, r, r))
    skull_face(f, "eye", "glint", hole="skin_dark")
    brows(f, "brow", scowl=-2.4)
    f.nose("skin_dark")
    f.on_front("head", "gap", *((x, k) for x in range(-4, 4) for k in (69, 70, 71)))
    f.on_front("head", "tooth", *((x, 71) for x in range(-4, 4, 2)), *((x, 69) for x in range(-3, 4, 2)), (-4, 70), (3, 70), (-4, 72), (3, 72))
    cheeks(f, "skin_dark")
    f.box("head", "skin", (-2, 2), (5, 8), (65, 68))          # a pointed chin
    f.stains("skin", "skin_dark", 40, 1.9)
    f.stains("skin", "skin_light", 34, 1.8)
    f.stains("hoof", "hoof_dark", 6, 1.5)
    return f


def legion_cyborg():
    f = Body({"plate": "7d878f", "plate_dark": "5a636b", "plate_light": "a3adb4", "under": "2d3135", "under_light": "454b51",
              "light": "39c4f4", "light_core": "d2f8ff", "strap": "5c4331", "strap_dark": "443022", "rust": "8a6248"},
             (), ("light", "light_core"), seed=37)
    f.legs("under", "plate", "plate_dark", top=7, w=-.2)
    f.trunk("under", "under", w=-.2)
    f.arms("under", "under_light", to=36, w=0)
    f.mirror()
    for s, way in (("R", 1), ("L", -1)):
        x = 5.75 * way
        f.tube("shin_" + s, "plate", (5, 17), (x, .2, 4.8, 5.6), (x, .2, 5, 5.4), power=2.8)
        f.ball("shin_" + s, "plate", (x, -1, 13), (5.4, 5.8, 4.6), power=2.6)
        f.dye(("shin_" + s,), "plate_dark", lambda i, j, k: k in (6, 11) or j > 0 and i in (5, -6) and k < 16, ("plate",))
        f.ball("shin_" + s, "plate_light", (x, 2.4, 20.6), (3.8, 4, 3.4), power=3)
        f.tube("thigh_" + s, "plate", (23, 35), (x, .2, 5, 5.6), (x, .2, 5.2, 6), power=2.8)
        f.dye(("thigh_" + s,), "plate_dark", lambda i, j, k: k in (23, 30) or abs(i + .5) > 9.5 and j in (-1, 0), ("plate",))
        a = 13.25 * way
        b = "upper_arm_" + s
        f.ball(b, "plate", (14 * way, 0, 60), (6.4, 6.4, 6.6), power=2.6, where=lambda i, j, k: k >= 56)
        f.dye((b,), "plate_dark", lambda i, j, k: k in (56, 61), ("plate",))
        f.box(b, "plate_light", (12, 17) if way > 0 else (-17, -12), (-3, 4), (66, 68))
        f.tube("forearm_" + s, "plate", (35, 46), (a, 0, 4, 4.4), (a, 0, 4.8, 5), power=2.8)
        f.box("forearm_" + s, "light", (17, 19) if way > 0 else (-19, -17), (-1, 1), (37, 43))
        f.dye(("forearm_" + s,), "plate_dark", lambda i, j, k: k in (35, 45), ("plate",))
        f.box("hand_" + s, "plate", (15, 17) if way > 0 else (-17, -15), (-3, 3), (29, 33))
        for k in range(44, 60):          # a hose behind each arm
            y = -6 - round(2.5 * math.sin((k - 44) / 15 * math.pi))
            f.box("upper_arm_" + s if k > 47 else "forearm_" + s, "under_light" if k % 2 else "under", (13, 15) if way > 0 else (-15, -13), (y, y + 2), (k, k + 1))
    # The breastplate round a core of light; plates on the belly; a pack behind with two vents.
    f.tube("chest", "plate", (54, 65), (0, .2, 9, 7.6), (0, 0, 10.2, 7.4), power=2.7)
    f.ball("chest", "plate", (5.4, 4, 60), (5, 5, 4.4), power=2.6)
    f.ball("chest", "plate", (-5.4, 4, 60), (5, 5, 4.4), power=2.6)
    f.dye(("chest",), "plate_dark", lambda i, j, k: k == 54 or j > 0 and abs(abs(i + .5) - (k - 52) * .8) < .6 and k < 63, ("plate",))
    for i in range(-5, 5):
        for k in range(54, 64):
            r = math.hypot(i + .5, k + .5 - 59)
            if r < 4.6:
                f.box("chest", "light_core" if r < 1.7 else "light" if r < 3 else "plate_dark", (i, i + 1), (5, 9 if r < 3 else 10), (k, k + 1))
    for n, k in enumerate((45, 48, 51)):
        f.tube("spine", "plate" if n % 2 else "plate_light", (k, k + 2), (0, .6, 7.4 + n * .6, 7), power=2.8)
    f.box("chest", "plate_dark", (-7, 7), (-12, -6), (52, 65))
    f.box("chest", "plate", (-6, 6), (-13, -12), (53, 64))
    for x in (-5, 2):
        f.box("chest", "under", (x, x + 3), (-14, -13), (55, 62))
        f.dye(("chest",), "light", lambda i, j, k: j == -14 and k in (56, 58, 60), ("under",))
    f.tube("hips", "plate", (36, 41), (0, 0, 9.6, 7), power=2.8, where=lambda i, j, k: abs(i + .5) > 3 + (k - 36) * .6)
    f.box("hips", "plate_light", (-3, 3), (6, 9), (33, 41))
    f.over(("hips",), "strap", lambda i, j, k: 41 <= k < 44)
    for x0, x1 in ((4, 9), (-9, -4)):
        f.box("hips", "strap", (x0, x1), (7, 10), (37, 43))
        f.box("hips", "strap_dark", (x0, x1), (7, 11), (41, 43))
        f.box("hips", "strap", (x0, x1), (-10, -7), (37, 43))
    f.box("thigh_R", "strap", (10, 13), (-3, 3), (23, 33))          # a holster
    f.over(("thigh_R",), "strap_dark", lambda i, j, k: k == 28)
    # The helmet: a visor slit, cheek plates, ridge, ear discs, one antenna.
    f.skull("under", ears=False)
    f.tube("head", "plate", (68, 74), (0, .6, 6.4, 7), (0, .2, 9, 8.6), power=3)
    f.tube("head", "plate", (74, 85), (0, 0, 9.4, 9), power=3.2)
    f.ball("head", "plate", (0, 0, 84), (9.4, 9, 6.4), power=2.6, where=lambda i, j, k: k >= 85)
    f.on_front("head", "light", *((x, k) for x in range(-7, 7) for k in (77, 78) if not (k == 77 and abs(x + .5) < 1)))
    f.on_front("head", "light_core", *((x, 78) for x in (-5, -4, 3, 4)))
    f.on_front("head", "under", *((x, k) for x in range(-8, 8) for k in (76, 79)))
    f.on_front("head", "plate_light", *((x, k) for x in range(-2, 2) for k in range(80, 88)), out=1)
    f.on_front("head", "plate_dark", *((f.side(s, x), k) for s in (1, -1) for x, k in ((3, 75), (3, 74), (2, 73), (2, 72), (2, 71), (2, 70), (6, 74), (7, 75))))
    f.on_front("head", "under", *((x, k) for x in (-1, 0) for k in (70, 72)))
    f.both("head", "plate_dark", (9, 11), (-3, 3), (74, 81))
    f.both("head", "plate_light", (11, 12), (-2, 2), (75, 80))
    f.dye(("head",), "plate_dark", lambda i, j, k: j < 0 and (k in (73, 80) or i in (-1, 0)), ("plate",))
    f.box("head", "under", (-11, -10), (-1, 0), (81, 95))
    f.box("head", "under", (9, 10), (-1, 0), (81, 88))
    f.box("head", "light", (-11, -10), (-1, 0), (95, 96))
    f.stains("plate", "plate_light", 36, 1.8)
    f.stains("plate", "plate_dark", 26, 1.4)
    f.stains("plate", "rust", 8, 1)
    return f


def helper():
    f = Body({"yellow": "e3a82f", "yellow_dark": "b98120", "yellow_light": "f3c557", "grey": "4d5256", "grey_dark": "383c40",
              "grey_light": "74797d", "bolt": "8f959a", "screen": "15282e", "screen_light": "244650", "eye": "55e6f2",
              "green": "4ed07a", "red": "d03a2e", "red_light": "ff7a68", "amber": "f0b840", "rust": "8f5a28"},
             ("screen", "screen_light", "green", "red", "amber"), ("eye", "red_light"), seed=38)
    f.tube("foot_R", "grey", (0, 1), (5.75, 2, 5, 7), power=6)
    f.tube("foot_R", "yellow", (1, 4), (5.75, 2, 4.8, 6.8), (5.75, 1, 4.6, 5.4), power=6)
    f.ball("foot_R", "grey", (5.75, 0, 5.6), (3, 3, 2.6))
    f.tube("shin_R", "yellow", (7, 18), (5.75, 0, 4.2, 4.4), power=7)
    f.ball("shin_R", "grey", (5.75, 0, 20.4), (4.2, 3.8, 3.4))
    f.box("shin_R", "grey_light", (1, 10), (-1, 1), (19, 22))
    f.tube("thigh_R", "yellow", (23, 34), (5.75, 0, 4.2, 4.6), power=7)
    f.ball("thigh_R", "grey", (5.75, 0, 35.4), (3.6, 4, 3))
    f.ball("upper_arm_R", "grey", (12.2, 0, 60.5), (3.4, 3.6, 3.6))
    f.box("upper_arm_R", "yellow", (11, 18), (-4, 5), (55, 65))
    f.tube("upper_arm_R", lambda i, j, k: "grey_dark" if k % 2 else "grey_light", (48, 55), (13.5, 0, 2.6, 2.6))     # a bellows
    f.ball("forearm_R", "grey", (13.5, 0, 47), (2.9, 3, 2.8))
    f.box("forearm_R", "yellow", (10, 17), (-4, 4), (35, 45))
    f.tube("hand_R", "grey", (31, 36), (13.4, 0, 2.4, 2.8))
    for y, x in ((-3, 14), (0, 14), (3, 14), (0, 10)):           # three fingers and a thumb, jointed
        f.box("hand_R", "grey", (x, x + 2), (y - 1, y + 1), (28, 32))
        f.box("hand_R", "grey_light", (x, x + 2), (y - 1, y + 1), (25, 28))
    f.mirror()
    f.tube("hips", "yellow", (35, 41), (0, 0, 6, 5.4), (0, 0, 9, 6), power=5)
    f.tube("spine", lambda i, j, k: "grey_dark" if k % 2 else "grey_light", (41, 47), (0, 0, 6.6, 4.8), power=2.6)
    f.box("spine", "yellow", (-9, 9), (-6, 7), (46, 55))
    f.box("chest", "yellow", (-9, 9), (-6, 7), (55, 65))
    f.tube("neck", lambda i, j, k: "grey_dark" if k % 2 else "grey_light", (65, 70), (0, 0, 3.4, 3.4))
    # The panel on its chest: a green trace, a dial, three buttons.
    f.box("chest", "grey_light", (-6, 6), (7, 8), (55, 63))
    f.box("spine", "grey_light", (-6, 6), (7, 8), (52, 55))
    f.on_front("chest", "screen", *((x, k) for x in range(-5, 1) for k in range(57, 62)))
    f.on_front("chest", "green", *((-5 + n, 58 + (0, 1, 2, 0, 2, 1)[n]) for n in range(6)))
    f.on_front("chest", "bolt", *((x, k) for x in (2, 3, 4) for k in (58, 59, 60)))
    f.on_front("chest", "grey_dark", (3, 60), (3, 59))
    for x, c in ((-5, "red"), (-2, "amber"), (1, "green"), (4, "red")):
        f.on_front("spine", c, (x, 53), (x - 1, 53), out=0)
    # A hatch and a fan behind.
    f.box("chest", "yellow_dark", (-7, 7), (-7, -6), (55, 63))
    f.box("spine", "yellow_dark", (-7, 7), (-7, -6), (48, 55))
    for k in (49, 51, 53):
        f.on_front("spine", "grey_dark", *((x, k) for x in range(-5, 5)), back=True)
    for x in range(-4, 4):
        for k in range(55, 63):
            r = math.hypot(x + .5, k + .5 - 59)
            if r < 4:
                f.on_front("chest", "grey_light" if 3 < r or r < 1 else "grey_dark" if (math.atan2(k - 58.5, x + .5) * 3 / math.pi) % 2 < 1 else "grey", (x, k), back=True)
    # The head: a box with a screen for a face, discs for ears, an antenna.
    f.box("head", "yellow", (-10, 10), (-8, 8), (70, 88))
    f.box("head", "yellow_light", (-9, 9), (8, 9), (71, 87))
    f.box("head", "grey_dark", (-8, 8), (8, 10), (73, 86))
    f.box("head", "screen", (-7, 7), (8, 10), (74, 85))
    f.on_front("head", "screen_light", *((-6 + n, 82 - n) for n in range(3)), *((-5 + n, 83 - n) for n in range(3)))
    for s in (1, -1):
        f.on_front("head", "eye", *((f.side(s, x), k) for x in (3, 4, 5) for k in range(77, 82)))
    f.on_front("head", "eye", *((x, 75) for x in range(-2, 2)), (-3, 76), (2, 76))
    f.both("head", "grey", (10, 12), (-4, 4), (75, 83))
    f.both("head", "red", (12, 13), (-2, 2), (77, 81))
    f.box("head", "yellow_dark", (-7, 7), (-9, -8), (73, 85))
    for k in (75, 78, 81):
        f.on_front("head", "grey_dark", *((x, k) for x in range(-5, 5)), back=True)
    f.box("head", "grey", (-3, 3), (-3, 3), (88, 89))
    f.box("head", "bolt", (-1, 1), (-1, 1), (89, 94))
    f.ball("head", "red_light", (0, 0, 95.5), (2, 2, 2))
    f.rounded({"yellow"}, 2, lambda i, j, k: k > 66 or 45 < k < 66)
    f.rounded({"yellow"}, 3)
    for b in list(f.bones):           # a bolt by each corner of the plates
        for c in [c for c, col in f.bones[b].items() if col == "yellow"]:
            w = f.shows(b, c)
            if w and (c[0] % 7, c[2] % 8) in ((1, 1),) and len(w) == 1:
                f.put(b, "bolt", c)
    f.dye(None, "yellow_dark", lambda i, j, k: k in (46, 35, 7, 23, 70), ("yellow",))
    f.stains("yellow", "yellow_light", 22, 1.8)
    f.stains("yellow", "yellow_dark", 18, 1.4)
    f.stains("yellow", "rust", 8, 1.1)
    return f


ASSAULT, DEFENSE = "games/assault/mods/assault_game/", "games/defense/mods/defense_game/"


def legion(make, name):
    return {"make": make, "model": ASSAULT + name, "also": [DEFENSE + name], "rig": "gunner", "size": .0226, "keep": ("flash",)}


UNDEAD = {
    "zombie": {"make": zombie, "model": "mods/mobs/zombie"},
    "runner": {"make": runner, "model": "mods/mobs/runner"},
    "lurker": {"make": lurker, "model": "mods/deep/lurker"},
    "deep_guardian": {"make": deep_guardian, "model": "mods/deep/guardian"},
    "legion_zombie": legion(legion_zombie, "zombie"),
    "legion_demon": legion(legion_demon, "demon"),
    "legion_cyborg": legion(legion_cyborg, "cyborg"),
    "helper": {"make": helper, "model": "mods/helpers/helper", "size": .0124,
               "keep": ("Robot_Accent", "Robot_Glow", "Tool_Handle", "Tool_Metal", "jet_flame")},
}
