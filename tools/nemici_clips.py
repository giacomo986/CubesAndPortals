"""How the enemies of the two worlds of the bride and the groom move (tools/make_nemici.py): poses by hand, as those of
tools/make_fight_clips.py and in its terms. A clip that goes round ends as it begins."""
import math

from make_fight_clips import AL, AR, CHEST, DEAD, FL, FR, HEAD, HIPS, HL, HR, PLAYER, SCYTHE, SHOVEL, SL, SOUL, SPINE, SR, TL, TR, legs, pose

FALLS = {k: DEAD[k] for k in ("stagger", "airborne", "down", "rise")}
KNEEL = {TR: (86,), SR: (-86,), TL: (4,), SL: (-104,), "low": .36}
KNEES = {TR: (10,), SR: (-100,), TL: (10,), SL: (-100,), "low": .38}


def loop(long, poses):
    """Those poses, evenly, and the first again."""
    poses = [*poses, poses[0]]
    return [(round(long * n / (len(poses) - 1), 3), p) for n, p in enumerate(poses)]


def step(long, arms, wide=26, low=.03, bob=.04, **more):
    """A pace with each foot, the body lowest as the foot comes down."""
    return loop(long, [pose(legs(wide, -wide, low + bob), arms, **more), pose({TR: (4,), SR: (-6,), TL: (14,), SL: (-52,), "low": low}, arms, **more),
                       pose(legs(-wide, wide, low + bob), arms, **more), pose({TL: (4,), SL: (-6,), TR: (14,), SR: (-52,), "low": low}, arms, **more)])


def falls(low, last, long=.7, **more):
    """An end of one's own: down, and there it stays."""
    return [(0, pose(legs(6, -6))), (long * .45, pose(KNEES, last, **more)), (long, pose({TR: (30,), SR: (-60,), TL: (24,), SL: (-70,), "low": low}, last, **more)),
            (long + .9, pose({TR: (30,), SR: (-60,), TL: (24,), SL: (-70,), "low": low}, last, **more))]


FACE_DOWN = {HIPS: (-84,), HEAD: (20,), AR: (120, 0, 30), AL: (130, 0, -36), FR: (30,), FL: (20,)}

# ------------------------------------------------------------- the cemetery
LOAD = {AR: (128, 0, 16), FR: (48,), AL: (128, 0, -16), FL: (48,), SPINE: (-4,)}
HEAVE = {AR: (166, 0, 10), FR: (10,), AL: (166, 0, -10), FL: (10,), SPINE: (8,)}
PORTATORE = {
    **FALLS,
    "porta": loop(2.0, [pose(legs(4, -4, .04), LOAD), pose(legs(4, -4, .07), LOAD, side=.02)]),
    "passo": step(1.2, LOAD, 24),
    # Twice, all four together; and off.
    "pesta": [(0, pose(legs(4, -4, .04), LOAD)), (.16, pose({TR: (74,), SR: (-84,), TL: (0,), SL: (-4,), "low": .02}, LOAD, {SPINE: (6,)})),
              (.28, pose(legs(10, -8, .16), LOAD, {SPINE: (-12,)})), (.46, pose(legs(4, -4, .04), LOAD)),
              (.60, pose({TL: (74,), SL: (-84,), TR: (0,), SR: (-4,), "low": .02}, LOAD, {SPINE: (6,)})), (.72, pose(legs(-8, 10, .18), LOAD, {SPINE: (-14,)})),
              (.95, pose(legs(-20, 26, .16), LOAD, {SPINE: (-20,)}))],
    "carica": step(.44, {**LOAD, SPINE: (-24,), CHEST: (-6,)}, 46, .08, .06),
    # One side is gone and the weight comes over on him.
    "inciampa": loop(.8, [pose(legs(30, -20, .12), LOAD, {SPINE: (-10, 0, 16)}, side=.05), pose(legs(-14, 34, .20), LOAD, {SPINE: (-20, 0, -8)}, side=-.04),
                          pose(legs(20, 20, .10), LOAD, {SPINE: (4, 0, 18)}, side=.06)]),
    # Two are left: bent under one end of it, going backwards.
    "trascina": step(1.0, {AR: (54, 0, 4), FR: (4,), AL: (54, 0, -4), FL: (4,), SPINE: (22,), CHEST: (8,)}, -30, .12, .05),
    "solleva": [(0, pose(legs(10, -8, .20), LOAD, {SPINE: (-26,)})), (.2, pose(legs(6, -6), HEAVE)), (.5, pose(legs(6, -6), HEAVE)), (.8, pose(legs(4, -4, .04), LOAD))],
    # On his own, his hands for what he has not got any more.
    "cerca": [(0, {AR: (70, -20), FR: (40,), AL: (62, 20), FL: (50,), SPINE: (-14,)}), (.6, {AR: (58, -30), FR: (60,), AL: (74, 10), FL: (30,), SPINE: (-18,)}),
              (1.2, {AR: (70, -20), FR: (40,), AL: (62, 20), FL: (50,), SPINE: (-14,)})],
    "tell": DEAD["tell"], "strike": DEAD["strike"],
    "death": falls(.60, FACE_DOWN),
}

HANDS = {AR: (62, 24), FR: (96, 0, 6), AL: (62, -24), FL: (96, 0, -6)}           # at the mouth, the handkerchief between them
PREFICA = {
    **FALLS,
    # The sob runs from one to the next: three quick ones, and a long way over to a side.
    "piange": loop(3.0, [pose(legs(3, -3, .02), HANDS, {SPINE: (-14, 0, 5), HEAD: (-16, 0, 4)}), pose(legs(3, -3, .05), HANDS, {SPINE: (-22, 0, 6), HEAD: (-22,)}),
                         pose(legs(3, -3, .02), HANDS, {SPINE: (-13, 0, 2), HEAD: (-14,)}), pose(legs(3, -3, .05), HANDS, {SPINE: (-22, 0, -4), HEAD: (-22,)}),
                         pose(legs(-3, 3, .02), HANDS, {SPINE: (-12, 0, -6), HEAD: (-14, 0, -4)}), pose(legs(-3, 3, .05), HANDS, {SPINE: (-20, 0, -5), HEAD: (-20,)})]),
    # In with the breath, all three: up on the toes, shoulders back, the veil on the face.
    "respira": [(0, pose(legs(3, -3, .04), HANDS, {SPINE: (-18,), HEAD: (-18,)})),
                (.5, pose(legs(-6, 8), {SPINE: (12,), CHEST: (10,), HEAD: (14,), AR: (20, 0, 40), FR: (60,), AL: (20, 0, -40), FL: (60,)})),
                (1.3, pose(legs(-8, 10), {SPINE: (18,), CHEST: (14,), HEAD: (24,), AR: (10, 0, 56), FR: (70,), AL: (10, 0, -56), FL: (70,)}))],
    "lamento": loop(1.2, [pose(legs(-8, 10), {SPINE: (20,), CHEST: (14,), HEAD: (38,), AR: (142, 0, 26), FR: (20,), AL: (142, 0, -26), FL: (20,)}),
                          pose(legs(-8, 10, .03), {SPINE: (16, 0, 6), CHEST: (12,), HEAD: (32, 10), AR: (150, 0, 34), FR: (34,), AL: (136, 0, -22), FL: (14,)}),
                          pose(legs(-8, 10, .03), {SPINE: (16, 0, -6), CHEST: (12,), HEAD: (32, -10), AR: (136, 0, 22), FR: (14,), AL: (150, 0, -34), FL: (34,)})]),
    "soffoca": loop(.7, [pose(legs(16, -10, .14), {SPINE: (-40, 6), HEAD: (-10,), AR: (58, 20), FR: (124,), AL: (58, -20), FL: (124,)}),
                         pose(legs(16, -10, .20), {SPINE: (-52, -4), HEAD: (14,), AR: (62, 20), FR: (120,), AL: (62, -20), FL: (120,)})]),
    # Off, the skirts in both hands.
    "fuga": step(.5, {SPINE: (-20,), HEAD: (10, 20), AR: (14, 0, 22), FR: (66,), AL: (14, 0, -22), FL: (66,)}, 36, .02, .05),
    "strappa": [(0, pose(legs(6, -6), HANDS)), (.18, pose(legs(-26, 30, .08), {SPINE: (20, 30), HEAD: (-20,), AR: (80, 0, 60), FR: (10,), AL: (80, 0, -60), FL: (10,)})),
                (.6, pose(legs(-10, 14, .04), {SPINE: (4, 10), HEAD: (-20,), AR: (50, 0, 50), FR: (20,), AL: (50, 0, -50), FL: (20,)}))],
    # Down in a heap of black, the hands still up.
    "death": [(0, pose(legs(4, -4), HANDS)), (.4, pose(KNEES, {SPINE: (14,), HEAD: (30,), AR: (130, 0, 20), AL: (130, 0, -20), FR: (20,), FL: (20,)})),
              (.8, pose(KNEES, {SPINE: (-70,), CHEST: (-16,), HEAD: (-20,), AR: (120, 0, 10), AL: (120, 0, -10), FR: (10,), FL: (10,), "low": .56})),
              (1.7, pose(KNEES, {SPINE: (-74,), CHEST: (-18,), HEAD: (-20,), AR: (124, 0, 10), AL: (124, 0, -10), FR: (6,), FL: (6,), "low": .60}))],
}

