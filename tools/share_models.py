#!/usr/bin/env python3
"""The models and sounds that more than one mod has: copied from the mod that makes them.

A mod's files are sent to whoever joins, and only a script may be a link out of the mod (src/modpack/
mod_package.cpp), so what two mods both show is in both, the same. After one of these is made again (make_morsalto.py,
the people of games/soglia) run this; --check says what is not the same, and changes nothing.

    python3 tools/share_models.py [--check]
"""
import filecmp
import glob
import os
import shutil
import sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOGLIA, WEDDING, SECCA = "games/soglia/mods/soglia", "mods/wedding", "games/secca/mods/secca"
CIMITERO = "games/cimitero/mods/cimitero"
LAB, MICCIA = "games/laboratorio/mods/laboratorio", "mods/miccia"
PEOPLE = ("lisandra", "tobia", "vela", "pepe", "bruno")
LOOKS = [(part, look) for part, other in (("eyes", "shut"), ("mouth", "open")) for look in ("plain", "happy", "sad", other)]
SHARED = [
    # The ship, at every level of each part.
    (SECCA, SOGLIA, ["morsalto_*_[123].gltf", "morsalto_*_[123].png", "morsalto_*_[123]*.bin"]),
    # And what is left of others like her.
    (SECCA, SOGLIA, [f"relitto{rig}.{kind}" for rig in ("", "_vele") for kind in ("gltf", "png", "bin")]),
    # The lab coat.
    (SECCA, SOGLIA, ["camice*.gltf", "camice*.bin"]),
    (SECCA, WEDDING, ["camice.gltf", "camice.bin"]),
    # What stands among the graves.
    (CIMITERO, SOGLIA, [f"{name}.{kind}" for name in ("gargoyle", "sposa_pietra", "campana", "bara", "scheletro", "scudiero", "spettro") for kind in ("gltf", "bin")] + ["gargoyle_*.png", "sposa_pietra_*.png", "sposa_pietra_[0-9].bin", "campana_*.png", "bara_*.png", "scheletro_*.png", "scudiero_*.png", "spettro_*.png", "sposa_invoca.ogg"]),
    # The guests, their faces, and what is left of the two; the bride herself is make_sposa.py's.
    (SOGLIA, WEDDING, ["lisandra*.bin", "tobia.gltf", "tobia*.bin", "vela.gltf", "vela*.bin", "flotta_vela.bin", "pepe.gltf", "pepe_2cm*.bin",
                       "bruno.gltf", "bruno_[0-9].bin", "famiglia_*.bin", "morte.gltf", "morte*.bin", "dado.gltf", "dado.bin", "dado_tiro.bin", "dado_cubes.png",
                       "falce.bin", "falce_held.gltf", "bomb_held.gltf", "bomb_held_0.bin", "campana.ogg", "botto.ogg"]
     + [f"{who}_{part}_{look}.gltf" for who in PEOPLE for part, look in LOOKS]),
    # Pepe and Bruno, for the worlds where mods/miccia has them; and the number of the bomb in words (a script, but a world's
    # code for its players takes no links).
    (SOGLIA, MICCIA, ["pepe.gltf", "pepe_2cm_*.bin", "bruno.gltf", "bruno_[0-9].bin", "famiglia_pepe.bin", "famiglia_bruno.bin", "bomb_held.gltf",
                      "bomb_held_0.bin", "pepe_eyes_*.gltf", "pepe_mouth_*.gltf", "bruno_eyes_*.gltf", "bruno_mouth_*.gltf"]),
    (SOGLIA, LAB, ["pepe.gltf", "pepe_2cm_*.bin", "bruno.gltf", "bruno_[0-9].bin", "famiglia_pepe.bin", "famiglia_bruno.bin"]),
    (LAB, MICCIA, ["passo_pepe.ogg", "passo_bruno.ogg"]),
    (MICCIA, LAB, ["numero.luau"]),
    (MICCIA, SOGLIA, ["numero.luau"]),
    # The graveyard's and the wasteland's screen.luau is the laboratory's, and asks for it.
    (MICCIA, CIMITERO, ["numero.luau"]),
    (MICCIA, "games/wasteland/mods/wasteland", ["numero.luau"]),
]


def main():
    check, wrong = "--check" in sys.argv, 0
    for source, to, names in SHARED:
        for pattern in names:
            found = sorted(glob.glob(os.path.join(HERE, source, pattern)))
            if not found:
                sys.exit(f"{source}/{pattern}: nothing there")
            for path in found:
                target = os.path.join(HERE, to, os.path.basename(path))
                if os.path.isfile(target) and not os.path.islink(target) and filecmp.cmp(path, target, shallow=False):
                    continue
                wrong += 1
                print(os.path.relpath(target, HERE))
                if not check:
                    if os.path.lexists(target):
                        os.remove(target)
                    shutil.copyfile(os.path.realpath(path), target)
    sys.exit(1 if check and wrong else 0)


if __name__ == "__main__":
    main()
