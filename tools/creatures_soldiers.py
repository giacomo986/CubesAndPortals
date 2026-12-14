"""The soldiers and the builder of the front and the assault in cubes (creature_cubes.py), after the sheet soldiers."""
import math

from creature_cubes import TRUNK, Body
from creatures_undead import ASSAULT
from creatures_village import collar, laces, smile


def pouch(f, bone, colour, flap, x, y, z):
    """A pouch and its flap; y is where it lies, ahead (positive) or behind."""
    f.box(bone, colour, x, y, z)
    f.box(bone, flap, x, (y[0], y[1] + 1) if y[0] > 0 else (y[0] - 1, y[1]), (z[1] - 2, z[1]))


def soldier(team):
    def make():
        red = {"team": "b3302a", "team_dark": "86201d", "team_light": "d04a3c"}
        blue = {"team": "2c5cae", "team_dark": "1e4384", "team_light": "447bd0"}
        f = Body({**(red if team == "red" else blue), "cloth": "8b8360", "cloth_dark": "6f6949", "cloth_light": "a39b78",
                  "web": "575138", "web_dark": "423d2a", "boot": "4a3a2c", "boot_dark": "33281f", "lace": "8d7b60", "pad": "3a3b38",
                  "pad_light": "535550", "glove": "35342f", "skin": "d9a07b", "skin_dark": "bd8361", "white": "f2ede4", "iris": "4b3a2c",
                  "pupil": "1b1411", "glint": "ffffff", "lash": "3c2a20", "brow": "4e3626", "hair": "4b3424", "mouth": "8c5143",
                  "steel": "8c9194", "glass": "34505c", "glass_light": "86b4c4", "bed": "6d6a4d", "bed_dark": "545139"},
                 ("white", "pupil", "glint", "iris", "glass", "glass_light"), seed=41 if team == "red" else 42)
        f.legs("cloth", "boot", "boot_dark", "cloth_dark", top=12, w=.2)
        laces(f, "lace", (4, 6, 8, 10))
        f.trunk("cloth", "cloth", w=.2, d=.2)
        f.arms("cloth", "skin", to=36, glove="glove", w=.2)
        f.mirror()
        f.stains("cloth", "cloth_dark", 46, 2.4)          # its camouflage
        f.stains("cloth", "cloth_light", 34, 2.4)
        for s in "RL":
            way = 1 if s == "R" else -1
            f.ball("shin_" + s, "pad", (5.75 * way, 2.6, 20.6), (4.2, 3.6, 4), power=3)
            f.over(("shin_" + s,), "pad_light", lambda i, j, k: k == 21 and j > 4 and 4 < abs(i + .5) < 8)
            f.over(("shin_" + s,), "web_dark", lambda i, j, k: k == 18 and j < 3)
            f.ball("forearm_" + s, "pad", (13.4 * way, -2, 47), (3.8, 3.4, 3.4), power=3)
            # An armband in the team's colour, a pocket on the thigh.
            f.over(("upper_arm_" + s,), "team", lambda i, j, k: 52 <= k < 56)
            f.over(("thigh_" + s,), "cloth_dark", lambda i, j, k: abs(i + .5) > 8 and -3 < j < 4 and 25 <= k < 33)
            f.over(("thigh_" + s,), "cloth_light", lambda i, j, k: abs(i + .5) > 9 and -3 < j < 4 and k == 32)
        # The vest, in the team's colour all round, its collar, seams and side straps.
        f.over(TRUNK, "team", lambda i, j, k: 44 <= k and not (k > 64 and abs(i + .5) < 5) and not (j > 0 and k > 61 and abs(i + .5) < 4), up=True)
        f.over(("chest",), "team_dark", lambda i, j, k: k in (63, 64, 65) and abs(i + .5) < 8 and (j < 2 or abs(i + .5) > 3.4), up=True)
        f.dye(TRUNK, "team_dark", lambda i, j, k: k in (44, 55) or i in (-8, 7) and j != 0 and k < 62 or j > 0 and i == 0, ("team",))
        f.over(("hips",), "web", lambda i, j, k: 40 <= k < 44)
        f.on_front("hips", "steel", *((x, k) for x in range(-2, 2) for k in (41, 42)), out=1)
        for x in ((-8, -4), (-3, 2), (4, 8)):           # three magazines ahead, a radio, a medic's kit and a flask
            pouch(f, "spine", "web", "web_dark", x, (7, 10), (45, 53))
        f.box("chest", "pad", (4, 8), (8, 10), (56, 62))
        f.box("chest", "pad_light", (4, 8), (10, 11), (57, 59))
        f.box("chest", "pad", (7, 8), (8, 9), (62, 70))
        pouch(f, "hips", "web", "web_dark", (9, 13), (-3, 3), (33, 41))
        pouch(f, "hips", "web", "web_dark", (-13, -9), (-3, 3), (33, 41))
        # A pack behind: two straps with buckles, a bedroll under it.
        f.box("chest", "web", (-7, 7), (-13, -7), (54, 66))
        f.box("spine", "web", (-7, 7), (-13, -7), (48, 54))
        f.box("chest", "web_dark", (-7, 7), (-14, -7), (62, 66))
        for x in (-5, 3):
            f.box("chest", "web_dark", (x, x + 2), (-14, -13), (54, 66))
            f.box("chest", "steel", (x, x + 2), (-15, -14), (58, 60))
            f.over(("chest",), "web_dark", lambda i, j, k: j > 0 and x <= i < x + 2 and k > 60 and False)
        for i in range(-9, 9):
            for j in range(-13, -6):
                for k in range(42, 49):
                    r = math.hypot(j + 9.5, k + .5 - 45.5)
                    if r < 3.4:
                        f.put("spine", ("bed_dark" if r < 1.2 or 2 < r < 2.7 else "bed") if i in (-9, 8) else "web_dark" if i in (-6, 5) else "bed", (i, j, k))
        f.rounded({"web"}, 3)
        f.skull("skin", jaw=5.8)
        f.eyes(sad=-.8)
        f.nose("skin_dark", big=1)
        smile(f, up=0)
        f.hair("hair", low=73, brow=86)
        f.both("head", "web_dark", (8, 9), (1, 3), (68, 84))        # the helmet's strap, under the chin
        f.on_front("head", "web_dark", *((x, 67) for x in range(-5, 5)), out=1)
        # The helmet: covered in the team's colour, a net of straps, goggles pushed up on it.
        f.tube("head", "team_dark", (81, 83), (0, 0, 11, 11), power=2.6)
        f.tube("head", "team_dark", (80, 82), (0, -1.6, 11, 9.4), power=2.6, where=lambda i, j, k: j < 1 and (i, j, k) not in f.bones["head"])
        f.tube("head", "team", (83, 88), (0, 0, 10.8, 10.8), (0, 0, 10.2, 10.2), power=2.6)
        f.ball("head", "team", (0, 0, 87), (10.2, 10.2, 6.8), power=2.4, where=lambda i, j, k: k >= 88)
        f.dye(("head",), "team_dark", lambda i, j, k: k > 83 and (i in (-1, 0) or j in (-1, 0)), ("team",))
        f.over(("head",), "web_dark", lambda i, j, k: k == 84)
        for cx in (-4, 4):
            f.box("head", "pad", (cx - 4, cx + 4), (8, 12), (84, 90))
            f.box("head", "glass", (cx - 3, cx + 3), (11, 13), (85, 89))
            f.box("head", "glass_light", (cx - 2, cx), (12, 13), (87, 88))
        f.rounded({"pad"}, 3)
        f.stains("team", "team_light", 20, 1.8)
        f.stains("team", "team_dark", 14, 1.5)
        f.stains("boot", "boot_dark", 10, 1.5)
        return f
    return make


