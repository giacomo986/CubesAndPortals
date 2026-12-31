#!/usr/bin/env python3
"""The kart that goes off with nobody on it (mods/miccia, pista.luau): the way it takes, and its wheels.

    tools/make_kart_via.py          (needs nothing but Python)

It is driven here as a car is: the rear axle goes along the line, nose first, and never sideways; how far the front
wheels are turned is what the bend asks for; and every wheel rolls the way it has gone. Out of the bay before the line,
between who is there and who watches, round to the right, and round the corner to the left -- the wrong way about the
loop (track_core's own measures: the bay x 24 .. 36, the road seven wide about x 20 and z 20).

Written: mods/miccia/kart_via.luau, a place every STEP metres; and games/track/mods/track_core/kart_via.gltf, the
track's own kart (its .bin is that one's) with one clip, "via", whose time is the metres gone over 10.
"""
import json
import math
import os
import struct
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from turn_tool_clips import mul  # noqa: E402

CORE = f"{ROOT}/games/track/mods/track_core/"
SCALE, FRONT, REAR = 1.3264554738998413, .55, .50        # of the rig; and its axles from the middle, unscaled
BASE, BACK = (FRONT + REAR) * SCALE, REAR * SCALE
START = (34.6, 12.9)                                      # its middle, nose to +z
LANE_Z, LANE_X, END_Z = 18.4, 19.7, 78.0                  # along the straight, then along the next; and gone
BENDS = ((.30, 1.2), (-.18, 1.6))                         # how sharp (1/m, + to the right), and metres to turn the wheel
DS, STEP, KEY = .01, .5, .25


def bend(sharp, ramp):
    """A quarter turn: the wheel turned, held, and straightened."""
    hold = math.pi / 2 / abs(sharp) - ramp
    n = round((hold + 2 * ramp) / DS)
    out = [sharp * min(1, (i + .5) * DS / ramp, (hold + 2 * ramp - (i + .5) * DS) / ramp) for i in range(n)]
    k = math.pi / 2 / abs(sum(out) * DS)
    return [c * k for c in out]


def drive(curves):
    """The rear axle's x, z and heading (0 is +z, a turn to the right less) after each centimetre."""
    x, z, h = START[0], START[1] - BACK, 0.0
    out = [(x, z, h, 0.0)]
    for c in curves:
        h -= c * DS
        x, z = x + math.sin(h) * DS, z + math.cos(h) * DS
        out.append((x, z, h, c))
    return out


def way():
    first, second = bend(*BENDS[0]), bend(*BENDS[1])
    ahead = drive(first)[-1][1] - (START[1] - BACK)
    straight = [0.0] * round((LANE_Z - (START[1] - BACK) - ahead) / DS)
    x1 = drive(straight + first)[-1][0]
    along = x1 - drive(straight + first + second)[-1][0]
    middle = [0.0] * round((x1 - along - LANE_X) / DS)
    done = straight + first + middle + second
    done += [0.0] * round((END_Z - BACK - drive(done)[-1][1]) / DS)
    if not straight or not middle:
        sys.exit("no room for the bends")
    marks = [len(straight), len(straight + first), len(straight + first + middle), len(straight + first + middle + second)]
    return drive(done), [m * DS for m in marks]


def about_y(a):
    return (0.0, math.sin(a / 2), 0.0, math.cos(a / 2))


def radius(doc, data, joint):
    """Of a wheel: half how high what hangs from that bone is."""
    skin = doc["skins"][0]["joints"].index(joint)
    low, high = 9.0, -9.0

    def rows(i, n, kind, size):
        a = doc["accessors"][i]
        v = doc["bufferViews"][a["bufferView"]]
        at, step = v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride", n * size)
        return [struct.unpack_from(f"<{n}{kind}", data, at + step * k) for k in range(a["count"])]
    for mesh in doc["meshes"]:
        for p in mesh["primitives"]:
            t = p["attributes"]
            kind, size = {5121: ("B", 1), 5123: ("H", 2)}[doc["accessors"][t["JOINTS_0"]]["componentType"]]
            for at, j in zip(rows(t["POSITION"], 3, "f", 4), rows(t["JOINTS_0"], 4, kind, size)):
                if j[0] == skin:
                    low, high = min(low, at[1]), max(high, at[1])
    return (high - low) / 2


