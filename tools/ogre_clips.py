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
  walk        2 s: a heavy waddle, the belly swinging, going ahead 2.2 nodes a second.
  valzer      12 s, 90 bpm in 3/4 (beat 2/3 s, bar 2 s): six bars, two whole turns about himself, a step on every
              beat, arms held up round an invisible partner, a deep dip on each bar's first beat.
  tarantella  4 s, 120 bpm in 4/4 (beat .5 s): two bars of hops from foot to foot with high kicks, fists up and
              shaking; on the fourth beat of each bar (1.5 s and 3.5 s) he lands on both feet: the shockwave.
  valzer_passi, tarantella_passi   the same two going ahead 1.2 nodes a second, his feet staying where they come down.
  inchino     3 s, once: the bow at the end of a dance, low and held, the bell sliding over his eyes. The weak point.
  stordito    2 s: stunned when the bell is struck, the bell ringing on his head, his eyes rolling.
  breakdance  8 s, 120 bpm in 4/4: the third dance. Bars 1-2 he kicks up onto his head and spins on the bell, legs
              scissoring; bars 3-4 he tumbles forward, rolling in place (the mod slides him across the plaza), and
              kips up into a freeze. A heavy hit on the ground on every bar's fourth beat (1.5, 3.5, 5.5, 7.5 s).
  run         1.2 s: a heavy charge, low, fists pumping, the belly bouncing.
  resa        4 s, once: beaten, he sits down among the rubble, takes the bell off his head and holds it out to
              you, head bowed. It ends in that pose, which seduto goes on from.
  seduto      4 s: sitting, the bell held out, breathing, sniffling, ears drooping.
  lavoro      2 s: forgiven, the village's labourer: fists brought down on a post ahead of him (the blows at .7 and
              1.7 s). No bell: he gave it away.
  festa       4 s, 120 bpm: a happy dance for the village's feasts, a hop on every beat, arms waving. No bell.
  death       3 s, once: he sits down hard, topples over backwards and lies on his back.

The clips that leave the ground (breakdance, resa, death, ...) are put on it by ground(): the turns first, then the
whole of him lifted or dropped so that his lowest cube touches it. hull() finds that cube from the body itself.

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
NECK = 6                        # how far his head stands out of his shoulders: the chin clear of the chest
PIVOTS = {
    "root": (0, 0, 0),
    "hips": (0, 0, 33),
    "belly": (0, 2, 41),
    "chest": (0, -2, 55),
    "head": (0, 6, 60 + NECK),
    "ear_R": (11, 8, 75 + NECK), "ear_L": (-12, 8, 75 + NECK),
    "bell": (0, 8, 84 + NECK),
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
BEATS = {"valzer": (0.0, 2.0, 4.0, 6.0, 8.0, 10.0), "tarantella": (1.5, 3.5), "idle": (0.0, 0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5),
         "breakdance": (1.5, 3.5, 5.5, 7.5), "lavoro": (0.7, 1.7)}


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


# ---------------------------------------------------------------- where his cubes are

def _turned(axis, deg):
    """The 3x3 matrix of a turn of `deg` about `axis` (right-handed, as the model's)."""
    n = math.sqrt(sum(v * v for v in axis))
    x, y, z = (v / n for v in axis)
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    t = 1 - c
    return ((t * x * x + c, t * x * y - s * z, t * x * z + s * y),
            (t * x * y + s * z, t * y * y + c, t * y * z - s * x),
            (t * x * z - s * y, t * y * z + s * x, t * z * z + c))


def _mm(a, b):
    return tuple(tuple(sum(a[r][n] * b[n][c] for n in range(3)) for c in range(3)) for r in range(3))


def _mv(a, v):
    return tuple(sum(a[r][n] * v[n] for n in range(3)) for r in range(3))


def _inverse(a):
    (p, q, r), (s, t, u), (v, w, x) = a
    d = p * (t * x - u * w) - q * (s * x - u * v) + r * (s * w - t * v)
    return ((t * x - u * w) / d, (r * w - q * x) / d, (q * u - r * t) / d), \
           ((u * v - s * x) / d, (p * x - r * v) / d, (r * s - p * u) / d), \
           ((s * w - t * v) / d, (q * v - p * w) / d, (p * t - q * s) / d)


def placed(p):
    """Where every bone is in pose p: bone -> (matrix, offset); a cube at x (at rest) on it is at matrix (x - its
    pivot) + offset. The engine's sum: a bone turned, then grown, about its pivot, moved in its parent's frame."""
    out = {}
    for b in ORDER:
        turns, move, grow = p[b] if b in p else ((), (0, 0, 0), (1, 1, 1))
        m = ((1, 0, 0), (0, 1, 0), (0, 0, 1))
        for axis, deg in turns:
            m = _mm(m, _turned(axis, deg))
        m = tuple(tuple(m[r][c] * grow[c] for c in range(3)) for r in range(3))
        up = PARENT[b]
        off = tuple(PIVOTS[b][n] - (PIVOTS[up][n] if up else 0) + move[n] for n in range(3))
        if up:
            a, t = out[up]
            out[b] = (_mm(a, m), tuple(u + v for u, v in zip(_mv(a, off), t)))
        else:
            out[b] = (m, off)
    return out


def at(where, bone, x):
    """Where the point x (at rest) on `bone` is, given placed()'s `where`."""
    m, t = where[bone]
    return tuple(u + v for u, v in zip(_mv(m, tuple(x[n] - PIVOTS[bone][n] for n in range(3))), t))


_HULL = {}


def hull():
    """The outermost corners of each bone's cubes, a few dozen ways round: what can touch the ground."""
    if not _HULL:
        from creatures_ogre import ogre      # here, not above: that module imports this one
        bones, _ = ogre().done()
        ways = []
        for n in range(60):                  # a Fibonacci sphere of ways
            z = 1 - 2 * (n + .5) / 60
            r, a = math.sqrt(1 - z * z), n * math.pi * (3 - math.sqrt(5))
            ways.append((r * math.cos(a), r * math.sin(a), z))
        for b, cubes in bones.items():
            skin = [c for c in cubes if any((c[0] + d[0], c[1] + d[1], c[2] + d[2]) not in cubes
                                            for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)))]
            got = set()
            for w in ways:
                c = max(skin, key=lambda c: c[0] * w[0] + c[1] * w[1] + c[2] * w[2])
                got.add(tuple(c[n] + (w[n] > 0) for n in range(3)))
            _HULL[b] = sorted(got)
    return _HULL


