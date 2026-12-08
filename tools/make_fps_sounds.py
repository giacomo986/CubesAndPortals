#!/usr/bin/env python3
"""The base's sounds (games/yafps), synthesised: the five guns, the plasma's
burst, the chainsaw, the gates, pickups, waves, and the voices of its five demons.

The demons' files are found by the engine by their names (<kind>_say, _hurt,
_death, _attack, _shoot beside the mod); the rest are played by yafps_game
with core.play_sound. Pure Python to a .wav, then ffmpeg to a mono .ogg at
44.1 kHz. Seeded, so a rerun writes the same files. Every file is brought to
a peak of -3 dBFS: none clips.

    tools/make_fps_sounds.py     # writes games/yafps/mods/yafps_game/*.ogg
"""
import math
import os
import random
import struct
import subprocess
import tempfile
import wave

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "games", "yafps", "mods", "yafps_game")
PEAK = 0.708   # -3 dBFS


def env(t, length, attack, release):
    if t < attack:
        return t / attack
    if t > length - release:
        return max(0.0, (length - t) / release)
    return 1.0


def decay(t, rate):
    return math.exp(-t * rate)


def noise(length, cutoff, fall, seed):
    """Noise through a one-pole low-pass of `cutoff` (0..1), dying at `fall`."""
    rnd = random.Random(seed)
    out, y = [], 0.0
    for i in range(int(length * RATE)):
        y += cutoff * (rnd.uniform(-1, 1) - y)
        out.append(y * decay(i / RATE, fall))
    return out


def tone(length, pitch, fall=0.0, shape="sine", attack=0.005, release=0.05, vib=0.0, vib_hz=0.0):
    """A tone whose pitch follows pitch(t): sine, square or saw."""
    out, ph = [], 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        ph += pitch(t) * (1 + vib * math.sin(2 * math.pi * vib_hz * t)) / RATE
        p = ph % 1.0
        if shape == "sine":
            s = math.sin(2 * math.pi * p)
        elif shape == "square":
            s = 1.0 if p < 0.5 else -1.0
        else:
            s = 2 * p - 1
        out.append(s * env(t, length, attack, release) * decay(t, fall))
    return out


def growl(length, pitch, rasp, hiss, seed, attack=0.03, release=0.2):
    """A voice: a sawtooth on pitch(t), shaken at `rasp` Hz, with hiss under it."""
    rnd = random.Random(seed)
    out, ph, low = [], 0.0, 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        ph += pitch(t) / RATE
        saw = 2 * (ph % 1.0) - 1
        trem = 0.55 + 0.45 * math.sin(2 * math.pi * rasp * t)
        low += 0.2 * (rnd.uniform(-1, 1) - low)
        out.append((saw * trem * (1 - hiss) + low * hiss * 2) * env(t, length, attack, release))
    return out


def soften(s, k):
    """A one-pole low-pass over a whole sound: k near 0 is darker."""
    out, y = [], 0.0
    for v in s:
        y += k * (v - y)
        out.append(y)
    return out


def mix(*parts):
    """(offset seconds, gain, samples) laid over each other."""
    n = max(int(o * RATE) + len(s) for o, _, s in parts)
    out = [0.0] * n
    for o, g, s in parts:
        start = int(o * RATE)
        for i, v in enumerate(s):
            out[start + i] += v * g
    return out


def write(name, s):
    peak = max(abs(v) for v in s) or 1.0
    s = [v * PEAK / peak for v in s]
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        path = f.name
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(v * 32767)) for v in s))
    dest = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-ac", "1", "-ar", str(RATE),
                    "-c:a", "libvorbis", "-q:a", "4", dest], check=True)
    os.unlink(path)
    print(f"{dest}  {len(s) / RATE:.2f} s")


def thump(length, f0, f1, fall):
    return tone(length, lambda t: f1 + (f0 - f1) * decay(t, 30), fall=fall)


def click(seed, length=0.03):
    return noise(length, 0.9, 120, seed)


