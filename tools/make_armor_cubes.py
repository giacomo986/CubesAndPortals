# Armour in cubes of 2 cm, fitted to each body a player may be by growing it out
# of the body's own cubes: the part it covers, its dents filled, and one cube
# more all round. Nothing is measured by hand, so whatever the body -- the
# robot, a round mole, an add-on's fox -- it is covered and nothing shows
# through.
#
#   flatpak run org.blender.Blender --background --python "$PWD/tools/make_armor_cubes.py" [-- robot_fox.gltf OUT_DIR]
#
# makes mods/armor/<material>_<piece>.gltf, the robot's, and <material>_<piece>_<species>.gltf
# for the game's others: the client has a worn item as "<item>_<species>" when
# the world registers one (fitted_piece, src/client/main.cpp). With a body's file
# and a folder, that body's alone, there. A new body needs nothing here, unless
# its eyes are not where the others' are (BROW) or its head is flat (DOME).
import os
import sys

import bmesh
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import species_cubes as cubes   # noqa: E402
from make_species import export, fresh   # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
ROBOT = os.path.join(ROOT, "mods", "robot", "robot.gltf")
# sRGB, metallic, roughness. `trim` edges a piece, `rivet` dots it, `gem` sits in the middle.
MATERIALS = {
    "wood": ({"base": "8a5f36", "dark": "6b4726", "light": "a07243", "trim": "4a2f1b", "rivet": "b9a47c",
              "gem": "4a2f1b"}, 0.0, 0.85),
    "copper": ({"base": "c9774a", "dark": "ab5f38", "light": "dc9065", "trim": "7d4327", "rivet": "eaa87e",
                "gem": "5fa58d", "patina": "5fa58d"}, 0.5, 0.45),
    "gold": ({"base": "f2c443", "dark": "cf9a2a", "light": "ffe07e", "trim": "a8741c", "rivet": "fff0b8",
              "gem": "c22f3c"}, 0.5, 0.35),
    "iron": ({"base": "b9bec6", "dark": "9aa0aa", "light": "d3d7dd", "trim": "6f7681", "rivet": "e6e9ee",
              "gem": "d3d7dd"}, 0.6, 0.4),
    "diamond": ({"base": "5fd9d6", "dark": "3fb4b8", "light": "a3f3ee", "trim": "23767f", "rivet": "dffcfa",
                 "gem": "f2ffff"}, 0.3, 0.2),
}
BROW = {"frog": 82}       # a helmet's lower edge over the eyes, in cubes: 80 but for these
DOME = {"frog": ((0, -1, 81), (10, 8.5, 6.5))}      # a flat head's helmet goes up to this ball
AROUND = [(i, j, k) for i in (-1, 0, 1) for j in (-1, 0, 1) for k in (-1, 0, 1) if (i, j, k) != (0, 0, 0)]
BESIDE = [a for a in AROUND if sum(map(abs, a)) == 1]


