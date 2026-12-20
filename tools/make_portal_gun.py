# The two portal guns of games/chambers, in cubes of a centimetre as the other
# worlds' guns are (Parts' cube in tools/make_fps_models.py): the gun that
# shoots blue (chambers_game:gun_blue) and the whole one (chambers_game:gun).
# A white shell over the back, out over the forearm; a black core and a grey
# barrel out of its front, three black prongs opening round a glowing tip;
# the grip under the shell; a light strip down each flank, blue on the first
# gun, blue and orange on the second.
#
#   flatpak run org.blender.Blender --background --python "$PWD/tools/make_portal_gun.py"
#
# and then, for every species' hands and the size a server hands out:
#
#   python3 tools/make_front_hands.py
#   python3 tools/gltf_compact.py games/chambers/mods/chambers_core/robot_arms.gltf \
#       games/chambers/mods/chambers_core/robot_arms_hands.gltf
#
# Writes
#   robot_arms        (into chambers_core, where it was a link to the sandbox's
#                     arms) the arms in first person holding the guns, a bone
#                     tool_gun_blue and tool_gun: clips idle_, raise_ and
#                     fire_<gun> -- a short kick up and back, the tip
#                     flaring -- played by chambers_game with core.arms_clip.
#                     No swing: the sandbox's arms dug with the gun.
#   <gun>_held        each gun on its own about its grip, barrel +Y: in a hand
#                     seen by others, and over its pedestal.
#   chambers_game_<gun>.png, 32x32, its picture in the bag.
# Leaves the work in assets/blender/portal_gun.blend.
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_fps_models as d  # noqa: E402

ROOT = d.ROOT
MOD = os.path.join(ROOT, "games", "chambers", "mods", "chambers_game")
CORE = os.path.join(ROOT, "games", "chambers", "mods", "chambers_core")
TEXTURES = os.path.join(ROOT, "games", "chambers", "textures")
BLEND = os.path.join(ROOT, "assets", "blender", "portal_gun.blend")

STRIPS = {"gun_blue": ["pg_blue"], "gun": ["pg_blue", "pg_orange"]}


SIZE = 0.85   # of the sizes below: at the rifle's size it filled a third of the view


class Scaled:
    """Parts with every length times `s` (turns kept)."""

    def __init__(self, p, s):
        self.p, self.s = p, s

    def _v(self, v):
        return tuple(x * self.s for x in v)

    def box(self, b, mat, at, size, rot=(0, 0, 0)):
        self.p.box(b, mat, self._v(at), self._v(size), rot)

    def cyl(self, b, mat, at, r, depth, axis="Z", r2=None):
        self.p.cyl(b, mat, self._v(at), r * self.s, depth * self.s, axis, None if r2 is None else r2 * self.s)

    def ball(self, b, mat, at, r, squash=(1, 1, 1), sub=2):
        self.p.ball(b, mat, self._v(at), r * self.s, squash, sub)

    def limb(self, b, mat, a, z, w, h=None):
        self.p.limb(b, mat, self._v(a), self._v(z), w * self.s, None if h is None else h * self.s)


def gun(p, b, strips, flash=None):
    """In the gun's frame: origin at the top of the grip, +Y the barrel, +Z up."""
    p = Scaled(p, SIZE)
    # The shell: long, fuller at the back, its belly over the grip.
    p.ball(b, "pg_white", (0, -0.03, 0.055), 0.07, (0.86, 2.05, 0.92), 2)
    p.box(b, "pg_grey", (0, -0.03, 0.118), (0.022, 0.15, 0.012))          # a grey ridge along its top
    p.box(b, "pg_black", (0, -0.165, 0.055), (0.07, 0.02, 0.07))          # its back plate
    # The grip, raked back, and the trigger guard before it.
    p.box(b, "pg_black", (0, -0.005, -0.05), (0.034, 0.045, 0.1), (-0.25, 0, 0))
    p.box(b, "pg_grey", (0, 0.04, -0.03), (0.012, 0.04, 0.012))
    # The core out of the shell's front, a collar where it leaves it, the
    # barrel narrowing to the tip.
    p.cyl(b, "pg_grey", (0, 0.105, 0.055), 0.052, 0.016, "Y")
    p.cyl(b, "pg_black", (0, 0.155, 0.055), 0.036, 0.09, "Y")
    p.cyl(b, "pg_grey", (0, 0.225, 0.055), 0.026, 0.06, "Y", r2=0.019)
    p.ball(b, "pg_tip", (0, 0.27, 0.055), 0.02)
    # Three prongs round the tip, opening outwards, one on top.
    for k in range(3):
        a = math.radians(90 + 120 * k)
        cx, cz = math.cos(a), math.sin(a)
        p.limb(b, "pg_black", (cx * 0.038, 0.175, 0.055 + cz * 0.038), (cx * 0.058, 0.3, 0.055 + cz * 0.058), 0.014)
    # The light strips down each flank, where the shell is 6 cm out.
    for i, colour in enumerate(strips):
        for side in (-1, 1):
            p.box(b, colour, (side * 0.056, -0.04, 0.068 - i * 0.02), (0.012, 0.13, 0.012))
    if flash:
        p.ball(flash, "pg_flash", (0, 0.285, 0.055), 0.026, (1, 1.3, 1), 1)


