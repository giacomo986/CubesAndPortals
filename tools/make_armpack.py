# Builds the arm pack -- a metal backpack with two jointed arms rising from
# its top, over the shoulders, each with a claw that holds one tool more -- on
# the robot's own rig, animates it, and exports it.
#
#   flatpak run org.blender.Blender --background --python "$PWD/tools/make_armpack.py"
#
# In cubes of 2 cm, as tools/make_wear_cubes.py makes what else is worn, the
# arms' cubes squared to the arm. Imports mods/robot/robot.gltf so the bones are
# the ones the game poses, adds the pack's own (pack_*, the robot has none of
# them, so in the game they follow "chest"), builds each part bound whole to one
# bone, and exports mods/armpack/armpack.gltf, and armpack_<species>.gltf
# against each species' back (fitted_piece, src/client/main.cpp), with its clips:
#
#   armpack_idle      48 frames, a loop: the arms breathe, the claws flex
#   armpack_swing_L   14 frames: the left arm strikes forward with its tool
#   armpack_swing_R   14 frames: the right one
#   armpack_work      28 frames: both, in turn
#   armpack_unfold    18 frames: from folded flat on the pack to ready
#   armpack_fold      18 frames: back down
#
# And mods/armpack/armpack_arms.gltf, the arms as the wearer sees them: the
# same arms on robot_arms.gltf's rig (the eye at the origin, looking down +Y
# in Blender), reaching from behind the head to the top corners of the view,
# with the same clips but the fold. The client draws it with the first-person
# arms (draw_arms) and moves their tool_* parts into its claws.
#
# pack_tool_L / pack_tool_R are where each claw holds its tool: the tool is
# drawn there the way a held one is drawn at the hand, as the robot holds it
# at rest. Leaves the work in assets/blender/armpack.blend and armpack_arms.blend, with a pick and a
# sword taken from the robot's own tools in the claws (not exported), and
# stills of each clip in /tmp/armpack_*.png. Shapes are in world space at
# rest, metres, Z up and the robot facing +Y.
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import species_cubes as cubes   # noqa: E402
from make_wear_cubes import against, bodies, straps, tones   # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "mods", "armpack")

# Body, arms and lights are its three colours (tint_1..3), as the backpack's.
TINTS = {**tones("tint_1", (0.55, 0.58, 0.62)), **tones("tint_2", (0.12, 0.13, 0.16)),
         **tones("tint_3", (1.00, 0.55, 0.05)), **tones("Pack_Joint", (0.30, 0.31, 0.33))}

# Which model is being made: "body", worn on the robot, or "eye", seen by
# the wearer (set by make()).
VIEW = "body"
BACK = 0.0    # how much further back than the robot's the wearer's back is, metres
ROOT_BONE = {"body": "chest", "eye": "fp_root"}


# Where each arm is at rest, side s = -1 (left, -X) or 1 (right).
def joints(s):
    if VIEW == "eye":   # from behind the head to the top corners of the view
        return dict(base=Vector((s * 0.14, -0.30, -0.26)), shoulder=Vector((s * 0.14, -0.30, -0.20)),
                    elbow=Vector((s * 0.32, -0.08, 0.14)), wrist=Vector((s * 0.35, 0.46, 0.11)),
                    palm=Vector((s * 0.35, 0.52, 0.11)), grip=Vector((s * 0.35, 0.60, 0.11)))
    at = dict(base=(0.12, -0.25, 1.36), shoulder=(0.12, -0.25, 1.42), elbow=(0.26, -0.34, 1.66),
              wrist=(0.38, -0.15, 1.71), palm=(0.39, -0.09, 1.71), grip=(0.39, -0.01, 1.71))
    return {k: Vector((s * x, y - BACK, z)) for k, (x, y, z) in at.items()}


def bones():
    out = []
    for side, s in (("L", -1), ("R", 1)):
        j = joints(s)
        up = Vector((0, 0, 0.05))
        out += [
            (f"pack_base_{side}", ROOT_BONE[VIEW], j["base"], j["shoulder"]),
            (f"pack_upper_{side}", f"pack_base_{side}", j["shoulder"], j["elbow"]),
            (f"pack_fore_{side}", f"pack_upper_{side}", j["elbow"], j["wrist"]),
            (f"pack_hand_{side}", f"pack_fore_{side}", j["wrist"], j["palm"]),
            (f"pack_finger_{side}_a", f"pack_hand_{side}", j["palm"] + Vector((0, 0, 0.036)),
             j["palm"] + Vector((0, 0.10, 0.03))),
            (f"pack_finger_{side}_b", f"pack_hand_{side}", j["palm"] - Vector((0, 0, 0.036)),
             j["palm"] + Vector((0, 0.10, -0.03))),
            (f"pack_tool_{side}", f"pack_hand_{side}", j["grip"], j["grip"] + up),
        ]
    return out


