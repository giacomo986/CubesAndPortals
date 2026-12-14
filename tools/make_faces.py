# The faces a player's body pulls: "<body>_eyes_<look>.gltf" and "<body>_mouth_<look>.gltf",
# each worn over the head for as long as the look lasts (draw_face, src/client/main.cpp).
# The body keeps the face it is made with; a look paints over it, a hair's breadth out.
#
#   python3 tools/make_faces.py [--picture OUT.png] [the add-ons' folder: its fox and lizard, too]
#
# Pure Python, after make_species.py: the head is read back from the body's own file, as cubes.
# A look is drawn as text: rows from the top, one letter a cube, from the middle of the face
# (x = 0) out, and mirrored. A capital B is a brow: a cube standing out.
import base64
import json
import math
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from species_cubes import COLOURS, CUBE   # noqa: E402

GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mods", "robot")
OUT = 0.0015      # metres a look stands off the head

# ---- The human and the woman: from height 83 down; the mouths from 73.
HUMAN = {
    "shut": (79, ["..", "..", "..", "..llll"]),
    "hurt": (81, [".....BB", "...BB", ".BB", "....ll", "..ll", "....ll"]),
    "scared": (83, [".BBB", "....BB", "..llll", "..wwww", "..wwww", "..weew", "..weew", "..wwww"]),
    "sad": (82, [".BB", "..BBB", "....BB", "......", "...ll", "..wwll", "..weew", "..wiiw"]),
    "angry": (81, [".....BB", "...BBB", ".BBB", "..lll", "..weel", "..weew", "..llll"]),
    "happy": (83, ["..BBBB", ".BB..BB", "......", "......", "......", "...ll", "..l..l"]),
}
HUMAN_MOUTHS = {
    "open": (71, ["mm", "dd", "dd", "mm"]),
    "hurt": (71, ["mmm", "ttt", "mmm"]),
    "sad": (71, ["mm", "..m"]),
    "angry": (70, ["mmm"]),
    "happy": (72, ["...m", "ttt", "mm"]),
}
# Pale brows, and eyes that open: two pinpricks in black fur say nothing by themselves.
MOLE = {
    "shut": (76, ["....ppp"]),
    "hurt": (79, [".....BB", "......p", ".....p", "....p", ".....p", "......p"]),
    "scared": (82, ["...BBB", "......B", "......", "....ggg", "....geg", "....geg", "....ggg"]),
    "sad": (81, ["..BB", "....BB", "......B", "......", "....geg", "....geg"]),
    "angry": (81, ["......B", "....BB", "..BB", "......g", "....geg", "....geg"]),
    "happy": (82, ["...BBB", "......B", "......", "......", "......", ".....p", "....p.p"]),
}
FROG = {
    "shut": (78, [".....", ".....eeee"]),
    "hurt": (80, [".......e", "......e", ".....e", "......e", ".......e"]),
    "scared": (80, ["......gg", ".....gggg", ".....geeg", ".....gggg", "......gg"]),
    "sad": (80, ["......o", ".....oo", ".....oeeo", ".....oeeo", "......oo"]),
    "angry": (80, ["", ".......oo", "......eeo", ".....oeeo", "......oo"]),
    "happy": (80, ["", "......ee", ".....e..e"]),
}
FOX = {
    "shut": (76, ["....", "...eeee"]),
    "hurt": (78, ["......e", ".....e", "....e", ".....e", "......e"]),
    "scared": (81, ["...bbb", "......b", "....sss", "...saaas", "...saeas", "...saaas", "....sss"]),
    "sad": (82, ["...bb", ".....bb", ".......b", "......", "....ss", "...aeess", "...aeea", "....aa"]),
    "angry": (81, ["......bb", "....bb", "...ss", "...ssss", "....eeas", "....eea"]),
    "happy": (82, ["....bbb", "...b...b", "......", "......", "......", "....ee", "...e..e"]),
}
# The lizard's head is of cubes of 4 cm, drawn over in cubes of 2: eyes two across.
LIZARD = {
    "shut": (79, ["", "", "....ee"]),
    "hurt": (79, [".....e", "....e", ".....e"]),
    "scared": (80, ["", "...ggg", "...gee", "...gee", "...ggg"]),
    "sad": (82, ["..BB", "...BB", ".....B", "....ss", "....ee", "....ee"]),
    "angry": (82, [".....B", "...BB", "..BB", "....se", "....ee", ""]),
    "happy": (80, ["", "", "....ee", "...e.."]),
}
# Who: the file, the eyes' colours painted over and with what, the looks, the letters, the pupil's
# colours and what is left where it was (None: it moves over the skin), and how the mouth is done.
WHO = {
    "human": dict(eyes={"white", "iris", "eye", "glint", "tint_3_dark"}, box=(74, 83), skin="skin", looks=HUMAN,
                  letters={"l": "tint_3_dark", "B": "tint_3_dark", "w": "white", "i": "iris", "e": "eye"},
                  pupil={"iris", "eye", "glint"}, ball={"white", "iris", "eye", "glint"}, rest="white", lips={"lip"},
                  mouths=HUMAN_MOUTHS, mouth={"m": "lip", "d": "mouth", "t": "white"}),
    "mole": dict(eyes={"eye"}, box=(74, 80), skin="fur_light", looks=MOLE,
                 letters={"B": "button", "e": "eye", "g": "glint", "p": "pink"},
                 pupil={"eye"}, ball={"eye"}, rest=None),
    "frog": dict(eyes={"gold", "gold_dark", "eye", "glint"}, box=(76, 81), skin="tint_1", looks=FROG,
                 letters={"e": "eye", "o": "gold", "g": "gold"},
                 pupil={"eye", "glint"}, ball={"gold", "gold_dark", "eye", "glint"}, rest="gold"),
    "fox": dict(eyes={"amber", "eye", "glint", "sock", "tint_2"}, box=(75, 82), skin="tint_1", looks=FOX,
                letters={"b": "tint_2", "e": "eye", "a": "amber", "s": "sock"},
                pupil={"eye", "glint"}, ball={"amber", "eye", "glint"}, rest="amber"),
    "lizard": dict(eyes={"Eye_Dark"}, box=(75, 81), skin="tint_1", looks=LIZARD,
                   letters={"B": "Spot", "e": "Eye_Dark", "g": "tint_2", "s": "tint_1"},
                   pupil=set(), ball={"Eye_Dark"}, rest=None),
}
WHO["woman"] = {**WHO["human"], "lips": {"rose"}, "mouth": {"m": "rose", "d": "mouth", "t": "white"}}


