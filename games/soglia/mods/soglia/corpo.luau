--!strict
--!optimize 2
-- The last enemy's body. It has four dimensions, x, y, z and w, and does not
-- change: what changes is where our space cuts it. A cut is a point the cut
-- goes through and three angles that turn its axes towards w; every cube of
-- the cut is asked what the body is there.
--
-- Along w it is first a hand, whose fingers are apart in one cut and joined at
-- the palm a little further on; the palm grows to a fist, and the fist is the
-- side of a hollow four-dimensional box, open wherever only one of its walls
-- would close it. Cut inside a wall across w that box is a closed shell, cut
-- through its middle it is a cage with the golden core in it, and cut along w,
-- where it is thin, it is a wall.
--
-- The same on the server and on a player's machine: what is hit is what is seen.
local C = {}
C.N = 26                                    -- cubes a side of a cut
-- What it is made of, by the numbers fill gives: its skin, dark and light, its
-- seams, the core, and the worlds it has eaten, on its inner walls.
C.BLOCKS = { "pelle", "pelle_b", "vena", "nocciolo", "camera", "parati", "moquette", "prato", "brace", "terra", "pietra", "pietra_b", "riga",
    "assi", "albero", "mattone", "lava", "erba", "lapide", "ghiaia", "sabbia", "asfalto", "ruggine", "pannello", "pavimento", "cemento", "nuvola",
    "ardesia", "marmo_scuro", "mattoni", "teschio", "croce", "stele", "ringhiera_x", "ringhiera_z", "vetro_oro", "vetro_viola", "cipresso", "tronco", "tappeto" }
C.LIGHT = { vena = 10, nocciolo = 15, riga = 8, lava = 13, vetro_oro = 11, vetro_viola = 9 } :: { [string]: number }
local SKIN, SKIN_B, SEAM, CORE, TILES, PAPER, CARPET, GRASS, EMBER = 1, 2, 3, 4, 5, 6, 7, 8, 9
C.CORE, C.SEAM = CORE, SEAM

local HALF = (C.N - 1) / 2
local EDGE, WALL = 12.6, 9.6                -- the box: from its middle to its outside, and to its walls' inside
local THIN, THIN_WALL = 4.0, 2.4            -- the same along w
local HAND = -9.0                           -- the fingers' middle along w

local rad = math.rad
-- Where each cut goes through, and how far x, y and z are turned towards w.
C.CUTS = {
    { 0, 0, 0, HAND - 2.4, 0, 0, 0 },                    -- 1 the fingers
    { 0, 0, 0, HAND + 1.9, 0, 0, 0 },                    -- 2 the hand
    { 0, 0, 0, -3.2, 0, 0, 0 },                          -- 3 the shell
    { 0, 0, 0, 0, 0, 0, 0 },                             -- 4 the cage
    { 0, 0, 0, 0, rad(13), rad(9), rad(-11) },           -- 5 the cage, turned
    { 0, 0, 11.3, 0, 0, 0, rad(90) },                      -- 6 the wall
}

local floor, abs, max, min, sqrt = math.floor, math.abs, math.max, math.min, math.sqrt
local function hash(a: number, b: number, c: number, d: number): number
    local h = (a * 73856093 + b * 19349663 + c * 83492791 + d * 49979687) % 1048576
    return h * (h * 15731 % 1048576 + 789221) % 1048576 / 1048576
end

-- The five fingers, each with the outline of a sentinel: x, z, top, and
-- whether the finger is there at dx, dz from its middle and t under its top.
type Finger = { x: number, z: number, top: number, is: (dx: number, dz: number, d: number, t: number) -> number }
local FINGERS: { Finger } = {
    -- l'Ospite: a claw.
    { x = -9.2, z = 7.5, top = 1, is = function(dx, dz, d, t)
        if t < 5 then return if dx > 1.1 and dz > 1.1 and d < 3.2 - max(0, 2 - t) * 0.7 then SKIN else 0 end
        return if d < (if t < 7 then 3.2 else 2.2) then SKIN else 0
    end },
    -- The Lantern: a lighthouse, its lamp lit.
    { x = -8.2, z = -5.5, top = 8, is = function(dx, dz, d, t)
        if t < 2 then return if dx + dz < 1 + t * 1.6 then SKIN else 0 end
        if t < 5 then return if d < 1.6 then SEAM elseif dx > 1.6 and dz > 1.6 and d < 2.7 then SKIN else 0 end
        if t < 6 then return if d < 3.6 then SKIN else 0 end
        return if d < 2.1 + t * 0.05 then SKIN else 0
    end },
    -- The Celebrant: a spire with its buttresses.
    { x = -0.2, z = -9, top = 12.6, is = function(dx, dz, d, t)
        local r = min(0.6 + t * 0.2, 2.8)
        return if d < r or (min(dx, dz) < 0.8 and d < r + 1.1 and t > 5) then SKIN else 0
    end },
    -- The road-eater: teeth all the way, and a jaw open at the top.
    { x = 8, z = -5.8, top = 9, is = function(dx, dz, d, t)
        if t < 4 then return if dx > 1.4 and d < 3.4 then SKIN else 0 end
        return if d < (if t % 4 < 2 then 3.3 else 2.1) then SKIN else 0
    end },
    -- The Keeper: a head and shoulders.
    { x = 9.4, z = 6.5, top = 4, is = function(dx, dz, d, t)
        if t < 4 then return if d < 1.7 then SKIN else 0 end
        if t < 7 then return if dx < 2.4 and dz < 3.9 then SKIN else 0 end
        return if d < 2.5 then SKIN else 0
    end },
}

