#!/usr/bin/env python3
"""What is driven in the wasteland (games/wasteland), made of cubes: the player's buggy, the raiders' trike, the long
machine of scrap Tobia flees on, their wheels, the harpoon, what falls on the road, and what stands in the little church.

    tools/make_veicoli.py [NAME ...]        (needs Python and PIL; all of them without a name)

A vehicle's nose is to the model's -z, its wheels at 0. One with joints named wheel_*, steer_* and steering_wheel is a
kart to the client, which turns them and sits the player's own model in it (src/client/main.cpp, wheel_pose); the player
sits where the kart of games/track has them, so the steering wheel is where that one's is."""
import json
import math
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gltf_compact  # noqa: E402
from creature_cubes import PX, picture, quads  # noqa: E402
from creatures_nemici import noise, thing, velo_sposa  # noqa: E402

OUT = os.path.join(os.path.dirname(HERE), "games", "wasteland", "mods", "wasteland")
COLOURS = {"rust": "94532f", "rust_dark": "6d3b22", "rust_light": "b8713f", "steel": "7d7973", "steel_dark": "4d4a48", "steel_light": "aaa59b",
           "black": "26262a", "tyre": "26262a", "tyre_light": "3d3d44", "yellow": "d39a35", "yellow_dark": "a87423", "red": "a63e2c", "red_dark": "7c2c20",
           "blue": "48708a", "blue_dark": "355468", "sand": "c39a63", "seat": "5b4232", "seat_dark": "412e24", "lamp": "ffe7a8", "fire": "ff8a35", "glass": "55707a",
           "bone": "d9d0bf", "rope": "b39a78", "rope_dark": "8f7859", "wood": "7a5a40", "wood_dark": "5a4230", "paper": "e8dcc0",
           "tulle": "e4def0", "tulle_dark": "b9aed2", "hem": "f4f0fa", "comb": "d9c08a", "flower": "fff6ee", "heart": "e6b84f",
           "bronze": "b0703c", "bronze_dark": "81502a", "bronze_light": "d69a62", "silver": "b4bac0", "silver_dark": "868c94", "silver_light": "e6ebf0",
           "gold": "e2b23a", "gold_dark": "ab8020", "gold_light": "ffe084"}
GLOW = ("lamp", "fire")


