# What a player wears besides armour, in cubes of 2 cm: the six extras of the
# Character page (cap, top hat, headphones, scarf, bow tie, medal), the jetpack
# and the backpack, for the robot and for each species. Neck, chest and back
# are read off the body's own cubes, so a pack lies against a mole's round back
# as against the robot's flat one; what goes on the head has its places in HEAD.
#
#   flatpak run org.blender.Blender --background --python "$PWD/tools/make_wear_cubes.py"
#
# makes mods/robot/robot[_<species>]_<extra>.gltf, which the client draws on a
# player who picked it (draw_extras, src/client/main.cpp), and
# mods/jetpack/jetpack[_<species>].gltf and mods/backpack/backpack[_<species>].gltf,
# which it picks by the wearer (fitted_piece). ONLY="mole robot" makes those
# bodies' alone. The arm pack has clips of its own: make_armpack.py, with the
# straps from here.
#
# Bones the robot has not got are added: one named sway_* hangs from the chest
# and the client swings it about its head (draw_worn) -- the scarf's ends, the
# medal. Materials tint_1..3 are the wearer's colours, or a pack's dyes.
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import species_cubes as cubes   # noqa: E402
from make_armor_cubes import AROUND, ROBOT, ROOT, cells, flat, grown, voxels   # noqa: E402
from make_robot_extras import MATS   # noqa: E402
from make_species import export, fresh   # noqa: E402

# Where a head wears things, in metres, hair and all: what differs from one to
# another.
#   cap   c the centre (x, y) and z the height of its rim, rx ry its half
#         widths there, h how high it domes; back: worn peak backwards
#   hat   the top hat: c, z its brim, r the crown's radius at the brim, h the
#         crown's height
#   ears  the headphones: y z where a cup meets the head
HEAD = {
    "": dict(cap=dict(c=(0.0, 0.0), z=1.60, rx=0.24, ry=0.19, h=0.14),
             hat=dict(c=(0.0, 0.0), z=1.64, r=0.13, h=0.26), ears=(0.01, 1.50)),
    "human": dict(cap=dict(c=(0.0, 0.0), z=1.64, rx=0.216, ry=0.216, h=0.18),
                  hat=dict(c=(0.0, 0.0), z=1.68, r=0.175, h=0.24), ears=(-0.01, 1.51)),
    "mole": dict(cap=dict(c=(0.0, 0.0), z=1.59, rx=0.195, ry=0.195, h=0.115),
                 hat=dict(c=(0.0, 0.0), z=1.64, r=0.13, h=0.24), ears=(-0.02, 1.50)),
    # Hats sit behind the eyes; the cap backwards, its peak clear of them.
    "frog": dict(cap=dict(c=(0.0, -0.05), z=1.57, rx=0.135, ry=0.115, h=0.085, back=True),
                 hat=dict(c=(0.0, -0.065), z=1.58, r=0.085, h=0.18), ears=(-0.045, 1.45)),
}
HEAD["woman"] = HEAD["human"]


def tones(name, rgb):
    """A colour and its two shades, as species_cubes.py names them."""
    at = lambda by: "".join(f"{min(255, round(c * by * 255)):02x}" for c in rgb)    # noqa: E731
    return {name: at(1), name + "_dark": at(0.8), name + "_light": at(1.2)}


EXTRA = {k: v for name, (rgb, *_) in MATS.items() for k, v in tones(name, rgb).items()}
BACKPACK = {**tones("tint_1", (0.56, 0.34, 0.18)), **tones("tint_2", (0.38, 0.21, 0.11)),
            **tones("tint_3", (0.24, 0.14, 0.08)), "Pack_Buckle": "d9bd6a"}
JETPACK = {**tones("Jet_Body", (0.17, 0.19, 0.23)), **tones("Jet_Accent", (0.85, 0.20, 0.05)),
           "Jet_Joint": "0f1013", "Jet_Glow": "59d8f0", "Robot_Flame": "ff8c1a", "Jet_Core": "ffe27a"}
GLOW = {"Robot_Flame": 8.0, "Jet_Core": 8.0, "Jet_Glow": 2.0}
METAL = {"Extra_Gold", "Pack_Buckle"}


def bodies():
    """Who wears: a name ("" the robot) and the body, bone -> cubes."""
    only = os.environ.get("ONLY", "").split()
    if not only or "robot" in only:
        yield "", voxels(ROBOT)
    for species, (body, *_) in cubes.SPECIES.items():
        if not only or species in only:
            yield species, body().bones


