#!/usr/bin/env python3
"""The truce (games/soglia, valle.luau and valle_tregua.luau): Basoalth pulls a piece of his mountain out and throws it, with the
reds and the blues on it. Clips "tre_*", and the mountain.

    tools/make_tregua_clips.py        (needs nothing but Python)

His go into soglia/basoalth_giant.gltf (a file of their own, tregua_basoalth.bin), the men's into soldier_blue.gltf and
soldier_red.gltf (one file for both, tregua_soldati.bin). He is one long clip, tre_monte, by the clock of the whole thing; where the
mountain is between his hands meanwhile is printed, for valle_pianta.luau's P.MONTE. The mountain is soglia/monte.gltf: metres, its
ledge at y 0, -z ahead.
"""
import json
import math
import os
import random
import struct

SOGLIA = f"{os.path.dirname(os.path.dirname(os.path.abspath(__file__)))}/games/soglia/mods/soglia"


def ease(t, a, b):
    t = min(1.0, max(0.0, (t - a) / (b - a)))
    return t * t * (3 - 2 * t)


def mul(a, b):
    (ax, ay, az, aw), (bx, by, bz, bw) = a, b
    return (aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx, aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz)


def quat(x, y=0.0, z=0.0):
    """Degrees about x, then y, then z."""
    q = (0.0, 0.0, 0.0, 1.0)
    for k, a in enumerate((x, y, z)):
        r = [0.0, 0.0, 0.0, math.cos(math.radians(a) / 2)]
        r[k] = math.sin(math.radians(a) / 2)
        q = mul(r, q)
    return q


def spun(q, v):
    return mul(mul(q, (*v, 0.0)), (-q[0], -q[1], -q[2], q[3]))[:3]


def add(a, b):
    return tuple(x + y for x, y in zip(a, b))


class Rig:
    """A model and the clips given to it, in a file of their own that is made again every time."""
    def __init__(self, name, uri):
        self.path, self.uri = f"{SOGLIA}/{name}.gltf", uri
        self.d = d = json.load(open(self.path))
        d["animations"] = [a for a in d["animations"] if not a["name"].startswith("tre_")]
        if d["buffers"][-1]["uri"] == uri:
            k = len(d["buffers"]) - 1
            d["buffers"].pop()
            while d["bufferViews"][-1]["buffer"] == k:
                d["bufferViews"].pop()
            while d["accessors"][-1]["bufferView"] >= len(d["bufferViews"]):
                d["accessors"].pop()
        self.buffer = len(d["buffers"])
        self.nodes = {n.get("name"): i for i, n in enumerate(d["nodes"])}
        self.rest = {n: tuple(d["nodes"][i].get("translation", (0, 0, 0))) for n, i in self.nodes.items()}
        self.data = bytearray()

    def put(self, rows, kind):
        raw = b"".join(struct.pack(f"<{len(r)}f", *r) for r in rows)
        self.d["bufferViews"].append({"buffer": self.buffer, "byteOffset": len(self.data), "byteLength": len(raw)})
        a = {"bufferView": len(self.d["bufferViews"]) - 1, "componentType": 5126, "count": len(rows), "type": kind}
        if kind == "SCALAR":
            a["min"], a["max"] = [rows[0][0]], [rows[-1][0]]
        self.d["accessors"].append(a)
        self.data.extend(raw)
        return len(self.d["accessors"]) - 1

    def write(self, name, long, pose, n):
        """pose(t) with t 0..1: by bone, how it is turned (degrees or a quaternion); "at": by bone, how far it is moved."""
        frames = [pose(k / n) for k in range(n + 1)]
        times = self.put([(long * k / n,) for k in range(n + 1)], "SCALAR")
        a = {"name": name, "samplers": [], "channels": []}

        def channel(bone, path, rows, kind):
            a["samplers"].append({"input": times, "output": self.put(rows, kind), "interpolation": "LINEAR"})
            a["channels"].append({"sampler": len(a["samplers"]) - 1, "target": {"node": self.nodes[bone], "path": path}})
        for bone in frames[0]:
            if bone == "at":
                for b in frames[0]["at"]:
                    channel(b, "translation", [add(self.rest[b], f["at"][b]) for f in frames], "VEC3")
            else:
                channel(bone, "rotation", [f[bone] if len(f[bone]) == 4 else quat(*f[bone]) for f in frames], "VEC4")
        if "flash" in self.nodes:           # no shot is fired in any of these
            channel("flash", "scale", [(.001, .001, .001)] * (n + 1), "VEC3")
        self.d["animations"].append(a)

    def save(self):
        self.d["buffers"].append({"uri": self.uri, "byteLength": len(self.data)})
        open(f"{SOGLIA}/{self.uri}", "wb").write(self.data)
        json.dump(self.d, open(self.path, "w"))
        print(os.path.basename(self.path), self.uri, len(self.data))