BLESS = {AR: (70, 0, 12), FR: (62,), AL: (24, 0, -14), FL: (40,)}
CERIMONIERE = {
    "fermo": loop(2.4, [pose(legs(3, -3, .02), BLESS, {SPINE: (-4, 0, 2)}), pose(legs(3, -3, .06), {AR: (64, 0, 16), FR: (72,), AL: (30, 0, -16), FL: (48,), SPINE: (-8, 0, -2), HEAD: (-6,)})]),
    # Each foot has to come away from the ground.
    "passo": loop(1.9, [pose(legs(20, -18, .10), {SPINE: (-12, 6, 5), HEAD: (-6,), AR: (30, 0, 18), FR: (36,), AL: (10, 0, -20), FL: (20,)}),
                        pose({TR: (6,), SR: (-8,), TL: (36,), SL: (-66,), "low": .02}, {SPINE: (-4, 0, 8), HEAD: (4,), AR: (18, 0, 20), FR: (30,), AL: (24, 0, -22), FL: (34,)}),
                        pose(legs(-18, 20, .10), {SPINE: (-12, -6, -5), HEAD: (-6,), AR: (10, 0, 20), FR: (20,), AL: (30, 0, -18), FL: (36,)}),
                        pose({TL: (6,), SL: (-8,), TR: (36,), SR: (-66,), "low": .02}, {SPINE: (-4, 0, -8), HEAD: (4,), AR: (24, 0, 22), FR: (34,), AL: (18, 0, -20), FL: (30,)})]),
    # The arm that lengthens: back over the shoulder, and thrown.
    "alza": [(0, pose(legs(4, -4, .03), BLESS)), (.4, pose(legs(-22, 24, .08), {SPINE: (14, -40), CHEST: (6, -12), HEAD: (0, 44), AR: (150, 0, 24), FR: (70,), AL: (60, 10), FL: (10,)})),
             (.75, pose(legs(-24, 26, .10), {SPINE: (18, -48), CHEST: (8, -14), HEAD: (0, 52), AR: (164, 0, 26), FR: (84,), AL: (66, 10), FL: (4,)}))],
    "braccio": [(0, pose(legs(-24, 26, .10), {SPINE: (18, -48), CHEST: (8, -14), AR: (164, 0, 26), FR: (84,), AL: (66, 10), FL: (4,)})),
                (.16, pose(legs(34, -30, .16), {SPINE: (-22, 36), CHEST: (-6, 14), HEAD: (12, -36), AR: (98, 8), FR: (0,), HR: (0,), AL: (-20, 0, -30), FL: (20,)})),
                (.6, pose(legs(36, -32, .18), {SPINE: (-26, 40), CHEST: (-6, 16), HEAD: (14, -40), AR: (86, 10), FR: (2,), AL: (-24, 0, -30), FL: (20,)})),
                (1.0, pose(legs(6, -6, .04), BLESS))],
    # The flame goes white and he fills up with it.
    "gonfia": [(0, pose(legs(3, -3, .03), BLESS)), (.5, pose(legs(-10, 12, .02), {SPINE: (10,), CHEST: (6,), HEAD: (18,), AR: (30, 0, 60), FR: (30,), AL: (30, 0, -60), FL: (30,)})),
               (.95, pose(legs(-12, 14), {SPINE: (14,), CHEST: (8,), HEAD: (24,), AR: (36, 0, 74), FR: (24,), AL: (36, 0, -74), FL: (24,)}))],
    "spruzzo": [(0, pose(legs(-12, 14), {SPINE: (14,), CHEST: (8,), HEAD: (24,), AR: (36, 0, 74), FR: (24,), AL: (36, 0, -74), FL: (24,)})),
                (.14, pose(legs(26, -22, .16), {SPINE: (-40, -20), CHEST: (-10,), HEAD: (0, -14), AR: (-20, 0, 40), FR: (20,), AL: (-20, 0, -40), FL: (20,)})),
                (.7, pose(legs(26, -22, .16), {SPINE: (-40, 24), CHEST: (-10,), HEAD: (0, 16), AR: (-20, 0, 40), FR: (20,), AL: (-20, 0, -40), FL: (20,)})),
                (1.1, pose(legs(4, -4, .04), BLESS))],
    # Set, a joint at a time, in whatever he was doing.
    "indurisce": [(0, pose(legs(10, -10, .06), {SPINE: (-20,), HEAD: (-20,), AR: (60, 0, 20), FR: (30,), AL: (50, 0, -20), FL: (30,)})),
                  (.12, pose(legs(14, -8, .08), {SPINE: (-14, 12), HEAD: (-10, 20), AR: (76, 0, 30), FR: (60,), AL: (40, 0, -30), FL: (50,)})),
                  (.24, pose(legs(14, -8, .08), {SPINE: (-14, 12), HEAD: (-4, 26), AR: (76, 0, 30), FR: (60,), AL: (64, 0, -34), FL: (72,)})),
                  (.40, pose(legs(14, -8, .08), {SPINE: (-12, 14), HEAD: (0, 28), AR: (90, 0, 32), FR: (76,), AL: (70, 0, -36), FL: (80,)}))],
    "duro": [(0, pose(legs(14, -8, .08), {SPINE: (-12, 14), HEAD: (0, 28), AR: (90, 0, 32), FR: (76,), AL: (70, 0, -36), FL: (80,)})),
             (1.0, pose(legs(14, -8, .08), {SPINE: (-12, 14), HEAD: (0, 28), AR: (90, 0, 32), FR: (76,), AL: (70, 0, -36), FL: (80,)}))],
    "crepa": [(.05 * n, pose(legs(14, -8, .08), {SPINE: (-12 + 3 * (-1) ** n, 14 - n), HEAD: (3 * (-1) ** n, 28), AR: (90, 0, 32), FR: (76,), AL: (70, 0, -36), FL: (80,)}, side=.015 * (-1) ** n)) for n in range(9)],
    # A hand round what is left of the wick, the other to it.
    "riaccende": [(0, pose(legs(14, -8, .08), {SPINE: (-12, 14), AR: (90, 0, 32), FR: (76,), AL: (70, 0, -36), FL: (80,)})),
                  (.5, pose(KNEEL, {SPINE: (-30,), HEAD: (-16,), AR: (92, 30), FR: (100,), AL: (88, -30), FL: (100,)})),
                  (1.0, pose(KNEEL, {SPINE: (-34,), HEAD: (-20,), AR: (96, 32), FR: (102,), AL: (92, -32), FL: (104,)})),
                  (1.5, pose(legs(4, -4, .04), {SPINE: (4,), HEAD: (10,), AR: (120, 0, 24), FR: (40,), AL: (120, 0, -24), FL: (40,)})), (1.8, pose(legs(3, -3, .02), BLESS))],
    "stagger": DEAD["stagger"],
    # Into his own pool.
    "death": [(0, pose(legs(4, -4), BLESS)), (.35, pose(legs(30, -30, .3), {SPINE: (-10, 0, 14), HEAD: (20,), AR: (60, 0, 60), AL: (60, 0, -60)})),
              (.9, pose(KNEES, {SPINE: (-20, 0, 20), HEAD: (30,), AR: (40, 0, 80), AL: (40, 0, -80), "low": .9})),
              (1.8, pose(KNEES, {SPINE: (-40, 0, 24), HEAD: (40,), AR: (20, 0, 88), AL: (20, 0, -88), "low": 1.35}))],
}

ROPE = {AR: (174, 0, 6), FR: (8,)}
CAMPANARO = {
    **FALLS,
    # By one hand, the rope between the feet; slow, one way and the other.
    "dondola": loop(2.2, [pose({HIPS: (14, 0, 6), TR: (26,), SR: (-50,), TL: (10,), SL: (-60,)}, ROPE, {AL: (20, 0, -40), FL: (20,), SPINE: (8,), HEAD: (-30, 20)}),
                          pose({HIPS: (-12, 0, -6), TR: (40,), SR: (-60,), TL: (30,), SL: (-40,)}, ROPE, {AL: (40, 0, -30), FL: (40,), SPINE: (-4,), HEAD: (-20, -20)})]),
    # The rope pulled to him, twice: it creaks.
    "tira": [(0, pose({TR: (26,), SR: (-50,), TL: (10,), SL: (-60,)}, ROPE, {AL: (120,), FL: (40,)}))] +
            [k for n in (0, 1) for k in ((.14 + n * .38, pose({TR: (90,), SR: (-110,), TL: (84,), SL: (-110,)}, {AR: (120, 0, 6), FR: (96,), AL: (120, 0, -6), FL: (96,), SPINE: (-20,), HEAD: (10,)})),
                                         (.34 + n * .38, pose({TR: (40,), SR: (-60,), TL: (30,), SL: (-60,)}, {AR: (172, 0, 6), FR: (10,), AL: (168, 0, -6), FL: (14,), HEAD: (10,)})))] +
            [(.95, pose({HIPS: (-30,), TR: (60,), SR: (-110,), TL: (56,), SL: (-110,)}, {AR: (170, 0, 6), FR: (16,), AL: (166, 0, -6), FL: (20,), HEAD: (30,)}))],
    # Both feet first.
    "calcio": [(0, pose({HIPS: (-30,), TR: (60,), SR: (-110,), TL: (56,), SL: (-110,)}, {AR: (170, 0, 6), FR: (16,), AL: (166, 0, -6), FL: (20,)})),
               (.35, pose({HIPS: (40,), TR: (74,), SR: (-90,), TL: (70,), SL: (-90,)}, {AR: (150, 0, 6), FR: (20,), AL: (146, 0, -6), FL: (24,), HEAD: (-30,)})),
               (.5, pose({HIPS: (56,), TR: (44,), SR: (0,), TL: (40,), SL: (0,)}, {AR: (124, 0, 6), FR: (10,), AL: (120, 0, -6), FL: (14,), HEAD: (-40,)})),
               (.9, pose({HIPS: (50,), TR: (40,), SR: (-4,), TL: (36,), SL: (-8,)}, {AR: (130, 0, 6), FR: (10,), AL: (126, 0, -6), FL: (14,), HEAD: (-36,)})),
               (1.3, pose({HIPS: (6,), TR: (26,), SR: (-50,), TL: (10,), SL: (-60,)}, ROPE, {AL: (60,), FL: (40,)}))],
    # Up, feet first, like a spider.
    "sale": loop(.7, [pose({HIPS: (168,), TR: (30,), SR: (-30,), TL: (70,), SL: (-100,)}, {AR: (30, 0, 6), FR: (20,), AL: (70, 0, -6), FL: (70,), HEAD: (40,)}),
                      pose({HIPS: (176,), TR: (70,), SR: (-100,), TL: (30,), SL: (-30,)}, {AR: (70, 0, 6), FR: (70,), AL: (30, 0, -6), FL: (20,), HEAD: (40,)})]),
    # Hanging by the knees, the bell between his hands: back, and the forehead.
    "alza_testa": [(0, pose({TR: (90,), SR: (-100,), TL: (90,), SL: (-100,)}, {AR: (80, 20), FR: (30,), AL: (80, -20), FL: (30,)})),
                   (.5, pose({TR: (96,), SR: (-110,), TL: (96,), SL: (-110,)}, {SPINE: (26,), CHEST: (12,), HEAD: (40,), AR: (76, 20), FR: (10,), AL: (76, -20), FL: (10,)})),
                   (.7, pose({TR: (96,), SR: (-110,), TL: (96,), SL: (-110,)}, {SPINE: (30,), CHEST: (14,), HEAD: (46,), AR: (76, 20), FR: (8,), AL: (76, -20), FL: (8,)}))],
    "rintocco": [(0, pose({TR: (96,), SR: (-110,), TL: (96,), SL: (-110,)}, {SPINE: (30,), CHEST: (14,), HEAD: (46,), AR: (76, 20), FR: (8,), AL: (76, -20), FL: (8,)})),
                 (.10, pose({TR: (90,), SR: (-100,), TL: (90,), SL: (-100,)}, {SPINE: (-34,), CHEST: (-14,), HEAD: (-40,), AR: (110, 20), FR: (40,), AL: (110, -20), FL: (40,)})),
                 (.24, pose({TR: (90,), SR: (-100,), TL: (90,), SL: (-100,)}, {SPINE: (-20,), HEAD: (0,), AR: (96, 20), FR: (30,), AL: (96, -20), FL: (30,)})),
                 (.8, pose({TR: (40,), SR: (-60,), TL: (30,), SL: (-60,)}, ROPE, {AL: (60,), FL: (40,), HEAD: (-10, 30)}))],
    # On the ground, where he has not been for a hundred years: on his knuckles, going round.
    "goffo": loop(1.4, [pose(legs(30, 10, .30), {SPINE: (-50, 20), HEAD: (40, 10), AR: (70, 0, 20), FR: (6,), AL: (40, 0, -30), FL: (10,)}, side=.06),
                        pose(legs(10, 30, .34), {SPINE: (-54, -20), HEAD: (44, -10), AR: (40, 0, 30), FR: (10,), AL: (70, 0, -20), FL: (6,)}, side=-.06)]),
    # Not the face.
    "implora": loop(1.0, [pose(KNEEL, {SPINE: (-20,), HEAD: (-10,), AR: (110, 20), FR: (70,), AL: (110, -20), FL: (70,)}), pose(KNEEL, {SPINE: (-26,), HEAD: (-20,), AR: (118, 24), FR: (80,), AL: (118, -24), FL: (80,)})]),
    "death": falls(.58, {HIPS: (80,), AR: (40, 0, 70), AL: (40, 0, -70), HEAD: (20,)}),
}

