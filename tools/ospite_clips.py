"""l'Ospite's bones and clips, for tools/creature_cubes.py ("anim" in creatures_beasts.py): Python only, no Blender.

    tools/creature_cubes.py ospite

Its body is creatures_beasts.ospite(), on these bones: the core (the mass itself, which breathes and swells), its jaw,
its great eye and thirteen small ones (`gaze` and `gaze_0`..`gaze_12`, each its own bone: the client turns a joint so
named to look at whoever is watching, and the clips only blink them, squashed shut, and add a little life), and seven
tentacles of five links each, so a wave can run down them and a blow can whip along them. Cubes of 4 cm, i to its
right, j ahead (the maw), k up, the origin at the tentacles' tips; the model faces -z, as a mod's entity does.

The clips are what games/lab asks for: idle, walk and run by its speed (it floats; the faster, the more it swims,
pulling its tentacles in and letting them trail), shoot (an orb from the maw), attack, laser (the front tentacles up
to aim, a charge that trembles more and more, the shot at 1.05 s and its kick), summon (curled up tight, then thrown
wide at 0.6 s, when its creatures come), hurt, death and arrive (coming out of the breach). Each is a function of the seconds giving the whole pose.

Turns are in degrees about an axis in cubes. On a tentacle, a turn about `w` (along the body, across the tentacle)
curls it in under the body when positive and flares it out when negative; about I a positive turn raises what hangs
towards ahead. On the core, the jaw and the eyes a negative turn about I bows the front down (the jaw opens); about K
a negative turn looks to its right.
"""
import math

C = (0, 0, 50)                  # the middle of the mass, in cubes over the tips
SIZE = .04
TENTACLES, LINKS = 7, 5
I, J, K = (1, 0, 0), (0, 1, 0), (0, 0, 1)
GREAT = ((0, 1, .28), 7)
SMALL = (((.75, .62, .5), 3.4), ((-.8, .6, .42), 3), ((.95, .3, -.1), 2.6), ((-.95, .25, -.15), 3.2), ((.3, .75, .85), 2.4),
         ((-.4, .7, .9), 2.8), ((1, -.4, .4), 3.4), ((-1, -.5, .3), 2.6), ((.3, -1, .4), 4), ((-.55, -.9, -.1), 3),
         ((.7, -.8, -.3), 2.6), ((0, -.5, 1), 3), ((-.1, -1, -.4), 2.2))
# A tentacle, from where it grows under the mass to the root of its barb: (out from the middle, high), in metres.
PROFILE = ((.5, 1.32), (.66, 1.05), (.79, .78), (.88, .52), (.95, .27), (.99, .05))
RADII = ((4.8, 4.0), (4.0, 3.3), (3.3, 2.6), (2.6, 1.9), (1.9, 1.3))
JAW = (0, 6, 40)
FRONT = (0, 1, 2, 3)            # the tentacles ahead, that aim the laser


def unit(d):
    n = math.sqrt(sum(v * v for v in d))
    return tuple(v / n for v in d)


def eye_at(d):
    return tuple(p + q * s for p, q, s in zip(C, unit(d), (22, 22, 20.6)))


def angle(t):
    return t * 2 * math.pi / TENTACLES


def tentacle(t):
    """Its six points in cubes, each a little turned on from the last; no two quite as long."""
    a, wide = angle(t), 1 + .06 * math.sin(3 * t + 1)
    return [(math.cos(a + .1 * m) * r * wide / SIZE, math.sin(a + .1 * m) * r * wide / SIZE, z / SIZE)
            for m, (r, z) in enumerate(PROFILE)]


def joints():
    out = [("root", None, (0, 0, 0)), ("body", "root", C), ("core", "body", C), ("jaw", "body", JAW),
           ("gaze", "body", eye_at(GREAT[0]))]
    out += [(f"gaze_{n}", "body", eye_at(d)) for n, (d, _) in enumerate(SMALL)]
    for t in range(TENTACLES):
        p = tentacle(t)
        out += [(f"t{t}_{m + 1}", "body" if m == 0 else f"t{t}_{m}", p[m]) for m in range(LINKS)]
    return out


