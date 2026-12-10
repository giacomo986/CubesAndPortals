"""Models written rather than modelled: boxes and flat prisms of plain colour,
into one .gltf with its buffer inline. What tools/make_tank_models.py and
tools/make_parts.py build with (tools/make_bed_gltf.py is the same idea, on its
own).

A part is (colour, triangles) or (colour, triangles, glow): colour is RGB or
RGBA, and an alpha under 1 is glass -- the client draws it after the solid
parts, blended (src/client/render/model_render.cpp); glow is an emissive
colour, drawn unlit. Parts of one colour are one primitive, one draw.
"""
import base64
import json
import math
import struct


def box(lo, hi):
    """Twelve triangles, wound outwards, with flat normals: [(position, normal)]."""
    x0, y0, z0 = lo
    x1, y1, z1 = hi
    faces = [
        ((1, 0, 0), [(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)]),
        ((-1, 0, 0), [(x0, y0, z1), (x0, y1, z1), (x0, y1, z0), (x0, y0, z0)]),
        ((0, 1, 0), [(x0, y1, z0), (x0, y1, z1), (x1, y1, z1), (x1, y1, z0)]),
        ((0, -1, 0), [(x0, y0, z1), (x0, y0, z0), (x1, y0, z0), (x1, y0, z1)]),
        ((0, 0, 1), [(x1, y0, z1), (x1, y1, z1), (x0, y1, z1), (x0, y0, z1)]),
        ((0, 0, -1), [(x0, y0, z0), (x0, y1, z0), (x1, y1, z0), (x1, y0, z0)]),
    ]
    out = []
    for n, (a, b, c, d) in faces:
        for v in (a, b, c, a, c, d):
            out.append((v, n))
    return out


def prism(outline, z0, z1, centre=(0.0, 0.0)):
    """A flat shape standing from z0 to z1: `outline` is its edge in XY, round
    `centre` and seen from it everywhere (a gear, a disc), counter-clockwise."""
    out = []
    cx, cy = centre
    n = len(outline)
    for i in range(n):
        (ax, ay), (bx, by) = outline[i], outline[(i + 1) % n]
        # the two faces: a fan from the middle
        out += [((cx, cy, z1), (0, 0, 1)), ((ax, ay, z1), (0, 0, 1)), ((bx, by, z1), (0, 0, 1))]
        out += [((cx, cy, z0), (0, 0, -1)), ((bx, by, z0), (0, 0, -1)), ((ax, ay, z0), (0, 0, -1))]
        # the edge between a and b
        ex, ey = by - ay, -(bx - ax)
        length = math.hypot(ex, ey) or 1.0
        nrm = (ex / length, ey / length, 0)
        a0, a1, b0, b1 = (ax, ay, z0), (ax, ay, z1), (bx, by, z0), (bx, by, z1)
        out += [(a0, nrm), (b0, nrm), (b1, nrm), (a0, nrm), (b1, nrm), (a1, nrm)]
    return out


def circle(r, segs, centre=(0.0, 0.0), phase=0.0):
    cx, cy = centre
    return [(cx + r * math.cos(phase + 2 * math.pi * i / segs), cy + r * math.sin(phase + 2 * math.pi * i / segs))
            for i in range(segs)]


def ring(r_in, r_out, z0, z1, segs, centre=(0.0, 0.0)):
    """A flat ring of boxes-turned-wedges, from z0 to z1."""
    out = []
    cx, cy = centre
    for i in range(segs):
        a, b = 2 * math.pi * i / segs, 2 * math.pi * (i + 1) / segs
        quad = [(cx + r_in * math.cos(a), cy + r_in * math.sin(a)), (cx + r_out * math.cos(a), cy + r_out * math.sin(a)),
                (cx + r_out * math.cos(b), cy + r_out * math.sin(b)), (cx + r_in * math.cos(b), cy + r_in * math.sin(b))]
        mx, my = sum(p[0] for p in quad) / 4, sum(p[1] for p in quad) / 4
        out += prism(quad, z0, z1, (mx, my))
    return out


def turn(tris, axis):
    """The same triangles with Z turned to `axis`: "y" stands a flat thing up."""
    if axis == "y":
        return [((p[0], p[2], -p[1]), (n[0], n[2], -n[1])) for p, n in tris]
    return tris


def write(path, parts, generator):
    by_look = {}
    for part in parts:
        colour, tris = part[0], part[1]
        glow = part[2] if len(part) > 2 else None
        key = (tuple(colour), tuple(glow) if glow else None)
        by_look.setdefault(key, []).extend(tris)
    # Solid first, glass last: the order they are drawn in anyway.
    looks = sorted(by_look.items(), key=lambda kv: len(kv[0][0]) == 4 and kv[0][0][3] < 1.0)
    buf = b""
    views, accessors, prims, materials = [], [], [], []
    for i, ((colour, glow), verts) in enumerate(looks):
        data = b"".join(struct.pack("<3f3f", *p, *n) for p, n in verts)
        views.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(data), "byteStride": 24,
                      "target": 34962})
        buf += data
        ps = [p for p, _ in verts]
        accessors.append({"bufferView": i, "byteOffset": 0, "componentType": 5126, "count": len(verts),
                          "type": "VEC3", "min": [min(p[k] for p in ps) for k in range(3)],
                          "max": [max(p[k] for p in ps) for k in range(3)]})
        accessors.append({"bufferView": i, "byteOffset": 12, "componentType": 5126, "count": len(verts),
                          "type": "VEC3"})
        prims.append({"attributes": {"POSITION": 2 * i, "NORMAL": 2 * i + 1}, "material": i})
        rgba = list(colour) + ([1.0] if len(colour) == 3 else [])
        # One side, glass too: the boxes are closed, and a see-through box
        # drawn from both sides blended its back over its front in whatever
        # order the triangles came (the tank's water shimmered as the view
        # moved). From its front only, a box is right in any order.
        mat = {"name": f"m{i}", "doubleSided": False,
               "pbrMetallicRoughness": {"baseColorFactor": rgba, "metallicFactor": 0.0, "roughnessFactor": 0.8}}
        if rgba[3] < 1.0:
            mat["alphaMode"] = "BLEND"
        if glow:
            mat["emissiveFactor"] = list(glow)
        materials.append(mat)
    gltf = {
        "asset": {"version": "2.0", "generator": f"cubes-and-portals {generator}"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"name": "model", "mesh": 0}],
        "meshes": [{"name": "model", "primitives": prims}],
        "materials": materials,
        "buffers": [{"byteLength": len(buf),
                     "uri": "data:application/octet-stream;base64," + base64.b64encode(buf).decode()}],
        "bufferViews": views,
        "accessors": accessors,
    }
    with open(path, "w") as f:
        json.dump(gltf, f, separators=(",", ":"))
        f.write("\n")
