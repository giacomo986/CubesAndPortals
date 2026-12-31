#!/usr/bin/env python3
"""A blow with a sword as its owner sees it: the clip "sword_slash" of the arms (mods/robot/robot*_arms.gltf).

    python3 tools/make_sword_arms.py      (numpy; the worlds' own robots are links to these)

The clip those arms had for everything, "swing", raises both of them out of the view and drops them, and the left one
never held a thing: with a sword in the right hand it was an arm thrown up for nothing. Here only the right arm moves:
back over the shoulder, across the view from the upper right to the lower left with the edge ahead, and home, in half a
second -- the blow lands on the press (ServerSessions::hit), so the cut is over in the first fifth of it. The other
joints get one key each, where "idle" has them: a clip played on its own leaves what it does not move at the bind pose
(pose, src/core/media/gltf.cpp).

Written in the eye's space, metres: x right, y up, -z ahead. Each key says where the wrist is, which way the blade
points and which way its edge goes; the two bones of the arm reach the wrist with the elbow kept down and out.
"""
import glob
import json
import math
import os
import struct
import sys
import tempfile

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gltf_add_clips

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROBOT = os.path.join(ROOT, "mods", "robot")
CLIP, FPS = "sword_slash", 60
# seconds, wrist, blade, edge, elbow (which way it is pushed out); None: as "idle" has it.
KEYS = [
    (0.000, None, None, None, None),
    (0.070, (0.40, -0.05, -0.47), (0.50, 0.84, 0.20), (-0.55, 0.10, -0.83), (0.8, -0.6, 0.0)),
    (0.130, (0.24, -0.06, -0.60), (0.18, 0.66, -0.73), (-0.80, -0.35, -0.48), (0.8, -0.6, 0.0)),
    (0.175, (0.09, -0.12, -0.58), (-0.48, 0.30, -0.82), (-0.72, -0.62, 0.20), (0.7, -0.7, 0.0)),
    (0.230, (-0.01, -0.17, -0.51), (-0.89, 0.06, -0.45), (-0.25, -0.85, 0.45), (0.5, -0.8, 0.0)),
    (0.290, (0.00, -0.19, -0.50), (-0.89, 0.10, -0.45), (-0.20, -0.85, 0.45), (0.5, -0.8, 0.0)),
    (0.400, (0.20, -0.24, -0.59), (-0.34, 0.72, -0.60), (-0.35, -0.55, -0.75), (0.6, -0.7, 0.0)),
    (0.500, None, None, None, None),
]


def unit(v):
    v = np.asarray(v, float)
    return v / np.linalg.norm(v)


def turn(q):
    x, y, z, w = unit(q)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def quat(m):
    """The turn of a matrix as x y z w."""
    w = math.sqrt(max(0.0, 1 + m[0, 0] + m[1, 1] + m[2, 2])) / 2
    if w > 1e-3:
        return unit([(m[2, 1] - m[1, 2]) / (4 * w), (m[0, 2] - m[2, 0]) / (4 * w), (m[1, 0] - m[0, 1]) / (4 * w), w])
    i = int(np.argmax(np.diag(m)))
    j, k = (i + 1) % 3, (i + 2) % 3
    q = np.zeros(4)
    q[i] = math.sqrt(max(0.0, 1 + m[i, i] - m[j, j] - m[k, k])) / 2
    q[j], q[k], q[3] = (m[j, i] + m[i, j]) / (4 * q[i]), (m[k, i] + m[i, k]) / (4 * q[i]), (m[k, j] - m[j, k]) / (4 * q[i])
    return unit(q)


class Arms:
    """The nodes of an arms model, stood as the first key of its "idle" has them."""

    def __init__(self, path):
        self.doc, self.bins = gltf_add_clips.load(path)
        nodes = self.doc["nodes"]
        self.at = {n["name"]: i for i, n in enumerate(nodes)}
        self.up = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}
        self.trs = {n["name"]: [np.array(n.get(k, d), float) for k, d in
                                (("translation", (0, 0, 0)), ("rotation", (0, 0, 0, 1)), ("scale", (1, 1, 1)))]
                    for n in nodes}
        idle = next(a for a in self.doc["animations"] if a["name"] == "idle")
        self.keyed = []
        for c in idle["channels"]:
            name, path_ = nodes[c["target"]["node"]]["name"], c["target"]["path"]
            self.trs[name][("translation", "rotation", "scale").index(path_)] = \
                np.array(self.row(idle["samplers"][c["sampler"]]["output"]))
            self.keyed.append((name, path_))

    def row(self, accessor):
        """The first of its rows."""
        a = self.doc["accessors"][accessor]
        v = self.doc["bufferViews"][a["bufferView"]]
        n = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
        return struct.unpack_from(f"<{n}f", self.bins[v["buffer"]], v.get("byteOffset", 0) + a.get("byteOffset", 0))

    def world(self, name):
        t, r, s = self.trs[name]
        m = np.eye(4)
        m[:3, :3], m[:3, 3] = turn(r) * s, t
        i = self.up.get(self.at[name])
        return m if i is None else self.world(self.doc["nodes"][i]["name"]) @ m


def through(times, rows, t):
    """A smooth curve through the keys, still at the two ends."""
    i = min(max(int(np.searchsorted(times, t, "right")) - 1, 0), len(times) - 2)
    slope = [np.zeros_like(rows[0])] + [(rows[k + 1] - rows[k - 1]) / (times[k + 1] - times[k - 1])
                                        for k in range(1, len(rows) - 1)] + [np.zeros_like(rows[0])]
    d = times[i + 1] - times[i]
    u = (t - times[i]) / d
    return ((2 * u ** 3 - 3 * u ** 2 + 1) * rows[i] + (u ** 3 - 2 * u ** 2 + u) * d * slope[i]
            + (-2 * u ** 3 + 3 * u ** 2) * rows[i + 1] + (u ** 3 - u ** 2) * d * slope[i + 1])