def front_builder():
    f = Body({"denim": "41618c", "denim_dark": "314c70", "denim_light": "5879a6", "vest": "ee7f22", "vest_dark": "c4600f", "tape": "f3ecb8",
              "tape_edge": "d8dadc", "shirt": "c9ccc9", "shirt_dark": "a9adab", "skin": "c98d66", "skin_dark": "ab724d", "beard": "3d2a20",
              "beard_dark": "2d1f17", "beard_light": "523a2c", "white": "f2ede4", "iris": "4b3324", "pupil": "1b1411", "glint": "ffffff", "lash": "2d1f17",
              "brow": "35241b", "mouth": "8c5143", "teeth": "f1ead8", "hat": "f0bf2a", "hat_dark": "c79617", "hat_light": "fadb62", "leather": "7b4e2d",
              "leather_dark": "5a3820", "glove": "b98a4a", "glove_dark": "94692f", "boot": "6f4a2c", "boot_dark": "4b311d", "steel": "9ca2a6",
              "steel_dark": "62686c", "paper": "dfe8f2", "paper_blue": "5a86c0", "muff": "c5352a", "pad": "3a3b3a", "handle": "a9743c", "rule": "f0d24a"},
             ("white", "pupil", "glint", "iris", "tape", "paper"), seed=43)
    f.legs("denim", "boot", "boot_dark", "denim_light", top=10, w=.4)
    laces(f, "boot_dark", (4, 6, 8))
    f.trunk("shirt", "denim", w=.6, d=.6, belly=1)
    f.arms("shirt", "skin", to=46, cuff="shirt_dark", glove="glove", w=.6)
    f.mirror()
    for s in "RL":
        way = 1 if s == "R" else -1
        f.ball("shin_" + s, "pad", (5.75 * way, 2.8, 20.6), (4.4, 3.8, 4), power=3)
        f.over(("shin_" + s,), "pad", lambda i, j, k: k == 18 and j < 3)
        f.over(("thigh_" + s,), "denim_dark", lambda i, j, k: abs(i + .5) > 8 and -3 < j < 4 and 25 <= k < 33)
        f.dye(("forearm_" + s,), "glove_dark", lambda i, j, k: k in (34, 37), ("glove",))
    collar(f, "shirt_dark", "skin")
    # Overalls' bib under the vest; the vest with its bands round and over the shoulders.
    f.over(TRUNK, "denim", lambda i, j, k: 43 <= k < 60 and j > 1 and abs(i + .5) < 7)
    f.on_front("chest", "steel", (-6, 58), (5, 58))
    f.on_front("spine", "denim_dark", *((x, k) for x in range(-4, 4) for k in (47, 53)), *((x, k) for x in (-4, 3) for k in range(47, 54)))

    def vest(i, j, k):
        a = abs(i + .5)
        if k == 43 or j > 0 and a < 5.6:
            return "vest_dark"
        if 46 <= k < 50 or 53 <= k < 57 or k >= 57 and 5 <= a < 8:
            return "tape" if k in (47, 48, 54, 55) or k >= 57 and 6 <= a < 7.6 else "tape_edge"
        return "vest"
    f.over(TRUNK, vest, lambda i, j, k: k >= 43 and not (j > 0 and abs(i + .5) < 4.6) and not (k > 64 and abs(i + .5) < 5), up=True)
    # A tool belt: pouches, a hammer, a spanner, a rule.
    f.over(("hips",), "leather", lambda i, j, k: 39 <= k < 43)
    f.on_front("hips", "steel", *((x, k) for x in range(-2, 2) for k in (40, 41)), out=1)
    for x, y in (((4, 9), (7, 11)), ((-9, -4), (7, 11)), ((3, 9), (-11, -7))):
        f.box("hips", "leather", x, y, (33, 41))
        f.box("hips", "leather_dark", x, (y[0] - (y[0] < 0), y[1] + (y[0] > 0)), (39, 41))
    for x, c, h in ((5, "steel", 44), (7, "rule", 43), (-6, "steel", 45), (-8, "handle", 44)):
        f.box("hips", c, (x, x + 1), (8, 10), (40, h))
    f.box("hips", "handle", (11, 13), (-2, 0), (27, 40))
    f.box("hips", "steel_dark", (10, 14), (-5, 4), (38, 42))
    f.box("hips", "steel", (10, 14), (3, 5), (38, 42))
    # Rolled drawings in a tube on his back.
    for n in range(26):
        x, z = -7 + n * .5, 44 + n
        f.tube("chest" if z >= 55 else "spine", "paper_blue" if n in (4, 5, 20, 21) else "paper", (z, z + 1), (x, -10.6, 2.6, 2.6))
    f.skull("skin", jaw=6.2)
    f.eyes(sad=-.4)
    f.nose("skin_dark", big=1)
    f.tube("head", "beard", (64, 74), (0, 4.6, 5.4, 4), (0, 1.6, 9.2, 7.4), power=3, where=lambda i, j, k: j > 0)
    f.both("head", "beard", (8, 9), (0, 4), (70, 80))
    f.box("head", "beard", (-5, 5), (8, 10), (71, 73))
    f.on_front("head", "mouth", *((x, 70) for x in range(-2, 2)))
    f.on_front("head", "teeth", (-1, 70), (0, 70))
    f.hair("beard", low=73, brow=86)
    f.strands("beard", ("beard_dark", "beard_light"), long=.2)
    # A hard hat with its peak and ridges, ear muffs on its sides.
    f.tube("head", "hat_dark", (83, 84), (0, 0, 11.6, 11.4), power=2.5)
    f.box("head", "hat", (-8, 8), (9, 15), (83, 85))
    f.tube("head", "hat", (84, 88), (0, 0, 10.8, 10.6), (0, 0, 10.2, 10), power=2.5)
    f.ball("head", "hat", (0, 0, 87), (10.2, 10, 6.8), power=2.4, where=lambda i, j, k: k >= 88)
    f.over(("head",), "hat_light", lambda i, j, k: k >= 86 and (abs(i + .5) < 1.1 or abs(i + .5) == 5.5), up=True)
    f.rounded({"hat"}, 3)
    f.both("head", "pad", (9, 11), (-3, 2), (73, 80))
    f.both("head", "muff", (11, 13), (-3, 2), (74, 79))
    f.both("head", "steel_dark", (10, 11), (-1, 0), (80, 86))
    f.stains("denim", "denim_dark", 18, 2)
    f.stains("denim", "denim_light", 16, 2)
    f.stains("vest", "vest_dark", 10, 1.3)
    f.stains("shirt", "shirt_dark", 12, 2)
    f.stains("hat", "hat_dark", 6, 1.2)
    f.stains("boot", "boot_dark", 8, 1.5)
    return f


def rifleman(make, model, *also):
    return {"make": make, "model": model, "also": also, "rig": "gunner", "size": .0226, "keep": ("flash",)}


FRONT = "games/front/mods/front_game/"
SOLDIERS = {
    "soldier_red": rifleman(soldier("red"), FRONT + "soldier_red"),
    "soldier_blue": rifleman(soldier("blue"), FRONT + "soldier_blue", ASSAULT + "soldier_blue"),
    "front_builder": rifleman(front_builder, ASSAULT + "builder"),
}
