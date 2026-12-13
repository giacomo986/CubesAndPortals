#!/usr/bin/env python3
"""Adds clips from one glTF to another, joints matched by name.

    tools/gltf_add_clips.py TARGET.gltf SOURCE.gltf CLIP [CLIP ...]
    tools/gltf_add_clips.py TARGET.gltf          (only the last paragraph's work)

For a model whose .gltf can no longer be exported whole the way it was made --
the robot's mesh has moved on in its .blend since mods/robot/robot.gltf was
written -- but whose skeleton has not: export only the new clips from the
.blend (NLA tracks named as the clips) and add them here. A clip already in
the target under that name is replaced. Each channel goes to the target node
of the same name; a channel for a node the target does not have is dropped.
The keys are appended to the target's .bin, equal runs of them once; nothing
else in it moves.

A clip that moves the whole body (its hips) and is not one of flying gets the
jetpack's flame (the jet_flame bone) scaled to nothing: exported from a rig at
rest it is at full size, and a pack burned on a player who sat down.
"""
import json
import os
import struct
import sys

FLYING = ("fly", "fly_hover")


def load(path):
    with open(path) as f:
        doc = json.load(f)
    bins = []
    for b in doc["buffers"]:
        with open(os.path.join(os.path.dirname(path), b["uri"]), "rb") as f:
            bins.append(bytearray(f.read()))
    return doc, bins


def quench(doc, data):
    """No flame in the clips where nobody flies. Returns the clips changed."""
    at = {n.get("name"): i for i, n in enumerate(doc["nodes"])}
    flame, hips, none, changed = at.get("jet_flame"), at.get("hips"), None, []
    for anim in doc.get("animations", []) if flame is not None else []:
        to = {(c["target"]["node"], c["target"]["path"]): c["sampler"] for c in anim["channels"]}
        if anim["name"] in FLYING or not any(node == hips for node, _ in to):
            continue
        if (flame, "scale") in to:
            acc = doc["accessors"][anim["samplers"][to[flame, "scale"]]["output"]]
            view = doc["bufferViews"][acc["bufferView"]]
            start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
            if not any(struct.unpack_from(f"<{acc['count'] * 3}f", data, start)):
                continue
        if none is None:      # one key at nothing, at the clip's start: held for the whole of it
            data.extend(bytes(-len(data) % 4))
            for n, kind in ((1, "SCALAR"), (3, "VEC3")):
                doc["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": 4 * n})
                data.extend(bytes(4 * n))
                doc["accessors"].append({"bufferView": len(doc["bufferViews"]) - 1, "componentType": 5126, "count": 1,
                                         "type": kind, "min": [0] * n, "max": [0] * n})
            none = {"input": len(doc["accessors"]) - 2, "output": len(doc["accessors"]) - 1, "interpolation": "LINEAR"}
        if (flame, "scale") in to:
            anim["samplers"][to[flame, "scale"]] = dict(none)
        else:
            anim["samplers"].append(dict(none))
            anim["channels"].append({"sampler": len(anim["samplers"]) - 1, "target": {"node": flame, "path": "scale"}})
        changed.append(anim["name"])
    return changed


def main():
    if len(sys.argv) not in (2, *range(4, 999)):
        sys.exit(__doc__)
    target_path, source_path, clips = sys.argv[1], (sys.argv + [""])[2], sys.argv[3:]
    tgt, tbins = load(target_path)
    src, sbins = load(source_path) if source_path else ({}, [])

    by_name = {}
    for i, n in enumerate(tgt["nodes"]):
        by_name.setdefault(n.get("name"), i)

    tbin = tbins[0]
    copied = {}   # source accessor -> target accessor
    views = {}    # bytes copied -> the target view holding them

    def copy_accessor(ai):
        if ai in copied:
            return copied[ai]
        acc = dict(src["accessors"][ai])
        view = src["bufferViews"][acc["bufferView"]]
        data = sbins[view["buffer"]][view.get("byteOffset", 0):view.get("byteOffset", 0) + view["byteLength"]]
        # The same bytes are written once: a clip's bones share their key
        # times, and most of their scales.
        key = (bytes(data), view.get("byteStride"))
        if key not in views:
            while len(tbin) % 4:
                tbin.append(0)
            new_view = {"buffer": 0, "byteOffset": len(tbin), "byteLength": len(data)}
            if "byteStride" in view:
                new_view["byteStride"] = view["byteStride"]
            tbin.extend(data)
            tgt["bufferViews"].append(new_view)
            views[key] = len(tgt["bufferViews"]) - 1
        acc["bufferView"] = views[key]
        tgt["accessors"].append(acc)
        copied[ai] = len(tgt["accessors"]) - 1
        return copied[ai]

    added = []
    for clip in clips:
        found = [a for a in src.get("animations", []) if a.get("name") == clip]
        if not found:
            sys.exit(f"{source_path} has no clip '{clip}'")
        anim = found[0]
        out = {"name": clip, "channels": [], "samplers": []}
        for ch in anim["channels"]:
            node_name = src["nodes"][ch["target"]["node"]].get("name")
            if node_name not in by_name:
                continue
            smp = anim["samplers"][ch["sampler"]]
            out["samplers"].append({"input": copy_accessor(smp["input"]),
                                    "output": copy_accessor(smp["output"]),
                                    "interpolation": smp.get("interpolation", "LINEAR")})
            out["channels"].append({"sampler": len(out["samplers"]) - 1,
                                    "target": {"node": by_name[node_name],
                                               "path": ch["target"]["path"]}})
        tgt.setdefault("animations", [])
        tgt["animations"] = [a for a in tgt["animations"] if a.get("name") != clip] + [out]
        added.append(f"{clip} ({len(out['channels'])} channels)")

    out = quench(tgt, tbin)
    tgt["buffers"][0]["byteLength"] = len(tbin)
    with open(os.path.join(os.path.dirname(target_path), tgt["buffers"][0]["uri"]), "wb") as f:
        f.write(tbin)
    with open(target_path, "w") as f:
        json.dump(tgt, f, separators=(",", ":"))
    print(f"{target_path}: added {', '.join(added) or 'nothing'}; flame put out in {', '.join(out) or 'nothing'}")


if __name__ == "__main__":
    main()