def along(a, b):
    """Where a limb's cubes are: their z from a to b."""
    return Matrix.Translation(a) @ Vector((0, 0, 1)).rotation_difference((b - a).normalized()).to_matrix().to_4x4()


def parts(body):
    """The pack's cubes by bone, and where each bone's are."""
    f, at = cubes.Figure(), {}
    if VIEW == "body":
        straps(f, body, "tint_2")
        j = against(f, body, "tint_2", (-8, 8), (48, 65))
        f.tube("chest", cubes.mottled("tint_1", 0.25), (46, 66), (0, j - 4.5, 9, 4.5), power=6)
        f.paint("chest", "tint_2", lambda i, y, k: y < j and k in (46, 47, 63, 64, 65))       # its foot and its lid
        f.paint("chest", "tint_2_light", lambda i, y, k: y < j and k == 63)
        f.on_front("chest", "tint_2", *((i, k) for i in range(-5, 5) for k in (50, 52, 54)), back=True)    # vents
        f.box("chest", "tint_2", (-3, 3), (j - 10, j - 9), (57, 61))                         # a lamp in its frame
        f.box("chest", "tint_3", (-2, 2), (j - 11, j - 9), (58, 60))
        f.on_front("chest", "Pack_Joint_light", *((cubes.both(7)[n], k) for n in (0, 1) for k in (49, 61)), back=True)
    for s in (-1, 1):
        side, q = "L" if s < 0 else "R", joints(s)
        base, upper, fore, hand = (f"pack_{b}_{side}" for b in ("base", "upper", "fore", "hand"))
        # The turret the arm stands on.
        at[base] = Matrix.Translation(q["base"])
        f.tube(base, "tint_2", (-1, 2), (0, 0, 3.6, 3.6))
        f.tube(base, "tint_3", (1, 2), (0, 0, 3.6, 3.6))
        # The upper arm with a piston beside it, and the forearm.
        for bone, a, b, ball in ((upper, "shoulder", "elbow", 2.7), (fore, "elbow", "wrist", 2.5)):
            at[bone] = along(q[a], q[b])
            n = round((q[b] - q[a]).length / cubes.CUBE)
            f.box(bone, "tint_1", (-2, 2), (-2, 2), (1, n))
            f.paint(bone, "tint_1_dark", lambda i, y, k: (i in (-2, 1)) == (y in (-2, 1)))
            mid = round(n * 0.55)
            f.box(bone, "tint_3", (-3, 3), (-2, 2), (mid, mid + 2))
            f.box(bone, "tint_3", (-2, 2), (-3, 3), (mid, mid + 2))
            f.ball(bone, "Pack_Joint", (0, 0, 0), (ball, ball, ball))
            if bone == upper:
                f.box(bone, "Pack_Joint_light", (-1, 1), (2, 3), (2, n - 2))
                f.box(bone, "tint_2", (-1, 1), (2, 4), (2, 6))
        # The claw: the wrist, a palm and two fingers, each with a hooked tip.
        at[hand] = Matrix.Translation(q["wrist"])
        f.ball(hand, "Pack_Joint", (0, 0, 0), (2.3, 2.3, 2.3))
        f.box(hand, "tint_2", (-2, 2), (1, 4), (-3, 3))
        f.box(hand, "tint_2_light", (-2, 2), (3, 4), (-1, 1))
        for name, z in (("a", 1), ("b", -1)):
            finger = f"pack_finger_{side}_{name}"
            at[finger] = (Matrix.Translation(q["palm"] + Vector((0, 0.012, z * 0.036)))
                          @ Matrix.Rotation(math.radians(z * 12), 4, "X"))
            low = (0, 1) if z > 0 else (-1, 0)
            f.box(finger, "tint_2", (-1, 1), (0, 4), low)
            f.box(finger, "tint_3", (-1, 1), (4, 6), (-1, 1))
    return f, at


def build(rig, body):
    figure, at = parts(body)
    ob = cubes.mesh(rig, "Armpack_Mesh", figure, TINTS)
    names = {g.index: g.name for g in ob.vertex_groups}
    for v in ob.data.vertices:
        place = at.get(names[v.groups[0].group])
        if place:
            v.co = place @ v.co
    return ob


def add_bones(rig):
    to_rig = rig.matrix_world.inverted()
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, parent, head, tail in bones():
        b = rig.data.edit_bones.new(name)
        b.head = to_rig @ head
        b.tail = to_rig @ tail
        b.roll = 0
        b.parent = rig.data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")


