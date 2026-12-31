#!/usr/bin/env python3
"""Pepe, Bruno and the big bomb (games/soglia, cripta.luau): clips "bom_*", and Pepe's mallet.

    tools/make_famiglia_clips.py        (needs nothing but Python; then tools/share_models.py)

Both have them all, in a file of their own beside each, famiglia_<who>.bin, for the others have no room left. Places as in
make_buggy_clips.py: to the right, up, ahead, from between the feet, in metres. Of the match they pull at, the middle is
PULL ahead of either: they stand twice that apart.
"""
import json
import math
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_buggy_clips import SOLE, TAU, add, ease, mix, stands  # noqa: E402
from make_nocciolo_clips import MIDDLE, SOGLIA, bump, turned  # noqa: E402
from make_risorti_clips import Own  # noqa: E402

PULL = .46


def martella(t):
    """At the bomb before his feet, and lower: the mallet all the way back, and down on it."""
    up, down = ease(t, 0, .44), ease(t, .48, .60)
    k = up * (1 - down)
    j = .02 * math.sin((t - .6) * 60) * (1 - ease(t, .6, .85)) if t > .6 else 0
    low = 1 - k
    hand = mix((.10, .46, .48), (.20, 1.38, -.16), k)
    return stands(seat=(0, .47 + .05 * k + j, -.08 * low), hips=(-20 * low + 6 * k, 0), spine=(-12 * low + 8 * k, -8 * k), chest=(-8 * low + 10 * k, -10 * k), neck=(6,), head=(4 - 6 * k,),
                  hand_R=hand, hand_L=add(hand, (-.14, -.05, .02)), elbow_R=(1, -.1, -.4), elbow_L=(-1, -.1, -.4), foot_L=(-.16, SOLE, .14), foot_R=(.16, SOLE, -.12), knee_L=(-.4, .3, 1), knee_R=(.4, .3, 1))


def apre(t):
    """His device held out in both hands towards the ground, and turned over like a key."""
    out, back = ease(t, .05, .35), ease(t, .85, 1)
    k = out * (1 - back)
    turn = ease(t, .42, .62)
    shake = .010 * math.sin(t * 90) * k
    return stands(seat=(0, .50, -.03 * k), hips=(-10 * k,), spine=(-6 * k,), chest=(-6 * k, 0, 6 * turn * k), neck=(4,), head=(-10 * k,),
                  hand_R=mix((.27, .52, .05), (.10 * math.cos(turn * math.pi) + shake, .74 + .08 * math.sin(turn * math.pi), .50), k),
                  hand_L=mix((-.27, .52, .05), (-.10 * math.cos(turn * math.pi) + shake, .74 - .08 * math.sin(turn * math.pi), .50), k),
                  foot_L=(-.16, SOLE, .10), foot_R=(.16, SOLE, -.10), knee_L=(-.4, .3, 1), knee_R=(.4, .3, 1))


def tira(way):
    """Two hands to the same match: his way, and then the other's. `way` is whose turn it is first."""
    def made(t):
        g = math.sin(t * TAU) * way                          # 1: he has it nearer
        q = math.sin(t * 4 * TAU) * .012
        hands = (q, .92 + .03 * abs(g), PULL - .16 * g - .06)
        return stands(seat=(q, .46, -.10 * g - .06), hips=(6 + 12 * g, 0, 3 * q * 50), spine=(4 + 8 * g,), chest=(2 + 6 * g,), neck=(4,), head=(-6 - 6 * g, 0, 8 * math.sin(t * 2 * TAU)),
                      hand_L=add(hands, (-.05, -.02, 0)), hand_R=add(hands, (.05, .02, 0)), elbow_L=(-1, -.5, -.3), elbow_R=(1, -.5, -.3),
                      foot_L=(-.15, SOLE, .20), foot_R=(.15, SOLE, -.18), knee_L=(-.3, .4, 1), knee_R=(.3, .4, 1), sole_L=(10 * max(0, g), 8))
    return made


