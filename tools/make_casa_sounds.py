#!/usr/bin/env python3
# The house's sounds (games/casa) and its door's, seen from the worlds of blocks (mods/miccia/bracciale.luau). Needs numpy,
# soundfile and ffmpeg.
#   uv run --no-project --with numpy --with soundfile python tools/make_casa_sounds.py
import os, subprocess, numpy as np, soundfile as sf
sr = 48000; r = np.random.default_rng(23); TOP = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
MICCIA, CASA = os.path.join(TOP, 'mods', 'miccia'), os.path.join(TOP, 'games', 'casa', 'mods', 'casa')
def times(secs): return np.arange(int(sr * secs)) / sr
def band(x, lo, hi):
    f = np.fft.rfft(x); w = np.fft.rfftfreq(len(x), 1 / sr); f *= 1 / (1 + (lo / np.maximum(w, 1)) ** 6) / (1 + (w / hi) ** 6); return np.fft.irfft(f, len(x))
def noise(t, lo, hi): x = band(r.normal(size=len(t)), lo, hi); return x / x.std() * .25
def smooth(x, a, b): x = np.clip((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x)
def ring(t, modes): return sum(g * np.sin(2 * np.pi * f * t + p) * np.exp(-t * d) for f, d, g, p in modes)
def put(out, at, x):
    k = int(sr * at); m = min(len(x), len(out) - k); out[k:k + m] += x[:m]
def write(where, name, out, gain, loop=False):
    n = len(out)
    if not loop: out = out * np.minimum(1, (n - np.arange(n)) / (sr * .04))
    out = out / np.abs(out).max() * gain; to = os.path.join(where, name)
    sf.write(to + '.wav', out.astype('float32'), sr)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', to + '.wav', '-ac', '1', '-c:a', 'libvorbis', '-q:a', '5', to + '.ogg'], check=True); os.remove(to + '.wav')
def latch(hard):                                     # brass in a wooden door
    t = times(.22); x = ring(t, [(2350, 70, .5, 0), (3710, 95, .35, 1), (1240, 60, .4, 2), (5200, 130, .2, 0)]) + noise(t, 900, 6000) * np.exp(-t * 190) * 1.6
    return (x + ring(t, [(168, 34, .9, 0), (262, 40, .5, 1), (412, 52, .3, 0)]) * hard) * np.minimum(t / .0008, 1)
def wood(t, hard): return (ring(t, [(74, 13, 1, 0), (121, 18, .7, .5), (203, 24, .5, 1), (331, 32, .3, 0), (540, 45, .15, 2)]) + noise(t, 80, 900) * np.exp(-t * 48) * 1.3) * hard * np.minimum(t / .001, 1)
def creak(secs, f0, f1):                             # a hinge: it sticks and slips, quicker and slower
    t = times(secs); f = f0 + (f1 - f0) * smooth(t, 0, secs) + 7 * np.sin(2 * np.pi * 1.7 * t + 1) + 3 * np.sin(2 * np.pi * 4.3 * t); x = np.zeros(len(t)); at = 0.0
    while at < secs - .03:
        k = min(int(at * sr), len(t) - 1); u = times(.028); put(x, at, ring(u, [(610, 130, .8, 0), (985, 160, .6, 1), (1530, 210, .4, 2), (2480, 260, .2, 0)]) * r.uniform(.6, 1)); at += 1 / max(f[k], 5) * r.uniform(.93, 1.07)
    return x * np.sin(np.pi * np.clip(t / secs, 0, 1)) ** .6
out = np.zeros(int(sr * 1.5)); put(out, .0, latch(.5)); put(out, .11, latch(.25) * .5); put(out, .2, creak(1.0, 34, 62) * .20); write(MICCIA, 'porta_apre', out, .7)
out = np.zeros(int(sr * 1.0)); put(out, .0, creak(.34, 60, 85) * .16); t = times(.6); put(out, .33, wood(t, 1.0)); put(out, .345, latch(.6) * .7); write(MICCIA, 'porta_chiude', out, .75)
# the lever: a heavy switch of brass, and a spring in it
out = np.zeros(int(sr * .55)); put(out, 0, latch(.4) * .35); put(out, .07, latch(1.2)); t = times(.4); put(out, .072, wood(t, .55) + ring(t, [(890, 11, .10, 0), (1335, 14, .07, 1)])); write(CASA, 'leva', out, .7)
# the wall clock: two seconds of it, a tick and a tock
out = np.zeros(sr * 2)
for at, f in ((.0, 1.0), (1.0, .88)):
    t = times(.09); put(out, at + .001, (ring(t, [(1980 * f, 120, .6, 0), (3140 * f, 170, .5, 1), (870 * f, 90, .5, 0), (4700 * f, 220, .3, 2)]) + noise(t, 1500, 7000) * np.exp(-t * 420)) * np.minimum(t / .0006, 1))
write(CASA, 'orologio', out, .5, True)
# the refrigerator, on its own in the corner: four seconds that join
t = times(4.0); f = [(50, .9), (100, 1), (150, .35), (200, .42), (300, .2), (400, .12), (600, .05)]
out = sum(g * np.sin(2 * np.pi * h * t + i) for i, (h, g) in enumerate(f)); x = np.fft.rfft(r.normal(size=len(t))); w = np.fft.rfftfreq(len(t), 1 / sr); x *= 1 / (1 + (90 / np.maximum(w, 1)) ** 4) / (1 + (w / 900) ** 3); x = np.fft.irfft(x, len(t)); out += x / x.std() * .5
write(CASA, 'frigo', out, .4, True)