EYES = ["gaze"] + [f"gaze_{n}" for n in range(len(SMALL))]
FLAT_UP = {f"gaze_{n}" for n, (d, _) in enumerate(SMALL) if abs(unit(d)[2]) > .7}     # shut along j, not k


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


def wobble(s, f, seed):
    """A tremble of about 1, never quite the same twice: two shakes of unrelated speeds."""
    return .65 * math.sin(2 * math.pi * f * s + seed) + .35 * math.sin(2 * math.pi * f * 1.73 * s + 2.3 * seed)


def stroke(x):
    """A swimming stroke round 0..1: pulled in quickly by .3, let out slowly."""
    x %= 1
    return smooth(x / .3) if x < .3 else 1 - smooth((x - .3) / .7)


def lid(s, at, close=.06, hold=.05, opening=.1):
    """How open an eye is in a blink that starts at `at`: 1 open, .06 shut."""
    x = s - at
    if x < 0 or x > close + hold + opening:
        return 1.0
    if x < close:
        return 1 - .94 * smooth(x / close)
    if x < close + hold:
        return .06
    return .06 + .94 * smooth((x - close - hold) / opening)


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

    def open(self, b, k):
        """An eye as open as k: under 1 squashed shut across its face, over 1 bulging."""
        if k >= 1:
            self.grow(b, k, k, k)
        elif b in FLAT_UP:
            self.grow(b, 1, k, 1)
        else:
            self.grow(b, 1, 1, k)

    def look(self, b, yaw, pitch):
        """Yaw to its right, pitch up, in degrees."""
        self.turn(b, K, -yaw)
        self.turn(b, I, pitch)

    def tent(self, t, m, curl=0.0, swing=0.0, lift=0.0):
        """Link m (1..5) of tentacle t: curled in (or out), raised towards ahead, swung about the up."""
        a = angle(t)
        b = f"t{t}_{m}"
        self.turn(b, K, swing)
        self.turn(b, I, lift)
        self.turn(b, (-math.sin(a), math.cos(a), 0), curl)

    def jaw(self, deg):
        self.turn("jaw", I, -deg)

    def done(self):
        return {b: (tuple(v[0]), tuple(v[1]), tuple(v[2])) for b, v in self.items()}


# Each small eye's own blinks round the idle loop, and where it wanders.
SMALL_BLINKS = [((n * .61 + .3) % 3.6,) + (((n * .61 + .62) % 3.6,) if n % 4 == 0 else ()) for n in range(len(SMALL))]
# Where the great eye looks in the idle loop: (from, yaw, pitch); it darts from each to the next.
GAZE = ((0.0, 0, 0), (.85, 6, 2), (1.6, -5, -1), (2.5, 2, 4), (3.3, -2, 0))


def gaze(s, keys, dart=.11):
    """(yaw, pitch) at s: held on a key, darting to it from the one before in `dart` seconds."""
    n = max(m for m, k in enumerate(keys) if k[0] <= s)
    at, yaw, pitch = keys[n]
    _, py, pp = keys[n - 1]
    x = smooth((s - at) / dart)
    return py + (yaw - py) * x, pp + (pitch - pp) * x


# ---------------------------------------------------------------- the clips

