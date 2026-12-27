"""The people and the monsters of the bride's cemetery and the groom's wasteland (games/cimitero, games/wasteland)
in cubes (creature_cubes.py)."""
import math

from creature_cubes import TRUNK, Body
from creatures_monsters import bone_body, skull
from creatures_undead import ARMS, DEAD, HANDS, LEGS, brows, cheeks, claws, feet, holes, skull_face
from creatures_village import TOOLS, buttons, collar, laces, pockets, smile, villager
from species_cubes import noise

BONES = {"bone": "cfc8c4", "bone_dark": "958da0", "bone_light": "ece8ea", "hole": "1d1826", "eye": "b46cff", "glint": "f0dcff"}


def scheletro():
    """A dead man in what is left of his burial suit, violet fire in his eyes."""
    f = Body({**BONES, "suit": "3a3348", "suit_dark": "282235", "shirt": "a79fae", "tie": "6d2340", "earth": "4b3b3f",
              "rose": "8f2b52"}, (), ("eye", "glint"), seed=201)
    bone_body(f)
    suit = (lambda i, j, k: "suit_dark" if noise(i // 2, j // 2, k // 3) < .3 else "suit")
    f.tube("chest", suit, (54, 65), (0, -.4, 10.6, 7), (0, -.4, 8, 5.6),
           where=lambda i, j, k: abs(i + .5) + abs(j + .5) > 6 and not (j > 0 and abs(i + .5) < 3 + (k - 54) * .2)
           and noise(i // 3, k // 3, 4) < .82)
    f.tube("spine", suit, (45, 55), (0, -.4, 10, 6.6), where=lambda i, j, k: math.hypot((i + .5) / 10, (j + .9) / 6.6) > .78
           and not (j > 0 and abs(i + .5) < 4) and noise(i // 3, k // 3, 5) < .72)
    f.ball("upper_arm_R", suit, (12.8, 0, 60), (4.2, 4.4, 5), where=lambda i, j, k: k > 54 + 3 * noise(i, j))
    f.tube("upper_arm_L", suit, (47, 62), (-14, 0, 3.4, 3.6))
    f.ragged("upper_arm_L", 47, 5, ("suit", "suit_dark"))
    f.on_front("chest", "tie", *((x, k) for x in (-1, 0) for k in range(56, 64)), out=1)
    f.on_front("chest", "rose", *((x, k) for x in (5, 6, 7) for k in (59, 60, 61)), out=1)
    f.skirt(suit, (22, 42), (0, 0, 9.6, 6.2), (0, -.2, 9, 5.4), thin=1.3, where=lambda i, j, k: noise(i // 3, j // 4) < .8)
    for s in "RL":
        f.ragged("thigh_" + s, 22, 12, ("suit", "suit_dark"))
    skull(f, "bone", "bone_dark", "bone_light", "eye", "glint")
    f.stains("bone", "earth", 26, 1.6)
    f.stains("bone", "bone_dark", 30, 1.3)
    claws(f, "bone_dark", 2)
    return f


def scudiero():
    """The one that hides behind a coffin's lid: a big dead man in rusty mail."""
    f = Body({**BONES, "ring": "6d6878", "ring_dark": "4a4556", "rust": "7d4a3a", "wood": "6b4a44", "wood_dark": "4c3331",
              "wood_light": "876058", "iron": "8a8698", "cloth": "4d2440", "cloth_dark": "361a2f"}, (), ("eye", "glint"), seed=202)
    bone_body(f, k=1.25)
    mail = (lambda i, j, k: "rust" if noise(i, j, k) < .12 else "ring_dark" if (i + j + k) % 2 else "ring")
    f.tube("chest", mail, (54, 66), (0, -.2, 11.4, 7.6), (0, -.4, 8, 6))
    f.tube("spine", mail, (43, 55), (0, 0, 10.6, 7.2), (0, 0, 11, 7.4))
    f.tube("hips", mail, (36, 44), (0, 0, 10.4, 7), (0, 0, 10.4, 7))
    f.ball("upper_arm_R", mail, (13, 0, 59), (5, 5.2, 6))
    f.ball("upper_arm_L", mail, (-13.6, 0, 59), (5, 5.2, 6))
    f.skirt(lambda i, j, k: "cloth_dark" if i % 4 == 0 else "cloth", (16, 40), (0, 0, 11.4, 8), (0, 0, 10.6, 7.2),
            slit=lambda i, j, k: abs(j + .5) < 2)
    for s in "RL":
        f.ragged("thigh_" + s, 16, 8, ("cloth", "cloth_dark"))
    skull(f, "bone", "bone_dark", "bone_light", "eye", "glint", rx=8.4)
    f.tube("head", mail, (83, 90), (0, -.6, 9.6, 9.6), (0, -.6, 6, 6), power=2.6)
    f.tube("head", "iron", (82, 84), (0, -.6, 10, 10), power=2.6)
    f.box("head", "iron", (-1, 1), (7, 10), (75, 84))
    # The lid, held across his front on the left forearm.
    for i in range(-24, 0):
        for k in range(18, 66):
            half = 6 + (k - 18) * .16 if k < 54 else 11.8 - (k - 54) * .55
            if abs(i + 12.5) < half:
                edge = abs(i + 12.5) > half - 1.4 or k in (18, 65)
                f.box("forearm_L", "wood_dark" if edge or i % 6 == 0 else "wood" if noise(i // 2, k // 9) < .7 else "wood_light",
                      (i, i + 1), (9, 11), (k, k + 1))
    f.box("forearm_L", "iron", (-14, -11), (11, 12), (30, 60))
    f.box("forearm_L", "iron", (-19, -6), (11, 12), (48, 51))
    f.box("forearm_L", "wood_dark", (-15, -11), (3, 9), (38, 41))
    f.stains("bone", "bone_dark", 30, 1.3)
    return f


def spettro():
    """A shroud with nobody in it: it has no feet and thins out below."""
    f = Body({"veil": "9fa6d8", "veil_light": "ccd2f4", "veil_dark": "6f74ae", "deep": "15122a", "eye": "e8f0ff", "glint": "ffffff",
              "mist": "7f86c8"}, (), ("eye", "glint", "mist"), seed=203)
    pale = (lambda i, j, k: "veil_dark" if noise(i // 2, k // 7, 3) < .3 else "veil_light" if noise(i // 2, k // 7, 9) < .25 else "veil")
    f.trunk(pale, pale, w=-1, d=-.5)
    f.arms(pale, "deep", to=30, w=.4)
    f.bones["hand_R"] = {}
    f.tube("forearm_R", pale, (26, 40), (13.4, 1, 5.4, 6), (13.2, 0, 4, 4.4))
    f.cut("forearm_R", lambda i, j, k: k < 30 and math.hypot((i + .5 - 13.4) / 4, (j - .5) / 4.6) < 1)
    f.mirror()
    f.bones["foot_R"], f.bones["foot_L"] = {}, {}
    f.skirt(pale, (8, 40), (0, -3, 7, 5), (0, 0, 10.4, 7.4), thin=8)
    for s in "RL":
        f.ragged("thigh_" + s, 8, 20, ("veil", "veil_dark", "veil_light"))
        f.ragged("forearm_" + s, 26, 7, ("veil", "veil_dark", "veil_light"))
    f.stains("veil", "mist", 10, 1.4, lambda i, j, k: k < 30)
    f.tube("neck", pale, (62, 69), (0, -.4, 5, 5))
    f.ball("head", pale, (0, -1, 78), (10, 10, 12), power=2.5)            # the hood
    f.cut("head", lambda i, j, k: j > 3 and math.hypot((i + .5) / 6.6, (k - 76) / 8) < 1)
    f.ball("head", "deep", (0, 0, 76), (6.6, 6, 8), power=2.4)
    for s in (1, -1):
        f.on_front("head", "eye", *((f.side(s, x), k) for x in (1, 2, 3) for k in (77, 78, 79)), out=1)
        f.on_front("head", "glint", (f.side(s, 2), 79))
    f.on_front("head", "veil_dark", *((x, k) for x in (-2, -1, 0, 1) for k in range(69, 73)))
    f.tuft(pale, (0, -8, 86), (0, -.9, .1), 9, 6)
    return f


def gargoyle():
    f = Body({"rock": "6a6680", "rock_dark": "4b4760", "rock_light": "8a86a0", "moss": "4f6656", "eye": "ff5a78", "glint": "ffd0d8",
              "hole": "1c1826", "tooth": "c8c2d4"}, (), ("eye", "glint"), seed=204)
    f.legs("rock", "rock", "rock_dark", top=7, w=.8)
    f.trunk("rock", "rock", w=1.4, d=1, waist=1.5)
    f.arms("rock", "rock", w=1)
    f.mirror()
    feet(f, "rock", "rock_dark")
    f.skull("rock", jaw=6.4, rx=8.2, ears=False)
    skull_face(f, "eye", "glint")
    f.teeth("hole", "tooth", k=68, wide=5, high=4)
    f.box("head", "rock_dark", (-4, 4), (7, 10), (72, 76))
    for s in (1, -1):
        f.tuft("rock_dark", (s * 6 - .5, -1, 86), (s * .5, -.3, .8), 11, 5, tip="rock_light")
        f.tuft("rock", (s * 9 - .5, -2, 77), (s * .9, -.3, .4), 7, 4)
        # The wings: a fan of three ribs and the skin between, folded a little back.
        for a in range(0, 27):
            for z in range(0, 34):
                rib = a % 9 == 0
                low = 8 + abs(a % 9 - 4.5) * -1.2 + a * .5
                top = 28 + a * .35 - max(0, a - 18) * 1.2
                if low < z < top:
                    f.put("chest", "rock_light" if rib or z > top - 2 else "rock_dark" if noise(a // 2, z // 2) < .5 else "rock",
                          (f.side(s, 3 + a), -8 - a // 4, 38 + z), *([(f.side(s, 3 + a), -9 - a // 4, 38 + z)] if rib or z > top - 2 else []))
    f.box("chest", "rock_dark", (-5, 5), (-9, -5), (52, 64))
    claws(f, "rock_light", 4)
    f.stains("rock", "rock_dark", 40, 2.2)
    f.stains("rock", "rock_light", 26, 1.8)
    f.stains("rock", "moss", 12, 2.4)
    return f


def sposa_pietra():
    """A bride carved on a tomb, her face in her hands' shadow: she moves when nobody looks."""
    f = Body({"stone": "a7a4b4", "stone_dark": "7d7990", "stone_light": "c9c6d4", "crack": "4a4658", "moss": "5f7364",
              "hole": "2a2636"}, (), (), seed=205)
    fold = (lambda i, j, k: "stone_dark" if i % 4 == 0 else "stone_light" if i % 4 == 2 and noise(i, j) < .5 else "stone")
    f.legs("stone", "stone", "stone_dark", w=-.4)
    f.trunk("stone", fold, w=-2, waist=1.6)
    f.arms("stone", "stone", w=-.8)
    f.mirror()
    f.skirt(fold, (0, 42), (0, 0, 15, 13), (0, 0, 8.4, 6.4), thin=3)
    f.over(("hips",), "stone_light", lambda i, j, k: 41 <= k < 44)
    for s in (1, -1):
        for n in range(3):
            f.on_front("chest", "stone_light", *((f.side(s, x), 60 - n * 2 + x // 3) for x in range(1, 8)), out=1)
    f.skull("stone", jaw=4.8, rx=7.8, ears=False)
    for s in (1, -1):
        f.on_front("head", "hole", *((f.side(s, x), k) for x in range(2, 6) for k in (76, 77)))
        f.on_front("head", "stone_dark", *((f.side(s, x), k) for x in (3, 4) for k in range(68, 76)))      # tears worn into it
    f.nose("stone_light")
    f.on_front("head", "hole", *((x, 70) for x in range(-2, 2)))
    f.hair("stone_dark", low=66, brow=84)
    f.ball("head", fold, (0, -2.4, 77), (11, 10.6, 13), power=2.6,           # the veil, thrown back
           where=lambda i, j, k: j < 2 or k > 85)
    f.tube("chest", fold, (44, 66), (0, -8.6, 11, 2.6), (0, -7.4, 9.4, 3))
    f.tube("head", "stone_light", (87, 90), (0, -.6, 8, 7.6), power=2.2)
    for x in (-6, -3, 0, 3, 6):
        f.ball("head", "stone_light", (x, 5 - abs(x) * .4, 90), (1.8, 1.8, 1.8))
    f.stains("stone", "crack", 14, 1.2)
    f.stains("stone", "stone_dark", 26, 2)
    f.stains("stone", "moss", 14, 2.2, lambda i, j, k: k < 40 or j < -4)
    return f


def becchino():
    """The gravedigger: long, stooped, a tall hat with a candle on its brim, a lantern at his belt."""
    f = villager({"skin": "b9a9a4", "skin_dark": "94837f", "line": "7f6f6e", "iris": "6f8f9a", "lash": "3a3036", "brow": "8f8a92",
                  "hair": "a5a0aa", "hair_dark": "7e7986", "coat": "3b3547", "coat_dark": "292433", "coat_light": "4f4860",
                  "vest": "5b3148", "vest_dark": "432236", "shirt": "b9b2ac", "cloth": "37323c", "cloth_dark": "27232b",
                  "mud": "5d4840", "boot": "4a3a34", "boot_dark": "33271f", "hat": "2c2735", "hat_dark": "1d1925", "band": "7a3f5e",
                  "wax": "efe6d2", "fire": "ffc25a", "glass": "c9a8ff", "iron": "57535f", "belt": "4a3428"},
                 ("fire", "glass"), ("fire", "glass"), seed=206)
    f.legs("cloth", "boot", "boot_dark", "mud", top=14, w=-.2)
    f.trunk("vest", "cloth", "belt", w=-.6)
    f.arms("coat", "skin", to=36, cuff="coat_dark", w=-.2)
    f.mirror()
    f.over(("spine", "chest"), "coat", lambda i, j, k: not (j > 0 and abs(i + .5) < 4 + (k - 44) * .04) and not (k > 64 and abs(i + .5) < 5), up=True)
    f.skirt("coat", (14, 44), (0, -.6, 12.4, 9), (0, 0, 10.8, 7.6), slit=lambda i, j, k: j > 0 and abs(i + .5) < 4.4)
    for s in "RL":
        f.ragged("thigh_" + s, 14, 6, ("coat",))
    collar(f, "shirt", "skin", open_=62)
    buttons(f, "button", (46, 50, 54, 58))
    f.over(("chest",), "coat_dark", lambda i, j, k: k in (62, 63, 64, 65) and (j < 3 or abs(i + .5) > 5), up=True)
    f.box("hips", "iron", (9, 13), (6, 10), (28, 29))                      # the lantern at his belt
    f.box("hips", "glass", (10, 12), (7, 9), (29, 34))
    f.box("hips", "iron", (9, 13), (6, 10), (34, 36))
    f.box("hips", "iron", (10, 12), (7, 9), (36, 42))
    f.skull("skin", jaw=5, rx=7.8)
    f.eyes(sad=1.4, heavy=True)
    f.nose("skin_dark", big=2)
    f.on_front("head", "skin_dark", *((x, k) for x in (-1, 0) for k in (73, 74, 75)), out=2)
    smile(f, "line", up=0)
    for s in (1, -1):
        f.on_front("head", "line", *((f.side(s, x), k) for x, k in ((3, 74), (4, 73), (5, 72), (5, 71), (6, 74), (5, 70))))
        f.box("head", "hair", (f.side(s, 7) - (s < 0), f.side(s, 7) + (s > 0) + 1), (-4, 4), (68, 80))
        f.tuft("hair", (s * 7.5, 1, 71), (s * .3, .3, -.9), 9, 4)
    f.hair("hair", low=66, brow=84)
    f.strands("hair", ("hair_dark",))
    f.tube("head", "hat_dark", (83, 85), (0, 0, 14, 13), power=2.2)
    f.tube("head", "hat", (85, 101), (0, -.4, 8.6, 8.6), (1.4, -1.6, 9.4, 9), power=2.6)
    f.tube("head", "band", (85, 88), (0, -.4, 9.2, 9.2), power=2.6)
    f.box("head", "wax", (7, 10), (8, 11), (85, 91))
    f.box("head", "fire", (8, 9), (9, 10), (91, 94))
    f.stains("coat", "mud", 12, 2.4, lambda i, j, k: k < 34)
    f.stains("coat", "coat_dark", 22, 2.2)
    f.stains("coat", "coat_light", 12, 1.8)
    f.stains("boot", "mud", 10, 2)
    return f


def anima(dress, tone, seed, woman=False, apron=None, hat=None):
    """A soul: a person all of one light, who fades out towards the feet."""
    def make():
        h = [int(tone[n:n + 2], 16) for n in (0, 2, 4)]

        def mixed(k):
            return "".join(f"{max(0, min(255, round(c * k))):02x}" for c in h)
        f = Body({"a": mixed(.8), "b": mixed(.62), "c": mixed(1.0), "face": mixed(1.12), "eye": "20284a", "lit": "ffffff", "d": mixed(.45)},
                 ("eye", "lit", "face"), ("a", "b", "c", "face", "lit", "d"), seed=seed)
        f.legs("b", "b", "b", w=-.5)
        f.trunk("a", "b", "d", w=-2 if woman else 0, waist=1.4 if woman else 0)
        f.arms("a", "face", to=40, w=-.7 if woman else 0)
        f.mirror()
        f.bones["foot_R"], f.bones["foot_L"] = {}, {}
        if woman:
            f.skirt(lambda i, j, k: "b" if i % 5 == 0 else "a", (6, 43), (0, 0, 13, 11), (0, 0, 8.6, 6.4), thin=3)
            for s in "RL":
                f.ragged("thigh_" + s, 6, 14, ("a", "b"))
        else:
            for s in "RL":
                f.ragged("shin_" + s, 6, 12, ("b",))
        if apron:
            f.over((*TRUNK, "thigh_R", "thigh_L"), "c", lambda i, j, k: j > 0 and abs(i + .5) < 7 and 20 < k < 60)
        f.skull("face", jaw=5, rx=7.8, ears=not woman)
        for s in (1, -1):
            f.on_front("head", "eye", *((f.side(s, x), k) for x in (3, 4) for k in (75, 76, 77)))
        f.nose("c")
        f.on_front("head", "eye", (-1, 70), (0, 70))
        f.hair("b", low=62 if woman else 72, brow=83)
        if hat == "cap":
            f.tube("head", "d", (84, 90), (0, -.4, 9.8, 9.8), (0, -.4, 6, 6), power=2.6)
            f.box("head", "d", (-7, 7), (6, 13), (84, 86))
        elif hat == "veil":
            f.ball("head", "c", (0, -2, 78), (10.6, 10.6, 12), power=2.6, where=lambda i, j, k: j < 1 or k > 86)
        elif hat == "beard":
            f.tube("head", "b", (64, 72), (0, 5, 4, 3), (0, 4, 6.4, 5), power=2.6, where=lambda i, j, k: j > 3)
            f.on_front("head", "eye", (-1, 71), (0, 71))
        elif hat == "bun":
            f.ball("head", "b", (0, -6, 90), (4.6, 4.6, 4.4))
        return f
    make.__name__ = dress
    return make


def invitato(suit, suit_dark, shirt, accent, hair, seed, woman=False, bald=False, stout=0.0, trade="taxi"):
    """One of the caravan's travellers the fracture has spoilt for good: dressed for the road, black eyes, oil running out of them."""
    def make():
        f = Body({**DEAD, "skin": "b7a08c", "skin_dark": "937c6c", "suit": suit, "suit_dark": suit_dark, "shirt": shirt, "accent": accent,
                  "hair": hair, "oil": "17141a", "oil_light": "3b3550", "eye": "0b090d", "glint": "8a5cff", "sand": "c09a68",
                  "shoe": "2b2422", "lace": "4a403c", "strap": "5a4028", "brass": "b08a48", "metal": "8d8a86", "metal_dark": "55524f"},
                 ("eye", "glint"), ("glint",), seed=seed)
        w = stout + (-1.2 if woman else 0)
        f.legs("suit_dark", "shoe", "sole", top=14 if woman else 8, w=-.6 if woman else 0)
        f.trunk("suit", "suit", "suit_dark", w=w, belly=stout * 1.6, waist=1.4 if woman else 0)
        f.arms("suit", "skin", to=46 if woman else 36, cuff="suit_dark", w=-.6 if woman else stout * .3)
        f.mirror()
        # A jacket open on whatever is under it, short, with a belt.
        f.dye(TRUNK, "shirt", lambda i, j, k: j > 0 and abs(i + .5) < 1.5 + (k - 42) * .12, ("suit",))
        collar(f, "suit_dark", "shirt", open_=57)
        f.over(("hips",), "strap", lambda i, j, k: 41 <= k < 44)
        f.on_front("hips", "brass", (-1, 42), (0, 42), out=2)
        for s in (1, -1):
            f.on_front("spine", "suit_dark", *((f.side(s, x), k) for x in range(5, 9) for k in range(46, 51)), out=1)
        if trade == "tasche":                                           # pockets everywhere, and none of them the right one
            for s in (1, -1):
                f.on_front("chest", "suit_dark", *((f.side(s, x), k) for x in range(4, 9) for k in range(55, 61)), out=1)
                f.on_front("chest", "brass", (f.side(s, 6), 59), out=2)
                f.on_front("spine", "brass", (f.side(s, 6), 50), out=2)
        if trade in ("tasche", "cibo"):                                 # a bag across
            f.over(("spine", "chest"), "strap", lambda i, j, k: abs((i + .5) - (k - 52) * .8) < 1.4, up=True)
            f.box("hips", "strap", (-14, -9), (-5, 5), (30, 41))
            f.box("hips", "brass", (-15, -14), (-1, 1), (35, 38))
        if trade == "radio":                                            # the caravan's radio, hung on his chest
            for s in (1, -1):
                f.over(("chest",), "strap", lambda i, j, k, s=s: abs(i + .5 - s * 6) < 1.2 and k > 57, up=True)
            f.box("chest", "metal_dark", (-7, 7), (6, 12), (49, 58))
            f.box("chest", "metal", (-6, 0), (12, 13), (51, 57))
            for x in (2, 5):
                f.box("chest", "brass", (x - 1, x + 1), (12, 14), (54, 56))
            f.box("chest", "accent", (1, 6), (12, 13), (50, 52))
            f.box("chest", "metal", (6, 7), (8, 9), (58, 78))
        holes(f, (*TRUNK, *LEGS), ("suit",), "suit_dark", 8, 2.2)
        f.skull("skin", jaw=5.4 + stout * .3, rx=8 + stout * .2)
        for s in (1, -1):
            f.on_front("head", "eye", *((f.side(s, x), k) for x in range(2, 7) for k in range(75, 79)))
            f.on_front("head", "glint", (f.side(s, 4), 77))
            for x, low in ((2, 72), (3, 66), (4, 69), (6, 71)):        # what runs down from them
                f.on_front("head", "oil", *((f.side(s, x), k) for k in range(low, 75)))
        f.nose("skin_dark")
        f.on_front("head", "oil", *((x, k) for x in range(-3, 3) for k in (69, 70)))
        f.on_front("head", "oil", *((x, k) for x in (-1, 1) for k in (67, 68)))
        f.dye(("chest",), "oil", lambda i, j, k: j > 3 and noise(i, 7) < .3 and k > 50 + 10 * noise(i, 3))
        if not bald:
            f.hair("hair", low=60 if woman else 73, brow=83)
        else:
            f.both("head", "hair", (7, 9), (-6, 3), (74, 80))
        if woman:                                                       # a scarf against the sand, knotted under her chin
            f.ball("head", "accent", (0, -1.4, 79), (10.6, 10.4, 11.4), power=2.6, where=lambda i, j, k: j < 2 or k > 85)
            f.on_front("head", "accent", *((x, k) for x in range(-2, 2) for k in (62, 63)), out=1)
        elif trade == "taxi":                                           # the driver's cap
            f.tube("head", "suit_dark", (83, 86), (0, -.4, 9.8, 9.8), power=2.6)
            f.tube("head", "suit", (86, 91), (0, -.4, 11, 11), (0, -.4, 9.4, 9.4), power=2.6)
            f.box("head", "shoe", (-7, 7), (7, 14), (83, 85))
            f.box("head", "brass", (-2, 2), (10, 11), (86, 89))
        elif trade == "radio":                                          # earphones, that hear nothing
            f.tube("head", "metal_dark", (74, 91), (0, 0, 11, 11), power=2.6, where=lambda i, j, k: abs(j + .5) < 1.5 and (abs(i + .5) > 9 or k > 88))
            for s in (1, -1):
                f.box("head", "shoe", (8, 12) if s > 0 else (-12, -8), (-4, 4), (72, 81))
        f.stains("suit", "sand", 16, 2.4)
        f.stains("suit", "oil", 8, 2)
        f.stains("skin", "oil", 7, 1.4)
        f.stains("oil", "oil_light", 6, 1)
        return f
    return make


def moltiplicato():
    """A raider of the Moltiplicati, all copies of one man who came to the wedding by a road of his own: goggles,
    a tyre for a shoulder guard, and everybody's number painted on the chest."""
    f = villager({"skin": "b98863", "skin_dark": "96694a", "iris": "4a3a22", "lash": "2a1f18", "brow": "4b3524", "hair": "b8452c",
                  "hair_dark": "8a2f20", "leather": "5b4232", "leather_dark": "412e24", "tyre": "26262a", "tyre_light": "3d3d44",
                  "cloth": "8d7a5c", "cloth_dark": "6d5d45", "wrap": "b9a583", "metal": "8a8278", "rust": "94532f", "lens": "ffb24a",
                  "paint": "e8e0cc", "boot": "3c3029", "boot_dark": "2a211c"}, ("lens",), ("lens",), seed=231)
    f.legs("cloth", "boot", "boot_dark", "leather", top=14, w=.3)
    f.trunk("leather", "cloth", "leather_dark", w=.6)
    f.arms("skin", "skin", to=62, w=.4)
    f.mirror()
    for s in "RL":
        f.over(("forearm_" + s,), lambda i, j, k: "wrap" if k % 3 else "cloth_dark", lambda i, j, k: 34 <= k < 45)
        f.over(("thigh_" + s,), "leather_dark", lambda i, j, k: 30 <= k < 32)
    f.ball("upper_arm_L", lambda i, j, k: "tyre_light" if (j + k) % 4 == 0 else "tyre", (-14.4, 0, 60), (6, 6.6, 6), power=2.8)
    f.cut("upper_arm_L", lambda i, j, k: i < -19 and math.hypot(j + .5, k - 60) < 2.4)
    for k, row in enumerate(("###", "..#", "###", "#..", "###")):        # his number
        for x, ch in enumerate(row):
            if ch == "#":
                f.on_front("chest", "paint", (1 - x * 2, 62 - k * 1), (0 - x * 2, 62 - k * 1))
    f.over(("spine", "chest"), "rust", lambda i, j, k: abs(k - 50 - (i + .5) * .9) < 1.4)
    f.skirt(lambda i, j, k: "cloth_dark" if i % 3 == 0 else "cloth", (22, 41), (0, -1, 11.6, 8.4), (0, 0, 10.8, 7.4), slit=lambda i, j, k: j > 0)
    for s in "RL":
        f.ragged("thigh_" + s, 22, 8, ("cloth", "cloth_dark"))
    f.skull("skin", jaw=6)
    f.eyes(sad=-1.5)
    f.nose("skin_dark", big=1)
    f.tube("head", "leather_dark", (77, 80), (0, 0, 9.4, 9), power=4)
    for s in (1, -1):
        f.on_front("head", "metal", *((f.side(s, x), k) for x in range(1, 8) for k in range(75, 81)), out=1)
        f.on_front("head", "lens", *((f.side(s, x), k) for x in range(2, 7) for k in range(76, 80)), out=1)
    f.over(("head",), "wrap", lambda i, j, k: 66 <= k < 73)              # a scarf over the mouth
    f.dye(("head",), "cloth_dark", lambda i, j, k: k % 3 == 0 and k < 73, ("wrap",))
    for n in range(12):                                                  # the crest
        f.tuft("hair", (-.5, 8 - n * 1.5, 86 - (n > 8) * 2), (0, .1 - n * .06, 1), 9 - abs(n - 4) * .4, 4, tip="hair_dark")
    f.stains("leather", "leather_dark", 16, 2)
    f.stains("cloth", "cloth_dark", 14, 2)
    f.stains("skin", "skin_dark", 14, 1.6)
    return f


def abitante():
    """Somebody who lives in the wasteland and has come to see the race: a wide hat of scrap, a gas mask, a poncho made of
    a road sign's sheeting, and tins of paint that are bombs on a belt across the chest."""
    f = villager({"skin": "8f6a4c", "skin_dark": "735238", "iris": "4a3a22", "lash": "2a1f18", "brow": "4b3524", "hair": "5a4a3a",
                  "hair_dark": "3f3327", "poncho": "4f8a80", "poncho_dark": "386860", "stripe": "e0b23c", "cloth": "9a8258", "cloth_dark": "786543",
                  "leather": "5b4232", "leather_dark": "412e24", "metal": "a19a8c", "metal_dark": "6d675c", "rust": "94532f", "lens": "8fe6c8",
                  "rubber": "2b2b30", "rubber_light": "44444c", "tin": "c0452e", "tin_dark": "8d3020", "wrap": "b9a583", "boot": "4a3a2c",
                  "boot_dark": "32271d"}, ("lens",), ("lens",), seed=247)
    f.legs("cloth", "boot", "boot_dark", "leather", top=12, w=.2)
    f.trunk("cloth", "cloth", "leather_dark", w=.3)
    f.arms("cloth", "skin", to=44, w=.3)
    f.mirror()
    for s in "RL":
        f.over(("forearm_" + s,), lambda i, j, k: "wrap" if k % 3 else "cloth_dark", lambda i, j, k: 34 <= k < 44)
    # The poncho: over the shoulders and down to the hips, longer behind, with its yellow stripe.
    cape = (lambda i, j, k: "stripe" if 47 <= k < 50 or (i + k) % 11 == 0 and k > 58 else "poncho_dark" if noise(i // 2, j // 2, k // 4) < .25 else "poncho")
    f.tube("chest", cape, (52, 66), (0, -.2, 13.6, 9.2), (0, -.4, 7.4, 6))
    f.tube("spine", cape, (42, 53), (0, -.2, 13.8, 9.6), (0, -.2, 13.4, 9.2), where=lambda i, j, k: math.hypot((i + .5) / 13, (j + .5) / 9) > .84)
    for s, x in (("R", 1), ("L", -1)):
        f.ball("upper_arm_" + s, cape, (13.6 * x, 0, 59), (5.4, 6, 6.4))
    f.ragged("spine", 42, 7, ("poncho", "poncho_dark", "stripe"))
    # Tins on a belt, from a shoulder to the other hip.
    for n in range(4):
        x, k = 7 - n * 5, 62 - n * 5
        f.box("chest" if k > 54 else "spine", "tin" if n % 2 == 0 else "tin_dark", (x - 2, x + 2), (9, 13), (k - 3, k + 2))
        f.box("chest" if k > 54 else "spine", "metal", (x - 2, x + 2), (9, 13), (k + 2, k + 3))
    f.over(("chest", "spine"), "leather_dark", lambda i, j, k: abs(k - 55 - (i + .5) * .95) < 1.5 and j > 0)
    f.skull("skin", jaw=6)
    f.hair("hair", low=70, brow=84)
    # The mask: two round glasses and a tin for a mouth.
    f.over(("head",), "rubber", lambda i, j, k: 64 <= k < 82 and j > 1)
    for s in (1, -1):
        for x in range(1, 8):
            for k in range(74, 82):
                r = math.hypot(x + .5 - 4.4, k + .5 - 78)
                if r < 3.8:
                    f.on_front("head", "metal_dark" if r > 2.6 else "lens", (f.side(s, x), k), out=1)
    f.tube("head", "rubber_light", (66, 73), (0, 10, 3.4, 4.4))
    f.box("head", "metal", (-3, 3), (13, 15), (67, 72))
    f.box("head", "metal_dark", (-1, 1), (15, 16), (68, 71))
    # The hat: a hubcap with a brim of sheet metal.
    f.tube("head", lambda i, j, k: "rust" if noise(i // 2, j // 2, 3) < .3 else "metal_dark", (85, 87), (0, 0, 15.4, 15), (0, 0, 14.6, 14.2))
    f.tube("head", lambda i, j, k: "metal" if (i + j) % 5 else "metal_dark", (87, 92), (0, 0, 9.6, 9.6), (0, 0, 6.4, 6.4))
    f.stains("poncho", "poncho_dark", 14, 2)
    f.stains("cloth", "cloth_dark", 14, 2)
    f.stains("metal", "rust", 10, 1.6)
    return f


def meccanico():
    """The mechanic of the overturned plane: round, a flight cap, a beard that oil has settled in, a spanner in the belt."""
    f = villager({"skin": "9d6b48", "skin_dark": "7d5237", "iris": "35506b", "lash": "20150f", "brow": "d8d2c4", "hair": "d8d2c4",
                  "hair_dark": "a9a294", "overall": "4a6a86", "overall_dark": "35506a", "overall_light": "6485a2", "shirt": "c9b48c",
                  "shirt_dark": "a9946c", "cap": "6f4a2e", "cap_dark": "523520", "lens": "9fe0e8", "metal": "b3aa98", "metal_dark": "7d766a",
                  "oil": "2a2628", "boot": "4a3a2c", "boot_dark": "33271d", "red": "b8402e"}, ("lens",), ("lens",), seed=232)
    f.legs("overall", "boot", "boot_dark", "overall_dark", top=11, w=.6)
    f.trunk("overall", "overall", "overall_dark", w=1.2, d=1, belly=4)
    f.arms("shirt", "skin", to=46, cuff="shirt_dark", w=.6)
    f.mirror()
    f.dye(("spine", "chest"), "shirt", lambda i, j, k: k > 56 or abs(i + .5) > 8.5 and k > 48, ("overall",))
    for s in (1, -1):
        f.over(("chest",), "overall_dark", lambda i, j, k, s=s: abs(i + .5 - s * 5.5) < 1.6 and k > 55, up=True)
        f.on_front("chest", "brass", (f.side(s, 5), 57), out=2)
    f.on_front("spine", "overall_light", *((x, k) for x in range(-5, 5) for k in range(48, 54)), out=1)
    f.on_front("spine", "red", *((x, k) for x in (2, 3) for k in range(52, 57)), out=2)          # a rag
    f.box("hips", "metal", (10, 12), (3, 6), (30, 43))                   # the spanner
    f.box("hips", "metal", (9, 13), (2, 7), (43, 45))
    f.box("hips", "metal_dark", (9, 10), (2, 7), (45, 48))
    f.box("hips", "metal_dark", (12, 13), (2, 7), (45, 48))
    f.skull("skin", jaw=6.4, rx=8.6)
    f.eyes(sad=.3)
    f.nose("skin_dark", big=1)
    f.tube("head", "hair", (62, 73), (0, 5.4, 5, 3.4), (0, 3.4, 8, 6), power=2.6, where=lambda i, j, k: j > 2 and not (k > 69 and abs(i + .5) < 3 and j > 6))
    f.on_front("head", "hair", *((x, 72) for x in range(-5, 5)), out=1)
    f.strands("hair", ("hair_dark",))
    f.ball("head", "cap", (0, -.6, 80), (10.2, 10, 11), power=2.8, where=lambda i, j, k: (j < 4 or k > 83) and k > 68 and not (j > 1 and k < 76))
    f.tube("head", "cap_dark", (82, 84), (0, -.4, 10.8, 10.6), power=3)
    for s in (1, -1):
        f.on_front("head", "metal", *((f.side(s, x), k) for x in range(1, 8) for k in range(84, 90)), out=1)
        f.on_front("head", "lens", *((f.side(s, x), k) for x in range(2, 7) for k in range(85, 89)), out=1)
    f.stains("overall", "oil", 14, 2.2)
    f.stains("overall", "overall_dark", 16, 2)
    f.stains("shirt", "oil", 7, 1.6)
    f.stains("hair", "oil", 5, 1.4)
    f.stains("skin", "oil", 5, 1.2)
    return f


def in_fist(f):
    """Made standing, its length up: laid along the way a tool leaves the fist (-z of a held model), k to -ahead."""
    f.bones = {b: {(i, -k - 1, j): v for (i, j, k), v in cells.items()} for b, cells in f.bones.items()}
    return f


def chiave():
    """The spanner, held."""
    f = Body({"steel": "a8a294", "steel_dark": "7a7468", "red": "a83c2c", "red_dark": "7d2b20"}, (), (), seed=233)
    f.box("a", lambda i, j, k: "red_dark" if k % 4 == 0 else "red", (-2, 2), (-1, 1), (-8, 8))
    f.box("a", "steel", (-1, 1), (-1, 1), (8, 26))
    for i in range(-6, 6):
        for k in range(24, 38):
            r = math.hypot(i + .5, k - 30.5)
            if r < 6 and not (abs(i + .5) < 2.4 and k > 30):
                f.box("a", "steel_dark" if r > 5 else "steel", (i, i + 1), (-1, 2), (k, k + 1))
    return in_fist(f)


def foglio():
    """A sheet of the guests' list, held up to be read: names in ink, two of them ticked in red."""
    f = Body({"paper": "f4e8ca", "paper_dark": "d9c9a2", "ink": "604c4c", "red": "ba3c36"}, (), (), seed=245)
    f.box("a", lambda i, j, k: "paper_dark" if noise(i // 2, k // 2) < .16 else "paper", (-8, 8), (0, 1), (-4, 18))
    for k, long in ((14, 9), (11, 7), (8, 10), (5, 6), (2, 8)):
        f.box("a", "ink", (6 - long, 6), (0, 1), (k, k + 1))
    for k in (11, 5):
        f.box("a", "red", (-7, -5), (0, 1), (k, k + 2))
    f.cut("a", lambda i, j, k: (i, k) in ((-8, 17), (-8, 16), (-7, 17), (7, -4), (7, -3)))      # a corner torn off
    return in_fist(f)


def cartellino():
    """The gravedigger's tag: a card with a name on it, hanging from a red thread."""
    f = Body({"paper": "eee4ce", "paper_dark": "d2c4a6", "ink": "6e3c78", "pale": "96829a", "thread": "be3c5a", "hole": "5a4650"},
             (), (), seed=246)
    f.box("a", lambda i, j, k: "paper_dark" if noise(i // 2, k // 2) < .16 else "paper", (-9, 9), (0, 1), (-3, 9))
    f.box("a", "ink", (-5, 6), (0, 1), (4, 5))
    f.box("a", "pale", (-2, 6), (0, 1), (1, 2))
    f.cut("a", lambda i, j, k: abs(i + .5) > 8 and k in (-3, 8))
    f.box("a", "hole", (-1, 1), (0, 1), (7, 8))
    for i, k in ((0, 8), (0, 9), (1, 10), (2, 11), (2, 12), (1, 13), (0, 14), (-1, 14), (-2, 13), (-3, 12), (-3, 11), (-2, 10), (-1, 9)):
        f.put("a", "thread", (i, 1, k))
    return in_fist(f)


def fede():
    """The wedding ring, much bigger than a finger's, so that a hand shows it: gold, with a clear stone."""
    f = Body({"gold": "f6c654", "gold_dark": "c08c34", "gold_light": "ffe596", "stone": "dcf4fa", "stone_dark": "9ccbdc"}, (), (),
             seed=247)
    for i in range(-9, 9):
        for k in range(-3, 15):
            r = math.hypot(i + .5, k - 5.5)
            if 6 < r < 9:
                col = "gold_light" if r > 8 and i < 0 and k > 5 else "gold_dark" if r < 7 else "gold"
                f.box("a", col, (i, i + 1), (-2, 2), (k, k + 1))
    f.box("a", "gold_dark", (-3, 3), (-2, 2), (14, 16))
    f.ball("a", lambda i, j, k: "stone_dark" if (i + j + k) % 3 == 0 else "stone", (0, 0, 18), (3.4, 2.6, 3.2))
    return in_fist(f)


def chiave_cripta():
    """The key of the crypt, as long as a hand: pale gold, a red stone in its ring, its bit two teeth."""
    f = Body({"gold": "e2c698", "gold_dark": "c4a16c", "gold_light": "f8ecd0", "stone": "e63c64", "stone_dark": "a82848"}, (), (), seed=248)
    metal = (lambda i, j, k: "gold_light" if i < -4 or (i == -1 and k > 8) else "gold_dark" if noise(i, j, k // 2) < .22 else "gold")
    for i in range(-8, 8):
        for k in range(-7, 9):
            r = math.hypot(i + .5, k - .5)
            if 4.6 < r < 7.8:
                f.box("a", metal, (i, i + 1), (-1, 1), (k, k + 1))
    f.box("a", "gold_dark", (-1, 1), (-1, 1), (-5, 6))
    f.ball("a", lambda i, j, k: "stone_dark" if i + k < -1 else "stone", (0, 0, .5), (2.8, 1.8, 2.8))
    f.box("a", "gold_dark", (-2, 2), (-2, 2), (8, 10))
    f.box("a", metal, (-1, 1), (-1, 1), (10, 30))
    f.box("a", "gold_dark", (1, 7), (-1, 1), (27, 30))
    f.box("a", "gold_dark", (1, 6), (-1, 1), (21, 24))
    return in_fist(f)


def pala(blade, edge):
    """The gravedigger's shovel, as it is held: the origin in the fist."""
    def make():
        f = Body({"wood": "7a5a48", "wood_dark": "5c4236", "iron": blade, "edge": edge, "earth": "4b3b3f"}, (), (), seed=221)
        f.box("a", lambda i, j, k: "wood_dark" if noise(i, j, k // 3) < .3 else "wood", (-1, 1), (-1, 1), (-14, 26))
        f.box("a", "wood_dark", (-4, 4), (-1, 1), (-16, -14))
        f.box("a", "iron", (-1, 1), (-2, 2), (24, 30))
        for k in range(28, 45):
            half = 6 if k < 38 else 6 - (k - 38) * .8
            for i in range(-6, 6):
                if abs(i + .5) < half:
                    f.put("a", "edge" if abs(i + .5) > half - 1.2 or k > 42 else "iron", (i, 1 if abs(i + .5) > 3 else 0, k))
        f.stains("iron", "earth", 3, 1.8)
        return in_fist(f)
    return make


def promessa():
    """The bride's greatsword: a long pale blade, for a guard two hands that nearly meet, a wedding ring where they
    would, and the strip of a veil knotted under the pommel."""
    f = Body({"steel": "b4aec6", "edge": "ece6ff", "fuller": "5b5276", "gold": "d6ac60", "gold_dark": "96713a", "grip": "5c283e",
              "grip_dark": "431c2d", "veil": "e6deea"}, (), (), seed=240)
    f.box("a", lambda i, j, k: "grip_dark" if (k + i) % 4 == 0 else "grip", (-1, 1), (-1, 1), (-12, 8))
    f.box("a", "gold", (-2, 2), (-2, 2), (-15, -12))
    for k in range(-24, -15):
        f.put("a", "veil", (round(1.5 * math.sin(k * .7)), 0, k))
        f.put("a", "veil", (round(1.5 * math.sin(k * .7)) - 1, 0, k))
    for i in range(-11, 11):
        lift = round((abs(i + .5) / 11) ** 2 * 4)
        f.box("a", "gold" if abs(i + .5) < 8 else "gold_dark", (i, i + 1), (-1, 1), (8 + lift, 11 + lift))
    for i in range(-4, 4):
        for k in range(10, 18):
            if 2.4 < math.hypot(i + .5, k - 13.5) < 4:
                f.box("a", "gold", (i, i + 1), (-2, 2), (k, k + 1))
    for k in range(12, 68):
        half = 4.0 if k < 20 else 3.4 if k < 58 else 3.4 * (68 - k) / 10
        for i in range(-4, 4):
            if abs(i + .5) < half + .3:
                f.put("a", "fuller" if abs(i + .5) < 1 and 18 < k < 50 else "edge" if abs(i + .5) > half - 1 else "steel", (i, 0, k))
                if abs(i + .5) < half - 1:
                    f.put("a", "fuller" if abs(i + .5) < 1 and 18 < k < 50 else "steel", (i, -1, k))
    return in_fist(f)


def sasso():
    f = Body({"rock": "6a6680", "rock_dark": "4b4760", "rock_light": "8a86a0"}, (), (), seed=222)
    f.ball("a", "rock", (0, 0, 0), (6, 5, 5), power=2.6)
    f.stains("rock", "rock_dark", 6, 2)
    f.stains("rock", "rock_light", 5, 1.6)
    return f


# --- the Novelli
# What shows on them once they are half undone: the colours a sound one has in the same places. The two
# bodies are cube for cube the same, so the wounded one is only another picture (tools/make_fight_clips.py).
CRACKS = {"crack": "cfc8c4", "crack_deep": "ece8ea"}


def novello(broken=False):
    """The groom of the dead pair: tails, an ivory waistcoat, a tall hat that has lost its lid."""
    def make():
        f = Body({**BONES, "coat": "3d3950", "coat_dark": "2b2839", "coat_light": "625c7c", "vest": "d9cfbd", "vest_dark": "b3a893",
                  "gold": "d6ac60", "tie": "f0ebe2", "band": "7c2440", "rose": "c23a5c", "leaf": "5d7a58", "trouser": "625d74",
                  "trouser_dark": "4b475b", **({"crack": "a040ff", "crack_deep": "e2b8ff", "tear": "a040ff"} if broken else {**CRACKS, "tear": "3d3950"})},
                 ("eye", "glint"), ("eye", "glint"), seed=251)
        bone_body(f)
        coat = (lambda i, j, k: "tear" if noise(i // 2, k // 3, 31) < .13 else "coat_dark" if noise(i // 2, j // 2, k // 4) < .25 else "coat")
        front = lambda i, j, k: j > 0 and abs(i + .5) < 1.6 + (66 - k) * .22                  # noqa: E731
        f.tube("chest", coat, (54, 66), (0, -.4, 11, 7.2), (0, -.4, 8.6, 5.8), where=lambda i, j, k: not front(i, j, k))
        f.tube("spine", coat, (43, 55), (0, -.4, 9.2, 6.4), (0, -.4, 10.6, 7), where=lambda i, j, k: not front(i, j, k))
        f.tube("chest", "vest", (55, 63), (0, 0, 9, 6.6), (0, 0, 7.4, 5.4), where=lambda i, j, k: front(i, j, k) and noise(i // 2, k // 2, 7) < .9)
        f.tube("spine", "vest", (43, 55), (0, 0, 8.2, 6), (0, 0, 9, 6.6), where=lambda i, j, k: front(i, j, k) and noise(i // 2, k // 2, 8) < .86)
        for k in (46, 50, 54):
            f.on_front("spine", "gold", (0, k), out=1)
        for s in (1, -1):                                                     # lapels
            f.on_front("chest", "coat_light", *((f.side(s, x), k) for k in range(55, 65) for x in range(2 + (64 - k) // 4, 5 + (64 - k) // 3)), out=1)
        f.on_front("chest", "tie", *((x, k) for x in (-4, -3, 2, 3) for k in (63, 64, 65)), *((x, 64) for x in (-2, -1, 0, 1)), out=2)
        f.on_front("chest", "rose", *((x, k) for x in (-8, -7) for k in (59, 60)), (-6, 60), out=2)
        f.on_front("chest", "leaf", (-7, 58), (-8, 58), out=2)
        for s, x in (("R", 13), ("L", -13)):
            f.tube("upper_arm_" + s, coat, (46, 63), (x, 0, 3.5, 3.7), (x, 0, 3.9, 4.2))
        f.tube("forearm_R", coat, (37, 48), (13, 0, 3.3, 3.5), (13, 0, 3.5, 3.7))
        f.tube("forearm_R", "tie", (35, 37), (13, 0, 3.2, 3.4))
        f.ragged("upper_arm_L", 46, 6, ("coat", "coat_dark", "tear"))          # that sleeve is gone
        f.tube("hips", "trouser", (36, 44), (0, 0, 9.4, 6.2), (0, 0, 9, 6))
        for s, x in (("R", 5), ("L", -5)):
            stripe = (lambda i, j, k: "trouser_dark" if i % 3 == 0 else "trouser")
            f.tube("thigh_" + s, stripe, (20, 38), (x, 0, 3.6, 3.8), (x, 0, 4.4, 4.8))
        f.tube("shin_R", stripe, (6, 21), (5, 0, 3.4, 3.6), (5, 0, 3.6, 3.8))
        f.ragged("thigh_L", 20, 6, ("trouser", "trouser_dark"))
        f.skirt(coat, (12, 44), (0, -3, 9, 7), (0, -.4, 9.8, 6.6), thin=1.6, where=lambda i, j, k: j < -1 and abs(i + .5) > (44 - k) * .06)
        for s in "RL":
            f.ragged("thigh_" + s, 12, 8, ("coat", "coat_dark"))
        skull(f, "bone", "bone_dark", "bone_light", "eye", "glint")
        f.tube("head", "coat", (86, 88), (1, -.6, 12, 11.6), power=2.4)                     # the hat, a little over one eye
        f.tube("head", "coat", (88, 103), (1, -.6, 7.8, 7.8), (1.6, -.6, 8.6, 8.6), power=2.4,
               where=lambda i, j, k: k < 98 + 5 * noise(i // 2, j // 2, 5) and math.hypot(i - .5, j + .1) > 6)
        f.tube("head", "coat_dark", (88, 90), (1, -.6, 7, 7), power=2.4)
        f.tube("head", "band", (88, 91), (1, -.6, 8.4, 8.4), power=2.4)
        f.stains("bone", "crack", 16, 1.5)
        f.stains("bone_light", "crack_deep", 10, 1.2)
        f.stains("bone", "bone_dark", 24, 1.3)
        claws(f, "bone_dark", 2)
        return f
    make.__name__ = "novello"
    return make


def novella(broken=False):
    """The bride of the dead pair: a wide gown gone to rags at the hem, a crown of dry roses, the veil down her back."""
    def make():
        f = Body({**BONES, "gown": "d8cfd2", "gown_dark": "b3a7b2", "gown_light": "f2ecec", "lace": "fbf7f4", "sash": "8f3a5c",
                  "sash_dark": "6b2843", "rose": "b8476a", "rose_dark": "7d2c48", "leaf": "5d7a58", "veil": "ddd8ee", "veil_dark": "b9b3d4",
                  "pearl": "fffaf2", **({"crack": "a040ff", "crack_deep": "e2b8ff", "tear": "2a1838"} if broken else {**CRACKS, "tear": "c9bfc6"})},
                 ("eye", "glint"), ("eye", "glint"), seed=252)
        bone_body(f, k=.9)
        cloth = (lambda i, j, k: "tear" if noise(i // 2, j // 2, k // 4) < .11 else "gown_dark" if i % 5 == 0 else
                 "gown_light" if i % 5 == 2 and noise(i, j) < .6 else "gown")
        f.tube("spine", cloth, (43, 55), (0, 0, 7.4, 5.6), (0, 0, 8.6, 6.2), where=lambda i, j, k: noise(i // 2, k // 2, 12) < .93)
        f.tube("chest", cloth, (54, 62), (0, 0, 9, 6.6), (0, 0, 8.6, 5.8), where=lambda i, j, k: k < 60 - abs(abs(i + .5) - 4) * -.3 and noise(i // 2, k // 2, 13) < .95)
        for s in (1, -1):
            f.on_front("chest", "lace", *((f.side(s, x), 60 + (x == 4)) for x in range(1, 8)), out=1)
            f.on_front("chest", "pearl", *((f.side(s, x), 63 - (x < 3) - (x < 2)) for x in (1, 3, 5)), out=1)
        f.skirt(cloth, (4, 45), (0, -.5, 16.5, 15), (0, 0, 7.8, 5.8), thin=2.4, fold=1.0)
        for s in "RL":
            f.ragged("thigh_" + s, 4, 15, ("gown", "gown_dark", "tear"))
        f.over(("hips", "spine"), "sash", lambda i, j, k: 42 <= k < 46)
        for i, k in ((-3, 0), (-2, 1), (-1, 0), (1, 0), (2, 1), (3, 0)):                      # the bow behind
            f.box("hips", "sash", (i, i + 1), (-9, -7), (41 + k, 45 + k))
        f.box("hips", "sash_dark", (-2, 0), (-10, -8), (26, 42))
        f.box("hips", "sash", (1, 3), (-10, -8), (30, 42))
        for s, x in (("R", 13), ("L", -13)):
            f.ball("upper_arm_" + s, cloth, (x, 0, 59), (4.6, 4.8, 4.4))
        f.tube("forearm_R", "lace", (33, 46), (13.4, 0, 2.7, 2.7), (13.2, 0, 3, 3))           # one long glove left
        f.box("hand_R", "lace", (12, 16), (-2, 3), (30, 34))
        f.box("hand_L", "sash", (-14, -13), (-1, 0), (27, 28))
        skull(f, "bone", "bone_dark", "bone_light", "eye", "glint", rx=7.6)
        f.tube("head", "veil_dark", (80, 88), (0, -2, 9.4, 8.8), (0, -2, 7.4, 7), power=2.4, where=lambda i, j, k: j < 0)
        veil = (lambda i, j, k: "veil_dark" if i % 4 == 0 else "veil")
        f.ball("head", veil, (0, -2.4, 79), (10.4, 10, 11.4), power=2.5, where=lambda i, j, k: j < -2 or k > 87 and j < 3)
        f.tube("chest", veil, (44, 68), (0, -9, 11.4, 2.2), (0, -7.6, 9.4, 2.8), where=lambda i, j, k: noise(i // 2, k // 5, 3) < .9)
        f.tube("spine", veil, (34, 45), (0, -10.4, 12.4, 1.8), (0, -9, 11.4, 2.2), where=lambda i, j, k: k > 34 + 8 * noise(i // 2, 1, 4))
        for n in range(13):
            a = math.pi * (n / 12) - .0
            x, y = 8.4 * math.cos(a), 7.6 * math.sin(a) - .6
            f.ball("head", "rose" if n % 3 == 0 else "leaf" if n % 3 == 1 else "rose_dark", (x, y, 87.4 + (n % 3 == 0) * .6), (1.9, 1.9, 1.8))
        f.stains("bone", "crack", 16, 1.5)
        f.stains("bone_light", "crack_deep", 10, 1.2)
        f.stains("bone", "bone_dark", 20, 1.3)
        claws(f, "bone_dark", 2)
        return f
    make.__name__ = "novella"
    return make


def mano():
    """What the one left alone fights with: the other's arm, the hand open and the ring still on it."""
    f = Body({**BONES, "gold": "ffcf6a", "soul": "b46cff"}, ("gold", "soul"), ("gold", "soul"), seed=253)
    f.box("a", "bone", (-1, 1), (0, 2), (-6, 26))
    f.box("a", "bone_dark", (0, 1), (-2, -1), (-5, 26))
    f.ball("a", "bone_light", (0, 0, -7), (2.6, 2.6, 2.4))
    f.ball("a", "bone_light", (0, 0, 26), (2.4, 2.4, 2))
    f.box("a", "bone", (-3, 3), (-1, 1), (27, 34))
    for i, high in ((-3, 41), (-1, 44), (1, 43), (3, 40)):
        f.box("a", "bone_light", (i - 1, i), (-1, 1), (34, high))
        f.box("a", "bone_dark", (i - 1, i), (-1, 1), (37, 38))
        f.box("a", "bone_dark", (i - 1, i), (0, 2), (high - 2, high))
    f.box("a", "bone_light", (3, 6), (-1, 1), (29, 31))
    f.box("a", "bone_light", (5, 6), (-1, 1), (31, 34))
    f.box("a", "gold", (0, 1), (-2, 2), (35, 37))
    f.box("a", "gold", (-1, 2), (1, 2), (35, 37))
    f.stains("bone", "soul", 5, 1.2)
    return in_fist(f)


def at(game, name):
    return f"games/{game}/mods/{game}/{name}"


SPOSI = {
    "sposi_scheletro": {"make": scheletro, "model": at("cimitero", "scheletro")},
    "sposi_scudiero": {"make": scudiero, "model": at("cimitero", "scudiero"), "size": .0215},
    "sposi_novello": {"make": novello(), "model": at("cimitero", "novello")},
    "sposi_novello_rotto": {"make": novello(True), "model": at("cimitero", "novello_rotto")},
    "sposi_novella": {"make": novella(), "model": at("cimitero", "novella"), "size": .0192},
    "sposi_novella_rotta": {"make": novella(True), "model": at("cimitero", "novella_rotta"), "size": .0192},
    "sposi_mano": {"make": mano, "model": at("cimitero", "mano_held"), "rigid": True},
    "sposi_spettro": {"make": spettro, "model": at("cimitero", "spettro")},
    "sposi_gargoyle": {"make": gargoyle, "model": at("cimitero", "gargoyle")},
    "sposi_sposa": {"make": sposa_pietra, "model": at("cimitero", "sposa_pietra")},
    "sposi_becchino": {"make": becchino, "model": at("cimitero", "becchino"), "keep": TOOLS, "size": .0205},
    "sposi_pala": {"make": pala("6f6a7c", "a5a0b4"), "model": at("cimitero", "pala_held"), "rigid": True},
    "sposi_pala_affilata": {"make": pala("8f8aa8", "d8b8ff"), "model": at("cimitero", "pala_affilata_held"), "rigid": True},
    "sposi_promessa": {"make": promessa, "model": at("cimitero", "promessa_held"), "rigid": True},
    "sposi_sasso": {"make": sasso, "model": at("cimitero", "sasso"), "rigid": True},
    "sposi_fabbro": {"make": anima("fabbro", "86c8ff", 211, apron=True, hat="beard"), "model": at("cimitero", "anima_fabbro"), "keep": TOOLS},
    "sposi_moglie": {"make": anima("moglie", "a8d8ff", 212, True, hat="veil"), "model": at("cimitero", "anima_moglie"), "keep": TOOLS},
    "sposi_campanaro": {"make": anima("campanaro", "90b8ff", 213, hat="cap"), "model": at("cimitero", "anima_campanaro"), "keep": TOOLS},
    "sposi_sarta": {"make": anima("sarta", "b8c8ff", 214, True, apron=True, hat="bun"), "model": at("cimitero", "anima_sarta"), "keep": TOOLS},
    "sposi_zio": {"make": invitato("5a6a70", "3d494e", "cfc6b8", "8d2f3a", "8a857e", 241, bald=True, stout=1.6), "model": at("wasteland", "invitato_zio")},
    "sposi_testimone": {"make": invitato("6f6a48", "4d4a32", "b8a888", "c9a24a", "3a2a20", 242, trade="tasche"), "model": at("wasteland", "invitato_testimone")},
    "sposi_cugina": {"make": invitato("8a5a3c", "4a4650", "c8b89c", "3f7f7a", "6a3a22", 243, woman=True, trade="cibo"), "model": at("wasteland", "invitato_cugina")},
    "sposi_parroco": {"make": invitato("4a5a44", "34402f", "a89c84", "d86a2c", "5a544c", 244, trade="radio"), "model": at("wasteland", "invitato_parroco")},
    "sposi_moltiplicato": {"make": moltiplicato, "model": at("wasteland", "moltiplicato")},
    "sposi_abitante": {"make": abitante, "model": at("wasteland", "abitante")},
    "sposi_meccanico": {"make": meccanico, "model": at("wasteland", "meccanico"), "keep": TOOLS},
    "sposi_foglio": {"make": foglio, "model": at("wasteland", "lista_held"), "rigid": True, "size": .008},
    "sposi_cartellino": {"make": cartellino, "model": at("cimitero", "cartellino_held"), "rigid": True, "size": .009},
    "sposi_fede": {"make": fede, "model": at("wasteland", "fede_held"), "rigid": True, "size": .0065},
    "sposi_fede_di_lei": {"make": fede, "model": at("cimitero", "fede_held"), "rigid": True, "size": .0065},
    "sposi_chiave_cripta": {"make": chiave_cripta, "model": at("cimitero", "chiave_held"), "rigid": True, "size": .009},
    "sposi_chiave": {"make": chiave, "model": at("wasteland", "chiave_held"), "rigid": True},
}
