#!/usr/bin/env python3
"""Turns the wrist in the clips that held a tool the wrong way round.

    tools/turn_tool_clips.py            (every body of the repository)
    tools/turn_tool_clips.py FILE.gltf ...

A tool in the fist points out of it, across the forearm. In "dig" the arms
push down and forward with the wrist straight, so the shovel's blade -- and
the hoe's -- stood up in the air over the hands and it was the end of the
handle that went into the ground. Here the wrist bends, and the tool goes on
where the forearm points. The guard's sword in "attack" the same, by less. The
archer's "shoot" was the skeleton's, whose bow is part of its right hand, and
the archer's is in the left: it drew with the arm that held the bow, and the
bow lay flat against its cheek. Mirrored, and the bow kept upright.

Only that bone's rotation changes: new keys at the end of a .bin, the rest of
the file as it is. A clip done is marked in its extras and left alone the
second time.
"""
import glob
import json
import math
import os
import struct
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
MIB = 1 << 20
WRIST = {"dig": -80.0}
SWORD = -45.0
LEAN = -42.0


def mul(a, b):
    x1, y1, z1, w1 = a
    x2, y2, z2, w2 = b
    return (w1 * x2 + x1 * w2 + y1 * z2 - z1 * y2, w1 * y2 - x1 * z2 + y1 * w2 + z1 * x2,
            w1 * z2 + x1 * y2 - y1 * x2 + z1 * w2, w1 * w2 - x1 * x2 - y1 * y2 - z1 * z2)


def inv(q):
    return (-q[0], -q[1], -q[2], q[3])


