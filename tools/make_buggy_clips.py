#!/usr/bin/env python3
"""What Tobia does on the back of the buggy (games/wasteland), and in the Road Eater's mouth and on its back: clips "bug_*",
"bocca_*" and "dorso_*"; and what those who come out of him do at the weighbridge (pesa.luau), "copia_*", "gig_*", "pesa_*": written into his skeleton.

    tools/make_buggy_clips.py        (needs nothing but Python; after tools/make_sposi_boss.py tobia)

Not angles but places: where his hips, hands and feet are on the buggy, in metres from the middle of its foot (to the
right, up, ahead), and the arms and legs are bent as it takes to get there. So his hands lie on the cage's hoop and on the
winch's handle, and stay there while he breathes, leans or laughs. divora.luau draws him with his origin on the buggy's.
The places are those of tools/make_veicoli.py's buggy (its cubes are .02).
"""
import math
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_fight_clips import ALL, HIPS, ROOT, Rig, inv, mul  # noqa: E402

GRIP_L, GRIP_R = (-.24, 1.485, -.56), (.24, 1.485, -.56)      # on the hoop behind the driver
PEG_L, PEG_R = (-.27, .575, -.62), (.27, .575, -.62)          # what his feet are on
SEAT = (0, .87, -.84)                                         # his hips, on the cushion over the spare
CRANK, THROW = (.31, 1.27, -.66), .085                        # the winch's handle: about where, and how far out
TAU = 2 * math.pi


def add(a, b, k=1.0):
    return tuple(x + y * k for x, y in zip(a, b))


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def unit(a):
    n = math.sqrt(dot(a, a)) or 1.0
    return tuple(x / n for x in a)


def spun(q, v):
    return mul(mul(q, (*v, 0.0)), inv(q))[:3]


def about(axis, deg):
    h = math.radians(deg) / 2
    return (*(x * math.sin(h) for x in axis), math.cos(h))


def bent(pitch=0.0, yaw=0.0, roll=0.0):
    """Leaning back, to the left, tipped to the left: degrees."""
    return mul(about((0, 1, 0), yaw), mul(about((1, 0, 0), pitch), about((0, 0, 1), roll)))


