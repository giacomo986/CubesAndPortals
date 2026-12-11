# Builds the model of every item that had none, and the icon of every item
# that had none, and exports each next to the mod that registers the item.
#
#   blender --background --python tools/make_held_models.py
#
# An item is held as the model "<item>_held" (mods register it beside their
# items): drawn in the right hand's palm, rigid, scaled by the forearm like a
# held block (draw_held_block in src/client/main.cpp). The four tools of
# mods/tools are bones of the robot and the armour has its worn model, so
# neither is here.
#
# Each model is made about the grip: the origin is the middle of the fist, +Y is
# the way a tool points out of the hand (forward on the robot at rest, up the
# screen in first person) and +Z is the side a player sees in first person: a
# flat thing lies in XY, facing the eye, like a picture of itself.
# Sizes are metres of the 1.357 robot the tools were made for -- a held block is
# 0.16 across -- and the client scales them with the robot's forearm.
#
# The items with no picture get one: rendered here from their model, flat-lit,
# shrunk to 32x32 and outlined, like the rest of assets/textures. Leaves the
# work in assets/blender/held_items.blend.
import json
import math
import os
import random
import re
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
BLEND = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "blender", "held_items.blend")
TEXTURES = os.path.join(ROOT, "assets", "textures")
INFERNO_TEXTURES = os.path.join(ROOT, "games", "inferno", "textures")
LAB_TEXTURES = os.path.join(ROOT, "games", "lab", "textures")
BACKROOMS_TEXTURES = os.path.join(ROOT, "games", "backrooms", "textures")


def mod_dir(mod):
    if mod == "lab":
        return os.path.join(ROOT, "games", "lab", "mods", "lab_core")
    if os.path.isdir(os.path.join(ROOT, "mods", mod)):
        return os.path.join(ROOT, "mods", mod)
    # A world's own mod: the folder that is it, not a link to it from another world.
    games = os.path.join(ROOT, "games")
    for g in sorted(os.listdir(games)):
        d = os.path.join(games, g, "mods", mod)
        if os.path.isdir(d) and not os.path.islink(d):
            return d
    return os.path.join(ROOT, "mods", mod)


def textures_of(mod):
    """Where an item's picture goes: a world's own mod's in that world's
    textures (games/<world>/textures), every other in assets/textures."""
    if mod == "lab":
        return LAB_TEXTURES
    d = os.path.normpath(mod_dir(mod))
    games = os.path.normpath(os.path.join(ROOT, "games"))
    if d.startswith(games + os.sep):
        return os.path.join(games, os.path.relpath(d, games).split(os.sep)[0], "textures")
    return TEXTURES


# ---------------------------------------------------------------- materials

def material(name, rgb, metal=0.0, rough=0.8, glow=False, two_sided=False):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Roughness"].default_value = rough
    if glow:
        bsdf.inputs["Emission Color"].default_value = (*rgb, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 1.0
    m.use_backface_culling = not two_sided
    m.diffuse_color = (*rgb, 1.0)
    return m


# ---------------------------------------------------------------- parts
# Every part is a bmesh built about its own origin, then placed by `at` and
# `rot` (degrees). A part is (bmesh, material name).

def placed(bm, at=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    m = Matrix.Translation(at) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()
    m = m @ Matrix.Diagonal((*scale, 1.0))
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    return bm


def box(size, bevel=0.0, **kw):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=bm.edges[:] + bm.verts[:], offset=bevel, segments=2,
                        affect="EDGES", profile=0.5)
    return placed(bm, **kw)


def taper_box(bottom, top, height, **kw):
    """A box whose top face is `top` (x, y) and bottom `bottom`: an ingot."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        w = top if v.co.z > 0 else bottom
        v.co.x *= w[0]
        v.co.y *= w[1]
        v.co.z *= height
    return placed(bm, **kw)


def cyl(r, length, segs=8, r2=None, cap=True, **kw):
    """Along +Y, from y = 0 to `length`; r2 the far end's radius (a cone)."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=cap, segments=segs, radius1=r,
                          radius2=r if r2 is None else r2, depth=length)
    bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(-90), 3, "X"))
    bmesh.ops.translate(bm, verts=bm.verts, vec=(0, length / 2, 0))
    return placed(bm, **kw)


def ball(r, segs=12, rings=8, **kw):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=r)
    return placed(bm, **kw)


def lump(r, seed, rough=0.28, subdiv=1, **kw):
    """A rock: an icosphere every corner of which is pushed in or out."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=r)
    rnd = random.Random(seed)
    for v in bm.verts:
        v.co *= 1.0 + rnd.uniform(-rough, rough)
    return placed(bm, **kw)


def ring(r, minor, start=0.0, sweep=360.0, segs=16, minor_segs=6, **kw):
    """A torus in the XZ plane about the origin, or an arc of one."""
    bm = bmesh.new()
    closed = sweep >= 360.0
    n = segs if closed else segs + 1
    rows = []
    for i in range(n):
        a = math.radians(start + sweep * i / segs)
        c = Vector((math.cos(a) * r, 0, math.sin(a) * r))
        out = c.normalized()
        rows.append([bm.verts.new(c + out * math.cos(b) * minor + Vector((0, 1, 0)) * math.sin(b) * minor)
                     for b in (2 * math.pi * k / minor_segs for k in range(minor_segs))])
    for i in range(n if closed else n - 1):
        a, b = rows[i], rows[(i + 1) % n]
        for k in range(minor_segs):
            bm.faces.new((a[k], a[(k + 1) % minor_segs], b[(k + 1) % minor_segs], b[k]))
    return placed(bm, **kw)


def slab(points, thick, **kw):
    """A flat shape: `points` (x, y) in the XY plane, `thick` along Z."""
    bm = bmesh.new()
    lo = [bm.verts.new((x, y, -thick / 2)) for x, y in points]
    hi = [bm.verts.new((x, y, thick / 2)) for x, y in points]
    bm.faces.new(list(reversed(lo)))
    bm.faces.new(hi)
    n = len(points)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return placed(bm, **kw)


def ellipse(rx, ry, n=12):
    return [(rx * math.cos(2 * math.pi * i / n), ry * math.sin(2 * math.pi * i / n)) for i in range(n)]


def tear(r, **kw):
    """A drop: a sphere drawn up into a point."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=10, radius=r)
    for v in bm.verts:
        if v.co.z > 0:
            t = v.co.z / r
            v.co.x *= 1.0 - t * 0.85
            v.co.y *= 1.0 - t * 0.85
            v.co.z *= 1.0 + t * 0.9
    return placed(bm, **kw)


def rod(p0, p1, r, segs=6):
    """A cylinder from p0 to p1."""
    a, b = Vector(p0), Vector(p1)
    d = b - a
    bm = cyl(r, d.length, segs=segs)
    q = d.normalized().to_track_quat("Y", "Z")
    return placed(bm, at=a, rot=[math.degrees(x) for x in q.to_euler()])


def bow(stage, slant=True):
    """The bow in the YZ plane about its grip, the string toward the eye (+Z),
    turned so first person sees it at a slant as the classic block game's is held. `stage`
    0 at rest, 1..3 drawn further each time, with the arrow on the string."""
    pull = (0.0, 0.07, 0.12, 0.17)[stage]
    reach, bend = 0.3 - 0.02 * stage, 0.09 + 0.025 * stage
    arc = [(0.0, reach * t, bend * t * t) for t in (i / 5.0 - 1.0 for i in range(11))]
    parts = [(rod(arc[i], arc[i + 1], 0.012 - 0.004 * abs(i - 4.5) / 4.5), "dark_wood") for i in range(10)]
    parts.append((cyl(0.016, 0.09, segs=8, at=(0, -0.045, 0)), "leather"))
    nock = (0.0, 0.0, bend + pull)
    for tip in (arc[0], arc[-1]):
        parts.append((rod(tip, nock if pull > 0 else (0.0, 0.0, bend), 0.007, segs=4), "line"))
    if pull > 0:
        tail, head = Vector(nock), Vector(nock) + Vector((0, 0, -0.52))
        parts += arrow_parts(tail, head)
    if not slant:   # on another body, in the left fist: the limbs ahead at rest, upright once aimed
        return parts
    if stage > 0:   # drawn, in first person: the arrow on the crosshair from where the fist is (robot_arms' idle)
        aim = Matrix.Translation((-0.09333, 0.09218, -0.13330)) @ Matrix(((0.99418, -0.03204, 0.10134), (0.07191, 0.90317, -0.42181), (-0.07878, 0.42734, 0.90083))).to_4x4()
        for bm, _ in parts:
            bmesh.ops.transform(bm, matrix=aim, verts=bm.verts)
        return parts
    return [(placed(placed(bm, rot=(0, 0, 18)), rot=(0, 30, 0)), m) for bm, m in parts]


def arrow_parts(tail, head):
    """Shaft, flint head and two crossed fins, from the fins' end to the point."""
    tail, head = Vector(tail), Vector(head)
    d = (head - tail).normalized()
    along = [math.degrees(x) for x in d.to_track_quat("Y", "Z").to_euler()]
    parts = [(rod(tail, head - d * 0.045, 0.006), "wood"),
             (placed(cyl(0.018, 0.05, segs=4, r2=0.0), at=head - d * 0.05, rot=along), "flint")]
    for a in (0, 90):
        fin = placed(slab([(0, 0), (0.025, 0.02), (0.025, 0.09), (0, 0.1), (-0.025, 0.09), (-0.025, 0.02)],
                          0.003), rot=(0, a, 0))
        parts.append((placed(fin, at=tail + d * 0.01, rot=along), "white"))
    return parts


def build(name, parts, mats):
    """One object of all the parts, each face wearing its part's material."""
    whole = bmesh.new()
    order = []
    for bm, mname in parts:
        if mname not in order:
            order.append(mname)
        mi = order.index(mname)
        me = bpy.data.meshes.new("tmp")
        bm.to_mesh(me)
        bm.free()
        for p in me.polygons:
            p.material_index = mi
            p.use_smooth = False
        whole.from_mesh(me)
        bpy.data.meshes.remove(me)
    me = bpy.data.meshes.new(name)
    whole.to_mesh(me)
    whole.free()
    for mname in order:
        me.materials.append(mats[mname])
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    return obj


# ---------------------------------------------------------------- the items

bpy.ops.wm.read_homefile(use_empty=True)

M = {
    "wood": material("Wood", (0.72, 0.55, 0.35)),
    "dark_wood": material("DarkWood", (0.45, 0.30, 0.18)),
    "iron": material("Iron", (0.82, 0.83, 0.86), 1.0, 0.35),
    "dark_iron": material("DarkIron", (0.24, 0.25, 0.28), 1.0, 0.45),
    "stone": material("Stone", (0.60, 0.61, 0.64), 0.0, 0.9),
    "gold": material("Gold", (0.98, 0.80, 0.25), 1.0, 0.3),
    "dark_gold": material("DarkGold", (0.85, 0.58, 0.12), 1.0, 0.35),
    "copper": material("Copper", (0.92, 0.52, 0.32), 1.0, 0.35),
    "raw_meat": material("RawMeat", (0.72, 0.16, 0.16)),
    "fat": material("Fat", (0.93, 0.86, 0.86)),
    "cooked_meat": material("CookedMeat", (0.45, 0.26, 0.16)),
    "cooked_fat": material("CookedFat", (0.78, 0.58, 0.42)),
    "pork": material("Pork", (0.93, 0.60, 0.62)),
    "cooked_pork": material("CookedPork", (0.72, 0.47, 0.33)),
    "flesh": material("Flesh", (0.70, 0.33, 0.30)),
    "shell": material("Shell", (0.93, 0.89, 0.76)),
    "white": material("White", (0.95, 0.95, 0.93)),
    "yolk": material("Yolk", (0.98, 0.75, 0.15)),
    "leather": material("Leather", (0.55, 0.30, 0.16)),
    "seed": material("Seed", (0.36, 0.46, 0.18)),
    "melon_seed": material("MelonSeed", (0.10, 0.07, 0.05)),
    "pumpkin_seed": material("PumpkinSeed", (0.93, 0.87, 0.66)),
    "grip": material("Grip", (0.20, 0.22, 0.28)),
    "wool": material("Wool", (0.92, 0.92, 0.90)),
    "cover": material("Cover", (0.50, 0.30, 0.15)),
    "paper": material("Paper", (0.94, 0.93, 0.88)),
    "crust": material("Crust", (0.82, 0.56, 0.26)),
    "dark_crust": material("DarkCrust", (0.60, 0.38, 0.15)),
    "straw": material("Straw", (0.86, 0.72, 0.35)),
    "grain": material("Grain", (0.93, 0.78, 0.30)),
    "bone": material("Bone", (0.92, 0.90, 0.80)),
    "bucket": material("Bucket", (0.80, 0.82, 0.86), 1.0, 0.35, two_sided=True),
    "water": material("Water", (0.25, 0.45, 0.85), 0.0, 0.1),
    "coal": material("Coal", (0.22, 0.22, 0.24), 0.0, 0.6),
    "charcoal": material("Charcoal", (0.26, 0.19, 0.14), 0.0, 0.8),
    "raw_copper": material("RawCopper", (0.88, 0.50, 0.32)),
    "verdigris": material("Verdigris", (0.35, 0.70, 0.60)),
    "raw_iron": material("RawIron", (0.82, 0.70, 0.62)),
    "raw_iron_dark": material("RawIronDark", (0.60, 0.48, 0.40)),
    "raw_gold": material("RawGold", (0.98, 0.82, 0.20)),
    "lapis": material("Lapis", (0.15, 0.30, 0.80), 0.0, 0.4),
    "fleck": material("Fleck", (0.95, 0.80, 0.30)),
    "cinnabar": material("Cinnabar", (0.85, 0.08, 0.06), glow=True),
    "diamond": material("Diamond", (0.40, 0.90, 0.90), 0.0, 0.05),
    "ruby": material("Ruby", (0.80, 0.06, 0.32), 0.0, 0.05),
    "red": material("Red", (0.75, 0.15, 0.15)),
    "green": material("Green", (0.20, 0.65, 0.25)),
    "blue": material("Blue", (0.20, 0.35, 0.85)),
    "line": material("Line", (0.70, 0.70, 0.72)),
    "fish": material("Fish", (0.45, 0.60, 0.80)),
    "fin": material("Fin", (0.30, 0.45, 0.65)),
    "eye": material("Eye", (0.08, 0.08, 0.10)),
    "cinder": material("Cinder", (1.00, 0.78, 0.22), glow=True),
    "cinder_band": material("CinderBand", (0.95, 0.48, 0.10), glow=True),
    "torch_lens": material("TorchLens", (1.00, 0.95, 0.70), glow=True),
    "frost": material("Frost", (0.65, 0.88, 1.00), glow=True),
    "tear": material("Tear", (0.70, 0.86, 0.93), 0.0, 0.1),
    "quartz": material("Quartz", (0.93, 0.90, 0.86), 0.0, 0.15),
    "flint": material("Flint", (0.30, 0.30, 0.33), 0.0, 0.5),
    "pack": material("Pack", (0.20, 0.21, 0.24), 0.3, 0.5),
    "pack_accent": material("PackAccent", (0.92, 0.42, 0.12)),
    "nozzle": material("Nozzle", (0.10, 0.10, 0.12), 0.6, 0.4),
    "dark_leather": material("DarkLeather", (0.36, 0.19, 0.10)),
    "hopper": material("Hopper", (0.30, 0.30, 0.33), 0.6, 0.45),
    "hopper_rim": material("HopperRim", (0.45, 0.45, 0.48), 0.6, 0.45),
    "hopper_in": material("HopperIn", (0.10, 0.10, 0.11), 0.3, 0.7),
    "belt_frame": material("BeltFrame", (0.32, 0.33, 0.36), 0.7, 0.45),
    "belt": material("Belt", (0.09, 0.09, 0.10), 0.0, 0.9),
    "belt_rib": material("BeltRib", (0.17, 0.17, 0.19), 0.0, 0.9),
    "belt_paint": material("BeltPaint", (0.95, 0.72, 0.12), 0.0, 0.6),
    # A thing's own colours (core.recipe_dye): the client draws a stack's dyes
    # on materials of these names, and these where it has none.
    "tint_1": material("tint_1", (0.55, 0.30, 0.16)),
    "tint_2": material("tint_2", (0.36, 0.19, 0.10)),
    "tint_3": material("tint_3", (0.24, 0.13, 0.06)),
    # The arm pack's, in its own colours: Blender's copies of a tint are
    # still the tint to the client ("tint_1.arm" is tint_1).
    "arm_1": material("tint_1.arm", (0.55, 0.58, 0.62), 0.6, 0.35),
    "arm_2": material("tint_2.arm", (0.12, 0.13, 0.16), 0.2, 0.5),
    "arm_3": material("tint_3.arm", (1.00, 0.55, 0.05), 0.0, 0.4),
}