VELO = {
    # Flat, in folds that run along it.
    "striscia": loop(.9, [pose({HIPS: (-74,), TR: (10,), SR: (-10,), TL: (10,), SL: (-10,), "low": .92 + a}, {SPINE: (s,), CHEST: (-s,), HEAD: (h,), AR: (150, 0, 20 + s), AL: (150, 0, -20 + s)})
                          for a, s, h in ((0, 24, 20), (-.10, -6, 40), (.02, -24, 30), (-.06, 8, 10))]),
    # As if there were a woman in it again.
    "gonfia": [(0, pose({HIPS: (-74,), "low": .9}, {SPINE: (10,), AR: (150, 0, 20), AL: (150, 0, -20)})),
               (.5, pose({HIPS: (-20,), "low": .2}, {SPINE: (-20,), HEAD: (-20,), AR: (30, 0, 40), AL: (30, 0, -40)})),
               (.8, pose({HIPS: (8,), "low": -.15}, {SPINE: (12,), CHEST: (10,), HEAD: (14,), AR: (50, 0, 96), AL: (50, 0, -96)})),
               (1.1, pose({HIPS: (10,), "low": -.22}, {SPINE: (14,), CHEST: (12,), HEAD: (18,), AR: (60, 0, 104), AL: (60, 0, -104)}))],
    "tuffo": [(0, pose({HIPS: (10,), "low": -.2}, {SPINE: (14,), AR: (60, 0, 104), AL: (60, 0, -104)})), (.2, pose({HIPS: (-60,), "low": .1}, {SPINE: (-20,), HEAD: (30,), AR: (160, 0, 30), AL: (160, 0, -30), TR: (-20,), TL: (-24,)})),
              (.6, pose({HIPS: (-72,), "low": .3}, {SPINE: (-10,), HEAD: (30,), AR: (166, 0, 24), AL: (166, 0, -24), TR: (-24,), TL: (-20,)}))],
    # On somebody: his head in it, his arms worked by it.
    "avvolge": loop(1.0, [pose({TR: (4,), TL: (-4,)}, {SPINE: (-6,), HEAD: (-10, 6), AR: (30, 0, 30), AL: (30, 0, -30)}), pose({TR: (-4,), TL: (4,)}, {SPINE: (2,), HEAD: (4, -6), AR: (44, 0, 40), AL: (44, 0, -40)})]),
    "burattina": [(0, pose({"low": -.05}, {AR: (60, 0, 40), AL: (60, 0, -40)})), (.12, pose({"low": -.25}, {SPINE: (10,), HEAD: (20,), AR: (168, 0, 30), AL: (120, 0, -40)})),
                  (.24, pose({"low": .02}, {SPINE: (-10,), HEAD: (-10,), AR: (70, 0, 30), AL: (168, 0, -30)})), (.4, pose({"low": -.05}, {AR: (60, 0, 40), AL: (60, 0, -40)}))],
    # Torn off: it hangs there, and does not know.
    "appeso": loop(2.0, [pose({HIPS: (4, 0, 6), "low": -.1}, {SPINE: (-14,), HEAD: (-50,), AR: (0, 0, 8), AL: (0, 0, -8), TR: (6,), TL: (2,)}), pose({HIPS: (-4, 0, -6), "low": -.06}, {SPINE: (-20,), HEAD: (-56,), AR: (8, 0, 12), AL: (8, 0, -12), TR: (2,), TL: (6,)})]),
    "stagger": DEAD["stagger"],
    "death": [(0, pose({"low": -.1}, {HEAD: (-40,)})), (.3, pose({HIPS: (20, 90, 10), "low": .1}, {SPINE: (20,), HEAD: (40,), AR: (100, 0, 90), AL: (60, 0, -100)})),
              (.8, pose({HIPS: (60, 200, 30), "low": .8, TR: (40,), TL: (-20,)}, {SPINE: (-20,), HEAD: (-30,), AR: (40, 0, 100), AL: (120, 0, -60)})),
              (1.6, pose({HIPS: (86, 240, 10), "low": 1.02, TR: (10,), TL: (-6,)}, {HEAD: (0,), AR: (30, 0, 88), AL: (50, 0, -88)}))],
}

# ------------------------------------------------------------ the wasteland
BARS = {AR: (44, 4), FR: (28,), AL: (44, -4), FL: (28,)}
PEGS = {TR: (16,), SR: (-28,), TL: (16,), SL: (-28,)}
TRAINATO = {
    **FALLS,
    # Up on the pegs, the machine under him; the arm of the chain's side a little out.
    "guida": loop(.5, [pose(PEGS, BARS, {SPINE: (-26,), HEAD: (20,)}, low=-.02), pose(PEGS, BARS, {SPINE: (-29,), HEAD: (22,)}, low=.02)]),
    "moto": loop(.24, [pose(PEGS, BARS, {SPINE: (-10,), HEAD: (6,)}, low=0), pose(PEGS, BARS, {SPINE: (-11,), HEAD: (6,)}, low=.012)]),
    # Together: the front wheels up.
    "impenna": [(0, pose(PEGS, BARS, {SPINE: (-20,)})), (.25, pose(PEGS, BARS, {HIPS: (-6,), SPINE: (-34,), HEAD: (26,)}, low=.05)), (.55, pose(PEGS, BARS, {HIPS: (30,), SPINE: (-30,), HEAD: (0,)}, low=-.16)),
                (.95, pose(PEGS, BARS, {HIPS: (26,), SPINE: (-34,), HEAD: (4,)}, low=-.14))],
    "strappo": [(0, pose(PEGS, BARS, {SPINE: (-26,)})), (.14, pose(PEGS, {HIPS: (0, 0, 24), SPINE: (6, 30, 20), HEAD: (0, 30), AR: (40, 0, 70), FR: (4,), AL: (50, -4), FL: (30,)}, low=.04)),
                (.5, pose(PEGS, BARS, {HIPS: (0, 0, -8), SPINE: (-20, 0, -8)}))],
    # Round the front wheel like a compass.
    "sbanda": [(.12 * n, pose(PEGS, BARS, {HIPS: (0, 60 * n, 34), SPINE: (-10, 0, -20), HEAD: (0, 20)}, low=.10)) for n in range(7)],
    "impiglia": [(0, pose(PEGS, BARS, {HIPS: (0, 0, 30)})), (.2, pose({HIPS: (-40, 0, 60), "low": .3}, PEGS, {SPINE: (-40,), AR: (150, 0, 50), AL: (140, 0, -40)})),
                 (.5, pose({HIPS: (-20, 0, 86), "low": .42}, PEGS, {SPINE: (-30,), AR: (110, 0, 30), AL: (120, 0, -30), HEAD: (-20,)})),
                 (1.4, pose({HIPS: (-20, 0, 86), "low": .42}, PEGS, {SPINE: (-34,), AR: (104, 0, 26), AL: (114, 0, -26), HEAD: (-24,)}))],
    "arrende": loop(1.6, [pose(KNEES, {SPINE: (-8,), HEAD: (-8, 8), AR: (80, 26), FR: (6,), AL: (80, -26), FL: (6,)}), pose(KNEES, {SPINE: (-12,), HEAD: (-14, -8), AR: (86, 26), FR: (6,), AL: (86, -26), FL: (6,)})]),
    "death": falls(.6, FACE_DOWN),
}


def rails(a, b, c, d, low=0.0, **more):
    """The booth's four legs: right and left ahead (thighs), right and left behind (arms)."""
    return pose({TR: (a,), SR: (-a * 1.6 if a > 0 else -a * .3,), TL: (b,), SL: (-b * 1.6 if b > 0 else -b * .3,), AR: (c,), FR: (-c * 1.2,), AL: (d,), FL: (-d * 1.2,), "low": low}, **more)


CASELLANTE = {
    "fermo": loop(3.0, [rails(0, 0, 0, 0), rails(2, 2, -2, -2, .03)]),
    # Two and two, across, as a spider goes.
    "cammina": loop(1.0, [rails(24, -16, -14, 20, .03, spine=(0, 0, 3)), rails(4, 4, 4, 4, 0), rails(-16, 24, 20, -14, .03, spine=(0, 0, -3)), rails(4, 4, 4, 4, 0)]),
    "pianta": [(0, rails(0, 0, 0, 0)), (.2, rails(34, 34, 24, 24, -.10)), (.34, rails(-6, -6, 10, 10, .14)), (.7, rails(-4, -4, 8, 8, .10))],
    # The bell going: it trembles on its legs.
    "trema": [(.06 * n, rails(-4, -4, 8, 8, .10 - .02 * (n % 2), spine=(0, 0, 1.5 * (-1) ** n))) for n in range(13)],
    "spazza": [(0, rails(-4, -4, 8, 8, .10, spine=(0, 20, 0))), (.5, rails(-4, -4, 8, 8, .16, spine=(-3, 0, 0))), (1.0, rails(-4, -4, 8, 8, .10, spine=(0, -20, 0)))],
    # The window: up it goes.
    "apre": [(0, rails(0, 0, 0, 0)), (.3, rails(4, 4, -4, -4, .10, neck=(96,))), (.7, rails(4, 4, -4, -4, .08, neck=(92,)))],
    "aperto": loop(1.2, [rails(4, 4, -4, -4, .08, neck=(92,)), rails(4, 4, -4, -4, .11, neck=(92,))]),
    # Paper, and more paper.
    "scontrino": [(.07 * n, rails(2, 2, -2, -2, .05 + .03 * (n % 2), neck=(4 * (n % 2),))) for n in range(9)],
    "vacilla": [(0, rails(10, -10, 10, -10, .05, spine=(8, 0, 10))), (.3, rails(-10, 10, -10, 10, .10, spine=(-6, 0, -12))), (.7, rails(0, 0, 0, 0))],
    "death": [(0, rails(0, 0, 0, 0)), (.3, rails(30, -20, 20, -30, .2, spine=(6, 0, 8))), (.7, rails(86, 60, -70, -80, 1.1, spine=(-8, 0, 14))), (1.8, rails(88, 64, -74, -84, 1.2, spine=(-10, 0, 16)))],
}
ESATTORE = {
    "sporge": loop(1.4, [pose({SPINE: (-26, 10), HEAD: (14, -8), AR: (84, 0), FR: (4,), AL: (40, 0, -10), FL: (70,)}), pose({SPINE: (-32, -6), HEAD: (20, 8), AR: (76, 10), FR: (20,), AL: (50, 0, -14), FL: (60,)})]),
    "afferra": [(0, pose({SPINE: (-20,), AR: (100,), FR: (30,)})), (.15, pose({SPINE: (-50,), HEAD: (40,), AR: (70,), FR: (0,), AL: (70,), FL: (0,)})), (.5, pose({SPINE: (0,), AR: (60, 30), FR: (110,), AL: (50, -20), FL: (90,)}))],
    "stagger": [(0, pose({SPINE: (20, 20), HEAD: (20,), AR: (60, 0, 50), AL: (60, 0, -50)})), (.15, pose({SPINE: (30, 24), HEAD: (26,), AR: (90, 0, 60), AL: (90, 0, -60)})), (.4, pose({SPINE: (-20,), AR: (70,), AL: (50,)}))],
    "rientra": [(0, pose({SPINE: (-26,), AR: (84,)})), (.4, pose({SPINE: (10,), HEAD: (-20,), AR: (120, 30), FR: (90,), AL: (120, -30), FL: (90,), "low": .5}))],
    "death": [(0, pose({SPINE: (10,)})), (.3, pose({SPINE: (-70,), CHEST: (-20,), HEAD: (-20,), AR: (100,), AL: (110,)})), (1.6, pose({SPINE: (-84,), CHEST: (-24,), HEAD: (-24,), AR: (96,), AL: (104,)}))],
}


def seat(tilt=0, low=0.0, roll=0, **more):
    return pose({HIPS: (tilt, 0, roll), TR: (0,), TL: (0,), "low": low}, **more)