def guns():
    write("pistol", mix((0, 1.0, noise(0.25, 0.6, 28, 11)), (0, 0.8, thump(0.25, 180, 70, 18))))
    pump = mix((0, 0.6, click(13)), (0.09, 0.7, click(14)))
    write("shotgun", mix((0, 1.0, noise(0.6, 0.35, 9, 12)), (0, 1.0, thump(0.5, 140, 45, 8)),
                         (0.42, 0.5, pump)))
    write("ssg", mix((0, 1.0, noise(0.9, 0.3, 6, 15)), (0.012, 0.8, noise(0.9, 0.25, 6, 16)),
                     (0, 1.2, thump(0.8, 120, 35, 5)), (0.85, 0.4, click(17)), (0.95, 0.45, click(18))))
    write("chaingun", mix((0, 1.0, noise(0.11, 0.7, 45, 19)), (0, 0.6, thump(0.1, 220, 90, 35))))
    write("plasma", mix((0, 1.0, tone(0.62, lambda t: 220 + 1600 * (t / 0.62) ** 2, shape="saw",
                                      attack=0.02, release=0.03, vib=0.04, vib_hz=30)),
                        (0, 0.3, noise(0.62, 0.1, 0, 20))))
    write("boom", mix((0, 1.0, noise(1.4, 0.12, 3.5, 21)), (0, 1.2, thump(1.2, 90, 30, 3.5)),
                      (0, 0.5, tone(0.5, lambda t: 1400 * decay(t, 6) + 120, fall=6, shape="saw"))))
    write("dry", mix((0, 1.0, click(22, 0.02)), (0.05, 0.6, click(23, 0.02))))
    # The chainsaw: a two-stroke's buzz -- a sawtooth shaken fast, an octave
    # under it -- revved up; on a cut it bogs down as the chain bites, with
    # the grind of it, and comes back up; a rev with nothing to cut only
    # climbs and falls.
    def engine(length, pitch, seed):
        return mix((0, 1.0, tone(length, pitch, shape="saw", attack=0.02, release=0.08, vib=0.08, vib_hz=38)),
                   (0, 0.5, tone(length, lambda t: pitch(t) * 0.5, shape="square", attack=0.02, release=0.08)),
                   (0, 0.35, noise(length, 0.5, 0, seed)))
    write("chainsaw", mix((0, 1.0, engine(0.9, lambda t: 90 + 120 * min(1, t / 0.1) - 55 * max(0, min(1, (t - 0.15) / 0.1))
                                          + 55 * max(0, min(1, (t - 0.6) / 0.15)), 24)),
                          (0.15, 0.8, noise(0.5, 0.75, 2, 25))))
    write("chainsaw_rev", engine(0.45, lambda t: 90 + 130 * math.sin(math.pi * min(1, t / 0.45)), 26))


def world():
    rise = soften(noise(0.9, 0.5, 0, 24), 0.15)
    rise = [v * env(i / RATE, 0.9, 0.5, 0.25) for i, v in enumerate(rise)]
    write("gate", mix((0, 1.0, rise), (0, 0.8, tone(0.9, lambda t: 50 + 40 * t, attack=0.3, release=0.3)),
                      (0.55, 0.5, noise(0.4, 0.3, 8, 25))))
    blip = lambda f, l: tone(l, lambda t: f, shape="square", release=0.03)
    write("pickup", soften(mix((0, 1.0, blip(660, 0.07)), (0.07, 1.0, blip(990, 0.09))), 0.3))
    write("weapon", mix((0, 0.8, soften(mix((0, 1, blip(440, 0.08)), (0.08, 1, blip(660, 0.08)),
                                            (0.16, 1, blip(880, 0.16))), 0.3)),
                        (0.02, 0.7, click(26, 0.05)), (0.2, 0.7, click(27, 0.05))))
    horn = lambda f: tone(1.4, lambda t: f, shape="saw", attack=0.12, release=0.5, vib=0.01, vib_hz=5)
    write("wave", soften(mix((0, 1.0, horn(73.4)), (0, 0.7, horn(110)), (0, 0.4, horn(146.8))), 0.05))
    note = lambda f: tone(0.35, lambda t: f, shape="square", fall=4, release=0.1)
    write("clear", soften(mix((0, 1, note(523)), (0.12, 1, note(659)), (0.24, 1, note(784)),
                              (0.36, 1.2, tone(0.7, lambda t: 1047, shape="square", fall=3, release=0.3))), 0.25))


