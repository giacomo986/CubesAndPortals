#!/usr/bin/env python3
"""The few pictures of the Secca (games/secca/textures): planks grey with salt, and the lamp's burner as an item.

    tools/make_secca_textures.py"""
import os
import random

from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "games", "secca", "textures")
N = 16
rng = random.Random(9)
os.makedirs(OUT, exist_ok=True)
im = Image.new("RGB", (N, N))
for y in range(N):
    tone = random.Random(y // 4).uniform(.82, 1.12)
    for x in range(N):
        k = tone * rng.uniform(.9, 1.08) * (.55 if y % 4 == 3 else 1) * (.7 if (x + y // 4 * 7) % 16 == 0 else 1)
        im.putpixel((x, y), tuple(int(c * k) for c in (104, 82, 60)))
for name in ("asse", "asse_mezza", "asse_alta"):
    im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, f"secca_{name}.png"))
lamp = Image.new("RGBA", (N, N))
for y in range(N):
    for x in range(N):
        d = abs(x - 7.5)
        c = None
        if y in (2, 11) and d < 5 or y in (3, 12) and d < 4:
            c = (196, 150, 70)
        elif 3 < y < 11 and d < 3:
            c = (255, 226, 150) if d < 1.6 else (255, 190, 90)
        elif 3 < y < 11 and 3 <= d < 4:
            c = (150, 108, 52)
        elif 12 < y < 15 and d < 1.6:
            c = (84, 88, 96)
        if c:
            lamp.putpixel((x, y), (*c, 255))
lamp.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, "secca_chiave_faro.png"))
