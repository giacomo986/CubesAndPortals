"""L'Orco Tarantolone, the sandbox's boss: his bones and clips, for tools/creature_cubes.py ("anim" in
creatures_bosses.py). Python only, no Blender.

    tools/creature_cubes.py ogre

A giant who cannot stop dancing: short thick legs, a great round belly, long arms with big hands, a small head sunk
between the shoulders and the village's church bell worn as a hat. Cubes of 10 cm, about 100 to his height, so he
stands 10 m tall; i to his right, j ahead, k up, the origin between his feet. The model faces -z, as a mod's entity
does (core.ecs.model).

His dances are on the beat of his music, so that the fight can be on it too (docs/SPOSI_E_ORCO.it.md): every clip
here is a whole number of bars, and its strong beats fall at known seconds (BEATS), which the mod reads to time the
shockwaves.

  idle        4 s, 120 bpm: he waits for the music, swaying from foot to foot, belly and bell bobbing on the beat.
  walk        2 s: a heavy waddle, the belly swinging.
  valzer      6 s, 90 bpm in 3/4 (beat 2/3 s, bar 2 s): three bars, one whole turn about himself, arms held up
              round an invisible partner, a deep dip on each bar's first beat.
  tarantella  4 s, 120 bpm in 4/4 (beat .5 s): two bars of hops from foot to foot with high kicks, fists up and
              shaking; on the fourth beat of each bar (1.5 s and 3.5 s) he stamps both feet: the shockwave.
  inchino     3 s, once: the bow at the end of a dance, low and held, the bell sliding over his eyes. The weak point.
  stordito    2 s: stunned when the bell is struck, the bell ringing on his head, his eyes rolling.

Turns are in degrees about an axis in cubes (I to his right, J ahead, K up). About I a positive turn raises what
hangs towards ahead (a thigh lifted, a forearm bent up); about J a positive turn tips the top towards his right
(a right arm hanging down swings in, so it is raised sideways by a negative turn, the left by a positive); about K a
positive turn faces him to his left.
"""
import math

SIZE = .10
I, J, K = (1, 0, 0), (0, 1, 0), (0, 0, 1)

# Pivots, in cubes.
HIP_X, SHOULDER_X = 10, 22
PIVOTS = {
    "root": (0, 0, 0),
    "hips": (0, 0, 33),
    "belly": (0, 2, 41),
    "chest": (0, -2, 55),
    "head": (0, 6, 60),
    "ear_R": (11, 8, 75), "ear_L": (-12, 8, 75),
    "bell": (0, 8, 84),
    "upper_arm_R": (SHOULDER_X, -1, 62), "upper_arm_L": (-SHOULDER_X - 1, -1, 62),
    "forearm_R": (26, 0, 41), "forearm_L": (-27, 0, 41),
    "hand_R": (28, 2, 26), "hand_L": (-29, 2, 26),
    "thigh_R": (HIP_X, 0, 31), "thigh_L": (-HIP_X - 1, 0, 31),
    "shin_R": (11, 1, 18), "shin_L": (-12, 1, 18),
    "foot_R": (12, 0, 6), "foot_L": (-13, 0, 6),
    "cloth_F": (0, 14, 35), "cloth_B": (0, -12, 35),
}
PARENT = {
    "root": None, "hips": "root", "belly": "hips", "chest": "belly", "head": "chest", "ear_R": "head", "ear_L": "head",
    "bell": "head", "upper_arm_R": "chest", "upper_arm_L": "chest", "forearm_R": "upper_arm_R",
    "forearm_L": "upper_arm_L", "hand_R": "forearm_R", "hand_L": "forearm_L", "thigh_R": "hips", "thigh_L": "hips",
    "shin_R": "thigh_R", "shin_L": "thigh_L", "foot_R": "shin_R", "foot_L": "shin_L", "cloth_F": "hips",
    "cloth_B": "hips",
}
ORDER = ["root", "hips", "belly", "chest", "head", "ear_R", "ear_L", "bell", "upper_arm_R", "forearm_R", "hand_R",
         "upper_arm_L", "forearm_L", "hand_L", "thigh_R", "shin_R", "foot_R", "thigh_L", "shin_L", "foot_L",
         "cloth_F", "cloth_B"]


