#!/usr/bin/env python3
"""mods/parts' pictures and held models: plates, an iron gear, a copper coil,
a valve and a gauge.

The pictures are drawn by rule on the 16 grid, outlined and doubled to 32 px
into assets/textures (parts_<item>.png), as tools/make_oil_textures.py draws
its own. The held models are written rather than modelled
(tools/gltf_boxes.py), in the hand's terms of tools/make_held_models.py: the
origin the middle of the fist, +Y out of the hand, a flat thing in XY facing
+Z, sizes in metres of the robot (a held block is 0.16 across).

From fixed seeds, so running it again makes the same files.

    python3 tools/make_parts.py
"""
import math
import os
import random
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gltf_boxes import box, circle, prism, ring, turn, write  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
TEX = os.path.join(ROOT, "assets", "textures")
MOD = os.path.join(ROOT, "mods", "parts")

IRON = (150, 156, 164)
COPPER = (196, 112, 64)
BRASS = (200, 164, 74)
RED = (178, 40, 32)
DIAL = (236, 232, 218)
OUTLINE = (24, 22, 26)


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3])


def f(c):
    return tuple(v / 255.0 for v in c)


# ---------------------------------------------------------------- pictures

def canvas():
    return Image.new("RGBA", (16, 16), (0, 0, 0, 0))


