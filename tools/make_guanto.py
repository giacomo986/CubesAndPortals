#!/usr/bin/env python3
"""The demon's gauntlet of games/cimitero (duello.luau), all in cubes, and the hand it sends out.

    tools/make_guanto.py            (Python, numpy and Pillow)

Written next to the mod: guanto.gltf, worn over the left forearm and hand of the robot, and guanto_<species>.gltf,
fitted to each of the other bodies cube by cube (BODIES; the fox and the lizard are add-ons: ADDONS=<their folder>); the same
with _arms, on the arms the wearer sees in first person; guanto_held.gltf, the thing lying by itself; the item's picture; and mano_aperta.gltf / mano_chiusa.gltf, the great hand of light that
reaches out of it (core.render.model): they point along -z, as a body faces, about their wrist.
"""
import json
import math
import os
import random
import struct

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
MOD = os.path.join(ROOT, "games/cimitero/mods/cimitero")
COLOURS = {"plate": "6a5686", "plate_dark": "47395c", "plate_light": "a992cc", "hide": "6a2a4c", "hide_dark": "471b37", "bone": "d9ccb4",
           "bone_dark": "a89a85", "gold": "ffc860", "vein": "ff3fa4", "vein_light": "ffb0e0", "light": "b45cff", "light_pale": "e6c4ff",
           "light_deep": "7a2be0"}
GLOWS = {"vein", "vein_light", "light", "light_pale", "light_deep"}
NAMES = list(COLOURS)


class Cubes:
    """A set of cubes by whole numbers, each with its colour; along the arm is j, the thumb's side k, the back of the hand -i."""

    def __init__(self, seed):
        self.at, self.rng = {}, random.Random(seed)

    def box(self, colour, i, j, k):
        for a in range(*i):
            for b in range(*j):
                for c in range(*k):
                    self.at[a, b, c] = colour(a, b, c) if callable(colour) else colour

    def shell(self, colour, j, ri, rk, middle=(0, 0), power=3.0):
        """A sleeve round the bone: ri, rk its half widths, as (at the first j, at the last)."""
        for b in range(*j):
            t = (b - j[0]) / max(j[1] - j[0] - 1, 1)
            a_, c_ = ri[0] + (ri[1] - ri[0]) * t, rk[0] + (rk[1] - rk[0]) * t
            for a in range(-12, 12):
                for c in range(-12, 12):
                    if (abs(a + .5 - middle[0]) / a_) ** power + (abs(c + .5 - middle[1]) / c_) ** power < 1:
                        self.at[a, b, c] = colour(a, b, c) if callable(colour) else colour

    def finger(self, colour, start, steps, tip="bone"):
        """Knuckle by knuckle: each step a way to go and how many cubes; two thick, and a claw at the end."""
        a, b, c = start
        for n, (da, db, dc, long) in enumerate(steps):
            last = n == len(steps) - 1
            for s in range(long):
                wide = 1 if last and s >= long - 2 else 2
                x, y, z = round(a), round(b), round(c)
                what = tip if last else ("plate_light" if s == 0 else colour)
                self.box(what, (x, x + wide), (y, y + 1), (z, z + wide))
                if abs(da) > .6 or abs(dc) > .6:
                    self.box(what, (x, x + wide), (y, y + 2), (z, z + wide))
                a, b, c = a + da, b + db, c + dc


# Every body a player may have, and its own fit: a body wears "<piece>_<its species>" (fitted_piece, src/client/main.cpp).
BODIES = {"": "mods/robot/robot", "human": "mods/robot/robot_human", "woman": "mods/robot/robot_woman", "mole": "mods/robot/robot_mole",
          "frog": "mods/robot/robot_frog", "fox": "fox/robot_fox", "lizard": "lizard/robot_lizard"}
FIT, OFF = .015, np.array((.005, .002, .001))       # the cubes those bodies are made of, in an arm's bone, and where they start


def body_path(body):
    for root in (ROOT, os.environ.get("ADDONS", os.path.join(ROOT, "../CubesAndPortals-addons"))):
        if os.path.exists(f"{root}/{BODIES[body]}.gltf"):
            return f"{root}/{BODIES[body]}"
    raise SystemExit(f"no {BODIES[body]}.gltf: ADDONS=<the add-ons' folder>")


