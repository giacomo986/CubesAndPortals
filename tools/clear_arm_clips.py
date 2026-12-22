#!/usr/bin/env python3
"""Takes the left arm out of the body in the clips of work and of sleep.

    tools/clear_arm_clips.py            (every body of the repository)
    tools/clear_arm_clips.py FILE.gltf ...

In "chop", "mine" and "dig" the left arm went to the tool all but straight, and
the short way was through the chest. Here both arms are given again: the two
hands on the handle, the elbows outside, the tool swung as it was -- worked out
on the bodies themselves, thin and stout, and kept in work_arm_clips.json. In
"sleep" the left arm lay across the inside of the belly: it hangs now as the
right one does, turned over.

Twelve more are the player's alone: the slides, the backflip, the cart, two
cuts of the sword, the pistol, the sniper and the launcher. There the arms stay
near where they were and are turned by as much as takes them out, on the robot
and on the four skins that borrow its clips (player_arm_clips.json: for each
time, a turn of the right upper arm, a bend of its elbow, and the left's). A
hand that holds a gun keeps the aim it had.

The robot has its own three, and with them its shovel the right way round: run
this after turn_tool_clips.py and make_fight_clips.py. The robot in armour
(robot_knight) has wider arms, on which these keys are no better than its own:
only its sleep is done.

Keys are written over the old ones where they fit, so that a .bin does not
grow. A clip done is marked in its extras and left alone the second time.
"""
import glob
import json
import math
import os
import struct
import sys

from turn_tool_clips import ROOT, Model, inv, mul

HERE = os.path.dirname(os.path.abspath(__file__))
SIDE = ("upper_arm", "forearm", "hand")


def at(times, keys, t):
    k = max([i for i, x in enumerate(times) if x <= t + 1e-6] or [0])
    if k + 1 >= len(times):
        return keys[-1]
    f = min(max((t - times[k]) / (times[k + 1] - times[k]), 0.0), 1.0)
    a, b = keys[k], keys[k + 1]
    if sum(x * y for x, y in zip(a, b)) < 0:
        b = [-x for x in b]
    q = [x * (1 - f) + y * f for x, y in zip(a, b)]
    n = math.sqrt(sum(x * x for x in q))
    return [x / n for x in q]


def turn(v):
    a = math.sqrt(sum(c * c for c in v))
    return (0.0, 0.0, 0.0, 1.0) if a < 1e-9 else (*(c / a * math.sin(a / 2) for c in v), math.cos(a / 2))


def between(times, rows, t):
    k = max([i for i, x in enumerate(times) if x <= t + 1e-6] or [0])
    if k + 1 >= len(times):
        return rows[-1]
    f = min(max((t - times[k]) / (times[k + 1] - times[k]), 0.0), 1.0)
    return [x * (1 - f) + y * f for x, y in zip(rows[k], rows[k + 1])]


