#!/usr/bin/env python3
"""What the Secca (games/secca) takes from the story's add-ons (CubesAndPortals-addons): the Morsalto, Vela with her faces and
two of the crew, her sails in the wind; and, of the same hull and sails, a ship that has burnt, whose colours alone are other ones: the same .bin.

    tools/make_secca_ships.py [the add-ons' folder]"""
import glob
import json
import math
import os
import shutil
import struct
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FROM = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(ROOT), "CubesAndPortals-addons")
OUT = os.path.join(ROOT, "games", "secca", "mods", "secca")


def take(folder, *names):
    for name in names:
        for path in sorted(glob.glob(os.path.join(FROM, folder, name))):
            shutil.copy(path, OUT)


def burnt(source, name):
    g = json.load(open(os.path.join(FROM, "morsalto", source)))
    for m in g["materials"]:
        pbr = m["pbrMetallicRoughness"]
        c = pbr["baseColorFactor"]
        grey = sum(c[:3]) / 3
        k = .34 if any(w in m["name"] for w in ("sail", "sew")) else .42
        rust = (1.12, .98, .88)
        if any(w in m["name"] for w in ("glass", "lamp", "core", "gold")):
            k = .16
        pbr["baseColorFactor"] = [min(1, (c[i] * .45 + grey * .55) * k * rust[i] + .012) for i in range(3)] + [1]
        m["name"] = name + "_" + m["name"]
        m.pop("emissiveFactor", None)
    json.dump(g, open(os.path.join(OUT, name + ".gltf"), "w"), separators=(",", ":"))


