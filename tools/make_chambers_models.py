# The models of games/chambers besides the guns (tools/make_portal_gun.py),
# made in Blender:
#
#   cube.gltf        the storage cube, a worker creature 0.68 across, its
#                    feet at 0, in cubes of 2 cm: dark rails lit pink along
#                    its edges, capped corners, a pale octagonal plate on each
#                    face with a pink heart standing out of it; skinned to one
#                    bone that its "death" clip shrinks to nothing (every
#                    creature has one: it fizzles).
#   door_shut.gltf   the automatic door, two cells wide, two tall and one deep,
#   door_open.gltf   drawn from its lower-left cell, in cubes of 2 cm: two
#                    white leaves meeting on a toothed edge in a dark frame
#                    with cut corners, a ring split between them lit orange,
#                    and open only the frame, its lamp blue, the leaves gone
#                    into the wall.
#   door_1..12.gltf  the door between the two, its leaves eased into the wall
#                    (slow away, quick, slow to a stop): the frames
#                    chambers_game steps through as a door opens and shuts (a
#                    block's model does not move).
#   button_up.gltf   the floor button, up and pressed: two cells by two, drawn
#   button_down.gltf from its lower corner cell, a red cap in a dark groove on
#                    a white plinth.
#   pushbutton.gltf  the push button on its stalk, a red dome on a dark head.
#   plate.gltf       the launch plate, two cells by two, drawn from its
#                    lower corner cell: a dark body in the floor, a yellow and
#                    black border, a grey plate hinged at its back with a
#                    white arrow the way it throws (+X).
#   hidden.gltf      a triangle inside a cell, for the door's other three cells
#                    (a block with a model draws its model; these draw nothing).
#   vent.gltf        the vent a cube drops out of, worn by a ceiling cell: a
#                    plate on the ceiling and a white tube hanging a metre and
#                    a bit into the room, open at the bottom.
#
#   flatpak run org.blender.Blender --background --python "$PWD/tools/make_chambers_models.py"
#   ONLY=door ... makes only the doors, ONLY=cube only the cube (and leaves the
#   work file as it was).
#
# A block's model is authored in its cell, 0..1 each way with its feet at 0
# (glTF's x, y up, z); a creature's about its middle, its feet at 0. Blender is
# Z up: glTF (x, y, z) is Blender (x, -z, y). Leaves the work in
# assets/blender/chambers.blend.
import json
import math
import os

import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
CORE = os.path.join(ROOT, "games", "chambers", "mods", "chambers_core")
GAME = os.path.join(ROOT, "games", "chambers", "mods", "chambers_game")
BLEND = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "blender", "chambers.blend")


