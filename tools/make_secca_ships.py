#!/usr/bin/env python3
"""What the Secca (games/secca) takes from the story's add-ons (CubesAndPortals-addons): Vela with her faces and two of the
crew. The Morsalto and the wrecks are tools/make_morsalto.py's.

    tools/make_secca_ships.py [the add-ons' folder]"""
import glob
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


take("morsalto", "cannoniere.gltf", "cannoniere_*.bin", "mozzo.gltf", "mozzo_*.bin")
take("vela", "vela.gltf", "vela_[0-9].bin", "vela_eyes_*.gltf", "vela_eyes_*.bin", "vela_mouth_*.gltf", "vela_mouth_*.bin")
