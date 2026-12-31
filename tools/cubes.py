"""Models made of small cubes, from a lattice of what each cube is made of: what make_morsalto.py (the ship) and
make_lanterna.py (the monster) write theirs with. The faces side by side in one plane are made one, and painted in a
picture as what they are: boards have a grain and a seam between one and the next, cloth a weave, metal an edge that
shines; darker where cubes crowd round. The material asks the game for its pixels (tools/../src/core/media/gltf.h): crisp
from near, smooth from far.

In here the axes are: 0 ahead, 1 to the right, 2 up. In the model the bow is to -z and the right to +x."""
import json
import math
import os

import numpy as np
from PIL import Image

MOST = 16383                                  # faces: the game draws no model with more than 65535 corners
FILE = 1000 * 1000                            # and serves no file over a megabyte
NOI = np.random.default_rng(3).random((64, 64, 64))
FINE = np.random.default_rng(8).random((256, 256))


def noise(i, j, k):
    return NOI[np.mod(i, 64), np.mod(j, 64), np.mod(k, 64)]


def quads(g, glows, bones=None, about=None, most=60):
    """The faces that show, side by side in one plane made one: axis, way, at, a, b, w, d, glowing, bone, colours, shades.
    `about`: all there is, to be shaded by. Places are in the lattice given."""
    pad = 2
    hit = np.argwhere(g > 0)
    lo, hi = hit.min(0), hit.max(0) + 1
    s = tuple(slice(a, b) for a, b in zip(lo, hi))
    bones = np.zeros(g.shape, np.uint8) if bones is None else bones
    about = g if about is None else about
    g, bones, about = (np.pad(v[s], pad) for v in (g, bones, about))
    air = (about == 0) & (g == 0)
    out = []
    for axis in range(3):
        u, v = (axis + 1) % 3, (axis + 2) % 3
        for way in (1, -1):
            near, near_b = np.roll(g, -way, axis), np.roll(bones, -way, axis)
            open_ = (g > 0) & ((near == 0) | (near_b != bones))                   # what moves leaves a hole: its neighbour has a face there
            ahead = ~np.roll(air, -way, axis)
            crowd = np.zeros(g.shape, np.float32)
            for du in (-1, 0, 1):
                for dv in (-1, 0, 1):
                    crowd += np.roll(np.roll(ahead, du, u), dv, v)
            crowd += np.roll(ahead, -way, axis) + np.roll(ahead, -2 * way, axis)
            shade = 1 - .5 * np.minimum(crowd / 8, 1)
            for at in np.unique(np.nonzero(open_)[axis]):
                mask, cols, sh, bs = (np.take(t, at, axis) for t in (open_, g, shade, bones))
                if axis == 1:
                    mask, cols, sh, bs = mask.T.copy(), cols.T, sh.T, bs.T
                kind = np.isin(cols, glows) * 1 + bs.astype(int) * 2
                for a, b in np.argwhere(mask):
                    if not mask[a, b]:
                        continue
                    k = kind[a, b]
                    d = 1
                    while d < most and mask[a, b + d] and kind[a, b + d] == k:
                        d += 1
                    w = 1
                    while w < most and mask[a + w, b:b + d].all() and (kind[a + w, b:b + d] == k).all():
                        w += 1
                    out.append((axis, way, at - pad + lo[axis], a - pad + lo[u], b - pad + lo[v], w, d, bool(k & 1), int(k >> 1), cols[a:a + w, b:b + d].copy(), sh[a:a + w, b:b + d].copy()))
                    mask[a:a + w, b:b + d] = False
    return out


# What a thing is made of. Of boards: which way they go (0 ahead, 2 up) and how many cubes wide each is, or 0 for one piece.
def boards(along=0, wide=0): return ("wood", along, wide)
CLOTH, METAL, BONE, ROUGH, PLAIN, BRICK = ("cloth",), ("metal",), ("bone",), ("rough",), ("plain",), ("brick",)
LONG = 24                                     # a board, in cubes, from the end of one to the next


def larger(v, n):
    """Each cube's value over its n by n pixels, run into its neighbours'."""
    def along(size):
        t = (np.arange(size * n) + .5) / n - .5
        i = np.clip(np.floor(t).astype(int), 0, size - 1)
        return i, np.minimum(i + 1, size - 1), np.clip(t - i, 0, 1)
    i0, i1, f = along(v.shape[0])
    j0, j1, h = along(v.shape[1])
    f, h = f[:, None], h[None]
    return (v[i0][:, j0] * (1 - f) + v[i1][:, j0] * f) * (1 - h) + (v[i0][:, j1] * (1 - f) + v[i1][:, j1] * f) * h


