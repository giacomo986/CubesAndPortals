#!/usr/bin/env python3
"""The red areas that say where the bride's next blow lands (games/cimitero/mods/cimitero/zone.luau), flat on the ground.

    tools/make_zone.py           (needs nothing but Python)

Each is a file of its own, a metre in radius or across and drawn at the size it is wanted: `tonda` a disc with its rim,
`piena` a disc alone (what fills it as the time runs out), `spicchio` an eighth of one with its rim, `spicchio_pieno` the
same alone, `riga` a square with a rim on two sides, to be laid one after another into a strip, `riga_piena` alone;
`zona_fuori` all that is outside of a circle, `zona_fuori_piena` the same alone.
Lit by themselves: the court is dark."""
import base64
import json
import math
import os
import shutil
import struct

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "games", "cimitero", "mods", "cimitero")
ROAD = ("zona_tonda", "zona_piena", "zona_riga", "zona_riga_piena")        # those the chase in the wasteland uses too (corsa.luau)
FILL, RIM, FULL = ((0.85, 0.03, 0.05, 0.42), (0.6, 0.02, 0.03)), ((1.0, 0.16, 0.12, 0.95), (1.0, 0.16, 0.12)), ((1.0, 0.10, 0.06, 0.62), (0.95, 0.10, 0.05))


def sector(r0, r1, a0, a1, n):
    tris = []
    for i in range(n):
        p, q = a0 + (a1 - a0) * i / n, a0 + (a1 - a0) * (i + 1) / n
        a, b = (r1 * math.cos(p), r1 * math.sin(p)), (r1 * math.cos(q), r1 * math.sin(q))
        c, d = (r0 * math.cos(q), r0 * math.sin(q)), (r0 * math.cos(p), r0 * math.sin(p))
        tris.append((a, b, c))
        if r0 > 0:
            tris.append((a, c, d))
    return tris


def quad(x0, x1, z0, z1):
    a, b, c, d = (x0, z0), (x1, z0), (x1, z1), (x0, z1)
    return [(a, b, c), (a, c, d)]


def up(t):
    (ax, az), (bx, bz), (cx, cz) = t
    return t if (bz - az) * (cx - ax) - (bx - ax) * (cz - az) > 0 else (t[0], t[2], t[1])


def write(name, parts):
    buf, views, accs, prims, mats = b"", [], [], [], []
    for i, ((colour, glow), tris) in enumerate(parts):
        pts = [(x, 0.004 * i, z) for t in tris for x, z in up(t)]
        data = b"".join(struct.pack("<6f", *p, 0, 1, 0) for p in pts)
        views.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(data), "byteStride": 24, "target": 34962})
        buf += data
        accs.append({"bufferView": i, "byteOffset": 0, "componentType": 5126, "count": len(pts), "type": "VEC3",
                     "min": [min(p[k] for p in pts) for k in range(3)], "max": [max(p[k] for p in pts) for k in range(3)]})
        accs.append({"bufferView": i, "byteOffset": 12, "componentType": 5126, "count": len(pts), "type": "VEC3"})
        prims.append({"attributes": {"POSITION": 2 * i, "NORMAL": 2 * i + 1}, "material": i})
        mats.append({"name": f"m{i}", "doubleSided": False, "alphaMode": "BLEND", "emissiveFactor": list(glow),
                     "pbrMetallicRoughness": {"baseColorFactor": list(colour), "metallicFactor": 0, "roughnessFactor": 1}})
    json.dump({"asset": {"version": "2.0", "generator": "cubes-and-portals tools/make_zone.py"}, "scene": 0, "scenes": [{"nodes": [0]}],
               "nodes": [{"name": name, "mesh": 0}], "meshes": [{"name": name, "primitives": prims}], "materials": mats,
               "buffers": [{"byteLength": len(buf), "uri": "data:application/octet-stream;base64," + base64.b64encode(buf).decode()}],
               "bufferViews": views, "accessors": accs}, open(os.path.join(OUT, name + ".gltf"), "w"), separators=(",", ":"))
    if name in ROAD:
        shutil.copy(os.path.join(OUT, name + ".gltf"), os.path.join(OUT, "..", "..", "..", "wasteland", "mods", "wasteland"))
    print(name, len(buf) // 1024, "KB")


W = math.pi / 8
write("zona_tonda", [(FILL, sector(0, 1, 0, 2 * math.pi, 48)), (RIM, sector(.945, 1, 0, 2 * math.pi, 48))])
write("zona_piena", [(FULL, sector(0, 1, 0, 2 * math.pi, 48))])
# Along +x: turned as whoever draws it turns it.
write("zona_spicchio", [(FILL, sector(0, 1, -W, W, 10)), (RIM, sector(.988, 1, -W, W, 10) + [
    ((0, 0), (math.cos(s * W), math.sin(s * W)), (math.cos(s * (W - .012)), math.sin(s * (W - .012)))) for s in (-1, 1)])])
write("zona_spicchio_pieno", [(FULL, sector(0, 1, -W, W, 10))])
# Everywhere but there: from a radius of one out to thirteen.
write("zona_fuori", [(FILL, sector(1, 13, 0, 2 * math.pi, 48)), (RIM, sector(1, 1.05, 0, 2 * math.pi, 48))])
write("zona_fuori_piena", [(FULL, sector(1, 13, 0, 2 * math.pi, 48))])
write("zona_riga", [(FILL, quad(-.5, .5, -.5, .5)), (RIM, quad(-.5, -.45, -.5, .5) + quad(.45, .5, -.5, .5))])
write("zona_riga_piena", [(FULL, quad(-.5, .5, -.5, .5))])
