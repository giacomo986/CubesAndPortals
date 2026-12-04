# What mods/fire needs, made without Blender:
#
#   python3 tools/make_fire_assets.py
#
#   * fire.gltf: the fire in a cell -- the torch's own flame (mods/torches,
#     tools/make_torch_models.py) grown into tongues of several heights over
#     the floor of the cell, the corner of the cell at the origin like every
#     node model; fire_body.gltf: the same, about its middle at the feet, the
#     size of a body that burns (a creature, a player);
#   * bucket_lava_held.gltf: mods/lakes' bucket of water with lava in it;
#   * its icon in assets/textures, 32x32 like the rest;
#   * ignite.ogg (a strike and a catch) and fire.ogg (a crackle that goes
#     round with no seam, core.sound_loop), synthesised.
import json
import math
import os
import random
import shutil
import struct
import subprocess
import tempfile
import wave

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "mods", "fire")
TEX = os.path.join(ROOT, "assets", "textures")
os.makedirs(OUT, exist_ok=True)


# ------------------------------------------------------------------ glTF


def read_gltf(path):
    with open(path) as f:
        g = json.load(f)
    with open(os.path.join(os.path.dirname(path), g["buffers"][0]["uri"]), "rb") as f:
        data = f.read()
    return g, data


def accessor(g, data, i):
    a = g["accessors"][i]
    v = g["bufferViews"][a["bufferView"]]
    off = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    n = a["count"]
    if a["componentType"] == 5126:   # float VEC3
        flat = struct.unpack_from(f"<{n * 3}f", data, off)
        return [flat[k:k + 3] for k in range(0, n * 3, 3)]
    fmt = "H" if a["componentType"] == 5123 else "I"
    return list(struct.unpack_from(f"<{n}{fmt}", data, off))


def primitive(g, data, mesh, k):
    p = g["meshes"][mesh]["primitives"][k]
    return (accessor(g, data, p["attributes"]["POSITION"]), accessor(g, data, p["attributes"]["NORMAL"]),
            accessor(g, data, p["indices"]), g["materials"][p["material"]])


def write_gltf(name, parts, materials):
    """parts: [(positions, normals, indices, material index)]"""
    blob = bytearray()
    views, accs, prims = [], [], []

    def add(raw, target):
        while len(blob) % 4:
            blob.append(0)
        views.append({"buffer": 0, "byteLength": len(raw), "byteOffset": len(blob), "target": target})
        blob.extend(raw)
        return len(views) - 1

    for pos, nor, idx, mat in parts:
        lo = [min(p[a] for p in pos) for a in range(3)]
        hi = [max(p[a] for p in pos) for a in range(3)]
        vp = add(struct.pack(f"<{len(pos) * 3}f", *[c for p in pos for c in p]), 34962)
        accs.append({"bufferView": vp, "componentType": 5126, "count": len(pos), "type": "VEC3", "min": lo, "max": hi})
        vn = add(struct.pack(f"<{len(nor) * 3}f", *[c for p in nor for c in p]), 34962)
        accs.append({"bufferView": vn, "componentType": 5126, "count": len(nor), "type": "VEC3"})
        vi = add(struct.pack(f"<{len(idx)}H", *idx), 34963)
        accs.append({"bufferView": vi, "componentType": 5123, "count": len(idx), "type": "SCALAR"})
        prims.append({"attributes": {"POSITION": len(accs) - 3, "NORMAL": len(accs) - 2}, "indices": len(accs) - 1,
                      "material": mat})
    g = {
        "asset": {"version": "2.0", "generator": "tools/make_fire_assets.py"},
        "scene": 0, "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": name}],
        "materials": materials,
        "meshes": [{"name": name, "primitives": prims}],
        "accessors": accs, "bufferViews": views,
        "buffers": [{"byteLength": len(blob), "uri": name + ".bin"}],
    }
    with open(os.path.join(OUT, name + ".bin"), "wb") as f:
        f.write(blob)
    with open(os.path.join(OUT, name + ".gltf"), "w") as f:
        json.dump(g, f, separators=(",", ":"))