def main():
    at, marks = way()
    long = (len(at) - 1) * DS
    rows = []
    for i in [*range(0, len(at), round(STEP / DS)), len(at) - 1]:
        x, z, h, _ = at[i]
        # Its middle; and as core.render.model turns a model, whose nose is to -z.
        rows.append((x + math.sin(h) * BACK, z + math.cos(h) * BACK, h + math.pi))
    with open(f"{ROOT}/mods/miccia/kart_via.luau", "w") as f:
        f.write("--!strict\n-- Written by tools/make_kart_via.py: do not edit. The way of the kart with nobody on it, its middle and its yaw every\n"
                f"-- `step` metres, `long` in all; `bends`: how far along each bend begins and ends.\nreturn {{\n    step = {STEP}, long = {long:.2f}, bends = {{ {', '.join(f'{m:.2f}' for m in marks)} }},\n    way = {{\n")
        for k in range(0, len(rows), 6):
            f.write("        " + " ".join(f"{{ {x:.3f}, {z:.3f}, {y:.4f} }}," for x, z, y in rows[k:k + 6]) + "\n")
        f.write("    } :: { { number } },\n}\n")

    with open(f"{CORE}track_core_kart.gltf") as f:
        doc = json.load(f)
    with open(f"{CORE}track_core_kart.bin", "rb") as f:
        geometry = f.read()
    node = {n.get("name"): i for i, n in enumerate(doc["nodes"])}
    data = bytearray()

    def view(raw, count, kind, **more):
        doc["bufferViews"].append({"buffer": 1, "byteOffset": len(data), "byteLength": len(raw)})
        data.extend(raw)
        doc["accessors"].append({"bufferView": len(doc["bufferViews"]) - 1, "componentType": 5126, "count": count, "type": kind, **more})
        return len(doc["accessors"]) - 1
    keys = [*range(0, len(at), round(KEY / DS)), len(at) - 1]
    when = view(struct.pack(f"<{len(keys)}f", *(i * DS / 10 for i in keys)), len(keys), "SCALAR", min=[0.0], max=[keys[-1] * DS / 10])
    channels, samplers = [], []

    def turns(name, angle):
        rest = tuple(doc["nodes"][node[name]].get("rotation", (0, 0, 0, 1)))
        raw = b"".join(struct.pack("<4f", *mul(rest, about_y(angle(i)))) for i in keys)
        samplers.append({"input": when, "output": view(raw, len(keys), "VEC4"), "interpolation": "LINEAR"})
        channels.append({"sampler": len(samplers) - 1, "target": {"node": node[name], "path": "rotation"}})
    # Each about its own upright or its own axle, as the client turns those of a kart that is driven (wheel_pose).
    steer = [math.atan(BASE * c) for *_, c in at]
    for w in ("steer_FL", "steer_FR"):
        turns(w, lambda i: -steer[i])
    turns("steering_wheel", lambda i: -steer[i] * 3)
    for w in ("wheel_FL", "wheel_FR", "wheel_RL", "wheel_RR"):
        r = radius(doc, geometry, node[w])
        print(w, "radius %.3f" % r)
        # The front ones go a little farther round a bend, as they do.
        gone, roll = 0.0, [0.0]
        for i in range(1, len(at)):
            gone += DS / (math.cos(steer[i]) if w[6] == "F" else 1)
            roll.append(gone / r)
        turns(w, lambda i: -roll[i])
    doc["animations"] = [{"name": "via", "channels": channels, "samplers": samplers}]
    doc["buffers"].append({"uri": "kart_via.bin", "byteLength": len(data)})
    with open(f"{CORE}kart_via.bin", "wb") as f:
        f.write(data)
    with open(f"{CORE}kart_via.gltf", "w") as f:
        json.dump(doc, f, separators=(",", ":"))
    print("%.1f m, bends at %s, wheels turned up to %.0f and %.0f degrees, %d keys, %d bytes" % (
        long, marks, math.degrees(max(steer)), math.degrees(-min(steer)), len(keys), len(data)))


if __name__ == "__main__":
    main()
