#!/usr/bin/env python3
"""The poolrooms' air (games/backrooms): an 8 s bed of water lapping at tile,
far drips with a long tiled echo and the low breath of a pump, played again as
it ends like Level 0's hum. Built from tools/make_fps_sounds.py's helpers,
peak -3 dBFS, seeded.

    tools/make_pool_sounds.py    # writes games/backrooms/mods/backrooms/pool_air.ogg
"""
import math
import os
import random

import make_fps_sounds as m

m.OUT = os.path.join(os.path.dirname(__file__), "..", "games", "backrooms", "mods", "backrooms")
L = 8.0


def lap():
    """Low noise rising and falling, slow and uneven: water against an edge."""
    s = m.soften(m.noise(L, 0.3, 0, 60), 0.04)
    return [v * (0.55 + 0.45 * math.sin(2 * math.pi * 0.37 * i / m.RATE) *
                 math.sin(2 * math.pi * 0.11 * i / m.RATE + 1)) for i, v in enumerate(s)]


def drip(f):
    """A drop, and the room giving it back: four echoes, each fainter."""
    one = m.tone(0.12, lambda t: f * (1 + 0.6 * m.decay(t, 40)), fall=35)
    return m.mix(*[(k * 0.17, 0.5 ** k, one) for k in range(5)])


def air():
    rnd = random.Random(61)
    parts = [(0, 1.0, lap()), (0, 0.35, m.tone(L, lambda t: 55, vib=0.02, vib_hz=0.3, attack=0.5, release=0.5))]
    for _ in range(5):
        parts.append((rnd.uniform(0.3, L - 1.2), rnd.uniform(0.25, 0.5), drip(rnd.uniform(900, 1700))))
    s = m.mix(*parts)[:int(L * m.RATE)]
    return [v * m.env(i / m.RATE, L, 0.6, 0.6) for i, v in enumerate(s)]


if __name__ == "__main__":
    m.write("pool_air", air())