LAP = {AR: (34, 6), FR: (50,), AL: (34, -6), FL: (50,)}
FILA = {
    "siede": loop(2.0, [seat(0, 0, 0, **LAP, neck=(-10, 14)), seat(0, .02, 0, **LAP, neck=(-14, -14))]),
    # The wave: the feet of one seat up while the next one's are down (each starts it a moment after the one ahead).
    "striscia": loop(.8, [seat(6, -.12, 3, **LAP, neck=(-10, 6)), seat(-8, .06, 0, **LAP, neck=(10,)), seat(-4, .10, -3, **LAP, neck=(4, -6)), seat(8, -.04, 0, **LAP, neck=(-14,))]),
    "arrampica": loop(.6, [seat(34, -.2, 5, **LAP, neck=(-20,)), seat(26, -.05, -5, **LAP, neck=(-30,))]),
    # The word: into the ear of the one ahead.
    "parola": [(0, seat(0, 0, 0, **LAP)), (.12, seat(-14, 0, 0, spine=(-24,), neck=(-6, 20), upper_arm_R=(96, 20), forearm_R=(70,), upper_arm_L=(34, -6), forearm_L=(50,))),
               (.34, seat(-14, 0, 0, spine=(-26,), neck=(-6, 20), upper_arm_R=(98, 20), forearm_R=(74,), upper_arm_L=(34, -6), forearm_L=(50,))), (.5, seat(0, 0, 0, **LAP))],
    # Reared up, and down with the jaw.
    "impenna": [(0, seat(0, 0, 0, **LAP)), (.35, seat(40, -.5, 0, spine=(14,), neck=(-10,), upper_arm_R=(120, 0, 40), upper_arm_L=(120, 0, -40))), (.6, seat(44, -.55, 0, spine=(16,), neck=(-6,), upper_arm_R=(130, 0, 46), upper_arm_L=(130, 0, -46)))],
    "morde": [(0, seat(44, -.55, 0, spine=(16,), upper_arm_R=(130, 0, 46), upper_arm_L=(130, 0, -46))), (.12, seat(-30, .10, 0, spine=(-40,), neck=(30,), upper_arm_R=(80, 0, 20), upper_arm_L=(80, 0, -20))),
              (.5, seat(-26, .08, 0, spine=(-36,), neck=(26,), upper_arm_R=(76, 0, 20), upper_arm_L=(76, 0, -20))), (.8, seat(0, 0, 0, **LAP))],
    # The seat belts, whirled.
    "frusta": [(0, seat(0, 0, 0, spine=(0, -40), upper_arm_R=(150, 0, 40), upper_arm_L=(40, 0, -40))), (.25, seat(0, 0, 10, spine=(0, 40), upper_arm_R=(80, 0, 20), upper_arm_L=(150, 0, -40))), (.5, seat(0, 0, -10, spine=(0, -40), upper_arm_R=(150, 0, 40), upper_arm_L=(80, 0, -20))), (.8, seat(0, 0, 0, **LAP))],
    # Next stop: all of them to the door, a hand already up for the rail.
    "fermata": loop(1.2, [seat(0, 0, 0, spine=(-10, -60), neck=(0, -30), upper_arm_R=(150, 0, 16), forearm_R=(20,), upper_arm_L=(34, -6), forearm_L=(50,)), seat(0, .02, 0, spine=(-12, -64), neck=(-10, -30), upper_arm_R=(154, 0, 16), forearm_R=(14,), upper_arm_L=(34, -6), forearm_L=(50,))]),
    "balza": [(0, seat(0, 0, 0, **LAP)), (.2, seat(30, -.9, 0, upper_arm_R=(160, 0, 40), upper_arm_L=(160, 0, -40))), (.5, seat(-10, .1, 0, **LAP)), (.7, seat(0, 0, 0, **LAP))],
    "stagger": [(0, seat(10, 0, 10, **LAP, neck=(20,))), (.14, seat(18, -.05, 18, upper_arm_R=(90, 0, 60), upper_arm_L=(90, 0, -60), neck=(30,))), (.4, seat(0, 0, 0, **LAP))],
    "death": [(0, seat(0, 0, 0, **LAP)), (.35, seat(10, .1, 50, upper_arm_R=(110, 0, 60), upper_arm_L=(110, 0, -60))), (.6, seat(10, .30, 88, upper_arm_R=(60, 0, 40), upper_arm_L=(90, 0, -60), neck=(20,))), (1.6, seat(10, .30, 88, upper_arm_R=(50, 0, 30), upper_arm_L=(84, 0, -50), neck=(10,)))],
}

GUN = {SPINE: (-6, -34), HEAD: (0, 34), AR: (74, -8), FR: (14,), HR: (-88,), AL: (84, 34), FL: (18,)}
VEDETTA = {
    **FALLS,
    # A hand over the eyes, far off to one side and to the other, with the mast going under him.
    "scruta": loop(4.0, [pose(legs(8, -8, .04), {SPINE: (-6, 40), HEAD: (0, 20), AR: (10, 0, 14), FR: (20,), HR: (-60,), AL: (96, -30), FL: (112,)}), pose(legs(6, -10, .06), {SPINE: (-8, 0, 5), HEAD: (0, 0), AR: (10, 0, 14), FR: (20,), HR: (-60,), AL: (96, -30), FL: (112,)}),
                          pose(legs(-8, 8, .04), {SPINE: (-6, -40), HEAD: (0, -20), AR: (10, 0, 14), FR: (20,), HR: (-60,), AL: (96, -30), FL: (112,)}), pose(legs(-6, 10, .06), {SPINE: (-8, 0, -5), HEAD: (0, 0), AR: (10, 0, 14), FR: (20,), HR: (-60,), AL: (96, -30), FL: (112,)})]),
    "mira": loop(1.6, [pose({TR: (86,), SR: (-86,), TL: (4,), SL: (-104,), "low": .36}, GUN), pose({TR: (86,), SR: (-86,), TL: (4,), SL: (-104,), "low": .38}, GUN, {SPINE: (-8, -34)})]),
    "spara": [(0, pose(KNEEL, GUN)), (.06, pose(KNEEL, GUN, {SPINE: (12, -34), AR: (90, -8), FR: (30,)})), (.3, pose(KNEEL, GUN, {SPINE: (0, -34)})), (.6, pose(KNEEL, GUN))],
    # The arms like a mill's.
    "barcolla": loop(.6, [pose(legs(20, -10, .06), {SPINE: (20, 0, 14), HEAD: (-10,), AR: (170, 0, 40), AL: (20, 0, -80)}), pose(legs(-10, 20, .06), {SPINE: (-16, 0, -14), HEAD: (10,), AR: (90, 0, 90), AL: (100, 0, -90)}), pose(legs(10, 10, .06), {SPINE: (14, 0, -10), HEAD: (-10,), AR: (20, 0, 80), AL: (170, 0, -40)})]),
    # Down the pole, round it with everything he has.
    "scivola": loop(.5, [pose({TR: (74,), SR: (-90,), TL: (70,), SL: (-86,)}, {SPINE: (-6,), HEAD: (20,), AR: (120, 8), FR: (50,), AL: (110, -8), FL: (60,)}), pose({TR: (70,), SR: (-86,), TL: (74,), SL: (-90,)}, {SPINE: (-8,), HEAD: (24, 10), AR: (112, 8), FR: (58,), AL: (118, -8), FL: (52,)})]),
    "arrende": loop(2.0, [pose(KNEES, {SPINE: (-4,), HEAD: (-10,), AR: (160, 0, 26), FR: (30,), AL: (160, 0, -26), FL: (30,)}), pose(KNEES, {SPINE: (-8,), HEAD: (-20,), AR: (152, 0, 30), FR: (40,), AL: (152, 0, -30), FL: (40,)})]),
    "death": falls(.6, FACE_DOWN),
}

SIT = {TR: (80,), SR: (-80,), TL: (80,), SL: (-80,), "low": .42}


def beats(long, hits):
    """Sitting at it. `hits`: when, and which stick comes down: R, L or B."""
    k = []
    up = {"R": {AR: (104, 6), FR: (60,), HR: (20,)}, "L": {AL: (104, -6), FL: (60,), HL: (20,)}}
    dn = {"R": {AR: (52, 6), FR: (30,), HR: (-20,)}, "L": {AL: (52, -6), FL: (30,), HL: (-20,)}}
    now = {**up["R"], **up["L"]}
    for t, which in hits:
        for w in "RL" if which == "B" else which:
            now = {**now, **up[w]}
        k.append((max(t - .10, 0) if k else 0, pose(SIT, now, {SPINE: (-4,), HEAD: (6, 10 if which == "R" else -10)})))
        for w in "RL" if which == "B" else which:
            now = {**now, **dn[w]}
        k.append((t, pose(SIT, now, {SPINE: (-14,), HEAD: (-14, 6 if which == "R" else -6)})))
        for w in "RL" if which == "B" else which:
            now = {**now, **up[w]}
    k.append((long, k[0][1]))
    out = []
    for t, p in k:
        if out and t <= out[-1][0]:
            t = out[-1][0] + .02
        out.append((round(t, 3), p))
    return out


TAMBURINO = {
    **FALLS,
    # Three rhythms, two seconds each: a march, a gallop, and both hands as fast as they go.
    "ritmo_1": beats(2.0, [(.12, "R"), (.5, "L"), (1.0, "R"), (1.5, "L"), (1.75, "R")]),
    "ritmo_2": beats(2.0, [(.12, "B"), (.38, "R"), (.5, "L"), (.75, "B"), (1.0, "B"), (1.25, "R"), (1.5, "L"), (1.75, "B")]),
    "ritmo_3": beats(2.0, [(.125 + n * .25, "RL"[n % 2]) for n in range(7)] + [(1.87, "B")]),
    # The sticks over his head: click, click.
    "segnale": [(0, pose(SIT, {AR: (104, 6), FR: (60,), AL: (104, -6), FL: (60,)})), (.2, pose(SIT, {SPINE: (10,), HEAD: (20,), AR: (160, 0, 20), FR: (30,), AL: (160, 0, -20), FL: (30,)})),
                (.35, pose(SIT, {SPINE: (10,), HEAD: (20,), AR: (166, 14), FR: (30,), AL: (166, -14), FL: (30,)})), (.5, pose(SIT, {SPINE: (10,), HEAD: (20,), AR: (160, 0, 20), FR: (30,), AL: (160, 0, -20), FL: (30,)})),
                (.65, pose(SIT, {SPINE: (10,), HEAD: (20,), AR: (166, 14), FR: (30,), AL: (166, -14), FL: (30,)})), (1.0, pose(SIT, {AR: (104, 6), FR: (60,), AL: (104, -6), FL: (60,)}))],
    # One thrown up, looked at, caught behind.
    "lancia": [(0, pose(SIT, {AR: (60, 6), FR: (40,), AL: (60, -6), FL: (40,)})), (.18, pose(SIT, {SPINE: (12,), HEAD: (40,), AR: (170, 0, 10), FR: (0,), HR: (60,), AL: (40, -6), FL: (60,)})),
               (.7, pose(SIT, {SPINE: (14,), HEAD: (44,), AR: (110, 0, 40), FR: (40,), AL: (40, -6), FL: (60,)})), (.95, pose(SIT, {SPINE: (4,), HEAD: (10,), AR: (120, 0, 30), FR: (80,), AL: (60, -6), FL: (40,)})), (1.1, pose(SIT, {AR: (60, 6), FR: (40,), AL: (60, -6), FL: (40,)}))],
    # They are at him, and he plays.
    "assolo": [(round(.08 * n, 2), pose(SIT, {SPINE: (-20 + 6 * math.sin(n), 14 * math.sin(n * .8)), HEAD: (-10 + 30 * (n % 2), 20 * math.cos(n)),
                                        **({AR: (112, 8 - 20 * (n % 3 == 0)), FR: (60,), AL: (50, -6), FL: (24,)} if n % 2 else {AR: (50, 6), FR: (24,), AL: (112, -8 + 20 * (n % 3 == 0)), FL: (60,)})})) for n in range(13)],
    # His head in the big drum, pushing at its rim.
    "incastrato": loop(.8, [pose(legs(20, 10, .20), {SPINE: (-74,), CHEST: (-14,), HEAD: (-10,), AR: (94, 0, 20), FR: (50,), AL: (94, 0, -20), FL: (50,)}), pose(legs(30, -6, .14), {SPINE: (-60, 10), CHEST: (-14,), HEAD: (-10,), AR: (90, 0, 24), FR: (16,), AL: (90, 0, -24), FL: (16,)})]),
    # Tied, a foot that goes on; and with his chin, there.
    "legato": loop(1.0, [pose({TR: (84,), SR: (-80,), TL: (84,), SL: (-60,), "low": .55}, {SPINE: (-6,), HEAD: (0, 40), AR: (-30, 0, 4), FR: (60,), AL: (-30, 0, -4), FL: (60,)}), pose({TR: (84,), SR: (-60,), TL: (84,), SL: (-80,), "low": .55}, {SPINE: (-10,), HEAD: (-14, 40), AR: (-30, 0, 4), FR: (60,), AL: (-30, 0, -4), FL: (60,)})]),
    "death": falls(.6, FACE_DOWN),
}