def joints():
    return [(b, PARENT[b], PIVOTS[b]) for b in ORDER]


# The beats the fight listens to: clip -> seconds of the strong beats (a stamp, a dip).
BEATS = {"valzer": (0.0, 2.0, 4.0), "tarantella": (1.5, 3.5), "idle": (0.0, 0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5)}


# ---------------------------------------------------------------- easing

def smooth(x):
    x = min(1.0, max(0.0, x))
    return x * x * (3 - 2 * x)


def track(s, keys):
    """[(seconds, value)], eased from key to key; its first value before it, its last after."""
    if s <= keys[0][0]:
        return keys[0][1]
    for (a, u), (b, v) in zip(keys, keys[1:]):
        if s <= b:
            return u + (v - u) * smooth((s - a) / (b - a))
    return keys[-1][1]


def loop_track(s, length, keys):
    """track() round a loop: keys from 0 to length, the last the first again."""
    return track(s % length, keys)


def hop(x):
    """0 on the ground, up to 1 and back down in the beat 0..1: quick off the ground, a hang, a fall."""
    x %= 1
    return math.sin(math.pi * x) ** 1.4


def thump(x, width=.12):
    """A pulse at the start of the beat 0..1: 1 at the beat, gone by `width`."""
    x %= 1
    return max(0.0, 1 - x / width) ** 2 if x < width else 0.0


class Pose(dict):
    def __missing__(self, b):
        self[b] = v = [[], [0.0, 0.0, 0.0], [1.0, 1.0, 1.0]]
        return v

    def turn(self, b, axis, deg):
        if deg:
            self[b][0].append((axis, deg))

    def move(self, b, di=0.0, dj=0.0, dk=0.0):
        m = self[b][1]
        m[0], m[1], m[2] = m[0] + di, m[1] + dj, m[2] + dk

    def grow(self, b, si=1.0, sj=1.0, sk=1.0):
        g = self[b][2]
        g[0], g[1], g[2] = g[0] * si, g[1] * sj, g[2] * sk

    def arm(self, s, up=0.0, out=0.0, fore=0.0, twist=0.0, bend=0.0, high=0.0):
        """Arm on side s ("R" or "L"): `up` raised ahead (about I), `out` raised sideways, `fore` the elbow bent up,
        `twist` the upper arm turned about its length, `bend` the wrist, `high` the forearm raised on further
        sideways from the upper arm (fists over the head with the upper arm out)."""
        w = 1 if s == "R" else -1
        self.turn("upper_arm_" + s, J, -out * w)       # outermost: raised sideways,
        self.turn("upper_arm_" + s, I, up)             # then ahead,
        self.turn("upper_arm_" + s, K, twist * w)      # and first turned about its own length
        self.turn("forearm_" + s, J, -high * w)
        self.turn("forearm_" + s, I, fore)
        self.turn("hand_" + s, I, bend)

    def leg(self, s, lift=0.0, knee=0.0, out=0.0, foot=0.0):
        """Leg on side s: `lift` the thigh raised ahead, `knee` the shin bent back, `out` the leg swung sideways,
        `foot` the toes pointed down."""
        w = 1 if s == "R" else -1
        self.turn("thigh_" + s, J, -out * w)
        self.turn("thigh_" + s, I, lift)
        self.turn("shin_" + s, I, -knee)
        self.turn("foot_" + s, I, -foot)

    def breathe(self, x, much=1.0):
        """The belly swelling round the loop phase x (0..1)."""
        b = .018 * much * math.sin(2 * math.pi * x)
        self.grow("belly", 1 + b, 1 + 1.4 * b, 1 - .5 * b)

    def done(self):
        return {b: (tuple(v[0]), tuple(v[1]), tuple(v[2])) for b, v in self.items()}


