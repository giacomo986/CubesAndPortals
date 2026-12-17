"""The question mark of mods/keys: a "?" of cubes, gold and glowing, that
hangs over the plaza where a player wakes (core.show_item) and, walked
through, shows the opening page again. Five by seven cubes, as big as a key
(tools/make_held_models.py: metres of the 1.357 robot, about the fist).

    python3 tools/make_keys_question.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gltf_boxes  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")

GLYPH = [          # top row first
    ".XXX.",
    "X...X",
    "....X",
    "...X.",
    "..X..",
    ".....",
    "..X..",
]
CELL = 0.026
DEPTH = 0.03
GOLD = (0.98, 0.80, 0.22)
GLOW = (0.55, 0.42, 0.08)


def main():
    rows = len(GLYPH)
    cols = len(GLYPH[0])
    x_mid = cols * CELL / 2
    y_low = -0.02
    tris = []
    for r, line in enumerate(GLYPH):
        for c, ch in enumerate(line):
            if ch != "X":
                continue
            x0 = c * CELL - x_mid
            y0 = y_low + (rows - 1 - r) * CELL
            tris += gltf_boxes.box((x0, y0, -DEPTH / 2), (x0 + CELL, y0 + CELL, DEPTH / 2))
    out = os.path.join(ROOT, "mods", "keys", "question_held.gltf")
    gltf_boxes.write(out, [(GOLD, tris, GLOW)], "tools/make_keys_question.py")
    print("wrote", os.path.relpath(out, ROOT))


if __name__ == "__main__":
    main()
