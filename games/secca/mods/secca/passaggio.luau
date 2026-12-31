--!strict
-- Between one world and the next, where the Morsalto sails when Vela has
-- screamed a way open: nothing but torn fabric, and what has fallen out of the
-- worlds, going by. The ship stays where she is drawn and all this comes at her,
-- so it is this that makes her move. And the breach itself, at either end.
-- On a player's machine, inside a render pass. The same file in games/secca and
-- in the add-on morsalto: the player is handed from one server's room to the
-- other's half way, and what they see must be the same on both sides.
--
-- Everywhere here a yaw is core.render.model's: ahead is (-sin, -cos).
local M = {}
local fx, box = core.render.fx, core.render.box
M.COLOUR = { 90, 230, 210 }                  -- Vela's: the sea
M.MIST = { 0.030, 0.062, 0.088, 0.0125 }     -- core.mist's, its colour and how thick
local BACK, FRONT = -75, 150                 -- how far behind her and ahead of her there is anything
local UP = 7                                 -- the middle of it, over her keel

-- The same number for the same n, 0 to 1: nothing here is remembered from one frame to the next.
local function any(n: number): number
    local v = math.sin(n * 127.1 + 311.7) * 43758.5453
    return v - math.floor(v)
end
type At = { x: number, y: number, z: number, s: number, c: number }
local function put(o: At, r: number, u: number, a: number): (number, number, number)
    return o.x + o.c * r - o.s * a, o.y + UP + u, o.z - o.s * r - o.c * a
end
-- Where the n-th of them is, coming at `v` nodes a second, and how much of it shows: neither end may pop.
local function along(n: number, t: number, v: number): (number, number)
    local long = FRONT - BACK
    local a = FRONT - (any(n) * long + t * v) % long
    return a, math.clamp(math.min((FRONT - a) / 45, (a - BACK) / 25), 0, 1)
end

-- What has fallen out of the worlds: boxes, each at right, up, ahead of its middle, how big and what colour.
type Piece = { number }
local BITS: { { Piece } } = {
    { { 0, 0, 0, 3, 1.4, 3, 112, 82, 56 }, { 0, 0.95, 0, 3.05, 0.5, 3.05, 92, 158, 66 }, { 0.5, 2.2, 0, 0.5, 2.2, 0.5, 104, 74, 46 }, { 0.5, 3.8, 0, 1.9, 1.5, 1.9, 62, 124, 50 } },   -- the sandbox
    { { 0, 0, 0, 2.6, 2.2, 2.6, 122, 124, 130 }, { 0, 1.35, 0, 2.65, 0.5, 2.65, 232, 240, 248 }, { 0.8, -1.4, 0.4, 1.1, 1.1, 1.1, 104, 106, 112 } },                                   -- snow
    { { 0, 0, 0, 3, 1.2, 2.4, 214, 192, 134 }, { -0.6, 1.7, 0.2, 0.6, 2.2, 0.6, 70, 128, 66 }, { -0.1, 2.0, 0.2, 0.5, 0.5, 0.5, 70, 128, 66 } },                                      -- sand
    { { 0, 0, 0, 2.6, 1.6, 2.6, 58, 34, 34 }, { 0, 0.9, 0, 1.9, 0.3, 1.9, 255, 122, 34 }, { 0.9, 1.4, 0.9, 0.7, 1.4, 0.7, 48, 28, 30 } },                                            -- the inferno
    { { 0, 0, 0, 2.8, 0.3, 2.8, 150, 138, 82 }, { 0, 1.5, 1.3, 2.8, 2.8, 0.25, 214, 198, 108 }, { 0, 3.0, 0, 2.8, 0.2, 2.8, 226, 224, 206 } },                                       -- the backrooms
    { { 0, 0, 0, 3.2, 0.3, 3.2, 226, 230, 236 }, { 0, 1.6, 1.4, 3.2, 3, 0.3, 206, 212, 220 }, { 0, 1.5, 1.2, 1.2, 2, 0.1, 60, 160, 255 } },                                           -- the test chambers
}
local DUST = { { 112, 82, 56 }, { 92, 158, 66 }, { 126, 128, 134 }, { 214, 192, 134 }, { 232, 240, 248 }, { 164, 74, 58 }, { 104, 74, 46 }, { 255, 150, 60 } }

