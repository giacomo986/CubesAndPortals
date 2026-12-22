#!/usr/bin/env python3
"""The moves of a stylish fight: written into the robot's skeleton and the graveyard's.

    tools/make_fight_clips.py            (needs nothing but Python)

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
    "duel_guard": [(0, {AR: (28, 0, 8), FR: (88,), HR: (30,), AL: (-6, 0, 10), FL: (22,)}),
                   (1.0, {AR: (30, 0, 8), FR: (90,), HR: (28,), AL: (-9, 0, 12), FL: (26,)}),
                   (2.0, {AR: (28, 0, 8), FR: (88,), HR: (30,), AL: (-6, 0, 10), FL: (22,)})],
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
PLAYER = {
    # Right to left, level; back again, rising; both hands, down.
    "duel_cut1": [(0, pose(LUNGE, {SPINE: (0, -38), AR: (82, -62), FR: (12,), HR: (-70,), AL: (30, 0, 25), FL: (40,)})),
                  (.10, pose(LUNGE, {SPINE: (0, -46), CHEST: (0, -12), AR: (84, -72), FR: (16,), HR: (-62,), AL: (36, 0, 30), FL: (40,)})),
                  (.22, pose(LUNGE, {SPINE: (-8, 34), CHEST: (0, 14), AR: (80, 34), FR: (4,), HR: (-88,), AL: (-30, 0, 35), FL: (20,)})),
                  (.34, pose(LUNGE, {SPINE: (-8, 50), CHEST: (0, 20), AR: (74, 62), FR: (20,), HR: (-84,), AL: (-38, 0, 38), FL: (20,)})),
                  (.50, pose(legs(-14, 16, .04), {SPINE: (0, 26), AR: (52, 50), FR: (42,), HR: (-60,), AL: (-16, 0, 20), FL: (26,)}))],
    "duel_cut2": [(0, pose(LUNGE_R, {SPINE: (-6, 48), CHEST: (0, 16), AR: (48, 66), FR: (28,), HR: (-90,), AL: (-20, 0, 24), FL: (26,)})),
                  (.09, pose(LUNGE_R, {SPINE: (-14, 54), CHEST: (0, 20), AR: (40, 72), FR: (30,), HR: (-120,), AL: (-26, 0, 26), FL: (26,)})),
                  (.21, pose(LUNGE_R, {SPINE: (4, -22), CHEST: (0, -14), AR: (112, -34), FR: (4,), HR: (-84,), AL: (24, 0, 34), FL: (46,)})),
                  (.33, pose(LUNGE_R, {SPINE: (8, -40), CHEST: (0, -18), AR: (128, -58), FR: (14,), HR: (-62,), AL: (34, 0, 38), FL: (52,)})),
                  (.50, pose(legs(16, -14, .04), {SPINE: (0, -20), AR: (92, -36), FR: (60,), HR: (-10,), AL: (14, 0, 20), FL: (36,)}))],
    "duel_cut3": [(0, pose(legs(10, 14, .04), {SPINE: (12,), AR: (150, 14), FR: (40,), HR: (10,), AL: (150, -22), FL: (44,)})),
                  (.16, pose(legs(-20, 50, .02), {SPINE: (18,), CHEST: (8,), AR: (172, 12), FR: (52,), HR: (14,), AL: (172, -20), FL: (56,)})),
                  (.27, pose(legs(-46, 56, .20), {SPINE: (-34,), CHEST: (-12,), AR: (88, 16), FR: (4,), HR: (-58,), AL: (88, -24), FL: (6,)})),
                  (.34, pose(legs(-48, 58, .24), {SPINE: (-44,), CHEST: (-14,), HEAD: (24,), AR: (74, 16), FR: (2,), HR: (-58,), AL: (74, -24), FL: (4,)})),
                  (.52, pose(legs(-48, 58, .24), {SPINE: (-42,), CHEST: (-14,), HEAD: (26,), AR: (74, 16), FR: (2,), HR: (-58,), AL: (74, -24), FL: (4,)})),
                  (.74, pose(legs(-10, 14, .04), {SPINE: (-6,), AR: (30, 4), FR: (40,), HR: (-40,), AL: (10,), FL: (30,)}))],
    # The blade held out ahead of a long rush.
    "duel_thrust": [(0, pose(legs(20, 10, .12), {SPINE: (-6, -50), AR: (40, -30), FR: (96,), HR: (-130,), AL: (70, 20), FL: (10,)})),
                    (.12, pose(legs(-60, 66, .26), {SPINE: (-30, 30), CHEST: (0, 26), HEAD: (24, -40), AR: (112, -8), FR: (0,), HR: (-88,), AL: (-50, 0, 40), FL: (6,)})),
                    (.42, pose(legs(-62, 68, .28), {SPINE: (-32, 32), CHEST: (0, 28), HEAD: (24, -44), AR: (114, -8), FR: (0,), HR: (-88,), AL: (-54, 0, 44), FL: (6,)})),
                    (.60, pose(legs(-14, 16, .04), {SPINE: (-4, 10), AR: (50, 0), FR: (40,), HR: (-50,), AL: (-10, 0, 16), FL: (20,)}))],
    # From the ground up, with whoever it meets.
    "duel_lift": [(0, pose(legs(36, 10, .24), {SPINE: (-34, -40), AR: (-34, -20), FR: (10,), HR: (-70,), AL: (30, 0, 20), FL: (40,)})),
                  (.10, pose(legs(40, 10, .28), {SPINE: (-40, -46), AR: (-44, -20), FR: (8,), HR: (-70,), AL: (36, 0, 20), FL: (46,)})),
                  (.24, pose(legs(-20, 6), {SPINE: (14, 12), CHEST: (10,), HEAD: (14,), AR: (158, -4), FR: (0,), HR: (-66,), AL: (-30, 0, 30), FL: (16,)})),
                  (.44, pose(legs(-26, 10), {SPINE: (20, 20), CHEST: (12,), HEAD: (16,), AR: (178, -4), FR: (4,), HR: (-60,), AL: (-36, 0, 36), FL: (16,)})),
                  (.60, pose(legs(-6, 6), {AR: (90,), FR: (60,), HR: (0,), AL: (0, 0, 14), FL: (20,)}))],
    # In the air: a turn one way, the other, and down like an axe.
    "duel_air1": [(0, pose(AIRY, {SPINE: (0, -44), AR: (86, -70), FR: (14,), HR: (-66,), AL: (40, 0, 40), FL: (40,)})),
                  (.16, pose(AIRY, {SPINE: (-14, 36), CHEST: (0, 16), AR: (76, 40), FR: (4,), HR: (-86,), AL: (-30, 0, 60), FL: (20,)})),
                  (.36, pose(AIRY, {SPINE: (-14, 52), CHEST: (0, 20), AR: (70, 62), FR: (20,), HR: (-80,), AL: (-40, 0, 66), FL: (20,)}))],
    "duel_air2": [(0, pose(AIRY, {HIPS: (0, 0), SPINE: (-10, 40), AR: (70, 60), FR: (16,), HR: (-84,), AL: (-20, 0, 50), FL: (20,)})),
                  (.10, pose(AIRY, {HIPS: (0, -120), SPINE: (-10, -10), AR: (84, -30), FR: (4,), HR: (-84,), AL: (20, 0, 60), FL: (20,)})),
                  (.20, pose(AIRY, {HIPS: (0, -240), SPINE: (-10, -20), AR: (86, -50), FR: (4,), HR: (-84,), AL: (20, 0, 64), FL: (20,)})),
                  (.30, pose(AIRY, {HIPS: (0, -360), SPINE: (-6, -30), AR: (86, -56), FR: (8,), HR: (-80,), AL: (20, 0, 60), FL: (24,)})),
                  (.42, pose(AIRY, {HIPS: (0, -360), SPINE: (0, -10), AR: (70, -30), FR: (40,), HR: (-50,), AL: (10, 0, 40), FL: (30,)}))],
    "duel_drop": [(0, pose(AIRY, {SPINE: (20,), CHEST: (10,), AR: (170, 12), FR: (46,), HR: (6,), AL: (170, -20), FL: (50,)})),
                  (.10, pose(AIRY, {SPINE: (26,), CHEST: (12,), AR: (178, 12), FR: (56,), HR: (10,), AL: (178, -20), FL: (60,)})),
                  (.22, pose(legs(50, 30), {SPINE: (-36,), CHEST: (-10,), HEAD: (24,), AR: (84, 14), FR: (0,), HR: (-62,), AL: (84, -22), FL: (4,)})),
                  (.90, pose(legs(50, 30), {SPINE: (-40,), CHEST: (-10,), HEAD: (24,), AR: (80, 14), FR: (0,), HR: (-62,), AL: (80, -22), FL: (4,)}))],
    # The kneel it ends in.
    "duel_land": [(0, pose({TR: (86,), SR: (-86,), TL: (4,), SL: (-104,), "low": .36}, {SPINE: (-40,), HEAD: (30,), AR: (66, 10), FR: (0,), HR: (-90,), AL: (30, 0, 30), FL: (30,)})),
                  (.22, pose({TR: (86,), SR: (-86,), TL: (4,), SL: (-104,), "low": .36}, {SPINE: (-36,), HEAD: (32,), AR: (66, 10), FR: (0,), HR: (-90,), AL: (36, 0, 30), FL: (30,)})),
                  (.42, pose(legs(10, -8, .04), {AR: (30,), FR: (40,), HR: (-40,), FL: (20,)}))],
    "duel_roll_r": ROLL,
    "duel_roll_l": mirrored(ROLL),
    # Off somebody's head: knees up, then stretched.
    "duel_step": [(0, pose({TR: (90,), SR: (-100,), TL: (70,), SL: (-90,)}, {SPINE: (-16,), AR: (-30, 0, -30), FR: (20,), HR: (-60,), AL: (-30, 0, 30), FL: (20,)})),
                  (.12, pose({TR: (-6,), SR: (-10,), TL: (40,), SL: (-70,)}, {SPINE: (8,), AR: (30, 0, -70), FR: (10,), HR: (-60,), AL: (30, 0, 70), FL: (10,)})),
                  (.24, pose({HIPS: (-180,), TR: (80,), SR: (-90,), TL: (80,), SL: (-90,)}, {SPINE: (-20,), AR: (30, 0, -50), FR: (20,), HR: (-60,), AL: (30, 0, 50), FL: (20,)})),
                  (.36, pose({HIPS: (-360,), TR: (40,), SR: (-50,), TL: (20,), SL: (-40,)}, {AR: (20, 0, -40), FR: (20,), HR: (-60,), AL: (20, 0, 40), FL: (20,)}))],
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
    "duel_hurt": [(0, pose(legs(-10, 20, .06), {SPINE: (22, 20), CHEST: (10,), HEAD: (-20,), AR: (40, 0, -40), FR: (30,), HR: (-40,), AL: (40, 0, 40), FL: (40,)})),
                  (.12, pose(legs(-24, 30, .12), {SPINE: (30, 26), CHEST: (14,), HEAD: (-24,), AR: (60, 0, -50), FR: (30,), HR: (-40,), AL: (60, 0, 50), FL: (40,)})),
                  (.36, pose(legs(-4, 8, .02), {SPINE: (4,), AR: (10,), FR: (30,), HR: (-30,), AL: (10,), FL: (30,)}))],
}

# --------------------------------------------------------------- the dead's
DEAD = {
    # The blow said before it falls: back, both arms up over the head, still for a moment.
    "tell": [(0, pose(legs(-6, 8), {AR: (40,), AL: (40,), FR: (30,), FL: (30,)})),
             (.28, pose(legs(-26, 24, .06), {SPINE: (20, -22), CHEST: (10,), HEAD: (-10,), AR: (166, -10), FR: (50,), AL: (150, 14), FL: (56,)})),
             (.60, pose(legs(-28, 26, .08), {SPINE: (26, -26), CHEST: (12,), HEAD: (-12,), AR: (176, -10), FR: (60,), AL: (160, 14), FL: (66,)}))],
    "strike": [(0, pose(legs(-28, 26, .08), {SPINE: (26, -26), CHEST: (12,), AR: (176, -10), FR: (60,), AL: (160, 14), FL: (66,)})),
               (.12, pose(legs(46, -40, .18), {SPINE: (-46, 20), CHEST: (-10,), HEAD: (26,), AR: (64, 10), FR: (6,), AL: (56, -10), FL: (10,)})),
               (.45, pose(legs(46, -40, .18), {SPINE: (-48, 22), CHEST: (-10,), HEAD: (26,), AR: (56, 10), FR: (6,), AL: (48, -10), FL: (10,)})),
               (.60, pose(legs(10, -8, .04), {SPINE: (-14,), AR: (24,), FR: (30,), AL: (20,), FL: (30,)}))],
    "stagger": [(0, pose(legs(-20, 26, .06), {SPINE: (24, 24), CHEST: (10,), HEAD: (24, 20), AR: (30, 0, -50), FR: (20,), AL: (50, 0, 40), FL: (30,)})),
                (.14, pose(legs(-34, 34, .12), {SPINE: (34, 30), CHEST: (12,), HEAD: (30, 24), AR: (50, 0, -66), FR: (20,), AL: (66, 0, 54), FL: (30,)})),
                (.40, pose(legs(-6, 10, .04), {SPINE: (-12, 6), HEAD: (-20,), AR: (10,), FR: (20,), AL: (14,), FL: (20,)}))],
    # Thrown up: on its back in the air, the limbs behind.
    "airborne": [(0, pose({HIPS: (62,), TR: (30,), SR: (-20,), TL: (14,), SL: (-36,)}, {SPINE: (16,), HEAD: (20,), AR: (70, 0, -40), FR: (16,), AL: (84, 0, 40), FL: (20,)})),
                 (.30, pose({HIPS: (74,), TR: (16,), SR: (-36,), TL: (34,), SL: (-16,)}, {SPINE: (20,), HEAD: (26,), AR: (90, 0, -50), FR: (16,), AL: (66, 0, 50), FL: (20,)})),
                 (.60, pose({HIPS: (62,), TR: (30,), SR: (-20,), TL: (14,), SL: (-36,)}, {SPINE: (16,), HEAD: (20,), AR: (70, 0, -40), FR: (16,), AL: (84, 0, 40), FL: (20,)}))],
    "down": [(0, pose({HIPS: (86,), "low": .60, TR: (10,), SR: (-16,), TL: (20,), SL: (-30,)}, {AR: (20, 0, -60), AL: (20, 0, 60)})),
             (.60, pose({HIPS: (86,), "low": .60, TR: (6,), SR: (-10,), TL: (14,), SL: (-22,)}, {AR: (16, 0, -64), AL: (16, 0, 64)}))],
    "rise": [(0, pose({HIPS: (86,), "low": .60, TR: (10,), SR: (-16,), TL: (20,), SL: (-30,)}, {AR: (20, 0, -60), AL: (20, 0, 60)})),
             (.35, pose({HIPS: (40,), "low": .44, TR: (80,), SR: (-90,), TL: (60,), SL: (-90,)}, {SPINE: (-50,), HEAD: (-10,), AR: (-50,), AL: (-50,), FR: (10,), FL: (10,)})),
             (.60, pose({HIPS: (0,), "low": .24, TR: (70,), SR: (-90,), TL: (10,), SL: (-70,)}, {SPINE: (-40,), HEAD: (-20,), AR: (30,), AL: (20,)})),
             (.80, pose(legs(6, -4), {SPINE: (-6,), AR: (10,), AL: (10,)}))],
    # Walking round whoever it has not dared yet, hunched, the hands ready.
    "prowl": [(0, {SPINE: (-14,), CHEST: (-6,), HEAD: (10,), AR: (44, 0, -8), FR: (46,), AL: (36, 0, 8), FL: (56,)}),
              (.6, {SPINE: (-18,), CHEST: (-6,), HEAD: (12,), AR: (36, 0, -10), FR: (56,), AL: (46, 0, 10), FL: (46,)}),
              (1.2, {SPINE: (-14,), CHEST: (-6,), HEAD: (10,), AR: (44, 0, -8), FR: (46,), AL: (36, 0, 8), FL: (56,)})],
}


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


def main():
    r = Rig(os.path.realpath(f"{ROOT}/mods/robot/robot.gltf"))
    for name, keys in {**ARMS, "duel_shots": PLAYER["duel_shots"]}.items():
        r.clip(name, keys, ARM_BONES, False)
    for name, keys in PLAYER.items():
        if name != "duel_shots":
            r.clip(name, keys, ALL, True)
            if "jet_flame" in r.node:      # the pack's flame is out, as gltf_add_clips has it
                a = r.doc["animations"][-1]
                z = r.view(struct.pack("<3f", 0, 0, 0), 1, "VEC3")
                t = r.view(struct.pack("<f", 0), 1, "SCALAR", min=[0], max=[0])
                a["samplers"].append({"input": t, "output": z, "interpolation": "LINEAR"})
                a["channels"].append({"sampler": len(a["samplers"]) - 1, "target": {"node": r.node["jet_flame"], "path": "scale"}})
    r.save()
    print("robot", len(r.bins[0]))
    for kind in ("scheletro", "scudiero"):
        m = Rig(f"{ROOT}/games/cimitero/mods/cimitero/{kind}.gltf")
        for name, keys in DEAD.items():
            # The prowl's legs are the walk's own.
            m.clip(name, keys, ARM_BONES + [SPINE, CHEST, HEAD] if name == "prowl" else ALL, name != "prowl")
        m.save()
        print(kind, [len(b) for b in m.bins])


if __name__ == "__main__":
    main()
