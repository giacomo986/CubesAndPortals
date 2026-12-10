#!/usr/bin/env python3
"""The torches' flames move: mods/torches' placed models (torch, torch_wall,
torch_ceiling, as tools/make_torch_models.py exports them from Blender) given
a skin and the clip "flicker", which the client plays on the clock, each cell
from its own point in it (src/client/main.cpp, wire_model_draw), as it does
mods/fire's fire.

The flame is two drops of glowing material, TorchFire round TorchCore: each
becomes a joint at its foot, and the clip stretches it up and down, narrows it
as it grows and sways it -- the core at its own pace, so the two do not move
as one. Whole turns of every wave in the clip's length, so it goes round with
no seam. The stick, the coal and the iron stay on the root joint, still.

Rebuilds each file's buffer from its meshes, so it can be run again over its
own output. The held torch stays still: a held model plays no clip. Then
tools/make_cinnabar_torch_models.py, whose torches are these recoloured.

    python3 tools/make_torch_flicker.py
"""
import json
import math
import os
import random
import struct

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
DIR = os.path.join(ROOT, "mods", "torches")

CLIP = 1.6     # seconds
KEYS = 32
FLAMES = {"TorchFire": 0, "TorchCore": 1}   # material -> which flame joint
SIZE = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}
COUNT = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def quat(axis, angle):
    s = math.sin(angle / 2)
    return [axis[0] * s, axis[1] * s, axis[2] * s, math.cos(angle / 2)]


def read(g, blob, a):
    acc = g["accessors"][a]
    view = g["bufferViews"][acc["bufferView"]]
    n = COUNT[acc["type"]]
    size = SIZE[acc["componentType"]]
    stride = view.get("byteStride", n * size)
    fmt = {5120: "b", 5121: "B", 5122: "h", 5123: "H", 5125: "I", 5126: "f"}[acc["componentType"]]
    start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    out = []
    for i in range(acc["count"]):
        vals = struct.unpack_from(f"<{n}{fmt}", blob, start + i * stride)
        out.append(vals if n > 1 else vals[0])
    return acc, out


