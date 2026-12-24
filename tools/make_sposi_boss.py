#!/usr/bin/env python3
"""Lisandra as the cemetery fights her, and Death as it finds them after: the bodies of the add-ons of the story with the
clips of boss_clips.py, and the scythe, turned to lie in a fist as every tool here does (along -z), and bigger.

    ADDONS=<the add-ons' folder> tools/make_sposi_boss.py [lisandra|morte|falce|tobia]    (needs nothing but Python)

And Tobia, for his own world (games/wasteland), as he is there: he stands, walks and laughs.

Their faces come with them: worn, since the bodies have none (games/cimitero/mods/cimitero/volti.luau)."""
import json
import os
import shutil
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gltf_compact  # noqa: E402
import make_fight_clips as fight  # noqa: E402
from boss_clips import CLIPS  # noqa: E402

ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "games", "cimitero", "mods", "cimitero")
ADDONS = os.environ.get("ADDONS", os.path.join(ROOT, "..", "CubesAndPortals-addons"))
KEEP = {"idle", "walk", "run", "jump_loop", "death"}
BIG = 1.4                      # the scythe, to the one she carries about in peace


def joined(doc, here, n):
    """The bytes of the file's buffers as they are, each beside the new one for as long as it takes to read them."""
    for i, b in enumerate(doc["buffers"]):
        shutil.copy(os.path.join(here, b["uri"]), os.path.join(OUT, f"{n}_from{i}.bin"))
        b["uri"] = f"{n}_from{i}.bin"


def person(name):
    here = os.path.join(ADDONS, name)
    doc = json.load(open(os.path.join(here, name + ".gltf")))
    joined(doc, here, name)
    doc["animations"] = [a for a in doc["animations"] if a["name"] in KEEP]
    # Room for the new clips: a buffer of their own.
    open(os.path.join(OUT, name + "_from9.bin"), "wb").write(b"\0\0\0\0")
    doc["buffers"].append({"uri": name + "_from9.bin", "byteLength": 4})
    path = os.path.join(OUT, name + ".gltf")
    json.dump(doc, open(path, "w"))
    m = fight.Rig(path)
    fight.OVER_WALK = set()
    fight.dead(m, CLIPS[name])
    gltf_compact.main(path)
    for f in os.listdir(OUT):
        if f.startswith(name + "_from"):
            os.remove(os.path.join(OUT, f))
    for f in sorted(os.listdir(here)):
        if f.startswith((name + "_eyes_", name + "_mouth_")):
            shutil.copy(os.path.join(here, f), os.path.join(OUT, f))
    print(name, [(f, os.path.getsize(os.path.join(OUT, f)) // 1024) for f in sorted(os.listdir(OUT)) if f.startswith(name) and f.endswith((".bin", name + ".gltf"))], "KB")


def groom():
    global OUT
    was, OUT = OUT, os.path.join(ROOT, "games", "wasteland", "mods", "wasteland")
    here = os.path.join(ADDONS, "tobia")
    doc = json.load(open(os.path.join(here, "tobia.gltf")))
    joined(doc, here, "tobia")
    doc["animations"] = [a for a in doc["animations"] if a["name"] in ("idle", "walk", "laugh")]
    path = os.path.join(OUT, "tobia.gltf")
    json.dump(doc, open(path, "w"))
    gltf_compact.main(path)
    for f in os.listdir(OUT):
        if f.startswith("tobia_from"):
            os.remove(os.path.join(OUT, f))
    for f in sorted(os.listdir(here)):
        if f.startswith(("tobia_eyes_", "tobia_mouth_")):
            shutil.copy(os.path.join(here, f), os.path.join(OUT, f))
    shutil.copy(os.path.join(here, "chuckle.ogg"), os.path.join(OUT, "tobia_ride.ogg"))
    print("tobia", [(f, os.path.getsize(os.path.join(OUT, f)) // 1024) for f in sorted(os.listdir(OUT)) if f.startswith("tobia") and f.endswith((".bin", "tobia.gltf"))], "KB")
    OUT = was


def scythe():
    here = os.path.join(ADDONS, "lisandra")
    doc = json.load(open(os.path.join(here, "scythe_held.gltf")))
    data = bytearray(open(os.path.join(here, doc["buffers"][0]["uri"]), "rb").read())
    for prim in {id(p): p for q in doc["meshes"] for p in q["primitives"]}.values():
        for what, k in (("POSITION", BIG), ("NORMAL", 1)):
            a = doc["accessors"][prim["attributes"][what]]
            v = doc["bufferViews"][a["bufferView"]]
            at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
            pts = [struct.unpack_from("<3f", data, at + 12 * i) for i in range(a["count"])]
            pts = [(x * k, z * k, -y * k) for x, y, z in pts]          # up its shaft becomes ahead
            struct.pack_into(f"<{len(pts) * 3}f", data, at, *(c for p in pts for c in p))
            if what == "POSITION":
                a["min"], a["max"] = [min(p[i] for p in pts) for i in range(3)], [max(p[i] for p in pts) for i in range(3)]
    for name in ("falce_held", "falce"):
        doc["buffers"] = [{"uri": "falce.bin", "byteLength": len(data)}]
        json.dump(doc, open(os.path.join(OUT, name + ".gltf"), "w"), separators=(",", ":"))
    open(os.path.join(OUT, "falce.bin"), "wb").write(data)
    print("falce", len(data) // 1024, "KB")


if __name__ == "__main__":
    want = sys.argv[1:] or ["lisandra", "morte", "falce", "tobia"]
    for n in want:
        {"falce": scythe, "tobia": groom}.get(n, lambda: person(n))()