def guarda(t):
    """It goes by from the top to the bottom, again and again, and his whole head goes with it."""
    down = ease(t, 0, .72) - ease(t, .74, 1)
    return stands(seat=(0, .53 - .015 * down, 0), hips=(-3 * down,), spine=(6 - 10 * down,), chest=(8 - 14 * down,), neck=(18 - 28 * down,), head=(24 - 44 * down,),
                  hand_L=(-.20, .60, .12), hand_R=(.20, .60, .12), elbow_L=(-1, -.3, -.4), elbow_R=(1, -.3, -.4))


# Where their wrists are on their heads, from the head's joint: at the sides, high up and to the back; and which way the
# fingers go, over it. Pepe's hair is all round his, and his hands are in it.
CROWN = {"pepe": ((.35, .34, -.10), (-1, .1, -.2)), "bruno": ((.155, .29, -.09), (-1, .1, -.3))}
PEEK = {"pepe": (1.45, 4.2, 7.0), "bruno": (1.85, 4.8, 7.7)}  # seconds: not both at once
SHELTER = 10.0                                                # longer than any scene keeps them down (the valley, 7): the game plays a clip over and over


def riparo(who):
    """Down he goes and curls up, hands over his head and forearms by his face; a look from under them now and then, and down again.
    The hands are held to the head (on_), so they are on it however he bends."""
    (x, y, z), (fx, fy, fz) = CROWN[who]

    def made(t):
        s = t * SHELTER
        start = bump(s, 0, .20)                              # it takes him by surprise: shoulders up, hands half way
        down = ease(s, .08, .40) + .10 * bump(s, .30, .62)
        hands = ease(s, .10, .46)
        round_ = bump(s, .10, .46)                           # by the outside, not through his face
        tight = bump(s, .95, 1.35)
        look = sum(ease(s, at, at + .22) - ease(s, at + .55, at + .75) for at in PEEK[who])
        shake = math.sin(s * 7 * TAU) * .006 * ease(s, .40, .60) * (1 - .6 * look)
        curl = down + .08 * tight - .14 * look
        out = {}
        for side, w in (("L", -1), ("R", 1)):
            out["hand_" + side] = add(mix((.27 * w, .52, .05), (.34 * w, .86, .22), hands), (.08 * w * round_, 0, .10 * round_ + .05 * start))
            out["on_" + side] = ("head", (x * w, y - .02 * tight, z), hands)
            out["fingers_" + side] = ("head", (fx * w, fy, fz), (.60 - .42 * look) * ease(s, .26, .50))
            out["elbow_" + side] = mix((.6 * w, -.2, -1), ((.45 - .2 * tight) * w, -.75, .8), hands)
        return stands(seat=(shake, .53 + .015 * start - .30 * curl, -.10 * curl), hips=(4 * start - 16 * curl, 0, 2 * look), spine=(-20 * curl,), chest=(3 * start - 20 * curl,),
                      neck=(5 * start - 8 * curl,), head=(8 * start - 10 * down + 28 * look, 16 * look, shake * 200),
                      foot_L=(-.15, SOLE, .10), foot_R=(.15, SOLE + .04 * min(1, down), -.10), knee_L=(-.55, .4, 1), knee_R=(.55, .4, 1), sole_R=(-24 * min(1, down), -10), **out)
    return made


RISES = {"bom_riparo_su": .8, "bom_china_su": .55}           # seconds, as mods/miccia/scena.luau has them in ticks


def riparo_su(who):
    """Out from under his hands and up, slower than he went down."""
    down = riparo(who)
    return lambda t: down((.52 * (1 - ease(t, 0, 1))) / SHELTER)


