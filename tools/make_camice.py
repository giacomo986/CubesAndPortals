# The taller copy's lab coat (docs/STORY.md): what he put the fire out with on Vela, who has kept it since.
# White, long, his: on anybody else the sleeves come down over the hands and the hem to the shins.
# In cubes of 2 cm grown out of the body's own, as the armour of games/arpg is
# (make_arpg_gear_cubes.py), so it is worn (core.player_wear, core.render.player) and lies about too.
#
#   flatpak run org.blender.Blender --background --python "$PWD/tools/make_camice.py"
#
# makes games/secca/mods/secca/camice[_<species>].gltf; tools/share_models.py copies it on.
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy   # noqa: E402

import species_cubes as cubes   # noqa: E402
from make_armor_cubes import AROUND, BROW, DOME, ROBOT, ROOT, cells, grown, outline, shell   # noqa: E402
from make_arpg_gear_cubes import LEVEL, rgb   # noqa: E402
from make_species import export, fresh   # noqa: E402
from make_wear_cubes import bodies, tones   # noqa: E402

OUT = os.path.join(ROOT, "games", "secca", "mods", "secca")
COLOURS = {k: v for name, h in {"linen": "e9ecef", "shade": "b9c0c8", "button": "5b6470", "blue": "2f6fd0",
                                "red": "c8352f", "brass": "d9a441", "burnt": "6a5a4c"}.items() for k, v in tones(name, rgb(h)).items()}
HEM = 15


def coat(who, body, parts):
    f, plate = cubes.Figure(), parts["chestplate"]
    linen = "linen"
    trunk, hips = cells(body, "chest", "spine"), cells(body, "hips")
    legs = cells(body, "thigh_L", "thigh_R", "shin_L", "shin_R")
    for bone in ("chest", "spine"):
        f.put(bone, linen, *plate[bone])
    around = hips | {c for c in trunk if c[2] <= 47}
    f.put("hips", linen, *({c for c in shell(around) if 38 <= c[2] <= 44} - legs - cells(body, "spine")))
    # The skirt: a bell round both legs, each half hung from its own, open before and slit behind.
    ring = {(c[0], c[1]) for c in hips | legs if c[2] >= 20}
    wide, deep = max(abs(i + 0.5) for i, _ in ring) + 1.5, max(abs(j + 0.5) for _, j in ring) + 1.5
    for k in range(HEM, 40):
        flare = (40 - k) // 6 * 6 * 0.085                 # in steps: fewer faces
        a, b = wide + flare, deep + flare * 0.8
        for i in range(-24, 24):
            for j in range(-20, 20):
                r = (abs(i + 0.5) / a) ** 2.6 + (abs(j + 0.5) / b) ** 2.6
                inner = (abs(i + 0.5) / (a - 1.25)) ** 2.6 + (abs(j + 0.5) / (b - 1.25)) ** 2.6
                if r > 1 or inner <= 1 or (i, j, k) in legs:
                    continue
                if j > 0 and abs(i + 0.5) < 1.5 + (40 - k) // 6 * 0.7 or j < 0 and i in (-1, 0) and k < 30:
                    continue
                f.put("thigh_L" if i < 0 else "thigh_R", linen, (i, j, k))
    for s in "LR":
        bone = "thigh_" + s
        f.paint(bone, "shade", lambda i, j, k: k == HEM)
        f.paint(bone, "burnt", lambda i, j, k: k < HEM + 5 and (i * 7 + j * 13 + k * 5) % 11 < 4 and i < -4)      # the fire
    # Sleeves, wide, and longer than anybody's arms.
    for s in "LR":
        up, fore, hand = (cells(body, b + s) for b in ("upper_arm_", "forearm_", "hand_"))
        arm = up | fore | hand
        out = shell(arm) - arm
        f.put("upper_arm_" + s, linen, *(c for c in shell(up) - arm - trunk if c[2] >= 46))
        f.put("forearm_" + s, linen, *(c for c in out if 32 <= c[2] <= 47))
        f.put("hand_" + s, linen, *(c for c in out if 27 <= c[2] <= 32))
        cuff = {c for c in out if 27 <= c[2] <= 30}
        f.put("hand_" + s, "shade", *(grown({c for c in cuff if c[2] >= 28}, LEVEL) - arm - cuff))
        f.paint("hand_" + s, "burnt", lambda i, j, k: k == 27 and (i + j) % 3 == 0)
    # Lapels, buttons, pockets with what an engineer keeps in them.
    for k in range(54, 66):
        x = 1 + (k - 54) // 2
        for n in (0, 1):
            f.on_front("chest", "shade", (cubes.both(x)[n], k), (cubes.both(x + 1)[n], k), out=1)
    for bone, ks in (("chest", range(54, 66)), ("spine", range(46, 54))):
        f.on_front(bone, "shade", *((-1, k) for k in ks))
    for bone, k in (("chest", 55), ("spine", 51), ("spine", 47)):
        f.on_front(bone, "button", (1, k), (2, k), (1, k + 1), (2, k + 1), out=1)
    f.on_front("chest", "shade", *((i, k) for i in range(-9, -4) for k in range(55, 60) if k == 59 or i in (-9, -5) or k == 55))
    for i, c in ((-8, "blue"), (-7, "red"), (-6, "brass")):
        f.on_front("chest", c, (i, 59), (i, 60), (i, 61), out=1)
    for s in (0, 1):
        f.on_front("thigh_" + "RL"[s], "shade", *((cubes.both(x)[s], k) for x in range(4, 9) for k in (33, 34)), out=1)
    collar = grown({c for c in trunk if c[2] >= 64}, AROUND) - trunk - cells(body, "neck", "head")
    f.put("chest", "shade", *(c for c in collar if 65 <= c[2] <= 67 and abs(c[0] + 0.5) < 7 and (c[1] < 3 or abs(c[0] + 0.5) > 3)))
    return f


def main():
    for who, body in bodies():
        figure = coat(who, body, outline(body, BROW.get(who, 80), DOME.get(who)))
        rig, old = fresh(ROBOT)
        bpy.data.objects.remove(old)
        name = "camice" + ("_" + who if who else "")
        ob = cubes.mesh(rig, name, figure, COLOURS)
        for m in ob.data.materials:
            node = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            node.inputs["Metallic"].default_value, node.inputs["Roughness"].default_value = 0, 0.9
        export(rig, [ob], os.path.join(OUT, name + ".gltf"))


main()