def flicker(name, seed):
    path = os.path.join(DIR, name + ".gltf")
    with open(path) as f:
        g = json.load(f)
    with open(os.path.join(DIR, g["buffers"][0]["uri"]), "rb") as f:
        old = f.read()
    rng = random.Random(seed)
    mats = [m["name"] for m in g["materials"]]

    # The meshes' own data, read out of the old buffer.
    prims = []
    for p in g["meshes"][0]["primitives"]:
        _, pos = read(g, old, p["attributes"]["POSITION"])
        _, nor = read(g, old, p["attributes"]["NORMAL"])
        ia, idx = read(g, old, p["indices"])
        prims.append((p["material"], pos, nor, idx, ia["componentType"]))

    # Each flame's foot: the middle of its lowest vertices.
    feet = [None, None]
    for m, pos, _, _, _ in prims:
        k = FLAMES.get(mats[m])
        if k is None:
            continue
        low = min(p[1] for p in pos)
        bottom = [p for p in pos if p[1] < low + 0.012]
        feet[k] = [sum(p[a] for p in bottom) / len(bottom) for a in range(3)]
    assert feet[0] and feet[1], f"{name}: no flame"

    blob = bytearray()
    views, accs = [], []

    def add(raw, target=None):
        while len(blob) % 4:
            blob.append(0)
        v = {"buffer": 0, "byteLength": len(raw), "byteOffset": len(blob)}
        if target:
            v["target"] = target
        views.append(v)
        blob.extend(raw)
        return len(views) - 1

    def acc(raw, comp, count, typ, target=None, **extra):
        accs.append({"bufferView": add(raw, target), "componentType": comp, "count": count, "type": typ, **extra})
        return len(accs) - 1

    out_prims = []
    for m, pos, nor, idx, comp in prims:
        k = FLAMES.get(mats[m])
        joint = 0 if k is None else k + 1
        lo = [min(p[a] for p in pos) for a in range(3)]
        hi = [max(p[a] for p in pos) for a in range(3)]
        a_p = acc(struct.pack(f"<{len(pos) * 3}f", *[c for p in pos for c in p]), 5126, len(pos), "VEC3", 34962,
                  min=lo, max=hi)
        a_n = acc(struct.pack(f"<{len(nor) * 3}f", *[c for p in nor for c in p]), 5126, len(nor), "VEC3", 34962)
        a_j = acc(bytes([joint, 0, 0, 0] * len(pos)), 5121, len(pos), "VEC4", 34962)
        a_w = acc(struct.pack(f"<{len(pos) * 4}f", *([1.0, 0.0, 0.0, 0.0] * len(pos))), 5126, len(pos), "VEC4",
                  34962)
        fmt = "H" if comp == 5123 else "I"
        a_i = acc(struct.pack(f"<{len(idx)}{fmt}", *idx), comp, len(idx), "SCALAR", 34963)
        out_prims.append({"attributes": {"POSITION": a_p, "NORMAL": a_n, "JOINTS_0": a_j, "WEIGHTS_0": a_w},
                          "indices": a_i, "material": m})

    # Nodes: 0 the mesh, 1 the root joint, 2 the flame's, 3 the core's.
    nodes = [{"mesh": 0, "skin": 0, "name": name}, {"name": "root", "children": [2, 3]},
             {"name": "flame", "translation": feet[0]}, {"name": "core", "translation": feet[1]}]
    ibm = [[1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]]
    for x, y, z in feet:
        ibm.append([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -x, -y, -z, 1])
    a_ibm = acc(struct.pack(f"<{len(ibm) * 16}f", *[c for m4 in ibm for c in m4]), 5126, len(ibm), "MAT4")

    times = [CLIP * i / KEYS for i in range(KEYS + 1)]
    a_t = acc(struct.pack(f"<{len(times)}f", *times), 5126, len(times), "SCALAR", min=[0.0], max=[CLIP])
    samplers, channels = [], []
    for k, (tall, sway) in enumerate(((0.20, 7.0), (0.28, 5.0))):
        # Two waves on top of each other and a sway, the core quicker.
        f1, f2, f3 = rng.choice((2, 3)), rng.choice((5, 7, 9)), rng.choice((1, 2))
        if k == 1:
            f1 += 1
        p1, p2, p3 = (rng.uniform(0, 2 * math.pi) for _ in range(3))
        axis = rng.uniform(0, 2 * math.pi)
        scales, rots = [], []
        for t in times:
            u = 2 * math.pi * t / CLIP
            up = 1.0 + tall * math.sin(f1 * u + p1) + tall * 0.45 * math.sin(f2 * u + p2)
            side = 1.0 / math.sqrt(up)
            scales += [side, up, side]
            rots += quat((math.cos(axis), 0.0, math.sin(axis)), math.radians(sway) * math.sin(f3 * u + p3))
        a_s = acc(struct.pack(f"<{len(scales)}f", *scales), 5126, len(times), "VEC3")
        a_r = acc(struct.pack(f"<{len(rots)}f", *rots), 5126, len(times), "VEC4")
        for out_, target in ((a_s, "scale"), (a_r, "rotation")):
            samplers.append({"input": a_t, "output": out_, "interpolation": "LINEAR"})
            channels.append({"sampler": len(samplers) - 1, "target": {"node": k + 2, "path": target}})

    g = {
        "asset": {"version": "2.0", "generator": "tools/make_torch_models.py, tools/make_torch_flicker.py"},
        "scene": 0, "scenes": [{"nodes": [0, 1]}],
        "nodes": nodes,
        "skins": [{"joints": [1, 2, 3], "skeleton": 1, "inverseBindMatrices": a_ibm}],
        "animations": [{"name": "flicker", "samplers": samplers, "channels": channels}],
        "materials": g["materials"],
        "meshes": [{"name": name, "primitives": out_prims}],
        "accessors": accs, "bufferViews": views,
        "buffers": [{"byteLength": len(blob), "uri": name + ".bin"}],
    }
    with open(os.path.join(DIR, name + ".bin"), "wb") as f:
        f.write(blob)
    with open(path, "w") as f:
        json.dump(g, f, separators=(",", ":"))


for n, (name, seed) in enumerate((("torch", 3), ("torch_wall", 5), ("torch_ceiling", 8))):
    flicker(name, seed)
print("3 torches flicker in mods/torches")