def frame(along, across):
    """The turn whose y is `along`, and whose x is as near `across` as that leaves it."""
    y = unit(along)
    x = unit(across - y * (across @ y))
    return np.stack([x, y, np.cross(x, y)], 1)


def slash(arms):
    """seconds, and the three bones' own turns at each."""
    bones = ("upper_arm_R", "forearm_R", "hand_R")
    W = [arms.world(b) for b in bones]
    size = np.linalg.norm(W[0][:3, 0])
    shoulder, elbow, wrist = (w[:3, 3] for w in W)
    stood = [w[:3, :3] / size for w in W]
    base = arms.world(arms.doc["nodes"][arms.up[arms.at[bones[0]]]]["name"])[:3, :3] / size
    a, b = np.linalg.norm(elbow - shoulder), np.linalg.norm(wrist - elbow)
    out = elbow - shoulder                                    # where the elbow is pushed, at rest
    straight = unit(wrist - shoulder)
    out = unit(out - straight * (out @ straight))

    times, places, hands, elbows = [], [], [], []
    for t, at, blade, edge, push in KEYS:
        times.append(t)
        places.append(wrist if at is None else np.array(at))
        elbows.append(out if push is None else unit(push))
        if at is None:
            q = quat(stood[2])
        else:                                                 # the blade is the hand's z and its edge the hand's y
            z = unit(blade)
            y = unit(np.array(edge) - z * (np.array(edge) @ z))
            q = quat(np.stack([np.cross(y, z), y, z], 1))
        hands.append(q if not hands or q @ hands[-1] >= 0 else -q)

    def reach(at, push):
        way = at - shoulder
        far = min(np.linalg.norm(way), (a + b) * 0.995)
        way = unit(way)
        push = unit(push - way * (push @ way))
        c = (a * a + far * far - b * b) / (2 * a * far)
        bend = shoulder + way * (a * c) + push * (a * math.sqrt(1 - c * c))
        hinge = np.cross(way, push)
        return frame(bend - shoulder, hinge), frame(shoulder + way * far - bend, hinge)

    rest = reach(wrist, out)
    rolls = [r.T @ s for r, s in zip(rest, stood)]            # how each bone is turned about itself, kept
    rows = []
    for k in range(int(round(times[-1] * FPS)) + 1):
        t = k / FPS
        upper, fore = (r @ roll for r, roll in zip(reach(through(times, places, t), through(times, elbows, t)), rolls))
        hand = turn(through(times, hands, t))
        q = [quat(base.T @ upper), quat(upper.T @ fore), quat(fore.T @ hand)]
        if rows:
            q = [x if x @ y >= 0 else -x for x, y in zip(q, rows[-1][1])]
        else:
            q = [x if x @ arms.trs[n][1] >= 0 else -x for x, n in zip(q, bones)]
        rows.append((t, q))
    return [t for t, _ in rows], {n: [q[i] for _, q in rows] for i, n in enumerate(bones)}


def clip_file(arms, folder):
    """The clip alone, in a file gltf_add_clips takes it from."""
    times, moved = slash(arms)
    data = bytearray()
    doc = {"asset": {"version": "2.0"}, "buffers": [{"uri": "slash.bin"}], "bufferViews": [], "accessors": [],
           "nodes": [{"name": n["name"]} for n in arms.doc["nodes"]], "animations": [{"name": CLIP, "samplers": [], "channels": []}]}

    def put(rows, kind):
        doc["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": 4 * sum(len(r) for r in rows)})
        for r in rows:
            data.extend(struct.pack(f"<{len(r)}f", *r))
        doc["accessors"].append({"bufferView": len(doc["bufferViews"]) - 1, "componentType": 5126, "count": len(rows), "type": kind})
        if kind == "SCALAR":
            doc["accessors"][-1].update(min=list(min(rows)), max=list(max(rows)))
        return len(doc["accessors"]) - 1

    start, all_ = put([(0.0,)], "SCALAR"), put([(t,) for t in times], "SCALAR")
    anim = doc["animations"][0]
    for name, path in arms.keyed:
        still = path != "rotation" or name not in moved
        value = [arms.trs[name][("translation", "rotation", "scale").index(path)]] if still else moved[name]
        anim["samplers"].append({"input": start if still else all_, "output": put(value, "VEC4" if path == "rotation" else "VEC3"),
                                 "interpolation": "LINEAR"})
        anim["channels"].append({"sampler": len(anim["samplers"]) - 1, "target": {"node": arms.at[name], "path": path}})
    doc["buffers"][0]["byteLength"] = len(data)
    with open(os.path.join(folder, "slash.bin"), "wb") as f:
        f.write(data)
    path = os.path.join(folder, "slash.gltf")
    with open(path, "w") as f:
        json.dump(doc, f)
    return path


def main():
    # The arms made for guns (tools/make_fps_models.py, make_front_models.py) are other files, and swing no sword.
    for path in sorted(glob.glob(os.path.join(ROBOT, "robot*_arms.gltf"))):
        with tempfile.TemporaryDirectory() as folder:
            sys.argv = ["gltf_add_clips", "--slim", path, clip_file(Arms(path), folder), CLIP]
            gltf_add_clips.main()


if __name__ == "__main__":
    main()
