"""How Lisandra fights (tools/make_sposi_boss.py), in the terms of tools/make_fight_clips.py: poses by hand, each arm's
pitches adding up to where the scythe in its fist points, 0 ahead and 90 up; its blade is to her left of the shaft, and
the wrist's roll turns it. A clip that goes round ends as it begins; of the others the last pose is held by whoever
plays them (games/cimitero/mods/cimitero/lisandra.luau), which goes on to the next before they begin again."""
from make_fight_clips import AL, AR, CHEST, FL, FR, HEAD, HIPS, HL, HR, SL, SPINE, SR, TL, TR, pose
from make_fight_clips import legs as bare
from nemici_clips import loop
from nemici_clips import step as pace


def legs(right, left, low=0.0):
    """A stance in a wedding gown: it goes with the knees, and tears where they part too far."""
    return bare(right * .42, left * .42, low * 1.2)


def step(long, arms, wide, low, bob, **more):
    return [(t, {k: (tuple(a * .5 for a in v) if k in (TR, SR, TL, SL) else v) for k, v in p.items()}) for t, p in pace(long, arms, wide * 2, low, bob, **more)]


# On her knees the gown is a pool round her, and what they do under it nobody sees.
KNEEL = {TR: (20,), SR: (-24,), TL: (2,), SL: (-20,), "low": .86}
KNEES = {TR: (12,), SR: (-26,), TL: (12,), SL: (-26,), "low": .94}

UP = {AR: (24, 0, 10), FR: (56,), HR: (14,)}                       # beside her, the butt on the ground
HANG = {AL: (4, 0, -10), FL: (16,)}
WOUND = pose(legs(-30, 34, .10), {SPINE: (-6, -56), CHEST: (0, -18), HEAD: (4, 62), AR: (64, -46), FR: (18,), HR: (-78,), AL: (76, 14), FL: (28,)})
SWUNG = pose(legs(-34, 40, .16), {SPINE: (-12, 52), CHEST: (0, 20), HEAD: (6, -44), AR: (66, 18), FR: (6, 0, 34), HR: (-64,), AL: (20, 0, -44), FL: (34,)})
HIGH = pose(legs(-18, 26, .04), {SPINE: (16,), CHEST: (10,), HEAD: (-6,), AR: (150, 6), FR: (30,), HR: (-50, 0, 88), AL: (140, -10), FL: (46,)})
STUCK = pose(legs(48, -44, .24), {SPINE: (-40,), CHEST: (-12,), HEAD: (26,), AR: (66, 8), FR: (4,), HR: (-34, 0, 88), AL: (70, -14), FL: (12,)})
OPEN_ARMS = {AR: (50, 0, 66), FR: (24,), HR: (0,), AL: (50, 0, -66), FL: (24,)}
FACE_IN_HANDS = {AR: (64, 22), FR: (104, 0, 4), HR: (0,), AL: (64, -22), FL: (104, 0, -4)}
JOINED = {AR: (34, 24), FR: (62, 0, 10), HR: (0,), AL: (34, -24), FL: (62, 0, -10)}