def outline(img):
    """A dark line round whatever is drawn, as the other icons have."""
    out = img.copy()
    for y in range(16):
        for x in range(16):
            if img.getpixel((x, y))[3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < 16 and 0 <= ny < 16 and img.getpixel((nx, ny))[3] > 0:
                        out.putpixel((x, y), (*OUTLINE, 255))
                        break
    return out


def save(img, name):
    outline(img).resize((32, 32), Image.NEAREST).save(os.path.join(TEX, name + ".png"))


def put(img, x, y, c):
    if 0 <= x < 16 and 0 <= y < 16:
        img.putpixel((x, y), (*c, 255))


def plate_icon(metal, rng):
    img = canvas()
    for y in range(3, 13):
        for x in range(2, 14):
            k = rng.uniform(0.95, 1.04) * (1.12 - 0.2 * (x + y - 5) / 20)
            if x == 2 or y == 3:
                k = 1.3
            elif x == 13 or y == 12:
                k = 0.6
            put(img, x, y, shade(metal, k))
    for x, y in ((4, 5), (11, 5), (4, 10), (11, 10)):   # rivets
        put(img, x, y, shade(metal, 1.45))
        put(img, x + 1, y + 1, shade(metal, 0.7))
    return img


def gear_icon(rng):
    img = canvas()
    for y in range(16):
        for x in range(16):
            dx, dy = x - 7.5, y - 7.5
            r = math.hypot(dx, dy)
            a = math.atan2(dy, dx)
            tooth = math.cos(a * 8) > 0.2
            if (r < 5.2 or (tooth and r < 7.2)) and r > 1.6:
                k = rng.uniform(0.95, 1.04) * (1.15 - 0.3 * (dx + dy + 10) / 20)
                if 2.6 < r < 3.4:
                    k *= 0.78                        # the hub's groove
                put(img, x, y, shade(IRON, k))
    return img


def coil_icon(rng):
    img = canvas()
    for i in range(5):                                 # five turns, leaning
        cy = 3 + i * 2.4
        for x in range(3, 13):
            t = (x - 3) / 9.0
            y = int(round(cy + math.sin(t * math.pi) * 1.4))
            k = 1.25 if t < 0.5 else 0.85
            put(img, x, y, shade(COPPER, k * rng.uniform(0.96, 1.04)))
            put(img, x, y + 1, shade(COPPER, 0.7))
    for y in range(2, 15):                             # the two ends
        if y < 4:
            put(img, 3, y, shade(COPPER, 1.1))
        if y > 12:
            put(img, 12, y, shade(COPPER, 0.9))
    return img


def valve_icon(rng):
    img = canvas()
    for y in range(9, 14):                             # the body, a pipe through it
        for x in range(1, 15):
            if 5 <= x <= 10 or 10 <= y <= 12:
                k = 1.25 if y == 9 or (y == 10 and not 5 <= x <= 10) else (0.7 if y == 13 or y == 12 else 1.0)
                put(img, x, y, shade(BRASS, k * rng.uniform(0.96, 1.04)))
    for y in range(5, 9):                              # the stem
        put(img, 7, y, shade(IRON, 1.1))
        put(img, 8, y, shade(IRON, 0.8))
    for y in range(16):                                # the wheel, seen from the side and above
        for x in range(16):
            dx, dy = (x - 7.5) / 1.0, (y - 3.5) / 0.55
            r = math.hypot(dx, dy)
            if 4.2 < r < 5.6 or (r < 5 and (abs(dx) < 0.6 or abs(dy) < 0.6)):
                put(img, x, y, shade(RED, 1.2 if dy < 0 else 0.85))
    return img


def gauge_icon(rng):
    img = canvas()
    for y in range(16):
        for x in range(16):
            r = math.hypot(x - 7.5, y - 6.5)
            if r < 4.6:
                put(img, x, y, shade(DIAL, rng.uniform(0.97, 1.02)))
            elif r < 6.2:
                put(img, x, y, shade(COPPER, 1.25 if x + y < 14 else 0.75))
    for i in range(4):                                 # the needle, up to the right
        put(img, 7 + i, 7 - i, RED)
    put(img, 7, 7, OUTLINE)
    for x, y in ((4, 5), (5, 4), (10, 8), (11, 7)):    # ticks
        put(img, x, y, shade(OUTLINE, 2.5))
    put(img, 5, 3, (255, 255, 255))                    # the glass catching the light
    put(img, 4, 4, (255, 255, 255))
    for y in range(13, 16):                            # the stem it screws in by
        put(img, 7, y, shade(BRASS, 1.1))
        put(img, 8, y, shade(BRASS, 0.8))
    return img


# ---------------------------------------------------------------- held models

def move(tris, d):
    return [((p[0] + d[0], p[1] + d[1], p[2] + d[2]), n) for p, n in tris]


def plate_model(metal):
    m = f(metal)
    parts = [(m, box((-0.055, 0.0, -0.006), (0.055, 0.11, 0.006)))]
    rivet = f(shade(metal, 1.3))
    for x, y in ((-0.04, 0.015), (0.04, 0.015), (-0.04, 0.095), (0.04, 0.095)):
        parts.append((rivet, box((x - 0.006, y - 0.006, 0.006), (x + 0.006, y + 0.006, 0.009))))
    return parts


def gear_model():
    teeth, r_in, r_out = 10, 0.046, 0.06
    outline_pts = []
    for i in range(teeth * 4):
        a = 2 * math.pi * i / (teeth * 4)
        r = r_out if i % 4 in (1, 2) else r_in
        outline_pts.append((r * math.cos(a), 0.06 + r * math.sin(a)))
    return [(f(IRON), prism(outline_pts, -0.01, 0.01, (0, 0.06))),
            (f(shade(IRON, 0.7)), prism(circle(0.02, 12, (0, 0.06)), -0.013, 0.013, (0, 0.06))),
            (f(shade(IRON, 0.35)), prism(circle(0.008, 8, (0, 0.06)), -0.0135, 0.0135, (0, 0.06)))]


def coil_model():
    tris = []
    for i in range(5):
        tris += move(turn(ring(0.026, 0.036, -0.004, 0.004, 14), "y"), (0, 0.025 + i * 0.016, 0))
    ends = box((0.026, 0.0, -0.004), (0.036, 0.025, 0.004)) + box((-0.036, 0.09, -0.004), (-0.026, 0.12, 0.004))
    return [(f(COPPER), tris + ends)]


def valve_model():
    body = box((-0.028, 0.0, -0.024), (0.028, 0.05, 0.024))
    pipe = box((-0.05, 0.012, -0.014), (0.05, 0.038, 0.014))
    stem = box((-0.005, 0.05, -0.005), (0.005, 0.09, 0.005))
    wheel = move(turn(ring(0.03, 0.038, -0.004, 0.004, 16), "y"), (0, 0.09, 0))
    spokes = box((-0.032, 0.086, -0.003), (0.032, 0.094, 0.003)) + box((-0.003, 0.086, -0.032), (0.003, 0.094, 0.032))
    return [(f(BRASS), body + pipe), (f(IRON), stem), (f(RED), wheel + spokes)]


def gauge_model():
    c = (0, 0.065)
    return [(f(COPPER), ring(0.036, 0.046, -0.008, 0.008, 18, c) + prism(circle(0.046, 18, c), -0.008, -0.004, c)),
            (f(DIAL), prism(circle(0.036, 18, c), -0.004, 0.002, c)),
            (f(RED), box((-0.002, 0.063, 0.002), (0.026, 0.067, 0.004))),
            ((0.85, 0.93, 1.0, 0.25), prism(circle(0.036, 18, c), 0.006, 0.007, c)),
            (f(BRASS), box((-0.007, 0.0, -0.007), (0.007, 0.022, 0.007)))]


def main():
    os.makedirs(MOD, exist_ok=True)
    icons = {
        "iron_plate": plate_icon(IRON, random.Random(71)),
        "copper_plate": plate_icon(COPPER, random.Random(72)),
        "iron_gear": gear_icon(random.Random(73)),
        "copper_coil": coil_icon(random.Random(74)),
        "valve": valve_icon(random.Random(75)),
        "gauge": gauge_icon(random.Random(76)),
    }
    for name, img in icons.items():
        save(img, f"parts_{name}")
    models = {
        "iron_plate": plate_model(IRON),
        "copper_plate": plate_model(COPPER),
        "iron_gear": gear_model(),
        "copper_coil": coil_model(),
        "valve": valve_model(),
        "gauge": gauge_model(),
    }
    for name, parts in models.items():
        write(os.path.join(MOD, f"{name}_held.gltf"), parts, "tools/make_parts.py")
    print(f"{len(icons)} pictures in assets/textures, {len(models)} held models in mods/parts")


main()