def demons():
    # ghoul: a dry rasp, a rifle bolt
    write("ghoul_say", growl(0.9, lambda t: 95 - 15 * t, 23, 0.45, 30))
    write("ghoul_hurt", growl(0.3, lambda t: 140 - 60 * t, 31, 0.4, 31, attack=0.01, release=0.1))
    write("ghoul_death", growl(1.1, lambda t: 120 * decay(t, 1.2) + 40, 17, 0.5, 32, release=0.5))
    write("ghoul_shoot", mix((0, 1.0, tone(0.22, lambda t: 300 + 1500 * decay(t, 18), shape="square", fall=10)),
                             (0, 0.5, noise(0.1, 0.7, 40, 33))))
    # imp: higher, a screech, a fireball
    write("imp_say", growl(0.8, lambda t: 190 + 40 * math.sin(t * 9), 37, 0.35, 34))
    write("imp_hurt", growl(0.28, lambda t: 420 - 150 * t, 45, 0.3, 35, attack=0.01, release=0.08))
    write("imp_death", growl(1.0, lambda t: 380 * decay(t, 1.6) + 70, 29, 0.4, 36, release=0.45))
    fire = soften(noise(0.6, 0.6, 0, 37), 0.2)
    write("imp_shoot", [v * env(i / RATE, 0.6, 0.05, 0.35) for i, v in enumerate(fire)])
    # pinky: a snort, a squeal, a bite
    write("pinky_say", growl(0.7, lambda t: 70 + 25 * math.sin(t * 14), 11, 0.55, 38))
    write("pinky_hurt", growl(0.35, lambda t: 300 - 120 * t, 19, 0.3, 39, attack=0.01, release=0.1))
    write("pinky_death", growl(1.2, lambda t: 260 * decay(t, 1.3) + 45, 13, 0.45, 40, release=0.5))
    write("pinky_attack", mix((0, 1.0, noise(0.12, 0.6, 30, 41)), (0, 1.0, thump(0.25, 160, 60, 14)),
                              (0.08, 0.7, click(42, 0.04))))
    # gazer: a wet gurgle, an orb
    write("gazer_say", tone(1.0, lambda t: 110 + 30 * math.sin(t * 6), shape="sine", attack=0.1, release=0.3,
                            vib=0.15, vib_hz=13))
    write("gazer_hurt", growl(0.35, lambda t: 230 - 90 * t, 27, 0.2, 43, attack=0.01, release=0.1))
    write("gazer_death", mix((0, 1.0, growl(1.3, lambda t: 200 * decay(t, 1.0) + 50, 9, 0.3, 44, release=0.6)),
                             (0.3, 0.6, noise(1.0, 0.2, 3, 45))))
    write("gazer_shoot", mix((0, 1.0, tone(0.35, lambda t: 700 * decay(t, 7) + 150, vib=0.2, vib_hz=25, fall=5)),
                             (0, 0.4, soften(noise(0.35, 0.5, 8, 46), 0.2))))
    # the Guardian: deep, two voices a fifth apart, a heavy bolt
    deep = lambda length, f, seed, **k: mix((0, 1.0, growl(length, f, 7, 0.3, seed, **k)),
                                           (0, 0.6, growl(length, lambda t: f(t) * 1.5, 7, 0.2, seed + 100, **k)))
    write("guardian_say", deep(1.5, lambda t: 48 + 6 * math.sin(t * 3), 47, attack=0.2, release=0.5))
    write("guardian_hurt", deep(0.45, lambda t: 90 - 30 * t, 48, attack=0.02, release=0.15))
    write("guardian_death", mix((0, 1.0, deep(2.5, lambda t: 80 * decay(t, 0.7) + 25, 49, release=1.0)),
                                (0.2, 0.8, noise(2.2, 0.1, 1.5, 50))))
    write("guardian_shoot", mix((0, 1.0, tone(0.45, lambda t: 160 + 900 * decay(t, 9), shape="saw", fall=5)),
                                (0, 0.8, thump(0.4, 100, 40, 7))))
    # The blows of those that shoot (core.mob_close): a rifle's butt, a
    # claw, a bite.
    write("ghoul_attack", mix((0, 1.0, thump(0.2, 150, 60, 16)), (0.01, 0.6, click(51, 0.03))))
    write("imp_attack", mix((0, 1.0, soften(noise(0.18, 0.7, 20, 52), 0.4)), (0.05, 0.7, thump(0.15, 200, 80, 20))))
    write("gazer_attack", mix((0, 1.0, thump(0.2, 120, 50, 14)), (0.0, 0.8, click(53, 0.05)),
                              (0.05, 0.5, growl(0.3, lambda t: 160 - 60 * t, 21, 0.3, 54, attack=0.01, release=0.1))))
    # the harrower: a dry rattle of a voice, a hiss before the darts go
    write("harrower_say", mix((0, 1.0, growl(1.0, lambda t: 130 + 25 * math.sin(t * 5), 61, 0.6, 55, release=0.35)),
                              (0.1, 0.5, noise(0.8, 0.5, 4, 56))))
    write("harrower_hurt", growl(0.3, lambda t: 260 - 100 * t, 53, 0.5, 57, attack=0.01, release=0.1))
    write("harrower_death", mix((0, 1.0, growl(1.4, lambda t: 220 * decay(t, 1.1) + 50, 41, 0.55, 58, release=0.6)),
                                (0.4, 0.7, noise(1.0, 0.4, 3, 59)), (0.5, 0.6, click(60, 0.05)), (0.65, 0.5, click(62, 0.05))))
    write("harrower_attack", mix((0, 1.0, soften(noise(0.15, 0.6, 18, 63), 0.3)), (0.06, 1.0, thump(0.22, 180, 55, 14)),
                                 (0.06, 0.6, click(64, 0.04))))
    write("harrower_shoot", mix((0, 0.9, noise(0.5, 0.75, 7, 65)),
                                (0, 0.8, tone(0.5, lambda t: 260 + 700 * (t / 0.5), shape="saw", fall=4)),
                                (0.12, 0.7, thump(0.3, 120, 50, 10))))



