#!/usr/bin/env python3
"""mods/gravity's pictures, models and sounds, all beside its init.luau, so that
the test chambers, with textures of their own, have them too: the panel's face
(32 px, one for all six sides); the boots' icon; the boots as the iron ones of
mods/armor in another metal, their edges and rivets alight -- run it again
after tools/make_armor_cubes.py; and the two sounds, taking hold and letting
go, synthesised.

    python3 tools/make_gravity_assets.py
"""
import json
import math
import os
import random
import shutil
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_weather_sounds import ROOT, RATE, write  # noqa: E402

MOD = os.path.join(ROOT, "mods", "gravity")
ARMOR = os.path.join(ROOT, "mods", "armor")

# The boots' metals: iron's name, this one's colour, and whether it glows.
METALS = {"base": ("2f3647", False), "dark": ("1f2430", False), "light": ("454f66", False),
          "trim": ("3fe0ff", True), "rivet": ("a8f4ff", True)}


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def panel(rng):
    """A dark plate with a lit ring and four ticks pointing at its middle: the
    same whichever way it is walked on."""
    img = Image.new("RGB", (32, 32))
    for y in range(32):
        for x in range(32):
            dx, dy = abs(x - 15.5), abs(y - 15.5)
            far, near = max(dx, dy), min(dx, dy)
            k = rng.uniform(0.94, 1.06)
            if far > 15:
                c = (26, 34, 46)
            elif far > 14:
                c = (96, 116, 138)
            elif 10 < far < 12 and near < 11.6:
                c = (110, 240, 255)
            elif 9 < far < 13 and near < 12:
                c = (44, 140, 176)
            elif near < 1 and 3 < far < 9:
                c = (205, 252, 255)
            elif near < 2.4 - (far - 3) * 0.3 and 3 < far < 7:
                c = (90, 220, 245)
            else:
                c = (46, 64, 86)
            img.putpixel((x, y), tuple(max(0, min(255, int(v * k))) for v in c))
    return img


RAMP = ("151923", "1f2430", "2f3647", "454f66", "3fe0ff")


def icon(ramp=RAMP):
    """The iron boots' icon, each shade of grey for the metal as bright."""
    img = Image.open(os.path.join(ROOT, "assets", "textures", "armor_iron_boots.png")).convert("RGBA")
    greys = sorted({sum(p[:3]) for p in img.getdata() if p[3] > 0})
    ramp = [rgb(c) for c in ramp]
    out = Image.new("RGBA", img.size)
    for y in range(img.height):
        for x in range(img.width):
            p = img.getpixel((x, y))
            if p[3] == 0:
                continue
            i = greys.index(sum(p[:3])) * (len(ramp) - 1) / max(1, len(greys) - 1)
            out.putpixel((x, y), ramp[int(round(i))] + (p[3],))
    return out


def boots(name, to, metals=METALS, mod=MOD, called="Gravity_"):
    with open(os.path.join(ARMOR, name + ".gltf")) as f:
        g = json.load(f)
    for m in g["materials"]:
        kind = m["name"].split(".")[0].rsplit("_", 1)[1]
        colour, lit = metals[kind]
        m["name"] = called + kind
        m["pbrMetallicRoughness"]["baseColorFactor"] = [round(v / 255, 4) for v in rgb(colour)] + [1]
        if lit:
            m["emissiveFactor"] = [round(v / 255, 4) for v in rgb(colour)]
    shutil.copyfile(os.path.join(ARMOR, name + ".bin"), os.path.join(mod, to + ".bin"))
    g["buffers"][0]["uri"] = to + ".bin"
    with open(os.path.join(mod, to + ".gltf"), "w") as f:
        json.dump(g, f, separators=(",", ":"))


def hum(up):
    """Half a second of a low note sliding a fifth up or down, a breath over it."""
    rng, out, phase, soft = random.Random(9 if up else 10), [], 0.0, 0.0
    n = int(0.55 * RATE)
    for i in range(n):
        t = i / n
        slide = t if up else 1 - t
        phase += 2 * math.pi * (95 + 75 * slide) / RATE
        soft += (rng.uniform(-1, 1) - soft) * (0.03 + 0.10 * slide)
        swell = min(1.0, t / 0.12) * (1 - t) ** 1.6
        out.append(swell * (0.55 * math.sin(phase) + 0.22 * math.sin(2.01 * phase) + 0.9 * soft))
    return out


def main():
    os.makedirs(MOD, exist_ok=True)
    panel(random.Random(98)).save(os.path.join(MOD, "gravity_panel.png"))
    icon().save(os.path.join(MOD, "gravity_boots.png"))
    boots("iron_boots", "boots")
    boots("iron_boots_held", "boots_held")
    for who in ("human", "woman", "mole", "frog"):
        boots("iron_boots_" + who, "boots_" + who)
    write(hum(True), os.path.join(MOD, "hold.ogg"))
    write(hum(False), os.path.join(MOD, "let_go.ogg"))


if __name__ == "__main__":
    main()