# ---------------------------------------------------------------- Basoalth, in his own units
LONG = 9.6
FIST = (.4, -7.6, -.2)                      # from the elbow to the middle of his fist
#        when  hips down  his chest leant   head   how far apart his hands, how high, how far ahead
KEYS = ((0.0, 0.0, 0, 0, (8.0, 13.0, -2.0)), (1.1, 5.2, -46, 14, (8.4, 3.4, -11.5)), (1.5, 5.6, -50, 18, (7.6, 2.6, -11.5)), (2.2, 5.2, -46, 30, (7.4, 3.6, -11.5)),
        (3.1, 0.6, -6, -10, (7.4, 16.0, -11.0)), (6.2, 0.6, -6, -10, (7.4, 16.0, -11.0)), (6.5, 2.0, -12, -6, (7.4, 14.4, -11.0)), (7.2, 0.0, 6, 14, (7.2, 41.0, -2.0)),
        (7.6, 0.8, 20, 6, (7.2, 39.6, 7.0)), (7.85, 0.2, -16, 0, (7.2, 37.0, -10.5)), (8.1, 1.6, -36, 10, (6.4, 20.0, -15.0)), (8.7, 0.6, -14, 4, (7.4, 13.0, -6.0)), (9.6, 0.0, 0, 6, (8.2, 13.0, -2.0)))
RELEASE = 7.85


def monte(rig):
    solved = {}

    def leg(down):
        """How far a thigh and a shin go for the hips to come down that much."""
        up = rig.rest["shin_L"][1]
        k = math.degrees(math.acos(max(-1, min(1, 1 - down / (2 * -up)))))
        return k

    def hand(chest_q, chest_at, side, splay, lift, bend):
        q = mul(chest_q, quat(lift, 0, side * splay))
        at = add(chest_at, spun(chest_q, rig.rest["arm_R" if side > 0 else "arm_L"]))
        fore = rig.rest["fore_R" if side > 0 else "fore_L"]
        elbow = add(at, spun(q, fore))
        return add(elbow, spun(mul(q, quat(bend)), (FIST[0] * side, FIST[1], FIST[2])))
    last = [20.0, 30.0, 30.0]

    def pose(u):
        t = u * LONG
        for k in range(len(KEYS) - 1):
            if t <= KEYS[k + 1][0] + 1e-9:
                break
        a, b = KEYS[k], KEYS[k + 1]
        w = ease(t, a[0], b[0])
        if b[0] == RELEASE:
            w = min(1, (t - a[0]) / (b[0] - a[0])) ** 1.6
        down, lean, head = (a[i] + (b[i] - a[i]) * w for i in (1, 2, 3))
        to = tuple(x + (y - x) * w for x, y in zip(a[4], b[4]))
        shake = 0.0
        if 1.4 < t < 2.4:                   # it does not want to come
            shake = math.sin(t * 46) * .16
        if 3.1 < t < 6.2:                   # and it is heavy
            to = (to[0], to[1] + .35 * math.sin(t * 2.4), to[2])
        to = (to[0], to[1] + shake, to[2])
        hips = (0, -down, 0)
        chest_q = quat(lean, 0, shake * 8)
        chest_at = add(add(rig.rest["hips"], hips), rig.rest["chest"])
        # The three turns of an arm that take its fist there.
        def off(v):
            p = hand(chest_q, chest_at, 1, *v)
            return sum((x - y) ** 2 for x, y in zip(p, to)) + .0004 * (v[1] ** 2 * .02 + (v[0] - 15) ** 2)
        v, step = list(last), 16.0
        while step > .05:
            better = False
            for i in range(3):
                for s in (step, -step):
                    c = list(v)
                    c[i] += s
                    if not -30 <= c[0] <= 70 or not 0 <= c[2] <= 130 or not -60 <= c[1] <= 220:
                        continue
                    if off(c) < off(v):
                        v, better = c, True
            if not better:
                step /= 2
        last[:] = v
        got = hand(chest_q, chest_at, 1, *v)
        solved[round(t, 3)] = (got[1], got[2])
        k = leg(down)
        return {"at": {"hips": hips}, "hips": (0, 0, 0), "chest": chest_q, "head": (head, 0, shake * 14), "cape": (-6 - lean * .7, 0, 0),
                "arm_R": (v[1], 0, v[0]), "arm_L": (v[1], 0, -v[0]), "fore_R": (v[2], 0, 0), "fore_L": (v[2], 0, 0),
                "leg_L": (k, 0, -6), "leg_R": (k * .8, 0, 6), "shin_L": (-2 * k, 0, 0), "shin_R": (-1.9 * k, 0, 0)}
    rig.write("tre_monte", LONG, pose, 96)
    out = [solved[k] for k in sorted(solved)]
    print("P.MONTE = {", ", ".join(f"{{ {y:.1f}, {-z:.1f} }}" for y, z in out[::2]), "}")