def material(name, rgb, metal=0.0, rough=0.6, glow=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Roughness"].default_value = rough
    if glow > 0:
        bsdf.inputs["Emission Color"].default_value = (*rgb, 1.0)
        bsdf.inputs["Emission Strength"].default_value = glow
    m.diffuse_color = (*rgb, 1.0)
    return m


def placed(bm, at=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    m = Matrix.Translation(at) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()
    m = m @ Matrix.Diagonal((*scale, 1.0))
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    return bm


def box(lo, hi, bevel=0.0, segs=2):
    """Blender coordinates, corner to corner."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    size = [h - l for l, h in zip(lo, hi)]
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=bm.edges[:] + bm.verts[:], offset=bevel, segments=segs,
                        affect="EDGES", profile=0.5)
    return placed(bm, at=[(l + h) / 2 for l, h in zip(lo, hi)])


def disc(r, thick, segs=24, **kw):
    """A disc lying in XY, `thick` along Z."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r, radius2=r, depth=thick)
    return placed(bm, **kw)


def tube(r_out, r_in, length, segs=28, **kw):
    """Hollow, along Z from 0 down to -length."""
    bm = bmesh.new()
    rows = []
    for z in (0.0, -length):
        rows.append(([bm.verts.new((math.cos(a) * r_out, math.sin(a) * r_out, z)) for a in
                      (2 * math.pi * k / segs for k in range(segs))],
                     [bm.verts.new((math.cos(a) * r_in, math.sin(a) * r_in, z)) for a in
                      (2 * math.pi * k / segs for k in range(segs))]))
    (ot, it), (ob, ib) = rows
    for k in range(segs):
        n = (k + 1) % segs
        bm.faces.new((ot[k], ot[n], ob[n], ob[k]))   # outside
        bm.faces.new((it[n], it[k], ib[k], ib[n]))   # inside
        bm.faces.new((ot[n], ot[k], it[k], it[n]))   # top rim
        bm.faces.new((ob[k], ob[n], ib[n], ib[k]))   # bottom rim
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return placed(bm, **kw)


def heart(size, thick):
    """A heart in XY, `thick` along Z: two discs and a point."""
    bm = bmesh.new()
    r = size * 0.3
    for cx in (-r * 0.85, r * 0.85):
        bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=r, radius2=r, depth=thick,
                              matrix=Matrix.Translation((cx, r * 0.4, 0)))
    pts = [(-size * 0.53, r * 0.25), (size * 0.53, r * 0.25), (0, -size * 0.6)]
    vs = [bm.verts.new((x, y, z)) for z in (-thick / 2, thick / 2) for x, y in pts]
    bm.faces.new(vs[:3][::-1])
    bm.faces.new(vs[3:])
    for k in range(3):
        n = (k + 1) % 3
        bm.faces.new((vs[k], vs[n], vs[3 + n], vs[3 + k]))
    return bm


def mesh_object(name, parts, mats):
    objs = []
    for bm, mat in parts:
        me = bpy.data.meshes.new(name + "_part")
        bm.to_mesh(me)
        bm.free()
        me.materials.append(mats[mat])
        o = bpy.data.objects.new(name + "_part", me)
        bpy.context.scene.collection.objects.link(o)
        objs.append(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    return obj


def export(objs, path, anims=False, skins=False):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLTF_SEPARATE", use_selection=True,
                              export_animations=anims, export_yup=True, export_apply=False,
                              export_materials="EXPORT", export_image_format="NONE",
                              export_skins=skins)


MATS = None


def mats():
    global MATS
    if MATS is None:
        MATS = {
            "grey": material("AP Grey", (0.62, 0.64, 0.67), metal=0.3, rough=0.45),
            "dark": material("AP Dark", (0.20, 0.21, 0.23), metal=0.5, rough=0.5),
            "light": material("AP Light", (0.86, 0.87, 0.88), rough=0.4),
            "pink": material("AP Pink", (0.93, 0.42, 0.66), rough=0.5, glow=0.3),
            "white": material("AP White", (0.93, 0.94, 0.95), rough=0.35),
            "black": material("AP Black", (0.06, 0.06, 0.07), rough=0.5),
            "orange": material("AP Orange", (1.0, 0.52, 0.08), rough=0.5),
            "glass": material("AP Glass", (0.55, 0.70, 0.78), metal=0.2, rough=0.1),
            "red": material("AP Red", (0.78, 0.10, 0.07), rough=0.35),
            "redlight": material("AP Red Light", (1.0, 0.25, 0.15), rough=0.3, glow=1.5),
            "yellow": material("AP Yellow", (0.95, 0.74, 0.10), rough=0.5),
        }
    return MATS


# ------------------------------------------------------------------ the cube

CUBE = 0.02   # the cube in cubes of 2 cm, as the doors and the guns (2026-12-20)

# Its heart, a row a line from the top, 12 cubes wide.
HEART = [
    ".XXXX..XXXX.",
    "XXhhXXXXXXXX",
    "XhhXXXXXXXXX",
    "XXXXXXXXXXXX",
    "XXXXXXXXXXXX",
    ".XXXXXXXXXX.",
    "..XXXXXXXX..",
    "...XXXXXX...",
    "....XXXX....",
    ".....XX.....",
]


def cube():
    """The storage cube, 0.68 across, its feet at 0, in cubes of 2 cm: a grey
    body framed by dark rails, its twelve edges lit pink along their length and
    its corners capped; on each face a pale octagonal plate held by four bolts,
    a pink heart standing out of it. One bone, every cube on it; "death"
    shrinks it to nothing in 0.4 s (every creature has one: it fizzles)."""
    import make_fps_models as d
    for k, m in mats().items():
        d.M[k] = m
    d.M["seam"] = material("AP Seam", (1.0, 0.45, 0.72), glow=1.5)
    d.M["shine"] = material("AP Heart Shine", (1.0, 0.80, 0.90), glow=0.6)
    p = d.Parts(cube=CUBE)
    H = 0.34          # half its side
    MID = H           # its middle's height
    R = 0.08          # a rail's thickness
    C = 0.12          # a corner cap's side

    def world(axis, sign, u, v, n):
        """A face's own (u across, v up, n out from the middle) in Blender's frame:
        on a side v is up, on the top and the bottom it is +Y."""
        if axis == 2:
            return (u, v * sign, MID + sign * n)
        if axis == 0:
            return (sign * n, -u * sign, MID + v)
        return (u * sign, sign * n, MID + v)

    def fbox(axis, sign, mat, u0, u1, v0, v1, n0, n1):
        a, b = world(axis, sign, u0, v0, n0), world(axis, sign, u1, v1, n1)
        lo = [min(a[k], b[k]) for k in range(3)]
        hi = [max(a[k], b[k]) for k in range(3)]
        p.box("root", mat, tuple((lo[k] + hi[k]) / 2 for k in range(3)), tuple(hi[k] - lo[k] for k in range(3)))

    FACES = [(a, s) for a in range(3) for s in (1, -1)]
    # The body, a cube in from the rails' faces.
    p.box("root", "grey", (0, 0, MID), (2 * H - 0.04, 2 * H - 0.04, 2 * H - 0.04))
    # The twelve rails, and down the outer edge of each a seam of light.
    for e in range(3):
        for s1 in (1, -1):
            for s2 in (1, -1):
                o = [0.0, 0.0, 0.0]
                o[(e + 1) % 3] = s1 * (H - R / 2)
                o[(e + 2) % 3] = s2 * (H - R / 2)
                o[2] += MID
                size = [R, R, R]
                size[e] = 2 * H - 2 * C
                p.box("root", "dark", tuple(o), tuple(size))
                o2 = [0.0, 0.0, 0.0]
                o2[(e + 1) % 3] = s1 * (H - CUBE / 2)
                o2[(e + 2) % 3] = s2 * (H - CUBE / 2)
                o2[2] += MID
                size2 = [CUBE, CUBE, CUBE]
                size2[e] = 2 * H - 2 * C
                p.box("root", "seam", tuple(o2), tuple(size2))
    # The eight caps, a cube proud of the rails.
    for sx in (1, -1):
        for sy in (1, -1):
            for sz in (1, -1):
                p.box("root", "dark", (sx * (H - C / 2 + 0.01), sy * (H - C / 2 + 0.01), MID + sz * (H - C / 2 + 0.01)),
                      (C, C, C))
    for axis, sign in FACES:
        # The plate: an octagon 44 cm across, flush with the rails.
        P = 0.22
        for i in range(-11, 11):
            for j in range(-11, 11):
                u, v = (i + 0.5) * CUBE, (j + 0.5) * CUBE
                if abs(u) + abs(v) <= 2 * P - 0.1:
                    fbox(axis, sign, "light", u - CUBE / 2, u + CUBE / 2, v - CUBE / 2, v + CUBE / 2, H - R, H)
        # Its bolts, two cubes square, standing out a cube.
        for bu in (1, -1):
            for bv in (1, -1):
                c = 0.16
                fbox(axis, sign, "dark", bu * c - CUBE, bu * c + CUBE, bv * c - CUBE, bv * c + CUBE, H - R, H + CUBE)
        # The heart, standing out a cube, its middle a little over the plate's.
        rows = len(HEART)
        for r, line in enumerate(HEART):
            for q, ch in enumerate(line):
                if ch == ".":
                    continue
                u = (q - 6 + 0.5) * CUBE
                v = (rows / 2 - r - 0.5) * CUBE   # on the grid's cells: half a cube off, rows went missing
                fbox(axis, sign, "shine" if ch == "h" else "pink",
                     u - CUBE / 2, u + CUBE / 2, v - CUBE / 2, v + CUBE / 2, H - R, H + CUBE)
    obj = p.build("cube")
    arm = d.rig("cube_rig", [("root", None, (0, 0, 0))])
    d.skin(obj, arm)
    d.clip(arm, "death", 0.4, {"root": [(0.0, {}), (1.0, {"s": 0.01})]})
    d.export([arm, obj], os.path.join(GAME, "cube.gltf"), True)
    return [arm, obj]


# ------------------------------------------------------------------ the door
# In Blender: x 0..2 across, z 0..2 up, y 0..-1 deep (glTF z 0..1). In cubes of
# 2 cm, coloured cube by cube out of one picture as the bodies and the guns
# are (Parts' cube, tools/make_fps_models.py): a dark metal frame lining the
# doorway, its top corners cut off; two white leaves meeting in the middle of
# the depth on a toothed edge, a grey border and a dark kick plate on each,
# and a ring split between them, lit with the door's state -- orange shut,
# blue while it moves -- as is a lamp across the lintel on both faces.

DOOR_FRAMES = 12   # between shut and open: one a server tick, 0.65 s from shut to open


def door_eased(k):
    """How far open frame k of DOOR_FRAMES + 1 is: slow away, quick, slow to a stop."""
    u = k / (DOOR_FRAMES + 1)
    return u * u * (3 - 2 * u)
DOOR_CUBE = 0.02


def door(f, name):
    """`f` 0 shut .. 1 open: the leaves gone that far into the wall."""
    import make_fps_models as d
    for k, m in mats().items():
        d.M[k] = m
    d.M["lamp_shut"] = material("AP Lamp Shut", (1.0, 0.50, 0.08), glow=1.5)
    d.M["lamp_open"] = material("AP Lamp Open", (0.20, 0.58, 1.0), glow=1.5)
    lamp = "lamp_shut" if f == 0 else "lamp_open"
    p = d.Parts(cube=DOOR_CUBE)
    t = 0.16   # the frame's thickness, lining the doorway
    slide = f * (1.0 - t)   # how far each leaf has gone into the wall

    def leaf_box(side, mat, x0, x1, y0, y1, z0, z1):
        """A box of a leaf, given shut, moved with it, cut at the doorway."""
        d_ = -slide if side == 0 else slide
        x0, x1 = max(x0 + d_, t), min(x1 + d_, 2 - t)
        if x1 - x0 > DOOR_CUBE * 0.5:
            p.box(None, mat, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0))

    if f < 1:
        top = 2 - t
        for side in (0, 1):
            x0, x1 = (t, 0.96) if side == 0 else (1.04, 2 - t)
            leaf_box(side, "white", x0, x1, -0.56, -0.44, 0.04, top)
            # A grey border on both faces, a dark kick plate at the foot.
            for y0, y1 in ((-0.58, -0.56), (-0.44, -0.42)):
                leaf_box(side, "grey", x0, x1, y0, y1, top - 0.06, top)
                leaf_box(side, "grey", x0, x1, y0, y1, 0.04, 0.1)
                outer = (x0, x0 + 0.06) if side == 0 else (x1 - 0.06, x1)
                leaf_box(side, "grey", outer[0], outer[1], y0, y1, 0.04, top)
                leaf_box(side, "dark", x0 + 0.06, x1 - 0.06, y0, y1, 0.1, 0.26)
        # The toothed edge: the middle 8 cm in bands of 24 cm, every other
        # one the left leaf's.
        z, i = 0.04, 0
        while z < 2 - t:
            z1 = min(z + 0.24, 2 - t)
            leaf_box(i % 2, "white", 0.96, 1.04, -0.56, -0.44, z, z1)
            z, i = z1, i + 1
        # The ring, half on each leaf, round a dark disc.
        cz, R = 1.12, 0.25
        n = 120
        for k in range(n):
            a = 2 * math.pi * (k + 0.5) / n
            x, zz = 1 + R * math.cos(a), cz + R * math.sin(a)
            side = 0 if x < 1 else 1
            leaf_box(side, lamp, x - 0.025, x + 0.025, -0.6, -0.4, zz - 0.025, zz + 0.025)
        for i in range(-10, 10):
            for j in range(-10, 10):
                x, zz = 1 + (i + 0.5) * DOOR_CUBE, cz + (j + 0.5) * DOOR_CUBE
                if (x - 1) ** 2 + (zz - cz) ** 2 < (R - 0.035) ** 2:
                    leaf_box(0 if x < 1 else 1, "black", x - 0.01, x + 0.01, -0.58, -0.42, zz - 0.01, zz + 0.01)
    # The frame, over whatever of a leaf is in it: two jambs, the lintel, the
    # sill, the top corners cut off at 45 degrees, and the lamp across the
    # lintel on both faces.
    p.box(None, "dark", (t / 2, -0.5, 1), (t, 1, 2))
    p.box(None, "dark", (2 - t / 2, -0.5, 1), (t, 1, 2))
    p.box(None, "dark", (1, -0.5, 2 - t / 2), (2, 1, t))
    p.box(None, "dark", (1, -0.5, 0.02), (2, 1, 0.04))
    for x in (t, 2 - t):
        # a square on its corner, small enough to stay inside the door's cells
        p.box(None, "dark", (x, -0.5, 2 - t), (0.22, 1, 0.22), (0, math.pi / 4, 0))
    for y in (-0.01, -0.99):
        p.box(None, "grey", (1, y, 2 - t - 0.01), (2 - 2 * t, 0.02, 0.02))
        p.box(None, lamp, (1, y + (0.02 if y > -0.5 else -0.02), 2 - t / 2), (0.7, 0.02, 0.06))
    obj = p.build(name)
    d.export([obj], os.path.join(CORE, name + ".gltf"), False)
    return obj


