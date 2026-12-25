--!strict
-- The cemetery's shape: what stands where, and what is made up beyond its wall.
-- Inside the wall everything is laid by hand, once, as the mod loads, into
-- squares of 16 by 16 that the mapgen stage copies; outside it an endless field
-- of graves rolls away, by a hash of the place. u is x - AX, so the avenue and
-- the cathedral's nave run along u 0, from the crypt in the gate (z 28) to the altar.
local L = {}

L.G = 16              -- the ground's top block, inside the wall
L.AX = 32             -- the avenue's middle
L.DOOR_Z = 3          -- the way home, at the far end of the crypt one comes in by
L.CRIPTA_Y = L.G - 7  -- that crypt's floor
L.PORTA_Z = 38.6      -- past here one is out of it
L.ALTARE = { x = L.AX, y = L.CRIPTA_Y + 1, z = 11 }     -- where the shovel was left
-- The blade, at the feet of the lady in the avenue's middle; and the demon's glove, on the cathedral's altar.
L.SPADA = { x = L.AX, y = L.G + 2, z = 87 }
L.GUANTO = { x = L.AX, y = L.G + 3, z = 207 }
L.VELO = { x = L.AX + 5.5, y = L.G - 10, z = 123.5 }      -- the bride's veil, over the water of the flooded crypt (velo_sposa.luau)
local GATE_Z = 28
L.U = 58              -- half the width inside the wall
L.V0, L.V1 = 22, 272  -- and from where to where it goes
local G, AX = L.G, L.AX