def vola(t):
    """The blast: off his feet, over on his back, legs in the air; and up on his elbows."""
    off, land, sits = ease(t, 0, .20), ease(t, .26, .42), ease(t, .70, 1)
    air = bump(t, 0, .42)
    lie = off * (1 - .45 * sits)
    legs = bump(t, .30, .72)
    y = mix((.40,), (.14,), land)[0] + .45 * air
    return stands(seat=(0, y, -.12 * off - .30 * land), hips=(84 * lie,), spine=(6 - 20 * sits,), chest=(4 - 16 * sits,), neck=(-10 * land,), head=(-14 * land - 6 * sits,),
                  hand_L=mix((-.50, 1.0 + .3 * air, .2), (-.42, .06, -.66), land), hand_R=mix((.50, 1.0 + .3 * air, .2), (.42, .06, -.66), land), elbow_L=(-1, .4, -.4), elbow_R=(1, .4, -.4),
                  foot_L=mix((-.20, .40 + .4 * air, .40), (-.22, .10 + .62 * legs, .22 - .20 * legs), land), foot_R=mix((.20, .50 + .4 * air, .36), (.20, .10 + .54 * legs, .26 - .10 * legs), land),
                  knee_L=(-.4, 1, .3), knee_R=(.4, 1, .3), sole_L=(50, 10), sole_R=(50, -10))


# The fist before their mouths, from the head's joint, and the other hand, that waves the smoke off, before the face.
MOUTH = {"pepe": (.05, .10, .27), "bruno": (.05, .06, .25)}


def tossisce(who):
    """On his feet, all smoke: a fist to his mouth, a hand waving it off. The fist goes where the mouth goes (on_)."""
    def made(t):
        c = max(0.0, math.sin(t * 3 * TAU)) * (1 if t < .66 else 0)
        w = math.sin(t * 5 * TAU)
        return stands(seat=(0, .50 - .015 * c, -.03), hips=(-8 - 5 * c,), spine=(-8 - 6 * c,), chest=(-6 - 6 * c,), neck=(-4,), head=(-6 - 8 * c,),
                      hand_R=(.10, 1.0, .40), on_R=("head", MOUTH[who], 1), elbow_R=(1, -.9, .25), fingers_R=("head", (-1, .15, .1), .5),
                      hand_L=(-.36 + .11 * w, 1.10, .42), elbow_L=(-1, -.8, .1), foot_L=(-.14, SOLE, .06), foot_R=(.14, SOLE, -.06))
    return made


def esulta(t):
    """Both fists up, and a hop."""
    h = abs(math.sin(t * TAU))
    return stands(seat=(0, .47 + .16 * h, 0), hips=(4,), spine=(4,), chest=(8 * h,), neck=(6,), head=(12 * h, 0, 8 * math.sin(t * TAU)),
                  hand_L=(-.30, 1.24 + .20 * h, .06), hand_R=(.30, 1.24 + .20 * h, .06), elbow_L=(-1, 0, 0), elbow_R=(1, 0, 0),
                  foot_L=(-.14, SOLE + .16 * max(0, h - .3), .03), foot_R=(.14, SOLE + .16 * max(0, h - .3), -.03), knee_L=(-.5, .3, 1), knee_R=(.5, .3, 1), sole_L=(-30 * h, 10), sole_R=(-30 * h, -10))


def via(t, *stops):
    """Through those places, each with its moment, slowing down at every one."""
    for (a, v), (b, w) in zip(stops, stops[1:]):
        if t < b:
            return mix(v, w, ease(t, a, b))
    return stops[-1][1]


THROWN = .4                                                   # seconds: it leaves his hand here (mods/miccia/scena.luau, S.THROWN)


