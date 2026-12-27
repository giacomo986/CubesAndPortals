#!/usr/bin/env python3
"""The two signs of mods/marks, made of cubes: an exclamation mark and a question mark, gold with a dark edge, their
foot at 0 and lit by themselves, so that they are read by night too.

    tools/make_marks.py        (needs Python and PIL)"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_veicoli as maker  # noqa: E402

maker.OUT = os.path.join(os.path.dirname(maker.HERE), "mods", "marks")
maker.COLOURS = {"gold": "ffc928", "gold_light": "ffe88a", "gold_dark": "d98a12", "edge": "5a3206"}
maker.GLOW = tuple(maker.COLOURS)

NEW = """
..####..
.######.
.######.
.######.
.######.
.######.
..####..
..####..
..####..
..####..
..####..
........
........
..####..
.######.
.######.
..####..
"""
NEXT = """
...######...
..########..
.##########.
.####..####.
.###....###.
.###....###.
.......####.
......####..
.....####...
....####....
....###.....
............
............
....###.....
...#####....
...#####....
....###.....
"""


def sign(rows):
    rows = rows.split()
    high, wide = len(rows), len(rows[0])
    on = {(x, high - 1 - y) for y, r in enumerate(rows) for x, c in enumerate(r) if c == "#"}

    def make(f):
        round_ = {(x + a, z + b) for x, z in on for a in (-1, 0, 1) for b in (-1, 0, 1)} - on
        for x, z in round_:                                                     # the edge, thinner than the sign
            for y in range(-2, 2):
                f.put("a", "edge", (x - wide // 2, y, z + 1))
        for x, z in on:
            for y in range(-3, 3):
                colour = "gold_light" if (x, z + 1) not in on else "gold_dark" if (x, z - 1) not in on else "gold"
                f.put("a", colour, (x - wide // 2, y, z + 1))
    return make


if __name__ == "__main__":
    os.makedirs(maker.OUT, exist_ok=True)
    maker.write("new", sign(NEW), .036, False)
    maker.write("next", sign(NEXT), .036, False)
