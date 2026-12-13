# Builds the people a player may be besides the robot -- a man, a woman, a
# mole-man and a frog-man (their shapes: species_cubes.py) -- on the robot's own rig, with the robot's clips, and the
# styles each one may pick.
#
#   flatpak run org.blender.Blender --background --python "$PWD/tools/make_species.py"
#
# Each one is the robot with its body taken off and a new one put on the same
# bones: mods/robot/robot.gltf is imported, every face not bound to a tool_*
# bone deleted (the tools stay, so a held pick still shows), the species' cubes
# added, each bound whole to one bone, and the lot exported without clips as
# mods/robot/robot_<species>.gltf: the client plays the robot's on it.
# The same cubes on the arm bones, moved onto robot_arms.gltf's rig, are
# robot_<species>_arms.gltf, the arms seen in first person; and each style
# (hair, a miner's lamp, a crown...) is robot_<species>_<style>.gltf, drawn
# worn like an extra. The client picks them by name off the player's livery
# (net::kLiverySpeciesShift, kLiveryStyleShift).
#
# 1.8 tall like the robot, the eye at 1.5, so the camera, reach and the
# robot's extras sit where they did. The materials tint_1..3 are each one's
# primary, secondary and accent, dyed by the player; their colours here are
# what an undyed one looks like. Z up, facing +Y, metres, at rest.
import json
import os
import struct
import sys

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gltf_add_clips   # noqa: E402
import species_cubes as cubes   # noqa: E402
from make_robot_extras import material, shape   # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "mods", "robot")

# The arm bones in robot_arms.gltf are the body's moved by this (the eye at the
# origin): upper_arm_L's head is (-0.265, 0, 1.234) on the body and
# (-0.265, -0.159, -0.398) there.
TO_ARMS = Vector((0.0, -0.159, -1.632))
ARM_BONES = {"upper_arm_L", "forearm_L", "hand_L", "upper_arm_R", "forearm_R", "hand_R"}

# Colour, metallic, roughness; and a glow, for a lamp.
FIXED = {
    "Skin": ((0.87, 0.62, 0.48), 0.0, 0.6),
    "Hair": ((0.24, 0.14, 0.07), 0.0, 0.8),
    "Lip": ((0.62, 0.30, 0.28), 0.0, 0.6),
    "Eye_White": ((0.95, 0.95, 0.93), 0.0, 0.3),
    "Eye_Dark": ((0.03, 0.03, 0.04), 0.0, 0.2),
    "Eye_Gold": ((0.95, 0.75, 0.15), 0.0, 0.25),
    "Sole": ((0.12, 0.10, 0.09), 0.0, 0.9),
    "Metal": ((0.75, 0.75, 0.78), 1.0, 0.35),
    "Gold": ((1.00, 0.76, 0.20), 1.0, 0.3),
    "Fur": ((0.22, 0.19, 0.18), 0.0, 0.95),
    "Pink": ((0.93, 0.56, 0.60), 0.0, 0.6),
    "Claw": ((0.93, 0.88, 0.74), 0.0, 0.4),
    "Mouth": ((0.45, 0.10, 0.14), 0.0, 0.6),
    "Spot": ((0.10, 0.28, 0.08), 0.0, 0.6),
    "Helmet": ((0.95, 0.72, 0.08), 0.0, 0.4),
    "Glass": ((0.35, 0.65, 0.80), 0.3, 0.1),
    "Leaf": ((0.20, 0.55, 0.20), 0.0, 0.7),
    "Petal": ((0.98, 0.70, 0.85), 0.0, 0.6),
    "Lamp": ((1.00, 0.95, 0.70), 0.0, 0.2, 4.0),
}


# Who they are, in cubes: tools/species_cubes.py.
MOLE_TINTS = {"tint_1": (0.25, 0.38, 0.62), "tint_2": (0.80, 0.68, 0.45), "tint_3": (0.78, 0.18, 0.12)}   # make_mole_meshy.py's