def windy(name, out_bin):
    """Her sails and flags on bones of their own, that the wind swings about the yard, the stay or the mast that holds them.
    Each stays stiff, so nothing opens between its cubes. The ship's own .bin is not touched: the wrecks use it too."""
    g = json.load(open(os.path.join(FROM, "morsalto", name)))
    old = open(os.path.join(FROM, "morsalto", g["buffers"][0]["uri"]), "rb").read()
    # In the maker's cubes (x, y ahead, z up): where it is held, along what, degrees, and when it starts.
    held = [((0, 25, 49), (1, 0, 0), 2.6, 0.0), ((0, 25, 75), (1, 0, 0), 3.4, 0.7), ((0, -3, 53), (1, 0, 0), 2.4, 1.9), ((0, -3, 79), (1, 0, 0), 3.2, 2.7),
            ((0, 78, 40), (0, -55, 40), 3.4, 1.2), ((0, -17, 30), (0, -29, 30), 2.8, 3.4),
            ((0, 21, 80), (0, 0, 1), 13.0, 0.4), ((0, -7, 90), (0, 0, 1), 13.0, 2.2), ((0, -30, 62), (0, 0, 1), 13.0, 4.1)]

    def which(kind, low, high):
        middle = [(a + b) / 2 for a, b in zip(low, high)]
        if kind in ("black", "bone"):
            return 7 if middle[1] > 5 else 8 if middle[1] > -28 else 9
        if high[1] > 30.01:
            return 5
        if high[1] < -10:
            return 6
        return (1 if middle[1] > 15 else 3) + (1 if middle[2] > 54 else 0)

    def numbers(at, form, wide):
        a = g["accessors"][at]
        v = g["bufferViews"][a["bufferView"]]
        flat = struct.unpack_from("<%d%s" % (a["count"] * wide, form), old, v.get("byteOffset", 0) + a.get("byteOffset", 0))
        return [flat[i:i + wide] for i in range(0, len(flat), wide)]

    new = bytearray()

    def store(data, count, kind, component, **more):
        while len(new) % 4:
            new.append(0)
        g["bufferViews"].append({"buffer": 1, "byteOffset": len(new), "byteLength": len(data)})
        new.extend(data)
        g["accessors"].append(dict({"bufferView": len(g["bufferViews"]) - 1, "componentType": component, "count": count, "type": kind}, **more))
        return len(g["accessors"]) - 1

    for p in g["meshes"][0]["primitives"]:
        kind = g["materials"][p["material"]]["name"].split("_rig_")[1]
        if not kind.startswith(("sail", "sew", "black", "bone")):
            continue
        spots = [(x / .25, -z / .25, y / .25) for x, y, z in numbers(p["attributes"]["POSITION"], "f", 3)]
        form = {5123: "H", 5125: "I"}[g["accessors"][p["indices"]]["componentType"]]
        lead = list(range(len(spots)))   # what hangs together goes together

        def top(i):
            while lead[i] != i:
                lead[i] = lead[lead[i]]
                i = lead[i]
            return i
        order = [i for i, in numbers(p["indices"], form, 1)]
        for k in range(0, len(order), 3):
            for o in (1, 2):
                lead[top(order[k + o])] = top(order[k])
        parts = {}
        for i in range(len(spots)):
            parts.setdefault(top(i), []).append(i)
        joints = bytearray(4 * len(spots))
        for part in parts.values():
            j = which(kind, [min(spots[i][n] for i in part) for n in range(3)], [max(spots[i][n] for i in part) for n in range(3)])
            for i in part:
                joints[4 * i] = j
        p["attributes"]["JOINTS_0"] = store(bytes(joints), len(spots), "VEC4", 5121)
    skin = g["skins"][0]
    rests = [n for m in numbers(skin["inverseBindMatrices"], "f", 16) for n in m]
    long, steps = 6.0, 24
    times = store(struct.pack("<%df" % (steps + 1), *(long * i / steps for i in range(steps + 1))), steps + 1, "SCALAR", 5126, min=[0], max=[long])
    clip = g["animations"][0]
    for n, (at, along, much, begins) in enumerate(held):
        at = (at[0] * .25, at[2] * .25, -at[1] * .25)
        size = math.hypot(*along)
        along = (along[0] / size, along[2] / size, -along[1] / size)
        g["nodes"].append({"name": f"wind_{n}", "translation": at})
        joint = len(g["nodes"]) - 1
        g["nodes"][2]["children"].append(joint)
        skin["joints"].append(joint)
        rests += [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -at[0], -at[1], -at[2], 1]
        turns = []
        for i in range(steps + 1):
            o = i / steps * math.tau + begins
            half = math.radians(much) * (math.sin(o) + .35 * math.sin(2 * o + 1)) / 2
            turns += [a * math.sin(half) for a in along] + [math.cos(half)]
        clip["samplers"].append({"input": times, "interpolation": "LINEAR", "output": store(struct.pack("<%df" % len(turns), *turns), steps + 1, "VEC4", 5126)})
        clip["channels"].append({"sampler": len(clip["samplers"]) - 1, "target": {"node": joint, "path": "rotation"}})
    skin["inverseBindMatrices"] = store(struct.pack("<%df" % len(rests), *rests), len(rests) // 16, "MAT4", 5126)
    g["buffers"].append({"byteLength": len(new), "uri": out_bin})
    open(os.path.join(OUT, out_bin), "wb").write(new)
    json.dump(g, open(os.path.join(OUT, name), "w"), separators=(",", ":"))


take("morsalto", "morsalto.gltf", "morsalto_[0-9].bin", "morsalto_rig.gltf", "morsalto_rig_0.bin", "cannoniere.gltf", "cannoniere_*.bin", "mozzo.gltf", "mozzo_*.bin")
take("vela", "vela.gltf", "vela_[0-9].bin", "vela_eyes_*.gltf", "vela_eyes_*.bin", "vela_mouth_*.gltf", "vela_mouth_*.bin")
burnt("morsalto.gltf", "relitto")
burnt("morsalto_rig.gltf", "relitto_vele")
windy("morsalto_rig.gltf", "morsalto_rig_wind.bin")