def mat(name, rgb, glow=False, metal=0.0, rough=0.8):
    m = {"name": name, "pbrMetallicRoughness": {"baseColorFactor": [*rgb, 1.0], "metallicFactor": metal,
                                               "roughnessFactor": rough}}
    if glow:
        m["emissiveFactor"] = list(rgb)
    return m


def norm(v):
    n = math.sqrt(sum(c * c for c in v)) or 1.0
    return tuple(c / n for c in v)


# ------------------------------------------------------------------ the fire

torch, tdata = read_gltf(os.path.join(ROOT, "mods", "torches", "torch.gltf"))
FLAME = primitive(torch, tdata, 0, 3)    # TorchFire
CORE = primitive(torch, tdata, 0, 4)     # TorchCore
# The torch's flame about its own foot: middle of the cell, its bottom.
fx, fz = 0.5, 0.5
fy = min(p[1] for p in FLAME[0])
FH = max(p[1] for p in FLAME[0]) - fy
FW = max(p[0] for p in FLAME[0]) - min(p[0] for p in FLAME[0])


def tongues(spots):
    """spots: (x, z, height, width, turn) -> the flame and core parts, merged"""
    out = []
    for src in (FLAME, CORE):
        pos, nor, idx = [], [], []
        for x, z, h, w, turn in spots:
            sy, sxz = h / FH, w / FW
            c, s = math.cos(turn), math.sin(turn)
            base = len(pos)
            for p, n in zip(src[0], src[1]):
                lx, ly, lz = (p[0] - fx) * sxz, (p[1] - fy) * sy, (p[2] - fz) * sxz
                pos.append((x + lx * c - lz * s, ly, z + lx * s + lz * c))
                nx, ny, nz = norm((n[0] / sxz, n[1] / sy, n[2] / sxz))
                nor.append((nx * c - nz * s, ny, nx * s + nz * c))
            idx += [base + i for i in src[2]]
        out.append((pos, nor, idx))
    return out


FIRE_MATS = [mat("Fire", (1.0, 0.45, 0.08), glow=True), mat("FireCore", (1.0, 0.85, 0.35), glow=True)]
rng = random.Random(7)
cell = [(0.5, 0.5, 0.95, 0.42, 0.0)]
for k in range(7):
    a = k / 7 * 2 * math.pi + rng.uniform(-0.3, 0.3)
    r = rng.uniform(0.22, 0.3)
    cell.append((0.5 + r * math.cos(a), 0.5 + r * math.sin(a), rng.uniform(0.45, 0.75), rng.uniform(0.22, 0.3),
                 rng.uniform(0, math.pi)))
(fp, fn, fi), (cp, cn, ci) = tongues(cell)
write_gltf("fire", [(fp, fn, fi, 0), (cp, cn, ci, 1)], FIRE_MATS)

# Round the outside of a body (a creature is about 0.6 wide and 1.9 tall), so
# the flames are seen and not hidden inside it, and over its head.
body = [(0.0, 0.0, 2.2, 0.5, 0.0)]
for k in range(8):
    a = k / 8 * 2 * math.pi
    body.append((0.42 * math.cos(a), 0.42 * math.sin(a), rng.uniform(1.3, 1.9), 0.38, a))
(fp, fn, fi), (cp, cn, ci) = tongues(body)
write_gltf("fire_body", [(fp, fn, fi, 0), (cp, cn, ci, 1)], FIRE_MATS)


# ------------------------------------------------------------------ flint and steel