-- What the body is at a point: 0 for nothing, or one of BLOCKS.
local function at(x: number, y: number, z: number, w: number): number
    local ax, ay, az, aw = abs(x), abs(y), abs(z), abs(w)
    local got = 0
    if ax < EDGE and ay < EDGE and az < EDGE and aw < THIN then
        if x * x + y * y + z * z + w * w * 2.6 < 17.6 then return CORE end
        local mx, my, mz = ax > WALL, ay > WALL, az > WALL
        local walls = (if mx then 1 else 0) + (if my then 1 else 0) + (if mz then 1 else 0) + (if aw > THIN_WALL then 1 else 0)
        if walls >= 2 then
            local out = max(ax, ay, az)
            -- Its inside, papered with what it ate: which world, by the wall.
            if out < WALL + 1.4 then
                if my and not (mx and ax > ay) then return if y < 0 then (if hash(floor(x / 6), 1, floor(z / 6), 0) < 0.5 then GRASS else CARPET) else TILES end
                if mx then return if x < 0 then PAPER else TILES end
                if mz then return if z < 0 then EMBER else PAPER end
                return if hash(floor(x / 5), floor(y / 5), floor(z / 5), 3) < 0.5 then EMBER else TILES
            end
            got = SKIN
        end
    end
    if got == 0 then
        local u = w - HAND
        if u < -4.2 or u > 5.1 or y < -EDGE then return 0 end
        if u > 0.5 and ax < EDGE - 0.8 and az < EDGE - 1.2 and y < -8.5 + (u - 0.5) * 5 then
            got = SKIN
        elseif u < 3.2 then
            local k = 1 / max(0.05, 1 - 0.05 * (u + 1) ^ 2)
            for _, f in FINGERS do
                local dx, dz = abs(x - f.x) * k, abs(z - f.z) * k
                if dx < 4 and dz < 4 and y < f.top then
                    got = f.is(dx, dz, max(dx, dz), f.top - y)
                    if got ~= 0 then break end
                end
            end
        end
    end
    if got ~= SKIN then return got end
    -- The skin, in plates that belong to the body and not to the cut: some
    -- missing, some with a seam alight round them.
    local px, py, pz, pw = floor(x / 5), floor(y / 5), floor(z / 5), floor(w / 5)
    local h = hash(px, py, pz, pw)
    if h < 0.16 and max(ax, ay, az) > EDGE - 1.1 then return 0 end
    if x - px * 5 < 1 or y - py * 5 < 1 or z - pz * 5 < 1 then
        return if h > 0.72 then SEAM else SKIN_B
    end
    return SKIN
end
C.at = at

-- The cut's own axes, in the body's four dimensions.
local function axes(cut: { number }): ({ number }, { number }, { number })
    local U, V, W = { 1, 0, 0, 0 }, { 0, 1, 0, 0 }, { 0, 0, 1, 0 }
    for axis = 1, 3 do
        local a = cut[4 + axis]
        local c, s = math.cos(a), math.sin(a)
        for _, v in { U, V, W } do v[axis], v[4] = c * v[axis] - s * v[4], s * v[axis] + c * v[4] end
    end
    return U, V, W
end

-- What a line meets first in a cut, as fill draws it: from x, y, z along dx,
-- dy, dz (length 1), in cubes from the cut's middle, for at most `far`. What,
-- and how far along; 0 for nothing.
function C.hits(cut: { number }, x: number, y: number, z: number, dx: number, dy: number, dz: number, far: number): (number, number)
    local U, V, W = axes(cut)
    local R = C.N / 2
    local t = max(0, -(x * dx + y * dy + z * dz) - R * 1.8)
    local stop = min(far, t + R * 3.6)
    while t < stop do
        local px, py, pz = x + dx * t, y + dy * t, z + dz * t
        if abs(px) < R and abs(py) < R and abs(pz) < R then
            local a, b, c = floor(px) + 0.5, floor(py) + 0.5, floor(pz) + 0.5
            local got = at(cut[1] + U[1] * a + V[1] * b + W[1] * c, cut[2] + U[2] * a + V[2] * b + W[2] * c,
                cut[3] + U[3] * a + V[3] * b + W[3] * c, cut[4] + U[4] * a + V[4] * b + W[4] * c)
            if got ~= 0 then return got, t end
        end
        t += 0.34
    end
    return 0, far
end

-- One layer of a cut after the other, from `from` to `to` (0 to N - 1 going
-- up), into `out` as core.render.blocks wants them. True if the core is in it.
function C.fill(out: { number }, cut: { number }, ids: { number }, from: number, to: number): boolean
    local U, V, W = axes(cut)
    local ux, uy, uz, uw = U[1], U[2], U[3], U[4]
    local N, core_seen = C.N, false
    for j = from, to do
        local y = j - HALF
        for k = 0, N - 1 do
            local z = k - HALF
            local px = cut[1] + V[1] * y + W[1] * z - ux * HALF
            local py = cut[2] + V[2] * y + W[2] * z - uy * HALF
            local pz = cut[3] + V[3] * y + W[3] * z - uz * HALF
            local pw = cut[4] + V[4] * y + W[4] * z - uw * HALF
            local row = (j * N + k) * N + 1
            for i = 0, N - 1 do
                local got = at(px + ux * i, py + uy * i, pz + uz * i, pw + uw * i)
                if got == CORE then core_seen = true end
                out[row + i] = if got == 0 then 0 else ids[got]
            end
        end
    end
    return core_seen
end
return C
