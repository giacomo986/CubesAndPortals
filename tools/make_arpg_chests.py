# The arpg's chests in cubes, as models of their blocks (games/arpg/mods/arpg_core):
# the zones' coffer shut and open, and the town's stash, an iron-bound trunk.
#
#   flatpak run org.blender.Blender --background --python "$PWD/tools/make_arpg_chests.py"
#
# One chest (chest()) at two sizes, 40 cubes to a cell: planks, iron bands, gold
# at the corners and the lock. Built lying along x with its front to +y, then
# turned to the arpg's camera, which looks from -x -z: the coffer lies along the
# world's z with its front to -x, the stash along x with its front to -z. Feet on
# 0 in the unit cube. Writes prop_coffer, prop_coffer_open and prop_stash .gltf +
# .bin; arpg_core puts them on the blocks (core.node_model). A look at them:
# ~/.cache/cnp_look/chests.png.
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import species_cubes as cubes   # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "games", "arpg", "mods", "arpg_core")
LOOK = os.path.expanduser("~/.cache/cnp_look")
SIZE = 1 / 40
COLOURS = {"plank": "8a5a30", "plank_dark": "6f4624", "plank_light": "a06c3c", "seam": "4a2e18", "inside": "3a2415",
           "iron": "4b4f57", "iron_dark": "383b42", "iron_light": "686d77", "brass": "d9a441", "brass_dark": "ab7c2b",
           "hole": "17120f", "coin": "f2c53d", "coin_dark": "c8962a", "coin_light": "ffe27a", "ruby": "d8344a",
           "emerald": "35b56a", "sapphire": "3f7fe0"}


