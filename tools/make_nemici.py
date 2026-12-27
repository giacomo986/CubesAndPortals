#!/usr/bin/env python3
"""The enemies of the bride's and the groom's worlds, made: bodies (creatures_nemici.py), clips (nemici_clips.py), files.

    tools/make_nemici.py [NAME ...]         (needs Python and PIL; all of them without a name)

A body is the stone bride's skeleton (games/cimitero) with a few of her clips, new cubes on it and the clips of its own;
then tools/gltf_compact.py. Its wounded twin is the same file with another picture. The ones of the groom's world that can be
harpooned need `tools/make_fight_clips.py trascinato` run after this."""
import json
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import creature_cubes  # noqa: E402
import gltf_compact  # noqa: E402
import make_fight_clips as fight  # noqa: E402
from creatures_nemici import BODIES, THINGS, at  # noqa: E402
from nemici_clips import CLIPS, OVER_WALK  # noqa: E402

ROOT = os.path.dirname(HERE)
CELL = creature_cubes.CUBE              # the cube those bones were measured for
KEEP = {"idle", "walk", "run", "jump_loop", "death"}


def grown(path, k):
    """The bones as much bigger as the body on them is, or a limb turns about a joint that is not its own."""
    doc = json.load(open(path))
    skin = doc["skins"][0]
    top = next(n for n in doc["nodes"] if n.get("name") == "Human_Rig")
    top["scale"] = [v * k for v in top.get("scale", (1, 1, 1))]
    a = doc["accessors"][skin["inverseBindMatrices"]]
    v = doc["bufferViews"][a["bufferView"]]
    uri = os.path.join(os.path.dirname(path), doc["buffers"][v["buffer"]]["uri"])
    data = bytearray(open(uri, "rb").read())
    for n in range(a["count"]):
        at = v.get("byteOffset", 0) + a.get("byteOffset", 0) + 64 * n
        m = list(struct.unpack_from("<16f", data, at))
        struct.pack_into("<16f", data, at, *(x / k for x in m[:12]), *m[12:])      # by columns: the turn, then where it is
    open(uri, "wb").write(data)
    json.dump(doc, open(path, "w"))


def made(name, b):
    path = os.path.join(ROOT, at(b["game"], name)) + ".gltf"
    here = os.path.dirname(path)
    base = os.path.join(ROOT, at("cimitero", "sposa_pietra"))
    doc = json.load(open(base + ".gltf"))
    for n, one in enumerate(doc["buffers"]):
        one["uri"] = os.path.relpath(os.path.join(os.path.dirname(base), one["uri"]), here)
    doc["animations"] = [a for a in doc["animations"] if a["name"] in KEEP]
    json.dump(doc, open(path, "w"))
    size = b.get("size", creature_cubes.CUBE)
    if b.get("twice"):                  # the wounded one's picture first, under the same name
        creature_cubes.write(path, *b["make"](True).done(), here, (), size)
        os.replace(f"{here}/{name}_cubes.png", f"{here}/{b['twice']}_cubes.png")
        json.dump(doc, open(path, "w"))
    creature_cubes.write(path, *b["make"]().done(), here, (), size)
    if abs(size / CELL - 1) > .04:
        grown(path, size / CELL)
    m = fight.Rig(path)
    fight.OVER_WALK = OVER_WALK
    fight.dead(m, CLIPS[b.get("clips", name)])
    gltf_compact.main(path)
    if b.get("twice"):
        whole = open(path).read()
        assert f"{name}_cubes.png" in whole
        open(f"{here}/{b['twice']}.gltf", "w").write(whole.replace(f"{name}_cubes.png", f"{b['twice']}_cubes.png"))
    print(name, [os.path.getsize(f"{here}/{f}") // 1024 for f in sorted(os.listdir(here)) if f in (name + ".bin", name + "_2.bin", name + ".gltf")], "KB")


if __name__ == "__main__":
    want = sys.argv[1:]
    for name, b in BODIES.items():
        if not want or name in want:
            made(name, b)
    for name, (make, game) in THINGS.items():
        if not want or name in want:
            path = os.path.join(ROOT, at(game, name)) + ".gltf"
            creature_cubes.write_rigid(path, *make().done(), os.path.dirname(path))
            print(name)
