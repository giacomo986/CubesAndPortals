#!/usr/bin/env python3
"""A model's clips made smaller, and its bytes in files a server sends.

    tools/gltf_compact.py MODEL.gltf [MODEL.gltf ...]

Blender's exporter keys every bone on every frame of every clip. For the
first-person arms (tools/make_fps_models.py, tools/make_front_models.py) most
of those keys say the same thing again: a magazine's bone sits still in every
clip but a reload, a flash's is shrunk to nothing in every clip but a shot.
Here:

  - a channel whose keys are all one value is dropped where that value is
    the bone's own (a clip leaves a bone it does not move as it stands);
  - a bone's scale, where most clips hold it still at one scale (a flash
    out of sight), becomes that bone's own, so those channels go too --
    only where every clip keys that bone, so no clip's meaning changes;
  - the keys left in a channel that a straight line between their
    neighbours gives back (to a hundredth of a millimetre, a ten-thousandth
    of a turn) are dropped, the channel getting times of its own;
  - the bytes are written again in files of at most 1 MiB, MODEL.bin,
    MODEL_2.bin..., which is all a server hands out (kMaxMediaBytes,
    src/core/media/media_limits.h); the .gltf itself must be under that too.

Run after tools/make_front_hands.py (which wants every key).
"""
import json
import os
import struct
import sys
from collections import Counter

LIMIT = 1 << 20
EPS = {"translation": 1e-5, "rotation": 1e-4, "scale": 1e-4}


