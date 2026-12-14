"""The sandbox's skeleton, the inferno's, yafps's, the lab's and the backrooms' monsters in cubes (creature_cubes.py),
after the sheets monsters."""
import math

from creature_cubes import TRUNK, Body
from creatures_undead import ARMS, DEAD, HANDS, LEGS, brows, cheeks, claws, feet, holes, skull_face
from creatures_village import laces, pockets
from species_cubes import noise


def bone_body(f, bone="bone", dark="bone_dark", light="bone_light", k=1.0):
    """A skeleton: pelvis, spine, ribs all round, shoulder blades, two bones to the forearm and the shin, knobs at the joints."""
    x = 5.0
    for y in (2, 5, 8):
        f.box("foot_R", bone, (3, 5), (y - 2, y), (0, 2))
    for n, i in enumerate((3, 5, 7)):
        f.box("foot_R", bone if n % 2 else light, (i, i + 1), (2, 8 - n), (0, 2))
    f.box("foot_R", bone, (3, 8), (-3, 3), (1, 4))
    f.tube("shin_R", bone, (4, 19), (x + .6, .4, 1.6 * k, 1.7 * k), (x + .4, .2, 1.8 * k, 1.9 * k))
    f.tube("shin_R", dark, (5, 18), (x + 2.8, -1, .9, .9), (x + 2.4, -.8, .9, .9))
    f.ball("shin_R", light, (x + .4, .4, 19.6), (2.7, 2.8, 2.5))
    f.tube("thigh_R", bone, (20, 35), (x + .4, 0, 1.7 * k, 1.8 * k), (x + .8, 0, 1.9 * k, 2 * k))
    f.ball("thigh_R", light, (x + .4, 0, 21), (2.5, 2.4, 2))
    f.ball("thigh_R", light, (x + .6, 0, 36), (2.6, 2.6, 2.4))
    f.ball("hips", bone, (4.4, -.6, 40), (4, 3.4, 4.6), power=2.4)          # the pelvis' wings, hollow ahead
    f.cut("hips", lambda i, j, z: j > 0 and 1 < i < 6 and 38 < z < 43)
    f.box("hips", bone, (0, 3), (0, 3), (35, 38))
    f.ball("upper_arm_R", light, (12.6, 0, 61), (2.8, 2.8, 2.8))
    f.tube("upper_arm_R", bone, (47, 61), (13.2, 0, 1.5 * k, 1.6 * k), (13, 0, 1.7 * k, 1.8 * k))
    f.ball("forearm_R", light, (13.2, 0, 47), (2.3, 2.4, 2.2))
    f.tube("forearm_R", bone, (34, 46), (12.6, .2, 1.1, 1.2))
    f.tube("forearm_R", dark, (34, 46), (15, -.6, .9, 1))
    f.box("hand_R", bone, (12, 16), (-2, 3), (30, 34))
    for y, low in ((-3, 25), (-1, 24), (1, 24), (3, 26)):
        f.box("hand_R", light, (13, 14), (y, y + 1), (low, 31))
        f.box("hand_R", dark, (13, 14), (y, y + 1), (low + 3, low + 4))
    f.box("hand_R", light, (11, 12), (3, 4), (27, 32))
    f.box("chest", bone, (2, 12), (2, 4), (62, 64))                         # collar bone and shoulder blade
    f.box("chest", bone, (3, 8), (-6, -5), (55, 63))
    f.cut("chest", lambda i, j, z: j == -6 and i + z < 61)
    f.mirror()
    for z in range(36, 68):                                                  # the spine, knob by knob
        b = "hips" if z < 44 else "spine" if z < 55 else "chest" if z < 65 else "neck"
        if z % 3:
            f.box(b, light if z % 3 == 1 else bone, (-2, 2), (-4, 0), (z, z + 1))
        else:
            f.box(b, dark, (-1, 1), (-4, -1), (z, z + 1))
        if z % 3 == 1:
            f.box(b, bone, (-1, 1), (-6, -4), (z, z + 1))
    for n in range(6):                                                       # ribs that run round from the spine to the breastbone
        z0 = 47 + n * 2.9
        rx, ry = 6.4 + n * .65 - (n == 5) * 1.2, 4.6 + n * .3
        for a in range(0, 181, 3):
            t = math.radians(a)
            if n < 1 and a > 110 or n == 1 and a > 135:
                continue
            for s in (1, -1):
                i, j = rx * math.sin(t), -ry * math.cos(t) - .4
                z = round(z0 + 1.2 - 2.2 * math.sin(t / 2) ** 2)
                b = "spine" if z < 55 else "chest"
                f.put(b, light if a < 60 else bone, (f.side(s, math.floor(i)), math.floor(j), z))
                f.put(b, dark, (f.side(s, math.floor(i * .88)), math.floor(j * .88), z))
                if n % 2:
                    f.put(b, bone, (f.side(s, math.floor(i)), math.floor(j), z + 1))
    f.box("chest", light, (-1, 1), (4, 6), (55, 63))
    f.box("spine", light, (-1, 1), (4, 5), (52, 55))


