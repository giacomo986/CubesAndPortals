"""L'Orco Tarantolone, the sandbox's dancing boss, in cubes (tools/creature_cubes.py ogre). Its bones and clips are
ogre_clips.py's; the concept is ../CubesAndPortals-extra/concepts/ogre_turnaround.png (Gemini, a turnaround: ahead,
the side, behind, three quarters). Cubes of 10 cm, about 100 to his height: 10 m."""
import math

from creature_cubes import Body
from ogre_clips import NECK, PIVOTS, rig as ogre_rig
from species_cubes import noise


def ogre():
    """A giant green ogre, jolly: short thick legs, a great round belly, broad hunched shoulders, long arms with big
    hands, a square head sunk between the shoulders with a wide grin and two tusks, pointed ears with bronze rings,
    the village's cracked bell for a hat, a ragged loincloth on a rope."""
    f = Body({"skin": "6c9a35", "skin_dark": "557d29", "skin_light": "86b548", "belly": "93bd55", "belly_light": "a6cc66",
              "wart": "4a6c22", "nail": "e0d3a6", "tooth": "f1ead2", "tooth_dark": "c9bd96", "mouth": "4a1a14",
              "tongue": "b84a50", "eye": "1c140a", "glint": "ffffff", "brow": "3e5a1c", "cloth": "7a5530",
              "cloth_dark": "5a3c20", "cloth_light": "94693c", "rope": "b8955c", "rope_dark": "8a6c3c",
              "bronze": "b8772e", "bronze_dark": "84521c", "bronze_light": "e0a34a", "crack": "3a2410", "gold": "d9a531",
              "stubble": "4b5a2a", "hair": "2a2416", "hair_tip": "45392a", "scar": "c8c690", "scar_dark": "6a4a32"},
             ("eye", "glint", "mouth", "crack"), (), seed=86)
    S = "skin"

    # ---- legs (the right; mirror() makes the left)
    fx, fy = 12, 2.5
    f.tube("foot_R", S, (0, 6), (fx, fy, 6.2, 8.6), (fx, fy - 1, 5.6, 7.4), power=3.2)
    for n, x in enumerate((-3.4, 0, 3.4)):                 # three thick toes ahead, nails on them
        f.ball("foot_R", S, (fx + x, fy + 8.4 - abs(x) * .3, 2), (2, 3, 2.2), power=2.4)
        f.box("foot_R", "nail", (round(fx + x) - 1, round(fx + x) + 1), (round(fy + 10.4 - abs(x) * .3), round(fy + 11.4 - abs(x) * .3)), (1, 3))
    f.tube("shin_R", S, (5, 19), (11.5, .5, 6.4, 6.8), (11, 1, 7.4, 7.8), power=2.6)
    f.ball("shin_R", S, (11, 1, 18), (7.6, 8, 4.6))               # the knee, a ball into the thigh
    f.ball("shin_R", "skin_light", (11, 6.6, 18.4), (3.4, 2, 2.4))  # knee cap
    f.tube("thigh_R", S, (18, 34), (11, 1, 8, 8.4), (10, 0, 9.4, 9.4), power=2.6)

    # ---- the trunk: hips, the great belly, the chest and the hump of the back
    f.ball("hips", S, (0, 0, 34), (17, 12, 8))
    f.ball("belly", "belly", (0, 8, 44), (17.6, 17.5, 12.5), power=2.1)
    f.dye(("belly",), S, lambda i, j, k: j < 9 or abs(i + .5) > 14)      # the sides and the back skin, the front paler
    f.dye(("belly",), "belly_light", lambda i, j, k: j > 17 and 44 < k < 54 and abs(i + .5) < 9 and noise(i // 2, k // 2, 4) < .5, ("belly",))
    f.box("belly", "skin_dark", (-1, 1), (24, 26), (43, 45))       # the navel
    f.box("belly", "wart", (-1, 1), (24, 26), (42, 43))
    f.tube("chest", S, (54, 67), (0, -1, 19.5, 12), (0, -2, 17, 9.5), power=2.6)
    f.tube("chest", S, (42, 54), (0, -2, 17.8, 11), (0, -2, 19, 11.8), power=2.4)
    f.ball("chest", S, (0, -6, 61), (15, 8.5, 7))                  # the hump of the back
    for x in (7, -8):                                             # the pectorals, a shelf over the belly
        f.ball("chest", "skin_light", (x, 7.5, 58), (7.4, 5, 4.4), power=2.4)
    f.dye(("chest",), "skin_dark", lambda i, j, k: j < -9 and abs(i + .5) < 2)    # the spine's groove
    f.dye(("chest",), "skin_dark", lambda i, j, k: j < -7 and abs(abs(i + .5) - 8 - (k - 55) * .3) < .8 and k < 64)  # shoulder blades

    # ---- arms (the right)
    f.ball("upper_arm_R", S, (20.5, -1, 61), (7.6, 7.6, 7.2), power=2.3)          # deltoid
    f.limb("upper_arm_R", S, (22.5, -1, 60), (25.8, 0, 42), 6.2, 5.6)
    f.ball("upper_arm_R", "skin_light", (23.6, 3.4, 52), (3.2, 2.4, 4.6))             # biceps
    f.ball("forearm_R", S, (26, 0, 41), (5.8, 5.8, 4.6))
    f.limb("forearm_R", S, (26, 0, 41), (28, 2, 27), 5.6, 5.8, (.6, 0, 0))
    hx, hy = 28.6, 3
    f.ball("hand_R", S, (hx, hy, 22), (6, 7, 6.2), power=2.6)
    for n, y in enumerate((-2.8, 0, 2.8, 5.4)[:3]):                               # three thick fingers
        f.tube("hand_R", S, (13, 20), (hx + .4, hy + y, 2.8, 1.8), (hx + .2, hy + y + .6, 2.4, 1.6), power=2.4)
        f.box("hand_R", "nail", (round(hx) - 1, round(hx) + 1), (round(hy + y), round(hy + y) + 1), (12, 13))
    f.limb("hand_R", S, (hx - 2.4, hy + 5, 24), (hx - 3.4, hy + 8, 18), 2.2, 1.8)  # the thumb, ahead

    # ---- the head: big and square, sunk between the shoulders, thrust ahead
    f.tube("head", S, (57, 66), (0, 9, 12.2, 10.6), (0, 8.6, 11.6, 10.2), power=4.4)     # the jaw, wide
    f.tube("head", S, (66, 85), (0, 8.4, 11.2, 10), (0, 7.6, 10.4, 9.4), power=4.2)
    f.tube("head", "skin_dark", (77, 80), (0, 9.6, 11, 10.2), power=4.2, where=lambda i, j, k: j > 15)   # the brow ridge
    f.tube("head", "brow", (79, 81), (0, 9.8, 10, 10.4), power=4.2, where=lambda i, j, k: j > 16 and 1 <= abs(i + .5) < 9)
    f.ball("head", S, (0, 20, 71), (3.4, 3, 4))                                       # the nose, flat and big
    f.ball("head", "skin_dark", (0, 20.8, 69.4), (3.8, 1.8, 1.8))
    f.box("head", "wart", (-3, -2), (20, 21), (69, 70))
    f.box("head", "wart", (2, 3), (20, 21), (69, 70))
    for x in (3, -6):                                                                 # small happy eyes, screwed up
        f.box("head", "eye", (x, x + 3), (18, 19), (74, 76))
        f.box("head", "skin_light", (x - 1, x + 4), (18, 19), (73, 74))
        f.box("head", "glint", (x + (2 if x > 0 else 0), x + (3 if x > 0 else 1)), (18, 19), (75, 76))
    # The grin: wide open, a row of teeth on top, the tongue at the bottom, two tusks rising out of it.
    f.tube("head", "skin_light", (57, 60), (0, 10.4, 9, 10.4), power=4.4, where=lambda i, j, k: j > 15)    # the chin
    f.cut("head", lambda i, j, k: j > 15 and 60 <= k < 66 and abs(i + .5) < 8 - (k < 61) * 2)
    f.box("head", "mouth", (-8, 8), (14, 17), (60, 66))
    f.box("head", "tongue", (-5, 5), (16, 18), (60, 62))
    for x in range(-7, 7):
        if x not in (-6, 5):
            f.box("head", "tooth" if x % 2 else "tooth_dark", (x, x + 1), (17, 19), (63, 66))
    for x in (6, -7):                                                                 # the tusks
        f.tuft("tooth", (x + .5, 18, 59), (0, .15, 1), 6, 3.4, "head", tip="tooth_dark", curl=.4)
    # Ears (the right): pointed, out and up, a bronze ring in the lobe.
    f.tuft(S, (11.5, 8, 75), (1, -.25, .45), 9, 5.4, "ear_R", tip="skin_light", curl=.8)
    f.ball("ear_R", "skin_dark", (13.2, 8.6, 75.6), (1.8, .8, 2.2))
    f.box("ear_R", "gold", (12, 13), (8, 10), (70, 71))
    f.box("ear_R", "gold", (12, 13), (7, 8), (71, 73))
    f.box("ear_R", "gold", (12, 13), (10, 11), (71, 73))

    # ---- the scalp under the bell, seen when he takes it off (resa, seduto, lavoro, festa): a bald dome, a fringe
    # of dark stubble round the back, four coarse tufts on top, a bump on the right and an old scar on the left.
    # All of it on the head and well inside the bell (its inside is 12 cubes across at k 86, 9.5 at k 95).
    f.ball("head", S, (0, 7.8, 84.5), (10.2, 9.3, 8.6), power=2.1, where=lambda i, j, k: k >= 85)
    f.ball("head", S, (3.5, 10.5, 92), (2.6, 2.6, 2.4), where=lambda i, j, k: k >= 91)            # the bump
    f.dye(("head",), "skin_light", lambda i, j, k: k >= 94 and 2 <= i <= 5 and 9 <= j <= 12, (S,))
    f.dye(("head",), "stubble", lambda i, j, k: 84 <= k <= 87 + (j < 4) and j < 11 and noise(i, j, k, 3) < .6, (S,))
    f.dye(("head",), "skin_light", lambda i, j, k: k >= 90 and abs(i + 3) + abs(j - 12) < 4, (S,))  # the shine
    for t in range(11):                                      # the scar, slanting back over the left of his crown
        x, y = -8.8 + t * .6, 15.5 - t * 1.05
        f.dye(("head",), "scar", lambda i, j, k, x=x, y=y: abs(i + .5 - x) < .9 and abs(j + .5 - y) < .7 and k >= 86,
              ("skin", "skin_dark", "skin_light", "stubble"))
    for x, y in ((-7.5, 13.4), (-6.3, 11.3), (-5.1, 9.2), (-3.9, 7.1)):   # its stitches, across it
        f.dye(("head",), "scar_dark", lambda i, j, k, x=x, y=y: abs(j + .5 - y) < .6 and abs(i + .5 - x) < 1.6 and k >= 86,
              ("skin", "skin_dark", "skin_light", "stubble", "scar"))
    for base, step, length in (((-1.5, 10, 93), (-.35, .45, 1), 3), ((1, 6.5, 93.5), (.25, -.1, 1), 3.4),
                               ((-2.5, 5, 93), (-.4, -.4, 1), 2.6), ((.5, 2.5, 92.5), (.1, -.6, 1), 2.6)):
        f.tuft("hair", base, step, length, 2.6, "head", tip="hair_tip", curl=.6)

    # ---- the bell: cracked bronze, its lip resting on his brow, the clapper's knob on his forehead
    B0 = 83

    def flare(k):
        t = (k - B0) / 18
        return 13.2 - 4.8 * t ** .7
    for k in range(B0, B0 + 18):
        r = flare(k)
        f.tube("bell", "bronze", (k, k + 1), (0, 8, r, r), power=2)
    f.tube("bell", "bronze_dark", (B0, B0 + 2), (0, 8, 13.8, 13.8), power=2)
    f.ball("bell", "bronze", (0, 8, B0 + 18), (8, 8, 2.6))
    f.box("bell", "bronze_dark", (-2, 2), (7, 10), (B0 + 19, B0 + 23))
    f.cut("bell", lambda i, j, k: abs(i + .5) < 1 and 8 <= j < 9 and B0 + 20 <= k < B0 + 22)
    f.dye(("bell",), "bronze_light", lambda i, j, k: j - 8 > 2 and i < -2 and B0 + 4 < k < B0 + 16 and noise(i // 2, k // 2, 9) < .7, ("bronze",))
    f.dye(("bell",), "bronze_dark", lambda i, j, k: j - 8 < -6, ("bronze",))
    zig = {B0 + n: x for n, x in enumerate((2, 2, 3, 3, 2, 1, 1, 2, 3, 4, 4, 3, 3, 2))}      # a jagged crack up the front
    f.dye(("bell",), "crack", lambda i, j, k: j > 14 and k in zig and i == zig[k])
    f.dye(("bell",), "crack", lambda i, j, k: j > 14 and (k, i) in ((B0 + 7, 4), (B0 + 7, 5), (B0 + 6, 6)))
    f.ball("bell", "bronze", (0, 19, B0 - .6), (1.8, 1.4, 1.8))                       # the clapper's knob, on his forehead

    # All of the head was drawn NECK cubes too low, the chin inside the chest: up it goes, on a thick short neck.
    for b in ("head", "ear_R", "bell"):
        f.bones[b] = {(i, j, k + NECK): c for (i, j, k), c in f.bones[b].items()}
    f.tube("chest", S, (64, 68 + NECK), (0, 1, 11.5, 9), (0, 3, 10, 8), power=2.8)
    f.dye(("chest",), "skin_dark", lambda i, j, k: j > 2 and k >= 59 and abs(i + .5) < 12)    # in the chin's shadow

    # ---- the loincloth: a rope round the hips, a ragged flap ahead and a bigger one behind
    def ring(bone, colour, z, cx, cy, rx, ry, thin, where):
        for k in range(*z):
            t = (k - z[0]) / max(1, z[1] - z[0] - 1)
            gx, gy = rx + t * 1.2, ry + t * 1.2
            for i in range(math.floor(cx - gx) - 1, math.ceil(cx + gx) + 1):
                for j in range(math.floor(cy - gy) - 1, math.ceil(cy + gy) + 1):
                    u, v = (i + .5 - cx) / gx, (j + .5 - cy) / gy
                    w = (i + .5 - cx) / (gx - thin), (j + .5 - cy) / (gy - thin)
                    if u * u + v * v <= 1 < w[0] ** 2 + w[1] ** 2 and where(i, j, k):
                        f.put(bone, colour(i, j, k) if callable(colour) else colour, (i, j, k))

    def weave(i, j, k):
        n = noise(i // 2, j // 2, k // 3)
        return "cloth_dark" if n < .25 else "cloth_light" if n > .82 else "cloth"
    ring("hips", lambda i, j, k: "rope_dark" if (i + j + k) % 3 == 0 else "rope", (35, 38), 0, 2.5, 19.6, 16.8, 2.2, lambda i, j, k: True)
    ring("cloth_F", weave, (16, 36), 0, 1.5, 18.6, 14.4, 2, lambda i, j, k: j > 4 and abs(i + .5) < 15)
    ring("cloth_B", weave, (14, 36), 0, 1.5, 18.6, 14.4, 2, lambda i, j, k: j <= 4)
    f.ragged("cloth_F", 16, 6, ("cloth", "cloth_dark", "cloth_light"))
    f.ragged("cloth_B", 14, 7, ("cloth", "cloth_dark", "cloth_light"))
    f.cut("cloth_B", lambda i, j, k: abs(i + .5) > 14 and k < 22 + noise(i, 0, 3) * 8)       # torn at the sides

    # ---- the skin all over: darker patches, square warts, shading lit from above
    f.mirror()
    f.dye(None, "skin_dark", lambda i, j, k: noise(i // 3, j // 3, k // 3) < .14, (S,))
    f.dye(None, "skin_light", lambda i, j, k: noise(i // 3 + 5, j // 3, k // 3) < .1, (S,))
    f.dye(["upper_arm_R", "upper_arm_L", "chest", "head", "thigh_R", "thigh_L"], "skin_light",
          lambda i, j, k: noise(i, j, k, 7) < .12 and k > 50, (S,))
    f.dye(["shin_R", "shin_L", "foot_R", "foot_L", "hips"], "skin_dark", lambda i, j, k: k < 10 + noise(i // 2, j // 2, 3) * 6, (S,))
    for b in ("chest", "upper_arm_R", "upper_arm_L", "head", "belly", "thigh_R", "forearm_L"):
        f.stains(S, "wart", 3 if b != "chest" else 7, 1.2, lambda i, j, k, b=b: True)
    return f


def campana():
    """The village's bell, that he wore as a hat, as a hand holds it: bronze gone green at the lip, hung from its yoke."""
    f = Body({"bronze": "c4963c", "bronze_dark": "94682a", "bronze_light": "e6bd62", "green": "7a9676", "wood": "6e4c30", "iron": "4a4652"},
             (), (), seed=249)
    for k in range(-5, 13):
        r = 9.4 if k < -3 else 8.6 if k < -1 else 7.4 - (k + 1) * .14 if k < 9 else 6 - (k - 8) * .95
        for i in range(-10, 10):
            for j in range(-10, 10):
                d = math.hypot(i + .5, j + .5)
                if d < r and (d > r - 1.6 or k > 9):
                    f.put("a", "bronze_light" if k in (-1, 7) else "green" if k < -2 and noise(i // 2, j // 2, k) < .4
                          else "bronze_dark" if noise(i // 2, j // 2, k // 2, 3) < .22 else "bronze", (i, j, k))
    f.box("a", "iron", (-1, 1), (-1, 1), (-6, 10))
    f.box("a", "iron", (-2, 2), (-2, 2), (-8, -5))
    f.box("a", "bronze_dark", (-2, 2), (-2, 2), (12, 15))
    f.box("a", lambda i, j, k: "wood", (-7, 7), (-2, 2), (15, 18))
    f.bones = {b: {(i, -k - 1, j): v for (i, j, k), v in cells.items()} for b, cells in f.bones.items()}   # up out of the fist
    return f


OGRE = {"ogre": {"make": ogre, "model": "mods/ogre/ogre", "size": .10, "anim": ogre_rig},
        "ogre_campana": {"make": campana, "model": "mods/ogre/campana_held", "rigid": True, "size": .0095}}
