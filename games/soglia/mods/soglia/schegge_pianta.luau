--!strict
-- The splinters (schegge.luau): pieces of the game's other worlds, past the
-- belly and 200 nodes apart, with the rules they had there. Places are from a
-- splinter's middle, heights from the ground (what is walked on is 1).
local P = {}
P.AT, P.APART = 8000, 200
P.PARKOUR, P.KART, P.SPARA, P.SALTI, P.ARENA, P.TORRI, P.LANDA, P.BUIO = 1, 2, 3, 4, 5, 6, 7, 8
-- half and deep: how far it goes along x and z; start: where one comes in, and
-- which way that looks; mist and lamp as an arena's (mondi.luau); secs: what one has.
export type Piece = { name: string, half: number, deep: number, start: { number }, mist: { number }, lamp: { number }, secs: number, boxes: { { any } } }
P.LIST = {
    -- Two walls to run along, over nothing, and a rope for the last of it.
    { name = "Parkour", half = 9, deep = 40, start = { 0.5, 32, 0, -1 }, mist = { 0.030, 0.045, 0.070, 0.0060 }, lamp = { 0.9, 1.1, 1.4 }, secs = 40, boxes = {
        { -3, 3, 0, 0, 27, 36, "camera" }, { -3, 3, 0, 0, -1, 3, "camera" }, { -3, 3, 0, 0, -12, -8, "camera" }, { -3, 3, 0, 0, -38, -28, "camera" },
        { -4, -4, 1, 7, -8, 3, "pannello" }, { 4, 4, 1, 7, -17, -8, "pannello" }, { 4, 4, 1, 7, -8, -1, "camera" },
        { -4, 4, 13, 13, -22, -18, "riga" }, { -3, -3, 1, 5, -38, -38, "pietra_b" }, { 3, 3, 1, 5, -38, -38, "pietra_b" }, { -3, 3, 6, 6, -38, -38, "riga" },
    } },
    -- An oval.
    { name = "Pista dei kart", half = 34, deep = 74, start = { 25.5, 4, 0, -1 }, mist = { 0.060, 0.050, 0.070, 0.0035 }, lamp = { 1.3, 1.1, 1.0 }, secs = 60, boxes = {} },
    { name = "Sparatutto", half = 13, deep = 20, start = { 0.5, -13, 0, 1 }, mist = { 0.012, 0.010, 0.030, 0.0020 }, lamp = { 0.7, 0.8, 1.5 }, secs = 38, boxes = {
        { -12, 12, 0, 0, -17, 17, "pietra" }, { -12, -12, 0, 0, -17, 17, "riga" }, { 12, 12, 0, 0, -17, 17, "riga" }, { -12, 12, 0, 0, -9, -9, "riga" },
        { -13, -13, 0, 2, -18, 18, "pietra_b" }, { 13, 13, 0, 2, -18, 18, "pietra_b" }, { -13, 13, 0, 2, -18, -18, "pietra_b" },
    } },
    { name = "Gioco a piattaforme", half = 24, deep = 4, start = { -14.5, 0.5, 1, 0 }, mist = { 0.090, 0.120, 0.180, 0.0030 }, lamp = { 1.3, 1.3, 1.4 }, secs = 40, boxes = {
        { -20, 20, 0, 0, -2, 2, "prato" }, { -20, 20, -3, -1, -2, 2, "terra" }, { -22, -21, 0, 6, -2, 2, "mattone" }, { 21, 22, 0, 6, -2, 2, "mattone" },
        { -11, -8, 5, 5, -2, 2, "mattone" }, { -1, 2, 6, 6, -2, 2, "mattone" }, { 9, 12, 5, 5, -2, 2, "mattone" },
    } },
    { name = "Arena", half = 13, deep = 13, start = { 0.5, 9, 0, -1 }, mist = { 0.070, 0.030, 0.020, 0.0060 }, lamp = { 1.5, 0.9, 0.6 }, secs = 40, boxes = {
        { -12, 12, 0, 0, -12, 12, "cemento" }, { -13, 13, 0, 8, -13, -13, "mattone" }, { -13, 13, 0, 8, 13, 13, "mattone" }, { -13, -13, 0, 8, -13, 13, "mattone" }, { 13, 13, 0, 8, -13, 13, "mattone" },
        { -7, -6, 1, 3, -6, -5, "ruggine" }, { 6, 7, 1, 3, -6, -5, "ruggine" }, { -7, -6, 1, 2, 4, 5, "ruggine" }, { 6, 7, 1, 2, 4, 5, "ruggine" }, { -1, 1, 1, 1, -1, 1, "ruggine" },
    } },
    { name = "Tower defense", half = 18, deep = 24, start = { 0.5, 19, 0, -1 }, mist = { 0.050, 0.080, 0.070, 0.0035 }, lamp = { 1.2, 1.3, 1.1 }, secs = 46, boxes = {
        { -17, 17, 0, 0, -23, 23, "prato" }, { -17, 17, -2, -1, -23, 23, "terra" },
    } },
    { name = "Landa", half = 17, deep = 17, start = { 0.5, 0.5, 0, -1 }, mist = { 0.060, 0.050, 0.030, 0.0035 }, lamp = { 1.2, 1.0, 0.75 }, secs = 34, boxes = {
        { -16, 16, 0, 0, -16, 16, "terra" }, { -17, 17, 0, 2, -17, -17, "pietra" }, { -17, 17, 0, 2, 17, 17, "pietra" }, { -17, -17, 0, 2, -17, 17, "pietra" }, { 17, 17, 0, 2, -17, 17, "pietra" },
        { -9, -8, 1, 2, -9, -6, "pietra" }, { 7, 10, 1, 1, -8, -8, "pietra" }, { -10, -7, 1, 1, 8, 8, "pietra" }, { 8, 9, 1, 2, 6, 9, "pietra" },
    } },
    -- One corridor, bent four times.
    { name = "Backrooms", half = 16, deep = 26, start = { 10.5, 22, 0, -1 }, mist = { 0.010, 0.009, 0.004, 0.040 }, lamp = { 0.5, 0.45, 0.2 }, secs = 40, boxes = {} },
} :: { Piece }
P.N = #P.LIST
function P.x(k: number): number return P.AT + P.APART * (k - 1) end
-- Which splinter that is in, or 0.
function P.where(x: number): number
    if x < P.AT - P.APART / 2 then return 0 end
    local k = math.floor((x - P.AT) / P.APART + 0.5) + 1
    return if k > P.N then 0 else k
