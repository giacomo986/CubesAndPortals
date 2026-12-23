# The robot dancing, for the dance-off with the ogre (mods/ogre): one clip a
# round, in time with that round's music.
#
#   ballo_valzer      4 s round, six beats of 2/3 s: a box step turning once
#                     about, the arms round a partner who is not there
#   ballo_tarantella  2 s round, four beats of 1/2 s: hops from foot to foot,
#                     the other knee up, one hand high and one on the hip
#   ballo_break       4 s round, eight beats of 1/2 s: two seconds of crossing
#                     steps, down onto the head, a spin on it, and up again
#
#   flatpak run org.blender.Blender --background --python "$PWD/tools/make_ballo_clips.py"
#   python3 tools/gltf_add_clips.py --slim mods/robot/robot.gltf ~/kart_assets/ballo_body.gltf \
#       ballo_valzer ballo_tarantella ballo_break
#
# The IK and the baking are tools/make_cart_clips.py's; the whole body is then
# turned at the hips, which every other bone follows. Blender world, nodes,
# the robot facing +Y, its feet (the origin) on the ground.
import importlib.util
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("make_cart_clips", os.path.join(HERE, "make_cart_clips.py"))
cc = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(cc)

A = cc.ANKLE
HEAD_TOP = 1.62   # his head's, the antenna left out: what he spins on
STAND = 0.70      # the hips, the knees a little bent
CLOSED = [(-0.10, 0.0), (0.10, 0.0)]


def ease(t):
    t = min(1.0, max(0.0, t))
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------ valzer
# Where each foot (left, right) is on every beat; the one that moves lifts.
BOX = [CLOSED, [(-0.10, 0.26), (0.10, 0.0)], [(-0.10, 0.26), (0.34, 0.26)], [(0.14, 0.26), (0.34, 0.26)],
       [(0.14, 0.26), (0.34, 0.0)], [(-0.10, 0.0), (0.34, 0.0)], CLOSED]


def valzer(s):
    b = min(s / (2 / 3), 5.9999)
    i, t = int(b), ease((b - int(b)) * 1.4)
    foot = []
    for side in (0, 1):
        (x0, y0), (x1, y1) = BOX[i][side], BOX[i + 1][side]
        lift = 0.07 * math.sin(math.pi * t) if (x0, y0) != (x1, y1) else 0.0
        foot.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, A + lift))
    cx, cy = (foot[0][0] + foot[1][0]) / 2, (foot[0][1] + foot[1][1]) / 2
    rise = -0.04 * math.cos(2 * math.pi * s / 2.0)      # down on the one, up on the two and three
    h = STAND - 0.02 + rise
    sway = 0.10 * math.sin(2 * math.pi * s / 4.0)
    return {"hips": (cx, cy, h), "lean": -0.04, "roll": sway,
            "wrist_L": (cx - 0.52, cy + 0.26, h + 0.52), "wrist_R": (cx + 0.24, cy + 0.36, h + 0.36),
            "ankle_L": foot[0], "ankle_R": foot[1]}


# ------------------------------------------------------------ tarantella
def tarantella(s):
    beat = s / 0.5
    i, t = int(beat) % 4, beat % 1.0
    left = i % 2 == 0                       # which foot he lands on
    hop = 0.13 * math.sin(math.pi * t)
    h = STAND + hop - 0.05 * max(0.0, 1 - 5 * t) - 0.05 * max(0.0, 5 * t - 4)
    up = math.sin(math.pi * min(1.0, t * 1.0))
    low, high = (0.0, 0.0, A + hop), (0.0, 0.30, A + hop + 0.30 * up)
    sx = -0.10 if left else 0.10
    a_down, a_up = (sx, low[1], low[2]), (-sx, high[1] * up, high[2])
    # The arms change over every two beats, waving through the middle.
    k = 0.5 + 0.5 * math.cos(math.pi * s)       # 1: the right hand high
    k = ease(k)
    wave = 0.06 * math.sin(4 * math.pi * s)
    R = Vector((0.30, 0.02, h + 0.05)).lerp(Vector((0.34 + wave, 0.08, h + 0.95)), k)
    L = Vector((-0.34 + wave, 0.08, h + 0.95)).lerp(Vector((-0.30, 0.02, h + 0.05)), k)
    return {"hips": (sx * 0.4 * math.sin(math.pi * t), 0.0, h), "lean": 0.05, "roll": (-0.09 if left else 0.09) * up,
            "wrist_R": tuple(R), "wrist_L": tuple(L),
            "ankle_L": a_down if left else a_up, "ankle_R": a_up if left else a_down}


