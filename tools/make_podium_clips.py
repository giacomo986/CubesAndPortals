# The robot's clips for games/track's podium (track_game, races): the winner
# lifting a gold cup over their head and holding it up, and the second and
# third waving. Made as tools/make_arpg_clips.py makes the arpg's, with its
# helpers, for each of the four bodies from its own file.
#
#   flatpak run org.blender.Blender --background --python "$PWD/tools/make_podium_clips.py"
#   for m in robot robot_human robot_mole robot_frog; do
#       python3 tools/gltf_add_clips.py mods/robot/$m.gltf ~/kart_assets/podium_clips_$m.gltf \
#           trophy podium_wave; done
#
# trophy goes up in six frames and then holds the cup high with a small pump
# that goes round: a clip a thing plays (core.ecs.clip) loops.
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_arpg_clips as c  # noqa: E402

X, Y, Z = c.X, c.Y, c.Z
DOWN = {}
# Both arms straight up, hands together over the head where the cup is, the
# chest a little back and the head up to it.
UP = {"upper_arm_R": [(X, 170), (Y, 12)], "upper_arm_L": [(X, 170), (Y, -12)],
      "forearm_R": [(X, 10)], "forearm_L": [(X, 10)], "chest": [(X, 8)], "head": [(X, 12)]}
PUMP = {"upper_arm_R": [(X, 160), (Y, 14)], "upper_arm_L": [(X, 160), (Y, -14)],
        "forearm_R": [(X, 22)], "forearm_L": [(X, 22)], "chest": [(X, 4)], "head": [(X, 10)]}
WAVE_A = {"upper_arm_R": [(Y, -150)], "forearm_R": [(Y, -25)]}
WAVE_B = {"upper_arm_R": [(Y, -150)], "forearm_R": [(Y, 25)]}

c.CLIPS = {
    "trophy": [(0, UP), (6, PUMP), (12, UP), (18, PUMP), (24, UP)],
    "podium_wave": [(0, WAVE_A), (6, WAVE_B), (12, WAVE_A), (18, WAVE_B), (24, WAVE_A)],
}
c.OUT = os.path.expanduser("~/kart_assets/podium_clips_{}.gltf")
c.BLEND = "podium_clips.blend"

for b in c.BODIES:
    c.main(b)