def ahead(at, x, z, back=False):
    """How far ahead (or back) the cubes `at` come, over x and z from and to."""
    js = [j for i, j, k in at if x[0] <= i < x[1] and z[0] <= k < z[1]]
    return min(js) if back else max(js)


def hair(who):
    """What may grow on a head, hats apart."""
    if who not in ("human", "woman"):
        return set()
    return set().union(*(make().bones["head"] for make in cubes.SPECIES[who][2].values()))


# ---- The extras

def tophat(a):
    f = cubes.Figure()
    cx, cy = (c / cubes.CUBE for c in a["c"])
    z, r, h = round(a["z"] / cubes.CUBE), a["r"] / cubes.CUBE, round(a["h"] / cubes.CUBE)
    wide, deep = r + 3.6, r + 3.1
    f.tube("head", "tint_2", (z, z + 1), (cx, cy, wide, deep), power=2.4)
    f.tube("head", "tint_2_light", (z + 1, z + 2), (cx, cy, wide, deep), power=2.4,       # its sides curled up
           where=lambda i, j, k: abs(i + 0.5 - cx) > wide - 1.6)
    silk = lambda i, j, k: "tint_2_light" if (i, j) != (0, 0) and (i - j) % 7 == 0 else "tint_2"    # noqa: E731
    f.tube("head", silk, (z + 1, z + h), (cx, cy, r, r), (cx, cy, r + 1.2, r + 1.2), power=2.6)
    f.tube("head", "tint_2_light", (z + h, z + h + 1), (cx, cy, r + 1.2, r + 1.2), power=2.6)
    f.paint("head", "tint_2", lambda i, j, k: k == z + h and (i, j, k) in f.bones["head"]
            and math.hypot(i + 0.5 - cx, j + 0.5 - cy) < r - 0.5)
    band = lambda i, j, k: z + 1 < k <= z + 4 and math.hypot(i + 0.5 - cx, j + 0.5 - cy) < r + 2    # noqa: E731
    f.paint("head", "tint_3", band)
    x = round(cx)                                              # the emblem: two portals on a cube
    f.on_front("head", "Emblem_Cube", *((i, k) for i in range(x - 3, x + 3) for k in range(z + 2, z + 5)), out=1)
    f.on_front("head", "Emblem_Blue", *((i, z + 3) for i in (x + 1, x + 2)))
    f.on_front("head", "Emblem_Orange", *((i, z + 3) for i in (x - 3, x - 2)))
    f.on_front("head", "Emblem_Dark", *((i, z + 3) for i in (x - 1, x)))
    return f


def headphones(head, locks, a):
    f = cubes.Figure()
    y, z = round(a[0] / cubes.CUBE), round(a[1] / cubes.CUBE)
    core = flat(head)
    side = max(i for i, j, k in core if abs(j - y) < 4 and abs(k - z) < 4) + 1     # the cup's first cube
    under = core | {c for c in locks if c[2] >= z + 4}
    wide = max([side] + [c[0] + 1 for c in under if y - 2 <= c[1] <= y + 1])       # clear of the hair
    band = {}                                                 # over whatever is on top, down to the cups
    for i in range(-wide - 1, wide + 1):
        tops = [k for a, j, k in under if a == i and y - 2 <= j <= y + 1]
        band[i] = max(tops) + 1 if tops else z + 4
    for i in band:                                            # no step left open
        low = min(band[n] for n in (i - 1, i, i + 1) if n in band)
        if i in (-wide - 1, wide):
            low, band[i] = z + 3, max(band[i], band[min(max(i, -wide), wide - 1)] - 1)
        f.box("head", "tint_2", (i, i + 1), (y - 1, y + 1), (min(low, band[i]), band[i] + 1))
        if abs(i + 0.5) < side * 0.6:                         # padded on top
            f.box("head", "tint_2_light", (i, i + 1), (y - 1, y + 1), (band[i] + 1, band[i] + 2))
    for s in (0, 1):
        at = lambda n: cubes.both(side + n)[s]                # noqa: E731
        pad = wide - side
        for n, r, colour in (*((n, 3.4, "tint_2") for n in range(pad + 1)), (pad + 1, 4.2, "tint_3"),
                             (pad + 2, 4.2, "tint_3"), (pad + 3, 3.0, "tint_1")):
            for j in range(-5, 5):
                for k in range(-5, 5):
                    if math.hypot(j + 0.5, k + 0.5) <= r:
                        f.put("head", colour, (at(n), y + j, z + k))
        f.box("head", "tint_3_light", (at(pad + 3), at(pad + 3) + 1), (y - 1, y + 1), (z - 1, z + 1))
    x = -wide - 3                                             # the microphone, on the left
    tip = y + 10
    f.box("head", "tint_2", (x, x + 1), (y + 3, tip), (z - 4, z - 3))
    f.box("head", "tint_2", (x, -6), (tip - 1, tip), (z - 4, z - 3))
    f.box("head", "tint_3", (-7, -5), (tip - 1, tip + 1), (z - 5, z - 3))
    return f