def squat(p, depth):
    """Hips down by `depth` cubes with both feet kept flat on the ground: thighs forward, shins back, the feet
    turned back to the floor. Legs 13 and 12 cubes long; a knee angle that drops the hips so far."""
    if depth <= 0:
        return
    t, s = 13.0, 12.0
    h = t + s - depth
    # the hip over the ankle: the thigh and shin angles from the vertical
    a = math.degrees(math.acos(max(-1, min(1, (t * t + h * h - s * s) / (2 * t * h)))))
    b = math.degrees(math.acos(max(-1, min(1, (s * s + h * h - t * t) / (2 * s * h)))))
    p.move("hips", dk=-depth)
    for side in "RL":
        p.turn("thigh_" + side, I, a)
        p.turn("shin_" + side, I, -(a + b))
        p.turn("foot_" + side, I, b)


# ---------------------------------------------------------------- the clips

def idle(s):
    """Waiting for the music, 4 s at 120 bpm: weight from foot to foot on every bar (2 s), a little dip on every beat,
    the belly and the bell bobbing on it, his head nodding along, fingers drumming on his belly."""
    p, x = Pose(), s / 4.0
    sway = math.sin(2 * math.pi * x * 2)              # one side per bar
    beat = s / .5
    dip = .8 * (1 - math.cos(2 * math.pi * beat)) / 2
    squat(p, 1.0 + dip)
    p.move("root", di=1.2 * sway)
    p.turn("hips", J, -3 * sway)
    p.turn("belly", J, 2 * sway)
    p.turn("chest", J, 2.5 * sway)
    p.turn("chest", K, 4 * math.sin(2 * math.pi * x))
    p.turn("head", I, -3 + 4 * thump(beat, .3))
    p.turn("head", J, -3 * sway)
    p.breathe(x * 2)
    j = .025 * thump(beat, .25)
    p.grow("belly", 1 + j, 1 + j, 1 - j)
    p.turn("bell", J, 4 * math.sin(2 * math.pi * x * 4 + 1))
    p.turn("bell", I, -2 * thump(beat - .1, .4))
    for side, w in (("R", 1), ("L", -1)):
        p.arm(side, up=12, out=4, fore=62 + 8 * thump(beat + (0 if w > 0 else .5), .2), twist=38)
        p.turn("ear_" + side, J, w * 5 * math.sin(2 * math.pi * beat + w))
    p.turn("cloth_F", I, 4 * sway)
    return p.done()


def walk(s):
    """A heavy waddle, 2 s for two steps: the whole of him rolls from side to side over the foot he stands on, the
    belly swinging the other way, the arms hanging and swinging."""
    p, x = Pose(), s / 2.0
    w = 2 * math.pi * x
    squat(p, 1.5)
    p.move("root", di=1.6 * math.sin(w), dk=.8 * abs(math.cos(w)))
    p.turn("hips", J, -6 * math.sin(w))
    p.turn("hips", K, 6 * math.cos(w))
    p.turn("belly", J, 4 * math.sin(w - .6))
    p.turn("chest", J, 3 * math.sin(w))
    p.turn("chest", K, -8 * math.cos(w))
    p.turn("head", K, 5 * math.cos(w))
    p.breathe(x * 2, 1.5)
    for side, ph in (("R", 0), ("L", math.pi)):
        stride = math.cos(w + ph)
        lift = max(0.0, math.sin(w + ph))
        p.leg(side, lift=22 * stride + 10 * lift, knee=28 * lift, out=3, foot=-12 * stride * (stride < 0))
        p.arm(side, up=-16 * stride, out=6, fore=14 + 8 * max(0.0, -stride))
    p.turn("bell", J, 5 * math.sin(w - 1))
    p.turn("cloth_F", I, 10 * math.cos(w))
    p.turn("cloth_B", I, -8 * math.cos(w))
    return p.done()


VALZER = 6.0
VBEAT = 2 / 3