def idle(s):
    """Hanging in the air, breathing: the mass rises and falls and swells, every tentacle curls and swings round
    a circle of its own, a wave down it; the great eye looks about in darts and blinks; the small eyes blink."""
    p, w = Pose(), 2 * math.pi * s / 4.0
    p.move("body", dk=.8 * math.sin(w))
    p.turn("body", K, 4 * math.sin(w + 1))
    p.turn("body", I, 2 * math.sin(2 * w))
    b = .03 * math.sin(2 * w)
    p.grow("core", 1 + b, 1 + b, 1 - .6 * b)
    p.jaw(2 + 2.5 * (1 + math.sin(2 * w - 1)))
    for t in range(TENTACLES):
        for m in range(1, LINKS + 1):
            amp = 2.5 + 1.7 * m
            curl = amp * math.sin(w + 2.1 * t - .8 * m) + .4 * amp * math.sin(2 * w + t - 1.1 * m) - (3 * math.cos(w) if m == 1 else 0)
            p.tent(t, m, curl, .6 * amp * math.cos(w + 1.3 * t - .8 * m))
    p.look("gaze", *gaze(s, GAZE))
    p.open("gaze", lid(s, 2.25) * lid(s, 3.75, .05, .03, .08))
    for n, blinks in enumerate(SMALL_BLINKS):
        e = f"gaze_{n}"
        p.look(e, 4 * math.sin(w + n * 1.7), 3 * math.sin(2 * w + n))
        k = 1.0
        for at in blinks:
            k *= lid(s, at)
        p.open(e, k)
    return p.done()


def swim(s, length, hard):
    """walk (hard 0) and run (1): it leans into where it goes and swims there, the tentacles pulled in all together
    and let out to trail behind; running, the maw hangs open and every eye narrows."""
    p, x = Pose(), s / length
    w, st = 2 * math.pi * x, stroke(x)
    p.turn("body", I, -(9 + 11 * hard) + 2 * math.sin(w))
    p.turn("body", K, 3 * hard * math.sin(2 * w))
    p.move("body", dk=(2.2 + 1.3 * hard) * (stroke(x - .15) - .5))
    g = (.03 + .04 * hard) * st
    p.grow("core", 1 + g, 1 + g, 1 - 1.5 * g)
    p.jaw(3 + 4 * st + hard * (10 + 6 * math.sin(2 * w)))
    for t in range(TENTACLES):
        for m in range(1, LINKS + 1):
            curl = (4 + 2.5 * m + hard * (2 + 1.5 * m)) * (stroke(x - .05 * m) - .45) + 2 * math.sin(2 * w + t - .9 * m)
            lift = -(10 + 12 * hard) if m == 1 else -(3 + 2 * hard)
            p.tent(t, m, curl, 3 * math.cos(w + 1.3 * t - .8 * m), lift)
    p.look("gaze", 8 * math.sin(w), -3 - 3 * hard)
    p.open("gaze", (1 - .3 * hard) * lid(s, .55 * length, .05, .03, .07))
    for n in range(len(SMALL)):
        p.look(f"gaze_{n}", 7 * math.sin(w + n), 0)
        p.open(f"gaze_{n}", (1 - .4 * hard) * lid(s, (n * .37 % 1) * length * .8))
    return p.done()


def shoot(s):
    """An orb from the maw: it rears back, the maw wide and the tentacles flared, then lunges and spits, and the
    tentacles whip after it, each link a little late."""
    p = Pose()
    p.turn("body", I, track(s, [(0, 0), (.25, 12), (.4, -14), (.6, 4), (.8, -1.5), (1, 0)]))
    p.move("body", dj=track(s, [(0, 0), (.25, -2.5), (.4, 3.5), (.62, -.8), (1, 0)]),
           dk=track(s, [(0, 0), (.25, 1.2), (.4, -.6), (1, 0)]))
    g = track(s, [(0, 0), (.25, .04), (.4, -.03), (.6, .01), (1, 0)])
    p.grow("core", 1 + g, 1 + g, 1 + g)
    p.jaw(track(s, [(0, 0), (.22, 38), (.4, 50), (.6, 18), (.85, 3), (1, 0)]))
    p.open("gaze", track(s, [(0, 1), (.22, 1.2), (.42, .7), (.62, 1.05), (1, 1)]))
    for n in range(len(SMALL)):
        p.open(f"gaze_{n}", track(s, [(0, 1), (.38, 1), (.42, .3), (.55, 1), (1, 1)]))
    for t in range(TENTACLES):
        for m in range(1, LINKS + 1):
            k = (1, .7, .6, .5, .45)[m - 1]
            p.tent(t, m, k * track(s - .035 * m, [(0, 0), (.25, -20), (.4, 22), (.6, -6), (.8, 2), (1, 0)]))
    return p.done()