def knit(plain, rib):
    """Ribs of wool."""
    return lambda i, j, k: rib if (i + j + 2 * (k % 2)) % 4 == 0 else plain


def scarf(body):
    """Wound twice round the neck, a knot and two ends that hang free."""
    f, bones = cubes.Figure(), []
    neck, trunk = cells(body, "neck"), cells(body, "chest", "spine")
    collar = {c for c in neck | trunk if c[2] >= 66}
    rx = max(c[0] for c in collar) + 1
    y0, y1 = (ahead(collar, (-9, 9), (66, 70), back) for back in (True, False))
    cy, ry = (y0 + y1 + 1) / 2, (y1 + 1 - y0) / 2
    f.tube("chest", knit("tint_3", "tint_3_dark"), (64, 67), (0, cy, rx + 2.4, ry + 2.4), power=2.6)
    f.tube("chest", knit("tint_3_light", "tint_3"), (67, 69), (0, cy, rx + 1.4, ry + 1.4), power=2.6)
    front = f.front("chest", 2, 65)
    f.box("chest", "tint_3", (1, 6), (front - 1, front + 2), (62, 67))                  # the knot
    f.paint("chest", "tint_3_dark", lambda i, j, k: j == front + 1 and (i in (1, 5) or k in (62, 66)))
    for bone, x, low, out in (("sway_scarf_a", (0, 4), 49, 0), ("sway_scarf_b", (4, 8), 53, 1)):
        # Over a chestplate, too, and over a belly.
        j = max(ahead(trunk, x, (low, 64)) + 2, front - 1) + out
        f.box(bone, knit("tint_3", "tint_3_dark"), x, (j, j + 1), (low, 64))
        f.paint(bone, "tint_2", lambda i, j, k: k - low in (2, 3, 5))
        f.put(bone, "tint_2", *((i, j, low - 1) for i in range(*x) if i % 2 == 0))      # the fringe
        bones.append((bone, ((x[0] + x[1]) / 2, j + 0.5, 64), ((x[0] + x[1]) / 2, j + 0.5, low)))
    return f, bones


def bowtie(body):
    f = cubes.Figure()
    j = ahead(cells(body, "chest", "spine"), (-5, 5), (60, 66)) + 1
    for s in (0, 1):
        for x, tall in ((1, 1), (2, 1), (3, 2), (4, 3), (5, 3)):
            i = cubes.both(x)[s]
            f.box("chest", "tint_3", (i, i + 1), (j, j + 2), (64 - tall, 64 + tall))
            f.put("chest", "tint_3_dark", (i, j + 1, 63 - tall + 1))
            if x == 3:
                f.put("chest", "tint_3_dark", *((i, j + 1, k) for k in range(64 - tall, 64 + tall)))
    f.box("chest", "tint_2", (-1, 1), (j, j + 3), (62, 66))
    return f


def medal(body):
    """On the left of the chest, swinging from its pin."""
    f, x = cubes.Figure(), -8
    j = ahead(cells(body, "chest", "spine"), (x, x + 5), (50, 62)) + 2
    f.box("chest", "Extra_Gold", (x, x + 5), (j - 1, j + 1), (61, 62))
    f.box("sway_medal", lambda i, j, k: "tint_1" if i == x + 2 else "tint_3", (x, x + 5), (j, j + 1), (56, 61))
    f.box("sway_medal", "Extra_Gold", (x, x + 5), (j, j + 2), (51, 56))
    for i, k in ((x, 51), (x + 4, 51), (x, 55), (x + 4, 55)):
        for n in (j, j + 1):
            del f.bones["sway_medal"][i, n, k]
    f.box("sway_medal", "Emblem_Cube", (x + 1, x + 4), (j + 1, j + 2), (52, 55))        # the emblem
    f.box("sway_medal", "Emblem_Blue", (x + 3, x + 4), (j + 1, j + 2), (52, 55))
    f.box("sway_medal", "Emblem_Orange", (x + 1, x + 2), (j + 1, j + 2), (52, 55))
    return f, [("sway_medal", (x + 2.5, j + 0.5, 61), (x + 2.5, j + 0.5, 51))]