# ---------------------------------------------------------------- the men
def salta(t):
    """Off one foot, both arms ahead."""
    k = math.sin(min(1, t * 1.15) * math.pi) ** .6 if t < .87 else 0
    return {"at": {"hips": (0, -.10 * (1 - k), 0)}, "hips": (-18 * k, 0, 0), "chest": (-10 - 8 * k, 0, 0), "head": (16 * k, 0, 0), "arm_L": (120 * k, 0, -14), "arm_R": (110 * k, 0, 14),
            "forearm_R": (10, 0, 0), "leg_L": (62 * k + 14, 0, -4), "leg_R": (-38 * k + 14, 0, 4)}


def basso(t):
    """Down on it, a hand on the rock: it moves."""
    b = math.sin(t * math.tau)
    return {"at": {"hips": (0, -.34 + .012 * b, 0)}, "hips": (-24 + b, 0, 1.5 * b), "chest": (-16, 0, -2 * b), "head": (34 + 2 * b, 4 * b, 0), "arm_L": (58, 0, -26), "arm_R": (40, 0, 20),
            "forearm_R": (30, 0, 0), "leg_L": (92, 0, -10), "leg_R": (-36, 0, 6)}


def tende(t):
    """Flat on his belly almost, one arm over the edge: got him; and hauls."""
    out, haul = ease(t, 0, .22), ease(t, .42, .86)
    k = out * (1 - haul)
    return {"at": {"hips": (0, -.44 + .20 * haul, .10 * k)}, "hips": (-52 * k - 10, 0, 0), "chest": (-26 * k - 6 + 22 * haul * (1 - ease(t, .86, 1)), 0, 6 * k), "head": (18 * k + 6, 0, 0),
            "arm_L": (40 + 20 * k, 0, -30), "arm_R": (70 + 26 * k, 0, 4), "forearm_R": (14 * (1 - k), 0, 0), "leg_L": (74 - 60 * k, 0, -12), "leg_R": (-24 - 20 * k, 0, 10)}


def appeso(t):
    """By one hand from the edge, his feet looking for something; up, over, and on his feet."""
    up = ease(t, .42, .86)
    b = math.sin(t * 30) * (1 - up)
    return {"at": {"hips": (0, -.10 * up, 0)}, "hips": (4 * b - 20 * math.sin(up * math.pi), 0, 8 * b), "chest": (6 * (1 - up), 0, -6 * b), "head": (30 * (1 - up), 0, 0), "arm_L": (30 * b + 40, 0, -40 + 20 * up),
            "arm_R": (172 * (1 - up) + 20 * up, 0, 4), "forearm_R": (6, 0, 0), "leg_L": (34 * b + 60 * math.sin(up * math.pi), 0, -4), "leg_R": (-34 * b + 10, 0, 4)}


def cala(t):
    """Under the canopy: both hands up, his legs hanging."""
    b = math.sin(t * math.tau)
    return {"at": {"hips": (0, 0, 0)}, "hips": (3 * b, 0, 2 * b), "chest": (4, 0, 0), "head": (-14, 10 * b, 0), "arm_L": (160, 0, -22), "arm_R": (160, 0, 22), "forearm_R": (8, 0, 0),
            "leg_L": (18 + 6 * b, 0, -5), "leg_R": (6 - 6 * b, 0, 5)}


MEN = (("tre_salta", .7, salta, 14), ("tre_basso", .8, basso, 16), ("tre_tende", 1.5, tende, 30), ("tre_appeso", 1.5, appeso, 30), ("tre_cala", 1.6, cala, 20))