def lancia(t):
    """One hand, over the shoulder: his weight goes back with it, a step, and it is gone; the arm goes on down across him."""
    a, b, c, d, e = .22, .335, .50, .66, 1.0                 # back; gone; through; and at rest again
    return stands(seat=via(t, (0, (0, .53, 0)), (a, (.03, .50, -.09)), (b, (-.02, .50, .05)), (c, (-.03, .47, .08)), (d, (-.03, .48, .07)), (e, (0, .53, 0))),
                  hips=via(t, (0, (0, 0, 0)), (a, (7, -22, 0)), (b, (-6, 8, 0)), (c, (-16, 18, 0)), (d, (-14, 15, 0)), (e, (0, 0, 0))),
                  spine=via(t, (0, (0, 0, 0)), (a, (6, -12, 0)), (b, (-4, 6, 0)), (c, (-10, 10, 0)), (d, (-8, 8, 0)), (e, (0, 0, 0))),
                  chest=via(t, (0, (0, 0, 0)), (a, (6, -14, 0)), (b, (-2, 6, 0)), (c, (-8, 12, 0)), (d, (-6, 9, 0)), (e, (0, 0, 0))),
                  neck=via(t, (0, (0, 0, 0)), (a, (-3, 20, 0)), (c, (8, -14, 0)), (d, (8, -12, 0)), (e, (0, 0, 0))),
                  head=via(t, (0, (0, 0, 0)), (a, (-2, 26, 0)), (c, (16, -24, 0)), (d, (18, -20, 0)), (e, (0, 0, 0))),
                  hand_R=via(t, (0, (.27, .52, .05)), (a * .45, (.40, .62, -.22)), (a, (.36, 1.10, -.34)), (b, (.18, 1.26, .30)), (c, (-.02, .66, .48)), (d, (.02, .58, .42)), (e, (.27, .52, .05))),
                  hand_L=via(t, (0, (-.27, .52, .05)), (a, (-.16, .98, .44)), (b, (-.34, .74, .10)), (c, (-.38, .60, -.16)), (d, (-.36, .58, -.12)), (e, (-.27, .52, .05))),
                  elbow_R=via(t, (0, (.6, -.2, -1)), (a, (1, .1, -.5)), (b, (1, .3, -.1)), (c, (1, -.3, -.4)), (e, (.6, -.2, -1))), elbow_L=(-1, -.4, -.5),
                  foot_L=via(t, (0, (-.11, SOLE, 0)), (a, (-.12, SOLE + .10, .10)), (b, (-.13, SOLE, .24)), (d, (-.13, SOLE, .24)), ((d + e) / 2, (-.12, SOLE + .05, .12)), (e, (-.11, SOLE, 0))),
                  foot_R=via(t, (0, (.11, SOLE, 0)), (a, (.13, SOLE, -.03)), (b, (.13, SOLE + .03, -.05)), (c, (.13, SOLE + .05, -.05)), (d, (.13, SOLE + .04, -.05)), (e, (.11, SOLE, 0))),
                  sole_R=(-26 * (ease(t, a, c) - ease(t, d, e)), -14))


# What they are asked to hold as long as the scene lasts: quickly there, and then only alive.
HELD = 10.0
def porge(t):
    """Something held out to whoever is before him, his other hand under it a moment, and a small bow over it."""
    s = t * HELD
    k, b = ease(s, 0, .55), math.sin(s * TAU / 3.2)
    return stands(seat=(0, .53 - .02 * k, .02 * k), hips=(-7 * k,), spine=(-5 * k,), chest=(-3 * k + b,), neck=(6 * k,), head=(5 * k + b, 0, 5 * k),
                  hand_R=mix((.27, .52, .05), (.10, .80 + .008 * b, .50), k), hand_L=mix((-.27, .52, .05), (-.05, .72 + .008 * b, .36), k),
                  elbow_R=mix((.6, -.2, -1), (1, -.8, -.2), k), elbow_L=mix((-.6, -.2, -1), (-1, -.8, -.1), k), wrist_R=(25 * k,),
                  foot_L=(-.12, SOLE, .10 * k), foot_R=(.12, SOLE, -.05 * k))