end

-- The parkour: the floor that falls, a row at a time, and from where one goes on.
P.FALLS = { 26, 4 }
P.POSTS = { { 32, 99 }, { 1.5, 3 }, { -10, -8 }, { -30, -28 } }   -- where one is put back, and from where on it counts
P.GOAL = -36
-- The oval: its straights' half length, and the road's middle and half width.
P.LONG, P.MID, P.WIDE = 38, 25, 5
-- How far a place is from the road's middle line, and how far round it is, 0 to 1, from the start.
P.LAP = 4 * P.LONG + 2 * math.pi * P.MID
function P.road(x: number, z: number): (number, number)
    local M, H = P.MID, P.LONG
    if math.abs(z) <= H then
        if x >= 0 then return math.abs(x - M), ((H - z) - H) / P.LAP % 1 end
        return math.abs(x + M), (H + math.pi * M + (z + H)) / P.LAP % 1
    end
    local s = if z < 0 then -1 else 1
    local dx, dz = x, z - s * H
    local r = math.sqrt(dx * dx + dz * dz)
    -- Up the right side, over the top (z negative) and down the left.
    if s < 0 then return math.abs(r - M), (H + math.atan2(-dz, dx) * M) / P.LAP % 1 end
    return math.abs(r - M), (3 * H + math.pi * M + math.atan2(dz, -dx) * M) / P.LAP % 1
end
-- The other way: where that far round is, and which way one goes there.
function P.round(u: number): (number, number, number, number)
    local M, H = P.MID, P.LONG
    local d = u % 1 * P.LAP
    if d < H then return M, -d, 0, -1 end
    d -= H
    if d < math.pi * M then
        local a = d / M
        return math.cos(a) * M, -H - math.sin(a) * M, -math.sin(a), -math.cos(a)
    end
    d -= math.pi * M
    if d < 2 * H then return -M, -H + d, 0, 1 end
    d -= 2 * H
    if d < math.pi * M then
        local a = d / M
        return -math.cos(a) * M, H + math.sin(a) * M, math.sin(a), math.cos(a)
    end
    d -= math.pi * M
    return M, H - d, 0, -1