d.GUNS = {
    # Held low and out as the rifle is, both hands on it: the left under the
    # core, before the collar.
    "gun_blue": {"at": (0.21, 0.48, -0.25), "left": (None, (0, 0.15 * SIZE, 0.0))},
    "gun":      {"at": (0.21, 0.48, -0.25), "left": (None, (0, 0.15 * SIZE, 0.0))},
}
d.PARTS = {
    "flash_gun_blue": ("tool_gun_blue", (0, 0.285 * SIZE, 0.055 * SIZE)),
    "flash_gun": ("tool_gun", (0, 0.285 * SIZE, 0.055 * SIZE)),
}
d.ARMS_OUT = CORE


def guns(p):
    for g, strips in STRIPS.items():
        gun(p, f"tool_{g}", strips, f"flash_{g}")


def clips(capture, moved, flash, sub_matrix, free_left, Q_R):
    curve, Z3 = d.curve, (0, 0, 0)
    for g in STRIPS:
        # A shot: a short kick up and back, the tip flaring, and back by 0.4 s.
        capture(f"fire_{g}", 0.4, lambda t, g=g: moved(
            g, t, curve(t, [(0, Z3), (0.05, (0, -0.045, 0.012)), (0.4, Z3)]),
            curve(t, [(0, Z3), (0.05, (0.16, 0, 0.03)), (0.4, Z3)]),
            flash(f"flash_{g}", t, 0, 0.08)))


def render(obj, out, turn, size):
    scene = bpy.context.scene
    try:
        scene.render.engine = "BLENDER_WORKBENCH"
    except TypeError as e:
        print("workbench:", e)
    scene.display.shading.light = "STUDIO"
    scene.display.shading.show_cavity = False
    scene.display.shading.color_type = "TEXTURE"
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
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
    cam.data.ortho_scale = extent * 1.15
    cam.location = centre + Vector((0, 0, 1.0))
    cam.rotation_euler = (0, 0, 0)
    scene.camera = cam
    scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    obj.rotation_euler = (0, 0, 0)


def icon(obj, out):
    """Corner to corner like the tools' pictures, 256 down to 32, outlined."""
    render(obj, out, (0, 0, -45), 256)
    img = bpy.data.images.load(out)
    img.scale(32, 32)
    px = np.array(img.pixels[:]).reshape(32, 32, 4)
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


if __name__ == "__main__":
    bpy.ops.wm.read_homefile(use_empty=True)
    bpy.context.scene.render.fps = d.FPS
    bpy.context.preferences.edit.keyframe_new_interpolation_type = "LINEAR"
    d.mats()
    for name, rgb, kw in [("pg_white", (0.90, 0.91, 0.92), {}), ("pg_black", (0.08, 0.08, 0.09), {}),
                          ("pg_grey", (0.40, 0.42, 0.45), {"metal": 0.5}),
                          ("pg_tip", (0.80, 0.93, 1.00), {"glow": True}),
                          ("pg_blue", (0.16, 0.51, 1.00), {"glow": True}),
                          ("pg_orange", (1.00, 0.55, 0.08), {"glow": True}),
                          ("pg_flash", (0.85, 0.95, 1.00), {"glow": True})]:
        d.M[name] = d.material(name, rgb, **kw)
    # The chambers' arms were a link to the sandbox's: written through, they
    # would be every world's.
    for end in (".gltf", ".bin"):
        f = os.path.join(CORE, "robot_arms" + end)
        if os.path.islink(f):
            os.remove(f)
    d.fp_arms(guns, clips)
    preview = os.environ.get("PREVIEW")
    for g, strips in STRIPS.items():
        p = d.Parts(cube=d.GUN_CUBE)
        gun(p, None, strips)
        obj = p.build(f"{g}_held")
        d.export([obj], os.path.join(MOD, f"{g}_held.gltf"), False)
        icon(obj, os.path.join(TEXTURES, f"chambers_game_{g}.png"))
        if preview:
            render(obj, os.path.join(preview, f"{g}_side.png"), (0, 0, -90), 512)
            render(obj, os.path.join(preview, f"{g}_three.png"), (-60, 0, -130), 512)
        d.put_aside([obj], -4.0 - len(g) * 0.3)
    os.makedirs(os.path.dirname(BLEND), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND)
    print("portal guns:", ", ".join(STRIPS))
