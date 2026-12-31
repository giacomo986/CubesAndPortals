#!/usr/bin/env python3
"""The moves of a stylish fight: written into the robot's skeleton and the graveyard's.

    tools/make_fight_clips.py [robot|pala|falce|crepa|novelli|anime|trascinato|pubblico|riscava]    (needs nothing but Python; with a name, that one alone)

Poses by hand, a few to a move, and the turns between them left to the
engine. A pose says how each bone is turned from the way it hangs at rest, in
degrees, about the body's own axes and on top of its parent: pitch (an arm up
ahead, a trunk leaning back), yaw (to the left), roll (to the left). Along the
right arm the pitches add up to where what is in the fist points: 0 ahead, 90
up, 180 behind, -90 down.

The player's go into mods/robot/robot.gltf as "duel_*" -- its other bodies
play the robot's clips -- and the dead's into their own files. A clip already
there under that name is replaced; its old keys stay in the .bin, so run this
on the files as they were (git checkout) when the poses change.
"""
import json
import math
import os
import struct
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from turn_tool_clips import Model, inv, mul  # noqa: E402

SPINE, CHEST, HEAD, HIPS = "spine", "chest", "neck", "hips"
AR, FR, HR, AL, FL, HL = "upper_arm_R", "forearm_R", "hand_R", "upper_arm_L", "forearm_L", "hand_L"
TR, SR, TL, SL = "thigh_R", "shin_R", "thigh_L", "shin_L"


def turn(pitch=0.0, yaw=0.0, roll=0.0):
    def about(axis, deg):
        h = math.radians(deg) / 2
        q = [0.0, 0.0, 0.0, math.cos(h)]
        q[axis] = math.sin(h)
        return tuple(q)
    return mul(about(1, yaw), mul(about(0, pitch), about(2, roll)))


def legs(right, left, low=0.0):
    """A stance: each thigh ahead by so much, the knees bent as it takes to keep the feet down."""
    return {TR: (right,), SR: (-abs(right) * .9 - low * 60,), TL: (left,), SL: (-abs(left) * .9 - low * 60,), "low": low}


def pose(*parts, **more):
    p = {}
    for one in parts:
        p.update(one)
    p.update(more)
    return p


def mirrored(clip):
    def flip(p):
        out = {}
        for k, v in p.items():
            if k in ("low", "ahead"):
                out[k] = v
            elif k == "side":
                out[k] = -v
            else:
                v = tuple(v) + (0,) * (3 - len(v))
                k = k[:-2] + {"_L": "_R", "_R": "_L"}[k[-2:]] if k[-2:] in ("_L", "_R") else k
                out[k] = (v[0], -v[1], -v[2])
        return out
    return [(t, flip(p)) for t, p in clip]


LUNGE = legs(-38, 42, .10)          # the left foot ahead
LUNGE_R = legs(42, -38, .10)
AIRY = pose(legs(35, -5), {SR: (-70,), SL: (-45,)})

# --------------------------------------------------------------- the player's
# The blade on the shoulder, over whatever the legs do.
ARMS = {
    "duel_guard": [(0, {AR: (28, 0, 8), FR: (88,), HR: (30,), AL: (-6, 0, -10), FL: (22,)}),
                   (1.0, {AR: (30, 0, 8), FR: (90,), HR: (28,), AL: (-9, 0, -12), FL: (26,)}),
                   (2.0, {AR: (28, 0, 8), FR: (88,), HR: (30,), AL: (-6, 0, -10), FL: (22,)})],
}
# A shovel, in both hands: a long way back, a long way round, and a while to stop.
WIDE = legs(-44, 48, .16)
WIDE_R = legs(48, -44, .16)
SHOVEL = {
    "duel_pala1": [(0, pose(LUNGE, {SPINE: (0, -30), AR: (70, -50), FR: (30,), HR: (-70,), AL: (64, 6), FL: (40, 0, -16)})),
                   (.20, pose(WIDE_R, {SPINE: (4, -62), CHEST: (0, -22), HEAD: (0, 50), AR: (78, -74), FR: (24,), HR: (-70,), AL: (70, 18), FL: (24, 0, -20)})),
                   (.34, pose(WIDE, {SPINE: (-12, 30), CHEST: (0, 16), HEAD: (0, -20), AR: (80, 14), FR: (6, 0, 12), HR: (-86,), AL: (62, -30), FL: (50, 0, -10)})),
                   (.46, pose(WIDE, {SPINE: (-14, 62), CHEST: (0, 26), HEAD: (0, -40), AR: (76, 18), FR: (16, 0, 36), HR: (-84,), AL: (40, -40, -20), FL: (70,)})),
                   (.78, pose(legs(-14, 16, .06), {SPINE: (-4, 34), CHEST: (0, 10), AR: (54, 18), FR: (40, 0, 30), HR: (-62,), AL: (30, -20, -12), FL: (60,)}))],
    "duel_pala2": [(0, pose(WIDE, {SPINE: (-8, 50), CHEST: (0, 18), HEAD: (0, -34), AR: (66, 18), FR: (26, 0, 40), HR: (-80,), AL: (36, -34, -16), FL: (70,)})),
                   (.18, pose(WIDE, {SPINE: (-6, 68), CHEST: (0, 26), HEAD: (0, -46), AR: (70, 18), FR: (24, 0, 52), HR: (-86,), AL: (36, -40, -18), FL: (76,)})),
                   (.32, pose(WIDE_R, {SPINE: (-8, -20), CHEST: (0, -12), HEAD: (0, 16), AR: (84, -30), FR: (8,), HR: (-84,), AL: (72, 8), FL: (30, 0, -18)})),
                   (.46, pose(WIDE_R, {SPINE: (-4, -58), CHEST: (0, -24), HEAD: (0, 44), AR: (82, -74), FR: (14,), HR: (-70,), AL: (74, 18), FL: (20, 0, -22)})),
                   (.78, pose(legs(16, -14, .06), {SPINE: (0, -28), AR: (62, -44), FR: (44,), HR: (-56,), AL: (50, 6), FL: (44, 0, -14)}))],
    "duel_pala3": [(0, pose(legs(14, 18, .10), {SPINE: (-10,), AR: (70, 14), FR: (50,), HR: (-50,), AL: (70, -18), FL: (50, 0, -4)})),
                   (.28, pose(legs(-24, 56, .02), {SPINE: (22,), CHEST: (12,), HEAD: (8,), AR: (176, 12), FR: (62,), HR: (18,), AL: (176, -18), FL: (66, 0, -2)})),
                   (.36, pose(legs(-26, 60, .02), {SPINE: (26,), CHEST: (14,), HEAD: (6,), AR: (180, 12), FR: (66,), HR: (22,), AL: (180, -18), FL: (70, 0, -2)})),
                   (.48, pose(legs(-54, 64, .30), {SPINE: (-46,), CHEST: (-16,), HEAD: (26,), AR: (76, 16), FR: (0,), HR: (-64,), AL: (76, -18), FL: (4, 0, -6)})),
                   (.80, pose(legs(-54, 64, .32), {SPINE: (-50,), CHEST: (-16,), HEAD: (30,), AR: (72, 16), FR: (0,), HR: (-64,), AL: (72, -18), FL: (4, 0, -6)})),
                   (1.05, pose(legs(-12, 16, .06), {SPINE: (-10,), AR: (34, 6), FR: (42,), HR: (-44,), AL: (28, -10), FL: (46,)}))],
    # The edge first, as into hard ground.
    "duel_pala_f": [(0, pose(legs(18, 8, .12), {SPINE: (0, -30), AR: (20, -10, 10), FR: (80,), HR: (-100,), AL: (56, 10), FL: (30, 0, -10)})),
                    (.18, pose(legs(30, 6, .18), {SPINE: (4, -44), CHEST: (0, -10), HEAD: (0, 36), AR: (-14, -6, 18), FR: (104,), HR: (-92,), AL: (54, 14), FL: (34, 0, -12)})),
                    (.31, pose(legs(-58, 64, .26), {SPINE: (-28, 22), CHEST: (0, 14), HEAD: (22, -26), AR: (104, 6), FR: (0,), HR: (-92,), AL: (84, -18), FL: (24, 0, -8)})),
                    (.54, pose(legs(-60, 66, .28), {SPINE: (-30, 24), CHEST: (0, 16), HEAD: (22, -28), AR: (106, 6), FR: (0,), HR: (-92,), AL: (84, -18), FL: (24, 0, -8)})),
                    (.80, pose(legs(-12, 14, .04), {SPINE: (-4, 6), AR: (46, 4), FR: (44,), HR: (-52,), AL: (34, -10), FL: (44,)}))],
    # A shovelful, from the ground to over the shoulder.
    "duel_pala_b": [(0, pose(legs(-30, 36, .20), {SPINE: (-30, 6), HEAD: (14,), AR: (30, 8), FR: (12,), HR: (-70,), AL: (40, -14), FL: (16,)})),
                    (.20, pose(legs(-44, 52, .34), {SPINE: (-52, 10), CHEST: (-10,), HEAD: (24,), AR: (34, 8), FR: (4,), HR: (-60,), AL: (48, -16), FL: (8,)})),
                    (.36, pose(legs(-18, 24, .06), {SPINE: (4, -8), CHEST: (6,), HEAD: (12,), AR: (112, 4), FR: (10,), HR: (-50,), AL: (110, -18), FL: (24,)})),
                    (.50, pose(legs(-8, 14), {SPINE: (20, -26), CHEST: (12, -8), HEAD: (14, 14), AR: (158, 0), FR: (30,), HR: (-24,), AL: (150, -18), FL: (44, 0, -4)})),
                    (.82, pose(legs(-6, 8), {SPINE: (4, -8), AR: (70, 2), FR: (70,), HR: (-20,), AL: (40, -10), FL: (50,)}))],
}
ROLL = [(0, pose(legs(20, 20, .1), {AR: (40,), AL: (40,), FR: (60,), FL: (60,), HR: (-60,)})),
        (.10, pose(low=.36, side=0, **{HIPS: (0, 0, -90), TR: (95,), TL: (95,), SR: (-110,), SL: (-110,), SPINE: (-30,), HEAD: (-30,),
                                       AR: (60,), AL: (60,), FR: (80,), FL: (80,), HR: (-60,)})),
        (.20, pose(low=.42, **{HIPS: (0, 0, -180), TR: (105,), TL: (105,), SR: (-120,), SL: (-120,), SPINE: (-35,), HEAD: (-35,),
                               AR: (60,), AL: (60,), FR: (90,), FL: (90,), HR: (-60,)})),
        (.30, pose(low=.36, **{HIPS: (0, 0, -270), TR: (95,), TL: (95,), SR: (-110,), SL: (-110,), SPINE: (-30,), HEAD: (-20,),
                               AR: (50,), AL: (50,), FR: (70,), FL: (70,), HR: (-60,)})),
        (.42, pose(legs(34, 8, .16), {HIPS: (0, 0, -360), AR: (20,), AL: (20,), FR: (40,), FL: (40,), HR: (-40,)})),
        (.50, pose(legs(6, -4), {HIPS: (0, 0, -360), FR: (20,), FL: (20,)}))]


def whirl(way):
    """Twice round on the ball of a foot, the blade at arm's length."""
    k = []
    for n in range(13):
        up = {TR: (40,), SR: (-80,), TL: (0,), SL: (-8,)} if n % 6 < 3 else {TL: (40,), SL: (-80,), TR: (0,), SR: (-8,)}
        arm = {AR: (86, -64), HR: (-82,)} if way < 0 else {AR: (84, 16), FR: (2, 0, 14), HR: (-84,)}
        k.append((round(n * .042, 3), pose(up, {HIPS: (0, way * 60 * n), SPINE: (-6, -way * 10), AL: (70, 0, -70), FL: (6,), "low": .05}, {FR: (2,)}, arm)))
    return k + [(.64, pose(legs(12, -10, .06), {HIPS: (0, way * 720), AR: (56, 18), FR: (40, 0, 2), HR: (-60,), AL: (10, 0, -20), FL: (24,)}))]