class Model:
    def __init__(self, path):
        self.path = path
        with open(path) as f:
            self.doc = json.load(f)
        self.files = [os.path.join(os.path.dirname(path), b["uri"]) for b in self.doc["buffers"]]
        self.bins = [bytearray(open(p, "rb").read()) for p in self.files]
        self.node = {n.get("name"): i for i, n in enumerate(self.doc["nodes"])}
        self.parent = {c: i for i, n in enumerate(self.doc["nodes"]) for c in n.get("children", [])}
        self.touched = set()

    def rows(self, accessor, n):
        a = self.doc["accessors"][accessor]
        v = self.doc["bufferViews"][a["bufferView"]]
        kind, size, one = {5126: ("f", 4, 1.0), 5122: ("h", 2, 32767.0), 5120: ("b", 1, 127.0)}[a["componentType"]]
        at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        step = v.get("byteStride", size * n)
        return [tuple(c / one for c in struct.unpack_from(f"<{n}{kind}", self.bins[v["buffer"]], at + step * k))
                for k in range(a["count"])]

    def sampler(self, clip, bone):
        for c in clip["channels"]:
            if c["target"].get("node") == bone and c["target"]["path"] == "rotation":
                return clip["samplers"][c["sampler"]]
        return None

    def put(self, clip, bone, keys, times=None):
        """The bone's rotations in that clip, at the times it had."""
        # The .bin with most room: a file of the game's stays under a mebibyte.
        b = min(range(len(self.bins)), key=lambda i: len(self.bins[i]))
        data = self.bins[b]
        data.extend(bytes(-len(data) % 4))
        self.doc["bufferViews"].append({"buffer": b, "byteOffset": len(data), "byteLength": 16 * len(keys)})
        for q in keys:
            n = math.sqrt(sum(c * c for c in q))
            data.extend(struct.pack("<4f", *(c / n for c in q)))
        if len(data) > MIB:
            sys.exit(f"{self.files[b]} would be over a mebibyte")
        self.doc["accessors"].append({"bufferView": len(self.doc["bufferViews"]) - 1, "componentType": 5126,
                                      "count": len(keys), "type": "VEC4"})
        for c in clip["channels"]:
            if c["target"].get("node") == bone and c["target"]["path"] == "rotation":
                old = clip["samplers"][c["sampler"]]
                clip["samplers"].append({"input": old["input"] if times is None else times, "output": len(self.doc["accessors"]) - 1,
                                         "interpolation": old.get("interpolation", "LINEAR")})
                c["sampler"] = len(clip["samplers"]) - 1
        self.touched.add(b)

    def bend(self, clip, bone, degrees):
        s = self.sampler(clip, bone)
        half = math.radians(degrees) / 2
        self.put(clip, bone, [mul(q, (math.sin(half), 0.0, 0.0, math.cos(half))) for q in self.rows(s["output"], 4)])

    def mirror(self, clip):
        """Left for right: the turns of one side's bones on the other's."""
        new = []
        for name, bone in self.node.items():
            s = self.sampler(clip, bone) if name else None
            if s is None or name.startswith("tool_"):
                continue
            other = name[:-2] + {"_L": "_R", "_R": "_L"}[name[-2:]] if name[-2:] in ("_L", "_R") else name
            new.append((self.node[other], [(x, -y, -z, w) for x, y, z, w in self.rows(s["output"], 4)], s["input"]))
        for bone, keys, times in new:
            self.put(clip, bone, keys, times)

    def upright(self, clip, bone):
        """The hand turned, key by key, as it must be for the bow in it to stand."""
        up = []
        at = self.parent.get(bone)
        while at is not None:
            up.append(at)
            at = self.parent.get(at)
        s = self.sampler(clip, bone)
        times = [t for t, in self.rows(s["input"], 1)]
        nodes = self.doc["nodes"]

        def at_time(node, t):
            sm = self.sampler(clip, node)
            if sm is None:
                return tuple(nodes[node].get("rotation", (0, 0, 0, 1)))
            ts, qs = [x for x, in self.rows(sm["input"], 1)], self.rows(sm["output"], 4)
            k = max([i for i, x in enumerate(ts) if x <= t + 1e-6] or [0])
            return qs[k]
        rest = (0.0, 0.0, 0.0, 1.0)     # the hand's own turn as the body is bound
        for node in [bone] + up:
            rest = mul(tuple(nodes[node].get("rotation", (0, 0, 0, 1))), rest)
        # Held out in front, the bow's long side up and its string to the body:
        # a quarter turn about x of how it lies in the hand hanging down.
        want = mul((math.sin(math.pi / 4), 0.0, 0.0, math.cos(math.pi / 4)), rest)
        keys = []
        for t in times:
            above = (0.0, 0.0, 0.0, 1.0)
            for node in up:
                above = mul(at_time(node, t), above)
            keys.append(mul(inv(above), want))
        self.put(clip, bone, keys)

    def save(self):
        for b in self.touched:
            self.doc["buffers"][b]["byteLength"] = len(self.bins[b])
            with open(self.files[b], "wb") as f:
                f.write(self.bins[b])
        with open(self.path) as f:
            first = f.read(400)
        with open(self.path, "w") as f:
            if "\n" in first:
                json.dump(self.doc, f, indent="\t" if "\n\t" in first else 1)
            else:
                json.dump(self.doc, f, separators=(",", ":"))


def main(files):
    seen = set()
    for f in files:
        f = os.path.realpath(f)
        text = open(f).read()
        kind = os.path.basename(f)
        if f in seen or '"animations"' not in text or not ('"tool_shovel"' in text or kind == "builder.gltf"):
            continue
        seen.add(f)
        m = Model(f)
        did = []
        for clip in m.doc["animations"]:
            name = clip.get("name")
            if clip.get("extras", {}).get("wrist"):
                continue
            if name in WRIST:
                m.bend(clip, m.node["hand_R"], WRIST[name])
            elif name == "attack" and kind == "guard.gltf":
                m.bend(clip, m.node["hand_R"], SWORD)
            elif name == "build" and "chest" in m.node:      # the assault's: it leaned back from its work
                m.bend(clip, m.node["chest"], LEAN)
            elif name == "shoot" and kind == "archer.gltf":
                m.mirror(clip)
                m.upright(clip, m.node["hand_L"])
            else:
                continue
            clip.setdefault("extras", {})["wrist"] = True
            did.append(name)
        if did:
            m.save()
            print(os.path.relpath(f, os.path.realpath(ROOT)), " ".join(did))


if __name__ == "__main__":
    main(sys.argv[1:] or sorted(glob.glob(f"{ROOT}/mods/*/*.gltf") + glob.glob(f"{ROOT}/games/*/mods/*/*.gltf")))