def worn(paint, share=.3, sandy=0):
    """Paint with rust eating it, and sand lying on it low down."""
    def colour(i, j, k):
        n = noise(i // 3, j // 3, k // 3)
        if k < sandy and noise(i // 2, j // 2, 7) < .5:
            return "sand"
        return "rust" if n < share * .6 else "rust_dark" if n < share else paint + "_dark" if n > .86 else paint
    return colour


def wheel(f, bone, x, y, z, r, wide, hub="steel"):
    """A tyre across, its middle at (x, y, z) in cubes, with knobs and a hub on both sides."""
    for a in range(-r - 1, r + 2):
        for b in range(-r - 1, r + 2):
            d = math.hypot(a + .5, b + .5)
            knob = d < r + .9 and int((math.atan2(b + .5, a + .5) + math.pi) / (2 * math.pi) * max(8, r)) % 2 == 0
            if d > r and not knob:
                continue
            for i in range(-wide // 2, wide - wide // 2):
                edge = i in (-wide // 2, wide - wide // 2 - 1)
                if d < r * .5 and edge and d > r * .2:
                    continue
                f.put(bone, hub if d < r * .5 else hub + "_dark" if d < r * .6 else "tyre_light" if d > r - 1 and knob else "tyre",
                      (int(x) + i, int(y) + a, int(z) + b))


def bar(f, bone, colour, a, b, r=1.0):
    """A tube from a to b."""
    f.limb(bone, colour, a, b, r)


# --------------------------------------------------------------- the buggy: .02 to a cube, a kart's size and a bit
WHEELS = {"FL": (-43, 48, 17, 17, 11), "FR": (43, 48, 17, 17, 11), "RL": (-44, -46, 20, 20, 15), "RR": (44, -46, 20, 20, 15)}


def buggy(f):
    red = worn("yellow", .22, 9)
    b = "body"
    f.box(b, "steel_dark", (-20, 20), (-58, 52), (8, 11))                       # the floor
    f.box(b, red, (-24, -19), (-30, 40), (10, 22))                              # its low sides
    f.box(b, red, (19, 24), (-30, 40), (10, 22))
    for j in range(34, 66):                                                     # the nose, coming down
        t = (j - 34) / 32
        f.box(b, red, (-18 + round(t * 7), 18 - round(t * 7)), (j, j + 1), (11, 27 - round(t * 11)))
    f.box(b, "black", (-7, 7), (42, 50), (24, 26))
    for x in (-30, 30):                                                         # headlamps on stalks, a bull bar
        f.ball(b, "steel", (x * .62, 58, 25), (4.5, 4, 4.5))
        f.box(b, "lamp", (round(x * .62) - 3, round(x * .62) + 3), (61, 63), (22, 28))
        bar(f, b, "steel_light", (x * .75, 66, 10), (x * .75, 66, 21), 1.3)
    bar(f, b, "steel_light", (-23, 66, 21), (23, 66, 21), 1.3)
    bar(f, b, "steel_light", (-23, 66, 10), (23, 66, 10), 1.3)
    f.box(b, "seat", (-11, 11), (-24, -2), (11, 15))                            # the seat, patched
    f.box(b, lambda i, j, k: "seat_dark" if (i // 4 + k // 4) % 2 else "seat", (-11, 11), (-28, -23), (13, 33))
    for x in (-22, 22):                                                         # the cage
        bar(f, b, "rust_light", (x, 26, 22), (x * .82, 6, 71), 1.5)
        bar(f, b, "rust_light", (x * .82, 6, 71), (x * .82, -28, 73), 1.5)
        bar(f, b, "rust_light", (x * .82, -28, 73), (x, -56, 26), 1.5)
        bar(f, b, "rust_light", (x * .82, -28, 73), (x, -28, 20), 1.5)
    for y, z in ((6, 71), (-28, 73)):
        bar(f, b, "rust_light", (-18, y, z), (18, y, z), 1.5)
    for x in (-10, -3, 4):                                                      # lamps on the roof
        f.box(b, "steel_dark", (x, x + 6), (6, 9), (73, 79))
        f.box(b, "lamp", (x + 1, x + 5), (9, 10), (74, 78))
    f.box(b, "steel_dark", (-14, 14), (-62, -34), (11, 25))                     # the engine, out in the wind
    f.box(b, "steel", (-10, 10), (-58, -38), (25, 31))
    for y in (-55, -49, -43):
        for x in (-13, 10):
            f.box(b, "steel_light", (x, x + 3), (y, y + 4), (18, 30))
    for x in (-8, 8):
        bar(f, b, "steel_light", (x, -58, 20), (x * 1.6, -68, 36), 2.2)
        f.ball(b, "black", (x * 1.6, -69, 38), (2, 2, 2))
    f.tube(b, "tyre", (30, 37), (0, -46, 13, 13), power=2)                      # a spare on it
    f.tube(b, "steel_dark", (30, 38), (0, -46, 6, 6), power=2)
    f.box(b, worn("red", .2), (26, 32), (-28, -8), (13, 29))                    # a can of fuel at its side
    f.box(b, "black", (27, 31), (-20, -16), (29, 31))
    f.box(b, lambda i, j, k: "seat_dark" if (i // 3 + j // 3) % 2 else "seat", (-10, 10), (-52, -37), (38, 40))   # and a cushion: Tobia's
    for s in (-1, 1):                                                           # what his feet are on, and his hands
        f.box(b, "steel_dark", (min(s * 9, s * 19), max(s * 9, s * 19)), (-36, -28), (23, 25))
        f.box(b, "black", (min(s * 9, s * 15), max(s * 9, s * 15)), (-30, -26), (71, 75))
    f.box(b, "steel_dark", (19, 23), (-38, -28), (58, 69))                      # the box of the crank's gears (manovella), and its shaft up
    bar(f, b, "steel_light", (21, -33, 68), (13, -11, 75), 1.0)
    for x in (-15, 12):                                                         # on the roof, what the harpoon's gun turns on
        f.box(b, "rust_light", (x, x + 3), (-20, 2), (73, 76))
    f.box(b, "steel_dark", (-13, 13), (-15, -3), (74, 77))
    f.tube(b, "steel", (77, 79), (0, -9, 6, 6), power=2)
    for name, (x, y, z, r, wide) in WHEELS.items():
        s = 1 if x > 0 else -1
        bar(f, b, "steel_dark", (s * 18, y, z), (x - s * 5, y, z), 2.0)
        bar(f, b, "steel_light", (s * 18, y - 3, z + 14), (x - s * 7, y - 2, z + 2), 1.3)
        wheel(f, "wheel_" + name, x, y, z, r, wide, "yellow" if y > 0 else "steel")
    sw = "steering_wheel"
    for n in range(40):                                                         # round, leaning back to the driver
        a = n * math.pi / 20
        x, up = math.cos(a) * 8, math.sin(a) * 8
        f.put(sw, "black", (round(x), round(3.3 + up * .605), round(29 + up * .797)))
        f.put(sw, "black", (round(x), round(4.3 + up * .605), round(29 + up * .797)))
    for n in range(-7, 8):
        f.put(sw, "steel", (n, 3, 29), (n, 4, 29))


# The harpoon's gun, on the buggy's roof, in the pieces that move on their own (corsa.luau puts them together, by these).
TRUNNION, DRUM, PIVOT, BED = 13, 8, (5, 22, 3), 4            # up from its foot; up; on the cradle: aside, ahead, up; up, where the harpoon lies


def torretta(f):
    """What turns about its foot: the ring and the fork the cradle hangs in."""
    f.tube("a", "steel", (0, 2), (0, 0, 9, 9), power=2)
    f.box("a", "steel_dark", (-8, 8), (-6, 6), (2, 4))
    for x in (-9, 6):
        f.box("a", worn("red", .25), (x, x + 3), (-5, 5), (4, 11))
        f.box("a", worn("red", .25), (x, x + 3), (-3, 3), (11, 15))
    for x in (-10, 9):
        f.box("a", "steel_light", (x, x + 1), (-2, 2), (11, 15))


def torretta_culla(f):
    """What tips in the fork, about its middle: the bed, the yoke of the two arms, the sight."""
    f.box("a", "steel", (-6, 6), (-2, 2), (-2, 2))
    f.box("a", "steel_dark", (-3, 3), (-13, 26), (1, 3))
    for x in (-3, 2):
        f.box("a", "steel_light", (x, x + 1), (-11, 26), (3, 4))
    f.box("a", worn("yellow", .2), (-7, 7), (19, 25), (0, 5))
    f.box("a", "red_dark", (-3, 3), (-15, -12), (-1, 7))                         # no longer: whoever rides behind has his face there
    f.box("a", "steel_light", (-1, 1), (17, 19), (5, 9))


def torretta_argano(f):
    """The winch, with the rope on it: turns about its axle."""
    for i in range(-5, 5):
        for j in range(-8, 8):
            for k in range(-8, 8):
                r = math.hypot(j + .5, k + .5)
                if r < 4.8 or r < 6.6 and i in (-5, 4) and int((math.atan2(k + .5, j + .5) + math.pi) * 8 / math.pi) % 4:
                    f.put("a", "steel" if i in (-5, 4) else "rope" if i % 2 else "rope_dark", (i, j, k))


def braccio(s):
    def made(f):
        """One arm of the spring, from its pivot."""
        f.ball("a", "steel_light", (0, 0, 0), (2.4, 2.4, 3))
        bar(f, "a", worn("red", .25), (0, 0, 0), (s * 9, -4, 0), 2.1)
        bar(f, "a", worn("red", .25), (s * 9, -4, 0), (s * 17, -11, 0), 1.5)
        f.ball("a", "steel_light", (s * 17, -11, 0), (1.6, 1.6, 1.8))
    return made


def manovella(f):
    """The crank at the cage's right, for whoever rides behind: its handle up, towards him."""
    for a in range(-7, 7):
        for b in range(-7, 7):
            r = math.hypot(a + .5, b + .5)
            if 4.6 < r < 6.4 or r < 1.8 or abs(a + .5) < 1 and r < 6:
                f.put("a", "steel" if r < 4.6 else "red", (0, a, b))
    f.box("a", "wood", (-5, 0), (-1, 1), (3, 5))


def buggy_whole(f):
    """The same with nobody in it, in one piece: parked, its harpoon loaded."""
    buggy(f)
    foot = 79
    for make, x, y, z in ((torretta, 0, 0, 0), (torretta_culla, 0, 0, TRUNNION), (torretta_argano, 0, 0, DRUM),
                          (braccio(1), PIVOT[0], PIVOT[1], TRUNNION + PIVOT[2]), (braccio(-1), -PIVOT[0], PIVOT[1], TRUNNION + PIVOT[2]),
                          (arpione, 0, 0, TRUNNION + BED), (manovella, 18, -24, 64 - foot)):
        for cubes in thing(COLOURS, make, GLOW)().bones.values():
            f.bones["body"].update({(i + x, j + y - 9, k + z + foot): c for (i, j, k), c in cubes.items()})
    one = {}
    for cubes in f.bones.values():
        one.update(cubes)
    f.bones = {"a": one}


# --------------------------------------------------------------- the raiders' trike: stood upon, .04 to a cube
def trike(f, wheels=True, who=0):
    """Three of them race, and each has his own (gara.luau): 1 rams, 2 has his grapple's reel, 3 leaks oil from two drums."""
    rag = ("red", "red", "yellow", "blue")[who]
    paint = worn(rag, .35, 8)
    if who == 1:
        for s in (-1, 1):
            bar(f, "a", "steel_dark", (s * 11, 6, 12), (s * 12, 54, 12), 1.4)
        bar(f, "a", "steel", (-15, 54, 12), (15, 54, 12), 2)
        for x in (-14, -7, 0, 7, 14):
            for n in range(9):
                r = 2.4 - n * .25
                f.box("a", "steel_light", (round(x - r), round(x + r) + 1), (55 + n, 56 + n), (round(12 - r), round(12 + r) + 1))
    elif who == 2:
        for i in range(-7, 7):                                                  # the reel, across, behind him
            for j in range(-9, 9):
                for k in range(-9, 9):
                    d = math.hypot(j + .5, k + .5)
                    if d < (9 if i in (-7, 6) else 6.6 + (i % 2) * .6):
                        f.put("a", "steel_dark" if i in (-7, 6) else "rope" if i % 2 else "rope_dark", (i, -34 + j, 22 + k))
        for x in (-9, 8):
            bar(f, "a", "steel", (x, -26, 8), (x, -34, 22), 1)
    elif who == 3:
        for x in (-7, 7):
            for i in range(-6, 6):
                for j in range(-6, 6):
                    d = math.hypot(i + .5, j + .5)
                    for k in range(9, 29):
                        if d < (6 if k in (9, 15, 22, 28) else 5.5):
                            f.put("a", "steel_dark" if k in (9, 15, 22, 28) else "black" if noise((i + x) // 2, j // 2, k // 5) < .3 else "blue_dark", (x + i, -33 + j, k))
            bar(f, "a", "black", (x, -39, 12), (x, -42, 3), 1.2)
    f.box("a", "steel_dark", (-12, 12), (-26, 8), (6, 8))                       # the platform he stands on
    f.box("a", paint, (-13, -11), (-26, 6), (8, 17))
    f.box("a", paint, (11, 13), (-26, 6), (8, 17))
    f.box("a", "steel_dark", (-5, 5), (4, 26), (8, 17))                         # the engine, between him and the wheel
    f.box("a", "steel_light", (-7, 7), (8, 20), (12, 15))
    f.box("a", paint, (-4, 4), (3, 22), (17, 21))
    for x in (-3, 3):
        bar(f, "a", "steel", (x, 38, 10), (x, 22, 28), 1)
    bar(f, "a", "steel_light", (-11, 16, 30), (11, 16, 30), 1)                  # handlebars
    f.box("a", "lamp", (-3, 3), (29, 30), (22, 27))
    f.box("a", "steel_dark", (-4, 4), (26, 29), (21, 28))
    f.ball("a", "bone", (0, 33, 32), (4, 5, 4))                                 # somebody's skull, for show
    f.put("a", "black", (-2, 37, 32), (1, 37, 32), (-2, 37, 33), (1, 37, 33))
    for x in (-14, 13):                                                         # spikes at the hubs, exhausts
        s = 1 if x > 0 else -1
        for n in range(9):
            r = 3 - n // 3
            f.box("a", "steel_light", (x + s * n + s * 4, x + s * n + s * 4 + 1), (-18 - r // 2, -18 + (r + 1) // 2), (11 - r // 2, 11 + (r + 1) // 2))
        bar(f, "a", "steel_light", (x * .8, -24, 14), (x, -36, 24), 1.6)
    if wheels:
        wheel(f, "a", 0, 40, 10, 10, 6)
        for x in (-15, 15):
            wheel(f, "a", x, -18, 11, 11, 7)
    bar(f, "a", "wood", (-9, -25, 8), (-9, -27, 58), .8)                        # a pole with a rag
    for k in range(44, 57):
        for n in range(0, 14 - (k - 44) // 2):
            f.put("a", rag if noise(n, k, 3) < .8 else rag + "_dark", (-9 + round(math.sin(n * .7)), -28 - n, k))


def trike_wheel(r, wide):
    """One of its wheels, about its own middle, with four spokes and a dab of paint, to be seen turning (corsa.luau)."""
    def make(f):
        wheel(f, "a", 0, 0, 0, r, wide)
        for i in (-wide // 2, wide - wide // 2 - 1):
            for a in range(-r, r):
                for b in range(-r, r):
                    d = math.hypot(a + .5, b + .5)
                    if r * .2 < d < r * .55 and min(abs(a + .5), abs(b + .5)) < 1:
                        f.put("a", "steel_light", (i, a, b))
                    elif r * .62 < d < r * .9 and abs(a + .5) < 2 and b > 0:
                        f.put("a", "bone", (i, a, b))
    return make


# --------------------------------------------------------------- the long machine: .08 to a cube, sixteen metres
def camion(f):
    """A bus's front, a wing, a truck's bones, an aeroplane's engine: whatever the road has left. The deck is at 24."""
    bus, side, wing = worn("blue", .34, 14), worn("yellow", .4, 14), worn("steel", .3)
    f.box("a", "steel_dark", (-9, 9), (-96, 92), (11, 16))                      # its spine
    # The cab: half a bus, barred.
    f.box("a", bus, (-22, 22), (54, 90), (14, 48))
    f.cut("a", lambda i, j, k: abs(i + .5) < 20 and 56 < j < 88 and 20 < k < 46)
    for i in range(-19, 19):
        for k in range(31, 44):
            f.put("a", "steel_dark" if (i + 19) % 6 == 0 or k == 37 else "glass", (i, 89, k))
    for s in (-1, 1):
        for j in range(58, 86):
            for k in range(32, 43):
                f.put("a", "steel_dark" if j % 7 == 0 else "glass", (21 if s > 0 else -22, j, k))
        f.box("a", "steel", (s * 15 - 4, s * 15 + 4), (90, 92), (21, 28))       # lamps
        f.box("a", "lamp", (s * 15 - 3, s * 15 + 3), (92, 93), (22, 27))
        for n in range(3):                                                      # stacks up its back
            x = s * (12 + n * 4)
            f.tube("a", "steel_light" if n % 2 else "rust", (40, 66 - n * 4), (x, 51, 1.7, 1.7), power=2)
            f.box("a", "black", (x - 1, x + 1), (50, 52), (65 - n * 4, 66 - n * 4))
    f.box("a", "steel_dark", (-20, 20), (56, 88), (48, 50))
    for x in (-14, -5, 4, 13):
        f.box("a", "steel", (x - 1, x + 5), (84, 88), (50, 55))
        f.box("a", "lamp", (x, x + 4), (88, 89), (51, 54))
    # The plough: a wedge of plates with teeth.
    for k in range(3, 24):
        out = 10 + (24 - k) // 2
        for i in range(-27, 27):
            j = 90 + out - abs(i) // 3
            c = "rust" if noise(i // 5, k // 5, 41) < .4 else "steel_dark" if (i // 9) % 2 else "steel"
            f.put("a", c, (i, j, k), (i, j + 1, k))
    for i in range(-24, 25, 8):
        f.tuft("bone", (i, 101 - abs(i) / 3, 6), (0, 1, .1), 9, 4, "a", curl=0)
    # The deck, on the truck's bones, and its sides of whatever there was.
    f.box("a", lambda i, j, k: "wood_dark" if i % 6 == 0 else "wood", (-24, 24), (-98, 50), (21, 24))
    for s in (-1, 1):
        for j in range(-98, 50):
            plate = (j + 98) // 21
            low = (1, 3, 0, 4, 2, 0, 3)[plate % 7]
            c = (side, bus, wing, worn("red", .3, 14))[(plate + (s > 0)) % 4]
            for k in range(13, 27 - low + (0 if (j + 98) % 21 else -2)):
                f.put("a", c, (24 if s > 0 else -25, j, k))
        for j in range(-96, 50, 16):                                            # posts and a chain for a rail
            bar(f, "a", "steel_dark", (s * 23, j, 24), (s * 23, j, 35), 1)
        for j in range(-96, 48):
            sag = round(3 * math.sin((j + 96) % 16 / 16 * math.pi))
            f.put("a", "steel_light" if j % 3 else "steel_dark", (22 if s > 0 else -23, j, 34 - sag))
    # An aeroplane's engine at the tail, lit.
    for j in range(-94, -56):
        r = 12.5 - abs(j + 72) * .1
        for i in range(-14, 14):
            for k in range(26, 54):
                d = math.hypot(i + .5, k - 39.5)
                if d < r and (d > r - 2.5 or j > -60 and False):
                    f.put("a", "red" if j in (-60, -61) else wing, (i, j, k))
                elif d < r - 2.5 and j == -72:
                    f.put("a", "fire" if d < 5 else "steel_dark" if int(math.atan2(k - 39.5, i + .5) * 4) % 2 else "steel", (i, j, k))
    f.box("a", "steel_dark", (-4, 4), (-84, -62), (24, 28))
    # What it carries: tyres, drums, a mast of lamps, a bus's seat like a throne.
    for x, y, n in ((-15, 40, 4), (13, 41, 3), (-16, 24, 2)):
        for q in range(n):
            f.tube("a", "tyre" if q % 2 else "tyre_light", (24 + q * 4, 28 + q * 4), (x, y, 6.5, 6.5), power=2)
    for x, y, c in ((16, 26, "red"), (17, 14, "blue"), (-17, -46, "yellow"), (17, -48, "rust")):
        f.tube("a", worn(c, .25) if c != "rust" else "rust", (24, 36), (x, y, 4.6, 4.6), power=2)
        f.tube("a", "steel_dark", (30, 31), (x, y, 5, 5), power=2)
    bar(f, "a", "steel_dark", (0, 44, 24), (0, 44, 80), 1.6)
    bar(f, "a", "steel_dark", (-12, 44, 74), (12, 44, 74), 1.1)
    for x in (-12, -4, 4, 12):
        f.box("a", "lamp", (x - 2, x + 2), (45, 47), (71, 76))
    for x, y in ((-20, -50), (20, -50), (-20, 48), (20, 48)):                   # stays
        bar(f, "a", "rope_dark", (0, 44, 72), (x, y, 26), .5)
    f.box("a", "red_dark", (-7, 7), (8, 20), (24, 31))
    f.box("a", lambda i, j, k: "red_dark" if (i // 3 + k // 3) % 3 == 0 else "red", (-8, 8), (18, 22), (24, 50))
    for x in (-9, 7):
        f.box("a", "steel_light", (x, x + 2), (6, 20), (35, 37))
    # Axles, and the three rings a harpoon can hold.
    for j in (70, -30, -56, -82):
        f.box("a", "steel_dark", (-24, 24), (j - 2, j + 2), (10, 14))
    for at, axis in (((0, -100, 18), 1), ((-28, -8, 18), 0), ((28, 8, 18), 0)):
        for n in range(48):
            a = n * math.pi / 24
            for r in (5, 6):
                c = [at[0], at[1], at[2] + round(math.sin(a) * r)]
                c[1 - axis] += round(math.cos(a) * r)
                f.put("a", "red", tuple(c))
                c[axis] += 1
                f.put("a", "red", tuple(c))
        s = 1 if at[0] > 0 else -1
        if axis == 1:
            f.box("a", "steel_dark", (-2, 2), (-100, -96), (12, 16))
        else:
            f.box("a", "steel_dark", (at[0], at[0] - s * 4), (at[1] - 2, at[1] + 2), (11, 15)) if s < 0 else f.box("a", "steel_dark", (at[0] - 4, at[0] + 1), (at[1] - 2, at[1] + 2), (11, 15))


def ruota(f):
    wheel(f, "a", 0, 0, 0, 12, 8, "rust")


def arpione(f):
    """From the hand to the barbs: the point at the model's -z."""
    f.box("a", "steel", (-1, 1), (-22, 20), (-1, 1))
    for n in range(9):
        w = max(1, 5 - n // 2)
        f.box("a", "steel_light", (-w, w), (20 + n, 21 + n), (-1, 1))
    for s in (-1, 1):
        bar(f, "a", "red", (s * 1.5, 20, 0), (s * 7, 11, 0), 1)
    f.box("a", "red_dark", (-2, 2), (-24, -18), (-2, 2))


def rottame(f):
    """What falls off the machine: an engine block with a wheel still on it, lying on its side."""
    f.box("a", worn("steel", .4), (-12, 12), (-9, 10), (0, 15))
    f.box("a", "steel_dark", (-9, 9), (-7, 8), (15, 19))
    for x in (-9, -3, 3):
        f.box("a", "steel_light", (x, x + 4), (10, 13), (3, 14))
    bar(f, "a", "rust", (12, 0, 7), (20, 2, 7), 2)
    wheel(f, "a", 21, 2, 9, 9, 6)
    bar(f, "a", "steel_light", (-10, -8, 12), (-19, -14, 22), 1.6)


def bidone(f):
    """A drum of something that burns, on its side: it rolls."""
    for i in range(-14, 14):
        r = 9.6 if i in (-14, 13, -5, 4) else 8.8
        for j in range(-10, 10):
            for k in range(0, 20):
                if math.hypot(j + .5, k - 9.5) < r:
                    f.put("a", "steel_dark" if r > 9 else "yellow" if -3 <= i < 3 and (j + k) % 6 < 3 else "red" if noise(i // 3, j // 3, k // 3) > .25 else "rust", (i, j, k))


def zavorra(f):
    """What a harpoon's rope ends in: a ball of scrap that digs into the road."""
    f.ball("a", lambda i, j, k: ("rust", "steel_dark", "steel", "rust_dark")[int(noise(i // 4, j // 4, k // 4) * 3.99)], (0, 0, 13), (13, 13, 13))
    for a in range(7):
        x, y = math.cos(a * .9), math.sin(a * .9)
        bar(f, "a", "steel_light", (x * 11, y * 11, 13 + (a % 3 - 1) * 7), (x * 18, y * 18, 13 + (a % 3 - 1) * 11), 1.5)


def bomba(f):
    """What the public throws: a tin of paint, bolts taped round it, a rag for a fuse and the fuse lit."""
    for i in range(-7, 7):
        for j in range(-7, 7):
            r = math.hypot(i + .5, j + .5)
            for k in range(0, 14):
                if r < (6.6 if k in (0, 1, 12, 13) else 6):
                    f.put("a", "steel_light" if k in (0, 1, 12, 13) else "bone" if 5 <= k < 8 else "red" if noise(i // 3, j // 3, k // 3) > .2 else "rust", (i, j, k))
    for a in range(6):
        x, y = math.cos(a * 1.05) * 6.6, math.sin(a * 1.05) * 6.6
        bar(f, "a", "steel_dark", (x, y, 3), (x, y, 10), .9)
    bar(f, "a", "rope", (0, 0, 14), (2, 1, 19), 1)
    f.box("a", "fire", (1, 4), (0, 3), (19, 22))


def cup(metal):
    """What the Grand Prix is raced for: an engine's piston cup with exhausts for handles, on a hub."""
    def make(f):
        m, d, l = metal, metal + "_dark", metal + "_light"
        for i in range(-12, 12):
            for j in range(-12, 12):
                r = math.hypot(i + .5, j + .5)
                for k in range(0, 34):
                    out = 8 if k < 3 else 6 if k < 5 else 2.4 if k < 12 else 3.4 if k < 14 else 5 + (k - 14) * .32
                    if r < out and not (k > 18 and r < out - 1.6):
                        f.put("a", "steel_dark" if k < 5 else l if k in (13, 25, 33) else d if noise(i // 3, j // 3, k // 3) < .2 else m, (i, j, k))
        for s in (-1, 1):
            bar(f, "a", l, (s * 6, 0, 17), (s * 14, 0, 20), 1.2)
            bar(f, "a", l, (s * 14, 0, 20), (s * 14, 0, 28), 1.2)
            bar(f, "a", l, (s * 14, 0, 28), (s * 9, 0, 31), 1.2)
    return make


# name: (what makes it, metres to a cube, the joints it turns on)
ALL = {
    "buggy": (buggy, .02, True), "buggy_fermo": (buggy_whole, .02, False), "biga": (trike, .04, False), "biga_telaio": (lambda f: trike(f, False), .04, False),
    **{f"biga_telaio_{n}": (lambda f, n=n: trike(f, False, n), .04, False) for n in (1, 2, 3)}, **{f"coppa_{n}": (cup(m), .02, False) for n, m in ((1, "bronze"), (2, "silver"), (3, "gold"))},
       "biga_avanti": (trike_wheel(10, 6), .04, False), "biga_dietro": (trike_wheel(11, 7), .04, False), "camion": (camion, .08, False),
    "ruota": (ruota, .08, False), "arpione": (arpione, .02, False), "torretta": (torretta, .02, False), "torretta_culla": (torretta_culla, .02, False),
    "torretta_argano": (torretta_argano, .02, False), "torretta_braccio_d": (braccio(1), .02, False), "torretta_braccio_s": (braccio(-1), .02, False),
    "manovella": (manovella, .02, False), "rottame": (rottame, .045, False), "bidone": (bidone, .045, False),
    "zavorra": (zavorra, .05, False), "bomba_held": (bomba, .016, False),
    "velo_sposa_held": (velo_sposa, .013, False),                               # in the hand it hangs: the cemetery's own is for show
}


def joints_of(size):
    """The joints: name, parent, where in the world, how turned (its y about which the client turns it)."""
    axle, column = (-.5, -.5, -.5, .5), (.4444, 0, 0, .8958)
    out = [("root", -1, (0, 0, 0), (0, 0, 0, 1)), ("body", 0, (0, 0, 0), (0, 0, 0, 1)), ("steering_wheel", 1, (0, .583, -.066), column)]
    for name, (x, y, z, _, _) in WHEELS.items():
        at = ((x + .5 * (x > 0) - .5 * (x < 0)) * size, (z + .5) * size, -(y + .5) * size)
        if name[0] == "F":
            out.append(("steer_" + name, 1, at, (0, 0, 0, 1)))
            out.append(("wheel_" + name, len(out) - 1, at, axle))
        else:
            out.append(("wheel_" + name, 1, at, axle))
    return out


def turned(q, v):
    x, y, z, w = q
    t = [2 * (y * v[2] - z * v[1]), 2 * (z * v[0] - x * v[2]), 2 * (x * v[1] - y * v[0])]
    return [v[0] + w * t[0] + y * t[2] - z * t[1], v[1] + w * t[1] + z * t[0] - x * t[2], v[2] + w * t[2] + x * t[1] - y * t[0]]


def write(stem, make, size, rigged):
    bones, glow = thing(COLOURS, make, GLOW)().done()
    joints = joints_of(size) if rigged else []
    names = [j[0] for j in joints]
    lists, whose = [], []
    for bone, cubes in bones.items():
        mine = quads(cubes, glow)
        lists += mine
        whose += [names.index(bone) if rigged else 0] * len(mine)
    im, places = picture(list(enumerate(lists)))
    data, views, accessors = bytearray(), [], []

    def new(raw, kind, typ, count, **more):
        data.extend(bytes(-len(data) % 4))
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw)})
        data.extend(raw)
        accessors.append({"bufferView": len(views) - 1, "componentType": kind, "type": typ, "count": count, **more})
        return len(accessors) - 1

    prims, materials = [], []
    for lit in (False, True):
        pos, nrm, uv, idx, joint = [], [], [], [], []
        for n, (axis, way, at, a, b, w, h, shines, _) in enumerate(lists):
            if shines != lit:
                continue
            x, y = places[n]
            first = len(pos)
            corners = [((a, b), (0, 0)), ((a + w, b), (w, 0)), ((a + w, b + h), (w, h)), ((a, b + h), (0, h))]
            for (p, q), (s, t) in corners if way > 0 else corners[::-1]:
                c, d = [0, 0, 0], [0, 0, 0]
                c[axis], c[(axis + 1) % 3], c[(axis + 2) % 3] = (at + (way > 0)) * size, p * size, q * size
                d[axis] = way
                pos.append((c[0], c[2], -c[1]))             # i, j, k to x, z, y: ahead is -z
                nrm.append((d[0], d[2], -d[1]))
                uv.append(((x + 1 + s * PX) / im.width, (y + 1 + t * PX) / im.height))
                joint.append(whose[n])
            idx += [first, first + 1, first + 2, first, first + 2, first + 3]
        if not pos:
            continue
        count = len(pos)
        assert count < 65536, stem
        att = {"POSITION": new(struct.pack(f"<{count * 3}f", *(v for p in pos for v in p)), 5126, "VEC3", count,
                               min=[min(p[m] for p in pos) for m in range(3)], max=[max(p[m] for p in pos) for m in range(3)]),
               "NORMAL": new(struct.pack(f"<{count * 3}f", *(v for p in nrm for v in p)), 5126, "VEC3", count),
               "TEXCOORD_0": new(struct.pack(f"<{count * 2}H", *(round(v * 65535) for p in uv for v in p)), 5123, "VEC2", count, normalized=True)}
        if rigged:
            att["JOINTS_0"] = new(bytes(v for j in joint for v in (j, 0, 0, 0)), 5121, "VEC4", count)
            att["WEIGHTS_0"] = new(struct.pack("<4f", 1, 0, 0, 0) * count, 5126, "VEC4", count)
        prims.append({"attributes": att, "indices": new(struct.pack(f"<{len(idx)}H", *idx), 5123, "SCALAR", len(idx)), "material": len(materials)})
        materials.append({"name": stem + ("_glow" if lit else "_cubes"), "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": .9},
                          **({"emissiveFactor": [1, 1, 1], "emissiveTexture": {"index": 0}} if lit else {})})
    nodes, more = [{"name": stem, "mesh": 0}], {}
    if rigged:
        nodes[0]["skin"] = 0
        binds = b""
        for n, (name, up, at, q) in enumerate(joints):
            here = [a - b for a, b in zip(at, joints[up][2])] if up >= 0 else list(at)
            nodes.append({"name": name, "translation": here, "rotation": list(q)})      # no parent of one of these is turned
            if up >= 0:
                nodes[up + 1].setdefault("children", []).append(n + 1)
            back = (-q[0], -q[1], -q[2], q[3])
            columns = [turned(back, v) for v in ((1, 0, 0), (0, 1, 0), (0, 0, 1))]
            binds += struct.pack("<16f", *(v for c in columns for v in (*c, 0)), *(-v for v in turned(back, at)), 1)
        more["skins"] = [{"joints": list(range(1, len(joints) + 1)), "inverseBindMatrices": new(binds, 5126, "MAT4", len(joints)), "name": "Rig"}]
        nodes.append({"name": "Rig", "children": [0, 1]})
    doc = {"asset": {"version": "2.0", "generator": "tools/make_veicoli.py"}, "scene": 0, "scenes": [{"nodes": [len(nodes) - 1 if rigged else 0]}], "nodes": nodes,
           "meshes": [{"name": stem, "primitives": prims}], "materials": materials, "accessors": accessors, "bufferViews": views, **more,
           "buffers": [{"uri": stem + ".bin", "byteLength": len(data)}], "textures": [{"source": 0, "sampler": 0}],
           "samplers": [{"magFilter": 9729, "minFilter": 9729, "wrapS": 33071, "wrapT": 33071}], "images": [{"uri": stem + "_cubes.png", "mimeType": "image/png"}]}
    im.save(f"{OUT}/{stem}_cubes.png", optimize=True)
    open(f"{OUT}/{stem}.bin", "wb").write(data)
    json.dump(doc, open(f"{OUT}/{stem}.gltf", "w"), separators=(",", ":"))
    print(stem, len(lists), "faces,", len(data) // 1024, "KiB,", os.path.getsize(f"{OUT}/{stem}_cubes.png") // 1024, "KiB of picture")
    if rigged:
        gltf_compact.main(f"{OUT}/{stem}.gltf")
    assert os.path.getsize(f"{OUT}/{stem}.bin") < 1 << 20, stem


if __name__ == "__main__":
    for name, (make, size, rigged) in ALL.items():
        if len(sys.argv) < 2 or name in sys.argv[1:]:
            write(name, make, size, rigged)