def china(t):
    """Down on one knee, one hand on the other: something is put on the ground before him, or a fuse there is lit."""
    s = t * HELD
    k, j = ease(s, 0, .50), .010 * math.sin(s * 9) * ease(s, .5, .8)
    return stands(seat=(0, .53 - .24 * k, -.05 * k), hips=(-20 * k, 6 * k), spine=(-16 * k,), chest=(-12 * k, 6 * k), neck=(2 * k,), head=(-8 * k, 0, 3 * k),
                  hand_R=mix((.27, .52, .05), (.07 + j, .17 + j, .46), k), hand_L=mix((-.27, .52, .05), (-.15, .42, .20), k), elbow_R=mix((.6, -.2, -1), (1, .2, -.2), k), elbow_L=(-1, -.1, -.4),
                  foot_L=(-.14, SOLE + .06 * bump(s, 0, .4), .16 * k), foot_R=(.13, SOLE + .05 * k, -.20 * k), knee_L=(-.35, .6, 1), knee_R=(.35, -.1, 1), sole_R=(-38 * k, -8))


def china_su(t):
    """And up from that knee."""
    return china(.50 * (1 - ease(t, 0, 1)) / HELD)


def accende(t):
    """A match held to what is on a table before him, at arm's length, and his face kept well back."""
    s = t * HELD
    k, j = ease(s, 0, .40), .008 * math.sin(s * 11)
    return stands(seat=(0, .53 - .02 * k, -.02 * k), hips=(-8 * k, 10 * k), spine=(-8 * k, 6 * k), chest=(-4 * k, 6 * k), neck=(8 * k, -10 * k), head=(6 * k, -10 * k, -6 * k),
                  hand_R=mix((.27, .52, .05), (.08 + j, .94 + j, .54), k), hand_L=mix((-.27, .52, .05), (-.36, .62, -.06), k), elbow_R=mix((.6, -.2, -1), (1, -.6, -.1), k), elbow_L=(-1, -.2, -.6),
                  foot_L=(-.13, SOLE, .02), foot_R=(.13, SOLE, .12 * k))


def congegno(t):
    """The device on his left wrist, brought up before his eyes; the other hand taps at it, and turns something."""
    s = t * HELD
    k, tap = ease(s, 0, .45), abs(math.sin(s * TAU * 1.6)) * (1 if s % 2.6 > 1.1 else 0) * ease(s, .5, .7)
    return stands(seat=(0, .53 - .01 * k, 0), hips=(-2 * k,), spine=(-4 * k,), chest=(-4 * k, 6 * k), neck=(-6 * k, 4 * k), head=(-20 * k, 6 * k, 4 * k),
                  hand_L=mix((-.27, .52, .05), (.10, .79, .36), k), elbow_L=mix((-.6, -.2, -1), (-1, -.35, .25), k),
                  hand_R=mix((.27, .52, .05), (.10, .87 + .05 * tap, .32 - .02 * tap), k), elbow_R=mix((.6, -.2, -1), (1, -.4, .1), k), foot_L=(-.12, SOLE, .04), foot_R=(.12, SOLE, -.02))


def stupore(t):
    """Something comes down out of the sky, and he looks up at it, one side and the other, a hand out to catch some."""
    s = t * HELD
    k, side, b = ease(s, 0, .60), math.sin(s * TAU / 4.6), math.sin(s * TAU / 2.3)
    return stands(seat=(.015 * side * k, .53, -.01 * k), hips=(3 * k, 4 * side * k), spine=(4 * k, 3 * side * k), chest=(6 * k, 5 * side * k), neck=(10 * k, 8 * side * k), head=(20 * k + 3 * b, 14 * side * k, 5 * side),
                  hand_R=mix((.27, .52, .05), (.22, .78 + .02 * b, .40), k), elbow_R=mix((.6, -.2, -1), (1, -.8, -.2), k), wrist_R=(35 * k,), hand_L=mix((-.27, .52, .05), (-.33, .60, .10), k), elbow_L=(-1, -.2, -.6))


# Hung from a rope that swings (mods/miccia/parkour.luau, which moves them and has the same numbers): the rope from the
# ring it goes through to their fists, in metres; how far out from under it they take it; and the swing, degrees and seconds.
ROPE, OUTSIDE = {"pepe": 6.49, "bruno": 5.75}, 4.0
IN, OUT, SWINGS, LETS_GO = -36.0, 30.0, (1.15, 1.40, 1.15), 3.35


