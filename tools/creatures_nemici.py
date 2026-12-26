"""The enemies the two worlds of the bride and the groom have for their own (games/cimitero, games/wasteland), after the
plan of twelve: bodies on the robot's bones, and the things they carry, all in cubes (creature_cubes.py).

Each body that bleeds comes twice, `broken` or not: cube for cube the same, so that the wounded one is only another
picture of it (tools/make_nemici.py)."""
import math

from creature_cubes import Body
from creatures_sposi import anima
from creatures_undead import brows, cheeks, claws, holes
from species_cubes import noise

BONE = {"bone": "cfc8c4", "bone_dark": "958da0", "bone_light": "ece8ea", "hole": "1d1826"}
SOUL = {"soul": "b46cff", "soul_light": "f0dcff"}


def body(colours, wounds, broken, glow=(), seed=1):
    """`wounds`: what colour shows where a cloth is torn, by that cloth's name; the same as the cloth while it is whole."""
    extra = {"wound_" + k: (v if broken else colours[k]) for k, v in wounds.items()}
    f = Body({**colours, **extra}, (), glow, seed=seed)
    f.hurt = lambda n, r: [f.stains(k, "wound_" + k, n * 2, r * 1.15) for k in wounds]
    return f


def empty(f, *bones):
    for b in bones:
        f.bones[b] = {}