# ---------------------------------------------------------------- the mountain
CELL = 1.0


def mountain():
    dice = random.Random(6)
    cells = {}
    bump = [(dice.uniform(-1, 1), dice.uniform(-1, 1), dice.uniform(0, 6)) for _ in range(6)]

    def rough(x, z):
        return sum(math.sin(a * x + b * z + c) for a, b, c in bump) * .28
    for x in range(-7, 8):
        for z in range(-7, 8):
            d = math.hypot(x * .95, z) + rough(x, z)
            if d > 5.6:
                continue
            # The ledge, and behind it on the left what is left of the peak.
            p = math.hypot(x + 1.6, z - 3.0) + rough(z, x) * .6
            top = 0 if p > 3.3 else int((3.4 - p) * 2.3) + 1
            deep = int((5.9 - d) * 1.25 + dice.random() * 1.6) + 1
            for y in range(-deep, top):
                kind = "roccia" if (x * 3 + y * 5 + z * 7) % 4 else "scura"
                if y == top - 1:
                    kind = "neve" if top > 3 else "erba" if top == 0 else kind
                elif top == 0 and y == -2:
                    kind = "terra"
                elif y < -deep + 2 and dice.random() < .5:
                    kind = "terra"
                cells[x, y, z] = kind
    colours = {"roccia": (.46, .46, .50), "scura": (.35, .35, .40), "terra": (.40, .28, .19), "erba": (.36, .50, .25), "neve": (.92, .94, .97)}
    data, views, accessors, prims, mats = bytearray(), [], [], [], []

    def put(raw, **said):
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw)})
        accessors.append({"bufferView": len(views) - 1, **said})
        data.extend(raw + bytes(-len(raw) % 4))
        return len(accessors) - 1
    for name, colour in colours.items():
        pos, nor, idx = [], [], []
        for cell, kind in sorted(cells.items()):
            if kind != name:
                continue
            for axis in range(3):
                for side in (0, 1):
                    n = [0, 0, 0]
                    n[axis] = 1 if side else -1
                    if add(cell, n) in cells:
                        continue
                    b, c, at = (axis + 1) % 3, (axis + 2) % 3, len(pos)
                    lo = [(cell[0] - .5) * CELL, cell[1] * CELL, (cell[2] - .5) * CELL]
                    for u, v in ((0, 0), (1, 0), (1, 1), (0, 1)):
                        p = list(lo)
                        p[axis] += CELL * side
                        p[b] += CELL * u
                        p[c] += CELL * v
                        pos.append(p)
                        nor.append(n)
                    idx += [at + k for k in ((0, 1, 2, 0, 2, 3) if side else (0, 2, 1, 0, 3, 2))]
        mats.append({"name": f"monte_{name}", "pbrMetallicRoughness": {"baseColorFactor": [*colour, 1], "metallicFactor": 0, "roughnessFactor": .95}})
        prims.append({"attributes": {"POSITION": put(b"".join(struct.pack("<3f", *p) for p in pos), componentType=5126, count=len(pos), type="VEC3", min=[min(p[k] for p in pos) for k in range(3)], max=[max(p[k] for p in pos) for k in range(3)]),
                                     "NORMAL": put(b"".join(struct.pack("<3f", *n) for n in nor), componentType=5126, count=len(nor), type="VEC3")},
                      "indices": put(struct.pack(f"<{len(idx)}H", *idx), componentType=5123, count=len(idx), type="SCALAR"), "material": len(mats) - 1})
    open(f"{SOGLIA}/monte.bin", "wb").write(data)
    json.dump({"asset": {"version": "2.0", "generator": "tools/make_tregua_clips.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": "monte"}],
               "meshes": [{"name": "monte", "primitives": prims}], "materials": mats, "accessors": accessors, "bufferViews": views,
               "buffers": [{"uri": "monte.bin", "byteLength": len(data)}]}, open(f"{SOGLIA}/monte.gltf", "w"))
    print("monte", len(data), len(cells), "ledge", sorted((x, z) for x, y, z in cells if y == -1 and (x, 0, z) not in cells and z < -1)[:60:6])


def main():
    him = Rig("basoalth_giant", "tregua_basoalth.bin")
    monte(him)
    him.save()
    for name in ("soldier_blue", "soldier_red"):
        man = Rig(name, "tregua_soldati.bin")
        for one in MEN:
            man.write(*one)
        man.save()
    mountain()


if __name__ == "__main__":
    main()