# An arm swung out from the side is a roll away from it: over 0 for the right, under 0 for the left. Across the chest the
# upper arm goes no further than 18, and the elbow's own roll does the rest, or it goes through the ribs.
BACK = {AR: (-10, 0, 26), FR: (40,), HR: (-60,)}         # the blade kept out of the way of the other hand
PLAYER = {
    # Right to left, level; back again, rising; both hands, down.
    "duel_cut1": [(0, pose(LUNGE, {SPINE: (0, -38), AR: (82, -62), FR: (12,), HR: (-70,), AL: (30, 0, -25), FL: (40,)})),
                  (.10, pose(LUNGE, {SPINE: (0, -46), CHEST: (0, -12), AR: (84, -72), FR: (16,), HR: (-62,), AL: (36, 0, -30), FL: (40,)})),
                  (.22, pose(LUNGE, {SPINE: (-8, 34), CHEST: (0, 14), AR: (80, 18), FR: (4, 0, 16), HR: (-88,), AL: (-30, 0, -35), FL: (20,)})),
                  (.34, pose(LUNGE, {SPINE: (-8, 50), CHEST: (0, 20), AR: (74, 18), FR: (20, 0, 44), HR: (-84,), AL: (-38, 0, -38), FL: (20,)})),
                  (.50, pose(legs(-14, 16, .04), {SPINE: (0, 26), AR: (52, 18), FR: (42, 0, 32), HR: (-60,), AL: (-16, 0, -20), FL: (26,)}))],
    "duel_cut2": [(0, pose(LUNGE_R, {SPINE: (-6, 48), CHEST: (0, 16), AR: (48, 18), FR: (28, 0, 48), HR: (-90,), AL: (-20, 0, -24), FL: (26,)})),
                  (.09, pose(LUNGE_R, {SPINE: (-14, 54), CHEST: (0, 20), AR: (40, 18), FR: (30, 0, 54), HR: (-120,), AL: (-26, 0, -26), FL: (26,)})),
                  (.21, pose(LUNGE_R, {SPINE: (4, -22), CHEST: (0, -14), AR: (112, -34), FR: (4,), HR: (-84,), AL: (24, 0, -34), FL: (46,)})),
                  (.33, pose(LUNGE_R, {SPINE: (8, -40), CHEST: (0, -18), AR: (128, -58), FR: (14,), HR: (-62,), AL: (34, 0, -38), FL: (52,)})),
                  (.50, pose(legs(16, -14, .04), {SPINE: (0, -20), AR: (92, -36), FR: (60,), HR: (-10,), AL: (14, 0, -20), FL: (36,)}))],
    "duel_cut3": [(0, pose(legs(10, 14, .04), {SPINE: (12,), AR: (150, 14), FR: (40,), HR: (10,), AL: (150, -18), FL: (44, 0, -4)})),
                  (.16, pose(legs(-20, 50, .02), {SPINE: (18,), CHEST: (8,), AR: (172, 12), FR: (52,), HR: (14,), AL: (172, -18), FL: (56, 0, -2)})),
                  (.27, pose(legs(-46, 56, .20), {SPINE: (-34,), CHEST: (-12,), AR: (88, 16), FR: (4,), HR: (-58,), AL: (88, -18), FL: (6, 0, -6)})),
                  (.34, pose(legs(-48, 58, .24), {SPINE: (-44,), CHEST: (-14,), HEAD: (24,), AR: (74, 16), FR: (2,), HR: (-58,), AL: (74, -18), FL: (4, 0, -6)})),
                  (.52, pose(legs(-48, 58, .24), {SPINE: (-42,), CHEST: (-14,), HEAD: (26,), AR: (74, 16), FR: (2,), HR: (-58,), AL: (74, -18), FL: (4, 0, -6)})),
                  (.74, pose(legs(-10, 14, .04), {SPINE: (-6,), AR: (30, 4), FR: (40,), HR: (-40,), AL: (10,), FL: (30,)}))],
    # The blade held out ahead of a long rush.
    "duel_thrust": [(0, pose(legs(20, 10, .12), {SPINE: (-6, -50), AR: (40, -30), FR: (96,), HR: (-130,), AL: (70, 20), FL: (10,)})),
                    (.12, pose(legs(-60, 66, .26), {SPINE: (-30, 30), CHEST: (0, 26), HEAD: (24, -40), AR: (112, -8), FR: (0,), HR: (-88,), AL: (-50, 0, -40), FL: (6,)})),
                    (.42, pose(legs(-62, 68, .28), {SPINE: (-32, 32), CHEST: (0, 28), HEAD: (24, -44), AR: (114, -8), FR: (0,), HR: (-88,), AL: (-54, 0, -44), FL: (6,)})),
                    (.60, pose(legs(-14, 16, .04), {SPINE: (-4, 10), AR: (50, 0), FR: (40,), HR: (-50,), AL: (-10, 0, -16), FL: (20,)}))],
    # From the ground up, with whoever it meets.
    "duel_lift": [(0, pose(legs(36, 10, .24), {SPINE: (-34, -40), AR: (-34, -8, 16), FR: (10,), HR: (-70,), AL: (30, 0, -20), FL: (40,)})),
                  (.10, pose(legs(40, 10, .28), {SPINE: (-40, -46), AR: (-44, -8, 18), FR: (8,), HR: (-70,), AL: (36, 0, -20), FL: (46,)})),
                  (.24, pose(legs(-20, 6), {SPINE: (14, 12), CHEST: (10,), HEAD: (14,), AR: (158, -4), FR: (0,), HR: (-66,), AL: (-30, 0, -30), FL: (16,)})),
                  (.44, pose(legs(-26, 10), {SPINE: (20, 20), CHEST: (12,), HEAD: (16,), AR: (178, -4), FR: (4,), HR: (-60,), AL: (-36, 0, -36), FL: (16,)})),
                  (.60, pose(legs(-6, 6), {AR: (90,), FR: (60,), HR: (0,), AL: (0, 0, -14), FL: (20,)}))],
    # In the air: a turn one way, the other, and down like an axe.
    "duel_air1": [(0, pose(AIRY, {SPINE: (0, -44), AR: (86, -70), FR: (14,), HR: (-66,), AL: (40, 0, -40), FL: (40,)})),
                  (.16, pose(AIRY, {SPINE: (-14, 36), CHEST: (0, 16), AR: (76, 18), FR: (4, 0, 22), HR: (-86,), AL: (-30, 0, -60), FL: (20,)})),
                  (.36, pose(AIRY, {SPINE: (-14, 52), CHEST: (0, 20), AR: (70, 18), FR: (20, 0, 44), HR: (-80,), AL: (-40, 0, -66), FL: (20,)}))],
    "duel_air2": [(0, pose(AIRY, {HIPS: (0, 0), SPINE: (-10, 40), AR: (70, 18), FR: (16, 0, 42), HR: (-84,), AL: (-20, 0, -50), FL: (20,)})),
                  (.10, pose(AIRY, {HIPS: (0, -120), SPINE: (-10, -10), AR: (84, -30), FR: (4,), HR: (-84,), AL: (20, 0, -60), FL: (20,)})),
                  (.20, pose(AIRY, {HIPS: (0, -240), SPINE: (-10, -20), AR: (86, -50), FR: (4,), HR: (-84,), AL: (20, 0, -64), FL: (20,)})),
                  (.30, pose(AIRY, {HIPS: (0, -360), SPINE: (-6, -30), AR: (86, -56), FR: (8,), HR: (-80,), AL: (20, 0, -60), FL: (24,)})),
                  (.42, pose(AIRY, {HIPS: (0, -360), SPINE: (0, -10), AR: (70, -30), FR: (40,), HR: (-50,), AL: (10, 0, -40), FL: (30,)}))],
    "duel_drop": [(0, pose(AIRY, {SPINE: (20,), CHEST: (10,), AR: (170, 12), FR: (46,), HR: (6,), AL: (170, -18), FL: (50, 0, -2)})),
                  (.10, pose(AIRY, {SPINE: (26,), CHEST: (12,), AR: (178, 12), FR: (56,), HR: (10,), AL: (178, -18), FL: (60, 0, -2)})),
                  (.22, pose(legs(50, 30), {SPINE: (-36,), CHEST: (-10,), HEAD: (24,), AR: (84, 14), FR: (0,), HR: (-62,), AL: (84, -18), FL: (4, 0, -4)})),
                  (.90, pose(legs(50, 30), {SPINE: (-40,), CHEST: (-10,), HEAD: (24,), AR: (80, 14), FR: (0,), HR: (-62,), AL: (80, -18), FL: (4, 0, -4)}))],
    # The kneel it ends in.
    "duel_land": [(0, pose({TR: (86,), SR: (-86,), TL: (4,), SL: (-104,), "low": .36}, {SPINE: (-40,), HEAD: (30,), AR: (66, -6), FR: (0,), HR: (-90,), AL: (30, 0, -30), FL: (30,)})),
                  (.22, pose({TR: (86,), SR: (-86,), TL: (4,), SL: (-104,), "low": .36}, {SPINE: (-36,), HEAD: (32,), AR: (66, -6), FR: (0,), HR: (-90,), AL: (36, 0, -30), FL: (30,)})),
                  (.42, pose(legs(10, -8, .04), {AR: (30,), FR: (40,), HR: (-40,), FL: (20,)}))],
    # What the direction held turns the second and third blows into. Four stabs, quicker than one can count.
    "duel_flurry": [(0, pose(LUNGE_R, {SPINE: (-10, -30), AR: (44, -16), FR: (94,), HR: (-132,), AL: (50, 14), FL: (20,)}))] +
                   [k for n, (yaw, up) in enumerate(((6, 0), (-10, 14), (12, -12), (0, 4))) for k in (
                       (.08 + n * .12, pose(LUNGE_R, {SPINE: (-20, 30), CHEST: (0, 14), HEAD: (12, -34), AR: (92 + up, yaw - 6), FR: (0,), HR: (-80,), AL: (-40, 0, -36), FL: (20,)})),
                       (.14 + n * .12, pose(LUNGE_R, {SPINE: (-14, -8), CHEST: (0, -4), HEAD: (10, 0), AR: (54, yaw - 12), FR: (72,), HR: (-122,), AL: (0, 0, -26), FL: (30,)})))] +
                   [(.66, pose(legs(12, -10, .04), {AR: (40,), FR: (50,), HR: (-60,), AL: (6,), FL: (26,)}))],
    # Down on one knee and right round, the blade at their ankles.
    "duel_sweep": [(t, pose({TR: (88,), SR: (-116,), TL: (34,), SL: (-104,), "low": .40}, {HIPS: (0, y), SPINE: (-24, s), HEAD: (16, -s), AR: (54, min(a, 8)), FR: (4, 0, max(a - 8, 0)), HR: (-50,), AL: (40, 0, -50), FL: (30,)}))
                   for t, y, s, a in ((0, 0, -40, -60), (.10, -30, -46, -70), (.17, 60, 0, -20), (.24, 170, 20, 20), (.32, 280, 30, 40), (.42, 352, 34, 50))] +
                  [(.58, pose(legs(12, -10, .06), {HIPS: (0, 360), AR: (40, 18), FR: (40, 0, 2), HR: (-60,), AL: (10,), FL: (26,)}))],
    "duel_spin_l": whirl(1), "duel_spin_r": whirl(-1),
    # A leap and the widest cut there is.
    "duel_moon": [(0, pose(legs(30, 16, .20), {SPINE: (-10, -44), AR: (70, -60), FR: (30,), HR: (-70,), AL: (40, 0, -30), FL: (40,)})),
                  (.14, pose(legs(36, 20, .24), {SPINE: (-14, -54), CHEST: (0, -16), HEAD: (6, 50), AR: (92, -76), FR: (26,), HR: (-54,), AL: (60, 0, -40), FL: (30,)})),
                  (.24, pose({TR: (60,), SR: (-80,), TL: (-20,), SL: (-40,)}, {HIPS: (0, 60), SPINE: (-6, -10), AR: (86, -30), FR: (0,), HR: (-84,), AL: (10, 0, -60), FL: (10,)})),
                  (.32, pose({TR: (50,), SR: (-70,), TL: (-24,), SL: (-40,)}, {HIPS: (0, 180), SPINE: (-6, 20), AR: (84, 10), FR: (0,), HR: (-86,), AL: (-20, 0, -70), FL: (10,)})),
                  (.40, pose(LUNGE_R, {HIPS: (0, 300), SPINE: (-16, 40), AR: (78, 18), FR: (0, 0, 22), HR: (-86,), AL: (-30, 0, -60), FL: (10,)})),
                  (.50, pose(legs(52, -46, .24), {HIPS: (0, 360), SPINE: (-24, 50), HEAD: (14, -40), AR: (70, 18), FR: (6, 0, 42), HR: (-84,), AL: (-40, 0, -50), FL: (10,)})),
                  (.76, pose(legs(14, -12, .04), {HIPS: (0, 360), SPINE: (0, 16), AR: (46, 18), FR: (44, 0, 12), HR: (-60,), AL: (-8, 0, -16), FL: (22,)}))],
    # In the air. Flat behind the point of the blade; head over heels with it held out; both hands down;
    # round and away; and from below, over backwards.
    "duel_air_thrust": [(0, pose(AIRY, {SPINE: (0, -40), AR: (44, -20), FR: (94,), HR: (-130,), AL: (50, 14), FL: (20,)})),
                        (.08, pose({TR: (-10,), SR: (-14,), TL: (10,), SL: (-50,)}, {HIPS: (-56,), SPINE: (-6, 24), HEAD: (40, -20), AR: (150, -6), FR: (0,), HR: (-88,), AL: (-20, 0, -40), FL: (6,)})),
                        (.34, pose({TR: (-14,), SR: (-10,), TL: (6,), SL: (-44,)}, {HIPS: (-60,), SPINE: (-6, 26), HEAD: (44, -22), AR: (152, -6), FR: (0,), HR: (-86,), AL: (-26, 0, -44), FL: (6,)})),
                        (.48, pose(AIRY, {AR: (70, 0), FR: (30,), HR: (-60,), AL: (10, 0, -30), FL: (20,)}))],
    "duel_air_wheel": [(.06 * n, pose({TR: (84,), SR: (-100,), TL: (70,), SL: (-96,)}, {HIPS: (-90 * n,), SPINE: (-20,), HEAD: (-10,), AR: (96, 8), FR: (0,), HR: (-74,), AL: (84, -16), FL: (30,)})) for n in range(9)] +
                      [(.62, pose(AIRY, {HIPS: (-720,), AR: (60, 0), FR: (40,), HR: (-60,), AL: (20, 0, -30), FL: (30,)}))],
    "duel_air_slam": [(0, pose(AIRY, {SPINE: (14,), AR: (140, 14), FR: (40,), HR: (0,), AL: (140, -18), FL: (44, 0, -2)})),
                      (.12, pose({TR: (-30,), SR: (-80,), TL: (-20,), SL: (-90,)}, {SPINE: (30,), CHEST: (14,), HEAD: (-10,), AR: (178, 12), FR: (56,), HR: (14,), AL: (178, -18), FL: (60, 0, -2)})),
                      (.22, pose({TR: (60,), SR: (-60,), TL: (50,), SL: (-70,)}, {SPINE: (-44,), CHEST: (-14,), HEAD: (20,), AR: (84, 6), FR: (0,), HR: (-76,), AL: (84, -10), FL: (4,)})),
                      (.40, pose({TR: (66,), SR: (-60,), TL: (56,), SL: (-70,)}, {SPINE: (-50,), CHEST: (-14,), HEAD: (24,), AR: (78, 6), FR: (0,), HR: (-82,), AL: (78, -10), FL: (4,)})),
                      (.56, pose(AIRY, {AR: (50,), FR: (40,), HR: (-50,), AL: (20,), FL: (30,)}))],
    "duel_air_hurl": [(0, pose(AIRY, {SPINE: (0, -50), CHEST: (0, -16), HEAD: (0, 50), AR: (90, -74), FR: (24,), HR: (-90,), AL: (84, -18), FL: (30, 0, -36)})),
                      (.12, pose(AIRY, {SPINE: (4, -58), CHEST: (0, -20), HEAD: (0, 56), AR: (94, -80), FR: (30,), HR: (-96,), AL: (88, -18), FL: (34, 0, -42)})),
                      (.20, pose(AIRY, {HIPS: (0, 70), SPINE: (-10, 0), AR: (84, -10), FR: (0,), HR: (-84,), AL: (80, -18), FL: (10, 0, -22)})),
                      (.28, pose(AIRY, {HIPS: (0, 180), SPINE: (-14, 40), AR: (80, 18), FR: (0, 0, 22), HR: (-84,), AL: (30, 0, -50), FL: (10,)})),
                      (.38, pose(AIRY, {HIPS: (0, 300), SPINE: (-10, 50), AR: (76, 18), FR: (10, 0, 42), HR: (-80,), AL: (-20, 0, -60), FL: (10,)})),
                      (.52, pose(AIRY, {HIPS: (0, 360), SPINE: (0, 20), AR: (60, 18), FR: (40, 0, 2), HR: (-60,), AL: (0, 0, -30), FL: (20,)}))],
    "duel_air_lift": [(0, pose(AIRY, {SPINE: (-30, -20), AR: (-30, -10), FR: (10,), HR: (-70,), AL: (30, 0, -30), FL: (40,)})),
                      (.10, pose({TR: (50,), SR: (-30,), TL: (0,), SL: (-60,)}, {HIPS: (40,), SPINE: (-10,), AR: (80, -4), FR: (0,), HR: (-76,), AL: (0, 0, -50), FL: (20,)})),
                      (.20, pose({TR: (90,), SR: (-10,), TL: (30,), SL: (-60,)}, {HIPS: (140,), SPINE: (10,), AR: (160, -4), FR: (0,), HR: (-70,), AL: (0, 0, -60), FL: (20,)})),
                      (.32, pose({TR: (80,), SR: (-70,), TL: (60,), SL: (-80,)}, {HIPS: (260,), SPINE: (-10,), AR: (130, -4), FR: (30,), HR: (-60,), AL: (10, 0, -50), FL: (20,)})),
                      (.44, pose(AIRY, {HIPS: (360,), AR: (80, 0), FR: (40,), HR: (-50,), AL: (10, 0, -30), FL: (20,)}))],
    # The demon's glove, on the left. The hand thrown out and what it caught pulled in.
    "duel_grab": [(0, pose(LUNGE_R, {SPINE: (4, 34), AL: (60, 40), FL: (90,), HL: (-20,), **BACK})),
                  (.10, pose(LUNGE_R, {SPINE: (-14, -36), CHEST: (0, -14), HEAD: (6, 40), AL: (96, 8), FL: (0,), **BACK})),
                  (.26, pose(LUNGE_R, {SPINE: (-14, -38), CHEST: (0, -14), HEAD: (6, 42), AL: (98, 8), FL: (0,), **BACK})),
                  (.38, pose(legs(-20, 34, .10), {SPINE: (12, 34), HEAD: (0, -24), AL: (44, 34), FL: (104,), HL: (20,), **BACK})),
                  (.52, pose(legs(-6, 8, .02), {SPINE: (0, 10), AL: (20, 0, -12), FL: (50,), **BACK}))],
    # Up over the head with somebody in it, and down.
    "duel_bust": [(0, pose(LUNGE_R, {SPINE: (-10, -26), AL: (84, 4), FL: (10,), **BACK})),
                  (.12, pose(legs(20, 12, .10), {SPINE: (-14, -10), AL: (92, 4), FL: (24,), **BACK})),
                  (.34, pose(legs(-14, 22), {SPINE: (24, 12), CHEST: (12,), HEAD: (10,), AL: (176, 6), FL: (10,), **BACK})),
                  (.46, pose(legs(54, -46, .26), {SPINE: (-44, -20), CHEST: (-12,), HEAD: (26,), AL: (72, 2), FL: (0,), AR: (-20, 0, 40), FR: (20,), HR: (-60,)})),
                  (.62, pose(legs(54, -46, .28), {SPINE: (-46, -20), CHEST: (-12,), HEAD: (28,), AL: (70, 2), FL: (0,), AR: (-24, 0, 40), FR: (20,), HR: (-60,)})),
                  (.80, pose(legs(12, -10, .04), {SPINE: (-6,), AL: (20,), FL: (30,), **BACK}))],
    "duel_hook": [(0, pose(legs(12, 34, .24), {SPINE: (-26, 40), AL: (-20, 0, -20), FL: (80,), **BACK})),
                  (.10, pose(legs(14, 36, .28), {SPINE: (-28, 46), AL: (-26, 0, -20), FL: (84,), **BACK})),
                  (.20, pose(legs(6, -20), {SPINE: (12, -26), CHEST: (10,), HEAD: (14, 20), AL: (150, 2), FL: (30,), **BACK})),
                  (.40, pose(legs(10, -26), {SPINE: (18, -34), CHEST: (12,), HEAD: (18, 24), AL: (172, 2), FL: (6,), **BACK})),
                  (.56, pose(legs(6, -6), {AL: (60, 0, -10), FL: (50,), **BACK}))],
    "duel_shove": [(0, pose(legs(20, 14, .10), {SPINE: (6, 44), CHEST: (0, 12), HEAD: (0, -40), AL: (56, 44), FL: (110,), HL: (30,), **BACK})),
                   (.10, pose(legs(22, 14, .12), {SPINE: (8, 50), CHEST: (0, 14), HEAD: (0, -46), AL: (54, 48), FL: (116,), HL: (34,), **BACK})),
                   (.18, pose(legs(58, -50, .24), {SPINE: (-22, -40), CHEST: (0, -14), HEAD: (14, 44), AL: (108, 6), FL: (0,), HL: (60,), AR: (-10, 0, 44), FR: (30,), HR: (-50,)})),
                   (.40, pose(legs(60, -52, .26), {SPINE: (-24, -42), CHEST: (0, -14), HEAD: (14, 46), AL: (110, 6), FL: (0,), HL: (60,), AR: (-14, 0, 46), FR: (30,), HR: (-50,)})),
                   (.56, pose(legs(12, -10, .04), {AL: (30, 0, -10), FL: (40,), **BACK}))],
    # Round once with somebody at the end of it, and let go.
    "duel_whip": [(.09 * n, pose({TR: (30,), SR: (-60,), TL: (0,), SL: (-10,), "low": .05} if n % 2 else {TL: (30,), SL: (-60,), TR: (0,), SR: (-10,), "low": .05},
                                 {HIPS: (0, -60 * n), SPINE: (8, -14), AL: (92, 20), FL: (0,), AR: (40, 0, 50), FR: (20,), HR: (-60,)})) for n in range(7)] +
                 [(.72, pose(legs(14, -12, .06), {HIPS: (0, -360), SPINE: (-6, -30), AL: (60, 0), FL: (20,), **BACK}))],
    # The glove goes on: the hand held up to be looked at, seized -- the arm is dragged down and shakes -- and a fist raised of it.
    "duel_don": [(0, pose(legs(4, -6), {**BACK, AL: (10, 0, -8), FL: (30,)})),
                 (.35, pose(legs(6, -8), {SPINE: (-4, 10), HEAD: (-10, 22), AL: (58, 6), FL: (70,), HL: (-20,), **BACK})),
                 (.62, pose(legs(6, -8), {SPINE: (-5, 10), HEAD: (-12, 24), AL: (60, 6), FL: (72,), HL: (-24,), **BACK})),
                 (.72, pose(legs(26, -24, .14), {SPINE: (-24, 22), CHEST: (-8,), HEAD: (4, 14), AL: (40, 0, -14), FL: (34,), HL: (30,), **BACK})),
                 (.84, pose(legs(26, -24, .13), {SPINE: (-20, 18), CHEST: (-8,), HEAD: (2, 14), AL: (46, 0, -20), FL: (42,), HL: (20,), **BACK})),
                 (.96, pose(legs(26, -24, .15), {SPINE: (-25, 23), CHEST: (-8,), HEAD: (4, 14), AL: (38, 0, -12), FL: (32,), HL: (34,), **BACK})),
                 (1.24, pose(legs(-8, 12, .02), {SPINE: (8, -8), CHEST: (6,), HEAD: (2, 14), AL: (74, 0, -8), FL: (96,), HL: (10,), AR: (-20, 0, 34), FR: (30,), HR: (-60,)})),
                 (1.70, pose(legs(-8, 12, .02), {SPINE: (9, -9), CHEST: (6,), HEAD: (0, 16), AL: (76, 0, -8), FL: (100,), HL: (24,), AR: (-20, 0, 34), FR: (30,), HR: (-60,)})),
                 (2.0, pose(legs(4, -6), {**BACK, AL: (16, 0, -8), FL: (36,)}))],
    # The blade is found: taken hold of, drawn to the chest, and up.
    "duel_draw": [(0, pose(legs(6, -8), {AR: (20, 0, 8), FR: (30,), AL: (4, 0, -8), FL: (16,)})),
                  (.32, pose(legs(30, -20, .10), {SPINE: (-18, 22), HEAD: (4, -12), AR: (84, 4), FR: (4,), HR: (0,), AL: (-20, 0, -18), FL: (24,)})),
                  (.52, pose(legs(30, -20, .11), {SPINE: (-19, 24), HEAD: (4, -14), AR: (82, 4), FR: (6,), HR: (-20,), AL: (-22, 0, -18), FL: (24,)})),
                  (.78, pose(legs(8, -8, .02), {SPINE: (2, -14), HEAD: (-6, 6), AR: (52, 4), FR: (78,), HR: (-50,), AL: (0, 0, -14), FL: (30,)})),
                  (1.06, pose(legs(-10, 14, .02), {SPINE: (12, 10), CHEST: (8,), HEAD: (22, -8), AR: (172, 0, 6), FR: (4,), HR: (-88,), AL: (-24, 0, -34), FL: (20,)})),
                  (1.84, pose(legs(-10, 14, .02), {SPINE: (14, 12), CHEST: (9,), HEAD: (24, -10), AR: (174, 0, 6), FR: (4,), HR: (-88,), AL: (-28, 0, -38), FL: (20,)})),
                  (2.10, pose(legs(14, -14, .06), {SPINE: (-6, 14), HEAD: (4, -8), AR: (40, 0, 30), FR: (20,), HR: (-66,), AL: (-6, 0, -20), FL: (26,)})),
                  (2.4, pose(legs(6, -8), {AR: (20, 0, 20), FR: (40,), HR: (-60,), AL: (4, 0, -8), FL: (20,)}))],
    # A dash, flat out behind the shoulder; the second leap, over forwards.
    "duel_dash": [(0, pose(legs(50, -30, .14), {SPINE: (-26, 10), HEAD: (20,), AR: (-30, 0, 30), FR: (20,), HR: (-60,), AL: (-30, 0, -26), FL: (30,)})),
                  (.06, pose(legs(66, -56, .24), {SPINE: (-46, 12), HEAD: (40,), AR: (-56, 0, 30), FR: (6,), HR: (-70,), AL: (-60, 0, -26), FL: (10,)})),
                  (.24, pose(legs(62, -58, .22), {SPINE: (-44, 12), HEAD: (38,), AR: (-54, 0, 30), FR: (6,), HR: (-70,), AL: (-58, 0, -26), FL: (10,)}))],
    "duel_flip": [(0, pose({TR: (40,), SR: (-60,), TL: (0,), SL: (-20,)}, {SPINE: (-10,), AR: (100, 0, 30), FR: (20,), HR: (-60,), AL: (100, 0, -30), FL: (20,)})),
                  (.12, pose({TR: (100,), SR: (-120,), TL: (96,), SL: (-120,)}, {HIPS: (-110,), SPINE: (-26,), HEAD: (-20,), AR: (50, 0, 14), FR: (70,), HR: (-60,), AL: (50, 0, -14), FL: (70,)})),
                  (.24, pose({TR: (104,), SR: (-120,), TL: (100,), SL: (-120,)}, {HIPS: (-240,), SPINE: (-26,), HEAD: (-20,), AR: (50, 0, 14), FR: (70,), HR: (-60,), AL: (50, 0, -14), FL: (70,)})),
                  (.36, pose(AIRY, {HIPS: (-360,), AR: (40, 0, 50), FR: (20,), HR: (-50,), AL: (40, 0, -50), FL: (20,)})),
                  (.46, pose(AIRY, {HIPS: (-360,), AR: (30, 0, 40), FR: (30,), HR: (-50,), AL: (30, 0, -40), FL: (30,)}))],
    "duel_roll_r": ROLL,
    "duel_roll_l": mirrored(ROLL),
    # Off somebody's head: knees up, then stretched.
    "duel_step": [(0, pose({TR: (90,), SR: (-100,), TL: (70,), SL: (-90,)}, {SPINE: (-16,), AR: (-30, 0, 30), FR: (20,), HR: (-60,), AL: (-30, 0, -30), FL: (20,)})),
                  (.12, pose({TR: (-6,), SR: (-10,), TL: (40,), SL: (-70,)}, {SPINE: (8,), AR: (30, 0, 70), FR: (10,), HR: (-60,), AL: (30, 0, -70), FL: (10,)})),
                  (.24, pose({HIPS: (-180,), TR: (80,), SR: (-90,), TL: (80,), SL: (-90,)}, {SPINE: (-20,), AR: (30, 0, 50), FR: (20,), HR: (-60,), AL: (30, 0, -50), FL: (20,)})),
                  (.36, pose({HIPS: (-360,), TR: (40,), SR: (-50,), TL: (20,), SL: (-40,)}, {AR: (20, 0, 40), FR: (20,), HR: (-60,), AL: (20, 0, -40), FL: (20,)}))],
    # Two shots, left and right, the blade away on the shoulder's side.
    "duel_shots": [(0, {AL: (88, 0), FL: (4,), AR: (28, 0, 8), FR: (88,), HR: (30,)}), (.05, {AL: (100, 0), FL: (16,), AR: (28, 0, 8), FR: (88,), HR: (30,)}),
                   (.15, {AL: (88, 0), FL: (4,), AR: (28, 0, 8), FR: (88,), HR: (30,)})],
    # Come on, then: the blade in the ground and a hand that beckons.
    "duel_taunt": [(0, pose(legs(6, -10), {AR: (50, 10), FR: (30,), HR: (-150,)})),
                   (.25, pose(legs(8, -12), {SPINE: (4, -14), HEAD: (0, 16), AR: (44, -14), FR: (20,), HR: (-154,), AL: (70, 10), FL: (30,)})),
                   (.45, pose(legs(8, -12), {SPINE: (6, -14), HEAD: (10, 16), AR: (44, -14), FR: (20,), HR: (-154,), AL: (72, 10), FL: (86,)})),
                   (.60, pose(legs(8, -12), {SPINE: (4, -14), HEAD: (0, 16), AR: (44, -14), FR: (20,), HR: (-154,), AL: (70, 10), FL: (34,)})),
                   (.78, pose(legs(8, -12), {SPINE: (8, -14), HEAD: (12, 16), AR: (44, -14), FR: (20,), HR: (-154,), AL: (72, 10), FL: (90,)})),
                   (1.1, pose(legs(4, -6), {SPINE: (2, -6), AR: (40,), FR: (50,), HR: (-60,), AL: (20,), FL: (40,)}))],
    "duel_hurt": [(0, pose(legs(-10, 20, .06), {SPINE: (22, 20), CHEST: (10,), HEAD: (-20,), AR: (40, 0, 40), FR: (30,), HR: (-40,), AL: (40, 0, -40), FL: (40,)})),
                  (.12, pose(legs(-24, 30, .12), {SPINE: (30, 26), CHEST: (14,), HEAD: (-24,), AR: (60, 0, 50), FR: (30,), HR: (-40,), AL: (60, 0, -50), FL: (40,)})),
                  (.36, pose(legs(-4, 8, .02), {SPINE: (4,), AR: (10,), FR: (30,), HR: (-30,), AL: (10,), FL: (30,)}))],
}