# ---- The packs

def straps(f, body, colour, low=50, x=(6, 9)):
    """Two straps over the shoulders and down the front to `low`: two cubes
    thick, so they go over a chestplate."""
    whole = cells(body, "chest", "spine")
    trunk = {c for c in whole if c[2] <= 65}                  # a collar apart
    over = grown(grown(trunk, AROUND), AROUND) - whole
    neck = grown(cells(body, "neck", "head"))
    back = ahead(trunk, (-9, 9), (56, 64), back=True)
    for s in (0, 1):
        mine = {cubes.both(n)[s] for n in range(*x)}
        f.put("chest", colour, *(c for c in over if c[0] in mine and c[2] >= low and c[1] >= back and c not in neck
                                 and (c[2] >= 64 or c[1] > 0)))


def against(f, body, colour, x, z):
    """The room between a pack and a back that is not flat, filled: from the
    furthest back that it comes, which is returned, to the back itself."""
    trunk = cells(body, "chest", "spine")
    deep = ahead(trunk, x, z, back=True)
    for i in range(*x):
        for k in range(*z):
            js = [j for a, j, c in trunk if a == i and c == k]
            if js:
                f.box("chest", colour, (i, i + 1), (deep, min(js)), (k, k + 1))
    return deep


def backpack(body):
    f = cubes.Figure()
    straps(f, body, "tint_3")
    f.on_front("chest", "Pack_Buckle", *((cubes.both(n)[s], k) for s in (0, 1) for n in (6, 7, 8) for k in (54, 55)), out=1)
    j = against(f, body, "tint_1_dark", (-8, 8), (47, 63))
    hide = cubes.mottled("tint_1", 0.35)
    f.tube("chest", hide, (45, 63), (0, j - 4, 9, 4), power=5)
    f.tube("chest", hide, (46, 52), (0, j - 8, 6.5, 2), power=5)                       # a pocket and its lid
    f.tube("chest", "tint_2", (52, 54), (0, j - 8, 7, 2.5), power=5)
    for s in (0, 1):                                                                   # and one on each side
        i = (9, 11) if s == 0 else (-11, -9)
        f.box("chest", hide, i, (j - 6, j - 2), (46, 53))
        f.box("chest", "tint_2", i, (j - 6, j - 2), (53, 54))
    flap = cubes.mottled("tint_2", 0.3)
    f.tube("chest", flap, (62, 65), (0, j - 4.5, 10, 5), (0, j - 4, 9, 4), power=5)
    f.box("chest", flap, (-8, 8), (j - 9, j - 8), (57, 63))
    f.paint("chest", "tint_2_dark", lambda i, b, k: b == j - 9 and k == 57 or k == 62 and b < j)
    for s in (0, 1):                                                                   # its two belts
        i = cubes.both(4)[s]
        f.box("chest", "tint_3", (min(i, i + 1 - 2 * s), max(i, i + 1 - 2 * s) + 1), (j - 10, j - 9), (54, 62))
        f.box("chest", "Pack_Buckle", (min(i, i + 1 - 2 * s), max(i, i + 1 - 2 * s) + 1), (j - 11, j - 9), (56, 58))
    f.box("chest", "tint_3", (-3, 3), (j - 5, j - 3), (65, 67))                         # the loop
    for i in (-2, -1, 0, 1):
        for b in (j - 5, j - 4):
            del f.bones["chest"][i, b, 65]
    return f


