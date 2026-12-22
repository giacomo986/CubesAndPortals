#!/usr/bin/env python3
"""The cubes of a tree that l'Orco Tarantolone knocks down (mods/ogre): while it falls it is not blocks any more, and
every player's machine draws it turning over, a cube a block. A log's and a leaf's of each wood, one node wide about
its own middle, in the block's own pictures. Python and PIL, no Blender.

    tools/make_tree_cubes.py            # mods/ogre/<wood>_log.gltf, <wood>_leaves.gltf and a .png beside each
"""
import base64
import json
import os
import struct

from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "mods", "ogre")
WOODS = {"oak": ("trees_trunk", "trees_leaves")}
WOODS.update({w: (f"woods_{w}_log", f"woods_{w}_leaves") for w in ("birch", "spruce", "jungle", "acacia", "dark_oak")})


def write(name, side, top):
    """`side` round it and `top` on its two ends: one picture, the one over the other."""
    size = side.width
    im = Image.new("RGB", (size, size * 2))
    im.paste(side, (0, 0))
    im.paste(top, (0, size))
    im.save(os.path.join(OUT, name + ".png"), optimize=True)
    verts, idx = [], []
    for axis in range(3):
        for way in (1, -1):
            u, v = ((2, 1), (0, 2), (0, 1))[axis]
            half = 1 if axis == 1 else 0
            first = len(verts)
            ring = [(-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5)]
            # wound outwards: the corners the other way round where u x v points inwards
            out = (way > 0) == (axis == 2)
            for a, b in ring if out else ring[::-1]:
                p, n = [0, 0, 0], [0, 0, 0]
                p[axis], p[u], p[v], n[axis] = .5 * way, a, b, way
                verts.append((*p, *n, a + .5, (half + .5 - b) / 2))
            idx += [first, first + 1, first + 2, first, first + 2, first + 3]
    data = b"".join(struct.pack("<8f", *v) for v in verts) + struct.pack(f"<{len(idx)}H", *idx)
    n = len(verts)
    views = [{"buffer": 0, "byteOffset": 0, "byteLength": n * 32, "byteStride": 32, "target": 34962},
             {"buffer": 0, "byteOffset": n * 32, "byteLength": len(idx) * 2, "target": 34963}]
    acc = {"bufferView": 0, "componentType": 5126, "count": n}
    doc = {"asset": {"version": "2.0", "generator": "cubes-and-portals tools/make_tree_cubes.py"}, "scene": 0,
           "scenes": [{"nodes": [0]}], "nodes": [{"name": name, "mesh": 0}],
           "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2},
                                                     "indices": 3, "material": 0}]}],
           "materials": [{"name": name, "doubleSided": False, "pbrMetallicRoughness": {
               "baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": 1}}],
           "textures": [{"source": 0}], "images": [{"uri": name + ".png"}],
           "buffers": [{"byteLength": len(data),
                        "uri": "data:application/octet-stream;base64," + base64.b64encode(data).decode()}],
           "bufferViews": views,
           "accessors": [{**acc, "byteOffset": 0, "type": "VEC3", "min": [-.5] * 3, "max": [.5] * 3},
                         {**acc, "byteOffset": 12, "type": "VEC3"}, {**acc, "byteOffset": 24, "type": "VEC2"},
                         {"bufferView": 1, "componentType": 5123, "count": len(idx), "type": "SCALAR"}]}
    with open(os.path.join(OUT, name + ".gltf"), "w") as fh:
        fh.write(json.dumps(doc, separators=(",", ":")) + "\n")


def main():
    def picture(name):
        return Image.open(os.path.join(ROOT, "assets", "textures", name + ".png")).convert("RGB")
    for wood, (log, leaves) in WOODS.items():
        write(wood + "_log", picture(log), picture(log + "_top"))
        write(wood + "_leaves", picture(leaves), picture(leaves))
    print(f"{len(WOODS) * 2} models in {os.path.normpath(OUT)}")


if __name__ == "__main__":
    main()