def swing(start, s):
    """How far out from under the ring, s seconds after they took it: in over the pad, out again, and in."""
    a, b, c = SWINGS
    if s < a:
        return start + (IN - start) * math.sin(max(0.0, s) / a * math.pi / 2)
    if s < a + b:
        return IN + (OUT - IN) * (.5 - .5 * math.cos((s - a) / b * math.pi))
    return OUT + (IN - OUT) * (.5 - .5 * math.cos(min(1.0, (s - a - b) / c) * math.pi))


def corda(who):
    """A rope caught in the fall, one hand and then the other under it; all of him in a line with it, and his legs come after."""
    start = math.degrees(math.asin(OUTSIDE / ROPE[who]))
    small = who == "pepe"

    def made(t):
        s = min(t * 4.2, LETS_GO + .05)
        lean = swing(start, s) * ease(s, 0, .35)
        fast = max(-1.0, min(1.0, (swing(start, s + .04) - swing(start, s - .04)) / .08 / 110))      # inwards is less than nothing
        jerk = bump(s, .06, .50)
        kick = (.17 if small else .05) * math.sin(s * TAU * (2.1 if small else 1.1)) * (1 - .6 * jerk)
        legs = .26 * fast * ease(s, .1, .4)
        tuck = .10 * abs(fast) + (.05 if small else .02)
        p = stands(seat=(0, .53 - .012 * jerk, .06 * ease(s, 0, .3) + .03 * fast), hips=(-6 * fast + 4 * jerk, 4 * math.sin(s * 3)), spine=(3 * jerk,), chest=(5 * jerk + 3,), neck=(4,), head=(.30 * lean + 8 * jerk + 6, 5 * math.sin(s * 2.4)),
                   hand_R=mix((.16, 1.16, .26), (.02, 1.31, .22), ease(s, 0, .10)), hand_L=mix((-.36, .92, .24), (-.02, 1.17, .23), ease(s, .06, .24)),
                   elbow_R=(1, -.5, .1), elbow_L=(-1, -.7, .1), foot_L=(-.10, SOLE + tuck + .3 * max(0, kick), .09 + legs + kick), foot_R=(.10, SOLE + tuck + .3 * max(0, -kick), .09 + legs - kick),
                   knee_L=(-.3, .3, 1), knee_R=(.3, .3, 1), sole_L=(-24, 10), sole_R=(-24, -10))
        p = turned(p, -lean)                                 # about his middle; it is to be about his feet
        moved = (0, MIDDLE * (math.cos(math.radians(lean)) - 1), MIDDLE * math.sin(math.radians(lean)))
        return p | {k: add(p[k], moved) for k in ("seat", "hand_L", "hand_R", "foot_L", "foot_R")}
    return made


STAYS = 1.0                                                   # seconds
EACH = {riparo, tossisce, riparo_su, corda}                          # not the same for both: made for whoever it is


def once(made, secs):
    """Done once, in so many seconds, and then he stays as it left him: a clip goes round and round, and a server a moment late
    in saying what comes next would have him do it, or crouch, all over again."""
    def held(pose):
        return lambda t: pose(min(1.0, t * (secs + STAYS) / secs))
    if made not in EACH:
        return held(made)
    done = lambda who: held(made(who))
    EACH.add(done)
    return done


CLIPS = (("bom_martella", .8, martella, 28, True), ("bom_apre", 1.4, apre, 36, False), ("bom_tira_a", 1.2, tira(1), 32, True), ("bom_tira_b", 1.2, tira(-1), 32, True),
         ("bom_guarda", .5, guarda, 16, True), ("bom_riparo", SHELTER, riparo, 250, False), ("bom_vola", 2.2, vola, 56, False), ("bom_tossisce", 1.8, tossisce, 48, True),
         ("bom_esulta", 1.0, esulta, 28, True), ("bom_lancia", 1.2 + STAYS, once(lancia, 1.2), 72, True), ("bom_porge", HELD, porge, 150, False), ("bom_china", HELD, china, 150, False),
         ("bom_accende", HELD, accende, 150, False), ("bom_congegno", HELD, congegno, 180, False), ("bom_stupore", HELD, stupore, 120, False), ("bom_corda", 4.2, corda, 105, False),
         ("bom_riparo_su", RISES["bom_riparo_su"] + STAYS, once(riparo_su, RISES["bom_riparo_su"]), 60, False), ("bom_china_su", RISES["bom_china_su"] + STAYS, once(china_su, RISES["bom_china_su"]), 48, False))