def paint(q, px, rgb, kinds):
    """One face's picture: w * px by d * px by 3."""
    axis, _, at, a, b, w, d, lit, _, cols, sh = q
    c = np.repeat(np.repeat(cols, px, 0), px, 1)
    out = rgb[c].astype(np.float32)
    if lit:
        return out
    U, V = np.meshgrid(np.arange(a * px, (a + w) * px), np.arange(b * px, (b + d) * px), indexing="ij")
    axes = ((axis + 1) % 3, (axis + 2) % 3)
    k = np.ones(c.shape, np.float32)
    speck = FINE[(U + at * 5) % 256, (V + axis * 61 + at * 3) % 256]
    for m in np.unique(cols):
        kind = kinds[m]
        here = c == m
        if kind[0] == "wood":
            _, along, wide = kind
            if along == axis:                                                     # the end of the board
                v = .86 + .16 * speck
            else:
                if along not in axes:
                    along = 1
                flip = axes[0] == along
                L, X = (U, V) if flip else (V, U)
                over = axes[1] if flip else axes[0]
                line = noise(X, at if over != 2 else 3, 21)
                v = 1 + .17 * (noise(X, (L + (line * 90).astype(int)) // (5 * px), 22) - .5) + .13 * (noise(X, L // 2 + (line * 40).astype(int), 23) - .5) + .05 * (speck - .5)
                v = np.where(line > .84, v * .87, v)
                if wide:
                    in_it, board = X % (wide * px), X // (wide * px)
                    on = (L + (noise(board, 5, 41) * LONG * px).astype(int)) % (LONG * px)
                    v = v * (.92 + .16 * noise(board, (L + (noise(board, 5, 41) * LONG * px).astype(int)) // (LONG * px), 42))
                    v = np.where((in_it == 0) | (on == 0), v * .62, np.where(in_it == 1, v * 1.07, v))
                    if wide > 1:                                                  # nailed at both ends
                        v = np.where(((on == px) | (on == LONG * px - px)) & ((in_it == px) | (in_it == wide * px - px)), v * .5, v)
        elif kind[0] == "cloth":
            v = 1 + .045 * (((U + V) % 2) - .5) + .10 * (noise(U // (3 * px), V // (3 * px), at) - .5) + .05 * (speck - .5)
        elif kind[0] == "metal":
            v = .97 + .12 * (speck - .5) + np.where((U % px == 0) | (V % px == px - 1), .09, 0) - np.where((U % px == px - 1) | (V % px == 0), .09, 0)
        elif kind[0] == "bone":
            L, X = (V, U) if axes[1] == 2 else (U, V)
            line = noise(X, at, 31)
            v = 1 + .13 * (noise(X, (L + (line * 60).astype(int)) // (3 * px), 32) - .5) + .06 * (speck - .5)
            v = np.where(line > .88, v * .8, v)
        elif kind[0] == "brick":
            L, X = (U, V) if axes[1] == 2 else (V, U) if axes[0] == 2 else (U, V)
            row = X // (2 * px)
            along = L + row % 2 * 2 * px
            v = (.9 + .2 * noise(row, along // (4 * px), 51)) * (1 + .1 * (speck - .5))
            v = np.where((X % (2 * px) == 0) | (along % (4 * px) == 0), v * .74, v)
        elif kind[0] == "rough":
            v = 1 + .22 * (speck - .5) + .16 * (noise(U // 2, V // 2, at) - .5)
        else:
            v = 1 + .06 * (speck - .5)
        k = np.where(here, v, k)
    return out * (k * larger(sh.astype(np.float32), px))[..., None]


def model(v):
    """a, r, z as the model has them: its right, up, astern."""
    return (v[1], v[2], -v[0])


def turned(along, angle):
    n = math.sqrt(sum(v * v for v in along))
    return [v / n * math.sin(angle / 2) for v in along] + [math.cos(angle / 2)]


SPIN, WIND, KICK = 4 / 3, 6.0, 1.1                                                # how long each clip lasts


def write(folder, stem, qs, origin, h, rgb, kinds, px=2, moving=(), generator="cubes.py", colours=256):
    """`origin`: where the lattice's corner is, from what the model turns about. `moving`: a bone each (at, along, turns, slides)."""
    assert len(qs) <= MOST, (stem, len(qs))
    area = sum((q[5] * px + 5) * (q[6] * px + 5) for q in qs)
    size = 2048 if area > 3e6 else 1024 if area > 4e5 else 512
    order = sorted(range(len(qs)), key=lambda n: (-qs[n][6], -qs[n][5]))
    places, x, y, tall = {}, 0, 0, 0

    def room(n): return (n * px + 2 + 3) // 4 * 4                                 # in fours: its smaller copies keep each face to itself
    for n in order:
        w, d = room(qs[n][5]), room(qs[n][6])
        if x + w > size:
            x, y, tall = 0, y + tall, 0
        places[n] = (x, y)
        x, tall = x + w, max(tall, d)
    im = np.zeros((y + tall, size, 3), np.uint8)
    for n, (at_x, at_y) in places.items():
        q = qs[n]
        w, d = room(q[5]), room(q[6])
        big = np.clip(paint(q, px, rgb, kinds), 0, 255).astype(np.uint8)
        big = np.pad(big, ((1, w - q[5] * px - 1), (1, d - q[6] * px - 1), (0, 0)), mode="edge")
        im[at_y:at_y + d, at_x:at_x + w] = big.transpose(1, 0, 2)
    Image.fromarray(im).quantize(colours, dither=0).save(os.path.join(folder, stem + ".png"), optimize=True)
    height, width = im.shape[:2]
    bins, views, accessors = [bytearray()], [], []

    def new(raw, kind, typ, count, stride=0, **more):
        if len(bins[-1]) + len(raw) + 4 > FILE:
            bins.append(bytearray())
        data = bins[-1]
        data.extend(bytes(-len(data) % 4))
        views.append({"buffer": len(bins) - 1, "byteOffset": len(data), "byteLength": len(raw), **({"byteStride": stride} if stride else {})})
        data.extend(raw)
        more.update({"normalized": True} if stride else {})
        accessors.append({"bufferView": len(views) - 1, "componentType": kind, "type": typ, "count": count, **more})
        return len(accessors) - 1

    def floats(v, typ, **more):
        v = np.array(v, np.float32)
        return new(v.tobytes(), 5126, typ, len(v), **more)
    prims, materials = [], []
    for lit in (False, True):
        some = [n for n, q in enumerate(qs) if q[7] == lit]
        for part in range(0, len(some), 12000):
            pos, nrm, uv, idx, joint = [], [], [], [], []
            for n in some[part:part + 12000]:
                axis, way, at, a, b, w, d, _, bone, _, _ = qs[n]
                at_x, at_y = places[n]
                first = len(pos)
                corners = [((a, b), (0, 0)), ((a + w, b), (w, 0)), ((a + w, b + d), (w, d)), ((a, b + d), (0, d))]
                for (p, q), (s, t) in corners if way < 0 else corners[::-1]:      # r is to the right: the other hand from a, left, z
                    c, e = [0, 0, 0], [0, 0, 0]
                    c[axis], c[(axis + 1) % 3], c[(axis + 2) % 3] = at + (way > 0), p, q
                    e[axis] = way
                    pos.append(model(np.asarray(origin) + np.array(c) * h))
                    nrm.append(model(e))
                    uv.append(((at_x + 1 + s * px) / width, (at_y + 1 + t * px) / height))
                    joint.append((bone, 0, 0, 0))
                idx += [first, first + 1, first + 2, first, first + 2, first + 3]
            v = np.array(pos, np.float32)
            att = {"POSITION": floats(pos, "VEC3", min=v.min(0).tolist(), max=v.max(0).tolist()), "NORMAL": new((np.pad(np.array(nrm), ((0, 0), (0, 1))) * 127).astype(np.int8).tobytes(), 5120, "VEC3", len(pos), stride=4),
                   "TEXCOORD_0": new(np.round(np.array(uv) * 65535).astype(np.uint16).tobytes(), 5123, "VEC2", len(pos), normalized=True)}
            if moving:
                att["JOINTS_0"] = new(np.array(joint, np.uint8).tobytes(), 5121, "VEC4", len(pos))
                att["WEIGHTS_0"] = new(np.array([(255, 0, 0, 0)] * len(pos), np.uint8).tobytes(), 5121, "VEC4", len(pos), normalized=True)
            prims.append({"attributes": att, "indices": new(np.array(idx, np.uint16).tobytes(), 5123, "SCALAR", len(idx)), "material": len(materials)})
        if some:
            materials.append({"name": stem + ("_glow" if lit else "_cubes"), "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": .9},
                              **({"emissiveFactor": [1, 1, 1], "emissiveTexture": {"index": 0}} if lit else {})})
    doc = {"asset": {"version": "2.0", "generator": generator}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": stem, "mesh": 0}],
           "meshes": [{"primitives": prims}], "materials": materials, "textures": [{"source": 0, "sampler": 0}], "images": [{"uri": stem + ".png"}],
           "samplers": [{"magFilter": 9728, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}]}
    if moving:
        # A joint each, at the place it turns about; one clip, "idle", and for what slides another, "fire".
        doc["nodes"] = [{"name": stem, "mesh": 0, "skin": 0}, {"name": "root"}]
        doc["scenes"] = [{"nodes": [0, 1]}]
        rest = [np.eye(4).T.ravel()]
        clips = {"idle": ([], []), "fire": ([], [])}

        def channel(clip, times, values, path, typ, node):
            samplers, channels = clips[clip]
            t = floats(times, "SCALAR", min=[float(min(times))], max=[float(max(times))])
            samplers.append({"input": t, "output": floats(values, typ), "interpolation": "LINEAR"})
            channels.append({"sampler": len(samplers) - 1, "target": {"node": node, "path": path}})
        for n, (at, along, turns, slides) in enumerate(moving):
            node = n + 2
            here = model(at)
            doc["nodes"].append({"name": f"b{n + 1}", "translation": list(map(float, here))})
            back = np.eye(4)
            back[:3, 3] = -np.array(here)
            rest.append(back.T.ravel())
            way = model(along)
            if turns and turns[0] == "spin":
                channel("idle", [SPIN * k / 12 for k in range(13)], [turned(way, turns[1] * k / 12 * math.tau) for k in range(13)], "rotation", "VEC4", node)
            elif turns:
                angles = [math.radians(turns[0]) * (math.sin(k / 24 * math.tau + turns[1]) + .35 * math.sin(2 * (k / 24 * math.tau + turns[1]) + 1)) for k in range(25)]
                channel("idle", [WIND * k / 24 for k in range(25)], [turned(way, o) for o in angles], "rotation", "VEC4", node)
            if slides:
                channel("fire", [0, .05, .25, KICK], [[c + slides * k * w for c, w in zip(here, way)] for k in (0, 1, .85, 0)], "translation", "VEC3", node)
                channel("idle", [0, 1], [list(here)] * 2, "translation", "VEC3", node)
        doc["nodes"][1]["children"] = list(range(2, len(moving) + 2))
        doc["skins"] = [{"joints": list(range(1, len(moving) + 2)), "skeleton": 1, "inverseBindMatrices": floats(rest, "MAT4")}]
        doc["animations"] = [{"name": n, "samplers": s, "channels": c} for n, (s, c) in clips.items() if c]
    names = [stem + ("" if n == 0 else f"_{n + 1}") + ".bin" for n in range(len(bins))]
    for name, data in zip(names, bins):
        open(os.path.join(folder, name), "wb").write(data)
    doc.update(buffers=[{"uri": n, "byteLength": len(d)} for n, d in zip(names, bins)], bufferViews=views, accessors=accessors)
    json.dump(doc, open(os.path.join(folder, stem + ".gltf"), "w"), separators=(",", ":"))
    picture = os.path.getsize(os.path.join(folder, stem + ".png"))
    print(stem, len(qs), "faces", im.shape, [len(b) for b in bins], picture, flush=True)
    assert picture < 1 << 20, (stem, picture)


def look(g, rgb, axis, way=1, h=1, shade=True):
    """What one sees of a lattice from far along `axis`: to look at a shape without the game."""
    v = g if way > 0 else np.flip(g, axis)
    full = v > 0
    first = np.argmax(full, axis)
    m = np.take_along_axis(v, np.expand_dims(first, axis), axis).squeeze(axis)
    im = rgb[m].astype(float)
    if shade:
        depth = first.astype(float)
        gx, gy = np.gradient(np.where(m > 0, depth, depth.max()))
        im *= np.clip(1.05 - .12 * gx + .05 * gy, .35, 1.35)[..., None] * np.clip(1.1 - depth / v.shape[axis] * .7, .3, 1.2)[..., None]
    im[m == 0] = (20, 34, 40)
    return np.clip(im, 0, 255).astype(np.uint8)[:, ::-1].transpose(1, 0, 2)