def materials(tints):
    for k, (rgb, metal, rough, *glow) in FIXED.items():
        m = material(k, rgb, metal, rough)
        if glow:
            p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            p.inputs["Emission Color"].default_value = (*rgb, 1)
            p.inputs["Emission Strength"].default_value = glow[0]
    for k, rgb in tints.items():
        material(k, rgb, 0.0, 0.6)


def blurred(me, weights, passes=8):
    """Each vertex's bone weights averaged with its neighbours', `passes` times;
    then its four strongest, adding up to 1."""
    near = [[] for _ in me.vertices]
    for e in me.edges:
        a, b = e.vertices
        near[a].append(b)
        near[b].append(a)
    for _ in range(passes):
        new = []
        for i, w in enumerate(weights):
            mix = {k: 0.5 * x for k, x in w.items()}
            for j in near[i]:
                for k, x in weights[j].items():
                    mix[k] = mix.get(k, 0.0) + 0.5 * x / len(near[i])
            new.append(mix)
        weights = new
    out = []
    for w in weights:
        top = sorted(w.items(), key=lambda kv: -kv[1])[:4]
        total = sum(x for _, x in top)
        out.append({k: x / total for k, x in top if x / total > 0.01})
    return out


def build(rig, name, parts, offset=Vector()):
    """The parts as one mesh bound to `rig`, moved by `offset` (world)."""
    me = bpy.data.meshes.new(name)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    for b in rig.data.bones:
        ob.vertex_groups.new(name=b.name)
    groups = {g.name: g.index for g in ob.vertex_groups}
    used = []
    bm = bmesh.new()
    dl = bm.verts.layers.deform.verify()
    for part in parts:
        verts = shape(bm, part)
        if part["m"] not in used:
            used.append(part["m"])
        for v in verts:
            v.co = v.co + offset
            v[dl][groups[part["bone"]]] = 1.0
        for f in {f for v in verts for f in v.link_faces}:
            f.material_index = used.index(part["m"])
            f.smooth = part["k"] in ("dome", "ball", "torus", "cyl", "cone") and part.get("seg", 24) > 4
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    for m in used:
        me.materials.append(bpy.data.materials[m])
    bev = ob.modifiers.new("bevel", "BEVEL")
    bev.width, bev.segments, bev.limit_method = 0.006, 2, "ANGLE"
    ob.parent = rig
    ob.matrix_parent_inverse = rig.matrix_world.inverted()
    ob.modifiers.new("rig", "ARMATURE").object = rig
    return ob


def fresh(path):
    """An empty scene with that file in it: its rig and its mesh."""
    bpy.ops.wm.read_homefile(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    rig.data.pose_position = "REST"
    for x in [o for o in bpy.data.objects if o.parent is None and o is not rig]:
        bpy.data.objects.remove(x)   # an add-on's start-up object
    mesh = next(o for o in bpy.data.objects if o.type == "MESH")
    return rig, mesh


def keep_tools(mesh):
    """Every face of `mesh` not bound to a tool_* bone, gone."""
    names = {g.index: g.name for g in mesh.vertex_groups}
    me = mesh.data
    bm = bmesh.new()
    bm.from_mesh(me)
    dl = bm.verts.layers.deform.verify()

    def tool(v):
        w = v[dl]
        return bool(w) and names[max(w.items(), key=lambda kv: kv[1])[0]].startswith("tool_")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not tool(v)], context="VERTS")
    bm.to_mesh(me)
    bm.free()


def small_weights(path):
    """The weights of a file whose every corner has one bone, in bytes and not
    floats: a quarter of it saved."""
    with open(path) as f:
        doc = json.load(f)
    binary = path[:-5] + ".bin"
    with open(binary, "rb") as f:
        raw = f.read()
    accessors, views = doc["accessors"], doc["bufferViews"]
    weights = {p["attributes"]["WEIGHTS_0"] for m in doc["meshes"] for p in m["primitives"] if "WEIGHTS_0" in p["attributes"]}
    weights = {accessors[n]["bufferView"]: accessors[n] for n in weights if accessors[n]["componentType"] == 5126}
    if not weights or len(doc["buffers"]) != 1 or sum(a.get("bufferView") in weights for a in accessors) != len(weights):
        return
    out = b""
    for n, view in enumerate(views):
        data = raw[view.get("byteOffset", 0):][:view["byteLength"]]
        if n in weights:
            floats = struct.unpack(f"<{len(data) // 4}f", data)
            if any(w not in (0.0, 1.0) for w in floats):
                return
            data = bytes(int(w) * 255 for w in floats)
            weights[n].update(componentType=5121, normalized=True)
        out += b"\0" * (-len(out) % 4)
        view["byteOffset"], view["byteLength"] = len(out), len(data)
        out += data
    doc["buffers"][0]["byteLength"] = len(out)
    with open(binary, "wb") as f:
        f.write(out)
    with open(path, "w") as f:
        json.dump(doc, f, separators=(",", ":"))


