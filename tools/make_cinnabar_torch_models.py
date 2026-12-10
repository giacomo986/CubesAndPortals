# The cinnabar torch's models, for mods/cinnabar: mods/torches' own torch
# (tools/make_torch_models.py) recoloured -- a cinnabar head and a red flame
# lit, a dull red ember out -- so it reads as a torch, and a red one, standing,
# on a wall and in the hand, not the plain stick it was (a cube in the hand: it had no
# _held model). Same meshes, so the .bin files are copied as they are. The lit
# ones flicker as the torch does (tools/make_torch_flicker.py, run first); the
# out ones are still.
#
#   python3 tools/make_cinnabar_torch_models.py
import json
import os
import shutil

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "mods", "torches")
OUT = os.path.join(ROOT, "mods", "cinnabar")

LIT = {
    "TorchCoal": ((0.62, 0.07, 0.05), None),
    "TorchFire": ((1.0, 0.16, 0.08), (1.0, 0.16, 0.08)),
    "TorchCore": ((1.0, 0.50, 0.40), (1.0, 0.50, 0.40)),
}
OUT_COLOURS = {
    "TorchCoal": ((0.36, 0.06, 0.05), None),
    "TorchFire": ((0.30, 0.06, 0.05), None),
    "TorchCore": ((0.42, 0.09, 0.07), None),
}


def recolour(src, dst, colours):
    with open(os.path.join(SRC, src + ".gltf")) as f:
        g = json.load(f)
    for m in g.get("materials", []):
        if m.get("name") in colours:
            rgb, glow = colours[m["name"]]
            m.setdefault("pbrMetallicRoughness", {})["baseColorFactor"] = [*rgb, 1.0]
            if glow:
                m["emissiveFactor"] = list(glow)
            else:
                m.pop("emissiveFactor", None)
            m["name"] = "Cinnabar" + m["name"]
    if colours is OUT_COLOURS:
        # Out, the flame does not move (tools/make_torch_flicker.py gave the
        # torch a clip): no clip and no skin, so the cells are drawn as still.
        g.pop("animations", None)
        g.pop("skins", None)
        for n in g.get("nodes", []):
            n.pop("skin", None)
        for sc in g.get("scenes", []):
            sc["nodes"] = [k for k in sc["nodes"] if "mesh" in g["nodes"][k]]
        for mesh in g.get("meshes", []):
            for prim in mesh["primitives"]:
                prim["attributes"].pop("JOINTS_0", None)
                prim["attributes"].pop("WEIGHTS_0", None)
    for b in g.get("buffers", []):
        shutil.copyfile(os.path.join(SRC, b["uri"]), os.path.join(OUT, b["uri"]))   # lit and out share one
    with open(os.path.join(OUT, dst + ".gltf"), "w") as f:
        json.dump(g, f, separators=(",", ":"))


recolour("torch", "torch", LIT)
recolour("torch", "torch_off", OUT_COLOURS)
recolour("torch_held", "torch_held", LIT)
recolour("torch_wall", "torch_wall", LIT)
recolour("torch_wall", "torch_wall_off", OUT_COLOURS)