def attack(s):
    """A lash: the three tentacles ahead go up high, then come down at what is ahead, the whip running to their
    barbs; the others curl back and forth; the whole of it lunges after them."""
    p = Pose()
    p.turn("body", I, track(s, [(0, 0), (.3, 8), (.46, -16), (.7, 3), (1, 0)]))
    p.move("body", dj=track(s, [(0, 0), (.3, -1.5), (.46, 3), (1, 0)]))
    p.jaw(track(s, [(0, 0), (.3, 10), (.46, 30), (.7, 8), (1, 0)]))
    p.open("gaze", track(s, [(0, 1), (.3, 1.15), (.46, .55), (.7, 1), (1, 1)]))
    for t in range(TENTACLES):
        for m in range(1, LINKS + 1):
            if t in (1, 2, 3):
                if m == 1:
                    p.tent(t, m, 0, 0, track(s, [(0, 0), (.32, 115), (.46, 40), (.62, 55), (.85, 10), (1, 0)]))
                else:
                    p.tent(t, m, 0, 0, track(s - .04 * (m - 1), [(0, 0), (.32, -12), (.46, 28), (.58, -8), (.8, 3), (1, 0)]))
            else:
                p.tent(t, m, (1, .7, .6, .5, .4)[m - 1] * track(s - .03 * m, [(0, 0), (.3, -10), (.46, 12), (.7, -3), (1, 0)]))
    return p.done()


def laser(s):
    """games/lab's laser, 1.8 s: up to aim by .3 s, the front tentacles pointing ahead and in towards the line, the
    ones behind flared; the charge, the core swelling and the great eye growing, a tremble that grows; at 1.05 s
    the shot, a kick back, the maw thrown open; held burning to 1.5 s; then down."""
    p = Pose()
    aim = track(s, [(0, 0), (.28, 1.12), (.4, 1), (1.5, 1), (1.8, 0)])
    charge = smooth((s - .3) / .75) if s < 1.05 else track(s, [(1.05, 1), (1.5, .8), (1.8, 0)])
    kick = track(s, [(0, 0), (1.03, 0), (1.1, 1), (1.3, .45), (1.5, .3), (1.8, 0)])
    amp = (.4 + 2.6 * smooth((s - .3) / .75)) if s < 1.05 else track(s, [(1.05, 5), (1.5, 3), (1.8, 0)])
    p.turn("body", I, track(s, [(0, 0), (.3, 6), (1.03, 9), (1.12, 20), (1.5, 14), (1.8, 0)]))
    p.turn("body", K, .3 * amp * wobble(s, 13, 1))
    p.move("body", dj=track(s, [(0, 0), (1.03, 0), (1.1, -3.5), (1.5, -2.5), (1.8, 0)]))
    beat = .5 + .5 * math.sin(2 * math.pi * (3 + 4 * charge) * s)
    e = .035 * charge * beat + .05 * kick
    p.grow("core", 1 + e, 1 + e, 1 + e)
    p.jaw(track(s, [(0, 0), (1.03, 0), (1.1, 40), (1.5, 36), (1.8, 0)]) + .8 * amp * abs(wobble(s, 17, 3)))
    p.open("gaze", 1 + .28 * charge * (.7 + .3 * beat) + .15 * kick)
    p.look("gaze", .6 * amp * wobble(s, 9, 2), -4 * aim)
    for n in range(len(SMALL)):
        p.open(f"gaze_{n}", (1 - .55 * smooth((s - .2) / .6)) if s < 1.05 else track(s, [(1.05, .45), (1.12, 1.2), (1.5, 1.1), (1.8, 1)]))
    for t in range(TENTACLES):
        a = angle(t)
        for m in range(1, LINKS + 1):
            tr = amp * wobble(s, 16, t * 1.7 + m)
            if t in FRONT:
                if m == 1:
                    p.tent(t, m, .5 * tr, 14 * math.cos(a) * aim, 72 * aim + 12 * kick + .5 * tr)
                else:
                    p.tent(t, m, .6 * tr, 0, 4 * aim + .4 * tr)
            else:
                p.tent(t, m, (-40 if m == 1 else -8) * aim + tr, .5 * tr)
    return p.done()