def jetpack(body):
    """Two tanks either side of a motor, a nozzle under each and its flame."""
    f = cubes.Figure()
    straps(f, body, "Jet_Body", low=52)
    f.on_front("chest", "Jet_Accent", *((cubes.both(n)[s], k) for s in (0, 1) for n in (6, 7, 8) for k in (56, 57)))
    j = against(f, body, "Jet_Joint", (-7, 7), (50, 64))
    f.box("chest", "Jet_Body", (-3, 3), (j - 6, j), (50, 64))
    f.box("chest", "Jet_Body_light", (-2, 2), (j - 7, j - 6), (52, 62))
    f.box("chest", "Jet_Glow", (-1, 1), (j - 8, j - 7), (58, 60))                       # a lamp, and the vents
    f.box("chest", "Jet_Joint", (-2, 2), (j - 7, j - 6), (53, 54))
    f.box("chest", "Jet_Joint", (-2, 2), (j - 7, j - 6), (55, 56))
    plate = cubes.mottled("Jet_Body", 0.25)
    for s in (0, 1):
        x, y = (6.0 if s == 0 else -6.0), j - 4
        f.tube("chest", plate, (49, 63), (x, y, 4, 4), power=2.3)
        f.tube("chest", "Jet_Accent", (63, 66), (x, y, 4, 4), (x, y, 1.8, 1.8), power=2.3)
        for k in (51, 60):                                                             # bands round it
            f.tube("chest", "Jet_Accent", (k, k + 1), (x, y, 4, 4), power=2.3)
        f.tube("chest", "Jet_Joint", (47, 49), (x, y, 2.2, 2.2))
        f.tube("chest", "Jet_Body_light", (44, 47), (x, y, 3.6, 3.6), (x, y, 2.4, 2.4), power=2.3)
        f.paint("chest", "Jet_Joint", lambda i, b, k: k == 44 and math.hypot(i + 0.5 - x, b + 0.5 - y) < 2.5)
        for k in range(33, 44):
            r = 2.6 * ((k - 31.5) / 12) ** 0.6
            f.tube("jet_flame", "Robot_Flame", (k, k + 1), (x, y, r, r), power=2)
        f.tube("jet_flame", "Jet_Core", (39, 44), (x, y - 0.0, 1.1, 1.1))
        f.paint("jet_flame", "Jet_Core", lambda i, b, k: k >= 41)
    return f


def add_bones(rig, bones):
    """Bones hung from the chest, their heads and tails in cubes."""
    # A bone is placed in the rig's own space, which is scaled: left in world, a
    # sway_* bone stood up by the head and what hung from it swung on that arm.
    to_rig = rig.matrix_world.inverted()
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, head, tail in bones:
        b = rig.data.edit_bones.new(name)
        b.head, b.tail = (to_rig @ (Vector(p) * cubes.CUBE) for p in (head, tail))
        b.parent = rig.data.edit_bones["chest"]
    bpy.ops.object.mode_set(mode="OBJECT")


def finish(ob):
    """What glows and what is metal, which cubes.mesh leaves plain."""
    for m in ob.data.materials:
        node = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        if m.name in GLOW:
            node.inputs["Emission Color"].default_value = node.inputs["Base Color"].default_value
            node.inputs["Emission Strength"].default_value = GLOW[m.name]
        if m.name in METAL:
            node.inputs["Metallic"].default_value, node.inputs["Roughness"].default_value = 0.6, 0.35


def write(path, figure, tints, bones=()):
    rig, old = fresh(ROBOT)
    bpy.data.objects.remove(old)
    add_bones(rig, bones)
    ob = cubes.mesh(rig, os.path.basename(path)[:-5], figure, tints)
    finish(ob)
    export(rig, [ob], path)


def fit(who, body, robot, jet, back):
    """Everything here for a body, into those folders: the extras, the jetpack, the backpack."""
    tail, a = "_" + who if who else "", HEAD[who]
    head = cells(body, "head")
    worn = {"cap": (cubes.cap(a["cap"]),), "tophat": (tophat(a["hat"]),),
            "headphones": (headphones(head, hair(who), a["ears"]),),
            "scarf": scarf(body), "bowtie": (bowtie(body),), "medal": medal(body)}
    for extra, made in worn.items():
        write(os.path.join(robot, f"robot{tail}_{extra}.gltf"), made[0], EXTRA, *made[1:])
    write(os.path.join(jet, f"jetpack{tail}.gltf"), jetpack(body), JETPACK)
    write(os.path.join(back, f"backpack{tail}.gltf"), backpack(body), BACKPACK)


def main():
    mods = os.path.join(ROOT, "mods")
    for who, body in bodies():
        fit(who, body, os.path.dirname(ROBOT), os.path.join(mods, "jetpack"), os.path.join(mods, "backpack"))


if __name__ == "__main__":
    main()