def head_of(path):
    """The head in a body's file as cubes of 2 cm, {(x, y, z): colour}, those that show; and the
    colours of its materials. x to its right, y ahead, z up, as in species_cubes.py."""
    with open(path) as f:
        g = json.load(f)
    blobs = []
    for b in g["buffers"]:
        with open(os.path.join(os.path.dirname(path), b["uri"]), "rb") as f:
            blobs.append(f.read())

    def read(n):
        a = g["accessors"][n]
        v = g["bufferViews"][a["bufferView"]]
        fmt = "<%d%s" % ({"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]], {5126: "f", 5123: "H", 5121: "B", 5125: "I"}[a["componentType"]])
        at, step = v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride") or struct.calcsize(fmt)
        return [struct.unpack_from(fmt, blobs[v["buffer"]], at + n * step) for n in range(a["count"])]

    joint = [g["nodes"][j]["name"] for j in g["skins"][0]["joints"]].index("head")
    cubes, ahead, colours = {}, set(), {}
    for p in next(m for m in g["meshes"] if m["primitives"][0]["attributes"].get("JOINTS_0") is not None)["primitives"]:
        name = g["materials"][p["material"]]["name"]
        colours[name] = g["materials"][p["material"]]["pbrMetallicRoughness"].get("baseColorFactor", [1, 1, 1, 1])
        at, who, much = (read(p["attributes"][k]) for k in ("POSITION", "JOINTS_0", "WEIGHTS_0"))
        index = [i[0] for i in read(p["indices"])]
        for t in range(0, len(index), 3):
            three = index[t:t + 3]
            if who[three[0]][max(range(4), key=lambda n: much[three[0]][n])] != joint:
                continue
            a, b, c = ([at[i][0] / CUBE, -at[i][2] / CUBE, at[i][1] / CUBE] for i in three)
            u, v = [q - r for q, r in zip(b, a)], [q - r for q, r in zip(c, a)]
            n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]
            axis = max(range(3), key=lambda d: abs(n[d]))
            s, w = (axis + 1) % 3, (axis + 2) % 3
            layer = round(a[axis]) - (n[axis] > 0)
            area = n[axis]
            for i in range(math.floor(min(a[s], b[s], c[s]) + 0.01), math.ceil(max(a[s], b[s], c[s]) - 0.01)):
                for j in range(math.floor(min(a[w], b[w], c[w]) + 0.01), math.ceil(max(a[w], b[w], c[w]) - 0.01)):
                    q = (i + 0.5, j + 0.5)
                    turns = [((l[s] - k[s]) * (q[1] - k[w]) - (l[w] - k[w]) * (q[0] - k[s])) / area for k, l in ((a, b), (b, c), (c, a))]
                    if min(turns) < -1e-4:
                        continue
                    cell = [0, 0, 0]
                    cell[axis], cell[s], cell[w] = layer, i, j
                    cell = tuple(cell)
                    front = axis == 1 and n[1] > 0
                    if cell not in cubes or front and cell not in ahead:
                        cubes[cell] = name
                    if front:
                        ahead.add(cell)
    return cubes, colours


def put(quads, colour, cube, all_cubes):
    """A cube's sides that show, `OUT` off it; joined to the cubes beside it."""
    for axis in range(3):
        for way in (1, -1):
            n = list(cube)
            n[axis] += way
            if tuple(n) in all_cubes:
                continue
            ends = []
            for d in range(3):
                side = [cube[d] * CUBE, (cube[d] + 1) * CUBE]
                for e, step in ((0, -1), (1, 1)):
                    m = list(cube)
                    m[d] += step
                    if tuple(m) not in all_cubes:
                        side[e] += step * OUT
                ends.append(side)
            s, w = (axis + 1) % 3, (axis + 2) % 3
            corners = []
            for p, q in ((0, 0), (1, 0), (1, 1), (0, 1)):
                c = [0, 0, 0]
                c[axis], c[s], c[w] = ends[axis][way > 0], ends[s][p], ends[w][q]
                corners.append(tuple(c))
            quads.setdefault(colour, []).append(corners if way > 0 else corners[::-1])


def looks_of(who, head):
    """{"eyes_<look>" or "mouth_<look>": {cube: colour}} of one who is not the robot."""
    kit = WHO[who]
    front = {}
    for (x, y, z) in head:
        if y > front.get((x, z), -99):
            front[x, z] = y
    low, high = kit["box"]
    cell = lambda x, z: (x, front[x, z], z)     # noqa: E731
    had = {cell(x, z): head[cell(x, z)] for x, z in front
           if low <= z < high and front[x, z] > 0 and abs(x + 0.5) < 9 and head[cell(x, z)] in kit["eyes"]}
    if who == "fox":        # the pale brow and the rim, not the muzzle's and the ears' own
        had = {c: v for c, v in had.items() if 3 <= (c[0] if c[0] >= 0 else -1 - c[0]) <= 7 and (v != "tint_2" or c[2] >= 80)}
    if who in ("human", "woman"):   # nor hair
        had = {c: v for c, v in had.items() if v != "tint_3_dark" or (c[0] if c[0] >= 0 else -1 - c[0]) <= 6}
    if who == "lizard":     # its eyes go round to the sides of the head
        had.update({c: v for c, v in head.items() if v == "Eye_Dark"})
    stood = {c for c in had if who in ("human", "woman") and c[2] >= 79}

    def drawn(top, rows, letters, out):
        for n, row in enumerate(rows):
            for i, letter in enumerate(row):
                for x in (i, -1 - i):
                    z = top - n
                    if letter == "." or (x, z) not in front:
                        continue
                    c = cell(x, z)
                    if letter == "B" and c not in stood:
                        c = (x, c[1] + 1, z)
                    out[c] = letters[letter]

    made = {}
    for look, (top, rows) in kit["looks"].items():
        out = {c: kit["skin"] for c in had}
        if look == "shut":      # the brows stay
            out = {c: v for c, v in out.items() if c not in stood and had[c] != "tint_2"}
        drawn(top, rows, kit["letters"], out)
        made["eyes_" + look] = out
    if kit["pupil"]:
        for look, way in (("left", -1), ("right", 1)):
            ball = {c for c, v in had.items() if v in kit["ball"]}
            out = {c: kit["rest"] or kit["skin"] for c in ball}
            for c, v in had.items():
                to = (c[0] + way, c[2])
                if v in kit["pupil"] and to in front and (cell(*to) in ball or kit["rest"] is None):
                    out[cell(*to)] = v
            made["eyes_" + look] = out
    if "mouths" in kit:
        lips = {cell(x, z) for x, z in front if 68 <= z <= 72 and front[x, z] > 0 and head[cell(x, z)] in kit["lips"]}
        for look, (top, rows) in kit["mouths"].items():
            out = {c: kit["skin"] for c in lips}
            drawn(top, rows, kit["mouth"], out)
            made["mouth_" + look] = out
    elif who == "mole" or who == "fox":     # along the sides of the muzzle: it gapes, and it turns down
        line = {c for c, v in head.items() if v == "mouth"}
        under = {(x, y, z - d) for x, y, z in line for d in (1, 2)} & set(head)
        back = min(y for _, y, _ in line)
        made["mouth_open"] = {c: "mouth" for c in under}
        if who == "fox":    # nothing is under its line: the jaw drops
            under = {(x, y, z - 1) for x, y, z in line}
            made["mouth_open"] = {**{c: "mouth" for c in line | under}, **{(x, y, z - 1): "tint_2" for x, y, z in under}}
        made["mouth_hurt"] = {c: "mouth" if c in line else "glint" if (c[1] + c[2]) % 2 else "mouth" for c in under | line}
        made["mouth_sad"] = {**{c: "fur" if who == "mole" else "tint_2" for c in line},
                             **{c: "mouth" for c in head if any(c == (x, y, z - (y < back + 4) - (y < back + 2)) for x, y, z in line)}}
    elif who == "frog":                     # from ear to ear
        line = {c for c, v in head.items() if v == "mouth"}
        under = lambda wide, deep: {c for c in head if c[1] > 3 and abs(c[0] + 0.5) < wide and 71 - deep <= c[2] < 71}    # noqa: E731
        made["mouth_open"] = {c: "mouth" for c in under(5, 2)}
        made["mouth_hurt"] = {c: "glint" if c[2] == 70 and c[0] % 2 else "mouth" for c in under(7, 2)}
        made["mouth_sad"] = {**{c: "tint_1" for c in line if abs(c[0] + 0.5) > 4},
                             **{c: "mouth" for c in head if c[1] > 0 and 4 < abs(c[0] + 0.5) and c[2] == (70 if abs(c[0] + 0.5) < 8 else 69)}}
        made["mouth_happy"] = {c: "pink" if c[2] == 69 else "mouth" for c in under(7, 1) | under(5, 2)}
    else:                                   # the lizard: the end of its long muzzle
        line = {c for c in head if c[1] > 9 and c[2] in (70, 71)}
        made["mouth_open"] = {c: "mouth" for c in line}
        made["mouth_hurt"] = {c: "glint" if (c[0] + c[1]) % 2 else "mouth" for c in line}
    return made


# The robot's visor is a bar of light: 24 by 6 cm of it flat, in squares of one. For a look it
# goes dark, and the look is drawn on it in light; talking, dark bars run up and down in it.
VISOR = {
    "eyes_shut": ["", "", "", "", "......111111", ""],
    "eyes_hurt": [".......11", ".....11", "...11", "...11", ".....11", ".......11"],
    "eyes_scared": [".....1111", "....11..11", "....1....1", "....1....1", "....11..11", ".....1111"],
    "eyes_sad": ["...111", "......111", ".........11", ".....1111", ".....1111", ".....1111"],
    "eyes_angry": ["........111", ".....111", "...111111", ".....1111", ".....1111", ""],
    "eyes_happy": [".....111", "....11.11", "...11...11", "...1.....1", "", ""],
}


def robot():
    """The visor's looks, as quads: {name: {colour: [corners]}}."""
    made = {}
    for name, rows in VISOR.items():
        quads = {}
        x1, (z0, z1), y0, y1 = 0.134, (1.4555, 1.5425), 0.147, 0.1615
        quads["visor"] = [
            [(x1, y1, z0), (-x1, y1, z0), (-x1, y1, z1), (x1, y1, z1)],
            [(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)],
            [(-x1, y1, z0), (-x1, y0, z0), (-x1, y0, z1), (-x1, y1, z1)],
            [(x1, y1, z1), (-x1, y1, z1), (-x1, y0, z1), (x1, y0, z1)],
            [(-x1, y1, z0), (x1, y1, z0), (x1, y0, z0), (-x1, y0, z0)]]
        for n, row in enumerate(rows):
            for i, letter in enumerate(row):
                if letter == "1":
                    z, y = 1.529 - n * 0.01, y1 + OUT
                    for x in (i * 0.01, -(i + 1) * 0.01):
                        quads.setdefault("glow", []).append([(x + 0.01, y, z - 0.01), (x, y, z - 0.01), (x, y, z), (x + 0.01, y, z)])
        made[name] = quads
    bars = []
    for i, tall in enumerate((1, 2, 3, 2, 3, 1)):
        for x in (i * 0.02 + 0.0025, -(i + 1) * 0.02 + 0.0025):
            for up in (1, -1):
                z = sorted((1.499 + up * tall * 0.008, 1.499 + up * 0.032))
                bars.append([(x + 0.015, 0.1615, z[0]), (x, 0.1615, z[0]), (x, 0.1615, z[1]), (x + 0.015, 0.1615, z[1])])
    made["mouth_open"] = {"visor": bars}
    return made


def write(path, quads, colours):
    """Quads as a model on the one bone "head": draw_worn gives it the body's."""
    data, views, accessors, prims, mats = bytearray(), [], [], [], []

    def add(values, fmt, kind, ctype, target, span=False):
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": struct.calcsize(fmt) * len(values), **({"target": target} if target else {})})
        for v in values:
            data.extend(struct.pack(fmt, *v))
        data.extend(bytes(-len(data) % 4))
        a = {"bufferView": len(views) - 1, "componentType": ctype, "count": len(values), "type": kind}
        if span:
            a["min"], a["max"] = [min(c) for c in zip(*values)], [max(c) for c in zip(*values)]
        accessors.append(a)
        return len(accessors) - 1

    for colour, faces in sorted(quads.items()):
        pos, nor, idx = [], [], []
        for q in faces:
            v = [(round(c[0], 5), round(c[2], 5), round(-c[1], 5)) for c in q]     # to x right, y up, z behind
            a, b = [[v[k][i] - v[0][i] for i in range(3)] for k in (1, 2)]
            n = [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
            size = math.hypot(*n)
            idx += [(len(pos) + k,) for k in (0, 1, 2, 0, 2, 3)]
            pos += v
            nor += [tuple(t / size for t in n)] * 4
        mat = {"name": colour, "pbrMetallicRoughness": {"baseColorFactor": colours[colour], "metallicFactor": 0, "roughnessFactor": 0.85}}
        if colour == "glow":
            mat["emissiveFactor"] = colours[colour][:3]
        mats.append(mat)
        prims.append({"attributes": {
            "POSITION": add(pos, "<3f", "VEC3", 5126, 34962, True), "NORMAL": add(nor, "<3f", "VEC3", 5126, 34962),
            "JOINTS_0": add([(0, 0, 0, 0)] * len(pos), "<4B", "VEC4", 5121, 34962),
            "WEIGHTS_0": add([(1, 0, 0, 0)] * len(pos), "<4f", "VEC4", 5126, 34962)},
            "indices": add(idx, "<H", "SCALAR", 5123, 34963), "material": len(mats) - 1})
    still = add([(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)], "<16f", "MAT4", 5126, None)
    name = os.path.splitext(os.path.basename(path))[0]
    with open(path, "w") as f:
        json.dump({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0, 1]}],
                   "nodes": [{"name": "head"}, {"name": name, "mesh": 0, "skin": 0}],
                   "skins": [{"joints": [0], "inverseBindMatrices": still}],
                   "meshes": [{"name": name, "primitives": prims}], "materials": mats,
                   "accessors": accessors, "bufferViews": views,
                   "buffers": [{"byteLength": len(data), "uri": "data:application/octet-stream;base64," + base64.b64encode(data).decode()}]},
                  f, separators=(",", ":"))