def lowest(p):
    """The height of his lowest cube in pose p."""
    where = placed(p)
    return min(at(where, b, x)[2] for b, xs in hull().items() for x in xs)


def ground(p, above=0.0):
    """Lifts or drops the whole of him so that his lowest cube touches the ground (or is `above` it): for a pose
    on his head, his back or his bum, where no foot is on the ground."""
    p.move("root", dk=above - lowest(p))


def keep(p, bone, x, i=0.0, j=0.0):
    """Moves the whole of him along the ground so that the point x on `bone` is over (i, j): the point he turns
    or rolls about stays put."""
    w = at(placed(p), bone, x)
    p.move("root", di=i - w[0], dj=j - w[1])


def hold(p, bone, x, there, much=1.0):
    """Moves `bone` so that its point x is `much` of the way to `there` (where its parent is now placed): the
    bell taken off his head into his hands."""
    where = placed(p)
    now = at(where, bone, x)
    d = tuple((u - v) * much for u, v in zip(there, now))
    a = where[PARENT[bone]][0]
    p.move(bone, *_mv(_inverse(a), d))


def upright(p, bone, much=1.0):
    """Turns `bone` so that it stands as at rest, whatever its parents' turns (`much` of the way): the bell held
    out level in his hands."""
    a = placed(p)[PARENT[bone]][0]
    # the parent's turn alone, its growth taken out of it
    a = tuple(tuple(a[r][c] / math.sqrt(sum(a[n][c] ** 2 for n in range(3))) for c in range(3)) for r in range(3))
    back = tuple(tuple(a[c][r] for c in range(3)) for r in range(3))          # its inverse
    cos = max(-1.0, min(1.0, (back[0][0] + back[1][1] + back[2][2] - 1) / 2))
    deg = math.degrees(math.acos(cos))
    axis = (back[2][1] - back[1][2], back[0][2] - back[2][0], back[1][0] - back[0][1])
    if deg > .01 and any(abs(v) > 1e-9 for v in axis):
        p.turn(bone, axis, deg * much)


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


# ---------------------------------------------------------------- his feet on the ground

ANKLE = {"R": PIVOTS["foot_R"], "L": PIVOTS["foot_L"]}
TOE, HEEL = 11, -8              # the ends of his sole, ahead of the ankle


def _dot(a, b):
    return sum(u * v for u, v in zip(a, b))


def _unit(a):
    n = math.sqrt(_dot(a, a))
    return tuple(v / n for v in a)


def _frame(down, ahead):
    """Three unit vectors, as columns: `down`, `ahead` squared to it, and the one across them."""
    d = _unit(down)
    a = _unit(tuple(v - _dot(ahead, d) * w for v, w in zip(ahead, d)))
    c = (d[1] * a[2] - d[2] * a[1], d[2] * a[0] - d[0] * a[2], d[0] * a[1] - d[1] * a[0])
    return tuple((d[n], a[n], c[n]) for n in range(3))


def _across(a):
    return tuple(tuple(a[c][r] for c in range(3)) for r in range(3))


def _turn_to(p, bone, m):
    """Turns `bone` by the turn whose matrix is m."""
    q = (m[2][1] - m[1][2], m[0][2] - m[2][0], m[1][0] - m[0][1])
    n = math.sqrt(_dot(q, q))
    if n > 1e-9:
        p.turn(bone, q, math.degrees(math.atan2(n, m[0][0] + m[1][1] + m[2][2] - 1)))


def plant(p, side, i, j, yaw=0.0, lift=0.0, pitch=0.0):
    """The leg on `side` bent so that its foot stands with the ankle's place at (i, j) on the ground, turned `yaw` to
    his left, `lift` over it, and tipped by `pitch`: up on its toes (over 0) or on its heel (under 0), the toes or
    the heel staying where they were. The rest of the pose first: this reads where his hips are."""
    thigh, shin, foot = "thigh_" + side, "shin_" + side, "foot_" + side
    for b in (thigh, shin, foot):
        p.pop(b, None)
    end = TOE if pitch > 0 else HEEL
    c, s = math.cos(math.radians(pitch)), math.sin(math.radians(pitch))
    high = ANKLE[side][2]
    ahead = end - end * c + high * s
    y = math.radians(yaw)
    want = (i - math.sin(y) * ahead, j + math.cos(y) * ahead, lift + high * c + end * s)
    m, _ = where = placed(p)["hips"]
    hip = at({"hips": where}, "hips", PIVOTS[thigh])
    back = _across(m)                                        # the hips only turn: their inverse
    d = _mv(back, tuple(u - v for u, v in zip(want, hip)))
    a = tuple(u - v for u, v in zip(PIVOTS[shin], PIVOTS[thigh]))
    b = tuple(u - v for u, v in zip(PIVOTS[foot], PIVOTS[shin]))

    def reach(knee):
        return tuple(u + v for u, v in zip(a, _mv(_turned(I, -knee), b)))
    far, lo, hi = math.sqrt(_dot(d, d)), 0.0, 150.0
    for _ in range(40):
        mid = (lo + hi) / 2
        w = reach(mid)
        lo, hi = (mid, hi) if _dot(w, w) > far * far else (lo, mid)
    knee = (lo + hi) / 2
    to = _frame(d, _mv(back, (-math.sin(y), math.cos(y), 0)))
    r = _mm(to, _across(_frame(reach(knee), J)))
    _turn_to(p, thigh, r)
    p.turn(shin, I, -knee)
    leg = _mm(m, _mm(r, _turned(I, -knee)))
    _turn_to(p, foot, _mm(_across(leg), _mm(_turned(K, yaw), _turned(I, -pitch))))


def stand(p):
    """Both feet flat where they are at rest, whatever the hips do over them."""
    for side in "RL":
        plant(p, side, *ANKLE[side][:2])