LISANDRA = {
    # Waiting, as one does at an altar: hardly breathing, the other hand open.
    "attesa": loop(3.0, [pose(legs(2, -2, .01), UP, HANG, {SPINE: (0, 0, 1)}), pose(legs(2, -2, .03), UP, {AL: (7, 0, -13), FL: (20,), SPINE: (-3, 0, -1), HEAD: (-5, 4)})]),
    # The pace of somebody going up a nave, one step at a time.
    "incede": step(1.5, {**UP, **HANG, HEAD: (-4,)}, 20, .02, .03),
    # The mowing, from her right; and back again.
    "miete_carica": [(0, pose(legs(4, -4, .02), UP, HANG)), (.34, WOUND),
                     (.62, pose(WOUND, {SPINE: (-8, -64), CHEST: (0, -22), HEAD: (4, 70), AR: (62, -56), HR: (-72,)}))],
    "miete": [(0, pose(WOUND, {SPINE: (-8, -64), CHEST: (0, -22)})), (.12, pose(legs(-6, 10, .18), {SPINE: (-14, -4), HEAD: (6, 4), AR: (70, -10), FR: (4,), HR: (-60,), AL: (66, -4), FL: (16,)})),
              (.24, SWUNG), (.60, pose(SWUNG, {SPINE: (-12, 58), CHEST: (0, 24)}))],
    "rimiete": [(0, pose(SWUNG, {SPINE: (-12, 58), CHEST: (0, 24)})), (.16, pose(legs(30, -26, .14), {SPINE: (-12, 60), CHEST: (0, 24), AR: (60, 18), FR: (10, 0, 44), HR: (-58, 0, 170), AL: (30, 0, -40), FL: (30,)})),
                (.30, pose(legs(20, -14, .18), {SPINE: (-14, 4), AR: (70, -8), FR: (4,), HR: (-60, 0, 180), AL: (50, 0, -30), FL: (20,)})),
                (.40, pose(legs(42, -36, .14), {SPINE: (-8, -52), CHEST: (0, -18), HEAD: (4, 50), AR: (70, -60), FR: (6,), HR: (-64, 0, 180), AL: (30, 0, -50), FL: (20,)})),
                (.80, pose(legs(42, -36, .14), {SPINE: (-8, -58), CHEST: (0, -20), HEAD: (4, 56), AR: (70, -64), FR: (6,), HR: (-64, 0, 180), AL: (24, 0, -46), FL: (24,)}))],
    # Round behind her, and let go; then with nothing in her hands, one of them after it; and caught.
    "lancia_carica": [(0, pose(legs(4, -4, .02), UP, HANG)), (.40, pose(legs(-34, 30, .14), {SPINE: (6, -70), CHEST: (4, -24), HEAD: (0, 84), AR: (84, -76), FR: (4,), HR: (-88,), AL: (86, 10), FL: (4,)})),
                      (.70, pose(legs(-36, 32, .16), {SPINE: (8, -78), CHEST: (4, -28), HEAD: (0, 92), AR: (86, -84), FR: (4,), HR: (-90,), AL: (90, 8), FL: (2,)}))],
    "lancia": [(0, pose(legs(-36, 32, .16), {SPINE: (8, -78), CHEST: (4, -28), HEAD: (0, 92), AR: (86, -84), FR: (4,), HR: (-90,), AL: (90, 8), FL: (2,)})),
               (.14, pose(legs(-44, 48, .20), {SPINE: (-20, 50), CHEST: (0, 20), HEAD: (12, -50), AR: (92, 10), FR: (0,), HR: (0,), AL: (-20, 0, -40), FL: (20,)})),
               (.50, pose(legs(-44, 48, .20), {SPINE: (-22, 56), CHEST: (0, 22), HEAD: (12, -56), AR: (90, 14), FR: (4,), HR: (0,), AL: (-24, 0, -44), FL: (20,)}))],
    "vuota": loop(1.4, [pose(legs(-14, 16, .06), {SPINE: (-8, 20), HEAD: (4, -16), AR: (84, 8), FR: (6,), HR: (10,), AL: (0, 0, -26), FL: (30,)}),
                        pose(legs(-14, 16, .09), {SPINE: (-12, 24), HEAD: (6, -20), AR: (92, 6), FR: (10,), HR: (24,), AL: (6, 0, -30), FL: (36,)})]),
    "riprende": [(0, pose(legs(-14, 16, .08), {SPINE: (-10, 22), AR: (92, 6), FR: (4,), HR: (-10,), AL: (4, 0, -30), FL: (30,)})),
                 (.10, pose(legs(-34, 30, .14), {SPINE: (10, -40), CHEST: (0, -14), HEAD: (0, 40), AR: (80, -60), FR: (20,), HR: (-80,), AL: (40, 0, -40), FL: (20,)})),
                 (.50, pose(legs(2, -2, .02), UP, HANG))],
    # Gone into the veil: round on herself, smaller.
    "svanisce": [(0, pose(legs(2, -2, .02), UP, HANG)), (.16, pose(legs(20, -10, .12), {HIPS: (0, 90), SPINE: (-20, 20), HEAD: (-20,), AR: (50, 10), FR: (70,), HR: (-30,), AL: (60, -10), FL: (90,)})),
                 (.34, pose(KNEEL, {HIPS: (0, 260), SPINE: (-40, 30), CHEST: (-10,), HEAD: (-30,), AR: (50, 14), FR: (90,), HR: (-60,), AL: (60, -14), FL: (100,)})),
                 (.50, pose(KNEEL, {HIPS: (0, 360), SPINE: (-56, 30), CHEST: (-14,), HEAD: (-36,), AR: (50, 14), FR: (90,), HR: (-60,), AL: (60, -14), FL: (100,)}))],
    # And out of it behind somebody, with the blade up; down; and there it stays, in the stone.
    "alza": [(0, pose(KNEEL, {SPINE: (-30,), HEAD: (-10,), AR: (90, 6), FR: (40,), HR: (-40, 0, 88), AL: (90, -10), FL: (50,)})), (.22, HIGH), (.60, pose(HIGH, {SPINE: (22,), CHEST: (12,)}))],
    "cala": [(0, pose(HIGH, {SPINE: (22,), CHEST: (12,)})), (.12, STUCK), (.40, STUCK)],
    "piantata": loop(.5, [STUCK, pose(STUCK, {SPINE: (-32, 6), AR: (62, 8), AL: (66, -14), "low": .20}), pose(STUCK, {SPINE: (-34, -6), AR: (64, 8), AL: (68, -14), "low": .22})]),
    "strappa": [(0, STUCK), (.20, pose(legs(20, -40, .16), {SPINE: (14, -16), HEAD: (-6,), AR: (90, 4), FR: (40,), HR: (-50, 0, 60), AL: (90, -10), FL: (40,)})), (.50, pose(legs(2, -2, .02), UP, HANG))],
    # The shaft across her: it rings.
    "para": [(0, pose(legs(-16, 22, .08), {SPINE: (4, -20), HEAD: (0, 16), AR: (72, 10), FR: (44,), HR: (-10, 60, 0), AL: (80, -8), FL: (50,)})),
             (.10, pose(legs(-30, 30, .14), {SPINE: (12, -26), HEAD: (-4, 20), AR: (66, 10), FR: (62,), HR: (-20, 70, 0), AL: (74, -8), FL: (66,)})),
             (.40, pose(legs(-16, 22, .08), {SPINE: (2, -20), HEAD: (0, 16), AR: (70, 10), FR: (46,), HR: (-10, 60, 0), AL: (78, -8), FL: (52,)}))],
    "colpita": [(0, pose(legs(-20, 26, .06), {SPINE: (22, 24), CHEST: (10,), HEAD: (20, 20), AR: (30, 0, 44), FR: (30,), HR: (-20,), AL: (50, 0, -40), FL: (30,)})),
                (.14, pose(legs(-34, 34, .12), {SPINE: (30, 30), CHEST: (12,), HEAD: (26, 24), AR: (44, 0, 60), FR: (30,), HR: (-20,), AL: (66, 0, -54), FL: (30,)})),
                (.44, pose(legs(-6, 10, .04), {SPINE: (-10, 6), HEAD: (-16,), AR: (20, 0, 10), FR: (50,), HR: (10,), AL: (14, 0, -10), FL: (20,)}))],
    # On one knee, holding on to it: hers for the taking.
    "crolla": [(0, pose(legs(-20, 24, .10), {SPINE: (16, 10), HEAD: (16,), AR: (50, 0, 20), FR: (40,), HR: (0,), AL: (50, 0, -50), FL: (30,)})),
               (.30, pose(KNEEL, {SPINE: (-26,), HEAD: (-20,), AR: (70, 0, 8), FR: (30,), HR: (16,), AL: (60, -10), FL: (60,)}))],
    "in_ginocchio": loop(1.6, [pose(KNEEL, {SPINE: (-26,), HEAD: (-20,), AR: (70, 0, 8), FR: (30,), HR: (16,), AL: (60, -10), FL: (60,)}),
                               pose(KNEEL, {SPINE: (-34, 4), HEAD: (-26,), AR: (74, 0, 8), FR: (34,), HR: (16,), AL: (64, -10), FL: (54,)})]),
    "si_rialza": [(0, pose(KNEEL, {SPINE: (-26,), HEAD: (-20,), AR: (70, 0, 8), FR: (30,), HR: (16,), AL: (60, -10), FL: (60,)})),
                  (.35, pose(legs(30, -10, .16), {SPINE: (-14,), AR: (40, 0, 8), FR: (44,), HR: (10,), AL: (20,), FL: (30,)})), (.6, pose(legs(2, -2, .02), UP, HANG))],
    # The guests are called to their feet.
    "invoca": [(0, pose(legs(2, -2, .02), UP, HANG)), (.4, pose(legs(-8, 10, .04), {SPINE: (-20,), HEAD: (-10,), AR: (24, 0, 10), FR: (56,), HR: (10,), AL: (40, 0, -20), FL: (20,), HL: (30,)})),
               (.95, pose(legs(-8, 10), {SPINE: (14,), CHEST: (10,), HEAD: (22,), AR: (24, 0, 10), FR: (56,), HR: (6,), AL: (160, 0, -24), FL: (10,), HL: (40,)})),
               (1.4, pose(legs(-8, 10), {SPINE: (16,), CHEST: (10,), HEAD: (26,), AR: (24, 0, 10), FR: (56,), HR: (4,), AL: (166, 0, -30), FL: (4,), HL: (50,)}))],
    # The butt of the shaft, on the stone, as a beadle does: a ring goes out from it.
    "batte": [(0, pose(legs(2, -2, .02), {AR: (70, 0, 8), FR: (40,), HR: (-20,), AL: (76, -12), FL: (60,)})), (.26, pose(legs(-6, 8), {SPINE: (12,), CHEST: (8,), HEAD: (10,), AR: (120, 0, 6), FR: (30,), HR: (-60,), AL: (126, -10), FL: (40,)})),
              (.40, pose(legs(24, -22, .16), {SPINE: (-24,), HEAD: (8,), AR: (56, 0, 8), FR: (44,), HR: (14,), AL: (60, -12), FL: (60,)})), (.70, pose(legs(24, -22, .14), {SPINE: (-20,), HEAD: (8,), AR: (56, 0, 8), FR: (44,), HR: (10,), AL: (60, -12), FL: (60,)}))],
    # Out with it as with a crook, and in.
    "aggancia": [(0, pose(legs(-36, 40, .16), {SPINE: (-26, 20), CHEST: (0, 12), HEAD: (16, -26), AR: (100, 4), FR: (0,), HR: (-70,), AL: (20, 0, -40), FL: (20,)})),
                 (.45, pose(legs(-36, 40, .16), {SPINE: (-28, 22), CHEST: (0, 12), HEAD: (16, -28), AR: (102, 4), FR: (0,), HR: (-72,), AL: (24, 0, -44), FL: (20,)})),
                 (.62, pose(legs(-44, 26, .18), {SPINE: (18, -44), CHEST: (6, -14), HEAD: (-4, 44), AR: (30, -20), FR: (96,), HR: (-110,), AL: (60, -10), FL: (40,)})),
                 (.90, pose(legs(-44, 26, .18), {SPINE: (16, -46), CHEST: (6, -14), HEAD: (-4, 46), AR: (28, -20), FR: (96,), HR: (-108,), AL: (60, -10), FL: (40,)}))],
    # The first dance, on her own: round and round with it at arm's length.
    "valzer": loop(.72, [pose({TR: (24,), SR: (-44,), TL: (2,), SL: (-6,)} if n % 4 < 2 else {TL: (24,), SL: (-44,), TR: (2,), SR: (-6,)},
                              {HIPS: (0, 45 * n), SPINE: (8, -10), HEAD: (10,), AR: (84, 0, 0), FR: (0,), HR: (-88,), AL: (80, 0, -70), FL: (10,), "low": .04}) for n in range(8)]),
    # Over her shoulder, as it is done; five black roses come down.
    "bouquet": [(0, pose(legs(2, -2, .02), {AR: (24, 0, 10), FR: (56,), HR: (10,), AL: (40, -14), FL: (80,)})), (.4, pose(legs(6, 6, .12), {SPINE: (-24,), HEAD: (-10,), AR: (24, 0, 10), FR: (56,), HR: (20,), AL: (30, -10), FL: (60,)})),
                (.62, pose(legs(-6, 8), {SPINE: (22,), CHEST: (12,), HEAD: (30,), AR: (24, 0, 10), FR: (56,), HR: (0,), AL: (176, 0, -10), FL: (30,)})), (1.0, pose(legs(-6, 8), {SPINE: (18,), CHEST: (10,), HEAD: (30,), AR: (24, 0, 10), FR: (56,), HR: (0,), AL: (170, 0, -30), FL: (10,)}))],
    # The scythe has had enough of being held. Off the ground, by the chest, weeping.
    "appesa": loop(3.2, [pose({TR: (6,), SR: (-24,), TL: (-6,), SL: (-34,)}, OPEN_ARMS, {SPINE: (18,), CHEST: (12,), HEAD: (34, 8)}),
                         pose({TR: (-4,), SR: (-34,), TL: (6,), SL: (-22,)}, OPEN_ARMS, {SPINE: (12, 6), CHEST: (10,), HEAD: (20, -10), AR: (60, 0, 56), AL: (40, 0, -72), "low": .04})]),
    "piange": loop(2.2, [pose(KNEES, FACE_IN_HANDS, {SPINE: (-26,), HEAD: (-26,)}), pose(KNEES, FACE_IN_HANDS, {SPINE: (-34,), HEAD: (-30,), "low": .96}),
                         pose(KNEES, FACE_IN_HANDS, {SPINE: (-28,), HEAD: (-26,)}), pose(KNEES, FACE_IN_HANDS, {SPINE: (-36,), HEAD: (-32,), "low": .97})]),
    "ascolta": loop(2.6, [pose(KNEES, {SPINE: (-6,), HEAD: (14,), AR: (20, 6), FR: (30,), HR: (0,), AL: (20, -6), FL: (30,)}), pose(KNEES, {SPINE: (-9,), HEAD: (17, 3), AR: (22, 6), FR: (32,), HR: (0,), AL: (22, -6), FL: (32,)})]),
    "calma": loop(3.4, [pose(legs(1, -1, .01), JOINED, {SPINE: (-2,), HEAD: (-4,)}), pose(legs(1, -1, .03), JOINED, {SPINE: (-5, 0, 1), HEAD: (-8, 5)})]),
}
MORTE = {
    # The hourglass held up before it, and looked at; and turned over.
    "clessidra": loop(3.6, [pose(legs(1, -1, .01), {AR: (58, 8), FR: (40,), HR: (-94,), AL: (10, 0, -10), FL: (30,), SPINE: (-3,), HEAD: (-6, -8)}),
                            pose(legs(1, -1, .03), {AR: (60, 8), FR: (42,), HR: (-96,), AL: (12, 0, -12), FL: (34,), SPINE: (-6,), HEAD: (-10, -10)})]),
    "gira": [(0, {AR: (58, 8), FR: (40,), HR: (-94,), SPINE: (-3,), HEAD: (-6, -8)}), (.5, {AR: (70, 8), FR: (40,), HR: (-20,), SPINE: (4,), HEAD: (0, -8)}),
             (1.0, {AR: (58, 8), FR: (40,), HR: (84,), SPINE: (-3,), HEAD: (-6, -8)}), (1.6, {AR: (58, 8), FR: (40,), HR: (86,), SPINE: (-4,), HEAD: (-8, -8)})],
}
CLIPS = {"lisandra": LISANDRA, "morte": MORTE}