def skull(f, bone, dark, light, eye, glint, rx=8.0, hole="hole"):
    """A skull: a round case, cheek bones, a jaw of its own, rows of teeth."""
    f.ball("head", bone, (0, -.6, 80), (rx, 8.6, 9), power=2.7)
    f.tube("head", bone, (72, 77), (0, 1.4, rx - 2, 6), (0, .6, rx - .4, 7.4), power=3)
    f.both("head", light, (3, round(rx)), (6, 8), (74, 76))
    f.tube("head", bone, (66, 70), (0, 2, 4.4, 5), (0, 1.4, 5.8, 5.6), power=3)
    f.both("head", bone, (5, 7), (-2, 2), (68, 76))
    f.box("head", hole, (-5, 5), (-2, 7), (70, 72))
    for s in (1, -1):
        f.on_front("head", hole, *((f.side(s, x), k) for x in range(1, 7) for k in range(76, 82) if (x, k) not in ((6, 81), (1, 76), (6, 76))))
        f.on_front("head", eye, *((f.side(s, x), k) for x in (2, 3, 4) for k in (77, 78, 79)))
        f.on_front("head", glint, (f.side(s, 3), 78))
    f.on_front("head", hole, (-1, 75), (0, 75), (-1, 74), (0, 74), (-2, 73), (1, 73))
    for x in range(-5, 5):
        f.on_front("head", dark if x % 2 else light, (x, 72), (x, 69))
        f.on_front("head", hole, (x, 70), (x, 71))
        if x % 2 == 0:
            f.on_front("head", light, (x, 71), (x, 70))