def between(d0, n0, d, n):
    """The turn that takes one pair of square directions to another."""
    a, b = (d0, n0, cross(d0, n0)), (d, n, cross(d, n))
    m = [[sum(b[k][i] * a[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    w = math.sqrt(max(0, 1 + m[0][0] + m[1][1] + m[2][2])) / 2
    x = math.copysign(math.sqrt(max(0, 1 + m[0][0] - m[1][1] - m[2][2])) / 2, m[2][1] - m[1][2])
    y = math.copysign(math.sqrt(max(0, 1 - m[0][0] + m[1][1] - m[2][2])) / 2, m[0][2] - m[2][0])
    z = math.copysign(math.sqrt(max(0, 1 - m[0][0] - m[1][1] + m[2][2])) / 2, m[1][0] - m[0][1])
    return (x, y, z, w)


class Body(Rig):
    def __init__(self, path):
        super().__init__(path)
        self.at = {}
        for name, i in self.node.items():
            if name and i in self.chain:
                p, q = (0.0, 0.0, 0.0), (0.0, 0.0, 0.0, 1.0)
                for n in self.chain[i]:
                    p = add(p, spun(q, self.doc["nodes"][n].get("translation", (0, 0, 0))))
                    q = mul(q, self.rest[n])
                self.at[name] = p

    def view(self, raw, count, kind, **more):
        """A file of the game's stays under a mebibyte: when none has room, another."""
        if min(len(b) for b in self.bins) + len(raw) + 4 > 1 << 20:
            uri = f"tobia_{len(self.bins) + 1}.bin"
            self.doc["buffers"].append({"uri": uri, "byteLength": 0})
            self.files.append(os.path.join(os.path.dirname(self.path), uri))
            self.bins.append(bytearray())
        return super().view(raw, count, kind, **more)

    def limb(self, turn, root, names, to, pole, knee, past):
        """The two turns that bring a limb from `root` to `to`, its joint towards `pole`."""
        a0, b0, c0 = (self.at[n] for n in names)
        a, b = math.dist(a0, b0), math.dist(b0, c0) + past
        d = add(to, root, -1)
        far = min(max(math.sqrt(dot(d, d)), abs(a - b) + .01), (a + b) * .998)
        d = unit(d)
        side = unit(add(pole, d, -dot(pole, d)))
        cos = (a * a + far * far - b * b) / (2 * a * far)
        joint = add(add(root, d, a * cos), side, a * math.sqrt(max(0, 1 - cos * cos)))
        end = add(root, d, far)
        u, f = unit(add(joint, root, -1)), unit(add(end, joint, -1))
        n = cross(u, f) if not knee else cross(f, u)
        n = unit(n) if dot(n, n) > 1e-6 else (1.0, 0.0, 0.0)
        out = []
        for way, first, second in ((u, a0, b0), (f, b0, c0)):
            d0 = unit(add(second, first, -1))
            n0 = unit(add((1.0, 0.0, 0.0), d0, -d0[0]))
            out.append(between(d0, n0, way, unit(add(n, way, -dot(n, way)))))
        return out

    def posed(self, p):
        """The clip's own numbers for one key: each bone's turn, and where the hips are."""
        def flip(v):                    # right, up, ahead to the model's x, y, z
            return (v[0], v[1], -v[2])
        q = {HIPS: bent(*p.get("hips", (0,)))}
        at = {HIPS: flip(p.get("seat", SEAT))}

        def grow(name, parent, angles):
            q[name] = mul(q[parent], bent(*angles))
            at[name] = add(at[parent], spun(q[parent], add(self.at[name], self.at[parent], -1)))
        grow("spine", HIPS, p.get("spine", (0,)))
        grow("chest", "spine", p.get("chest", (0,)))
        grow("neck", "chest", p.get("neck", (0,)))
        grow("head", "neck", p.get("head", (0,)))
        for s, x in (("L", -1), ("R", 1)):
            names = [f"{b}_{s}" for b in ("upper_arm", "forearm", "hand")]
            root = add(at["chest"], spun(q["chest"], add(self.at[names[0]], self.at["chest"], -1)))
            pole = flip(p.get("elbow_" + s, (x * .7, -1, -.35)))
            to = flip(p["hand_" + s])
            if "on_" + s in p:          # a hand on himself: the bone, the place from its joint as it is turned, and how much of the way there
                bone, place, k = p["on_" + s]
                to = add(to, add(add(at[bone], spun(q[bone], flip(place))), to, -1), k)
            q[names[0]], q[names[1]] = self.limb(q["chest"], root, names, to, pole, False, .05)
            q[names[2]] = mul(q[names[1]], bent(*p.get("wrist_" + s, (0,))))
            if "fingers_" + s in p:     # the way they point, as that bone is turned, and how much of the way there
                bone, way, k = p["fingers_" + s]
                now, way = spun(q[names[2]], (0, -1, 0)), unit(spun(q[bone], flip(way)))
                axis = cross(now, way)
                if dot(axis, axis) > 1e-9:
                    q[names[2]] = mul(about(unit(axis), k * math.degrees(math.acos(max(-1, min(1, dot(now, way)))))), q[names[2]])
            names = [f"{b}_{s}" for b in ("thigh", "shin", "foot")]
            root = add(at[HIPS], spun(q[HIPS], add(self.at[names[0]], self.at[HIPS], -1)))
            pole = flip(p.get("knee_" + s, (x * .45, .6, 1)))
            q[names[0]], q[names[1]] = self.limb(q[HIPS], root, names, flip(p["foot_" + s]), pole, True, 0)
            q[names[2]] = bent(*p.get("sole_" + s, (0, -x * 14)))
        whole = {n: mul(t, self.world(self.node[n])) for n, t in q.items()}
        up = {HIPS: self.world(self.parent[self.node[HIPS]]), "spine": whole[HIPS], "chest": whole["spine"], "neck": whole["chest"],
              "head": whole["neck"]}
        for s in "LR":
            up |= {f"upper_arm_{s}": whole["chest"], f"forearm_{s}": whole[f"upper_arm_{s}"], f"hand_{s}": whole[f"forearm_{s}"],
                   f"thigh_{s}": whole[HIPS], f"shin_{s}": whole[f"thigh_{s}"], f"foot_{s}": whole[f"shin_{s}"]}
        root = self.parent[self.node[HIPS]]
        base = next(n for n, i in self.node.items() if i == root)
        return {n: mul(inv(up[n]), whole[n]) for n in whole}, spun(inv(up[HIPS]), add(at[HIPS], self.at[base], -1))

    def write(self, name, long, make, keys, loops=True):
        """`make` says him at 0..1 of the clip."""
        frames = [self.posed(make(k / keys)) for k in range(keys + 1)]
        if loops:
            frames[-1] = frames[0]
        times = [long * k / keys for k in range(keys + 1)]
        when = self.view(struct.pack(f"<{len(times)}f", *times), len(times), "SCALAR", min=[0.0], max=[times[-1]])
        channels, samplers = [], []

        def channel(bone, path, raw, kind):
            samplers.append({"input": when, "output": self.view(raw, len(times), kind), "interpolation": "LINEAR"})
            channels.append({"sampler": len(samplers) - 1, "target": {"node": self.node[bone], "path": path}})
        for bone in ALL:
            out, last = [], None
            for turns, _ in frames:
                t = turns[bone]
                if last and dot(last, t) < 0:
                    t = tuple(-v for v in t)
                out.append(struct.pack("<4f", *t))
                last = t
            channel(bone, "rotation", b"".join(out), "VEC4")
        channel(HIPS, "translation", b"".join(struct.pack("<3f", *h) for _, h in frames), "VEC3")
        self.doc["animations"] = [a for a in self.doc["animations"] if a["name"] != name]
        self.doc["animations"].append({"name": name, "channels": channels, "samplers": samplers})


def rides(**more):
    """Sat there, composed, both hands on the hoop."""
    return {"seat": SEAT, "hips": (-6,), "spine": (-8,), "chest": (-4,), "neck": (6,), "head": (8,), "hand_L": GRIP_L, "hand_R": GRIP_R,
            "foot_L": PEG_L, "foot_R": PEG_R, **more}


def up(v, by):
    return (v[0], v[1] + by, v[2])


def mix(a, b, t):
    t = max(0.0, min(1.0, t))
    t = t * t * (3 - 2 * t)
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def siede(t):
    b = math.sin(t * TAU)
    look = 16 * math.sin(t * TAU) if t < .5 else 0
    return rides(seat=up(SEAT, .004 * b), chest=(-4 + 1.5 * b,), neck=(6, look * .4), head=(8 - b, look))


def corre(t):
    """At speed: down behind the driver, shaken."""
    b, c = math.sin(t * TAU), math.sin(t * 2 * TAU + 1)
    return rides(seat=add(SEAT, (.008 * c, .014 * b, -.03)), hips=(-16, 0, 1.5 * c), spine=(-14 + 2 * b,), chest=(-8,), neck=(14 - 2 * b,), head=(16 + 2 * b, 0, 2 * c),
                 elbow_L=(-1, -.5, -.3), elbow_R=(1, -.5, -.3))


def curva(way):
    """Thrown outwards by a bend, and leaning into it: to the left, 1."""
    def made(t):
        b = math.sin(t * TAU)
        return rides(seat=add(SEAT, (-.10 * way, .012 + .006 * b, .01)), hips=(-8, 0, 14 * way), spine=(-8, 0, (10 + b) * way), chest=(-4, 0, 8 * way),
                     neck=(6, 0, -8 * way), head=(8, 10 * way, (-14 - b) * way),
                     **{"foot_R" if way > 0 else "foot_L": add(PEG_R if way > 0 else PEG_L, (.05 * way, .03 + .01 * b, .02))})
    return made


def argano(t):
    """One hand on the hoop, the other going round with the winch's handle."""
    a = t * TAU
    hand = add(CRANK, (0, THROW * math.cos(a), -THROW * math.sin(a)))
    push = math.sin(a)
    return rides(seat=add(SEAT, (.03, .008 * push, 0)), hips=(-8, -6), spine=(-10 - 4 * push, -6), chest=(-5 - 3 * push, -10 + 4 * push, -4), neck=(4, 6), head=(-2, -10),
                 hand_R=hand, elbow_R=(1, -.5, -.6))


def ride(t):
    """What he does when he is struck."""
    b, c = math.sin(t * TAU), math.sin(t * 3 * TAU)
    slap = max(0, math.sin(t * 2 * TAU))
    return rides(seat=up(SEAT, .012 * abs(c)), hips=(6,), spine=(8 + 2 * c,), chest=(12 + 3 * c, 3 * b), neck=(14,), head=(20 + 4 * c, 0, 6 * b),
                 hand_R=(.20, 1.02 + .16 * slap, -.60), elbow_R=(1, -.2, -.5), foot_L=add(PEG_L, (0, .05 * slap, .04 * slap)))


def papillon(t):
    """He sets his bow tie straight: he was brought up to it."""
    k = min(1, t / .22, (1 - t) / .2)
    twist = math.sin(t * 5 * TAU) * (1 if .28 < t < .72 else 0)
    hand = mix(GRIP_R, (.035 + .012 * twist, 1.31, -.68), k)
    return rides(hand_R=hand, elbow_R=(1, -.55 + .3 * k, -.1), neck=(6 + 8 * k, 0, 2 * twist), head=(8 + 8 * k, -6 * k * (1 if t > .5 else -1), 3 * twist), chest=(-4 + 6 * k,))


def sale(t):
    """Up from the ground at its left: a hand on the hoop, a leg over, and down."""
    body = mix((-1.0, .56, -.95), SEAT, (t - .12) / .66)
    arc = .34 * math.sin(max(0, min(1, (t - .12) / .66)) * math.pi)
    grip = mix((-.95, .62, -.75), GRIP_L, t / .2)
    other = mix((-.55, .7, -.8), GRIP_R, (t - .3) / .45)
    left = mix((-1.05, .04, -.95), PEG_L, (t - .30) / .52)
    right = mix((-.90, .04, -.85), PEG_R, (t - .10) / .62)
    lift = math.sin(max(0, min(1, (t - .10) / .62)) * math.pi)
    late = math.sin(max(0, min(1, (t - .30) / .52)) * math.pi)
    sinks = math.sin(max(0, min(1, (t - .78) / .22)) * math.pi)
    return rides(seat=(body[0], body[1] + arc - .03 * sinks, body[2]), hips=(-14, 0, -16 * lift), spine=(-12, 0, -8 * lift), hand_L=grip, hand_R=other,
                 foot_L=(left[0], left[1] + .42 * late, left[2] - .1 * late), foot_R=(right[0], right[1] + .62 * lift, right[2] - .12 * lift))


def salta(t):
    """Up on the pegs, knees bent, and off with his arms wide."""
    crouch, off = min(1, t / .3), max(0, min(1, (t - .42) / .2))
    seat = mix(SEAT, (0, .93, -.72), crouch)
    seat = mix(seat, (0, 1.16, -.60), off)
    tuck = .16 * math.sin(off * math.pi / 2)
    fling = max(0, min(1, (t - .38) / .2))
    flap = math.sin(t * 5 * TAU) * .06 * fling
    return rides(seat=seat, hips=mix((-6, 0, 0), (-24, 0, 0), crouch) if off <= 0 else mix((-24, 0, 0), (-10, 0, 0), off), neck=(10,), head=(14,),
                 hand_L=mix(GRIP_L, (-.60, 1.78 + flap, -.62), fling), hand_R=mix(GRIP_R, (.60, 1.78 - flap, -.62), fling),
                 foot_L=mix(PEG_L, (-.13, .72 + tuck, -.92), off), foot_R=mix(PEG_R, (.13, .66 + tuck, -.62), off))


def sbalza(t):
    """A jolt: off the cushion, feet in the air, by his hands alone; and down again, as if nothing had been."""
    k = math.sin(min(1, t / .72) * math.pi)
    land = math.sin(max(0, (t - .72) / .28) * math.pi)
    return rides(seat=add(SEAT, (0, .20 * k - .03 * land, -.05 * k)), hips=(-26 * k - 6,), spine=(-8 - 6 * k,), neck=(6 + 10 * k,), head=(8 + 12 * k - 10 * land,),
                 foot_L=add(PEG_L, (-.05 * k, .30 * k, -.34 * k)), foot_R=add(PEG_R, (.05 * k, .24 * k, -.42 * k)))


# --------------------------------------------------------------- against the Road Eater: from his own feet, on the ground
SOLE = .07                                                    # his ankles over what he stands on


def ease(t, a, b):
    t = max(0.0, min(1.0, (t - a) / (b - a)))
    return t * t * (3 - 2 * t)


def stands(**more):
    return {"seat": (0, .53, 0), "hand_L": (-.27, .52, .05), "hand_R": (.27, .52, .05), "foot_L": (-.11, SOLE, 0), "foot_R": (.11, SOLE, 0),
            "elbow_L": (-.6, -.2, -1), "elbow_R": (.6, -.2, -1), "knee_L": (-.3, .2, 1), "knee_R": (.3, .2, 1), **more}


def regge(t):
    """Under another of him, who stands on his shoulders: he holds the ankles, and his knees shake."""
    b, c = math.sin(t * TAU), math.sin(t * 5 * TAU)
    return stands(seat=(.02 * b, .50 + .008 * c, -.02), hips=(-6, 0, 2 * b), spine=(2, 0, -2 * b), chest=(4 + b,), neck=(-8,), head=(4 + 2 * c, 9 * b, 5 * b),
                  hand_L=(-.20, 1.00, .10), hand_R=(.20, 1.00, .10), elbow_L=(-1, -.1, .15), elbow_R=(1, -.1, .15),
                  foot_L=(-.17, SOLE, 0), foot_R=(.17, SOLE, 0), knee_L=(-.8, .2, 1), knee_R=(.8, .2, 1))


def spinge(t):
    """At the top of them all: both palms against the iron that wants to shut."""
    b, c = math.sin(t * TAU), math.sin(t * 5 * TAU)
    return stands(seat=(.02 * b, .51 + .012 * c, 0), hips=(-4, 0, 3 * b), chest=(8 + b,), neck=(12,), head=(18 + 3 * c, 8 * b, 4 * b),
                  hand_L=(-.24, 1.38 + .012 * c, .02), hand_R=(.24, 1.38 + .012 * c, .02), wrist_L=(70,), wrist_R=(70,), elbow_L=(-1, 0, .3), elbow_R=(1, 0, .3),
                  foot_L=(-.17, SOLE, 0), foot_R=(.17, SOLE, 0), knee_L=(-.7, .2, 1), knee_R=(.7, .2, 1))


def appeso(t):
    """By his hands from a blade, legs in the air, out of the way of what it spits."""
    s, k = math.sin(t * TAU), math.sin(t * 3 * TAU)
    return stands(seat=(.16 * s, 1.00 + .04 * s * s, .05 + .05 * k), hips=(-8 + 10 * k, 0, 20 * s), spine=(0, 0, 8 * s), chest=(6, 0, 4 * s), neck=(-6,), head=(-6, 22 * s, -12 * s),
                  hand_L=(-.21, 1.86, 0), hand_R=(.21, 1.86, 0), elbow_L=(-1, -.2, .2), elbow_R=(1, -.2, .2),
                  foot_L=(-.12 + .34 * s, .62 + .10 * k, .10 + .26 * k), foot_R=(.12 + .34 * s, .62 - .10 * k, .10 - .26 * k))


def ripara(t):
    """Squat behind the blade while it breathes fire: a sleeve before his face, and the other hand puts his coat out."""
    c, slap = math.sin(t * 2 * TAU), abs(math.sin(t * 3 * TAU))
    return stands(seat=(0, .24 + .01 * c, -.10), hips=(-24, 0, 2 * c), spine=(-16,), chest=(-12, -8), neck=(-4,), head=(-6 + 3 * c, 14 * math.sin(t * TAU)),
                  hand_L=(.05, .80 + .01 * c, .34), elbow_L=(-1, .1, .5), hand_R=(.24 + .10 * slap, .30 + .05 * slap, -.18), elbow_R=(1, .3, -.6),
                  foot_L=(-.15, SOLE, .06), foot_R=(.15, SOLE, -.04), knee_L=(-.6, .5, 1), knee_R=(.6, .5, 1))


def vola(t):
    """Thrown: arms and legs each on their own business."""
    a = t * TAU
    return stands(seat=(0, .55, 0), hips=(8 * math.sin(a),), spine=(10,), chest=(10, 8 * math.sin(a)), head=(10, 0, 14 * math.sin(a)),
                  hand_L=(-.50, .95 + .28 * math.sin(a), .18 * math.cos(a)), hand_R=(.50, .95 + .28 * math.sin(a + 2), .18 * math.cos(a + 2)), elbow_L=(-.3, -1, -.3), elbow_R=(.3, -1, -.3),
                  foot_L=(-.28, .16 + .08 * math.sin(a + 1), .26 * math.sin(a)), foot_R=(.28, .16 - .08 * math.sin(a + 1), -.26 * math.sin(a)))


def alza(t):
    """On his back in the sand; he sits up, stands, beats the dust from his knees, and sees to his bow tie."""
    sat, up_, bow, tie = ease(t, .16, .30), ease(t, .32, .46), ease(t, .48, .54) * (1 - ease(t, .64, .72)), ease(t, .72, .78) * (1 - ease(t, .95, 1))
    pat = math.sin(t * 34) * bow
    lean = 86 * (1 - sat)
    seat = mix(mix((0, .13, -.15), (0, .13, -.15), 0), (0, .53, 0), up_)
    rest_l, rest_r = (-.27, .52, .05), (.27, .52, .05)
    flat_l, flat_r = (-.55, .07, -.45), (.55, .07, -.45)
    prop_l, prop_r = (-.30, .06, -.32), (.30, .06, -.32)
    hl, hr = mix(mix(flat_l, prop_l, sat), rest_l, up_), mix(mix(flat_r, prop_r, sat), rest_r, up_)
    hl, hr = mix(hl, (-.15, .34 + .07 * pat, .20), bow), mix(hr, (.15, .34 - .07 * pat, .20), bow)
    hr = mix(hr, (.035 + .012 * math.sin(t * 60), .92, .16), tie)
    hl = mix(hl, (-.035 - .012 * math.sin(t * 60), .92, .16), tie)
    fold = -22 * math.sin(up_ * math.pi)
    return stands(seat=(seat[0], seat[1] - .06 * bow, seat[2] - .06 * bow), hips=(lean + fold - 34 * bow,), spine=(fold - 20 * bow,), chest=(-14 * bow + 4 * tie,), neck=(6 * tie,),
                  head=(-10 * sat * (1 - up_) + 10 * tie - 8 * bow, 12 * math.sin(t * 40) * sat * (1 - ease(t, .28, .34)), 0),
                  hand_L=hl, hand_R=hr, elbow_L=mix((-.6, -.2, -1), (-1, -.4, 0), tie), elbow_R=mix((.6, -.2, -1), (1, -.4, 0), tie),
                  foot_L=mix((-.20, .08, .34), (-.11, SOLE, 0), up_), foot_R=mix((.20, .08, .30), (.11, SOLE, 0), up_), knee_L=(-.3, .9, .5), knee_R=(.3, .9, .5))


def surf(t):
    """On its back as it runs: side on, knees bent, arms out, and the back goes where it likes."""
    s, k = math.sin(t * TAU), math.sin(t * 2 * TAU + .6)
    return stands(seat=(.05 * s, .40 + .03 * k, .02 * s), hips=(-8, 62, 9 * s), spine=(-4, 6, -8 * s), chest=(0, 8, -8 * s), neck=(2, -34), head=(4, -36, 3 * s),
                  foot_L=(-.04, SOLE, -.30), foot_R=(.02, SOLE, .30), knee_L=(-1, .3, -.2), knee_R=(-1, .3, .5), sole_L=(0, 70), sole_R=(0, 60),
                  hand_L=(-.10 - .05 * k, .98 + .16 * s, -.52), hand_R=(.06 + .05 * k, .98 - .16 * s, .52), elbow_L=(0, -1, -.2), elbow_R=(0, -1, .2))


def sfida(t):
    """`Here, if you please`: a hand on his heart, then both arms wide, and a small bow."""
    pat = (1 - ease(t, .36, .48)) * ease(t, 0, .12)
    wide = ease(t, .40, .54) * (1 - ease(t, .88, 1))
    beat = abs(math.sin(t * 4 * TAU)) * pat
    nod = math.sin(ease(t, .60, .88) * math.pi)
    hand = mix((.27, .52, .05), (.05, .80, .17 + .06 * beat), pat)
    return stands(seat=(0, .49, -.02 * nod), hips=(-4 - 18 * nod,), spine=(-10 * nod,), chest=(8 * wide - 6 * nod,), head=(6 * wide - 10 * nod, 10 * pat),
                  hand_R=mix(hand, (.58, .84, .16), wide), hand_L=mix((-.30, .50, .02), (-.58, .84, .16), wide), wrist_L=(40 * wide,), wrist_R=(40 * wide,),
                  elbow_R=mix((1, -.5, -.2), (.2, -1, -.4), wide), elbow_L=mix((-.6, -.2, -1), (-.2, -1, -.4), wide),
                  foot_L=(-.19, SOLE, .06), foot_R=(.19, SOLE, -.05), knee_L=(-.5, .2, 1), knee_R=(.5, .2, 1))


# --------------------------------------------------------------- at the weighbridge: struck, and who comes out of him
def colpito(t):
    """A blow from behind: thrown forward, he takes his sides, and it comes up out of him."""
    hit, up_ = math.sin(ease(t, 0, .34) * math.pi / 2) * (1 - ease(t, .40, .74)), ease(t, .40, .80)
    c = math.sin(t * 9 * TAU) * up_
    hold = ease(t, .12, .30)
    return stands(seat=(0, .53 - .12 * hit, .10 * hit), hips=(-22 * hit + 4 * up_,), spine=(-20 * hit + 8 * up_ + 2 * c,), chest=(-16 * hit + 10 * up_,), neck=(-6 * hit + 8 * up_,), head=(-14 * hit + 20 * up_ + 4 * c, 0, 5 * c),
                  hand_L=mix(mix((-.27, .52, .05), (-.50, .80, .30), ease(t, 0, .1)), (-.10, .68, .15), hold), hand_R=mix(mix((.27, .52, .05), (.50, .80, .30), ease(t, 0, .1)), (.10, .70, .15), hold),
                  elbow_L=(-1, -.5, -.2), elbow_R=(1, -.5, -.2), foot_L=(-.12, SOLE, .22 * hit), foot_R=(.12, SOLE, -.10 * hit))


def esce(t):
    """One more: out of his side doubled up, two steps to find his feet, and he looks at his own hands."""
    up_, look = ease(t, .10, .55), math.sin(ease(t, .55, 1) * math.pi)
    s = math.sin(t * 2.5 * TAU) * (1 - ease(t, .5, .8))
    return stands(seat=(.05 * s, .30 + .23 * up_, 0), hips=(-40 * (1 - up_), 0, 10 * s), spine=(-26 * (1 - up_),), chest=(-10 * (1 - up_) - 6 * look,), head=(-20 * (1 - up_) - 18 * look, 0, 8 * s),
                  hand_L=mix((-.42, .30, .20), (-.15, .84, .24), look), hand_R=mix((.42, .36, .10), (.15, .84, .24), look), elbow_L=(-1, -.6, -.3), elbow_R=(1, -.6, -.3),
                  foot_L=(-.15, SOLE + .06 * max(0, s), .14 * s), foot_R=(.15, SOLE + .06 * max(0, -s), -.14 * s))


def cammina(t):
    """Towards whoever is there, arms open: he would so like to hold somebody."""
    a = t * TAU
    s, c = math.sin(a), math.cos(a)
    return stands(seat=(.05 * s, .49 + .02 * math.cos(2 * a), 0), hips=(-10, 8 * s, 6 * s), spine=(-4,), chest=(2, -10 * s), head=(10, 0, 12 * s),
                  hand_L=(-.42, .90 + .05 * s, .30), hand_R=(.42, .90 - .05 * s, .30), elbow_L=(-.6, -1, -.2), elbow_R=(.6, -1, -.2),
                  foot_L=(-.11, SOLE + .13 * max(0, c), .26 * s), foot_R=(.11, SOLE + .13 * max(0, -c), -.26 * s))


def abbraccia(t):
    """Arms as wide as they go, up on his toes; and shut, on whoever is there."""
    wide, shut = ease(t, 0, .45), ease(t, .60, .70)
    shake = .02 * math.sin(t * 14 * TAU) * wide * (1 - shut)
    return stands(seat=(0, .53 + .03 * wide - .11 * shut, -.06 * wide + .24 * shut), hips=(8 * wide - 30 * shut,), spine=(6 * wide - 18 * shut,), chest=(12 * wide - 20 * shut,), head=(10 * wide + 14 * shut,),
                  hand_L=mix(mix((-.42, .90, .30), (-.62, 1.10 + shake, -.12), wide), (.06, .74, .62), shut), hand_R=mix(mix((.42, .90, .30), (.62, 1.10 - shake, -.12), wide), (-.06, .80, .62), shut),
                  elbow_L=mix((-.4, -1, -.4), (-1, .1, .2), shut), elbow_R=mix((.4, -1, -.4), (1, .1, .2), shut), foot_L=(-.14, SOLE, .30 * shut), foot_R=(.14, SOLE, -.10))


def ruota(t):
    """Behind a wheel as tall as his chest, seeing it along the road with both hands."""
    a = t * TAU
    s, c = math.sin(a), math.cos(a)
    return stands(seat=(.02 * s, .49 + .012 * math.cos(2 * a), -.05), hips=(-14, 5 * s), spine=(-8,), chest=(-6, -7 * s), head=(16, 0),
                  hand_L=(-.10, .86 + .05 * s, .40), hand_R=(.10, .86 - .05 * s, .40), elbow_L=(-1, -.6, -.2), elbow_R=(1, -.6, -.2),
                  foot_L=(-.10, SOLE + .10 * max(0, c), .22 * s), foot_R=(.10, SOLE + .10 * max(0, -c), -.22 * s))


def catena(t):
    """A link of an arm: straight as a plank, the next one's ankles in his hands."""
    b = math.sin(t * TAU)
    return stands(seat=(.015 * b, .56, 0), hips=(0, 0, 2 * b), chest=(4,), head=(12, 14 * b), hand_L=(-.12, 1.38, 0), hand_R=(.12, 1.38, 0), elbow_L=(-1, 0, .2), elbow_R=(1, 0, .2),
                  foot_L=(-.08, SOLE, 0), foot_R=(.08, SOLE, 0))


def seduto(t):
    """Sat on top of them all, and cannot stop: he slaps his knee, he wipes his eyes."""
    c, slap = math.sin(t * 6 * TAU), max(0, math.sin(t * 4 * TAU)) * (1 if t < .55 else 0)
    wipe = math.sin(ease(t, .58, .96) * math.pi)
    return stands(seat=(0, .10 + .012 * abs(c), 0), hips=(6 + 2 * c,), spine=(8 + 3 * c,), chest=(12 + 3 * c, 4 * c), neck=(10,), head=(16 + 5 * c - 14 * wipe, 0, 6 * c),
                  hand_R=mix((.20, .26 + .20 * slap, .26), (.06, .70, .20), wipe), hand_L=(-.22, .10, -.12), elbow_R=(1, -.2, -.4), elbow_L=(-1, .2, -.6),
                  foot_L=(-.16, -.20 + .05 * c, .38), foot_R=(.16, -.20 - .05 * c, .38), knee_L=(-.3, 1, .4), knee_R=(.3, 1, .4))


def main():
    m = Body(f"{ROOT}/games/wasteland/mods/wasteland/tobia.gltf")
    for name, long, make, keys, loops in (("bug_siede", 4.0, siede, 16, True), ("bug_corre", .5, corre, 8, True), ("bug_sinistra", .8, curva(1), 4, True),
                                          ("bug_destra", .8, curva(-1), 4, True), ("bug_argano", .6, argano, 12, True), ("bug_ride", 1.2, ride, 18, True),
                                          ("bug_papillon", 2.6, papillon, 26, False), ("bug_sale", .95, sale, 16, False), ("bug_salta", 1.1, salta, 16, False),
                                          ("bug_sbalza", .7, sbalza, 12, False),
                                          ("bocca_regge", 1.6, regge, 16, True), ("bocca_spinge", 1.6, spinge, 16, True), ("bocca_appeso", 1.5, appeso, 15, True),
                                          ("bocca_ripara", 1.2, ripara, 14, True), ("bocca_vola", .5, vola, 8, True), ("bocca_alza", 3.6, alza, 40, False),
                                          ("dorso_surf", 1.4, surf, 12, True), ("dorso_sfida", 2.4, sfida, 24, True),
                                          ("pesa_colpito", 1.0, colpito, 18, False), ("copia_esce", 1.1, esce, 14, False), ("copia_cammina", .8, cammina, 10, True),
                                          ("copia_abbraccia", 1.25, abbraccia, 18, False), ("pesa_ruota", .9, ruota, 10, True), ("gig_catena", 1.6, catena, 6, True),
                                          ("gig_ride", 2.0, seduto, 26, True)):
        m.write(name, long, make, keys, loops)
    m.save()
    print("tobia", [len(b) for b in m.bins])


if __name__ == "__main__":
    main()
