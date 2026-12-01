# The gold cup the winner holds up on games/track's podium, built on the
# robot's rig and bound whole to its right hand, so the "trophy" clip
# (tools/make_podium_clips.py) lifts it and pumps it.
#
#   flatpak run org.blender.Blender --background --python "$PWD/tools/make_robot_trophy.py"
#
# Imports mods/robot/robot.gltf with its clips, takes the hand where the
# trophy clip holds it high (frame 0), builds the cup upright on that hand in
# that pose and moves it back to where the hand is at rest -- so at rest it
# hangs upside down below the hand, and lifted it stands. Exports
# mods/robot/robot_trophy.gltf, worn by a podium's winner (track_game,
# core.ecs.wear); shapes and export are tools/make_robot_extras.py's.
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_robot_extras as e  # noqa: E402

P = e.P
GOLD, DARK = "Extra_Gold", "tint_2"


def cup(h):
    """The cup with its foot on the hand at h (world, posed), Z up."""
    x, y, z = h
    z += 0.0   # the foot on the fist
    return [
        P("box", "hand_R", DARK, (x, y, z + 0.03), (0.15, 0.15, 0.06)),
        P("cyl", "hand_R", GOLD, (x, y, z + 0.11), (0.03, 0.03, 0.1)),
        P("ball", "hand_R", GOLD, (x, y, z + 0.17), (0.05, 0.05, 0.04)),
        P("cone", "hand_R", GOLD, (x, y, z + 0.29), r1=0.06, r2=0.15, d=0.22),
        P("torus", "hand_R", GOLD, (x, y, z + 0.40), R=0.15, t=0.08),
        P("torus", "hand_R", GOLD, (x + 0.16, y, z + 0.29), (1, 1, 1), (90, 0, 0), R=0.06, t=0.2, arc=(-100, 100)),
        P("torus", "hand_R", GOLD, (x - 0.16, y, z + 0.29), (1, 1, 1), (90, 0, 0), R=0.06, t=0.2, arc=(80, 280)),
    ]


def main():
    bpy.ops.wm.read_homefile(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(e.ROOT, "mods", "robot", "robot.gltf"))
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for k, (rgb, metal, rough) in e.MATS.items():
        e.material(k, rgb, metal, rough)

    # The hand held high, and how a point there goes back to the hand at rest.
    rig.animation_data_create()
    rig.animation_data.action = bpy.data.actions[next(a.name for a in bpy.data.actions if a.name.startswith("trophy"))]
    bpy.context.scene.frame_set(0)
    bpy.context.view_layer.update()
    posed = rig.matrix_world @ rig.pose.bones["hand_R"].matrix
    rest = rig.matrix_world @ rig.data.bones["hand_R"].matrix_local
    back = rest @ posed.inverted()
    # the fist is round the bone's tail, past the wrist at its head
    hand = rig.matrix_world @ rig.pose.bones["hand_R"].tail
    print("hand_R held at", tuple(round(v, 3) for v in hand), "wrist", tuple(round(v, 3) for v in posed.translation))

    e.EXTRAS = {"trophy": cup(tuple(hand))}
    ob = e.build(rig, "trophy")
    for v in ob.data.vertices:   # 1.4 times the size it was drawn, seen from the road
        v.co = back @ (hand + (Vector(v.co) - hand) * 1.4)
    rig.animation_data.action = None
    rig.data.pose_position = "REST"
    for x in bpy.data.objects:
        x.select_set(False)
    ob.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(e.OUT, "robot_trophy.gltf"), export_format="GLTF_SEPARATE",
        use_selection=True, export_animations=False, export_skins=True,
        export_apply=True, export_yup=True)


main()