def flesh(path, bone):
    """The cubes a body's part fills, bound to that bone: those with any quarter of them inside its skin."""
    g = json.load(open(path + ".gltf"))
    raw = [open(os.path.join(os.path.dirname(path), b["uri"]), "rb").read() for b in g["buffers"]]

    def rows(i):
        a = g["accessors"][i]
        v = g["bufferViews"][a["bufferView"]]
        kind = np.dtype({5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]])
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        step = v.get("byteStride", 0) or kind.itemsize * n
        at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.array([np.frombuffer(raw[v["buffer"]], kind, n, at + k * step) for k in range(a["count"])], float)

    inside = {}
    for node in g["nodes"]:
        if "mesh" not in node or "skin" not in node:
            continue
        skin = g["skins"][node["skin"]]
        k = [g["nodes"][j].get("name") for j in skin["joints"]].index(bone)
        bind = rows(skin["inverseBindMatrices"])[k].reshape(4, 4).T
        for prim in g["meshes"][node["mesh"]]["primitives"]:
            at = prim["attributes"]
            pos, j, w = rows(at["POSITION"]), rows(at["JOINTS_0"]), rows(at["WEIGHTS_0"])
            mine = j[np.arange(len(j)), w.argmax(1)] == k
            pos = ((np.c_[pos, np.ones(len(pos))] @ bind.T)[:, :3] - OFF) / FIT * 2             # by halves of a cube
            for t in rows(prim["indices"]).astype(int).reshape(-1, 3):
                if not mine[t].all():
                    continue
                p, q, r = pos[t]
                area = (q[1] - p[1]) * (r[2] - p[2]) - (r[1] - p[1]) * (q[2] - p[2])
                if abs(area) < 1e-9:
                    continue
                for b in range(math.floor(min(p[1], q[1], r[1])), math.ceil(max(p[1], q[1], r[1]))):
                    for c in range(math.floor(min(p[2], q[2], r[2])), math.ceil(max(p[2], q[2], r[2]))):
                        y, z = b + .5003, c + .5007                                 # a hair off, never on an edge
                        u = ((y - p[1]) * (r[2] - p[2]) - (r[1] - p[1]) * (z - p[2])) / area
                        v = ((q[1] - p[1]) * (z - p[2]) - (y - p[1]) * (q[2] - p[2])) / area
                        if u >= 0 and v >= 0 and u + v <= 1:
                            hit = p[0] + u * (q[0] - p[0]) + v * (r[0] - p[0])
                            for a in range(-18, math.ceil(hit - .5)):                # every cube on this side of it
                                inside[a, b, c] = inside.get((a, b, c), 0) + (1 if area > 0 else -1)
    return {(a // 2, b // 2, c // 2) for (a, b, c), n in inside.items() if n}


def back(cells, b, d):
    """The outermost cube of that row, or none."""
    return min((x[0] for x in cells if x[1] == b and x[2] == d), default=None)


def sleeve(flesh_):
    """The forearm's: tight against the skin, plates over it outside, before and behind, and none towards the body's side."""
    c = Cubes(5)
    skin = {x for x in flesh_ if x[1] >= 1}
    last = max(x[1] for x in skin)
    for a, b, d in skin:
        c.at[a, b, d] = "hide"
    for n, (lo, hi) in enumerate(((1, 5), (5, 9), (9, 13))):
        whole = {(a, d) for a, b, d in skin if lo <= b < hi}
        # The furthest out it lies along each row, so a plate is smooth whatever is under it.
        plate = whole | {(a - 1, d) for a, d in whole} | {(a, d + s) for a, d in whole for s in (-1, 1)}
        lip = plate | {(a - 1, d) for a, d in plate}
        for b in range(lo, min(hi, last)):
            for a, d in lip if b == lo else plate:
                if (a, b, d) not in skin:
                    c.at[a, b, d] = "plate_light" if b == lo else "plate_dark" if b == hi - 1 else "plate"
        out = min(a for a, d in lip)
        mid = round(sum(d for a, d in lip if a == out) / sum(1 for a, d in lip if a == out))
        c.box("bone", (out - 1, out), (lo, lo + 1), (mid - 1, mid + 1))                # a short spine of bone on each
        c.box("bone_dark", (out - 2, out - 1), (lo - 1, lo), (mid - 1, mid + 1))
    zig = (2, 2, 1, 1, 2, 2, 1, 1, 0, 0, 1, 1)
    for n, b in enumerate(range(2, last)):                                             # what runs in it: outside, before and behind
        a = back(c.at, b, zig[n % 12] - 2)
        front = max((x[2] for x in c.at if x[:2] == (zig[n % 12] - 2, b)), default=None)
        if a is not None and "bone" not in c.at[a, b, zig[n % 12] - 2]: c.at[a, b, zig[n % 12] - 2] = "vein_light" if n % 4 == 0 else "vein"
        if front is not None: c.at[zig[n % 12] - 2, b, front] = "vein_light" if n % 4 == 2 else "vein"
        # And behind: that is the side the lens is on, over the shoulder.
        behind = min((x[2] for x in c.at if x[:2] == (-zig[n % 12], b)), default=None)
        if behind is not None: c.at[-zig[n % 12], b, behind] = "vein_light" if n % 4 == 1 else "vein"
    return c


def palm(flesh_):
    """The hand's: the wearer's own shape, thumb and all, plated on its back, a claw at the end of each finger."""
    c = Cubes(6)
    for x in flesh_:
        c.at[x] = "hide"
    end = max(x[1] for x in flesh_)
    row = sorted({x[2] for x in flesh_ if x[1] >= end - 1})                             # the fingers', the thumb left out
    lo, hi = row[0], row[-1]
    root = round(end * .55)
    fingers = [lo + round(n * (hi - lo) / max(n_ - 1, 1)) for n_ in ((4 if hi - lo >= 6 else 3),) for n in range(n_)]
    for b in range(0, end + 1):
        for d in range(lo, hi + 1):
            a = back(flesh_, b, d)
            if a is None:
                continue
            if b < root:
                c.at[a - 1, b, d] = "plate_dark" if d in (lo, hi) else "plate"
            elif d in fingers:
                c.at[a - 1, b, d] = "bone" if b == root else "plate_light" if (b - root) % 3 == 0 else "plate"
            else:
                c.at[a, b, d] = "hide_dark"
    mid = (lo + hi) // 2
    for b in range(1, max(root - 1, 2)):                                                # the eye on its back
        for d in (mid, mid + 1):
            a = back(c.at, b, d)
            c.at[a, b, d] = "vein_light" if b == (root - 1) // 2 + 1 or root < 4 else "vein"
    for n, d in enumerate(fingers):                                                     # and its claws, closing on the palm
        tip = max(x[1] for x in flesh_ if x[2] == d)
        a = [x[0] for x in flesh_ if x[1] == tip and x[2] == d]
        a = (min(a) + max(a)) // 2
        c.box("bone", (a, a + 2), (tip + 1, tip + 2), (d, d + 1))
        c.at[a + 1, tip + 2, d] = "bone"
        if n == 1:                                                                      # it had a ring on already
            for s in (-1, 0, 1):
                x = back(c.at, root + 1, d + s)
                if x is not None: c.at[x, root + 1, d + s] = "gold"
    thumb = [x for x in flesh_ if x[2] > hi]
    if thumb:
        tip, far = max(x[1] for x in thumb), max(x[2] for x in thumb)
        for x in thumb:
            c.at[x] = "plate" if x[1] < tip - 1 else "hide_dark"
        a = [x[0] for x in thumb if x[1] == tip]
        c.box("bone", (min(a), min(a) + 2), (tip + 1, tip + 2), (far - 1, far))
    return c


def hand(fist=False, great=False):
    """The great one, of light."""
    c = Cubes(6)
    c.shell(lambda a, b, d: "plate_dark" if (a + d) % 5 == 0 else "plate", (0, 10), (4.2, 3.6), (4.8, 6.0), (0, .8), 4)
    c.box("hide", (-4, 4), (2, 8), (5, 8))                                         # room for a thumb: a mole's is that far out
    c.box("plate_light", (-5, -3), (1, 3), (-3, 5))
    c.box("vein", (-5, -4), (3, 6), (0, 2))                                        # the eye on its back
    c.box("vein_light", (-5, -4), (4, 5), (0, 2))
    for n, d in enumerate((-6, -3, 1, 4) if great else (-4, -2, 1, 3)):
        long = (3, 4, 4, 3)[n] + (0 if great else -1)
        c.box("bone", (-6, -4), (8, 10), (d, d + 1))                                # knuckles
        o = (n - 1.5) * (.0 if fist else .16) * great
        c.finger("plate" if n % 2 else "hide", (-1.5, 10, d), ((.2, 1, 0, long), (1, .3, 0, 4), (.6, -.8, 0, 4)) if fist else
                 ((-.1, 1, o, long), (.3, 1, o, 3), (.55, .8, o, 4)))
    c.box("gold", (-3, 2), (11, 12), (-2, 0))                                       # it had a ring on already
    c.finger("hide", (0, 5, 7), ((.2, .7, .7, 4), (.6, .8, .1, 3)))
    return c


FACES = [((1, 0, 0), ((1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1))), ((-1, 0, 0), ((0, 0, 1), (0, 1, 1), (0, 1, 0), (0, 0, 0))),
         ((0, 1, 0), ((0, 1, 0), (0, 1, 1), (1, 1, 1), (1, 1, 0))), ((0, -1, 0), ((0, 0, 1), (0, 0, 0), (1, 0, 0), (1, 0, 1))),
         ((0, 0, 1), ((0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1))), ((0, 0, -1), ((1, 0, 0), (0, 0, 0), (0, 1, 0), (1, 1, 0)))]


def write(name, parts, joints=None, extra=None):
    """parts: (cubes, a 4x4 from its cells to the model, which joint). One picture of flat colours for all of them."""
    out = {False: [[], [], [], [], []], True: [[], [], [], [], []]}
    for cubes, place, joint in parts:
        def out_of(p):
            """A cube's corner, a hair out of what it lies on: the wearer's own skin is on the same planes."""
            push = [0, 0, 0]
            for n in range(8):
                o = (n & 1, n >> 1 & 1, n >> 2)
                if tuple(p[i] - o[i] for i in range(3)) in cubes.at:
                    push = [push[i] + (1 if o[i] else -1) for i in range(3)]
            return [p[i] + .2 * (push[i] > 0) - .2 * (push[i] < 0) for i in range(3)] + [1]
        turn = np.linalg.inv(place[:3, :3]).T
        for (a, b, c), colour in cubes.at.items():
            P, N, U, J, I = out[colour in GLOWS]
            n = NAMES.index(colour)
            for way, corners in FACES:
                if (a + way[0], b + way[1], c + way[2]) in cubes.at:
                    continue
                k = len(P)
                for q in corners:
                    P.append((place @ out_of((a + q[0], b + q[1], c + q[2])))[:3])
                    v = turn @ np.array(way, float)
                    N.append(v / np.linalg.norm(v))
                    U.append(((n % 4 + .5) / 4, (n // 4 + .5) / 4))
                    J.append((joint, 0, 0, 0))
                I += [k, k + 1, k + 2, k, k + 2, k + 3]
    data, views, accs = bytearray(), [], []

    def add(rows, fmt, kind, code, target=None, **more):
        flat = np.array(rows).reshape(-1)
        data.extend(bytes(-len(data) % 4))
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(flat) * struct.calcsize(fmt), **({"target": target} if target else {})})
        data.extend(struct.pack(f"<{len(flat)}{fmt}", *flat.tolist()))
        accs.append({"bufferView": len(views) - 1, "componentType": code, "count": len(rows), "type": kind, **more})
        return len(accs) - 1

    prims = []
    for glow, (P, N, U, J, I) in out.items():
        if not P:
            continue
        lo, hi = np.min(P, 0), np.max(P, 0)
        at = {"POSITION": add(P, "f", "VEC3", 5126, 34962, min=lo.tolist(), max=hi.tolist()), "NORMAL": add(N, "f", "VEC3", 5126, 34962),
              "TEXCOORD_0": add(U, "f", "VEC2", 5126, 34962)}
        if joints:
            at["JOINTS_0"] = add(J, "B", "VEC4", 5121, 34962)
            at["WEIGHTS_0"] = add([(1.0, 0, 0, 0)] * len(P), "f", "VEC4", 5126, 34962)
        prims.append({"attributes": at, "indices": add(I, "H" if len(P) < 65536 else "I", "SCALAR", 5123 if len(P) < 65536 else 5125, 34963), "material": int(glow)})
    skin = {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": .9}
    doc = {"asset": {"version": "2.0", "generator": "tools/make_guanto.py"}, "scene": 0, "meshes": [{"name": name, "primitives": prims}],
           "materials": [{"name": "guanto_cubes", "pbrMetallicRoughness": skin},
                         {"name": "guanto_glow", "pbrMetallicRoughness": skin, "emissiveFactor": [1, 1, 1], "emissiveTexture": {"index": 0}}],
           "images": [{"uri": "guanto_cubes.png", "mimeType": "image/png"}], "textures": [{"source": 0, "sampler": 0}],
           "samplers": [{"magFilter": 9728, "minFilter": 9728, "wrapS": 33071, "wrapT": 33071}]}
    if joints:
        nodes, order, bind = joints
        doc["nodes"] = nodes + [{"name": name, "mesh": 0, "skin": 0}]
        doc["skins"] = [{"joints": order, "inverseBindMatrices": add([m.T.reshape(-1) for m in bind], "f", "MAT4", 5126)}]
        doc["scenes"] = [{"nodes": [0, len(nodes)]}]
    else:
        doc["nodes"], doc["scenes"] = [{"name": name, "mesh": 0}], [{"nodes": [0]}]
    doc["buffers"] = [{"byteLength": len(data), "uri": name + ".bin"}]
    doc["bufferViews"], doc["accessors"] = views, accs
    open(f"{MOD}/{name}.bin", "wb").write(data)
    json.dump(doc, open(f"{MOD}/{name}.gltf", "w"), separators=(",", ":"))
    print(name, sum(len(o[0]) for o in out.values()) // 4, "faces", len(data))


def moved(scale, x=0.0, y=0.0, z=0.0, turn=None):
    m = np.eye(4)
    m[:3, :3] = (np.eye(3) if turn is None else np.array(turn, float)) * scale
    m[:3, 3] = x, y, z
    return m


def joints(path, *names):
    """Where those bones of a model are at rest, each a 4x4. The bodies' root is grown (its scale), and so is all that is under it."""
    rig = json.load(open(path))
    node = {n.get("name"): i for i, n in enumerate(rig["nodes"])}
    up = {c: i for i, n in enumerate(rig["nodes"]) for c in n.get("children", [])}

    def world(i):
        n = rig["nodes"][i]
        x, y, z, w = n.get("rotation", (0, 0, 0, 1))
        m = np.eye(4)
        m[:3, :3] = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
        m[:3, :3] *= n.get("scale", (1, 1, 1))
        m[:3, 3] = n.get("translation", (0, 0, 0))
        return world(up[i]) @ m if i in up else m
    return [world(node[n]) for n in names]


def quaternion(m):
    """x y z w of a turn, half a turn included."""
    q = np.array([1 + m[0, 0] - m[1, 1] - m[2, 2], 1 - m[0, 0] + m[1, 1] - m[2, 2], 1 - m[0, 0] - m[1, 1] + m[2, 2], 1 + m[0, 0] + m[1, 1] + m[2, 2]])
    k = int(q.argmax())
    q = np.sqrt(np.maximum(q, 0)) / 2
    off = [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1]]
    if k == 3:
        q[:3] = np.array(off) / 4 / q[3]
    else:
        for i in range(3):
            if i != k: q[i] = (m[i, k] + m[k, i]) / 4 / q[k]
        q[3] = off[k] / 4 / q[k]
    return q.tolist()


def main():
    sheet = Image.new("RGB", (32, 32))
    for n, colour in enumerate(COLOURS.values()):
        sheet.paste(tuple(int(colour[i:i + 2], 16) for i in (0, 2, 4)), (n % 4 * 8, n // 4 * 8, n % 4 * 8 + 8, n // 4 * 8 + 8))
    sheet.save(f"{MOD}/guanto_cubes.png")

    # Worn: two joints, bound where the body's are; and where the arms seen in first person have them ("<piece>_arms").
    fits = {}
    for body in BODIES:
        path = body_path(body)
        fits[body] = sleeve(flesh(path, "forearm_L")), palm(flesh(path, "hand_L"))
        for tail in ("", "_arms"):
            arm, wrist = joints(path + tail + ".gltf", "forearm_L", "hand_L")
            grown = np.linalg.norm(arm[:3, 0])
            nodes = [{"name": "forearm_L", "children": [1], "rotation": quaternion(arm[:3, :3] / grown), "translation": arm[:3, 3].tolist(), "scale": [grown] * 3},
                     {"name": "hand_L", "translation": (np.linalg.inv(arm) @ wrist)[:3, 3].tolist()}]
            bind = [np.linalg.inv(arm), np.linalg.inv(wrist)]
            name = "guanto" + (body and "_" + body) + tail
            write(name, [(fits[body][0], arm @ moved(FIT, *OFF), 0), (fits[body][1], wrist @ moved(FIT, *OFF), 1)], (nodes, [0, 1], bind))
    # By itself, standing on its cuff as it hangs in the air over a stone, or in a fist.
    stood = [[1, 0, 0], [0, 0, 1], [0, -1, 0]]                                      # as a blade is held: its point along -z
    write("guanto_held", [(fits["human"][0], moved(FIT * .85, z=.1, turn=stood), 0), (fits["human"][1], moved(FIT * .85, z=.1 - .21 * .85, turn=stood), 0)])

    # Its picture: seen square on from the back of the hand, a cube to a pixel.
    icon = Image.new("RGBA", (32, 32))
    seen = {}
    for part, off in ((fits["human"][0], 0), (fits["human"][1], round(.21 / FIT))):
        for (x, y, z), c in part.at.items():
            if x < seen.get((z, y + off), (99, ""))[0]: seen[z, y + off] = (x, c)
    wide, tall = [k[0] for k in seen], [k[1] for k in seen]
    for (z, y), (x, c) in seen.items():
        at = (16 - (min(wide) + max(wide) + 1) // 2 + z, 15 + (min(tall) + max(tall) + 1) // 2 - y)
        if 0 <= at[0] < 32 and 0 <= at[1] < 32: icon.putpixel(at, tuple(int(COLOURS[c][i:i + 2], 16) for i in (0, 2, 4)) + (255,))
    os.makedirs(f"{ROOT}/games/cimitero/textures", exist_ok=True)
    icon.save(f"{ROOT}/games/cimitero/textures/cimitero_guanto.png")

    # The hand of light: the same one, great, its fingers ahead.
    ahead = [[1, 0, 0], [0, 0, 1], [0, -1, 0]]
    light = {"plate": "light", "plate_dark": "light_deep", "plate_light": "light_pale", "hide": "light", "hide_dark": "light_deep", "bone": "light_pale",
             "bone_dark": "light_pale", "gold": "gold", "vein": "vein_light", "vein_light": "vein_light"}
    for name, fist in (("mano_aperta", False), ("mano_chiusa", True)):
        h = hand(fist, True)
        cuff = Cubes(7)
        cuff.shell("light", (-7, 0), (2.0, 4.0), (2.2, 4.4))
        h.at.update({k: v for k, v in cuff.at.items() if cuff.rng.random() < (k[1] + 8) / 8})
        h.at = {k: light.get(v, v) for k, v in h.at.items()}
        write(name, [(h, moved(.062, turn=ahead), 0)])


if __name__ == "__main__":
    main()