# ------------------------------------------------------------------ the buttons
# The floor button is two cells by two, drawn from its lower corner as the
# plate is: x 0..2, y 0..-2, z up. A white plinth as high as the blocks' boxes
# (0.15, up or pressed alike, so nothing on it jumps as it goes down), a dark
# groove round a red cap that stands 0.12 over it and sinks to 0.02 pressed,
# four dark feet at the corners, a glowing ring on the cap.
BUTTON_TOP = 0.15


def button(down):
    m = mats()
    c = (1.0, -1.0)
    cap = BUTTON_TOP + (0.02 if down else 0.12)
    parts = [
        (box((0.03, -1.97, 0.0), (1.97, -0.03, BUTTON_TOP), bevel=0.04, segs=3), "white"),  # the plinth
        (disc(0.86, 0.02, segs=48, at=(*c, BUTTON_TOP + 0.005)), "dark"),                   # the groove
        (disc(0.92, 0.01, segs=48, at=(*c, BUTTON_TOP + 0.002)), "grey"),                    # its lip
        (disc(0.74, cap - BUTTON_TOP + 0.01, segs=48,
              at=(*c, (cap + BUTTON_TOP - 0.01) / 2)), "red"),                               # the cap
        (disc(0.62, 0.012, segs=48, at=(*c, cap + 0.002)), "red"),
        (tube(0.56, 0.48, 0.012, segs=48, at=(*c, cap + 0.009)), "redlight"),               # its ring
    ]
    for x, y in ((0.0, 0.0), (2.0, 0.0), (0.0, -2.0), (2.0, -2.0)):                         # the feet
        sx, sy = (0.03 if x == 0 else 1.75), (-0.25 if y == 0 else -1.97)
        parts.append((box((sx, sy, BUTTON_TOP - 0.02), (sx + 0.22, sy + 0.22, BUTTON_TOP + 0.01),
                          bevel=0.01), "dark"))
    name = "button_down" if down else "button_up"
    obj = mesh_object(name, parts, m)
    export([obj], os.path.join(CORE, name + ".gltf"))
    return obj


