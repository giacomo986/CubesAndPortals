"""The villages' people in cubes (creature_cubes.py), after the sheets villageA, villageB and villageC."""
import math

from creature_cubes import TRUNK, Body
from species_cubes import noise

FACE = {"white": "f4efe6", "pupil": "1c1310", "glint": "ffffff", "mouth": "8a4a3c", "teeth": "f1ead8", "sole": "2f241c",
        "brass": "c9a24a", "steel": "a9adb1", "steel_dark": "6d7276", "button": "d9c9a0"}
TOOLS = ("Robot_Accent", "Robot_Glow", "Tool_Handle", "Tool_Metal")
PLAIN = ("white", "pupil", "glint", "iris", "lash", "mouth", "teeth")


def villager(colours, plain=(), glow=(), seed=1):
    return Body({**FACE, **colours}, (*PLAIN, *plain), glow, seed)


def front(i, j, k):
    return j >= 0


def collar(f, colour, skin, open_=60, wide=.9):
    """A shirt's turned down collar and the skin in its opening."""
    f.dye(("chest",), skin, lambda i, j, k: j > 0 and k > open_ and abs(i + .5) < (k - open_) * wide * .62)
    f.over(("chest",), colour, lambda i, j, k: k in (63, 64, 65) and (j < 2 or abs(i + .5) > (k - open_) * wide * .62)
           and abs(i + .5) < 8, up=True)


def buttons(f, colour, ks, x=-1, bones=("spine", "chest")):
    for k in ks:
        f.on_front("chest" if k >= 55 else "spine" if k >= 44 else "hips", colour, (x, k))


def smile(f, colour="mouth", k=70, wide=3, up=1):
    f.on_front("head", colour, *((x, k) for x in range(-wide, wide)))
    if up:
        f.on_front("head", colour, (-wide - 1, k + up), (wide, k + up))


def blush(f, colour):
    f.on_front("head", colour, *((f.side(s, x), k) for s in (1, -1) for x in (5, 6, 7) for k in (72, 73)))