-- All of it round a ship whose keel is at x, y, z; `t`: seconds, `k`: how much of it there is, 0 to 1.
function M.draw(x: number, y: number, z: number, yaw: number, t: number, k: number)
    local o: At = { x = x, y = y, z = z, s = math.sin(yaw), c = math.cos(yaw) }
    local R, G, B = M.COLOUR[1], M.COLOUR[2], M.COLOUR[3]
    -- Far off and slow, veils of light, the sea's colour and a violet one: the depth of it.
    for i = 1, 22 do
        local a, q = along(i, t, 13 + any(i + 40) * 9)
        local w, r = any(i + 80) * 2 * math.pi, 44 + any(i + 120) * 30
        local px, py, pz = put(o, math.cos(w) * r, math.sin(w) * r * 0.8, a)
        local v = i % 3 == 0
        fx("glow", px, py, pz, 24 + any(i + 160) * 18, if v then 96 else 34, if v then 52 else 128, if v then 150 else 138, (62 + 26 * math.sin(t * 0.8 + i)) * q * k // 1, 0)
    end
    -- The fabric, torn along the way: ribs of light she goes through one after another.
    for i = 0, 5 do
        local long = 270
        local a = 180 - (i / 6 * long + t * 52) % long
        local q = math.clamp(math.min((180 - a) / 60, (a + 90) / 40), 0, 1) * k
        if q <= 0.02 then continue end
        local px, py, pz = 0, 0, 0
        for j = 0, 26 do
            local w = j / 26 * 2 * math.pi
            local r = 37 + 4.5 * math.sin(w * 3 + i * 1.7 + t * 0.6) + 2.5 * math.sin(w * 7 - t + i)
            local qx, qy, qz = put(o, math.cos(w) * r, math.sin(w) * r * 0.82, a + 4 * math.sin(w * 2 + i))
            if j > 0 and any(i * 31 + j) > 0.16 then
                -- Both ways: a streak is thin at its tail.
                fx("streak", px, py, pz, 1.3, R, G, B, 190 * q // 1, 0, qx, qy, qz)
                fx("streak", qx, qy, qz, 1.3, R, G, B, 190 * q // 1, 0, px, py, pz)
                if any(i * 17 + j) > 0.8 then fx("glow", qx, qy, qz, 3, 190, 255, 245, 150 * q // 1, 0) end
            end
            px, py, pz = qx, qy, qz
        end
    end
    -- What goes by fastest: threads of it, near and far.
    for i = 1, 210 do
        local v = 62 + any(i + 300) * 58
        local a, q = along(i + 200, t, v)
        local w, h = any(i + 400) * 2 * math.pi, any(i + 500)
        local r = 11 + 34 * h * h
        local px, py, pz = put(o, math.cos(w) * r, math.sin(w) * r * 0.85, a)
        local qx, qy, qz = put(o, math.cos(w) * r, math.sin(w) * r * 0.85, a - 3 - v * 0.075)
        local pale = i % 5 == 0
        fx("streak", px, py, pz, if pale then 0.42 else 0.28, if pale then 225 else R, if pale then 250 else G, if pale then 255 else B, 210 * q * k // 1, 0, qx, qy, qz)
    end
    -- Sparks drifting by her sides, slower: they hang in the wind of it.
    for i = 1, 46 do
        local a, q = along(i + 600, t, 24 + any(i + 700) * 20)
        local w, r = any(i + 800) * 2 * math.pi + t * 0.25, 8 + any(i + 900) * 12
        local px, py, pz = put(o, math.cos(w) * r, math.sin(w) * r * 0.9, a)
        fx("glow", px, py, pz, 0.6 + 0.5 * any(i + 950), if i % 4 == 0 then 255 else 150, if i % 4 == 0 then 214 else 240, if i % 4 == 0 then 140 else 255, 190 * q * k // 1, 0.3)
    end
    -- Crumbs of the worlds, and here and there a whole piece of one.
    for i = 1, 80 do
        local a, q = along(i + 1000, t, 34 + any(i + 1100) * 16)
        if q * k < 0.05 then continue end
        local w, r = any(i + 1200) * 2 * math.pi, 12 + any(i + 1300) * 22
        local s, c = (0.3 + 1.0 * any(i + 1400) ^ 2) * math.min(q * 3, 1), DUST[i % #DUST + 1]
        local px, py, pz = put(o, math.cos(w) * r, math.sin(w) * r * 0.85 + math.sin(t * 2 + i) * 0.4, a)
        box(px, py, pz, s, s, s, c[1], c[2], c[3], 255)
    end
    for i, bits in BITS do
        local a, q = along(i * 0.37 + 1500, t, 27 + i % 3 * 3)
        if q * k < 0.05 then continue end
        local w = (i / #BITS + 0.06 * math.sin(i * 5)) * 2 * math.pi
        local r, s = 21 + any(i + 1600) * 9, (1.3 + any(i + 1700) * 0.9) * math.min(q * 3, 1)
        local sway = math.sin(t * 0.7 + i * 2) * 1.2
        for _, b in bits do
            local px, py, pz = put(o, math.cos(w) * r + b[1] * s, math.sin(w) * r * 0.8 + sway + b[2] * s, a + b[3] * s)
            box(px, py, pz, b[4] * s, b[5] * s, b[6] * s, b[7], b[8], b[9], 255)
        end
    end
    -- And now and then it gives, with a crack of light across it.
    local n = math.floor(t / 1.7)
    local since = t - n * 1.7
    if since < 0.2 and any(n + 2000) > 0.3 then
        local w, a = any(n + 2100) * 2 * math.pi, 25 + any(n + 2200) * 60
        local ax, ay, az = put(o, math.cos(w) * 36, math.sin(w) * 30, a)
        local bx, by, bz = put(o, math.cos(w + 1.3) * 34, math.sin(w + 1.3) * 28, a - 22)
        fx("bolt", ax, ay, az, 2.2, 190, 250, 255, 230 * k // 1, since / 0.2, bx, by, bz)
    end
end

-- The camera on her there. `t`: seconds in; 0, it is ahead of her side, and it is behind her before three have gone: it
-- stays so, which is how one server's room hands the picture to the other's.
M.STAYS = 3
function M.camera(x: number, y: number, z: number, yaw: number, t: number): ()
    local k = math.clamp(t / M.STAYS, 0, 1)
    k = k * k * (3 - 2 * k)
    local turned, up, far = 128 + (34 - 128) * k, 7 + 9 * k, 30 + 10 * k
    core.fixed_view(x - math.sin(yaw) * 2, y + 8, z - math.cos(yaw) * 2, far, -math.deg(yaw) + turned, up, 66)
end

-- A breach: its middle, the way out of it (flat, one long), the radius of its hole, and `t`, the engine's own marks:
-- rim lit by .12, open from .12 to .32, a flash at .483, held to .8, shut by .95.
function M.breach(x: number, y: number, z: number, ux: number, uz: number, size: number, t: number, clock: number)
    local R, G, B = M.COLOUR[1], M.COLOUR[2], M.COLOUR[3]
    local open = math.clamp((t - 0.12) / 0.2, 0, 1) * (1 - math.clamp((t - 0.8) / 0.15, 0, 1))
    fx("glow", x, y, z, size * 2.2, R, G, B, 255 * math.min(math.clamp(t / 0.14, 0, 1) * 0.35 + 0.5 * open, 1) // 1, 0)
    fx("breach", x, y, z, size, R, G, B, 255, t, x + ux, y, z + uz)
    local burst = math.exp(-((t - 0.483) / 0.05) ^ 2)
    if burst > 0.01 then fx("glow", x, y, z, size * 1.5, 230, 255, 250, 190 * burst // 1, 0) end
    -- The fabric trembling under the scream: sparks off the rim.
    if t < 0.7 then
        for n = 0, 3 do
            local w = clock * 1.7 + n * math.pi / 2
            fx("sparks", x - uz * math.cos(w) * size, y + math.sin(w) * size, z + ux * math.cos(w) * size, (1.5 + 4 * math.min(t, 0.5)) * math.min(size / 7.5, 1), R, G, B, 255, (clock * 2 + n * 0.25) % 1)
        end
    end
end
return M