def rgba(hexa):
    return [round(int(hexa[n:n + 2], 16) / 255, 4) for n in (0, 2, 4)] + [1]


def main():
    args = sys.argv[1:]
    picture = args.pop(args.index("--picture") + 1) if "--picture" in args else None
    addons = next((a for a in args if a != "--picture"), None)
    shown = []
    for name, quads in robot().items():
        write(os.path.join(GAME, f"robot_{name}.gltf"), quads, {"visor": [0.05, 0.06, 0.08, 1], "glow": [0.2, 0.9, 1, 1]})
    for who in WHO:
        folder = GAME if who not in ("fox", "lizard") else addons and os.path.join(addons, who)
        if folder is None:
            continue
        head, colours = head_of(os.path.join(folder, f"robot_{who}.gltf"))
        colours = {**{k: rgba(v) for k, v in COLOURS.items()}, **colours}
        made = looks_of(who, head)
        assert all(made.values()), who
        shown.append((who, head, colours, made))
        for name, look in made.items():
            every, quads = set(head) | set(look), {}
            for cube, colour in look.items():
                put(quads, colour, cube, every)
            write(os.path.join(folder, f"robot_{who}_{name}.gltf"), quads, colours)
        print(who, " ".join(sorted(made)))
    if picture:
        from PIL import Image, ImageDraw
        s = 6
        im = Image.new("RGB", (30 * s * (1 + max(len(m) for *_, m in shown)), 34 * s * len(shown)), "#6f9bd0")
        d = ImageDraw.Draw(im)
        for row, (who, head, colours, made) in enumerate(shown):
            for n, (name, look) in enumerate([("plain", {}), *made.items()]):
                for c in sorted({**head, **look}, key=lambda c: c[1]):
                    if 64 <= c[2] < 94:
                        x, y = (n * 30 + 15 + c[0]) * s, (row * 34 + 93 - c[2]) * s
                        d.rectangle((x, y, x + s - 1, y + s - 1), fill=tuple(round(v * 255) for v in colours[look.get(c, head.get(c))][:3]))
                d.text((n * 30 * s + 4, (row * 34 + 31) * s), f"{who} {name}", fill="black")
        im.save(picture)


if __name__ == "__main__":
    main()
