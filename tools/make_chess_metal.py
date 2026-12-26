#!/usr/bin/env python3
# The chess pieces in metal (mods/chess): {w,b}_<kind>_metal.gltf beside each
# {w,b}_<kind>.gltf, white in silver and black in dark steel. The same shapes:
# each reads the .bin of the piece it is made from, and only its material is
# its own. A material named metal_* is drawn with reflections (model_render.cpp).
#
#   python3 tools/make_chess_metal.py      # after tools/make_chess_models.py
import json
import os

MOD = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mods", "chess")
METAL = {"w": ("metal_silver", (0.95, 0.94, 0.90)), "b": ("metal_steel", (0.21, 0.24, 0.31))}

for side, (name, rgb) in METAL.items():
    for kind in "pnbrqkmdo":
        with open(os.path.join(MOD, f"{side}_{kind}.gltf")) as f:
            g = json.load(f)
        assert len(g["materials"]) == 1, f"{side}_{kind}: one material expected"
        g["materials"][0] = {
            "doubleSided": True,
            "name": name,
            "pbrMetallicRoughness": {"baseColorFactor": [*rgb, 1], "metallicFactor": 1, "roughnessFactor": 0.2},
        }
        with open(os.path.join(MOD, f"{side}_{kind}_metal.gltf"), "w") as f:
            json.dump(g, f, indent="\t", separators=(",", ":"))
            f.write("\n")
