#!/usr/bin/env python3
"""The pictures of the threshold (games/soglia/textures): the last enemy's skin, seams and core, the ring's
stone, and the blocks of the worlds it has eaten, taken from those worlds and dimmed.

    tools/make_soglia_textures.py"""
import os
import random

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "games", "soglia", "textures")
os.makedirs(OUT, exist_ok=True)
N = 16


def save(name, dot):
    im = Image.new("RGB", (N, N))
    for y in range(N):
        for x in range(N):
            im.putpixel((x, y), tuple(max(0, min(255, int(c))) for c in dot(x, y)))
    im.resize((32, 32), Image.NEAREST).save(os.path.join(OUT, f"soglia_{name}.png"))


def stone(colour, seed, rough, rim):
    rng = random.Random(seed)
    grain = [[rng.uniform(1 - rough, 1 + rough) for _ in range(N)] for _ in range(N)]

    def dot(x, y):
        k = grain[y // 2 * 2][x // 2 * 2] * .6 + grain[y][x] * .4
        if x == 0 or y == 0:
            k *= 1 + rim          # each cube's edge catches a little light: it is made of cubes, and shows it
        if x == N - 1 or y == N - 1:
            k *= 1 - rim
        return [c * k for c in colour]
    return dot


def seam(x, y):
    k = 1 - min(1, abs((x + (y * 7 // 5) % 5) % 8 - 4) / 4)
    return 96 + 120 * k * k, 34 + 74 * k * k, 170 + 85 * k


def core(x, y):
    d = max(abs(x - 7.5), abs(y - 7.5)) / 7.5
    k = 1.12 - .5 * d * d
    return 255 * k, 196 * k, 78 * k * k


save("pelle", stone((58, 42, 84), 3, .22, .35))
save("pelle_b", stone((30, 22, 44), 4, .2, .25))
save("vena", seam)
save("nocciolo", core)
save("pietra", stone((52, 48, 62), 5, .16, .18))
save("pietra_b", stone((38, 35, 48), 6, .2, .18))
save("riga", lambda x, y: [c * (1.0 - .35 * (max(abs(x - 7.5), abs(y - 7.5)) / 7.5) ** 2) for c in (118, 84, 196)])
EATEN = {
    "camera": ("games/chambers/textures/chambers_core_panel.png", .92),
    "parati": ("games/backrooms/textures/backrooms_wallpaper.png", .9),
    "moquette": ("games/backrooms/textures/backrooms_carpet.png", .9),
    "brace": ("games/inferno/textures/inferno_bricks.png", 1.15),
    "prato": ("assets/textures/core_grass_top.png", .95),
    "terra": ("assets/textures/core_dirt.png", .9),
    # The seven worlds it is fought in.
    "assi": ("assets/textures/woods_spruce_planks.png", 1.0),
    "albero": ("assets/textures/woods_dark_oak_planks.png", 1.0),
    "mattone": ("assets/textures/ruins_mossy_brick.png", 1.0),
    "lava": ("games/inferno/textures/inferno_lava.png", 1.0),
    "erba": ("games/cimitero/textures/cimitero_erba_top.png", 1.0),
    "lapide": ("games/cimitero/textures/cimitero_marmo.png", .95),
    "ghiaia": ("games/cimitero/textures/cimitero_ghiaia.png", 1.0),
    "sabbia": ("games/wasteland/textures/wasteland_sabbia.png", 1.0),
    "asfalto": ("games/wasteland/textures/wasteland_asfalto.png", 1.0),
    "ruggine": ("games/wasteland/textures/wasteland_ruggine.png", 1.0),
    "pannello": ("games/laboratorio/textures/laboratorio_pannello.png", 1.0),
    "pavimento": ("games/laboratorio/textures/laboratorio_pavimento.png", 1.0),
    "cemento": ("games/wasteland/textures/wasteland_cemento.png", .8),
    # What the graveyard is built of (cimi_pianta.luau).
    "ardesia": ("games/cimitero/textures/cimitero_ardesia.png", 1.25),
    "marmo_scuro": ("games/cimitero/textures/cimitero_marmo_scuro.png", 1.1),
    "mattoni": ("games/cimitero/textures/cimitero_mattoni.png", 1.1),
    "teschio": ("games/cimitero/textures/cimitero_teschio.png", .9),
    "croce": ("games/cimitero/textures/cimitero_croce.png", 1.0),
    "stele": ("games/cimitero/textures/cimitero_stele.png", .55),
    "ringhiera_x": ("games/cimitero/textures/cimitero_ringhiera_x.png", 1.4),
    "ringhiera_z": ("games/cimitero/textures/cimitero_ringhiera_z.png", 1.4),
    "vetro_oro": ("games/cimitero/textures/cimitero_vetro_oro.png", 1.0),
    "vetro_viola": ("games/cimitero/textures/cimitero_vetro_viola.png", 1.0),
    "cipresso": ("games/cimitero/textures/cimitero_cipresso.png", 1.0),
    "tronco": ("games/cimitero/textures/cimitero_tronco.png", 1.0),
    "tappeto": ("games/cimitero/textures/cimitero_tappeto.png", 1.0),
    "nuvola": ("games/platformer/textures/platformer_cloud.png", 1.0),
}
for name, (path, k) in EATEN.items():
    im = Image.open(os.path.join(ROOT, path)).convert("RGB")
    im = im.crop((0, 0, im.width, im.width))   # one frame, of those that move
    im.point(lambda v, k=k: min(255, int(v * k))).save(os.path.join(OUT, f"soglia_{name}.png"))