# ------------------------------------------------------------ break dance
def toprock(s):
    beat = s / 0.5
    i, t = int(beat) % 4, beat % 1.0
    left = i % 2 == 0
    out = math.sin(math.pi * t)
    h = STAND - 0.03 + 0.05 * out
    kick = (0.16 if left else -0.16, 0.34 * out, A + 0.10 * out)      # across the other, and back
    here = (0.10, -0.04, A) if left else (-0.10, -0.04, A)
    if t < 1e-6 or out < 1e-6:
        kick = (-0.10 if left else 0.10, 0.0, A)
    else:
        x0 = -0.10 if left else 0.10
        kick = (x0 + (kick[0] - x0) * out, kick[1], kick[2])
    here = (here[0], here[1] * out, A)
    wide = 0.5 + 0.5 * math.cos(2 * math.pi * t)                       # open on the beat, crossed between
    return {"hips": (0.0, -0.05 * out, h), "lean": 0.12, "roll": 0.0,
            "wrist_R": (-0.05 + 0.55 * wide, 0.36 - 0.18 * wide, h + 0.40),
            "wrist_L": (0.05 - 0.55 * wide, 0.40 - 0.18 * wide, h + 0.34),
            "ankle_L": kick if left else here, "ankle_R": here if left else kick}


def spin_legs(s):
    # As he stands: turned over, the legs are up, one bent and one out, changing over.
    w = 0.5 + 0.5 * math.sin(2 * math.pi * s)
    return {"hips": (0.0, 0.0, STAND), "lean": 0.0, "roll": 0.0,
            "wrist_R": (0.42, 0.22, STAND + 0.72), "wrist_L": (-0.42, 0.22, STAND + 0.72),
            "ankle_R": (0.42, 0.10, 0.22 + 0.16 * w), "ankle_L": (-0.42, 0.10, 0.38 - 0.16 * w)}


DOWN, UP_AT = (2.0, 2.4), (3.55, 4.0)


def over(s):
    return ease((s - DOWN[0]) / (DOWN[1] - DOWN[0])) * (1 - ease((s - UP_AT[0]) / (UP_AT[1] - UP_AT[0])))


def break_dance(s):
    if s >= 4.0 - 1e-6:
        return toprock(0.0)
    if s < DOWN[0]:
        return toprock(s)
    return cc.blend(toprock(0.0), spin_legs(s), over(s))


# ------------------------------------------------------------ the whole body turned
def turn_hips(rg, act, seconds, turn_at):
    """Every key of the hips turned by turn_at(s): a matrix in the world."""
    rg.animation_data.action = act
    W = rg.matrix_world
    pb = rg.pose.bones["hips"]
    for f in range(round(cc.FPS * seconds) + 1):
        bpy.context.scene.frame_set(f + 1)
        pb.matrix = W.inverted() @ turn_at(f / cc.FPS) @ W @ pb.matrix
        bpy.context.view_layer.update()
        pb.keyframe_insert("rotation_quaternion", frame=f + 1)
        pb.keyframe_insert("location", frame=f + 1)
    rg.animation_data.action = None


def main():
    rg, targets = cc.rig_up()
    clips = [("ballo_valzer", valzer, 4.0), ("ballo_tarantella", tarantella, 2.0), ("ballo_break", break_dance, 4.0)]
    acts = {n: cc.bake(rg, targets, n, fn, secs) for n, fn, secs in clips}
    for chain in targets:
        for c in list(rg.pose.bones[chain].constraints):
            rg.pose.bones[chain].constraints.remove(c)
    for tr in rg.animation_data.nla_tracks:
        tr.mute = True
    Rz = lambda a: Matrix.Rotation(a, 4, "Z")
    turn_hips(rg, acts["ballo_valzer"], 4.0, lambda s: Rz(2 * math.pi * s / 4.0))

    def flipped(s):
        k = over(s)
        spin = 4 * math.pi * ease((s - 2.3) / 1.3)          # twice round
        mid = Vector((0.0, 0.0, STAND))
        # Over his own hips, and those as high as the head is long: its top on the ground.
        high = STAND + (HEAD_TOP - 2 * STAND) * k + 0.12 * math.sin(math.pi * k) * (k < 1)
        return Matrix.Translation((0, 0, high)) @ Rz(spin) @ Matrix.Rotation(math.pi * k, 4, "X") @ Matrix.Translation(-mid)

    turn_hips(rg, acts["ballo_break"], 4.0, flipped)
    bpy.context.scene.render.fps = cc.FPS
    for tr in rg.animation_data.nla_tracks:
        tr.mute = False
    os.makedirs(cc.OUT, exist_ok=True)
    for o in bpy.context.scene.objects:
        o.select_set(o.type in ("ARMATURE", "MESH"))
    bpy.ops.export_scene.gltf(filepath=os.path.join(cc.OUT, "ballo_body.gltf"), export_format="GLTF_SEPARATE",
                              use_selection=True, export_animations=True, export_animation_mode="NLA_TRACKS",
                              export_yup=True, export_skins=True, export_materials="NONE")


main()
