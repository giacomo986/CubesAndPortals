#!/usr/bin/env python3
"""The kart's engine: two loops cut from generated recordings of a two-stroke.

The sources are ElevenLabs sound effects (eleven_text_to_sound_v3, 2026-12-06,
free plan: not for commercial use, see TODO.md), kept outside the repository
in ~/dev/CubesAndPortals-extra/sound/elevenlabs:

- minimo_2.mp3, "Two-stroke racing go-kart engine idling, uneven burbling
  tick-over, close-mic, seamless loop": engine_idle.ogg, 0.5 .. 5.0 s.
- medio_3.mp3, "Two-stroke racing go-kart engine at steady medium revs, buzzy
  ring-ding exhaust, close-mic, seamless loop": engine_drive.ogg, 1.0 .. 7.0 s.

Each piece is made to go round by fading its last FADE seconds into its start
(equal power), and both are brought to one loudness (LEVEL dBFS rms), so
track_game's MOTOR sets how loud they play. A pure-Python synthesis came
before (git log of this file); Giacomo found it "troppo sintetico".

    tools/make_kart_engine.py [SOURCE_DIR]
"""
import math
import os
import shutil
import struct
import subprocess
import sys

from make_loop_sounds import RATE, ROOT, write

SOURCE = os.path.expanduser("~/dev/CubesAndPortals-extra/sound/elevenlabs")
PIECES = (("engine_idle", "minimo_2.mp3", 0.5, 5.0), ("engine_drive", "medio_3.mp3", 1.0, 7.0))
FADE = 0.5
LEVEL = -20.0


def load(path):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "s16le", "-ac", "1",
                          "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
    return [v / 32768.0 for v in struct.unpack("<%dh" % (len(raw) // 2), raw)]


def piece(samples, start, end):
    """samples[start .. end] (seconds) going round: the FADE after `end` laid over the start."""
    a, b, f = int(start * RATE), int(end * RATE), int(FADE * RATE)
    body, tail = samples[a:b], samples[b:b + f]
    for i in range(min(f, len(tail))):
        t = i / f
        body[i] = body[i] * math.sin(t * math.pi / 2) + tail[i] * math.cos(t * math.pi / 2)
    rms = math.sqrt(sum(v * v for v in body) / len(body)) or 1.0
    gain = 10 ** (LEVEL / 20) / rms
    peak = max(abs(v) for v in body) * gain
    if peak > 0.98:
        gain *= 0.98 / peak
    return [v * gain for v in body]


if __name__ == "__main__":
    src = sys.argv[1] if len(sys.argv) > 1 else SOURCE
    for name, file, start, end in PIECES:
        first = os.path.join(ROOT, "games", "track", "mods", "track_core", name + ".ogg")
        loop = piece(load(os.path.join(src, file)), start, end)
        write(loop, first, level=max(abs(v) for v in loop))   # as it is: LEVEL already set it
        copy = os.path.join(ROOT, "games", "inferno", "mods", "inferno_track", name + ".ogg")
        if os.path.lexists(copy):
            os.unlink(copy)
        shutil.copyfile(first, copy)
        print("wrote", os.path.relpath(first, ROOT), "and", os.path.relpath(copy, ROOT))