BELLY = {AR: (34, 20), FR: (66, 0, 8), AL: (34, -20), FL: (66, 0, -8)}
SPURGO = {
    "tiene": loop(1.8, [pose(legs(6, -6, .04), BELLY, {SPINE: (4, 0, 3)}), pose(legs(6, -6, .10), BELLY, {SPINE: (-6, 0, -3), HEAD: (-10,)})]),
    "passo": loop(1.3, [pose(legs(18, -16, .14), BELLY, {SPINE: (6, 0, 9)}, side=.05), pose({TR: (2,), SR: (-4,), TL: (30,), SL: (-50,), "low": .02}, BELLY, {SPINE: (8, 0, 12)}, side=.07),
                        pose(legs(-16, 18, .14), BELLY, {SPINE: (6, 0, -9)}, side=-.05), pose({TL: (2,), SL: (-4,), TR: (30,), SR: (-50,), "low": .02}, BELLY, {SPINE: (8, 0, -12)}, side=-.07)]),
    # It is coming up: bent over it, and again.
    "conato": [(0, pose(legs(6, -6, .04), BELLY)), (.25, pose(legs(14, -8, .16), BELLY, {SPINE: (-44,), HEAD: (-10,)})), (.42, pose(legs(10, -8, .08), BELLY, {SPINE: (-20,), HEAD: (0,)})),
               (.65, pose(legs(16, -10, .20), BELLY, {SPINE: (-52,), HEAD: (-16,)})), (.9, pose(legs(-10, 12, .04), {SPINE: (20,), CHEST: (8,), HEAD: (30,), AR: (10, 0, 30), FR: (70,), AL: (10, 0, -30), FL: (70,)}))],
    "getto": [(0, pose(legs(-10, 12, .04), {SPINE: (20,), HEAD: (30,), AR: (10, 0, 30), FR: (70,), AL: (10, 0, -30), FL: (70,)})), (.12, pose(legs(26, -20, .18), {SPINE: (-46, -20), HEAD: (40,), AR: (10, 0, 50), FR: (30,), AL: (10, 0, -50), FL: (30,)})),
              (.8, pose(legs(26, -20, .18), {SPINE: (-46, 20), HEAD: (40,), AR: (10, 0, 50), FR: (30,), AL: (10, 0, -50), FL: (30,)})), (1.2, pose(legs(6, -6, .06), BELLY))],
    # His own doing: feet up, down on his back, round.
    "scivola": [(0, pose(legs(30, -20, .05), {SPINE: (20,), AR: (120, 0, 60), AL: (120, 0, -60)})), (.25, pose({HIPS: (70,), TR: (60,), SR: (-10,), TL: (40,), SL: (-10,), "low": .3}, {HEAD: (-30,), AR: (120, 0, 80), AL: (120, 0, -80)})),
                (.45, pose({HIPS: (84, 40), TR: (50,), SR: (-30,), TL: (30,), SL: (-30,), "low": .56}, {HEAD: (-20,), AR: (60, 0, 80), AL: (60, 0, -80)})), (1.0, pose({HIPS: (84, 200), TR: (60,), SR: (-60,), TL: (30,), SL: (-60,), "low": .56}, {HEAD: (-20,), AR: (90, 0, 60), AL: (90, 0, -60)})),
                (1.7, pose({HIPS: (84, 260), TR: (70,), SR: (-60,), TL: (50,), SL: (-60,), "low": .56}, {HEAD: (-10,), AR: (90, 0, 40), AL: (90, 0, -40)}))],
    "brucia": step(.4, {SPINE: (10,), HEAD: (30, 20), AR: (160, 0, 40), FR: (30,), AL: (150, 0, -50), FL: (40,)}, 40, .04, .06),
    "stagger": DEAD["stagger"], "airborne": DEAD["airborne"], "down": DEAD["down"], "rise": DEAD["rise"],
    # The air goes out of him first, and then the rest.
    "death": [(0, pose(legs(6, -6), BELLY)), (.3, pose(legs(20, -20, .2), {SPINE: (30,), HEAD: (50,), AR: (30, 0, 80), AL: (30, 0, -80)})), (.8, pose(KNEES, {SPINE: (-40,), CHEST: (-20,), HEAD: (-30,), AR: (30, 0, 20), AL: (30, 0, -20), "low": .5})),
              (1.4, pose(KNEES, {SPINE: (-78,), CHEST: (-30,), HEAD: (-20,), AR: (80, 0, 30), AL: (80, 0, -30), "low": .72})), (2.2, pose(KNEES, {SPINE: (-84,), CHEST: (-34,), HEAD: (-20,), AR: (84, 0, 34), AL: (84, 0, -34), "low": .78}))],
}