def mallet():
    """A keg on a stick, held as every tool is: along the shaft is ahead. Of boxes, a colour for each."""
    parts = (((-.03, -.03, -.62), (.03, .03, .22), (.42, .27, .14)), ((-.13, -.22, -.80), (.13, .22, -.54), (.50, .33, .17)),
             ((-.145, -.24, -.80), (.145, -.17, -.54), (.24, .25, .29)), ((-.145, .17, -.80), (.145, .24, -.54), (.24, .25, .29)))
    data, views, accessors, prims, mats = bytearray(), [], [], [], []

    def put(raw, **said):
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw)})
        accessors.append({"bufferView": len(views) - 1, **said})
        data.extend(raw + bytes(-len(raw) % 4))
        return len(accessors) - 1
    for lo, hi, colour in parts:
        pos, nor, idx = [], [], []
        for axis in range(3):
            for side in (0, 1):
                n = [0, 0, 0]
                n[axis] = 1 if side else -1
                b, c = (axis + 1) % 3, (axis + 2) % 3
                at = len(pos)
                for u, v in ((0, 0), (1, 0), (1, 1), (0, 1)):
                    p = [0, 0, 0]
                    p[axis], p[b], p[c] = (hi if side else lo)[axis], (hi if u else lo)[b], (hi if v else lo)[c]
                    pos.append(p)
                    nor.append(n)
                idx += [at + k for k in ((0, 1, 2, 0, 2, 3) if side else (0, 2, 1, 0, 3, 2))]
        mats.append({"name": f"mazzuolo_{len(mats)}", "pbrMetallicRoughness": {"baseColorFactor": [*colour, 1], "metallicFactor": 0, "roughnessFactor": .85}})
        prims.append({"attributes": {"POSITION": put(b"".join(struct.pack("<3f", *p) for p in pos), componentType=5126, count=24, type="VEC3", min=list(lo), max=list(hi)),
                                     "NORMAL": put(b"".join(struct.pack("<3f", *n) for n in nor), componentType=5126, count=24, type="VEC3")},
                      "indices": put(struct.pack("<36H", *idx), componentType=5123, count=36, type="SCALAR"), "material": len(mats) - 1})
    with open(f"{SOGLIA}/mazzuolo.bin", "wb") as f:
        f.write(data)
    with open(f"{SOGLIA}/mazzuolo_held.gltf", "w") as f:
        json.dump({"asset": {"version": "2.0", "generator": "tools/make_famiglia_clips.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": "mazzuolo_held"}],
                   "meshes": [{"name": "mazzuolo_held", "primitives": prims}], "materials": mats, "accessors": accessors, "bufferViews": views,
                   "buffers": [{"uri": "mazzuolo.bin", "byteLength": len(data)}]}, f)


class Alone(Own):
    """And only into that one, however much the others have left: made again, it takes nothing of theirs with it."""
    def view(self, raw, count, kind, **more):
        rest, self.bins = self.bins, [b if k == len(self.bins) - 1 else bytes(1 << 21) for k, b in enumerate(self.bins)]
        try:
            return super().view(raw, count, kind, **more)
        finally:
            self.bins = rest


def main():
    mallet()
    for who in ("pepe", "bruno"):
        m = Alone(f"{SOGLIA}/{who}.gltf", f"famiglia_{who}.bin", "bom_")
        for one in CLIPS:
            name, long, make, *more = one
            m.write(name, long, make(who) if make in EACH else make, *more)
        m.save()
        print(who, [len(b) for b in m.bins])


if __name__ == "__main__":
    main()