def valzer(s):
    """Three bars of 3/4 at 90 bpm (beat 2/3 s), one whole turn about himself: on each bar's first beat a deep dip on
    the leading foot, the other two light steps up on his toes; the arms held up round an invisible partner, the
    right hand high, the left at her waist; his head tilted dreamily, eyes on her."""
    p = Pose()
    bar = (s / 2.0) % 1                        # 0..1 through the bar
    beat = s / VBEAT
    n = int(beat) % 3                          # 0, 1, 2: which beat of the bar
    within = beat % 1
    p.turn("root", K, -360 * s / VALZER)         # a whole turn to his right over the clip
    # Down on one, up on two and three.
    rise = track(bar, [(0, -1), (.2, -1.2), (.33, .3), (.55, .8), (.8, .6), (1, -1)])
    squat(p, max(0.0, 2.2 - 2.2 * rise) if rise < 0 else 0.6)
    p.move("root", dk=.9 * max(0.0, rise))
    # The leading foot steps out on one, the other closes on two and three.
    lead = "R" if int(s / 2.0) % 2 == 0 else "L"
    other = "L" if lead == "R" else "R"
    step = math.sin(math.pi * min(1, bar / .33))
    p.leg(lead, lift=14 * step, knee=18 * step, out=8 * step)
    close = math.sin(math.pi * max(0.0, (bar - .33) / .67)) if bar > .33 else 0.0
    p.leg(other, lift=8 * close, knee=16 * close, out=-3 * close, foot=10 * max(0.0, rise))
    # The body swings into the step and leans back proudly.
    sw = math.sin(2 * math.pi * s / 4.0)
    p.turn("hips", J, 5 * sw)
    p.turn("belly", J, -3 * sw)
    p.turn("chest", I, -6)
    p.turn("chest", J, 4 * sw)
    p.turn("head", J, 12 + 3 * sw)
    p.turn("head", I, -6 + 3 * math.sin(2 * math.pi * bar))
    p.turn("head", K, 18)
    p.breathe(s / 2.0)
    # Arms: the right raised high holding her hand, the left round her waist.
    p.arm("R", up=60 + 5 * sw, out=70, fore=70, twist=-20, bend=-20)
    p.arm("L", up=55, out=35, fore=95, twist=40)
    p.turn("bell", J, -8 * sw)
    p.turn("bell", K, 6 * math.sin(2 * math.pi * s / 2.0))
    p.turn("cloth_F", I, -10 + 6 * math.sin(2 * math.pi * bar))        # flung out by the turn
    p.turn("cloth_B", I, 14 + 6 * math.sin(2 * math.pi * bar))
    p.turn("cloth_F", J, 8 * sw)
    for side, w in (("R", 1), ("L", -1)):
        p.turn("ear_" + side, J, -w * 8 * thump(within if n == 0 else 1, .4))
    return p.done()


TARANTELLA = 4.0
TBEAT = .5


def tarantella(s):
    """Two bars of 4/4 at 120 bpm: on beats one to three he hops from foot to foot, the free leg kicked high ahead,
    fists up and shaking a tambourine that is not there, head thrown back laughing; on four he leaps and lands on
    both feet with a stamp, belly and bell jolted: the shockwave (BEATS)."""
    p = Pose()
    beat = s / TBEAT
    n = int(beat) % 4                           # 0..3 in the bar
    x = beat % 1
    if n < 3:
        side = "R" if (int(beat) % 2 == 0) else "L"       # the kicking leg
        stand = "L" if side == "R" else "R"
        h = hop(x)
        p.move("root", dk=3.0 * h)
        squat(p, 2.5 * (1 - h))
        kick = math.sin(math.pi * x)
        p.leg(side, lift=70 * kick, knee=60 * (1 - kick) + 10, foot=30 * kick)
        p.leg(stand, lift=-6 * h, knee=10 * h, foot=15 * h)
        lean = 1 if side == "R" else -1
        p.turn("hips", J, 6 * lean)
        p.turn("chest", J, -9 * lean)
        p.turn("chest", I, -8 * kick)
        p.turn("head", I, -12 - 6 * kick)
        shake = math.sin(2 * math.pi * beat * 2)
        for arm, w in (("R", 1), ("L", -1)):
            p.arm(arm, up=12, out=100 + 6 * shake * w, high=75 + 12 * shake, fore=8)
        j = .05 * thump(x, .2)
        p.grow("belly", 1 + j, 1 + j, 1 - 1.2 * j)
        p.turn("bell", J, 10 * math.sin(2 * math.pi * beat + 1))
        p.turn("bell", I, -6 * thump(x, .3))
    else:
        # The stamp: up on the first half of the beat, down hard at its middle (the strong beat), then a deep squat.
        up = track(x, [(0, 0), (.25, 1), (.42, .2), (.5, 0)])
        down = track(x, [(.42, 0), (.5, 1), (.7, .8), (1, 0)])
        p.move("root", dk=5 * up)
        squat(p, 2.5 + 5.5 * down)
        for side in "RL":
            p.leg(side, lift=25 * up, knee=40 * up, out=10 * up)
        p.turn("chest", I, 14 * down - 6 * up)
        p.turn("head", I, 10 * down - 15 * up)
        for arm, w in (("R", 1), ("L", -1)):
            p.arm(arm, up=12 + 18 * down, out=100 - 30 * down, high=75 * (1 - down), fore=8 + 30 * down)
        j = .09 * thump(x - .5, .35) if x >= .5 else 0.0
        p.grow("belly", 1 + j, 1 + j, 1 - 1.5 * j)
        p.move("bell", dk=4 * up - 2 * thump(x - .5, .3))
        p.turn("bell", I, -12 * thump(x - .5, .4))
        for side, w in (("R", 1), ("L", -1)):
            p.turn("ear_" + side, J, -w * 25 * thump(x - .5, .5))
    p.turn("cloth_F", I, -18 * math.sin(math.pi * (beat % 1)))
    p.turn("cloth_B", I, 14 * math.sin(math.pi * (beat % 1)))
    return p.done()


