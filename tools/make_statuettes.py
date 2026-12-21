# The statuettes that call a creature (mods/statuettes): a bust of it in small
# cubes on a stand, made from the creature's own model, as what a hand holds and
# as a bag picture.
#
#   flatpak run org.blender.Blender --background --python "$PWD/tools/make_statuettes.py" [-- NAME...]
#
# makes the game's (ALL; only those NAMEd, if any). For an add-on's creature:
#
#   ... --python "$PWD/tools/make_statuettes.py" -- MODEL.gltf HELD.gltf ICON.png [whole] [fine] [enemy] [CLIP@S]
#
# (A.gltf+B.gltf for one in two files; "fine" is twice the cubes; "enemy" puts it
# on the red stand, else it is a person's gold one; CLIP@S, as tarantella@1.6,
# makes it from the model's clip at that second instead of at rest.)
#
# Every cell of a coarse grid over the model takes the colour of the skin
# nearest to it; "whole" keeps all of the body, for what has no head and
# shoulders. The stand says what it is: red an enemy, gold a person.
import ast
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import species_cubes as cubes   # noqa: E402

ROOT = os.path.join(HERE, "..")
ICONS = os.path.join(ROOT, "assets", "textures")
WIDE = 0.16                   # what a hand holds, in metres at most, without the stand
ACROSS = 22                   # cubes, the larger way

# Only render_icon of tools/make_held_models.py: importing it builds every model.
fn = next(n for n in ast.parse(open(os.path.join(HERE, "make_held_models.py")).read()).body
          if isinstance(n, ast.FunctionDef) and n.name == "render_icon")
scope = {"bpy": bpy, "math": math, "np": np, "Vector": Vector}
exec(compile(ast.Module([fn], []), "render_icon", "exec"), scope)
render_icon = scope["render_icon"]

# mod's folder, its creatures, enemies or not, and those drawn whole
ALL = [("mods/mobs", ("zombie", "runner", "skeleton"), True, ()),
       ("mods/deep", ("guardian", "lurker"), True, ()),
       ("mods/villagers", ("human", "toad", "mole", "woodcutter", "miner", "digger", "guard", "archer", "inspector",
                           "mayor", "builder", "merchant", "crafter", "curator"), False, ()),
       ("games/inferno/mods/inferno", ("brute", "wraith", "cinder"), True, ("wraith", "cinder"))]
# The arpg's: pictures only, for its pouch (arpg_icons). Picture, model, enemy, whole.
ARPG = [("zombie", "arpg_core/zombie", True), ("skeleton", "arpg_core/skeleton", True), ("imp", "arpg_core/imp", True),
        ("grave_lord", "arpg_core/zombie", True), ("ember_wing", "arpg_core/imp", True),
        ("butcher", "arpg_core/butcher", True), ("custode", "arpg_crypt/custode", True),
        ("smith", "arpg_core/crafter", False), ("jeweler", "arpg_core/merchant", False),
        ("alchemist", "arpg_core/mayor", False), ("guard", "arpg_core/guard", False)]
LORDS = ("grave_lord", "ember_wing", "butcher", "custode")


def skin(path, pose=None):
    """The model at rest, or as its clip has it `pose` (clip, seconds): its faces' corners and each one's colour,
    sRGB."""
    bpy.ops.wm.read_homefile(use_empty=True)
    for part in path.split("+"):
        bpy.ops.import_scene.gltf(filepath=part)
    if pose:
        clip, at = pose
        rig = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
        act = bpy.data.actions[clip]
        rig.animation_data.action = act
        rig.animation_data.action_slot = act.slots[0]
        scene = bpy.context.scene
        scene.frame_set(round(act.frame_range[0] + at * scene.render.fps / scene.render.fps_base))
    depsgraph = bpy.context.evaluated_depsgraph_get()
    verts, tris, colours = [], [], []
    # The importer's own ball that stands for a bone is no part of it.
    for ob in [o for o in bpy.context.scene.objects if o.type == "MESH" and "Icosphere" not in o.name]:
        me = ob.data
        tools = {g.index for g in ob.vertex_groups if g.name.startswith("tool_")}
        me.calc_loop_triangles()
        paint = []
        for m in me.materials:
            node = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            base = node.inputs["Base Color"]
            picture = base.links[0].from_node if base.links else None
            while picture and picture.type != "TEX_IMAGE":      # a mix with a colour in between
                picture = next((i.links[0].from_node for i in picture.inputs if i.links), None)
            if picture:
                w, h = picture.image.size
                paint.append(np.array(picture.image.pixels[:]).reshape(h, w, 4))
            else:
                paint.append(tuple(base.default_value[:3]))
        uv = me.uv_layers.active
        first = len(verts)
        where = ob.evaluated_get(depsgraph).to_mesh() if pose else me      # the same vertices, posed
        verts += [ob.matrix_world @ v.co for v in where.vertices]
        for t in me.loop_triangles:
            if any(g.group in tools and g.weight > 0.5 for g in me.vertices[t.vertices[0]].groups):
                continue
            c = paint[t.material_index] if paint else (0.6, 0.6, 0.6)
            if isinstance(c, np.ndarray):
                u, v = np.mean([uv.data[n].uv for n in t.loops], axis=0)
                c = tuple(c[int(v % 1 * c.shape[0]), int(u % 1 * c.shape[1]), :3])
            tris.append([first + n for n in t.vertices])
            colours.append(c)
    return verts, tris, colours


