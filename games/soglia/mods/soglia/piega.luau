--!strict
-- The fold: the player's own great move, against the tallest (alto.luau judges it, alto_piega.luau draws it). It is won in the
-- fight: whenever his guard is broken he is stunned a while, and one side of the ring can be folded round him. Every fold
-- takes one of his dimensions; and he gets up, calls in others out of spite (alto_ondate.luau), and those the players helped
-- come in too (alto_aiuti.luau). What all of them need to know of it, and where each piece of the ring goes.
--
-- Under him is a square of the ring, 28 wide. The far half of the ring turns over and comes down as its ceiling; its left and
-- its right stand up as walls; and with those three done, two leaves of the ceiling come round and shut what is left open.
local L = require("./layout")
local Q = {}
-- When only the man is left: how long after the point opens again the crack in his chest pulls itself open, and for how long
-- (the clip crepa_cede of tools/make_fight_clips.py).
Q.PULLS, Q.PULL = { 2.6, 6.0, 9.4 }, 1.3
local G = L.G + 1
Q.GUARDS = { 1.8, 2.6, 3.0, 3.2 }           -- how much guard he has, before each fold
Q.STUN = { 12, 10, 10, 14 }                 -- seconds he is stunned, each time
Q.MORE = 3                                  -- and a side that is on its way up is waited for this much longer
Q.AGAIN = 0.5                               -- the guard he gets up with, if nothing was folded
Q.SPITE = 1.3                               -- from a fold to when he is on his feet again
Q.AT = { 0.5, -50 }
Q.HALF = 14                                 -- the square's half side
Q.FAR, Q.LEFT, Q.RIGHT, Q.SHUTS = 1, 2, 3, 4
Q.SPAN = { 58, 46, 46, 44 }                 -- degrees the gaze goes, for the whole of each
Q.DONE = 0.9                                -- from here on it goes by itself
Q.RATE = { 0.62, 0.80, 0.80, 0.70 }         -- of a fold, a second, at the most
Q.BACK = 0.75                               -- and how fast it falls back, let go of
Q.LEAVES = 1.1                              -- the two leaves, coming round
Q.SMALL = 0.45                              -- how small the room is when the last one is let go of
-- From when it all comes down on him: through whoever is in it; the seven worlds are there; a point; and over.
Q.THROUGH, Q.SEVEN, Q.POINT, Q.LONG = 0.75, 3.9, 6.0, 6.9
Q.SEAT = 12.5                               -- how far off one sees it from
Q.UP = 6.4                                  -- how high over the floor it is then
Q.OPENS = 1.5                               -- and how long it takes to be a ring again

-- Whoever comes to help, by world, as mondi.luau has them: which of them after each fold, and where each stands (from the
-- middle of the square). A blow of theirs: all of it, and when it falls.
Q.HELP = { { 6, 3 }, { 5, 4 }, { 1, 2, 7 } }
Q.POSTS = { { -10.4, -3.5 }, { 10.4, -3.5 }, { -9.6, 7.5 }, { 9.6, 7.5 }, { 3.6, 10.6 }, { -4.0, 10.8 }, { 0, 0 } }
Q.BLOW, Q.HITS = 2.5, 1.6
-- How small the room is, with the last side pulled that far.
function Q.room(a: number): number
    a = math.clamp(a, 0, 1)
    return 1 - (1 - Q.SMALL) * a * a * (3 - 2 * a)
end

-- Three rows of four: where a point goes.
export type Move = { number }
local function mul(a: Move, b: Move): Move
    local m = table.create(12, 0)
    for r = 0, 8, 4 do
        for c = 1, 4 do
            m[r + c] = a[r + 1] * b[c] + a[r + 2] * b[4 + c] + a[r + 3] * b[8 + c] + (if c == 4 then a[r + 4] else 0)
        end
    end
    return m
end
Q.mul = mul
-- Turned about a line along x (what is ahead, along z, goes up), along z (what is to the left goes up), and upright.
local function over(a: number, y: number, z: number): Move
    local c, s = math.cos(a), math.sin(a)
    return { 1, 0, 0, 0, 0, c, s, y - c * y - s * z, 0, -s, c, z + s * y - c * z }
end
local function side(a: number, x: number, y: number): Move
    local c, s = math.cos(a), math.sin(a)
    return { c, s, 0, x - c * x - s * y, -s, c, 0, y + s * x - c * y, 0, 0, 1, 0 }
end
local function spin(a: number, x: number, z: number): Move
    local c, s = math.cos(a), math.sin(a)
    return { c, 0, s, x - c * x - s * z, 0, 1, 0, 0, -s, 0, c, z + s * x - c * z }