def jetpack():
    """The flight pack as the robot wears it, flames out: a box, its panel, two nozzles."""
    return [(box((0.15, 0.18, 0.07), bevel=0.012, at=(0, 0.1, 0)), "pack"),
            (box((0.1, 0.022, 0.006), at=(0, 0.15, 0.036)), "pack_accent")] + \
           [(cyl(0.028, 0.045, segs=10, r2=0.018, at=(x, -0.035, 0)), "nozzle") for x in (-0.042, 0.042)]


def armpack():
    """The arm pack folded small: the metal body with its vents and lamp, the
    lid, and the two arms up from the lid's corners to a claw each.
    Body, arms and lights are its three colours (tint_1..3)."""
    parts = [(box((0.15, 0.16, 0.08), bevel=0.01, at=(0, 0.085, 0)), "arm_1"),
             (box((0.14, 0.014, 0.07), at=(0, 0.172, 0)), "arm_2"),
             (ball(0.008, segs=8, rings=6, at=(0.05, 0.14, 0.04)), "arm_3")] + \
            [(box((0.09, 0.008, 0.006), at=(0, 0.04 + 0.022 * i, 0.041)), "arm_2") for i in range(3)]
    for s in (-1, 1):
        base, elbow, wrist = (s * 0.05, 0.18, 0), (s * 0.075, 0.26, -0.01), (s * 0.11, 0.30, 0.01)
        parts += [(cyl(0.018, 0.012, segs=10, at=base), "arm_2"),
                  (rod(base, elbow, 0.009), "arm_1"),
                  (ball(0.013, segs=8, rings=6, at=elbow), "dark_iron"),
                  (rod(elbow, wrist, 0.008), "arm_1"),
                  (box((0.022, 0.02, 0.022), at=wrist), "arm_2")]
        for z in (-1, 1):
            parts.append((box((0.012, 0.03, 0.007), at=(wrist[0] + s * 0.008, wrist[1] + 0.022, wrist[2] + z * 0.008),
                              rot=(z * 15, 0, 0)), "arm_3"))
    return parts


def backpack():
    """A leather pack: its body, a darker flap with two buckles, a front pocket, a top loop.
    Body, flap and loop are its three colours (tint_1..3)."""
    return [(box((0.15, 0.17, 0.08), bevel=0.02, at=(0, 0.09, 0)), "tint_1"),
            (box((0.156, 0.05, 0.088), bevel=0.012, at=(0, 0.16, 0)), "tint_2"),
            (box((0.13, 0.06, 0.006), at=(0, 0.125, 0.043)), "tint_2"),
            (box((0.09, 0.06, 0.02), bevel=0.008, at=(0, 0.04, 0.045)), "tint_1")] + \
           [(box((0.016, 0.014, 0.006), at=(x, 0.1, 0.047)), "iron") for x in (-0.035, 0.035)] + \
           [(ring(0.022, 0.006, start=0, sweep=180, segs=10, at=(0, 0.178, 0), rot=(-90, 0, 0)), "tint_3")]


def meat(body, fat, stripe=True, seed=0):
    parts = [(box((0.15, 0.12, 0.045), bevel=0.02, at=(0, 0.04, 0), rot=(0, 0, 15)), body)]
    if stripe:
        parts.append((box((0.11, 0.018, 0.008), at=(0, 0.04, 0.024), rot=(0, 0, 40)), fat))
    else:
        parts.append((box((0.03, 0.03, 0.008), at=(0.035, 0.03, 0.024)), fat))
    return parts


def ingot(mat):
    return [(taper_box((0.16, 0.08), (0.11, 0.045), 0.045, at=(0, 0.04, 0), rot=(0, 0, 90)), mat)]


def raw(body, bits, seed):
    parts = [(lump(0.055, seed, at=(0, 0.04, 0), scale=(1, 1, 0.8)), body)]
    rnd = random.Random(seed + 100)
    for i in range(4):
        a = rnd.uniform(0, 2 * math.pi)
        parts.append((lump(0.016, seed + i, subdiv=1,
                           at=(math.cos(a) * 0.045, 0.04 + math.sin(a) * 0.035, rnd.uniform(-0.01, 0.03))), bits))
    return parts


def bucket(water):
    """Open end up the screen, held round its bottom."""
    parts = [
        (cyl(0.055, 0.12, segs=12, r2=0.07, cap=False, at=(0, -0.02, 0)), "bucket"),
        (cyl(0.055, 0.004, segs=12, at=(0, -0.02, 0)), "bucket"),
        (ring(0.07, 0.006, segs=16, at=(0, 0.1, 0)), "dark_iron"),
        (ring(0.07, 0.004, start=0, sweep=180, segs=10, at=(0, 0.1, 0), rot=(90, 0, 0)), "dark_iron"),
    ]
    if water:
        parts.append((cyl(0.066, 0.004, segs=12, at=(0, 0.085, 0)), "water"))
    return parts


def gem(r, top, bottom, segs, mat):
    """The table up the screen, the point down."""
    return [
        (cyl(r, top, segs=segs, r2=r * 0.65, at=(0, 0.05, 0)), mat),
        (cyl(r, bottom, segs=segs, r2=0.0, at=(0, 0.05, 0), rot=(0, 0, 180)), mat),
    ]


def hopper():
    """The placed hopper (mods/cinnabar/hopper.gltf) at a held block's 0.16: bowl
    up the screen, spout down, the same 16ths as assets/blender/hopper.blend."""
    s = 0.16 / 16

    def part(lo, hi, mat):   # (x, depth, up) in 16ths of the cell
        size = tuple((h - l) * s for l, h in zip(lo, hi))
        mid = [((l + h) / 2 - 8) * s for l, h in zip(lo, hi)]
        return (box((size[0], size[2], size[1]), at=(mid[0], mid[2] + 0.04, mid[1])), mat)

    return [
        part((0, 0, 10), (16, 2, 16), "hopper_rim"), part((0, 14, 10), (16, 16, 16), "hopper_rim"),
        part((0, 2, 10), (2, 14, 16), "hopper_rim"), part((14, 2, 10), (16, 14, 16), "hopper_rim"),
        part((2, 2, 10), (14, 14, 11), "hopper_in"),
        *[part((i - 0.5, 2, 11), (i + 0.5, 14, 11.6), "hopper") for i in (5, 8, 11)],
        part((1, 1, 9), (15, 15, 10), "hopper"),
        part((3, 3, 6.5), (13, 13, 9), "hopper"),
        part((4, 4, 4), (12, 12, 6.5), "hopper"),
        part((6, 6, 0), (10, 10, 4), "hopper"),
    ]


def conveyor():
    """A straight belt with a drum at each end, as mods/conveyor/belt.gltf
    (tools/make_conveyor.py) at a held block's 0.16."""
    s = 0.16 / 16

    def part(lo, hi, mat):   # (x, depth, up) in 16ths of the cell
        size = tuple((h - l) * s for l, h in zip(lo, hi))
        mid = [((l + h) / 2 - 8) * s for l, h in zip(lo, hi)]
        return (box((size[0], size[2], size[1]), at=(mid[0], mid[2] + 0.04, mid[1])), mat)

    def drum(depth):
        return (cyl(2.5 * s, 13 * s, segs=12, at=(-6.5 * s, -5.5 * s + 0.04, (depth - 8) * s),
                    rot=(0, 0, -90)), "belt")

    return [
        part((0, 0, 0), (1.5, 16, 6), "belt_frame"), part((14.5, 0, 0), (16, 16, 6), "belt_frame"),
        part((1.5, 2.5, 1), (14.5, 13.5, 5), "belt"), drum(2.5), drum(13.5),
        *[part((1.5, z - 0.4, 5), (14.5, z + 0.4, 5.25), "belt_rib") for z in (5, 11)],
        part((6.5, 7, 5), (9.5, 9, 5.12), "belt_paint"),
    ]


def held_part(lo, hi, mat):
    """A box given in 16ths of a cell (x, depth, up), at a held block's 0.16."""
    s = 0.16 / 16
    size = tuple((h - l) * s for l, h in zip(lo, hi))
    mid = [((l + h) / 2 - 8) * s for l, h in zip(lo, hi)]
    return (box((size[0], size[2], size[1]), at=(mid[0], mid[2] + 0.04, mid[1])), mat)


def sorter():
    """mods/conveyor/sorter.gltf (tools/make_conveyor.py): a low block, four
    posts, a turntable and the three ways out painted on."""
    s = 0.16 / 16
    return [
        held_part((0, 0, 0), (16, 16, 5), "belt_frame"),
        held_part((1, 1, 5), (15, 15, 5.1), "belt"),
        *[held_part((x, z, 5), (x + 2, z + 2, 8), "belt_frame") for x in (0, 14) for z in (0, 14)],
        (cyl(3.2 * s, 0.4 * s, segs=16, at=(0, (5.1 - 8) * s + 0.04, 0)), "iron"),
        held_part((1.5, 7.3, 5.1), (5, 8.7, 5.25), "belt_paint"),
        held_part((11, 7.3, 5.1), (14.5, 8.7, 5.25), "belt_paint"),
        held_part((7.3, 1.5, 5.1), (8.7, 5, 5.25), "belt_paint"),
    ]


def extractor():
    """mods/conveyor/extractor.gltf: a belt coming out of a hood."""
    return [
        held_part((0, 0, 0), (1.5, 16, 6), "belt_frame"), held_part((14.5, 0, 0), (16, 16, 6), "belt_frame"),
        held_part((1.5, 0, 1), (14.5, 9, 5), "belt"),
        held_part((0, 9, 0), (16, 16, 12), "belt_frame"),
        held_part((0, 9, 12), (16, 16, 12.6), "belt_paint"),
        held_part((3, 8.9, 5), (13, 9, 10), "belt"),
    ]


def from_block(path, tilt=0.0, size=0.16):
    """A block's own model (a glTF in the unit cube, feet at 0, front +Z) as a
    held one: its meshes in their rest pose, joined, at a held block's 0.16,
    about the middle, its front towards the eye. What a block drawn as a model
    looks like in a hand, on the ground and in the bag, the same as placed.
    `tilt` turns its top towards the eye by that many degrees: a thing that
    lies flat (a rail) is seen from above instead of edge on."""
    def build_it(name):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, path))
        new = [o for o in bpy.data.objects if o not in before]
        meshes = [o for o in new if o.type == "MESH"]
        for o in meshes:
            for mod in list(o.modifiers):
                o.modifiers.remove(mod)
            mw = o.matrix_world.copy()
            o.parent = None
            o.matrix_world = mw
        for o in new:
            if o.type != "MESH":
                bpy.data.objects.remove(o)
        bpy.ops.object.select_all(action="DESELECT")
        for o in meshes:
            o.select_set(True)
        bpy.context.view_layer.objects.active = meshes[0]
        if len(meshes) > 1:
            bpy.ops.object.join()
        obj = bpy.context.view_layer.objects.active
        obj.name = name
        obj.rotation_mode = "XYZ"   # an imported glTF turns by quaternion, and the icon turns by Euler
        obj.vertex_groups.clear()
        # Blender's x, -depth, up to the grip's x, up, depth, the middle of the
        # cell on the fist, at 0.16 a cell.
        m = (Matrix.Translation((0, 0.04, 0)) @ Matrix.Rotation(math.radians(tilt), 4, "X") @
             Matrix.Scale(size, 4) @
             Matrix.Rotation(math.radians(-90), 4, "X") @ Matrix.Translation((-0.5, 0.5, -0.5)))
        obj.data.transform(obj.matrix_world)
        obj.matrix_world = Matrix.Identity(4)
        obj.data.transform(m)
        # The workbench draws a material's viewport colour: the glTF's base colour.
        for mat in obj.data.materials:
            bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if mat.node_tree else None
            if bsdf is not None:
                mat.diffuse_color = tuple(bsdf.inputs["Base Color"].default_value)
        return obj
    return build_it


