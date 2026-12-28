# The robot aboard the Morsalto, for the last battle of the Secca (games/soglia,
# secca_schermo.luau), where whoever is aboard is drawn as themselves:
#
#   timone      2 s round: the hands on the wheel's rim, a little to and fro
#   timone_sx   1.2 s round: hand over hand to the left; timone_dx to the right
#   cima        1.6 s round: a rope hauled in, the weight on the back leg
#   vedetta     3 s round: a hand over the eyes, looking from side to side
#
#   flatpak run org.blender.Blender --background --python "$PWD/tools/make_ciurma_clips.py"
#   python3 tools/gltf_add_clips.py --slim mods/robot/robot.gltf ~/kart_assets/ciurma_body.gltf \
#       timone timone_sx timone_dx cima vedetta
#
# The IK and the baking are tools/make_cart_clips.py's. Blender world, nodes,
# the robot facing +Y, its feet (the origin) on the ground.
import importlib.util
import math
import os
import sys

import bpy

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("make_cart_clips", os.path.join(HERE, "make_cart_clips.py"))
cc = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(cc)

A = cc.ANKLE
STAND = 0.68
WHEEL = (0.0, 0.44, 1.30)       # its hub, before whoever steers
RIM = 0.40
TAU = 2 * math.pi


def rim(a):
    """On the rim, a from the top, clockwise as whoever steers sees it."""
    return (WHEEL[0] + RIM * math.sin(a), WHEEL[1], WHEEL[2] + RIM * math.cos(a))


def base(**more):
    p = {"hips": (0.0, 0.0, STAND), "lean": 0.08, "roll": 0.0,
         "wrist_R": rim(1.2), "wrist_L": rim(-1.2),
         "ankle_R": (0.17, 0.05, A), "ankle_L": (-0.17, -0.08, A)}
    p.update(more)
    return p


def timone(s):
    w = TAU * s / 2.0
    a = 0.16 * math.sin(w)
    return base(hips=(0.02 * math.sin(w), 0.0, STAND + 0.01 * math.cos(2 * w)), roll=0.03 * math.sin(w),
                wrist_R=rim(1.2 + a), wrist_L=rim(-1.2 + a))


def turning(way):
    """Each hand pulls the rim over by that way, lets go, and comes back for more."""
    def hand(s, home, off):
        u = (s / 1.2 + off) % 1.0
        if u < 0.6:
            return rim(home + way * (-0.55 + 1.1 * cc.smooth(u / 0.6)))
        k = cc.smooth((u - 0.6) / 0.4)
        x, y, z = rim(home + way * (0.55 - 1.1 * k))
        return (x, y - 0.14 * math.sin(math.pi * k), z + 0.05 * math.sin(math.pi * k))

    def clip(s):
        w = TAU * s / 1.2
        return base(hips=(way * 0.07, -0.02, STAND - 0.03 + 0.015 * math.sin(2 * w)), roll=way * 0.16, lean=0.12,
                    wrist_R=hand(s, 1.0, 0.0), wrist_L=hand(s, -1.0, 0.5),
                    ankle_R=(0.24, 0.05, A), ankle_L=(-0.24, -0.08, A))
    return clip


def cima(s):
    # Reached for and hauled, a hand and then the other.
    u = s / 0.8
    k = 0.5 + 0.5 * math.cos(TAU * u / 2)
    pull = 0.5 - 0.5 * math.cos(TAU * u)
    near, far = (0.10, 0.16, 0.86), (0.05, 0.52, 1.12)
    def between(q, side):
        return (side * (near[0] + (far[0] - near[0]) * q), near[1] + (far[1] - near[1]) * q, near[2] + (far[2] - near[2]) * q)
    return {"hips": (0.0, -0.06 - 0.12 * pull, STAND - 0.05 - 0.05 * pull), "lean": 0.10 - 0.30 * pull, "roll": 0.0,
            "wrist_R": between(k, 1), "wrist_L": between(1 - k, -1),
            "ankle_R": (0.16, 0.22, A), "ankle_L": (-0.18, -0.26, A)}


def vedetta(s):
    w = TAU * s / 3.0
    return {"hips": (0.03 * math.sin(w), 0.0, STAND + 0.02), "lean": 0.10, "roll": 0.05 * math.sin(w),
            "wrist_R": (0.20 + 0.03 * math.sin(w), 0.27, 1.40), "wrist_L": (-0.34, 0.02, STAND + 0.02),
            "ankle_R": (0.15, 0.10, A), "ankle_L": (-0.17, -0.06, A)}


def main():
    rg, targets = cc.rig_up()
    for name, fn, secs in (("timone", timone, 2.0), ("timone_sx", turning(-1), 1.2), ("timone_dx", turning(1), 1.2),
                           ("cima", cima, 1.6), ("vedetta", vedetta, 3.0)):
        cc.bake(rg, targets, name, fn, secs)
    for chain in targets:
        for c in list(rg.pose.bones[chain].constraints):
            rg.pose.bones[chain].constraints.remove(c)
    bpy.context.scene.render.fps = cc.FPS
    for tr in rg.animation_data.nla_tracks:
        tr.mute = False
    os.makedirs(cc.OUT, exist_ok=True)
    for o in bpy.context.scene.objects:
        o.select_set(o.type in ("ARMATURE", "MESH"))
    bpy.ops.export_scene.gltf(filepath=os.path.join(cc.OUT, "ciurma_body.gltf"), export_format="GLTF_SEPARATE",
                              use_selection=True, export_animations=True, export_animation_mode="NLA_TRACKS",
                              export_yup=True, export_skins=True, export_materials="NONE")


main()
