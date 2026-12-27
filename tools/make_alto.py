#!/usr/bin/env python3
"""The taller copy of the engineer (docs/STORY.md): the player's robot, mods/robot/robot.gltf, with its
bones drawn out -- shins, forearms and neck more than the rest -- and all its clips kept. The last
enemy's belly shows it as a shadow, and its last form wears it (games/soglia).

A bone is drawn out along its own axis: what hangs from it moves on by as much, in the rest pose and in
every key of every clip, and its own vertices are stretched with it.

    python3 tools/make_alto.py    # games/soglia/mods/soglia/alto.gltf, .bin
"""
import json
import os
import shutil
import struct

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FROM = os.path.join(HERE, "mods/robot")
TO = os.path.join(HERE, "games/soglia/mods/soglia")
STRETCH = {"thigh": 1.36, "shin": 1.42, "spine": 1.25, "chest": 1.10, "neck": 1.7, "upper_arm": 1.40, "forearm": 1.62, "hand": 1.25}
KIND = {5126: "f", 5123: "H", 5121: "B", 5125: "I"}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def stretch(name):
    return STRETCH.get(name.removesuffix("_L").removesuffix("_R"), 1.0)


def times(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]


def turned(m, v):
    return [sum(m[i][k] * v[k] for k in range(4)) for i in range(4)]


def undone(m):
    """The inverse of an affine matrix."""
    a, b, c = m[0][:3], m[1][:3], m[2][:3]
    def cross(p, q):
        return [p[1] * q[2] - p[2] * q[1], p[2] * q[0] - p[0] * q[2], p[0] * q[1] - p[1] * q[0]]
    u, v, w = cross(b, c), cross(c, a), cross(a, b)
    det = sum(x * y for x, y in zip(a, u))
    r = [[u[i] / det, v[i] / det, w[i] / det] for i in range(3)]
    t = [m[i][3] for i in range(3)]
    return [r[i] + [-sum(r[i][k] * t[k] for k in range(3))] for i in range(3)] + [[0, 0, 0, 1]]


def main():
    d = json.load(open(os.path.join(FROM, "robot.gltf")))
    data = bytearray(open(os.path.join(FROM, d["buffers"][0]["uri"]), "rb").read())

    def rows(i):
        """Where an accessor's rows are, and how one is read."""
        a = d["accessors"][i]
        v = d["bufferViews"][a["bufferView"]]
        how = "<%d%s" % (WIDE[a["type"]], KIND[a["componentType"]])
        step = v.get("byteStride", struct.calcsize(how))
        start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return how, [start + k * step for k in range(a["count"])]

    def read(i):
        how, at = rows(i)
        return [list(struct.unpack_from(how, data, o)) for o in at]

    def write(i, values):
        how, at = rows(i)
        for o, v in zip(at, values):
            struct.pack_into(how, data, o, *v)

    nodes = d["nodes"]
    parent = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}

    def local(n):
        if "matrix" in n:
            return [[n["matrix"][j * 4 + i] for j in range(4)] for i in range(4)]
        x, y, z, w = n.get("rotation", [0, 0, 0, 1])
        r = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
             [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
             [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
        s, t = n.get("scale", [1, 1, 1]), n.get("translation", [0, 0, 0])
        return [[r[i][j] * s[j] for j in range(3)] + [t[i]] for i in range(3)] + [[0, 0, 0, 1]]

    def whole(i):
        m = local(nodes[i])
        while i in parent:
            i = parent[i]
            m = times(local(nodes[i]), m)
        return m

    by = {n.get("name"): i for i, n in enumerate(nodes)}

    def foot():
        return [r[3] for r in whole(by["foot_L"])[:3]]
    before = foot()
    # What hangs from a bone, moved on.
    of = {i: stretch(nodes[p].get("name", "")) for i, p in parent.items()}
    for i, s in of.items():
        if s != 1 and "translation" in nodes[i]:
            nodes[i]["translation"][1] *= s
    # The hips up by what the legs have grown, along their own parent's axes.
    after = foot()
    up = turned(undone(whole(parent[by["hips"]])), [before[k] - after[k] for k in range(3)] + [0])[:3]
    hips = nodes[by["hips"]]
    hips["translation"] = [a + b for a, b in zip(hips["translation"], up)]
    done = set()
    for a in d["animations"]:
        for c in a["channels"]:
            t = c["target"]
            k = a["samplers"][c["sampler"]]["output"]
            if t["path"] != "translation" or k in done:
                continue
            done.add(k)
            keys = read(k)
            if t["node"] == by["hips"]:
                keys = [[p + q for p, q in zip(v, up)] for v in keys]
            else:
                keys = [[v[0], v[1] * of.get(t["node"], 1), v[2]] for v in keys]
            write(k, keys)

    skin = d["skins"][0]
    was = [[[m[j * 4 + i] for j in range(4)] for i in range(4)] for m in read(skin["inverseBindMatrices"])]
    now = [whole(j) for j in skin["joints"]]
    pull = []
    for n, w, j in zip(now, was, skin["joints"]):
        s = stretch(nodes[j].get("name", ""))
        pull.append(times(n, [w[0], [v * s for v in w[1]], w[2], w[3]]))
    write(skin["inverseBindMatrices"], [[m[i][j] for j in range(4) for i in range(4)] for m in map(undone, now)])
    seen = set()
    for p in (p for mesh in d["meshes"] for p in mesh["primitives"]):
        at = p["attributes"]
        if at["POSITION"] in seen:
            continue
        seen.add(at["POSITION"])
        out = []
        for v, js, ws in zip(read(at["POSITION"]), read(at["JOINTS_0"]), read(at["WEIGHTS_0"])):
            total, q = sum(ws), [0.0, 0.0, 0.0]
            for j, w in zip(js, ws):
                if w:
                    r = turned(pull[j], v + [1])
                    q = [a + b * w / total for a, b in zip(q, r)]
            out.append(q)
        write(at["POSITION"], out)
        acc = d["accessors"][at["POSITION"]]
        acc["min"], acc["max"] = [min(c) for c in zip(*out)], [max(c) for c in zip(*out)]
        print("from", [round(x, 2) for x in acc["min"]], "to", [round(x, 2) for x in acc["max"]])
    d["buffers"][0]["uri"] = "alto.bin"
    for im in d.get("images", []):
        if "uri" in im and not im["uri"].startswith("data:"):
            shutil.copy(os.path.join(FROM, im["uri"]), os.path.join(TO, "alto_" + im["uri"]))
            im["uri"] = "alto_" + im["uri"]
    open(os.path.join(TO, "alto.bin"), "wb").write(data)
    json.dump(d, open(os.path.join(TO, "alto.gltf"), "w"), separators=(",", ":"))


main()
