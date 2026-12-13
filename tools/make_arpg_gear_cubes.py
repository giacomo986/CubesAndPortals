# What a character of games/arpg wears -- four things for the head, four coats,
# gloves, boots, belts and the amulet -- in cubes of 2 cm, grown out of the
# body's own cubes as the sandbox's armour is (make_armor_cubes.py), so it fits
# the robot and each species and nothing shows through.
#
#   flatpak run org.blender.Blender --background --python "$PWD/tools/make_arpg_gear_cubes.py"
#
# makes games/arpg/mods/arpg_core/gear_<base>[_<species>].gltf; arpg_game dresses
# a player in them (core.player_wear). ONLY="mole robot" makes those bodies'
# alone. What is held is make_arpg_gear_meshy.py's.
#
# The pieces are worn together, so each keeps to its own layer: coats, boots and
# gloves one cube out of the body; the belt two, over a coat's skirt; a hood's
# collar and the amulet's chain two, over a coat. The trim is tint_1: gold on a
# unique and green on a set, by the mod. A thing for the head has a bone named
# `helmet` (hung from the head, nothing on it): under it the client draws no
# hair and no hat (covers_head, src/client/main.cpp).
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import species_cubes as cubes   # noqa: E402
from make_armor_cubes import AROUND, BESIDE, BROW, DOME, ROBOT, ROOT, cells, flat, grown, outline, shell   # noqa: E402
from make_species import export, fresh   # noqa: E402
from make_wear_cubes import ahead, bodies, tones   # noqa: E402

OUT = os.path.join(ROOT, "games", "arpg", "mods", "arpg_core")
SLIT = {"": (73, 78), "frog": (76, 81)}       # the rows of the eyes, (75, 78) but for these
LEVEL = [a for a in BESIDE if a[2] == 0]
rgb = lambda h: tuple(int(h[n:n + 2], 16) / 255 for n in (0, 2, 4))    # noqa: E731
COLOURS = {k: v for name, h in {
    "leather": "8a5230", "hide": "4d3020", "steel": "9fa9b8", "iron": "8d8f93", "chain": "8c9096",
    "cloth": "d3c6a4", "green": "3c7034", "brass": "d9a441", "dark": "22242a", "gem": "2f8cff",
}.items() for k, v in tones(name, rgb(h)).items()}
METAL = {"steel": (0.6, 0.35), "iron": (0.5, 0.5), "chain": (0.5, 0.5), "brass": (0.6, 0.35)}
TRIM = {"cap": "b98a4e", "helm": "b9a06a", "great_helm": "c79a3a", "hood": "5b8f3f", "quilted_armor": "8a5a35",
        "leather_armor": "b99a5a", "chain_mail": "8c2c2c", "plate_mail": "c79a3a", "leather_gloves": "5a3823",
        "chain_gloves": "7a4a2c", "gauntlets": "c79a3a", "boots": "b98a4e", "chain_boots": "7a4a2c",
        "greaves": "c79a3a", "sash": "d9b04a", "belt": "c9a45a", "heavy_belt": "b9bec6", "amulet": "e0ac3c"}


