#!/usr/bin/env python3
"""mods/falls' pictures and models, beside its init.luau for the worlds with
textures of their own: the boots that fall for nothing, the iron ones of
mods/armor in leather with a thick pale sole -- run it again after
tools/make_armor_cubes.py.

    python3 tools/make_falls_assets.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_gravity_assets import boots, icon  # noqa: E402
from make_weather_sounds import ROOT  # noqa: E402

MOD = os.path.join(ROOT, "mods", "falls")
LEATHER = {"base": ("7a5236", False), "dark": ("efe6d2", False), "light": ("94683f", False),
           "trim": ("ffb92e", False), "rivet": ("f7f0e0", False)}


def main():
    os.makedirs(MOD, exist_ok=True)
    icon(("4a2f1c", "8a5a35", "b07a48", "efe6d2", "ffb92e")).save(os.path.join(MOD, "falls_boots.png"))
    boots("iron_boots", "boots", LEATHER, MOD, "Falls_")
    boots("iron_boots_held", "boots_held", LEATHER, MOD, "Falls_")
    for who in ("human", "woman", "mole", "frog"):
        boots("iron_boots_" + who, "boots_" + who, LEATHER, MOD, "Falls_")


if __name__ == "__main__":
    main()
