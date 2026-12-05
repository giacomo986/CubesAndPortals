# The models of mods/scala, made in Blender:
#
#   table.gltf     the scala table, two cells by two: turned legs, a walnut
#                  rim, green felt whose top is at TOP with a gold line round
#                  it and the places of the stock and the discards marked in
#                  the middle. Its origin is the corner of the cell it is put
#                  in; turned 0 it covers that cell, the one behind (-z), the
#                  one to the right (+x) and the one between.
#   card<n>.gltf   the 53 faces (f<n>.png, tools/make_scala_cards.py) face up,
#                  the back under them: tools/make_card_models.py's card.
#   back.gltf      a card face down.
#   mods/french/table.gltf  the same table in blue felt, unmarked (mods/french).
#
#   flatpak run org.blender.Blender --background --python "$PWD/tools/make_scala_models.py"
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_card_models as cm  # noqa: E402

cm.MOD = os.path.join(cm.ROOT, "mods", "scala")
TOP = 0.775
CW, CH = cm.CW, cm.CH
STOCK_U = 0.11   # the stock at -STOCK_U, the discards at +STOCK_U, across the table's frame


def table(felt_rgb=(0.05, 0.27, 0.13), marks=True):
    walnut = cm.flat("SC Walnut", (0.22, 0.12, 0.06), 0.45)
    felt = cm.flat(f"SC Felt {felt_rgb}", felt_rgb, 0.95)
    gold = cm.flat("SC Gold", (0.75, 0.58, 0.20), 0.4)
    mark = cm.flat("SC Mark", (0.08, 0.34, 0.17), 0.95)
    parts = []
    # Blender x 0..2, y -1..1 (glTF z 1..-1)
    for x in (0.08, 1.92):
        for y in (-0.92, 0.92):
            bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.05, depth=0.68, location=(x, y, 0.34))
            leg = bpy.context.active_object
            leg.data.materials.append(walnut)
            parts.append(leg)
            bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=6, radius=0.07, location=(x, y, 0.5))
            knob = bpy.context.active_object
            knob.data.materials.append(walnut)
            parts.append(knob)
    parts.append(cm.box((0.1, -0.9, 0.62), (1.9, 0.9, 0.70), walnut))     # the apron
    parts.append(cm.box((0.0, -1.0, 0.70), (2.0, 1.0, 0.76), walnut))
    parts.append(cm.box((0.0, -1.0, 0.76), (2.0, -0.95, 0.80), walnut))   # the rim round the felt
    parts.append(cm.box((0.0, 0.95, 0.76), (2.0, 1.0, 0.80), walnut))
    parts.append(cm.box((0.0, -0.95, 0.76), (0.05, 0.95, 0.80), walnut))
    parts.append(cm.box((1.95, -0.95, 0.76), (2.0, 0.95, 0.80), walnut))
    parts.append(cm.box((0.05, -0.95, 0.76), (1.95, 0.95, TOP), felt))
    # a gold line round the felt, a hand in from the rim
    e, w, y0 = 0.12, 0.008, TOP + 0.0002
    for lo, hi in (((e, -1 + e), (2 - e, -1 + e + w)), ((e, 1 - e - w), (2 - e, 1 - e)),
                   ((e, -1 + e), (e + w, 1 - e)), ((2 - e - w, -1 + e), (2 - e, 1 - e))):
        parts.append(cm.box((lo[0], lo[1], TOP - 0.001), (hi[0], hi[1], y0), gold))
    # where the stock and the discards lie: a shade lighter, under a card's size
    for u in ((-STOCK_U, STOCK_U) if marks else ()):
        parts.append(cm.box((1 + u - CW / 2 - 0.012, -CH / 2 - 0.012, TOP - 0.001),
                            (1 + u + CW / 2 + 0.012, CH / 2 + 0.012, y0), mark))
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    t = bpy.context.active_object
    t.name = "table"
    return t


def make():
    cm.clear()
    cm.export(table(), os.path.join(cm.MOD, "table.gltf"))
    # mods/french's: the same table in blue felt, nothing marked on it
    cm.clear()
    cm.export(table((0.05, 0.13, 0.30), marks=False), os.path.join(cm.ROOT, "mods", "french", "table.gltf"))
    for n in range(1, 54):
        cm.clear()
        cm.export(cm.card(f"card{n}", f"f{n}.png", "back.png"), os.path.join(cm.MOD, f"card{n}.gltf"))
    cm.clear()
    cm.export(cm.card("back", "back.png", "back.png"), os.path.join(cm.MOD, "back.gltf"))


if __name__ == "__main__":
    make()