ITEMS = {
    "furnace:furnace": from_block("mods/furnace/furnace.gltf"),
    "chest:box": from_block("mods/chest/chest.gltf"),
    "craft:table": from_block("mods/craft/table.gltf"),
    "cinnabar:hopper": hopper(),
    "conveyor:belt": conveyor(),
    "conveyor:sorter": sorter(),
    "conveyor:extractor": extractor(),
    "jetpack:jetpack": jetpack(),
    "backpack:backpack": backpack(),
    "armpack:armpack": armpack(),
    "animals:beef": meat("raw_meat", "fat"),
    "animals:steak": meat("cooked_meat", "cooked_fat"),
    "animals:pork": meat("pork", "fat", stripe=False),
    "animals:cooked_pork": meat("cooked_pork", "cooked_fat", stripe=False),
    "mobs:flesh": [(lump(0.06, 7, rough=0.2, at=(0, 0.04, 0), scale=(1.2, 1, 0.6)), "flesh"),
                   (box((0.025, 0.025, 0.01), at=(0.03, 0.03, 0.03)), "fat"),
                   (box((0.02, 0.02, 0.01), at=(-0.03, 0.06, 0.028)), "fat")],
    "animals:egg": [(ball(0.045, at=(0, 0.05, 0), scale=(1, 1.3, 1)), "shell")],
    "animals:fried_egg": [(slab(ellipse(0.075, 0.065, 14), 0.01, at=(0, 0.04, 0)), "white"),
                          (ball(0.025, at=(0.01, 0.04, 0.005), scale=(1, 1, 0.5)), "yolk")],
    "animals:feather": [(cyl(0.004, 0.26, segs=5, at=(0, -0.04, 0)), "white"),
                        (slab([(0.0, 0.02), (0.04, 0.08), (0.05, 0.16), (0.03, 0.22), (0.0, 0.24),
                               (-0.028, 0.2), (-0.04, 0.12), (-0.022, 0.05)], 0.004,
                              at=(0, 0, 0)), "white")],
    "animals:leather": [(slab([(-0.07, -0.02), (-0.03, -0.035), (0.04, -0.03), (0.075, -0.01), (0.07, 0.09),
                               (0.035, 0.11), (-0.04, 0.105), (-0.075, 0.08)], 0.012, at=(0, 0.02, 0)), "leather")],
    "animals:seeds": [(ball(0.012, segs=6, rings=4, at=(x, 0.04 + y, z), scale=(1, 1.5, 0.8)), "seed")
                      for x, y, z in ((0, 0, 0), (0.025, 0.02, 0.005), (-0.02, 0.025, -0.004),
                                      (0.012, -0.022, 0.006), (-0.025, -0.012, 0.002))],
    "farm:melon_seeds": [(ball(0.011, segs=6, rings=4, at=(x, 0.04 + y, z), scale=(1, 1.6, 0.5)), "melon_seed")
                         for x, y, z in ((0, 0, 0), (0.024, 0.018, 0.004), (-0.022, 0.022, -0.003),
                                         (0.01, -0.024, 0.005))],
    "farm:pumpkin_seeds": [(ball(0.014, segs=6, rings=4, at=(x, 0.04 + y, z), scale=(1, 1.5, 0.45)), "pumpkin_seed")
                           for x, y, z in ((0, 0, 0), (0.028, 0.02, 0.004), (-0.026, 0.024, -0.003),
                                           (0.012, -0.028, 0.005))],
    "animals:shears": [
        (slab([(0.0, 0.0), (0.012, 0.0), (0.004, 0.16), (-0.004, 0.14)], 0.006, at=(0, 0, 0.004),
              rot=(0, 0, 12)), "iron"),
        (slab([(0.0, 0.0), (-0.012, 0.0), (-0.004, 0.16), (0.004, 0.14)], 0.006, at=(0, 0, -0.004),
              rot=(0, 0, -12)), "iron"),
        (ring(0.022, 0.006, at=(0.024, -0.03, 0), rot=(90, 0, 0), minor_segs=5), "grip"),
        (ring(0.022, 0.006, at=(-0.024, -0.03, 0), rot=(90, 0, 0), minor_segs=5), "grip"),
    ],
    "animals:wool": [(ball(r, at=(x, 0.04 + y, z)), "wool")
                     for r, x, y, z in ((0.045, 0, 0, 0), (0.035, 0.04, 0.01, 0.01), (0.035, -0.04, -0.01, 0.005),
                                        (0.032, 0.0, 0.04, 0.02), (0.032, 0.0, -0.035, 0.015),
                                        (0.03, 0.02, 0.0, 0.04))],
    "cane:book": [(box((0.13, 0.17, 0.008), at=(0, 0.04, 0.02)), "cover"),
                  (box((0.13, 0.17, 0.008), at=(0, 0.04, -0.02)), "cover"),
                  (box((0.012, 0.17, 0.048), at=(-0.065, 0.04, 0)), "cover"),
                  (box((0.12, 0.16, 0.034), at=(0.002, 0.04, 0)), "paper"),
                  (box((0.03, 0.03, 0.004), at=(0, 0.04, 0.025)), "gold")],
    "cane:paper": [(box((0.14, 0.17, 0.003), at=(0, 0.05, 0), rot=(10, 0, 0)), "paper")],
    "farm:bread": [(ball(0.05, at=(0, 0.04, 0), scale=(1, 2.0, 0.75)), "crust")] +
                  [(box((0.07, 0.01, 0.01), at=(0, 0.04 + d, 0.036), rot=(0, 0, 20)), "dark_crust")
                   for d in (-0.05, 0.0, 0.05)],
    "farm:wheat": [(cyl(0.004, 0.26, segs=4, at=(0, -0.06, 0), rot=(0, 0, a)), "straw") for a in (-12, -6, 0, 6, 12)] +
                  [(ball(0.012, segs=6, rings=4,
                         at=(-math.sin(math.radians(a)) * 0.23, -0.06 + math.cos(math.radians(a)) * 0.23, 0),
                         rot=(0, 0, a), scale=(1, 3, 1)), "grain") for a in (-12, -6, 0, 6, 12)],
    "furnace:copper_ingot": ingot("copper"),
    "furnace:gold_ingot": ingot("gold"),
    "furnace:iron_ingot": ingot("iron"),
    "mobs:bone": [(cyl(0.016, 0.2, segs=6, at=(0, -0.06, 0)), "bone")] +
                 [(ball(0.024, segs=8, rings=6, at=(x, y, 0)), "bone")
                  for y in (-0.065, 0.145) for x in (-0.016, 0.016)],
    "lakes:bucket": bucket(False),
    "lakes:bucket_water": bucket(True),
    "ore:coal": [(lump(0.055, 3, rough=0.3, at=(0, 0.04, 0), scale=(1.1, 1, 0.8)), "coal")],
    "furnace:charcoal": [(lump(0.05, 7, rough=0.35, at=(0, 0.04, 0), scale=(1.3, 0.8, 0.7)), "charcoal")],
    "ore:raw_copper": raw("raw_copper", "verdigris", 11),
    "ore:raw_iron": raw("raw_iron", "raw_iron_dark", 21),
    "ore:raw_gold": raw("raw_gold", "dark_gold", 31),
    "ore:lapis": raw("lapis", "fleck", 41),
    "ore:cinnabar": [(cyl(0.07, 0.03, segs=10, r2=0.015, at=(0, 0.04, -0.015), rot=(90, 0, 0)), "cinnabar")] +
                    [(box((0.012, 0.012, 0.012), at=(x, 0.04 + y, 0.0)), "cinnabar")
                     for x, y in ((0.06, 0.04), (-0.06, 0.03), (0.02, -0.06), (-0.04, -0.05))],
    "ore:diamond": gem(0.05, 0.02, 0.05, 8, "diamond"),
    "ore:ruby": gem(0.035, 0.05, 0.05, 6, "ruby"),
    "palette:brush": [(cyl(0.012, 0.3, segs=6, at=(0, -0.08, 0)), "wood"),
                      (cyl(0.014, 0.04, segs=8, at=(0, 0.22, 0)), "iron"),
                      (cyl(0.014, 0.05, segs=8, r2=0.004, at=(0, 0.26, 0)), "red"),
                      (box((0.01, 0.02, 0.01), at=(0.01, 0.275, 0.006)), "green"),
                      (box((0.01, 0.02, 0.01), at=(-0.01, 0.275, -0.004)), "blue")],
    # The line hangs from the tip back along the rod, down the screen beside it.
    "pets:rod": [(cyl(0.01, 0.66, segs=6, r2=0.005, at=(0, -0.06, 0)), "dark_wood"),
                 (cyl(0.022, 0.02, segs=10, at=(0.018, 0.02, 0), rot=(0, 0, 90)), "dark_iron"),
                 (cyl(0.002, 0.3, segs=4, at=(0.012, 0.6, 0), rot=(0, 0, 180)), "line"),
                 (ring(0.012, 0.002, start=180, sweep=180, segs=6, minor_segs=4, at=(0.024, 0.3, 0),
                       rot=(90, 0, 0)), "line")],
    "pets:fish": [(ball(0.04, at=(0, 0.04, 0), scale=(1.1, 2.2, 0.7)), "fish"),
                  (slab([(0, 0), (0.04, -0.05), (-0.04, -0.05)], 0.006, at=(0, -0.04, 0)), "fin"),
                  (slab([(0, 0), (0.03, 0.025), (0.03, -0.025)], 0.004, at=(0.04, 0.05, 0)), "fin"),
                  (ball(0.008, segs=6, rings=4, at=(0.012, 0.11, 0.024)), "eye")],
    "screwdriver:screwdriver": [(cyl(0.018, 0.18, segs=6, at=(0, -0.06, 0)), "red"),
                                (cyl(0.006, 0.16, segs=6, at=(0, 0.12, 0)), "iron"),
                                (box((0.014, 0.02, 0.003), at=(0, 0.285, 0)), "iron")],
    "timber:stick": [(cyl(0.014, 0.38, segs=6, at=(0, -0.08, 0)), "wood")],
    "archery:bow": bow(0),
    "archery:bow_pulling_0": bow(1),
    "archery:bow_pulling_1": bow(2),
    "archery:bow_pulling_2": bow(3),
    "archery:bow_left": bow(0, slant=False),
    "archery:bow_left_bow_aim": bow(3, slant=False),
    "archery:arrow": arrow_parts((0, -0.2, 0), (0, 0.32, 0)),
    "archery:string": [(ring(0.04, 0.0035, segs=18, minor_segs=4, at=(x, 0.04 + y, 0), rot=(90, 0, a),
                             scale=(1, 1, 0.55)), "white")
                        for x, y, a in ((-0.02, 0.01, -25), (0.0, -0.005, 5), (0.02, 0.012, 35))] +
                       [(rod((0.05, 0.02, 0.0), (0.075, -0.03, 0.004), 0.0035, segs=4), "white"),
                        (rod((0.075, -0.03, 0.004), (0.06, -0.07, 0.0), 0.0035, segs=4), "white")],
    "gravel:flint": [(lump(0.05, 13, rough=0.22, at=(0, 0.04, 0), scale=(1, 1.25, 0.55)), "flint")],
    "inferno:cinder_rod": [(cyl(0.016, 0.38, segs=6, at=(0, -0.08, 0)), "cinder")] +
                        [(cyl(0.019, 0.02, segs=6, at=(0, y, 0)), "cinder_band") for y in (0.0, 0.1, 0.2)],
    "inferno:wraith_tear": [(tear(0.035, at=(0, 0.04, 0), rot=(-90, 0, 0)), "tear")],
    "inferno:gold_nugget": [(lump(r, s, at=(x, 0.04 + y, z), scale=(1, 1, 0.8)), "gold")
                           for r, s, x, y, z in ((0.02, 1, 0, 0, 0), (0.016, 2, 0.022, 0.012, -0.004),
                                                 (0.014, 3, -0.016, 0.02, 0.0))],
    # A cluster of white crystals; a little heap of glowing dust.
    "inferno:quartz": gem(0.03, 0.05, 0.04, 6, "quartz") +
                      [(cyl(0.018, 0.04, segs=6, r2=0.008, at=(x, 0.03, 0.0), rot=(0, 0, a)), "quartz")
                       for x, a in ((0.03, -30), (-0.028, 25))],
    "inferno:cinder_powder": [(lump(0.024, s, rough=0.3, at=(x, 0.03 + y, 0), scale=(1, 0.6, 0.8)), "cinder")
                              for s, x, y in ((2, -0.02, 0), (4, 0.022, 0.004), (6, 0.0, 0.026))],
    "infernoportal:lighter": [(ring(0.035, 0.008, start=-120, sweep=280, segs=12, at=(0, 0.04, 0.0),
                                   rot=(90, 0, 0)), "iron"),
                             (lump(0.025, 5, rough=0.25, at=(0.05, 0.02, -0.01)), "flint")],
}

# The tools of every material: a shape of its own for each, not one shape in
# five colours. Wood is whittled -- thick, square, blunt; stone (the hoe only:
# the other four are the robot's tool_* bones) knapped, a rough lump lashed
# on; iron forged -- the plain working shape, a dark collar where head meets
# shaft; gold made for show -- slender, banded handle, a gold knob at the end;
# diamond cut -- crystal heads to sharp points on a wrapped grip, a gem in the
# collar. Heads stand out along Z, as the iron pick's has always done; a
# shovel's blade and a sword's lie in XY, facing the eye.
M["lashing"] = material("Lashing", (0.62, 0.50, 0.30))


def handle(head, length=0.52, top=0.44):
    """The shaft from y = top - length up to the head, and what each material
    does to it."""
    y0 = top - length
    if head == "wood":
        return [(box((0.036, length, 0.036), at=(0, y0 + length / 2, 0)), "dark_wood")]
    if head == "stone":
        return [(cyl(0.017, length, segs=6, at=(0, y0, 0)), "wood"),
                (cyl(0.022, 0.06, segs=6, at=(0, top - 0.09, 0)), "lashing")]
    if head == "iron":
        return [(cyl(0.016, length, segs=6, at=(0, y0, 0)), "wood"),
                (cyl(0.022, 0.05, segs=8, at=(0, top - 0.07, 0)), "dark_iron")]
    if head == "gold":
        return ([(cyl(0.014, length, segs=8, at=(0, y0, 0)), "dark_wood"),
                 (ball(0.024, segs=10, rings=6, at=(0, y0, 0)), "gold"),
                 (cyl(0.02, 0.04, segs=10, at=(0, top - 0.06, 0)), "dark_gold")] +
                [(cyl(0.018, 0.012, segs=8, at=(0, y0 + 0.08 + 0.09 * i, 0)), "gold") for i in range(3)])
    # diamond
    return [(cyl(0.016, length, segs=8, at=(0, y0, 0)), "dark_wood"),
            (cyl(0.019, 0.2, segs=8, at=(0, y0 + 0.02, 0)), "grip"),
            (cyl(0.024, 0.05, segs=8, at=(0, top - 0.07, 0)), "dark_iron"),
            (ball(0.012, segs=6, rings=4, at=(0, top - 0.045, 0.022), scale=(1, 1, 0.6)), "diamond")]


def side(points, thick, y, head, flip=False):
    """A head drawn as `points` in (out along Z, up), set at height y."""
    pts = [(-x, h) for x, h in points] if flip else points
    return (slab(pts, thick, at=(0, y, 0), rot=(0, 90, 0)), head)


def pick(head):
    if head == "wood":
        return handle(head) + [(box((0.05, 0.055, 0.26), at=(0, 0.44, 0)), "wood"),
                               (box((0.04, 0.03, 0.04), at=(0, 0.48, 0)), "dark_wood")]
    if head == "iron":
        return handle(head) + [side([(-0.16, 0.0), (-0.06, 0.02), (0.06, 0.02), (0.16, 0.0), (0.06, -0.025),
                                     (-0.06, -0.025)], 0.03, 0.425, head)]
    if head == "gold":   # long and thin, its points swept down
        return handle(head) + [side([(-0.2, -0.04), (-0.1, 0.012), (0.0, 0.02), (0.1, 0.012), (0.2, -0.04),
                                     (0.1, -0.005), (0.0, -0.012), (-0.1, -0.005)], 0.018, 0.43, head)]
    # diamond: a crystal bar, a long point each way and a ridge on top
    return handle(head) + [side([(-0.21, 0.0), (-0.07, 0.035), (0.0, 0.05), (0.07, 0.035), (0.21, 0.0),
                                 (0.07, -0.03), (0.0, -0.035), (-0.07, -0.03)], 0.034, 0.43, head),
                           (cyl(0.02, 0.05, segs=4, r2=0.0, at=(0, 0.47, 0)), head)]


def axe(head):
    if head == "wood":
        return handle(head) + [(box((0.04, 0.11, 0.1), at=(0, 0.4, 0.06)), "wood"),
                               (box((0.03, 0.05, 0.04), at=(0, 0.4, -0.03)), "wood")]
    if head == "iron":
        return handle(head) + [side([(0.0, -0.04), (0.06, -0.05), (0.12, -0.08), (0.13, 0.06), (0.06, 0.04),
                                     (0.0, 0.04)], 0.025, 0.39, head)]
    if head == "gold":   # two bits, thin, a curve each way
        bit = [(0.0, -0.03), (0.07, -0.04), (0.12, -0.08), (0.135, 0.0), (0.12, 0.08), (0.07, 0.04), (0.0, 0.03)]
        return handle(head) + [side(bit, 0.016, 0.4, head), side(bit, 0.016, 0.4, head, flip=True)]
    # diamond: a bearded crescent one way, a spike the other
    return handle(head) + [side([(0.0, -0.035), (0.05, -0.06), (0.1, -0.13), (0.14, -0.06), (0.15, 0.03),
                                 (0.12, 0.08), (0.05, 0.04), (0.0, 0.035)], 0.026, 0.39, head),
                           side([(0.0, -0.02), (0.09, 0.0), (0.0, 0.02)], 0.022, 0.4, head, flip=True)]


def shovel(head):
    if head == "wood":   # a paddle
        return handle(head, top=0.4) + [(box((0.1, 0.13, 0.025), at=(0, 0.465, 0)), "wood")]
    if head == "iron":
        return handle(head, top=0.42) + [(slab([(-0.045, 0.0), (0.045, 0.0), (0.045, 0.1), (0.0, 0.135),
                                                (-0.045, 0.1)], 0.012, at=(0, 0.41, 0)), head)]
    if head == "gold":   # a round spade
        pts = [(0.05 * math.cos(math.radians(a)), 0.065 + 0.07 * math.sin(math.radians(a)))
               for a in range(-90, 270, 30)]
        return handle(head, top=0.42) + [(slab(pts, 0.01, at=(0, 0.41, 0)), head)]
    # diamond: a pointed blade with a raised crystal spine
    return handle(head, top=0.42) + [(slab([(-0.05, 0.0), (0.05, 0.0), (0.055, 0.08), (0.0, 0.17),
                                            (-0.055, 0.08)], 0.012, at=(0, 0.41, 0)), head),
                                     (box((0.012, 0.13, 0.022), at=(0, 0.47, 0)), head)]


def sword(head):
    if head == "wood":   # a training sword: wide, blunt, square
        return [(box((0.032, 0.13, 0.032), at=(0, 0.005, 0)), "dark_wood"),
                (box((0.13, 0.03, 0.04), at=(0, 0.085, 0)), "dark_wood"),
                (box((0.065, 0.36, 0.028), at=(0, 0.28, 0)), "wood")]
    if head == "iron":
        return [(cyl(0.016, 0.13, segs=6, at=(0, -0.06, 0)), "wood"),
                (box((0.11, 0.02, 0.03), at=(0, 0.075, 0)), "dark_iron"),
                (slab([(-0.025, 0.085), (0.025, 0.085), (0.025, 0.46), (0.0, 0.51), (-0.025, 0.46)], 0.012), head)]
    if head == "gold":   # slender, a swept guard, a knob
        return [(cyl(0.013, 0.13, segs=8, at=(0, -0.06, 0)), "dark_wood"),
                (ball(0.022, segs=10, rings=6, at=(0, -0.065, 0)), "gold"),
                (ring(0.07, 0.01, start=200, sweep=140, segs=10, minor_segs=5, at=(0, 0.14, 0),
                      rot=(90, 0, 0)), "dark_gold"),
                (slab([(-0.017, 0.08), (0.017, 0.08), (0.017, 0.5), (0.0, 0.55), (-0.017, 0.5)], 0.009), head)]
    # diamond: broad, a dark fuller up the middle, a gem in the guard
    return [(cyl(0.016, 0.13, segs=8, at=(0, -0.06, 0)), "grip"),
            (ball(0.02, segs=8, rings=6, at=(0, -0.065, 0)), "dark_iron"),
            (slab([(-0.08, 0.06), (0.08, 0.06), (0.06, 0.09), (-0.06, 0.09)], 0.03), "dark_iron"),
            (ball(0.016, segs=6, rings=4, at=(0, 0.075, 0.016), scale=(1, 1, 0.6)), head),
            (slab([(-0.036, 0.09), (0.036, 0.09), (0.03, 0.44), (0.0, 0.52), (-0.03, 0.44)], 0.014), head),
            (box((0.01, 0.3, 0.017), at=(0, 0.25, 0)), "dark_iron")]


def hoe(head):
    if head == "wood":
        return handle(head) + [(box((0.045, 0.05, 0.05), at=(0, 0.43, 0)), "wood"),
                               (box((0.04, 0.02, 0.1), at=(0, 0.415, 0.065)), "wood")]
    if head == "stone":   # a knapped blade lashed on
        return handle(head) + [(lump(0.045, 7, rough=0.2, at=(0, 0.42, 0.05), scale=(0.5, 0.6, 1.6)), "stone")]
    thick = {"iron": 0.02, "gold": 0.014, "diamond": 0.022}[head]
    blade = {"iron": [(-0.02, -0.02), (0.11, -0.03), (0.12, 0.0), (0.0, 0.025), (-0.02, 0.02)],
             "gold": [(-0.02, -0.015), (0.08, -0.02), (0.13, -0.06), (0.12, 0.0), (0.0, 0.02), (-0.02, 0.015)],
             "diamond": [(-0.03, -0.02), (0.06, -0.025), (0.14, -0.05), (0.13, 0.01), (0.0, 0.03),
                         (-0.03, 0.02)]}[head]
    return handle(head) + [side(blade, thick, 0.43, head)]