def rings(i, j, k):
    """Chain mail: rows of rings, every other one half a ring along. Two cubes
    to a ring: with one, a coat was near the megabyte a served file may be."""
    return "chain_dark" if (i + j + k // 2 * 2) % 4 < 2 else "chain"


def quilt(i, j, k):
    return "cloth_dark" if k % 5 == 0 or (i + j) % 5 == 0 else "cloth"


# ---- On the head

def head_piece(base, who, body, parts):
    f, head, brow = cubes.Figure(), cells(body, "head"), BROW.get(who, 80)
    lid = {c for c in parts["helmet"]["head"] if c not in head}
    ridge = {c for c in lid if c[0] in (-1, 0) and (c[0], c[1], c[2] + 1) not in lid and c[2] >= brow}
    whole = shell(flat(head) | {(i, j, k) for i, j, k in lid if k >= brow})
    # the lid without the sandbox helmet's crest
    lid = {c for c in lid if c[0] not in (-1, 0) or c[2] < brow + 2 or (c[0] + 2, c[1], c[2]) in lid or (c[0] - 2, c[1], c[2]) in lid}
    front = max(c[1] for c in flat(head) if c[2] >= min(brow, 78))
    side = max(c[0] for c in lid)
    if base == "cap":
        soft = cubes.mottled("leather", 0.4)
        f.put("head", soft, *(c for c in lid if c[2] >= brow - 3 or c[2] >= 70 and c[1] < 3))
        f.paint("head", "leather_dark", lambda i, j, k: i in (-1, 0) and k > brow + 2)               # its seam
        f.paint("head", "cloth", lambda i, j, k: i in (-1, 0) and k > brow + 2 and (j + k) % 3 == 0)
        f.paint("head", "hide", lambda i, j, k: brow <= k < brow + 3)                                 # the strap
        f.on_front("head", "tint_1", *((i, k) for i in range(-3, 3) for k in range(brow - 1, brow + 4)
                                       if i in (-3, 2) or k in (brow - 1, brow + 3)), out=1)
    elif base == "helm":
        f.put("head", cubes.mottled("iron", 0.4), *lid)
        f.paint("head", "iron_dark", lambda i, j, k: brow <= k < brow + 2)
        f.paint("head", "tint_1_light", lambda i, j, k: k == brow and (i + j) % 4 == 0)
        f.paint("head", "tint_1", lambda i, j, k: i in (-2, -1, 0, 1) and k >= brow + 2)
        last = None
        for k in range(brow + 1, brow - 10, -1):                  # the nose guard, as far as a face is flat
            at = [c[1] for c in head if c[0] in (-1, 0) and c[2] == k]
            if not at or last is not None and max(at) > last + 2:
                break
            last = max(at + ([last] if last is not None else []))
            f.box("head", "tint_1", (-1, 1), (max(at) + 1, last + 2), (k, k + 1))
    elif base == "great_helm":
        low, high = SLIT.get(who, (75, 78))
        f.put("head", cubes.mottled("steel", 0.35), *(c for c in (whole | lid) - head if c[2] >= 68))
        eyes = lambda i, j, k: low <= k < high and abs(i + 0.5) < side - 1 and j > 3 and i not in (-1, 0)    # noqa: E731
        for c in [c for c in f.bones["head"] if eyes(*c)]:
            del f.bones["head"][c]
        f.paint("head", "steel_dark", lambda i, j, k: j > 3 and k in (low - 1, high))
        f.paint("head", "dark", lambda i, j, k: j > 3 and 68 < k < low - 2 and abs(i + 0.5) > 2 and i % 3 == 0
                and k % 2 == 0)                                                                       # to breathe
        f.paint("head", "tint_1", lambda i, j, k: k == 68 or i in (-1, 0) and (j > 2 or k > brow + 2))
        f.put("head", "tint_1", *((i, j, k + 1) for i, j, k in f.bones["head"] if i in (-1, 0) and k >= brow
                                  and (i, j, k + 1) not in f.bones["head"] and (i, j, k + 1) not in head))
    else:
        wool = cubes.mottled("green", 0.4)
        cowl = {c for c in whole | lid if c[2] >= 66 and (c[1] < front - 1 or c[2] >= brow)} - head
        out = {c for c in grown(cowl, AROUND) if c[2] >= 66 and c[1] <= front + 2} - head
        # open over the face
        out = {c for c in out if not (c[2] < brow and c[1] > 1 and abs(c[0] + 0.5) < side - 0.5)}
        f.put("head", wool, *out)
        edge = {c for c in out if c[1] > 1 and any((c[0] + a, c[1] + b, c[2] + d) not in out and abs(c[0] + a + 0.5) < side
                                                   and c[2] + d < brow for a, b, d in BESIDE)}
        f.put("head", "tint_1", *(c for c in edge if c[1] >= front - 1 or c[2] < brow))
        top, back = max(c[2] for c in out), min(c[1] for c in out)
        f.tube("head", wool, (top - 8, top - 1), (0, back, 3.0, 2.6), (0, back + 2, 4.5, 4))          # its point
        over = cells(body, "chest", "spine") | cells(body, "neck")                                    # the collar
        collar = grown(grown(grown(over, AROUND), AROUND)) - over - cells(body, "head")   # over a chain, too
        f.put("chest", wool, *(c for c in collar if 61 <= c[2] <= 67 and abs(c[0] + 0.5) < 10))
        f.paint("chest", "green_dark", lambda i, j, k: k in (61, 64))
    return f


# ---- The coats

def coat(base, body, parts):
    f, plate = cubes.Figure(), parts["chestplate"]
    look = {"quilted_armor": quilt, "leather_armor": cubes.mottled("leather", 0.4), "chain_mail": rings,
            "plate_mail": cubes.mottled("steel", 0.35)}[base]
    for bone in ("chest", "spine"):
        f.put(bone, look, *plate[bone])
    thighs = cells(body, "thigh_L", "thigh_R")
    hips, trunk = cells(body, "hips"), cells(body, "chest", "spine")
    skirt = {c for c in shell(hips | {c for c in trunk if c[2] <= 47}) if c[2] <= 43} - thighs - cells(body, "spine")
    low = {"quilted_armor": 38, "leather_armor": 42, "chain_mail": 35, "plate_mail": 37}[base]
    f.put("hips", look, *(c for c in skirt if c[2] >= low))
    if base != "leather_armor":
        f.paint("hips", "tint_1", lambda i, j, k: k == low)
        for s in "LR":
            arm = cells(body, "upper_arm_" + s)
            sleeve = {c for c in shell(arm) if c[2] >= {"quilted_armor": 53, "chain_mail": 50, "plate_mail": 56}[base]}
            if base == "plate_mail":                                         # a second plate over the shoulder
                sleeve |= {c for c in grown(sleeve) if 59 <= c[2] and abs(c[0] + 0.5) > 11} - arm - trunk - plate["chest"]
            f.put("upper_arm_" + s, look, *sleeve)
            hem = min(c[2] for c in sleeve)
            f.paint("upper_arm_" + s, "tint_1", lambda i, j, k: k == hem or base == "plate_mail" and k == 59)
    if base == "quilted_armor":
        f.paint("chest", "tint_1", lambda i, j, k: k >= 65)
        for bone, ks in (("chest", (56, 61)), ("spine", (46, 51))):          # toggles
            f.on_front(bone, "tint_1", *((i, k + n) for k in ks for n in (0, 1) for i in range(-3, 3)), out=1)
            f.on_front(bone, "cloth_dark", *((i, k) for i in (-1,) for k in range(44, 66)))
    elif base == "leather_armor":
        for s in "LR":                                                       # no sleeves: a rim on the shoulder
            f.put("upper_arm_" + s, "leather_dark", *(c for c in shell(cells(body, "upper_arm_" + s)) if c[2] >= 63))
        f.paint("hips", "hide", lambda i, j, k: True)
        f.paint("chest", "leather_dark", lambda i, j, k: k == 56)            # a seam all round, stitched
        f.paint("chest", "cloth_dark", lambda i, j, k: k == 56 and (i + j) % 3 == 0)
        for bone, ks in (("chest", range(54, 66)), ("spine", range(46, 54))):
            f.on_front(bone, "hide", *((i, k) for i in (-1, 0) for k in ks))
        for bone, k in (("chest", 61), ("spine", 49)):                       # two buckles
            f.on_front(bone, "hide", *((i, n) for i in range(-5, 5) for n in (k, k + 1)), out=1)
            f.on_front(bone, "tint_1", *((i, n) for i in (-2, -1, 0, 1) for n in (k, k + 1)))
    elif base == "chain_mail":
        f.paint("chest", "tint_1", lambda i, j, k: k >= 65)
    else:
        f.paint("spine", "steel_dark", lambda i, j, k: k in (46, 50))
        f.paint("spine", "tint_1", lambda i, j, k: k == 53)
        f.paint("chest", "tint_1", lambda i, j, k: k >= 65)
        f.on_front("chest", "steel_light", *((i, k) for i in (-1, 0) for k in range(54, 64)), out=1)
        for s in (0, 1):
            f.on_front("chest", "tint_1", *((cubes.both(x)[s], 54 + x // 2) for x in range(1, 9)))
    return f


# ---- Hands, feet, waist, neck

def gloves(base, body):
    f = cubes.Figure()
    top = {"leather_gloves": 36, "chain_gloves": 38, "gauntlets": 43}[base]
    look = {"leather_gloves": cubes.mottled("leather", 0.4), "chain_gloves": rings,
            "gauntlets": cubes.mottled("steel", 0.35)}[base]
    for s in "LR":
        hand, arm = cells(body, "hand_" + s), cells(body, "forearm_" + s)
        f.put("hand_" + s, look, *(shell(hand) - arm))
        cuff = {c for c in shell(arm) if 33 <= c[2] <= top} - hand
        cuff |= {c for c in grown({c for c in cuff if c[2] >= top - (3 if base == "gauntlets" else 2)}, LEVEL)} - arm
        f.put("forearm_" + s, look, *cuff)
        f.paint("forearm_" + s, "tint_1", lambda i, j, k: k >= top - (0 if base == "gauntlets" else 2))
        if base == "gauntlets":
            f.paint("forearm_" + s, "steel_dark", lambda i, j, k: k in (36, 39))
            f.paint("hand_" + s, "steel_dark", lambda i, j, k: k in (27, 30))
            out = max(abs(c[0] + 0.5) for c in f.bones["hand_" + s])
            f.paint("hand_" + s, "steel_light", lambda i, j, k: k == 28 and abs(i + 0.5) > out - 1 and j % 2 == 0)
        elif base == "leather_gloves":
            f.paint("forearm_" + s, "hide", lambda i, j, k: k == 33)
    return f


def boots(base, body):
    f = cubes.Figure()
    top = {"boots": 15, "chain_boots": 16, "greaves": 22}[base]
    look = {"boots": cubes.mottled("leather", 0.4), "chain_boots": rings, "greaves": cubes.mottled("steel", 0.35)}[base]
    for n, s in enumerate("RL"):
        mine = (lambda c: c[0] < 0) if s == "L" else (lambda c: c[0] >= 0)
        thigh, shin, foot = (cells(body, b + s) for b in ("thigh_", "shin_", "foot_"))
        under = {c for c in shell(foot | shin) if 0 <= c[2] <= 7} - shin
        leg = {c for c in shell(shin | foot | {c for c in thigh if c[2] <= 24}) if 7 <= c[2] <= top and mine(c)}
        leg -= under | foot | thigh | shin
        if base != "greaves":                                     # turned down at the top
            leg |= {c for c in grown({c for c in leg if c[2] >= top - 2}, LEVEL) if mine(c)} - shin - thigh
        f.put("foot_" + s, look, *under)
        f.put("shin_" + s, look, *leg)
        f.paint("foot_" + s, "hide", lambda i, j, k: k == 0)
        if base == "greaves":
            toe = max(c[1] for c in under)
            f.paint("foot_" + s, "steel_dark", lambda i, j, k: k > 0 and j > 2 and (toe - j) % 3 == 2)
            f.paint("shin_" + s, "tint_1", lambda i, j, k: k in (8, top))
            knee = [(cubes.both(x)[n], k) for x in range(3, 9) for k in range(16, 22) if x not in (3, 8) or k not in (16, 21)]
            f.on_front("shin_" + s, "steel_light", *knee, out=1)
            f.on_front("shin_" + s, "tint_1", *((cubes.both(x)[n], k) for x in (5, 6) for k in (18, 19)))
        else:
            f.paint("shin_" + s, "tint_1", lambda i, j, k: k == top - 2)
            f.paint("shin_" + s, "leather" if base == "boots" else "hide", lambda i, j, k: k > top - 2)
            if base == "boots":                                   # a strap and its buckle
                f.paint("shin_" + s, "hide", lambda i, j, k: k in (9, 10))
                f.on_front("shin_" + s, "tint_1", *((cubes.both(x)[n], k) for x in (5, 6) for k in (9, 10)), out=1)
    return f


def belt(base, body):
    f = cubes.Figure()
    waist = cells(body, "hips") | {c for c in cells(body, "chest", "spine") if c[2] <= 47}
    low, high = {"sash": (39, 44), "belt": (40, 43), "heavy_belt": (39, 44)}[base]
    coat = shell(waist)
    band = {c for c in coat | grown(coat, LEVEL) if low <= c[2] < high} - waist
    look = {"sash": cubes.mottled("green", 0.4), "belt": "hide", "heavy_belt": cubes.mottled("leather", 0.4)}[base]
    f.put("hips", look, *band)
    if base == "sash":
        f.paint("hips", "green_dark", lambda i, j, k: (k * 2 + (i + j) // 4) % 5 == 0)
        f.on_front("hips", "tint_1", *((i, k) for i in range(3, 7) for k in range(39, 44)), out=1)      # the knot
        j = f.front("hips", 4, 41)
        for x, end in ((2, 31), (5, 29)):                                                               # two ends
            f.box("hips", look, (x, x + 3), (j, j + 1), (end, 40))
            f.box("hips", "tint_1", (x, x + 3), (j, j + 1), (end, end + 1))
    elif base == "belt":
        f.on_front("hips", "tint_1", *((i, k) for i in range(-3, 3) for k in range(39, 44)
                                       if i in (-3, 2) or k in (39, 43)), out=1)
        j = f.front("hips", 0, 41)
        f.box("hips", "tint_1", (-3, 3), (j, j + 2), (39, 44))
        f.box("hips", "hide_light", (-2, 2), (j + 1, j + 2), (40, 43))
        f.put("hips", "tint_1", (0, j + 1, 41))
    else:
        f.paint("hips", "hide", lambda i, j, k: k in (low, high - 1))
        j, side = f.front("hips", 0, 41), max(c[0] for c in band)
        f.box("hips", "tint_1", (-4, 4), (j, j + 2), (38, 45))
        f.box("hips", "hide", (-2, 2), (j + 1, j + 2), (40, 43))
        for s in (0, 1):
            for x in (7, 8):                                                                            # plates
                f.on_front("hips", "steel", *((cubes.both(x)[s], k) for k in range(low, high)), out=1)
            for y in (-5, 0, 5):                                                                        # spikes
                at = lambda n: cubes.both(side + n)[s]    # noqa: E731
                if (at(0), y, 41) in band:
                    f.box("hips", "steel", (min(at(1), at(1)), at(1) + 1), (y - 1, y + 1), (40, 42))
                    f.put("hips", "steel_light", (at(2), y, 41))
    return f


def amulet(body):
    """A chain round the neck, over a coat or under a chin, and a stone in a setting."""
    f, trunk = cubes.Figure(), cells(body, "chest", "spine")
    neck = cells(body, "neck", "head")
    over = grown(grown({c for c in trunk if c[2] <= 63}, AROUND), AROUND) - trunk - neck      # a collar apart
    link = lambda i, j, k: "tint_1_dark" if (i + j + k) % 3 == 0 else "tint_1"    # noqa: E731
    lie = {c for c in over if c[2] >= 60 and (c[0], c[1], c[2] + 1) not in over}                             # on the shoulders
    back = ahead(trunk, (-6, 6), (60, 64), back=True) - 1
    for s in (0, 1):
        for k in range(57, 66):
            x = min(7, (k - 56) // 2 + 2)
            f.put("chest", link, *(c for c in over if c[0] == cubes.both(x)[s] and c[2] == k and c[1] > 0
                                   and (k < 63 or c in lie)))
        f.put("chest", link, *(c for c in lie if c[0] == cubes.both(7)[s] and back <= c[1] <= 0))
    f.put("chest", link, *(c for c in over if abs(c[0] + 0.5) < 8 and back - 1 <= c[1] <= back and c[2] == 63))
    j = ahead(trunk, (-3, 3), (51, 59)) + 1
    for i in range(-4, 4):
        for k in range(50, 58):
            r = max(abs(i + 0.5), abs(k + 0.5 - 54), (abs(i + 0.5) + abs(k + 0.5 - 54)) * 0.72)
            if r < 4:
                f.box("chest", "tint_1", (i, i + 1), (j, j + 3), (k, k + 1))
            if r < 2.6:
                f.box("chest", "gem_light" if i + k in (53, 54) else "gem", (i, i + 1), (j + 2, j + 4), (k, k + 1))
    return f


def finish(ob):
    for m in ob.data.materials:
        node = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        metal, rough = METAL.get(m.name.split("_")[0], (0.5, 0.4) if m.name.startswith("tint") else (0, 0.85))
        node.inputs["Metallic"].default_value, node.inputs["Roughness"].default_value = metal, rough
        if m.name.startswith("gem"):
            node.inputs["Emission Color"].default_value = node.inputs["Base Color"].default_value
            node.inputs["Emission Strength"].default_value = 1.2


def fit(who, body, out=OUT):
    """Every piece for a body, into a folder."""
    parts, tail = outline(body, BROW.get(who, 80), DOME.get(who)), "_" + who if who else ""
    pieces = {b: head_piece(b, who, body, parts) for b in ("cap", "helm", "great_helm", "hood")}
    heads = set(pieces)
    pieces |= {b: coat(b, body, parts) for b in ("quilted_armor", "leather_armor", "chain_mail", "plate_mail")}
    pieces |= {b: gloves(b, body) for b in ("leather_gloves", "chain_gloves", "gauntlets")}
    pieces |= {b: boots(b, body) for b in ("boots", "chain_boots", "greaves")}
    pieces |= {b: belt(b, body) for b in ("sash", "belt", "heavy_belt")}
    pieces["amulet"] = amulet(body)
    for base, figure in pieces.items():
        rig, old = fresh(ROBOT)
        bpy.data.objects.remove(old)
        if base in heads:
            bpy.context.view_layer.objects.active = rig
            bpy.ops.object.mode_set(mode="EDIT")
            bone, head = rig.data.edit_bones.new("helmet"), rig.data.edit_bones["head"]
            bone.head, bone.tail, bone.parent = head.head, head.tail, head
            bpy.ops.object.mode_set(mode="OBJECT")
        figure.hidden = {b: cells(body, b) for b in figure.bones}
        name = f"gear_{base}{tail}"
        ob = cubes.mesh(rig, name, figure, {**COLOURS, **tones("tint_1", rgb(TRIM[base]))})
        finish(ob)
        export(rig, [ob], os.path.join(out, name + ".gltf"))


def main():
    for who, body in bodies():
        fit(who, body)


if __name__ == "__main__":
    main()