def voxels(path):
    """A model's body as bone -> cubes: each closed piece of its mesh filled,
    every cube to the bone that moves the nearest corner. Its tools left out."""
    bpy.ops.wm.read_homefile(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    out, c = {}, cubes.CUBE
    for ob in [o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups]:
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bm.transform(ob.matrix_world)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bm.verts.ensure_lookup_table()
        deform, left = bm.verts.layers.deform.active, set(bm.verts)
        while left:
            piece, edge = set(), [left.pop()]
            while edge:
                v = edge.pop()
                piece.add(v)
                for e in v.link_edges:
                    w = e.other_vert(v)
                    if w in left:
                        left.discard(w)
                        edge.append(w)
            verts = sorted(piece, key=lambda v: v.index)
            at = {v: n for n, v in enumerate(verts)}
            bones = [ob.vertex_groups[max(v[deform].items(), key=lambda g: g[1])[0]].name for v in verts]
            if bones[0].startswith("tool_"):
                continue
            tree = BVHTree.FromPolygons([v.co for v in verts], [[at[v] for v in f.verts]
                                                                for f in {f for v in verts for f in v.link_faces}])
            near = BVHTree.FromPolygons([v.co for v in verts], [(n, n, n) for n in range(len(verts))])
            lo = [int(min(v.co[n] for v in verts) / c) - 1 for n in range(3)]
            hi = [int(max(v.co[n] for v in verts) / c) + 1 for n in range(3)]
            for j in range(lo[1], hi[1] + 1):
                for k in range(lo[2], hi[2] + 1):
                    hits, x = [], lo[0] * c - 1.0
                    while True:
                        hit = tree.ray_cast(Vector((x, (j + 0.501) * c, (k + 0.503) * c)), Vector((1, 0, 0)))[0]
                        if hit is None:
                            break
                        hits.append(hit.x)
                        x = hit.x + 1e-4
                    for i in range(lo[0], hi[0] + 1):      # in it, or its skin passes near the middle
                        mid = Vector(((i + 0.5) * c, (j + 0.5) * c, (k + 0.5) * c))
                        if sum(h < mid.x for h in hits) % 2 or tree.find_nearest(mid, 0.5 * c)[0] is not None:
                            out.setdefault(bones[near.find_nearest(mid)[2]], {})[i, j, k] = "iron"
        bm.free()
    return out


def grown(cells, by=BESIDE):
    return cells | {(i + a, j + b, k + c) for i, j, k in cells for a, b, c in by}


def shell(cells):
    """One cube all round what `cells` fill once their dents are closed."""
    full = grown(grown(cells, AROUND))
    full = {c for c in full if all((c[0] + a, c[1] + b, c[2] + d) in full for a, b, d in BESIDE)}
    full = {c for c in full if all((c[0] + a, c[1] + b, c[2] + d) in full for a, b, d in AROUND)} | cells
    return grown(full) - full


def skin(material):
    """How a material looks, cube by cube."""
    n = cubes.noise
    if material == "wood":          # upright planks, a dark seam between two
        return lambda i, j, k: "trim" if (i + j) % 5 == 0 else ("base", "dark", "light", "base")[
            int(n((i + j) // 5, k // 9) * 4)]
    if material == "copper":        # hammered, green here and there
        return lambda i, j, k: "patina" if n(i // 3, j // 3, k // 3, 7) < 0.05 else (
            "dark" if n(i // 3, j // 3, k // 3) < 0.2 else "light" if n(i // 3, j // 3, k // 3) > 0.85 else "base")
    if material == "gold":          # a lattice engraved in it
        return lambda i, j, k: "dark" if (i + j + k) % 10 == 0 or (i + j - k) % 10 == 0 else "base"
    if material == "diamond":       # cut in facets
        return lambda i, j, k: ("base", "light", "base", "dark")[((i + j + k) // 4 + (i + j - k) // 6) % 4]
    return lambda i, j, k: "dark" if n(i // 3, j // 3, k // 3) < 0.18 else (
        "light" if n(i // 3, j // 3, k // 3) > 0.88 else "base")


def flat(cells):
    """What sticks out of `cells` thinly -- an antenna, a fox's ears -- cut
    down to two cubes."""
    core = cells
    for by in (AROUND, AROUND):
        core = {c for c in core if all((c[0] + a, c[1] + b, c[2] + d) in core for a, b, d in by)}
    core = grown(grown(core, AROUND), AROUND) & cells
    return grown(grown(core)) & cells


def cells(body, *bones):
    return {c for b in bones for c in body.get(b, ())}


def outline(body, brow, dome=None):
    """Each piece's cubes by bone: no colour yet."""
    out, head = {}, cells(body, "head")
    core = flat(head)
    if dome:
        ball = cubes.Figure()
        ball.ball("head", "base", *dome, where=lambda i, j, k: k >= brow)
        core = core | set(ball.bones["head"])
    top = max(c[2] for c in core)
    lid = shell(core)
    ahead = max(c[1] for c in core if c[2] >= brow)
    lid = {(i, j, k) for i, j, k in lid if (i, j, k) not in head and k >= (71 if j > -4 else 68) and j <= ahead + 1
           and not (k < brow and j > 2 and (-8 <= i < 8 or j > ahead - 2))}
    crest = {(i, j, k + n) for i, j, k in lid if i in (-1, 0) and k >= top - 2 for n in (1, 2)} - lid - head
    out["helmet"] = {"head": lid | crest}

    trunk = cells(body, "chest", "spine")
    neck = grown(grown(cells(body, "neck", "head")))
    hips = cells(body, "hips")
    waist = trunk | hips          # one shell round a joint, cut where the pieces meet: no skin between them
    plate = {c for c in shell(trunk | {c for c in hips if c[2] >= 40}) if 44 <= c[2] <= 66} - neck - waist
    out["chestplate"] = {"chest": {c for c in plate if c[2] >= 54}, "spine": {c for c in plate if c[2] < 54}}
    for s in "LR":
        arm = cells(body, "upper_arm_" + s)
        lid = {c for c in shell(arm) if c[2] >= 56}
        rim = grown({c for c in lid if c[2] == 56}, [a for a in BESIDE if a[2] == 0]) - arm
        out["chestplate"]["upper_arm_" + s] = lid | rim

    seat = {c for c in shell(hips | {c for c in trunk if c[2] <= 47}) if 34 <= c[2] <= 43}
    seat -= cells(body, "thigh_L", "thigh_R", "spine")
    out["leggings"], out["boots"] = {"hips": seat}, {}
    for s in "LR":
        mine = (lambda c: c[0] < 0) if s == "L" else (lambda c: c[0] >= 0)
        thigh, shin, foot = (cells(body, b + s) for b in ("thigh_", "shin_", "foot_"))
        leg = {c for c in shell(shin | foot | {c for c in thigh if c[2] <= 24}) if mine(c)} - thigh - shin - foot
        # Up under the seat, for when the leg swings out of it: where both have a cube it looks the same.
        # And down under the knee as far as the thigh goes, for when it bends.
        knee = min([22] + [c[2] for c in thigh])
        out["leggings"]["thigh_" + s] = {c for c in shell(thigh) if knee <= c[2] and mine(c)} - shin
        # A shin that goes above the joint (the robot's) tips out of the thigh's when it bends: covered up to its top.
        top = max(c[2] for c in shin)
        out["leggings"]["shin_" + s] = ({c for c in leg if 12 <= c[2] <= 21}
                                        | {(i, j, n) for i, j, k in leg if k == 21 for n in range(22, top + 1)} - shin)
        out["boots"]["foot_" + s] = {c for c in shell(foot | shin) if 0 <= c[2] <= 7} - shin
        cuff = {c for c in leg if 7 <= c[2] <= 11} - out["boots"]["foot_" + s] - foot
        out["boots"]["shin_" + s] = cuff | {c for c in grown({c for c in cuff if c[2] >= 10},
                                                            [a for a in BESIDE if a[2] == 0]) if mine(c)} - shin
    return out


def dressed(piece, parts, material, brow):
    """A piece in a material: its edges, rivets and middle."""
    f, look = cubes.Figure(), skin(material)
    for bone, at in parts.items():
        f.put(bone, look, *at)
    dots = lambda i, j, k: "rivet" if (i + j) % 4 == 0 else "trim"    # noqa: E731
    if piece == "helmet":
        f.paint("head", "trim", lambda i, j, k: k in (brow, brow + 1) or k in (68, 71) and (i, j, k - 1) not in parts["head"])
        f.paint("head", dots, lambda i, j, k: k == brow)
        f.paint("head", "trim", lambda i, j, k: i in (-1, 0) and k >= brow + 2)
        f.on_front("head", "gem", *((i, k) for i in (-1, 0) for k in (brow + 1, brow + 2)), out=1)
    elif piece == "chestplate":
        f.paint("spine", "trim", lambda i, j, k: k in (44, 45))
        f.paint("spine", dots, lambda i, j, k: k == 45)
        f.paint("spine", "trim", lambda i, j, k: k == 50)                              # the belly's lames
        for bone, ks in (("spine", range(46, 54)), ("chest", range(54, 63))):          # a ridge down the middle
            f.on_front(bone, "light", *((i, k) for i in (-1, 0) for k in ks), out=1)
        for s in (0, 1):
            f.on_front("chest", "rivet", *((cubes.both(x)[s], k) for x, k in ((6, 56), (6, 62), (3, 59))))
            f.on_front("spine", "trim", *((cubes.both(x)[s], 53 - x // 3) for x in range(1, 9)))
        f.on_front("chest", "gem", *((i, k) for i in (-1, 0) for k in (59, 60)), out=1)
        for s in "LR":
            f.paint("upper_arm_" + s, "trim", lambda i, j, k: k in (56, 57))
            f.paint("upper_arm_" + s, dots, lambda i, j, k: k == 57)
    elif piece == "leggings":
        f.paint("hips", "trim", lambda i, j, k: k in (41, 42))
        f.on_front("hips", "gem", *((i, k) for i in (-2, -1, 0, 1) for k in (40, 41, 42, 43)), out=1)
        f.on_front("hips", "trim", *((i, k) for i in (-1, 0) for k in (41, 42)))
        for n, s in enumerate("RL"):
            f.paint("shin_" + s, "trim", lambda i, j, k: k in (12, 22))
            f.paint("thigh_" + s, "trim", lambda i, j, k: k == 22)
            knee = [(cubes.both(x)[n], k) for x in range(3, 9) for k in range(16, 22) if x not in (3, 8) or k not in (16, 21)]
            f.on_front("shin_" + s, "light", *knee, out=1)
            f.on_front("shin_" + s, "rivet", *((cubes.both(x)[n], k) for x in (5, 6) for k in (18, 19)))
    else:
        for s in "LR":
            f.paint("foot_" + s, "trim", lambda i, j, k: k == 0)
            toe = max(c[1] for c in parts["foot_" + s])
            f.paint("foot_" + s, "light", lambda i, j, k: k > 0 and j > toe - 4)
            f.paint("shin_" + s, dots, lambda i, j, k: k == 10)
            f.paint("shin_" + s, "trim", lambda i, j, k: k == 11)
    return f


def fit(body, folder, tail=""):
    """Every piece in every material for a body."""
    brow = BROW.get(tail[1:], 80)
    for piece, parts in outline(body, brow, DOME.get(tail[1:])).items():
        for material, (tints, metal, rough) in MATERIALS.items():
            rig, old = fresh(ROBOT)
            bpy.data.objects.remove(old)
            name, figure = f"{material}_{piece}{tail}", dressed(piece, parts, material, brow)
            if tail:      # the robot's is also held and pictured empty (make_held_models.py): whole
                figure.hidden = {b: cells(body, b) for b in parts}      # its own bone's: another's moves away
            ob = cubes.mesh(rig, name, figure, tints, prefix=f"Armor_{material}_")
            for m in ob.data.materials:
                node = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
                node.inputs["Metallic"].default_value, node.inputs["Roughness"].default_value = metal, rough
            export(rig, [ob], os.path.join(folder, name + ".gltf"))


def main():
    if "--" in sys.argv:
        path, out = sys.argv[sys.argv.index("--") + 1:]
        fit(voxels(path), out, "_" + os.path.basename(path)[:-5].rsplit("_", 1)[1])
        return
    armor = os.path.join(ROOT, "mods", "armor")
    fit(voxels(ROBOT), armor)
    for species, (body, *_) in cubes.SPECIES.items():
        fit(body().bones, armor, "_" + species)


if __name__ == "__main__":
    main()