def export(rig, objects, path, clips=None):
    """The objects and the rig written to `path`; with the clips of the file
    `clips`, copied as they are (tools/gltf_add_clips.py). Blender is not let
    write them again: it keys every bone in every clip, and a clip that keys
    only the arms, played over the walk, would stop the legs."""
    for x in bpy.data.objects:
        x.select_set(False)
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    if len(objects) > 1:   # one mesh, as the robot is
        bpy.ops.object.join()
    rig.select_set(True)
    rig.data.pose_position = "POSE"
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLTF_SEPARATE", use_selection=True,
        export_animations=False, export_skins=True, export_apply=True, export_yup=True)
    if clips:
        with open(clips) as f:
            src = json.load(f)
        sys.argv = ["gltf_add_clips", path, clips] + [a["name"] for a in src["animations"]]
        gltf_add_clips.main()
        # A bone's turn at rest with the sign the clips' keys have (q and -q
        # are one turn, but a blend from one to the other goes the long way).
        rest = {n.get("name"): n["rotation"] for n in src["nodes"] if "rotation" in n}
        with open(path) as f:
            doc = json.load(f)
        for n in doc["nodes"]:
            r = rest.get(n.get("name"))
            if r and "rotation" in n and sum(a * b for a, b in zip(r, n["rotation"])) < 0:
                n["rotation"] = [-x for x in n["rotation"]]
        with open(path, "w") as f:
            json.dump(doc, f, separators=(",", ":"))
    small_weights(path)
    # A server refuses a file over a megabyte (kMaxMediaBytes, media_limits.h),
    # and a player who picked this would be a robot with nothing said why.
    for f in (path, path[:-5] + ".bin"):
        assert os.path.getsize(f) < 1024 * 1024 - 4096, f"{f}: over the 1 MB a server serves"


def cubed(species):
    """The mole-man or the frog-man: the body, the arms, the styles. No clips
    in the body's file: the client plays the player model's on it
    (borrow_clips, src/client/main.cpp), and they alone are two thirds of the
    megabyte a file may be."""
    name = f"robot_{species}"
    body, tints, styles, _ = cubes.SPECIES[species]
    figure = body()
    rig, mesh = fresh(os.path.join(OUT, "robot.gltf"))
    keep_tools(mesh)
    mesh.name = name + "_tools"
    export(rig, [cubes.mesh(rig, name, figure, tints), mesh], os.path.join(OUT, name + ".gltf"))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "..", "..", "assets", "blender", f"{name}.blend"))

    rig, mesh = fresh(os.path.join(OUT, "robot_arms.gltf"))
    keep_tools(mesh)
    arms = cubes.mesh(rig, name + "_arms", figure, tints, offset=TO_ARMS, bones=ARM_BONES)
    export(rig, [arms, mesh], os.path.join(OUT, name + "_arms.gltf"), os.path.join(OUT, "robot_arms.gltf"))

    for style, make in styles.items():
        rig, mesh = fresh(os.path.join(OUT, "robot.gltf"))
        bpy.data.objects.remove(mesh)
        export(rig, [cubes.mesh(rig, f"{name}_{style}", make(), tints)], os.path.join(OUT, f"{name}_{style}.gltf"))


def main():
    only = os.environ.get("ONLY", "").split()   # ONLY="mole frog": those alone
    for species in cubes.SPECIES:
        if not only or species in only:
            cubed(species)

if __name__ == "__main__":
    main()
