# What goes with l'Ospite, the thing from between the worlds that waits in the
# engineer's laboratory (games/lab, the end of the game). l'Ospite itself -- its
# body in cubes, its bones and its clips -- is no longer made here but by
#
#   tools/creature_cubes.py ospite       (tools/creatures_beasts.py, tools/ospite_clips.py)
#
# with no Blender, and so is the orb it throws (ospite_orb); this makes the rest:
#
#   flatpak run org.blender.Blender --background --python tools/make_ospite.py
#
#   ospite_shield  a cage of six rings of glowing rods round it (phase one)
#   lab_shotgun.png, lab_pistol.png, lab_chaingun.png (games/lab/textures)
#                  the base's guns as icons
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_fps_models as d  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "games", "lab", "mods", "lab_core")


def shield(p):
    c = 2.0
    for k in range(6):
        z = c - 1.3 + k * 0.52
        r = 1.45 * math.sqrt(max(0.15, 1 - ((z - c) / 1.6) ** 2))
        for i in range(10):
            a = i * 2 * math.pi / 10 + k * 0.3
            p.box(None, "shield", (math.cos(a) * r, math.sin(a) * r, z), (0.05, 0.05, 0.4), (0, 0, a))


gun_prev = []


def gun_icon(gun, out):
    """A gun lent by the base, as a 32x32 icon for the laboratory's hotbar:
    its held model seen from the side, flat-lit, outlined."""
    import numpy as np
    from mathutils import Vector
    for o in list(bpy.context.scene.objects):
        o.hide_render = True
    bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, f"{gun}_held.gltf"))
    gun = [o for o in bpy.context.selected_objects if o.type == "MESH"]
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "FLAT"
    scene.display.shading.color_type = "MATERIAL"
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = 256
    pts = [o.matrix_world @ Vector(c) for o in gun for c in o.bound_box]
    centre = sum(pts, Vector()) / len(pts)
    extent = max(max(p[i] for p in pts) - min(p[i] for p in pts) for i in range(3))
    cam = bpy.data.objects.get("IconCam") or bpy.data.objects.new("IconCam", bpy.data.cameras.new("IconCam"))
    if cam.name not in scene.collection.objects:
        scene.collection.objects.link(cam)
    for o in gun_prev:
        o.hide_render = True
    gun_prev[:] = gun
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = extent * 1.15
    cam.location = centre + Vector((extent, 0, 0))
    cam.rotation_euler = (math.radians(90), 0, math.radians(90))
    scene.camera = cam
    scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(out)
    img.scale(32, 32)
    px = np.array(img.pixels[:]).reshape(32, 32, 4)
    solid = px[:, :, 3] > 0.45
    px[:, :, 3] = solid.astype(float)
    edge = np.zeros_like(solid)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        edge |= np.roll(solid, (dy, dx), axis=(0, 1))
    px[edge & ~solid] = (0.1, 0.07, 0.07, 1.0)
    img.pixels[:] = px.ravel()
    img.save()


if __name__ == "__main__":
    bpy.ops.wm.read_homefile(use_empty=True)
    os.makedirs(OUT, exist_ok=True)
    d.OUT = OUT
    d.mats()
    d.M["void"] = d.material("void", (0.05, 0.03, 0.07))
    d.M["violet"] = d.material("violet", (0.70, 0.25, 1.00), glow=True)
    d.M["shield"] = d.material("shield", (0.45, 0.80, 1.00), glow=True)
    d.rigid("ospite_shield", shield, 4.0)
    for gun in ("shotgun", "pistol", "chaingun"):
        gun_icon(gun, os.path.join(OUT, "..", "..", "textures", f"lab_{gun}.png"))
    print("l'Ospite's shield and the guns' icons written to", os.path.normpath(OUT))
