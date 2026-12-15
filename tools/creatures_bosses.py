"""The great ones in cubes (creature_cubes.py): yafps's harrower and guardian, the assault's Basoalth, the dungeon's butcher
and warden, and the sky's owl men, after the sheet bosses."""
import math

from creature_cubes import TRUNK, Body
from creatures_monsters import YAFPS, bone_body, skull
from creatures_undead import ASSAULT, DEFENSE, claws, skull_face
from species_cubes import noise


def harrower():
    """A gaunt thing of ash and sinew with a cannon for each arm."""
    f = Body({"bone": "b9b5a6", "bone_dark": "8b877a", "bone_light": "d6d3c6", "sinew": "5c2f4c", "sinew_dark": "432036", "sinew_light": "7a4465", "gun": "4b5156", "gun_dark": "32373b",
              "gun_light": "737a80", "teal": "43e0c8", "teal_light": "ccfff4", "hole": "16181a", "eye": "43e0c8", "glint": "e2fffa", "brass": "a88544"}, (), ("teal", "teal_light", "eye", "glint"), seed=71)
    bone_body(f, k=1.15)
    for b in ("forearm_R", "forearm_L", "hand_R", "hand_L"):
        f.bones[b] = {}
    f.ball("hips", "sinew_dark", (0, -1, 40), (7, 3.4, 5), power=2.4)
    f.over(("hips",), "bone", lambda i, j, k: abs(i + .5) > 3 + abs(k - 41) * .5)
    # Sinew wound on the bones: thighs, calves, the waist, the upper arms.
    for way, s in ((1, "R"), (-1, "L")):
        f.ball("thigh_" + s, "sinew", (5.8 * way, .6, 29), (4, 4.4, 7.4), power=2.3)
        f.ball("shin_" + s, "sinew", (5.6 * way, -1.4, 14), (3, 3.6, 5), power=2.3)
        f.ball("upper_arm_" + s, "sinew", (13 * way, 0, 56), (3.6, 3.8, 5.6), power=2.3)
        f.ball("chest", "sinew", (6 * way, -3, 61), (5, 3.6, 3.8), power=2.3)
        # Plates of bone on the shoulder and the knee, with spikes.
        f.ball("upper_arm_" + s, "bone", (13.4 * way, 0, 62), (5.4, 5.4, 3.6), power=2.4)
        for at, step, n in (((14, 0, 64), (.5, -.1, .9), 10), ((17, 1, 62), (.9, .1, .5), 7), ((12, -3, 64), (.2, -.6, .8), 8)):
            f.tuft("bone_light", (at[0] * way, *at[1:]), (step[0] * way, *step[1:]), n, 4, "upper_arm_" + s, tip="bone")
        f.ball("shin_" + s, "bone_light", (5.6 * way, 2.6, 20), (3, 2.6, 3.6))
        f.tuft("bone_light", (5.6 * way, 4, 21), (0, .7, .7), 4, 3, "shin_" + s)
        for i in (3, 5, 7):
            f.tuft("bone_light", (i * way, 7, 1), (0, 1, 0), 4, 2, "foot_" + s, curl=0)
        # The cannon: a breech at the elbow, a ribbed barrel round a light, a muzzle ring.
        x, b = 12.8 * way, "forearm_" + s
        f.ball(b, "gun_dark", (x, 0, 47), (4, 4.4, 3.8))
        f.tube(b, "gun", (39, 48), (x, 1, 4.8, 5.2), (x, .4, 4.4, 4.8), power=3)
        f.tube(b, lambda i, j, k: "gun_light" if k % 3 == 0 else "gun_dark", (31, 39), (x, 2, 4, 4), (x, 1, 4.4, 4.6))
        f.tube(b, "gun_light", (28, 31), (x, 2, 4.8, 4.8))
        f.cut(b, lambda i, j, k: k < 31 and math.hypot(i + .5 - x, j + .5 - 2) < 3)
        f.dye((b,), "teal", lambda i, j, k: k == 31 and math.hypot(i + .5 - x, j + .5 - 2) < 3)
        f.dye((b,), "teal_light", lambda i, j, k: k == 31 and math.hypot(i + .5 - x, j + .5 - 2) < 1.4)
        f.dye((b,), "teal", lambda i, j, k: 40 < k < 46 and abs(j) < 2 and abs(i + .5) > 15)
        f.limb(b, "sinew_dark", (x, -5, 46), (x, -2, 34), 1.2, 1, (0, -2, 0))
        f.limb("upper_arm_" + s, "gun_dark", (x, -4, 58), (x, -5, 47), 1.1, 1.1, (0, -2.4, 0))
    f.over(("spine",), "sinew", lambda i, j, k: k < 50 and abs(i + .5) < 4)
    f.ball("chest", "teal", (0, 1, 58), (4, 3.4, 5))                  # a light caged in its ribs
    f.ball("chest", "teal_light", (0, 2, 58), (1.4, 1.8, 1.6))
    for k, n in ((66, 9), (61, 11), (56, 10), (51, 8), (46, 6)):        # spines down its back
        f.tuft("bone_light", (0, -6, k), (0, -.85, .55), n, 4, "chest" if k >= 55 else "spine", tip="bone", curl=1)
    skull(f, "bone", "bone_dark", "bone_light", "eye", "glint", rx=7.4)
    for s in (1, -1):
        f.box("head", "bone_dark", (1, 7) if s > 0 else (-7, -1), (7, 9), (82, 84))
        for at, step, n in (((s * 5, 2, 87), (s * .4, -.5, .8), 10), ((s * 7, -2, 83), (s * .8, -.5, .5), 8)):
            f.tuft("bone_light", at, step, n, 4, tip="bone")
    f.tuft("bone_light", (0, 2, 88), (0, -.5, .85), 12, 4, tip="bone")
    f.stains("bone", "bone_dark", 60, 1.4)
    f.stains("bone", "bone_light", 30, 1.2)
    f.stains("sinew", "sinew_dark", 40, 1.6)
    f.stains("sinew", "sinew_light", 40, 1.2)
    f.stains("gun", "gun_light", 14, 1)
    return f