class Arms(Model):
    def users(self, accessor):
        return sum(s["output"] == accessor for c in self.doc["animations"] for s in c["samplers"])

    def give(self, clip, name, times, keys, clock):
        """The bone's turns, taken at the times of the accessor `clock`."""
        bone = self.node[name]
        s = self.sampler(clip, bone)
        if s is None:
            sys.exit(f"{self.path}: {clip['name']} does not turn {name}")
        had = self.rows(s["output"], 4)
        if all(abs(sum(x * y for x, y in zip(p, q))) > 0.99999 for p in had for q in keys):
            return      # as it was, and still
        ticks = [t for t, in self.rows(clock, 1)]
        new = [at(times, keys, t - ticks[0] + times[0]) for t in ticks]
        a = self.doc["accessors"][s["output"]]
        v = self.doc["bufferViews"][a["bufferView"]]
        if (s["input"] == clock and a["componentType"] == 5126 and self.users(s["output"]) == 1
                and a.get("byteOffset", 0) == 0 and "byteStride" not in v and a["count"] == len(new)
                and sum(x.get("bufferView") == a["bufferView"] for x in self.doc["accessors"]) == 1):
            for i, q in enumerate(new):
                struct.pack_into("<4f", self.bins[v["buffer"]], v.get("byteOffset", 0) + 16 * i, *q)
            self.touched.add(v["buffer"])
        else:
            self.put(clip, bone, new, clock)

    def turned_over(self, clip):
        """The left arm as the right one is."""
        for part in SIDE:
            s = self.sampler(clip, self.node[part + "_R"])
            if s is None:
                continue
            keys = [(x, -y, -z, w) for x, y, z, w in self.rows(s["output"], 4)]
            self.give(clip, part + "_L", [t for t, in self.rows(s["input"], 1)], keys, s["input"])

    def eased(self, clip, way):
        """Both arms turned by what `way` says, each hand with keys of its own as it was."""
        for side, first in (("_R", 0), ("_L", 4)):
            had, new = {}, {}
            for part in SIDE:
                s = self.sampler(clip, self.node[part + side])
                if s is None:
                    still = tuple(self.doc["nodes"][self.node[part + side]].get("rotation", (0, 0, 0, 1)))
                    had[part] = None, [0.0], [still]
                else:
                    had[part] = s["input"], [t for t, in self.rows(s["input"], 1)], self.rows(s["output"], 4)
            zero = had["upper_arm"][1][0]

            def turned(part, t):
                by = between(way["t"], way["turn"], t - zero)[first:first + 4]
                q = at(had[part][1], had[part][2], t)
                return mul(q, turn(by[:3] if part == "upper_arm" else (by[3], 0.0, 0.0)))
            for part in SIDE[:2]:
                new[part] = [turned(part, t) for t in had[part][1]]
            if had["forearm"][0] is None and any(abs(row[first + 3]) > 1e-3 for row in way["turn"]):
                self.add(clip, part + side, had["upper_arm"][0])
                had["forearm"] = had["upper_arm"][0], had["forearm"][1], had["forearm"][2]
                new["forearm"] = [mul(had["forearm"][2][0], turn((between(way["t"], way["turn"], t - zero)[first + 3], 0.0, 0.0)))
                                  for t in had["upper_arm"][1]]
            if clip["name"] == "spin_slash" and side == "_R":       # the blade level, as it was
                self.add(clip, "hand_R", had["upper_arm"][0])
                had["hand"] = had["upper_arm"][0], had["hand"][1], had["hand"][2]
            if clip["name"] == "spin_slash" and side == "_R" or len(had["hand"][1]) == len(had["upper_arm"][1]) > 2:
                new["hand"] = []
                for t in had["upper_arm"][1]:
                    was = mul(at(*had["upper_arm"][1:], t), at(*had["forearm"][1:], t))
                    now = mul(turned("upper_arm", t), turned("forearm", t))
                    new["hand"].append(mul(inv(now), mul(was, at(*had["hand"][1:], t))))
            for part, keys in new.items():
                if had[part][0] is not None:
                    self.give(clip, part + side, had[part][1] if len(had[part][1]) == len(keys) else had["upper_arm"][1], keys, had[part][0])

    def add(self, clip, name, clock):
        """A channel for a bone the clip left still."""
        clip["samplers"].append({"input": clock, "output": self.sampler(clip, self.node["upper_arm" + name[-2:]])["output"],
                                 "interpolation": "LINEAR"})
        clip["channels"].append({"sampler": len(clip["samplers"]) - 1, "target": {"node": self.node[name], "path": "rotation"}})


def main(files):
    player = json.load(open(os.path.join(HERE, "player_arm_clips.json")))
    work = json.load(open(os.path.join(HERE, "work_arm_clips.json")))
    seen = set()
    for f in files:
        f = os.path.realpath(f)
        kind = os.path.basename(f)
        text = open(f).read()
        if f in seen or '"animations"' not in text or '"upper_arm_L"' not in text:
            continue
        seen.add(f)
        m = Arms(f)
        mine = work["robot" if kind == "robot.gltf" else "pepe" if kind.startswith("pepe") else "people"]
        did = []
        for clip in m.doc["animations"]:
            name = clip.get("name")
            if clip.get("extras", {}).get("arms"):
                continue
            if name in mine and kind != "robot_knight.gltf":
                clock = m.sampler(clip, m.node["upper_arm_L"])["input"]
                for bone, keys in mine[name]["bones"].items():
                    m.give(clip, bone, mine[name]["times"], keys, clock)
                if name == "dig":
                    clip.setdefault("extras", {})["wrist"] = True
            elif name in player and kind == "robot.gltf":
                m.eased(clip, player[name])
            elif name == "sleep":
                m.turned_over(clip)
            else:
                continue
            clip.setdefault("extras", {})["arms"] = True
            did.append(name)
        if did:
            m.save()
            print(os.path.relpath(f, os.path.realpath(ROOT)), " ".join(did))


if __name__ == "__main__":
    main(sys.argv[1:] or sorted(glob.glob(f"{ROOT}/mods/*/*.gltf") + glob.glob(f"{ROOT}/games/*/mods/*/*.gltf")))