def summon(s):
    """games/lab's summoning, 1.4 s: it draws itself in, tentacles curled tight and eyes shut, and sinks; at .6 s it
    bursts open, thrown wide and up, every eye open wide, the maw roaring, shaking; then back."""
    p = Pose()
    g = track(s, [(0, 0), (.38, 1), (.46, 1), (.6, -1), (1.05, -1), (1.25, .12), (1.4, 0)])
    shake = track(s, [(0, 0), (.55, 0), (.62, 1), (1.05, .6), (1.2, 0)])
    p.move("body", dk=track(s, [(0, 0), (.38, -3), (.6, 9), (1.05, 8), (1.25, -1), (1.4, 0)]))
    p.turn("body", K, 7 * shake * math.sin(2 * math.pi * 9 * s))
    p.turn("body", I, 3 * shake * math.sin(2 * math.pi * 7 * s + 1))
    sq = max(g, 0)
    st = max(-g, 0)
    p.grow("core", 1 + .05 * sq - .04 * st, 1 + .05 * sq - .04 * st, 1 - .1 * sq + .1 * st)
    p.jaw(track(s, [(0, 0), (.38, 0), (.6, 48), (1.05, 44), (1.3, 0)]) + 4 * shake * wobble(s, 15, 0))
    k = track(s, [(0, 1), (.25, .07), (.5, .07), (.6, 1.3), (1.0, 1.25), (1.3, 1)])
    for e in EYES:
        p.open(e, k)
    p.look("gaze", 6 * shake * wobble(s, 5, 1), 8 * st)
    for t in range(TENTACLES):
        for m in range(1, LINKS + 1):
            curl = (30 if m == 1 else 16) * sq - (60 if m == 1 else 15) * st + 4 * shake * wobble(s, 13, t * 1.3 + m)
            p.tent(t, m, curl)
    return p.done()


def hurt(s):
    """A blow, half a second: thrown back and turned, every eye shut tight, the tentacles snatched in and flung out."""
    p = Pose()
    j = track(s, [(0, 0), (.06, 1), (.18, .35), (.32, -.12), (.5, 0)])
    p.turn("body", I, 14 * j)
    p.turn("body", K, 8 * j)
    p.move("body", dj=-2.5 * j)
    p.grow("core", 1 + .06 * j, 1 + .06 * j, 1 - .08 * j)
    p.jaw(track(s, [(0, 0), (.08, 22), (.25, 12), (.5, 0)]))
    k = track(s, [(0, 1), (.04, .1), (.2, .1), (.32, 1.08), (.5, 1)])
    for e in EYES:
        p.open(e, k)
    for t in range(TENTACLES):
        for m in range(1, LINKS + 1):
            p.tent(t, m, (1, .8, .7, .6, .5)[m - 1] * track(s - .03 * m, [(0, 0), (.07, 18), (.2, -9), (.34, 3), (.5, 0)]))
    return p.done()