# He that stands in the priest's place. The censer is in his right hand; the left keeps the book that is not there.
MASS = {AR: (52, 0, 16), FR: (54,), AL: (58, -6, -18), FL: (76,)}
SPREAD = {AR: (96, 0, 64), FR: (30,), AL: (96, 0, -64), FL: (30,)}
CELEBRANTE = {
    "attesa": loop(4.0, [pose(legs(2, -2, .01), MASS, {SPINE: (-2, 0, 1), HEAD: (-6,)}), pose(legs(2, -2, .03), {AR: (56, 0, 18), FR: (58,), AL: (62, -6, -20), FL: (80,), SPINE: (-5, 0, -1), HEAD: (-12, 6)}),
                         pose(legs(2, -2, .01), MASS, {SPINE: (-2, 0, 1), HEAD: (-6, -6)})]),
    # The vow, read: the free hand goes along the lines from the end to the beginning.
    "legge": loop(3.2, [pose(legs(2, -2, .02), {AR: (30, 0, 26), FR: (40,), AL: (74, 20, -10), FL: (60,), SPINE: (-6, -8), HEAD: (-14, 10)}),
                        pose(legs(2, -2, .02), {AR: (34, 0, 30), FR: (44,), AL: (80, -20, -16), FL: (52,), SPINE: (-6, 6), HEAD: (-14, -10)}),
                        pose(legs(2, -2, .04), {AR: (120, 0, 34), FR: (26,), AL: (124, 0, -34), FL: (26,), SPINE: (8,), CHEST: (4,), HEAD: (16,)})]),
    "passo": step(1.5, {**MASS, SPINE: (-6,)}, 22, .02, .03),
    # Round and low: drawn back across the body, and let go.
    "spazza_carica": [(0, pose(legs(3, -3, .02), MASS)), (.5, pose(legs(-20, 24, .10), {SPINE: (4, -44), CHEST: (0, -16), HEAD: (0, 46), AR: (60, -60, 40), FR: (20,), AL: (70, 10), FL: (30,)})),
                      (.95, pose(legs(-24, 28, .14), {SPINE: (4, -56), CHEST: (0, -20), HEAD: (0, 56), AR: (64, -76, 46), FR: (14,), AL: (76, 14), FL: (24,)}))],
    "spazza": [(0, pose(legs(-24, 28, .14), {SPINE: (4, -56), CHEST: (0, -20), HEAD: (0, 56), AR: (64, -76, 46), FR: (14,), AL: (76, 14), FL: (24,)})),
               (.26, pose(legs(28, -24, .16), {SPINE: (-14, 10), CHEST: (0, 6), AR: (62, 0), FR: (4,), AL: (40, -20, -30), FL: (30,)})),
               (.55, pose(legs(30, -26, .16), {SPINE: (-14, 58), CHEST: (0, 22), HEAD: (0, -40), AR: (66, 24), FR: (6, 0, 30), AL: (10, -30, -50), FL: (30,)})),
               (1.1, pose(legs(4, -4, .03), MASS))],
    # Over the head and down.
    "schianta_carica": [(0, pose(legs(3, -3, .02), MASS)), (.55, pose(legs(-22, 26, .04), {SPINE: (16, -10), CHEST: (8,), HEAD: (-14,), AR: (170, 0, 20), FR: (50,), AL: (70, 0, -30), FL: (40,)})),
                        (.95, pose(legs(-26, 30, .04), {SPINE: (22, -14), CHEST: (10,), HEAD: (-20,), AR: (186, 0, 18), FR: (70,), AL: (76, 0, -34), FL: (36,)}))],
    "schianta": [(0, pose(legs(-26, 30, .04), {SPINE: (22, -14), CHEST: (10,), HEAD: (-20,), AR: (186, 0, 18), FR: (70,), AL: (76, 0, -34), FL: (36,)})),
                 (.16, pose(legs(46, -40, .26), {SPINE: (-46, 12), CHEST: (-12,), HEAD: (20,), AR: (70, 0, 4), FR: (0,), AL: (-10, 0, -50), FL: (20,)})),
                 (.7, pose(legs(46, -40, .28), {SPINE: (-48, 12), CHEST: (-12,), HEAD: (24,), AR: (64, 0, 4), FR: (0,), AL: (-14, 0, -50), FL: (20,)})), (1.2, pose(legs(4, -4, .03), MASS))],
    # Both hands to the vault: it rains.
    "piove": [(0, pose(legs(3, -3, .02), MASS)), (.5, pose(legs(-6, 8), {SPINE: (12,), CHEST: (8,), HEAD: (22,), AR: (150, 0, 40), FR: (20,), AL: (150, 0, -40), FL: (20,)})),
              (1.3, pose(legs(-6, 8), {SPINE: (14,), CHEST: (10,), HEAD: (26,), AR: (160, 0, 48), FR: (14,), AL: (160, 0, -48), FL: (14,)})), (1.7, pose(legs(3, -3, .02), MASS))],
    # Three of his own flames, off the tips of the fingers.
    "fiamme": [(0, pose(legs(3, -3, .02), MASS)), (.4, pose(legs(-14, 16, .04), {SPINE: (8, 30), HEAD: (0, -26), AR: (40, 0, 30), FR: (40,), AL: (120, 40, -30), FL: (80,)})),
               (.7, pose(legs(-16, 18, .05), {SPINE: (10, 38), HEAD: (0, -34), AR: (36, 0, 34), FR: (40,), AL: (130, 50, -30), FL: (90,)})),
               (.9, pose(legs(22, -20, .10), {SPINE: (-14, -26), HEAD: (0, 20), AR: (20, 0, 40), FR: (40,), AL: (92, -10, -10), FL: (4,)})), (1.5, pose(legs(3, -3, .02), MASS))],
    # Down the nave, bent double, the mitre first.
    "corre_carica": [(0, pose(legs(3, -3, .02), MASS)), (.4, pose(legs(30, -34, .20), {SPINE: (-34,), CHEST: (-14,), HEAD: (34,), AR: (-20, 0, 40), FR: (30,), AL: (-20, 0, -40), FL: (30,)})),
                     (.7, pose(legs(34, -14, .24), {SPINE: (-38,), CHEST: (-16,), HEAD: (40,), AR: (-34, 0, 44), FR: (36,), AL: (-34, 0, -44), FL: (36,)})),
                     (1.1, pose(legs(36, -40, .28), {SPINE: (-42,), CHEST: (-18,), HEAD: (44,), AR: (-44, 0, 46), FR: (40,), AL: (-44, 0, -46), FL: (40,)}))],
    "corre": step(.56, {SPINE: (-46,), CHEST: (-18,), HEAD: (48,), AR: (-40, 0, 44), FR: (34,), AL: (-40, 0, -44), FL: (34,)}, 48, .10, .06),
    "incastrato": loop(.9, [pose(legs(34, -26, .24), {SPINE: (-66,), CHEST: (-16,), HEAD: (10,), AR: (100, 0, 50), FR: (50,), AL: (100, 0, -50), FL: (50,)}),
                            pose(legs(30, -30, .20), {SPINE: (-60, 8), CHEST: (-14,), HEAD: (0, 14), AR: (110, 0, 54), FR: (40,), AL: (90, 0, -50), FL: (64,)}),
                            pose(legs(34, -26, .26), {SPINE: (-66, -8), CHEST: (-16,), HEAD: (10, -12), AR: (92, 0, 50), FR: (62,), AL: (108, 0, -54), FL: (42,)})]),
    # Turning on himself with it at the end of its chain.
    "gira_carica": [(0, pose(legs(3, -3, .02), MASS)), (.5, pose(legs(-10, 12, .06), {SPINE: (0, -30), AR: (84, -30, 60), FR: (6,), AL: (70, 0, -60), FL: (20,)})), (.9, pose(legs(-10, 12, .08), {SPINE: (4, -46), HEAD: (10, 20), AR: (92, -40, 74), FR: (4,), AL: (84, 0, -70), FL: (10,)}))],
    "gira": [(.1 * n, pose(legs(14 * (-1) ** (n // 2), -14 * (-1) ** (n // 2), .06), {HIPS: (0, -45 * n), SPINE: (-6,), HEAD: (10,), AR: (90, 0, 80), FR: (0,), AL: (80, 0, -70), FL: (16,)})) for n in range(9)],
    # The vow broken: down on his hands, the candles low enough to be reached.
    "crolla": [(0, pose(legs(3, -3, .02), MASS)), (.2, pose(legs(-20, 24, .10), {SPINE: (24,), HEAD: (30,), AR: (130, 0, 60), FR: (50,), AL: (130, 0, -60), FL: (50,)})),
               (.6, pose(KNEES, {SPINE: (-48,), CHEST: (-18,), HEAD: (10,), AR: (104, 0, 16), FR: (10,), AL: (104, 0, -16), FL: (10,), "low": .44}))],
    "aperto": loop(1.6, [pose(KNEES, {SPINE: (-48,), CHEST: (-18,), HEAD: (10,), AR: (104, 0, 16), FR: (10,), AL: (104, 0, -16), FL: (10,), "low": .44}),
                         pose(KNEES, {SPINE: (-54, 4), CHEST: (-20,), HEAD: (2, 8), AR: (108, 0, 18), FR: (20,), AL: (110, 0, -16), FL: (6,), "low": .47})]),
    "colpito": [(0, pose(KNEES, {SPINE: (-48,), CHEST: (-18,), HEAD: (10,), AR: (104, 0, 16), FR: (10,), AL: (104, 0, -16), FL: (10,), "low": .44})),
                (.1, pose(KNEES, {SPINE: (-30, 16), CHEST: (-8,), HEAD: (24, 20), AR: (100, 0, 24), FR: (30,), AL: (120, 0, -30), FL: (30,), "low": .46})),
                (.4, pose(KNEES, {SPINE: (-48,), CHEST: (-18,), HEAD: (10,), AR: (104, 0, 16), FR: (10,), AL: (104, 0, -16), FL: (10,), "low": .44}))],
    "si_alza": [(0, pose(KNEES, {SPINE: (-48,), CHEST: (-18,), HEAD: (10,), AR: (104, 0, 16), FR: (10,), AL: (104, 0, -16), FL: (10,), "low": .44})), (.5, pose(KNEEL, {SPINE: (-20,), HEAD: (-10,), AR: (60, 0, 20), FR: (40,), AL: (60, 0, -20), FL: (40,)})),
                (1.0, pose(legs(-4, 6), {SPINE: (12,), CHEST: (8,), HEAD: (20,)}, SPREAD)), (1.4, pose(legs(3, -3, .02), MASS))],
    # The blessing, the wrong way up: the whole church turns with his hand.
    "capovolge": [(0, pose(legs(3, -3, .02), MASS)), (.7, pose(legs(-6, 8), {SPINE: (14,), CHEST: (8,), HEAD: (24,), AR: (176, 0, 10), FR: (10,), AL: (90, 0, -60), FL: (30,)})),
                  (1.3, pose(legs(-6, 8), {SPINE: (14,), CHEST: (8,), HEAD: (24,), AR: (180, 0, 10), FR: (4,), AL: (96, 0, -70), FL: (24,)})),
                  (1.7, pose(legs(10, -10, .12), {SPINE: (-24,), CHEST: (-8,), HEAD: (-20,), AR: (30, 0, 30), FR: (4,), AL: (60, 0, -70), FL: (24,)})), (2.4, pose(legs(10, -10, .12), {SPINE: (-26,), CHEST: (-8,), HEAD: (-20,), AR: (26, 0, 30), FR: (4,), AL: (60, 0, -70), FL: (24,)}))],
    # He runs, as a candle does, from the hem up.
    "death": [(0, pose(KNEES, {SPINE: (-40,), CHEST: (-14,), HEAD: (10,), AR: (100, 0, 16), AL: (100, 0, -16), "low": .44})), (.7, pose(KNEES, {SPINE: (20,), CHEST: (12,), HEAD: (36,), AR: (170, 0, 30), FR: (20,), AL: (170, 0, -30), FL: (20,), "low": .5})),
              (1.8, pose(KNEES, {SPINE: (0, 0, 16), HEAD: (30,), AR: (80, 0, 70), AL: (60, 0, -80), "low": 1.0})), (3.2, pose(KNEES, {SPINE: (-20, 0, 24), HEAD: (40,), AR: (30, 0, 86), AL: (20, 0, -88), "low": 1.6})),
              (4.2, pose(KNEES, {SPINE: (-24, 0, 26), HEAD: (44,), AR: (20, 0, 88), AL: (16, 0, -88), "low": 2.2}))],
}
CELEBRANTE |= {
    # Off the ground, arms out, the head back: what he reads now goes through the whole church.
    "litania": loop(3.0, [pose(legs(4, -4, -.42), {SPINE: (10, 0, 2), CHEST: (6,), HEAD: (22,), AR: (112, 0, 62), FR: (22,), AL: (112, 0, -62), FL: (22,)}),
                          pose(legs(8, 2, -.52), {SPINE: (14, 6, 0), CHEST: (8,), HEAD: (28, 8), AR: (126, 0, 54), FR: (34,), AL: (104, 0, -68), FL: (12,)}),
                          pose(legs(-4, 4, -.42), {SPINE: (10, 0, -2), CHEST: (6,), HEAD: (22,), AR: (112, 0, 62), FR: (22,), AL: (112, 0, -62), FL: (22,)}),
                          pose(legs(2, 8, -.52), {SPINE: (14, -6, 0), CHEST: (8,), HEAD: (28, -8), AR: (104, 0, 68), FR: (12,), AL: (126, 0, -54), FL: (34,)})]),
    # The chain of the great censer, rung as a bell is: up on his toes after it, and down with all he weighs.
    "suona": loop(1.7, [pose(legs(-6, 8, -.03), {SPINE: (14, -10), CHEST: (8,), HEAD: (26,), AR: (176, 0, 6), FR: (12,), AL: (166, 0, -8), FL: (24,)}),
                        pose(legs(30, -24, .20), {SPINE: (-34, 10), CHEST: (-12,), HEAD: (6,), AR: (72, 0, 6), FR: (52,), AL: (64, 0, -10), FL: (60,)}),
                        pose(legs(34, -28, .24), {SPINE: (-40, 14), CHEST: (-14,), HEAD: (2,), AR: (56, 0, 8), FR: (60,), AL: (48, 0, -12), FL: (68,)})]),
    # The last of it: everything gathered in on the chest, and let go.
    "raccoglie": [(0, pose(legs(3, -3, .02), MASS)), (.6, pose(legs(20, -18, .16), {SPINE: (-30,), CHEST: (-12,), HEAD: (-24,), AR: (58, 18), FR: (112,), AL: (58, -18), FL: (112,)})),
                  (1.6, pose(legs(10, -8, -.20), {SPINE: (-26,), CHEST: (-12,), HEAD: (-28,), AR: (62, 18), FR: (120,), AL: (62, -18), FL: (120,)})),
                  (3.0, pose(legs(6, 2, -.62), {SPINE: (-20,), CHEST: (-10,), HEAD: (-26,), AR: (66, 18), FR: (126,), AL: (66, -18), FL: (126,)}))],
    "libera": [(0, pose(legs(6, 2, -.62), {SPINE: (-20,), CHEST: (-10,), HEAD: (-26,), AR: (66, 18), FR: (126,), AL: (66, -18), FL: (126,)})),
               (.14, pose(legs(-10, 14, -.70), {SPINE: (26,), CHEST: (12,), HEAD: (34,), AR: (104, 0, 84), FR: (0,), AL: (104, 0, -84), FL: (0,)})),
               (1.0, pose(legs(-8, 12, -.62), {SPINE: (24,), CHEST: (12,), HEAD: (32,), AR: (98, 0, 86), FR: (4,), AL: (98, 0, -86), FL: (4,)})),
               (1.7, pose(legs(3, -3, .02), MASS))],
    # The church turned over (celebrante.luau): his hands into the floor up to the wrists, all of him pulling, and up it comes
    # with him, over his head and round; and there he hangs, holding it.
    "afferra": [(0, pose(legs(3, -3, .02), MASS)), (.35, pose(legs(-10, 14), {SPINE: (20,), CHEST: (10,), HEAD: (26,), AR: (168, 0, 34), FR: (24,), AL: (168, 0, -34), FL: (24,)})),
                (.55, pose(KNEES, {SPINE: (-58,), CHEST: (-20,), HEAD: (10,), AR: (112, 0, 34), FR: (6,), AL: (112, 0, -34), FL: (6,), "low": .46})),
                (.95, pose(KNEES, {SPINE: (-52, 6), CHEST: (-16,), HEAD: (30, 10), AR: (106, 0, 36), FR: (16,), AL: (108, 0, -34), FL: (8,), "low": .42})),
                (1.15, pose(KNEES, {SPINE: (-50, -7), CHEST: (-16,), HEAD: (36, -12), AR: (108, 0, 34), FR: (8,), AL: (106, 0, -36), FL: (18,), "low": .40})),
                (1.35, pose(KNEES, {SPINE: (-46, 8), CHEST: (-12,), HEAD: (40, 12), AR: (102, 0, 38), FR: (20,), AL: (104, 0, -36), FL: (10,), "low": .37})),
                (1.55, pose(KNEEL, {SPINE: (-42, -8), CHEST: (-10,), HEAD: (44, -10), AR: (98, 0, 40), FR: (12,), AL: (96, 0, -42), FL: (22,)})),
                (2.0, pose(legs(-12, 18, -.10), {SPINE: (26, 14), CHEST: (14,), HEAD: (36,), AR: (172, 0, 30), FR: (18,), AL: (172, 0, -30), FL: (18,)})),
                (2.7, pose(legs(-6, 22, -.40), {HIPS: (0, 0, 24), SPINE: (18, -30, 14), CHEST: (10,), HEAD: (24, 20), AR: (150, 0, 80), FR: (10,), AL: (40, 0, -70), FL: (30,)})),
                (3.5, pose(legs(10, 18, -.52), {HIPS: (0, 0, -16), SPINE: (12, 26, -12), CHEST: (8,), HEAD: (30, -16), AR: (60, 0, 84), FR: (10,), AL: (150, 0, -78), FL: (12,)})),
                (4.6, pose(legs(8, 16, -.60), {SPINE: (16,), CHEST: (10,), HEAD: (34,), AR: (108, 0, 82), FR: (8,), AL: (108, 0, -82), FL: (8,)}))],
    # Down with it, on the vault: from above, both fists first; and up off them, the arms wide.
    "piomba": loop(.6, [pose(legs(34, -10, -.10), {SPINE: (10,), HEAD: (-20,), AR: (170, 0, 40), FR: (30,), AL: (170, 0, -40), FL: (30,)}),
                        pose(legs(26, -18, -.10), {SPINE: (14,), HEAD: (-24,), AR: (164, 0, 50), FR: (40,), AL: (174, 0, -34), FL: (22,)})]),
    "atterra": [(0, pose(legs(20, -10), {SPINE: (0,), AR: (150, 0, 30), AL: (150, 0, -30)})), (.10, pose(KNEES, {SPINE: (-60,), CHEST: (-22,), HEAD: (6,), AR: (104, 0, 24), FR: (4,), AL: (104, 0, -24), FL: (4,), "low": .50})),
                (.60, pose(KNEES, {SPINE: (-56,), CHEST: (-20,), HEAD: (20,), AR: (104, 0, 24), FR: (6,), AL: (104, 0, -24), FL: (6,), "low": .47})),
                (1.1, pose(legs(-8, 12, .02), {SPINE: (20,), CHEST: (12,), HEAD: (34,), AR: (112, 0, 76), FR: (10,), AL: (112, 0, -76), FL: (10,)})),
                (1.5, pose(legs(-8, 12, .02), {SPINE: (22,), CHEST: (12,), HEAD: (36,), AR: (116, 0, 80), FR: (6,), AL: (116, 0, -80), FL: (6,)})), (1.9, pose(legs(3, -3, .02), MASS))],
    # Something that was his has been broken somewhere in the church, and he feels it in the ribs.
    "strappo": [(0, pose(legs(3, -3, .02), MASS)), (.10, pose(legs(-24, 26, .10), {SPINE: (26, 22, 8), CHEST: (10,), HEAD: (34, -20), AR: (96, 0, 70), FR: (50,), AL: (30, 0, -50), FL: (90,)})),
                (.45, pose(legs(26, -20, .16), {SPINE: (-26, -10, -6), CHEST: (-10,), HEAD: (-14, 14), AR: (50, 24), FR: (108,), AL: (56, -24), FL: (104,)})), (.95, pose(legs(3, -3, .02), MASS))],
}


def flows(clip, every=.05):
    """Keys all along it: into a pose and out of it gently, a blow as sharp as it was; and what hangs from the trunk comes
    a moment after it, the head last."""
    if len(clip) < 3:
        return clip
    late = {AR: .04, AL: .04, FR: .07, FL: .07, HR: .09, HL: .09, HEAD: .06}
    round_ = clip[0][1] == clip[-1][1]
    long = clip[-1][0]
    wide = lambda v: tuple(v) + (0,) * (3 - len(v)) if isinstance(v, tuple) else (v,)

    def at(name, t):
        t = t % long if round_ else max(0, min(long, t))
        n = max(i for i in range(len(clip) - 1) if clip[i][0] <= t + 1e-9)
        (t0, a), (t1, b) = clip[n], clip[n + 1]
        u = (t - t0) / (t1 - t0)
        u = 1 - (1 - u) ** 2 if t1 - t0 < .2 else u * u * (3 - 2 * u) if not round_ or len(clip) < 5 else u + (u * u * (3 - 2 * u) - u) * .7
        none = (0, 0, 0) if name not in ("low", "side", "ahead") else (0,)
        return tuple(round(p + (q - p) * u, 2 if len(none) > 1 else 4) for p, q in zip(wide(a.get(name, none)), wide(b.get(name, none))))
    names = sorted({k for _, p in clip for k in p}, key=str)
    out = []
    for n in range(math.ceil(long / every) + 1):
        t = min(long, n * every)
        p = {}
        for name in names:
            v = at(name, t - late.get(name, 0)) if round_ or t < long else at(name, t)
            p[name] = v if name not in ("low", "side", "ahead") else v[0]
        if p.get("low", 0) > 0:
            p["low"] = round(p["low"] * .72, 4)                # as big as he is, he would go into the floor
        out.append((round(t, 3), p))
    if round_:
        out[-1] = (out[-1][0], out[0][1])
    return out


CELEBRANTE = {k: v if k in ("gira", "death") else [(t, dict(p)) for t, p in flows(v)] for k, v in CELEBRANTE.items()}
HYMN = {AR: (56, 16), FR: (78,), AL: (56, -16), FL: (78,)}
CORISTA = {
    **FALLS,
    "canta": loop(2.4, [pose(legs(3, -3, .02), HYMN, {SPINE: (4, 0, 4), HEAD: (14,)}), pose(legs(3, -3), HYMN, {SPINE: (8, 0, 0), HEAD: (22,)}), pose(legs(-3, 3, .02), HYMN, {SPINE: (4, 0, -4), HEAD: (14,)}), pose(legs(-3, 3), HYMN, {SPINE: (8,), HEAD: (22,)})]),
    "passo": step(.8, {**HYMN, SPINE: (-4,)}, 24),
    # In with the breath, and one note, all of it.
    "fiato": [(0, pose(legs(3, -3), HYMN)), (.35, pose(legs(-10, 12), {SPINE: (14,), CHEST: (8,), HEAD: (20,), AR: (40, 0, 50), FR: (60,), AL: (40, 0, -50), FL: (60,)})), (.7, pose(legs(-12, 14), {SPINE: (18,), CHEST: (12,), HEAD: (26,), AR: (44, 0, 62), FR: (56,), AL: (44, 0, -62), FL: (56,)}))],
    "nota": [(0, pose(legs(-12, 14), {SPINE: (18,), CHEST: (12,), HEAD: (26,), AR: (44, 0, 62), FR: (56,), AL: (44, 0, -62), FL: (56,)})), (.12, pose(legs(20, -18, .10), {SPINE: (-26,), CHEST: (-8,), HEAD: (30,), AR: (60, 0, 80), FR: (4,), AL: (60, 0, -80), FL: (4,)})),
             (.6, pose(legs(20, -18, .10), {SPINE: (-22,), CHEST: (-8,), HEAD: (26,), AR: (56, 0, 84), FR: (4,), AL: (56, 0, -84), FL: (4,)})), (.9, pose(legs(3, -3), HYMN))],
    "death": falls(.60, FACE_DOWN),
}

# ------------------------------------------------------------- the village
LURKS = {AR: (24, 0, 10), FR: (60,), HR: (-30,), AL: (10, 0, -18), FL: (34,)}
OMBRA = {
    **FALLS,
    # Whatever the player can do with something in the hand, it can: their own clips, on it.
    **{k: v for k, v in {**PLAYER, **SHOVEL, **SCYTHE}.items() if k.startswith("duel_") and not any(k.startswith("duel_" + no) for no in ("don", "draw", "taunt", "roll", "dash", "flip", "step", "hurt", "shots"))},
    "specchio": loop(2.2, [pose(legs(16, -14, .06), LURKS, {SPINE: (-14, 6, 3), HEAD: (6, -8, 6)}), pose(legs(18, -16, .10), LURKS, {SPINE: (-20, -4, -3), HEAD: (10, 10, -10)}),
                           pose(legs(14, -16, .07), LURKS, {SPINE: (-14, 8, 0), HEAD: (2, -4, 14)})]),
    "passo": step(.8, {**LURKS, SPINE: (-22,), HEAD: (14,)}, 30, .08),
    # Up out of its own pool.
    "sorge": [(0, pose(KNEES, {SPINE: (-70,), HEAD: (-20,), AR: (120, 0, 30), AL: (120, 0, -30), "low": 1.5})), (.4, pose(KNEES, {SPINE: (-40,), AR: (150, 0, 20), AL: (150, 0, -20), "low": .7})),
              (.8, pose(legs(16, -14, .06), LURKS, {SPINE: (8,), HEAD: (20,)})), (1.0, pose(legs(16, -14, .06), LURKS, {SPINE: (-14, 6, 3), HEAD: (6, -8, 6)}))],
    "gelo": [(0, pose(legs(24, -20, .1), LURKS, {SPINE: (-18, 10), HEAD: (12,), AR: (70, 0, 40)})), (1, pose(legs(24, -20, .1), LURKS, {SPINE: (-18, 10), HEAD: (12,), AR: (70, 0, 40)}))],
    # What was struck with it comes back on it.
    "strazio": loop(.5, [pose(legs(10, -20, .16), {SPINE: (24, 10), CHEST: (10,), HEAD: (30, 20), AR: (90, 0, 70), FR: (50,), AL: (60, 0, -80), FL: (70,)}),
                         pose(legs(-14, 16, .2), {SPINE: (10, -20), CHEST: (6,), HEAD: (24, -26), AR: (60, 0, 80), FR: (70,), AL: (100, 0, -60), FL: (40,)})]),
    "death": [(0, pose(legs(10, -10, .1), {SPINE: (20,), HEAD: (34,), AR: (120, 0, 60), AL: (120, 0, -60)})), (.4, pose(KNEES, {SPINE: (10,), HEAD: (40,), AR: (150, 0, 40), AL: (150, 0, -40), "low": .7})),
              (1.0, pose(KNEES, {SPINE: (-30,), AR: (170, 0, 20), AL: (170, 0, -20), "low": 1.5})), (1.6, pose(KNEES, {SPINE: (-60,), "low": 2.2}))],
}
PANE = {AR: (20, 0, 24), FR: (70,), AL: (20, 0, -24), FL: (70,)}
VETRATA = {
    **FALLS,
    "veglia": loop(3.2, [pose(legs(0, 0), PANE, {HEAD: (0, 0, 4)}), pose(legs(0, 0, -.05), {AR: (28, 0, 34), FR: (64,), AL: (28, 0, -34), FL: (64,), HEAD: (6, 0, -4)})]),
    "scorre": loop(1.4, [pose(legs(-6, -6), {SPINE: (-8,), HEAD: (6,), AR: (0, 0, 40), FR: (30,), AL: (0, 0, -40), FL: (30,)}), pose(legs(-10, -10, -.04), {SPINE: (-10,), HEAD: (8,), AR: (-6, 0, 48), FR: (24,), AL: (-6, 0, -48), FL: (24,)})]),
    "gelo": [(0, pose(legs(0, 0, -.05), PANE, {HEAD: (8, 0, 6)})), (1, pose(legs(0, 0, -.05), PANE, {HEAD: (8, 0, 6)}))],
    # Both arms up and wide: the light goes through, and lies on the floor.
    "accende": [(0, pose(legs(0, 0), PANE)), (.4, pose(legs(0, 0, .04), {SPINE: (-12,), HEAD: (-14,), AR: (50, 0, 6), FR: (110,), AL: (50, 0, -6), FL: (110,)})),
                (.8, pose(legs(0, 0, -.12), {SPINE: (12,), CHEST: (6,), HEAD: (24,), AR: (120, 0, 76), FR: (4,), AL: (120, 0, -76), FL: (4,)})),
                (1.5, pose(legs(0, 0, -.12), {SPINE: (12,), CHEST: (6,), HEAD: (24,), AR: (124, 0, 80), FR: (4,), AL: (124, 0, -80), FL: (4,)}))],
    "mira": [(0, pose(legs(0, 0), PANE)), (.35, pose(legs(-6, 8), {SPINE: (4, 34), HEAD: (0, -30), AR: (-20, 0, 70), FR: (90,), AL: (92, -8), FL: (4,)})), (.7, pose(legs(-6, 8, .03), {SPINE: (6, 42), HEAD: (0, -38), AR: (-30, 0, 78), FR: (80,), AL: (94, -8), FL: (0,)}))],
    "schegge": [(0, pose(legs(-6, 8), {SPINE: (6, 42), HEAD: (0, -38), AR: (-30, 0, 78), FR: (80,), AL: (94, -8), FL: (0,)})), (.12, pose(legs(12, -10, .06), {SPINE: (-14, -34), HEAD: (4, 28), AR: (90, 20), FR: (0,), AL: (0, 0, -60), FL: (30,)})),
                (.6, pose(legs(12, -10, .06), {SPINE: (-12, -30), HEAD: (4, 24), AR: (84, 16), FR: (4,), AL: (0, 0, -60), FL: (30,)})), (.8, pose(legs(0, 0), PANE))],
    # The pool closes on whoever stands in it.
    "chiude": [(0, pose(legs(0, 0), {AR: (100, 0, 70), FR: (4,), AL: (100, 0, -70), FL: (4,), SPINE: (8,)})), (.25, pose(legs(0, 0, .06), {SPINE: (-20,), HEAD: (-10,), AR: (90, -30), FR: (30,), AL: (90, 30), FL: (30,)})), (.8, pose(legs(0, 0), PANE))],
    "death": [(0, pose(legs(0, 0), {SPINE: (20,), HEAD: (30,), AR: (120, 0, 80), AL: (120, 0, -80)})), (.5, pose(legs(0, 0), {HIPS: (24,), SPINE: (10,), AR: (120, 0, 80), AL: (120, 0, -80), "low": .1})),
              (.9, pose(legs(0, 0), {HIPS: (88,), HEAD: (0,), AR: (100, 0, 86), AL: (100, 0, -86), "low": 1.55})), (2.0, pose(legs(0, 0), {HIPS: (88,), AR: (100, 0, 86), AL: (100, 0, -86), "low": 1.6}))],
}


def ticks(long, poses, snap=.05):
    """From one to the next as a second hand goes: at once, and still."""
    out, n = [], len(poses)
    for i in range(n + 1):
        if i:
            out.append((round(long * i / n - snap, 3), poses[i - 1]))
        out.append((round(long * i / n, 3), poses[i % n]))
    return out


SPEAR = {AR: (36, 0, 12), FR: (74,), HR: (-20,), AL: (6, 0, -12), FL: (30,)}
BACKWARD = {AR: (-20, -30, 30), FR: (100,), HR: (-10,), AL: (84, 14), FL: (10,)}
OROLOGIAIO = {
    **FALLS,
    "ticchetta": ticks(2.0, [pose(legs(4, -4, .02), SPEAR, {SPINE: (-4, 0, 4), HEAD: (0, 0, 6)}), pose(legs(4, -4, .02), SPEAR, {SPINE: (-4, 0, -4), HEAD: (0, 0, -6)})]),
    "passo": ticks(1.2, [pose(legs(26, -24, .07), SPEAR, {SPINE: (-8, 6, 4), HEAD: (0, 0, 8)}), pose({TR: (4,), SR: (-6,), TL: (18,), SL: (-56,), "low": .02}, SPEAR, {SPINE: (-6,)}),
                         pose(legs(-24, 26, .07), SPEAR, {SPINE: (-8, -6, -4), HEAD: (0, 0, -8)}), pose({TL: (4,), SL: (-6,), TR: (18,), SR: (-56,), "low": .02}, SPEAR, {SPINE: (-6,)})]),
    "gelo": [(0, pose(legs(26, -24, .07), SPEAR, {SPINE: (-8, 6, 4), HEAD: (0, 0, 8)})), (1, pose(legs(26, -24, .07), SPEAR, {SPINE: (-8, 6, 4), HEAD: (0, 0, 8)}))],
    # The hand set into the ground like a pin: the minute stops round it.
    "segna": [(0, pose(legs(4, -4), SPEAR)), (.4, pose(legs(-10, 14), {SPINE: (12,), HEAD: (20,), AR: (160, 0, 16), FR: (30,), HR: (-60,), AL: (120, 0, -30), FL: (40,)})),
              (.9, pose(legs(-12, 16), {SPINE: (14,), HEAD: (24,), AR: (170, 0, 14), FR: (30,), HR: (-70,), AL: (130, 0, -30), FL: (40,)})),
              (1.05, pose(legs(26, -22, .2), {SPINE: (-34,), HEAD: (20,), AR: (60, 0, 6), FR: (20,), HR: (-80,), AL: (50, 0, -40), FL: (20,)})), (1.6, pose(legs(26, -22, .2), {SPINE: (-34,), HEAD: (20,), AR: (58, 0, 6), FR: (20,), HR: (-80,), AL: (50, 0, -40), FL: (20,)}))],
    # Wound a tooth at a time; he goes off at twelve.
    "carica": ticks(1.2, [pose(legs(-8 - 5 * n, 10 + 5 * n, .03 * n), {SPINE: (2, -12 * n), HEAD: (0, 10 * n, 30 * n), AR: (30 - 14 * n, -10 * n, 14 + 5 * n), FR: (70 + 8 * n,), HR: (-20 + 4 * n,), AL: (40 + 14 * n, 4 * n), FL: (30 - 6 * n,)}) for n in range(1, 5)]),
    "affondo": [(0, pose(legs(-28, 30, .12), {SPINE: (2, -48), HEAD: (0, 40), **BACKWARD})), (.1, pose(legs(52, -44, .26), {SPINE: (-26, 34), CHEST: (0, 12), HEAD: (12, -34), AR: (88, 10), FR: (4,), HR: (-86,), AL: (-30, 0, -40), FL: (20,)})),
                (.65, pose(legs(52, -44, .26), {SPINE: (-26, 34), CHEST: (0, 12), HEAD: (12, -34), AR: (86, 10), FR: (4,), HR: (-86,), AL: (-30, 0, -40), FL: (20,)})), (.95, pose(legs(4, -4), SPEAR))],
    "riavvolge": [(.07 * n, pose(legs(14 * (-1) ** n, -14 * (-1) ** n, .05), {HIPS: (0, 60 * n), SPINE: (6,), HEAD: (0, 0, -40 * n), AR: (70, 0, 70), FR: (20,), AL: (70, 0, -70), FL: (20,)})) for n in range(13)],
    # The spring gone: everything hangs from the hat.
    "scarico": loop(1.4, [pose(legs(14, -10, .16), {SPINE: (-40, 0, 8), CHEST: (-16,), HEAD: (-30, 0, 16), AR: (44, 0, 6), FR: (6,), AL: (40, 0, -6), FL: (6,)}),
                          pose(legs(14, -10, .18), {SPINE: (-42, 0, -6), CHEST: (-16,), HEAD: (-34, 0, -14), AR: (48, 0, 0), FR: (6,), AL: (44, 0, 0), FL: (6,)})]),
    "death": [*[(.12 * n, pose(legs(4, -4, .04 * n), {SPINE: (-6 * n, 0, 9 * (-1) ** n), HEAD: (0, 0, 40 * n), AR: (30, 0, 20 + 8 * n), AL: (30, 0, -20 - 8 * n)})) for n in range(7)],
              (1.2, pose(KNEES, {SPINE: (-50,), HEAD: (-20, 0, 270), AR: (60, 0, 20), AL: (60, 0, -20), "low": .5})), (1.6, pose(KNEES, FACE_DOWN, {"low": .8})), (2.6, pose(KNEES, FACE_DOWN, {"low": .8}))],
}
HEART = {AR: (42, 14), FR: (94, 0, 28), AL: (8, 0, -10), FL: (20,)}
ECO = {
    **SOUL,
    "attesa": loop(3.0, [pose(legs(2, -2), {SPINE: (0, 0, 2), AR: (30, 26), FR: (60,), AL: (30, -26), FL: (60,)}), pose(legs(-2, 2), {SPINE: (4, 0, -2), HEAD: (6, 8), AR: (32, 26), FR: (62,), AL: (32, -26), FL: (62,)})]),
    "ride": loop(.62, [pose(legs(4, -4), {SPINE: (14,), CHEST: (6,), HEAD: (24,), AR: (44, 30), FR: (84,), AL: (-4, 0, -26), FL: (44,)}), pose(legs(4, -4, .05), {SPINE: (4,), HEAD: (12, 8), AR: (48, 30), FR: (92,), AL: (0, 0, -20), FL: (50,)})]),
    "saluta": loop(.9, [pose(legs(4, -4), {AR: (164, 0, 20), FR: (20, 0, 20), AL: (4, 0, -8), FL: (14,), HEAD: (8,)}), pose(legs(4, -4), {AR: (164, 0, 34), FR: (20, 0, -20), AL: (4, 0, -8), FL: (14,), HEAD: (8, 0, 6)})]),
    "corre": step(.56, {SPINE: (-16,), AR: (30, 0, 14), FR: (80,), AL: (30, 0, -14), FL: (80,)}, 44, .03, .07),
    "legge": loop(2.6, [pose(legs(3, -3), {HEAD: (-18, -10), AR: (52, 8), FR: (62,), AL: (52, -8), FL: (62,)}), pose(legs(3, -3), {HEAD: (-18, 10), SPINE: (-3,), AR: (54, 8), FR: (64,), AL: (50, -8), FL: (60,)})]),
    # It comes down over him from the hands up.
    "cera": loop(1.1, [pose(legs(8, -10, .12), {SPINE: (22, 8), CHEST: (8,), HEAD: (40,), AR: (130, 0, 40), FR: (70,), AL: (120, 0, -50), FL: (80,)}), pose(legs(-6, 6, .2), {SPINE: (26, -10), CHEST: (10,), HEAD: (44, 16), AR: (140, 0, 30), FR: (90,), AL: (140, 0, -30), FL: (60,)})]),
    "prega": loop(3.0, [pose(KNEES, {SPINE: (-8,), HEAD: (-20,), AR: (60, 24), FR: (92,), AL: (60, -24), FL: (92,)}), pose(KNEES, {SPINE: (-12,), HEAD: (-26,), AR: (60, 24), FR: (94,), AL: (60, -24), FL: (94,)})]),
    "risponde": [(0, pose(KNEES, {SPINE: (-8,), HEAD: (-20,), AR: (60, 24), FR: (92,), AL: (60, -24), FL: (92,)})), (.8, pose(legs(2, -2), HEART, {HEAD: (10,)})), (3.0, pose(legs(2, -2), HEART, {HEAD: (16,)}))],
    "cade": [(0, pose(legs(2, -2), HEART, {HEAD: (16,)})), (.25, pose(legs(-20, 14, .06), {SPINE: (26,), CHEST: (14,), HEAD: (40,), AR: (60, 0, 80), AL: (60, 0, -80)})), (.8, pose(KNEES, {SPINE: (10,), HEAD: (20,), AR: (30, 0, 60), AL: (30, 0, -60), "low": .5})),
             (1.5, pose(KNEES, FACE_DOWN, {"low": .84})), (6.0, pose(KNEES, FACE_DOWN, {"low": .84}))],
    "firma": loop(1.6, [pose(legs(10, -8, .1), {SPINE: (-34,), CHEST: (-8,), HEAD: (-6,), AR: (74, 16), FR: (24, 0, 10), AL: (60, 0, -10), FL: (20,)}), pose(legs(10, -8, .1), {SPINE: (-34,), CHEST: (-8,), HEAD: (-8,), AR: (74, 2), FR: (28, 0, -6), AL: (60, 0, -10), FL: (20,)})]),
}

CLIPS = {"ombra": OMBRA, "vetrata": VETRATA, "orologiaio": OROLOGIAIO, "eco": ECO, "celebrante": CELEBRANTE, "corista": CORISTA, "portatore": PORTATORE, "prefica": PREFICA, "cerimoniere": CERIMONIERE, "campanaro": CAMPANARO, "velo": VELO, "trainato": TRAINATO, "trainato_piedi": TRAINATO,
         "casellante": CASELLANTE, "esattore": ESATTORE, "fila": FILA, "vedetta": VEDETTA, "tamburino": TAMBURINO, "spurgo": SPURGO,
         "argano": {"death": [(0, {HIPS: (0,)}), (.3, {HIPS: (-70,), "low": .1}), (1.2, {HIPS: (-88,), "low": .2})], "gira": loop(1.0, [{HIPS: (0,)}, {HIPS: (2, 0, 2)}])}}
OVER_WALK = {"cerca"}