def tools_in_claws(robot, rig):
    """The robot's own pick and sword, as the claws would hold them: their
    vertices moved from the hand to each grip, turned with nothing."""
    out = []
    for side, tool in (("R", "tool_pick"), ("L", "tool_sword")):
        g = robot.vertex_groups[tool].index
        keep = {v.index for v in robot.data.vertices if any(e.group == g and e.weight > 0.5 for e in v.groups)}
        bm = bmesh.new()
        bm.from_mesh(robot.data)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index not in keep], context="VERTS")
        # In the rig's own space, which is scaled: the mesh's vertices are.
        grip = rig.matrix_world.inverted() @ joints(-1 if side == "L" else 1)["grip"]
        shift = grip - rig.data.bones[tool].head_local
        for v in bm.verts:
            v.co += shift
        me = bpy.data.meshes.new(f"Preview_{tool}")
        bm.to_mesh(me)
        bm.free()
        for m in robot.data.materials:
            me.materials.append(m)
        ob = bpy.data.objects.new(f"Preview_{tool}", me)
        bpy.context.scene.collection.objects.link(ob)
        ob.parent = rig
        ob.parent_type = "BONE"
        ob.parent_bone = f"pack_tool_{side}"
        # A bone parent is at the bone's tail: back to where it was made.
        tail = rig.data.bones[f"pack_tool_{side}"].matrix_local.copy()
        tail.translation = rig.data.bones[f"pack_tool_{side}"].tail_local
        ob.matrix_parent_inverse = tail.inverted()
        out.append(ob)
    # The robot's hand empty, for the pictures: it has every tool at once.
    bm = bmesh.new()
    bm.from_mesh(robot.data)
    dl = bm.verts.layers.deform.verify()
    tools = {robot.vertex_groups[t].index for t in ("tool_pick", "tool_sword", "tool_axe", "tool_shovel")}
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if any(g in tools and w > 0.5 for g, w in v[dl].items())],
                     context="VERTS")
    bm.to_mesh(robot.data)
    bm.free()
    return out


# Each key: frame, then per bone a list of (world axis at rest, degrees) turns.
def turn(rig, bone, spins):
    rest = rig.data.bones[bone].matrix_local.to_quaternion()
    q = Quaternion()
    for axis, deg in spins:
        q = Quaternion(Vector(axis), math.radians(deg)) @ q
    return rest.inverted() @ q @ rest


def clip(rig, name, length, keys, loop=False):
    act = bpy.data.actions.new(name)
    rig.animation_data_create()
    rig.animation_data.action = act
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
    for frame, pose in keys:
        for bone, spins in pose.items():
            pb = rig.pose.bones[bone]
            pb.rotation_quaternion = turn(rig, bone, spins)
            pb.keyframe_insert("rotation_quaternion", frame=frame)
    if loop:   # the last frame is the first again
        for bone, spins in keys[0][1].items():
            pb = rig.pose.bones[bone]
            pb.rotation_quaternion = turn(rig, bone, spins)
            pb.keyframe_insert("rotation_quaternion", frame=length)
    act.use_fake_user = True
    act.frame_range = (keys[0][0], length)
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, int(keys[0][0]), act)
    track.mute = True
    rig.animation_data.action = None
    return act


X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)


def arm(side, upper=0.0, out=0.0, fore=0.0, hand=0.0, grip=0.0):
    """A pose of one arm: upper and fore forward (+) or back, the upper out
    from the head (+), the hand pitched, the claw closed (+) or open."""
    s = -1 if side == "L" else 1
    return {
        f"pack_upper_{side}": [(X, upper), (Y, s * out)],
        f"pack_fore_{side}": [(X, fore)],
        f"pack_hand_{side}": [(X, hand)],
        f"pack_finger_{side}_a": [(X, -grip)],
        f"pack_finger_{side}_b": [(X, grip)],
    }


def both(**kw):
    return {**arm("L", **kw), **arm("R", **kw)}


STRIKES = {
    "body": (dict(upper=25, out=8, fore=45, hand=20, grip=14), dict(upper=-35, out=-4, fore=-50, hand=-25, grip=14)),
    "eye": (dict(upper=14, out=6, fore=25, hand=15, grip=14), dict(upper=-12, out=-4, fore=-38, hand=-30, grip=14)),
}

# Down the back of the pack, the claws by the vents and the tools along the legs.
FOLDED = dict(upper=-175, out=8, fore=-10, hand=85, grip=20)