def main(model):
    g = json.load(open(model))
    here = os.path.dirname(model)
    bins = [bytearray(open(os.path.join(here, b["uri"]), "rb").read()) for b in g["buffers"]]
    width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
    size = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}

    def raw(i):
        a = g["accessors"][i]
        v = g["bufferViews"][a["bufferView"]]
        n = a["count"] * width[a["type"]] * size[a["componentType"]]
        assert "byteStride" not in v or v["byteStride"] == width[a["type"]] * size[a["componentType"]]
        at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return bytes(bins[v["buffer"]][at:at + n])

    def floats(i):
        a = g["accessors"][i]
        assert a["componentType"] == 5126
        w = width[a["type"]]
        vals = struct.unpack(f"<{a['count'] * w}f", raw(i))
        return [vals[k * w:(k + 1) * w] for k in range(a["count"])]

    nodes = g["nodes"]
    default = {"translation": (0, 0, 0), "rotation": (0, 0, 0, 1), "scale": (1, 1, 1)}

    def own(n, path):
        return tuple(nodes[n].get(path, default[path]))

    def same(a, b, path):
        if path == "rotation":      # q and -q are one turn
            return max(abs(x - y) for x, y in zip(a, b)) < EPS[path] or \
                max(abs(x + y) for x, y in zip(a, b)) < EPS[path]
        return max(abs(x - y) for x, y in zip(a, b)) < EPS[path]

    anims = g.get("animations", [])
    before = sum(len(c["channels"]) for c in anims)
    # Each channel's keys, read once.
    keys = []
    for c in anims:
        row = []
        for ch in c["channels"]:
            smp = c["samplers"][ch["sampler"]]
            row.append((ch["target"]["node"], ch["target"]["path"], floats(smp["input"]), floats(smp["output"]),
                        smp.get("interpolation", "LINEAR")))
        keys.append(row)

    # A scale most clips hold still: the bone's own.
    keyed = Counter()
    still = {}
    for row in keys:
        for node, what, _, out, _ in row:
            keyed[node, what] += 1
            if what == "scale" and all(same(o, out[0], what) for o in out):
                still.setdefault(node, Counter())[tuple(round(v, 5) for v in out[0])] += 1
    for node, votes in still.items():
        if keyed[node, "scale"] == len(anims):
            value, n = votes.most_common(1)[0]
            if n * 2 > len(anims):
                nodes[node]["scale"] = list(value)

    # The channels again: what stays, its keys thinned.
    new_bins, views, accessors = [bytearray()], [], []

    def put(data, kind, typ, count, **more):
        if len(new_bins[-1]) + len(data) + 4 > LIMIT:
            new_bins.append(bytearray())
        b = new_bins[-1]
        b.extend(bytes(-len(b) % 4))
        views.append({"buffer": len(new_bins) - 1, "byteOffset": len(b), "byteLength": len(data), **more.pop("view", {})})
        b.extend(data)
        accessors.append({"bufferView": len(views) - 1, "componentType": kind, "type": typ, "count": count, **more})
        return len(accessors) - 1

    memo = {}

    def carry(i):
        if i in memo:
            return memo[i]
        a = dict(g["accessors"][i])
        v = g["bufferViews"][a["bufferView"]]
        extra = {k: a[k] for k in ("min", "max", "normalized") if k in a}
        memo[i] = put(raw(i), a["componentType"], a["type"], a["count"],
                      view={"target": v["target"]} if "target" in v else {}, **extra)
        return memo[i]

    def thin(times, out, path):
        """The keys a line between their neighbours does not give back."""
        keep = [0]
        for k in range(1, len(times) - 1):
            a, b = keep[-1], k + 1
            span = times[b][0] - times[a][0]
            ok = True
            for m in range(a + 1, b):
                u = (times[m][0] - times[a][0]) / span if span else 0
                guess = [x + (y - x) * u for x, y in zip(out[a], out[b])]
                if path == "rotation" and sum(x * y for x, y in zip(out[a], out[b])) < 0:
                    ok = False
                    break
                if not same(guess, out[m], path):
                    ok = False
                    break
            if not ok:
                keep.append(k)
        keep.append(len(times) - 1)
        return keep

    times_memo = {}
    kept_keys = dropped = 0
    for c, row in zip(anims, keys):
        channels, samplers = [], []
        for node, what, times, out, interp in row:
            if all(same(o, out[0], what) for o in out) and same(out[0], own(node, what), what):
                dropped += 1
                continue
            if interp == "LINEAR" and len(out) > 2:
                pick = thin(times, out, what)
            else:
                pick = list(range(len(out)))
            ts = tuple(times[k][0] for k in pick)
            if ts not in times_memo:
                times_memo[ts] = put(struct.pack(f"<{len(ts)}f", *ts), 5126, "SCALAR", len(ts),
                                     min=[min(ts)], max=[max(ts)])
            w = len(out[0])
            vals = [v for k in pick for v in out[k]]
            o = put(struct.pack(f"<{len(vals)}f", *vals), 5126, "VEC4" if w == 4 else "VEC3", len(pick))
            kept_keys += len(pick)
            samplers.append({"input": times_memo[ts], "output": o, "interpolation": interp})
            channels.append({"sampler": len(samplers) - 1, "target": {"node": node, "path": what}})
        c["channels"], c["samplers"] = channels, samplers

    for m in g.get("meshes", []):
        for prim in m["primitives"]:
            prim["attributes"] = {k: carry(v) for k, v in prim["attributes"].items()}
            for t in prim.get("targets", []):
                for k in t:
                    t[k] = carry(t[k])
            if "indices" in prim:
                prim["indices"] = carry(prim["indices"])
    for sk in g.get("skins", []):
        if "inverseBindMatrices" in sk:
            sk["inverseBindMatrices"] = carry(sk["inverseBindMatrices"])
    assert not any("bufferView" in im for im in g.get("images", [])), "a picture inside the buffer"

    stem = os.path.splitext(os.path.basename(model))[0]
    for b in g["buffers"]:
        if os.path.exists(os.path.join(here, b["uri"])):
            os.remove(os.path.join(here, b["uri"]))
    names = [stem + ".bin" if n == 0 else f"{stem}_{n + 1}.bin" for n in range(len(new_bins))]
    for name, b in zip(names, new_bins):
        open(os.path.join(here, name), "wb").write(bytes(b))
    g["buffers"] = [{"uri": name, "byteLength": len(b)} for name, b in zip(names, new_bins)]
    g["bufferViews"], g["accessors"] = views, accessors
    text = json.dumps(g, separators=(",", ":"))
    open(model, "w").write(text)
    after = sum(len(c["channels"]) for c in anims)
    print(f"{os.path.relpath(model)}: {before} channels -> {after} ({dropped} still), {kept_keys} keys; "
          f"{len(text) // 1024} KiB of text, " + ", ".join(f"{n} {len(b) // 1024} KiB" for n, b in zip(names, new_bins)))
    if len(text) > LIMIT or any(len(b) > LIMIT for b in new_bins):
        sys.exit(f"{model}: a file over 1 MiB, which a server does not send")


if __name__ == "__main__":
    for p in sys.argv[1:]:
        main(p)
