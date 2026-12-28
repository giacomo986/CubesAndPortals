# The waltz of the bride and the groom (mods/wedding), and the guests' dance: only skeletons that move, one a
# person, worn by the bodies that are there already (core.render.model's last argument), whose files have no room left.
#
#   valzer   4 s round, six beats: a box step in hold, he forward with the left as she goes back with the right
#   giro     4 s: his hand up, and she turns once under it
#   casque   3 s, and held: she goes back over his arm
#   tarantella  2 s round (tools/make_ballo_clips.py), for whoever watches
#
#   flatpak run org.blender.Blender --background --python "$PWD/tools/make_nozze_clips.py"
#
# makes mods/wedding/ballo_<who>.gltf. The two stand GAP apart about one middle, face to face: festa.luau turns it.
# Each in their own frame, Blender's: ahead +Y, right +X.
import importlib.util
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), "mods", "wedding")
src = open(os.path.join(HERE, "make_ballo_clips.py")).read()
assert src.rstrip().endswith("\nmain()")
bc = {"__file__": os.path.join(HERE, "make_ballo_clips.py"), "__name__": "make_ballo_clips"}
exec(compile(src.rstrip()[:-len("main()")], "make_ballo_clips.py", "exec"), bc)
cc, ease = bc["cc"], bc["ease"]
A = cc.ANKLE
GAP = 0.62
STAND = 0.70
STEP = 0.20
CLOSED = [(-0.10, 0.0), (0.10, 0.0)]
# Where his feet (left, right) are on every beat.
BOX = [CLOSED, [(-0.10, STEP), (0.10, 0.0)], [(-0.10, STEP), (0.30, STEP)], [(0.10, STEP), (0.30, STEP)],
       [(0.10, STEP), (0.30, 0.0)], [(-0.10, 0.0), (0.30, 0.0)], CLOSED]


def feet(s):
    b = min(max(s, 0.0) / (2 / 3), 5.9999)
    i, t = int(b), ease((b - int(b)) * 1.4)
    foot = []
    for side in (0, 1):
        (x0, y0), (x1, y1) = BOX[i][side], BOX[i + 1][side]
        lift = 0.05 * math.sin(math.pi * t) if (x0, y0) != (x1, y1) else 0.0
        foot.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, A + lift))
    return foot


def valzer(she):
    def clip(s):
        foot = feet(s)
        if she:     # his left is her right, and ahead is behind
            foot = [(-foot[1][0], -foot[1][1], foot[1][2]), (-foot[0][0], -foot[0][1], foot[0][2])]
        cx, cy = (foot[0][0] + foot[1][0]) / 2, (foot[0][1] + foot[1][1]) / 2
        rise = -0.03 * math.cos(2 * math.pi * s / 2.0)
        h, up = STAND - 0.02 + rise, rise
        sway = 0.09 * math.sin(2 * math.pi * s / 4.0) * (-1 if she else 1)
        hold = (0.46, 0.31, 1.16 + up)
        if she:
            return {"hips": (cx, cy, h), "lean": -0.10, "roll": sway,
                    "wrist_R": (cx + hold[0], cy + hold[1], hold[2]), "wrist_L": (cx - 0.25, cy + 0.47, 1.27 + up),
                    "ankle_L": foot[0], "ankle_R": foot[1]}
        return {"hips": (cx, cy, h), "lean": -0.02, "roll": sway,
                "wrist_L": (cx - hold[0], cy + hold[1], hold[2]), "wrist_R": (cx + 0.17, cy + 0.46, 1.00 + up),
                "ankle_L": foot[0], "ankle_R": foot[1]}
    return clip


def turned(s):
    """How far round she is under his hand, 0..1."""
    return ease((s - 0.7) / 2.6)