end
-- The way the core walks to the crystal, and where a tower can stand.
P.WAY = { { -10, -21 }, { -10, -9 }, { 10, -9 }, { 10, 3 }, { -8, 3 }, { -8, 12 }, { 0, 12 } }
P.PADS = { { -5, -14 }, { 0, -5 }, { 5, -13 }, { 5, -2 }, { -3, 7 }, { 13, -3 } }
P.WALK = 0.0
for k = 2, #P.WAY do P.WALK += math.abs(P.WAY[k][1] - P.WAY[k - 1][1]) + math.abs(P.WAY[k][2] - P.WAY[k - 1][2]) end
function P.along(way: { { number } }, d: number): (number, number)
    for k = 2, #way do
        local a, b = way[k - 1], way[k]
        local n = math.abs(b[1] - a[1]) + math.abs(b[2] - a[2])
        if d <= n then return a[1] + (b[1] - a[1]) * d / n, a[2] + (b[2] - a[2]) * d / n end
        d -= n
    end
    local e = way[#way]
    return e[1], e[2]
end
-- The corridor, from where one comes in to the door.
P.HALL = { { 10, 23 }, { 10, 10 }, { -8, 10 }, { -8, -4 }, { 8, -4 }, { 8, -20 } }
P.HALL_LONG = 0.0
for k = 2, #P.HALL do P.HALL_LONG += math.abs(P.HALL[k][1] - P.HALL[k - 1][1]) + math.abs(P.HALL[k][2] - P.HALL[k - 1][2]) end
local function near(way: { { number } }, x: number, z: number, r: number): boolean
    for k = 2, #way do
        local a, b = way[k - 1], way[k]
        if x >= math.min(a[1], b[1]) - r and x <= math.max(a[1], b[1]) + r and z >= math.min(a[2], b[2]) - r and z <= math.max(a[2], b[2]) + r then return true end
    end
    return false
end
-- How far along the corridor a place is.
function P.far(x: number, z: number): number
    local best, at, gone = 1e9, 0.0, 0.0
    for k = 2, #P.HALL do
        local a, b = P.HALL[k - 1], P.HALL[k]
        local n = math.abs(b[1] - a[1]) + math.abs(b[2] - a[2])
        local dx, dz = (b[1] - a[1]) / n, (b[2] - a[2]) / n
        local u = math.clamp((x - a[1]) * dx + (z - a[2]) * dz, 0, n)
        local d = (x - a[1] - dx * u) ^ 2 + (z - a[2] - dz * u) ^ 2
        if d < best then best, at = d, gone + u end
        gone += n
    end
    return at
end

-- What is in one of its cells.
function P.cell(k: number, x: number, y: number, z: number): string?
    if k == P.KART then
        if y > 1 or y < 0 then return nil end
        local d, u = P.road(x, z)
        if d <= P.WIDE then
            if y == 1 then return nil end
            return if u < 0.006 or u > 0.994 then "riga" elseif d > P.WIDE - 1 then "ghiaia" else "asfalto"
        end
        return if d <= P.WIDE + 1.2 then "ruggine" else nil
    elseif k == P.BUIO then
        if y < 0 or y > 5 then return nil end
        if near(P.HALL, x, z, 1) then
            return if y == 0 then "moquette" elseif y == 5 then (if (x + z) % 7 == 0 then "pannello" else "camera") else nil
        end
        return if near(P.HALL, x, z, 2) then "parati" else nil
    elseif k == P.PARKOUR and y == 0 and x >= -2 and x <= 2 and z <= P.FALLS[1] and z >= P.FALLS[2] then return if (x + z) % 2 == 0 then "camera" else "pavimento"
    elseif k == P.TORRI and y == 0 then
        for _, q in P.PADS do if math.abs(x - q[1]) <= 1 and math.abs(z - q[2]) <= 1 then return if x == q[1] and z == q[2] then "riga" else "pietra_b" end end
        if near(P.WAY, x, z, 1) then return "ghiaia" end
    end
    for _, b in P.LIST[k].boxes do
        if x >= b[1] and x <= b[2] and y >= b[3] and y <= b[4] and z >= b[5] and z <= b[6] then return b[7] end
    end
    return nil
end
return P