def tread(p, side, s, length, steps, speed, heading=lambda s: 0.0, high=5.0, off_floor=0.0, toes=0.0, kick=(15, 13)):
    """The foot on `side` of a clip that goes ahead at `speed` cubes a second: while it is down it stays on one place
    of the ground, which goes back under him, and it swings to the next. steps: (down, up, kick) in seconds of the
    clip, `up` past `length` where it goes round; kick: None, or how far through the swing after it (0..1) the
    foot is flung out ahead. heading(s): how far he is turned to his left; off_floor: how high his body has hopped;
    toes: how far up on his toes a foot that is down is."""
    x, _, _ = ANKLE[side]

    def spot(n, s):          # where step n's place is at s, and the way the foot points on it
        down, up, _ = steps[n % len(steps)]
        lap = length * (n // len(steps))
        mid = (down + up) / 2 + lap
        a = math.radians(heading(mid))
        return x * math.cos(a), x * math.sin(a) - speed * (s - mid), heading(mid), down + lap, up + lap
    n = max(n for n in range(-len(steps), len(steps)) if spot(n, s)[3] <= s)
    i, j, yaw, down, up = spot(n, s)
    if s <= up:
        x = (s - down) / (up - down)
        roll = track(x, [(0, -10), (.18, 0), (.72, 0), (1, 24)]) if speed and not toes else 0.0
        plant(p, side, i, j, yaw, pitch=roll + toes)
        return
    i0, j0, yaw0, _, _ = spot(n, up)
    i1, j1, yaw1, down1, _ = spot(n + 1, spot(n + 1, 0)[3])
    x = (s - up) / (down1 - up)
    e = smooth(x)
    peak = steps[n % len(steps)][2]
    lift, out = high * math.sin(math.pi * x), 0.0
    if peak:
        k = math.sin(math.pi * x ** (math.log(.5) / math.log(peak)))
        lift, out = kick[1] * k, kick[0] * k
    ends = (24, -10) if speed and not toes else (toes, toes)
    a = math.radians(heading(s))
    plant(p, side, i0 + (i1 - i0) * e - math.sin(a) * out, j0 + (j1 - j0) * e + math.cos(a) * out,
          yaw0 + (yaw1 - yaw0) * e, lift + off_floor, ends[0] * (1 - e) + ends[1] * e - (20 * k if peak else 0))


# ---------------------------------------------------------------- the clips

def idle(s):
    """Waiting for the music, 4 s at 120 bpm: weight from foot to foot on every bar (2 s), a little dip on every beat,
    the belly and the bell bobbing on it, his head nodding along, fingers drumming on his belly."""
    p, x = Pose(), s / 4.0
    sway = math.sin(2 * math.pi * x * 2)              # one side per bar
    beat = s / .5
    dip = .8 * (1 - math.cos(2 * math.pi * beat)) / 2
    p.move("hips", dk=-1.6 - dip)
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
    stand(p)
    return p.done()


WALK = 22.0                    # cubes a second: mods/ogre moves him 2.2 nodes a second while it plays


def walk(s):
    """A heavy waddle, 2 s for two steps, going ahead at WALK: each foot comes down on its heel, stays where it is on
    the ground while he passes over it and leaves it by the toes. The whole of him sinks on each landing and rolls
    over the foot he stands on, the belly a moment behind, the arms swinging against the legs."""
    p, x = Pose(), s / 2.0
    w = 2 * math.pi * (x - .3)                  # sin(w): 1 over the middle of nothing but the right foot
    over = math.cos(w)                          # 1 when he stands on the right foot alone, -1 on the left
    land = (2 * x) % 1                          # 0 at each foot's landing
    sink = math.sin(math.pi * min(1.0, land / .4)) ** 2
    p.move("root", di=2.4 * over)
    p.move("hips", dk=-4.6 - 1.2 * sink + 1.2 * (1 - math.cos(4 * math.pi * x - .4)) / 2)
    p.turn("hips", K, 7 * math.cos(2 * math.pi * x + math.pi))
    p.turn("hips", J, 4 * over)
    p.turn("belly", J, 3 * math.cos(w - .7))
    p.turn("chest", J, -5 * over)
    p.turn("chest", I, -5 - 3 * sink)
    p.turn("chest", K, -12 * math.cos(2 * math.pi * x + math.pi))
    p.turn("head", K, 5 * math.cos(2 * math.pi * x + math.pi))
    p.turn("head", I, 4 + 3 * sink)
    p.breathe(x * 2, 1.5)
    jolt(p, land / .6, .7)
    tread(p, "R", s, 2.0, [(0.0, 1.2, None)], WALK)
    tread(p, "L", s, 2.0, [(1.0, 2.2, None)], WALK)
    for side, ph in (("R", 0), ("L", math.pi)):
        swing = -math.cos(2 * math.pi * x + ph)              # back as its own foot lands ahead
        p.arm(side, up=6 + 22 * swing, out=8, fore=18 + 12 * max(0.0, swing))
    p.turn("cloth_F", I, 10 * math.cos(2 * math.pi * x))
    p.turn("cloth_B", I, -8 * math.cos(2 * math.pi * x))
    return p.done()


VALZER = 12.0
VBEAT = 2 / 3
DANCED = 12.0                  # cubes a second he goes ahead in valzer_passi and tarantella_passi (mods/ogre: 1.2 nodes)


def valzer(s, speed=0.0):
    """Six bars of 3/4 at 90 bpm (beat 2/3 s), two whole turns about himself: a step on every beat, one foot and then
    the other, a deep dip on each bar's first beat and up on his toes on the other two; the arms held up round an
    invisible partner, the right hand high, the left at her waist; his head tilted dreamily, eyes on her. Each foot
    stays where it came down while he turns over it, and while he goes ahead (`speed`, valzer_passi)."""
    p = Pose()
    bar = (s / 2.0) % 1                        # 0..1 through the bar
    beat = s / VBEAT
    n = int(beat) % 3                          # 0, 1, 2: which beat of the bar
    within = beat % 1

    def heading(s):
        return -60.0 * s                       # to his right
    p.turn("root", K, heading(s))
    # Down on one, up on two and three.
    rise = track(bar, [(0, -.6), (.12, -1), (.33, .3), (.55, .8), (.8, .6), (1, -.6)])
    p.move("hips", dk=-3.4 + (1.9 if rise > 0 else 2.6) * rise)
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
    p.arm("L", up=42, out=35, fore=95, twist=40)
    p.turn("bell", J, -8 * sw)
    p.turn("bell", K, 6 * math.sin(2 * math.pi * s / 2.0))
    p.turn("cloth_F", I, -10 + 6 * math.sin(2 * math.pi * bar))        # flung out by the turn
    p.turn("cloth_B", I, 14 + 6 * math.sin(2 * math.pi * bar))
    p.turn("cloth_F", J, 8 * sw)
    for side, w in (("R", 1), ("L", -1)):
        p.turn("ear_" + side, J, -w * 8 * thump(within if n == 0 else 1, .4))
    for side, first in (("R", 0), ("L", 1)):
        tread(p, side, s, VALZER, [((first + 2 * k) * VBEAT, (first + 2 * k + 1.4) * VBEAT, None) for k in range(9)],
              speed, heading, high=3.5, toes=14 * max(0.0, rise))
    return p.done()


TARANTELLA = 4.0
TBEAT = .5


def tarantella(s, speed=0.0):
    """Two bars of 4/4 at 120 bpm: on beats one to three he hops from foot to foot, the free leg kicked high ahead,
    fists up and shaking a tambourine that is not there, head thrown back laughing; off the third he leaps, and on
    four lands on both feet with a stamp, belly and bell jolted: the shockwave (BEATS). A foot that is down stays
    where it is, also while he goes ahead (`speed`, tarantella_passi)."""
    p = Pose()
    beat = s / TBEAT
    n = int(beat) % 4                           # 0..3 in the bar
    x = beat % 1
    push = .35                                  # through the beat: off the ground
    air = math.sin(math.pi * (x - push) / (1 - push)) if x > push and n < 3 else 0.0
    up = (7.0 if n == 2 else 3.0) * air
    if n < 3:
        kick = math.sin(math.pi * x)
        lean = 1 if n % 2 == 0 else -1          # the right leg kicks on one and three
        if n == 2:
            kick *= .5
        p.move("root", dk=up, di=-2 * lean * math.sin(math.pi * x))
        p.move("hips", dk=-3.2 - 1.8 * math.sin(math.pi * min(1.0, x / push)) * (1.5 if n == 2 else 1))
        p.turn("hips", J, 5 * lean * math.sin(math.pi * x))
        p.turn("chest", J, -8 * lean * math.sin(math.pi * x))
        p.turn("chest", I, -8 * kick)
        p.turn("head", I, -12 - 6 * kick)
        shake = math.sin(2 * math.pi * beat * 2)
        for arm, w in (("R", 1), ("L", -1)):
            p.arm(arm, up=12, out=100 + 6 * shake * w, high=75 + 12 * shake, fore=8)
        j = .05 * thump(x, .2)
        p.grow("belly", 1 + j, 1 + j, 1 - 1.2 * j)
        p.turn("bell", J, 10 * math.sin(2 * math.pi * beat + 1) * (1 if n < 2 else 1 - x))
        p.turn("bell", I, -6 * thump(x, .3))
    else:
        # The stamp: both feet on the ground on the beat, a deep squat, up again for the next bar.
        down = track(x, [(0, .35), (.12, 1), (.45, .8), (1, 0)])
        p.move("hips", dk=-3.2 - 6.5 * down)
        p.turn("chest", I, 14 * down)
        p.turn("head", I, 10 * down - 12 * (1 - down))
        for arm, w in (("R", 1), ("L", -1)):
            p.arm(arm, up=12 + 18 * down, out=100 - 30 * down, high=75 * (1 - down), fore=8 + 30 * down)
        j = .09 * thump(x, .5)
        p.grow("belly", 1 + j, 1 + j, 1 - 1.5 * j)
        p.move("bell", dk=-2 * thump(x, .3))
        p.turn("bell", I, -12 * thump(x, .5))
        for side, w in (("R", 1), ("L", -1)):
            p.turn("ear_" + side, J, -w * 25 * thump(x, .6))
    p.turn("cloth_F", I, -18 * math.sin(math.pi * x))
    p.turn("cloth_B", I, 14 * math.sin(math.pi * x))
    steps = {"R": [(1, 1 + push, .667), (3, 4, .45)], "L": [(2, 2 + push, None), (3, 4 + push, .667)]}
    for side, got in steps.items():
        tread(p, side, s, TARANTELLA, [((d + 4 * k) * TBEAT, (u + 4 * k) * TBEAT, q) for k in (0, 1) for d, u, q in got],
              speed, high=2.0, off_floor=up)
    return p.done()


def valzer_passi(s):
    """The valzer going ahead at DANCED."""
    return valzer(s, DANCED)


def tarantella_passi(s):
    """The tarantella going ahead at DANCED."""
    return tarantella(s, DANCED)


def inchino(s):
    """The bow at the end of a dance, 3 s, once: right hand to his belly, left arm flung out, down low; held a
    second and a half -- the bell slides over his eyes and he does not see you -- then up again."""
    p = Pose()
    down = track(s, [(0, 0), (.6, 1), (2.2, 1), (3.0, 0)])
    p.turn("hips", I, -12 * down)
    p.turn("belly", I, -14 * down)
    p.turn("chest", I, -14 * down)
    p.turn("head", I, -8 * down)
    p.move("hips", dk=-1.2 - 2.2 * down, dj=-3 * down)              # his bum back as he bows
    p.arm("R", up=40 * down, out=-5, fore=95 * down, twist=-30 * down)
    p.arm("L", up=30 * down, out=70 * down, fore=10)
    slide = track(s, [(0, 0), (.6, 0), (1.0, 1), (2.2, 1), (2.7, 0)])
    p.move("bell", dj=1 * slide, dk=-1 * slide)
    p.turn("bell", I, -8 * slide)
    p.breathe(s / 1.5, 1.5)
    p.turn("cloth_F", I, 15 * down)
    stand(p)
    return p.done()


def stordito(s):
    """Stunned, 2 s: the bell struck rings on his head, shaking fast and dying away; he staggers in a little circle,
    arms loose, head lolling."""
    p, x = Pose(), s / 2.0
    ring = math.exp(-2 * s) * math.sin(2 * math.pi * 9 * s)
    p.turn("bell", J, 10 * ring)
    p.turn("bell", I, 6 * ring)
    w = 2 * math.pi * x
    p.move("root", di=1.5 * math.sin(w), dj=1.5 * math.cos(w))
    p.move("hips", dk=-3)
    p.turn("hips", J, 5 * math.sin(w))
    p.turn("chest", J, -8 * math.sin(w))
    p.turn("chest", I, -6)
    p.turn("head", J, 18 * math.sin(w + .5))
    p.turn("head", I, -2 + 6 * math.cos(w))
    for side, ph in (("R", 0), ("L", math.pi)):
        p.arm(side, up=10 * math.sin(w + ph), out=15 + 8 * math.cos(w + ph), fore=10)
        p.turn("ear_" + side, J, (1 if side == "R" else -1) * 15 * ring)
    stand(p)
    return p.done()


# ---------------------------------------------------------------- the third dance, and after the fight

def shape(p, q):
    """A pose from a table of angles (what pose() and blend() work on): the squat, the trunk's bend, the head, each
    arm (arm()'s, `in` the arm swung in across him) and each leg (leg()'s), the shoulders shrugged, the loincloth
    and the ears (`droop`)."""
    g = q.get
    squat(p, g("squat", 0))
    p.turn("hips", I, g("hips", 0))
    p.turn("belly", I, g("belly", 0))
    p.turn("chest", I, g("chest", 0))
    p.turn("chest", J, g("chest_J", 0))
    p.turn("chest", K, g("chest_K", 0))
    p.turn("head", I, g("head", 0))
    p.turn("head", J, g("head_J", 0))
    p.turn("head", K, g("head_K", 0))
    for s, w in (("R", 1), ("L", -1)):
        p.turn("upper_arm_" + s, K, w * g("in_" + s, 0))        # outermost: the arm swung in across him
        p.arm(s, up=g("up_" + s, 0), out=g("out_" + s, 0), fore=g("fore_" + s, 0), twist=g("twist_" + s, 0),
              high=g("high_" + s, 0), bend=g("bend_" + s, 0))
        p.move("upper_arm_" + s, dk=g("shrug", 0))
        p.leg(s, lift=g("lift_" + s, 0), knee=g("knee_" + s, 0), out=g("spread_" + s, 0), foot=g("foot_" + s, 0))
        p.turn("ear_" + s, J, w * g("droop", 0))
    p.turn("cloth_F", I, g("cloth_F", 0))
    p.turn("cloth_B", I, g("cloth_B", 0))


def both(**q):
    """A pose's table with the same arm and leg on both sides: up=40 is up_R=40 and up_L=40."""
    out = {}
    for k, v in q.items():
        if k in ("up", "out", "fore", "twist", "high", "bend", "in", "lift", "knee", "spread", "foot"):
            out[k + "_R"] = out[k + "_L"] = v
        else:
            out[k] = v
    return out


def blend(s, keys):
    """[(seconds, table or function of the seconds giving one)], eased from key to key as track() does."""
    def got(k):
        return k(s) if callable(k) else k
    if s <= keys[0][0]:
        return got(keys[0][1])
    for (a, u), (b, v) in zip(keys, keys[1:]):
        if s <= b:
            u, v, w = got(u), got(v), smooth((s - a) / (b - a))
            return {k: u.get(k, 0) * (1 - w) + v.get(k, 0) * w for k in set(u) | set(v)}
    return got(keys[-1][1])


def jolt(p, x, much=1.0):
    """A heavy landing at x = 0 (in beats): the belly squashed and wobbling, the ears flung, the bell knocked."""
    if x < 0 or x > 1:
        return
    j = .08 * much * math.exp(-4 * x) * math.cos(3 * math.pi * x)
    p.grow("belly", 1 + j, 1 + j, 1 - 1.4 * j)
    for s, w in (("R", 1), ("L", -1)):
        p.turn("ear_" + s, J, -w * 30 * much * thump(x, .6))
    p.turn("bell", J, 8 * much * math.exp(-3 * x) * math.sin(6 * math.pi * x))


BREAK = 8.0
BELL_TOP = (0, 8, 106 + NECK)   # where he spins, on his head
MIDDLE = (0, 4, 45)             # the middle of him curled up, which he rolls about

# The b-boy's stance he ends on: feet wide, arms folded high, chin up, looking aside.
FREEZE = both(squat=3, chest=5, head=12, head_K=22, head_J=-6, spread=12, foot=-4,
              up_R=40, in_R=58, fore_R=96, twist_R=-10, up_L=34, in_L=62, fore_L=90, twist_L=-10)
# Down on his haunches, hands on the floor ahead of him, about to kick up.
DROP = both(squat=9, hips=-18, belly=-8, chest=-22, head=18, up=58, out=8, fore=6, spread=8, cloth_F=20)
# Flat on his back after the headspin, legs up, arms flung out.
BACK = both(lift=55, knee=30, spread=18, up=20, out=75, fore=20, chest=-8, head=-12, cloth_F=40, cloth_B=-60)
# Halfway through the kip-up: his knees by his ears, his hands by his head on the floor, ready to spring.
KIP = both(lift=125, knee=70, spread=10, foot=20, up=150, out=20, fore=70, chest=-22, belly=-10, head=-6,
           cloth_F=60, cloth_B=-40)
# Landing from it, low on both feet, arms flung wide.
LAND = both(squat=9, chest=-10, head=6, spread=14, out=75, high=30, fore=20, foot=-4)


def headspin(s):
    """Upside down on his head: the legs open in a V, scissoring on every beat; the hands by his head, on the
    floor."""
    b = s / .5
    sc = math.sin(math.pi * b)
    q = both(out=150, up=12, fore=12, twist=0, shrug=4, head=12, spread=30, foot=25, cloth_F=-20, cloth_B=20)
    q["lift_R"], q["lift_L"] = 28 * sc, -28 * sc
    q["spread_R"] = q["spread_L"] = 34 + 12 * math.cos(2 * math.pi * b)
    q["knee_R"], q["knee_L"] = 10 * max(0.0, sc), 10 * max(0.0, -sc)
    return q


def tumble(s):
    """Rolled up and rolling: knees to his chest, arms and legs flailing."""
    a = 2 * math.pi * s * 2
    q = both(hips=-12, belly=-14, chest=-24, head=-6, spread=14, foot=15, cloth_F=60, cloth_B=-30)
    for side, ph in (("R", 0), ("L", 2.2)):
        q["lift_" + side] = 100 + 28 * math.sin(a + ph)
        q["knee_" + side] = 95 + 35 * math.sin(a + ph + 1.3)
        q["up_" + side] = 70 + 60 * math.sin(a * 1.5 + ph)
        q["out_" + side] = 45 + 40 * math.cos(a * 1.5 + ph)
        q["fore_" + side] = 40 + 35 * math.sin(a + ph + 2)
    return q


def breakdance(s):
    """The third dance, four bars of 4/4 at 120 bpm (beat .5 s, bar 2 s). He drops to his haunches and kicks up
    onto his head, the bell on the floor, and lands there on bar 1's fourth beat; spins on it through bar 2, legs
    open and scissoring, three whole turns; topples onto his back on its fourth beat. Bars 3 and 4: a tumble
    forward, three rolls in place (the mod slides him across the plaza), arms and legs flailing, his back slammed on
    bar 3's fourth beat; then a kip-up, and he lands on both feet in a freeze, arms folded, chin up, on the last
    fourth beat. Each of the four is a heavy hit on the ground (BEATS)."""
    p = Pose()
    q = blend(s, [(0, FREEZE), (.15, FREEZE), (.55, DROP), (1.1, headspin), (3.05, headspin), (3.5, BACK),
                  (3.8, tumble), (6.35, tumble), (6.85, KIP), (7.25, both(squat=0, spread=10, out=50, high=20)),
                  (7.5, LAND), (7.85, FREEZE)])
    shape(p, q)
    # The whole of him: three turns about the vertical while on his head, and over and over forward.
    if s < 1.5:
        tip = track(s, [(0, 0), (.15, 0), (.55, -35)]) if s < .55 else -35 - 145 * ((s - .55) / .95) ** 1.6
    elif s < 3.0:
        tip = -180.0
    elif s < 3.5:
        tip = -180 - 90 * ((s - 3.0) / .5) ** 2
    elif s < 6.5:
        # curled up, his trunk is bent 50 degrees ahead of his hips: turned 50 less, it is his back that lands
        tip = -270 - 360 * (s - 3.5) + 50 * smooth((s - 3.5) / .3)
    else:
        tip = track(s, [(6.5, -1300), (6.85, -1320), (7.35, -1446), (7.6, -1440)])
    u = min(1.0, max(0.0, (s - 1.4) / 1.8))
    p.turn("root", K, 1080 * (u - math.sin(2 * math.pi * u) / (2 * math.pi)))
    p.turn("root", I, tip)
    middle = [track(s, [(0, 0), (.55, MIDDLE[n] * .5), (1.4, BELL_TOP[n]), (3.0, BELL_TOP[n]), (3.5, MIDDLE[n]),
                        (6.5, MIDDLE[n]), (7.4, 0)]) for n in range(3)]
    # The hits: the bell on the floor, his back, his back, his feet.
    for n, t in enumerate((1.5, 3.5, 5.5, 7.5)):
        jolt(p, (s - t) / .5, 1.3 if n == 3 else 1.0)
    if 1.5 <= s < 3.0:                          # the bell grinds round on the floor
        p.turn("bell", J, 4 * math.sin(2 * math.pi * s * 3))
    keep(p, "root", middle)
    air = track(s, [(6.85, 0), (7.1, 7), (7.35, 1), (7.45, 0)])
    ground(p, air)
    return p.done()


def run(s):
    """A heavy charge, 1.2 s for two strides: low and leaning into it, head down behind the bell, a bound off
    each foot and a thud onto the other, the belly bouncing a beat behind, fists pumping."""
    p, x = Pose(), s / 1.2
    w = 2 * math.pi * x
    step = (2 * x) % 1                          # 0 at each foot's landing
    q = both(squat=5, hips=-10, belly=-4, chest=-14, head=14, spread=4)
    shape(p, q)
    for side, ph in (("R", 0), ("L", math.pi)):
        stride = math.cos(w + ph)               # 1: the leg out ahead, -1: behind
        lift = max(0.0, math.sin(w + ph))       # off the ground, swinging through
        p.leg(side, lift=34 * stride + 18 * lift, knee=20 + 55 * lift, out=2, foot=-14 * stride * (stride < 0))
        p.arm(side, up=-45 * stride + 12, out=12, fore=80 - 15 * stride, twist=15)
    p.turn("hips", K, 9 * math.cos(w))
    p.turn("chest", K, -12 * math.cos(w))
    p.turn("chest", J, 3 * math.sin(w))
    land = thump(step, .35)
    j = .06 * thump(step - .12, .5) if step > .12 else 0.0
    p.grow("belly", 1 + j, 1 + j, 1 - 1.5 * j)
    p.turn("bell", I, -8 * land)
    p.move("bell", dk=1.5 * math.sin(math.pi * step))
    for side, w2 in (("R", 1), ("L", -1)):
        p.turn("ear_" + side, J, -w2 * 14 * thump(step - .05, .5) + w2 * 6)
    p.turn("cloth_F", I, 22 + 10 * math.cos(w))
    p.turn("cloth_B", I, -14 * abs(math.cos(w)))
    ground(p, 2.6 * math.sin(math.pi * step) ** 2)
    return p.done()


PALM = {"R": (28.6, 3, 20), "L": (-29.6, 3, 20)}      # the middle of each hand's grip
BELL = (0, 8, 92 + NECK)                             # the middle of the bell
# Sitting on the ground, legs out ahead and apart, leaning back a little.
SIT = both(lift=78, knee=14, spread=16, foot=-12, hips=4, belly=-2, chest=-4, cloth_F=72, cloth_B=-82)
# Both hands up at the bell's sides, on his head.
AT_BELL = dict(up_R=130, out_R=34, fore_R=68, twist_R=0, up_L=130, out_L=34, fore_L=68, twist_L=0)
# The bell held up off his head.
LIFT = dict(up_R=150, out_R=30, fore_R=32, twist_R=0, up_L=150, out_L=30, fore_L=32, twist_L=0, head=6)
# Held out ahead of him at the height of his chest, head bowed, ears drooping: the offering.
OFFER = dict(up_R=88, in_R=20, fore_R=8, twist_R=-40, up_L=88, in_L=20, fore_L=8, twist_L=-40, head=-3,
             head_J=-4, droop=34, chest=-14, belly=-6)


def sitting(p, q, shake=0.0):
    """Sat on the ground in pose q, the bell in his hands as far as q["bell"] says (0 on his head, 1 held)."""
    shape(p, q)
    p.turn("head", J, shake)
    b = q.get("bell", 0)
    if b > 0:
        where = placed(p)
        mid = tuple((u + v) / 2 for u, v in zip(at(where, "hand_R", PALM["R"]), at(where, "hand_L", PALM["L"])))
        upright(p, "bell", b)
        hold(p, "bell", BELL, mid, b)
    keep(p, "hips", (0, 0, 30))
    ground(p)


def resa(s):
    """Beaten, 4 s, once: he totters, sits down heavily among the rubble, bum on the ground and legs out (the
    thud at 1 s); reaches up, takes the bell off his head with both hands and brings it down ahead of him, held
    out to you, head bowed, ears drooping. It ends there, held: seduto goes on from it."""
    p = Pose()
    stand = both(squat=2, chest=-6, head=-10, up=10, out=14, fore=12)
    low = both(squat=12, hips=-10, chest=-14, head=-8, up=30, out=30, fore=20, spread=10)
    sat = {**SIT, **both(up=10, out=30, fore=30), "head": -10}
    q = blend(s, [(0, stand), (.4, stand), (.8, low), (1.0, sat), (1.4, sat), (2.0, {**SIT, **AT_BELL}),
                  (2.15, {**SIT, **AT_BELL, "bell": 1}), (2.55, {**SIT, **LIFT, "bell": 1}),
                  (3.35, {**SIT, **OFFER, "bell": 1}), (4.0, {**SIT, **OFFER, "bell": 1, "head": -6, "droop": 40})])
    if s < .5:                                  # tottering, stunned still
        p.turn("chest", J, 6 * math.sin(2 * math.pi * s * 2))
        p.turn("head", J, 10 * math.sin(2 * math.pi * s * 2 + .6))
    jolt(p, (s - 1.0) / .6)
    sitting(p, q)
    p.breathe(min(s, 4.0) / 4.0, 1.5)
    return p.done()


def seduto(s):
    """Sat among the rubble holding out the bell (the end of resa), 4 s: breathing slow, sniffling -- two little
    shakes of the head with a heave of the chest -- ears drooping and twitching."""
    p, x = Pose(), s / 4.0
    q = {**SIT, **OFFER, "bell": 1, "head": -6, "droop": 40}
    sob = thump((s - .9) / 1.0, .5) if s >= .9 else 0.0
    sob += thump((s - 2.9) / 1.0, .5) if s >= 2.9 else 0.0
    q["chest"] = q["chest"] + 3 * sob - 1.5 * math.sin(2 * math.pi * x)
    q["head"] = q["head"] + 4 * sob
    q["droop"] = q["droop"] + 5 * math.sin(2 * math.pi * x * 2)
    shake = 0.0
    for t in (.9, 2.9):
        if 0 <= s - t < .6:
            shake = 7 * math.sin(2 * math.pi * (s - t) * 3.3) * (1 - (s - t) / .6)
    sitting(p, q, shake)
    p.breathe(x, 1.5 + sob)
    return p.done()


NO_BELL = .001        # the bell he gave away, grown to nothing


def lavoro(s):
    """Forgiven, the village's labourer, 2 s: fists locked together raised over his head and brought down on the
    top of a post ahead of him (2.5 m out, 2.5 m up), once a second, the blow at .7 s and 1.7 s; no bell, he gave
    it away."""
    p, x = Pose(), (s % 1.0)
    blow = track(x, [(0, 0), (.55, 1), (.7, 0), (.82, .08), (1, 0)])
    hit = thump((x - .7) / .3, .5) if x >= .7 else 0.0
    q = both(squat=4 + 3 * hit - 1.5 * blow, spread=12, foot=-4, hips=-6 + 4 * blow, chest=-16 + 22 * blow,
             head=-6 + 10 * blow, cloth_F=6)
    q.update(up_R=50 + 120 * blow, in_R=30 - 18 * blow, fore_R=20 + 20 * blow, twist_R=-20,
             up_L=50 + 120 * blow, in_L=30 - 18 * blow, fore_L=20 + 20 * blow, twist_L=-20)
    shape(p, q)
    j = .05 * hit
    p.grow("belly", 1 + j, 1 + j, 1 - 1.4 * j)
    for side, w in (("R", 1), ("L", -1)):
        p.turn("ear_" + side, J, -w * 18 * hit)
    p.breathe(s / 2.0, 1.5)
    p.grow("bell", NO_BELL, NO_BELL, NO_BELL)
    ground(p)
    return p.done()


def festa(s):
    """For the village's feasts, 4 s at 120 bpm: a gentle, happy dance, a little hop on every beat, swaying from
    side to side a bar at a time and half turning with it, arms up and waving over his head, one then the other;
    no bell."""
    p = Pose()
    beat = s / .5
    bar = s / 2.0
    sway = math.sin(math.pi * bar)               # one way on bar 1, the other on bar 2
    wave = math.sin(2 * math.pi * beat / 2)
    q = both(squat=2 + 2 * thump(beat, .3), spread=6, head=-2, cloth_F=0)
    q.update(chest_J=6 * sway, head_J=10 * sway + 6 * wave, chest_K=8 * sway,
             up_R=10, out_R=135 + 20 * wave, high_R=20 + 15 * wave, fore_R=20, twist_R=0,
             up_L=10, out_L=135 - 20 * wave, high_L=20 - 15 * wave, fore_L=20, twist_L=0)
    shape(p, q)
    side = "R" if int(beat) % 2 == 0 else "L"   # the foot he hops off, the other kicked a little
    k = math.sin(math.pi * (beat % 1))
    p.leg(side, lift=18 * k, knee=30 * k)
    p.turn("root", K, 22 * sway)
    p.turn("hips", J, -4 * sway)
    p.breathe(s / 2.0)
    j = .03 * thump(beat, .3)
    p.grow("belly", 1 + j, 1 + j, 1 - j)
    for side, w in (("R", 1), ("L", -1)):
        p.turn("ear_" + side, J, w * 8 * math.sin(2 * math.pi * beat + w))
    p.turn("cloth_F", I, -10 * k)
    p.grow("bell", NO_BELL, NO_BELL, NO_BELL)
    ground(p, 2.2 * hop(beat))
    return p.done()


def death(s):
    """Killed, 3 s, once: he staggers back, arms flung up, and sits down hard on his bum (1.1 s), wobbles there,
    then topples over backwards and lies flat on his back, arms out, head rolled to one side."""
    p = Pose()
    stand = both(squat=2, chest=6, head=14, up=40, out=50, fore=30)
    reel = both(squat=8, hips=10, chest=14, head=20, up=90, out=60, fore=10, spread=10)
    sat = {**SIT, **both(up=60, out=60, fore=20), "head": -6, "chest": -10}
    lying = both(lift=4, knee=10, spread=18, foot=-10, up=10, out=84, fore=12, head=12, head_K=34,
                 droop=20)
    q = blend(s, [(0, stand), (.5, reel), (1.1, sat), (1.5, sat), (2.3, lying), (3.0, lying)])
    shape(p, q)
    back = track(s, [(1.5, 0), (2.2, 90), (2.4, 86), (2.55, 90)])
    p.turn("root", I, back)
    jolt(p, (s - 1.1) / .6)
    jolt(p, (s - 2.2) / .6, .8)
    keep(p, "hips", (0, 0, 30), j=-2 * smooth(s / 1.1))
    ground(p)
    return p.done()


CLIPS = [("idle", 4.0, True, idle), ("walk", 2.0, True, walk), ("valzer", VALZER, True, valzer),
         ("valzer_passi", VALZER, True, valzer_passi), ("tarantella", TARANTELLA, True, tarantella),
         ("tarantella_passi", TARANTELLA, True, tarantella_passi), ("inchino", 3.0, False, inchino),
         ("stordito", 2.0, True, stordito), ("breakdance", BREAK, True, breakdance), ("run", 1.2, True, run),
         ("resa", 4.0, False, resa), ("seduto", 4.0, True, seduto), ("lavoro", 2.0, True, lavoro),
         ("festa", 4.0, True, festa), ("death", 3.0, False, death)]


def rig():
    return {"joints": joints(), "clips": CLIPS, "ahead": -1, "fps": 24}


def check():
    """In the clips on his feet, a foot that is down stays on its place of the ground (which goes back under him at
    the clip's speed) and nothing of him goes into it. python3 tools/ogre_clips.py"""
    ok = True
    for name, secs, speed in (("idle", 4.0, 0), ("walk", 2.0, WALK), ("valzer", VALZER, 0), ("inchino", 3.0, 0),
                              ("valzer_passi", VALZER, DANCED), ("tarantella", TARANTELLA, 0), ("stordito", 2.0, 0),
                              ("tarantella_passi", TARANTELLA, DANCED)):
        clip, was, slid, low = globals()[name], {}, 0.0, 9.0
        for f in range(round(secs * 48) + 1):
            s = f / 48
            p = Pose({b: v for b, v in clip(s % secs).items()})
            where = placed(p)
            low = min(low, lowest(p))
            for side in "RL":
                x, y, _ = ANKLE[side]
                for end in (TOE, HEEL):
                    q = at(where, "foot_" + side, (x, y + end, 0))
                    q = (q[0], q[1] + speed * s, q[2])
                    old = was.get((side, end))
                    if old and q[2] < .05 and old[2] < .05:
                        slid = max(slid, math.hypot(q[0] - old[0], q[1] - old[1]) * 48)
                    was[side, end] = q
        good = slid < 4 and low > -1.5
        ok = ok and good
        print(f"{name:17} a foot on the ground slides {slid:5.2f} cubes/s at most, lowest cube {low:5.2f}"
              f"{'' if good else '   WRONG'}")
    # And his chin stays out of his chest and his belly: how much of the jaw's skin is inside them, at the worst.
    from creatures_ogre import ogre          # as in hull()
    bones, _ = ogre().done()
    head = bones["head"]
    jaw = [c for c in head if c[2] < 67 + NECK and c[1] > 9
           and any((c[0] + i, c[1] + j, c[2] + k) not in head for i, j, k in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, 0, -1)))]
    for name, secs, _, clip in CLIPS:
        worst = 0
        for f in range(round(secs * 6)):
            where = placed(Pose(clip(f / 6)))
            back = [(bones[b], PIVOTS[b], _inverse(where[b][0]), where[b][1]) for b in ("belly", "chest")]
            sunk = 0
            for c in jaw:
                q = at(where, "head", tuple(v + .5 for v in c))
                sunk += any(tuple(math.floor(v + w) for v, w in zip(_mv(m, tuple(v - w for v, w in zip(q, t))), pivot)) in cubes
                            for cubes, pivot, m, t in back)
            worst = max(worst, sunk / len(jaw))
        good = worst < .1
        ok = ok and good
        print(f"{name:17} {worst:4.0%} of the jaw inside the body at most{'' if good else '   WRONG'}")
    return ok


if __name__ == "__main__":
    raise SystemExit(0 if check() else 1)