def guardian_steel():
    """The Guardian's steel: a footfall, the rack's alarm and its missiles."""
    # A footfall: the hoof's thud, a clank of plate on plate, a hydraulic hiss
    # and a servo whine that falls.
    write("guardian_step", mix((0, 1.0, thump(0.35, 120, 38, 9)),
                               (0.01, 0.7, soften(noise(0.12, 0.9, 30, 70), 0.6)),
                               (0.02, 0.5, tone(0.18, lambda t: 1250 - 500 * t, shape="square", fall=18)),
                               (0.06, 0.35, soften(noise(0.3, 0.8, 10, 71), 0.3)),
                               (0.08, 0.3, tone(0.3, lambda t: 520 - 380 * t / 0.3, shape="saw",
                                                attack=0.02, release=0.1))))
    # The rack going up: an alarm of two notes three times, a heavy unlocking,
    # a servo climbing.
    beeps = [(i * 0.24, 0.5, tone(0.11, lambda t, f=(880 if i % 2 == 0 else 660): f, shape="square",
                                   attack=0.005, release=0.02)) for i in range(6)]
    write("guardian_super", mix(*beeps, (0.0, 0.8, tone(1.4, lambda t: 90 + 300 * (t / 1.4) ** 2, shape="saw",
                                                         attack=0.1, release=0.2)),
                                (0.05, 0.9, thump(0.4, 100, 40, 6)), (0.3, 0.6, click(72, 0.06)),
                                (0.35, 0.6, click(73, 0.06))))
    # One missile leaving its tube: a pop and a rushing hiss.
    write("guardian_missile", mix((0, 0.8, thump(0.15, 220, 80, 20)),
                                  (0.0, 1.0, soften(noise(0.6, 0.85, 5, 74), 0.5)),
                                  (0.0, 0.3, tone(0.5, lambda t: 300 + 900 * t, shape="saw", fall=4))))
    write("missile_boom", mix((0, 1.0, noise(0.9, 0.2, 5, 75)), (0, 1.0, thump(0.8, 110, 35, 5)),
                              (0.02, 0.5, click(76, 0.05))))


if __name__ == "__main__":
    guns()
    world()
    demons()
    guardian_steel()
