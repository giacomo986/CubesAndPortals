#!/usr/bin/env python3
"""Lisandra in the other dress, the white one she never collected (mods/wedding).

The body, the clips and the bytes are the graveyard's (games/soglia has a copy): only the colours of the
cloth are other ones, so the model is a .gltf of its own over the same .bin files.

    python3 tools/make_sposa.py    # mods/wedding/sposa.gltf
"""
import json
import os

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FROM = os.path.join(HERE, "games/soglia/mods/soglia/lisandra.gltf")
TO = os.path.join(HERE, "mods/wedding/sposa.gltf")
CLOTH = {
    "gown": "f1ece4", "gown_dark": "d9d1c8", "gown_light": "fbf8f3", "over": "e9e2d9", "over_dark": "cfc5bc",
    "panel": "fdfbf7", "panel_dark": "e6ded4", "lace": "ffffff", "void": "f1ece4",
    "veil": "f6f4f8", "veil_dark": "e2dfe8", "veil_light": "ffffff", "boot": "eee6dc", "boot_dark": "d6cbc0",
}
SHADE = [0.95, 0.98, 1.0]       # the three tones of a cube's colour, as the model has them


def main():
    d = json.load(open(FROM))
    for m in d["materials"]:
        name, tone = m["name"].removeprefix("lisandra_").rsplit("_", 1)
        if name not in CLOTH:
            continue
        rgb = [int(CLOTH[name][i:i + 2], 16) / 255 * SHADE[int(tone) % 3] for i in (0, 2, 4)]
        m["pbrMetallicRoughness"]["baseColorFactor"] = rgb + [1]
    with open(TO, "w") as f:
        json.dump(d, f, separators=(",", ":"))


if __name__ == "__main__":
    main()