def statuette(path, enemy, whole=False, lord=False, across=ACROSS, pose=None):
    """Its cubes: the bust facing -y on a stand, and their colours."""
    verts, tris, colours = skin(path, pose)
    used = [verts[n] for t in tris for n in t]
    low, high = min(v.z for v in used), max(v.z for v in used)
    cut = low if whole else low + (high - low) * 0.56
    up = [v for v in used if v.z >= cut]
    x0, x1 = min(v.x for v in up), max(v.x for v in up)
    if not whole:          # arms held out, as a body from Meshy stands at rest, are left out
        mid, most = (x0 + x1) / 2, (high - low) * 0.25
        x0, x1 = max(x0, mid - most), min(x1, mid + most)
        up = [v for v in up if x0 <= v.x <= x1]
    y0, y1 = min(v.y for v in up), max(v.y for v in up)
    c = max(x1 - x0, y1 - y0, high - cut) / across
    tree = BVHTree.FromPolygons(verts, tris)
    mid = Vector(((x0 + x1) / 2, (y0 + y1) / 2, cut))
    cells, tints = {}, {}
    half = across // 2 + 1
    for i in range(-half, half):
        for j in range(-half, half):
            for k in range(0, across + 1):
                at = mid + Vector(((i + 0.5) * c, (j + 0.5) * c, (k + 0.5) * c))
                hit = tree.find_nearest(at, 0.62 * c)
                if hit[0] is None:
                    continue
                rgb = tuple(min(255, max(0, round(v * 255 / 12) * 12)) for v in colours[hit[2]])
                name = "c%02x%02x%02x" % rgb
                tints[name] = name[1:]
                cells[-1 - i, -1 - j, k] = name        # half round: ahead is -y
    trim = {"trim": "e8b83a" if not enemy or lord else "b3312c", "trim_dark": "b5852a" if not enemy or lord else "84201f",
            "stone": "37333b" if enemy else "6b4426", "stone_dark": "29262d" if enemy else "543318"}
    # The stand: two steps under the middle of the figure.
    xs, ys = [p[0] for p in cells], [p[1] for p in cells]
    mx, my = (min(xs) + max(xs) + 1) // 2, (min(ys) + max(ys) + 1) // 2
    foot = [p for p in cells if p[2] < 2] or list(cells)
    wide = min(8 * across // ACROSS, max(5, (max(p[0] for p in foot) - min(p[0] for p in foot)) // 2))
    for k, r in ((-1, wide - 1), (-2, wide), (-3, wide), (-4, wide + 1), (-5, wide + 1)):
        for i in range(-r, r):
            for j in range(-r, r):
                if min(i + r, r - 1 - i, 9) + min(j + r, r - 1 - j, 9) < 1:
                    continue
                look = "trim" if k == -3 else "stone"
                cells[mx + i, my + j, k] = look + ("_dark" if cubes.noise(i, j, k) < 0.25 else "")
    return cells, {**tints, **trim}, (mx, my)


def make(path, enemy, held=None, icon=None, size=32, whole=False, lord=False, across=ACROSS, pose=None):
    cells, tints, (mx, my) = statuette(path, enemy, whole, lord, across, pose)
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    f = cubes.Figure()
    f.bones["figure"] = cells
    side = WIDE / across
    ob = cubes.mesh(None, "statuette", f, tints, offset=(-mx * side, -my * side, 5 * side - 0.05), size=side)
    ob.vertex_groups.clear()
    if held:
        # In the fist +Y is up the screen and +Z is towards the eye (tools/make_held_models.py).
        ob.data.transform(Matrix.Rotation(math.radians(-90), 4, "X"))
        for x in bpy.data.objects:
            x.select_set(x is ob)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.export_scene.gltf(filepath=held, export_format="GLTF_SEPARATE", use_selection=True,
                                  export_animations=False, export_yup=True)
        print("STATUETTE", held, os.path.getsize(held[:-5] + ".bin"))
        ob.data.transform(Matrix.Rotation(math.radians(90), 4, "X"))
    if icon:
        ob.data.transform(Matrix.Rotation(math.radians(-28), 4, "Z"))
        render_icon(ob, os.path.abspath(icon), (-72, 0, 0), size)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if args and ".gltf" in args[0]:
        pose = next(((a.split("@")[0], float(a.split("@")[1])) for a in args[3:] if "@" in a), None)
        make(args[0], "enemy" in args, args[1], args[2], whole="whole" in args, across=ACROSS * (2 if "fine" in args else 1),
             pose=pose)
        return
    for folder, kinds, enemy, whole in ALL:
        mod = os.path.basename(folder)
        for kind in kinds:
            if not args or kind in args:
                at = os.path.join(ROOT, folder)
                make(os.path.join(at, kind + ".gltf"), enemy, os.path.join(at, f"statuette_{kind}_held.gltf"),
                     os.path.join(ICONS, f"{mod}_statuette_{kind}.png"), whole=kind in whole)
    for kind, model, enemy in ARPG:
        if not args or "arpg" in args:
            mods = os.path.join(ROOT, "games", "arpg", "mods")
            make(os.path.join(mods, model + ".gltf"), enemy, icon=os.path.join(mods, "arpg_icons", f"icon_idol_{kind}.png"),
                 size=96, lord=kind in LORDS)


if __name__ == "__main__":
    main()