TOOL_SHAPES = {"pick": pick, "axe": axe, "shovel": shovel, "sword": sword, "hoe": hoe}
for _kind, _shape in TOOL_SHAPES.items():
    for _head in ("wood", "stone", "iron", "gold", "diamond"):
        if _head == "stone" and _kind != "hoe":
            continue   # the robot's tool_* bones
        name = {"wood": "farm:hoe" if _kind == "hoe" else f"tools:wood_{_kind}",
                "stone": "tools:stone_hoe"}.get(_head, f"furnace:{_head}_{_kind}")
        ITEMS[name] = _shape(_head)

# The laboratory's torch (the engineer's, found at the backrooms' exit) and
# its frost (the crypt's): what the last fight's dark and last form ask for.
ITEMS["lab:torch"] = [(cyl(0.02, 0.13, segs=10, at=(0, -0.02, 0)), "dark_iron"),
                      (cyl(0.021, 0.04, segs=10, r2=0.032, at=(0, 0.11, 0)), "dark_iron"),
                      (cyl(0.029, 0.006, segs=12, at=(0, 0.15, 0)), "torch_lens"),
                      (box((0.012, 0.03, 0.012), at=(0, 0.03, 0.02)), "iron")]
ITEMS["lab:frost"] = gem(0.04, 0.05, 0.09, 6, "frost") + [
    (cyl(0.012, 0.06, segs=5, r2=0.0, at=(0.035, 0.06, 0), rot=(0, 0, -30)), "frost"),
    (cyl(0.01, 0.05, segs=5, r2=0.0, at=(-0.03, 0.07, 0), rot=(0, 0, 35)), "frost")]

# The backrooms' two compasses: a brass case facing the eye, a needle red at
# its tip; the face yellow as Level 0's wallpaper for the way in, green as the
# exit's signs for the way out.
for which, face in (("in", (0.85, 0.76, 0.38)), ("out", (0.24, 0.86, 0.35))):
    M[f"compass_{which}"] = material(f"Compass_{which}", face)
    ITEMS[f"backrooms:compass_{which}"] = [
        (cyl(0.045, 0.014, segs=20, rot=(90, 0, 0), at=(0, 0.04, -0.007)), "gold"),
        (ring(0.042, 0.005, segs=20, rot=(90, 0, 0), at=(0, 0.04, 0.007)), "dark_gold"),
        (cyl(0.038, 0.002, segs=20, rot=(90, 0, 0), at=(0, 0.04, 0.007)), f"compass_{which}"),
        (box((0.009, 0.032, 0.003), at=(0, 0.056, 0.01)), "red"),
        (box((0.009, 0.032, 0.003), at=(0, 0.024, 0.01)), "white"),
        (ball(0.005, at=(0, 0.04, 0.012)), "dark_gold")]

# What the backrooms' creatures leave: a Bacteria's black filament, wound like
# a hair, and a tooth of a Smiler's grin, glowing as the grin does. Two of each
# are the compass to the way out.
M["filament"] = material("Filament", (0.06, 0.06, 0.07), 0.0, 0.3)
M["smiler_tooth"] = material("SmilerTooth", (0.97, 0.97, 0.92), glow=True)
_wave = [(0.025 * math.sin(i * 1.1), -0.06 + 0.026 * i, 0.004 * math.cos(i * 1.7)) for i in range(10)]
ITEMS["backrooms:filament"] = [(rod(a, b, 0.006, segs=5), "filament") for a, b in zip(_wave, _wave[1:])]
ITEMS["backrooms:smiler_tooth"] = [(cyl(0.02, 0.07, segs=8, r2=0.002, at=(0, 0.03, 0)), "smiler_tooth"),
                                  (ball(0.021, segs=8, rings=6, at=(0, 0.03, 0), scale=(1, 0.6, 1)), "smiler_tooth")]

# The backrooms' torch, found in their chests: the laboratory's.
ITEMS["backrooms:torch"] = [(bm.copy(), m) for bm, m in ITEMS["lab:torch"]]   # build() frees what it uses

# The seven keys of the ending (mods/keys): a bow in the fist, the shank up
# the screen, two bits at its end; each in its world's colours, as its icon
# (tools/make_key_textures.py).
KEY_COLOURS = {
    "pista": ((0.84, 0.16, 0.16), (0.96, 0.96, 0.96)), "inferno": ((0.90, 0.35, 0.08), (0.35, 0.08, 0.08)),
    "arena": ((0.47, 0.51, 0.55), (0.78, 0.16, 0.12)), "arpg": ((0.59, 0.47, 0.24), (0.24, 0.63, 0.86)),
    "chambers": ((0.92, 0.92, 0.92), (0.16, 0.51, 1.00)), "backrooms": ((0.84, 0.76, 0.35), (0.35, 0.31, 0.16)),
    "parkour": ((0.96, 0.55, 0.08), (0.12, 0.12, 0.12)),
}
for w, (body, bit) in KEY_COLOURS.items():
    M[f"key_{w}"] = material(f"Key_{w}", body, 0.8, 0.35)
    M[f"key_{w}_bit"] = material(f"KeyBit_{w}", bit, 0.6, 0.4)
    ITEMS[f"keys:{w}"] = [(ring(0.028, 0.009, segs=14, at=(0, 0.0, 0), rot=(90, 0, 0)), f"key_{w}"),
                         (box((0.014, 0.13, 0.014), at=(0, 0.09, 0)), f"key_{w}"),
                         (box((0.03, 0.014, 0.012), at=(0.02, 0.14, 0)), f"key_{w}_bit"),
                         (box((0.024, 0.012, 0.012), at=(0.017, 0.115, 0)), f"key_{w}_bit"),
                         (ball(0.009, at=(0, 0.0, 0.006)), f"key_{w}_bit")]

# The sandbox's newer things (2026-10-28): a bucket of milk, cheese and a cake
# (mods/animals), the hollows' crystal and heart (mods/deep), the compass and
# the map (mods/maps), a relic's shard, the blueprints, a parcel, the flasks
# and potions (mods/alchemy), gunpowder; and the boat and the cart as small
# copies of themselves.
for key, rgb, metal, rough, glow in (
        ("milk", (0.96, 0.95, 0.90), 0.0, 0.4, False), ("cheese", (0.98, 0.80, 0.30), 0.0, 0.6, False),
        ("cheese_rind", (0.88, 0.62, 0.18), 0.0, 0.7, False), ("sponge", (0.62, 0.40, 0.22), 0.0, 0.8, False),
        ("icing", (0.97, 0.96, 0.93), 0.0, 0.5, False), ("cherry", (0.80, 0.08, 0.10), 0.0, 0.3, False),
        ("crystal", (0.74, 0.47, 0.98), 0.0, 0.1, True), ("heart", (0.60, 0.20, 0.85), 0.2, 0.2, True),
        ("brass", (0.80, 0.62, 0.28), 1.0, 0.35, False), ("dial", (0.95, 0.93, 0.86), 0.0, 0.6, False),
        ("map", (0.86, 0.80, 0.62), 0.0, 0.8, False), ("map_land", (0.45, 0.62, 0.32), 0.0, 0.8, False),
        ("map_sea", (0.35, 0.55, 0.80), 0.0, 0.8, False), ("relic", (0.47, 0.90, 0.80), 0.0, 0.1, True),
        ("blueprint", (0.24, 0.41, 0.75), 0.0, 0.7, False), ("parcel", (0.70, 0.52, 0.32), 0.0, 0.8, False),
        ("twine", (0.95, 0.90, 0.78), 0.0, 0.8, False), ("glass", (0.82, 0.92, 0.96), 0.0, 0.05, False),
        ("cork", (0.62, 0.44, 0.26), 0.0, 0.9, False), ("powder", (0.33, 0.33, 0.34), 0.0, 0.9, False)):
    M[key] = material(key.capitalize() + "_new", rgb, metal, rough, glow=glow)
POTIONS = {"flask_water": (0.25, 0.48, 0.86), "night_sight": (0.31, 0.84, 0.90), "swiftness": (0.94, 0.86, 0.35),
           "stoneskin": (0.67, 0.47, 0.94), "mending": (0.92, 0.31, 0.35), "haste": (0.94, 0.59, 0.24),
           "water_breathing": (0.24, 0.78, 0.63), "fire_resistance": (0.96, 0.43, 0.16),
           "vigour": (0.63, 0.88, 0.27)}


def flask(liquid):
    """A round bottle, its neck up the screen, a cork; the body the colour of
    what is in it (the glass is not drawn see-through), a glint on it."""
    return [(ball(0.048, segs=14, rings=10, at=(0, 0.03, 0)), liquid or "glass"),
            (cyl(0.016, 0.06, segs=10, at=(0, 0.07, 0)), "glass"),
            (cyl(0.019, 0.022, segs=10, at=(0, 0.125, 0)), "cork"),
            (ball(0.009, segs=6, rings=4, at=(-0.022, 0.05, 0.04)), "white")]


def miniature(path, size):
    """A model worn by a body (a boat, a cart: the robot's rig, feet at 0, front
    +Y) small in the hand: its meshes joined, its longest side `size`, upright
    up the screen, about the fist."""
    def build_it(name):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, path))
        new = [o for o in bpy.data.objects if o not in before]
        meshes = [o for o in new if o.type == "MESH" and o.name.lower().find("icosphere") < 0]
        for o in meshes:
            for mod in list(o.modifiers):
                o.modifiers.remove(mod)
            mw = o.matrix_world.copy()
            o.parent = None
            o.matrix_world = mw
        for o in new:
            if o not in meshes:
                bpy.data.objects.remove(o)
        bpy.ops.object.select_all(action="DESELECT")
        for o in meshes:
            o.select_set(True)
        bpy.context.view_layer.objects.active = meshes[0]
        if len(meshes) > 1:
            bpy.ops.object.join()
        obj = bpy.context.view_layer.objects.active
        obj.name = name
        obj.rotation_mode = "XYZ"
        obj.vertex_groups.clear()
        obj.data.transform(obj.matrix_world)
        obj.matrix_world = Matrix.Identity(4)
        lo = Vector((min(v.co[i] for v in obj.data.vertices) for i in range(3)))
        hi = Vector((max(v.co[i] for v in obj.data.vertices) for i in range(3)))
        k = size / max(hi - lo)
        mid = (lo + hi) / 2
        # Blender's up to the grip's up (+Y), its front away from the eye.
        obj.data.transform(Matrix.Translation((0, 0.05, 0)) @ Matrix.Scale(k, 4) @
                           Matrix.Rotation(math.radians(-90), 4, "X") @ Matrix.Translation(-mid))
        # The file's own colours: the importer loses them on some (the kart's, 0.8 all round).
        with open(os.path.join(ROOT, path)) as f:
            source = {m.get("name"): m for m in json.load(f)["materials"]}
        for mat in obj.data.materials:
            bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if mat.node_tree else None
            if bsdf is not None:
                c = source.get(mat.name.split(".")[0], {}).get("pbrMetallicRoughness", {}).get("baseColorFactor")
                if c:
                    bsdf.inputs["Base Color"].default_value = tuple(c)
                mat.diffuse_color = tuple(bsdf.inputs["Base Color"].default_value)
        return obj
    return build_it


class Wrapped:
    """A block's own model that wears a picture (crossed quads cut out by
    alpha: a flower, a sapling, cane) held as itself: the block's glTF written
    again under one more node that places it as from_block would -- the same
    triangles and the same picture, which a Blender export would lose. What
    the file names beside it is copied beside the held one when that is in
    another mod."""

    def __init__(self, path, size=0.16, tilt=0.0):
        self.path, self.size, self.tilt = path, size, tilt

    def source(self):
        src = os.path.join(ROOT, self.path)
        with open(src) as f:
            return json.load(f), src

    def matrix(self):
        b = (Matrix.Translation((0, 0.04, 0)) @ Matrix.Rotation(math.radians(self.tilt), 4, "X") @
             Matrix.Scale(self.size, 4) @
             Matrix.Rotation(math.radians(-90), 4, "X") @ Matrix.Translation((-0.5, 0.5, -0.5)))
        c = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1)))   # Blender to glTF
        return c @ b @ c.inverted()

    def write(self, item):
        mod, name = item.split(":")
        g, src = self.source()
        out_dir = mod_dir(mod)
        same_dir = os.path.samefile(os.path.dirname(src), out_dir)
        for kind, ext_default in (("buffers", ".bin"), ("images", ".png")):
            things = g.get(kind, [])
            for i, t in enumerate(things):
                uri = t.get("uri")
                if not uri or uri.startswith("data:") or same_dir:
                    continue
                ext = os.path.splitext(uri)[1] or ext_default
                new = f"{name}_held{'' if len(things) == 1 else '_' + str(i)}{ext}"
                with open(os.path.join(os.path.dirname(src), uri), "rb") as a, \
                        open(os.path.join(out_dir, new), "wb") as b:
                    b.write(a.read())
                t["uri"] = new
        m = self.matrix()
        scene = g["scenes"][g.get("scene", 0)]
        g["nodes"].append({"name": f"{mod}_{name}_held",
                           "matrix": [round(m[r][c], 6) for c in range(4) for r in range(4)],
                           "children": scene["nodes"]})
        scene["nodes"] = [len(g["nodes"]) - 1]
        out = os.path.join(out_dir, f"{name}_held.gltf")
        with open(out, "w") as f:
            json.dump(g, f, separators=(",", ":"))
        return out


class TexturedBoxes(Wrapped):
    """Boxes in the cell (x0, y0, z0, x1, y1, z1) wearing the block's own face
    pictures from assets/textures -- {"top", "bottom", "side", "front"} to a
    file -- as a block glTF, held as Wrapped holds one: a gate shows its name
    and arrow, a mirror its glass. Each face shows the part of its picture
    the box covers, the first rows of a side on a low box, as the world draws
    a box."""

    def __init__(self, boxes, faces, size=0.16, tilt=0.0):
        super().__init__(None, size, tilt)
        self.boxes, self.faces = boxes, faces

    def source(self):
        import base64
        import struct
        files = sorted(set(self.faces.values()))
        prims = {f: ([], [], [], []) for f in files}     # positions, normals, uvs, indices
        for x0, y0, z0, x1, y1, z1 in self.boxes:
            quads = {   # face: corners counter-clockwise seen from outside, normal, uv of each corner
                "top": ([(x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)], (0, 1, 0),
                        [(x0, z1), (x1, z1), (x1, z0), (x0, z0)]),
                "bottom": ([(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], (0, -1, 0),
                           [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]),
                "front": ([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], (0, 0, 1),
                          [(x0, y1 - y0), (x1, y1 - y0), (x1, 0), (x0, 0)]),
                "back": ([(x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)], (0, 0, -1),
                         [(1 - x1, y1 - y0), (1 - x0, y1 - y0), (1 - x0, 0), (1 - x1, 0)]),
                "right": ([(x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)], (1, 0, 0),
                          [(1 - z1, y1 - y0), (1 - z0, y1 - y0), (1 - z0, 0), (1 - z1, 0)]),
                "left": ([(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], (-1, 0, 0),
                         [(z0, y1 - y0), (z1, y1 - y0), (z1, 0), (z0, 0)]),
            }
            for face, (corners, normal, uvs) in quads.items():
                f = self.faces.get(face) or self.faces["side"]
                pos, nrm, uv, idx = prims[f]
                base = len(pos)
                pos += corners
                nrm += [normal] * 4
                uv += uvs
                idx += [base, base + 1, base + 2, base, base + 2, base + 3]
        blob, views, accessors, meshes = b"", [], [], []
        for mi, f in enumerate(files):
            pos, nrm, uv, idx = prims[f]
            first = len(accessors)
            for data, kind, comp in ((pos, "VEC3", 3), (nrm, "VEC3", 3), (uv, "VEC2", 2)):
                raw = b"".join(struct.pack("<%df" % comp, *v) for v in data)
                views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": 34962})
                acc = {"bufferView": len(views) - 1, "componentType": 5126, "count": len(data), "type": kind}
                if kind == "VEC3" and data is pos:
                    acc["min"] = [min(v[i] for v in pos) for i in range(3)]
                    acc["max"] = [max(v[i] for v in pos) for i in range(3)]
                accessors.append(acc)
                blob += raw
            raw = struct.pack("<%dH" % len(idx), *idx)
            raw += b"\0" * (-len(raw) % 4)
            views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(idx) * 2, "target": 34963})
            accessors.append({"bufferView": len(views) - 1, "componentType": 5123, "count": len(idx), "type": "SCALAR"})
            blob += raw
            meshes.append({"attributes": {"POSITION": first, "NORMAL": first + 1, "TEXCOORD_0": first + 2},
                           "indices": first + 3, "material": mi})
        g = {"asset": {"version": "2.0", "generator": "cubes-and-portals tools/make_held_models.py"},
             "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": "block", "mesh": 0}],
             "meshes": [{"name": "block", "primitives": meshes}],
             "materials": [{"name": os.path.splitext(f)[0], "pbrMetallicRoughness": {
                 "baseColorTexture": {"index": i}, "metallicFactor": 0, "roughnessFactor": 1}}
                 for i, f in enumerate(files)],
             "textures": [{"source": i, "sampler": 0} for i in range(len(files))],
             "samplers": [{"magFilter": 9728, "minFilter": 9728}],
             "images": [{"uri": f} for f in files],
             "buffers": [{"byteLength": len(blob),
                          "uri": "data:application/octet-stream;base64," + base64.b64encode(blob).decode()}],
             "bufferViews": views, "accessors": accessors}
        return g, os.path.join(TEXTURES, "block.gltf")