# --------------------------------------------------------------- the dead's
# The bride's scythe: both hands on it, and the whole body goes round with it.
GRIP = {FR: (20, 0, 10), HR: (-78,), AL: (70, -30), FL: (44, 0, -14)}
SCYTHE = {
    # Mown, from the right to the left, as wide as the arms are.
    "duel_falce1": [(0, pose(LUNGE, {SPINE: (0, -34), AR: (64, -50)}, {**GRIP})),
                    (.24, pose(WIDE_R, {SPINE: (-4, -76), CHEST: (0, -28), HEAD: (0, 62), AR: (72, -84), FR: (10,), HR: (-78,), AL: (84, 24), FL: (30, 0, -20)})),
                    (.38, pose(WIDE, {SPINE: (-22, 10), CHEST: (0, 12), HEAD: (6, -4), AR: (74, 4), FR: (4,), HR: (-88,), AL: (68, -24), FL: (48, 0, -10)})),
                    (.52, pose(WIDE, {SPINE: (-20, 74), CHEST: (0, 30), HEAD: (0, -50), AR: (70, 20), FR: (10, 0, 30), HR: (-88,), AL: (40, -50, -20), FL: (70,)})),
                    (.86, pose(legs(-14, 16, .08), {SPINE: (-8, 46), CHEST: (0, 14), HEAD: (0, -30), AR: (54, 18), FR: (34, 0, 30), HR: (-70,), AL: (36, -30, -14), FL: (62,)}))],
    # And back, with the heel of it.
    "duel_falce2": [(0, pose(WIDE, {SPINE: (-10, 56), CHEST: (0, 20), HEAD: (0, -36), AR: (62, 18), FR: (26, 0, 36), HR: (-80,), AL: (36, -40, -16), FL: (70,)})),
                    (.20, pose(WIDE, {SPINE: (-10, 80), CHEST: (0, 30), HEAD: (0, -54), AR: (68, 20), FR: (22, 0, 48), HR: (-88,), AL: (36, -50, -18), FL: (76,)})),
                    (.36, pose(WIDE_R, {SPINE: (-18, -16), CHEST: (0, -12), HEAD: (0, 14), AR: (80, -30), FR: (6,), HR: (-86,), AL: (74, 6), FL: (34, 0, -18)})),
                    (.50, pose(WIDE_R, {SPINE: (-10, -72), CHEST: (0, -30), HEAD: (0, 52), AR: (78, -84), FR: (10,), HR: (-74,), AL: (80, 20), FL: (24, 0, -22)})),
                    (.86, pose(legs(16, -14, .08), {SPINE: (0, -32), AR: (60, -46), FR: (40,), HR: (-60,), AL: (54, 6), FL: (46, 0, -14)}))],
    # Once right round, and half as much again.
    "duel_falce3": [(0, pose(legs(14, -14, .10), {SPINE: (0, -40), AR: (70, -60), FR: (14,), HR: (-80,), AL: (80, 10), FL: (36, 0, -18)})),
                    (.22, pose(legs(-20, 24, .18), {HIPS: (0, 40), SPINE: (-6, -70), CHEST: (0, -26), HEAD: (0, 50), AR: (76, -80), FR: (8,), HR: (-80,), AL: (86, 20), FL: (30, 0, -20)}))] +
                   [(round(.30 + .055 * n, 3), pose(legs(24 * (-1) ** (n // 2), -24 * (-1) ** (n // 2), .16), {HIPS: (0, 40 - 60 * n), SPINE: (-14, 20), CHEST: (0, 12), AR: (78, 4), FR: (2,), HR: (-88,), AL: (66, -30), FL: (50, 0, -10)})) for n in range(1, 10)] +
                   [(1.15, pose(legs(-14, 16, .06), {HIPS: (0, -500 - 220), SPINE: (-6, 30), CHEST: (0, 8), AR: (54, 18), FR: (36, 0, 24), HR: (-66,), AL: (36, -24, -12), FL: (60,)}))],
    # Out as far as it goes, over whoever it is; and home, with them on the end of it.
    "duel_falce_f": [(0, pose(legs(18, 8, .10), {SPINE: (0, -20), AR: (90, -10, 10), FR: (60,), HR: (-60,), AL: (80, 6), FL: (50, 0, -10)})),
                     (.16, pose(legs(-20, 26, .04), {SPINE: (12, -24), HEAD: (0, 20), AR: (140, -8, 10), FR: (50,), HR: (-20,), AL: (130, 0, -6), FL: (60,)})),
                     (.30, pose(legs(-56, 62, .26), {SPINE: (-40, 16), CHEST: (-10, 8), HEAD: (24, -16), AR: (110, 4), FR: (0,), HR: (-86,), AL: (92, -20), FL: (10, 0, -6)})),
                     (.40, pose(legs(-56, 62, .28), {SPINE: (-42, 16), CHEST: (-10, 8), HEAD: (26, -16), AR: (104, 4), FR: (0,), HR: (-92,), AL: (88, -20), FL: (10, 0, -6)})),
                     (.58, pose(legs(34, -26, .16), {SPINE: (16, -34), CHEST: (6, -10), HEAD: (-6, 26), AR: (30, -14, 14), FR: (96,), HR: (-96,), AL: (50, 10), FL: (90, 0, -14)})),
                     (.90, pose(legs(14, -12, .04), {SPINE: (0, -20), AR: (40, -8, 8), FR: (60,), HR: (-64,), AL: (40, 0), FL: (56, 0, -10)}))],
    # From the ground, all round, and up: whoever stood there does not any more.
    "duel_falce_b": [(0, pose(legs(-30, 36, .22), {SPINE: (-30, 30), HEAD: (14, -20), AR: (36, 18), FR: (12, 0, 20), HR: (-76,), AL: (30, -30), FL: (40,)})),
                     (.18, pose(legs(-40, 48, .36), {SPINE: (-48, 50), CHEST: (-8, 14), HEAD: (24, -34), AR: (40, 20), FR: (6, 0, 30), HR: (-72,), AL: (30, -40), FL: (50,)})),
                     (.32, pose(legs(20, -18, .10), {HIPS: (0, -60), SPINE: (-10, -10), AR: (90, -20, 10), FR: (4,), HR: (-70,), AL: (90, 0), FL: (30, 0, -10)})),
                     (.44, pose(legs(-6, 10), {HIPS: (0, -160), SPINE: (18, -20), CHEST: (10,), HEAD: (20,), AR: (166, -6, 10), FR: (12,), HR: (-30,), AL: (160, 0, -8), FL: (30,)})),
                     (.56, pose(legs(6, -8), {HIPS: (0, -270), SPINE: (18, -10), CHEST: (10,), HEAD: (16,), AR: (170, -4, 12), FR: (30,), HR: (-20,), AL: (164, 0, -8), FL: (44,)})),
                     (.70, pose(legs(-8, 10, .04), {HIPS: (0, -360), SPINE: (2, -10), AR: (110, 0, 8), FR: (60,), HR: (-34,), AL: (90, -8, -6), FL: (60,)})),
                     (.92, pose(legs(-6, 8, .02), {HIPS: (0, -360), SPINE: (0, -10), AR: (56, 2), FR: (60,), HR: (-40,), AL: (40, -10), FL: (54,)}))],
}
DEAD = {
    # The blow said before it falls: back, both arms up over the head, still for a moment.
    "tell": [(0, pose(legs(-6, 8), {AR: (40,), AL: (40,), FR: (30,), FL: (30,)})),
             (.28, pose(legs(-26, 24, .06), {SPINE: (20, -22), CHEST: (10,), HEAD: (-10,), AR: (166, -10), FR: (50,), AL: (150, 14), FL: (56,)})),
             (.60, pose(legs(-28, 26, .08), {SPINE: (26, -26), CHEST: (12,), HEAD: (-12,), AR: (176, -10), FR: (60,), AL: (160, 14), FL: (66,)}))],
    "strike": [(0, pose(legs(-28, 26, .08), {SPINE: (26, -26), CHEST: (12,), AR: (176, -10), FR: (60,), AL: (160, 14), FL: (66,)})),
               (.12, pose(legs(46, -40, .18), {SPINE: (-46, 20), CHEST: (-10,), HEAD: (26,), AR: (64, 10), FR: (6,), AL: (56, -10), FL: (10,)})),
               (.45, pose(legs(46, -40, .18), {SPINE: (-48, 22), CHEST: (-10,), HEAD: (26,), AR: (56, 10), FR: (6,), AL: (48, -10), FL: (10,)})),
               (.60, pose(legs(10, -8, .04), {SPINE: (-14,), AR: (24,), FR: (30,), AL: (20,), FL: (30,)}))],
    "stagger": [(0, pose(legs(-20, 26, .06), {SPINE: (24, 24), CHEST: (10,), HEAD: (24, 20), AR: (30, 0, 50), FR: (20,), AL: (50, 0, -40), FL: (30,)})),
                (.14, pose(legs(-34, 34, .12), {SPINE: (34, 30), CHEST: (12,), HEAD: (30, 24), AR: (50, 0, 66), FR: (20,), AL: (66, 0, -54), FL: (30,)})),
                (.40, pose(legs(-6, 10, .04), {SPINE: (-12, 6), HEAD: (-20,), AR: (10,), FR: (20,), AL: (14,), FL: (20,)}))],
    # Thrown up: on its back in the air, the limbs behind.
    "airborne": [(0, pose({HIPS: (62,), TR: (30,), SR: (-20,), TL: (14,), SL: (-36,)}, {SPINE: (16,), HEAD: (20,), AR: (70, 0, 40), FR: (16,), AL: (84, 0, -40), FL: (20,)})),
                 (.30, pose({HIPS: (74,), TR: (16,), SR: (-36,), TL: (34,), SL: (-16,)}, {SPINE: (20,), HEAD: (26,), AR: (90, 0, 50), FR: (16,), AL: (66, 0, -50), FL: (20,)})),
                 (.60, pose({HIPS: (62,), TR: (30,), SR: (-20,), TL: (14,), SL: (-36,)}, {SPINE: (16,), HEAD: (20,), AR: (70, 0, 40), FR: (16,), AL: (84, 0, -40), FL: (20,)}))],
    "down": [(0, pose({HIPS: (86,), "low": .60, TR: (10,), SR: (-16,), TL: (20,), SL: (-30,)}, {AR: (20, 0, 60), AL: (20, 0, -60)})),
             (.60, pose({HIPS: (86,), "low": .60, TR: (6,), SR: (-10,), TL: (14,), SL: (-22,)}, {AR: (16, 0, 64), AL: (16, 0, -64)}))],
    "rise": [(0, pose({HIPS: (86,), "low": .60, TR: (10,), SR: (-16,), TL: (20,), SL: (-30,)}, {AR: (20, 0, 60), AL: (20, 0, -60)})),
             (.35, pose({HIPS: (40,), "low": .44, TR: (80,), SR: (-90,), TL: (60,), SL: (-90,)}, {SPINE: (-50,), HEAD: (-10,), AR: (-50,), AL: (-50,), FR: (10,), FL: (10,)})),
             (.60, pose({HIPS: (0,), "low": .24, TR: (70,), SR: (-90,), TL: (10,), SL: (-70,)}, {SPINE: (-40,), HEAD: (-20,), AR: (30,), AL: (20,)})),
             (.80, pose(legs(6, -4), {SPINE: (-6,), AR: (10,), AL: (10,)}))],
    # Walking round whoever it has not dared yet, hunched, the hands ready.
    "prowl": [(0, {SPINE: (-14,), CHEST: (-6,), HEAD: (10,), AR: (44, 0, 8), FR: (46,), AL: (36, 0, -8), FL: (56,)}),
              (.6, {SPINE: (-18,), CHEST: (-6,), HEAD: (12,), AR: (36, 0, 10), FR: (56,), AL: (46, 0, -10), FL: (46,)}),
              (1.2, {SPINE: (-14,), CHEST: (-6,), HEAD: (10,), AR: (44, 0, 8), FR: (46,), AL: (36, 0, -8), FL: (56,)})],
}


def digs_in():
    """A dead one back to bed (mods/miccia/cimitero.luau, with the same times): down on his knees, the earth out from under
    him with one hand and the other, on his back in the hole, and the last hand out pulls the earth over and pats it."""
    knees = {TR: (14,), SR: (-104,), TL: (14,), SL: (-104,), "low": .40}
    ahead = pose(knees, {SPINE: (-46, 16), CHEST: (-14, 8), HEAD: (14, -14), AR: (124, -6), FR: (26,), HR: (20,), AL: (22, 0, -14), FL: (44,)})
    into = pose(knees, {SPINE: (-60, 10), CHEST: (-18, 4), HEAD: (20, -8), AR: (112, 2), FR: (4,), HR: (-20,), AL: (40, 0, -20), FL: (70,), "low": .44})
    out = pose(knees, {SPINE: (-50, -10), CHEST: (-14, -6), HEAD: (12, 8), AR: (30, 0, 12), FR: (20,), HR: (-40,), AL: (96, 6, -8), FL: (60,)})
    stroke = [(0, ahead), (.13, into), (.31, out)]
    keys = [(0, pose(legs(4, -4), {SPINE: (-4,), HEAD: (-8,)})),
            # A look at the ground, and a shrug.
            (.18, pose(legs(4, -4), {SPINE: (-10,), HEAD: (-26,), AR: (24, 0, 26), FR: (70,), AL: (24, 0, -26), FL: (70,)})),
            (.40, pose(knees, {SPINE: (-20,), HEAD: (-10,), AR: (50,), FR: (40,), AL: (50,), FL: (40,), "low": .36}))]
    for n in range(8):
        at = .5 + .4 * n
        keys += [(round(at + t, 3), p) for t, p in (stroke if n % 2 == 0 else mirrored(stroke))]
    flat = {HIPS: (84,), "low": .60, TR: (8,), SR: (-12,), TL: (4,), SL: (-8,), HEAD: (-6,)}
    folded = {AL: (46, 0, 10), FL: (84, 0, 40)}

    def hand(lean, bend, wrist=0):
        return pose(flat, folded, {AR: (92, 0, lean), FR: (bend,), HR: (wrist,)})
    return keys + [
        (3.75, pose(knees, {SPINE: (6,), HEAD: (10,), AR: (30, 0, 20), FR: (50,), AL: (30, 0, -20), FL: (50,)})),
        (4.10, hand(20, 10)), (4.35, hand(48, 0, -30)), (4.62, hand(-34, 4, -50)), (4.80, hand(40, 0, -30)), (5.02, hand(-26, 6, -50)),
        (5.14, hand(6, 0, -70)), (5.22, hand(6, 34, -80)), (5.32, hand(6, 0, -70)), (5.40, hand(6, 34, -80)), (5.52, hand(4, 0)), (5.90, hand(0, 60))]


# ------------------------------------------------------------- the Novelli's
# A dead pair that waltzes (games/cimitero, novelli.luau). Face to face, his left and her right hand together out to the
# side, his right behind her, hers on his shoulder; three beats of half a second, and down on the first of them.
HOLD_HIM = {AR: (56, 6), FR: (22, 34), HR: (0,), AL: (84, 54), FL: (8,), SPINE: (4,), CHEST: (4,), HEAD: (4, 26)}
HOLD_HER = {AL: (80, 4), FL: (12, -14), HL: (-20,), AR: (84, -54), FR: (8,), SPINE: (12,), CHEST: (8,), HEAD: (14, 30)}
KNEEL = {TR: (86,), SR: (-86,), TL: (4,), SL: (-104,), "low": .36}


def waltz(hold, first):
    """Two bars: ahead with one foot, beside with the other, together; then the other way about."""
    k = []
    for bar in (0, 1):
        s = first if bar == 0 else -first
        for beat, (r, l, low, side) in enumerate(((26 * s, -22 * s, .12, 0), (8 * s, 10 * s, .01, .05 * s), (-6 * s, 4 * s, -.02, .03 * s))):
            lean = {2: 0, 1: 4 * s, 0: 6 * s}[beat]
            p = pose(legs(r, l, low), hold, side=side)
            p[SPINE] = (hold[SPINE][0], 0, lean)
            k.append(((bar * 3 + beat) * .5, p))
    return k + [(3.0, k[0][1])]


def spun(turns, long, arms, n=6, start=0.0):
    """Round and round on one foot."""
    return [(start + long * i / n, pose({TL: (0,), TR: (48,), SR: (-86,), SL: (0,)}, {HIPS: (0, 360 * turns * i / n)}, arms)) for i in range(n + 1)]


UP = {AR: (150, 0, 24), FR: (36,), AL: (150, 0, -24), FL: (36,), HEAD: (12,)}
BOTH = {
    **{k: DEAD[k] for k in ("stagger", "airborne", "down", "rise")},
    # Apart, and each with its arms open for the other. Over the walk's legs.
    "cerca": [(0, {SPINE: (-10,), HEAD: (6, 24), AR: (84, -24), FR: (6,), AL: (78, 30), FL: (14,)}),
              (.8, {SPINE: (-14,), HEAD: (6, -26), AR: (76, -34), FR: (16,), AL: (88, 22), FL: (4,)}),
              (1.6, {SPINE: (-10,), HEAD: (6, 24), AR: (84, -24), FR: (6,), AL: (78, 30), FL: (14,)})],
    # On a knee, nearly undone, a hand out to the other.
    "finito": [(0, pose(KNEEL, {SPINE: (-26,), HEAD: (24,), AL: (92, 6), FL: (4,), AR: (30, 10), FR: (20,)})),
               (.4, pose(KNEEL, {SPINE: (-32,), HEAD: (30,), AL: (100, 2), FL: (0,), AR: (26, 10), FR: (24,)})),
               (.8, pose(KNEEL, {SPINE: (-26,), HEAD: (24,), AL: (92, 6), FL: (4,), AR: (30, 10), FR: (20,)}))],
    # The last one: down for what is left of the other, up with it, a long look, and then the head turns.
    "raccoglie": [(0, pose(legs(6, -6), {SPINE: (-10,), HEAD: (-20,)})),
                  (.35, pose(KNEEL, {SPINE: (-58,), HEAD: (-6,), AR: (62,), FR: (4,), AL: (10,), FL: (40,)})),
                  (.55, pose(KNEEL, {SPINE: (-58,), HEAD: (-6,), AR: (62,), FR: (4,), AL: (10,), FL: (40,)})),
                  (.95, pose(legs(4, -4, .04), {SPINE: (-6,), HEAD: (-26, 10), AR: (54, 24), FR: (66,), AL: (50, -24), FL: (70,)})),
                  (1.5, pose(legs(4, -4, .04), {SPINE: (-8,), HEAD: (-30, 10), AR: (56, 24), FR: (68,), AL: (52, -24), FL: (72,)})),
                  (1.7, pose(legs(-24, 26, .10), {SPINE: (22,), CHEST: (12,), HEAD: (26,), AR: (30, 0, 70), FR: (10,), AL: (30, 0, -70), FL: (10,)})),
                  (2.2, pose(legs(-24, 26, .10), {SPINE: (26,), CHEST: (14,), HEAD: (32,), AR: (34, 0, 76), FR: (10,), AL: (34, 0, -76), FL: (10,)}))],
    # Running with it: bent low, the arm trailing.
    "furia": [(0, {SPINE: (-34,), CHEST: (-8,), HEAD: (34,), AR: (-40, 0, 24), FR: (14,), HR: (-30,), AL: (66, 10), FL: (40,)}),
              (.3, {SPINE: (-38,), CHEST: (-8,), HEAD: (38,), AR: (-50, 0, 30), FR: (10,), HR: (-30,), AL: (50, 0), FL: (60,)}),
              (.6, {SPINE: (-34,), CHEST: (-8,), HEAD: (34,), AR: (-40, 0, 24), FR: (14,), HR: (-30,), AL: (66, 10), FL: (40,)})],
    "furia_alza": [(0, pose(legs(-14, 16, .06), {SPINE: (-10, -20), AR: (60, -30), FR: (40,)})),
                   (.22, pose(legs(-36, 34, .12), {SPINE: (16, -52), CHEST: (4, -18), HEAD: (0, 56), AR: (140, -56), FR: (56,), HR: (10,), AL: (80, 0), FL: (20,)})),
                   (.50, pose(legs(-38, 36, .14), {SPINE: (20, -58), CHEST: (6, -20), HEAD: (0, 62), AR: (148, -60), FR: (64,), HR: (16,), AL: (84, 0), FL: (14,)}))],
    # Across, and back across higher, without a pause.
    "furia_colpo": [(0, pose(legs(-38, 36, .14), {SPINE: (20, -58), CHEST: (6, -20), HEAD: (0, 62), AR: (148, -60), FR: (64,), HR: (16,), AL: (84, 0), FL: (14,)})),
                    (.14, pose(legs(44, -38, .18), {SPINE: (-26, 40), CHEST: (-6, 18), HEAD: (20, -40), AR: (72, 38), FR: (4,), HR: (-50,), AL: (-30, 0, -40), FL: (20,)})),
                    (.32, pose(legs(44, -38, .18), {SPINE: (-24, 54), CHEST: (-6, 22), HEAD: (20, -52), AR: (66, 60), FR: (24,), HR: (-50,), AL: (-40, 0, -44), FL: (20,)})),
                    (.46, pose(legs(-40, 44, .16), {SPINE: (-10, -34), CHEST: (0, -18), HEAD: (10, 40), AR: (112, -46), FR: (4,), HR: (-50,), AL: (60, 0, -40), FL: (30,)})),
                    (.68, pose(legs(-40, 44, .16), {SPINE: (-8, -46), CHEST: (0, -22), HEAD: (10, 50), AR: (120, -66), FR: (14,), HR: (-40,), AL: (66, 0, -44), FL: (30,)})),
                    (.90, pose(legs(-8, 10, .04), {SPINE: (-14,), AR: (30,), FR: (40,), AL: (20,), FL: (30,)}))],
    # Out of breath it has not got, and its eyes on the hand: the time to strike.
    "guarda": [(0, pose(legs(6, -6, .06), {SPINE: (-20,), HEAD: (-24, 8), AR: (56, 22), FR: (62,), AL: (46, -20), FL: (74,)})),
               (.5, pose(legs(6, -6, .10), {SPINE: (-26,), HEAD: (-28, 8), AR: (52, 22), FR: (66,), AL: (42, -20), FL: (78,)})),
               (1.0, pose(legs(6, -6, .06), {SPINE: (-20,), HEAD: (-24, 8), AR: (56, 22), FR: (62,), AL: (46, -20), FL: (74,)}))],
}
NOVELLI = {
    "novello": {**BOTH,
        "valzer": waltz(HOLD_HIM, 1),
        # Down she goes over his knee.
        "casque": [(0, pose(legs(10, -10, .06), HOLD_HIM)),
                   (.35, pose(legs(-44, 52, .20), {SPINE: (-40, 14), CHEST: (-8,), HEAD: (4, 0), AR: (72, 8), FR: (10, 20), AL: (74, 44), FL: (10,)})),
                   (1.0, pose(legs(-46, 54, .24), {SPINE: (-46, 16), CHEST: (-8,), HEAD: (6, 0), AR: (70, 8), FR: (10, 20), AL: (70, 44), FL: (10,)}))],
        # And out, his arm after her.
        "lancio": [(0, pose(legs(-46, 54, .24), {SPINE: (-20, -30), AR: (60, 10), FR: (40,), AL: (60, -10), FL: (50,)})),
                   (.14, pose(legs(-40, 48, .18), {SPINE: (-8, -34), CHEST: (0, -16), HEAD: (6, 40), AL: (94, -8), FL: (0,), HL: (0,), AR: (-20, 0, 56), FR: (20,)})),
                   (1.1, pose(legs(-42, 50, .20), {SPINE: (-10, -36), CHEST: (0, -18), HEAD: (6, 42), AL: (96, -8), FL: (0,), AR: (-24, 0, 62), FR: (16,)}))],
        "ritorno": [(0, pose(legs(-42, 50, .20), {SPINE: (-10, -36), CHEST: (0, -18), HEAD: (6, 42), AL: (96, -8), FL: (0,), AR: (-24, 0, 62), FR: (16,)})),
                    (.35, pose(legs(-20, 24, .08), {SPINE: (6, -10), AL: (130, 20), FL: (40,), AR: (30, 0, 30), FR: (40,)})),
                    (.60, pose(legs(10, -10, .06), HOLD_HIM))],
        # A hand on the heart, one foot behind.
        "inchino": [(0, pose(legs(0, 0))),
                    (.45, pose(legs(22, -20, .06), {SPINE: (-46,), CHEST: (-10,), HEAD: (-14,), AR: (46, 52), FR: (84,), AL: (-14, 0, -56), FL: (10,)})),
                    (1.15, pose(legs(22, -20, .06), {SPINE: (-50,), CHEST: (-10,), HEAD: (-16,), AR: (46, 52), FR: (84,), AL: (-16, 0, -60), FL: (10,)})),
                    (1.6, pose(legs(4, -4), {SPINE: (0,), AR: (70, 10), FR: (10,), AL: (60, 40), FL: (10,)}))],
    },
    "novella": {**BOTH,
        "valzer": waltz(HOLD_HER, -1),
        "casque": [(0, pose(legs(-10, 10, .06), HOLD_HER)),
                   (.35, pose({HIPS: (46,), TL: (-34,), SL: (-22,), TR: (52,), SR: (-60,), "low": .16}, {SPINE: (22,), CHEST: (10,), HEAD: (34,), AL: (74, 0), FL: (10,), AR: (120, 0, 50), FR: (10,)})),
                   (1.0, pose({HIPS: (54,), TL: (-40,), SL: (-24,), TR: (62,), SR: (-40,), "low": .22}, {SPINE: (26,), CHEST: (12,), HEAD: (40,), AL: (70, 0), FL: (10,), AR: (140, 0, 56), FR: (6,)}))],
        # Round once with her arms in, and then the heel.
        "lancio": spun(1, .24, {AR: (60, 40), FR: (80,), AL: (60, -40), FL: (80,)}, 4) +
                  [(.30, pose({HIPS: (34, 360), TR: (72,), SR: (0,), TL: (-34,), SL: (-10,), "low": .06}, {SPINE: (6,), HEAD: (-26,), AR: (40, 0, 76), FR: (4,), AL: (40, 0, -76), FL: (4,)})),
                   (.62, pose({HIPS: (36, 360), TR: (74,), SR: (0,), TL: (-36,), SL: (-10,), "low": .08}, {SPINE: (6,), HEAD: (-28,), AR: (34, 0, 80), FR: (4,), AL: (34, 0, -80), FL: (4,)})),
                   (.85, pose(legs(30, -26, .16), {HIPS: (0, 360), SPINE: (-18,), AR: (20, 0, 50), FR: (20,), AL: (20, 0, -50), FL: (20,)})),
                   (1.1, pose(legs(20, -18, .12), {HIPS: (0, 360), SPINE: (-22,), HEAD: (-8,), AR: (14, 0, 40), FR: (24,), AL: (14, 0, -40), FL: (24,)}))],
        "ritorno": spun(-2, .60, UP, 12),
        # A knee behind the other and the gown held out.
        "inchino": [(0, pose(legs(0, 0))),
                    (.45, pose({TR: (52,), SR: (-74,), TL: (-6,), SL: (-70,), "low": .20}, {SPINE: (-22,), HEAD: (-22,), AR: (14, 0, 48), FR: (24,), AL: (14, 0, -48), FL: (24,)})),
                    (1.15, pose({TR: (56,), SR: (-80,), TL: (-6,), SL: (-76,), "low": .23}, {SPINE: (-26,), HEAD: (-26,), AR: (14, 0, 50), FR: (24,), AL: (14, 0, -50), FL: (24,)})),
                    (1.6, pose(legs(4, -4), {AL: (74, 10), FL: (10,), AR: (60, -40), FR: (10,)}))],
    },
}
OVER_WALK = {"prowl", "cerca", "furia"}        # the legs are the walk's own


class Rig(Model):
    def __init__(self, path):
        super().__init__(path)
        nodes = self.doc["nodes"]
        self.rest = [tuple(n.get("rotation", (0, 0, 0, 1))) for n in nodes]
        self.chain = {}
        for i in range(len(nodes)):
            c, at = [], i
            while at is not None:
                c.append(at)
                at = self.parent.get(at)
            self.chain[i] = c[::-1]

    def world(self, i):
        q = (0.0, 0.0, 0.0, 1.0)
        for n in self.chain[i]:
            q = mul(q, self.rest[n])
        return q

    def local(self, name, angles):
        """The bone's own rotation that turns it by these angles about the body's axes."""
        i = self.node[name]
        up = self.world(self.parent[i])
        return mul(inv(up), mul(turn(*angles), self.world(i)))

    def view(self, raw, count, kind, **more):
        b = min(range(len(self.bins)), key=lambda k: len(self.bins[k]))
        data = self.bins[b]
        data.extend(bytes(-len(data) % 4))
        self.doc["bufferViews"].append({"buffer": b, "byteOffset": len(data), "byteLength": len(raw)})
        data.extend(raw)
        if len(data) > 1 << 20:
            sys.exit(f"{self.files[b]} would be over a mebibyte")
        self.touched.add(b)
        self.doc["accessors"].append({"bufferView": len(self.doc["bufferViews"]) - 1, "componentType": 5126, "count": count,
                                      "type": kind, **more})
        return len(self.doc["accessors"]) - 1

    def clip(self, name, keys, bones, whole):
        bones = [b for b in bones if b in self.node]
        times = [t for t, _ in keys]
        when = self.view(struct.pack(f"<{len(times)}f", *times), len(times), "SCALAR", min=[times[0]], max=[times[-1]])
        channels, samplers = [], []

        def channel(bone, path, out):
            samplers.append({"input": when, "output": out, "interpolation": "LINEAR"})
            channels.append({"sampler": len(samplers) - 1, "target": {"node": self.node[bone], "path": path}})
        made = {}
        for bone in bones:
            raw = b"".join(struct.pack("<4f", *self.local(bone, p.get(bone, (0,)))) for _, p in keys)
            made.setdefault(raw, None)
            if made[raw] is None:
                made[raw] = self.view(raw, len(keys), "VEC4")
            channel(bone, "rotation", made[raw])
        if whole:
            # The hips go down with the knees, about the body's own axes. A model bigger than the robot goes as much further.
            i = self.node[HIPS]
            at = self.doc["nodes"][i].get("translation", (0, 0, 0))
            back = inv(self.world(self.parent[i]))
            out = []
            for _, p in keys:
                v = (p.get("side", 0.0), -p.get("low", 0.0) * .55, 0.0, 0.0)
                d = mul(mul(back, v), inv(back))
                out.append(struct.pack("<3f", *(a + b for a, b in zip(at, d[:3]))))
            channel(HIPS, "translation", self.view(b"".join(out), len(keys), "VEC3"))
        anims = self.doc["animations"]
        anims[:] = [a for a in anims if a["name"] != name]
        anims.append({"name": name, "channels": channels, "samplers": samplers})


ARM_BONES = [AR, FR, HR, AL, FL, HL]
ALL = [HIPS, SPINE, CHEST, HEAD, "head", *ARM_BONES, TR, SR, "foot_R", TL, SL, "foot_L"]


def dead(m, clips):
    for name, keys in clips.items():
        m.clip(name, keys, ARM_BONES + [SPINE, CHEST, HEAD] if name in OVER_WALK else ALL, name not in OVER_WALK)
    m.save()


def novelli():
    """The pair's clips; and the same two when they are half undone: their own cubes, painted otherwise."""
    at = f"{ROOT}/games/cimitero/mods/cimitero/"
    for kind, broken in (("novello", "novello_rotto"), ("novella", "novella_rotta")):
        m = Rig(f"{at}{kind}.gltf")
        dead(m, NOVELLI[kind])
        print(kind, [len(b) for b in m.bins])
        with open(f"{at}{kind}.gltf") as f:
            whole = f.read()
        with open(f"{at}{broken}.gltf", "w") as f:
            f.write(whole.replace(f"{kind}_cubes.png", f"{broken}_cubes.png"))
        for b in (f"{at}{broken}.bin", f"{at}{broken}_2.bin"):
            if os.path.exists(b):
                os.remove(b)


# A soul at peace (games/cimitero, anime.luau). It lifts its face with a hand on its heart; and then it hangs in the light
# with its arms open and its toes down, breathing. The second goes round without a seam.
HANGS = {TR: (4,), SR: (-22,), "foot_R": (-38,), TL: (10,), SL: (-40,), "foot_L": (-42,)}
SOUL = {
    "pace": [(0, pose(legs(0, 0), {HEAD: (-14,), AR: (4, 0, 6), AL: (4, 0, -6), FR: (12,), FL: (12,)})),
             (.7, pose(legs(0, 0), {SPINE: (-4,), HEAD: (-20,), AR: (40, 14), FR: (92, 0, 28), AL: (6, 0, -8), FL: (18,)})),
             (1.3, pose(legs(0, 0), {SPINE: (6,), CHEST: (4,), HEAD: (22,), AR: (42, 14), FR: (94, 0, 28), AL: (10, 0, -20), FL: (20,)})),
             (2.0, pose(legs(0, 0), {SPINE: (8,), CHEST: (6,), HEAD: (28,), AR: (36, 6, 16), FR: (70, 0, 10), AL: (14, 0, -36), FL: (18,)})),
             (6.0, pose(legs(0, 0), {SPINE: (8,), CHEST: (6,), HEAD: (28,), AR: (36, 6, 16), FR: (70, 0, 10), AL: (14, 0, -36), FL: (18,)}))],
    "ascesa": [(t, pose(HANGS, {SPINE: (10 + 2 * b,), CHEST: (8 + 3 * b,), HEAD: (24 + 4 * b,), AR: (14, 0, 62 + 9 * b), FR: (14 - 4 * b,), HR: (14,),
                                AL: (14, 0, -62 - 9 * b), FL: (14 - 4 * b,), HL: (14,), TR: (4 + 3 * b,), TL: (12 - 4 * b,)}))
               for t, b in ((0, 0), (.8, .8), (1.5, 1), (2.3, .5), (3.2, 0))],
}


def anime():
    for kind in ("fabbro", "moglie", "campanaro", "sarta"):
        m = Rig(f"{ROOT}/games/cimitero/mods/cimitero/anima_{kind}.gltf")
        dead(m, SOUL)
        print(kind, [len(b) for b in m.bins])


# The chain in a raider's fist (games/wasteland, frusta.luau): whirled over the head, and brought down ahead at .8.
LASH = {
    "frusta": [(0, pose(legs(-8, 10), {AR: (20, 0, 14), FR: (26,), AL: (8, 0, -12), FL: (22,)})),
               (.18, pose(LUNGE_R, {SPINE: (4, -14), CHEST: (4, -12), AR: (128, 0, 34), FR: (34,), HR: (10,), AL: (34, 0, -22), FL: (40,)})),
               (.32, pose(LUNGE_R, {SPINE: (6, -6), CHEST: (6, 0), AR: (150, 0, 10), FR: (46,), HR: (-14,), AL: (40, 0, -26), FL: (36,)})),
               (.46, pose(LUNGE_R, {SPINE: (6, -18), CHEST: (6, -14), AR: (138, 0, 40), FR: (30,), HR: (12,), AL: (44, 0, -20), FL: (30,)})),
               (.62, pose(LUNGE_R, {SPINE: (14, -22), CHEST: (12, -18), HEAD: (-6, 16), AR: (166, 0, 26), FR: (62,), HR: (20,), AL: (58, 0, -14), FL: (16,)})),
               (.8, pose(legs(-52, 58, .30), {SPINE: (-30, 16), CHEST: (-16, 16), HEAD: (24, -14), AR: (66, 0, -6), FR: (4,), HR: (-18,), AL: (-38, 0, -20), FL: (24,)})),
               (1.0, pose(legs(-50, 56, .32), {SPINE: (-34, 20), CHEST: (-18, 18), HEAD: (28, -16), AR: (40, 0, -12), FR: (6,), AL: (-40, 0, -22), FL: (30,)})),
               (1.25, pose(legs(-26, 30, .12), {SPINE: (-14, 4), CHEST: (-8,), HEAD: (12,), AR: (12, 0, 18), FR: (52,), AL: (-8, 0, -14), FL: (28,)})),
               (1.5, pose(legs(-8, 10), {AR: (20, 0, 14), FR: (26,), AL: (8, 0, -12), FL: (22,)}))],
}


# The one with the flamethrower (games/wasteland, pesa.luau): it is brought to the hip, and shakes him while it burns; and he
# finds out what is on fire.
BURN = {
    "fiamma": [(t, pose(legs(-30 + 2 * b, 34, .16), {SPINE: (8 + 3 * b, -12 + 9 * s), CHEST: (4,), HEAD: (-8, 10), AR: (-4 + 3 * b, 0, 10), FR: (66,), HR: (-64 - 4 * b,),
                                                    AL: (44 + 3 * b, -22), FL: (46,)}))
               for t, b, s in ((0, 0, -1), (.12, 1, -.6), (.24, 0, 0), (.36, 1, .6), (.48, 0, 1), (.60, 1, .6), (.72, 0, 0), (.84, 1, -.6), (.96, 0, -1))],
    "brucia": [(t, pose(legs(26 * s, -26 * s, .06), {SPINE: (12, 26 * s), HEAD: (14, 30 * s), AR: (150, 0, 24 + 12 * s), FR: (40 + 30 * s,), AL: (150, 0, -24 + 12 * s), FL: (40 - 30 * s,)}))
               for t, s in ((0, 0), (.11, 1), (.22, 0), (.33, -1), (.44, 0))],
}


# The race's public (games/wasteland, pista.luau): it hops with its arms up, and the bomb in one of them; and throws it, with a
# step and the whole back, letting go at .75. And who has somebody on a rope, on a trike: hauling at it, hand over hand.
PUBLIC = {
    "tifo": [(t, pose(legs(6 - 16 * up, -6 + 14 * up, .14 * (1 - up)), {SPINE: (4 * up, 8 * s), HEAD: (12 * up, -6 * s), AR: (146 + 14 * up, 0, 36 + 8 * s), FR: (24 - 16 * up,),
                                                                       AL: (146 + 14 * up, 0, -36 + 8 * s), FL: (24 - 16 * up,)}))
             for t, up, s in ((0, 0, 0), (.16, 1, 1), (.34, 0, 0), (.5, 1, -1), (.68, 0, 0))],
    "bomba": [(0, pose(legs(-6, 8), {AR: (60, 0, 12), FR: (50,), AL: (40, 0, -10), FL: (60,)})),
              (.28, pose(legs(-34, 40, .2), {SPINE: (14, -30), CHEST: (10, -20), HEAD: (-6, 34), AR: (-40, 0, 40), FR: (50,), HR: (16,), AL: (84, 10, -8), FL: (12,)})),
              (.55, pose(legs(-40, 48, .26), {SPINE: (20, -36), CHEST: (14, -24), HEAD: (-10, 40), AR: (-58, 0, 52), FR: (64,), HR: (24,), AL: (100, 14, -6), FL: (6,)})),
              (.75, pose(legs(-46, 50, .24), {SPINE: (-12, 14), CHEST: (-8, 14), HEAD: (10, -8), AR: (146, 0, 6), FR: (10,), HR: (-20,), AL: (10, 0, -26), FL: (34,)})),
              (.92, pose(legs(-48, 52, .3), {SPINE: (-30, 30), CHEST: (-16, 20), HEAD: (22, -20), AR: (50, 24, -14), FR: (6,), HR: (-20,), AL: (-30, 0, -30), FL: (30,)})),
              (1.2, pose(legs(-24, 28, .1), {SPINE: (-12, 10), HEAD: (14, -4), AR: (30, 0, 4), FR: (30,), AL: (0, 0, -16), FL: (30,)})),
              (1.5, pose(legs(-6, 8), {AR: (60, 0, 12), FR: (50,), AL: (40, 0, -10), FL: (60,)}))],
}
HAULS = {
    "tira": [(t, pose(legs(34, 40, .1), {SPINE: (12 + 10 * b, 14 * s), CHEST: (6 + 4 * b, 8 * s), HEAD: (-6 - 8 * b, -14 * s), AR: (74 - 26 * s, -8), FR: (18 + 42 * (s + 1) / 2,),
                                         AL: (74 + 26 * s, 8), FL: (18 + 42 * (1 - s) / 2,)}))
             for t, s, b in ((0, 0, 0), (.14, 1, 1), (.28, 0, .2), (.42, -1, 1), (.56, 0, 0))],
}


# On a harpoon's rope, behind the buggy (games/wasteland, arpione.luau): flat out on the belly and head first, both hands to
# the rope, wriggling to be off it, the legs kicking by turns. It goes round without a seam.
def thrown(t, s, k):
    """`s`: to which side it writhes, -1 to 1; `k`: which leg is up, -1 to 1."""
    return (t, pose({HIPS: (-84 - 3 * abs(s), 9 * s, 0), "low": .60 - .05 * abs(s), "side": .05 * s,
                     SPINE: (9, -24 * s, 7 * s), CHEST: (8, -20 * s, 6 * s), HEAD: (22 + 8 * abs(s), 26 * s, 0),
                     AR: (158 + 14 * s, 0, 8), FR: (22 - 18 * s,), HR: (12 * k,), AL: (158 - 14 * s, 0, -8), FL: (22 + 18 * s,), HL: (-12 * k,),
                     TR: (4 - 24 * k, 0, 10), SR: (-34 - 30 * k,), "foot_R": (-34,), TL: (4 + 24 * k, 0, -10), SL: (-34 + 30 * k,), "foot_L": (-34,)}))


DRAGGED = {"trascinato": [thrown(round(i * .08, 2), math.sin(i * math.pi / 6), math.cos(i * math.pi / 3)) for i in range(13)]}
# Whoever can be harpooned; and the same ones when they are half undone: their own cubes, painted otherwise.
HARPOONED = ("moltiplicato", "invitato_cugina", "invitato_parroco", "invitato_testimone", "invitato_zio", "esattore", "fila_testa", "fila_corpo",
             "fila_coda", "vedetta", "spurgo", "tamburino", "trainato", "trainato_piedi", "tobia", "abitante")
UNDONE = {"esattore": "esattore_rotto", "vedetta": "vedetta_rotta", "spurgo": "spurgo_rotto", "tamburino": "tamburino_rotto", "trainato": "trainato_rotto"}


def dragged():
    at = f"{ROOT}/games/wasteland/mods/wasteland/"
    for kind in HARPOONED:
        m = Rig(f"{at}{kind}.gltf")
        dead(m, DRAGGED)
        print(kind, [len(b) for b in m.bins])
        if kind in UNDONE:
            with open(f"{at}{kind}.gltf") as f:
                whole = f.read()
            with open(f"{at}{UNDONE[kind]}.gltf", "w") as f:
                f.write(whole.replace(f"{kind}_cubes.png", f"{UNDONE[kind]}_cubes.png"))


def lash():
    for kind in ("moltiplicato", "invitato_cugina"):
        m = Rig(f"{ROOT}/games/wasteland/mods/wasteland/{kind}.gltf")
        dead(m, LASH)
        print(kind, [len(b) for b in m.bins])


# --------------------------------------------------------------- the man with the crack in his chest (games/soglia)
# On one knee. Both hands flat on it; pushed off it from inside, and pressed back; and resting, when it is shut.
DOWN = {TR: (86,), SR: (-86,), TL: (4,), SL: (-104,), "low": .36}
PRESS = {AR: (80, 20, 40), FR: (130, 30, -30), AL: (76, -14, -36), FL: (128, -30, 30)}
OFF = {AR: (60, 0, 40), FR: (110, 30, 0), AL: (62, 6, -46), FL: (104, -30, 0)}
REST = {AR: (20, -20, 20), FR: (90, 30, -30), AL: (4, 6, -14), FL: (30,)}
CRACK = {
    "crepa_tiene": [(0, pose(DOWN, PRESS, {SPINE: (-16,), CHEST: (-8,), HEAD: (-8, 4)})),
                    (.80, pose(DOWN, PRESS, {SPINE: (-20,), CHEST: (-11,), HEAD: (-12, -2), "low": .37})),
                    (1.60, pose(DOWN, PRESS, {SPINE: (-16,), CHEST: (-8,), HEAD: (-8, 4)}))],
    "crepa_cede": [(0, pose(DOWN, PRESS, {SPINE: (-16,), CHEST: (-8,), HEAD: (-8, 4)})),
                   (.20, pose(DOWN, OFF, {SPINE: (10, 6), CHEST: (8,), HEAD: (22, -8), "low": .34})),
                   (.34, pose(DOWN, OFF, {SPINE: (13, 3), CHEST: (10,), HEAD: (26, 2), "low": .33})),
                   (.48, pose(DOWN, OFF, {SPINE: (9, 7), CHEST: (8,), HEAD: (20, -10), "low": .34})),
                   (.62, pose(DOWN, OFF, {SPINE: (12, 2), CHEST: (9,), HEAD: (24, 0), "low": .33})),
                   (.90, pose(DOWN, PRESS, {SPINE: (-28,), CHEST: (-14,), HEAD: (-20,), "low": .40})),
                   (1.30, pose(DOWN, PRESS, {SPINE: (-16,), CHEST: (-8,), HEAD: (-8, 4)}))],
    "crepa_chiusa": [(0, pose(DOWN, REST, {SPINE: (-6,), CHEST: (-2,), HEAD: (4, 0)})),
                     (1.40, pose(DOWN, REST, {SPINE: (-9,), CHEST: (-5,), HEAD: (6, 6), "low": .365})),
                     (2.80, pose(DOWN, REST, {SPINE: (-6,), CHEST: (-2,), HEAD: (4, 0)}))],
}


def still(r):
    """The pack's flame is out, as gltf_add_clips has it, in the clip just written."""
    if "jet_flame" not in r.node:
        return
    a = r.doc["animations"][-1]
    z = r.view(struct.pack("<3f", 0, 0, 0), 1, "VEC3")
    t = r.view(struct.pack("<f", 0), 1, "SCALAR", min=[0], max=[0])
    a["samplers"].append({"input": t, "output": z, "interpolation": "LINEAR"})
    a["channels"].append({"sampler": len(a["samplers"]) - 1, "target": {"node": r.node["jet_flame"], "path": "scale"}})


def main():
    if sys.argv[1:] == ["anime"]:
        return anime()
    if sys.argv[1:] == ["trascinato"]:
        return dragged()
    if sys.argv[1:] == ["frusta"]:
        return lash()
    if sys.argv[1:] == ["fiamma"]:
        m = Rig(f"{ROOT}/games/wasteland/mods/wasteland/moltiplicato.gltf")
        dead(m, BURN)
        return print("moltiplicato", [len(b) for b in m.bins])
    if sys.argv[1:] == ["pubblico"]:
        for kind, clips in (("abitante", PUBLIC), ("moltiplicato", HAULS)):
            m = Rig(f"{ROOT}/games/wasteland/mods/wasteland/{kind}.gltf")
            dead(m, clips)
            print(kind, [len(b) for b in m.bins])
        return
    if sys.argv[1:] == ["riscava"]:
        m = Rig(f"{ROOT}/games/cimitero/mods/cimitero/scheletro.gltf")
        dead(m, {"riscava": digs_in()})
        return print("scheletro", [len(b) for b in m.bins])
    if sys.argv[1:] == ["novelli"]:
        return novelli()
    r = Rig(os.path.realpath(f"{ROOT}/mods/robot/robot.gltf"))
    if sys.argv[1:] in (["pala"], ["falce"], ["crepa"]):           # those of the shovel, of the scythe, or of the crack, and nothing else
        for name, keys in {"pala": SHOVEL, "falce": SCYTHE, "crepa": CRACK}[sys.argv[1]].items():
            r.clip(name, keys, ALL, True)
            still(r)
        r.save()
        return print("robot", len(r.bins[0]))
    for name, keys in {**ARMS, "duel_shots": PLAYER["duel_shots"]}.items():
        r.clip(name, keys, ARM_BONES, False)
    for name, keys in {**PLAYER, **SHOVEL, **SCYTHE, **CRACK}.items():
        if name != "duel_shots":
            r.clip(name, keys, ALL, True)
            still(r)
    r.save()
    print("robot", len(r.bins[0]))
    if sys.argv[1:] == ["robot"]:
        return
    for kind in ("scheletro", "scudiero"):
        m = Rig(f"{ROOT}/games/cimitero/mods/cimitero/{kind}.gltf")
        dead(m, {**DEAD, "riscava": digs_in()} if kind == "scheletro" else DEAD)
        print(kind, [len(b) for b in m.bins])
    novelli()
    anime()


if __name__ == "__main__":
    main()