-- The four graves of the first mission, each with its stele, its brazier and
-- where its soul waits at first (in front of another's).
L.GRAVES = {
    { u = -10, z = 48 }, { u = 10, z = 62 }, { u = -10, z = 110 }, { u = 10, z = 124 },
}
L.BECCHINO = { x = AX + 15, z = 41 }
-- In the crypt below the gate, or on its stairs, or in its porch.
function L.in_crypt(x: number, y: number, z: number): boolean
    return z < 38.4 and z > 0 and math.abs(x - L.AX - 0.5) < 8 and (y < L.G - 0.5 or z > 26 and math.abs(x - L.AX - 0.5) < 3 and y < L.G + 6)
end
function L.at_becchino(x: number, z: number): boolean
    return math.abs(x - L.BECCHINO.x) < 13 and math.abs(z - L.BECCHINO.z) < 9
end
-- In the court of the wedding, or up in the bell tower: nobody comes there by chance.
function L.at_court(x: number, y: number, z: number): boolean
    local u = x - L.AX
    return z > 600 or y > L.G - 1 and (z > 212 and math.abs(u) < 24 or y > L.G + 3 and u < -10 and u > -20 and z > 145 and z < 155)
end
L.BRIDES = { { x = AX - 38, z = 128 }, { x = AX + 41, z = 104 }, { x = AX + 5, z = 178 } }
-- Behind the altar, the court where the wedding was to be (lisandra.luau): its middle, how far from it the wall stands, and
-- how far those who fight in it go. GRATA is what shuts the door behind the altar until the bell is struck, CHIUSA what shuts
-- the court while they fight; each a list of cells.
L.CORTE = { x = AX + 0.5, y = G + 1, z = 240.5, wall = 21, r = 13.5 }
L.GRATA, L.CHIUSA = {} :: { { number } }, {} :: { { number } }
for u = -1, 1 do
    for y = 2, 5 do table.insert(L.GRATA, { AX + u, G + y, 214 }) end
    for y = 1, 6 do table.insert(L.CHIUSA, { AX + u, G + y, 219 }) end
end
-- The bell, up in the tower that stands, and what is written here and there about whose court it is.
L.CAMPANA = { x = AX - 14.5, y = G + 32, z = 150.5 }
L.SCRITTE = {
    { x = AX - 12, y = G + 1, z = 143, says = "La campana delle nozze. Quel giorno nessuno la suonò, e la porta dietro l'altare è rimasta chiusa." },
    { x = AX, y = G - 10, z = 121, says = "Il velo se l'è preso l'acqua. Lei è passata di qui a cercarlo, e non l'ha visto: piangeva." },
    { x = AX - 5, y = G + 1, z = 256, says = "Qui doveva dire sì. Il nome della sposa è scalpellato via, con cura, da qualcuno che ne aveva paura." },
}
function L.in_nave(x: number, y: number, z: number): boolean return y > G - 0.5 and z > 150 and z < 214.5 and math.abs(x - AX - 0.5) < 19 end
-- The Celebrante's own cathedral, torn off with him and hanging in the void, as tall as the world allows (celebrante.luau);
-- and the way there, by a tear before the old one's altar (duomo.luau). `y`: where one stands.
L.DUOMO = {
    y = 20, low = 11, z0 = 1592, z1 = 1682, mid = 1636,
    -- The arch in the old cathedral's side aisle that opens onto it, and those one comes out of: one for each rock, and it is
    -- the farthest one has come to that is open (archi.luau). Each the middle of its opening.
    arch = { x = AX - 17.5, y = G + 3, z = 180.5 },
    outs = { { x = AX + 0.5, y = 22, z = 1406.5 }, { x = AX + 7.5, y = 22, z = 1462.5 }, { x = AX - 6.5, y = 22, z = 1518.5 }, { x = AX + 7.5, y = 22, z = 1565.5 } },
    isles = { { u = 0, z = 1413, rx = 9, rz = 9, p = 2 }, { u = 0, z = 1470, rx = 13, rz = 12, p = 2.4 }, { u = 0, z = 1526, rx = 13, rz = 12, p = 2.4 }, { u = 0, z = 1577, rx = 25, rz = 16, p = 5 } },
    enter = { 1412.5, 1462.5, 1518.5, 1566.5 },                 -- where one is put down again, by how far one had come
    -- Candles to step on: middle, radius; and those that burn, taller, on either side of them.
    steps = { { 0, 1427, 2.6 }, { 5, 1433, 2.6 }, { 0, 1439, 3 }, { -6, 1444, 2.6 }, { -1, 1450, 2.6 }, { 2, 1455.5, 1.8 } },
    ceri = { { -9, 1426, 2.2, 29 }, { 13, 1428, 2.4, 34 }, { -13, 1437, 2.6, 38 }, { 9, 1442, 2, 27 }, { -15, 1451, 2.2, 31 }, { 11, 1452, 2.4, 40 }, { -18, 1476, 2.6, 36 }, { 19, 1470, 2.6, 33 },
             { -12, 1490, 2, 30 }, { 13, 1497, 2.4, 41 }, { -13, 1505, 2.4, 36 }, { 19, 1524, 2.6, 38 }, { -19, 1530, 2.4, 33 }, { 12, 1546, 2.2, 36 }, { -12, 1553, 2.4, 41 } } :: { { number } },
    swings = { 1488.5, 1495.5, 1502.5, 1509.5 },                -- where the censers cross the bridge
    steli = { { x = AX + 5, z = 1416, says = "Chi viene a messa lasci fuori la fretta. Chi viene a finirla, porti una spada." },
              { x = AX - 8, z = 1475, says = "Primo sigillo: le orecchie. Così nessuno sentì che le parole andavano all'indietro." },
              { x = AX + 8, z = 1531, says = "Secondo sigillo: gli occhi. Così nessuno vide che il prete non aveva una faccia." },
              { x = AX - 6, z = 1586, says = "Terzo sigillo: la bocca. Così, quando lei disse sì, nessuno poté dire no." } },
    seals = { { x = AX + 0.5, z = 1476.5 }, { x = AX + 0.5, z = 1532.5 }, { x = AX + 0.5, z = 1586.5 } },
}
L.NAVE = { x = AX + 0.5, y = L.DUOMO.y, z0 = 1602, z1 = 1666, half = 11.5 }          -- where he is fought in it, and as far as he goes
L.VOLTA = { x = AX + 0.5, y = 32, z0 = 1726, z1 = 1784, half = 13.4 }                -- the same one turned over: its floor is the vault
-- What is not there until it is won: the bridge of the censers, the panes to run over, and the doors.
L.PASSI = { {}, {}, {} } :: { { { number } } }
for z = 1482, 1514 do for u = -2, 2 do table.insert(L.PASSI[1], { AX + u, L.DUOMO.y - 1, z }) end end
L.LASTRE = {} :: { { number } }                                  -- each pane's middle
for k = 0, 5 do
    local z = 1540 + k * 4
    for _, u in (if k % 2 == 0 then { -3, 3 } else { 0, 6 * (if k == 3 then -1 else 1) }) do table.insert(L.LASTRE, { AX + u, z }) end
end
for z = 1592, 1593 do for y = 20, 32 do for u = -4, 4 do if y - 19 <= 13 - u * u * 0.4 then table.insert(L.PASSI[3], { AX + u, y, z }) end end end end
L.messa = false       -- he is being fought: his doors are shut, and nobody else comes
function L.in_duomo(z: number): boolean return z > 1380 and z < 1840 end
function L.nowhere(z: number): boolean return z > 900 end          -- the void, wherever in it
function L.upside(z: number): boolean return z > 1704 and z < 1840 end
-- Il Borgo Fermo: the bride's village, torn off its hill and hanging in the void at seven past eleven, the minute of the
-- wedding (borgo.luau). No ground under it and no graves round it: islands, and stones to leap between them.
L.BORGO = {
    y = 31, low = 17, z0 = 900, z1 = 1340, half = 240,
    enter = { x = AX + 0.5, z = 1035.5 },
    back = { x = AX + 0.5, y = 33, z = 1032.5 },                                         -- the opening's middle, there and in the court (archi.luau)
    tear = { x = AX + 0.5, y = L.G + 3, z = 256.5 },
    -- Middle, half width, half depth, how square.
    islands = {
        soglia = { u = 0, z = 1040, rx = 9, rz = 9, p = 2 }, botteghe = { u = 0, z = 1074, rx = 20, rz = 15, p = 4 },
        canonica = { u = -48, z = 1074, rx = 13, rz = 13, p = 2.6 }, casa = { u = 48, z = 1074, rx = 13, rz = 13, p = 2.6 },
        piazza = { u = 0, z = 1126, rx = 21, rz = 22, p = 3 },
    } :: { [string]: { u: number, z: number, rx: number, rz: number, p: number } },
    islets = { { u = 19, z = 1036, r = 5 }, { u = -25, z = 1052, r = 3.4 }, { u = 66, z = 1064, r = 3.4 }, { u = -66, z = 1084, r = 3.4 } },
    pages = { { x = AX - 25 + 0.5, z = 1052.5 }, { x = AX + 66.5, z = 1064.5 }, { x = AX - 66 + 0.5, z = 1084.5 } },
    celso = { x = AX - 57 + 0.5, z = 1074.5 }, ada = { x = AX + 4.5, z = 1069.5 }, notaio = { x = AX + 45.5, z = 1083.5 },
    clock = { x = AX + 0.5, y = 51.5, z = 1134.9, r = 5 }, lever = { x = AX, y = 31, z = 1133 },
    -- Where that day goes on being that day: the morning, the wax, the reading, the answer, the signature.
    echoes = { { x = AX + 47.5, z = 1070.5 }, { x = AX - 47.5, z = 1074.5 }, { x = AX - 11.5, z = 1118.5 }, { x = AX + 11.5, z = 1125.5 }, { x = AX + 19.5, z = 1036.5 } },
    -- Whose door each letter box is by.
    doors = { { x = AX - 10, z = 1068, who = "sarta" }, { x = AX - 10, z = 1085, who = "fabbro" }, { x = AX + 10, z = 1064, who = "campanaro" }, { x = AX + 10, z = 1085, who = "forno" },
              { x = AX + 51, z = 1078, who = "sposa" } },
}
L.PONTE = {} :: { { number } }      -- the way to the square, which is not there until both sides are quiet; in the order it comes
for k = 0, 3 do
    for z = 1090 + k * 4, 1091 + k * 4 do for u = -1, 1 do table.insert(L.PONTE, { AX + u, 30, z }) end end
end
-- No field of graves from there on: nearer than one can see from the village, a strip of it showed in the void.
function L.void(_x: number, z: number): boolean return z > 640 end
function L.in_borgo(z: number): boolean return z > 900 and z < 1340 end
L.TOWERS = { { x = AX - 15, y = G + 41, z = 150 }, { x = AX + 15, y = G + 26, z = 150 } }

type Square = { [number]: number }
local squares: { [number]: Square } = {}

local function key(x: number, z: number): number
    return (x // 16 + 4096) * 8192 + (z // 16 + 4096)
end

local function put(u: number, y: number, z: number, id: number)
    if y < 1 or y > 62 then return end
    local x = u + AX
    local k = key(x, z)
    local s = squares[k]
    if s == nil then
        s = {}
        squares[k] = s
    end
    s[(y * 16 + x % 16) * 16 + z % 16] = id
end

local function at(u: number, y: number, z: number): number?
    local s = squares[key(u + AX, z)]
    return if s then s[(y * 16 + (u + AX) % 16) * 16 + z % 16] else nil
end

-- What is laid there, by u; nil outside of what is made by hand.
L.cell = at

local function box(u0: number, u1: number, y0: number, y1: number, z0: number, z1: number, id: number | (number, number, number) -> number)
    for u = u0, u1 do
        for y = y0, y1 do
            for z = z0, z1 do
                put(u, y, z, if type(id) == "function" then id(u, y, z) else id :: number)
            end
        end
    end
end

local function mul32(a: number, b: number): number
    return ((math.floor(a / 65536) * b) % 65536 * 65536 + (a % 65536) * b) % 4294967296
end

local function hash(x: number, z: number, salt: number): number
    local h = mul32(x + 0x9E3779B9, 374761393)
    h = bit32.bxor(h, mul32(z + 0x85EBCA6B, 668265263))
    h = bit32.bxor(h, mul32(salt % 4294967296, 2246822519))
    h = bit32.bxor(h, bit32.rshift(h, 13))
    h = mul32(h, 1274126177)
    return bit32.bxor(h, bit32.rshift(h, 16))
end
L.hash = hash

local function unit(x: number, z: number, salt: number): number
    return hash(x, z, salt) / 4294967296
end

local function noise(x: number, z: number, l: number, salt: number): number
    local fx, fz = x / l, z / l
    local ix, iz = math.floor(fx), math.floor(fz)
    local tx, tz = fx - ix, fz - iz
    tx, tz = tx * tx * (3 - 2 * tx), tz * tz * (3 - 2 * tz)
    local a = unit(ix, iz, salt) + (unit(ix + 1, iz, salt) - unit(ix, iz, salt)) * tx
    local b = unit(ix, iz + 1, salt) + (unit(ix + 1, iz + 1, salt) - unit(ix, iz + 1, salt)) * tx
    return a + (b - a) * tz
end

-- The ground's height: flat inside the wall, hills that grow with the distance outside.
function L.ground(x: number, z: number): number
    local u = x - AX
    local out = math.max(math.abs(u) - L.U, L.V0 - z, z - L.V1, 0)
    if out <= 2 then return G end
    local lift = math.min((out - 2) / 30, 1)
    return G + math.floor(lift * (noise(x, z, 34, 3) * 13 + noise(x, z, 11, 5) * 3 - 4) + 0.5)
end

local function inside(x: number, z: number): boolean
    return math.abs(x - AX) <= L.U + 2 and z >= L.V0 - 2 and z <= L.V1 + 2
end
L.inside = inside


-- The village (L.BORGO).
-- A piece of hill, torn off: flat above, and below as long a root as it is wide there.
local rock, rock_dark, soil = 0, 0, 0
local function isle(Y: number, cu: number, cz: number, rx: number, rz: number, p: number, deep: number, top: (number, number, number) -> number)
    for du = -math.ceil(rx) - 1, math.ceil(rx) + 1 do
        for dz = -math.ceil(rz) - 1, math.ceil(rz) + 1 do
            local u, z = cu + du, cz + dz
            local d = ((math.abs(du) / rx) ^ p + (math.abs(dz) / rz) ^ p) ^ (1 / p) + (noise(u, z, 4, 101) - 0.5) * 0.2
            if d >= 1 then continue end
            local down = math.floor(1 + (1 - d) ^ 0.7 * deep * (0.75 + noise(u, z, 5, 103) * 0.6) + unit(u, z, 105) * 2)
            for k = 1, down do put(u, Y - k, z, if k < 3 then soil elseif hash(u, z, k) % 4 == 0 then rock else rock_dark) end
            put(u, Y, z, top(u, z, d))
        end
    end
end

-- ------------------------------------------------------------ the Celebrante's own cathedral, and the way there
-- What stands at one place of it: nil where there is nothing. It is worked out for each piece as somebody comes to it, and
-- kept nowhere: it is far too much for that (celebrante.luau asks for it again, to mend what he breaks).
local D = L.DUOMO
local function pointed(a: number, half: number, from: number, to: number, h: number): boolean        -- a window, or a door, that ends in a point
    return a <= half and h >= from and h <= to - (a / half) ^ 1.6 * half * 1.5
end
local function rose(r: number, a: number, big: number, B: { [string]: number }): number?          -- r and a from its middle, big its radius
    if r > big then return nil end
    local spoke = math.floor((a / math.pi + 1) * 8 + 0.5) % 2 == 0
    local q = r / big
    return if q > 0.9 then B.marmo elseif q < 0.22 then B.vetro_oro elseif q < 0.5 then (if spoke then B.vetro_rosso else B.vetro_viola)
        elseif q < 0.58 then B.marmo else (if spoke then B.vetro_blu elseif q < 0.75 then B.vetro_oro else B.vetro_rosso)
end
function L.duomo_at(B: { [string]: number }, u: number, y: number, z: number): number?
    local a, h = math.abs(u), y - (D.y - 1)
    local d = (z - D.z0) % 10
    local dd = math.min(d, 10 - d)
    local long = D.z1 - D.z0
    local t = z - D.z0
    -- What it was torn off with.
    if h < 0 then
        if a > 24 or t < -2 or t > long + 2 then return nil end
        local edge = math.min(25 - a, t + 3, long + 3 - t, 14)
        return if -h < 1 + edge * (0.5 + noise(u, z, 6, 211) * 0.55) + unit(u, z, 213) * 2 then (if hash(u * 7 + y, z, 215) % 5 == 0 then B.pietra else B.pietra_scura) else nil
    end
    -- The two towers, at the front, each with its spire.
    if t <= 9 and a >= 15 and a <= 25 then
        local e = math.min(a - 15, 25 - a, t, 9 - t)
        if h > 34 then
            local in_ = (h - 34) * 0.55
            return if e >= in_ and e < in_ + 1.2 then B.ardesia elseif h == 42 and e >= 4 then B.croce else nil
        end
        if e > 0 or h == 0 then return if h == 0 then B.lastra_scura else nil end
        local across = if t == 0 or t == 9 then math.abs(a - 20) else math.abs(t - 4.5)
        if h % 11 == 0 then return B.marmo end
        if pointed(across, 2, 13, 20, h) or pointed(across, 2, 24, 32, h) then return if h > 22 then nil else B.vetro_viola end
        return if across > 3.9 then B.pietra_scura else B.pietra
    end
    if t < 0 or t > long or a > 23 then return nil end
    -- The front, and the far end behind the altar: a wall as high as all of it.
    if t <= 1 or t >= long - 1 then
        local front = t <= 1
        if h > 43 - a * 0.42 or a > 22 or a > 15 and h > 22 then return nil end
        if front and a <= 4 and h >= 1 and h <= 13 - a * a * 0.4 then return nil end
        if front and a <= 6 and h <= 17 - a * a * 0.32 and h >= 1 then return if t == 0 then B.marmo else B.pietra_scura end
        if front and pointed(math.abs(a - 11), 2, 5, 14, h) then return B.vetro_rosso end
        local high, big = if front then 27 else 25, if front then 8.4 else 11.6
        local r = math.sqrt(u * u + (h - high) ^ 2)
        local w = rose(r, math.atan2(h - high, u), big, B)
        if w then return w end
        if not front and h >= 3 and h <= 11 and a % 4 ~= 2 and a < 12 then return ({ B.vetro_oro, B.vetro_rosso, B.vetro_viola })[(a // 4) % 3 + 1] end
        return if a % 7 == 0 then B.pietra_scura elseif h == 18 or h == 39 then B.marmo else B.pietra
    end
    if h == 0 then
        local r = math.sqrt(u * u + (z - D.mid) ^ 2)
        if a > 21 then return B.pietra_scura end
        if r < 9.6 then return if r > 8.7 or r > 4.2 and r < 5 then B.marmo elseif math.floor((math.atan2(z - D.mid, u) / math.pi + 1) * 6) % 2 == 0 then B.marmo_scuro else B.lastra_chiara end
        if a <= 2 then return if a == 2 then B.bronzo else B.tappeto end
        if a >= 13 and a <= 15 then return B.marmo_scuro end
        return if (a // 2 + z // 2) % 2 == 0 then B.lastra else B.lastra_scura
    end
    -- Where he read from: three steps, the altar, and the pipes behind it.
    if t > long - 14 and a <= 13 then
        local s = t - (long - 14)
        if h <= math.min(s // 2, 3) and a <= 12 then return if h == math.min(s // 2, 3) and a <= 2 then B.tappeto else B.marmo end
        if s >= 9 and s <= 10 and a <= 3 and h <= 5 then return if h == 5 then B.marmo else B.marmo_scuro end
        if s == 9 and h == 6 and (a == 3 or a == 1) then return B.candela end
        if s == 12 and a >= 5 and a <= 12 then
            local pipe = 13 + math.floor(math.sin(a * 0.8) * 3 + (a - 5) * 0.7)
            if h <= pipe then return if a % 2 == 1 then B.bronzo elseif h > pipe - 2 then nil else B.ferro end
        end
    end
    -- The outer wall with its windows; what holds it up from outside.
    if a == 22 then
        if h > 21 then return nil end
        if pointed(math.abs(d - 5), 2, 4, 16, h) then return ({ B.vetro_viola, B.vetro_blu, B.vetro_rosso, B.vetro_oro })[(t // 10 + (if u > 0 then 1 else 0)) % 4 + 1] end
        return if d == 0 then B.pietra_scura elseif hash(u + z, y, 217) % 7 == 0 then B.pietra_scura else B.pietra
    end
    if a == 23 then return if d == 0 and h < 24 then B.pietra_scura else nil end
    if d == 0 and a >= 16 and a <= 22 and h > 21 and math.abs(h - (23 + (22 - a) * 1.5)) < 1.2 then return B.pietra end
    if a >= 15 and a < 22 and h == 21 + (22 - a) // 3 then return if a == 15 then B.pietra else B.ardesia end
    -- The two rows of pillars; over them the arches, the gallery and the high windows.
    if h <= 35 and dd <= 1 and a >= 13 and a <= 15 and (dd == 0 or a == 14) then
        if a == 13 and dd == 0 and (h == 9 or h == 20) then return B.lanterna end
        return if h == 1 or h == 13 or h == 22 then B.marmo elseif (t // 10) % 2 == 1 and h < 13 and hash(u * 3 + z, y, 219) % 3 > 0 then B.cera else B.pietra
    end
    if a == 14 and h <= 36 then
        if h < 12 + math.floor((5 - math.abs(d - 5)) ^ 0.8) - 1 then return nil end
        if h >= 18 and h <= 20 then return if d % 2 == 1 then nil else B.marmo end
        if pointed(math.abs(d - 5), 2, 24, 35, h) then return ({ B.vetro_blu, B.vetro_viola, B.vetro_oro })[(t // 10) % 3 + 1] end
        return if h == 17 or h == 22 then B.marmo else B.pietra
    end
    -- And the vault.
    if a <= 14 then
        local top = math.floor(41 - (a / 14) ^ 2.1 * 7)
        local below = math.floor(41 - (math.min(a + 1, 14) / 14) ^ 2.1 * 7)
        if h <= top and h >= math.min(below, top) then return if d == 0 or u == 0 then B.marmo elseif math.abs(a - dd * 2.8) < 0.9 then B.pietra else B.pietra_scura end
        -- What hangs from it.
        if d == 5 and u == 0 and h >= 25 and h < 41 then return if h == 25 then B.lanterna elseif h == 26 then B.bronzo else B.palo end
        if a == 12 and dd >= 2 and h == 1 and hash(u, z, 221) % 3 > 0 and t < long - 15 and t > 4 then return B.candela end
    end
    return nil
end
-- The same one after he has turned it over: a floor that was the vault, its walls giving way upwards, and what was the floor
-- hanging in pieces over the void.
function L.volta_at(B: { [string]: number }, u: number, y: number, z: number): number?
    local V = L.VOLTA
    local a, h = math.abs(u), y - (V.y - 1)
    local mid = (V.z0 + V.z1) // 2
    local d = (z - mid + 500) % 10
    local dd = math.min(d, 10 - d)
    local e = math.min(16 - a, z - V.z0 + 2, V.z1 + 2 - z)            -- from the wall in
    if e < 0 then return nil end
    if h < 0 then return if -h < 2 + math.min(e, 9) * (0.4 + noise(u, z, 5, 231) * 0.6) then (if hash(u + y, z, 233) % 6 == 0 then B.pietra else B.pietra_scura) else nil end
    if h == 0 then
        if e == 0 then return B.pietra_scura end
        local w = rose(math.sqrt(u * u + (z - mid) ^ 2), math.atan2(z - mid, u), 13.4, B)
        if w then return w end
        return if d == 0 then B.marmo elseif math.abs(a - dd * 2.8) < 0.9 then B.pietra elseif u == 0 then B.marmo_scuro else B.ardesia
    end
    if e <= 1 then
        local ragged = 9 + noise(u + z, z - u, 7, 235) * 17 + unit(u, z, 237) * 2
        if e == 1 then return if dd == 0 and a == 15 and h < ragged - 3 then (if h == 8 then B.lanterna else B.pietra) else nil end
        if h > ragged then return nil end
        local along = if a == 16 then math.abs(d - 5) else math.abs(a % 8 - 4)
        if along <= 2 and h >= 2 + along and h <= 11 then return if a == 16 then ({ B.vetro_blu, B.vetro_viola, B.vetro_oro })[((z - mid + 500) // 10) % 3 + 1] else B.vetro_rosso end
        return if h == 13 then B.marmo elseif hash(u + z, y, 239) % 6 == 0 then B.pietra_scura else B.pietra
    end
    -- What was the floor.
    if h >= 28 and h <= 30 and noise(u, z, 5, 241) > 0.47 then
        if h == 30 then return if a <= 2 then B.tappeto elseif (a // 2 + z // 2) % 2 == 0 then B.lastra else B.lastra_scura end
        if a >= 4 and a <= 12 and z % 3 == 0 and hash(z, u // 8, 243) % 4 ~= 0 then return if h == 29 then B.panca_giu else nil end
        if a == 3 and z % 5 == 0 then return if h == 29 then B.marmo else B.candela_giu end
    end
    -- And what is on its way between the one and the other.
    if h > 12 and h < 27 and a >= 6 then
        local cu, cy, cz = u // 8, h // 7, z // 9
        local k = hash(cu * 31 + cy, cz, 245)
        if k % 4 == 0 then
            local du, dh, dz = u - cu * 8 - 4, h - cy * 7 - 3, z - cz * 9 - 4
            if math.abs(du) + math.abs(dh) * 1.6 + math.abs(dz) < 2.4 + k // 4 % 3 * 0.5 then return if k // 16 % 3 == 0 then B.marmo elseif k // 16 % 3 == 1 then B.pietra else B.lastra_scura end
        end
    end
    return nil
end
-- The way there: his own candles for stepping stones, and three rocks of what was before the church.
local function way(B: { [string]: number })
    local Y = D.y - 1
    for i, o in D.isles do
        isle(Y, o.u, o.z, o.rx, o.rz, o.p, if i == 4 then 16 else 11, function(u, z, d)
            local r = math.sqrt((u - o.u) ^ 2 + (z - o.z) ^ 2)
            if d > 0.93 then return B.pietra_scura end
            if i == 4 then return if math.abs(u) <= 2 then B.tappeto elseif (math.abs(u) // 3 + z // 3) % 2 == 0 then B.lastra else B.lastra_chiara end
            return if math.floor(r) % 5 == 4 then B.marmo elseif math.floor(r) == 0 then B.bronzo else (if hash(u, z, 251) % 4 == 0 then B.lastra_scura else B.lastra)
        end)
    end
    -- A candle: flat above, with what has run down it; `tall`: how far down it goes.
    local function candle(cu: number, cz: number, r: number, top: number, lit: boolean)
        for u = math.floor(cu - r - 1), math.ceil(cu + r + 1) do
            for z = math.floor(cz - r - 1), math.ceil(cz + r + 1) do
                local q = math.sqrt((u - cu) ^ 2 + (z - cz) ^ 2)
                local runs = q > r and q <= r + 0.9 and unit(u, z, 253) > 0.35
                if q > r and not runs then continue end
                local first = if runs then top - 1 - math.floor(unit(u, z, 255) * 3) else top
                for y = 2, first do
                    if q < r - 1.6 and y < top - 2 then continue end
                    if runs and y < first - 3 - unit(z, u, 257) * 9 then continue end
                    put(u, y, z, if hash(u + z, y // 3, 259) % 5 == 0 then B.intonaco else B.cera)
                end
            end
        end
        if lit then
            put(math.floor(cu), top + 1, math.floor(cz), B.palo)
            put(math.floor(cu), top + 2, math.floor(cz), B.lampione)
        end
    end
    for _, c in D.steps do candle(c[1], c[2], c[3], Y, false) end
    for _, c in D.ceri do candle(c[1], c[2], c[3], c[4], true) end
    -- Lamps and stones along it; the benches of those who were asked, all looking at the church.
    for i = 1, 3 do
        local o = D.isles[i]
        for _, s in { -1, 1 } do
            local u, z = o.u + s * math.floor(o.rx * 0.66), o.z - math.floor(o.rz * 0.5)
            put(u, Y + 1, z, B.pietra_scura); put(u, Y + 2, z, B.palo); put(u, Y + 3, z, B.palo); put(u, Y + 4, z, B.lampione)
        end
    end
    for _, o in { D.isles[2], D.isles[3] } do
        for _, s in { -1, 1 } do for k = 0, 2 do put(o.u + s * (7 + k), Y + 1, o.z + 3, B.panca) end end
    end
    for _, s in D.steli do put(s.x - AX, Y + 1, s.z, B.stele); put(s.x - AX, Y + 2, s.z, B.candela) end
    for _, s in { -1, 1 } do
        for z = 1568, 1584, 8 do
            box(s * 9, s * 9, Y + 1, Y + 4, z, z, B.marmo)
            put(s * 9, Y + 5, z, B.lampione)
        end
        for k = 0, 3 do put(s * (13 + k * 2), Y + 1, 1580, B.lapide) end
    end
end

-- All of the village, laid at once.
local function borgo(B: { [string]: number })
    local Y = L.BORGO.y - 1
    local function cobbles(u: number, z: number): number return if hash(u, z, 111) % 5 == 0 then B.ghiaia else B.ciottoli end
    local function stones(list: { { number } })
        for _, s in list do
            box(s[1], s[2], Y, Y, s[3], s[4], function(u, _, z) return cobbles(u, z) end)
            put((s[1] + s[2]) // 2, Y - 1, (s[3] + s[4]) // 2, B.terra)
        end
    end
    local function lamp(u: number, z: number)
        put(u, Y + 1, z, B.pietra_scura)
        put(u, Y + 2, z, B.palo)
        put(u, Y + 3, z, B.palo)
        put(u, Y + 4, z, B.lampione)
    end
    local I = L.BORGO.islands
    isle(Y, I.soglia.u, I.soglia.z, I.soglia.rx, I.soglia.rz, 2, 9, function(u, z, d) return if math.abs(u) < 2 or d < 0.5 then cobbles(u, z) else B.prato end)
    isle(Y, I.botteghe.u, I.botteghe.z, I.botteghe.rx, I.botteghe.rz, 4, 12, function(u, z) return if math.abs(u) > 17 or math.abs(z - 1074) > 13 then B.prato else cobbles(u, z) end)
    isle(Y, I.canonica.u, I.canonica.z, 13, 13, 2.6, 11, function(u, z) return if math.abs(z - 1074) < 2 and u > -44 then cobbles(u, z) else B.prato end)
    isle(Y, I.casa.u, I.casa.z, 13, 13, 2.6, 11, function(u, z) return if math.abs(z - 1074) < 2 and u < 52 then cobbles(u, z) else B.prato end)
    isle(Y, I.piazza.u, I.piazza.z, 21, 22, 3, 13, function(u, z, d)
        local r = math.sqrt(u * u + (z - 1122) ^ 2)
        if d > 0.94 then return B.prato end
        return if r > 14 then cobbles(u, z) elseif math.floor(r) % 5 == 4 then B.marmo_scuro elseif (u + z) % 2 == 0 then B.lastra_chiara else B.ciottoli
    end)
    for i, o in L.BORGO.islets do isle(Y, o.u, o.z, o.r, o.r, 2, 5, function(u, z) return if i == 1 then B.lastra_scura else B.prato end) end
    -- From one to the other: never more than a leap apart.
    stones({ { -1, 1, 1050, 1051 }, { -1, 1, 1054, 1055 }, { -23, -22, 1073, 1075 }, { -27, -26, 1073, 1075 }, { -31, -30, 1073, 1075 }, { -34, -34, 1073, 1075 },
             { 22, 23, 1073, 1075 }, { 26, 27, 1073, 1075 }, { 30, 31, 1073, 1075 }, { 34, 34, 1073, 1075 },
             { 11, 12, 1036, 1037 }, { -18, -17, 1057, 1058 }, { -21, -20, 1055, 1056 }, { 61, 61, 1067, 1068 }, { -62, -61, 1081, 1082 } })
    -- A house: shut, lit within, its beams showing. `way` is the side of its door, -1 west or 1 east.
    local function house(u0: number, u1: number, z0: number, z1: number, h: number, way: number, wall: number, broken: number)
        local function gone(u: number, y: number, z: number): boolean return broken > 0 and (y - Y) + (z - z0) * 0.8 > h + 6 - broken + (hash(u, z, y) % 100) / 40 end
        for u = u0, u1 do
            for z = z0, z1 do
                local eu, ez = u == u0 or u == u1, z == z0 or z == z1
                for y = Y + 1, Y + h do
                    if not (eu or ez) or gone(u, y, z) then continue end
                    local beam = eu and ez or y == Y + 4 or y == Y + h or (y > Y + 4 and (if eu then z - z0 else u - u0) % 3 == 0)
                    put(u, y, z, if y == Y + 1 and not beam then B.pietra elseif beam then B.trave else wall)
                end
                put(u, Y + h, z, if gone(u, Y + h, z) then 0 else B.trave)
            end
        end
        local mid = (u1 - u0) / 2
        for i = 0, math.floor(mid) + 1 do
            for z = z0 - 1, z1 + 1 do
                for _, u in { u0 - 1 + i, u1 + 1 - i } do
                    if gone(u, Y + h + i, z) then continue end
                    put(u, Y + h + i, z, B.tegola)
                    if (z == z0 or z == z1) and i > 0 then for a = u0 - 1 + i, u1 + 1 - i do if at(a, Y + h + i, z) == nil then put(a, Y + h + i, z, wall) end end end
                end
            end
        end
        local face, m = if way < 0 then u0 else u1, (z0 + z1) // 2
        put(face, Y + 1, m, B.assi)
        put(face, Y + 2, m, B.assi)
        put(face, Y + 3, m, B.trave)
        for _, z in { z0 + 1, z1 - 1 } do put(face, Y + 2, z, B.finestra) end
        for z = z0 + 1, z1 - 1, 2 do if not gone(face, Y + 6, z) then put(face, Y + 6, z, B.finestra) end end
        put(u1 - 1, Y + h + 3, z1 - 1, B.pietra)
        put(u1 - 1, Y + h + 4, z1 - 1, B.pietra)
    end
    house(-17, -11, 1062, 1070, 7, 1, B.intonaco, 0)
    house(-17, -11, 1079, 1087, 7, 1, B.intonaco_scuro, 6)
    house(11, 17, 1062, 1070, 8, -1, B.intonaco_scuro, 0)
    house(11, 17, 1079, 1087, 7, -1, B.intonaco, 4)
    -- What each of them is, before its door: a gown on its stand, the anvil, the ropes, the oven.
    put(-10, Y + 1, 1064, B.palo); put(-10, Y + 2, 1064, B.marmo)
    put(-10, Y + 1, 1081, B.ferro); box(-17, -17, Y + 8, Y + 11, 1080, 1080, B.pietra)
    box(10, 10, Y + 1, Y + 3, 1068, 1068, B.palo); put(10, Y + 4, 1068, B.bronzo)
    put(10, Y + 1, 1081, B.mattoni); put(10, Y + 2, 1081, B.finestra)
    for _, d in L.BORGO.doors do
        put(d.x - AX, Y + 1, d.z, B.buca)
    end
    -- The well in the middle, and the water that was being drawn, still in the air.
    for u = -2, 2 do for z = 1072, 1076 do
        local r = math.max(math.abs(u), math.abs(z - 1074))
        if math.abs(u) + math.abs(z - 1074) < 4 then put(u, Y + 1, z, if r == 2 then B.pietra else B.acqua) end
    end end
    box(-2, -2, Y + 2, Y + 4, 1074, 1074, B.palo); box(2, 2, Y + 2, Y + 4, 1074, 1074, B.palo); box(-2, 2, Y + 5, Y + 5, 1074, 1074, B.trave)
    for _, c in { { -7, 1062 }, { 7, 1062 }, { -7, 1086 }, { 7, 1086 }, { -4, 1046 }, { 4, 1046 } } do lamp(c[1], c[2]) end
    -- La soglia: two posts of what was the road's gate, and what is carved between them.
    for _, s in { -1, 1 } do box(s * 4, s * 4, Y + 1, Y + 5, 1032, 1032, B.pietra); put(s * 4, Y + 6, 1032, B.lampione) end
    put(3, Y + 1, 1038, B.stele); put(3, Y + 2, 1038, B.candela)
    -- The rock of the signature: a table, two seats, one of them never used.
    box(18, 20, Y + 1, Y + 1, 1038, 1038, B.marmo_scuro); put(18, Y + 2, 1038, B.candela)

    -- La canonica: three walls and no roof; over everything the wax that came down in one day.
    for u = -59, -40 do
        for z = 1066, 1082 do
            local eu, ez = u == -59 or u == -40, z == 1066 or z == 1082
            if at(u, Y, z) == nil then continue end
            put(u, Y, z, if (u // 2 + z // 2) % 2 == 0 then B.lastra else B.lastra_scura)
            if not (eu or ez) or u == -40 and math.abs(z - 1074) < 4 then continue end
            local h = 3 + math.floor(noise(u, z, 6, 121) * 5 + (if u < -52 then 2 else 0))
            for y = 1, h do
                local w = y >= 3 and y <= 5 and (if ez then (u % 5 == 1 or u % 5 == 2) else (z % 5 == 1 or z % 5 == 2))
                put(u, Y + y, z, if w then B.vetro_oro elseif y == h and hash(u, z, 123) % 3 > 0 then B.cera else B.mattoni)
            end
            if hash(u, z, 125) % 3 == 0 then for y = 1, h - 1 do if hash(u, z, y + 200) % 4 > 0 then put(u + (if u == -59 then 1 elseif u == -40 then -1 else 0), Y + y, z + (if z == 1066 then 1 elseif z == 1082 then -1 else 0), B.cera) end end end
        end
    end
    box(-59, -58, Y + 1, Y + 5, 1072, 1076, B.assi)                         -- his confessional, and he in the middle of it
    box(-58, -58, Y + 1, Y + 3, 1074, 1074, 0)
    box(-58, -58, Y + 6, Y + 6, 1073, 1075, B.trave); put(-58, Y + 7, 1074, B.croce)
    for _, z in { 1072, 1073, 1075, 1076 } do put(-57, Y + 1, z, B.cera); if z % 2 == 0 then put(-57, Y + 2, z, B.cera) end end
    put(-57, Y + 3, 1072, B.candela); put(-57, Y + 3, 1076, B.candela)
    put(-57, Y + 1, 1074, B.cera_bassa)
    for _, c in { { -54, 1067 }, { -47, 1081 }, { -42, 1067 }, { -50, 1067 } } do put(c[1], Y + 1, c[2], B.cera_bassa); put(c[1], Y + 2, c[2], B.candela) end
    lamp(-38, 1069); lamp(-38, 1079)

    -- La casa della sposa: the only one with all its tiles; a garden, the table laid.
    house(52, 58, 1070, 1078, 8, -1, B.intonaco_rosa, 0)
    for z = 1069, 1079 do put(50, Y + 4, z, B.trave); put(51, Y + 4, z, B.trave) end
    for _, z in { 1069, 1079 } do box(50, 50, Y + 1, Y + 3, z, z, B.trave) end
    for u = 37, 57 do
        for z = 1062, 1086 do
            if at(u, Y, z) == B.prato and at(u, Y + 1, z) == nil and hash(u, z, 131) % 4 == 0 then put(u, Y + 1, z, B.fiore) end
        end
    end
    box(43, 47, Y + 1, Y + 1, 1082, 1082, B.assi); put(43, Y + 2, 1082, B.candela)       -- the notary's
    for u = 41, 47 do put(u, Y + 1, 1064, B.marmo) end                                      -- laid for thirty
    put(42, Y + 2, 1064, B.candela); put(46, Y + 2, 1064, B.candela)
    lamp(40, 1068); lamp(40, 1080)

    -- La piazza: the tower with the clock, and the arches of flowers they were to come out through.
    local function brick(u: number, y: number, z: number): number return if hash(u * 5 + z, y, 141) % 7 == 0 then B.mattoni_rotti else B.mattoni end
    for u = -6, 6 do
        for z = 1135, 1145 do
            local corner = math.abs(u) == 6 and (z == 1135 or z == 1145)
            if at(u, Y, z) == nil then for k = 0, 3 do put(u, Y - k, z, B.pietra_scura) end end
            local rim = math.abs(u) == 6 or z == 1135 or z == 1145
            for y = Y + 1, Y + 28 do if rim then put(u, y, z, if corner or y == Y + 14 or y == Y + 28 then B.pietra_scura else brick(u, y, z)) end end
        end
    end
    for i = 0, 3 do for u = -6 + i, 6 - i do for z = 1135 + i, 1145 - i do if math.abs(u) == 6 - i or z == 1135 + i or z == 1145 - i then put(u, Y + 29 + i, z, B.tegola) end end end end
    local cy = math.floor(L.BORGO.clock.y)
    for u = -6, 6 do
        for y = cy - 6, cy + 6 do
            local r = math.sqrt(u * u + (y - cy) ^ 2)
            if r < 5.3 then put(u, y, 1135, B.quadrante) elseif r < 6.3 then put(u, y, 1135, B.bronzo) end
        end
    end
    box(-2, 2, Y + 1, Y + 4, 1135, 1135, B.ferro)
    box(-3, -3, Y + 1, Y + 5, 1134, 1134, B.marmo); box(3, 3, Y + 1, Y + 5, 1134, 1134, B.marmo); box(-3, 3, Y + 6, Y + 6, 1134, 1134, B.marmo)
    put(0, Y + 1, 1133, B.leva)
    for _, s in { -1, 1 } do
        for _, z in { 1110, 1118, 1128 } do lamp(s * 16, z) end
        for z = 1106, 1108, 2 do
            box(s * 4, s * 4, Y + 1, Y + 4, z, z, B.rosa)
            for u = 1, 3 do put(s * u, Y + 5 + (if u < 3 then 1 else 0), z, B.rosa) end
            put(0, Y + 6, z, B.rosa)
        end
    end
    -- What else came off, and has been about to fall ever since.
    for i = 1, 54 do
        local a = i * 2.4
        local r = 26 + unit(i, 3, 151) * 62
        local u, z = math.floor(math.cos(a) * r * 1.2), math.floor(1086 + math.sin(a) * r)
        local y = 12 + hash(i, 7, 153) % 44
        local clear = true
        for _, o in L.BORGO.islands do if math.abs(u - o.u) < o.rx + 5 and math.abs(z - o.z) < o.rz + 5 and y < 46 then clear = false end end
        for _, o in L.BORGO.islets do if math.abs(u - o.u) < 8 and math.abs(z - o.z) < 8 then clear = false end end
        if math.abs(u) < 36 and z > 1046 and z < 1106 and y > 26 then clear = false end
        if not clear then continue end
        local kind, s = i % 5, 1 + hash(i, 9, 155) % 3
        for a_ = -s, s do for b = -s, s do for c = -s, s do
            if a_ * a_ + b * b * 1.6 + c * c > s * s + 0.5 then continue end
            put(u + a_, y + b, z + c, if kind == 0 then B.tegola elseif kind == 1 then (if b == s // 1 then B.prato else B.terra) elseif kind == 2 then B.mattoni_rotti elseif kind == 3 then B.trave else B.pietra)
        end end end
        if kind == 1 then put(u, y + s, z, B.lampione) end
    end
end

function L.build(B: { [string]: number })
    local AIR = 0

    -- A cypress: a dark flame of leaves on a short trunk. `set` is where it goes.
    local function cypress(set: (number, number, number, number) -> (), u: number, y: number, z: number, h: number)
        for k = 1, h do
            local r = if k < 2 then 0 elseif k < h * 0.65 then 1.5 elseif k < h - 1 then 1.1 else 0
            for a = -1, 1 do
                for b = -1, 1 do
                    if a * a + b * b <= r * r then set(u + a, y + k, z + b, B.cipresso) end
                end
            end
            if k < h - 1 then set(u, y + k, z, B.tronco) end
        end
    end
    local function dead_tree(set: (number, number, number, number) -> (), u: number, y: number, z: number, h: number)
        for k = 1, h do set(u, y + k, z, B.tronco) end
        local a = if h % 2 == 0 then 1 else -1
        set(u + a, y + h - 1, z, B.tronco)
        set(u + a * 2, y + h, z, B.tronco)
        set(u - a, y + h - 2, z, B.tronco)
        set(u, y + h - 2, z + a, B.tronco)
        set(u, y + h - 1, z + a * 2, B.tronco)
        set(u, y + h + 1, z - a, B.tronco)
    end
    local function grave(set: (number, number, number, number) -> (), u: number, y: number, z: number, h: number)
        local kind = h % 12
        if kind < 5 then
            set(u, y + 1, z, B.lapide)
        elseif kind < 8 then
            set(u, y + 1, z, B.croce)
        elseif kind == 8 then
            set(u, y + 1, z, B.pietra)
            set(u, y + 2, z, B.croce)
        elseif kind == 9 then
            set(u, y + 1, z, B.lapide_rotta)
        else
            return
        end
        set(u, y, z - 1, B.terra)
        if kind ~= 9 then set(u, y, z - 2, B.terra) end
        if kind == 3 then set(u, y + 1, z - 1, B.candela) end
        if kind == 6 then set(u, y + 1, z - 1, B.fiore) end
    end

    local function lamp_post(u: number, z: number)
        put(u, G + 1, z, B.pietra_scura)
        put(u, G + 2, z, B.palo)
        put(u, G + 3, z, B.palo)
        put(u, G + 4, z, B.lanterna)
    end

    -- ------------------------------------------------ paths and the plaza
    local function paved(u: number, z: number): number
        local h = hash(u, z, 9) % 10
        return if h == 0 then B.erba elseif h < 3 then B.ghiaia else B.lastra
    end
    for z = GATE_Z + 4, 149 do
        for u = -3, 3 do put(u, G, z, if math.abs(u) == 3 and hash(u, z, 11) % 2 == 0 then B.erba else paved(u, z)) end
    end
    for u = -48, 48 do
        for z = 88, 92 do put(u, G, z, paved(u, z)) end
    end
    for u = 3, 17 do for z = 41, 43 do put(u, G, z, paved(u, z)) end end
    for u = -11, 11 do
        for z = 79, 101 do
            local d = math.sqrt(u * u + (z - 90) ^ 2)
            if d < 11.4 then put(u, G, z, if d > 10.2 then B.pietra_scura elseif (u + z) % 2 == 0 then B.lastra else B.lastra_scura) end
        end
    end

    -- ------------------------------------------------ the wall and the gate
    for u = -L.U, L.U do
        for _, z in { L.V0, L.V1 } do
            local pillar = u % 8 == 0
            for y = G + 1, G + (if pillar then 5 else 2) do put(u, y, z, if pillar then B.mattoni else B.pietra) end
            if pillar then put(u, G + 6, z, B.croce) else for y = G + 3, G + 4 do put(u, y, z, B.ringhiera_x) end end
        end
    end
    for z = L.V0, L.V1 do
        for _, u in { -L.U, L.U } do
            local pillar = z % 8 == 0
            for y = G + 1, G + (if pillar then 5 else 2) do put(u, y, z, if pillar then B.mattoni else B.pietra) end
            if pillar then put(u, G + 6, z, B.croce) else for y = G + 3, G + 4 do put(u, y, z, B.ringhiera_z) end end
        end
    end
    -- The gate: two great pillars, and between them, where the leaves would be,
    -- the porch of the crypt one comes up from.
    for _, s in { -1, 1 } do
        box(s * 5 - 1, s * 5 + 1, G + 1, G + 9, GATE_Z - 1, GATE_Z + 1, B.mattoni)
        box(s * 5 - 1, s * 5 + 1, G + 10, G + 10, GATE_Z - 1, GATE_Z + 1, B.marmo)
        put(s * 5, G + 11, GATE_Z, B.lanterna)
        put(s * 5, G + 5, GATE_Z + 2, B.teschio)
        for u = 6, 14 do
            for y = G + 1, G + 5 do put(s * u, y, GATE_Z, if y < G + 2 then B.pietra else B.ringhiera_x) end
        end
    end
    do
        local C = L.CRIPTA_Y
        local function old(u: number, y: number, z: number): number return if hash(u * 7 + y, z, 41) % 5 == 0 then B.mattoni_rotti else B.mattoni end
        -- The hall: a barrel of brick on two rows of pillars, the dead in their niches.
        box(-8, 8, C - 1, C + 8, 2, 18, B.pietra_scura)
        box(-7, 7, C, C + 7, 3, 17, old)
        box(-6, 6, C, C, 4, 17, function(u: number, _: number, z: number) return if (u + z) % 2 == 0 then B.lastra else B.lastra_scura end)
        for z = 4, 16 do
            for u = -6, 6 do
                local top = if math.abs(u) < 3 then 6 elseif math.abs(u) < 5 then 5 else 4
                for y = C + 1, C + top do put(u, y, z, 0) end
            end
        end
        box(-1, 1, C, C, 4, 17, B.tappeto)
        for _, z in { 6, 10, 14 } do
            for _, s in { -1, 1 } do
                box(s * 3, s * 3, C + 1, C + 5, z, z, B.marmo_scuro)
                put(s * 3, C + 4, z, B.lanterna_piccola)
            end
        end
        for _, z in { 4, 8, 12, 16 } do
            for _, s in { -1, 1 } do
                -- A niche: a coffin on its shelf, a skull over it.
                box(math.min(s * 6, s * 7), math.max(s * 6, s * 7), C + 1, C + 1, z, z, B.pietra)
                put(s * 6, C + 2, z, B.bara)
                put(s * 7, C + 2, z, B.bara)
                put(s * 7, C + 3, z, 0)
                put(s * 6, C + 4, z, B.teschio)
                put(s * 5, C + 1, z, if z % 8 == 0 then B.candela else 0)
            end
        end
        -- The altar with the blade, and a way round it.
        box(-1, 1, C + 1, C + 1, L.ALTARE.z - 1, L.ALTARE.z + 1, B.gradino)
        box(-1, 1, C + 1, C + 1, L.ALTARE.z, L.ALTARE.z, B.marmo)
        for _, u in { -1, 1 } do put(u, C + 2, L.ALTARE.z, B.candela) end
        -- The way home: an iron frame in the end wall.
        for u = -2, 2 do for y = C + 1, C + 5 do put(u, y, 3, if math.abs(u) == 2 or y == C + 5 then B.marmo_scuro else B.ferro) end end
        put(-2, C + 1, 5, B.fiamma)
        put(2, C + 1, 5, B.fiamma)
        box(-1, 1, C + 1, C + 4, 17, 17, 0)
        box(-1, 1, C, C, 17, 17, B.lastra_scura)
        -- The stairs, half a block a step, and the porch over their head.
        box(-3, 3, G + 1, G + 6, 26, 38, B.mattoni)
        for z = 26, 38 do
            for k = 0, 3 do box(-3 + k, 3 - k, G + 7 + k, G + 7 + k, z, z, if k == 3 then B.marmo_scuro else B.ardesia) end
        end
        for i = 1, 20 do
            local z = 17 + i
            local low = C + math.min(i, 14) / 2
            local top = math.floor(low)
            box(-2, 2, math.max(C - 1, top - 2), if z > 26 then G else top + 5, z, z, old)
            for y = top, math.max(top + 4, if z > 26 then G + 4 else 0) do
                for u = -1, 1 do put(u, y, z, if y > top then 0 else B.lastra_scura) end
            end
            if low > top then for u = -1, 1 do put(u, top + 1, z, B.gradino) end end
            if i % 5 == 0 and i < 16 then for _, s in { -1, 1 } do put(s * 2, top + 3, z, B.lanterna_piccola) end end
        end
        -- The door, its two columns, and over it what is written on every such door.
        box(-1, 1, G + 1, G + 4, 38, 38, 0)
        box(0, 0, G + 5, G + 5, 38, 38, 0)
        for _, s in { -1, 1 } do
            box(s * 3, s * 3, G + 1, G + 6, 39, 39, B.marmo)
            put(s * 3, G + 7, 39, B.lanterna)
            put(s * 2, G + 1, 39, B.fiamma)
        end
        put(0, G + 6, 39, B.teschio)
        put(0, G + 8, 38, B.vetro_viola)
        put(0, G + 11, 38, B.croce)
        for u = -3, 3 do put(u, G, 39, B.marmo_scuro) end
    end

    -- ------------------------------------------------ the avenue
    for i = 0, 14 do
        local z = 36 + i * 8
        if math.abs(z - 90) > 11 then
            for _, s in { -1, 1 } do cypress(put, s * 6, G, z, 9 + hash(z, s, 21) % 4) end
        end
        if i % 2 == 0 and math.abs(z - 90) > 11 then
            lamp_post(-4, z + 4)
            lamp_post(4, z + 4)
        end
    end
    for _, s in { -1, 1 } do
        lamp_post(s * 9, 82)
        lamp_post(s * 9, 98)
        lamp_post(s * 26, 87)
        lamp_post(s * 26, 93)
        lamp_post(s * 44, 87)
    end
    lamp_post(-7, 141)
    lamp_post(7, 141)

    -- In the plaza's middle, a hooded lady in marble with her scythe: whoever
    -- carved her had met her.
    box(-3, 3, G + 1, G + 1, 87, 93, B.pietra_scura)
    box(-2, 2, G + 2, G + 3, 88, 92, B.marmo)
    for y = G + 4, G + 9 do
        local r = if y < G + 7 then 1 else 0
        for u = -1, 1 do for z = 89, 91 do
            if math.abs(u) + math.abs(z - 90) <= r + 1 then put(u, y, z, B.marmo) end
        end end
    end
    box(-1, 1, G + 10, G + 12, 89, 91, B.marmo)
    put(0, G + 11, 89, B.vetro_viola)       -- the dark of the hood, a light in it
    put(0, G + 10, 89, B.pietra_scura)
    put(0, G + 13, 91, B.marmo)
    for y = G + 4, G + 15 do put(2, y, 89, B.palo) end
    for u = -2, 2 do put(u, G + 15 + (if u < 0 then -1 else 0), 89, B.ferro) end
    put(-3, G + 13, 89, B.ferro)
    for _, c in { { -3, 87 }, { 3, 87 }, { -3, 93 }, { 3, 93 } } do put(c[1], G + 2, c[2], B.candela) end

    -- ------------------------------------------------ what is kept clear of graves
    local function clear(u: number, z: number): boolean
        if math.abs(u) < 8 or z < 34 or z > 142 then return false end
        if math.abs(z - 90) < 6 or u * u + (z - 90) ^ 2 < 170 then return false end
        if u > 8 and u < 32 and z < 54 then return false end                       -- the gravedigger's
        for _, s in { -1, 1 } do                                                    -- the mausoleums
            for _, m in { 68, 112 } do
                if math.abs(u - s * 31) < 9 and math.abs(z - m) < 9 then return false end
            end
        end
        for _, g in L.GRAVES do
            if math.abs(u - g.u) < 4 and math.abs(z - g.z) < 5 then return false end
        end
        return true
    end
    for u = -54, 54, 4 do
        for z = 36, 140, 5 do
            local h = hash(u, z, 31)
            if clear(u, z) then
                if h % 23 == 0 then dead_tree(put, u, G, z, 4 + h % 3)
                elseif h % 29 == 1 then cypress(put, u, G, z, 7 + h % 4)
                else grave(put, u + h % 2, G, z, h // 64) end
            end
        end
    end
    for z = 150, 264, 6 do                    -- beside the cathedral, and the court
        for _, s in { -1, 1 } do
            for u = 28, 52, 6 do
                local h = hash(u * s, z, 33)
                if h % 7 == 0 then cypress(put, u * s, G, z, 8 + h % 4) else grave(put, u * s, G, z, h // 64) end
            end
        end
    end

    -- ------------------------------------------------ the four graves of the mission
    for _, g in L.GRAVES do
        local s = if g.u < 0 then -1 else 1
        box(g.u - 1, g.u + 1, G, G, g.z - 2, g.z + 2, B.lastra_scura)
        box(g.u - 1, g.u + 1, G + 1, G + 1, g.z + 1, g.z + 1, B.marmo)
        box(g.u, g.u, G + 1, G + 3, g.z + 1, g.z + 1, B.marmo)
        put(g.u, G + 2, g.z + 1, B.stele)
        put(g.u, G + 4, g.z + 1, B.croce)
        put(g.u - s, G + 1, g.z - 2, B.braciere)
        for k = 1, math.abs(g.u) - 4 do
            put(s * (3 + k), G, g.z, B.ghiaia)
            put(s * (3 + k), G, g.z - 1, B.ghiaia)
        end
    end

    -- ------------------------------------------------ the gravedigger's: a hut, coffins, a fresh grave
    box(20, 27, G + 1, G + 4, 37, 46, B.assi)
    box(21, 26, G + 1, G + 4, 38, 45, AIR)
    box(20, 27, G, G, 37, 46, B.assi)
    for z = 36, 47 do
        for i = 0, 4 do
            put(19 + i, G + 5 + i, z, B.ardesia)
            put(28 - i, G + 5 + i, z, B.ardesia)
            if z == 37 or z == 46 then for u = 20 + i, 27 - i do put(u, G + 5 + i, z, B.assi) end end
        end
    end
    for _, c in { { 20, 37 }, { 27, 37 }, { 20, 46 }, { 27, 46 } } do box(c[1], c[1], G + 1, G + 4, c[2], c[2], B.tronco) end
    box(20, 20, G + 1, G + 3, 41, 42, AIR)
    put(20, G + 3, 44, B.vetro_oro)
    put(24, G + 3, 37, B.vetro_oro)
    put(24, G + 4, 42, B.lanterna)
    put(26, G + 1, 44, B.bara)
    box(23, 25, G + 1, G + 1, 39, 39, B.bara)
    put(19, G + 3, 40, B.lanterna)
    for _, z in { 48, 50 } do for u = 21, 23 do put(u, G + 1, z, B.bara) end end
    put(22, G + 2, 48, B.bara)
    box(11, 12, G - 1, G, 47, 49, AIR)         -- a fresh one, open
    box(13, 14, G + 1, G + 1, 47, 49, B.terra)
    put(13, G + 2, 48, B.terra)
    put(11, G + 1, 50, B.lapide)
    lamp_post(12, 38)

    -- ------------------------------------------------ four mausoleums along the plaza's arms
    for _, s in { -1, 1 } do
        for _, m in { 68, 112 } do
            local c = s * 31
            local function mu(d: number): number return c - s * d end     -- d: from its middle towards the avenue
            box(math.min(mu(-6), mu(6)), math.max(mu(-6), mu(6)), G, G, m - 5, m + 5, B.lastra_scura)
            box(math.min(mu(-6), mu(3)), math.max(mu(-6), mu(3)), G + 1, G + 6, m - 4, m + 4, B.marmo_scuro)
            box(math.min(mu(-5), mu(2)), math.max(mu(-5), mu(2)), G + 1, G + 6, m - 3, m + 3, AIR)
            box(math.min(mu(3), mu(3)), math.max(mu(3), mu(3)), G + 1, G + 3, m - 1, m + 1, AIR)
            put(mu(3), G + 4, m, AIR)
            put(mu(3), G + 5, m, B.teschio)
            for _, dz in { -4, -2, 2, 4 } do
                for y = G + 1, G + 6 do put(mu(6), y, m + dz, B.marmo) end
            end
            for i = 0, 4 do                      -- its gable
                for d = -7, 7 do
                    put(mu(d), G + 7 + i, m - 5 + i, B.ardesia)
                    put(mu(d), G + 7 + i, m + 5 - i, B.ardesia)
                    if d == 6 or d == -6 then for z = m - 4 + i, m + 4 - i do put(mu(d), G + 7 + i, z, B.marmo) end end
                end
            end
            box(math.min(mu(6), mu(-6)), math.max(mu(6), mu(-6)), G + 12, G + 12, m, m, B.ardesia)
            put(mu(6), G + 9, m, B.vetro_viola)
            box(math.min(mu(-4), mu(-2)), math.max(mu(-4), mu(-2)), G + 1, G + 1, m - 1, m + 1, B.marmo)   -- who lies here
            put(mu(-3), G + 2, m, B.bara)
            put(mu(-5), G + 3, m, B.vetro_viola)
            put(mu(-5), G + 1, m - 3, B.candela)
            put(mu(-5), G + 1, m + 3, B.candela)
            for k = 7, math.abs(c) - 22 + 12 do
                if math.abs(mu(k)) > 3 then put(mu(k), G, m, B.ghiaia); put(mu(k), G, m + 1, B.ghiaia) end
            end
        end
    end

    -- ------------------------------------------------ the cathedral
    local C0, C1 = 150, 214
    local function glass(u: number, y: number): number
        return ({ B.vetro_viola, B.vetro_blu, B.vetro_rosso, B.vetro_oro })[(math.abs(u) + y // 2) % 4 + 1]
    end
    local function gone(u: number, y: number, z: number): boolean   -- what time took: the east side past the middle, from above
        local hole = 15 - math.sqrt((u - 9) ^ 2 * 0.7 + (z - 190) ^ 2 * 0.5)
        return hole > 0 and y > G + 30 - hole * 1.6 + (hash(u, z, y) % 100) / 25
    end
    local function wall(u: number, y: number, z: number, id: number)
        if not gone(u, y, z) then put(u, y, z, id) end
    end
    local function stone(u: number, y: number, z: number): number
        local h = hash(u * 7 + z, y, 41) % 9
        return if h == 0 then B.mattoni_rotti elseif h == 1 then B.pietra else B.mattoni
    end
    box(-19, 19, G, G, C0, C1, function(u, _, z)
        return if math.abs(u) <= 1 then B.tappeto elseif (u // 2 + z // 2) % 2 == 0 then B.lastra else B.lastra_scura
    end)
    for z = C0, C1 do
        local d = z % 8                        -- a bay is eight long, a column where d is 0
        for _, s in { -1, 1 } do
            for y = G + 1, G + 14 do           -- the aisles' outer walls and their lancets
                local w = (d == 3 or d == 4 or d == 5) and y >= G + 4 and y <= G + (if d == 4 then 11 else 10)
                wall(s * 18, y, z, if w then (if d == 4 then glass(4, y) else glass(1, y)) else stone(s * 18, y, z))
            end
            if d == 0 then                      -- buttresses
                for y = G + 1, G + 11 do put(s * 19, y, z, B.pietra_scura) end
                for y = G + 1, G + 7 do put(s * 20, y, z, B.pietra_scura) end
                put(s * 19, G + 12, z, B.croce)
            end
            for i = 0, 9 do wall(s * (18 - i), G + 15 + i // 3, z, B.ardesia) end
            if d == 0 then                      -- the arcade's columns
                for y = G + 1, G + 26 do put(s * 8, y, z, if y == G + 1 or y == G + 9 then B.marmo else B.pietra_scura) end
                put(s * 7, G + 1, z, B.marmo)
                put(s * 9, G + 1, z, B.marmo)
                put(s * 7, G + 5, z, B.candela)
                put(s * 7, G + 4, z, B.marmo)
            else
                local arch = G + 13 - math.floor(math.abs(d - 4) ^ 1.6 * 0.6)
                for y = arch, G + 26 do
                    local w = (d == 3 or d == 4 or d == 5) and y >= G + 19 and y <= G + 23
                    wall(s * 8, y, z, if w then glass(d, y) else stone(s * 8, y, z))
                end
            end
            for i = 0, 9 do                     -- the nave's roof
                wall(s * (9 - i), G + 27 + i, z, B.ardesia)
                if i > 0 and z < C1 then wall(s * (9 - i), G + 26 + i, z, B.assi) end
            end
            if d == 0 then                      -- ribs across the nave
                for i = 0, 7 do
                    local y = G + 26 + math.floor(math.sqrt(64 - (7 - i) ^ 2) * 0.9)
                    for t = 0, 1 do if not gone(s * (7 - i), y, z) then put(s * (7 - i), math.min(y + t, G + 26 + i + 1), z, B.pietra_scura) end end
                end
            end
        end
    end
    -- The far wall: three tall windows over the altar.
    for u = -18, 18 do
        local top = if math.abs(u) <= 8 then G + 35 - math.abs(u) else G + 14 + (18 - math.abs(u)) // 3
        for y = G + 1, top do
            local a = math.abs(u)
            local w = (a <= 1 and y >= G + 7 and y <= G + 24 - a) or ((a == 4 or a == 5) and y >= G + 7 and y <= G + 20)
                or ((a == 13 or a == 14) and y >= G + 4 and y <= G + 10)
            put(u, y, C1, if w then glass(u, y) else stone(u, y, C1))
        end
    end
    -- The front: a gable between two towers, the rose, the great door.
    local ROSE = G + 20
    for u = -12, 12 do
        local a = math.abs(u)
        for y = G + 1, G + 36 - math.max(0, a - 1) do
            local r = math.sqrt(u * u + (y - ROSE) ^ 2)
            local id: number? = stone(u, y, C0)
            if r < 6.6 then
                local spoke = math.floor((math.atan2(y - ROSE, u) / math.pi + 1) * 8 + 0.5) % 2 == 0
                id = if r > 5.8 then B.marmo elseif r < 1.6 then B.vetro_oro elseif r < 3.4 then (if spoke then B.vetro_rosso else B.vetro_viola)
                    elseif r < 3.9 then B.marmo else (if spoke then B.vetro_blu else B.vetro_rosso)
            end
            local door = a <= 3 and y <= G + 8 - math.floor(a * a / 3)
            if door then id = nil end
            if id then
                put(u, y, C0, id)
                if r >= 6.6 then put(u, y, C0 + 1, stone(u, y, C0 + 1)) end
            end
            if not door and a <= 5 and y <= G + 10 - math.floor(a * a / 4) then put(u, y, C0 - 1, B.marmo_scuro) end
        end
    end
    put(0, G + 37, C0, B.pietra)
    put(0, G + 38, C0, B.croce)
    for _, s in { -1, 1 } do
        local high = if s < 0 then 38 else 24
        for u = 11, 19 do
            for z = C0 - 4, C0 + 4 do
                local rim = u == 11 or u == 19 or z == C0 - 4 or z == C0 + 4
                local corner = (u == 11 or u == 19) and (z == C0 - 4 or z == C0 + 4)
                local top = G + high - (if s > 0 then hash(u, z, 51) % 5 + (u - 11) // 3 else 0)
                for y = G + 1, top do
                    local mid = (u == 15 or z == C0) and rim
                    local slit = mid and (y - G) % 9 >= 4 and (y - G) % 9 <= 7
                    local belfry = s < 0 and y >= G + 30 and y <= G + 36
                    if belfry and not corner then
                        put(s * u, y, z, AIR)
                    elseif rim then
                        put(s * u, y, z, if slit then B.vetro_viola elseif corner then B.pietra_scura else stone(s * u, y, z))
                    elseif y == G + 1 then
                        put(s * u, G + 1, z, AIR)
                    end
                end
                if s < 0 then
                    put(s * u, G + 29, z, B.lastra_scura)
                    for i = 0, 4 do if math.max(math.abs(u - 15), math.abs(z - C0)) == 4 - i then
                        put(s * u, G + 39 + i, z, B.ardesia)
                    end end
                end
            end
        end
    end
    -- The bell, in the tower that still stands.
    box(-15, -15, G + 35, G + 38, C0, C0, B.palo)
    box(-16, -14, G + 33, G + 34, C0 - 1, C0 + 1, B.bronzo)
    box(-17, -13, G + 32, G + 32, C0 - 2, C0 + 2, B.bronzo)
    put(-15, G + 32, C0, B.palo)
    put(-15, G + 31, C0, B.lanterna)
    do
        -- Up to it, two and a half times round the walls of the tower, half a block a step: `turn` is a cell's place round it.
        local function turn(a: number, b: number): number
            local m = math.max(math.abs(a), math.abs(b))
            local i, k = math.round(a * 3 / m), math.round(b * 3 / m)
            if k == -3 and i < 3 then return i + 3 elseif i == 3 and k < 3 then return 6 + k + 3 elseif k == 3 and i > -3 then return 12 + 3 - i end
            return 18 + 3 - k
        end
        box(-18, -12, G, G, C0 - 3, C0 + 3, B.lastra_scura)
        for a = -3, 3 do
            for b = -3, 3 do
                local m = math.max(math.abs(a), math.abs(b))
                if m < 2 then
                    if m == 0 then put(-15, G + 1, C0, B.fiamma) end
                    continue
                end
                local first = (turn(a, b) + 20) % 24          -- the first step is past the door
                for n = first, 57, 24 do
                    local top = (n + 1) / 2                     -- how high over the floor one stands on it
                    local y = G + math.floor(top)
                    if top == math.floor(top) then put(-15 + a, y, C0 + b, B.pietra) else
                        put(-15 + a, y + 1, C0 + b, B.gradino)
                        if y > G then put(-15 + a, y, C0 + b, B.pietra_scura) end
                    end
                    -- Through the bell's floor too, where a head would meet it.
                    if G + 29 > (if top == math.floor(top) then y else y + 1) and G + 29 <= y + 4 then put(-15 + a, G + 29, C0 + b, AIR) end
                end
            end
        end
        for _, y in { 9, 18, 26 } do
            for _, c in { { -4, 0 }, { 4, 0 } } do put(-15 + c[1], G + y + 1, C0 + c[2], B.lanterna) end
        end
        for a = -3, 3 do                                     -- a rail between whoever is up there and the ground
            for _, s in { -4, 4 } do
                put(-15 + a, G + 30, C0 + s, B.ringhiera_x)
                put(-15 + s, G + 30, C0 + a, B.ringhiera_z)
            end
        end
        for a = -1, 1 do                                     -- the door, on the front
            for y = G + 1, G + (if a == 0 then 4 else 3) do put(-15 + a, y, C0 - 4, AIR) end
            for z = 142, C0 - 5 do put(-15 + a, G, z, paved(a, z)) end
        end
        for _, a in { -2, 2 } do put(-15 + a, G + 3, C0 - 5, B.lanterna_piccola) end
        for u = -14, -4 do for z = 142, 143 do put(u, G, z, paved(u, z)) end end
    end

    for z = 158, 194, 3 do                      -- pews, some missing
        for _, s in { -1, 1 } do
            if hash(z, s, 61) % 5 ~= 0 then
                for u = 3, 6 do put(s * u, G + 1, z, B.panca) end
            end
        end
    end
    box(-6, 6, G + 1, G + 1, 203, 212, B.lastra_scura)     -- the altar, two steps up
    box(-6, 6, G + 1, G + 1, 202, 202, B.gradino)
    box(-2, 2, G + 2, G + 2, 207, 208, B.marmo)
    box(-1, 1, G + 2, G + 2, 207, 208, B.marmo_scuro)
    for _, u in { -2, 2 } do put(u, G + 3, 207, B.candela) end
    put(0, G + 3, 208, B.teschio)
    for _, u in { -5, 5 } do
        put(u, G + 2, 205, B.pietra_scura)
        put(u, G + 3, 205, B.fiamma)
    end
    -- Behind it, under the middle window, the door to the court: shut (B.catene) until the bell is struck.
    box(-2, 2, G + 1, G + 1, 213, 214, B.lastra_scura)
    for _, c in L.GRATA do put(c[1] - AX, c[2], c[3], B.catene) end
    for _, u in { -2, 2 } do box(u, u, G + 2, G + 6, 213, 213, B.marmo_scuro) end
    box(-2, 2, G + 6, G + 6, 213, 213, B.marmo_scuro)
    put(0, G + 6, 212, B.teschio)
    for z = 154, 210, 8 do                      -- lamps hung in the aisles
        for _, s in { -1, 1 } do
            put(s * 13, G + 13, z, B.palo)
            put(s * 13, G + 12, z, B.palo)
            put(s * 13, G + 11, z, B.lanterna)
        end
    end

    -- ------------------------------------------------ under it: the ossuary, then the flooded crypt
    local F = G - 11                             -- its floor
    local function bones(u: number, y: number, z: number): number
        local h = hash(u + z * 3, y, 71) % 8
        return if h == 0 then B.teschio elseif h < 4 then B.ossa else B.pietra_scura
    end
    box(-15, 15, F, F + 7, 162, 204, bones)
    box(-14, 14, F + 1, F + 6, 163, 203, AIR)
    for z = 168, 198, 6 do
        for _, u in { -7, 7 } do
            box(u, u, F + 1, F + 6, z, z, B.ossa)
            put(u, F + 4, z, B.teschio)
            put(u + (if u < 0 then 1 else -1), F + 3, z, B.candela)
        end
        for _, s in { -1, 1 } do
            box(s * 14, s * 14, F + 1, F + 3, z + 2, z + 4, function(_, y, zz) return if (y + zz) % 2 == 0 then B.teschio else B.ossa end)
        end
    end
    for _, s in { -1, 1 } do                     -- down from the aisles, half a block a step
        for i = 0, 21 do
            local z = 208 - i
            local top = G - i * 0.5
            local y = math.floor(top)
            for u = 15, 16 do
                for h = y + 1, math.min(y + 5, G + 1) do put(s * u, h, z, AIR) end
                put(s * u, y, z, B.lastra)
                if top ~= y then put(s * u, y + 1, z, B.mezza) end
                put(s * u, y - 1, z, B.pietra_scura)
            end
            for h = y - 1, G do
                if h > F + 7 or z > 203 then put(s * 17, h, z, B.pietra_scura) end
                if z > 204 then put(s * 14, h, z, if h == G then B.lastra else B.pietra_scura) end
            end
        end
        for u = 13, 16 do for y = F + 1, F + 4 do for z = 184, 187 do put(s * u, y, z, AIR) end end end
        for u = 13, 16 do for z = 184, 187 do put(s * u, F, z, B.pietra_scura) end end
        for z = 183, 188 do for y = F + 1, F + 5 do put(s * 17, y, z, B.pietra_scura) end end
        for u = 15, 16 do for y = F + 1, F + 5 do put(s * u, y, 183, B.pietra_scura) end end
        put(s * 13, G + 1, 209, B.candela)
    end
    -- The crypt: arches over black water, sarcophagi on islands, a walk down the middle.
    box(-13, 13, F - 1, F + 7, 120, 162, B.pietra_scura)
    box(-12, 12, F + 1, F + 5, 121, 162, AIR)
    box(-12, 12, F, F, 121, 160, B.acqua)
    box(-1, 1, F, F, 121, 162, B.lastra)
    box(-2, 2, F + 1, F + 4, 162, 162, AIR)
    for z = 126, 156, 6 do
        for _, s in { -1, 1 } do
            box(s * 4, s * 4, F, F + 5, z, z, B.mattoni)
            put(s * 3, F + 5, z, B.mattoni)
            put(s * 5, F + 5, z, B.mattoni)
            put(s * 3, F + 4, z, B.lanterna_piccola)
            box(s * 8 - 1, s * 8 + 1, F, F, z + 2, z + 4, B.pietra)
            put(s * 8, F + 1, z + 2, B.bara)
            put(s * 8, F + 1, z + 3, B.bara)
            put(s * 8, F + 1, z + 4, B.candela)
        end
    end
    put(0, F + 1, 122, B.fiamma)

    -- ------------------------------------------------ the court of the wedding
    do
        local M = L.CORTE
        local cz = 240
        for u = -26, 26 do
            for z = 215, 266 do
                local d = math.sqrt(u * u + (z - cz) ^ 2)
                if d > 25.5 and not (math.abs(u) < 5 and z < 221) then continue end
                for y = G + 1, G + 14 do put(u, y, z, AIR) end
                local a = math.atan2(z - cz, u)
                local petal = d / 14 - math.abs(math.sin(a * 4)) * 0.75
                put(u, G, z, if hash(u, z, 17) % 23 == 0 then B.terra elseif d > M.wall - 2.2 then B.pietra_scura
                    elseif d < 2.4 then B.marmo elseif d < 3.4 then B.marmo_scuro
                    elseif petal < 0.2 and d < 12.7 then B.marmo elseif d > 12.7 and d < 13.8 then B.marmo_scuro
                    elseif (u + z) % 2 == 0 then B.lastra else B.lastra_scura)
                -- The cloister round it: a pillar every so often, bars between them, roses along the top.
                if d >= M.wall - 0.5 and d < M.wall + 1.2 and not (math.abs(u) < 3 and z < cz) then
                    local bay = (a / (2 * math.pi) * 28) % 1
                    local flat = math.abs(math.sin(a)) > 0.7
                    if bay < 0.26 or bay > 0.92 then
                        for y = G + 1, G + 7 do put(u, y, z, if y == G + 1 or y == G + 7 then B.marmo else B.marmo_scuro) end
                    else
                        put(u, G + 1, z, B.pietra)
                        for y = G + 2, G + 5 do put(u, y, z, if flat then B.ringhiera_x else B.ringhiera_z) end
                        put(u, G + 6, z, B.mattoni)
                        put(u, G + 7, z, if hash(u, z, 19) % 3 == 0 then B.rosa else B.mattoni_rotti)
                    end
                    if hash(u, z, 23) % 4 == 0 then put(u, G + 8, z, B.rosa) end
                end
            end
        end
        for i = 0, 15 do                                     -- cypresses behind it
            local a = i / 16 * 2 * math.pi + 0.2
            local u, z = math.round(math.cos(a) * 24.5), cz + math.round(math.sin(a) * 24.5)
            if not (math.abs(u) < 7 and z < cz) then cypress(put, u, G, z, 9 + hash(i, 5, 27) % 5) end
        end
        -- In from the altar: three steps down between two walls, and the carpet.
        for _, s in { -1, 1 } do
            box(s * 3, s * 3, G + 1, G + 6, 215, 220, stone)
            box(s * 2, s * 2, G + 1, G + 7, 219, 220, B.marmo)
            put(s * 2, G + 8, 219, B.lanterna)
            put(s * 3, G + 7, 217, B.rosa)
        end
        box(-2, 2, G + 7, G + 7, 219, 219, B.marmo)
        put(0, G + 8, 219, B.teschio)
        box(-2, 2, G + 1, G + 1, 215, 215, B.lastra_scura)
        box(-2, 2, G + 1, G + 1, 216, 216, B.gradino)
        for z = 216, 253 do
            for u = -1, 1 do if hash(u, z, 29) % 9 > 1 then put(u, G, z, B.tappeto) end end
        end
        -- The arch she was to stand under, at the end of it.
        box(-3, 3, G + 1, G + 1, 255, 257, B.gradino)
        for _, s in { -1, 1 } do
            box(s * 3, s * 3, G + 1, G + 5, 256, 256, B.marmo)
            for y = G + 2, G + 7 do
                if hash(s, y, 31) % 3 ~= 0 then put(s * 3, y, 255, B.rosa) end
                if y > G + 3 then put(s * 4, y, 256, B.rosa) end
            end
            put(s * 3, G + 6, 256, B.rosa)
            put(s * 2, G + 7, 256, B.rosa)
            put(s * 2, G + 6, 255, B.rosa)
            put(s, G + 8, 256, B.rosa)
            put(s, G + 7, 255, B.rosa)
            put(s * 2, G + 2, 257, B.candela)
        end
        put(0, G + 8, 256, B.rosa)
        put(0, G + 7, 256, B.lanterna)
        -- The guests: stones, in two rows a side, turned to look; a black rose for each.
        for _, r in { 15.6, 17.8 } do
            for i = -5, 5 do
                local a = i * 0.155
                for _, s in { -1, 1 } do
                    local u, z = math.round(math.cos(a) * r) * s, cz + math.round(math.sin(a) * r)
                    if (i + (if r > 16 then 1 else 0)) % 2 == 0 then
                        put(u, G + 1, z, if hash(u, z, 37) % 4 == 0 then B.lapide_rotta else B.croce)
                        put(u - s, G + 1, z, B.fiore)
                    end
                end
            end
        end
        -- What was to be eaten after: two tables, and the cake.
        for _, s in { -1, 1 } do
            for i = 6, 11 do
                local z = cz + math.floor(math.sqrt(17.4 ^ 2 - i * i))
                put(s * i, G + 1, z, B.assi)
                put(s * i, G + 2, z, if i % 3 == 0 then B.candela elseif i % 3 == 1 then B.fiore else AIR)
            end
        end
        box(8, 9, G + 2, G + 2, cz + 15, cz + 15, B.marmo)
        put(8, G + 3, cz + 15, B.marmo)
        put(8, G + 4, cz + 15, B.rosa)
        for i = 0, 15 do                                     -- candles on the floor, round where they were to dance
            local a = (i + 0.5) / 16 * 2 * math.pi
            put(math.round(math.cos(a) * 14.4), G + 1, cz + math.round(math.sin(a) * 14.4), B.candela)
        end
        for i = 0, 7 do
            local a = (i + 0.5) / 8 * 2 * math.pi
            lamp_post(math.round(math.cos(a) * 19), cz + math.round(math.sin(a) * 19))
        end
    end
    for _, w in L.SCRITTE do
        put(w.x - AX, w.y, w.z, B.stele)
        put(w.x - AX, w.y + 1, w.z, if w.y > G then B.croce else B.candela)
    end

    -- ------------------------------------------------ beyond the wall
    local function outside(ctx: any)
        for cx = ctx.min_x // 8, ctx.max_x // 8 do
            for cz = ctx.min_z // 8, ctx.max_z // 8 do
                local h = hash(cx, cz, 81)
                local x, z = cx * 8 + 3 + h % 3, cz * 8 + 3 + (h // 8) % 3
                if not inside(x, z) and not L.void(x, z) then
                    local y = L.ground(x, z)
                    local k = (h // 64) % 20
                    if k < 9 then grave(core.set_block, x, y, z, h // 2048)
                    elseif k < 12 then cypress(core.set_block, x, y, z, 6 + (h // 2048) % 5)
                    elseif k < 14 then dead_tree(core.set_block, x, y, z, 4 + (h // 2048) % 3)
                    elseif k == 14 then
                        core.set_block(x, y + 1, z, B.palo)
                        core.set_block(x, y + 2, z, B.lanterna_piccola)
                    end
                end
            end
        end
    end

    -- The village is made when somebody first goes there: it is as much again as all the rest, and a
    -- mod has only so long to load in.
    local village, walked = false, false
    rock, rock_dark, soil = B.pietra, B.pietra_scura, B.terra
    core.register_mapgen("cimitero:campo", function(ctx)
        if not village and ctx.max_z > L.BORGO.z0 and ctx.min_z < 1340 and L.void(ctx.max_x, ctx.max_z) then
            village = true
            borgo(B)
        end
        if ctx.max_z > 1380 and ctx.min_z < 1592 and L.void(ctx.max_x, ctx.max_z) and not walked then
            walked = true
            way(B)
        end
        for x = ctx.min_x, ctx.max_x do
            for z = ctx.min_z, ctx.max_z do
                if L.void(x, z) then continue end
                local h = L.ground(x, z)
                core.set_block(x, 0, z, B.fondo)
                for y = 1, h - 4 do core.set_block(x, y, z, B.pietra_scura) end
                for y = math.max(h - 3, 1), h - 1 do core.set_block(x, y, z, B.terra) end
                core.set_block(x, h, z, if noise(x, z, 9, 91) > 0.72 then B.terra else B.erba)
                if hash(x, z, 93) % 47 == 0 and at(x - AX, h, z) == nil and at(x - AX, h + 1, z) == nil then core.set_block(x, h + 1, z, B.fiore) end
            end
        end
        outside(ctx)
        -- The cathedral, upright and turned over: worked out, not kept.
        local whole = if ctx.max_z >= 1589 and ctx.min_z <= 1685 then L.duomo_at elseif ctx.max_z >= 1722 and ctx.min_z <= 1788 then L.volta_at else nil
        if whole then
            for x = math.max(ctx.min_x, AX - 26), math.min(ctx.max_x, AX + 26) do
                for z = ctx.min_z, ctx.max_z do
                    for y = 4, 62 do
                        local id = whole(B, x - AX, y, z)
                        if id then core.set_block(x, y, z, id) end
                    end
                end
            end
        end
        for sx = ctx.min_x // 16, ctx.max_x // 16 do
            for sz = ctx.min_z // 16, ctx.max_z // 16 do
                local s = squares[key(sx * 16, sz * 16)]
                if s then
                    for c, id in s do
                        core.set_block(sx * 16 + (c // 16) % 16, c // 256, sz * 16 + c % 16, id)
                    end
                end
            end
        end
    end)
end

return L
