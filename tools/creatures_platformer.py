"""The platform game's creatures in cubes (creature_cubes.py), after the sheets platformer and platformer2 in
../CubesAndPortals-extra/concepts: rigid models with no bones, which the mod moves and turns whole. Each is drawn
standing at rest, i to its right, j ahead (the way it goes), k up, the origin under its middle on the ground; the
game sees them from the side, so a profile matters as much as a face. Each but the seed is on a few bones with
one loop (creature_cubes.write_animated) that the game plays whatever the creature does: the mod moves it whole.

    sprout        a round cactus on two brown feet, a pink flower on top           1.2 m
    spikeshell    a ball of red spikes over a beige face, crawling on four feet    1.0 m
    buzzer        a purple beetle on two clear wings, yellow eyes, a stinger       0.9 m
    spitter       a teal pod on a stem, its mouth open on teeth and seeds; it      1.4 m
                  lives in a pipe and comes up out of it to spit
    seed          what a spitter spits: a round cream seed, brown banded, a leaf   0.36 m
    furnace       the castle's boss: an iron stove on two legs, a grate of teeth   3.2 m
                  over embers, slit eyes; furnace_cold is it with its fire out
"""
import math

from creature_cubes import Body
from species_cubes import noise

MODELS = "games/platformer/mods/platformer_core/"


def eye(f, colour, at, r, glint=None):
    """A round eye on the face, ahead, and a glint up and out in it."""
    f.on_front("body", colour, *((i, k) for i in range(math.floor(at[0] - r), math.ceil(at[0] + r))
                                 for k in range(math.floor(at[1] - r * 1.2), math.ceil(at[1] + r * 1.2))
                                 if math.hypot(i + .5 - at[0], (k + .5 - at[1]) / 1.2) < r))
    if glint:
        f.on_front("body", glint, (math.floor(at[0] + r * .35), math.floor(at[1] + r * .45)))


def sprout():
    f = Body({"cactus": "4f9a3a", "cactus_dark": "3a7a2c", "cactus_light": "66b04a", "rib": "2f6a26", "spine": "efe6c2",
              "foot": "7a4a2a", "foot_dark": "5e371d", "petal": "f39ac0", "petal_dark": "d9739f", "heart": "ffd84a",
              "eye": "1a1412", "glint": "ffffff", "mouth": "3a1a14", "cheek": "e98a8a"}, ("eye", "glint", "mouth"), seed=71)
    f.ball("body", "cactus", (0, 0, 34), (14.5, 13.5, 24), power=2.3)
    # Ribs down it, round about, darker between.
    f.dye(("body",), "rib", lambda i, j, k: int((math.atan2(j + .5, i + .5) / math.pi * 6 + 12) * 2) % 4 == 0 and 14 < k < 54,
          ("cactus",))
    f.dye(("body",), "cactus_dark", lambda i, j, k: k < 16, ("cactus",))
    f.dye(("body",), "cactus_light", lambda i, j, k: k > 50, ("cactus",))
    for s in (1, -1):                                  # stubby arms, up at the elbow
        f.limb("body", "cactus", (12 * s, 0, 30), (18 * s, 0, 30), 4, 3.6)
        f.limb("body", "cactus", (18 * s, 0, 30), (18 * s, 0, 37), 3.6, 3)
        f.box("body", "foot", (min(3 * s, 11 * s), max(3 * s, 11 * s) + 1), (-6, 9), (0, 9))
        f.box("body", "foot_dark", (min(3 * s, 11 * s), max(3 * s, 11 * s) + 1), (-6, 10), (0, 2))
    f.rounded(("foot", "foot_dark"), 2)
    # Spines: pale tufts here and there, three cubes out.
    for n in range(46):
        a, z = noise(n, 3) * math.tau, 14 + noise(n, 9) * 38
        r = 14.5 * max(0.0, 1 - abs((z - 34) / 24) ** 2.3) ** (1 / 2.3)
        if r < 4 or (math.cos(a) > .3 and abs(math.sin(a)) < .55 and 30 < z < 44):    # none over the face
            continue
        c, s_ = math.cos(a), math.sin(a)
        for t in range(1, 4):
            f.put("body", "spine", (math.floor((r + t) * s_ * -1), math.floor((r + t) * c), math.floor(z)))
    eye(f, "eye", (-5, 39), 2.6, "glint")
    eye(f, "eye", (5, 39), 2.6, "glint")
    f.on_front("body", "mouth", *((i, 33) for i in range(-2, 2)), (-3, 34), (2, 34))
    f.on_front("body", "cheek", (-9, 35), (-8, 35), (8, 35), (9, 35))
    # A flower on top.
    for n in range(6):
        a = n / 6 * math.tau
        f.ball("body", "petal", (4.5 * math.cos(a), 4.5 * math.sin(a), 59), (3, 3, 1.6))
    f.dye(("body",), "petal_dark", lambda i, j, k: k == 58, ("petal",))
    f.ball("body", "heart", (0, 0, 60), (2.2, 2.2, 1.6))
    return f


