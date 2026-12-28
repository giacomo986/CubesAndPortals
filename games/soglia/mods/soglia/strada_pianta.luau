--!strict
-- The wasteland's ground, for its battle (strada.luau): a road in a ring over
-- nothing, the wall going round and round in the middle of it, and a yard with the
-- buggies by the way back. From the arena's middle; heights from L.G.
local P = {}
P.I = 4                                     -- its place in mondi.luau's list
P.Z = -38                                   -- the ring's middle, and the wall's
P.IN, P.OUT, P.MID = 39, 57, 48             -- the road, from there
P.HUB = 24                                  -- the ground the wall runs on
P.BOX = { -60, 60, -98, 32 }                -- x from, to; z from, to
P.YARD = { 7.5, 20.5 }                      -- where a buggy waits
P.THROUGH = { 13, 26 }                      -- the way through the wall
P.TRUCK = 53.5                              -- how far out Tobia drives
P.FACE = 6.4                                -- from the wall's middle to its face
-- The plates: along the wall, up from its foot, and which face.
P.PLATES = { { -11, 11, 1 }, { 10, 15, 1 }, { 11, 11, -1 }, { -10, 15, -1 } }
P.FAR = 64                                  -- how far the harpoon goes, and its rope
P.EVERY = 1.1                               -- seconds from one to the next
P.PULLS = 2.1                               -- seconds of a good pull for a plate
P.BOMB = 2.6                                -- seconds a bomb is on its way
P.STRIKE, P.SOON = 0.75, 1.5                -- struck back from that long before it is here; and when it is only too soon
P.LOADS = { "jeep_wreck", "ruota", "rottame", "ruota", "jeep_wreck", "rottame", "ruota", "rottame" }  -- what lies on the road
P.TOBIA = 99                                -- what is on the roof, when it is him
P.MANY = 32                                 -- of him, in the core, before it bursts
P.BLOWS = { 1.5, 2.6, 3.7, 5.0 }            -- when he takes something off it, once inside: the first is when it strikes him
P.INSIDE = 5.0                              -- seconds he is in there
P.LANDS = 2.4                               -- seconds he takes, back on his truck, to be himself again
P.NEW = 14                                  -- seconds before there is another where one was
-- Where the k-th of them lies, from the arena's middle.
function P.lies(k: number): (number, number)
    local a = k / #P.LOADS * 2 * math.pi + 0.45
    local r = if k % 2 == 0 then P.IN + 3.5 else P.OUT - 3.5
    return math.sin(a) * r, P.Z + math.cos(a) * r
end
P.CORE = 15.5                               -- the core, up from the ground
function P.ground(x: number, z: number, _: number, n: number): (string?, string?, string?, number?)
    local r = math.sqrt(x * x + (z - P.Z) ^ 2)
    if r <= P.HUB - n * 2 then return if r > 17 and r < 19 then "ruggine" else "terra", "pietra", nil, nil end
    local yard = z > 14 and z < 31 and math.abs(x) < 21 - n * 3
    if r > P.IN and r < P.OUT then
        local a = math.atan2(z - P.Z, x) * 40 / math.pi % 1
        local line = math.abs(r - P.MID) < 0.6 and a < 0.5
        return if line then "riga" elseif r < P.IN + 1.6 or r > P.OUT - 1.6 then "sabbia" else "asfalto", "sabbia", nil, nil
    end
    if r >= P.OUT and r < P.OUT + 1.5 + n * 2 and not yard then
        -- A rail on the outside, broken here and there.
        return "sabbia", "sabbia", if r < P.OUT + 1.2 and n > 0.3 then "ruggine" else nil, 1
    end
    if yard and r >= P.OUT then return "sabbia", "sabbia", nil, nil end
    return nil, nil, nil, nil
end
-- How the wall stands at t: the angle its face looks to (0 is +z, going round towards +x).
export type Turn = { a: number, rate: number, t: number }
function P.turn(q: Turn?, t: number): number return if q then q.a + q.rate * (t - q.t) else 0 end
-- A point of the wall in the world, from the arena's middle: along it, and out of its face.
function P.spot(a: number, along: number, out: number): (number, number)
    return math.cos(a) * along + math.sin(a) * out, P.Z - math.sin(a) * along + math.cos(a) * out
end
return P