end
Q.spin, Q.over, Q.side = spin, over, side
function Q.point(m: Move, x: number, y: number, z: number): (number, number, number)
    return m[1] * x + m[2] * y + m[3] * z + m[4], m[5] * x + m[6] * y + m[7] * z + m[8], m[9] * x + m[10] * y + m[11] * z + m[12]
end
function Q.sized(k: number, x: number, y: number, z: number): Move
    return { k, 0, 0, x - k * x, 0, k, 0, y - k * y, 0, 0, k, z - k * z }
end
local function puts(out: { number }, x0: number, z0: number, x1: number, z1: number, m: Move)
    local n = #out
    out[n + 1], out[n + 2], out[n + 3], out[n + 4] = x0, z0, x1, z1
    table.move(m, 1, 12, n + 5, out)
end
local rad, sin, pi = math.rad, math.sin, math.pi
local EDGE = 112                            -- past everything there is of the ring
local ROWS = { 0, 36, 50, 64, EDGE }
local COLS = { -EDGE, -42, -14, 14, 42, EDGE }
local STRIPS = { 14, 21, 28, 35, 42, 56, 70, EDGE }

-- The whole ring, with each fold gone that far (0 to 1), the leaves too, and all of it moved by `room`. It bends as it
-- goes: the outside is always a little ahead.
function Q.pieces(far: number, left: number, right: number, leaves: number, room: Move): { number }
    local out: { number } = {}
    puts(out, -14, -EDGE, 14, 0, room)
    for way = -1, 1, 2 do
        local a = if way < 0 then left else right
        local m, was = room, 0.0
        for i = 1, #STRIPS - 1 do
            local x0, x1 = STRIPS[i], STRIPS[i + 1]
            -- A wall, and past the ceiling's height still one: turned over there, what hangs over it would hang in the room.
            local turned = rad(90) * a + rad(13) * sin(a * pi) * math.min(i - 1, 4)
            m = mul(m, side(-way * (turned - was), way * x0, G))
            was = turned
            puts(out, math.min(way * x0, way * x1), -EDGE, math.max(way * x0, way * x1), 0, m)
        end
    end
    local m = mul(room, over(pi * far, G + Q.HALF, 0))
    for j = 1, #ROWS - 1 do
        if j > 1 then m = mul(m, over(rad(11) * sin(far * pi), G, ROWS[j])) end
        for i = 1, #COLS - 1 do
            local at = m
            if leaves > 0 and (j == 2 or j == 3) and (i == 2 or i == 4) then
                -- A leaf: half round its corner in the ceiling's own plane, and down.
                local turn = math.clamp(leaves * 2, 0, 1)
                local down = math.clamp(leaves * 2 - 1, 0, 1)
                turn, down = turn * turn * (3 - 2 * turn), down * down
                if i == 2 then at = mul(m, mul(over(-pi / 2 * down, G, 36), spin(-pi * turn, -14, 36)))
                else at = mul(m, mul(over(pi / 2 * down, G, 64), spin(-pi * turn, 14, 64))) end
            end
            puts(out, COLS[i], ROWS[j], COLS[i + 1], ROWS[j + 1], at)
        end
    end
    return out
end

-- The same six sides the other way out, a small round world of its own: half its side, where, and how it is turned.
local FACES: { { number } } = {
    -- its ground's middle, and where x, y and z of it point
    { 0, -50, 1, 0, 0, 0, 1, 0, 0, 0, 1 },
    { 0, 50, 1, 0, 0, 0, -1, 0, 0, 0, -1 },
    { -28, -50, 0, -1, 0, 1, 0, 0, 0, 0, 1 },
    { 28, -50, 0, 1, 0, -1, 0, 0, 0, 0, 1 },
    { -28, 50, 1, 0, 0, 0, 0, -1, 0, 1, 0 },
    { 28, 50, 1, 0, 0, 0, 0, 1, 0, -1, 0 },
}
function Q.planet(half: number, x: number, y: number, z: number, yaw: number, pitch: number): { number }
    local out: { number } = {}
    local k = half / Q.HALF
    local at = mul({ 1, 0, 0, x, 0, 1, 0, y, 0, 0, 1, z }, mul(spin(yaw, 0, 0), mul(over(pitch, 0, 0), Q.sized(k, 0, 0, 0))))
    for _, f in FACES do
        local px, pz = f[1], f[2]
        local m = { f[3], f[4], f[5], 0, f[6], f[7], f[8], 0, f[9], f[10], f[11], 0 }
        m = mul(m, { 1, 0, 0, -px, 0, 1, 0, Q.HALF - G, 0, 0, 1, -pz })
        puts(out, px - 14, pz - 14, px + 14, pz + 14, mul(at, m))
    end
    return out
end
return Q