def skeleton():
    f = Body({"bone": "d6cfb6", "bone_dark": "a79d80", "bone_light": "ebe6d2", "hole": "241f1c", "eye": "e2362a", "glint": "ffc0a8",
              "ring": "77695a", "ring_dark": "54483c", "rust": "8a4f2c", "cloth": "5a4a3c", "cloth_dark": "43362b", "leather": "6a4327",
              "leather_dark": "4c2e1a", "shaft": "a47b4a", "fletch": "a8352b"}, (), ("eye", "glint"), seed=51)
    bone_body(f)
    # What is left of its mail, over the right shoulder and round the hips.
    mail = (lambda i, j, k: "rust" if noise(i, j, k) < .12 else "ring_dark" if (i + j + k) % 2 else "ring")
    f.ball("upper_arm_R", mail, (12.8, 0, 60), (4.4, 4.6, 5), where=lambda i, j, k: k > 55 + 3 * noise(i, j))
    f.tube("chest", mail, (59, 65), (0, -.4, 10.4, 6.6), (0, -.4, 7.4, 5.4), where=lambda i, j, k: i > -3 - (k - 59) and k > 58 + 4 * noise(i // 2, j // 2)
           and abs(i + .5) + abs(j + .5) > 5)
    f.over(("hips",), "leather", lambda i, j, k: 42 <= k < 44)
    f.tube("hips", "leather", (41, 44), (0, -.4, 8.6, 5), where=lambda i, j, k: math.hypot((i + .5) / 8.6, (j + .9) / 5) > .72)
    f.skirt(lambda i, j, k: "cloth_dark" if (i + k // 5) % 3 == 0 else "cloth", (24, 42), (0, 0, 9.8, 6.4), (0, -.2, 9, 5.4), thin=1.2,
            where=lambda i, j, k: noise(i // 3, j // 4) < .75)
    for s in "RL":
        f.ragged("thigh_" + s, 24, 13, ("cloth", "cloth_dark"))
    skull(f, "bone", "bone_dark", "bone_light", "eye", "glint")
    for n in range(9):          # a crack in the skull
        f.on_front("head", "hole", (3 + n // 3 + n % 2, 82 + n // 2))
    # Its quiver, over the left shoulder behind.
    for n in range(22):
        x = 3 - n * .5
        f.tube("chest" if 45 + n >= 55 else "spine", "leather_dark" if n in (0, 1, 19, 20, 21) else "leather", (45 + n, 46 + n), (x, -9, 2.8, 2.8))
    for dx, dy, h in ((-1, 0, 74), (1, 1, 73), (0, -2, 75), (-2, -1, 72)):
        f.box("chest", "shaft", (-8 + dx, -7 + dx), (-9 + dy, -8 + dy), (66, h))
        f.box("chest", "fletch", (-9 + dx, -6 + dx), (-9 + dy, -8 + dy), (h - 4, h))
    f.over(("chest",), "leather_dark", lambda i, j, k: abs(k - 58 + (i + .5) * .9) < 1 and j > 2)
    f.stains("bone", "bone_dark", 40, 1.3)
    f.stains("bone", "bone_light", 22, 1.3)
    return f


def brute():
    f = Body({"rock": "4a3d38", "rock_dark": "332926", "rock_light": "64534b", "ash": "7a6a60", "ember": "ff7a1e", "ember_dark": "c8401a", "ember_core": "ffd060",
              "horn": "8d7a64", "horn_dark": "685846", "iron": "5d5c60", "iron_dark": "424145", "iron_light": "7f7e83", "cloth": "5b2a22",
              "cloth_dark": "431d18", "hole": "1d1412", "tooth": "cdb98e", "eye": "ffb030", "glint": "fff0b0"}, (), ("ember", "ember_core", "ember_dark", "eye", "glint"), seed=52)
    f.legs("rock", "rock", "rock_dark", top=7, w=.9)
    f.ball("thigh_R", "rock", (6.2, 1, 29), (6, 6.4, 8), power=2.6)
    f.ball("shin_R", "rock", (6, -.6, 13), (5.4, 5.8, 6), power=2.8)
    f.cut("foot_R", lambda i, j, k: j > 6 and i in (3, 6, 8))
    f.trunk("rock", "rock", w=1.4, d=1.2)
    f.ball("chest", "rock", (5.6, 4, 59), (6, 5.4, 5), power=2.6)
    f.ball("chest", "rock", (6, -4.4, 59.6), (6.4, 5.4, 6), power=2.6)
    f.arms("rock", "rock", to=62, w=1.6, shoulder=1.4)
    f.ball("forearm_R", "rock", (14.6, .4, 41), (5.4, 5.6, 6.4), power=2.5)
    f.mirror()
    # Slabs of rock broken out of the shoulders, forearms, back and shins.
    for s, way in (("R", 1), ("L", -1)):
        for b, at, r in (("upper_arm_", (16, 0, 64), (5, 5, 3.4)), ("upper_arm_", (18, 2, 59), (3, 4, 3.4)), ("forearm_", (18, -1, 43), (2.4, 3.6, 4)),
                         ("shin_", (6, 4.4, 14), (3.6, 2.6, 4.6)), ("thigh_", (9.6, 1, 31), (2.6, 3.8, 4))):
            f.ball(b + s, "rock_light", (at[0] * way, *at[1:]), r, power=4)
        for k in (64, 60, 56):
            f.tuft("rock_light", (5 * way, -8, k), (.3 * way, -.7, .6), 5, 5, "chest", curl=0)
        f.tube("forearm_" + s, "iron", (34, 39), (14.6 * way, .2, 5.6, 5.6), power=3)      # a shackle, its chain broken off
        f.over(("forearm_" + s,), "iron_light", lambda i, j, k: k in (34, 38))
        for n in range(5):
            f.box("forearm_" + s, "iron_dark" if n % 2 else "iron", (18 + n % 2, 20 + n % 2) if way > 0 else (-20 - n % 2, -18 - n % 2), (0, 2 - n % 2), (33 - 2 * n, 35 - 2 * n))
        f.tube("shin_" + s, "iron", (7, 11), (6 * way, 0, 5.8, 6), power=3)
    # Veins of ember run between the slabs.
    for bones, n, long in ((("chest", "spine"), 16, 11), (ARMS, 18, 9), (LEGS, 16, 9)):
        there = sorted((c, b) for b, c, _ in f.all(bones) if f.shows(b, c))
        for c, b in f.rng.sample(there, n):
            for step in range(long):
                f.put(b, "ember_core" if step in (3, 4) else "ember" if 1 < step < long - 2 else "ember_dark", c)
                near = [d for d, e in there if e == b and d != c and max(abs(p - q) for p, q in zip(c, d)) == 1 and f.bones[b][d][:5] != "ember"]
                if not near:
                    break
                c = min(near, key=lambda d: d[2] + 2 * f.rng.random())
    f.over(("hips",), "iron_dark", lambda i, j, k: 40 <= k < 44)
    f.on_front("hips", "iron_light", *((x, k) for x in range(-3, 3) for k in (40, 41, 42, 43)), out=1)
    f.skirt(lambda i, j, k: "cloth_dark" if i % 3 == 0 else "cloth", (19, 41), (0, 0, 12.8, 10), (0, 0, 12, 9.6), where=lambda i, j, k: abs(i + .5) < 7)
    for s in "RL":
        f.ragged("thigh_" + s, 19, 10, ("cloth", "cloth_dark"))
    f.skull("rock", jaw=7, rx=8.6, ears=False)
    f.box("head", "rock", (-7, 7), (5, 9), (66, 72))                  # a heavy jaw, tusks up from it
    skull_face(f, "eye", "glint")
    f.box("head", "rock_light", (-8, 8), (7, 10), (80, 83))
    f.on_front("head", "ember_dark", *((x, 70) for x in range(-5, 5)))
    f.both("head", "tooth", (4, 6), (9, 10), (69, 74))
    f.on_front("head", "tooth", *((x, 69) for x in (-2, 1)), out=1)
    for way, end in ((1, 34), (-1, 22)):           # horns, one broken short
        for n in range(end):
            t = n / 34
            x, z, y = 8 + 8 * math.sin(t * 2.2), 83 + 13 * t * t + 2 * t, 1 + 2 * t
            f.ball("head", "horn_dark" if n % 6 < 2 else "horn", (x * way, y, z), (2.9 * (1 - t) ** .5 + .4,) * 3)
    f.stains("rock", "rock_dark", 50, 2.2)
    f.stains("rock", "rock_light", 36, 1.6)
    f.stains("rock", "ash", 18, 1.2)
    return f


def ghoul():
    f = Body({**DEAD, "skin": "a89a86", "skin_dark": "857763", "skin_light": "bfb29e", "eye": "f23a2c", "glint": "ffc2a4", "brow": "6a5e4d", "coat": "5f6650",
              "coat_dark": "474d3b", "coat_light": "7a8168", "cloth": "4b4a3c", "cloth_dark": "38372c", "boot": "3e3229", "boot_dark": "2a211b",
              "lace": "8a7b61", "belt": "3d2d20", "brass": "a88a48", "blood": "7b1c1a", "blood_dark": "541010", "hair": "5c5040", "strap": "3a3b30"},
             (), ("eye", "glint"), seed=53)
    f.legs("cloth", "boot", "boot_dark", "cloth_dark", top=13, w=-.2)
    laces(f, "lace", (4, 6, 8, 10))
    f.trunk("coat", "cloth", "belt", w=-.2)
    f.arms("coat", "skin", to=44, w=-.1)
    f.mirror()
    for s in "RL":
        f.ragged("forearm_" + s, 44, 2, ("coat",))
    claws(f, "boot_dark", 2)
    f.on_front("hips", "brass", *((x, k) for x in range(-2, 2) for k in (41, 42, 43)), out=1)
    pockets(f, "cloth", "cloth_dark")
    # A uniform jacket hanging open and torn over a bare, stained chest.
    f.dye(("chest", "spine"), "skin", lambda i, j, k: j > 0 and abs(i + .5) < 2.5 + (k - 44) * .12, ("coat",))
    for k in (48, 51, 54, 57):
        f.on_front("spine" if k < 55 else "chest", "skin_dark", *((x, k + abs(x) // 3) for x in range(-4, 4)))
    f.over(TRUNK, "coat_light", lambda i, j, k: j > 0 and k > 43 and 0 <= abs(i + .5) - 2.5 - (k - 44) * .12 < 1.6 and k < 65)
    f.over(("chest",), "coat_dark", lambda i, j, k: k in (63, 64, 65) and (j < 2 or abs(i + .5) > 5), up=True)
    f.skirt("coat_dark", (33, 42), (0, 0, 10.6, 7.6), (0, 0, 10.2, 7), slit=lambda i, j, k: j > 0 and abs(i + .5) < 4)
    for s in "RL":
        f.ragged("thigh_" + s, 33, 7, ("coat_dark",))
    f.over(("chest", "spine"), "strap", lambda i, j, k: abs(k - 55 + (i + .5) * 1.1) < 1.3 and k > 44, up=True)
    f.box("hips", "strap", (-13, -8), (-4, 3), (32, 41))
    f.box("hips", "coat_dark", (-13, -8), (-5, 4), (38, 41))
    f.both("chest", "brass", (10, 12), (-1, 2), (64, 66))
    holes(f, LEGS, ("cloth",), "skin", 6, 2.2, lambda i, j, k: 15 < k < 33, "cloth_dark")
    holes(f, ARMS, ("coat",), "skin", 4, 2, edge="coat_dark")
    f.stains("coat", "coat_dark", 22, 2)
    f.stains("coat", "blood_dark", 6, 1.8)
    f.stains("cloth", "cloth_dark", 16, 2)
    f.skull("skin", jaw=5.2)
    skull_face(f, "eye", "glint")
    brows(f, "brow")
    cheeks(f, "skin_dark")
    f.teeth("gap", "tooth", k=68, wide=4, high=4)
    for x, low in ((-4, 63), (-2, 65), (0, 61), (2, 64), (3, 66)):        # blood from its mouth, down its chest
        f.dye(("head", "chest"), "blood", lambda i, j, k: i in (x, x + 1) and j > 1 and low - 6 <= k < 69, ("skin",))
    f.hair("hair", low=74, brow=88, where=lambda i, j, k: noise(i // 2, j // 3) < .45 and k < 87)
    f.stains("skin", "skin_dark", 34, 1.8)
    f.stains("skin", "skin_light", 20, 1.6)
    f.dye(HANDS, "blood", lambda i, j, k: k < 29 and noise(i, j, k // 2) < .5, ("skin",))
    return f


def imp():
    f = Body({"skin": "7d5436", "skin_dark": "5c3b25", "skin_light": "9a6d49", "belly": "b08a62", "belly_dark": "906e4b", "spike": "e3d5b0", "spike_dark": "b5a47c",
              "eye": "ff3b20", "glint": "ffd2a0", "hole": "2b1a12", "gap": "3b0f0c", "tooth": "efe3bd", "claw": "3a2a20"}, (), ("eye", "glint"), seed=54)
    f.legs("skin", "skin", "skin_dark", top=7, w=-.2)
    feet(f, "skin")
    f.ball("shin_R", "skin", (5.75, -1.4, 13), (4, 4.8, 5.4), power=2.4)
    f.ball("thigh_R", "skin", (5.9, .8, 29), (5.2, 5.8, 8), power=2.4)
    for i in (3, 5, 7):
        f.tuft("claw", (i, 7, 1), (0, 1, -.1), 3, 2, "foot_R", curl=0)
    f.trunk("skin", "skin", w=.4, waist=1.2, d=.4)
    f.ball("chest", "skin", (4.8, 3, 59), (5, 4.6, 4.4), power=2.4)
    f.ball("chest", "skin", (5.2, -4, 60), (5.6, 4.6, 5.4), power=2.4)
    f.arms("skin", "skin", to=62, w=.4, shoulder=.6)
    f.mirror()
    claws(f, "claw", 5)
    # A pale plated belly, sinews, a short tail.
    f.dye((*TRUNK, "neck"), lambda i, j, k: "belly_dark" if k % 3 == 0 else "belly", lambda i, j, k: j > 2 and abs(i + .5) < 4.4 + (k > 54) * 1.6 and 35 < k < 63, ("skin",))
    f.dye(("chest",), "belly_dark", lambda i, j, k: j > 2 and i in (-1, 0) and k < 62, ("belly",))
    f.over(("hips",), "skin_dark", lambda i, j, k: 37 <= k < 41)
    for n in range(26):
        t = n / 25
        f.ball("hips", "skin_dark" if n % 5 == 0 else "skin", (0, -7 - 9 * t, 37 - 11 * t + 9 * t * t), (2.8 * (1 - t) + .7,) * 3)
    for way, s in ((1, "R"), (-1, "L")):
        for at, step, n, w in (((14, 0, 63), (.35, -.1, .9), 9, 4), ((17, 1, 61), (.8, .1, .6), 7, 3), ((16, -3, 63), (.5, -.6, .7), 7, 3), ((11, -1, 64), (.1, -.2, 1), 6, 3)):
            f.tuft("spike", (at[0] * way, *at[1:]), (step[0] * way, *step[1:]), n, w, "upper_arm_" + s)
        for k, n in ((46, 6), (42, 5), (38, 4)):
            f.tuft("spike", (15 * way, -4, k), (.5 * way, -.7, .4), n, 3, "forearm_" + s)
        for k in (31, 27):
            f.tuft("spike", (10 * way, -1, k), (.9 * way, -.3, .3), 4, 3, "thigh_" + s)
        f.tuft("spike", (5.75 * way, 4, 20), (0, .8, .6), 4, 3, "shin_" + s, curl=0)
        for k, x in ((64, 4), (58, 4.6), (52, 3.6)):
            f.tuft("spike", (x * way, -8 + (k < 55), k), (.2 * way, -.85, .5), 6, 3, "chest" if k > 55 else "spine")
    for k in (46, 50, 55, 60, 65):
        f.tuft("spike", (0, -7 - (k > 54), k), (0, -.85, .5), 7, 3, "chest" if k >= 55 else "spine", curl=0)
    f.skull("skin", jaw=6, rx=8.4, ears=False)
    f.box("head", "skin", (-5, 5), (6, 10), (67, 75))                # a snout full of teeth
    f.box("head", "gap", (-5, 5), (8, 10), (69, 72))
    for x in range(-5, 5):
        f.box("head", "tooth" if x % 2 else "gap", (x, x + 1), (9, 10), (71, 72))
        f.box("head", "tooth" if x % 2 == 0 else "gap", (x, x + 1), (9, 10), (69, 70))
    f.both("head", "tooth", (4, 5), (10, 11), (69, 73))
    f.on_front("head", "hole", (-3, 74), (2, 74))
    for s in (1, -1):
        f.on_front("head", "hole", *((f.side(s, x), k) for x in range(1, 7) for k in range(76, 81)))
        f.on_front("head", "eye", *((f.side(s, x), k) for x in range(2, 6) for k in range(77, 80 - (x < 3))))
        f.on_front("head", "glint", (f.side(s, 4), 78))
        f.tuft("spike", (s * 5, 4, 85), (s * .35, .2, .9), 9, 4)
        f.tuft("spike", (s * 8, -1, 82), (s * .85, -.2, .55), 7, 3)
        f.tuft("spike", (s * 7, 4, 69), (s * .9, .1, .2), 4, 3)
    brows(f, "skin_dark", scowl=-2.4)
    for j, k in ((2, 87), (-3, 87), (-8, 82), (-8, 76)):
        f.tuft("spike", (0, j, k), (0, -.6, .8), 6, 3, curl=0)
    f.dye(None, "spike_dark", lambda i, j, k: noise(i, j, k) < .22, ("spike",))
    f.stains("skin", "skin_dark", 60, 2)
    f.stains("skin", "skin_light", 44, 1.6)
    return f


def bacteria():
    """As thin as wire: strands of black growth wound about each other."""
    f = Body({"black": "19191b", "black_dark": "0e0e10", "black_light": "2b2b2f", "wet": "44464d", "white": "f4f2e6", "glint": "ffffff", "hole": "060607"},
             (), ("white", "glint"), seed=55)

    def strand(bone, a, b, r, colour="black", wind=1.6, turns=2.0, start=0.0):
        n = int(math.dist(a, b) * 1.6) + 1
        for s in range(n + 1):
            t = s / n
            w = start + t * turns * 2 * math.pi
            at = [p + (q - p) * t for p, q in zip(a, b)]
            f.ball(bone, colour, (at[0] + wind * math.cos(w), at[1] + wind * math.sin(w), at[2]), (r, r, r))

    def rope(bone, a, b, r=1.0, wind=1.5, turns=1.6, knots=2):
        for n, c in enumerate(("black", "black_light", "black_dark")):
            strand(bone, a, b, r, c, wind, turns, n * 2.1)
        for _ in range(knots):
            t = f.rng.random()
            f.ball(bone, "black_dark", [p + (q - p) * t for p, q in zip(a, b)], (2.1, 2.1, 1.9))
    for s, way in (("R", 1), ("L", -1)):
        rope("thigh_" + s, (4.3 * way, 0, 39), (4.6 * way, .6, 20), 1.1)
        rope("shin_" + s, (4.6 * way, .6, 21), (4.4 * way, -.4, 3), .9, 1.3)
        f.ball("shin_" + s, "black", (4.6 * way, .6, 20.5), (2.4, 2.4, 2.2))
        for x, y in ((-2, 6), (0, 7), (2, 6)):
            strand("foot_" + s, (4.4 * way, -1, 2), ((4.4 + x) * way, y, .8), .9, "black", .2)
        strand("foot_" + s, (4.4 * way, 0, 2), (4.4 * way, -4, .8), .9, "black_light", .2)
        rope("upper_arm_" + s, (7.6 * way, 0, 62), (9.4 * way, -.6, 45), 1.0, 1.3)
        rope("forearm_" + s, (9.4 * way, -.6, 46), (9 * way, 1, 27), .9, 1.2)
        f.ball("forearm_" + s, "black", (9.4 * way, -.6, 45.5), (2, 2, 2))
        f.ball("hand_" + s, "black", (9 * way, 1, 26), (1.8, 2.2, 2.4))
        for y, low in ((-2.4, 13), (-.6, 9), (1.4, 8), (3.2, 12)):       # fingers as long as a hand and a half
            strand("hand_" + s, (9 * way, 1 + y * .4, 26), ((9 + abs(y) * .2) * way, 1 + y, low), .8, "black_light" if y in (-.6, 3.2) else "black", .5, 1.2, y)
        rope("chest", (1 * way, -.6, 63), (8 * way, 0, 62), 1.0, .8, 1, 1)
        for n in range(4):                                               # ribs of it round nothing
            z = 47 + n * 4
            for a in range(0, 180, 6):
                t = math.radians(a)
                f.ball("spine" if z < 55 else "chest", "black_light" if a % 24 == 0 else "black",
                       (way * (4 + n * .6) * math.sin(t), -3.6 * math.cos(t), z - 1.5 * math.sin(t)), (.9, .9, .9))
    rope("hips", (-4.4, 0, 39), (4.4, 0, 39), 1.3, 1.2)
    for b, a, c in (("hips", 37, 45), ("spine", 44, 56), ("chest", 55, 65), ("neck", 64, 73)):
        rope(b, (0, -.8, a), (0, -.6, c), 1.1 if b != "neck" else .8, 1.8 if b != "neck" else 1.0, 1)
    # Its head: a knot of the same, two white points and a gash.
    f.ball("head", "black", (0, 0, 79), (4.8, 5, 7), power=2.3)
    for n in range(16):
        t, z = f.rng.random() * 6.28, 73 + f.rng.random() * 12
        strand("head", (4.4 * math.cos(t), 4.6 * math.sin(t), z), (4.2 * math.cos(t + 1.6), 4.4 * math.sin(t + 1.6), z + f.rng.uniform(-4, 4)), .8,
               f.rng.choice(("black_light", "black_dark", "wet")), .4)
    for at, step, n in (((2, -2, 85), (.5, -.2, .8), 5), ((-3, -1, 84), (-.6, .1, .7), 6), ((0, -4, 82), (0, -.8, .5), 5), ((-4, 0, 76), (-.9, -.2, -.1), 4)):
        f.tuft("black_light", at, step, n, 2)
    for s in (1, -1):
        f.on_front("head", "hole", *((f.side(s, x), k) for x in (1, 2, 3) for k in (79, 80, 81)))
        f.on_front("head", "white", (f.side(s, 2), 80), (f.side(s, 1), 80), (f.side(s, 2), 81))
    f.on_front("head", "hole", *((x, 75) for x in range(-2, 2)), (-3, 76), (2, 76))
    f.stains("black", "wet", 60, 1)
    return f


def clown():
    f = Body({"face": "ece6da", "face_dark": "cdc5b6", "stain": "a79a80", "nose": "cf2f28", "nose_light": "f2685a", "red": "b8221f", "eye": "1a1416", "white": "f6f1e2",
              "glint": "ffe9a0", "tooth": "d8c98f", "gap": "3a0d0d", "hair": "d9622b", "hair_dark": "b3481b", "hair_light": "ee8246", "blue": "3c62b4",
              "blue_dark": "2b488a", "blue_light": "5a80cf", "yellow": "dcb93a", "yellow_dark": "b59324", "yellow_light": "efd161", "ruff": "e6dfd0",
              "ruff_dark": "bdb39f", "glove": "e6e0d3", "glove_dark": "c2b9a6", "shoe": "b3241f", "shoe_dark": "851714", "shoe_light": "d8483c", "sole": "e0d8c4", "band": "28334f",
              "hat": "2f3f74", "hat_dark": "222e57"}, ("white",), ("glint",), seed=56)
    suit = (lambda i, j, k: "blue" if (i >= 0) == (k > 42) else "yellow")       # in halves, the trousers the other way round
    f.legs(suit, "shoe", "sole", top=7, w=.2)
    f.bones["foot_R"] = {}
    f.tube("foot_R", "sole", (0, 1), (6.2, 5, 5.4, 10.4), power=2.8)           # shoes far too long
    f.tube("foot_R", "shoe", (1, 4), (6.2, 5, 5, 10), (6.2, 4, 4.4, 8), power=2.8)
    f.ball("foot_R", "shoe", (6.2, 10.4, 3), (5, 4.6, 4.4), power=2.4, where=lambda i, j, k: k > 0)
    f.tube("foot_R", "shoe", (4, 7), (5.8, 0, 4, 4.6), power=3)
    f.box("foot_R", "shoe_light", (4, 8), (12, 14), (5, 7))
    for j in (3, 5):
        f.box("foot_R", "sole", (4, 8), (j, j + 1), (5, 6))
    for k in (7, 8):
        f.tube("shin_R", "ruff", (k, k + 1), (5.75, 0, 6.6 - k % 2, 6.8 - k % 2), power=2.4)
    f.mirror()
    f.trunk(suit, suit, w=.6, d=.6, belly=1.6)
    f.arms("blue", "face", to=36, glove="glove", w=.3)
    f.tube("forearm_R", "ruff", (36, 38), (13.5, 0, 5.6, 5.8), power=2.4)
    for b in ("upper_arm", "forearm", "hand"):
        f.bones[b + "_L"] = {(-1 - i, j, k): {"blue": "yellow"}.get(c, c) for (i, j, k), c in f.bones[b + "_R"].items()}
    for b in ("shin", "thigh"):                        # mirrored colours of the legs
        f.bones[b + "_L"] = {c: {"yellow": "blue"}.get(v, v) for c, v in f.bones[b + "_L"].items()}
    f.dye(None, lambda i, j, k: "blue_dark" if (i + j) % 6 == 0 else "blue", lambda *c: True, ("blue",))
    for at in ((-6, 29), (5, 24), (-5, 16), (6, 14)):     # dots on the trousers
        b = ("thigh_" if at[1] > 20 else "shin_") + ("R" if at[0] >= 0 else "L")
        f.on_front(b, "red", *((at[0] + x, at[1] + z) for x in range(-1, 2) for z in range(-1, 2) if abs(x) + abs(z) < 2))
        f.on_front(b, "red", *((at[0] + x, at[1] + z) for x in range(-1, 2) for z in range(-1, 2) if abs(x) + abs(z) < 2), back=True)
    for k in (46, 52, 58):                              # pompons
        b = "chest" if k > 54 else "spine"
        f.ball(b, "red", (0, 8.6 + (k < 50), k + .5), (2.6, 2.4, 2.6))
    for z, r in ((62, 11), (63, 12), (64, 11), (65, 9.6), (66, 10.4), (67, 9)):          # the ruff, in folds
        f.tube("chest", lambda i, j, k: "ruff_dark" if int(math.atan2(j + .5, i + .5) * 7 + 30) % 2 else "ruff", (z, z + 1), (0, 0, r, r - 1.4), power=2.1)
    f.skull("face", jaw=6.2, rx=8.4)
    for s in (1, -1):                                   # black diamonds round small eyes that shine
        f.on_front("head", "band", *((f.side(s, x), k) for x in range(1, 7) for k in range(72, 85) if abs(x - 3.5) * 1.6 + abs(k - 78) * .7 < 4.8))
        f.on_front("head", "white", *((f.side(s, x), k) for x in range(2, 6) for k in (77, 78, 79)))
        f.on_front("head", "eye", *((f.side(s, x), k) for x in (3, 4) for k in (77, 78)))
        f.on_front("head", "glint", (f.side(s, 3), 78))
        f.on_front("head", "red", *((f.side(s, 7), k) for k in (70, 71, 72, 73)), (f.side(s, 6), 70))
    f.ball("head", "nose", (0, 9, 74.6), (2.5, 2.4, 2.4))
    f.put("head", "nose_light", (-1, 10, 75), (0, 10, 75))
    f.on_front("head", "red", *((x, k) for x in range(-7, 7) for k in range(67, 73) if abs(x + .5) < 7 and k < 70 + abs(x + .5) * .45 and k > 65.6 + abs(x + .5) * .45))
    for x in range(-5, 5):
        k = 68 + round(abs(x + .5) * .4)
        f.on_front("head", "tooth" if x % 2 else "gap", (x, k), (x, k + 1))
    # Tufts of orange curls over the ears and behind, a bald crown, a tiny hat askew.
    for way in (1, -1):
        for at, r in (((11, -2, 80), 4.4), ((11.5, -3, 75), 3.8), ((10, -4, 84), 3.6), ((8, -8, 78), 4.2), ((13.4, -1, 78), 3)):
            f.ball("head", "hair", (at[0] * way, *at[1:]), (r, r, r), power=2.2)
    for at, r in (((4, -9, 80), 4), ((-4, -9, 80), 4), ((0, -9, 76), 4)):
        f.ball("head", "hair", at, (r, r * .8, r), power=2.2)
    f.dye(("head",), "hair_dark", lambda i, j, k: noise(i // 2, j // 2, k // 2) < .3, ("hair",))
    f.dye(("head",), "hair_light", lambda i, j, k: noise(i // 2, j // 2, k // 2) > .78, ("hair",))
    f.tube("head", "hat", (87, 88), (3, 0, 5.6, 5.6))
    f.tube("head", "hat", (88, 94), (3, 0, 3.6, 3.6), (4, 0, 3.2, 3.2))
    f.over(("head",), "red", lambda i, j, k: k in (88, 89) and math.hypot(i - 2.5, j + .5) < 4.4)
    f.stains("face", "face_dark", 14, 1.6)
    f.stains("face", "stain", 5, 1.2)
    f.stains("ruff", "stain", 8, 1.2)
    f.stains("glove", "glove_dark", 8, 1.4)
    f.stains("yellow", "yellow_dark", 18, 2)
    f.stains("yellow", "yellow_light", 12, 1.8)
    f.stains("blue", "blue_light", 12, 1.8)
    f.stains("shoe", "shoe_dark", 8, 1.5)
    return f


def smiler():
    """Nothing but a dark that has two eyes and a grin; its back is ragged smoke."""
    f = Body({"dark": "121216", "dark_light": "1f1f26", "dark_deep": "08080a", "glow": "f6f6ea", "glow_dark": "b9bba8", "gum": "2a2226"}, (), ("glow", "glow_dark"), seed=57)
    f.ball("head", "dark", (0, 0, 75), (14, 11.6, 14), power=3)
    for _ in range(90):                        # wisps that trail up and behind
        t, p = f.rng.uniform(0, 6.28), f.rng.uniform(-1.1, 1.3)
        d = (math.cos(t) * math.cos(p), math.sin(t) * math.cos(p), math.sin(p))
        if d[1] > .3:
            continue
        f.tuft(f.rng.choice(("dark", "dark_light", "dark_deep")), (d[0] * 12.6, d[1] * 10.4, 75 + d[2] * 12.6), (d[0] * .6, d[1] * .7 - .3, .5 + d[2] * .4),
               f.rng.uniform(3, 7), f.rng.choice((2, 3, 4)))
    for s in (1, -1):
        for x in range(2, 10):
            for k in range(77, 85):
                if math.hypot(x - 5.5, k - 80.5) < 4.1:
                    f.on_front("head", "glow_dark" if math.hypot(x - 5.5, k - 80.5) > 3.6 else "glow", (f.side(s, x), k))
    for x in range(-12, 12):                   # upper teeth on the head, the lower ones on the jaw
        k = 68 + round((x + .5) ** 2 * .055)
        edge = x % 3 == 0
        if abs(x + .5) < 11:
            f.on_front("head", "dark_deep" if edge else "glow", *((x, k + n) for n in range(1, 4)))
            f.on_front("head", "glow_dark" if not edge else "dark_deep", (x, k + 3))
            y = f.front("head", x, k + 1)
            f.cut("head", lambda i, j, z: i == x and j > y - 3 and k - 4 < z <= k)
            for n in range(1, 5):
                f.box("jaw", "gum" if n == 4 or edge else "glow", (x, x + 1), (y - 2, y), (k - n, k - n + 1))
    f.box("jaw", "dark_deep", (-11, 11), (2, 8), (64, 69))
    f.cut("jaw", lambda i, j, k: k < 64 + (i + .5) ** 2 * .05 and f.bones["jaw"][(i, j, k)] == "dark_deep")
    return f


INFERNO, YAFPS, BACKROOMS = "games/inferno/mods/inferno/", "games/yafps/mods/yafps_game/", "games/backrooms/mods/backrooms/"
WALKER = {"hips": "hips", "spine": "torso", "chest": "torso", "neck": "head", "head": "head"}
MONSTERS = {
    "skeleton": {"make": skeleton, "model": "mods/mobs/skeleton", "keep": ("bow", "bow_string", "arrow")},
    "brute": {"make": brute, "model": INFERNO + "brute"},
    "ghoul": {"make": ghoul, "model": YAFPS + "ghoul", "rig": "gunner", "size": .0226, "keep": ("gunmetal", "steel", "wood", "flash")},
    "imp": {"make": imp, "model": YAFPS + "imp", "rig": "straight", "size": .0221, "keep": ("fire_outer",)},
    "bacteria": {"make": bacteria, "model": BACKROOMS + "bacteria", "rig": "straight", "size": .0252, "names": WALKER, "sides": ("_l", "_r")},
    "clown": {"make": clown, "model": BACKROOMS + "clown", "rig": "straight", "size": .0255, "names": WALKER, "sides": ("_l", "_r")},
    "smiler": {"make": smiler, "model": BACKROOMS + "smiler"},
}
