#!/usr/bin/env python3
# Run from the repository root: python3 tools/make_copper_models.py
# Copper models and icons, retinted from the iron ones.
import json, os, shutil, colorsys
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
COPPER = {"Iron": ("Copper", [0.86, 0.52, 0.32]), "DarkIron": ("DarkCopper", [0.45, 0.24, 0.14]),
          "Armor_iron": ("Armor_copper", [0.84, 0.50, 0.30]), "Armor_iron_trim": ("Armor_copper_trim", [0.50, 0.27, 0.15])}
def gltf(d, src, dst):
    g = json.load(open(os.path.join(d, src + ".gltf")))
    for m in g.get("materials", []):
        base = m["name"].split(".")[0]
        if base in COPPER:
            n, c = COPPER[base]
            m["name"] = n
            m["pbrMetallicRoughness"]["baseColorFactor"] = c + [1]
    for b in g["buffers"]:
        assert b["uri"] == src + ".bin"
        b["uri"] = dst + ".bin"
    shutil.copyfile(os.path.join(d, src + ".bin"), os.path.join(d, dst + ".bin"))
    json.dump(g, open(os.path.join(d, dst + ".gltf"), "w"), separators=(",", ":"))
def icon(src, dst):
    im = Image.open(os.path.join(ROOT, "assets/textures", src)).convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0: continue
            h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
            if s < 0.18:   # the metal's greys; the wood keeps its colour
                h2, s2 = 0.06, 0.62
                nr, ng, nb = colorsys.hls_to_rgb(h2, min(l * 0.92, 0.12 + 0.62 * l), s2 if l > 0.08 else 0)
                px[x, y] = (round(nr * 255), round(ng * 255), round(nb * 255), a)
    im.save(os.path.join(ROOT, "assets/textures", dst))
for k in ["pick", "axe", "shovel", "sword", "hoe"]:
    gltf(os.path.join(ROOT, "mods/furnace"), f"iron_{k}_held", f"copper_{k}_held")
    icon(f"furnace_iron_{k}.png", f"furnace_copper_{k}.png")
for p in ["helmet", "chestplate", "leggings", "boots"]:
    gltf(os.path.join(ROOT, "mods/armor"), f"iron_{p}", f"copper_{p}")
    gltf(os.path.join(ROOT, "mods/armor"), f"iron_{p}_held", f"copper_{p}_held")
    icon(f"armor_iron_{p}.png", f"armor_copper_{p}.png")
print("ok")