def pushbutton():
    m = mats()
    parts = [
        (disc(0.3, 0.05, at=(0.5, -0.5, 0.025)), "dark"),                    # the foot
        (tube(0.1, 0.0, 0.8, at=(0.5, -0.5, 0.85)), "white"),               # the stalk
        (disc(0.24, 0.1, at=(0.5, -0.5, 0.9)), "dark"),                      # the head
        (disc(0.25, 0.02, at=(0.5, -0.5, 0.86)), "white"),
        (disc(0.16, 0.06, at=(0.5, -0.5, 0.97)), "red"),                     # the button
        (disc(0.11, 0.02, at=(0.5, -0.5, 1.0)), "redlight"),
    ]
    obj = mesh_object("pushbutton", parts, m)
    bpy.ops.object.shade_smooth()
    export([obj], os.path.join(CORE, "pushbutton.gltf"))
    return obj


# ------------------------------------------------------------------ the plate
# Two cells by two, drawn from its lower corner: x 0..2, y 0..-2, z 0..1, the
# top flush with the floor at z 1.

def plate():
    m = mats()
    parts = [(box((0.0, -2.0, 0.0), (2.0, 0.0, 0.98)), "dark")]
    # The border, yellow and black by turns.
    n, w = 8, 0.16
    for k in range(n):
        a, b = 2.0 * k / n, 2.0 * (k + 1) / n
        c = "yellow" if k % 2 == 0 else "black"
        parts += [(box((a, -w, 0.98), (b, 0.0, 1.0)), c), (box((a, -2.0, 0.98), (b, -2.0 + w, 1.0)), c),
                  (box((0.0, -b, 0.98), (w, -a, 1.0)), c), (box((2.0 - w, -b, 0.98), (2.0, -a, 1.0)), c)]
    # The plate, a hinge at its back, the arrow.
    parts.append((box((0.24, -1.76, 0.98), (1.76, -0.24, 1.02), bevel=0.01), "grey"))
    parts.append((box((0.2, -1.8, 0.96), (0.3, -0.2, 1.04)), "dark"))
    arrow = [(0.55, -0.88), (1.15, -0.88), (1.15, -0.62), (1.55, -1.0), (1.15, -1.38), (1.15, -1.12),
             (0.55, -1.12)]
    bm = bmesh.new()
    vs = [bm.verts.new((x, y, z)) for z in (1.02, 1.03) for x, y in arrow]
    k = len(arrow)
    bm.faces.new(vs[:k][::-1])
    bm.faces.new(vs[k:])
    for i in range(k):
        j = (i + 1) % k
        bm.faces.new((vs[i], vs[j], vs[k + j], vs[k + i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    parts.append((bm, "white"))
    obj = mesh_object("plate", parts, m)
    export([obj], os.path.join(CORE, "plate.gltf"))
    return obj


def hidden():
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in ((0.5, -0.5, 0.5), (0.501, -0.5, 0.5), (0.5, -0.5, 0.501))]
    bm.faces.new(vs)
    obj = mesh_object("hidden", [(bm, "dark")], mats())
    export([obj], os.path.join(CORE, "hidden.gltf"))
    return obj


# ------------------------------------------------------------------ the vent
# Worn by a ceiling cell: x, y 0..1 across, z 0..1 its cell; the tube hangs
# from the cell's floor (z 0) down to z -1.15.

def vent():
    m = mats()
    parts = [
        (box((0.02, -0.98, 0.0), (0.98, -0.02, 0.06), bevel=0.01), "white"),          # the plate
        (disc(0.37, 0.02, at=(0.5, -0.5, 0.07)), "dark"),                            # its roof
        (tube(0.42, 0.36, 1.15, at=(0.5, -0.5, 0.0)), "white"),                      # the tube
        # Apart by a few millimetres, never on the same surface: two faces in
        # one place flicker (seen from below, the tube's rim and the collar's).
        (tube(0.355, 0.34, 1.13, at=(0.5, -0.5, 0.0)), "dark"),                      # its inside
        (tube(0.45, 0.33, 0.11, at=(0.5, -0.5, -1.05)), "dark"),                     # the collar, 1 cm below the tube
        (tube(0.44, 0.40, 0.04, at=(0.5, -0.5, -0.5)), "dark"),                      # a band
        (tube(0.445, 0.40, 0.025, at=(0.5, -0.5, -0.8)), "orange"),
    ]
    obj = mesh_object("vent", parts, m)
    bpy.ops.object.shade_smooth()
    export([obj], os.path.join(CORE, "vent.gltf"))
    return obj


bpy.ops.wm.read_factory_settings(use_empty=True)
# ONLY=door: the doors alone (tools/make_portal_gun.py's way of saying it).
ONLY = os.environ.get("ONLY", "")
made = []
if ONLY in ("", "door"):
    made += [door(0.0, "door_shut"), door(1.0, "door_open")]
    made += [door(door_eased(k), f"door_{k}") for k in range(1, DOOR_FRAMES + 1)]
if ONLY == "cube":
    made += cube()
if not ONLY:
    made = cube() + made + [button(False), button(True), pushbutton(), plate(), hidden(), vent()]
# Laid out apart in the work file.
for i, o in enumerate(o for o in made if o.parent is None):
    o.location.x += i * 3
if not ONLY:   # the work file has everything or is left as it was
    os.makedirs(os.path.dirname(BLEND), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND)
print("chambers models:", ", ".join(o.name for o in made))
