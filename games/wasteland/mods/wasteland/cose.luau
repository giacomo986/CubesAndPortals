--!strict
-- What the enemies of this world carry, drag and hang from, which are no
-- creatures: a coffin, a rope, a chain, a flame. Said from here to every
-- player's machine, where scena.luau draws them. Each has a key; said again it
-- moves there, and what nothing says any more goes by itself.
local C = {}

type Said = { text: string, at: number, sent: string }
local all: { [string]: Said } = {}
local clock = 0.0
local AGAIN = 2.0                -- seconds: for whoever has come in since

local function say(key: string, text: string)
    local s = all[key]
    if s == nil then
        s = { text = "", at = -9, sent = "" }
        all[key] = s
    end
    s.text = text
end

-- A model, there: its length (-z in its file) turned by yaw, all in radians.
-- To the millimetre: at a walk a tick is a few centimetres, and one rounded off was a third of its pace.
function C.thing(key: string, model: string, x: number, y: number, z: number, yaw: number?, pitch: number?, roll: number?, scale: number?)
    say(key, string.format("cosa\t%s\t%s\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%.2f", key, model, x, y, z, yaw or 0, pitch or 0, roll or 0, scale or 1))
end
-- An end of a line: on a creature, `up` over its feet and `ahead` towards x, z; or a place.
function C.on(id: number, up: number, ax: number?, az: number?): string
    return string.format("m,%d,%.2f,%.2f,%.2f", id, up, ax or 0, az or 0)
end
function C.at(x: number, y: number, z: number): string return string.format("p,%.2f,%.2f,%.2f", x, y, z) end
-- Lengths of a model from one end to the other, `each` long, hanging `sag` in the middle.
function C.line(key: string, model: string, a: string, b: string, each: number, sag: number?, scale: number?)
    say(key, string.format("filo\t%s\t%s\t%s\t%s\t%.2f\t%.2f\t%.2f", key, model, a, b, each, sag or 0, scale or 1))
end
-- A light on a creature, or a place.
function C.light(key: string, where: string, size: number, r: number, g: number, b: number)
    say(key, string.format("luce\t%s\t%s\t%.2f\t%d\t%d\t%d", key, where, size, r, g, b))
end
-- The ground a pair is about to sweep, red: ahead of the two of them, that way, so long and so wide to a side.
function C.lane(key: string, a: number, b: number, way: number, long: number, wide: number)
    say(key, string.format("corsia\t%s\t%d\t%d\t%.2f\t%.1f\t%.2f", key, a, b, way, long, wide))
end
-- And a round of it; `on` once it has begun.
function C.ring(key: string, x: number, y: number, z: number, r: number, on: boolean)
    say(key, string.format("tondo\t%s\t%.2f\t%.2f\t%.2f\t%.2f\t%d", key, x, y, z, r, if on then 1 else 0))
end
function C.drop(key: string)
    if all[key] then
        all[key] = nil
        core.net.send(0, "via\t" .. key)
    end
end
-- Everything whose key begins so.
function C.clear(stem: string)
    for key in all do if string.sub(key, 1, #stem) == stem then C.drop(key) end end
end
-- What happens once: "onda" a ring that goes out over the ground as fast as it is said, "zampillo", "fiammata", "scoppio", "polvere", "riflesso".
function C.burst(kind: string, x: number, y: number, z: number, a: number?, b: number?, c: number?)
    core.net.send(0, string.format("colpo_\t%s\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f", kind, x, y, z, a or 0, b or 0, c or 0))
end
function C.step(dt: number)
    clock += dt
    for _, s in all do
        if s.text ~= s.sent or clock - s.at > AGAIN then
            s.sent, s.at = s.text, clock
            core.net.send(0, s.text)
        end
    end
end

-- The way a model must be turned to point from one place to the other: yaw, pitch.
function C.towards(dx: number, dy: number, dz: number): (number, number)
    return math.atan2(-dx, -dz), math.atan2(dy, math.max(math.sqrt(dx * dx + dz * dz), 0.001))
end

return C
