"""The creatures that are no people in cubes (creature_cubes.py), after the sheets beasts: each drawn on its own
bones, at their places, in cubes of the size its entry says."""
import math

from creature_cubes import Body
from ospite_clips import rig as ospite_rig
from species_cubes import noise


def spot(f, bone, colour, at, r):
    """A round spot on a face."""
    f.on_front(bone, colour, *((x, k) for x in range(math.floor(at[0] - r), math.ceil(at[0] + r)) for k in range(math.floor(at[1] - r), math.ceil(at[1] + r))
                              if math.hypot(x + .5 - at[0], k + .5 - at[1]) < r))


def pinky():
    f = Body({"skin": "c97f86", "skin_dark": "a35c66", "skin_light": "dfa0a2", "belly": "e2b6ae", "hide": "7d3f4a", "steel": "8b9196", "steel_dark": "5b6166",
              "steel_light": "b3b9bd", "rivet": "d3d7da", "light": "ff5a2a", "hoof": "4b382c", "hoof_dark": "33261e", "eye": "ffd23a", "glint": "fff7cc", "hole": "3b1a20",
              "gum": "7c2430", "gap": "3a0d14", "tooth": "ece0bd", "horn": "dccfa8", "horn_dark": "b0a078"}, (), ("eye", "glint", "light"), seed=61)
    f.ball("body", "skin", (0, 7, 41), (19.4, 15, 16), power=2.4)           # a bull's shoulders, a lighter rump
    f.ball("body", "skin", (0, -14, 38), (15, 17, 13.4), power=2.4)
    f.dye(("body",), "belly", lambda i, j, k: k < 31 and abs(i + .5) < 12)
    f.limb("body", "skin", (0, -29, 41), (0, -40, 38), 3, 1.2, (0, 0, 3))
    for s, x in ((1, 15), (-1, -15)):
        for b, y, w in (("leg_F", 14, 5.6), ("leg_B", -20, 5)):
            b, at = b + ("R" if s > 0 else "L"), x if b == "leg_F" else x * .8
            f.ball(b, "skin", (at, y + (0 if b[4] == "F" else -1), 28), (w + 1, w + 2.4, 9.6), power=2.5)
            f.tube(b, "skin", (6, 24), (at, y + (b[4] == "F"), w - 1.4, w - 1), (at, y, w - .4, w + .6), power=2.8)
            f.tube(b, "hoof", (0, 6), (at, y + 1.6, w, w + 1), (at, y + .8, w - .8, w), power=2.8)
            f.cut(b, lambda i, j, k: k < 5 and j > y + 2 and i == math.floor(at))
            f.dye((b,), "skin_dark", lambda i, j, k: k in (6, 7, 14), ("skin",))
            f.over((b,), "steel" if b[4] == "B" else "skin_dark", lambda i, j, k: 9 <= k < 13)
        # Steel let into the flanks, bolted, with a lamp.
        f.over(("body",), "steel", lambda i, j, k: i * s > 8 and -24 < j < -8 and 33 < k < 45)
        f.over(("body",), "steel_dark", lambda i, j, k: i * s > 9 and -22 < j < -10 and 36 < k < 42 and (j + 60) % 4 == 0)
        f.dye(("body",), "rivet", lambda i, j, k: i * s > 8 and j in (-23, -10) and k in (35, 43), ("steel",))
        f.dye(("body",), "light", lambda i, j, k: i * s > 8 and -12 < j < -9 and 38 < k < 41, ("steel", "steel_dark"))
        f.limb("body", "steel_dark", (14 * s, -9, 42), (16 * s, 6, 46), 1.3, 1.3, (3 * s, 0, 3))
    for n in range(9):                   # a hard hide down the back, plate on plate
        y = 18 - n * 5.4
        f.tuft("hide", (0, y, 55 - max(0, n - 2) * 1.1), (0, -.5, .7), 5, 8 - n * .5, "body", curl=0)
    f.dye(("body",), "hide", lambda i, j, k: k > 49 - max(0, -j) * .16 and abs(i + .5) < 9 + 3 * noise(j // 3), ("skin",))
    # The head: all jaws.
    f.ball("head", "skin", (0, 24, 44), (12.4, 9, 8), power=2.8)
    f.ball("head", "skin", (0, 33, 41), (11.4, 8, 6.4), power=3, where=lambda i, j, k: k >= 35)
    f.cut("head", lambda i, j, k: j > 26 and k < 36)
    f.box("head", "gum", (-10, 10), (27, 40), (35, 36))
    f.box("jaw", "skin", (-10, 10), (24, 39), (27, 32))
    f.box("jaw", "gum", (-9, 9), (25, 38), (32, 33))
    f.box("jaw", "skin_dark", (-8, 8), (25, 37), (26, 27))
    f.rounded({"skin"}, 3)
    for x in range(-9, 9, 3):
        f.box("head", "tooth", (x, x + 2), (38, 40), (33, 36))
        f.box("jaw", "tooth", (x + 1, x + 3), (37, 39), (32, 35))
    for s in (1, -1):
        for y in range(27, 37, 3):
            f.box("head", "tooth", (9, 11) if s > 0 else (-11, -9), (y, y + 2), (33, 36))
        f.box("jaw", "tooth", (8, 10) if s > 0 else (-10, -8), (36, 39), (32, 39))            # tusks
        f.on_front("head", "hole", *((f.side(s, x), k) for x in range(3, 9) for k in (45, 46, 47)))
        f.on_front("head", "eye", *((f.side(s, x), k) for x in range(4, 8) for k in (45, 46)))
        f.on_front("head", "glint", (f.side(s, 5), 46))
        f.on_front("head", "hole", *((f.side(s, x), 41) for x in (2, 3)), (f.side(s, 2), 42))
        f.box("head", "skin_dark", (2, 10) if s > 0 else (-10, -2), (30, 34), (48, 50))
        for n in range(30):
            t = n / 29
            f.ball("head", "horn_dark" if n % 6 < 2 else "horn", (s * (11 + 6 * math.sin(t * 2)), 25 + 9 * t, 48 + 9 * t * t), (2.8 * (1 - t) ** .6 + .5,) * 3)
        f.tuft("skin", (s * 12, 20, 46), (s * .9, -.4, .1), 4, 4, "head")
    f.stains("skin", "skin_dark", 60, 2.4)
    f.stains("skin", "skin_light", 44, 2)
    return f


def gazer():
    f = Body({"skin": "ad2a24", "skin_dark": "801b1a", "skin_light": "cc4434", "scale": "5f1214", "horn": "e0d2ab", "horn_dark": "b3a27a", "white": "f3ecd8", "vein": "d4786a",
              "iris": "3fd35a", "iris_dark": "1d8a38", "iris_light": "b6ffb4", "pupil": "0d1410", "gum": "6b1420", "gap": "2c070c", "tooth": "efe4c2", "tongue": "c5566a"},
             ("white",), ("iris", "iris_light"), seed=62)
    c = (0, 0, 26)
    f.ball("body", "skin", c, (24, 24, 23))
    f.cut("body", lambda i, j, k: j > 5 and abs(i + .5) < 15 and 12 <= k < 20)           # the mouth
    f.ball("body", "gap", (0, 8, 17), (14.6, 11, 7))
    f.ball("body", "tongue", (0, 14, 13.5), (6, 8, 2))
    # The jaw drops by itself, its teeth with it.
    f.ball("jaw", "skin", (0, 6, 14), (17, 18.6, 8.6), power=2.3, where=lambda i, j, k: k < 13)
    f.cut("jaw", lambda i, j, k: k > 8 and math.hypot((i + .5) / 13, (j - 7) / 13.6) < 1)
    f.over(("jaw",), "gum", lambda i, j, k: k == 12 and j > 4)
    f.dye(("body",), "gum", lambda i, j, k: j > 5 and k in (20, 21) and abs(i + .5) < 16, ("skin",))
    for n in range(-5, 6):
        a = n * .2
        x, y = 15.2 * math.sin(a), 6 + 16 * math.cos(a)
        f.tuft("tooth", (x, y - 1 + (3 if abs(n) < 4 else 2), 20), (0, 0, -1), 5 if n % 2 else 2.6, 2.2, "body", curl=0)
        f.tuft("tooth", (14.6 * math.sin(a + .1), 5.4 + 16.4 * math.cos(a + .1), 12), (0, 0, 1), 3.4 if n % 2 == 0 else 2, 2.2, "jaw", curl=0)
    # One great eye under a heavy lid.
    f.ball("eye", "white", (0, 20, 31), (10, 6.6, 8.6))
    for colour, r in (("iris_dark", 5), ("iris", 4.2)):
        spot(f, "eye", colour, (0, 31), r)
    f.on_front("eye", "pupil", *((x, k) for x in (-1, 0) for k in range(28, 34)))
    f.on_front("eye", "iris_light", (1, 33), (2, 33), (1, 32))
    for s, k in ((1, 34), (1, 27), (-1, 35), (-1, 29)):
        f.on_front("eye", "vein", *((f.side(s, 5 + n), k + n % 2) for n in range(3)))
    f.ball("body", "skin_dark", (0, 17, 38), (12, 8.4, 4), power=2.4)
    f.ball("body", "skin_dark", (0, 19, 22.6), (9, 4.4, 1.8), power=2.4)
    # Horns in a ring on its crown and at its sides, scales on the back, stumps below.
    for n in range(7):
        a = math.pi * (n / 6)
        x, z = 22 * math.cos(a), 22 * math.sin(a)
        f.tuft("horn", (x, -2, 26 + z * .98), (math.cos(a) * .95, -.1, math.sin(a) * .95), 14 if n % 2 == 0 else 9, 6, "body", curl=3)
    for a, y, z in ((.6, -17, 36), (2.5, -17, 36), (1.57, -20, 34), (1.0, -21, 24), (2.1, -21, 24), (1.57, -23, 18), (.5, -18, 18), (2.64, -18, 18)):
        f.tuft("horn", (16 * math.cos(a), y, z), (math.cos(a) * .5, -.8, (z - 26) * .04), 6, 4, "body")
    f.dye(("body", "jaw"), "scale", lambda i, j, k: j < 6 and noise((i + (k // 4) % 2 * 3) // 6, j // 5, k // 4) < .22, ("skin",))
    f.dye(None, "horn_dark", lambda i, j, k: noise(i, j, k) < .2, ("horn",))
    f.stains("skin", "skin_dark", 90, 2.4)
    f.stains("skin", "skin_light", 70, 2)
    return f


def wraith():
    """A pale lantern of ash that weeps: a soft block, closed eyes, tentacles in tatters."""
    f = Body({"ash": "d6d1c8", "ash_dark": "b2aca3", "ash_light": "ebe7df", "soot": "6e6863", "soot_dark": "4a4542", "ember": "ff8a2c", "ember_dark": "c94c1c", "ember_core": "ffd884",
              "tear": "8a4a3c", "tear_dark": "5f2d27", "lid": "4b4441", "gap": "2a1614"}, (), ("ember", "ember_core"), seed=63)
    c = (0, 0, 41)
    f.ball("body", "ash", c, (23.6, 23.6, 18.6), power=6)
    f.ball("body", "ash", (0, -2, 58), (14, 13, 4.4), power=2.6)
    f.over(("body",), "ash_dark", lambda i, j, k: 23 <= k < 26 + 2 * noise(i // 3, j // 3))
    for s in (1, -1):              # eyes shut under heavy lids, the tears they have cut
        f.on_front("body", "ash_dark", *((f.side(s, x), k) for x in range(4, 18) for k in range(43, 52) if math.hypot((x - 10.5) / 7, (k - 47) / 4.6) < 1))
        f.on_front("body", "lid", *((f.side(s, x), 44 + round(abs(x - 10.5) * .35)) for x in range(5, 17)), *((f.side(s, x), 43 + round(abs(x - 10.5) * .35)) for x in range(5, 17)))
        f.on_front("body", "ash_light", *((f.side(s, x), 52 + (x > 13)) for x in range(5, 16)), out=1)
        for x, low in ((7, 31), (8, 28), (11, 34), (13, 30), (14, 33)):
            f.on_front("body", "tear" if x % 2 else "tear_dark", *((f.side(s, x), k) for k in range(low, 43)))
    f.on_front("body", "gap", *((x, k) for x in range(-7, 7) for k in range(26, 38) if math.hypot((x + .5) / 7, (k - 32) / 6) < 1))       # a mouth that moans, fire behind it
    f.on_front("body", "ember_dark", *((x, k) for x in range(-6, 6) for k in range(26, 33) if math.hypot((x + .5) / 5.4, (k - 29.5) / 3.4) < 1))
    f.on_front("body", "ember", *((x, k) for x in range(-4, 4) for k in (28, 29, 30) if noise(x, k) < .6))
    # Cracks where the fire in it shows, on the sides, the back and the top.
    there = sorted(c for c, col in f.bones["body"].items() if col == "ash" and any(w[:2] != (0, 1) for w in f.shows("body", c)) and c[1] < 18)
    at = set(there)
    for c in f.rng.sample(there, 15):
        for n in range(17):
            f.put("body", "ember_core" if 6 < n < 10 else "ember" if 2 < n < 14 else "ember_dark", c)
            near = [d for d in ((c[0] + a, c[1] + b, c[2] + e) for a in (-1, 0, 1) for b in (-1, 0, 1) for e in (-1, 0)) if d in at and d != c and f.bones["body"][d] == "ash" and f.shows("body", d)]
            if not near:
                break
            c = f.rng.choice(near)
    f.stains("ash", "ash_dark", 60, 3)
    f.stains("ash", "ash_light", 50, 2.6)
    f.stains("ash", "soot", 14, 2)
    for n in range(9):
        x, y = (-15, 0, 15)[n // 3], (15, 0, -15)[n % 3]
        low = (8, 3, 4, 7, 8, 3, 6, 7, 8)[n]
        b = f"tentacle_{n}"
        f.tube(b, lambda i, j, k: "soot_dark" if k < low + 4 else "soot" if k < low + 8 else "ash_dark" if k % 5 == 0 else "ash", (low, 22), (x, y, 1.6, 1.6), (x, y, 3.4, 3.4))
        f.ragged(b, low, 4)
        f.limb(b, "ash_dark", (x + 2.4, y - 2, 21), (x + 3, y - 2.6, low + 8), .9, .7)
    return f


def cinder(king=False):
    def make():
        f = Body({"iron": "3b3230" if not king else "2b2730", "iron_dark": "282120" if not king else "1c1920", "iron_light": "574a45" if not king else "4a4252",
                  "fire": "ff9a24" if not king else "ff5a26", "fire_dark": "d65a14" if not king else "b82a1a", "fire_light": "ffd25e" if not king else "ffab4a", "core": "fff0b4",
                  "rod": "e8a62c" if not king else "d8502a", "rod_dark": "b5741a" if not king else "9a2c1c", "rod_light": "ffd97a" if not king else "ff9a5e", "hole": "160f0e",
                  "gold": "c9973a", "gold_dark": "93691f"}, (), ("fire", "fire_light", "core", "rod", "rod_light"), seed=64 + king)
        # The core: a spindle of fire in a cage of three twisted bars.
        f.tube("core", "fire", (26, 46), (0, 0, 2, 2), (0, 0, 4.6, 4.6))
        f.tube("core", "fire", (46, 64), (0, 0, 4.6, 4.6), (0, 0, 2.6, 2.6))
        f.dye(("core",), "fire_light", lambda i, j, k: noise(i // 2, j // 2, k // 4) < .35)
        f.dye(("core",), "core", lambda i, j, k: 38 < k < 54 and noise(i, j, k // 3) < .3)
        for n in range(3):
            for k in range(50, 130):
                z, a = k / 2, n * 2.094 + k * .035
                r = 2.6 + 4 * math.sin((z - 25) / 40 * math.pi)
                f.box("core", "iron", *((round(r * t) - 1, round(r * t) + 1) for t in (math.cos(a), math.sin(a))), (round(z), round(z) + 1))
        f.tuft("iron_dark", (0, 0, 27), (0, 0, -1), 5, 5, "core", curl=0)
        f.tube("core", "iron", (62, 65), (0, 0, 5, 5), power=3)
        # The head: an iron mask that fire looks out of, on every side.
        f.ball("head", "fire", (0, 0, 76), (9, 9, 9), power=4)
        f.ball("head", "iron", (0, 0, 77), (12.4, 12.4, 12), power=5, where=lambda i, j, k: max(abs(i + .5), abs(j + .5), abs(k + .5 - 77)) > 8)
        for s in (1, -1):
            f.cut("head", lambda i, j, k: j > 4 and 2 <= abs(i + .5) < 9 and 76 + (abs(i + .5) > 4) + (abs(i + .5) > 7) <= k < 81 + (abs(i + .5) > 5) and (i, j, k) in f.bones["head"] and f.bones["head"][(i, j, k)] == "iron")
        for x in range(-7, 7, 3):
            f.cut("head", lambda i, j, k: j > 4 and x <= i < x + 2 and 68 <= k < 73 and f.bones["head"][(i, j, k)] == "iron")
            f.cut("head", lambda i, j, k: j < -4 and x <= i < x + 2 and 70 <= k < 82 and f.bones["head"][(i, j, k)] == "iron")       # bars behind
            for s in (1, -1):
                f.cut("head", lambda i, j, k: i * s > 4 and x <= j < x + 2 and 71 <= k < 79 and f.bones["head"][(i, j, k)] == "iron")
        f.dye(("head",), "core", lambda i, j, k: j > 5 and 75 < k < 81, ("fire",))
        f.dye(("head",), "fire_light", lambda i, j, k: noise(i // 2, j // 2, k // 2) < .3, ("fire",))
        f.over(("head",), "iron_light", lambda i, j, k: k in (83, 84) and abs(i + .5) < 13)
        f.box("head", "iron_light", (-1, 1), (12, 14), (72, 86))
        for n in range(9):                        # flames, or a crown round them
            a = n * .7
            x, y = 6.6 * math.cos(a), 6.6 * math.sin(a)
            f.tuft("fire_light" if n % 3 == 0 else "fire", (x, y, 88), (x * .03, y * .03 - .1, 1), 6 + n % 3 * 2, 4, tip="core")
        if king:
            f.tube("head", "gold", (86, 89), (0, 0, 13.2, 13.2), power=4, where=lambda i, j, k: max(abs(i + .5), abs(j + .5)) > 10.6)
            for n in range(8):
                a = n * math.pi / 4
                f.tuft("gold", (12 * math.cos(a) / max(abs(math.cos(a)), abs(math.sin(a))), 12 * math.sin(a) / max(abs(math.cos(a)), abs(math.sin(a))), 88), (0, 0, 1),
                       8 if n % 2 == 0 else 5, 4, curl=0)
            f.stains("gold", "gold_dark", 14, 1.4)
        else:
            for s in (1, -1):
                f.tuft("iron_light", (s * 11, 2, 86), (s * .6, -.1, .8), 8, 5)
        # Twelve rods that burn, capped in iron, in three rings that turn.
        for ring, r, z in ((0, 27.4, 52), (1, 19.4, 35), (2, 11, 15)):
            for n in range(4):
                a = n * math.pi / 2 + ring * math.pi / 4 * (ring == 1)
                x, y = r * math.cos(a), r * math.sin(a)
                b = f"ring_{ring}"
                f.tube(b, "rod", (z + 2, z + 19), (x, y, 2.6, 2.6))
                f.dye((b,), "rod_light", lambda i, j, k: noise(i, j, k // 3) < .3, ("rod",))
                f.dye((b,), "rod_dark", lambda i, j, k: round(k + (i + j)) % 6 == 0, ("rod",))
                for q in (z, z + 18):
                    f.tube(b, "iron", (q, q + 3), (x, y, 3.2, 3.2))
                f.dye((b,), "iron_light", lambda i, j, k: k in (z + 2, z + 18), ("iron",))
        f.stains("iron", "iron_dark", 26, 1.8)
        f.stains("iron", "iron_light", 20, 1.3)
        return f
    return make


def ospite():
    """l'Ospite, at the end of the laboratory: a dark mass with a maw and eyes all over it, seven tentacles under it.
    Its bones and clips are ospite_clips.py's: the mass on `core`, the jaw, each eye on a bone of its own (shut, it
    leaves a violet socket), five links to a tentacle."""
    from ospite_clips import C, GREAT, LINKS, RADII, SMALL, TENTACLES, angle, eye_at, tentacle, unit
    # Deep violet, lit from above and dark under, so it reads in the laboratory's dark; what shines -- veins, suckers,
    # the barbs, the irises, the throat -- shows where it is even with no light on it.
    f = Body({"void": "2b1a3d", "void_dark": "1b1027", "void_light": "432a5f", "void_top": "5a3a7c", "violet": "7a35c8",
              "violet_dark": "4d1f86", "violet_light": "c58cff", "vein": "9b4dff", "white": "ece4f8", "iris": "d45cff",
              "iris_ring": "ff9be6", "pupil": "09060d", "glint": "ffffff", "gum": "5a1660", "gap": "12061c",
              "tooth": "e8dcbc", "tooth_dark": "b3a584", "throat": "f0c4ff", "socket": "3a1466", "sucker": "8a46e6",
              "tip": "a86bff"},
             ("white",), ("violet_light", "vein", "iris", "iris_ring", "throat", "sucker", "glint"), seed=66)
    f.ball("core", "void", C, (23.6, 23.6, 22))
    f.cut("core", lambda i, j, k: j > 8 and abs(i + .5) < 11 and 38 <= k < 44)           # the mouth, under the great eye
    f.ball("core", "gap", (0, 11, 41), (10.6, 8, 5))
    f.cut("core", lambda i, j, k: j > 13 and abs(i + .5) < 8 and 39 <= k < 43)            # deep enough to see in when it gapes
    f.ball("core", "throat", (0, 12, 41), (4, 2, 1.6))                                     # the light it is made of, inside
    f.ball("jaw", "void", (0, 14, 38), (12, 9.6, 5), power=2.4, where=lambda i, j, k: k < 39)
    f.over(("jaw",), "gum", lambda i, j, k: k == 38 and j > 14)
    for n in range(-5, 6):
        a = n * .2
        f.tuft("tooth", (11 * math.sin(a), 8.6 + 12.4 * math.cos(a), 44), (0, 0, -1), 4 if n % 2 else 2.6, 2.4, "core", curl=0)
        f.tuft("tooth", (10.4 * math.sin(a + .1), 9.4 + 12.4 * math.cos(a + .1), 38), (0, 0, 1), 3 if n % 2 == 0 else 2, 2.4, "jaw", curl=0)
    f.dye(("core", "jaw"), "tooth_dark", lambda i, j, k: noise(i, j, k) < .3, ("tooth",))

    # Eyes over the whole of it, ahead, at the sides and behind, no two alike, each on its own bone.
    def eye(bone, d, r):
        d = unit(d)
        at = eye_at(d)
        f.ball("core", "violet_dark", [p - q * 1.8 for p, q in zip(at, d)], (r + 1.2,) * 3)
        f.dye(("core",), "socket", lambda i, j, k: math.dist((i + .5, j + .5, k + .5), at) < r + .4)
        f.ball(bone, "white", at, (r,) * 3)
        # Across and up on its face, to draw the great one's pupil as an upright slit: where it looks reads at once.
        side = unit((d[1], -d[0], 0)) if abs(d[2]) < .9 else (1, 0, 0)
        rise = (side[1] * d[2] - side[2] * d[1], side[2] * d[0] - side[0] * d[2], side[0] * d[1] - side[1] * d[0])
        great = r > 5
        for c in f.bones[bone]:
            v = (c[0] + .5 - at[0], c[1] + .5 - at[1], c[2] + .5 - at[2])
            far = sum(p * q for p, q in zip(v, d))
            off = math.sqrt(max(0, sum(p * p for p in v) - far * far))
            if far > 0 and off < r * (.78 if great else .62):
                u, w = abs(sum(p * q for p, q in zip(v, side))), abs(sum(p * q for p, q in zip(v, rise)))
                slit = u < r * .13 + .5 * max(0, 1 - w / (r * .62)) and w < r * .62 if great else off < r * .32
                f.put(bone, "pupil" if slit else "iris" if off < r * (.66 if great else .5) else "iris_ring", c)
        f.dye((bone,), "vein", lambda i, j, k: noise(i, j, k) < .05 and math.dist((i, j, k), at) > r - 1.5, ("white",))
        if r > 5:                                                                           # a glint on the great one
            g = [p + q * r * .8 + o for p, q, o in zip(at, d, (-2, 0, 2))]
            f.put(bone, "glint", tuple(math.floor(v) for v in g))
    eye("gaze", *GREAT)
    for n, (d, r) in enumerate(SMALL):
        eye(f"gaze_{n}", d, r)
    f.dye(("core",), "void_dark", lambda i, j, k: k < C[2] - 8 + 4 * noise(i // 3, j // 3, 1), ("void",))           # dark under
    f.dye(("core",), "void_light", lambda i, j, k: k > C[2] + 6 + 4 * noise(i // 3, j // 3, 2), ("void",))          # lit above
    f.dye(("core",), "void_top", lambda i, j, k: k > C[2] + 16 + 3 * noise(i // 2, j // 2, 3), ("void_light",))
    f.dye(("core",), "vein", lambda i, j, k: abs(math.sin(i * .28 + 2 * math.sin(k * .16)) + math.cos(j * .3 + k * .12)) < .07,
          ("void", "void_dark", "void_light", "void_top"))      # veins that shine
    for n in range(13):                  # thorns
        a, p = n * 2.4, -.6 + n * .13
        d = (math.cos(a) * math.cos(p), math.sin(a) * math.cos(p), math.sin(p))
        if d[1] < .55:
            f.tuft("void_light", [p0 + q * s for p0, q, s in zip(C, d, (22, 22, 20.6))], d, 6 + n % 3, 4, "core", tip="violet_light", curl=.6)
    f.stains("void", "void_light", 40, 2.2)
    f.stains("void", "void_dark", 50, 2.2)
    f.stains("void_light", "void_top", 20, 1.8)

    # Seven tentacles of five links, rows of suckers on the side under the mass, a violet barb at the end.
    for t in range(TENTACLES):
        p = tentacle(t)
        a = angle(t)
        for n in range(LINKS):
            b = f"t{t}_{n + 1}"
            f.limb(b, "void", p[n], p[n + 1], *RADII[n])

            def inside(i, j, k, n=n):
                x = min(1, max(0, (k + .5 - p[n][2]) / (p[n + 1][2] - p[n][2])))
                axis = math.hypot(*(u + (v - u) * x for u, v in zip(p[n][:2], p[n + 1][:2])))
                return math.hypot(i + .5, j + .5) < axis - RADII[n][0] * .35
            f.dye((b,), "void_light", lambda i, j, k, inside=inside: inside(i, j, k))
            f.dye((b,), "void_top", lambda i, j, k, inside=inside: not inside(i, j, k) and noise(i, j // 2, k) < .12)
            f.dye((b,), "sucker", lambda i, j, k, inside=inside: inside(i, j, k) and k % 3 == 0 and (i + j) % 2 == 0)
            f.dye((b,), "void_dark", lambda i, j, k: noise(i // 2, j // 2, k // 2) < .22, ("void",))
            if n >= 2:          # violet creeping down towards the tip
                f.dye((b,), "violet_dark", lambda i, j, k, n=n: noise(i // 2, j // 2, k // 2 + 7) < .15 * (n - 1), ("void", "void_dark"))
            if n == LINKS - 1:
                f.dye((b,), "tip", lambda i, j, k: k % 4 == 0, ("void", "void_dark", "violet_dark"))
            f.dye((b,), "vein", lambda i, j, k, a=a: abs(math.sin(math.atan2(j + .5, i + .5) - a)) < .12 and k % 5 < 2
                  and noise(i, j, k) < .5, ("void", "void_dark", "void_top"))           # a line that shines down its back
        f.tuft("violet", p[LINKS], (0, 0, -1), 6, 4, f"t{t}_{LINKS}", tip="violet_light", curl=0)
    return f


def ospite_orb():
    """The sphere of its own energy l'Ospite throws: a violet shell cracked open on a white-hot heart, two rings of
    shards about it, each turning its own way (ORB_LOOP). Cubes of 2 cm, its middle 30 cm over its origin."""
    f = Body({"hot": "fff0ff", "orb": "b847ff", "orb_dark": "7a22d6", "orb_light": "e0a8ff", "shard": "c98cff",
              "shard_tip": "ffd6ff"}, (), ("hot", "orb", "orb_dark", "orb_light", "shard", "shard_tip"), seed=71)
    c = (0, 0, 15)
    f.ball("core", "orb", c, (9.5, 9.5, 9.5))
    f.dye(("core",), "orb_dark", lambda i, j, k: noise(i // 2, j // 2, k // 2) < .3)
    f.dye(("core",), "orb_light", lambda i, j, k: noise(i // 2, j // 2, k // 2 + 5) < .2)
    f.dye(("core",), "hot", lambda i, j, k: abs(math.sin(i * .5 + 1.7 * math.sin(k * .4)) + math.cos(j * .45 + k * .3)) < .16)   # cracks
    for n in range(8):              # the flat ring, eight shards leaning the way it turns
        a = n * math.pi / 4
        at = (12.5 * math.cos(a), 12.5 * math.sin(a), 15)
        f.tuft("shard", at, (math.cos(a) - .5 * math.sin(a), math.sin(a) + .5 * math.cos(a), 0), 4, 3, "ring_a", tip="shard_tip", curl=0)
    for n in range(6):              # the upright one, six
        a = n * math.pi / 3
        at = (11.5 * math.cos(a), 0, 15 + 11.5 * math.sin(a))
        f.tuft("shard", at, (math.cos(a), 0, math.sin(a)), 3.5, 2.6, "ring_b", tip="shard_tip", curl=0)
    return f


ORB_LOOP = {"joints": [("root", None, (0, 0, 0)), ("core", "root", (0, 0, 15)), ("ring_a", "root", (0, 0, 15)),
                       ("ring_b", "root", (0, 0, 15))],
            "length": .8,
            "keys": {"core": lambda x: ([((1, 1, 0), 360 * x)], (0, 0, 0), (1 + .1 * math.sin(4 * math.pi * x),) * 3),
                     "ring_a": lambda x: ([((0, 0, 1), 45 * x)], (0, 0, 0)),
                     "ring_b": lambda x: ([((0, 1, 0), -60 * x)], (0, 0, 0))}}


def squall():
    """A scrap of storm with a temper: a cloud, two yellow eyes, wings of rain, lightning under it."""
    f = Body({"cloud": "a9b0bc", "cloud_dark": "7d8695", "cloud_light": "d3d8df", "storm": "565f70", "eye": "ffe03a", "glint": "ffffff", "hole": "20242e",
              "bolt": "ffe65a", "bolt_light": "fffbd0", "feather": "4b5568", "feather_light": "6f7b92"}, (), ("eye", "glint", "bolt", "bolt_light"), seed=67)
    for at, r in (((0, 0, 14), (13, 13.4, 9)), ((-6, 5, 17), (7, 7, 6.4)), ((6, 4, 18), (7.4, 7, 6.6)), ((0, -8, 17), (8.4, 8, 7)), ((0, 1, 20), (7.6, 8, 6.4)),
                  ((-8, -6, 13), (6.4, 7, 6)), ((8, -6, 13), (6.4, 7.4, 6)), ((5, 9, 12), (6, 6, 5.4)), ((-5, 9, 12), (6, 6, 5.4)), ((0, -14, 13), (5, 4, 4.4))):
        f.ball("body", "cloud", at, r)
    f.dye(("body",), "storm", lambda i, j, k: k < 8 + 2 * noise(i // 3, j // 3))
    f.dye(("body",), "cloud_dark", lambda i, j, k: 8 <= k < 12 + 3 * noise(i // 3, j // 3, 4), ("cloud",))
    f.dye(("body",), "cloud_light", lambda i, j, k: k > 19 + 3 * noise(i // 3, j // 3, 9), ("cloud",))
    for s in (1, -1):
        f.on_front("body", "hole", *((f.side(s, x), k) for x in range(2, 10) for k in range(12, 18) if k < 18 - (9 - x) * .35))
        f.on_front("body", "eye", *((f.side(s, x), k) for x in range(3, 9) for k in range(13, 17) if k < 17 - (8 - x) * .4))
        f.on_front("body", "glint", (f.side(s, 5), 14), (f.side(s, 6), 14))
        f.on_front("body", "storm", *((f.side(s, x), 17 + (x - 2) // 3) for x in range(1, 11)), out=1)          # a frown
        b = "wing_r" if s > 0 else "wing_l"
        for n in range(5):                                       # feathers of rain, longer behind
            f.limb(b, "feather" if n % 2 else "feather_light", (s * 9, 8 - n * 4, 14), (s * (27 - n * 1.4), 12 - n * 6, 17 - n), 2.6, 1, (0, 0, 2))
        f.ball(b, "cloud_dark", (s * 14, 0, 14), (5, 8, 3.6))
    f.on_front("body", "hole", *((x, 10 - (abs(x + .5) < 3)) for x in range(-5, 5)), *((x, 9) for x in range(-5, 5)))
    for x in (-4, -1, 2):
        f.on_front("body", "glint", (x, 9))
    for at, way in (((-5, 2), 1), ((6, -4), -1), ((0, -9), 1)):       # bolts hang from it
        x, y = at
        for n in range(8):
            x += way * (1 if n % 4 < 2 else -1)
            f.box("body", "bolt_light" if n % 3 == 0 else "bolt", (x, x + 2), (y, y + 2), (7 - n, 9 - n))
    f.stains("cloud", "cloud_light", 18, 2)
    f.stains("cloud", "cloud_dark", 14, 1.8)
    return f


def manta():
    """The Cloud Manta, 12 m across: a back like a night storm, veins of lightning, a pale belly with gills."""
    f = Body({"back": "2c3c5e", "back_dark": "1f2b47", "back_light": "40557f", "spot": "9db4d8", "spot_light": "d8e5f7", "belly": "dfe3ea", "belly_dark": "b7bfcd", "gill": "5b6478",
              "vein": "63d4ff", "vein_light": "dcf8ff", "eye": "ffe14a", "glint": "fffbe0", "hole": "121826", "tail": "1a243c"}, (), ("vein", "vein_light", "eye", "glint"), seed=68)

    def slab(bone, i, j, mid, half):
        for k in range(round(mid - half), max(round(mid - half) + 1, round(mid + half))):
            f.put(bone, "belly" if k < mid - half * .35 else "back", (i, j, k))
    for i in range(-28, 28):
        for j in range(-30, 46):
            x, y = abs(i + .5), j + .5
            w = 27.5 * math.sqrt(max(0, 1 - ((y - 8) / (34 if y > 8 else 36)) ** 2)) if y > -28 else 0
            if x < w:
                r = (1 - (x / w) ** 2.2)
                slab("body", i, j, 9.4, 1.4 + 7.4 * r * math.sqrt(max(0, 1 - ((y - 8) / 39) ** 2)))
    for s, b in ((1, "wing_r"), (-1, "wing_l")):
        for x in range(24, 76):
            t = (x - 24) / 52
            ahead, behind = 27 - 1 * t + 8 * t * t, -8 + 42 * t ** 1.5          # swept, the tip ahead
            for j in range(math.floor(behind), math.ceil(ahead)):
                q = (j + .5 - behind) / max(1, ahead - behind)
                slab(b, f.side(s, x), j, 9 + 8 * t * t, .7 + (4.2 * (1 - t) ** .8) * math.sin(math.pi * min(1, max(0, q))) ** .6)
        # Its two horns, that scoop the wind.
        f.limb("body", "back", (s * 13, 36, 9), (s * 9, 53, 7), 4, 1.6, (s * 3, 0, 0))
        f.dye(("body",), "belly", lambda i, j, k: j > 42 and k < 7, ("back",))
        for q in ((20, 33), (21, 32), (20, 32), (19, 34), (21, 31), (20, 31)):
            for k in (9, 10, 11):
                f.put("body", "eye" if k == 10 or q[0] == 20 else "hole", (f.side(s, q[0]), q[1], k), (f.side(s, q[0] + 1), q[1], k))
        f.ball("body", "back_dark", (s * 20, 31, 13), (5, 5, 2.4))
        for n in range(5):                                # gills below
            f.dye(("body",), "gill", lambda i, j, k: k < 9 and abs(abs(i + .5) - 9 - n * .3) < 4 and j == 22 - n * 4 and i * s > 0, ("belly",))
        # Lightning runs from its spine along each wing.
        for y0, drift in ((14, .22), (4, .42), (24, .06)):
            y = y0
            for x in range(4, 70):
                y += drift * (.4 if x < 24 else 1) + f.rng.choice((-1, 0, 0, 1)) * .8
                bone = "body" if x < 26 else b
                col = [c[2] for c in f.bones[bone] if c[0] == f.side(s, x) and c[1] == round(y)]
                if col:
                    f.put(bone, "vein_light" if x % 7 < 2 else "vein", (f.side(s, x), round(y), max(col)))
    f.on_front("body", "hole", *((x, k) for x in range(-9, 9) for k in (6, 7)))
    # A ridge and a long tail with a barb.
    for n in range(12):
        f.tuft("back_light", (0, 24 - n * 4, 17.4 - abs(n - 4) * .4), (0, -.7, .4), 4, 4, "body", curl=0)
    f.limb("body", "tail", (0, -24, 9), (0, -54, 8), 4, 1.2, (0, 0, 2))
    f.dye(("body",), "vein", lambda i, j, k: j < -28 and j % 7 == 0, ("tail",))
    for s in (1, -1):
        f.tuft("vein_light", (0, -50, 8), (s * .6, -.6, .1), 5, 2, "body", curl=0)
    for b in list(f.bones):               # spots on the back, as on a starry sky
        for c, col in list(f.bones[b].items()):
            if col == "back" and (c[0], c[1], c[2] + 1) not in f.bones[b]:
                n = noise(c[0] // 2, c[1] // 2, 3)
                if n < .06:
                    f.put(b, "spot_light" if n < .02 else "spot", c)
    f.stains("back", "back_dark", 110, 3.4)
    f.stains("back", "back_light", 80, 2.8)
    f.stains("belly", "belly_dark", 60, 3)
    return f


def ghost():
    """The cursed ghost: a hood with nothing in it but eyes, a robe that ends in smoke, chains. It is drawn looking
    ahead and turned at the end: its bones rest the other way round, its arms already reaching out."""
    f = Body({"robe": "4b6070", "robe_dark": "35464f", "robe_light": "66808e", "fade": "7fb5a6", "fade_light": "aee8cf", "fade_core": "d4ffe6", "void": "07090b", "eye": "b8ffe0",
              "glint": "ffffff", "iron": "4a3f38", "iron_dark": "2f2824", "iron_light": "6d5f54", "bone": "7f9c93", "bone_dark": "5c766f"}, (), ("eye", "glint", "fade_core"), seed=69)

    def cloth(i, j, k):
        a = math.atan2(j + .5, i + .5)
        return "robe_dark" if int((a + 4) * 4.2 + k * .04) % 3 == 0 else "robe"
    for b, z, low, high in (("hips", (24, 39), (-5, -3, 12.4, 10.4), (-4, -3, 11.4, 9.4)), ("spine", (38, 50), (-4, -3, 11.4, 9.4), (-3, -4, 10.4, 8.6)),
                            ("chest", (49, 62), (-3, -4, 10.8, 8.8), (-2, -4, 9.4, 7.6)), ("chest", (62, 66), (-2, -4, 9.4, 7.6), (-2, -4, 5, 5))):
        f.tube(b, cloth, z, low, high, power=2.3)
    # The robe's end: rags and wisps that fade to a glow.
    f.tube("tail1", lambda i, j, k: "fade" if k < 18 + 4 * noise(i // 2, j // 2) else cloth(i, j, k), (12, 25), (-8, -8, 7, 6.4), (-5, -3.4, 12.2, 10), power=2.3)
    f.ragged("tail1", 12, 9)
    for n in range(11):
        a = n * .571
        x, y = -5 + 10.6 * math.cos(a), -3.4 + 8.6 * math.sin(a)
        f.limb("tail1", "fade" if n % 2 else "robe_dark", (x, y, 25), (x - 2 + 2 * math.cos(a), y - 3, 11 + 6 * noise(n)), 2.4, .8)
    f.limb("tail2", "fade", (-9, -8.6, 16), (-15, -16, 1), 5, 1, (-2, 0, 0))
    f.dye(("tail1", "tail2"), "fade_light", lambda i, j, k: k < 13 and noise(i, j, k // 2) < .5, ("fade",))
    f.dye(("tail2",), "fade_core", lambda i, j, k: k < 5 and noise(i, j, k) < .5)
    # The hood, deep; two eyes far in, a point that falls behind.
    f.ball("head", cloth, (-1.5, -3.4, 74), (10, 10.4, 11.4), power=2.4)
    f.tuft("robe", (-1.5, -9, 80), (0, -.9, .25), 10, 10, curl=-3)
    f.cut("head", lambda i, j, k: j > -1 and math.hypot((i + 2) / 6.8, (k - 73) / 7.6) < 1)
    f.ball("head", "void", (-1.5, -2, 73), (7.4, 6.4, 8.4))
    f.over(("head",), "robe_light", lambda i, j, k: j > 2 and 1 <= math.hypot((i + 2) / 6.8, (k - 73) / 7.6) < 1.24)
    for s in (1, -1):
        for x, k, c in ((2, 74, "eye"), (3, 74, "glint"), (4, 75, "eye"), (2, 73, "eye"), (3, 73, "eye"), (4, 74, "eye")):
            f.on_front("head", c, (f.side(s, x) - 1, k))
    f.tube("chest", "robe_light", (60, 66), (-2, -4, 11.4, 9.4), (-2, -4, 7.6, 7), power=2.2)           # a cowl
    f.ragged("chest", 60, 3, ("robe_light",))
    # Arms in wide sleeves, thin hands that reach.
    for b, p in (("L", ((10, -3, 59), (22, -2, 48), (18, 13, 41.5))), ("R", ((-12, -3, 60), (-22, 7, 57.5), (-23.5, 21, 56)))):
        f.limb("upperarm_" + b, "robe", p[0], p[1], 5.4, 5)
        f.limb("forearm_" + b, "robe", p[1], p[2], 5, 6)
        f.dye(("upperarm_" + b, "forearm_" + b), "robe_dark", lambda i, j, k: (i + j + 2 * k) % 7 < 2)
        d = [b1 - a1 for a1, b1 in zip(p[1], p[2])]
        n = math.sqrt(sum(v * v for v in d))
        d = [v / n for v in d]
        f.limb("hand_" + b, "bone", [q - 3 * v for q, v in zip(p[2], d)], [q + 4 * v for q, v in zip(p[2], d)], 2.2, 2.4)
        for off, long in ((-3, 8), (-1, 10), (1, 10), (3, 8)):
            a = [q + 4 * v for q, v in zip(p[2], d)]
            f.limb("hand_" + b, "bone" if off % 4 == 1 else "bone_dark", (a[0] + off, a[1], a[2]), (a[0] + off * 1.4 + d[0] * long, a[1] + d[1] * long, a[2] + d[2] * long - 3), 1, .7, (0, 0, 1.6))
        f.limb("hand_" + b, "bone", p[2], (p[2][0] + (-4 if b == "L" else 4), p[2][1] + 6, p[2][2] + 1), 1.1, .8)
        for n in range(6):                                            # rags hang from the sleeves
            q = [a1 + (b1 - a1) * (.3 + n * .13) for a1, b1 in zip(p[1], p[2])]
            f.limb("forearm_" + b, "robe_dark" if n % 2 else "fade", (q[0], q[1], q[2] - 4), (q[0] - 1, q[1] - 2, q[2] - 9 - 5 * noise(n, 4)), 1.8, .8)
        # A shackle and what is left of its chain.
        q = [a1 + (b1 - a1) * .86 for a1, b1 in zip(p[1], p[2])]
        f.ball("forearm_" + b, "iron", q, (6.6, 2.4, 6.6))
        for n in range(6):
            f.box("forearm_" + b, "iron_dark" if n % 2 else "iron_light", *((round(v) - 1 + (n % 2 and m == 0), round(v) + 1) for m, v in enumerate(q[:2])), (round(q[2]) - 9 - 2 * n, round(q[2]) - 7 - 2 * n))

    def chain(bones, rise, z):
        def link(i, j, k):
            return "iron_light" if int(math.atan2(j + 3.5, i + 3.5) * 5.4 + 30) % 2 else "iron_dark"
        f.over(bones, link, lambda i, j, k: abs(k - z - rise * (i + 3)) < 1.3)
    chain(("chest", "spine"), .9, 53)
    chain(("chest", "spine", "hips"), -.5, 42)
    chain(("hips",), .25, 31)
    f.stains("robe", "robe_light", 40, 2)
    f.stains("robe", "robe_dark", 40, 2)
    for b, cells in f.bones.items():
        f.bones[b] = {(-1 - i, -1 - j, k): c for (i, j, k), c in cells.items()}
    return f


BEASTS = {
    "pinky": {"make": pinky, "model": "games/yafps/mods/yafps_game/pinky"},
    "gazer": {"make": gazer, "model": "games/yafps/mods/yafps_game/gazer", "size": .025},
    "wraith": {"make": wraith, "model": "games/inferno/mods/inferno/wraith", "size": .03},
    "cinder": {"make": cinder(), "model": "games/inferno/mods/inferno/cinder"},
    "cinder_guardian": {"make": cinder(king=True), "model": "games/inferno/mods/inferno_heart/cinder_guardian", "size": .034},
    "ospite": {"make": ospite, "model": "games/lab/mods/lab_core/ospite", "size": .04, "anim": ospite_rig},
    "ospite_orb": {"make": ospite_orb, "model": "games/lab/mods/lab_core/ospite_orb", "loop": ORB_LOOP},
    "squall": {"make": squall, "model": "games/skies/mods/skies/squall"},
    "manta": {"make": manta, "model": "games/skies/mods/skies/manta", "size": .08},
    "ghost": {"make": ghost, "model": "mods/ghost/ghost"},
}