def box(lo, hi):
    """a box's 24 vertices, normals and 36 indices"""
    pos, nor, idx = [], [], []
    for axis in range(3):
        for side in (0, 1):
            n = [0.0, 0.0, 0.0]
            n[axis] = 1.0 if side else -1.0
            u, v = (axis + 1) % 3, (axis + 2) % 3
            corners = []
            for a, b in ((0, 0), (1, 0), (1, 1), (0, 1)):
                p = [0.0, 0.0, 0.0]
                p[axis] = hi[axis] if side else lo[axis]
                p[u] = hi[u] if a else lo[u]
                p[v] = hi[v] if b else lo[v]
                corners.append(tuple(p))
            base = len(pos)
            pos += corners
            nor += [tuple(n)] * 4
            idx += [base, base + 1, base + 2, base, base + 2, base + 3] if side else \
                   [base, base + 2, base + 1, base, base + 3, base + 2]
    return pos, nor, idx


def merge(boxes):
    pos, nor, idx = [], [], []
    for p, n, i in boxes:
        base = len(pos)
        pos += p
        nor += n
        idx += [base + k for k in i]
    return pos, nor, idx


# ------------------------------------------------------------------ the bucket of lava

src = os.path.join(ROOT, "mods", "lakes", "bucket_water_held.gltf")
with open(src) as f:
    g = json.load(f)
for m in g["materials"]:
    if m.get("name") == "Water":
        m["name"] = "Lava"
        m["pbrMetallicRoughness"]["baseColorFactor"] = [1.0, 0.42, 0.08, 1.0]
        m["emissiveFactor"] = [1.0, 0.42, 0.08]
shutil.copyfile(os.path.join(os.path.dirname(src), g["buffers"][0]["uri"]), os.path.join(OUT, "bucket_lava_held.bin"))
g["buffers"][0]["uri"] = "bucket_lava_held.bin"
g["nodes"][0]["name"] = "fire_bucket_lava_held"
with open(os.path.join(OUT, "bucket_lava_held.gltf"), "w") as f:
    json.dump(g, f, separators=(",", ":"))


# ------------------------------------------------------------------ icons

from PIL import Image, ImageDraw   # noqa: E402

water = Image.open(os.path.join(TEX, "lakes_bucket_water.png")).convert("RGBA")
lava = water.copy()
px = lava.load()
for y in range(lava.height):
    for x in range(lava.width):
        r, g_, b, a = px[x, y]
        if a and b > r + 60:   # the water's blues
            px[x, y] = (240, 110 + (x * 7 + y * 3) % 40, 30, a)
lava.save(os.path.join(TEX, "fire_bucket_lava.png"))



# ------------------------------------------------------------------ sounds

RATE = 44100


def to_ogg(samples, name):
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "s.wav")
        with wave.open(wav, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32000)) for s in samples))
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "4",
                        os.path.join(OUT, name + ".ogg")], check=True)


rng = random.Random(11)
# The strike: a scrape of bright noise, then the catch, a soft low whoosh.
n = int(RATE * 0.7)
out, lp = [], 0.0
for i in range(n):
    t_ = i / RATE
    hiss = rng.uniform(-1, 1)
    scrape = hiss * math.exp(-t_ * 40) * 0.8
    lp += (hiss - lp) * 0.04
    whoosh = lp * 3.0 * (min(1.0, max(0.0, (t_ - 0.08) * 8)) * math.exp(-max(0.0, t_ - 0.2) * 5))
    out.append(scrape + whoosh)
to_ogg(out, "ignite")

# The crackle: a low roar and pops at random, four seconds that go round.
n = int(RATE * 4.0)
out = [0.0] * n
lp = 0.0
for i in range(n):
    lp += (rng.uniform(-1, 1) - lp) * 0.02
    out[i] = lp * 1.6
for _ in range(70):
    at = rng.randrange(n)
    amp = rng.uniform(0.2, 0.7)
    for k in range(int(RATE * 0.012)):
        out[(at + k) % n] += rng.uniform(-1, 1) * amp * math.exp(-k / (RATE * 0.002))
to_ogg(out, "fire")
print("fire assets made")
