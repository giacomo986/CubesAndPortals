#!/usr/bin/env python3
"""Dado thrown as a die (games/soglia, labo.luau and labo_tiro.luau): his clips "dad_*", and the die itself.

    tools/make_tiro_clips.py        (needs nothing but Python; then tools/share_models.py)

He tucks himself in till he is a box (dad_piega), and out again, giddy (dad_apre): into soglia/dado.gltf, with a file of their own,
dado_tiro.bin. The die is soglia/dado_tiro.gltf: a cube one metre wide about its middle, a pip in every hole, whose face towards
+z is the six, for it is loaded; opposite faces make seven.
"""
import json
import math
import os
import struct

SOGLIA = f"{os.path.dirname(os.path.dirname(os.path.abspath(__file__)))}/games/soglia/mods/soglia"
REST = {"root": (0, 0, 0), "body": (0, .33, 0), "head": (0, .45, 0), "arm_L": (-.33, .33, 0), "arm_R": (.33, .33, 0), "leg_L": (-.12, .33, 0), "leg_R": (.12, .33, 0)}


def ease(t, a, b):
    t = min(1.0, max(0.0, (t - a) / (b - a)))
    return t * t * (3 - 2 * t)


def quat(x, y, z):
    """Degrees about x, then y, then z."""
    q = (0.0, 0.0, 0.0, 1.0)
    for k, a in enumerate((x, y, z)):
        s, c = math.sin(math.radians(a) / 2), math.cos(math.radians(a) / 2)
        r = [0.0, 0.0, 0.0, c]
        r[k] = s
        (ax, ay, az, aw), (bx, by, bz, bw) = r, q
        q = (aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx, aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz)
    return q


def tucked(k):
    """How far in he is, 0 to 1: place moved and degrees turned, by bone."""
    return {"root": ((0, .16 * k, 0), (0, 0, 0)), "body": ((0, -.10 * k, 0), (14 * k, 0, 0)), "head": ((0, -.34 * k, -.02 * k), (-14 * k, 0, 0)),
            "arm_L": ((.13 * k, -.06 * k, -.05 * k), (62 * k, 0, 34 * k)), "arm_R": ((-.13 * k, -.06 * k, -.05 * k), (62 * k, 0, -34 * k)),
            "leg_L": ((0, -.02 * k, -.02 * k), (118 * k, 0, 0)), "leg_R": ((0, -.02 * k, -.02 * k), (118 * k, 0, 0))}


def piega(t):
    """A crouch, a look at his feet; and everything in."""
    low = ease(t, 0, .3) * (1 - ease(t, .4, .6))
    p = tucked(ease(t, .4, .95))
    (x, y, z), r = p["root"]
    p["root"] = ((x, y - .05 * low + .10 * math.sin(ease(t, .4, 1) * math.pi), z), r)
    (x, y, z), r = p["head"]
    p["head"] = ((x, y, z), (r[0] + 16 * low, 0, 0))
    return p


def apre(t):
    """Out again, one thing after another; and the room goes round a while longer."""
    p = tucked(1 - ease(t, 0, .22))
    w = (1 - ease(t, .72, 1)) * ease(t, .16, .28)
    a = t * 5 * math.tau
    (x, y, z), r = p["root"]
    p["root"] = ((x + .05 * w * math.sin(a), y, z + .04 * w * math.cos(a)), (r[0] + 9 * w * math.cos(a), 0, 9 * w * math.sin(a)))
    (x, y, z), r = p["head"]
    p["head"] = ((x, y, z), (r[0] + 14 * w * math.sin(a + 1), 0, 16 * w * math.cos(a + 1)))
    for s, side in (("arm_L", -1), ("arm_R", 1)):
        at, r = p[s]
        p[s] = (at, (r[0], 0, r[2] + side * (50 + 12 * math.sin(a * 1.5)) * w))
    return p


CLIPS = (("dad_piega", .55, piega, 14), ("dad_apre", 2.2, apre, 50))


def clips():
    path = f"{SOGLIA}/dado.gltf"
    d = json.load(open(path))
    d["animations"] = [a for a in d["animations"] if not a["name"].startswith("dad_")]
    if len(d["buffers"]) > 1:
        assert len(d["buffers"]) == 2 and d["buffers"][1]["uri"] == "dado_tiro.bin"
        d["buffers"].pop()
        while d["bufferViews"][-1]["buffer"] == 1:
            d["bufferViews"].pop()
        while d["accessors"][-1]["bufferView"] >= len(d["bufferViews"]):
            d["accessors"].pop()
    data = bytearray()

    def put(rows, kind):
        raw = b"".join(struct.pack(f"<{len(r)}f", *r) for r in rows)
        d["bufferViews"].append({"buffer": 1, "byteOffset": len(data), "byteLength": len(raw)})
        a = {"bufferView": len(d["bufferViews"]) - 1, "componentType": 5126, "count": len(rows), "type": kind}
        if kind == "SCALAR":
            a["min"], a["max"] = [rows[0][0]], [rows[-1][0]]
        d["accessors"].append(a)
        data.extend(raw)
        return len(d["accessors"]) - 1
    nodes = {n.get("name"): i for i, n in enumerate(d["nodes"])}
    for name, long, pose, n in CLIPS:
        times = put([(long * k / n,) for k in range(n + 1)], "SCALAR")
        frames = [pose(k / n) for k in range(n + 1)]
        a = {"name": name, "samplers": [], "channels": []}
        for bone, rest in REST.items():
            for what, rows, kind in (("translation", [tuple(r + m for r, m in zip(rest, f[bone][0])) for f in frames], "VEC3"), ("rotation", [quat(*f[bone][1]) for f in frames], "VEC4")):
                a["samplers"].append({"input": times, "output": put(rows, kind), "interpolation": "LINEAR"})
                a["channels"].append({"sampler": len(a["samplers"]) - 1, "target": {"node": nodes[bone], "path": what}})
        d["animations"].append(a)
    d["buffers"].append({"uri": "dado_tiro.bin", "byteLength": len(data)})
    open(f"{SOGLIA}/dado_tiro.bin", "wb").write(data)
    json.dump(d, open(path, "w"))
    print("dado", len(data))


