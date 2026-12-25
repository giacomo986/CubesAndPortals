#!/usr/bin/env python3
"""What the Secca (games/secca) takes from the story's add-ons (CubesAndPortals-addons): the Morsalto, Vela with her faces and
two of the crew; and, of the same hull and sails, a ship that has burnt, whose colours alone are other ones: the same .bin.

    tools/make_secca_ships.py [the add-ons' folder]"""
import glob
import json
import os
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FROM = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(ROOT), "CubesAndPortals-addons")
OUT = os.path.join(ROOT, "games", "secca", "mods", "secca")


def take(folder, *names):
    for name in names:
        for path in sorted(glob.glob(os.path.join(FROM, folder, name))):
            shutil.copy(path, OUT)


def burnt(source, name):
    g = json.load(open(os.path.join(FROM, "morsalto", source)))
    for m in g["materials"]:
        pbr = m["pbrMetallicRoughness"]
        c = pbr["baseColorFactor"]
        grey = sum(c[:3]) / 3
        k = .34 if any(w in m["name"] for w in ("sail", "sew")) else .42
        rust = (1.12, .98, .88)
        if any(w in m["name"] for w in ("glass", "lamp", "core", "gold")):
            k = .16
        pbr["baseColorFactor"] = [min(1, (c[i] * .45 + grey * .55) * k * rust[i] + .012) for i in range(3)] + [1]
        m["name"] = name + "_" + m["name"]
        m.pop("emissiveFactor", None)
    json.dump(g, open(os.path.join(OUT, name + ".gltf"), "w"), separators=(",", ":"))


take("morsalto", "morsalto.gltf", "morsalto_[0-9].bin", "morsalto_rig.gltf", "morsalto_rig_0.bin", "cannoniere.gltf", "cannoniere_*.bin", "mozzo.gltf", "mozzo_*.bin")
take("vela", "vela.gltf", "vela_[0-9].bin", "vela_eyes_*.gltf", "vela_eyes_*.bin", "vela_mouth_*.gltf", "vela_mouth_*.bin")
burnt("morsalto.gltf", "relitto")
burnt("morsalto_rig.gltf", "relitto_vele")
