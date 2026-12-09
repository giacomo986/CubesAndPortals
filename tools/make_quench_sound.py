#!/usr/bin/env python3
# The hiss of water meeting lava (mods/lakes: quench.ogg), synthesised: steam
# through a narrow band of noise that bursts and dies in under a second, with
# a few pops of the rock setting. Needs ffmpeg. Run from anywhere:
#
#   python3 tools/make_quench_sound.py
import math
import os
import random
import struct
import subprocess
import tempfile
import wave

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mods", "lakes")
RATE = 44100
LENGTH = 0.9

rng = random.Random(7)
n = int(RATE * LENGTH)
out = []
lo = hi = 0.0
for i in range(n):
    t = i / RATE
    # Up in 15 ms, then down: a burst of steam.
    env = min(1.0, t / 0.015) * math.exp(-t * 4.5)
    x = rng.uniform(-1.0, 1.0)
    # A band-pass made of two one-pole filters: the hiss sits high, 2-7 kHz.
    hi += 0.55 * (x - hi)
    lo += 0.06 * (hi - lo)
    s = (hi - lo) * env * 1.4
    out.append(s)
# Pops: short clicks of the crust, fewer as it cools.
for k in range(9):
    at = int(RATE * (0.03 + rng.random() ** 1.6 * 0.7))
    amp = 0.5 * (1.0 - at / n)
    for j in range(int(RATE * 0.004)):
        if at + j < n:
            out[at + j] += amp * math.exp(-j / (RATE * 0.0008)) * (1 if j % 2 == 0 else -1)
peak = max(abs(s) for s in out)
out = [s / peak * 0.7 for s in out]   # -3 dBFS, under the clipping edge

with tempfile.TemporaryDirectory() as tmp:
    wav = os.path.join(tmp, "s.wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32000)) for s in out))
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "4",
                    os.path.join(OUT, "quench.ogg")], check=True)
print("mods/lakes/quench.ogg")