PIPS = {1: ((0, 0),), 2: ((-1, -1), (1, 1)), 3: ((-1, -1), (0, 0), (1, 1)), 4: ((-1, -1), (-1, 1), (1, -1), (1, 1)), 5: ((-1, -1), (-1, 1), (0, 0), (1, -1), (1, 1)), 6: ((-1, -1), (-1, 0), (-1, 1), (1, -1), (1, 0), (1, 1))}
FACES = ((2, 1, 6), (2, 0, 1), (1, 1, 2), (1, 0, 5), (0, 1, 3), (0, 0, 4))     # axis, which end of it, its number


def die():
    boxes = {"corpo": [((-.46,) * 3, (.46,) * 3)], "spigoli": [], "punti": []}
    for axis in range(3):
        b, c = (axis + 1) % 3, (axis + 2) % 3
        for u in (-1, 1):
            for v in (-1, 1):
                mid = [0, 0, 0]
                mid[b], mid[c] = u * .445, v * .445
                half = [.055] * 3
                half[axis] = .5
                boxes["spigoli"].append((tuple(m - h for m, h in zip(mid, half)), tuple(m + h for m, h in zip(mid, half))))
    for axis, end, number in FACES:
        # Of the six, the two rows stand upright.
        b, c = {2: (0, 1), 1: (0, 2), 0: (2, 1)}[axis]
        for u, v in PIPS[number]:
            mid = [0, 0, 0]
            mid[axis], mid[b], mid[c] = (.47 if end else -.47), u * .23, v * .23
            half = [.13 if number == 1 else .082] * 3
            half[axis] = .025
            boxes["punti"].append((tuple(m - h for m, h in zip(mid, half)), tuple(m + h for m, h in zip(mid, half))))
    data, views, accessors, prims, mats = bytearray(), [], [], [], []

    def put(raw, **said):
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw)})
        accessors.append({"bufferView": len(views) - 1, **said})
        data.extend(raw + bytes(-len(raw) % 4))
        return len(accessors) - 1
    for name, colour, glow in (("corpo", (.80, .83, .87), 0), ("spigoli", (.86, .52, .12), 0), ("punti", (.35, .88, 1.0), 1)):
        pos, nor, idx = [], [], []
        for lo, hi in boxes[name]:
            for axis in range(3):
                for side in (0, 1):
                    n = [0, 0, 0]
                    n[axis] = 1 if side else -1
                    b, c = (axis + 1) % 3, (axis + 2) % 3
                    at = len(pos)
                    for u, v in ((0, 0), (1, 0), (1, 1), (0, 1)):
                        p = [0, 0, 0]
                        p[axis], p[b], p[c] = (hi if side else lo)[axis], (hi if u else lo)[b], (hi if v else lo)[c]
                        pos.append(p)
                        nor.append(n)
                    idx += [at + k for k in ((0, 1, 2, 0, 2, 3) if side else (0, 2, 1, 0, 3, 2))]
        m = {"name": f"dado_tiro_{name}", "pbrMetallicRoughness": {"baseColorFactor": [*colour, 1], "metallicFactor": 0, "roughnessFactor": .8}}
        if glow:
            m["emissiveFactor"] = list(colour)
        mats.append(m)
        prims.append({"attributes": {"POSITION": put(b"".join(struct.pack("<3f", *p) for p in pos), componentType=5126, count=len(pos), type="VEC3", min=[min(p[k] for p in pos) for k in range(3)], max=[max(p[k] for p in pos) for k in range(3)]),
                                     "NORMAL": put(b"".join(struct.pack("<3f", *n) for n in nor), componentType=5126, count=len(nor), type="VEC3")},
                      "indices": put(struct.pack(f"<{len(idx)}H", *idx), componentType=5123, count=len(idx), type="SCALAR"), "material": len(mats) - 1})
    open(f"{SOGLIA}/dado_cubo.bin", "wb").write(data)
    json.dump({"asset": {"version": "2.0", "generator": "tools/make_tiro_clips.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": "dado_tiro"}],
               "meshes": [{"name": "dado_tiro", "primitives": prims}], "materials": mats, "accessors": accessors, "bufferViews": views,
               "buffers": [{"uri": "dado_cubo.bin", "byteLength": len(data)}]}, open(f"{SOGLIA}/dado_tiro.gltf", "w"))
    print("die", len(data))


if __name__ == "__main__":
    clips()
    die()