def giro(she):
    held = valzer(she)(0.0)

    def clip(s):
        k = ease(s / 0.6) * (1 - ease((s - 3.4) / 0.6))
        tap = 0.05 * abs(math.sin(math.pi * s / (2 / 3))) * k
        i = int(s / (2 / 3)) % 2
        p = dict(held)
        if she:
            p.update({"hips": (0, 0.03, STAND + 0.03), "lean": 0.0,
                      "wrist_R": (0.03, 0.12, 1.60), "wrist_L": (-0.36, 0.16, 0.86)})
        else:
            p.update({"hips": (0, 0.03, STAND), "lean": 0.05, "wrist_L": (-0.06, 0.42, 1.58), "wrist_R": (0.27, -0.16, 0.92)})
        q = cc.blend(held, p, k)
        l, r = q["ankle_L"], q["ankle_R"]
        q["ankle_L"], q["ankle_R"] = (l[0], l[1], l[2] + (tap if i else 0)), (r[0], r[1], r[2] + (0 if i else tap))
        return q
    return clip


def casque(she):
    held = valzer(she)(0.0)
    if she:
        down = {"hips": (0.0, -0.02, 0.60), "lean": -0.95, "roll": 0.10, "wrist_R": (0.42, -0.34, 1.22),
                "wrist_L": (-0.20, 0.32, 1.12), "ankle_L": (-0.12, 0.06, A), "ankle_R": (0.14, 0.52, 0.42)}
    else:
        down = {"hips": (0.0, 0.02, 0.58), "lean": 0.42, "roll": -0.06, "wrist_L": (-0.40, 0.46, 1.10),
                "wrist_R": (0.08, 0.60, 0.88), "ankle_L": (-0.16, 0.30, A), "ankle_R": (0.20, -0.34, A)}

    def clip(s):
        return cc.blend(held, down, ease(s / 1.3))
    return clip


def scaled(fn, k):
    def clip(s):
        return {a: tuple(c * k for c in v) if isinstance(v, tuple) else v for a, v in fn(s).items()}
    return clip


def one(who, clips):
    cc.ROBOT = os.path.join(OUT, who + ".gltf")
    rg, targets = cc.rig_up()
    k = (rg.matrix_world @ rg.data.bones["hips"].head_local).z / 0.73
    acts = {n: cc.bake(rg, targets, n, scaled(fn, k), secs) for n, fn, secs in clips}
    for chain in targets:
        for c in list(rg.pose.bones[chain].constraints):
            rg.pose.bones[chain].constraints.remove(c)
    if who == "sposa":
        for tr in rg.animation_data.nla_tracks:
            tr.mute = True
        bc["turn_hips"](rg, acts["giro"], 4.0, lambda s: Matrix.Rotation(2 * math.pi * turned(s), 4, "Z"))
    # The skeleton is all that is wanted of it: a crumb hangs on, for there to be a skin.
    for o in [o for o in bpy.context.scene.objects if o is not rg]:
        bpy.data.objects.remove(o, do_unlink=True)
    me = bpy.data.meshes.new("briciola")
    me.from_pydata([(0, 0, 0.5), (0.001, 0, 0.5), (0, 0.001, 0.5)], [], [(0, 1, 2)])
    ob = bpy.data.objects.new("briciola", me)
    bpy.context.scene.collection.objects.link(ob)
    for b in rg.data.bones:         # every bone in the skin
        ob.vertex_groups.new(name=b.name).add([0], 1.0 if b.name == "hips" else 0.0, "REPLACE")
    ob.vertex_groups["hips"].add([1, 2], 1.0, "REPLACE")
    ob.parent = rg
    ob.matrix_parent_inverse = rg.matrix_world.inverted()
    ob.modifiers.new("rig", "ARMATURE").object = rg
    bpy.context.scene.render.fps = cc.FPS
    for tr in rg.animation_data.nla_tracks:
        tr.mute = False
    for o in bpy.context.scene.objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f"ballo_{who}.gltf"), export_format="GLTF_SEPARATE",
                              use_selection=True, export_animations=True, export_animation_mode="NLA_TRACKS",
                              export_yup=True, export_skins=True, export_def_bones=False, export_materials="NONE")


def main():
    for who, she in (("sposa", True), ("tobia", False)):
        one(who, [("valzer", valzer(she), 4.0), ("giro", giro(she), 4.0), ("casque", casque(she), 3.0)])
    for who in ("pepe", "bruno", "vela"):
        one(who, [("tarantella", bc["tarantella"], 2.0)])


main()
