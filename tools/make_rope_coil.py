#!/usr/bin/env python3
"""The rope gun with the coil of a dead arm fitted on its back, as the last part of l'Ospite wants it
(games/laboratorio, ospite.luau): the gun of games/lab as it is, and the coil added to its mesh.

    tools/make_rope_coil.py        (needs Python alone; the gun is tools/make_rope_gun.py's)"""
import base64
import json
import math
import os
import struct

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "games")
GUN = os.path.join(ROOT, "lab", "mods", "lab_core", "rope_gun_held.gltf")
OUT = os.path.join(ROOT, "laboratorio", "mods", "laboratorio", "rampino_bobina_held.gltf")
HIGH, BACK = .108, -.02                          # the coil's middle, up and ahead (-z)


def tube(path, r, sides=8, closed=False):
    """A round wire along those points."""
    pos, nor, idx = [], [], []
    for i, p in enumerate(path):
        a, b = path[max(0, i - 1)], path[min(len(path) - 1, i + 1)]
        t = [b[k] - a[k] for k in range(3)]
        n = math.sqrt(sum(v * v for v in t)) or 1
        t = [v / n for v in t]
        up = (0, 0, 1) if abs(t[2]) < .9 else (1, 0, 0)
        u = [t[1] * up[2] - t[2] * up[1], t[2] * up[0] - t[0] * up[2], t[0] * up[1] - t[1] * up[0]]
        n = math.sqrt(sum(v * v for v in u))
        u = [v / n for v in u]
        w = [t[1] * u[2] - t[2] * u[1], t[2] * u[0] - t[0] * u[2], t[0] * u[1] - t[1] * u[0]]
        for s in range(sides):
            c, d = math.cos(s / sides * 2 * math.pi), math.sin(s / sides * 2 * math.pi)
            q = [u[k] * c + w[k] * d for k in range(3)]
            pos.append([p[k] + q[k] * r for k in range(3)])
            nor.append(q)
    for i in range(len(path) - 1):
        for s in range(sides):
            a, b = i * sides + s, i * sides + (s + 1) % sides
            idx += [a, b, a + sides, b, b + sides, a + sides]
    return pos, nor, idx


def round_x(x, r, a):
    """A place on the coil: it lies across the gun, on its back, where its holder sees it."""
    return (x, HIGH + r * math.sin(a), BACK + r * math.cos(a))


def ring(x, r, thick):
    return tube([round_x(x, r, a / 24 * 2 * math.pi) for a in range(25)], thick)


def joined(parts):
    pos, nor, idx = [], [], []
    for p, n, i in parts:
        idx += [k + len(pos) for k in i]
        pos += p
        nor += n
    return pos, nor, idx


turns = 7
wire = tube([round_x(-.036 + .072 * a / (16 * turns), .024, a / 16 * 2 * math.pi) for a in range(16 * turns + 1)], .0044)
ends = joined([ring(x, r, .006) for x in (-.045, .045) for r in (.028, .02, .012)] + [tube([(x, .06, BACK), (x, HIGH - .02, BACK)], .006) for x in (-.045, .045)])
glow = joined([tube([(-.056, HIGH, BACK), (.056, HIGH, BACK)], .013), ring(-.052, .02, .003), ring(.052, .02, .003)])

doc = json.load(open(GUN))
uri = doc["buffers"][0]["uri"]
data = bytearray(base64.b64decode(uri.split(",")[1]) if uri.startswith("data:") else open(os.path.join(os.path.dirname(GUN), uri), "rb").read())


def accessor(raw, comp, typ, count, **more):
    data.extend(bytes(-len(data) % 4))
    doc["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw)})
    data.extend(raw)
    doc["accessors"].append({"bufferView": len(doc["bufferViews"]) - 1, "componentType": comp, "type": typ, "count": count, **more})
    return len(doc["accessors"]) - 1


for (pos, nor, idx), look in ((wire, {"name": "Copper", "pbrMetallicRoughness": {"baseColorFactor": [.85, .42, .16, 1], "metallicFactor": .6, "roughnessFactor": .35}}),
                              (ends, {"name": "Coil ends", "pbrMetallicRoughness": {"baseColorFactor": [.25, .27, .3, 1], "metallicFactor": .7, "roughnessFactor": .4}}),
                              (glow, {"name": "Coil light", "emissiveFactor": [.35, .85, 1], "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 2.5}},
                                      "pbrMetallicRoughness": {"baseColorFactor": [.35, .85, 1, 1], "metallicFactor": 0, "roughnessFactor": .5}})):
    look["doubleSided"] = True
    doc["materials"].append(look)
    flat = [v for p in pos for v in p]
    doc["meshes"][0]["primitives"].append({
        "attributes": {"POSITION": accessor(struct.pack(f"<{len(flat)}f", *flat), 5126, "VEC3", len(pos), min=[min(p[k] for p in pos) for k in range(3)], max=[max(p[k] for p in pos) for k in range(3)]),
                       "NORMAL": accessor(struct.pack(f"<{len(flat)}f", *[v for n in nor for v in n]), 5126, "VEC3", len(nor))},
        "indices": accessor(struct.pack(f"<{len(idx)}H", *idx), 5123, "SCALAR", len(idx)), "material": len(doc["materials"]) - 1})
doc["buffers"][0] = {"byteLength": len(data), "uri": "data:application/octet-stream;base64," + base64.b64encode(bytes(data)).decode()}
json.dump(doc, open(OUT, "w"), separators=(",", ":"))
print(OUT)