def spikeshell():
    f = Body({"red": "c8332b", "red_dark": "9c2420", "red_light": "e04a3a", "tip": "f0d7b8", "face": "e7c49a",
              "face_dark": "cfa67a", "eye": "1a1412", "glint": "ffffff", "brow": "5a1c18", "nose": "8a4a3a",
              "foot": "d8b088", "mouth": "4a1a14"}, ("eye", "glint", "brow", "mouth"), seed=72)
    f.ball("body", "red", (0, -2, 24), (19, 19, 19))
    # The face and belly, beige, ahead and under.
    f.ball("body", "face", (0, 8, 18), (14, 12, 13), where=lambda i, j, k: j > 4 or k < 12)
    f.dye(("body",), "face_dark", lambda i, j, k: k < 9, ("face",))
    # Spikes all over the back and sides: cones from the shell, on a spiral.
    n_all = 120
    for n in range(n_all):
        z = 1 - (n + .5) / n_all * 1.6
        if z < -.45:
            break
        r, a = math.sqrt(1 - z * z), n * 2.39996
        d = (r * math.cos(a), r * math.sin(a), z)
        if d[1] > .55 and d[2] < .45:                   # leave the face open
            continue
        base = (d[0] * 16, -2 + d[1] * 16, 24 + d[2] * 16)
        long_ = 8 + noise(n, 5) * 3
        for t in range(0, round(long_ * 2) + 1):          # a cone, thick at the shell, a pale point
            u = t / 2
            r = 2.8 * (1 - u / long_) + .45
            f.ball("body", "tip" if u > long_ - 2.2 else "red_dark" if n % 3 == 0 else "red",
                   [b_ + d_ * u for b_, d_ in zip(base, d)], (r, r, r))
    for s in (1, -1):
        eye(f, "eye", (6.5 * s - .5, 21), 2.4, "glint")
        f.on_front("body", "brow", *((round(6.5 * s + t * s) - (1 if s < 0 else 0), 25 + (t if t > 0 else 0) // 2)
                                     for t in range(-3, 4)))
        f.box("body", "foot", (min(4 * s, 12 * s), max(4 * s, 12 * s)), (4, 12), (0, 4))
        f.box("body", "foot", (min(5 * s, 12 * s), max(5 * s, 12 * s)), (-12, -4), (0, 4))
    f.on_front("body", "nose", (-1, 17), (0, 17), (-1, 18), (0, 18))
    f.on_front("body", "mouth", *((i, 14) for i in range(-3, 3)))
    return f


def buzzer():
    f = Body({"shell": "7a3ab0", "shell_dark": "5a2788", "shell_light": "9a58cc", "shine": "d6b2f2", "belly": "4a2468",
              "head": "4c2470", "eye": "ffd23a", "pupil": "2a1236", "leg": "2e1a3c", "wing": "cfe6f4", "wing_dark": "a9cde6",
              "vein": "8fb6d6", "sting": "f0e0a0", "sting_dark": "c9b070"}, ("eye", "pupil"), seed=73)
    # The shell, long along j, and its head ahead.
    f.ball("body", "shell", (0, -3, 24), (13, 17, 12), power=2.2)
    f.ball("body", "belly", (0, -3, 18), (11, 15, 7), where=lambda i, j, k: k < 19)
    f.dye(("body",), "shell_dark", lambda i, j, k: abs(i + .5) < 1.2 and k > 22, ("shell",))   # where its wing cases meet
    f.dye(("body",), "shine", lambda i, j, k: 4 < i < 8 and -10 < j < -2 and k > 31, ("shell",))
    f.ball("body", "head", (0, 15, 22), (9, 7, 8))
    for s in (1, -1):
        f.ball("body", "eye", (5 * s, 19, 24), (3.6, 3, 4))
        f.ball("body", "pupil", (6 * s, 21.4, 24), (1.6, 1.2, 2))
        f.limb("body", "leg", (3 * s, 21, 29), (6 * s, 25, 36), 1, .8)            # feelers
        for y in (6, -2, -10):                                                     # three legs a side, under it
            f.limb("body", "leg", (8 * s, y, 15), (13 * s, y + 2, 8), 1.2, 1)
            f.limb("body", "leg", (13 * s, y + 2, 8), (12 * s, y + 4, 2), 1, .8)
        # Two clear wings up from its back, spread out and back, a V seen from ahead or aside.
        for k in range(0, 22):
            out = 8 + k * 1.15
            for j in range(-20, 6):
                w = (j + 7) / 13
                if w * w + ((k - 11) / 11) ** 2 <= 1.0:
                    col = "vein" if (j + k) % 9 == 0 else "wing_dark" if k < 4 else "wing"
                    f.put("body", col, (math.floor(out * s), j, 30 + k))
    f.tuft("sting", (0, -19, 22), (0, -1.6, -.3), 5, 4, "body", tip="sting_dark", curl=0)
    return f


def spitter():
    f = Body({"pod": "1f6a62", "pod_dark": "174f4a", "pod_light": "2a8278", "spot": "e8892e", "spot_dark": "c86a1e",
              "maw": "8a2030", "maw_dark": "5a1220", "tooth": "f4eedc", "seed": "efe2b8", "stem": "4f9a3a",
              "stem_dark": "3a7a2c", "leaf": "56a83e", "leaf_dark": "3f8a2e", "leaf_vein": "8ccf64"}, ("tooth",), seed=74)
    f.tube("body", "stem", (0, 40), (0, 0, 4, 4), (0, 0, 3.4, 3.4), power=2.2)
    f.dye(("body",), "stem_dark", lambda i, j, k: (k // 3) % 3 == 0, ("stem",))
    # Four big leaves out of the stem, crossed, curling up at the ends.
    for n in range(4):
        a = math.pi / 4 + n * math.pi / 2
        c, s = math.cos(a), math.sin(a)
        for t in range(0, 26):
            w = 8 * math.sin(math.pi * min(1.0, (t + 1) / 26)) ** .7
            z = 22 + t * .35 + (t / 25) ** 2 * 8
            for u in range(-math.ceil(w), math.ceil(w) + 1):
                if abs(u) > w:
                    continue
                x, y = c * (3 + t) - s * u, s * (3 + t) + c * u
                col = "leaf_vein" if u == 0 else "leaf_dark" if abs(u) > w - 1.2 else "leaf"
                for h in (0, 1):
                    f.put("body", col, (math.floor(x), math.floor(y), math.floor(z - abs(u) * .25) + h))
    # A collar of leaves under the pod.
    f.tube("body", "leaf_dark", (38, 41), (0, 0, 9, 9), (0, 0, 12, 12), power=2)
    # The pod, its mouth a wedge open ahead.
    cz = 54
    f.ball("body", "pod", (0, 0, cz), (15, 15, 15), power=2.1)
    gap = lambda i, j, k: j > -6 and abs(k + .5 - cz) < 1 + (j + 6) * .45     # noqa: E731
    f.cut("body", gap)
    # The inside of the mouth, dark red, and the seeds down in it; teeth along both lips.
    f.dye(("body",), "maw", lambda i, j, k: any(gap(i + a, j + b, k + c)
                                                 for a, b, c in ((0, 0, 1), (0, 0, -1), (0, 1, 0))), ("pod",))
    f.dye(("body",), "maw_dark", lambda i, j, k: j < 0, ("maw",))
    # The lips' edge round the jaws, dark, so the mouth shows from aside too.
    f.dye(("body",), "maw", lambda i, j, k: abs(abs(i + .5) - 14) < 1.2 and gap(i, j, k + 1) or abs(abs(i + .5) - 14) < 1.2 and gap(i, j, k - 1),
          ("pod",))
    for i, k in ((-4, cz), (2, cz), (-1, cz - 1), (5, cz + 1)):
        f.ball("body", "seed", (i, -4, k), (1.6, 1.6, 1.3))
    # Teeth all along both jaws, pointing in.
    for sign in (1, -1):
        for j in range(-2, 15, 3):
            lip = cz + sign * (1 + (j + 6) * .45)
            w = math.floor(math.sqrt(max(0, 15 ** 2 - j ** 2 - (lip - cz) ** 2)))
            for i in range(-w + 1, w, 3):
                for t in range(3):
                    f.put("body", "tooth", (i, j, math.floor(lip - sign * (t + .5))))
    f.dye(("body",), "pod_light", lambda i, j, k: k > cz + 9, ("pod",))
    f.dye(("body",), "pod_dark", lambda i, j, k: k < cz - 10, ("pod",))
    # Orange spots, round about the top.
    for n in range(14):
        a, z = n * 2.39996, cz + 2 + (n % 5) * 2.4
        r = 15 * math.sqrt(max(0.0, 1 - ((z - cz) / 15) ** 2))
        if math.sin(a) > .4 and z < cz + 7:
            continue
        at = (r * math.cos(a), r * math.sin(a), z)
        f.dye(("body",), "spot", lambda i, j, k, at=at: math.dist((i + .5, j + .5, k + .5), at) < 2.3, ("pod", "pod_light"))
    return f


def seed():
    f = Body({"seed": "efe2b8", "seed_dark": "d8c690", "band": "8a5a2e", "band_dark": "6a4220", "leaf": "56a83e",
              "leaf_dark": "3f8a2e", "eye": "1a1412", "glint": "ffffff"}, ("eye", "glint"), seed=75)
    f.ball("body", "seed", (0, 0, 8), (8, 8, 8))
    f.dye(("body",), "seed_dark", lambda i, j, k: k < 3, ("seed",))
    f.dye(("body",), "band", lambda i, j, k: k in (6, 7), ("seed",))
    for n in range(5):
        a = n / 5 * math.tau
        f.tuft("leaf", (0, 0, 15), (math.cos(a), math.sin(a), .4), 4.5, 3, "body", tip="leaf_dark", curl=-.8)
    f.box("body", "leaf_dark", (-1, 1), (-1, 1), (15, 19))
    return f


def furnace(hot=True):
    """In cubes of 4 cm."""
    # Lighter than iron is, or the castle's dark wall swallows it: warm when lit, grey-blue when out.
    iron = ("7a625a", "5e4a44", "8e766c", "b49a8a") if hot else ("7a8698", "626e80", "8e9aac", "aab6c6")
    f = Body({"iron": iron[0], "iron_dark": iron[1], "iron_light": iron[2], "rivet": iron[3], "grate": "1a1b1d",
              "tooth": "4a4c52" if hot else "7a8494", "ember": "ff8a1e", "ember_hot": "ffd04a", "coal": "6a2a10",
              "eye": "ffb43a", "eye_hot": "fff0a0", "lid": iron[1], "hole": "151618", "smoke": "c8ccd2", "smoke_dark": "9aa0a8",
              "sole": "1e1f22"}, ("rivet", "grate", "hole"), ("ember", "ember_hot", "eye", "eye_hot") if hot else (), seed=76)
    # The stove: a box, its edges bevelled, a lip round the top.
    f.box("body", "iron", (-27, 27), (-19, 19), (16, 66))
    f.rounded(("iron",), 2)
    f.box("body", "iron_dark", (-29, 29), (-21, 21), (64, 68))
    f.box("body", "iron_dark", (-28, 28), (-20, 20), (16, 19))
    f.rounded(("iron_dark",), 2)
    f.dye(("body",), "iron_light", lambda i, j, k: k in (40, 41), ("iron",))   # a seam round its middle
    # Rivets along every edge.
    f.over(("body",), "rivet", lambda i, j, k: (k in (21, 62) and (i + j) % 6 == 0) or
           ((abs(i + .5) > 25 and abs(j + .5) > 17) and k % 6 == 0 and 20 < k < 63))
    # The chimney, round, with its lip.
    f.tube("body", "iron", (68, 80), (0, -2, 7, 7), power=2)
    f.tube("body", "iron_dark", (80, 84), (0, -2, 9, 9), power=2)
    f.tube("body", "hole", (81, 84), (0, -2, 6, 6), power=2)
    # The mouth: a grate of teeth over embers, or over the dark when its fire is out.
    f.cut("body", lambda i, j, k: abs(i + .5) < 17 and 24 < k < 46 and j > 13)
    f.box("body", "coal", (-17, 17), (13, 16), (25, 46))
    if hot:
        f.dye(("body",), "ember", lambda i, j, k: j == 15 and 25 <= k < 46 and noise(i, k) < .7, ("coal",))
        f.dye(("body",), "ember_hot", lambda i, j, k: j == 15 and 25 <= k < 38 and noise(i + 7, k) < .45, ("coal", "ember"))
    else:
        f.dye(("body",), "hole", lambda i, j, k: j == 15, ("coal",))
    for i in range(-17, 17):
        if i % 6 in (0, 1):
            f.box("body", "grate", (i, i + 2), (16, 18), (25, 46))
    f.box("body", "grate", (-18, 18), (16, 19), (34, 36))
    for i in range(-15, 16, 6):                       # teeth down from the top and up from the bottom
        for t in range(5):
            f.box("body", "tooth", (i - 2 + t // 2, i + 2 - t // 2), (17, 19), (45 - t, 46 - t))
            f.box("body", "tooth", (i - 2 + t // 2, i + 2 - t // 2), (17, 19), (25 + t, 26 + t))
    # Two slit eyes, slanted in: lit, or shut and dark.
    for s in (1, -1):
        for t in range(10):
            i = s * (6 + t)
            lo = 53 + (t // 3 if hot else 0)
            f.box("body", ("eye_hot" if t > 6 else "eye") if hot else "lid", (min(i, i + s), max(i, i + s)),
                  (18, 20), (lo, lo + (3 if hot else 2)))
        # Arms: short and thick, a block for a hand.
        f.box("body", "iron", (min(27 * s, 34 * s), max(27 * s, 34 * s)), (-6, 6), (40, 54))
        f.box("body", "iron_dark", (min(30 * s, 37 * s), max(30 * s, 37 * s)), (-7, 7), (32, 42))
        # Legs, and a sole under each.
        f.box("body", "iron_dark", (min(6 * s, 20 * s), max(6 * s, 20 * s)), (-8, 8), (4, 16))
        f.box("body", "iron", (min(5 * s, 21 * s), max(5 * s, 21 * s)), (-10, 13), (0, 5))
        f.box("body", "sole", (min(5 * s, 21 * s), max(5 * s, 21 * s)), (-10, 13), (0, 1))
    f.rounded(("iron_dark", "iron"), 3)
    if not hot:                                        # a wisp of smoke out of the chimney
        for k in range(84, 96):
            x = math.sin(k * .5) * 2
            f.ball("body", "smoke" if k % 4 else "smoke_dark", (x, -2, k), (2.2 - (k - 84) * .1, 2, .8))
    return f


def split(f, rules):
    """Moves the body's cubes to bones of their own: the first rule (bone, where(i, j, k, colour)) that takes one."""
    for c, col in list(f.bones["body"].items()):
        for bone, where in rules:
            if where(*c, col):
                del f.bones["body"][c]
                f.bones.setdefault(bone, {})[c] = col
                break
    return f


def wave(t, n=1, phase=0.0):
    """-1..1 round the loop, n times."""
    return math.sin((t * n + phase) * math.tau)


I, J, K = (1, 0, 0), (0, 1, 0), (0, 0, 1)    # turns about the creature's right, ahead and up


def sprout_rigged():
    return split(sprout(), [
        ("foot_R", lambda i, j, k, c: k < 10 and i >= 2), ("foot_L", lambda i, j, k, c: k < 10 and i <= -3),
        ("arm_R", lambda i, j, k, c: i >= 15 and 24 < k < 42), ("arm_L", lambda i, j, k, c: i <= -16 and 24 < k < 42),
        ("flower", lambda i, j, k, c: k >= 57)])


SPROUT_LOOP = {  # a waddle, its feet stepping, its arms up and down, the flower nodding
    "joints": [("body", None, (0, 0, 0)), ("foot_R", "body", (7, 1, 10)), ("foot_L", "body", (-7, 1, 10)),
               ("arm_R", "body", (14, 0, 30)), ("arm_L", "body", (-14, 0, 30)), ("flower", "body", (0, 0, 57))],
    "length": 0.6,
    "keys": {
        "body": lambda t: ([(J, 5 * wave(t))], (0, 0, abs(wave(t)) * 1.5)),
        "foot_R": lambda t: ([(I, 28 * wave(t))], (0, 0, max(0.0, wave(t)) * 2)),
        "foot_L": lambda t: ([(I, -28 * wave(t))], (0, 0, max(0.0, -wave(t)) * 2)),
        "arm_R": lambda t: ([(J, 18 * wave(t, 2))], (0, 0, 0)),
        "arm_L": lambda t: ([(J, 18 * wave(t, 2))], (0, 0, 0)),
        "flower": lambda t: ([(I, 10 * wave(t, 1, .25)), (J, -6 * wave(t))], (0, 0, 0)),
    }}


def spikeshell_rigged():
    return split(spikeshell(), [
        ("foot_FR", lambda i, j, k, c: k < 4 and i >= 0 and j >= 0), ("foot_FL", lambda i, j, k, c: k < 4 and i < 0 and j >= 0),
        ("foot_BR", lambda i, j, k, c: k < 4 and i >= 0 and j < 0), ("foot_BL", lambda i, j, k, c: k < 4 and i < 0 and j < 0)])


SPIKE_LOOP = {  # a scuttle: four feet, two by two, the shell rolling a little on them
    "joints": [("body", None, (0, 0, 0)), ("foot_FR", "body", (8, 8, 4)), ("foot_FL", "body", (-8, 8, 4)),
               ("foot_BR", "body", (8, -8, 4)), ("foot_BL", "body", (-8, -8, 4))],
    "length": 0.5,
    "keys": {
        "body": lambda t: ([(I, 4 * wave(t, 2)), (J, 3 * wave(t))], (0, 0, abs(wave(t)) * 1.2)),
        "foot_FR": lambda t: ([(I, 30 * wave(t))], (0, 0, 0)),
        "foot_BL": lambda t: ([(I, 30 * wave(t))], (0, 0, 0)),
        "foot_FL": lambda t: ([(I, -30 * wave(t))], (0, 0, 0)),
        "foot_BR": lambda t: ([(I, -30 * wave(t))], (0, 0, 0)),
    }}

WINGS = ("wing", "wing_dark", "vein")


def buzzer_rigged():
    return split(buzzer(), [("wing_R", lambda i, j, k, c: c in WINGS and i > 0),
                            ("wing_L", lambda i, j, k, c: c in WINGS and i < 0)])


BUZZER_LOOP = {  # wings a blur, four beats to the loop, the body bobbing once
    "joints": [("body", None, (0, 0, 0)), ("wing_R", "body", (8, -4, 30)), ("wing_L", "body", (-9, -4, 30))],
    "length": 0.6,
    "keys": {
        "body": lambda t: ([(I, 6 * wave(t))], (0, 0, 2 * wave(t))),
        "wing_R": lambda t: ([(J, -38 * wave(t, 5))], (0, 0, 0)),
        "wing_L": lambda t: ([(J, 38 * wave(t, 5))], (0, 0, 0)),
    }}

POD = 54


def spitter_rigged():
    lip = lambda j: POD - (1 + (j + 6) * .45)       # noqa: E731
    return split(spitter(), [
        ("jaw", lambda i, j, k, c: k >= 42 and j >= -6 and k + .5 < POD and (k + .5 <= lip(j) + 1 or c == "tooth" and k < POD)),
        ("head", lambda i, j, k, c: k >= 42)])


SPITTER_LOOP = {  # chomping, swaying on its stem
    "joints": [("body", None, (0, 0, 0)), ("head", "body", (0, 0, 40)), ("jaw", "head", (0, -6, POD))],
    "length": 1.2,
    "keys": {
        "body": lambda t: ([(J, 4 * wave(t))], (0, 0, 0)),
        "head": lambda t: ([(I, 6 * wave(t, 1, .2)), (K, 14 * wave(t))], (0, 0, 0)),
        "jaw": lambda t: ([(I, -9 - 9 * wave(t, 3))], (0, 0, 0)),
    }}


def furnace_rigged(hot=True):
    return split(furnace(hot), [
        ("leg_R", lambda i, j, k, c: k < 16 and i >= 0), ("leg_L", lambda i, j, k, c: k < 16 and i < 0),
        ("arm_R", lambda i, j, k, c: i >= 27 and 30 < k < 56), ("arm_L", lambda i, j, k, c: i <= -28 and 30 < k < 56)])


FURNACE_LOOP = {  # a heavy walk: legs and arms swinging, the stove bumping on each step
    "joints": [("body", None, (0, 0, 0)), ("leg_R", "body", (13, 0, 16)), ("leg_L", "body", (-13, 0, 16)),
               ("arm_R", "body", (30, 0, 52)), ("arm_L", "body", (-31, 0, 52))],
    "length": 1.0,
    "keys": {
        "body": lambda t: ([(J, 3 * wave(t))], (0, 0, abs(wave(t)) * 1.5)),
        "leg_R": lambda t: ([(I, 22 * wave(t))], (0, 0, 0)),
        "leg_L": lambda t: ([(I, -22 * wave(t))], (0, 0, 0)),
        "arm_R": lambda t: ([(I, -24 * wave(t)), (J, 8)], (0, 0, 0)),
        "arm_L": lambda t: ([(I, 24 * wave(t)), (J, -8)], (0, 0, 0)),
    }}


PLATFORMER = {
    "sprout": {"make": sprout_rigged, "model": MODELS + "sprout", "loop": SPROUT_LOOP},
    "spikeshell": {"make": spikeshell_rigged, "model": MODELS + "spikeshell", "loop": SPIKE_LOOP},
    "buzzer": {"make": buzzer_rigged, "model": MODELS + "buzzer", "loop": BUZZER_LOOP},
    "spitter": {"make": spitter_rigged, "model": MODELS + "spitter", "loop": SPITTER_LOOP},
    "seed": {"make": seed, "model": MODELS + "seed", "rigid": True},
    "furnace": {"make": furnace_rigged, "model": MODELS + "furnace", "loop": FURNACE_LOOP, "size": 0.04,
                "strength": 1.6},
    "furnace_cold": {"make": lambda: furnace_rigged(False), "model": MODELS + "furnace_cold", "loop": FURNACE_LOOP,
                     "size": 0.04},
}