def inchino(s):
    """The bow at the end of a dance, 3 s, once: right hand to his belly, left arm flung out, down low; held a
    second and a half -- the bell slides over his eyes and he does not see you -- then up again."""
    p = Pose()
    down = track(s, [(0, 0), (.6, 1), (2.2, 1), (3.0, 0)])
    p.turn("hips", I, -12 * down)
    p.turn("belly", I, -14 * down)
    p.turn("chest", I, -14 * down)
    p.turn("head", I, -8 * down)
    squat(p, 2 * down)
    p.leg("L", lift=12 * down - 12 * down, knee=6 * down)          # the hips' bow undone on the legs, the left back
    p.leg("R", lift=12 * down + 10 * down, knee=10 * down)
    p.arm("R", up=40 * down, out=-5, fore=95 * down, twist=-30 * down)
    p.arm("L", up=30 * down, out=70 * down, fore=10)
    slide = track(s, [(0, 0), (.6, 0), (1.0, 1), (2.2, 1), (2.7, 0)])
    p.move("bell", dj=4 * slide, dk=-6 * slide)
    p.turn("bell", I, -25 * slide)
    p.breathe(s / 1.5, 1.5)
    p.turn("cloth_F", I, 15 * down)
    return p.done()


def stordito(s):
    """Stunned, 2 s: the bell struck rings on his head, shaking fast and dying away; he staggers in a little circle,
    arms loose, head lolling."""
    p, x = Pose(), s / 2.0
    ring = math.exp(-2 * s) * math.sin(2 * math.pi * 9 * s)
    p.turn("bell", J, 10 * ring)
    p.turn("bell", I, 6 * ring)
    w = 2 * math.pi * x
    squat(p, 2.5)
    p.move("root", di=1.5 * math.sin(w), dj=1.5 * math.cos(w))
    p.turn("hips", J, 5 * math.sin(w))
    p.turn("chest", J, -8 * math.sin(w))
    p.turn("chest", I, -6)
    p.turn("head", J, 18 * math.sin(w + .5))
    p.turn("head", I, -8 + 6 * math.cos(w))
    for side, ph in (("R", 0), ("L", math.pi)):
        p.arm(side, up=10 * math.sin(w + ph), out=15 + 8 * math.cos(w + ph), fore=10)
        p.turn("ear_" + side, J, (1 if side == "R" else -1) * 15 * ring)
    p.leg("R", lift=6 * math.sin(w), knee=8 * max(0.0, math.sin(w)))
    p.leg("L", lift=-6 * math.sin(w), knee=8 * max(0.0, -math.sin(w)))
    return p.done()


CLIPS = [("idle", 4.0, True, idle), ("walk", 2.0, True, walk), ("valzer", VALZER, True, valzer),
         ("tarantella", TARANTELLA, True, tarantella), ("inchino", 3.0, False, inchino),
         ("stordito", 2.0, True, stordito)]


def rig():
    return {"joints": joints(), "clips": CLIPS, "ahead": -1, "fps": 24}