def animate(rig):
    acts = []
    # Idle: the arms breathe out of step, the claws flex.
    keys = []
    for i, f in enumerate((1, 13, 25, 37)):
        a = math.sin(i * math.pi / 2)
        b = math.cos(i * math.pi / 2)
        keys.append((f, {**arm("L", upper=3 * a, out=3 * b, fore=-5 * a, hand=4 * b, grip=6 + 6 * a),
                         **arm("R", upper=-3 * a, out=-3 * b, fore=5 * a, hand=-4 * b, grip=6 - 6 * a)}))
    acts.append(clip(rig, "armpack_idle", 49, keys, loop=True))
    # A strike: raise and cock, then down and forward hard, then back. +X
    # turns a bone's tip from +Y towards +Z: on the body the upper arm points
    # up and back, so forward is negative; in the eye's model it points
    # forward, and down is negative there too.
    cock, hit = STRIKES[VIEW]

    def strike(side, at):
        return [(at, arm(side, grip=6)), (at + 4, arm(side, **cock)), (at + 7, arm(side, **hit)),
                (at + 13, arm(side, grip=6))]

    for side in ("L", "R"):
        acts.append(clip(rig, f"armpack_swing_{side}", 14, strike(side, 1)))
    acts.append(clip(rig, "armpack_work", 28, strike("L", 1) + strike("R", 15)))
    if VIEW == "eye":
        return acts
    acts.append(clip(rig, "armpack_unfold", 18, [
        (1, both(**FOLDED)),
        (8, both(upper=-60, out=15, fore=-80, hand=10, grip=-15)),
        (14, both(upper=8, out=-3, fore=10, hand=-6, grip=-20)),
        (18, both(grip=6)),
    ]))
    acts.append(clip(rig, "armpack_fold", 18, [
        (1, both(grip=6)),
        (6, both(upper=-40, out=12, fore=-60, hand=10, grip=-10)),
        (18, both(**FOLDED)),
    ]))
    return acts


def stills(rig, acts):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.light = "STUDIO"
    scene.render.resolution_x, scene.render.resolution_y = 640, 640
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    target = Vector((0, -0.1, 1.25))
    views = (("back", (1.3, -2.0, 1.9)), ("side", (2.6, 0.1, 1.5)))
    if VIEW == "eye":   # the wearer's own view, 16:9 and 70 degrees high
        scene.render.resolution_x, scene.render.resolution_y = 960, 540
        cam.data.sensor_fit = "VERTICAL"
        cam.data.angle = math.radians(70)
        cam.data.clip_start = 0.01
        views = (("eye", None),)
    for view, eye in views:
        if eye is None:
            cam.location = (0, 0, 0)
            cam.rotation_euler = (math.radians(90), 0, 0)
        else:
            cam.location = eye
            cam.rotation_euler = (target - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
        for act in acts:
            rig.animation_data.action = act
            start, end = (int(x) for x in act.frame_range)
            for k, f in enumerate((start, (start + end) // 2, end)):
                scene.frame_set(f)
                scene.render.filepath = f"/tmp/armpack_{view}_{act.name}_{k}.png"
                bpy.ops.render.render(write_still=True)
    rig.animation_data.action = None
    scene.frame_set(1)


def make(view, species="", body=None, folder=OUT):
    global VIEW, BACK
    VIEW = view
    BACK = 0.0 if body is None else -0.14 - cubes.CUBE * against(cubes.Figure(), body, "", (-8, 8), (48, 65))
    src, mesh, out = {"body": ("robot.gltf", "Robot_Mesh", "armpack"),
                      "eye": ("robot_arms.gltf", "FP_Mesh", "armpack_arms")}[view]
    out += "_" + species if species else ""
    bpy.ops.wm.read_homefile(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "mods", "robot", src))
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    robot = bpy.data.objects[mesh]
    for a in list(bpy.data.actions):   # the robot's clips are the robot's
        bpy.data.actions.remove(a)
    if rig.animation_data:
        for t in list(rig.animation_data.nla_tracks):
            rig.animation_data.nla_tracks.remove(t)
    add_bones(rig)
    pack = build(rig, body)
    preview = tools_in_claws(robot, rig)
    acts = animate(rig)

    for x in bpy.data.objects:
        x.select_set(False)
    pack.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = pack
    os.makedirs(folder, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(folder, out + ".gltf"), export_format="GLTF_SEPARATE",
        use_selection=True, export_animations=True, export_animation_mode="ACTIONS",
        export_skins=True, export_apply=True, export_yup=True)

    if species:
        return
    if "--no-stills" not in sys.argv:
        stills(rig, acts)
    for ob in preview:
        ob.hide_render = False
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "blender", f"{out}.blend"))


if __name__ == "__main__":
    wearers = dict(bodies())     # read before: it empties the scene
    make("eye")
    for who, shape in wearers.items():
        make("body", who, shape)