def death(s):
    """2.2 s, held at the end: it convulses, eyes wide and rolling, the maw screaming, the tentacles writhing; then the
    small eyes go out one by one and the great one last, the tentacles curl up under it and it slumps, tipping
    over and sinking; one last twitch."""
    p = Pose()
    conv = track(s, [(0, 0), (.08, 1), (.7, 1), (1.0, .2), (1.6, 0)])
    slump = track(s, [(0, 0), (.6, 0), (1.55, 1)])
    p.turn("body", K, 9 * conv * math.sin(2 * math.pi * 7 * s))
    p.turn("body", J, 18 * slump)
    p.turn("body", I, 6 * conv * math.sin(2 * math.pi * 11 * s + 1) + 26 * slump)
    p.move("body", dk=track(s, [(0, 0), (.6, 1), (1.45, -26), (1.6, -23), (1.75, -25), (2.2, -25)]))
    p.grow("core", 1 + .07 * slump, 1 + .07 * slump, 1 - .12 * slump)
    p.jaw(track(s, [(0, 0), (.1, 45), (.7, 50), (1.1, 25), (1.6, 32), (2.2, 30)]) + 4 * conv * wobble(s, 14, 2))
    for n, e in enumerate(EYES):
        at = 1.35 if e == "gaze" else .75 + .052 * (n - 1)
        out = smooth((s - at) / (.3 if e == "gaze" else .12))
        p.open(e, (1 + .3 * conv) * (1 - out) + .05 * out)
        p.look(e, 25 * conv * math.sin(2 * math.pi * 2.3 * s + n), 18 * conv * math.sin(2 * math.pi * 3.1 * s + 2 * n))
    for t in range(TENTACLES):
        twitch = track(s, [(1.72, 0), (1.8, 1), (1.98, 0)]) if t == 4 else 0
        for m in range(1, LINKS + 1):
            curl = 30 * conv * math.sin(2 * math.pi * 3.5 * s + 2.1 * t - 1.2 * m) + slump * (25 if m == 1 else 14) + 15 * twitch
            p.tent(t, m, curl)
    return p.done()


def arrive(s):
    """games/lab's arrival, 2.6 s from when it is put in the breach (the breach's own light, fx "breach", has been
    tearing open for 1.9 s): a point at the hole's middle swells, winding out, curled tight with its eyes shut; at
    1.0 s, the breach's flash, it bursts out to its size and past it, tentacles thrown wide, maw roaring, the small
    eyes opening one after another and the great one last; then it settles to hang as it does."""
    p = Pose()
    g = track(s, [(0, .03), (.6, .22), (.95, .55), (1.08, 1.12), (1.4, .97), (1.7, 1.02), (2.1, 1.0)])
    p.grow("body", g, g, g)
    p.turn("body", K, track(s, [(0, 540), (.95, 70), (1.1, -12), (1.5, 0)]))
    p.turn("body", I, track(s, [(0, 0), (1.0, 0), (1.2, 12), (1.9, 8), (2.4, 0)]))
    curled = track(s, [(0, 1), (.95, 1), (1.15, -1), (1.6, -.6), (2.2, 0)])
    sq, st = max(curled, 0), max(-curled, 0)
    shake = track(s, [(0, 0), (1.0, 0), (1.1, 1), (1.8, .5), (2.2, 0)])
    p.turn("body", K, 5 * shake * math.sin(2 * math.pi * 9 * s))
    p.jaw(track(s, [(0, 0), (1.0, 0), (1.15, 50), (1.9, 44), (2.4, 0)]) + 4 * shake * wobble(s, 15, 1))
    for n, e in enumerate(EYES):
        at = 1.65 if e == "gaze" else 1.05 + .045 * (n - 1)
        k = .05 + .95 * smooth((s - at) / .08)
        p.open(e, k * (1 + .3 * track(s, [(at, 0), (at + .1, 1), (at + .5, 0)])))
    for t in range(TENTACLES):
        for m in range(1, LINKS + 1):
            curl = (35 if m == 1 else 20) * sq - (55 if m == 1 else 12) * st + 5 * shake * wobble(s, 13, t * 1.3 + m)
            p.tent(t, m, curl)
    return p.done()


CLIPS = [("idle", 4.0, True, idle), ("walk", 2.0, True, lambda s: swim(s, 2.0, 0)), ("run", 1.0, True, lambda s: swim(s, 1.0, 1)),
         ("shoot", 1.0, False, shoot), ("attack", 1.0, False, attack), ("laser", 1.8, False, laser),
         ("summon", 1.4, False, summon), ("hurt", .5, False, hurt), ("death", 2.2, False, death),
         ("arrive", 2.6, False, arrive)]


def rig():
    return {"joints": joints(), "clips": CLIPS, "ahead": -1, "fps": 30}