def pockets(f, colour, line):
    """Two ahead, cut aslant, and two on the seat."""
    for s in (1, -1):
        f.on_front("hips", line, *((f.side(s, x), 39 + (x - 4) // 2) for x in range(4, 9)))
        f.on_front("hips", line, *((f.side(s, x), k) for x in range(2, 8) for k in (35, 40)), back=True)
        f.on_front("hips", line, *((f.side(s, x), k) for x in (2, 7) for k in range(35, 41)), back=True)
    f.on_front("hips", line, *((0, k) for k in range(35, 41)))


def laces(f, colour, ks=(4, 6, 8)):
    for k in ks:
        f.on_front("foot_R" if k < 6 else "shin_R", colour, *((x, k) for x in (4, 5, 6, 7)))


def farmer():
    f = villager({"skin": "d99a6c", "skin_dark": "c08256", "iris": "5a3420", "lash": "4a2d1c", "brow": "4f2f1c",
                  "hair": "5a3520", "hair_dark": "462817", "hair_light": "6d4329", "shirt": "87a061", "shirt_dark": "6f884d",
                  "shirt_light": "9bb174", "cloth": "6e4f36", "cloth_dark": "5a3f2a", "cloth_light": "83624a", "mud": "94795a",
                  "strap": "4f3425", "boot": "6b4429", "boot_dark": "523320", "straw": "d9b565", "straw_dark": "bb9448",
                  "straw_light": "ecd08a", "band": "7a5232", "wheat": "e4ba4e"}, seed=11)
    f.legs("cloth", "boot", "sole", "cloth_light", top=10)
    laces(f, "boot_dark")
    f.trunk("shirt", "cloth", "cloth_dark")
    f.arms("shirt", "skin", to=49, cuff="shirt_light", w=.2)
    f.mirror()
    pockets(f, "cloth", "cloth_dark")
    f.dye(("thigh_R", "thigh_L", "shin_R", "shin_L"), "mud", lambda i, j, k: j > 1 and 17 <= k < 24 and noise(i // 2, k // 2) < .5, ("cloth",))
    collar(f, "shirt_light", "skin")
    f.dye(TRUNK, "shirt_dark", lambda i, j, k: j > 0 and i == 0 and 44 <= k < 62, ("shirt",))
    buttons(f, "button", (46, 50, 54, 58))
    # Braces: straight down ahead, crossed behind, with brass clips at the waist.
    for s in (1, -1):
        f.over(("hips", "spine", "chest"), "strap", lambda i, j, k: 43 <= k and (
            j > 0 and abs(i + .5 - s * 6) < 1.1 or j <= 0 and abs(i + .5 - s * (k - 53) * .5) < 1.2 and k < 67), up=True)
    for x in (5, 6):
        for s in (1, -1):
            f.on_front("hips", "steel", (f.side(s, x), 43))
            f.on_front("spine", "steel", (f.side(s, x), 52))
    f.skull("skin")
    blush(f, "skin_dark")
    f.eyes(sad=.3)
    f.nose("skin_dark")
    smile(f)
    f.hair("hair", low=73, brow=81)
    for x, n in ((-8, 3), (-6, 2), (-4, 3), (-1, 2), (2, 3), (5, 2), (7, 4)):
        f.box("head", "hair", (x, x + 2), (7, 9), (82 - n, 84))
    f.both("head", "hair", (8, 10), (1, 4), (74, 81))
    f.strands("hair", ("hair_dark", "hair_light"))
    # A straw hat, woven: a wide brim that sags, a band, a crown; an ear of wheat in it.
    def straw(i, j, k):
        return ("straw", "straw_dark", "straw", "straw_light")[(i + j + 2 * k) % 4]
    for k, r in ((82, (18, 19)), (83, (13, 18.4)), (84, (0, 15))):
        f.tube("head", straw, (k, k + 1), (0, 0, r[1], r[1] - .6), power=2.2,
               where=lambda i, j, k, r=r: math.hypot(i + .5, j + .5) > r[0] - 1.5 or k == 84)
    for a in range(60):        # frayed at the edge
        x, y = 17.6 * math.cos(a * .105), 17.2 * math.sin(a * .105)
        if noise(a) < .5:
            f.put("head", "straw_dark", (round(x), round(y), 82))
    f.tube("head", straw, (85, 92), (0, 0, 10.4, 10.2), (0, 0, 9.0, 8.8), power=2.4)
    f.tube("head", straw, (92, 94), (0, 0, 7.8, 7.6), (0, 0, 5.4, 5.2), power=2.2)
    f.tube("head", "band", (85, 88), (0, 0, 11, 10.8), power=2.4)
    for n in range(12):
        f.put("head", "wheat", (-9 - n // 2, 4, 84 + n))
        if n > 4:
            f.put("head", "wheat" if n % 2 else "straw_light", (-10 - n // 2 - n % 2, 4, 84 + n), (-8 - n // 2 + n % 2, 4, 84 + n))
    f.stains("shirt", "shirt_dark", 16, 2.2)
    f.stains("shirt", "shirt_light", 14, 2.0)
    f.stains("cloth", "cloth_dark", 14, 2.2)
    f.stains("boot", "mud", 8, 1.6)
    return f


def woodcutter():
    f = villager({"skin": "e8ab86", "skin_dark": "d2906c", "iris": "5f8fb0", "lash": "7a4020", "brow": "a8481a",
                  "hair": "5b3a24", "hair_dark": "4a2d1b", "beard": "b8501c", "beard_dark": "983c12", "beard_light": "d06a2c",
                  "red": "b5322a", "red_dark": "7c221e", "black": "3a1d1b", "shirt_under": "e8ab86",
                  "denim": "4f6f8f", "denim_dark": "3d5873", "denim_light": "6d8ca8", "turnup": "8aa5bc", "belt": "4a3122",
                  "boot": "6a4128", "boot_dark": "4e2f1d", "lace": "b59a6a", "wool": "3f6b3c", "wool_dark": "2f5430",
                  "wool_light": "54834c"}, ("turnup",), seed=12)

    def check(i, j, k):
        a, b = ((i + (j if abs(i) > 9 else 0)) // 2) % 2, (k // 2) % 2
        return "black" if a and b else "red" if not a and not b else "red_dark"
    f.legs("denim", "boot", "sole", "turnup", top=11)
    laces(f, "lace", (4, 6, 8, 10))
    f.trunk(check, "denim", "belt", w=.5, d=.5)
    f.arms(check, "skin", to=47, cuff=check, w=.5)
    f.mirror()
    pockets(f, "denim", "denim_dark")
    collar(f, "red_dark", "skin")
    buttons(f, "button", (46, 50, 54, 58))
    f.on_front("hips", "steel", *((x, k) for x in range(-3, 3) for k in (41, 42, 43)), out=1)
    f.on_front("hips", "belt", (-1, 42), (0, 42), (1, 42))
    f.over(("chest",), check, lambda i, j, k: j > 0 and -9 <= i < -4 and 56 <= k < 61)
    f.on_front("chest", "black", *((x, 60) for x in range(-9, -4)))
    f.on_front("chest", "button", (-7, 59))
    f.skull("skin", jaw=6.4)
    f.eyes(sad=.4)
    f.nose("skin_dark", big=1)
    f.hair("hair", low=70, brow=90)
    f.strands("hair", ("hair_dark",))
    # The beard: from ear to ear, down on the chest, a moustache over it.
    f.tube("head", "beard", (60, 74), (0, 5.5, 4.6, 4.2), (0, 1.6, 9.2, 7.6), power=3, where=lambda i, j, k: j > 0)
    f.both("head", "beard", (8, 10), (0, 4), (68, 79))
    f.box("head", "beard_light", (-5, 5), (8, 10), (71, 73))
    f.both("head", "beard", (4, 7), (8, 10), (69, 72))
    f.on_front("head", "mouth", *((x, 70) for x in range(-2, 2)))
    f.on_front("head", "teeth", (-1, 70), (0, 70))
    f.strands("beard", ("beard_dark", "beard_light"), long=.2)
    f.rounded({"beard", "beard_dark"})
    # A knitted cap, ribbed, its edge turned up.
    def rib(i, j, k):
        a = math.atan2(j + .5, i + .5)
        return "wool_dark" if int((a + 4) * 4.6) % 2 else "wool"
    f.tube("head", rib, (83, 88), (0, -.3, 10.3, 9.9), (0, -.3, 10.5, 10.1), power=3)
    f.tube("head", rib, (88, 92), (0, -.3, 9.6, 9.2), (0, -.3, 8.4, 8.0), power=2.8)
    f.tube("head", rib, (92, 95), (0, -.3, 7.6, 7.2), (0, -.3, 4.0, 3.8), power=2.4)
    f.stains("denim", "denim_light", 18, 2.4)
    f.stains("denim", "denim_dark", 12, 2)
    f.stains("boot", "boot_dark", 8, 1.6)
    return f


def miner():
    f = villager({"skin": "e0a27c", "skin_dark": "c58562", "iris": "4a3120", "lash": "3a271b", "brow": "3a271b",
                  "hair": "3b2a20", "hair_dark": "2c1f18", "shirt": "908a82", "shirt_dark": "767069", "shirt_light": "a39d95",
                  "soot": "57514b", "denim": "4c6684", "denim_dark": "3a506a", "denim_light": "6280a0", "pad": "857c70",
                  "pad_dark": "5f574e", "strap": "3a342f", "boot": "45403a", "boot_dark": "322e2a", "mud": "7d6a50",
                  "helmet": "eab52e", "helmet_dark": "c48f1c", "helmet_light": "f7cf55", "band": "453d33", "rim": "77716a",
                  "lamp": "fff3c4"}, glow=("lamp",), seed=13)
    f.legs("denim", "boot", "boot_dark", "denim_dark", top=10, w=.2)
    laces(f, "boot_dark", (4, 6, 8))
    f.trunk("shirt", "denim", "denim_dark", w=.2, d=.3)
    f.arms("shirt", "skin", to=48, cuff="shirt_light", w=.2)
    f.mirror()
    f.stains("shirt", "soot", 16, 1.8)
    f.stains("shirt", "shirt_dark", 16, 2.2)
    pockets(f, "denim", "denim_dark")
    # Knee pads strapped round, a pocket on each thigh's outer side.
    for s in "RL":
        f.over(("shin_" + s, "thigh_" + s), "strap", lambda i, j, k: k in (19, 20))
        f.over(("shin_" + s, "thigh_" + s), "pad", lambda i, j, k: j > 1 and 16 <= k < 24 and 2 < abs(i + .5) < 9.5)
        f.on_front("thigh_" + s, "pad_dark", *((f.side(1 if s == "R" else -1, x), k) for x, k in ((3, 23), (8, 23), (5, 21), (6, 21))))
        f.over(("thigh_" + s,), "denim_dark", lambda i, j, k: abs(i + .5) > 8 and -3 < j < 3 and 26 <= k < 34)
    # The dungarees' bib ahead, a yoke behind that the straps run into.
    collar(f, "shirt_light", "skin", open_=61)
    f.over(("hips", "spine", "chest"), "denim", lambda i, j, k: 43 <= k < 59 and j > 1 and abs(i + .5) < 8)
    f.over(("hips", "spine", "chest"), "denim", lambda i, j, k: 43 <= k < 58 and j < 0 and abs(i + .5) < 8 - max(0, k - 49) * .45)
    f.over(("hips", "spine"), "denim", lambda i, j, k: 43 <= k < 47)
    f.over(("chest",), "denim_dark", lambda i, j, k: 57 <= k and 5 <= abs(i + .5) < 7.6 and (j > 0 and k < 68 or j <= 0), up=True)
    f.on_front("spine", "denim_dark", *((x, k) for x in range(-5, 5) for k in (47, 54)), *((x, k) for x in (-5, 4) for k in range(47, 55)))
    f.on_front("spine", "denim_light", *((x, 53) for x in range(-4, 4)))
    for s in (1, -1):
        f.on_front("chest", "brass", *((f.side(s, x), k) for x in (5, 6) for k in (57, 58)), out=1)
        f.on_front("hips", "brass", (f.side(s, 8), 43))
    f.on_front("spine", "brass", (-5, 53), (4, 53))
    f.skull("skin", jaw=5.8)
    f.eyes(sad=.2, thick=2)
    f.nose("skin_dark", big=1)
    f.box("head", "hair", (-5, 5), (8, 10), (71, 73))          # the moustache, its ends down
    f.both("head", "hair", (4, 7), (8, 9), (70, 72))
    f.on_front("head", "mouth", *((x, 69) for x in range(-2, 2)))
    f.hair("hair", low=72, brow=84)
    f.both("head", "hair", (8, 9), (1, 3), (73, 81))
    f.strands("hair", ("hair_dark",))
    # The helmet: a peak all round, ridges over the crown, the lamp on its band.
    f.tube("head", "helmet_dark", (83, 84), (0, .6, 12.4, 12.8), power=2.4)
    f.tube("head", "helmet", (84, 89), (0, 0, 10.8, 10.8), (0, 0, 10.4, 10.4), power=2.5)
    f.ball("head", "helmet", (0, 0, 88), (10.4, 10.4, 7), power=2.4, where=lambda i, j, k: k >= 88)
    f.over(("head",), "helmet_light", lambda i, j, k: k >= 88 and abs(i + .5) in (.5, 5.5), up=True)
    f.over(("head",), "band", lambda i, j, k: k in (85, 86))
    for i in range(-4, 4):
        for k in range(84, 92):
            r = math.hypot(i + .5, k + .5 - 88)
            if r < 4.1:
                f.box("head", "lamp" if r < 2.8 else "rim", (i, i + 1), (8, 13 if r < 2.8 else 14), (k, k + 1))
    f.stains("denim", "mud", 12, 1.8)
    f.stains("denim", "denim_light", 14, 2)
    f.stains("boot", "mud", 8, 1.6)
    return f


def digger():
    f = villager({"skin": "dba17d", "skin_dark": "bd8463", "line": "c8916e", "iris": "4c3524", "lash": "4a3527", "brow": "4a3a2e",
                  "hair": "5d5249", "hair_dark": "4a4038", "shirt": "c3b08d", "shirt_dark": "a8956f", "shirt_light": "d3c3a3",
                  "vest": "ea7a24", "vest_dark": "c55e14", "tape": "f2e7a6", "tape_edge": "e9d04a", "hem": "4a3a2c",
                  "cloth": "675c48", "cloth_dark": "524836", "mud": "7a5637", "mud_dark": "5e4028", "boot": "77563a",
                  "boot_dark": "5b3f29", "glove": "c69a45", "glove_dark": "9f7831", "felt": "6f4f36", "felt_dark": "553a27",
                  "felt_light": "84614a", "belt": "49352a"}, seed=14)
    f.legs("cloth", "boot", "boot_dark", "cloth_dark", top=13, w=.2)
    f.trunk("shirt", "cloth", "belt", w=.2)
    f.arms("shirt", "skin", to=37, glove="glove", w=.2)
    f.over(("hand_R",), "glove_dark", lambda i, j, k: k == 33)
    f.mirror()
    f.dye(("forearm_R", "forearm_L"), "glove_dark", lambda i, j, k: k in (34, 37), ("glove",))
    pockets(f, "cloth", "cloth_dark")
    for s in "RL":
        f.over(("thigh_" + s,), "cloth_dark", lambda i, j, k: abs(i + .5) > 8 and -3 < j < 4 and 25 <= k < 33)
    collar(f, "shirt_light", "skin")
    buttons(f, "button", (46, 50, 54, 58))
    f.on_front("hips", "steel", *((x, k) for x in range(-2, 2) for k in (41, 42, 43)), out=1)

    def vest(i, j, k):         # two bands round, two up over the shoulders, silver between yellow edges
        a, up = abs(i + .5), (k, abs(abs(i + .5) - 6))
        if j > 0 and a < 4.6 or k in (39, 66):
            return "hem"
        if 43 <= k < 47 or 50 <= k < 54:
            return "tape" if k in (44, 45, 51, 52) else "tape_edge"
        return ("tape" if up[1] < 1.1 else "tape_edge") if up[1] < 2.1 and k >= 54 else "vest"
    f.over(("hips", "spine", "chest"), vest, lambda i, j, k: k >= 39 and not (j > 0 and abs(i + .5) < 3.4 + max(0, k - 58) * .3)
           and not (k > 64 and abs(i + .5) < 5), up=True)
    f.skull("skin", jaw=5.8)
    f.eyes(sad=.5, heavy=True)
    f.nose("skin_dark", big=1)
    smile(f, up=0)
    for s in (1, -1):          # a weathered face
        f.on_front("head", "line", *((f.side(s, x), k) for x, k in ((3, 74), (4, 74), (5, 74), (4, 72), (5, 71), (5, 70), (2, 82))))
    f.hair("hair", low=73, brow=84)
    f.both("head", "hair", (8, 9), (1, 3), (73, 81))
    f.strands("hair", ("hair_dark",))
    # A felt hat, its brim curled up at the sides, its crown pinched.
    for i in range(-18, 18):
        for j in range(-16, 16):
            r = math.hypot((i + .5) / 17, (j + .5) / 14.5)
            if r < 1:
                up = round(max(0, abs(i + .5) - 11) * .45 - max(0, abs(j + .5) - 11) * .3)
                f.box("head", "felt_dark" if r > .93 else "felt", (i, i + 1), (j, j + 1), (83 + up, 85 + up))
    f.tube("head", "felt", (85, 94), (0, 0, 9.8, 9.8), (0, 0, 7.6, 8.2), power=2.6)
    f.tube("head", "felt_dark", (85, 88), (0, 0, 10.4, 10.4), power=2.6)
    f.cut("head", lambda i, j, k: k > 91 and abs(i + .5) < 1.6 + (k - 92) * .6)
    f.cut("head", lambda i, j, k: k > 89 and j > 5 and 2 < abs(i + .5) < 6)
    f.stains("felt", "felt_light", 14, 2)
    f.stains("cloth", "mud", 16, 2.6, lambda i, j, k: k < 34)
    f.stains("boot", "mud_dark", 8, 1.8)
    f.stains("vest", "mud", 8, 1.5)
    f.stains("shirt", "shirt_dark", 14, 2)
    return f


def builder():
    f = villager({"skin": "e9ad88", "skin_dark": "d28f6b", "iris": "4f3524", "lash": "5a3b26", "brow": "6a4227", "hair": "7a4b2a",
                  "hair_dark": "623a20", "hair_light": "8f5c38", "shirt": "e6dcc3", "shirt_dark": "cbbf9f", "shirt_light": "f2ebd8",
                  "apron": "b08a58", "apron_dark": "8f6c41", "apron_light": "c49f6c", "strap": "6b4630", "denim": "4e6a86",
                  "denim_dark": "3d546c", "turnup": "7d99b1", "boot": "7a4a2c", "boot_dark": "5b3520", "cap": "e2b233",
                  "cap_dark": "bd8f20", "cap_light": "efc753", "nail": "a3a7ab", "rule": "f0d24a", "rule_dark": "51431a", "pencil": "e89a2c"},
                 ("nail", "rule"), seed=15)
    f.legs("denim", "boot", "boot_dark", "turnup", top=10)
    laces(f, "boot_dark")
    f.trunk("shirt", "denim")
    f.arms("shirt", "skin", to=46, cuff="shirt_light", w=.1)
    f.mirror()
    pockets(f, "denim", "denim_dark")
    collar(f, "shirt_light", "skin")
    # The apron: a bib with its pocket, straps crossed behind, the belt, a skirt with three pouches.
    f.over(TRUNK, "apron", lambda i, j, k: j > 1 and 40 <= k < 60 and abs(i + .5) < (7.5 if k > 48 else 9.5))
    f.over(TRUNK, "strap", lambda i, j, k: k > 44 and (j > 0 and k >= 58 and 5 < abs(i + .5) < 7.2
                                                       or j <= 0 and min(abs(i + .5 - s * (k - 47) * .4) for s in (1, -1)) < 1.1), up=True)
    f.over(("hips",), "strap", lambda i, j, k: 41 <= k < 44)
    f.skirt("apron", (24, 41), (0, .6, 10.6, 8.6), (0, .4, 10.8, 8), where=lambda i, j, k: j > 0)
    for x0, x1 in ((-10, -4), (-3, 3), (4, 10)):
        for b in ("thigh_R", "thigh_L"):
            f.on_front(b, "apron_light", *((x, k) for x in range(x0, x1) for k in range(28, 36)), out=1)
            f.on_front(b, "apron_dark", *((x, k) for x in range(x0, x1) for k in (28, 35)))
    for n, x in enumerate((-9, -7, -6, -2, 1)):
        f.box("thigh_R" if x >= 0 else "thigh_L", "nail", (x, x + 1), (8, 9), (35, 38 + n % 3))
    for k in range(34, 46):
        f.box("hips" if k >= 37 else "thigh_R", "rule_dark" if k % 3 == 0 else "rule", (6, 8), (9, 10), (k, k + 1))
    f.on_front("spine", "apron_dark", *((x, k) for x in range(-5, 5) for k in (48, 54)), *((x, k) for x in (-5, 4) for k in range(48, 55)))
    f.box("chest", "pencil", (2, 3), (8, 9), (55, 58))
    f.skull("skin")
    blush(f, "skin_dark")
    f.eyes(sad=.5)
    f.nose("skin_dark")
    smile(f, wide=4)
    f.on_front("head", "teeth", *((x, 70) for x in range(-3, 3)))
    f.hair("hair", low=72, brow=81)
    f.both("head", "hair", (8, 10), (1, 4), (73, 81))
    for x, n in ((-8, 3), (-5, 2), (-2, 3), (2, 2), (5, 3)):
        f.box("head", "hair", (x, x + 3), (7, 9), (83 - n, 85))
    f.strands("hair", ("hair_dark", "hair_light"))
    # A flat cap in eight gores, its button, a short peak; a pencil behind the ear.
    def gore(i, j, k):
        return "cap_dark" if abs((math.atan2(j + .5, i + .5) * 8 / math.pi) % 2 - 1) < .13 else "cap"
    f.tube("head", "cap_dark", (83, 85), (0, 0, 10.2, 10), power=2.8)
    f.box("head", "cap_dark", (-7, 7), (8, 14), (83, 84))
    f.box("head", "cap", (-6, 6), (8, 13), (84, 85))
    f.tube("head", gore, (85, 89), (0, 0, 12, 11.6), (0, 0, 11.6, 11.2), power=2.4)
    f.tube("head", gore, (89, 92), (0, 0, 10.4, 10), (0, 0, 6.4, 6), power=2.2)
    f.box("head", "cap_light", (-1, 1), (-1, 1), (92, 93))
    for n in range(9):
        f.put("head", "rule_dark" if n == 8 else "pencil", (10, -3 + n, 78 + n // 3), (10, -3 + n, 79 + n // 3))
    f.stains("apron", "apron_dark", 16, 2)
    f.stains("shirt", "shirt_dark", 16, 2)
    f.stains("denim", "denim_dark", 8, 2)
    return f


def crafter():
    f = villager({"skin": "dda27c", "skin_dark": "c28460", "iris": "4a3020", "lash": "3c2619", "brow": "4e2e1a", "beard": "6a3b1e",
                  "beard_dark": "502a14", "beard_light": "7f4b2a", "shirt": "6f594a", "shirt_dark": "5a473a", "apron": "7c4a2a",
                  "apron_dark": "5e361d", "apron_light": "95603a", "burn": "3c2d26", "strap": "4b2f20", "cloth": "3f3833",
                  "cloth_dark": "302a26", "boot": "3b332d", "boot_dark": "2a2420", "glass": "9fc3cf", "glass_light": "d5ecf2",
                  "handle": "8a6038"}, ("glass", "glass_light"), seed=16)
    f.legs("cloth", "boot", "boot_dark", "cloth_dark", top=12, w=.5)
    laces(f, "cloth_dark", (4, 6, 8, 10))
    f.trunk("shirt", "cloth", w=.9, d=.7)
    f.arms("shirt", "skin", to=52, cuff="shirt_dark", w=.9, shoulder=.3)
    f.mirror()
    f.over(("chest",), "shirt_dark", lambda i, j, k: k == 65, up=True)
    # A thick leather apron, scorched; its straps meet on the back.
    f.over(TRUNK, "apron", lambda i, j, k: j > 0 and 40 <= k < 61 and abs(i + .5) < (8 if k > 50 else 10.5))
    f.over(TRUNK, "strap", lambda i, j, k: k > 46 and (j > 0 and k >= 59 and 5.4 < abs(i + .5) < 7.8
                                                       or j <= 0 and abs(abs(i + .5) - (k - 46) * .36) < 1.2), up=True)
    f.over(("hips",), "strap", lambda i, j, k: 41 <= k < 45)
    f.on_front("hips", "steel", *((x, k) for x in range(-3, 3) for k in (41, 42, 43, 44)), out=1)
    f.on_front("hips", "strap", (-1, 42), (0, 42), (-1, 43), (0, 43))
    f.skirt("apron", (20, 41), (0, .5, 11.6, 9.2), (0, .5, 11.6, 8.8), where=lambda i, j, k: j > -1)
    for b in ("thigh_R", "thigh_L"):
        f.ragged(b, 20, 3, ("apron",))
    for s in (1, -1):
        f.on_front("chest", "brass", *((f.side(s, x), 59) for x in (6,)), out=0)
    f.box("hips", "strap", (8, 13), (6, 10), (33, 41))             # a pouch, right
    f.box("hips", "apron_light", (8, 13), (6, 11), (38, 41))
    f.box("hips", "handle", (-11, -9), (9, 11), (26, 40))           # a hammer through the belt, left
    f.box("hips", "steel_dark", (-14, -6), (8, 12), (39, 43))
    f.box("hips", "steel", (-14, -12), (8, 12), (39, 43))
    f.skull("skin", jaw=6.2, top=89)
    f.eyes(sad=.2)
    f.nose("skin_dark", big=1)
    f.tube("head", "beard", (61, 74), (0, 5.2, 4.8, 4.2), (0, 1.4, 9.2, 7.6), power=3, where=lambda i, j, k: j > 0)
    f.both("head", "beard", (8, 9), (0, 4), (70, 78))
    f.box("head", "beard", (-5, 5), (8, 10), (71, 73))
    f.on_front("head", "mouth", *((x, 70) for x in range(-2, 2)))
    f.on_front("head", "teeth", (-1, 70), (0, 70))
    f.strands("beard", ("beard_dark", "beard_light"), long=.2)
    # Goggles pushed up on a bald head, their strap all round.
    f.over(("head",), "strap", lambda i, j, k: 84 <= k < 87)
    for cx in (4, -4):
        for i in range(cx - 4, cx + 4):
            for k in range(82, 90):
                r = math.hypot(i + .5 - cx, k + .5 - 86)
                if r < 4:
                    f.box("head", "glass_light" if r < 2.6 and (i - cx - k) % 5 == 0 else "glass" if r < 2.6 else "brass",
                          (i, i + 1), (6, 10 if r < 2.6 else 11), (k, k + 1))
    f.stains("apron", "burn", 12, 2.6)
    f.stains("apron", "apron_light", 16, 2)
    f.stains("shirt", "shirt_dark", 16, 2.2)
    return f


def merchant():
    f = villager({"skin": "bd7f55", "skin_dark": "a0683f", "iris": "3b2517", "lash": "20150f", "brow": "20150f", "hair": "241a15",
                  "robe": "70357f", "robe_dark": "57266a", "robe_light": "87479a", "gold": "e0b04a", "gold_dark": "b98a2c",
                  "tunic": "3d2a2e", "tunic_dark": "2e1f23", "sash": "dcae52", "sash_dark": "b68a38", "slipper": "8f6139",
                  "slipper_dark": "6d4626", "purse": "96683c", "purse_dark": "74502c", "cloth": "ece2cb", "cloth_dark": "cfc2a4",
                  "cloth_light": "f8f2e2", "gem": "2fae5a", "gem_light": "8ff0ae"}, ("gem", "gem_light"), seed=17)

    def trim(i, j, k):
        return "gold_dark" if (i + j + k) % 3 == 0 else "gold"
    f.legs("tunic", "tunic_dark", "slipper_dark", top=9, w=.6)
    f.cut("foot_R", lambda i, j, k: True)
    f.tube("foot_R", "slipper_dark", (0, 1), (5.75, 2.6, 4.3, 7), power=3)
    f.tube("foot_R", "slipper", (1, 4), (5.75, 2.6, 4.1, 6.8), (5.75, 1, 3.8, 4.6), power=3)
    f.box("foot_R", "slipper", (4, 7), (9, 12), (2, 4))             # its toe curls up
    f.box("foot_R", "gold", (5, 7), (11, 13), (4, 6))
    f.tube("foot_R", "skin", (4, 7), (5.75, 0, 3.2, 3.4), power=3)
    f.trunk("robe", "robe", w=1, d=1, belly=3)
    f.arms("robe", "skin", to=37, cuff=trim, w=1)
    f.mirror()
    # The robe is open ahead from the neck down over a dark tunic, gold along its edges.
    edge = (lambda i, k: 2.6 + max(0, 57 - k) * .05)
    f.dye(TRUNK, "tunic", lambda i, j, k: j > 0 and abs(i + .5) < edge(i, k), ("robe",))
    f.dye(TRUNK, trim, lambda i, j, k: j > 0 and edge(i, k) <= abs(i + .5) < edge(i, k) + 1.6, ("robe",))
    f.dye(("chest",), "skin", lambda i, j, k: j > 0 and k > 61 and abs(i + .5) < (k - 61) * .7)
    f.over(("chest",), trim, lambda i, j, k: k in (64, 65) and not (j > 1 and abs(i + .5) < 3.5), up=True)
    f.skirt(lambda i, j, k: trim if k < 14 or j > 0 and abs(i + .5) < 4.6 else "robe", (12, 37), (0, .8, 12.6, 9.6), (0, 1, 11.2, 8.8),
            slit=lambda i, j, k: j > 0 and abs(i + .5) < 2.8)
    f.over(("hips", "spine"), lambda i, j, k: "sash_dark" if (k + i // 4) % 3 == 0 else "sash", lambda i, j, k: 41 <= k < 48)
    f.box("hips", "sash", (-10, -5), (10, 12), (26, 44))           # its end hangs, fringed
    f.dye(("hips",), "sash_dark", lambda i, j, k: 10 <= j < 12 and k < 44 and (i % 2 == 0 and k < 29 or i == -8), ("sash",))
    f.ball("hips", "purse", (8.5, 11, 34), (3.6, 2.8, 4.2))
    f.box("hips", "purse_dark", (7, 10), (10, 13), (37, 39))
    f.box("hips", "purse", (6, 11), (9, 13), (39, 41))
    f.skull("skin", jaw=6, rx=8.7)
    f.eyes(sad=.4)
    f.nose("skin_dark", big=1)
    f.on_front("head", "hair", *((x, 72) for x in range(-5, 5)), (-5, 71), (4, 71), (-5, 70), (4, 70), out=1)
    f.box("head", "hair", (-2, 2), (6, 9), (64, 69))                # a pointed beard
    f.on_front("head", "hair", *((x, 68) for x in range(-4, 4)))
    f.on_front("head", "mouth", *((x, 70) for x in range(-3, 3)))
    f.on_front("head", "teeth", *((x, 70) for x in range(-2, 2)))
    f.hair("hair", low=73, brow=84)
    f.both("head", "hair", (8, 10), (1, 3), (72, 80))
    # The turban, wound: folds that run slantwise round it, a stone in the middle.
    def wound(i, j, k):
        v = (k * 1.0 + abs(i + .5) * (.55 if j > -2 else -.4) + (j * .2)) % 4
        return "cloth_dark" if v < 1 else "cloth_light" if v > 3 else "cloth"
    f.tube("head", wound, (82, 87), (0, -.4, 10.6, 10.4), (0, -.6, 12.2, 11.8), power=2.4)
    f.ball("head", wound, (0, -.6, 88), (12.2, 11.8, 8.5), power=2.2, where=lambda i, j, k: k >= 87)
    f.on_front("head", "gold", *((x, k) for x in range(-2, 2) for k in range(86, 92)), out=1)
    f.on_front("head", "gem", *((x, k) for x in (-1, 0) for k in range(87, 91)), out=1)
    f.on_front("head", "gem_light", (-1, 90))
    f.stains("robe", "robe_dark", 22, 2.4)
    f.stains("robe", "robe_light", 18, 2.2)
    return f


def mayor():
    f = villager({"skin": "e7ae91", "skin_dark": "d08c72", "iris": "55463c", "lash": "6b6661", "brow": "b7b4b0", "hair": "bdbab6",
                  "hair_dark": "9b9894", "hair_light": "d8d6d2", "coat": "2c5591", "coat_dark": "214377", "coat_light": "3b69aa",
                  "gold": "e2b84c", "sash": "c22f2a", "sash_dark": "9d211f", "shirt": "f1efe8", "shirt_dark": "d4d1c7", "tie": "25262b",
                  "cloth": "43444a", "cloth_dark": "34353a", "boot": "26262a", "boot_dark": "18181b", "boot_light": "4a4a50",
                  "felt": "2a2a2e", "felt_dark": "1d1d20", "felt_light": "3c3c42"}, ("gold",), seed=18)
    f.legs("cloth", "boot", "boot_dark", top=7, w=.3)
    f.on_front("foot_R", "boot_light", (5, 3), (6, 3), (5, 2))
    f.trunk("coat", "cloth", w=.5, d=.6, belly=2.4)
    f.arms("coat", "skin", to=38, cuff="coat_dark", w=.4)
    f.tube("forearm_R", "shirt", (35, 38), (13.5, 0, 3.6, 3.8))
    f.over(("forearm_R",), "gold", lambda i, j, k: k == 40)
    f.mirror()
    f.dye(("thigh_R", "thigh_L", "shin_R", "shin_L"), "cloth_dark", lambda i, j, k: j > 2 and i in (5, -6))      # a crease
    # Shirt front and tie between the lapels, the coat's points over the hips, its tails behind.
    vee = (lambda i, k: (k - 55) * .5)
    f.dye(TRUNK, "shirt", lambda i, j, k: j > 0 and k > 55 and abs(i + .5) < vee(i, k))
    f.over(("chest",), "coat_light", lambda i, j, k: j > 0 and k > 54 and vee(i, k) <= abs(i + .5) < vee(i, k) + 2.6)
    f.over(("chest",), "gold", lambda i, j, k: j > 0 and k > 54 and vee(i, k) + 2.6 <= abs(i + .5) < vee(i, k) + 3.4)
    f.on_front("chest", "tie", *((x, k) for x in (-1, 0) for k in range(57, 65)), (-2, 63), (1, 63), (-2, 64), (1, 64), out=1)
    f.over(("chest",), "shirt", lambda i, j, k: k in (64, 65) and abs(i + .5) < 6.4, up=True)
    f.over(("hips",), "coat", lambda i, j, k: k >= 41 - (3 if j < 2 else 0) and (j < 4 or abs(i + .5) < (k - 37) * 1.4))
    f.skirt("coat", (16, 38), (0, -.6, 9.8, 8), (0, -.6, 10.8, 8.4), where=lambda i, j, k: j < 2 - max(0, 37 - k) * .3,
            slit=lambda i, j, k: j < 0 and i in (-1, 0) and k < 32)
    f.dye(("thigh_R", "thigh_L"), "gold", lambda i, j, k: k == 16 or j >= 1 - max(0, 37 - k) * .3, ("coat",))
    for k in (46, 50, 54):
        f.on_front("spine", "gold", (-4, k), (3, k), out=1)
    # The sash from his right shoulder to the left hip, and round the back; a medal.
    f.over(TRUNK, lambda i, j, k: "gold" if abs(abs(k - 54 - (i + .5) * 1.05) - 3.6) < .7 else "sash",
           lambda i, j, k: k > 40 and abs(k - 54 - (i + .5) * 1.05) < 4.2, up=True)
    f.box("chest", "sash", (-8, -6), (9, 10), (57, 60))
    f.box("chest", "shirt", (-7, -6), (9, 10), (57, 60))
    f.box("chest", "gold", (-9, -5), (9, 10), (53, 57))
    f.skull("skin", jaw=6, rx=8.6)
    blush(f, "skin_dark")
    f.eyes(sad=.4, heavy=True)
    f.nose("skin_dark", big=1)
    f.box("head", "hair", (-5, 5), (8, 10), (71, 73))
    f.both("head", "hair_light", (5, 8), (8, 9), (72, 74))
    f.on_front("head", "mouth", *((x, 69) for x in range(-2, 2)))
    f.hair("hair", low=72, brow=84)
    f.both("head", "hair", (8, 11), (0, 4), (73, 81))
    f.strands("hair", ("hair_dark", "hair_light"))
    # A bowler with a red band.
    f.tube("head", "felt", (83, 84), (0, 0, 13.4, 13.6), power=2.2)
    f.over(("head",), "felt_dark", lambda i, j, k: k == 83 and math.hypot(i + .5, j + .5) > 12)
    f.tube("head", "sash", (84, 87), (0, 0, 10.4, 10.2), power=2.4)
    f.tube("head", "felt", (87, 91), (0, 0, 10.2, 10), power=2.3)
    f.ball("head", "felt", (0, 0, 90), (10.2, 10, 6.4), power=2.2, where=lambda i, j, k: k >= 91)
    f.stains("felt", "felt_light", 10, 1.8)
    f.stains("coat", "coat_dark", 18, 2.2)
    return f


def curator():
    f = villager({"skin": "e8b598", "skin_dark": "cf957a", "line": "d8a085", "iris": "6f6252", "lash": "8a6f5f", "brow": "c4c3c1",
                  "hair": "c3c4c6", "hair_dark": "a3a5a8", "hair_light": "dddee0", "vest": "6e2531", "vest_dark": "561a25",
                  "vest_light": "843542", "shirt": "ebe4d3", "shirt_dark": "d0c7b2", "shirt_light": "f7f2e6", "tie": "2b2728",
                  "cloth": "48443f", "cloth_dark": "393531", "boot": "272425", "boot_dark": "181617", "gold": "dcae4a", "rim": "5a3f24"},
                 ("gold", "rim"), seed=19)
    f.legs("cloth", "boot", "boot_dark", top=7, w=-.2)
    f.trunk("shirt", "cloth", "cloth_dark", w=-.2)
    f.arms("shirt", "skin", to=37, cuff="shirt_light", w=-.1)
    f.mirror()
    pockets(f, "cloth", "cloth_dark")
    f.dye(("thigh_R", "thigh_L", "shin_R", "shin_L"), "cloth_dark", lambda i, j, k: j > 2 and i in (5, -6))
    vee = (lambda k: (k - 54) * .46)
    f.over(TRUNK, "vest", lambda i, j, k: k >= 42 - (j > 2 and 2 < abs(i + .5) < 6) * 2 and not (j > 0 and k > 54 and abs(i + .5) < vee(k))
           and not (k > 64 and abs(i + .5) < 5) and abs(i + .5) < 12, up=True)
    f.dye(TRUNK, "vest_light", lambda i, j, k: j > 0 and k > 53 and vee(k) <= abs(i + .5) < vee(k) + 2.4, ("vest",))
    f.dye(TRUNK, "vest_dark", lambda i, j, k: j < 0 and i in (-1, 0) or j > 0 and i == 0 and k < 54, ("vest",))
    buttons(f, "gold", (44, 47, 50, 53), x=-2)
    f.on_front("spine", "vest_dark", *((f.side(s, x), 49) for s in (1, -1) for x in (5, 6, 7, 8)))
    for n in range(8):       # the watch's chain, hanging from a button to his pocket
        f.on_front("spine", "gold", (-3 - n, 47 - round(2.4 * math.sin(n * .45))), out=0)
    f.over(TRUNK, "vest_dark", lambda i, j, k: j < -2 and k in (46, 47) and abs(i + .5) < 7)
    f.on_front("spine", "gold", *((x, k) for x in (-1, 0) for k in (46, 47)), out=1, back=True)
    f.over(("chest",), "shirt_light", lambda i, j, k: k in (64, 65, 66) and abs(i + .5) < 6.4, up=True)
    for s in (1, -1):
        f.box("chest", "tie", (1, 5) if s > 0 else (-5, -1), (6, 8), (62, 66))
    f.box("chest", "vest_dark", (-1, 1), (6, 9), (63, 65))
    f.skull("skin", jaw=5)
    f.eyes(sad=.6)
    f.nose("skin_dark", big=1)
    smile(f)
    for s in (1, -1):        # round glasses, lines of age
        f.on_front("head", "rim", *((f.side(s, x), k) for x in range(1, 8) for k in (74, 80)), *((f.side(s, x), k) for x in (1, 7) for k in range(74, 81)), out=1)
        f.both("head", "rim", (8, 9), (1, 9), (78, 79))
        f.on_front("head", "line", *((f.side(s, x), k) for x, k in ((4, 73), (5, 72), (5, 71), (3, 84), (4, 84))))
    f.on_front("head", "rim", (-1, 78), (0, 78), out=1)
    f.hair("hair", low=71, brow=85)
    for base, step, n in (((-5, 4, 87), (.8, .5, .3), 6), ((0, 5, 88), (.9, .3, .1), 6), ((4, 4, 88), (.8, .1, -.3), 5), ((-8, 1, 84), (-.3, .5, .3), 4)):
        f.tuft("hair", base, step, n, 4)
    f.both("head", "hair", (8, 10), (0, 3), (74, 83))
    f.strands("hair", ("hair_dark", "hair_light"))
    f.stains("shirt", "shirt_dark", 18, 2.2)
    f.stains("vest", "vest_dark", 10, 2)
    return f


def inspector():
    f = villager({"skin": "e3aa87", "skin_dark": "c98b69", "iris": "4a3426", "lash": "2a1f18", "brow": "2e211a", "hair": "35271f",
                  "hair_dark": "271c16", "coat": "2c4160", "coat_dark": "213250", "coat_light": "3b5376", "shirt": "e9e6dd", "tie": "1e1e24",
                  "gold": "dcb04c", "gold_dark": "b58a30", "belt": "4a3325", "cloth": "33312f", "boot": "2b2622", "boot_dark": "1c1916",
                  "boot_light": "453d36", "felt": "25252a", "felt_dark": "18181b", "felt_light": "3a3a42", "book": "7d2323",
                  "book_dark": "5c1717", "page": "e9dfc2"}, ("gold", "gold_dark"), seed=20)
    f.legs("cloth", "boot", "boot_dark", "cloth", top=18)
    f.over(("shin_R",), "boot_light", lambda i, j, k: k == 17)
    f.trunk("coat", "coat", w=.3, d=.5)
    f.arms("coat", "skin", to=37, cuff="coat_light", w=.2)
    f.tube("forearm_R", "shirt", (35, 37), (13.4, 0, 3.4, 3.6))
    f.mirror()
    f.over(("forearm_R", "forearm_L"), "gold", lambda i, j, k: k == 38 and abs(i + .5) > 14 and j in (-1, 2))
    f.skirt("coat", (17, 38), (0, 0, 12, 9), (0, 0, 10.6, 7.6), slit=lambda i, j, k: j < 0 and i in (-1, 0) and k < 33)
    f.dye(("thigh_R", "thigh_L"), "coat_dark", lambda i, j, k: i in (0, -1) and j > 0 or k == 17, ("coat",))
    # Double-breasted, wide lapels, the belt with its brass buckle.
    vee = (lambda k: (k - 57) * .5)
    f.dye(("chest",), "shirt", lambda i, j, k: j > 0 and k > 57 and abs(i + .5) < vee(k))
    f.on_front("chest", "tie", *((x, k) for x in (-1, 0) for k in range(58, 65)), out=0)
    f.over(("chest",), "coat_light", lambda i, j, k: j > 0 and k > 55 and vee(k) <= abs(i + .5) < vee(k) + 4 - max(0, 59 - k) * .8)
    f.over(("chest",), "coat_light", lambda i, j, k: k in (63, 64, 65, 66) and abs(i + .5) < 7.4 and (j < 2 or abs(i + .5) > 4), up=True)
    f.dye(TRUNK, "coat_dark", lambda i, j, k: j > 0 and i == 1 and k < 56 or j < 0 and i in (-1, 0), ("coat",))
    for k, b in ((39, "hips"), (48, "spine"), (52, "spine"), (56, "chest")):
        f.on_front(b, "gold", *((f.side(s, x), z) for s in (1, -1) for x in (3, 4) for z in (k, k + 1)), out=1)
    f.over(("hips",), "belt", lambda i, j, k: 41 <= k < 44)
    f.on_front("hips", "gold", *((x, k) for x in range(-3, 3) for k in (41, 42, 43)), out=1)
    f.on_front("hips", "belt", (-1, 42), (0, 42))
    f.box("chest", "gold", (-9, -5), (7, 9), (58, 62))               # the badge
    f.box("chest", "gold_dark", (-8, -6), (8, 10), (59, 61))
    f.box("chest", "gold", (-8, -6), (7, 9), (57, 63))
    f.box("hips", "book", (-12, -5), (7, 11), (30, 40))              # the ledger at his belt
    f.box("hips", "page", (-6, -5), (8, 10), (31, 39))
    f.box("hips", "book_dark", (-9, -8), (7, 12), (30, 41))
    f.box("hips", "gold", (-9, -8), (11, 12), (34, 36))
    f.over(("upper_arm_R", "upper_arm_L"), "coat_dark", lambda i, j, k: k > 63, up=True)
    f.skull("skin", jaw=5.6)
    f.eyes(sad=-1.2)
    f.nose("skin_dark", big=1)
    f.box("head", "hair", (-4, 4), (8, 10), (71, 73))
    f.both("head", "hair", (4, 7), (8, 9), (72, 74))
    f.on_front("head", "mouth", *((x, 69) for x in range(-2, 2)))
    f.hair("hair", low=72, brow=84)
    f.both("head", "hair", (8, 9), (0, 3), (73, 81))
    f.strands("hair", ("hair_dark",))
    f.tube("head", "felt", (83, 84), (0, 0, 13.6, 13), power=2.2)
    f.both("head", "felt", (11, 14), (-6, 6), (84, 85))
    f.tube("head", "gold", (84, 87), (0, 0, 10.2, 10), power=2.4)
    f.tube("head", "felt", (87, 100), (0, 0, 9.4, 9.2), (0, 0, 10.4, 10.2), power=2.4)
    f.dye(("head",), "felt_light", lambda i, j, k: k > 86 and i in (-6, -5) and j > 0, ("felt",))
    f.dye(("head",), "felt_dark", lambda i, j, k: k == 99, ("felt",))
    f.stains("coat", "coat_dark", 20, 2.4)
    f.stains("boot", "boot_light", 6, 1.5)
    return f


def mail(i, j, k):
    """Rings."""
    return "ring_dark" if (i + j + k) % 2 else "ring"


def guard():
    f = villager({"skin": "dda17c", "skin_dark": "c08260", "iris": "4a3424", "lash": "3a291e", "brow": "4a3020", "iron": "9aa0a6",
                  "iron_dark": "747a81", "iron_light": "bfc5ca", "ring": "7d838a", "ring_dark": "575c63", "red": "b92f25",
                  "red_dark": "93201b", "gold": "e2b350", "leather": "6b4128", "leather_dark": "4f2e1b", "plume": "c3261f",
                  "plume_dark": "951914", "cloth": "4a3a2c"}, ("gold",), seed=21)
    f.legs(mail, "iron", "iron_dark", top=8, w=.2)
    f.mirror()
    # Greaves with a round knee, plates on the feet.
    for s in "RL":
        f.over(("shin_" + s,), "iron", lambda i, j, k: 7 <= k < 18 and j > -3)
        f.over(("shin_" + s, "thigh_" + s), "leather", lambda i, j, k: k in (10, 15) and j <= -3)
        x = 5.75 if s == "R" else -5.75
        f.ball("shin_" + s, "iron_light", (x, 2, 20.5), (4.9, 4.6, 4.2))
        f.dye(("foot_" + s,), "iron_dark", lambda i, j, k: k == 3 and j in (4, 6, 8) or j in (5, 7), ("iron",))
    f.trunk("iron", mail, w=.2, d=.6)
    # A skirt of mail, side plates over it.
    f.skirt(mail, (25, 40), (0, 0, 11.2, 8.4), (0, 0, 10.6, 7.8), slit=lambda i, j, k: i in (-1, 0) and k < 29)
    for s, b in ((1, "thigh_R"), (-1, "thigh_L")):
        for n in range(4):
            z = 37 - 3 * n
            f.box(b, "iron_light" if n % 2 else "iron", (10, 13) if s > 0 else (-13, -10), (-5, 6), (z - 3, z))
            f.dye((b,), "iron_dark", lambda i, j, k: k == z - 3 and abs(i + .5) > 10, ("iron", "iron_light"))
    # The red tabard ahead and behind, gold at its edge, the arch of a portal on both sides.
    def tabard(i, j, k):
        return "gold" if abs(i + .5) > 6.4 or k in (64, 23) else "red"
    arch = {(x, z) for x in range(-4, 4) for z in range(50, 62) if (3.9 >= math.hypot(x + .5, (z - 57.5) * .95) > 2.2 and z > 56)
            or (z <= 56 and 2 <= abs(x + .5) < 4)} | {(x, 50) for x in (-5, 4)}
    f.over(("chest", "spine", "hips"), tabard, lambda i, j, k: abs(i + .5) < 7.4 and k < 65 and abs(j) > 2)
    for back in (False, True):
        for b in ("chest", "spine"):
            f.on_front(b, "gold", *((x, z) for x, z in arch if (z >= 55) == (b == "chest") and not (z > 56 and z % 3 == 0 and abs(x + .5) > 3)), back=back)
        for b, way in (("thigh_R", 1), ("thigh_L", -1)):
            f.on_front(b, tabard, *((x, z) for x in (range(0, 8) if way > 0 else range(-8, 0)) for z in range(23, 37)), out=1, back=back)
    f.box("thigh_R", tabard, (0, 8), (8, 10), (23, 37))
    f.box("thigh_L", tabard, (-8, 0), (8, 10), (23, 37))
    f.over(("hips", "spine"), "leather", lambda i, j, k: 41 <= k < 45)
    f.on_front("hips", "iron_light", *((x, k) for x in range(-3, 3) for k in (41, 42, 43)), out=1)
    f.box("hips", "leather", (-5, -3), (9, 11), (33, 43))
    f.over(("chest",), mail, lambda i, j, k: k >= 62 and abs(i + .5) < 9, up=True)
    # Arms: mail, plates, leather gauntlets, a great pauldron with a raised edge.
    f.arms(mail, "leather", to=36, glove="leather", w=.4, shoulder=.6)
    f.over(("upper_arm_R", "forearm_R"), "iron", lambda i, j, k: 44 <= k < 52 and i > 13)
    f.over(("upper_arm_R",), "leather_dark", lambda i, j, k: k == 52)
    f.ball("upper_arm_R", "iron", (13.2, 0, 60), (6, 6.2, 6.8), where=lambda i, j, k: k >= 55)
    f.over(("upper_arm_R",), "iron_dark", lambda i, j, k: k == 55)
    f.tube("upper_arm_R", "iron", (52, 55), (14, 0, 5, 5.4), power=2.6)
    f.box("upper_arm_R", "iron_light", (8, 9), (-4, 5), (63, 70))
    for b in ("upper_arm", "forearm", "hand"):
        f.bones[b + "_L"] = {(-1 - i, j, k): c for (i, j, k), c in f.bones[b + "_R"].items()}
    f.skull("skin", jaw=6, ears=False)
    f.eyes(sad=-.8)
    f.nose("skin_dark", big=1)
    smile(f, up=0)
    # A helmet open over the face: cheek plates, a ridge, a red plume from front to back.
    face = (lambda i, j, k: j > 3 and k < 82 and abs(i + .5) < (7.4 if k > 74 else 6.4))
    f.tube("head", "iron", (69, 84), (0, -.4, 10.2, 10), power=3.2, where=lambda i, j, k: not face(i, j, k) and not (j > 3 and k < 70)
           and (i, j, k) not in f.bones["head"])
    f.ball("head", "iron", (0, -.4, 83), (10.2, 10, 9.5), power=2.5, where=lambda i, j, k: k >= 84)
    f.over(("head",), "iron_light", lambda i, j, k: k >= 82 and (i in (-1, 0)) and j > 0 or k in (82, 83) and j > 2)
    f.over(("head",), "iron_dark", lambda i, j, k: k == 69 and j < 4)
    f.box("head", "iron_light", (-1, 1), (9, 10), (79, 84))
    for j in range(-11, 5):
        h = round(7 - abs(j + 2) * .35)
        f.box("head", lambda i, j, k: "plume_dark" if (j + k) % 3 == 0 else "plume", (-1, 1), (j, j + 1), (91 - max(0, -j - 6), 92 + h))
        f.box("head", "plume", (-2, 2), (j, j + 1), (94 - max(0, -j - 6), 91 + h))
    f.stains("iron", "iron_light", 24, 1.8)
    f.stains("iron", "iron_dark", 16, 1.5)
    f.stains("red", "red_dark", 12, 2)
    f.stains("leather", "leather_dark", 10, 1.6)
    return f


def archer():
    f = villager({"skin": "ecb48f", "skin_dark": "d4946f", "lip": "c9695a", "iris": "4f7a4a", "lash": "5a2f1a", "brow": "9a4a22",
                  "hair": "a9481c", "hair_dark": "8a3613", "hair_light": "c25e2c", "hood": "4c7a3a", "hood_dark": "3a602c",
                  "hood_light": "5f9049", "leather": "7a4b2c", "leather_dark": "5c361e", "leather_light": "93603c", "shirt": "6b5a3f",
                  "cloth": "355a34", "cloth_dark": "284628", "boot": "81502f", "boot_dark": "613a20", "fletch": "e6dcc4",
                  "shaft": "a47b4a", "lace": "c9a878"}, seed=22)
    f.legs("cloth", "boot", "boot_dark", top=15, w=-.4, toe=-1)
    f.tube("shin_R", "leather_dark", (14, 18), (5.75, 0, 4.6, 4.9), power=3.2)
    f.trunk("leather", "cloth", w=-1, waist=1, d=-.2)
    f.arms("shirt", "skin", to=54, cuff="leather_dark", w=-.5)
    f.tube("forearm_R", "leather", (34, 46), (13.25, 0, 3, 3.3), (13.25, 0, 3.6, 3.8))     # bracers, laced
    f.dye(("forearm_R",), "leather_dark", lambda i, j, k: k in (34, 45) or i > 13 and k % 3 == 0 and abs(j) < 2, ("leather",))
    f.tube("hand_R", "leather", (30, 34), (13.4, .2, 2.5, 3.4), power=3.5)
    f.ball("upper_arm_R", "leather", (13, 0, 61), (4.6, 4.9, 4.6), where=lambda i, j, k: k > 57)
    f.mirror()
    f.over(("hips",), "leather", lambda i, j, k: k >= 38)
    f.skirt("leather", (33, 39), (0, 0, 10.4, 7.4), (0, 0, 9.4, 6.8), slit=lambda i, j, k: i in (-1, 0) and k < 37)
    f.dye(TRUNK, "leather_dark", lambda i, j, k: abs(i + .5) in (5.5,), ("leather",))        # its seams
    for back in (False, True):       # laced, ahead and behind
        for k in range(47, 60, 2):
            f.on_front("chest" if k >= 55 else "spine", "lace", *((x, k) for x in (-2, 1)), (-1, k + 1), (0, k + 1), back=back)
    f.over(("hips", "spine"), "leather_dark", lambda i, j, k: 43 <= k < 46)
    f.on_front("hips", "steel", *((x, k) for x in range(-2, 2) for k in (43,)), out=1)
    f.on_front("spine", "steel", *((x, k) for x in range(-2, 2) for k in (44, 45)), out=1)
    f.box("hips", "leather_dark", (8, 13), (1, 6), (33, 42))              # a pouch
    f.box("hips", "leather_light", (8, 13), (1, 7), (39, 42))
    # The quiver on her back, over the right shoulder, its strap across.
    f.over(TRUNK, "leather_dark", lambda i, j, k: abs(k - 54 - (i + .5) * 1.1) < 1.8 and k > 44, up=True)
    f.box("chest", "steel", (2, 5), (7, 9), (56, 59))
    for n in range(24):
        x = -5 + n * .6
        f.tube("chest", "leather_dark" if n in (0, 1, 21, 22, 23) else "leather", (46 + n, 47 + n), (x, -11, 3.2, 3.2), power=2.4)
    for n, (dx, dy) in enumerate(((-2, -1), (0, 1), (1, -1), (2, 1), (-1, 1), (0, -2))):
        x, top = 9.6 + dx, 76 + n % 3
        f.box("chest", "shaft", (round(x), round(x) + 1), (-11 + dy, -10 + dy), (69, top))
        for k in range(top - 5, top + 1):
            f.box("chest", "fletch", (round(x) - 1, round(x) + 2), (-11 + dy, -10 + dy), (k, k + 1))
    f.skull("skin", jaw=4.6, rx=8.2, ears=False)
    f.eyes(sad=.2, thick=1)
    f.on_front("head", "lash", *((f.side(s, 7), 78) for s in (1, -1)))
    f.nose("skin_dark")
    f.on_front("head", "lip", *((x, 70) for x in range(-2, 2)), (-1, 69), (0, 69))
    for s in (1, -1):           # red hair out of the hood, parted
        for x in range(0, 9):
            f.on_front("head", "hair", *((f.side(s, x), k) for k in range(round(84 - x * x * .1) if x < 7 else 64, 88)), out=1)
        f.both("head", "hair", (7, 9), (5, 9), (63, 80))
    f.strands("hair", ("hair_dark", "hair_light"), long=.2)
    # The hood, its point behind, and its cape on the shoulders.
    f.tube("head", "hood", (66, 88), (0, -1.6, 10, 9.4), (0, -1.6, 10.4, 10), power=2.8,
           where=lambda i, j, k: not (j > 1 and abs(i + .5) < 8.4) and (i, j, k) not in f.bones["head"])
    f.ball("head", "hood", (0, -1.6, 86), (10.4, 10.6, 8), power=2.5, where=lambda i, j, k: k >= 86 and (i, j, k) not in f.bones["head"])
    f.both("head", "hood_light", (8, 11), (6, 10), (67, 87))
    f.tube("head", "hood_light", (86, 89), (0, 6, 10.4, 4.6), (0, 5, 8, 5), power=2.6)
    f.tuft("hood", (0, -9, 88), (0, -1, -.45), 8, 8, curl=0)
    f.tube("chest", "hood", (60, 68), (0, -.4, 11.8, 9), (0, -.6, 7.4, 7), power=2.5, where=lambda i, j, k: not (k < 63 and abs(i + .5) > 10.5))
    f.ragged("chest", 60, 3, ("hood",))
    f.box("chest", "brass", (-2, 2), (7, 9), (64, 66))
    f.stains("hood", "hood_dark", 22, 2.4)
    f.stains("hood", "hood_light", 16, 2)
    f.stains("leather", "leather_light", 14, 1.8)
    f.stains("cloth", "cloth_dark", 12, 2)
    return f


def entry(make, model, **more):
    return dict({"make": make, "model": "mods/villagers/" + model, "keep": TOOLS}, **more)


VILLAGE = {"farmer": entry(farmer, "human")}
VILLAGE.update((make.__name__, entry(make, make.__name__)) for make in (
    woodcutter, miner, digger, builder, crafter, merchant, mayor, curator, inspector, guard, archer))
