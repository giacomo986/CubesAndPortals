#!/usr/bin/env python3
"""The tank's models, for mods/oil: a cell of glass in a steel frame, and the
same with a liquid inside to each of its eight levels -- tank.gltf, and
tank_<liquid>_<level>.gltf for water, lava, crude, milk, fuel and biofuel. Written rather
than modelled (tools/gltf_boxes.py), inside the unit cube with its feet at 0.

The frame is the cell's twelve edges, a sixteenth thick; the glass, a pane
just inside each face, pale and mostly clear; the liquid stands on the floor
of the cell inside the frame, clear of the glass and of the rails (no two faces
on one plane, which flickered), up to level/8 of it. Water is a little clear and
lava glows; crude and water have a paler skin on top, where the light
catches them.

    python3 tools/make_tank_models.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gltf_boxes import box, write  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mods", "oil")

S = 1.0 / 16.0
STEEL = (0.40, 0.43, 0.46)
GLASS = (0.78, 0.90, 0.96, 0.18)
PANE = S / 2          # where the glass stands, in from each face
THIN = 0.006          # how thick it is
# The liquid's walls: inside the frame's posts and rails (S), well clear of the
# glass. Glass and water are drawn from both sides, so a liquid face on the
# glass's inner face -- or on a rail's -- flickered against it (z-fighting).
IN = S + 0.008
LID = 0.004           # a full cell's liquid stops this short of its top

# colour, skin (or None), glow (or None)
LIQUIDS = {
    "water": ((0.16, 0.40, 0.86, 0.78), (0.42, 0.66, 0.97, 0.85), None),
    "lava": ((1.0, 0.42, 0.06), (1.0, 0.78, 0.25), (1.0, 0.45, 0.08)),
    "crude": ((0.07, 0.06, 0.05), (0.26, 0.24, 0.22), None),
    "milk": ((0.95, 0.95, 0.91), None, None),
    "fuel": ((0.85, 0.52, 0.08, 0.85), (0.98, 0.74, 0.30, 0.9), None),
    "biofuel": ((0.48, 0.70, 0.12, 0.85), (0.70, 0.88, 0.35, 0.9), None),
}


def frame():
    tris = []
    for x in (0, 1 - S):
        for z in (0, 1 - S):
            tris += box((x, 0, z), (x + S, 1, z + S))               # posts
    for y in (0, 1 - S):
        for z in (0, 1 - S):
            tris += box((S, y, z), (1 - S, y + S, z + S))           # rails along x
        for x in (0, 1 - S):
            tris += box((x, y, S), (x + S, y + S, 1 - S))           # rails along z
    return tris


def glass():
    a, b = PANE, PANE + THIN
    c, d = 1 - PANE - THIN, 1 - PANE
    lo, hi = S, 1 - S
    return (box((a, lo, lo), (b, hi, hi)) + box((c, lo, lo), (d, hi, hi)) +
            box((lo, lo, a), (hi, hi, b)) + box((lo, lo, c), (hi, hi, d)) +
            box((lo, a, lo), (hi, b, hi)) + box((lo, c, lo), (hi, d, hi)))


def model(liquid=None, level=0):
    parts = [(STEEL, frame()), (GLASS, glass())]
    if liquid:
        colour, skin, glow = LIQUIDS[liquid]
        top = level / 8.0 if level < 8 else 1.0 - LID
        if skin and level < 8:
            parts.append((colour, box((IN, 0, IN), (1 - IN, top - 0.012, 1 - IN)), glow))
            parts.append((skin, box((IN, top - 0.012, IN), (1 - IN, top, 1 - IN)), glow))
        else:
            parts.append((colour, box((IN, 0, IN), (1 - IN, top, 1 - IN)), glow))
    return parts


def main():
    write(os.path.join(OUT, "tank.gltf"), model(), "tools/make_tank_models.py")
    n = 1
    for liquid in LIQUIDS:
        for level in range(1, 9):
            write(os.path.join(OUT, f"tank_{liquid}_{level}.gltf"), model(liquid, level),
                  "tools/make_tank_models.py")
            n += 1
    print(f"{n} tank models in mods/oil")


main()