def wood(i, board):
    """A plank by its number: each its own tone, with streaks along it."""
    v = cubes.noise(board, 7) * 0.6 + cubes.noise(i // 5, board) * 0.4
    return "plank_dark" if v < 0.34 else "plank_light" if v > 0.68 else "plank"


def iron(i, j, k):
    v = cubes.noise(i, j, k)
    return "iron_dark" if v < 0.2 else "iron_light" if v > 0.88 else "iron"


def chest(half, deep, high, lid, bands, opened=False):
    """`half` its length, `deep` half its depth, `high` the box, `lid` the lid
    over it, in cubes; `bands` the middles of its iron bands along x."""
    box, top = {}, {}
    banded = {x for m in bands for x in (m - 2, m - 1, m, m + 1)}
    rise = lambda j, d, h: 3 + (h - 3) * math.sqrt(max(0, 1 - ((j + 0.5) / d) ** 2))     # noqa: E731

    for i in range(-half, half):
        for j in range(-deep, deep):
            for k in range(1, high):
                wall = min(i + half, half - 1 - i, j + deep, deep - 1 - j, k - 1) < 2
                if wall or not opened:
                    side = i in (-half, half - 1) or j in (-deep, deep - 1)
                    board = (k - 1) // 4
                    box[i, j, k] = ("inside" if not side else "seam" if (k - 1) % 4 == 3 else wood(i + j, board))
            for k in range(round(rise(j, deep, lid))):
                if k < round(rise(j, deep, lid)) - 2 and abs(i + 0.5) < half - 2 and -deep + 1 < j < deep - 2:
                    continue       # hollow: it shows when open
                out = k >= round(rise(j, deep, lid)) - 1 or j in (-deep, deep - 1) or i in (-half, half - 1)
                board = (j + deep) // 4
                top[i, j, k] = "inside" if not out else "seam" if (j + deep) % 4 == 3 else wood(i, board + 9)

    # The iron: bands right round, one cube out, and a rim where box and lid meet.
    for i in banded:
        for k in range(0, high):
            for j in (-deep - 1, deep):
                box[i, j, k] = iron(i, j, k)
        tall = [round(rise(j, deep, lid)) for j in range(-deep, deep)]
        tall = [0] + tall + [0]
        for n, j in enumerate(range(-deep - 1, deep + 1)):
            low = min(tall[max(n - 1, 0)], tall[min(n + 1, len(tall) - 1)], tall[n]) if 0 < n < len(tall) - 1 else 0
            for k in range(low, tall[n] + 1 if 0 < n < len(tall) - 1 else tall[1 if n == 0 else -2] + 1):
                top[i, j, k] = iron(i, j, k)
    for i in range(-half - 1, half + 1):
        for j in range(-deep - 1, deep + 1):
            if i in (-half - 1, half) or j in (-deep - 1, deep):
                for k in (high - 2, high - 1):
                    box[i, j, k] = iron(i, j, k)
                for k in (0, 1):
                    top[i, j, k] = iron(i, j, k)
    # Corners of brass, feet, rivets.
    for a in (0, 1):
        for b in (0, 1):
            for x in range(4):
                for y in range(4):
                    if min(x, y) > 1:
                        continue
                    i = -half - 1 + x if a else half - x
                    j = -deep - 1 + y if b else deep - y
                    for k in range(0, 5):
                        box[i, j, k] = "brass_dark" if k in (0, 4) else "brass"
    for m in bands:
        for k in (4, high - 5):
            for j in (-deep - 2, deep + 1):
                box[m - 1, j, k] = box[m, j, k] = "brass"
        for j in (-deep // 2, deep // 2 - 1):
            top[m - 1, j, round(rise(j, deep, lid)) + 1] = top[m, j, round(rise(j, deep, lid)) + 1] = "brass"
    # A ring to carry it by at each end.
    for i in (-half - 2, half + 1):
        for j in range(-4, 4):
            for k in (high // 2 - 2, high // 2 - 1, high // 2, high // 2 + 1, high // 2 + 2):
                if j in (-4, 3) or k == high // 2 - 2:
                    box[i, j, k] = iron(i, j, k)
    # The lock: its plate on the box, the hasp on the lid over it.
    for i in range(-3, 3):
        for k in range(high - 7, high):
            if k == high - 7 and i in (-3, 2):
                continue
            box[i, deep + 1, k] = "brass_dark" if i in (-3, 2) or k == high - 7 else "brass"
    for i, k in ((-1, high - 4), (0, high - 4), (-1, high - 5), (0, high - 5)):
        box[i, deep + 1, k] = "hole"
    for i in range(-2, 2):
        for k in range(0, 4):
            top[i, deep + 1, k] = "brass" if k else "brass_dark"

    if not opened:
        return {**{(i, j, k + high): c for (i, j, k), c in top.items()}, **box}
    # Open: the lid standing back on its hinge, what it holds heaped up.
    for i in range(-half + 2, half - 2):
        for j in range(-deep + 2, deep - 2):
            heap = high - 3 + 4.5 * (1 - ((i + 0.5) / half) ** 2) * (1 - ((j + 0.5) / deep) ** 2)
            heap += 2.4 * (cubes.noise(i // 3, j // 3) - 0.5)
            for k in range(high - 5, round(heap)):
                v, gem = cubes.noise(i // 2, j // 2, k), cubes.noise(i // 2, j // 2, 99)
                box[i, j, k] = ("ruby" if gem < 0.02 else "emerald" if gem < 0.04 else "sapphire" if gem < 0.06
                                else "coin_dark" if v < 0.3 else "coin_light" if v > 0.85 else "coin")
    # Its front edge up and its top to the back; its back edge rests on the box's.
    leant = {(i, -deep - 1 - k, high + j + deep + 1): c for (i, j, k), c in top.items()}
    return {**leant, **box}


def turned(cells):
    """A quarter round: the front from +y to -x."""
    return {(-1 - j, i, k): c for (i, j, k), c in cells.items()}


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    coffer = dict(half=17, deep=10, high=12, lid=8, bands=(-12, 0, 12))
    made = []
    for name, cells in (("prop_coffer", turned(chest(**coffer))),
                        ("prop_coffer_open", {(i - 4, j, k): c for (i, j, k), c in
                                              turned(chest(**coffer, opened=True)).items()}),
                        ("prop_stash", chest(half=19, deep=15, high=18, lid=13, bands=(-14, -5, 5, 14)))):
        f = cubes.Figure()
        f.bones["box"] = cells
        ob = cubes.mesh(None, name, f, COLOURS, offset=(0.5, -0.5, 0), size=SIZE, prefix="Chest_")
        for m in ob.data.materials:
            node = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            if "iron" in m.name or "brass" in m.name or "coin" in m.name:
                node.inputs["Metallic"].default_value, node.inputs["Roughness"].default_value = 0.5, 0.45
        ob.vertex_groups.clear()
        for x in bpy.data.objects:
            x.select_set(x is ob)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".gltf"), export_format="GLTF_SEPARATE",
                                  use_selection=True, export_animations=False, export_yup=True)
        for ext in (".gltf", ".bin"):
            assert os.path.getsize(os.path.join(OUT, name + ext)) < 1 << 20, f"{name}{ext} is over 1 MB"
        co = [v.co for v in ob.data.vertices]
        print("CHEST", name, [(round(min(c[a] for c in co), 2), round(max(c[a] for c in co), 2)) for a in range(3)])
        made.append(ob)
    look(made)


def look(made):
    scene = bpy.context.scene
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    scene.render.engine = next((e for e in engines if "EEVEE" in e), "CYCLES")
    world = bpy.data.worlds.new("w")
    world.color = (0.6, 0.6, 0.62)
    scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 4
    sun.rotation_euler = (0.7, 0.2, 0.9 + math.pi)
    scene.collection.objects.link(sun)
    # Side by side across the picture, seen as the arpg's camera does: from the
    # world's -x -z, which is Blender's -x +y, high up.
    for n, ob in enumerate(made):
        ob.location = Vector((-1.0, -1.0, 0)) * (n - 1) * 1.05
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    target = Vector((0.5, -0.5, 0.35))
    cam.location = target + Vector((-3.0, 3.0, 2.9))
    cam.data.lens = 38
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = 1500, 700
    os.makedirs(LOOK, exist_ok=True)
    scene.render.filepath = os.path.join(LOOK, "chests.png")
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main()