def plank(f, bone, colour, dark, x, y, z, along=0, every=6):
    f.box(bone, lambda i, j, k: dark if (i, j, k)[along] % every == 0 or noise(i // 3, j // 3, k // 3) < .16 else colour, x, y, z)


# ------------------------------------------------------------------ the cemetery's
def portatore(broken=False):
    """One of the four that carry the coffin: a gravedigger who has left his head somewhere."""
    f = body({**BONE, **SOUL, "shirt": "6f6880", "shirt_dark": "565068", "vest": "2f2a3b", "vest_dark": "231f2e", "trouser": "3f3742",
              "trouser_dark": "2f2933", "boot": "2a2229", "boot_dark": "1c171c", "skin": "8f93a8", "skin_dark": "70738a", "earth": "4b3b3f",
              "pad": "6d2340", "pad_dark": "501a30"}, {"shirt": "cfc8c4", "vest": "8f2b52", "trouser": "cfc8c4"}, broken, ("soul", "soul_light"), 301)
    f.legs("trouser", "boot", "boot_dark", "trouser_dark", top=13, w=.7)
    f.trunk("vest", "trouser", "boot_dark", w=1.4, d=.8)
    f.arms("shirt", "skin", to=44, cuff="shirt_dark", w=.8)
    f.mirror()
    f.dye(("chest", "spine"), "shirt", lambda i, j, k: j > 3 and abs(i + .5) < 2.4 + (k - 44) * .12, ("vest",))
    f.on_front("spine", "bone_dark", *((0, k) for k in (46, 50, 54)), out=1)
    # Where the head was: a collar, the bone, and what burns in it.
    f.tube("chest", "shirt_dark", (65, 69), (0, -.4, 6.2, 5.6), (0, -.4, 5.4, 5), power=2.4)
    f.tube("neck", "skin_dark", (66, 71), (0, -.4, 4.2, 4), power=2.3)
    f.tube("neck", "bone", (70, 73), (0, -.4, 2, 2), power=2)
    f.box("neck", "soul_light", (-1, 1), (-1, 1), (72, 74))
    for a in range(5):
        f.tuft("soul", (2.6 * math.cos(a * 1.26) - .5, -.6 + 2.6 * math.sin(a * 1.26), 71), (0, 0, 1), 3 + a % 3, 2, bone="neck")
    # A pad on each shoulder, for the weight.
    for s in "RL":
        f.over(("upper_arm_" + s,), "pad", lambda i, j, k: k > 59, up=True)
    f.dye(("upper_arm_R", "upper_arm_L"), "pad_dark", lambda i, j, k: j % 4 == 0, ("pad",))
    f.stains("trouser", "earth", 26, 2)
    f.stains("boot", "earth", 12, 1.6)
    f.hurt(9, 2.0)
    return f


def prefica(broken=False):
    """A hired mourner: twice veiled, long, her hands always at the handkerchief."""
    f = body({**BONE, "black": "221d2b", "black_dark": "16121d", "black_light": "3a3347", "veil": "2d2638", "veil_light": "4c4360",
              "skin": "b9b4c8", "skin_dark": "8d879f", "tear": "9fd4ff", "lip": "5a3048", "lace": "6a5f80"},
             {"black": "8a7fa6", "veil": "b9b4c8"}, broken, ("tear",), 302)
    cloth = (lambda i, j, k: "black_dark" if i % 4 == 0 else "black_light" if noise(i // 2, j // 2, k // 9) < .16 else "black")
    f.legs("black", "black_dark", "black_dark", w=-.6)
    f.trunk(cloth, cloth, w=-1.4, d=-.6, waist=1.2)
    f.arms(cloth, "skin", to=34, w=-.5)
    f.mirror()
    f.skirt(cloth, (0, 43), (0, -1, 13.6, 11.4), (0, 0, 8.8, 6.2), thin=1.8)
    f.skull("skin", jaw=4.6, rx=7.2, ears=False)
    f.eyes(iris="hole", white="skin_dark", lash="hole", brow=None, pupil=None, glint=None)
    for s in (1, -1):
        f.on_front("head", "tear", *((f.side(s, 4), k) for k in range(69, 75)), out=1)
    f.on_front("head", "hole", *((x, k) for x in (-2, -1, 0, 1) for k in (69, 70, 71)))
    f.on_front("head", "lip", *((x, 72) for x in (-2, -1, 0, 1)))
    # The veil: over a comb, down the back to the waist and before the face like smoke, in strips one sees between.
    veil = (lambda i, j, k: "veil_light" if noise(i, j, k // 5) < .2 else "veil")
    f.ball("head", veil, (0, -1, 79), (9.4, 9.6, 12.4), power=2.4, where=lambda i, j, k: k > 82 or j < 1)
    f.tube("head", veil, (56, 80), (0, -3, 12, 8), (0, -1, 9.6, 9.6), power=2.4, where=lambda i, j, k: j < 0)
    f.cut("head", lambda i, j, k: j < 0 and k < 80 and math.hypot((i + .5) / (8.4 + (80 - k) * .09), (j + 2) / 7.4) < .92)
    f.tube("head", "veil", (74, 90), (0, 0, 9.6, 9.8), (0, 0, 7, 7.4), power=2.4,
           where=lambda i, j, k: j > 6 and (i + k // 6) % 3 == 0)
    f.tuft("lace", (-.5, -2, 88), (0, -.3, 1), 9, 5)
    for s in (1, -1):
        f.tuft("lace", (s * 4 - .5, -2, 87), (s * .4, -.3, 1), 6, 3)
    for s in "RL":
        f.ragged("thigh_" + s, 0, 5, ("black", "black_dark", "black_light"))
    f.hurt(12, 1.8)
    return f


def cerimoniere(hard=False):
    """The wax cleric: a mitre and a cope that have run, a wick where his face was."""
    warm = {"wax": "ead9b4", "wax_dark": "cbb486", "wax_light": "fff3d6", "wick": "2a2024", "cope": "a34a5c", "cope_dark": "7f3547", "gold": "e0b25a",
            "ember": "ffb24a", "crack": "ead9b4"}
    cold = {"wax": "b9b6c4", "wax_dark": "918da2", "wax_light": "d9d6e4", "wick": "16121d", "cope": "6b4a66", "cope_dark": "50374d", "gold": "9a8a72",
            "ember": "2a2024", "crack": "3a3347"}
    f = Body(cold if hard else warm, (), () if hard else ("ember",), seed=303)
    wax = (lambda i, j, k: "wax_dark" if noise(i // 2, j // 2, k // 8) < .24 else "wax_light" if noise(i // 2, j // 2, k // 6, 4) < .2 else "wax")
    cope = (lambda i, j, k: "cope_dark" if (i // 2) % 3 == 0 else "cope")
    f.legs(wax, wax, "wax_dark", w=1)
    f.trunk(cope, cope, w=1.6, d=1.2, belly=1.5)
    f.arms(cope, wax, to=42, w=1.3, shoulder=.8)
    f.mirror()
    f.skirt(cope, (2, 44), (0, 0, 15.6, 13), (0, 0, 11.8, 8.4), thin=2.4, slit=lambda i, j, k: j > 0 and abs(i + .5) < 2 + (44 - k) * .1)
    f.skirt(wax, (0, 40), (0, 0, 13, 10), (0, 0, 10, 7), thin=2)
    for bone in ("chest", "spine", "hips"):                               # a stole, and what has dripped on it
        f.on_front(bone, "gold", *((f.side(s, x), k) for s in (1, -1) for x in (3, 4) for k in range(34, 66)), out=1)
    f.tube("chest", "wax", (63, 70), (0, 0, 8, 7.4), (0, 0, 5.4, 5.2), power=2.4)
    f.tube("neck", wax, (64, 70), (0, 0, 5, 5))
    # A head like a candle's end: hollow above, the wick in it; the mitre has slid to the back.
    f.tube("head", wax, (68, 84), (0, 0, 8.6, 8.2), (0, 0, 7.4, 7.2), power=2.8)
    f.cut("head", lambda i, j, k: k > 73 and math.hypot(i + .5, j - 3) < 5.4)
    f.box("head", "wick", (-1, 1), (2, 4), (70, 81))
    f.box("head", "ember", (-1, 1), (2, 4), (81, 84))
    f.ball("head", "ember", (0, 3, 73), (4, 4, 1.4))
    for k in range(80, 98):
        half = 8 - max(0, k - 86) * .62
        for i in range(-8, 8):
            if abs(i + .5) < half:
                f.put("head", "gold" if abs(i + .5) < 1 or k in (81, 82) or abs(i + .5) > half - 1 else "cope", (i, -6, k), (i, -7, k))
    # Drips: down from every edge.
    for bone, z in (("forearm_R", 42), ("forearm_L", 42), ("upper_arm_R", 58), ("upper_arm_L", 58), ("chest", 62), ("head", 80)):
        edge = sorted(c for c in f.bones[bone] if c[2] == z and f.shows(bone, c))
        for c in edge:
            if f.rng.random() < .34:
                for k in range(f.rng.randrange(3, 11)):
                    w = max((q for q in f.shows(bone, c) if q[2] == 0), default=None)
                    if w:
                        f.put(bone, "wax_light" if k % 5 else "wax", (c[0] + w[0], c[1] + w[1], c[2] - k))
    for s in "RL":                                                        # long fingers that have run
        for n in range(3):
            x = 11 + n * 2 if s == "R" else -13 - n * 2 + 1
            f.box("hand_" + s, "wax", (x, x + 1), (-2 + n * 2, 0 + n * 2), (16 + n, 28))
        f.ragged("thigh_" + s, 2, 9, ("cope", "cope_dark"))
    f.stains("wax", "crack", 26, 1.2)
    f.stains("cope", "wax", 20, 2.2)
    f.stains("wax", "crack", 22, .8)
    return f


def campanaro(broken=False):
    """The bell-ringer who never comes down: a hump, long arms, bare feet like hands."""
    f = body({**BONE, "sack": "5d4a52", "sack_dark": "453640", "sack_light": "77606a", "skin": "8a8fa6", "skin_dark": "696d86", "rope": "b39a78",
              "rope_dark": "8f7859", "eye": "ff9a4a", "hair": "4a3f4c", "brass": "c48e4a", "brass_dark": "93652f", "brass_light": "f0c070"},
             {"sack": "8f2b52", "skin": "5b2140"}, broken, ("eye",), 304)
    f.legs("skin", "skin", "skin_dark", w=-.3)
    f.trunk("sack", "sack_dark", w=1.2, d=1)
    f.arms("sack", "skin", to=52, w=.7, shoulder=.6)
    f.mirror()
    f.skirt(lambda i, j, k: "sack_dark" if (i + k) % 5 == 0 else "sack", (24, 42), (0, 0, 12.4, 9), (0, 0, 11, 7.6))
    for s in "RL":
        f.ragged("thigh_" + s, 24, 8, ("sack", "sack_dark"))
        x = (3, 9) if s == "R" else (-9, -3)
        f.box("foot_" + s, "skin", x, (6, 12), (0, 3))                    # toes that hold on
    f.ball("chest", lambda i, j, k: "sack_light" if noise(i // 2, k // 2) < .25 else "sack", (3, -8, 62), (10, 8.6, 10), power=2.3)
    f.over(("hips",), lambda i, j, k: "rope_dark" if (i + j) % 3 == 0 else "rope", lambda i, j, k: 41 <= k < 44)
    # The head low and ahead, a brow like a clapper.
    f.skull("skin", jaw=6.4, rx=7.8)
    f.ball("head", "skin_dark", (0, 5.5, 82), (7, 4.4, 4))
    for s, big in ((1, 3), (-1, 2)):
        f.on_front("head", "hole", *((f.side(s, x), k) for x in range(2, 2 + big) for k in range(76, 76 + big)))
        f.on_front("head", "eye", (f.side(s, 3), 77), out=1)
    f.on_front("head", "hole", *((x, k) for x in range(-4, 3) for k in (69, 70)))
    f.on_front("head", "bone_light", (-4, 70), (-1, 70), (1, 69))
    for n in range(9):
        a = n * .7
        f.tuft("hair", (7 * math.cos(a) - .5, -3 + 6 * math.sin(a), 82), (.4 * math.cos(a), .4 * math.sin(a) - .3, -.7), 7 + n % 3, 3, curl=1)
    # A hand bell tied to his back: it says where he is.
    f.tube("spine", "brass", (45, 55), (0, -11, 5, 5), (0, -11, 3, 3), power=2)
    f.tube("spine", "brass_light", (44, 46), (0, -11, 5.6, 5.6), power=2)
    f.box("spine", "brass_dark", (-1, 1), (-12, -10), (55, 58))
    f.hurt(12, 1.8)
    return f


def velo():
    """A bridal veil with nobody in it, and the wreath that held it."""
    f = Body({"tulle": "e9e2f2", "tulle_dark": "bdb2d2", "tulle_light": "ffffff", "inside": "4a3f66", "flower": "f2b7cf", "leaf": "6f8f7c",
              "pearl": "fff3ff", "mist": "c9a8ff"}, (), ("pearl", "mist"), seed=305)
    # One cube in five left out: it is netting.
    net = (lambda i, j, k: "tulle_dark" if (i // 2 + j // 2) % 4 == 0 else "tulle_light" if noise(i // 2, j // 2, k // 7) < .3 else "tulle")
    open_ = (lambda i, j, k: noise(i, j, k, 3) > .16)

    def shell(bone, z, low, high, where=lambda *c: True):
        got = Body(f.colours)
        got.tube(bone, net, z, low, high, power=2.2)
        inner = Body(f.colours)
        inner.tube(bone, "tulle", (z[0] - 1, z[1] - (bone == "head")), (*low[:2], low[2] - 1.5, low[3] - 1.5), (*high[:2], high[2] - 1.5, high[3] - 1.5), power=2.2)
        for c, col in got.bones[bone].items():
            if c not in inner.bones[bone] and open_(*c) and where(*c):
                f.put(bone, col, c)
    shell("head", (66, 88), (0, 0, 10.4, 10), (0, 0, 5, 5))
    f.tube("head", net, (86, 90), (0, 0, 7, 7), (0, 0, 3, 3), power=2.2)
    shell("chest", (54, 68), (0, -.6, 14, 11), (0, 0, 10.6, 10.2))
    shell("spine", (43, 56), (0, -1, 15.4, 12), (0, -.6, 14, 11))
    shell("hips", (32, 45), (0, -1.6, 17, 13.6), (0, -1, 15.4, 12))
    shell("thigh_R", (17, 34), (0, -3, 19, 16), (0, -1.6, 17, 13.6), lambda i, j, k: i >= 0)
    shell("thigh_L", (17, 34), (0, -3, 19, 16), (0, -1.6, 17, 13.6), lambda i, j, k: i < 0)
    shell("shin_R", (0, 19), (0, -6, 22, 20), (0, -3, 19, 16), lambda i, j, k: i >= 0)
    shell("shin_L", (0, 19), (0, -6, 22, 20), (0, -3, 19, 16), lambda i, j, k: i < 0)
    for s in (1, -1):                                                    # two corners of it, like hands
        e = "R" if s > 0 else "L"
        for n in range(26):
            w = 5 - n * .12
            for q in range(int(w)):
                if noise(n, q, s) > .14:
                    f.put(("upper_arm_" if n < 13 else "forearm_") + e, net, (f.side(s, 12 + q // 2), q - 2, 61 - n))
    for n in range(20):                                                  # the wreath
        a = n / 20 * math.tau
        x, y = 9.4 * math.cos(a), 9.2 * math.sin(a)
        f.ball("head", "flower" if n % 3 == 0 else "leaf", (x, y, 82 + n % 2), (2.2, 2.2, 1.8) if n % 3 == 0 else (1.6, 1.6, 1.2))
        if n % 3 == 0:
            f.put("head", "pearl", (round(x * 1.24), round(y * 1.24), 82))
    for s in "RL":
        f.ragged("shin_" + s, 0, 7, ("tulle", "tulle_dark", "tulle_light"))
    return f


# ------------------------------------------------------------------ the wasteland's
SAND = {"skin": "b98863", "skin_dark": "96694a", "leather": "5b4232", "leather_dark": "412e24", "tyre": "26262a", "tyre_light": "3d3d44", "cloth": "8d7a5c",
        "cloth_dark": "6d5d45", "wrap": "b9a583", "metal": "8a8278", "metal_dark": "5f584f", "metal_light": "b5ac9e", "rust": "94532f", "rust_dark": "6d3b22", "boot": "3c3029",
        "boot_dark": "2a211c", "lens": "ffb24a", "white": "ece2cf", "oil": "2a2628", "hole": "1b1614"}


def rider(f, jacket="leather"):
    f.legs("cloth", "boot", "boot_dark", "leather", top=15, w=.2)
    f.trunk(jacket, "cloth", "leather_dark", w=.4)
    f.arms(jacket, "skin", to=42, cuff="leather_dark", w=.5, glove=None)
    f.mirror()


def helmet(f, shell, dark, lens="lens"):
    f.skull("skin", jaw=6)
    f.ball("head", shell, (0, -.4, 78), (10, 10.2, 12), power=2.7, where=lambda i, j, k: k > 70 and not (j > 4 and 73 < k < 82 and abs(i + .5) < 7.4))
    f.tube("head", dark, (70, 72), (0, -.4, 9.6, 9.6), power=2.8, where=lambda i, j, k: j < 4)
    f.on_front("head", dark, *((x, k) for x in range(-8, 8) for k in (74, 81)), out=1)
    f.on_front("head", lens, *((x, k) for x in range(-7, 7) for k in range(75, 81)), out=1)
    f.over(("head",), "wrap", lambda i, j, k: 66 <= k < 73 and j > -4)


def trainato(broken=False, bike=True):
    """One of the two on motorcycles: a belt of cartridges over the leather, somebody else's number plate behind."""
    f = body({**SAND, "paint": "b23b3b", "paint_dark": "862b2c", "sash": "8a6a34", "lamp": "ffe7a8"},
             {"leather": "c03a34", "cloth": "8f2f2a"}, broken, ("lens", "lamp"), 311)
    rider(f)
    helmet(f, "paint", "paint_dark")
    f.over(("spine", "chest"), "sash", lambda i, j, k: abs(k - 53 - (i + .5) * .9) < 2)
    if bike:
        # Under him, on the hips: he stands on its pegs. Wheels, a tank, forks, bars up to the hands' height.
        for y, r in ((23, 11.6), (-23, 11.6)):
            for j in range(int(y - r) - 1, int(y + r) + 2):
                for k in range(0, 25):
                    d = math.hypot(j + .5 - y, k + .5 - r)
                    if r - 3.4 < d < r:
                        f.box("hips", "tyre_light" if (j + k) % 5 == 0 else "tyre", (-2, 2), (j, j + 1), (k, k + 1))
                    elif d < 2 or d < r - 3 and (abs(j + .5 - y) < 1 or abs(k + .5 - r) < 1):
                        f.box("hips", "metal", (-1, 1), (j, j + 1), (k, k + 1))
        for n in range(26):                                              # forks and frame
            f.box("hips", "metal_light", (-3, 3) if n % 24 == 0 else (2, 3), (22 - n // 3, 24 - n // 3), (12 + n, 13 + n))
            f.box("hips", "metal_light", (-3, -2), (22 - n // 3, 24 - n // 3), (12 + n, 13 + n))
            f.box("hips", "metal_dark", (-1, 1), (-22 + n, -20 + n), (11 + n // 3, 14 + n // 3))
        f.box("hips", lambda i, j, k: "metal_dark" if k % 2 else "metal", (-4, 4), (-5, 7), (8, 20))
        f.ball("hips", "paint", (0, 7, 27), (4, 9, 4.6), power=2.6)
        f.box("hips", "paint_dark", (-1, 0), (0, 14), (31, 32))
        f.box("hips", "leather_dark", (-3, 3), (-18, -3), (24, 28))
        f.box("hips", "metal", (-13, 13), (13, 15), (38, 40))
        for s in (1, -1):
            f.box("hips", "tyre", (9, 13) if s > 0 else (-13, -9), (12, 16), (37, 41))
            f.box("hips", "metal_dark", (4, 9) if s > 0 else (-9, -4), (-2, 1), (7, 9))
        f.ball("hips", "metal", (0, 18, 33), (4, 3, 4))
        f.ball("hips", "lamp", (0, 20, 33), (3, 2, 3))
        f.box("hips", "rust", (4, 7), (-24, 4), (9, 12))                 # the exhaust
        f.box("hips", "metal_dark", (-8, 8), (-27, -25), (19, 30))       # a plate of somebody's car, and a tail lamp on it
        f.box("hips", "white", (-6, 6), (-28, -27), (21, 25))
        for x in (-5, -3, 0, 2, 4):
            f.box("hips", "hole", (x, x + 1), (-29, -28), (22, 24))
        f.box("hips", "paint", (-3, 3), (-28, -27), (26, 29))
    f.stains("leather", "leather_dark", 16, 2)
    f.hurt(10, 1.8)
    return f


def cog(f, bone, x, y, z, r, colour, dark, across="x", teeth=8):
    """A gear, flat across that axis, with a hole for its shaft."""
    n = int(r) + 3
    for a in range(-n, n + 1):
        for b in range(-n, n + 1):
            d, o = math.hypot(a, b), math.atan2(b, a)
            if d < 1.2 or d > r + 1.6 or d > r - .2 and math.cos(o * teeth) < .1:
                continue
            c = dark if d < r - 1.6 and d > 2.4 and math.cos(o * 4) < .2 else colour
            at_ = {"x": (x, y + a, z + b), "y": (x + a, y, z + b)}[across]
            f.put(bone, c, at_)


def casellante():
    """A toll booth that has been given an engine: four pistons for legs, a boiler on its back and a flue that smokes.
    The arms are its hind legs."""
    f = Body({**SAND, "iron": "4b4644", "iron_dark": "34302f", "iron_light": "6a625c", "brass": "c4934a", "brass_dark": "8d6430", "brass_light": "f0cc7c", "copper": "b4623a",
              "copper_dark": "7e3f26", "copper_light": "dc9062", "green": "5c8f7c", "wood": "6b4630", "wood_dark": "4c3122", "red": "b23b3b", "red_dark": "862b2c",
              "glass": "6f8f93", "glass_dark": "4d666b", "off": "2b2523", "paper": "efe7d2", "tray": "d2a45c", "fire": "ff8a35", "fire_light": "ffd070", "dial": "f4ead0"},
             (), ("fire", "fire_light"), seed=312)
    rod = (lambda i, j, k: "brass_light" if k % 9 == 0 else "brass_dark" if noise(i // 2, j // 2, k // 3) < .2 else "brass")
    sleeve = (lambda i, j, k: "iron_light" if k % 8 == 0 else "iron_dark" if noise(i, j, k // 2) < .2 else "iron")
    def leg(upper, lower, foot, x, y, top, knee):
        s = 1 if x > 0 else -1
        f.box(upper, sleeve, (x - 3, x + 4), (y - 3, y + 3), (knee, top))                       # the cylinder
        f.box(upper, "brass", (x - 4, x + 5), (y - 4, y + 4), (knee, knee + 2))
        f.box(lower, rod, (x - 1, x + 2), (y - 1, y + 1), (5, knee + 3))                        # the rod that comes out of it
        f.box(lower, sleeve, (x - 2, x + 3), (y - 2, y + 2), (5, 13))
        cog(f, upper, x + (4 if s > 0 else -4), y, knee + 3, 4.4, "brass", "brass_dark")
        f.box(foot, "iron_dark", (x - 4, x + 5), (y - 5, y + 6), (0, 3))
        f.box(foot, "brass", (x - 2, x + 3), (y - 2, y + 3), (3, 6))
    leg("thigh_R", "shin_R", "foot_R", 9, 7, 38, 20)
    leg("thigh_L", "shin_L", "foot_L", -10, 7, 38, 20)
    leg("upper_arm_R", "forearm_R", "hand_R", 14, -10, 60, 40)
    leg("upper_arm_L", "forearm_L", "hand_L", -15, -10, 60, 40)
    # The booth: riveted plate, brass at every edge, planks below the counter.
    edge = (lambda i, j: abs(i + .5) > 11 and abs(j + .5) > 11)
    plate = (lambda i, j, k: "brass" if edge(i, j) else "brass_light" if (i * 3 + j * 5) % 12 == 0 and k % 5 == 0 else "iron_dark" if noise(i // 3, j // 3, k // 3) < .22 else "iron")
    planks = (lambda i, j, k: "brass" if edge(i, j) else "wood_dark" if (i + j) % 5 == 0 or noise(i // 2, j // 2, k // 5) < .2 else "wood")
    f.box("hips", plate, (-13, 13), (-13, 13), (38, 42))
    f.box("hips", "brass", (-14, 14), (-14, 14), (42, 44))
    f.box("spine", planks, (-13, 13), (-13, 13), (44, 54))
    f.box("spine", "brass", (-14, 14), (-14, 14), (54, 55))
    wall = (lambda i, j, k: "brass" if edge(i, j) or k > 73 or k < 57 else "brass_dark" if (i + j) % 9 == 0 else "glass_dark" if noise(i // 4, j // 4, k // 5) < .25 else "glass")
    f.box("chest", wall, (-13, 13), (-13, -11), (55, 76))
    for s in (1, -1):
        f.box("chest", wall, (11, 13) if s > 0 else (-13, -11), (-13, 13), (55, 76))
    f.box("chest", "brass", (-13, 13), (11, 13), (74, 76))
    f.box("chest", "off", (-11, 11), (-11, -10), (55, 74))
    f.box("chest", "off", (-11, 11), (-10, 9), (55, 56))
    f.box("neck", lambda i, j, k: "brass_dark" if k % 3 == 0 else "brass_light" if k % 3 == 1 else "brass", (-11, 11), (11, 13), (56, 74))
    f.box("spine", "tray", (-6, 6), (13, 18), (50, 52))                  # where one pays
    f.box("spine", "off", (-4, 4), (14, 17), (51, 52))
    # Under the window: a gauge one side, two gears the other.
    for a in range(-4, 5):
        for b in range(-4, 5):
            d = math.hypot(a, b)
            if d < 4.5:
                f.put("spine", "brass" if d > 3.3 else "dial", (-9 + a, 13, 49 + b))
    for n in range(4):
        f.put("spine", "red", (-9 + n // 2, 14, 49 + n))
    cog(f, "spine", 9, 13, 50, 3, "copper", "copper_dark", "y", 6)
    cog(f, "hips", 4, 14, 41, 3, "brass_light", "brass_dark", "y", 6)
    for s in (13, -14):                                                  # and a great one on each side
        cog(f, "spine", s, 3, 49, 7, "brass", "copper_dark", "x", 10)
    # Pipes up the corners.
    for s in (1, -1):
        x = (14, 16) if s > 0 else (-16, -14)
        f.box("chest", lambda i, j, k: "brass_light" if k % 10 == 0 else "copper_dark" if k % 10 == 1 else "copper", x, (8, 10), (46, 80))
        f.box("chest", "copper", (12, 16) if s > 0 else (-16, -12), (8, 10), (44, 46))
        f.box("chest", "green", x, (7, 11), (60, 62))
    # The roof, stepped, and the sign.
    f.box("chest", lambda i, j, k: "copper_light" if (i + j) % 7 == 0 else "copper", (-16, 16), (-16, 16), (76, 78))
    f.box("chest", lambda i, j, k: "green" if noise(i // 3, j // 3) < .25 else "copper", (-12, 12), (-12, 12), (78, 80))
    f.box("chest", "brass", (-14, 14), (15, 17), (75, 83))
    f.box("chest", "iron_dark", (-13, 13), (17, 18), (76, 82))
    for x in range(-12, 12):                                             # PEDAGGIO, near enough
        if x % 4 != 3:
            f.box("chest", "brass_light", (x, x + 1), (18, 19), (77 + (x * 7) % 2, 81))
    # The boiler on its back, its fire, and the flue.
    for k in range(44, 74):
        for i in range(-9, 9):
            for j in range(-28, -12):
                d = math.hypot(i + .5, j + 20.5)
                if d < 7.6 - max(0, k - 70):
                    f.put("chest", "brass" if k in (47, 48, 58, 59, 68, 69) else "brass_light" if k in (46, 60) and (i + j) % 3 == 0 else "copper_dark" if noise(i // 2, k // 4, j // 3) < .2 else "copper", (i, j, k))
    f.box("chest", "iron_dark", (-4, 4), (-30, -26), (49, 56))
    f.box("chest", lambda i, j, k: "fire_light" if (i + k) % 3 == 0 else "fire", (-3, 3), (-31, -29), (50, 55))
    for k in range(50, 55, 2):
        f.box("chest", "iron_dark", (-3, 3), (-32, -31), (k, k + 1))
    f.tube("chest", lambda i, j, k: "brass" if k % 11 < 2 else "iron_dark" if noise(i, j, k // 3) < .3 else "iron", (73, 100), (0, -20, 3.2, 3.2), (0, -20, 3, 3))
    f.tube("chest", "brass", (98, 102), (0, -20, 4.4, 4.4), (0, -20, 5.4, 5.4))
    # The signal: a lantern of brass in the middle of the roof.
    f.box("chest", "brass_dark", (-5, 5), (-5, 5), (80, 83))
    for x, y in ((-5, -5), (4, -5), (-5, 4), (4, 4)):
        f.box("chest", "brass", (x, x + 1), (y, y + 1), (83, 102))
    f.box("chest", "off", (-3, 3), (-3, 3), (83, 94))
    f.box("chest", "brass", (-5, 5), (-5, 5), (102, 104))
    f.box("chest", "brass_light", (-2, 2), (-2, 2), (104, 106))
    f.box("spine", "paper", (-13, -10), (14, 15), (28, 44))              # the receipt that does not end
    for k in range(30, 44, 2):
        f.put("spine", "off", (-12 + k % 2, 15, k))
    f.stains("iron", "rust", 16, 1.8)
    f.stains("copper", "green", 10, 1.8)
    return f


def esattore(broken=False):
    """The man in it: from the belt up, a cap, goggles, an arm of brass, and black oil where he has grown into the counter."""
    f = body({**SAND, "shirt": "b9c4c0", "shirt_dark": "93a09c", "cap": "35506a", "cap_dark": "263b50", "tie": "862b2c", "eye": "f2ead2", "oilglow": "8a5cff", "brass": "c4934a", "brass_dark": "8d6430", "brass_light": "f0cc7c", "glow": "ffb24a", "vest": "5b3a2a", "vest_dark": "432a1e"},
             {"shirt": "3a2a4a", "skin": "2a2628"}, broken, ("oilglow", "glow"), 313)
    f.trunk("shirt", "oil", w=.2)
    f.arms("shirt", "skin", to=36, cuff="shirt_dark", w=.2)
    f.mirror()
    f.skull("skin", jaw=6.2)
    f.eyes(iris="hole", white="eye", lash="hole", brow="cap_dark", pupil=None, glint=None, sad=1.4)
    f.nose("skin_dark", big=1)
    f.on_front("head", "oil", *((x, k) for x in range(-3, 3) for k in (69, 70)))
    for s in (1, -1):                                                    # goggles, lit from behind
        f.on_front("head", "brass", *((f.side(s, x), k) for x in range(1, 8) for k in range(74, 81)), out=1)
        f.on_front("head", "glow", *((f.side(s, x), k) for x in range(2, 7) for k in range(75, 80)), out=1)
    f.tube("head", "vest_dark", (76, 79), (0, 0, 9.6, 9.2), power=4)
    f.over(("chest", "spine"), lambda i, j, k: "brass_light" if abs(i + .5) < 3 and k % 5 == 0 else "vest_dark" if (i + k) % 7 == 0 else "vest", lambda i, j, k: 40 <= k < 63 and abs(i + .5) > 1.6)
    f.over(("upper_arm_R", "forearm_R", "hand_R"), lambda i, j, k: "brass_light" if k % 6 == 0 else "brass_dark" if k % 6 == 1 else "brass", lambda i, j, k: k < 58)
    f.tube("head", "cap", (82, 88), (0, -.6, 10, 10), (0, -.6, 10.6, 10.6), power=3)
    f.box("head", "cap_dark", (-7, 7), (8, 13), (82, 84))
    f.on_front("chest", "tie", *((x, k) for x in (-1, 0) for k in range(48, 65)), out=1)
    f.stains("shirt", "oil", 16, 2.2)
    f.stains("oil", "oilglow", 9, 1.3)
    f.hurt(9, 1.8)
    return f


def sedile(kind=0):
    """A seat of the coach, and whoever has been sitting in it since: the row's head, a passenger, or its tail."""
    suits = (("7a2f3a", "5b222c"), ("3d4f63", "2c3a4a"), ("6d6a3f", "4f4d2d"))[kind]
    f = Body({**SAND, "suit": suits[0], "suit_dark": suits[1], "seat": "a34a3a", "seat_dark": "7a3529", "seat_light": "c46a52", "shirt": "d8d0c4",
              "hair": ("2a211c", "8a857e", "6a3a22")[kind], "eye": "efe6ff", "glow": "8a5cff", "red": "ff4a3a", "button": "ffd24a"}, (),
             ("glow", "red", "button") if kind == 2 else ("glow",), seed=314 + kind)
    # Seated, but the bones are a standing man's: thighs drawn ahead of the hip's joint, shins down before them.
    f.trunk("suit", "suit", w=.4)
    f.arms("suit", "skin", to=36, cuff="shirt", w=.2)
    f.mirror()
    f.box("hips", "suit_dark", (-10, 10), (-6, 16), (32, 41))
    for s in (1, -1):
        x = (2, 9) if s > 0 else (-9, -2)
        f.box("thigh_R" if s > 0 else "thigh_L", "suit", x, (12, 18), (14, 38))
        f.box("shin_R" if s > 0 else "shin_L", "suit_dark", x, (12, 18), (6, 18))
        f.box("foot_R" if s > 0 else "foot_L", "boot", x, (12, 22), (3, 7))
        # The seat's own feet: short rails it goes along on.
        for y in (-12, 2):
            f.box("shin_R" if s > 0 else "shin_L", "metal_dark", (10, 12) if s > 0 else (-12, -10), (y, y + 3), (0, 26))
    f.box("hips", lambda i, j, k: "seat_dark" if i % 5 == 0 else "seat", (-13, 13), (-13, 13), (25, 32))
    f.box("hips", "metal_dark", (-13, 13), (-13, 13), (23, 25))
    f.box("spine", lambda i, j, k: "seat_dark" if i % 5 == 0 else "seat", (-13, 13), (-13, -7), (32, 74))
    f.box("spine", "seat_light", (-9, 9), (-13, -6), (74, 84))
    f.dye(("chest", "spine"), "shirt", lambda i, j, k: j > 4 and abs(i + .5) < 1 + (k - 46) * .22, ("suit",))
    f.over(("chest", "spine"), "tyre", lambda i, j, k: abs(k - 54 - (i + .5) * 1.1) < 1.6 and j > 0)      # the belt
    f.skull("skin_dark", jaw=6)
    f.hair("hair")
    f.eyes(iris="hole", white="eye", lash="hole", brow="hair", pupil=None, glint=None, sad=1)
    f.on_front("head", "hole", *((x, k) for x in range(-4, 4) for k in range(68, 72)))
    f.on_front("head", "white", *((x, 71) for x in range(-4, 4, 2)))
    if kind == 0:                                                        # the head bites: a grille for a jaw
        f.box("head", "metal", (-9, 9), (8, 13), (64, 68))
        for x in range(-9, 9, 3):
            f.box("head", "metal_light", (x, x + 2), (11, 13), (68, 72))
        f.box("head", "rust", (-9, 9), (6, 9), (62, 66))
    if kind == 2:                                                        # the stop button, on a pole
        f.box("spine", "metal_light", (13, 15), (-12, -10), (25, 88))
        f.box("spine", "button", (11, 17), (-14, -8), (66, 74))
        f.box("spine", "red", (12, 16), (-15, -14), (68, 72))
        f.box("spine", "red", (12, 16), (-8, -7), (68, 72))
    f.stains("suit", "oil", 14, 2)
    f.stains("oil", "glow", 5, 1.2)
    f.stains("seat", "oil", 14, 2.4)
    return f


def vedetta(broken=False):
    """The lookout: thin, sunburnt, a long rifle and a mirror on the brow."""
    f = body({**SAND, "poncho": "4f7a78", "poncho_dark": "3a5c5c", "poncho_light": "c9a45c", "mirror": "e6f4ff", "wood": "6d4a30"},
             {"poncho": "a33a30", "cloth": "8f2f2a"}, broken, ("mirror",), 317)
    f.legs("cloth", "wrap", "boot_dark", "leather", top=16, w=-.4)
    f.trunk("cloth", "cloth", "leather_dark", w=-.8, d=-.4)
    f.arms("skin", "skin", to=62, w=-.2)
    f.mirror()
    pon = (lambda i, j, k: "poncho_light" if k % 9 in (0, 1) else "poncho_dark" if (i + k) % 7 == 0 else "poncho")
    f.tube("chest", pon, (54, 68), (0, 0, 13, 9), (0, 0, 6, 5.6), power=2.4)
    f.tube("spine", pon, (43, 55), (0, 0, 13.4, 10), (0, 0, 13, 9), power=2.4)
    f.ragged("spine", 43, 7, ("poncho", "poncho_dark", "poncho_light"))
    f.skull("skin", jaw=5.4, rx=7.8)
    f.eyes(iris="hole", white="white", lash="hole", brow="hole", pupil=None, glint=None, sad=-1)
    f.nose("skin_dark", big=2)
    f.over(("head",), "wrap", lambda i, j, k: 66 <= k < 72)
    f.tube("head", "wrap", (81, 86), (0, 0, 9.4, 9.4), (0, 0, 8.6, 8.6), power=3)
    f.box("head", "metal", (-4, 4), (9, 11), (81, 89))
    f.box("head", "mirror", (-3, 3), (11, 12), (82, 88))
    f.hurt(10, 1.8)
    return f


def fucile():
    """His rifle: a gutter, a telescope, a chair's leg."""
    f = Body({**SAND, "wood": "6d4a30", "wood_dark": "4f3522", "glass": "9fe0e8"}, (), ("glass",), seed=318)
    f.box("a", lambda i, j, k: "wood_dark" if k % 5 == 0 else "wood", (-1, 2), (-3, 1), (-14, 10))
    f.box("a", "metal", (-1, 1), (0, 2), (4, 62))
    f.box("a", "rust", (-1, 1), (-1, 0), (10, 40))
    f.box("a", "metal_dark", (-2, 2), (3, 6), (2, 18))
    f.box("a", "glass", (-1, 1), (4, 6), (18, 19))
    f.box("a", "metal_light", (-2, 2), (-1, 3), (60, 64))
    f.bones = {b: {(i, -k - 1, j): v for (i, j, k), v in cells.items()} for b, cells in f.bones.items()}
    return f


def tamburino(broken=False):
    """The drummer: bare-chested, a hussar's jacket worn as a cape, a crest of forks."""
    f = body({**SAND, "red": "b23b3b", "red_dark": "862b2c", "gold": "e0b25a", "hair": "20181a", "paint": "e8e0cc"},
             {"skin": "a33a30", "cloth": "8f2f2a"}, broken, (), 319)
    f.legs("cloth", "boot", "boot_dark", "leather", top=15, w=.2)
    f.trunk("skin", "cloth", "leather_dark", w=.6)
    f.arms("skin", "skin", to=62, w=.6)
    f.mirror()
    f.on_front("chest", "paint", *((f.side(s, x), 62 - x) for s in (1, -1) for x in range(0, 8)))
    f.on_front("spine", "paint", *((f.side(s, x), 52 - x // 2) for s in (1, -1) for x in range(0, 7)))
    f.tube("chest", lambda i, j, k: "red_dark" if i % 5 == 0 else "red", (54, 67), (0, -2, 12.6, 8.6), (0, -1, 9, 6.6), where=lambda i, j, k: j < -2)
    f.tube("spine", lambda i, j, k: "red_dark" if i % 5 == 0 else "red", (34, 55), (0, -4, 13.6, 8), (0, -2, 12.6, 8.6), where=lambda i, j, k: j < -5)
    for s in "RL":
        f.over(("upper_arm_" + s,), "gold", lambda i, j, k: k > 60, up=True)
        f.over(("forearm_" + s,), "leather", lambda i, j, k: 34 <= k < 40)
        x = 13 if s == "R" else -14
        f.box("hand_" + s, "white", (x, x + 1), (3, 26), (26, 27))       # the sticks: two bones of something
        f.ball("hand_" + s, "white", (x + .5, 26, 26.5), (1.6, 1.8, 1.6))
    f.skull("skin", jaw=6.2)
    f.eyes(iris="hole", white="white", lash="hole", brow="hair", pupil=None, glint=None, sad=-1.6)
    f.nose("skin_dark", big=1)
    f.teeth("hole", "white", k=69, wide=4, high=2, uneven=True)
    for n in range(9):
        y = 7 - n * 1.8
        f.box("head", "metal_light", (-1, 0), (round(y), round(y) + 1), (85, 95 - abs(n - 4)))
    f.tube("head", "hair", (84, 88), (0, -1, 3, 8), power=2.4)
    f.hurt(10, 1.8)
    return f


def spurgo(broken=False):
    """The passenger who drank the wrong thing: a dinner jacket that no longer meets over a belly full of oil."""
    f = body({**SAND, "suit": "3b3a44", "suit_dark": "2a2931", "shirt": "cfc4ae", "shirt_dark": "a89c84", "belly": "2f2834", "belly_light": "4a3f55", "sheen": "7a5cff",
              "grey": "a59a86", "grey_dark": "7f7565", "eye": "efe6d6"}, {"shirt": "2f2834", "grey": "2a2628"}, broken, ("sheen",), 320)
    f.legs("suit", "suit_dark", "hole", w=1.6)
    f.trunk("suit", "suit", w=4, d=3, belly=7)
    f.arms("suit", "grey", to=36, cuff="shirt", w=1.2, shoulder=.6)
    f.mirror()
    f.ball("spine", "shirt", (0, 7, 49), (13.6, 14, 13.4), power=2.3, where=lambda i, j, k: j > 2)
    f.ball("spine", lambda i, j, k: "belly_light" if noise(i // 2, k // 2) < .3 else "belly", (0, 8.4, 46), (9.6, 14.4, 9), power=2.2, where=lambda i, j, k: j > 6)
    for k in (54, 58, 62):
        f.on_front("spine" if k < 55 else "chest", "hole", (0, k), out=1)
    f.skull("grey", jaw=8, rx=9)
    f.ball("head", "grey", (0, 3, 69), (9.6, 7.6, 5))
    f.eyes(iris="hole", white="eye", lash="grey_dark", brow="grey_dark", pupil=None, glint=None, sad=1.6)
    f.nose("grey_dark", big=1)
    f.on_front("head", "oil", *((x, k) for x in range(-3, 3) for k in (69, 70, 71)), out=1)
    f.on_front("head", "oil", *((x, k) for x in (-3, 0, 2) for k in range(62, 69)), out=1)
    f.hair("suit_dark", low=74, brow=84, where=lambda i, j, k: abs(i + .5) > 5)
    f.stains("belly", "sheen", 9, 1.4)
    f.stains("suit", "oil", 20, 2.4)
    f.stains("shirt", "oil", 18, 2.4)
    f.hurt(10, 2)
    return f


# ------------------------------------------------------------------ things
def thing(colours, make, glow=(), seed=330):
    def made():
        f = Body({**SAND, **BONE, **SOUL, **colours}, (), glow, seed=seed)
        make(f)
        return f
    made.__name__ = make.__name__
    return made


COFFIN = {"wood": "6b4a44", "wood_dark": "4c3331", "wood_light": "876058", "brass": "c4a05a", "lining": "6d2340", "lining_dark": "4c1830"}


def half_of(j, long=52):
    """A coffin's half width along it, widest at the shoulders."""
    return 13 + (j + long) * .11 if j < 20 else 20.9 - (j - 20) * .26


def bara(f):
    """Lying along y, the shoulders ahead; the lid is another thing."""
    for j in range(-52, 52):
        w = half_of(j)
        for i in range(-21, 21):
            if abs(i + .5) < w:
                edge = abs(i + .5) > w - 2 or j < -50 or j > 49
                for k in range(0, 18) if edge else range(0, 3):
                    f.put("a", "wood_dark" if k in (0, 1) or (j % 17 == 0 and edge) else ("wood_light" if noise(i // 2, j // 7, k // 2) < .2 else "wood") if edge else
                          "lining_dark" if (i + j) % 6 == 0 else "lining", (i, j, k))
    for j in (-34, 0, 32):
        w = round(half_of(j))
        for s in (1, -1):
            f.box("a", "brass", (w, w + 2) if s > 0 else (-w - 2, -w), (j - 5, j + 5), (8, 10))
    f.ball("a", "lining", (0, 40, 4), (10, 6, 3))


def coperchio(f):
    """Its origin on the hinge, at the left edge; drawn shut."""
    for j in range(-52, 52):
        w = half_of(j) + 1
        for i in range(-22, 22):
            if abs(i + .5) < w:
                for k in range(0, 3 + (abs(i + .5) < w - 5)):
                    f.put("a", "wood_dark" if abs(i + .5) > w - 1.4 or j % 17 == 0 else "wood_light" if noise(i // 2, j // 8) < .2 else "wood", (i + 21, j, k))
    f.box("a", "brass", (20, 22), (-24, 34), (4, 6))
    f.box("a", "brass", (10, 32), (12, 15), (4, 6))


def fune(f):
    f.box("a", lambda i, j, k: "rope_dark" if (i + j + k) % 3 == 0 else "rope", (-1, 1), (-13, 13), (-1, 1))


def velo_teso(f):
    """A length of the mourners' handkerchief: gathered cloth, a black hem."""
    for j in range(-13, 13):
        for k in range(-5, 4):
            f.put("a", "hem" if k == -5 else "linen_dark" if (j + k) % 6 == 0 else "linen", (round(.8 * math.sin(j * .5)), j, k))


def velo_sposa(f):
    """The bride's veil, as it is carried: a comb of little flowers, and the tulle that falls from it and gathers at the hem."""
    f.box("a", "comb", (-7, 7), (9, 11), (-2, 1))
    for i in range(-7, 7, 3):
        f.box("a", "flower", (i, i + 2), (10, 13), (-3, 0))
        f.put("a", "heart", (i, 13, -1))
    for j in range(-22, 9):
        wide = 6 + (9 - j) // 5
        for i in range(-wide, wide):
            z = round(1.3 * math.sin(i * .9 + j * .12) * (1 + (9 - j) / 24))
            if j == -22 and i % 2:
                continue
            f.put("a", "hem" if j < -20 else "tulle_dark" if z < 0 else "tulle", (i, j, z))


def catena(f):
    for j in range(-6, 6):
        for i in range(-3, 3):
            if 1.4 < math.hypot((i + .5) / 1.0, (j + .5) / 2.1) < 3:
                f.put("a", "metal_light" if j % 3 == 0 else "metal", (i, j, 0))
                f.put("a", "metal", (0 if i < 0 else 0, j + 0, i)) if False else None
    f.box("a", "metal_dark", (-1, 1), (5, 10), (-2, 3))


def giratubi(f):
    """A pipe wrench: a red shaft, a jaw that is fixed and one that slides."""
    f.box("a", lambda i, j, k: "red_dark" if k % 6 == 0 else "red", (-1, 2), (-2, 2), (-10, 24))
    f.box("a", "metal_dark", (-2, 3), (-3, 3), (-13, -10))
    f.box("a", "metal_light", (-1, 2), (-2, 3), (24, 38))
    f.box("a", lambda i, j, k: "metal_dark" if (j + k) % 2 else "metal_light", (-1, 2), (-9, -1), (34, 38))
    f.box("a", "metal", (-2, 3), (-4, 4), (22, 26))
    f.box("a", lambda i, j, k: "metal_dark" if (j + k) % 2 else "metal", (-1, 2), (-9, -3), (26, 30))
    f.box("a", "brass", (-2, 3), (-6, -4), (22, 25))
    f.bones = {b: {(i, -k - 1, j): v for (i, j, k), v in cells.items()} for b, cells in f.bones.items()}


def piede(f):
    """A crowbar, a claw at the end."""
    f.box("a", lambda i, j, k: "rust" if noise(k // 3, i) < .3 else "metal_dark", (-1, 1), (-1, 1), (-12, 36))
    f.box("a", "wrap", (-2, 2), (-2, 2), (-6, 4))
    for n in range(7):
        f.box("a", "metal", (-1, 1), (-1 - n, 1 - n), (36 + min(n, 3), 38 + min(n, 3)))
    f.box("a", "metal_light", (-2, 2), (-9, -7), (37, 42))
    f.bones = {b: {(i, -k - 1, j): v for (i, j, k), v in cells.items()} for b, cells in f.bones.items()}


def lanciafiamme(f):
    """A flamethrower of scrap: a drum of fuel under a length of pipe, a trigger, and at the end a little flame that never goes out."""
    f.box("a", lambda i, j, k: "metal_dark" if k % 9 == 0 else "metal", (-2, 2), (-1, 3), (-10, 36))
    for k in range(-8, 20):
        for i in range(-6, 6):
            for j in range(-14, -2):
                d = math.hypot(i + .5, j + 8)
                if d < 6 and (d > 4.4 or k in (-8, 19)):
                    f.put("a", "metal_light" if k in (-8, 19) else "brass" if k in (-3, 14) else "red_dark" if (i + j) % 5 == 0 else "red", (i, j, k))
    for k in range(20, 32):
        f.box("a", "brass", (-1, 1), (-7 + (k - 20) // 2, -5 + (k - 20) // 2), (k, k + 1))
    f.box("a", "metal_dark", (-4, 4), (-3, 5), (34, 42))
    f.box("a", "metal_light", (-3, 3), (-2, 4), (42, 44))
    f.box("a", "flame", (-1, 1), (5, 8), (39, 42))
    f.box("a", "wrap", (-2, 3), (-5, 4), (-16, -9))
    f.bones = {b: {(i, -k - 1, j): v for (i, j, k), v in cells.items()} for b, cells in f.bones.items()}


def catena_arma(f):
    """Two turns of chain round a fist, and the link the rest hangs from (catene.luau)."""
    for n in range(9):
        a = n / 9 * 2 * math.pi
        for x in (-2.2, 1.6):
            f.ball("a", "metal" if n % 2 else "metal_dark", (x, 3.4 * math.cos(a), 3.4 * math.sin(a)), (1.7, 1.6, 1.6))
    f.box("a", "metal_light", (-1, 1), (-7, -3), (-1, 2))


def lucchetto(f):
    """The padlock at the end of a chain."""
    f.box("a", "brass", (-4, 4), (-3, 3), (-9, -1))
    f.box("a", "metal_dark", (-1, 1), (3, 4), (-6, -3))
    for x in (-3, 2):
        f.box("a", "metal_light", (x, x + 1), (-1, 1), (-1, 3))
    f.box("a", "metal_light", (-3, 3), (-1, 1), (3, 4))


def sbarra(f):
    """The toll's bar: from its hinge ahead."""
    f.box("a", lambda i, j, k: "red" if j // 12 % 2 else "white", (-2, 2), (0, 150), (-2, 2))
    f.box("a", lambda i, j, k: "brass" if j % 4 else "metal_dark", (-4, 4), (-14, 4), (-4, 4))
    cog(f, "a", 4, -4, 0, 6, "brass", "metal_dark")
    cog(f, "a", -5, -4, 0, 6, "brass", "metal_dark")
    for y in (30, 70, 110):
        f.box("a", "brass", (-3, 3), (y, y + 3), (-3, 3))
    f.box("a", "lamp", (-1, 1), (148, 151), (-3, 3))


def antenna(f):
    """Three metres of lattice mast; the next stands on it."""
    for s, t in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
        f.box("a", lambda i, j, k: "rust" if noise(k // 5, i) < .3 else "metal", (5 if s > 0 else -7, 7 if s > 0 else -5), (5 if t > 0 else -7, 7 if t > 0 else -5), (0, 150))
    for k in range(0, 150):
        u = k % 24 - 12
        x = u if k // 24 % 2 else -u
        q = round(x * .5)
        for y in (6, -7):
            f.put("a", "metal_dark", (q, y, k), (q - 1, y, k))
            f.put("a", "metal_dark", (y, q, k), (y, q - 1, k))


def coffa(f):
    """The crow's nest on the mast."""
    f.box("a", lambda i, j, k: "wood_dark" if i % 6 == 0 else "wood", (-22, 22), (-22, 22), (0, 3))
    for k in (14, 24):
        for a, b in (((-22, 22), (20, 22)), ((-22, 22), (-22, -20)), ((20, 22), (-22, 22)), ((-22, -20), (-22, 22))):
            f.box("a", "rust", a, b, (k, k + 2))
    for x in (-22, 20):
        for y in (-22, 20):
            f.box("a", "metal", (x, x + 2), (y, y + 2), (0, 26))
    f.box("a", "cloth", (-18, 18), (22, 23), (4, 22))


def rimorchio(f):
    """What the mast stands on."""
    f.box("a", lambda i, j, k: "wood_dark" if j % 7 == 0 else "wood", (-30, 30), (-46, 46), (20, 25))
    f.box("a", "metal_dark", (-28, 28), (-44, 44), (16, 20))
    for y in (-26, 26):
        for x in (-34, 30):
            for j in range(-14, 14):
                for k in range(0, 28):
                    d = math.hypot(j + .5, k - 13.5)
                    if d < 14:
                        f.box("a", "metal" if d < 5 else "tyre_light" if d < 9 else "tyre", (x, x + 5), (y + j, y + j + 1), (k, k + 1))
    f.box("a", "metal", (-3, 3), (46, 74), (17, 20))


def argano(f):
    """What holds one of the mast's cables down: a winch on a stake."""
    f.box("a", "wood", (-3, 3), (-3, 3), (0, 30))
    for i in range(-9, 9):
        for j in range(-7, 7):
            for k in range(18, 34):
                d = math.hypot(j + .5, k - 26)
                if d < (7 if abs(i + .5) > 7 else 4.6):
                    f.put("hips", "red" if abs(i + .5) > 7 else "metal_light" if i % 3 == 0 else "metal", (i, j, k))


def carro(f):
    """A saloon with nothing in it, pushed; the drums stand on its roof."""
    paint = (lambda i, j, k: "rust" if noise(i // 3, j // 3, k // 3) < .3 else "cream_dark" if noise(i // 4, j // 4, 3) < .2 else "cream")
    f.box("a", paint, (-38, 38), (-88, 88), (16, 38))
    f.cut("a", lambda i, j, k: abs(i + .5) < 34 and abs(j + .5) < 40 and k > 22)
    for x in (-36, 33):
        for y in (-44, -2, 40):
            f.box("a", "cream", (x, x + 3), (y, y + 4), (38, 62))
    f.box("a", paint, (-37, 37), (-46, 46), (62, 66))
    f.box("a", "tyre", (-30, 30), (87, 90), (20, 26))
    for x in (-32, 24):
        f.box("a", "lamp", (x, x + 8), (88, 90), (28, 34))
    for y in (-56, 56):
        for x in (-41, 34):
            for j in range(-15, 15):
                for k in range(0, 30):
                    d = math.hypot(j + .5, k - 14.5)
                    if d < 15:
                        f.box("a", "metal_light" if d < 7 else "tyre", (x, x + 7), (y + j, y + j + 1), (k, k + 1))


def tamburi(f):
    """The kit, round whoever sits at the middle: three drums and a hub cap for a cymbal."""
    for x, y, r, z, high in ((0, 24, 13, 0, 24), (-22, 12, 9, 10, 26), (22, 12, 9, 10, 26)):
        f.tube("a", lambda i, j, k: "red_dark" if (i + j) % 5 == 0 else "red", (z, high), (x, y, r, r), power=2)
        f.tube("a", "white", (high, high + 1), (x, y, r - 1, r - 1), power=2)
        f.tube("a", "metal_light", (high - 2, high), (x, y, r + .8, r + .8), power=2)
    f.box("a", "metal", (33, 35), (4, 6), (0, 44))
    f.tube("a", "metal_light", (44, 46), (34, 5, 10, 10), (34, 5, 5, 5), power=2)
    f.box("a", "metal", (-35, -33), (4, 6), (0, 40))
    f.tube("a", "metal", (40, 42), (-34, 5, 8, 8), power=2)


def pozza(f):
    """Oil on the ground, a metre and more across."""
    for i in range(-34, 34):
        for j in range(-34, 34):
            a = math.atan2(j, i)
            r = 27 + 4 * math.sin(a * 3 + 1) + 3 * math.sin(a * 5)
            d = math.hypot(i + .5, j + .5)
            if d < r:
                f.put("a", "sheen" if noise(i // 3, j // 2, 5) < .05 else "oil_light" if noise(i // 5, j // 3) < .18 else "oil", (i, j, 0))


def campana(f):
    for k in range(0, 34):
        r = 15 - k * .16 if k < 6 else 13 - (k - 6) * .17 if k < 26 else 9.6 - (k - 26) * 1
        f.tube("a", lambda i, j, k: "brass_light" if k in (0, 1, 7) else "brass_dark" if noise(i // 2, j // 2, k // 3) < .2 else "brass", (k, k + 1), (0, 0, r, r), power=2)
    f.cut("a", lambda i, j, k: k < 24 and math.hypot(i + .5, j + .5) < 12 - k * .17)
    f.box("a", "metal_dark", (-1, 1), (-1, 1), (-3, 24))
    f.ball("a", "metal_dark", (0, 0, -2), (3, 3, 3))


def cera(f):
    """Wax on the ground, still soft."""
    for i in range(-30, 30):
        for j in range(-30, 30):
            a = math.atan2(j, i)
            r = 24 + 2 * math.sin(a * 2 + 1) + 1.2 * math.sin(a * 3)
            d = math.hypot(i + .5, j + .5)
            if d < r:
                f.box("a", "wax_light" if d < r * .5 and noise(i // 3, j // 3) < .4 else "wax_dark" if d > r - 2 else "wax", (i, i + 1), (j, j + 1), (0, 2 if d < r - 4 else 1))


def goccia(f):
    f.ball("a", lambda i, j, k: "wax_light" if noise(i, j, k) < .3 else "wax", (0, 0, 0), (5, 8, 5), power=2.2)


def catena_sposa(f):
    """A link of the chains that are no metal of this world, and half of the next, across it."""
    for j in range(-8, 8):
        for i in range(-4, 4):
            if 2.2 < math.hypot(i + .5, (j + .5) / 2) < 4.2:
                f.put("a", "soul_light" if (i + j) % 4 == 0 else "soul", (i, j, 0))
    f.box("a", lambda i, j, k: "soul_light" if (j + k) % 4 == 0 else "soul", (-1, 1), (6, 12), (-3, 3))


def rovo(f):
    """What comes up where a black rose has fallen: thorns, taller than a child, and the rose on top of them."""
    for n in range(9):
        a, lean = n * 2.4, 6 + n % 3 * 6
        high = 46 + n % 4 * 12
        for k in range(high):
            u = k / high
            r = lean * u + 4 * math.sin(u * 5 + n)
            x, y = round(r * math.cos(a + u)), round(r * math.sin(a + u))
            w = 2 if u < .5 else 1
            f.box("a", "stem_dark" if k % 5 == 0 else "stem", (x - w, x + w), (y - w, y + w), (k, k + 1))
            if k % 9 == 4:
                s = 1 if (k // 9 + n) % 2 else -1
                f.box("a", "thorn", (x + s * w, x + s * (w + 4)) if s > 0 else (x - w - 4, x - w), (y, y + 1), (k, k + 1))
        if n % 3 == 0:
            f.ball("a", lambda i, j, k: "rose_light" if noise(i, j, k) < .25 else "rose", (x, y, high), (5, 5, 4))


def falce_viva(f):
    """The heart of the scythe: a rune that beats, on the shaft (what draws the scythe is lisandra.luau)."""
    f.ball("a", lambda i, j, k: "soul_light" if noise(i, j, k) < .4 else "soul", (0, 0, 40), (7, 7, 9))


def tanica(f):
    f.box("a", lambda i, j, k: "red_dark" if abs(i - k + 0) < 2 or abs(i + k) < 2 else "red", (-7, 7), (-4, 4), (-10, 8))
    f.box("a", "metal_dark", (-5, 3), (-1, 1), (8, 11))
    f.box("a", "metal_light", (3, 6), (-2, 2), (8, 11))
    f.bones = {b: {(i, -k - 1, j): v for (i, j, k), v in cells.items()} for b, cells in f.bones.items()}


ROPE = {"rope": "b39a78", "rope_dark": "8f7859"}
WOOD = {"wood": "7a5a40", "wood_dark": "5a4230"}
RED = {"red": "b23b3b", "red_dark": "862b2c", "lamp": "ffe7a8", "brass": "c4934a"}
BRASS = {"brass": "c48e4a", "brass_dark": "93652f", "brass_light": "f0c070"}


WAX = {"wax": "ead9b4", "wax_dark": "cbb486", "wax_light": "fff3d6"}


def at(game, name):
    return f"games/{game}/mods/{game}/{name}"


def celebrante():
    """What stood up in the priest's place: a cope blacker than the nave, wax for a face, and a mouth that has run shut."""
    f = Body({"cope": "241d2e", "cope_dark": "171220", "cope_light": "3b3049", "gold": "d9a94e", "gold_dark": "9a7433", "stole": "7c1f38", "stole_dark": "56142a",
              "alb": "b7aec2", "alb_dark": "8f86a0", "wax": "e6d8bd", "wax_dark": "bfae8d", "wax_light": "fff4da", "hole": "0e0a14", "ember": "ff9a3c", "seal": "a01c30"},
             (), ("ember",), seed=311)
    wax = (lambda i, j, k: "wax_dark" if noise(i // 2, j // 2, k // 8) < .24 else "wax_light" if noise(i // 2, j // 2, k // 6, 4) < .2 else "wax")
    cope = (lambda i, j, k: "cope_dark" if i % 5 == 0 else "cope_light" if noise(i // 2, j // 2, k // 10) < .14 else "cope")
    alb = (lambda i, j, k: "alb_dark" if (i + j) % 4 == 0 else "alb")
    f.legs("alb", "cope_dark", "cope_dark", w=.6)
    f.trunk(cope, cope, w=1.8, d=1.2)
    f.arms(cope, wax, to=36, w=1.4, shoulder=1.6)
    f.mirror()
    f.skirt(alb, (0, 42), (0, 0, 14.6, 12), (0, 0, 10.5, 7.6), thin=1.8)
    f.skirt(cope, (4, 50), (0, -1, 18.4, 15), (0, 0, 12, 8.6), thin=2.2, slit=lambda i, j, k: j > 0 and abs(i + .5) < 3.4 + (50 - k) * .12)
    # Sleeves as wide as bells, with a hem of gold.
    for s, x in (("R", 13.25), ("L", -13.25)):
        f.tube("forearm_" + s, cope, (30, 43), (x, -1, 6.4, 7.4), (x, 0, 4.4, 4.6), power=2.4)
        f.cut("forearm_" + s, lambda i, j, k, x=x: k < 38 and math.hypot((i + .5 - x) / 5, (j + 1.5) / 6) < .96 and math.hypot(i + .5 - x, j + .5) > 3.2)
        f.dye(("forearm_" + s,), "gold", lambda i, j, k: k in (30, 31), ("cope", "cope_dark", "cope_light"))
    # The cross on the back, the stole before, and the seals where the vows were signed for others.
    f.over(("chest", "spine"), "gold", lambda i, j, k: j < 0 and (abs(i + .5) < 1.6 and k > 40 or abs(i + .5) < 7 and 55 < k < 59))
    for bone in ("chest", "spine", "hips"):
        f.on_front(bone, "stole", *((f.side(s, x), k) for s in (1, -1) for x in (3, 4, 5) for k in range(34, 66)), out=1)
    for s in (1, -1):
        for n, k in enumerate((40, 48, 56)):
            f.on_front("spine" if k < 52 else "chest", "seal", *((f.side(s, 3 + a), k + b) for a in (0, 1, 2) for b in (0, 1, 2)), out=2)
    f.tube("chest", "gold_dark", (62, 67), (0, 0, 9.4, 8.2), (0, 0, 8, 7.2), power=2.4)
    f.tube("neck", wax, (62, 70), (0, 0, 4.6, 4.6))
    # The face: long, smooth, two pits with something lit at the bottom, and no mouth but a seam.
    f.tube("head", wax, (67, 88), (0, .5, 5.6, 6.2), (0, 0, 7.4, 7.4), power=2.6)
    for s in (1, -1):
        f.cut("head", lambda i, j, k, s=s: j > 3 and math.hypot((i + .5 - s * 3.2) / 1.9, (k + .5 - 79 + abs(i + .5) * .3) / 3.4) < 1)
        f.box("head", "hole", (1, 6) if s > 0 else (-6, -1), (2, 3), (75, 84))
        f.box("head", "ember", (2, 4) if s > 0 else (-4, -2), (3, 4), (78, 80))
        for n, x in enumerate((1, 3, 5)):                                   # what has run out of them
            f.on_front("head", "wax_light", *((f.side(s, x), k) for k in range(69 - n, 76)), out=1)
    f.on_front("head", "hole", *((x, 71) for x in range(-3, 3)))
    f.on_front("head", "wax_dark", *((x, k) for x in (-3, -1, 1) for k in (70, 71, 72)), out=1)
    # A mitre as tall as he can bear, split, the two horns of it leaning apart.
    f.tube("head", "gold_dark", (86, 89), (0, 0, 8.4, 8.4), power=2.6)
    for k in range(89, 120):
        u = (k - 89) / 31
        half = 8.2 + 1.2 * math.sin(u * 3) - max(0, u - .35) * 12.4
        for i in range(-10, 10):
            if abs(i + .5) < half:
                for front in (1, -1):
                    j = round(front * (6.4 - u * 1.2 + u * u * 4))
                    c = "gold" if abs(i + .5) < 1.1 or abs(k - 100) < 1.5 and abs(i + .5) < 5 or abs(i + .5) > half - 1.2 else "cope_light" if (i + k) % 9 == 0 else "cope"
                    f.put("head", c, (i, j, k), (i, j - front, k))
    f.tube("head", "cope_dark", (88, 93), (0, 0, 7.4, 7), (0, 0, 7, 5.6), power=2.6)
    for s in "RL":                                                            # fingers like tapers
        for n in range(4):
            x = 10 + n * 2 if s == "R" else -11 - n * 2
            f.box("hand_" + s, "wax", (x, x + 1), (-2 + n, 0 + n), (13 + n % 2 * 2, 26))
            f.put("hand_" + s, "wax_light", (x, -2 + n, 13 + n % 2 * 2))
        f.ragged("thigh_" + s, 0, 6, ("cope", "cope_dark"))
    for bone, z in (("chest", 63), ("upper_arm_R", 60), ("upper_arm_L", 60)):      # it has dripped on his shoulders for years
        for c in sorted(c for c in f.bones[bone] if c[2] == z and f.shows(bone, c)):
            if f.rng.random() < .3:
                w = max((q for q in f.shows(bone, c) if q[2] == 0), default=None)
                for k in range(f.rng.randrange(3, 12)):
                    if w:
                        f.put(bone, "wax" if k % 4 else "wax_light", (c[0] + w[0], c[1] + w[1], c[2] - k))
    f.stains("cope", "wax", 16, 1.8)
    return f


def corista(broken=False):
    """One of the choir: a child's cassock with nobody in it, a ruff, and a light where the voice comes from."""
    f = body({"red": "8f2b48", "red_dark": "641c34", "white": "e4dcea", "white_dark": "b9aec8", "hole": "0e0a14", "voice": "ffcf7a", "voice_light": "fff3cf",
              "glove": "cfc6da", "glove_dark": "9d92ae", "book": "4a2a3a", "page": "f3ead6"}, {"white": "8f2b48", "red": "2a1420"}, broken, ("voice", "voice_light"), 312)
    red = (lambda i, j, k: "red_dark" if i % 4 == 0 else "red")
    white = (lambda i, j, k: "white_dark" if (i + (j // 2)) % 5 == 0 else "white")
    f.legs("red", "hole", "hole", "red_dark", w=-.4)
    f.trunk(white, red, w=.4)
    f.arms(white, "glove", to=30, w=.6)
    f.mirror()
    f.skirt(red, (0, 40), (0, 0, 14, 11.6), (0, 0, 9.4, 6.8), thin=1.8)
    f.skirt(white, (22, 48), (0, 0, 14.6, 12), (0, 0, 10, 7.4), thin=1.8)
    for s in "RL":
        f.ragged("thigh_" + s, 0, 4, ("red", "red_dark"))
    f.tube("chest", "white", (62, 66), (0, 0, 11, 10), (0, 0, 9.4, 8.8), power=2.2, where=lambda i, j, k: (round(math.degrees(math.atan2(j, i))) // 18 + k) % 2 == 0)
    f.tube("neck", "hole", (62, 70), (0, 0, 3.4, 3.4))
    # The hood, open in front; in it a round of light, that is its mouth.
    f.ball("head", red, (0, -1, 79), (10.4, 10.6, 12.6), power=2.3)
    f.cut("head", lambda i, j, k: math.hypot((i + .5) / 7.4, (k + .5 - 78) / 9.2) < 1 and j > -6)
    f.tube("head", "hole", (69, 88), (0, -5, 7.8, 2.4), power=2.6)
    f.ball("head", "voice", (0, 1, 75), (3.4, 2.2, 4.0))
    f.ball("head", "voice_light", (0, 3, 75), (1.8, 1.4, 2.4))
    for s in (1, -1):
        f.box("head", "voice", (3, 5) if s > 0 else (-5, -3), (1, 3), (82, 84))
    f.tuft("red_dark", (-.5, -4, 90), (0, -.7, 1), 9, 5)
    f.hurt(10, 2)
    return f


def leggio(f):
    """A reading desk of black iron, and on it a book that lies open the wrong way round."""
    f.tube("a", "iron_dark", (0, 4), (0, 0, 12, 12), (0, 0, 9, 9), power=2)
    f.tube("a", lambda i, j, k: "brass" if k in (18, 19, 34, 35) else "iron", (4, 46), (0, 0, 3.4, 3.4), power=2)
    for k in range(0, 22):                                     # the desk leans back
        j = -9 + k * 14 // 22
        f.box("a", "brass_dark" if k in (0, 21) else "iron_dark", (-17, 17), (j, j + 3), (44 + k, 45 + k))
        w = 15 - (1 if k in (2, 19) else 0)
        if 2 <= k <= 19:
            f.box("a", lambda i, j, kk, k=k: "red" if i in (-1, 0) else "ink" if k % 3 == 1 and 2 < abs(i + .5) < 12 and noise(i // 2, k, 7) < .75 else "page", (-w, w), (j - 2, j), (44 + k, 45 + k))
    for s in (-1, 1):
        f.tube("a", "wax", (58, 68), (s * 19, 2, 2.4, 2.4), power=2)
        f.box("a", "flame", (s * 19 - 1, s * 19 + 1), (1, 3), (68, 73))
        f.box("a", "iron", (s * 19 - 2, s * 19 + 2), (0, 4), (52, 58))
        f.box("a", "iron", (min(s * 3, s * 18), max(s * 3, s * 18)), (1, 3), (52, 54))


def ancora(f):
    """What holds the great bell up there: a ring as big as a wheel, let into a block of stone, and a wax seal on it."""
    f.box("a", lambda i, j, k: "stone_dark" if noise(i // 3, j // 3, k // 3) < .3 else "stone", (-16, 16), (-14, 14), (0, 14))
    f.box("a", "iron_dark", (-18, 18), (-3, 3), (10, 18))
    for i in range(-20, 20):
        for k in range(14, 54):
            d = math.hypot(i + .5, k - 33.5)
            if 13 < d < 19:
                f.box("a", "soul_light" if (i + k) % 9 == 0 else "iron", (i, i + 1), (-3, 3), (k, k + 1))
    f.ball("a", lambda i, j, k: "red_light" if noise(i // 2, k // 2) < .3 else "red", (0, -4, 33), (9, 4, 9))
    f.ball("a", lambda i, j, k: "red_light" if noise(i // 2, k // 2) < .3 else "red", (0, 4, 33), (9, 4, 9))


def cuore(f):
    """A heart of wax, alight from within, as those hung up in churches by whoever was granted something."""
    for i in range(-20, 20):
        for k in range(0, 40):
            x, z = (i + .5) / 13.5, (k - 17) / 13.5
            v = (x * x + z * z - 1) ** 3 - x * x * z ** 3
            if v < 0:
                deep = max(2, round(8 * min(1, (-v) ** .35)))
                f.box("a", lambda i, j, k: "crack" if noise(i // 2, k // 2, 5) < .14 else "red_light" if noise(i // 3, j, k // 3) < .25 else "red", (i, i + 1), (-deep, deep), (k, k + 1))
    for n in range(-3, 4):
        high = 9 - abs(n) * 2
        f.box("a", "flame", (n * 3 - 1, n * 3 + 1), (-1, 1), (33 - abs(n), 33 + high))
    f.box("a", "gold", (-21, 21), (-9, 9), (17, 20), )
    f.cut("a", lambda i, j, k: 17 <= k < 20 and abs(j + .5) < 8.5 and abs(i + .5) > 14)


def sigillo(f):
    """The seal on the way in: a disc of red wax taller than whoever breaks it, pressed with an open mouth and an eye."""
    for i in range(-34, 34):
        for k in range(0, 72):
            x, z = i + .5, k - 35.5
            a = math.atan2(z, x)
            r = 31 + 2.4 * math.sin(a * 5 + 1) + 1.6 * math.sin(a * 9)
            d = math.hypot(x, z)
            if d >= r:
                continue
            deep = 6 if d > 25 else 4
            eye = abs(z - 5) < 9 * (1 - (x / 17) ** 2)
            mouth = abs(z + 11) < 4 * (1 - (x / 11) ** 2)
            c = "red_light" if d > r - 2 or 24 < d < 26 else "red_dark" if noise(i // 4, k // 4) < .3 else "red"
            if eye:
                c, deep = ("glow_" if math.hypot(x, z - 5) < 4 else "crack"), 5
            if mouth:
                c, deep = "crack", 2
            f.box("a", c, (i, i + 1), (-deep, deep), (k, k + 1))
    for x, n in ((-22, 13), (-9, 8), (12, 16), (24, 9)):      # what ran down as it was pressed
        f.box("a", "red", (x, x + 5), (-4, 4), (0, n))


def turibolo(f):
    """His censer: a small church of iron and brass, that hangs by its top; what burns in it shows through the windows."""
    f.tube("a", "iron_dark", (0, 3), (0, 0, 5, 5), (0, 0, 7, 7), power=2.2)
    f.tube("a", lambda i, j, k: "coal" if 6 <= k <= 13 and (round(math.degrees(math.atan2(j, i))) // 22) % 2 == 0 else "brass", (3, 17), (0, 0, 10.6, 10.6), (0, 0, 9.4, 9.4), power=2.2)
    f.tube("a", "iron", (9, 11), (0, 0, 11.4, 11.4), power=2.2)
    for k in range(17, 34):
        r = 10.4 - (k - 17) * .52
        f.tube("a", "brass_dark" if k % 4 == 0 else "iron", (k, k + 1), (0, 0, r, r), power=2)
    for a in range(6):
        x, y = 8.6 * math.cos(a * 1.047), 8.6 * math.sin(a * 1.047)
        f.box("a", "brass", (round(x) - 1, round(x) + 1), (round(y) - 1, round(y) + 1), (15, 25))
    f.ball("a", "coal_light", (0, 0, 9), (6, 6, 5))
    f.box("a", "brass", (-1, 1), (-3, 3), (33, 39))


def cero(f):
    """One of the twelve that go round his head, unlit: the flame is the player's machine's own (nozze.luau)."""
    f.tube("a", lambda i, j, k: "wax_dark" if noise(i, j, k // 4) < .25 else "wax", (0, 22), (0, 0, 2.6, 2.6), (0, 0, 2.2, 2.2), power=2)
    for n in range(6):
        x, y = 2.6 * math.cos(n * 1.05), 2.6 * math.sin(n * 1.05)
        f.box("a", "wax_light", (round(x), round(x) + 1), (round(y), round(y) + 1), (20 - 3 - n * 2 % 7, 21))
    f.box("a", "wick", (0, 1), (0, 1), (22, 25))
    f.tube("a", "brass", (-2, 1), (0, 0, 4, 4), power=2)


# ------------------------------------------------------------------ the village's (games/cimitero, borgo.luau)
def ombra():
    """Somebody's shadow, stood up: ink to the fingertips, two holes of light for eyes, and the blade it saw them use."""
    f = Body({"ink": "0d0a16", "ink_light": "241b3c", "ink_edge": "4a3580", "eye": "f4ecff", "edge": "b99cff"}, ("eye",), ("eye", "edge"), seed=401)
    ink = (lambda i, j, k: "ink_edge" if noise(i // 2, j // 2, k // 7) < .07 else "ink_light" if noise(i // 3, j // 3, k // 5, 3) < .22 else "ink")
    f.legs(ink, ink, "ink", w=-.7)
    f.trunk(ink, ink, w=-.8, waist=1)
    f.arms(ink, ink, to=30, w=-.6)
    f.mirror()
    f.tube("neck", ink, (62, 70), (0, 0, 3.6, 3.6))
    f.ball("head", ink, (0, 0, 78), (7.8, 7.8, 9.6), power=2.5)
    for s in (1, -1):
        for x, k in ((2, 77), (3, 77), (4, 78), (2, 78), (3, 78), (5, 79), (4, 79)):
            f.on_front("head", "eye", (f.side(s, x), k), out=0)
    for n in range(9):                                      # it has not done drying: it goes up in wisps
        a = n * .7
        f.tuft("ink", (6 * math.cos(a) - .5, 6 * math.sin(a) - 2, 82 + n % 3 * 2), (math.cos(a) * .3, -.5, 1), 5 + n % 4, 3)
        f.tuft("ink_light", (9 * math.cos(a), 5 * math.sin(a) - 2, 50 + n * 2), (math.cos(a) * .5, -.8, .7), 4 + n % 3, 2, bone="chest" if n > 3 else "spine")
    for s in "RL":
        f.ragged("shin_" + s, 6, 9)
        f.bones["foot_" + s] = {c: v for c, v in f.bones["foot_" + s].items() if c[2] > 2 or (c[0] + c[1]) % 3}
    for j in range(2, 54):                                  # the blade, of the same stuff, bright along its edge
        high = 3 if j < 44 else max(1, 3 - (j - 44) // 3)
        f.box("hand_R", "ink_light", (12, 14), (j, j + 1), (31 - high, 31 + high))
        f.box("hand_R", "edge", (12, 14), (j, j + 1), (30 - high, 31 - high))
    f.box("hand_R", "ink_edge", (11, 15), (4, 6), (25, 37))
    return f


GLASS = {"rosso": "e8354f", "rosso_2": "a81d3c", "blu": "3f77ff", "blu_2": "2347c2", "oro": "ffc64a", "oro_2": "d98a24", "viola": "9a55f0", "verde": "3fc49a",
         "face": "ffe8cc", "lead": "17131f", "halo": "ffe08a", "crack": "f7f4ff"}


def vetrata(broken=False):
    """A saint out of a church's window, as thick as a window is: glass between leads, and the sun of that day behind it."""
    f = Body({**GLASS, **({"verde": "17131f", "viola": "f7f4ff"} if broken else {})}, ("lead",), tuple(k for k in GLASS if k != "lead"), seed=402)

    def pane(palette, size=6.5, salt=0):
        """Pieces of glass of those colours, and the lead that holds them."""
        def of(i, _j, k):
            ci, ck = math.floor(i / size), math.floor(k / size)
            near = sorted((math.hypot(i - (a + .5 + (noise(a, b, 1, salt) - .5) * .9) * size, k - (b + .5 + (noise(a, b, 2, salt) - .5) * .9) * size), a, b)
                          for a in range(ci - 1, ci + 2) for b in range(ck - 1, ck + 2))
            if near[1][0] - near[0][0] < 1.15:
                return "lead"
            if broken and noise(i // 2, k // 2, 9) < .1:
                return "crack"
            return palette[int(noise(near[0][1], near[0][2], 5, salt) * 97) % len(palette)]
        return of
    gown, cloak = pane(("blu", "blu_2", "blu", "viola", "verde")), pane(("rosso", "rosso_2", "rosso", "oro_2"), 7, 4)

    def flat(bone, colour, z, w0, w1, y=(-1, 2), cx=0.0, edge=True):
        for k in range(*z):
            u = (k - z[0]) / max(1, z[1] - z[0] - 1)
            half = w0 + (w1 - w0) * u
            for i in range(math.floor(cx - half), math.ceil(cx + half)):
                rim = edge and (i + .5 - cx > half - 1.2 or i + .5 - cx < -half + 1.2)
                for j in range(*y):
                    f.put(bone, "lead" if rim else colour, (i, j, k))
    # The gown falls in two halves, one on each leg.
    for k in range(0, 42):
        half = 17 - 8 * (k / 42) ** .7
        for i in range(-18, 18):
            if abs(i + .5) < half:
                bone = "thigh_R" if i >= 0 else "thigh_L"
                for j in (-1, 0, 1):
                    f.put(bone, "lead" if abs(i + .5) > half - 1.2 or k == 0 else "oro" if k in (1, 2, 3) else gown, (i, j, k))
    for s in "RL":
        f.box("foot_" + s, "lead", (3, 8) if s == "R" else (-8, -3), (-1, 4), (0, 2))
        f.box("shin_" + s, "lead", (4, 6) if s == "R" else (-6, -4), (0, 1), (2, 18))
    flat("hips", gown, (40, 46), 9, 8)
    flat("spine", gown, (44, 56), 8, 9.4)
    flat("chest", gown, (55, 67), 9.4, 7)
    f.box("spine", "oro", (-7, 7), (1, 3), (45, 48))
    # The cloak, behind it: it is the widest of all.
    for k in range(8, 70):
        half = 21 - abs(k - 34) * .28
        for i in range(-22, 22):
            if abs(i + .5) < half:
                bone = "chest" if k >= 55 else "spine" if k > 42 else "thigh_R" if i >= 0 else "thigh_L"
                f.put(bone, "lead" if abs(i + .5) > half - 1.2 else cloak, (i, -4, k), (i, -3, k))
    for s, x in (("R", 13), ("L", -13)):
        flat("upper_arm_" + s, cloak, (46, 64), 3.6, 4.2, cx=x)
        flat("forearm_" + s, cloak, (33, 48), 4.6, 3.6, cx=x)
        flat("hand_" + s, "face", (24, 34), 1.8, 2.4, cx=x)
    # The head, and the round of light that was the last thing the glazier made.
    f.box("neck", "face", (-2, 2), (-1, 2), (65, 71))
    for k in range(68, 90):
        for i in range(-9, 9):
            r = math.hypot((i + .5) / 7.4, (k + .5 - 78) / 10.2)
            if r < 1:
                hair = abs(i + .5) > 4.6 or k > 84
                for j in (-1, 0, 1):
                    f.put("head", "lead" if r > .86 else "oro_2" if hair else "face", (i, j, k))
    for s in (1, -1):
        f.box("head", "lead", (2, 5) if s > 0 else (-5, -2), (2, 3), (78, 79))
        f.box("head", "lead", (3, 4) if s > 0 else (-4, -3), (2, 3), (76, 77))
    f.box("head", "lead", (0, 1), (2, 3), (73, 80))
    f.box("head", "rosso_2", (-2, 2), (2, 3), (71, 72))
    for k in range(60, 100):
        for i in range(-19, 19):
            r = math.hypot(i + .5, k + .5 - 80)
            if 11 < r < 18:
                ray = int((math.atan2(k - 80, i + .5) / math.pi + 1) * 12) % 2 == 0
                f.put("head", "lead" if r > 16.8 or r < 12.2 else "halo" if ray else "oro", (i, -2, k))
    if broken:
        for bone in ("chest", "spine", "thigh_R", "head"):
            f.cut(bone, lambda i, j, k: noise(i // 4, k // 4, 31) < .12)
    return f


def orologiaio(broken=False):
    """Who minds the clock in the square: all coat, a dial for a face, and in his hand the one off the tower."""
    f = body({"coat": "2f3b3c", "coat_dark": "202a2c", "coat_light": "48585a", "brass": "d1a24e", "brass_dark": "8d6a2c", "brass_light": "ffe1a0", "dial": "fff3d6", "ink": "1b1620",
              "spring": "7fe7ff", "glove": "c9c1b4", "glove_dark": "9a9186", "shirt": "8a7f73", "hat": "191d22"}, {"coat": "d1a24e"}, broken, ("dial", "spring"), 403)
    coat = (lambda i, j, k: "coat_dark" if i % 6 == 0 else "coat_light" if noise(i // 2, j // 2, k // 8) < .13 else "coat")
    f.legs("coat_dark", "hat", "ink", w=-1)
    f.trunk(coat, coat, w=-1.6, d=-.8, waist=1.4)
    f.arms(coat, "glove", to=33, cuff="brass_dark", w=-.8, glove=None)
    f.mirror()
    f.skirt(coat, (4, 44), (0, -1, 14.2, 12), (0, 0, 8.8, 6), thin=1.8, slit=lambda i, j, k: j > 0 and abs(i + .5) < 3 + (44 - k) * .14)
    for s in "RL":
        f.ragged("thigh_" + s, 4, 7)
    # No shirt front: a door of glass, and what goes to and fro behind it.
    f.cut("chest", lambda i, j, k: j > 3 and abs(i + .5) < 5 and 55 <= k < 63)
    f.cut("spine", lambda i, j, k: j > 3 and abs(i + .5) < 5 and k > 46)
    for b, z in (("chest", (55, 63)), ("spine", (47, 55))):
        f.box(b, "ink", (-5, 5), (2, 4), z)
    for a in range(16):
        f.box("chest", "spring", (round(3 * math.cos(a * .8) * (1 - a / 22)), round(3 * math.cos(a * .8) * (1 - a / 22)) + 1), (4, 5), (58 + round(3 * math.sin(a * .8) * (1 - a / 22)), 59 + round(3 * math.sin(a * .8) * (1 - a / 22))))
    f.box("spine", "brass", (-1, 1), (4, 5), (48, 55))
    f.box("spine", "brass_light", (-2, 2), (4, 6), (47, 50))
    for k in (46, 56, 63):
        f.on_front("spine" if k < 55 else "chest", "brass", *((x, k) for x in range(-6, 6)), out=1)
    f.tube("neck", "brass_dark", (63, 71), (0, 0, 2.4, 2.4))
    # The face: a dial, its twelve, and two hands that stand at seven past eleven.
    for i in range(-13, 13):
        for k in range(67, 93):
            r = math.hypot(i + .5, k + .5 - 80)
            if r < 12.4:
                for j in range(-2, 4):
                    f.put("head", "brass_dark" if r > 10.6 and j < 0 else "brass" if r > 10.6 else "dial" if j == 3 else "brass_dark", (i, j, k))
                if r > 11 and int(math.degrees(math.atan2(k - 80, i + .5)) // 15) % 2:
                    f.put("head", "brass_light", (i, 4, k))
    for h in range(12):
        x, k = 8.8 * math.sin(h * math.pi / 6), 80 + 8.8 * math.cos(h * math.pi / 6)
        f.box("head", "ink", (round(x - .8), round(x - .8) + (2 if h % 3 == 0 else 1)), (4, 5), (round(k - .8), round(k - .8) + (2 if h % 3 == 0 else 1)))
    for n in range(8):
        a = math.radians(42)
        f.put("head", "ink", (round(n * math.sin(a) - .5), 4, round(80 + n * math.cos(a) - .5)))
        if n < 6:
            a = math.radians(-27)
            f.put("head", "ink", (round(n * math.sin(a) - .5), 4, round(80 + n * math.cos(a) - .5)))
    f.box("head", "ink", (-1, 1), (4, 6), (79, 81))
    f.tube("head", "hat", (91, 93), (0, 0, 10, 9), power=2.4)
    f.tube("head", "hat", (93, 107), (0, 0, 6.4, 6.4), (0, -.6, 7.2, 7), power=2.6)
    f.tube("head", "brass", (93, 96), (0, 0, 7, 7), power=2.6)
    # The minute hand.
    for j in range(-26, 62):
        w = 2.6 - abs(j - 34) * .09 if j > 14 else 1
        w = max(.6, w) + (3.2 * math.exp(-((j - 40) / 5) ** 2))
        for i in range(8, 20):
            if abs(i + .5 - 13.25) < w:
                f.box("hand_R", "brass_light" if abs(i + .5 - 13.25) > w - 1 else "brass_dark", (i, i + 1), (j, j + 1), (30, 32))
    f.ball("hand_R", "brass", (13.25, -26, 31), (4, 4, 2))
    f.hurt(10, 1.8)
    return f


def soul(kind):
    """The three who stayed in the village, and the two whose day it was: people of light (creatures_sposi.py, anima)."""
    if kind == "prete":
        f = anima("prete", "ffd9a0", 61, woman=True, hat=None)()
        f.over(("chest", "spine", "hips", "thigh_R", "thigh_L"), "c", lambda i, j, k: j > 0 and 3 < abs(i + .5) < 6 and 14 < k < 64)
        f.tube("chest", "lit", (64, 67), (0, 0, 5.6, 5.2), power=2.4)
        f.bones["head"] = {c: v for c, v in f.bones["head"].items() if not (v == "b" and (c[2] > 84 or c[2] < 74))}
        f.tube("head", "face", (86, 88), (0, -.4, 6.4, 6))
    elif kind == "postina":
        f = anima("postina", "b8ffd9", 62, woman=True, hat="cap")()
        f.over(("chest", "spine"), "d", lambda i, j, k: abs(i + .5 - (k - 56) * .9) < 1.6)
        f.box("hips", "d", (-17, -9), (-6, 7), (32, 43))
        f.box("hips", "c", (-18, -9), (-6, 7), (39, 43))
        f.box("hips", "lit", (-15, -10), (-3, 4), (43, 46))
    elif kind == "notaio":
        f = anima("notaio", "d9c8ff", 63, hat="beard")()
        for s in (1, -1):
            f.on_front("head", "lit", *((f.side(s, x), k) for x in range(1, 6) for k in (74, 78)), out=1)
        f.over(("chest",), "d", lambda i, j, k: j > 0 and abs(i + .5) < 3 and k > 57)
        f.box("hand_L", "lit", (-17, -9), (3, 4), (22, 36))
    elif kind == "sposa":
        f = anima("sposa", "ffe9d8", 64, woman=True, hat="veil")()
        f.skirt(lambda i, j, k: "c" if (i + j) % 4 else "lit", (0, 40), (0, -1, 17, 15), (0, 0, 9.6, 7), thin=2)
        for n in range(5):
            f.ball("hand_R", "lit" if n % 2 else "c", (13 + 2 * math.cos(n * 1.3), 4 + 2 * math.sin(n * 1.3), 31), (1.6, 1.6, 1.6))
    else:
        f = anima("sposo", "cfe2ff", 65)()
        f.over(("chest",), "lit", lambda i, j, k: j > 0 and abs(i + .5) < 2 + (k - 55) * .3)
        f.on_front("chest", "d", (-2, 64), (-1, 64), (0, 64), (1, 64), (-2, 63), (1, 63), out=2)
    return f


def lancetta(long):
    """A hand of the tower's clock, from its pin up."""
    def make(f):
        for k in range(-8, long):
            w = 1.6 + 2.6 * math.exp(-((k - long * .7) / (long * .1)) ** 2) if k < long - 6 else (long - k) * .4
            for i in range(-5, 5):
                if abs(i + .5) < w:
                    f.box("a", "ink" if abs(i + .5) < w - .8 else "brass", (i, i + 1), (-1, 1), (k, k + 1))
        f.ball("a", "brass", (0, 0, 0), (4, 2, 4))
    return make


def foglio(f):
    """A page out of the rite, torn at its foot."""
    for i in range(-7, 7):
        low = -9 + round(noise(i, 1, 2) * 3)
        for k in range(low, 10):
            line = k % 3 == 0 and -5 <= i < 5 and k > low + 1 and noise(i // 2, k, 3) > .2
            f.put("a", "ink" if line else "red" if k > 6 and i < -3 else "page", (i, round(1.4 * math.sin(i * .35)), k))


def busta(f):
    """A letter, sealed."""
    f.box("a", lambda i, j, k: "page_dark" if abs(abs(i + .5) - (k + 6) * .8) < 1 and k > -5 else "page", (-9, 9), (-1, 1), (-6, 6))
    f.ball("a", "red", (0, -1, 0), (2, 1, 2))
    f.ball("a", "red", (0, 1, 0), (2, 1, 2))


def scheggia(f):
    """What a saint throws: a splinter of itself."""
    for j in range(-10, 10):
        w = (10 - abs(j)) * .34
        for i in range(-4, 4):
            if abs(i + .5) < w:
                f.box("a", "oro" if i < 0 else "rosso", (i, i + 1), (j, j + 1), (0, 1))


# Bodies: what makes them, and how big a cube is. `twice`: the wounded one's file.
BODIES = {
    "ombra": {"make": ombra, "game": "cimitero", "size": .0205},
    "vetrata": {"make": vetrata, "game": "cimitero", "size": .0265, "twice": "vetrata_rotta"},
    "orologiaio": {"make": orologiaio, "game": "cimitero", "size": .0235, "twice": "orologiaio_rotto"},
    "anima_prete": {"make": lambda: soul("prete"), "game": "cimitero", "size": .0205, "clips": "eco"},
    "anima_postina": {"make": lambda: soul("postina"), "game": "cimitero", "clips": "eco"},
    "anima_notaio": {"make": lambda: soul("notaio"), "game": "cimitero", "clips": "eco"},
    "eco_sposa": {"make": lambda: soul("sposa"), "game": "cimitero", "clips": "eco"},
    "eco_sposo": {"make": lambda: soul("sposo"), "game": "cimitero", "clips": "eco"},
    "celebrante": {"make": celebrante, "game": "cimitero", "size": .058},
    "corista": {"make": corista, "game": "cimitero", "size": .0165, "twice": "corista_rotto"},
    "portatore": {"make": portatore, "game": "cimitero", "size": .0205, "twice": "portatore_rotto"},
    "prefica": {"make": prefica, "game": "cimitero", "size": .0225, "twice": "prefica_rotta"},
    "cerimoniere": {"make": cerimoniere, "game": "cimitero", "size": .0315, "twice": "cerimoniere_duro"},
    "cerimoniere_2": {"make": cerimoniere, "game": "cimitero", "size": .0245, "twice": "cerimoniere_2_duro", "clips": "cerimoniere"},
    "cerimoniere_3": {"make": cerimoniere, "game": "cimitero", "size": .0175, "twice": "cerimoniere_3_duro", "clips": "cerimoniere"},
    "campanaro": {"make": campanaro, "game": "cimitero", "size": .019, "twice": "campanaro_rotto"},
    "velo": {"make": velo, "game": "cimitero", "size": .0205},
    "trainato": {"make": trainato, "game": "wasteland", "twice": "trainato_rotto"},
    "trainato_piedi": {"make": lambda broken=True: trainato(True, False), "game": "wasteland"},
    "casellante": {"make": casellante, "game": "wasteland", "size": .034},
    "esattore": {"make": esattore, "game": "wasteland", "size": .021, "twice": "esattore_rotto"},
    "fila_testa": {"make": lambda: sedile(0), "game": "wasteland", "size": .0215, "clips": "fila"},
    "fila_corpo": {"make": lambda: sedile(1), "game": "wasteland", "clips": "fila"},
    "fila_coda": {"make": lambda: sedile(2), "game": "wasteland", "clips": "fila"},
    "vedetta": {"make": vedetta, "game": "wasteland", "twice": "vedetta_rotta"},
    "argano": {"make": thing({**WOOD, **RED}, lambda f: (argano(f), f.bones.setdefault("hips", {}).update(f.bones.pop("a")))), "game": "wasteland"},
    "tamburino": {"make": tamburino, "game": "wasteland", "twice": "tamburino_rotto"},
    "spurgo": {"make": spurgo, "game": "wasteland", "size": .021, "twice": "spurgo_rotto"},
}
THINGS = {
    "lancetta_ore": (thing({"ink": "2a1f24", "brass": "8d6a2c"}, lancetta(34)), "cimitero"), "lancetta_minuti": (thing({"ink": "2a1f24", "brass": "8d6a2c"}, lancetta(50)), "cimitero"),
    "foglio": (thing({"page": "fff2cf", "ink": "6a4a3a", "red": "c02a3a"}, foglio, ("page",)), "cimitero"),
    "busta": (thing({"page": "fff2dc", "page_dark": "cbb48e", "red": "c02a3a"}, busta, ("page",)), "cimitero"),
    "scheggia": (thing(GLASS, scheggia, ("oro", "rosso")), "cimitero"),
    "turibolo": (thing({"iron": "4a4354", "iron_dark": "2c2735", "brass": "c4a05a", "brass_dark": "8f6f3a", "coal": "ff7a2e", "coal_light": "ffd27a"}, turibolo, ("coal", "coal_light")), "cimitero"),
    "leggio": (thing({"iron": "4a4354", "iron_dark": "2c2735", "brass": "c4a05a", "brass_dark": "8f6f3a", "page": "f4e6c2", "ink": "5a3a34", "red": "c02a3a", "wax": "ead9b4", "flame": "ffc25a"}, leggio, ("flame",)), "cimitero"),
    "ancora": (thing({"stone": "8a8698", "stone_dark": "6a667a", "iron": "4a4354", "iron_dark": "2c2735", "red": "a82436", "red_light": "d8485a", "soul_light": "f0e0ff"}, ancora, ("soul_light",)), "cimitero"),
    "cuore": (thing({"red": "b81f34", "red_light": "e2485a", "crack": "ffb04a", "flame": "ffd27a", "gold": "d8a848"}, cuore, ("crack", "flame")), "cimitero"),
    "sigillo": (thing({"red": "9c1e30", "red_dark": "7a1626", "red_light": "cc3a4c", "crack": "3a0a14", "glow_": "ffb04a"}, sigillo, ("glow_",)), "cimitero"),
    "cero": (thing({**WAX, "wick": "2a2024", "brass": "9a7433"}, cero), "cimitero"),
    "catena_sposa": (thing({}, catena_sposa, ("soul", "soul_light")), "cimitero"), "falce_viva": (thing({}, falce_viva, ("soul", "soul_light")), "cimitero"),
    "rovo": (thing({"stem": "3b4038", "stem_dark": "2a2e2a", "thorn": "8d7f86", "rose": "4b1f3f", "rose_light": "8c2f5c"}, rovo), "cimitero"),
    "bara": (thing(COFFIN, bara), "cimitero"), "coperchio": (thing(COFFIN, coperchio), "cimitero"),
    "fune": (thing(ROPE, fune), "cimitero"),
    "fazzoletto": (thing({"linen": "efe9f4", "linen_dark": "c9c0d8", "hem": "2a2433"}, velo_teso), "cimitero"),
    "velo_sposa_held": (thing({"tulle": "f1ecfb", "tulle_dark": "c3b8dc", "hem": "ffffff", "comb": "d9c08a", "flower": "fff6ee", "heart": "e6b84f"}, velo_sposa), "cimitero"),
    "campana": (thing(BRASS, campana), "cimitero"),
    "cera": (thing(WAX, cera), "cimitero"), "goccia": (thing(WAX, goccia), "cimitero"),
    "catena": (thing({}, catena), "wasteland"), "sbarra": (thing(RED, sbarra, ("lamp",)), "wasteland"),
    "antenna": (thing({}, antenna), "wasteland"), "coffa": (thing(WOOD, coffa), "wasteland"), "rimorchio": (thing(WOOD, rimorchio), "wasteland"),
    "carro": (thing({"cream": "c9b48c", "cream_dark": "a9946c", "lamp": "ffe7a8"}, carro, ("lamp",)), "wasteland"),
    "tamburi": (thing(RED, tamburi), "wasteland"),
    "pozza": (thing({"oil": "1f1b22", "oil_light": "3a3044", "sheen": "7a5cff"}, pozza), "wasteland"),
    "fune_w": (thing(ROPE, fune), "wasteland"), "fucile_held": (fucile, "wasteland"), "tanica_held": (thing(RED, tanica), "wasteland"),
    "giratubi_held": (thing({**RED, "brass": "c4934a"}, giratubi), "wasteland"), "piede_held": (thing({}, piede), "wasteland"), "lanciafiamme_held": (thing({**RED, "brass": "c4934a", "flame": "ffb04a"}, lanciafiamme, ("flame",)), "wasteland"), "catena_arma_held": (thing({"brass": "c4934a"}, catena_arma), "wasteland"), "lucchetto": (thing({"brass": "c4934a"}, lucchetto), "wasteland"),
}