def imported(path, name):
    """A glTF's meshes as one object where the file puts them, to look at."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in new if o.type == "MESH"]
    for o in meshes:
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
    for o in new:
        if o.type != "MESH":
            bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    obj.rotation_mode = "XYZ"
    obj.data.transform(obj.matrix_world)
    obj.matrix_world = Matrix.Identity(4)
    return obj


ITEMS["animals:milk"] =[(bm_, "milk" if m_ == "water" else m_) for bm_, m_ in bucket(True)]
ITEMS["animals:cheese"] = [(slab([(-0.07, -0.02), (0.07, -0.02), (0.0, 0.11)], 0.05, at=(0, 0.02, 0)), "cheese"),
                           (slab([(-0.07, -0.02), (0.07, -0.02), (0.07, -0.005), (-0.07, -0.005)], 0.052,
                                 at=(0, 0.02, 0)), "cheese_rind")] + \
    [(ball(0.008, segs=6, rings=4, at=(x, 0.04 + y, 0.026)), "cheese_rind") for x, y in ((-0.02, 0.0), (0.015, 0.03), (0.0, -0.01))]
ITEMS["animals:cake"] = [(cyl(0.07, 0.045, segs=16, at=(0, 0.0, 0), rot=(90, 0, 0)), "sponge"),
                         (cyl(0.072, 0.012, segs=16, at=(0, 0.0, 0.045), rot=(90, 0, 0)), "icing")] + \
    [(ball(0.011, segs=6, rings=4, at=(0.045 * math.cos(a), 0.045 * math.sin(a), 0.062)), "cherry")
     for a in (0.4, 2.5, 4.6)]
ITEMS["deep:shard"] = [(cyl(0.022, 0.13, segs=6, r2=0.004, at=(0, -0.01, 0)), "crystal"),
                       (cyl(0.016, 0.08, segs=6, r2=0.003, at=(-0.018, -0.005, 0), rot=(0, 0, 28)), "crystal"),
                       (cyl(0.014, 0.07, segs=6, r2=0.003, at=(0.018, -0.005, 0), rot=(0, 0, -30)), "crystal")]
ITEMS["deep:heart"] = [(ball(0.036, segs=12, rings=8, at=(-0.026, 0.07, 0), scale=(1, 1, 0.75)), "heart"),
                       (ball(0.036, segs=12, rings=8, at=(0.026, 0.07, 0), scale=(1, 1, 0.75)), "heart"),
                       (cyl(0.058, 0.08, segs=12, r2=0.0, at=(0, 0.075, 0), rot=(0, 0, 180), scale=(1, 1, 0.75)), "heart"),
                       (cyl(0.008, 0.03, segs=6, r2=0.0, at=(0.0, 0.08, 0.022), rot=(-60, 0, 0)), "crystal")]
ITEMS["maps:compass"] = [(cyl(0.055, 0.02, segs=18, at=(0, 0.05, -0.01), rot=(90, 0, 0)), "brass"),
                         (cyl(0.047, 0.004, segs=18, at=(0, 0.05, 0.01), rot=(90, 0, 0)), "dial"),
                         (box((0.008, 0.04, 0.004), at=(0, 0.068, 0.014)), "red"),
                         (box((0.008, 0.04, 0.004), at=(0, 0.032, 0.014)), "dark_iron")]
ITEMS["maps:map"] = [(box((0.15, 0.17, 0.003), at=(0, 0.05, 0)), "map"),
                     (box((0.06, 0.07, 0.002), at=(-0.03, 0.07, 0.002)), "map_land"),
                     (box((0.05, 0.05, 0.002), at=(0.035, 0.02, 0.002)), "map_sea"),
                     (box((0.008, 0.008, 0.003), at=(0.0, 0.05, 0.003)), "red")]
ITEMS["relics:shard"] = [(lump(0.04, 23, rough=0.25, at=(0, 0.05, 0), scale=(0.6, 1.3, 0.35)), "relic")]
for which in ("empty", "plan"):
    ITEMS[f"blueprints:{which}"] = [(cyl(0.024, 0.17, segs=10, at=(0, -0.04, 0)), "blueprint"),
                                    (cyl(0.025, 0.012, segs=10, at=(0, 0.03, 0)), "white" if which == "plan" else "dark_iron")]
ITEMS["villagers:parcel"] = [(box((0.12, 0.09, 0.08), bevel=0.004, at=(0, 0.05, 0)), "parcel"),
                             (box((0.124, 0.012, 0.084), at=(0, 0.05, 0)), "twine"),
                             (box((0.012, 0.094, 0.084), at=(0, 0.05, 0)), "twine")]
ITEMS["alchemy:flask"] = flask(None)
for pname, rgb in POTIONS.items():
    M[f"potion_{pname}"] = material(f"Potion_{pname}", rgb, 0.0, 0.2, glow=pname != "flask_water")
    ITEMS[f"alchemy:{pname}"] = flask(f"potion_{pname}")
# Honey (mods/bees): the flask full of it, and a honeycomb -- a slab of wax,
# six-sided, with honey standing in cells on both faces.
M["honey"] = material("Honey", (0.92, 0.59, 0.08), 0.0, 0.15)
M["wax"] = material("Wax", (0.84, 0.63, 0.20), 0.0, 0.6)
ITEMS["bees:honey_bottle"] = flask("honey")
_hexagon = [(0.065 * math.cos(math.radians(30 + 60 * k)), 0.04 + 0.065 * math.sin(math.radians(30 + 60 * k)))
            for k in range(6)]
ITEMS["bees:honeycomb"] = [(slab(_hexagon, 0.026), "wax")] + [
    (slab([(cx + 0.012 * math.cos(math.radians(30 + 60 * k)), cy + 0.012 * math.sin(math.radians(30 + 60 * k)))
           for k in range(6)], 0.03), "honey")
    for cx, cy in ((0.0, 0.04), (-0.024, 0.054), (0.024, 0.054), (-0.024, 0.026), (0.024, 0.026), (0.0, 0.068),
                   (0.0, 0.012))]
# Kept bees (mods/bees/apiary.luau): the smoker, a tin with its spout and a
# bellows of leather between two boards; the net, a hoop of iron on a pole
# and its bag; the queen, a bee longer than the rest, in gold; wax, a cake of
# it; a frame of the apiary, sticks round comb; the wrap, a roll of wool; the
# infuser, a glass globe in gold; ember wax, a glowing cake; and the three
# special honeys in their flasks, glowing.
M["net"] = material("Net", (0.92, 0.90, 0.82), 0.0, 0.9)
M["wool"] = material("Wool", (0.93, 0.92, 0.88), 0.0, 0.95)
M["bee_black"] = material("BeeBlack", (0.08, 0.06, 0.05))
M["bee_wing"] = material("BeeWing", (0.86, 0.92, 0.96), 0.0, 0.2)
M["ember_wax"] = material("EmberWax", (0.95, 0.38, 0.10), glow=True)
M["glow_honey"] = material("GlowHoney", (0.55, 0.95, 0.55), 0.0, 0.15, glow=True)
M["ember_honey"] = material("EmberHoney", (0.98, 0.35, 0.08), 0.0, 0.15, glow=True)
M["crystal_honey"] = material("CrystalHoney", (0.72, 0.48, 0.95), 0.0, 0.1, glow=True)
ITEMS["bees:smoker"] = [
    (cyl(0.034, 0.10, segs=12, at=(0, -0.02, 0)), "copper"),
    (cyl(0.034, 0.035, segs=12, r2=0.012, at=(0, 0.08, 0)), "dark_iron"),
    (cyl(0.012, 0.02, segs=8, at=(0, 0.113, 0), rot=(0, 0, 0)), "dark_iron"),
    (box((0.012, 0.09, 0.05), at=(-0.05, 0.03, 0)), "wood"),
    (box((0.03, 0.08, 0.044), at=(-0.072, 0.03, 0)), "leather"),
    (box((0.012, 0.09, 0.05), at=(-0.094, 0.03, 0)), "wood"),
]
ITEMS["bees:net"] = [
    (cyl(0.008, 0.24, segs=6, at=(0, -0.12, 0)), "wood"),
    (ring(0.055, 0.009, at=(0, 0.175, 0.02), rot=(90, 0, 0), minor_segs=6), "dark_iron"),
    (ball(0.048, segs=10, rings=6, at=(0, 0.17, -0.03), scale=(1, 1, 0.9)), "net"),
]
ITEMS["bees:queen"] = [
    (ball(0.03, segs=10, rings=6, at=(0, 0.0, 0), scale=(0.8, 1.9, 0.8)), "gold"),
    (box((0.05, 0.008, 0.05), at=(0, -0.01, 0)), "bee_black"),
    (box((0.05, 0.008, 0.05), at=(0, -0.035, 0)), "bee_black"),
    (ball(0.022, segs=8, rings=5, at=(0, 0.065, 0)), "bee_black"),
    (ball(0.03, segs=8, rings=4, at=(-0.03, 0.02, 0.02), scale=(1.4, 0.7, 0.2)), "bee_wing"),
    (ball(0.03, segs=8, rings=4, at=(0.03, 0.02, 0.02), scale=(1.4, 0.7, 0.2)), "bee_wing"),
]
ITEMS["bees:wax"] = [(box((0.10, 0.06, 0.04), bevel=0.008, at=(0, 0.03, 0)), "wax")]
ITEMS["bees:ember_wax"] = [(box((0.10, 0.06, 0.04), bevel=0.008, at=(0, 0.03, 0)), "ember_wax")]
ITEMS["bees:frame"] = [
    (box((0.13, 0.012, 0.014), at=(0, 0.11, 0)), "wood"),
    (box((0.13, 0.012, 0.014), at=(0, -0.01, 0)), "wood"),
    (box((0.012, 0.13, 0.014), at=(-0.06, 0.05, 0)), "wood"),
    (box((0.012, 0.13, 0.014), at=(0.06, 0.05, 0)), "wood"),
    (box((0.108, 0.108, 0.008), at=(0, 0.05, 0)), "wax"),
]
ITEMS["bees:wrap"] = [(cyl(0.045, 0.12, segs=14, at=(0, -0.01, 0)), "wool"),
                      (cyl(0.018, 0.122, segs=8, at=(0, -0.011, 0)), "dark_wood"),
                      (cyl(0.047, 0.012, segs=14, at=(0, 0.015, 0)), "red"),
                      (cyl(0.047, 0.012, segs=14, at=(0, 0.075, 0)), "red")]
ITEMS["bees:infuser"] = [
    (ball(0.045, segs=14, rings=10, at=(0, 0.06, 0)), "glass"),
    (ball(0.022, segs=8, rings=6, at=(0, 0.06, 0)), "honey"),
    (cyl(0.03, 0.02, segs=12, at=(0, 0.0, 0)), "gold"),
    (cyl(0.016, 0.02, segs=10, at=(0, 0.1, 0)), "gold"),
]
for _k in ("glow", "ember", "crystal"):
    ITEMS[f"bees:{_k}_honey"] = flask(f"{_k}_honey")
# The camera (mods/album): a dark body with a leather grip, its lens out of
# the front, away from the eye, a viewfinder on top and the red shutter
# button under the right forefinger.
M["camera_body"] = material("CameraBody", (0.16, 0.16, 0.18), 0.4, 0.5)
M["lens_glass"] = material("LensGlass", (0.25, 0.35, 0.55), 0.0, 0.05)
ITEMS["album:camera"] = [
    (box((0.13, 0.08, 0.055), bevel=0.006, at=(0, 0.04, 0)), "camera_body"),
    (box((0.132, 0.05, 0.057), at=(0, 0.035, 0)), "leather"),
    (cyl(0.028, 0.045, segs=16, at=(0.01, 0.04, -0.025), rot=(-90, 0, 0)), "dark_iron"),
    (cyl(0.022, 0.004, segs=16, at=(0.01, 0.04, -0.069), rot=(-90, 0, 0)), "lens_glass"),
    (box((0.035, 0.02, 0.035), at=(-0.035, 0.088, 0.005)), "camera_body"),
    (box((0.02, 0.012, 0.004), at=(-0.035, 0.088, 0.024)), "lens_glass"),
    (cyl(0.008, 0.008, segs=10, at=(0.045, 0.08, 0.0)), "red"),
]
ITEMS["building:gunpowder"] = [(lump(0.022, s, rough=0.3, at=(x, 0.03 + y, 0), scale=(1, 0.7, 0.8)), "powder")
                               for s, x, y in ((3, -0.025, 0), (5, 0.02, 0.005), (7, 0.0, 0.03))]
ITEMS["boats:boat"] = miniature("mods/boats/boat.gltf", 0.24)
ITEMS["carts:cart"] = miniature("mods/carts/cart.gltf", 0.18)
ITEMS["glider:glider"] = miniature("mods/glider/glider.gltf", 0.26)
ITEMS["glider:storm_glider"] = miniature("mods/glider/storm_glider.gltf", 0.26)
ITEMS["balloon:balloon"] = miniature("mods/balloon/balloon.gltf", 0.22)

# The ones with no icon, and how each is turned for its picture, which is seen
# the way first person sees it: long things lie corner to corner like the
# tools' icons.
# A saddle (mods/animals), a peat brick and a bowl of mushroom stew (mods/wilds).
M["peat"] = material("Peat", (0.24, 0.17, 0.11), 0.0, 0.95)
M["peat_fibre"] = material("PeatFibre", (0.38, 0.30, 0.16), 0.0, 0.95)
M["stew"] = material("Stew", (0.36, 0.22, 0.10), 0.0, 0.3)
M["mush_red"] = material("MushRed", (0.80, 0.15, 0.12))
M["mush_brown"] = material("MushBrown", (0.62, 0.46, 0.32))
ITEMS.update({
    "animals:saddle": [
        (box((0.12, 0.17, 0.026), at=(0, 0.04, 0), rot=(4, 0, 0)), "leather"),            # the seat
        (box((0.06, 0.03, 0.05), at=(0, 0.115, 0.025)), "dark_leather"),                  # pommel
        (box((0.10, 0.025, 0.05), at=(0, -0.035, 0.025)), "dark_leather"),                # cantle
        (box((0.016, 0.09, 0.08), at=(0.058, 0.045, -0.035)), "leather"),                 # flaps
        (box((0.016, 0.09, 0.08), at=(-0.058, 0.045, -0.035)), "leather"),
        (ring(0.018, 0.004, at=(0.07, 0.045, -0.095), rot=(0, 90, 0), minor_segs=4), "iron"),   # stirrups
        (ring(0.018, 0.004, at=(-0.07, 0.045, -0.095), rot=(0, 90, 0), minor_segs=4), "iron"),
    ],
    "wilds:peat": [(box((0.085, 0.13, 0.05), bevel=0.006, at=(0, 0.04, 0)), "peat")] +
                  [(box((0.06, 0.004, 0.004), at=(x, 0.04 + y, 0.026), rot=(0, 0, r)), "peat_fibre")
                   for x, y, r in ((0.01, -0.03, 20), (-0.01, 0.01, -15), (0.005, 0.045, 35))],
    "wilds:mushroom_stew": [
        (cyl(0.045, 0.035, segs=14, r2=0.068, at=(0, 0.04, -0.02), rot=(90, 0, 0)), "wood"),   # the bowl
        (cyl(0.058, 0.003, segs=14, at=(0, 0.04, 0.0155), rot=(90, 0, 0)), "stew"),
        (ball(0.014, segs=8, rings=5, at=(0.02, 0.05, 0.02), scale=(1, 1, 0.5)), "mush_red"),
        (ball(0.013, segs=8, rings=5, at=(-0.022, 0.03, 0.02), scale=(1, 1, 0.5)), "mush_brown"),
        (ball(0.011, segs=8, rings=5, at=(0.0, 0.015, 0.02), scale=(1, 1, 0.5)), "mush_brown"),
    ],
})

ICONS = {
    # Three quarters from above, as a block: turned 45 about the screen's up,
    # then its top tipped 30 towards the eye.
    "cinnabar:hopper": tuple(math.degrees(a) for a in (
        Matrix.Rotation(math.radians(30), 3, "X") @ Matrix.Rotation(math.radians(45), 3, "Y")).to_euler("XYZ")),
    "furnace:furnace": tuple(math.degrees(a) for a in (
        Matrix.Rotation(math.radians(30), 3, "X") @ Matrix.Rotation(math.radians(35), 3, "Y")).to_euler("XYZ")),
    "chest:box": tuple(math.degrees(a) for a in (
        Matrix.Rotation(math.radians(30), 3, "X") @ Matrix.Rotation(math.radians(35), 3, "Y")).to_euler("XYZ")),
    "craft:table": tuple(math.degrees(a) for a in (
        Matrix.Rotation(math.radians(30), 3, "X") @ Matrix.Rotation(math.radians(35), 3, "Y")).to_euler("XYZ")),
    "conveyor:sorter": tuple(math.degrees(a) for a in (
        Matrix.Rotation(math.radians(30), 3, "X") @ Matrix.Rotation(math.radians(45), 3, "Y")).to_euler("XYZ")),
    "conveyor:extractor": tuple(math.degrees(a) for a in (
        Matrix.Rotation(math.radians(30), 3, "X") @ Matrix.Rotation(math.radians(45), 3, "Y")).to_euler("XYZ")),
    "conveyor:belt": tuple(math.degrees(a) for a in (
        Matrix.Rotation(math.radians(30), 3, "X") @ Matrix.Rotation(math.radians(45), 3, "Y")).to_euler("XYZ")),
    "furnace:charcoal": (-20, 0, 15),
    "animals:saddle": (-60, 0, 35),
    "wilds:peat": (-20, 0, 15),
    "wilds:mushroom_stew": (-40, 0, 0),
    "farm:melon_seeds": (0, 0, 0),
    "farm:pumpkin_seeds": (0, 0, 0),
    "deep:shard": (0, 0, -30),
    "deep:heart": (0, 0, 0),
    "jetpack:jetpack": (0, 0, 0),
    "backpack:backpack": (0, 0, 0),
    "archery:bow": (147.0, -55.5, -106.8),   # its plane to the camera, string to the lower left
    "archery:arrow": (0, 0, -45),
    "archery:string": (0, 0, 0),
    "gravel:flint": (0, 0, 0),
    "inferno:cinder_rod": (0, 0, -45),
    "inferno:wraith_tear": (0, 0, 0),
    "inferno:gold_nugget": (-30, 0, 15),
    "inferno:quartz": (0, 0, 0),
    "inferno:cinder_powder": (-30, 0, 15),
    "infernoportal:lighter": (0, 0, 0),
    "lab:torch": (0, 0, -45),
    "lab:frost": (0, 0, 0),
    "backrooms:compass_in": (0, 0, 0),
    "backrooms:compass_out": (0, 0, 0),
    "backrooms:filament": (0, 0, -45),
    "backrooms:smiler_tooth": (0, 0, -30),
    "backrooms:torch": (0, 0, -45),
    "bees:smoker": (0, 0, 0),
    "bees:net": (0, 0, -40),
    "bees:queen": (0, 0, -30),
    "bees:wax": (-20, 0, 15),
    "bees:ember_wax": (-20, 0, 15),
    "bees:frame": (0, 0, 0),
    "bees:wrap": (55, 0, -30),
    "bees:infuser": (0, 0, 0),
    "bees:glow_honey": (0, 0, 0),
    "bees:ember_honey": (0, 0, 0),
    "bees:crystal_honey": (0, 0, 0),
}


def export(obj, item):
    mod, name = item.split(":")
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=os.path.join(mod_dir(mod), f"{name}_held.gltf"),
                              export_format="GLTF_SEPARATE", use_selection=True,
                              export_animations=False, export_yup=True, export_materials="EXPORT",
                              export_image_format="NONE", export_skins=False)


def render_icon(obj, out, turn, size=32, textured=False):
    """Seen from +Z with +Y up, orthographic, flat light; 256 pixels down to `size`."""
    scene = bpy.context.scene
    try:
        scene.render.engine = "BLENDER_WORKBENCH"
    except TypeError as e:
        print("workbench:", e)
    scene.display.shading.light = "FLAT"      # the colours as given; the edges from the cavity
    scene.display.shading.show_cavity = True
    scene.display.shading.cavity_type = "BOTH"
    scene.display.shading.color_type = "TEXTURE" if textured else "MATERIAL"
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = 256
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    try:   # the colours as given, without a film curve
        scene.view_settings.view_transform = "Raw"
    except TypeError as e:
        print("view transform:", e)

    for o in scene.objects:
        o.hide_render = o is not obj
    obj.rotation_euler = [math.radians(a) for a in turn]
    bpy.context.view_layer.update()
    pts = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    centre = sum(pts, Vector()) / 8
    extent = max(max(p.x for p in pts) - min(p.x for p in pts), max(p.y for p in pts) - min(p.y for p in pts))

    cam = bpy.data.objects.get("IconCam")
    if cam is None:
        cam = bpy.data.objects.new("IconCam", bpy.data.cameras.new("IconCam"))
        scene.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = extent * 1.2
    cam.location = centre + Vector((0, 0, 1.0))
    cam.rotation_euler = (0, 0, 0)
    scene.camera = cam

    scene.render.filepath = out
    bpy.ops.render.render(write_still=True)

    # 32 pixels, hard alpha, and a dark line round the outside like the rest.
    img = bpy.data.images.load(out)
    img.scale(size, size)
    px = np.array(img.pixels[:]).reshape(size, size, 4)
    solid = px[:, :, 3] > 0.45
    px[:, :, 3] = solid.astype(float)
    edge = np.zeros_like(solid)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        edge |= np.roll(solid, (dy, dx), axis=(0, 1))
    edge &= ~solid
    px[edge] = (0.10, 0.07, 0.07, 1.0)
    img.pixels[:] = px.ravel()
    img.filepath_raw = out
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    obj.rotation_euler = (0, 0, 0)


# Blocks drawn as boxes whose bag square was their face's picture -- a chair
# showed as a square of planks -- and that a hand held as a cube: their boxes
# as their held model, and as an icon three quarters from above as the
# furnace's. The boxes are mods' core.node_box, x, up, z in the cell.
def block_icon(boxes):
    return [held_part((b[0] * 16, b[2] * 16, b[1] * 16), (b[3] * 16, b[5] * 16, b[4] * 16), m) for b, m in boxes]


WOOD_RGB = {"oak": (160, 130, 80), "birch": (196, 176, 118), "spruce": (114, 84, 50), "jungle": (160, 116, 80),
            "acacia": (170, 92, 50), "dark_oak": (66, 43, 20)}
COLOUR_RGB = {
    "white": (234, 236, 236), "orange": (240, 118, 20), "magenta": (190, 68, 180), "light_blue": (58, 176, 218),
    "yellow": (248, 198, 40), "lime": (112, 186, 26), "pink": (238, 142, 172), "gray": (62, 68, 72),
    "light_gray": (142, 142, 136), "cyan": (22, 138, 146), "purple": (122, 42, 172), "blue": (52, 56, 158),
    "brown": (114, 72, 40), "green": (84, 110, 28), "red": (160, 38, 34), "black": (20, 20, 24)}
BLOCK_ICONS = {}
for w, rgb in WOOD_RGB.items():
    M[f"plank_{w}"] = material(f"Plank_{w}", tuple(c / 255 for c in rgb))
    mw = f"plank_{w}"
    legs = [((x, 0, z, x + 0.1, h, z + 0.1), mw) for x in (0.15, 0.75) for z in (0.15, 0.75) for h in (0.3,)]
    BLOCK_ICONS[f"building:{w}_chair"] = block_icon([((0.15, 0.30, 0.15, 0.85, 0.40, 0.85), mw),
                                                     ((0.15, 0.40, 0.75, 0.85, 1.0, 0.85), mw)] + legs)
    BLOCK_ICONS[f"building:{w}_table"] = block_icon([((0, 0.85, 0, 1, 1, 1), mw)] +
        [((x, 0, z, x + 0.12, 0.85, z + 0.12), mw) for x in (0.06, 0.82) for z in (0.06, 0.82)])
for key, rgb in (("cobblestone", (120, 120, 120)), ("mossy_cobblestone", (100, 120, 90)),
                 ("stone_brick", (122, 122, 124)), ("brick", (170, 70, 52))):
    M[f"wall_{key}"] = material(f"Wall_{key}", tuple(c / 255 for c in rgb), 0.0, 0.9)
    BLOCK_ICONS[f"building:{key}_wall"] = block_icon([((0.25, 0, 0.25, 0.75, 1, 0.75), f"wall_{key}"),
                                                      ((0, 0, 0.3125, 1, 0.8125, 0.6875), f"wall_{key}")])
for c, rgb in COLOUR_RGB.items():
    M[f"pane_{c}"] = material(f"Pane_{c}", tuple(min(1.0, v / 255 * 1.1 + 0.08) for v in rgb), 0.0, 0.1)
    M[f"carpet_{c}"] = material(f"Carpet_{c}", tuple(v / 255 for v in rgb), 0.0, 1.0)
    BLOCK_ICONS[f"building:{c}_stained_glass_pane"] = block_icon([((0, 0, 0.4375, 1, 1, 0.5625), f"pane_{c}")])
    BLOCK_ICONS[f"building:{c}_carpet"] = block_icon([((0, 0, 0, 1, 0.12, 1), f"carpet_{c}")])
M["still_brick"] = material("StillBrick", (0.62, 0.32, 0.24), 0.0, 0.9)
BLOCK_ICONS["alchemy:still"] = block_icon([((0.05, 0, 0.05, 0.95, 0.3, 0.95), "still_brick"),
                                           ((0.15, 0.3, 0.15, 0.85, 0.8, 0.85), "copper"),
                                           ((0.3, 0.8, 0.3, 0.7, 0.95, 0.7), "copper"),
                                           ((0.45, 0.85, 0.7, 0.55, 0.95, 1.0), "copper")])
BLOCK_ICONS["animals:trough"] = block_icon([((0, 0, 0.1, 1, 0.1, 0.9), "plank_oak"), ((0, 0.1, 0.1, 1, 0.55, 0.2), "plank_oak"),
                                            ((0, 0.1, 0.8, 1, 0.55, 0.9), "plank_oak"), ((0, 0.1, 0.2, 0.1, 0.55, 0.8), "plank_oak"),
                                            ((0.9, 0.1, 0.2, 1, 0.55, 0.8), "plank_oak"), ((0.1, 0.1, 0.2, 0.9, 0.4, 0.8), "straw")])
BLOCK_ICONS["villagers:board"] = block_icon([((0.45, 0, 0.45, 0.55, 1.0, 0.55), "dark_wood"),
                                             ((0.05, 0.55, 0.42, 0.95, 1.25, 0.58), "plank_oak"),
                                             ((0.15, 0.7, 0.59, 0.45, 1.1, 0.6), "paper"),
                                             ((0.55, 0.65, 0.59, 0.85, 1.0, 0.6), "paper")])
M["waystone"] = material("Waystone", (0.35, 0.78, 0.74), 0.0, 0.6, glow=True)
M["waystone_base"] = material("WaystoneBase", (0.45, 0.46, 0.48), 0.0, 0.9)
BLOCK_ICONS["travel:waystone"] = block_icon([((0.1, 0, 0.1, 0.9, 0.2, 0.9), "waystone_base"),
                                             ((0.25, 0.2, 0.25, 0.75, 0.85, 0.75), "waystone"),
                                             ((0.18, 0.85, 0.18, 0.82, 1.0, 0.82), "waystone_base")])
BLOCK_ICONS["building:lantern"] = from_block("mods/building/lantern.gltf")
# The camera as placed, stand and head (tools/make_camera_models.py), and the
# screen: its dark panel, the glass a hair in front of it showing a picture.
BLOCK_ICONS["cameras:camera"] = from_block("mods/cameras/camera_full.gltf")
M["screen_case"] = material("ScreenCase", (0.12, 0.12, 0.14), 0.3, 0.5)
M["screen_glass"] = material("ScreenGlass", (0.35, 0.62, 0.88), 0.0, 0.1, glow=True)
M["screen_land"] = material("ScreenLand", (0.30, 0.62, 0.30), 0.0, 0.3, glow=True)
BLOCK_ICONS["cameras:screen"] = block_icon([((0.0, 0.0, 0.0, 1.0, 1.0, 0.125), "screen_case"),
                                            ((0.07, 0.4, 0.125, 0.93, 0.93, 0.135), "screen_glass"),
                                            ((0.07, 0.07, 0.125, 0.93, 0.4, 0.135), "screen_land")])
# tools/make_pipes_machines.py: the automatic crafting table and furnace, standing.
BLOCK_ICONS["pipes:autocrafter"] = from_block("mods/pipes/autocrafter.gltf")
BLOCK_ICONS["pipes:autofurnace"] = from_block("mods/pipes/autofurnace.gltf")
# tools/make_piston_models.py
BLOCK_ICONS["cinnabar:piston"] = from_block("mods/cinnabar/piston.gltf")
BLOCK_ICONS["cinnabar:sticky_piston"] = from_block("mods/cinnabar/sticky_piston.gltf")
# The pistons reaching further: at 32 pixels their red bands run together, so
# the icon wears the reach as a figure too.
ICON_DIGITS = {}
for _r in (2, 3, 4, 5):
    for _pre in ("", "sticky_"):
        BLOCK_ICONS[f"cinnabar:{_pre}piston_{_r}"] = from_block(f"mods/cinnabar/{_pre}piston_{_r}.gltf")
        ICON_DIGITS[f"cinnabar:{_pre}piston_{_r}"] = _r
# 3x5 figures, a row a string.
DIGITS = {2: ("###", "..#", "###", "#..", "###"), 3: ("###", "..#", "###", "..#", "###"),
          4: ("#.#", "#.#", "###", "..#", "..#"), 5: ("###", "#..", "###", "..#", "###")}


def stamp_digit(path, d):
    """The figure d in white, outlined dark, in the bottom left corner of a
    32x32 icon (bottom right is the stack count's)."""
    img = bpy.data.images.load(path)
    w, h = img.size
    px = np.array(img.pixels[:]).reshape(h, w, 4)
    rows = DIGITS[d]
    x0, top = 1, 1 + 5          # Blender's rows go up from the bottom
    for dy in range(-1, 6):
        for dx in range(-1, 4):
            px[top - dy, x0 + 1 + dx] = (0.10, 0.07, 0.07, 1.0)
    for dy, row in enumerate(rows):
        for dx, c in enumerate(row):
            if c == "#":
                px[top - dy, x0 + 1 + dx] = (1.0, 1.0, 1.0, 1.0)
    img.pixels[:] = px.ravel()
    img.save()
    bpy.data.images.remove(img)
M["gong"] = material("Gong", (0.85, 0.62, 0.22), 1.0, 0.3)
BLOCK_ICONS["arena:gong"] = block_icon([((0.1, 0, 0.4, 0.2, 1, 0.6), "dark_wood"), ((0.8, 0, 0.4, 0.9, 1, 0.6), "dark_wood"),
                                        ((0.1, 0.9, 0.4, 0.9, 1, 0.6), "dark_wood"),
                                        ((0.22, 0.2, 0.46, 0.78, 0.76, 0.54), "gong")])
BLOCK_TURN = tuple(math.degrees(a) for a in (
    Matrix.Rotation(math.radians(30), 3, "X") @ Matrix.Rotation(math.radians(35), 3, "Y")).to_euler("XYZ"))


# ---- the last that had only a cube in the hand
for _name, _rgb, *_rest in [("amethyst", (0.62, 0.35, 0.85), 0.0, 0.2), ("clay", (0.62, 0.62, 0.66)), ("brick_red", (0.62, 0.30, 0.22)),
                            ("melon_rind", (0.20, 0.50, 0.20)), ("melon_flesh", (0.85, 0.20, 0.25)), ("passport_red", (0.55, 0.12, 0.12)),
                            ("black_flat", (0.05, 0.05, 0.06)), ("flag_yellow", (0.95, 0.80, 0.10)), ("cone_orange", (1.0, 0.45, 0.05)),
                            ("box_yellow", (0.95, 0.72, 0.18)), ("brick_hole", (0.20, 0.10, 0.08))]:
    M[_name] = material(_name.title(), _rgb, *_rest)

# Armour: its own worn shape, small. The helper and the kart the same way.
for _m in ("wood", "iron", "gold", "diamond"):
    for _p, _size in (("helmet", 0.13), ("chestplate", 0.2), ("leggings", 0.2), ("boots", 0.16)):
        ITEMS[f"armor:{_m}_{_p}"] = miniature(f"mods/armor/{_m}_{_p}.gltf", _size)
ITEMS["helpers:robot"] = miniature("mods/helpers/helper.gltf", 0.2)
ITEMS["rewards:kart"] = miniature("mods/rewards/kart.gltf", 0.24)

# A jar of each dye, with the colours of mods/colors.
for _c, _r, _g, _b in re.findall(r'\{ "(\w+)", \{ (\d+), (\d+), (\d+) \} \}', open(os.path.join(mod_dir("colors"), "init.luau")).read()):
    M[f"dye_{_c}"] = material(f"Dye_{_c}", (int(_r) / 255, int(_g) / 255, int(_b) / 255), 0.0, 0.35)
    ITEMS[f"colors:{_c}_dye"] = [
        (cyl(0.036, 0.06, segs=12, at=(0, -0.01, 0)), f"dye_{_c}"), (cyl(0.02, 0.02, segs=10, at=(0, 0.05, 0)), f"dye_{_c}"),
        (cyl(0.024, 0.018, segs=10, at=(0, 0.07, 0)), "dark_wood"), (cyl(0.0375, 0.024, segs=12, at=(0, 0.005, 0)), "paper")]

ITEMS["helpers:anchor"] = [
    (ring(0.028, 0.008, segs=14, at=(0, 0.16, 0), rot=(90, 0, 0)), "dark_iron"), (cyl(0.012, 0.22, segs=8, at=(0, -0.07, 0)), "iron"),
    (box((0.13, 0.02, 0.02), at=(0, 0.105, 0)), "iron"), (ball(0.012, 8, 6, at=(0, 0.105, 0.015)), "cinnabar"),
    (ring(0.075, 0.011, start=15, sweep=150, segs=12, rot=(90, 0, 0)), "iron"),
    (cyl(0.018, 0.05, segs=8, r2=0.001, at=(0.072, -0.024, 0)), "dark_iron"), (cyl(0.018, 0.05, segs=8, r2=0.001, at=(-0.072, -0.024, 0)), "dark_iron")]
ITEMS["passport:passport"] = [
    (box((0.1, 0.14, 0.003), at=(0, 0.05, 0.011)), "passport_red"), (box((0.1, 0.14, 0.003), at=(0, 0.05, -0.011)), "passport_red"),
    (box((0.006, 0.14, 0.025), at=(-0.05, 0.05, 0)), "passport_red"), (box((0.09, 0.13, 0.019), at=(0.002, 0.05, 0)), "paper"),
    (cyl(0.024, 0.002, segs=14, at=(0.003, 0.05, 0.0125), rot=(90, 0, 0)), "gold")]
_arc = lambda r, n=8: [(0.0, -0.03)] + [(math.cos(math.radians(55 + 70 * k / n)) * r, -0.03 + math.sin(math.radians(55 + 70 * k / n)) * r) for k in range(n + 1)]
ITEMS["plants:melon_slice"] = [(slab(_arc(0.14), 0.04, at=(0, 0, 0)), "melon_rind"), (slab(_arc(0.125), 0.044, at=(0, 0, 0)), "melon_flesh")] + [
    (box((0.006, 0.012, 0.046), at=_s), "melon_seed") for _s in ((-0.02, 0.07, 0), (0.02, 0.07, 0), (0, 0.04, 0), (-0.03, 0.05, 0), (0.03, 0.05, 0))]
ITEMS["rocks:amethyst_shard"] = [(cyl(0.022, 0.11, segs=6, r2=0.003, at=(0, -0.015, 0)), "amethyst"),
                                 (cyl(0.013, 0.07, segs=6, r2=0.002, at=(0.022, -0.012, 0.004), rot=(0, 0, -20)), "amethyst"),
                                 (cyl(0.013, 0.06, segs=6, r2=0.002, at=(-0.02, -0.012, -0.004), rot=(0, 0, 22)), "amethyst"),
                                 (cyl(0.022, 0.03, segs=6, r2=0.012, at=(0, -0.015, 0), rot=(180, 0, 0)), "amethyst")]
ITEMS["rocks:brick"] = [(box((0.13, 0.05, 0.07), bevel=0.003, at=(0, 0.04, 0)), "brick_red")] + [
    (cyl(0.012, 0.002, segs=10, at=(_x, 0.065, 0)), "brick_hole") for _x in (-0.04, 0.0, 0.04)]
ITEMS["rocks:clay_ball"] = [(lump(0.05, 7, rough=0.07, subdiv=2, at=(0, 0.05, 0), scale=(1, 0.92, 1)), "clay")]

_pole = lambda: (cyl(0.007, 0.22, segs=8, at=(0, -0.08, 0)), "dark_iron")
ITEMS["track_core:start_line"] = [_pole()] + [
    (box((0.03, 0.03, 0.006), at=(0.022 + i * 0.03, 0.125 - j * 0.03, 0)), "white" if (i + j) % 2 == 0 else "black_flat")
    for i in range(5) for j in range(4)]
ITEMS["track_core:checkpoint"] = [_pole(), (slab([(0.007, 0.14), (0.12, 0.105), (0.007, 0.07)], 0.006), "flag_yellow"),
                                  (cyl(0.03, 0.012, segs=12, at=(0, -0.08, 0)), "dark_iron")]
ITEMS["track_core:offroad"] = [(box((0.09, 0.01, 0.09), at=(0, -0.01, 0)), "dark_iron"), (cyl(0.04, 0.14, segs=14, r2=0.01, at=(0, -0.005, 0)), "cone_orange"),
                               (cyl(0.0285, 0.02, segs=14, r2=0.0265, at=(0, 0.055, 0)), "white")]
ITEMS["track_core:box_tool"] = [(box((0.11, 0.11, 0.11), bevel=0.005, at=(0, 0.055, 0)), "box_yellow")] + [
    (box(_s, at=_a), "white") for _s, _a in (((0.05, 0.012, 0.003), (0, 0.092, 0.056)), ((0.012, 0.03, 0.003), (0.019, 0.075, 0.056)),
                                             ((0.03, 0.012, 0.003), (0.008, 0.058, 0.056)), ((0.012, 0.02, 0.003), (0, 0.042, 0.056)),
                                             ((0.012, 0.012, 0.003), (0, 0.018, 0.056)))]
ITEMS["track_core:editor"] = [(box((0.12, 0.16, 0.006), at=(0, 0.05, 0)), "wood"), (box((0.05, 0.02, 0.012), at=(0, 0.13, 0.005)), "iron"),
                              (box((0.1, 0.13, 0.002), at=(0, 0.04, 0.004)), "paper")] + [
    (box((0.075, 0.004, 0.001), at=(-0.005, 0.09 - k * 0.022, 0.0055)), "black_flat") for k in range(5)] + [
    (rod((0.035, -0.01, 0.012), (0.075, 0.08, 0.012), 0.005), "flag_yellow"), (rod((0.075, 0.08, 0.012), (0.08, 0.093, 0.012), 0.004), "dark_iron")]

# Bone meal (mods/farm): a little heap of the bone's own white in the palm,
# a few grains fallen off it. Its icon is tools/make_item_textures.py's.
ITEMS["farm:bone_meal"] = [(lump(0.05, 5, rough=0.12, subdiv=2, at=(0, 0.03, 0), scale=(1.2, 0.55, 1.1)), "bone")] + [
    (ball(0.008, segs=6, rings=4, at=_g), "bone") for _g in ((0.07, 0.0, 0.02), (-0.065, 0.005, -0.015), (0.03, 0.0, 0.06))]


# ---- every other thing a player can hold (2026-12-09): the audit of every
# world's items found these drawn in a hand as a cube of their tiles, or as
# nothing, and some with no picture in the bag.


def tilted(parts, deg):
    """Parts turned about the screen's left-right: their top towards the eye."""
    return [(placed(bm, rot=(deg, 0, 0)), m) for bm, m in parts]


# The plants, the sapling and the cane are crossed pictures: the block's own
# glTF, a size up from a held block so a flower is not a speck in the fist.
for _p in ("allium", "azure_bluet", "blue_orchid", "brown_mushroom", "cornflower", "dandelion", "fern",
           "lily_of_the_valley", "orange_tulip", "oxeye_daisy", "pink_tulip", "poppy", "red_mushroom",
           "red_tulip", "tall_grass", "white_tulip", "vine"):
    ITEMS[f"plants:{_p}"] = Wrapped(f"mods/plants/{_p}.gltf", 0.22)
ITEMS["plants:lily_pad"] = Wrapped("mods/plants/lily_pad.gltf", 0.22, tilt=70)
ITEMS["trees:sapling"] = Wrapped("mods/trees/sapling.gltf", 0.22)
ITEMS["cane:sugar_cane"] = Wrapped("mods/cane/sugar_cane.gltf", 0.2)
ITEMS["wilds:reed"] = Wrapped("mods/plants/tall_grass.gltf", 0.22)   # the reed wears the tall grass
ITEMS["steps:marker"] = Wrapped("mods/steps/marker.gltf")   # the plaza's spike: no material, drawn as placed
ITEMS["rocks:pointed_dripstone"] = Wrapped("mods/rocks/pointed_dripstone.gltf", 0.2, tilt=180)

# The signs as they stand, the rails seen from above.
for _w in WOOD_RGB:
    ITEMS[f"building:{_w}_sign"] = from_block(f"mods/building/sign_{_w}_stand.gltf", size=0.18)
ITEMS["building:rail"] = from_block("mods/building/rail.gltf", tilt=65)
ITEMS["building:powered_rail"] = from_block("mods/building/powered_rail.gltf", tilt=65)
ITEMS["building:switch"] = from_block("mods/building/switch.gltf", tilt=45)

# The game tables, the bed and the door: themselves, small; the two-cell ones
# fitted by their longest side.
BLOCK_ICONS["cards:table"] = from_block("mods/cards/table.gltf")
BLOCK_ICONS["chess:board"] = from_block("mods/chess/board.gltf")
BLOCK_ICONS["french:table"] = miniature("mods/french/table.gltf", 0.22)
BLOCK_ICONS["scala:table"] = miniature("mods/scala/table.gltf", 0.22)
BLOCK_ICONS["bed:bed"] = miniature("mods/bed/bed.gltf", 0.22)
BLOCK_ICONS["doors:door"] = miniature("mods/doors/door.gltf", 0.22)

# A photo frame: a wooden border round a picture, against the back of its cell.
M["photo_sky"] = material("PhotoSky", (0.55, 0.75, 0.95))
M["photo_land"] = material("PhotoLand", (0.35, 0.62, 0.30))
ITEMS["album:frame"] = block_icon([((0.0, 0.0, 0.0, 1.0, 1.0, 0.0625), "wood"),
                                   ((0.1, 0.45, 0.0625, 0.9, 0.9, 0.07), "photo_sky"),
                                   ((0.1, 0.1, 0.0625, 0.9, 0.45, 0.07), "photo_land")])
# The pressure plate, seen from above.
ITEMS["cinnabar:plate"] = tilted(block_icon([((0.0625, 0, 0.0625, 0.9375, 0.0625, 0.9375), "stone")]), 60)

# The glowcaps: a stalk and a glowing cap; the hollows' cyan, the wilds' mint.
M["glowcap_deep"] = material("GlowcapDeep", (0.31, 0.82, 0.90), glow=True)
M["glowcap_wilds"] = material("GlowcapWilds", (0.59, 0.90, 0.82), glow=True)
M["glow_stem"] = material("GlowStem", (0.85, 0.85, 0.78))
for _mod, _m in (("deep", "glowcap_deep"), ("wilds", "glowcap_wilds")):
    ITEMS[f"{_mod}:glowcap"] = [(cyl(0.012, 0.09, segs=8, at=(0, -0.04, 0)), "glow_stem"),
                                (ball(0.05, segs=14, rings=8, at=(0, 0.05, 0), scale=(1, 0.5, 1)), _m),
                                (ball(0.03, segs=10, rings=6, at=(0.05, 0.0, 0.02), scale=(1, 0.5, 1)), _m),
                                (cyl(0.007, 0.05, segs=6, at=(0.05, -0.04, 0.02)), "glow_stem")]

# Glowing moss (mods/deep): a mat of it seen from above, tufts standing up.
M["glowmoss"] = material("Glowmoss", (0.24, 0.67, 0.47), glow=True)
ITEMS["deep:glowmoss"] = tilted(block_icon([((0.05, 0, 0.05, 0.95, 0.0625, 0.95), "glowmoss")] + [
    ((x, 0.0625, z, x + 0.08, 0.16, z + 0.08), "glowmoss") for x, z in ((0.2, 0.3), (0.55, 0.2), (0.7, 0.65), (0.3, 0.7))]), 60)

# Wires (mods/circuits): a short coil of each, in its colour; the alloy thin
# and red, the cable thick and grey.


def coil(mat, r_wire, turns=3, r=0.04, pitch=0.022):
    pts = [(r * math.cos(2 * math.pi * k / 12), -0.02 + pitch * k / 12, r * math.sin(2 * math.pi * k / 12))
           for k in range(turns * 12 + 1)]
    pts.append((r + 0.03, pts[-1][1] + 0.04, 0.0))
    pts.insert(0, (r + 0.02, -0.07, 0.0))
    return tilted([(rod(a, b, r_wire, segs=6), mat) for a, b in zip(pts, pts[1:])], 30)


M["alloy"] = material("Alloy", (0.67, 0.24, 0.17), 1.0, 0.35)
M["cable"] = material("Cable", (0.27, 0.27, 0.31), 0.0, 0.6)
for _c, _rgb in COLOUR_RGB.items():
    M[f"wire_{_c}"] = material(f"Wire_{_c}", tuple(v / 255 for v in _rgb), 0.0, 0.5)
    ITEMS[f"circuits:wire_{_c}"] = coil(f"wire_{_c}", 0.008)
ITEMS["circuits:alloy"] = coil("alloy", 0.005)
ITEMS["circuits:cable"] = coil("cable", 0.013, turns=2, r=0.045, pitch=0.035)
ITEMS["circuits:alloy_riser"] = [(cyl(0.008, 0.2, segs=8, at=(0, -0.06, 0)), "alloy"),
                                 (box((0.05, 0.012, 0.05), at=(0, -0.06, 0)), "dark_iron")]
ITEMS["circuits:alloy_ingot"] = ingot("alloy")
M["pcb"] = material("Pcb", (0.16, 0.42, 0.24))
M["chip_dark"] = material("ChipDark", (0.16, 0.17, 0.20), 0.2, 0.5)
M["chip_grey"] = material("ChipGrey", (0.45, 0.46, 0.48), 0.2, 0.5)
ITEMS["circuits:plate"] = [(box((0.13, 0.13, 0.008), at=(0, 0.04, 0)), "pcb")] + [
    (box((0.012, 0.012, 0.003), at=(x, 0.04 + y, 0.005)), "gold")
    for x, y in ((-0.04, 0.03), (0.02, 0.04), (0.03, -0.02), (-0.02, -0.035), (0.0, 0.0), (0.045, 0.045))] + [
    (box((0.07, 0.004, 0.002), at=(-0.005, 0.04 + y, 0.005)), "gold") for y in (-0.015, 0.02)]


def chip(body, label=None):
    """A chip: its body facing the eye, a label on it, pins along two edges."""
    parts = [(box((0.1, 0.075, 0.014), bevel=0.002, at=(0, 0.04, 0)), body)]
    if label:
        parts.append((box((0.064, 0.032, 0.004), at=(0, 0.04, 0.008)), label))
    else:
        parts.append((ball(0.006, segs=6, rings=4, at=(-0.035, 0.062, 0.007), scale=(1, 1, 0.3)), "dark_iron"))
    for k in range(5):
        x = -0.04 + 0.02 * k
        parts += [(box((0.008, 0.014, 0.004), at=(x, 0.04 + 0.044, 0)), "iron"),
                  (box((0.008, 0.014, 0.004), at=(x, 0.04 - 0.044, 0)), "iron")]
    return parts


ITEMS["circuits:chip"] = chip("chip_grey")
ITEMS["circuits:blank_chip"] = chip("chip_dark")
# The pipes' chips (mods/pipes): the board dark green, the label its kind's colour, as the icons.
M["pipe_chip"] = material("PipeChip", (0.14, 0.22, 0.17), 0.1, 0.6)
for _k, _rgb in (("blank", (150, 150, 150)), ("broadcaster", (220, 80, 200)), ("dynamic_responder", (40, 190, 200)),
                 ("extractor", (40, 170, 190)), ("overflow", (90, 200, 70)), ("recipe", (240, 200, 50)),
                 ("responder", (240, 140, 40)), ("stock_keeper", (60, 90, 220)), ("terminator", (160, 80, 210))):
    M[f"chip_{_k}"] = material(f"Chip_{_k}", tuple(v / 255 for v in _rgb), 0.0, 0.4)
    ITEMS[f"pipes:{_k}_chip"] = chip("pipe_chip", f"chip_{_k}")
# The router: a handheld with a green screen, three buttons and an aerial.
M["router_case"] = material("RouterCase", (0.20, 0.22, 0.25), 0.3, 0.5)
M["router_screen"] = material("RouterScreen", (0.55, 0.95, 0.55), glow=True)
ITEMS["pipes:router"] = [(box((0.075, 0.12, 0.026), bevel=0.006, at=(0, 0.04, 0)), "router_case"),
                         (box((0.056, 0.05, 0.003), at=(0, 0.06, 0.013)), "router_screen"),
                         (cyl(0.004, 0.04, segs=6, at=(0.025, 0.1, 0)), "dark_iron"),
                         (ball(0.006, segs=6, rings=4, at=(0.025, 0.14, 0)), "red")] + [
    (box((0.012, 0.01, 0.004), at=(x, 0.012, 0.013)), m) for x, m in ((-0.02, "red"), (0.0, "green"), (0.02, "blue"))]
# The wrench: a flat bar, an open jaw at the top, a ring at the bottom.
ITEMS["pipes:wrench"] = [(box((0.022, 0.2, 0.01), at=(0, 0.03, 0)), "steel"),
                         (ring(0.03, 0.009, start=-30, sweep=240, segs=12, minor_segs=5, at=(0, 0.155, 0),
                               rot=(90, 0, 0)), "steel"),
                         (ring(0.018, 0.007, segs=12, minor_segs=5, at=(0, -0.08, 0), rot=(90, 0, 0)), "steel")]

# The minimaps (mods/maps): a gold case round a little map, its needle in the
# middle; the seeking one with lapis at the corners, the deep one with a
# diamond and rubies.


def minimap(gems):
    parts = [(box((0.12, 0.12, 0.016), bevel=0.004, at=(0, 0.05, 0)), "gold"),
             (box((0.1, 0.1, 0.004), at=(0, 0.05, 0.008)), "map"),
             (box((0.045, 0.05, 0.002), at=(-0.022, 0.065, 0.01)), "map_land"),
             (box((0.04, 0.04, 0.002), at=(0.026, 0.03, 0.01)), "map_sea"),
             (box((0.006, 0.03, 0.003), at=(0, 0.06, 0.012), rot=(0, 0, -30)), "red"),
             (ball(0.006, segs=6, rings=4, at=(0, 0.05, 0.012)), "dark_gold")]
    for (x, y), g in zip(((-0.06, 0.11), (0.06, 0.11), (-0.06, -0.01), (0.06, -0.01)), gems):
        parts.append((ball(0.011, segs=8, rings=5, at=(x, y, 0.006), scale=(1, 1, 0.6)), g))
    return parts


ITEMS["maps:minimap"] = minimap([])
ITEMS["maps:seeking_minimap"] = minimap(["lapis"] * 4)
ITEMS["maps:deep_minimap"] = minimap(["diamond", "ruby", "ruby", "lapis"])

# Oil (mods/oil): a lump of bitumen, a bucket of crude, the fuel canister.
M["steel"] = material("Steel", (0.55, 0.57, 0.61), 1.0, 0.4)
M["bitumen"] = material("Bitumen", (0.07, 0.065, 0.06), 0.0, 0.25)
M["bitumen_glint"] = material("BitumenGlint", (0.45, 0.45, 0.48), 0.0, 0.1)
M["crude"] = material("Crude", (0.09, 0.07, 0.05), 0.0, 0.1)
M["canister"] = material("Canister", (0.78, 0.14, 0.10), 0.3, 0.4)
M["canister_dark"] = material("CanisterDark", (0.55, 0.08, 0.06), 0.3, 0.4)
ITEMS["oil:bitumen"] = [(lump(0.05, 17, rough=0.25, at=(0, 0.04, 0), scale=(1.2, 0.9, 0.7)), "bitumen"),
                        (lump(0.02, 19, rough=0.3, at=(0.05, 0.0, 0.01)), "bitumen"),
                        (ball(0.008, segs=6, rings=4, at=(-0.02, 0.06, 0.03), scale=(1.6, 1, 0.5)), "bitumen_glint")]
ITEMS["oil:bucket_crude"] = [(bm_, "crude" if m_ == "water" else m_) for bm_, m_ in bucket(True)]
ITEMS["oil:fuel_canister"] = [
    (box((0.1, 0.13, 0.045), bevel=0.006, at=(0, 0.03, 0)), "canister"),
    (box((0.075, 0.008, 0.004), at=(0, 0.03, 0.023), rot=(0, 0, 40)), "canister_dark"),
    (box((0.075, 0.008, 0.004), at=(0, 0.03, 0.023), rot=(0, 0, -40)), "canister_dark"),
    (box((0.05, 0.012, 0.018), at=(-0.015, 0.105, 0)), "canister_dark"),
    (box((0.012, 0.02, 0.018), at=(-0.034, 0.1, 0)), "canister_dark"),
    (box((0.012, 0.02, 0.018), at=(0.004, 0.1, 0)), "canister_dark"),
    (cyl(0.009, 0.025, segs=8, at=(0.035, 0.095, 0), rot=(0, 0, -25)), "dark_iron")]
# The biofuel canister (mods/oil, from crops): the same can, green.
M["biocan"] = material("BioCanister", (0.22, 0.60, 0.16), 0.3, 0.4)
M["biocan_dark"] = material("BioCanisterDark", (0.10, 0.36, 0.08), 0.3, 0.4)
ITEMS["oil:biofuel_canister"] = [(b_, {"canister": "biocan", "canister_dark": "biocan_dark"}.get(m_, m_))
                                 for b_, m_ in ITEMS["oil:fuel_canister"]]
# The empty canister: white, the refinery fills it and a burned one comes back.
M["emptycan"] = material("EmptyCanister", (0.92, 0.92, 0.90), 0.3, 0.4)
M["emptycan_dark"] = material("EmptyCanisterDark", (0.62, 0.62, 0.60), 0.3, 0.4)
ITEMS["oil:empty_canister"] = [(b_, {"canister": "emptycan", "canister_dark": "emptycan_dark"}.get(m_, m_))
                               for b_, m_ in ITEMS["oil:fuel_canister"]]
BLOCK_ICONS["oil:drill_pipe"] = block_icon([((0.3125, 0.08, 0.3125, 0.6875, 0.92, 0.6875), "steel"),
                                            ((0.28, 0.0, 0.28, 0.72, 0.1, 0.72), "dark_iron"),
                                            ((0.28, 0.9, 0.28, 0.72, 1.0, 0.72), "dark_iron")])
# A run of duct, as it is laid: a copper pipe end to end with a flange at each
# end and a band round its middle (a hub with an arm every way was a blob).
BLOCK_ICONS["oil:duct"] = block_icon([((0, 0.36, 0.36, 1, 0.64, 0.64), "copper"),
                                      ((0, 0.3, 0.3, 0.1, 0.7, 0.7), "dark_iron"),
                                      ((0.9, 0.3, 0.3, 1, 0.7, 0.7), "dark_iron"),
                                      ((0.44, 0.33, 0.33, 0.56, 0.67, 0.67), "dark_iron")])

# A sky crystal (games/skies): pale blue points, glowing.
M["sky_crystal"] = material("SkyCrystal", (0.40, 0.72, 1.0), 0.0, 0.1, glow=True)
ITEMS["skies:sky_crystal"] = [(cyl(0.024, 0.14, segs=6, r2=0.004, at=(0, -0.02, 0)), "sky_crystal"),
                              (cyl(0.016, 0.09, segs=6, r2=0.003, at=(-0.02, -0.015, 0), rot=(0, 0, 30)), "sky_crystal"),
                              (cyl(0.015, 0.08, segs=6, r2=0.003, at=(0.02, -0.015, 0.004), rot=(0, 0, -28)), "sky_crystal"),
                              (cyl(0.024, 0.025, segs=6, r2=0.014, at=(0, -0.02, 0), rot=(180, 0, 0)), "sky_crystal")]

# The track's fast food (games/track): a burger, fries, a sandwich, a soda;
# the portal tool, a handle with a ring half blue and half orange; and the
# kart, small.
M["bun"] = material("Bun", (0.85, 0.55, 0.22))
M["lettuce"] = material("Lettuce", (0.35, 0.70, 0.20))
M["cheese_slice"] = material("CheeseSlice", (0.98, 0.78, 0.18))
M["ham"] = material("Ham", (0.92, 0.55, 0.55))
M["bread"] = material("Bread", (0.93, 0.80, 0.55))
M["fry"] = material("Fry", (0.98, 0.84, 0.30))
M["carton"] = material("Carton", (0.85, 0.12, 0.10))
M["cup"] = material("Cup", (0.95, 0.95, 0.93))
M["portal_blue"] = material("PortalBlue", (0.20, 0.55, 1.0), glow=True)
M["portal_orange"] = material("PortalOrange", (1.0, 0.55, 0.10), glow=True)
ITEMS["track_core:burger"] = [(cyl(0.058, 0.02, segs=16, at=(0, -0.01, 0)), "bun"),
                              (cyl(0.062, 0.02, segs=16, at=(0, 0.01, 0)), "cooked_meat"),
                              (box((0.1, 0.005, 0.1), at=(0, 0.032, 0), rot=(0, 45, 0)), "cheese_slice"),
                              (cyl(0.065, 0.006, segs=12, at=(0, 0.034, 0)), "lettuce"),
                              (ball(0.06, segs=16, rings=8, at=(0, 0.04, 0), scale=(1, 0.6, 1)), "bun")] + [
    (ball(0.004, segs=4, rings=3, at=(x, 0.07, z)), "white") for x, z in ((-0.02, 0.03), (0.015, 0.035), (0.0, 0.045))]
ITEMS["track_core:fries"] = [(taper_box((0.06, 0.03), (0.085, 0.035), 0.08, at=(0, 0.02, 0), rot=(-90, 0, 0)), "carton"),
                             (ball(0.01, segs=8, rings=5, at=(0, 0.02, 0.019), scale=(1, 1, 0.3)), "cheese_slice")] + [
    (box((0.01, 0.07, 0.01), at=(x, 0.075 + dy, z), rot=(0, 0, a)), "fry")
    for x, dy, z, a in ((-0.03, 0.0, 0.0, 8), (-0.015, 0.012, 0.006, -4), (0.0, 0.006, -0.004, 3), (0.015, 0.015, 0.004, -6),
                        (0.03, 0.002, -0.002, -10), (-0.006, 0.02, 0.0, 0), (0.022, 0.01, 0.008, 5))]
_tri = [(-0.07, -0.04), (0.07, -0.04), (0.0, 0.07)]
ITEMS["track_core:sandwich"] = tilted([(placed(slab(_tri, t), at=(0, y, 0), rot=(90, 0, 0)), m)
                                       for t, y, m in ((0.014, 0.0, "bread"), (0.006, 0.01, "lettuce"),
                                                       (0.008, 0.017, "ham"), (0.014, 0.028, "bread"))], 35)
ITEMS["track_core:soda"] = [(cyl(0.032, 0.12, segs=14, r2=0.04, at=(0, -0.03, 0)), "cup"),
                            (cyl(0.04, 0.03, segs=14, r2=0.042, at=(0, 0.02, 0)), "red"),
                            (cyl(0.043, 0.008, segs=14, at=(0, 0.09, 0)), "cup"),
                            (cyl(0.004, 0.07, segs=6, at=(0.012, 0.09, 0), rot=(0, 0, -15)), "white")]
ITEMS["track_core:portal_tool"] = [(cyl(0.014, 0.16, segs=8, at=(0, -0.08, 0)), "grip"),
                                   (cyl(0.018, 0.02, segs=8, at=(0, 0.07, 0)), "dark_iron"),
                                   (ring(0.045, 0.008, start=90, sweep=180, segs=10, at=(0, 0.135, 0), rot=(90, 0, 0)), "portal_blue"),
                                   (ring(0.045, 0.008, start=270, sweep=180, segs=10, at=(0, 0.135, 0), rot=(90, 0, 0)), "portal_orange")]
ITEMS["track_core:kart"] = miniature("games/track/mods/track_core/track_core_kart.gltf", 0.24)

# The workshop's two tools (mods/workshop): the wand that marks a zone's
# corners, a dark rod with a glowing cube at its tip; and the brush that puts
# a world's blocks down, a broad one, its bristles a block's colours.
M["wand_tip"] = material("WandTip", (0.35, 0.95, 0.75), glow=True)
ITEMS["workshop:wand"] = [(cyl(0.011, 0.3, segs=8, at=(0, -0.08, 0)), "grip"),
                          (cyl(0.015, 0.02, segs=8, at=(0, 0.2, 0)), "gold"),
                          (box((0.035, 0.035, 0.035), at=(0, 0.24, 0), rot=(35, 45, 0)), "wand_tip")]
ITEMS["workshop:brush"] = [(cyl(0.013, 0.2, segs=8, at=(0, -0.08, 0)), "wood"),
                           (box((0.07, 0.03, 0.022), at=(0, 0.135, 0)), "steel"),
                           (box((0.068, 0.05, 0.02), at=(0, 0.175, 0)), "straw"),
                           (box((0.022, 0.02, 0.021), at=(-0.022, 0.19, 0.0005)), "red"),
                           (box((0.022, 0.02, 0.021), at=(0.0, 0.19, 0.0005)), "green"),
                           (box((0.022, 0.02, 0.021), at=(0.022, 0.19, 0.0005)), "blue")]

# The circuits' gates: the flat tile with its name and arrow, seen from above.
for _g in ("buffer", "not", "or", "nor", "and", "nand", "xor", "xnor", "rs_latch", "toggle", "d_latch", "pulse",
           "timer", "counter", "random", "light"):
    ITEMS[f"circuits:gate_{_g}"] = TexturedBoxes([(0, 0, 0, 1, 0.125, 1)], {
        f: f"circuits_gate_{_g}_{f}.png" for f in ("top", "bottom", "side")}, tilt=60)
for _g in ("and", "or", "xor", "not"):
    ITEMS[f"circuits:bus_gate_{_g}"] = TexturedBoxes([(0, 0, 0, 1, 0.125, 1)], {
        f: f"circuits_bus_gate_{_g}_{f}.png" for f in ("top", "bottom", "side")}, tilt=60)
# The mirror: its glass a sixteenth thick at the back of its cell
# (tools/make_more_block_textures.py), held and pictured as itself.
ITEMS["mirrors:mirror"] = TexturedBoxes([(0, 0, 0, 1, 1, 0.0625)], {
    f: f"mirrors_mirror_{f}.png" for f in ("front", "side", "top", "bottom")})
ICONS["mirrors:mirror"] = BLOCK_TURN

ICONS.update({
    "maps:minimap": (0, 0, 0), "maps:seeking_minimap": (0, 0, 0),
    "maps:deep_minimap": (0, 0, 0), "oil:bitumen": (-20, 0, 15), "oil:bucket_crude": (40, 0, 0),
    "oil:fuel_canister": (-15, 25, 0), "oil:biofuel_canister": (-15, 25, 0), "oil:empty_canister": (-15, 25, 0), "skies:sky_crystal": (0, 0, -20), "track_core:portal_tool": (0, 0, -40),
    "track_core:kart": BLOCK_TURN, "workshop:wand": (0, 0, -40), "workshop:brush": (0, 0, -40),
})


# `-- DIR` after the script: a picture of every model in DIR as well, to look
# them over; the icons of assets/textures are only made for ICONS.
# ONLY="cinnabar:hopper,..." in the environment: just those, so one new item
# does not rewrite every other model and icon.
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ONLY = [s for s in os.environ.get("ONLY", "").split(",") if s]
PREVIEW_SIZE = int(os.environ.get("PREVIEW_SIZE", "0"))   # the pictures in DIR this big, to look at
for i, (item, parts) in enumerate(ITEMS.items()):
    if ONLY and item not in ONLY:
        continue
    name_held = item.replace(":", "_") + "_held"
    mod, name = item.split(":")
    if isinstance(parts, Wrapped):
        obj = imported(parts.write(item), name_held)
    else:
        obj = parts(name_held) if callable(parts) else build(name_held, parts, M)
        export(obj, item)
    textured = isinstance(parts, Wrapped)
    if item in ICONS:
        render_icon(obj, os.path.join(textures_of(mod), f"{mod}_{name}.png"), ICONS[item], textured=textured)
    if args:
        # PREVIEW_TURN="x,y,z": every picture from that turn instead, to see
        # what lies along Z.
        turn = os.environ.get("PREVIEW_TURN")
        render_icon(obj, os.path.join(args[0], f"{mod}_{name}.png"),
                    tuple(float(v) for v in turn.split(",")) if turn else ICONS.get(item, (0, 0, 0)),
                    PREVIEW_SIZE or (128 if turn else 32), textured=textured)
    obj.location.x = (i % 8) * 0.5   # laid out in the .blend; exported at the origin
    obj.location.y = (i // 8) * 0.8
for item, parts in BLOCK_ICONS.items():
    if ONLY and item not in ONLY:
        continue
    mod, name = item.split(":")
    obj = parts(item.replace(":", "_") + "_held") if callable(parts) else build(item.replace(":", "_") + "_held", parts, M)
    export(obj, item)
    icon = os.path.join(textures_of(mod), f"{mod}_{name}.png")
    render_icon(obj, icon, BLOCK_TURN)
    if item in ICON_DIGITS:
        stamp_digit(icon, ICON_DIGITS[item])
    if args:
        render_icon(obj, os.path.join(args[0], f"{mod}_{name}.png"), BLOCK_TURN, PREVIEW_SIZE or 32)
    bpy.data.objects.remove(obj)
for o in bpy.context.scene.objects:
    o.hide_render = False
if not ONLY:
    bpy.ops.wm.save_as_mainfile(filepath=BLEND)
print(f"{len(ITEMS)} models, {len(ICONS)} icons")