def guardian(rack=True):
    def make():
        f = Body({"skin": "a36a58", "skin_dark": "824f41", "skin_light": "bd8571", "scar": "c9998a", "fur": "5b4432", "fur_dark": "433124", "fur_light": "745942", "kilt": "6a5038", "kilt_dark": "4d3a28", "steel": "7a8288", "steel_dark": "545b61",
                  "steel_light": "a3abb1", "gun": "3d4347", "gun_dark": "292d31", "green": "5cf25a", "green_light": "dcffd2", "hoof": "2f2620", "horn": "d9ceb2", "horn_dark": "aa9d80", "hole": "20140f",
                  "eye": "5cf25a", "glint": "e8ffe0", "gap": "34100f", "tooth": "e8dcb8", "rivet": "c3c9cd"}, (), ("green", "green_light", "eye", "glint"), seed=72)
        f.legs("fur", "fur", "fur", top=7, w=.8)
        f.bones["foot_R"] = {}
        f.tube("foot_R", "hoof", (0, 5), (5.75, 2, 5, 6.6), (5.75, .8, 4.4, 5), power=2.8)
        f.cut("foot_R", lambda i, j, k: j > 2 and i == 5)
        f.ball("foot_R", "fur", (5.75, 0, 6), (4.6, 5, 2.6))
        f.ball("thigh_R", "fur", (6.4, 1, 29), (6.4, 7, 8.6), power=2.4)
        f.ball("shin_R", "fur", (6, -1.4, 14), (5, 5.8, 5.6), power=2.4)
        f.trunk("skin", "fur", w=1.6, d=1.4, waist=.6)
        f.ball("chest", "skin", (5.8, 4, 59.4), (6.2, 5.6, 5), power=2.4)
        f.ball("chest", "skin", (6, -4, 60), (6.6, 5.6, 6), power=2.4)
        f.arms("skin", "skin", to=62, w=1.4, shoulder=1)
        f.ball("upper_arm_R", "skin", (14.6, 1, 54), (5.6, 6, 5), power=2.3)
        f.ball("forearm_R", "skin", (14.6, 0, 42), (4.8, 5.2, 6), power=2.3)
        f.mirror()
        claws(f, "horn_dark", 3)
        for way, s in ((1, "R"), (-1, "L")):
            # One pauldron of steel on each side, greaves, bracers that glow.
            f.ball("upper_arm_" + s, "steel", (15 * way, 0, 61), (6.4, 7, 5.8), where=lambda i, j, k: k >= 58)
            f.over(("upper_arm_" + s,), "steel_dark", lambda i, j, k: k == 58)
            for j in (-4, 0, 4):
                f.put("upper_arm_" + s, "rivet", (20 if way > 0 else -21, j, 60))
            f.tuft("horn", (17 * way, 0, 65), (.5 * way, 0, .9), 7, 5, "upper_arm_" + s)
            f.tube("forearm_" + s, "steel", (35, 43), (14.6 * way, 0, 5.2, 5.6), (14.6 * way, 0, 5.8, 6.2), power=3)
            f.dye(("forearm_" + s,), "green", lambda i, j, k: k in (38, 40) and abs(i + .5) > 14, ("steel",))
            f.dye(("forearm_" + s,), "steel_light", lambda i, j, k: k in (35, 42), ("steel",))
            f.tube("shin_" + s, "steel", (16, 24), (6 * way, 2, 4.7, 5.6), power=3.4, where=lambda i, j, k: j > 0)
            f.over(("shin_" + s,), "steel_dark", lambda i, j, k: 19 <= k < 21 and j <= 0)
            for x in (3, 8):
                f.on_front("shin_" + s, "green", *((f.side(way, x), k) for k in (17, 18, 21, 22)))
            for n in range(9):                   # shaggy fetlocks over the hoof
                a = n * .7
                f.tuft("fur_light" if n % 3 == 0 else "fur_dark", (6 * way + 4.6 * math.cos(a), 5 * math.sin(a), 11), (math.cos(a) * .3, math.sin(a) * .3, -.9), 6, 4, "shin_" + s, curl=0)
        # Belly muscles, scars, a harness that carries the launcher, a wide belt, its fur skirt.
        f.dye(("chest", "spine"), "skin_dark", lambda i, j, k: j > 0 and (i in (-1, 0) and 46 < k < 62 or k in (47, 51, 55) and abs(i + .5) < 6), ("skin",))
        for n in range(9):
            f.on_front("chest", "scar", (3 + n // 2, 63 - n), (4 + n // 2, 63 - n))
        for s in (1, -1):
            f.over(("chest", "spine"), "gun_dark", lambda i, j, k: abs(abs(i + .5) - 5 - (k - 44) * .1) < 1.5 and i * s > 0 and k > 43, up=True)
            f.on_front("chest", "steel_light", *((f.side(s, x), k) for x in (5, 6, 7) for k in (56, 57, 58)), out=1)
        f.over(("hips",), "gun_dark", lambda i, j, k: 40 <= k < 45)
        f.box("hips", "steel", (-4, 4), (8, 12), (39, 46))
        f.on_front("hips", "green", *((x, k) for x in (-2, -1, 0, 1) for k in (41, 42, 43)))
        f.skirt(lambda i, j, k: "kilt_dark" if (i + k // 3) % 3 == 0 else "kilt", (24, 41), (0, 0, 13.4, 10.4), (0, 0, 12.4, 9.4))
        for s in "RL":
            f.ragged("thigh_" + s, 24, 8, ("kilt", "kilt_dark"))
        # The head: low and broad, tusks, two great horns.
        f.skull("skin", jaw=7.4, rx=8.8)
        f.box("head", "skin", (-6, 6), (5, 10), (67, 74))
        skull_face(f, "eye", "glint")
        f.box("head", "skin_dark", (-8, 8), (6, 9), (80, 83))
        f.on_front("head", "gap", *((x, k) for x in range(-5, 5) for k in (69, 70)))
        f.on_front("head", "tooth", *((x, 70) for x in range(-5, 5, 2)), *((x, 69) for x in range(-4, 5, 2)))
        f.both("head", "tooth", (4, 6), (10, 12), (68, 74))
        for x in range(-6, 7, 2):
            f.tuft("fur_dark" if x % 4 else "fur", (x, 7 - abs(x) * .5, 68), (0, .25, -.9), 8 - abs(x) * .6, 4, curl=0)
        for way in (1, -1):
            for n in range(46):
                t = n / 45
                f.ball("head", "horn_dark" if n % 7 < 2 else "horn", ((7 + 11 * math.sin(t * 2.2)) * way, 1 + 5 * t, 83 + 2 * t + 11 * t * t), (3.4 * (1 - t) ** .6 + .5,) * 3)
        f.hair("fur", low=70, brow=90, where=lambda i, j, k: abs(i + .5) < 4 and j < 5)
        for k in (88, 84, 79, 74):
            f.tuft("fur_light", (0, -7 if k < 86 else -2, k), (0, -.6, .7), 5, 5, curl=0)
        if rack:          # the launcher on its back: a case with lit vents, six tubes pointing up
            f.box("rack", "gun", (-13, 13), (-19, -9), (48, 66))
            f.box("rack", "steel_dark", (-14, 14), (-20, -8), (62, 66))
            f.box("rack", "steel_dark", (-14, 14), (-20, -8), (48, 51))
            for z in (54, 57):
                f.on_front("rack", "green", *((x, z) for x in range(-8, 8)), back=True)
            for x in (-11, -4, 3, 10):
                f.on_front("rack", "rivet", (x, 64), (x, 49), back=True)
            for x in (-9, 0, 9):
                for y in (-16.5, -11.5):
                    f.tube("rack", "steel", (66, 81), (x, y, 3.1, 2.4))
                    f.tube("rack", "steel_light", (79, 82), (x, y, 3.8, 2.6))
                    f.cut("rack", lambda i, j, k: k > 78 and math.hypot((i + .5 - x) / 2.1, (j + .5 - y) / 1.7) < 1)
                    f.dye(("rack",), "green", lambda i, j, k: k == 78 and math.hypot((i + .5 - x) / 2.1, (j + .5 - y) / 1.7) < 1)
            f.dye(("rack",), "gun_dark", lambda i, j, k: k in (70, 74), ("steel",))
        f.stains("skin", "skin_dark", 60, 2.2)
        f.stains("skin", "skin_light", 50, 1.8)
        f.stains("fur", "fur_dark", 60, 1.8)
        f.stains("fur", "fur_light", 50, 1.4)
        f.stains("steel", "steel_light", 20, 1.2)
        f.stains("steel", "steel_dark", 16, 1.2)
        return f
    return make


def basoalth(fury=False):
    """The legion's lord: black plate edged in violet, a crown of bone, a stone that beats in the chest, a torn cape.
    In his `fury`, a giant, his jaw hangs open on its fangs and his brows come down over his eyes."""
    f = Body({"plate": "34313f", "plate_dark": "22202b", "plate_light": "4d495c", "trim": "8a3fb0", "trim_dark": "612a80", "trim_light": "b566da", "bone": "d8cdb4", "bone_dark": "a89c80",
              "cape": "6b1f38", "cape_dark": "4b1427", "cape_light": "86304b", "skin": "6f6a76", "skin_dark": "514d58", "gem": "d45cff", "gem_light": "ffd9ff", "hole": "17131c",
              "eye": "d45cff", "glint": "ffe6ff", "gap": "2a0c24", "tooth": "d8cdb4", "chain": "86828f"}, (), ("gem", "gem_light", "eye", "glint"), seed=73)
    f.legs("plate_dark", "plate", "trim_dark", top=7, w=.5)
    f.trunk("plate", "plate_dark", w=.8, d=.8, waist=.6)
    f.arms("plate_dark", "plate", to=36, w=.7, glove="plate", shoulder=.5)
    f.mirror()
    claws(f, "bone_dark", 3)
    for way, s in ((1, "R"), (-1, "L")):
        x = 5.75 * way
        f.tube("foot_" + s, "plate", (1, 6), (x, 2, 5, 7.4), (x, .6, 4.8, 5.4), power=3.2)
        f.tuft("trim", (x, 8, 3), (0, .9, .35), 5, 4, "foot_" + s)
        f.tube("shin_" + s, "plate", (6, 18), (x, 0, 5, 5.6), (x, 0, 5.6, 6), power=3)
        f.over(("shin_" + s,), "trim", lambda i, j, k: k in (6, 17) or j > 3 and i == (5 if way > 0 else -6) and k < 18)
        f.ball("shin_" + s, "trim_light", (x, 3, 21), (4.4, 4.2, 4))
        f.tuft("bone", (x, 6, 22), (0, .6, .8), 6, 4, "shin_" + s)
        f.tube("thigh_" + s, "plate", (24, 35), (x, 0, 5.4, 6), (x, 0, 5.6, 6.6), power=3)
        f.over(("thigh_" + s,), "trim", lambda i, j, k: k == 24)
        b = "upper_arm_" + s
        for n, (z, r) in enumerate(((56, 6), (59, 7), (62, 6.6))):           # a pauldron of three plates
            f.ball(b, "plate" if n % 2 else "plate_light", (14.6 * way, 0, z), (r, r + .4, 4), power=2.6)
            f.over((b,), "trim", lambda i, j, k: k == z - 3 and abs(i + .5) > 12)
        for at, step, n in (((15, 0, 65), (.3, 0, 1), 14), ((19, 1, 62), (.75, .1, .7), 11), ((16, -4, 63), (.4, -.5, .8), 10)):
            f.tuft("bone", (at[0] * way, *at[1:]), (step[0] * way, *step[1:]), n, 5, b, tip="bone_dark")
        f.tube("forearm_" + s, "plate", (35, 45), (14 * way, 0, 4.8, 5.2), (14 * way, 0, 5.6, 5.8), power=3)
        f.over(("forearm_" + s,), "trim", lambda i, j, k: k in (35, 44))
        for k in (43, 39):
            f.tuft("bone", (18 * way, -1, k), (.7 * way, -.3, .6), 6, 3, "forearm_" + s)
    # The breastplate, its ribs edged in violet, the stone in the middle with rays; a spine of plates behind.
    f.ball("chest", "plate", (5.6, 4, 60), (6, 5.4, 5), power=2.6)
    f.ball("chest", "plate", (-5.6, 4, 60), (6, 5.4, 5), power=2.6)
    for n in range(3):
        f.over(("spine",), "trim_dark" if n % 2 else "trim", lambda i, j, k: k == 46 + 3 * n and j > 0)
    f.dye(("chest",), "trim", lambda i, j, k: j > 0 and (abs(abs(i + .5) - 1 - (k - 54) * .9) < .7 and k < 64), ("plate",))
    for i in range(-5, 5):
        for k in range(53, 65):
            r = math.hypot((i + .5) / 4.6, (k + .5 - 59) / 5.8)
            if r < 1:
                f.box("chest", "gem_light" if r < .35 else "gem" if r < .72 else "trim_light", (i, i + 1), (5, 12 if r < .35 else 11 if r < .72 else 10), (k, k + 1))
    f.over(("hips",), "trim_dark", lambda i, j, k: 40 <= k < 45)
    f.box("hips", "bone", (-4, 4), (8, 11), (38, 46))           # a skull for a buckle
    f.on_front("hips", "hole", (-3, 42), (-2, 42), (1, 42), (2, 42), (-3, 43), (2, 43), (-1, 40), (0, 40), (-3, 38), (-1, 38), (0, 38), (2, 38))
    f.skirt(lambda i, j, k: "trim" if k == 27 else "plate", (27, 39), (0, 0, 13.6, 10.6), (0, 0, 12.4, 9.4), slit=lambda i, j, k: abs(i + .5) < 4.6)
    f.skirt(lambda i, j, k: "cape_dark" if i % 3 == 0 else "cape", (14, 40), (0, 0, 8, 10.4), (0, 0, 8, 9.6), where=lambda i, j, k: abs(i + .5) < 4.4 and j > 0)
    for s in "RL":
        f.ragged("thigh_" + s, 14, 9, ("cape", "cape_dark"))
    # The cape, from shoulder to shoulder down to the heels, in folds, torn below.
    for z in range(8, 66):
        bone = "chest" if z >= 55 else "spine" if z >= 44 else "cape" if fury else None     # a bone of its own in the giant
        w = 11 + (66 - z) * .07
        for i in range(math.floor(-w), math.ceil(w)):
            j = round(-10.5 - (66 - z) * .05 + 1.1 * math.sin(i * .95) - (z < 60) * .6)
            for d in (0, 1):
                f.put(bone or ("thigh_R" if i >= 0 else "thigh_L"), "cape_dark" if math.sin(i * .95) < -.4 else "cape_light" if math.sin(i * .95) > .85 else "cape", (i, j + d, z))
    for bone in ("cape",) if fury else ("thigh_R", "thigh_L"):
        f.ragged(bone, 8, 11, ("cape", "cape_dark", "cape_light"))
    f.tube("chest", "bone_dark", (63, 66), (0, -.6, 10.8, 8), (0, -.6, 9, 7), where=lambda i, j, k: j < 5)
    # The face: grey and gaunt under a helm from which the crown of bone grows.
    f.skull("skin", jaw=5.8, ears=False)
    skull_face(f, "eye", "glint")
    if fury:
        f.box("head", "skin_dark", (-6, 6), (-2, 8), (61, 64))
        f.box("head", "skin", (-6, 6), (7, 9), (61, 65))
        f.both("head", "skin_dark", (5, 6), (0, 7), (64, 70))
        f.box("head", "gap", (-5, 5), (1, 3), (64, 69))
        f.cut("head", lambda i, j, k: -5 <= i < 5 and j > 2 and 65 <= k < 72)
        f.box("head", "gap", (-5, 5), (2, 3), (65, 72))
        for x in range(-5, 5):
            long = {-4: 4, 3: 4, -2: 2, 1: 2}.get(x, 1)
            f.box("head", "tooth", (x, x + 1), (6, 8), (72 - long, 72))
            f.box("head", "tooth", (x, x + 1), (7, 9), (65, 65 + {-5: 3, 4: 3, -3: 2, 2: 2}.get(x, 1)))
        for s in (1, -1):
            for x in range(1, 8):
                k = 77 + round(x * .55)
                f.on_front("head", "plate_dark", *((f.side(s, x), k + n) for n in range(3)), out=2)
    else:
        f.teeth("gap", "tooth", k=68, wide=4, high=3)
    f.tube("head", "plate", (70, 84), (0, -.3, 10, 9.4), power=3.2, where=lambda i, j, k: not (j > 2 and abs(i + .5) < 6.6) and (i, j, k) not in f.bones["head"])
    f.ball("head", "plate", (0, -.3, 83), (10, 9.6, 7.4), power=2.6, where=lambda i, j, k: k >= 83)
    f.over(("head",), "trim", lambda i, j, k: k in (83, 84))
    f.on_front("head", "trim_light", *((x, k) for x in (-1, 0) for k in range(79, 86)), out=1)
    f.box("head", "gem", (-1, 1), (9, 11), (84, 87))
    for n in range(9):
        a = math.pi * (n / 8) if n < 9 else 0
        x, long = 8.6 * math.cos(a), (15, 11, 13, 10, 16, 10, 13, 11, 15)[n]
        f.tuft("bone", (x, 3 - abs(x) * .3, 87 - abs(x) * .3), (math.cos(a) * .55, -.12, .95), long, 5, tip="bone_dark", curl=1)
    for x in (-5, 0, 5):
        f.tuft("bone", (x, -7, 86), (x * .06, -.55, .8), 9, 4, tip="bone_dark")
    f.stains("plate", "plate_light", 40, 1.8)
    f.stains("plate", "plate_dark", 40, 1.8)
    f.stains("trim", "trim_dark", 20, 1)
    f.stains("skin", "skin_dark", 14, 1.6)
    return f


GRIP = ((14.8, 1, 28), 75, 50)       # where the right hand holds the cleaver (creature_cubes.posed)


def butcher():
    f = Body({"skin": "4f7a3a", "skin_dark": "3a5d2b", "skin_light": "6a964d", "apron": "5f4030", "apron_dark": "432b20", "apron_light": "775541", "blood": "7a1a17", "blood_dark": "501010",
              "strap": "33231b", "cloth": "3c3a36", "cloth_dark": "2b2926", "boot": "2f2621", "boot_dark": "1f1915", "iron": "8b9094", "iron_dark": "5d6266", "iron_light": "c0c6ca", "edge": "e3e8ea",
              "horn": "cdbd98", "horn_dark": "998a69", "wood": "7a5230", "wood_dark": "5a3b21", "hole": "1a1f12", "eye": "ffb52e", "glint": "fff3c4", "gap": "30100e", "tooth": "e6dbb4", "ring": "c9a24a"},
             ("edge",), ("eye", "glint"), seed=74)
    f.legs("cloth", "boot", "boot_dark", "cloth_dark", top=14, w=1)
    f.trunk("skin", "cloth", w=2.4, d=2.2, belly=6)
    f.ball("spine", "skin", (0, 4, 48), (12.6, 10.6, 9.4), power=2.4, where=lambda i, j, k: 44 <= k < 55)
    f.ball("hips", "skin", (0, 4, 48), (12.6, 10.6, 9.4), power=2.4, where=lambda i, j, k: 40 <= k < 44)
    f.ball("chest", "skin", (6, 4, 59), (6.6, 6, 5), power=2.4)
    f.arms("skin", "skin", to=62, w=1.8, shoulder=1.2)
    f.ball("upper_arm_R", "skin", (14.8, 1, 54), (6, 6.2, 5.4), power=2.3)
    f.ball("forearm_R", "skin", (14.8, 0, 42), (5.2, 5.6, 6.4), power=2.3)
    f.mirror()
    for s, way in (("R", 1), ("L", -1)):
        f.over(("shin_" + s,), "strap", lambda i, j, k: k in (8, 9, 12))
        f.on_front("shin_" + s, "iron", *((f.side(way, x), k) for x in (5, 6) for k in (8, 12)), out=1)
        f.tube("forearm_" + s, "strap", (35, 41), (14.8 * way, 0, 5.6, 6), power=3)
        f.over(("forearm_" + s,), "iron", lambda i, j, k: k == 38 and (i + j) % 3 == 0)
    # The apron: thick leather over the belly, stiff with old blood; straps crossed and buckled on the back.
    f.over(TRUNK, "apron", lambda i, j, k: j > 0 and 40 <= k < 62 and abs(i + .5) < (9 if k > 54 else 12.5))
    f.over(TRUNK, "strap", lambda i, j, k: k > 43 and (j > 0 and k >= 60 and 6 < abs(i + .5) < 9 or j <= 0 and abs(abs(i + .5) - (k - 45) * .45) < 1.5), up=True)
    f.over(("hips", "spine"), "strap", lambda i, j, k: 42 <= k < 46)
    f.box("hips", "iron", (-4, 4), (13, 17), (40, 45))
    f.on_front("hips", "strap", *((x, k) for x in (-2, -1, 0, 1) for k in (41, 42, 43)))
    f.skirt("apron", (15, 42), (0, 2, 14.4, 12), (0, 2, 13.4, 12.4), where=lambda i, j, k: j > -1, thin=2)
    for s in "RL":
        f.ragged("thigh_" + s, 15, 7, ("apron",))
    f.skirt("cloth_dark", (26, 41), (0, 0, 13, 10), (0, 0, 12.4, 9), where=lambda i, j, k: j <= -1)
    for x0, c, h in ((-11, "iron", 9), (-8, "iron_dark", 12), (7, "iron", 11)):      # knives and a hook on the belt
        f.box("hips", "wood", (x0, x0 + 2), (11, 13), (38, 43))
        f.box("hips", c, (x0, x0 + 2), (12, 13), (38 - h, 38))
        f.box("hips", "edge", (x0, x0 + 1), (12, 13), (38 - h, 38))
    # A small head sunk in fat shoulders: tusks, a ring in the nose, horns like a bull's.
    f.skull("skin", jaw=7.6, rx=8.8, ears=False)
    f.ball("head", "skin", (0, 2, 69), (9, 7, 4.6), power=2.5)
    skull_face(f, "eye", "glint")
    f.box("head", "skin_dark", (-8, 8), (6, 9), (80, 82))
    f.box("head", "skin_light", (-3, 3), (7, 10), (72, 76))
    f.on_front("head", "hole", (-3, 73), (2, 73), (-2, 73), (1, 73))
    f.on_front("head", "ring", (-1, 71), (0, 71), (-2, 72), (1, 72), out=1)
    f.on_front("head", "gap", *((x, 69) for x in range(-6, 6)), *((x, 68) for x in range(-5, 5)))
    f.on_front("head", "tooth", *((x, 69) for x in range(-5, 6, 2)))
    f.both("head", "tooth", (4, 6), (9, 11), (68, 74))
    for way in (1, -1):
        f.tuft("skin", (9 * way, -1, 77), (.9 * way, -.3, .2), 7, 5)
        for n in range(44):
            t = n / 43
            a = 2 - t * 5.4
            f.ball("head", "horn_dark" if n % 6 < 2 else "horn", ((12 - t * 1 + (6 - 2.4 * t) * math.cos(a)) * way, t * 4, 80 + (6 - 2.4 * t) * math.sin(a)), (3 * (1 - t) ** .6 + .6,) * 3)
        f.box("hips", "apron_dark", (11, 17) if way > 0 else (-17, -11), (-5, 5), (30, 42))
        f.box("hips", "apron_light", (11, 18) if way > 0 else (-18, -11), (-6, 6), (38, 43))
        f.box("hips", "ring", (17, 19) if way > 0 else (-19, -17), (-1, 1), (36, 39))
    # The cleaver, upright, and the right hand shut round its handle.
    f.box("held", lambda i, j, k: "wood_dark" if k % 4 == 0 else "wood", (-1, 1), (-2, 1), (-6, 10))
    f.box("held", "iron_dark", (-2, 2), (-2, 2), (-8, -6))
    f.box("held", "iron_dark", (-2, 2), (-3, 2), (9, 11))
    f.box("held", "iron", (-1, 1), (-4, 7), (11, 33))
    f.box("held", "iron_light", (-1, 1), (7, 9), (11, 33))
    f.box("held", "edge", (-1, 1), (9, 10), (12, 33))
    f.cut("held", lambda i, j, k: -2 <= j < 1 and 28 <= k < 31)
    f.cut("hand_R", lambda i, j, k: k < 26)
    (x, y, z), tilt, turn = GRIP
    along = [math.sin(math.radians(tilt)) * math.sin(math.radians(turn)),
             math.sin(math.radians(tilt)) * math.cos(math.radians(turn)), -math.cos(math.radians(tilt))]
    f.ball("hand_R", "skin", (x, y, z + .6), (3.6, 4.2, 4), power=2.6)
    for n in range(4):
        f.ball("hand_R", "skin_light" if n % 2 else "skin", [p + (n * 1.9 - 2.9) * q for p, q in zip((x, y, z - 1.2), along)], (2.5, 2.5, 2.7))
    f.stains("iron", "iron_dark", 12, 1.6)
    f.stains("iron", "blood", 6, 2)
    f.stains("edge", "blood", 3, 1.6)
    f.stains("apron", "apron_dark", 30, 2.2)
    f.stains("apron", "apron_light", 20, 1.8)
    f.stains("apron", "blood", 12, 3)
    f.stains("apron", "blood_dark", 10, 1.8)
    f.stains("skin", "skin_dark", 70, 2.2)
    f.stains("skin", "skin_light", 50, 1.9)
    return f


def custode():
    """The crypt's warden: a horned skeleton in a black cloak, its staff alight."""
    f = Body({"bone": "c9b98f", "bone_dark": "97875f", "bone_light": "e2d6b2", "hole": "15120f", "eye": "5fc6ff", "glint": "eafaff", "cloak": "26232b", "cloak_dark": "19171d", "cloak_light": "39353f",
              "trim": "7d6a3c", "trim_dark": "57492a", "horn": "4a4038", "horn_dark": "332c27", "wood": "5e4630", "wood_dark": "43311f", "gem": "49b4ff", "gem_light": "dff5ff", "iron": "6d6a66"},
             (), ("eye", "glint", "gem", "gem_light"), seed=75)
    bone_body(f, k=1.1)
    # The cloak: on the shoulders, down the back to the heels in deep folds, rags ahead.
    def fold(i, j, k):
        w = math.sin(math.atan2(j + .5, i + .5) * 9 + k * .03)
        return "cloak_dark" if w < -.35 else "cloak_light" if w > .8 else "cloak"
    f.tube("chest", fold, (54, 66), (0, -1, 12.4, 9.4), (0, -1, 7.4, 6.6), power=2.4, where=lambda i, j, k: not (j > 0 and abs(i + .5) < 5.4) and math.hypot((i + .5) / 12.4, (j + 1.5) / 9.4) > .5 * (66 - k) / 12 + .25)
    f.over(("chest",), "trim", lambda i, j, k: k in (54, 55))
    for b in ("upper_arm_R", "upper_arm_L"):
        s = 1 if b[-1] == "R" else -1
        f.ball(b, "cloak", (12.6 * s, -.4, 61), (4.8, 5.2, 5))
        f.tuft("horn", (13 * s, -1, 64), (.5 * s, -.1, .9), 8, 4, b)
    for z in range(5, 60):
        bone = "chest" if z >= 55 else "spine" if z >= 44 else None
        w = 10.6 + (60 - max(z, 24)) * .1
        for i in range(math.floor(-w), math.ceil(w)):
            wave = math.sin(i * .8)
            j = round(-8.6 - (60 - max(z, 24)) * .05 + 1.3 * wave + max(0, abs(i + .5) - 7) * .9)
            for d in (0, 1):
                f.put(bone or ("thigh_R" if i >= 0 else "thigh_L"), "cloak_dark" if wave < -.4 else "cloak_light" if wave > .85 else "cloak", (i, j + d, z))
    for s in "RL":
        f.ragged("thigh_" + s, 5, 13, ("cloak", "cloak_dark", "cloak_light"))
    f.over(("hips",), "trim_dark", lambda i, j, k: 41 <= k < 43)
    f.tube("hips", "trim", (41, 44), (0, -.4, 8.8, 5.2), where=lambda i, j, k: math.hypot((i + .5) / 8.8, (j + .9) / 5.2) > .74)
    f.skirt(fold, (16, 42), (0, 0, 9.8, 6.8), (0, 0, 9, 5.6), thin=1.2, where=lambda i, j, k: abs(i + .5) < 5 or noise(i // 3, j // 3) < .4)
    for s in "RL":
        f.ragged("thigh_" + s, 16, 11, ("cloak", "cloak_dark", "cloak_light"))
    f.box("chest", "trim", (-8, -5), (5, 8), (61, 65))            # two clasps and a chain between them
    f.box("chest", "trim", (5, 8), (5, 8), (61, 65))
    for x in range(-5, 5):
        f.box("chest", "trim_dark" if x % 2 else "trim", (x, x + 1), (6, 7), (60 + round((x + .5) ** 2 * .08), 61 + round((x + .5) ** 2 * .08)))
    skull(f, "bone", "bone_dark", "bone_light", "eye", "glint")
    f.over(("head",), "trim", lambda i, j, k: k in (84, 85))
    f.box("head", "gem", (-1, 1), (8, 11), (83, 87))
    bare = set(f.bones["head"])
    f.ball("head", "cloak", (0, -2, 78), (11, 10.4, 12.4), power=2.5, where=lambda i, j, k: (i, j, k) not in bare and not (j > 2 and math.hypot((i + .5) / 8.6, (k - 77) / 10) < 1) and j < 7)
    f.dye(("head",), "cloak_dark", lambda i, j, k: int(math.atan2(j + 2.5, i + .5) * 5 + 20) % 3 == 0, ("cloak",))
    f.dye(("head",), "trim", lambda i, j, k: j > 4 and math.hypot((i + .5) / 8.6, (k - 77) / 10) < 1.14, ("cloak", "cloak_dark"))
    f.tuft("cloak", (0, -9, 85), (0, -.8, .3), 8, 8, curl=-3)
    for way in (1, -1):                                          # horns that sweep out and up
        for n in range(56):
            t = n / 55
            f.ball("head", "horn_dark" if n % 7 < 2 else "horn", ((6 + 8 * math.sin(t * 2.5)) * way, 0 - 2 * t, 86 + 14 * t * t + t * 2), (3 * (1 - t) ** .6 + .5,) * 3)
    # The staff, across the right hand: its bones hold the arm straight out.
    d = [v / 1.48 for v in (.75, 1.19, -.47)]
    at = (13.4, 1, 28)
    a, b = [p - 12 * v for p, v in zip(at, d)], [p + 38 * v for p, v in zip(at, d)]
    f.limb("hand_R", "wood", a, b, 1.3, 1.3)
    f.dye(("hand_R",), "wood_dark", lambda i, j, k: (i + j) % 5 == 0, ("wood",))
    f.ball("hand_R", "iron", a, (1.9, 1.9, 1.9))
    top = [p + 42 * v for p, v in zip(at, d)]
    for n in range(4):                                           # four claws that hold the stone
        t = n * math.pi / 2
        u, v = (-d[1], d[0], 0), (d[0] * d[2], d[1] * d[2], -(d[0] ** 2 + d[1] ** 2))
        off = [3.6 * (math.cos(t) * p + math.sin(t) * q) for p, q in zip(u, v)]
        f.limb("hand_R", "horn", b, [p + o + 3 * w for p, o, w in zip(top, off, d)], 1.2, .7, [o * .5 for o in off])
    f.ball("hand_R", "gem", top, (3, 3, 3))
    f.ball("hand_R", "gem_light", top, (1.6, 1.6, 1.6))
    f.stains("bone", "bone_dark", 50, 1.4)
    f.stains("bone", "bone_light", 26, 1.3)
    f.stains("cloak", "cloak_dark", 20, 1.6)
    return f


def owlman():
    f = Body({"brown": "6f4a2e", "brown_dark": "4d321f", "brown_light": "93683f", "cream": "dcc49a", "cream_dark": "b89b6e", "disc": "e9d6b0", "beak": "d98a2b", "beak_dark": "a9661b",
              "eye": "ffa726", "eye_dark": "d9781a", "pupil": "15100c", "glint": "ffffff", "rim": "3a2618", "tunic": "1f7560", "tunic_dark": "155545", "tunic_light": "2f9379", "gold": "d8ac4c",
              "belt": "5a3a24", "belt_dark": "412918", "talon": "2e2620", "leg": "cf9d4a", "gem": "7fe6ff"}, ("pupil", "glint", "gold"), ("gem",), seed=76)

    def plume(i, j, k):           # feathers laid like tiles, pale at the tip
        a = math.atan2(j + .5, i + .5) * 4
        n = (k + (int(a + 20) % 2) * 2) % 4
        return "brown_light" if n == 0 else "brown_dark" if n == 3 else "brown"

    def down(i, j, k):
        return "cream_dark" if (k + (i // 2 % 2) * 2) % 4 == 0 and noise(i, k) < .8 else "cream"
    f.tube("foot_R", "leg", (1, 6), (5.75, 0, 2, 2.2))
    for x, y in ((2.6, 7), (5.5, 8.4), (8.6, 7), (5.5, -5)):           # bird's feet
        f.limb("foot_R", "leg", (5.6, 0, 1.6), (x, y, 1.2), 1.5, 1.2)
        f.tuft("talon", (x, y, 1), (0, 1 if y > 0 else -1, -.2), 3, 2, "foot_R", curl=0)
    f.tube("shin_R", "leg", (4, 11), (5.75, 0, 2, 2.2))
    f.tube("shin_R", plume, (9, 20), (5.75, 0, 3, 3.4), (5.75, 0, 4.6, 5), power=2.6)
    f.ball("shin_R", "brown", (5.75, 0, 20), (4.2, 4.6, 3.8))
    f.tube("thigh_R", plume, (20, 37), (5.75, 0, 4.8, 5.2), (5.6, 0, 5.2, 5.8), power=2.8)
    f.trunk("tunic", "tunic", w=.2, d=.4)
    f.arms(plume, "leg", to=36, w=.1)
    f.mirror()
    for s in "RL":
        f.ragged("shin_" + s, 9, 4, ("brown", "brown_dark", "brown_light"))
    # The wings: long feathers that trail from the whole of each arm, three rows, the last the longest.
    for way, s in ((1, "R"), (-1, "L")):
        for n in range(17):
            z = 61 - n * 2
            b = "upper_arm_" + s if z > 47 else "forearm_" + s if z > 34 else "hand_" + s
            long = 8 + n * .85
            for row, (c, tip, l, x) in enumerate((("brown_dark", "cream_dark", long, 13), ("brown", "brown_light", long * .66, 14.4), ("brown_light", "cream", long * .36, 15.4))):
                a, e = (x * way, -2, z), ((x + 2 + n * .12) * way, -2 - l, z - l * .5)
                f.limb(b, c, a, e, 1.4, 1.2)
                f.limb(b, tip, [p + (q - p) * .86 for p, q in zip(a, e)], e, 1.2, 1)
                if row == 0 and n % 2:
                    f.limb(b, "cream_dark", [p + (q - p) * .5 for p, q in zip(a, e)], [p + (q - p) * .58 for p, q in zip(a, e)], 1.5, 1.5)
        for n in range(4):                # the last ones, off the hand
            f.limb("hand_" + s, "brown_dark" if n % 2 else "brown", ((13 + n * .6) * way, -1 - n, 29), ((15 + n) * way, -5 - n * 4, 12 + n * 2.4), 1.5, 1)
        f.over(("forearm_" + s,), "belt", lambda i, j, k: 36 <= k < 40 and j > -2)
    # The tunic: crossed ahead over a cream breast, gold at its edges, a sash and belt, panels that hang.
    f.dye(("chest", "spine"), down, lambda i, j, k: j > 0 and k > 50 and abs(i + .5) < (k - 50) * .46)
    f.over(("chest", "spine"), "gold", lambda i, j, k: j > 0 and k > 49 and 0 <= abs(i + .5) - (k - 50) * .46 < 1.2)
    f.over(("chest",), "tunic_dark", lambda i, j, k: k in (64, 65) and (j < 2 or abs(i + .5) > 6), up=True)
    f.over(("hips",), "belt", lambda i, j, k: 41 <= k < 45)
    f.box("hips", "gold", (-3, 3), (7, 9), (41, 45))
    f.box("hips", "gem", (-1, 1), (8, 10), (42, 44))
    f.skirt("tunic", (18, 41), (0, 0, 8, 8.6), (0, 0, 7.4, 7.4), where=lambda i, j, k: abs(i + .5) < 6.6)
    f.skirt("tunic_dark", (27, 41), (0, 0, 11.4, 8), (0, 0, 10.4, 7), where=lambda i, j, k: abs(i + .5) >= 6.6)
    f.dye(("thigh_R", "thigh_L"), "gold", lambda i, j, k: k in (18, 19) and abs(i + .5) < 6.6 or k == 27 and abs(i + .5) >= 9, ("tunic", "tunic_dark"))
    f.over(("chest", "spine"), "belt", lambda i, j, k: abs(k - 54 - (i + .5) * 1.1) < 1.3 and k > 44, up=True)
    f.box("hips", "belt", (8, 13), (1, 6), (32, 41))
    f.box("hips", "belt_dark", (8, 13), (1, 7), (38, 41))
    for n in range(5):                    # a short fan of a tail
        f.limb("hips", "brown_dark" if n % 2 else "brown", ((n - 2) * 1.6, -6, 39), ((n - 2) * 3, -15, 28), 1.6, 1.2)
        f.ball("hips", "cream_dark", ((n - 2) * 3, -15, 28), (1.3, 1.3, 1.3))
    # The head: a face of two pale discs round great eyes, a hooked beak, ear tufts, a ruff.
    f.tube("neck", plume, (62, 69), (0, -.4, 5.6, 5.4))
    f.tube("head", plume, (67, 72), (0, 0, 8, 7.4), (0, 0, 9.4, 8.4), power=3)
    f.tube("head", plume, (72, 84), (0, 0, 9.6, 8.6), power=3.4)
    f.ball("head", plume, (0, 0, 83), (9.6, 8.6, 5.4), power=2.8, where=lambda i, j, k: k >= 84)
    for s in (1, -1):
        for x in range(0, 10):
            for k in range(70, 86):
                r = math.hypot(x + .5 - 4.6, (k + .5 - 77.5) * .86)
                if r < 5.6:
                    f.on_front("head", "rim" if r > 4.8 else "disc" if r > 3.3 else "eye_dark" if r > 2.7 else "eye" if r > 1.5 else "pupil", (f.side(s, x), k), out=r < 4.8)
        f.on_front("head", "glint", (f.side(s, 5), 79))
        for n in range(8):                # brows that rise into the ear tufts
            f.on_front("head", "brown_dark", (f.side(s, 1 + n), 80 + round(n * .7)), (f.side(s, 1 + n), 81 + round(n * .7)), out=1)
        f.tuft("brown", (s * 7, 1, 86), (s * .55, -.15, .85), 8, 5, tip="brown_dark")
        f.tuft("cream_dark", (s * 6.6, 2.4, 86), (s * .5, -.05, .8), 5, 3)
    for k, y in ((76, 11), (75, 12), (74, 12), (73, 12), (72, 11)):
        f.box("head", "beak_dark" if k < 74 else "beak", (-1, 1) if k < 73 else (-2, 2) if k > 74 else (-1, 1), (7, y), (k, k + 1))
    f.on_front("head", down, *((x, k) for x in range(-6, 6) for k in range(67, 71)))
    f.tube("chest", down, (62, 66), (0, 0, 8.6, 7.6), (0, 0, 6.6, 6), power=2.4)
    f.ragged("chest", 62, 3, ("cream", "cream_dark"))
    f.stains("tunic", "tunic_dark", 30, 2)
    f.stains("tunic", "tunic_light", 24, 1.8)
    f.stains("brown", "brown_dark", 30, 1.4)
    return f


ARPG = "games/arpg/mods/"
BOSSES = {
    "harrower": {"make": harrower, "model": YAFPS + "harrower", "rig": "straight", "size": .03, "keep": ("teal_core",)},
    "yafps_guardian": {"make": guardian(), "model": YAFPS + "guardian", "rig": "straight", "size": .0324, "keep": ("green_core",)},
    "defense_guardian": {"make": guardian(rack=False), "model": DEFENSE + "guardian", "rig": "straight", "size": .0324, "keep": ("green_core",)},
    "basoalth": {"make": basoalth, "model": ASSAULT + "basoalth", "rig": "straight", "size": .0339},
    "basoalth_giant": {"make": lambda: basoalth(fury=True), "model": ASSAULT + "basoalth_giant", "rig": "straight", "size": .44,
                       "names": {"forearm": "fore", "hand": "fore", "shin": "shin", "foot": "shin"}},
    "butcher": {"make": butcher, "model": ARPG + "arpg_core/butcher", "also": (DEFENSE + "butcher",), "rig": "posed", "size": .0347, "held": GRIP},
    "custode": {"make": custode, "model": ARPG + "arpg_crypt/custode", "rig": "posed", "size": .0326},
    "owlman": {"make": owlman, "model": "games/skies/mods/skies/owlman", "rig": "posed", "size": .0187},
}
