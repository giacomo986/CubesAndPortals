--!strict
-- The wasteland's shape. A road winds north (+z) for ever, half under the sand;
-- dunes, and further from it red mesas with their bands of colour. What stands
-- by the road is laid by hand on spots found from it (L.PLACES): the gate, the
-- mechanic's overturned plane, a filling station, the caravan's bus, the wrecks
-- of its people, the raiders' fort, the church. Wrecks, bones, cacti and the
-- telegraph's poles go on beyond them by a hash of the place.
-- Past the church (L.OPEN) the road is for driving: wide and level on both
-- sides, and every hundred metres it goes under something enormous.
local L = {}
L.G = 18
L.DOOR_Z = 28
L.OPEN = 500                     -- where the wide road begins
L.CANYON, L.MOUTH = 6700, 6790   -- the gorge, far up it: where it begins, and where it lets out into a hollow (divoratore.luau)
local G = L.G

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
local function unit(x: number, z: number, salt: number): number return hash(x, z, salt) / 4294967296 end
local function noise(x: number, z: number, l: number, salt: number): number
    local fx, fz = x / l, z / l
    local ix, iz = math.floor(fx), math.floor(fz)
    local tx, tz = fx - ix, fz - iz
    tx, tz = tx * tx * (3 - 2 * tx), tz * tz * (3 - 2 * tz)
    local a = unit(ix, iz, salt) + (unit(ix + 1, iz, salt) - unit(ix, iz, salt)) * tx
    local b = unit(ix, iz + 1, salt) + (unit(ix + 1, iz + 1, salt) - unit(ix, iz + 1, salt)) * tx
    return a + (b - a) * tz
end

-- The middle of the road at a z: straight for a while from the gate. Remembered: a chunk asks 16 times for each.
local roads: { [number]: number } = {}
function L.road(z: number): number
    local known = roads[z]
    if known then return known end
    local s = math.clamp((z - 50) / 60, 0, 1)
    local x = 32 + s * (math.sin(z / 47) * 16 + math.sin(z / 113 + 1) * 22 - 18.5 * math.min(1, z / 400))
    roads[z] = x
    return x
end
local road = L.road

-- By the road, `d` across from its middle; flat ground for `r` round it.
local function place(z: number, d: number, r: number): { x: number, z: number, r: number }
    return { x = math.floor(road(z) + d), z = z, r = r }
end
L.PLACES = {
    gate = place(28, 0, 14), plane = place(74, 24, 20), pump = place(128, -17, 13), bus = place(172, 15, 11),
    fort = place(330, 36, 27), church = place(440, -26, 24),
}
-- The wrecks of the caravan's four: which way each is off the road, and what it was.
L.WRECKS = {
    { at = place(206, -14, 7), kind = "taxi" }, { at = place(238, 16, 7), kind = "car" },
    { at = place(268, -18, 8), kind = "van" }, { at = place(292, 14, 7), kind = "hearse" },
}
local P = L.PLACES
L.BUGGY = { x = P.plane.x - 20, z = P.plane.z - 3 }        -- in his yard, by the road
-- Where Tobia's machine is left once he has been dragged here.
L.RELITTO = { x = P.church.x + 16, z = P.church.z + 6 }
-- In the little church and round it nobody is set upon: people talk there.
function L.calm(x: number, z: number): boolean return (x - P.church.x) ^ 2 + (z - P.church.z) ^ 2 < 24 * 24 end
L.MECCANICO = { x = P.plane.x - 9, z = P.plane.z - 3 }

local flats: { { x: number, z: number, r: number } } = {}
for _, p in { P.gate, P.plane, P.pump, P.bus, P.fort, P.church } do table.insert(flats, p) end
for _, w in L.WRECKS do table.insert(flats, w.at) end

-- How far from the road's middle the ground is level there.
local function verge(z: number): number return 7 + 10 * math.clamp((z - L.OPEN) / 40, 0, 1) end

-- In the gorge, how far its walls are from the road's middle; nil elsewhere.
local HOLLOW = L.MOUTH + 25
function L.pass(z: number): number?
    if z < L.CANYON - 70 or z > HOLLOW + 90 then return nil end
    if z < L.CANYON then return 7 + 11 * (L.CANYON - z) / 70 end
    local round = 27 * 27 - (z - HOLLOW) ^ 2
    local w = if z > HOLLOW then 5.5 + 13 * math.max(0, z - HOLLOW - 25) / 65 else 7 - 1.5 * (z - L.CANYON) / 90
    return if round > 0 and z > L.MOUTH - 1 then math.max(w, math.sqrt(round)) else w
end

-- How high the sand is, and how much of that is rock (a mesa) and not sand.
function L.ground(x: number, z: number): (number, boolean)
    local off = math.abs(x - road(z))
    local pass = L.pass(z)
    if pass and off < 62 then
        if off < pass then return G, false end
        local ends = math.clamp(math.min(z - L.CANYON + 70, HOLLOW + 90 - z) / 22, 0, 1)
        local up = math.clamp((off - pass) * 0.7 + 0.35, 0, 1) * ends * math.clamp((62 - off) / 14, 0, 1)
        return math.floor(G + (math.floor(up * 4) / 4) * (17 + noise(x, z, 23, 71) * 12)), up > 0.25
    end
    local level = verge(z)
    local flat = math.clamp((off - level) / 16, 0, 1)
    for _, f in flats do
        if math.abs(z - f.z) < f.r + 14 and math.abs(x - f.x) < f.r + 14 then
            local d = math.sqrt((x - f.x) ^ 2 + (z - f.z) ^ 2)
            flat = math.min(flat, math.clamp((d - f.r) / 12, 0, 1))
        end
    end
    -- Dunes run across the wind: long one way, short the other.
    local w = noise(x + z * 0.4, z * 0.35, 19, 3)
    local dune = (1 - math.abs(w * 2 - 1)) ^ 1.5 * 6 + noise(x, z, 41, 5) * 3 - 2.5
    local h = G + dune * flat
    local far = math.clamp((off - level - 19) / 22, 0, 1)
    local m = if far > 0 and flat > 0.95 then noise(x, z, 62, 7) * 0.75 + noise(x, z, 17, 9) * 0.25 else 0
    if m > 0.52 then
        local up = math.clamp((m - 0.52) * 16, 0, 1) * far
        local step = math.floor(up * 3 + 0.35) / 3
        local top = G + step * (13 + noise(x, z, 90, 11) * 16)
        if top > h then return math.floor(top), true end
    end
    return math.floor(h + 0.5), false
end

type Square = { [number]: number }
local squares: { [number]: Square } = {}
local function key(x: number, z: number): number return (x // 16 + 4096) * 8192 + (z // 16 + 4096) end
local function put(x: number, y: number, z: number, id: number)
    x, y, z = math.floor(x), math.floor(y), math.floor(z)
    if y < 1 or y > 62 then return end
    local k = key(x, z)
    local s = squares[k]
    if s == nil then
        s = {}
        squares[k] = s
    end
    s[(y * 16 + x % 16) * 16 + z % 16] = id
end
local function box(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, id: number | (number, number, number) -> number)
    for x = math.min(x0, x1), math.max(x0, x1) do
        for y = y0, y1 do
            for z = math.min(z0, z1), math.max(z0, z1) do put(x, y, z, if type(id) == "function" then id(x, y, z) else id :: number) end
        end
    end
end

function L.build(B: { [string]: number })
    local AIR = 0
    local PAINTS = { B.lamiera_rossa, B.lamiera_blu, B.lamiera_gialla, B.ruggine, B.lamiera }

    -- A wreck eight long and four wide with its nose to +z or -z, sunk a little: `lay` puts its blocks.
    local function car(lay: (number, number, number, number) -> (), x: number, y: number, z: number, paint: number, kind: string, h: number)
        local long = if kind == "van" then 5 else 4
        local high = if kind == "van" then 3 else 2
        local s = if h % 2 == 0 then 1 else -1
        for a = -long, long do
            for b = -1, 1 do
                local rust = hash(x + a * 7, z + b * 3, h) % 5 == 0
                lay(x + b, y + 1, z + a * s, if rust then B.ruggine else paint)
                local cab = if kind == "van" then a > -long and a < long - 1 elseif kind == "hearse" then a > -long and a < 1 else a > -3 and a < 2
                if cab then
                    for k = 2, high do
                        local edge = b ~= 0 or a == -long + 1 or a == long - 2
                        lay(x + b, y + k, z + a * s, if k == 2 and (b ~= 0 or a % 3 == 0) and not (kind == "van" and a < 1) then B.vetro_rotto
                            elseif edge or kind == "van" then (if rust then B.ruggine else paint) else B.sedile)
                    end
                    lay(x + b, y + high + 1, z + a * s, if (h // 8 + a) % 6 == 0 then AIR else paint)
                end
            end
        end
        for _, a in { -long + 1, long - 1 } do
            for _, b in { -2, 2 } do if hash(a, b, h) % 4 ~= 0 then lay(x + b, y + 1, z + a * s, B.gomma) end end
        end
        lay(x - 1, y + 1, z + long * s, B.faro)
        lay(x + 1, y + 1, z + long * s, if h % 3 == 0 then B.faro_acceso else B.faro)
        if kind == "taxi" then lay(x, y + 4, z, B.faro_acceso) end
    end

    local function cactus(lay: (number, number, number, number) -> (), x: number, y: number, z: number, h: number)
        local tall = 2 + h % 3
        for k = 1, tall do lay(x, y + k, z, B.cactus) end
        if tall > 2 then
            local s = if h % 2 == 0 then 1 else -1
            lay(x + s, y + 2, z, B.cactus)
            lay(x + s, y + 3, z, B.cactus)
            if tall > 3 then lay(x - s, y + 3, z, B.cactus) end
        end
    end

    local function pole(lay: (number, number, number, number) -> (), x: number, y: number, z: number, broken: boolean)
        for k = 1, if broken then 4 else 8 do lay(x, y + k, z, B.palo) end
        if not broken then
            for a = -2, 2 do lay(x + a, y + 7, z, B.trave) end
            lay(x - 2, y + 8, z, B.isolatore)
            lay(x + 2, y + 8, z, B.isolatore)
        end
    end

    local function tyres(x: number, z: number, n: number) for k = 1, n do put(x, G + k, z, B.gomma) end end

    -- ------------------------------------------------ the gate: two buses' roofs stood on end, a banner, the way home
    do
        local x, z = P.gate.x, L.DOOR_Z
        for _, s in { -1, 1 } do
            box(x + s * 4, x + s * 6, G + 1, G + 9, z - 1, z + 1, function(a, y, b)
                return if y % 4 == 0 then B.ruggine elseif (a + b) % 5 == 0 then B.vetro_rotto else B.lamiera_gialla
            end)
            tyres(x + s * 8, z, 3)
            tyres(x + s * 8, z + 1, 2)
            tyres(x + s * 9, z, 2)
            put(x + s * 5, G + 10, z, B.faro_acceso)
        end
        box(x - 6, x + 6, G + 8, G + 8, z, z, B.trave)
        box(x - 3, x + 3, G + 6, G + 7, z, z, B.stendardo)
        for a = -3, 3 do
            for y = G + 1, G + 5 do
                if not (a == 0 and y <= G + 2) then put(x + a, y, z, if math.abs(a) <= 1 and y <= G + 3 then B.lamiera_scura else B.rete) end
            end
        end
    end

    -- ------------------------------------------------ the mechanic's: a plane on its back
    do
        local cx, cz = P.plane.x, P.plane.z
        local y0 = G + 4
        for a = -16, 15 do                      -- the fuselage, along x, its nose to the road
            local r = if a < -12 then 4 - (-12 - a) * 0.75 elseif a > 5 then 4 - (a - 5) * 0.26 else 4
            for dy = -4, 4 do
                for dz = -4, 4 do
                    local d = math.sqrt(dy * dy + dz * dz)
                    if d <= r + 0.3 then
                        local shell = d > r - 0.75 or a == -16
                        local window = shell and dy == 1 and math.abs(dz) > 2 and a > -10 and a < 8 and a % 3 == 0
                        local door = dz < -2 and dy <= -1 and (a == -5 or a == -4 or a == -6)
                        put(cx + a, y0 + dy, cz + dz, if door then AIR elseif window then B.vetro elseif shell then
                            (if hash(a, dy * 9 + dz, 5) % 9 == 0 then B.ruggine elseif dy == 0 then B.lamiera_rossa else B.lamiera) else AIR)
                    end
                end
            end
            if a > -13 and a < 6 then for dz = -2, 2 do put(cx + a, y0 - 4 + 1, cz + dz, B.assi) end end
        end
        for dz = -15, 15 do                     -- the wings, now low, and the tail
            if math.abs(dz) > 3 then
                for a = -2, 3 - math.abs(dz) // 6 do put(cx + a, y0 + 2, cz + dz, if (a + dz) % 7 == 0 then B.ruggine else B.lamiera) end
            end
        end
        for _, dz in { -10, 10 } do
            box(cx - 4, cx, y0 + 3, y0 + 4, cz + dz - 1, cz + dz + 1, B.lamiera_scura)
            box(cx - 5, cx - 5, y0 + 1, y0 + 6, cz + dz, cz + dz, B.lamiera)
        end
        box(cx + 12, cx + 15, y0 - 4, y0 - 1, cz, cz, B.lamiera_rossa)
        for dz = -5, 5 do if dz ~= 0 then box(cx + 13, cx + 15, y0, y0, cz + dz, cz + dz, B.lamiera) end end
        for _, w in { { -8, -2 }, { -8, 2 }, { 2, 0 } } do      -- its wheels in the air
            put(cx + w[1], y0 + 5, cz + w[2], B.palo)
            put(cx + w[1], y0 + 6, cz + w[2], B.gomma)
        end
        put(cx - 8, y0 - 1, cz + 2, B.lampada)
        put(cx + 1, y0 - 1, cz - 2, B.lampada)
        box(cx - 2, cx, y0 - 2, y0 - 2, cz + 2, cz + 2, B.banco)
        put(cx + 3, y0 - 2, cz + 1, B.barile)
        put(cx + 4, y0 - 2, cz + 1, B.barile_rosso)
        -- The yard: a hoist with an engine on it, drums, tyres, a sign.
        for _, s in { -1, 1 } do box(cx - 13 + s * 2, cx - 13 + s * 2, G + 1, G + 5, cz - 9, cz - 9, B.trave) end
        box(cx - 15, cx - 11, G + 6, G + 6, cz - 9, cz - 9, B.trave)
        put(cx - 13, G + 5, cz - 9, B.catena)
        put(cx - 13, G + 4, cz - 9, B.catena)
        put(cx - 13, G + 3, cz - 9, B.motore)
        for _, d in { { -6, -9 }, { -5, -9 }, { -6, -10 }, { 6, 7 }, { 7, 7 } } do put(cx + d[1], G + 1, cz + d[2], if d[1] == -5 then B.barile_rosso else B.barile) end
        put(cx - 6, G + 2, cz - 9, B.barile_rosso)
        tyres(cx - 17, cz + 5, 3)
        tyres(cx - 16, cz + 6, 2)
        car(put, cx - 14, G, cz + 9, B.lamiera_blu, "car", 6)
        pole(put, cx - 18, G, cz - 6, false)
        put(cx - 18, G + 6, cz - 7, B.lampada)
    end

    -- ------------------------------------------------ the filling station
    do
        local cx, cz = P.pump.x, P.pump.z
        box(cx - 6, cx + 6, G, G, cz - 6, cz + 6, function(x, _, z) return if hash(x, z, 13) % 5 == 0 then B.sabbia else B.cemento end)
        for _, a in { -5, 5 } do for _, b in { -4, 4 } do box(cx + a, cx + a, G + 1, G + 5, cz + b, cz + b, B.trave) end end
        box(cx - 7, cx + 7, G + 6, G + 6, cz - 6, cz + 6, function(x, _, z)
            local edge = math.abs(x - cx) == 7 or math.abs(z - cz) == 6
            return if hash(x // 2, z // 2, 15) % 6 == 0 then AIR elseif edge then B.lamiera_rossa else B.lamiera
        end)
        for _, b in { -2, 2 } do
            put(cx, G + 1, cz + b, B.pompa)
            put(cx, G + 2, cz + b, B.pompa_alta)
        end
        box(cx - 13, cx - 8, G + 1, G + 4, cz - 5, cz + 5, B.intonaco)
        box(cx - 12, cx - 9, G + 1, G + 4, cz - 4, cz + 4, AIR)
        box(cx - 13, cx - 8, G + 5, G + 5, cz - 5, cz + 5, function(x, _, z) return if hash(x, z, 17) % 4 == 0 then AIR else B.lamiera_scura end)
        box(cx - 8, cx - 8, G + 1, G + 3, cz, cz + 1, AIR)
        box(cx - 8, cx - 8, G + 2, G + 3, cz - 4, cz - 2, B.vetro_rotto)
        put(cx - 12, G + 1, cz - 4, B.barile)
        put(cx - 12, G + 1, cz + 4, B.cassa)
        box(cx + 9, cx + 9, G + 1, G + 9, cz + 8, cz + 8, B.trave)
        box(cx + 9, cx + 9, G + 8, G + 10, cz + 6, cz + 10, B.insegna)
        put(cx + 3, G + 1, cz - 5, B.barile_rosso)
        put(cx + 4, G + 1, cz - 5, B.barile)
    end

    -- ------------------------------------------------ the caravan's bus, its back half under a dune
    do
        local cx, cz = P.bus.x, P.bus.z
        for a = -8, 8 do
            local sink = math.max(0, (a - 1) // 3)
            for b = -2, 2 do
                for k = 1, 4 do
                    local wall = math.abs(b) == 2 or k == 1 or k == 4 or a == -8 or a == 8
                    local window = k == 3 and math.abs(b) == 2 and a % 3 ~= 0
                    local door = b == -2 and (a == -6 or a == -5) and k > 1 and k < 4
                    put(cx + b, G + k - sink, cz + a, if door then AIR elseif window or a == -8 and k > 2 and math.abs(b) < 2 then B.vetro_rotto elseif wall then
                        (if k == 2 then B.lamiera_rossa elseif hash(a, k + b * 5, 19) % 8 == 0 then B.ruggine else B.lamiera_bianca) else AIR)
                end
                if a > 2 then
                    for k = 0, sink + 1 - (if math.abs(b) == 2 then 1 else 0) do put(cx + b, G + 5 - sink + k - 1 + 0, cz + a, B.sabbia) end
                end
            end
            if a > -5 and a < 3 and a % 2 == 0 then
                put(cx - 1, G + 2, cz + a, B.sedile)
                put(cx + 1, G + 2, cz + a, B.sedile)
            end
        end
        put(cx, G + 2, cz + 2, B.lista)           -- on the last seat, the list
        for _, b in { -1, 1 } do put(cx + b, G + 5, cz - 6, B.cassa) end      -- luggage, on the roof
        put(cx, G + 5, cz - 4, B.gomma)
        put(cx - 1, G + 2, cz - 9, B.faro)
        put(cx + 1, G + 2, cz - 9, B.faro_acceso)
        put(cx - 3, G + 1, cz - 6, B.gomma)
        put(cx + 3, G + 1, cz - 6, B.gomma)
        put(cx - 3, G + 1, cz - 5, AIR)
    end

    for i, w in L.WRECKS do
        car(put, w.at.x, G, w.at.z, ({ B.lamiera_gialla, B.lamiera_blu, B.lamiera_bianca, B.lamiera_scura })[i], w.kind, 16 + i * 3)
    end

    -- ------------------------------------------------ the raiders' fort: a ring of scrap, four towers, a pit of tyres
    do
        local cx, cz = P.fort.x, P.fort.z
        for a = -22, 22 do
            for b = -22, 22 do
                local d = math.sqrt(a * a + b * b)
                if d <= 22 and d > 20.4 then
                    local gate = a < 0 and math.abs(b) <= 3
                    if not gate then
                        local top = 5 + hash(a // 2, b // 2, 23) % 3
                        for k = 1, top do
                            local h = hash(a // 2, b // 2 + k // 2 * 31, 25) % 7
                            put(cx + a, G + k, cz + b, if h < 5 then PAINTS[h + 1] elseif h == 5 then B.gomma else B.lamiera_scura)
                        end
                        if top == 7 then put(cx + a, G + 8, cz + b, B.spuntone) end
                    end
                elseif d < 20 and hash(a, b, 27) % 11 == 0 then
                    put(cx + a, G, cz + b, B.olio)
                end
            end
        end
        for _, t in { { -14, -14 }, { 14, -14 }, { -14, 14 }, { 14, 14 } } do
            local x, z = cx + t[1], cz + t[2]
            for _, c in { { -2, -2 }, { 2, -2 }, { -2, 2 }, { 2, 2 } } do box(x + c[1], x + c[1], G + 1, G + 9, z + c[2], z + c[2], B.trave) end
            box(x - 2, x + 2, G + 8, G + 8, z - 2, z + 2, B.assi)
            box(x - 3, x + 3, G + 12, G + 12, z - 3, z + 3, B.lamiera)
            for _, c in { { -2, -2 }, { 2, -2 }, { -2, 2 }, { 2, 2 } } do box(x + c[1], x + c[1], G + 9, G + 11, z + c[2], z + c[2], B.palo) end
            box(x - 2, x + 2, G + 9, G + 9, z - 2, z - 2, B.rete)
            box(x - 2, x + 2, G + 9, G + 9, z + 2, z + 2, B.rete)
            for k = 1, 8 do put(x, G + k, z + 1, B.scala); put(x, G + k, z + 2, B.trave) end
            put(x, G + 8, z + 1, B.scala)
            put(x, G + 11, z, B.lampada)
        end
        for _, s in { -1, 1 } do                                   -- the gate's posts, a skull of a truck over it
            box(cx - 22, cx - 20, G + 1, G + 10, cz + s * 5 - 1, cz + s * 5 + 1, B.lamiera_scura)
            put(cx - 21, G + 11, cz + s * 5, B.fuoco)
        end
        box(cx - 21, cx - 21, G + 9, G + 10, cz - 4, cz + 4, B.ruggine)
        box(cx - 22, cx - 22, G + 7, G + 10, cz - 1, cz + 1, B.stendardo)
        for a = -4, 4 do for b = -4, 4 do                          -- the pit, a fire in it
            local d = math.sqrt(a * a + b * b)
            if d > 3.4 and d < 4.6 then put(cx + a, G + 1, cz + b, B.gomma) elseif d <= 3.4 then put(cx + a, G, cz + b, B.olio) end
        end end
        put(cx, G + 1, cz, B.barile_rosso)
        put(cx, G + 2, cz, B.fuoco)
        car(put, cx + 9, G, cz - 6, B.lamiera_rossa, "car", 9)
        car(put, cx - 6, G, cz + 11, B.lamiera_scura, "van", 12)
        box(cx + 8, cx + 14, G + 1, G + 4, cz + 6, cz + 12, B.lamiera)
        box(cx + 9, cx + 13, G + 1, G + 4, cz + 7, cz + 11, AIR)
        box(cx + 7, cx + 15, G + 5, G + 5, cz + 5, cz + 13, B.ruggine)
        box(cx + 8, cx + 8, G + 1, G + 3, cz + 8, cz + 9, AIR)
        put(cx + 13, G + 1, cz + 11, B.cassa)
        put(cx + 13, G + 1, cz + 7, B.cassa)
        put(cx + 11, G + 4, cz + 9, B.lampada)
    end

    -- ------------------------------------------------ the church: small, white once, empty
    do
        local cx, cz = P.church.x, P.church.z
        for z = cz - 9, cz + 9 do
            for a = -6, 6 do
                put(cx + a, G, z, if hash(a, z, 33) % 7 == 0 then B.sabbia elseif math.abs(a) <= 0 then B.assi_grigie else B.assi)
                for k = 1, 7 do
                    local side = math.abs(a) == 6
                    local ends = z == cz - 9 or z == cz + 9
                    local window = side and (z - cz) % 5 == 0 and k >= 3 and k <= 5
                    local door = z == cz - 9 and math.abs(a) <= 1 and k <= 4 - math.abs(a)
                    local pane = z == cz + 9 and math.abs(a) <= 2 and k >= 3 and k <= 7 - math.abs(a)
                    if door then put(cx + a, G + k, z, AIR)
                    elseif window or pane then put(cx + a, G + k, z, B.vetro_chiesa)
                    elseif (side or ends) then put(cx + a, G + k, z, if hash(a + z, k, 29) % 12 == 0 then B.assi_grigie else B.assi_bianche)
                    else put(cx + a, G + k, z, AIR) end
                end
            end
            for i = 0, 7 do
                if not (z > cz + 1 and z < cz + 6 and i > 2 and i < 6) then       -- a hole the wind made
                    put(cx + 7 - i, G + 7 + i, z, B.tegole)
                    put(cx - 7 + i, G + 7 + i, z, B.tegole)
                end
                if z == cz - 9 or z == cz + 9 then for a = -6 + i, 6 - i do put(cx + a, G + 7 + i, z, B.assi_bianche) end end
            end
        end
        box(cx - 2, cx + 2, G + 12, G + 19, cz - 8, cz - 4, function(x, y, z)   -- the steeple and its bell
            local corner = math.abs(x - cx) == 2 and (z == cz - 8 or z == cz - 4)
            return if y >= G + 16 and y <= G + 18 then (if corner then B.assi_bianche else AIR)
                elseif math.abs(x - cx) == 2 or z == cz - 8 or z == cz - 4 or y == G + 19 then B.assi_bianche else AIR
        end)
        for i = 0, 3 do box(cx - 3 + i, cx + 3 - i, G + 20 + i * 2, G + 21 + i * 2, cz - 9 + i, cz - 3 - i, B.tegole) end
        put(cx, G + 18, cz - 6, B.catena)
        put(cx, G + 17, cz - 6, B.campana)
        put(cx, G + 28, cz - 6, B.croce)
        put(cx, G + 29, cz - 6, B.croce)
        for z = cz - 5, cz + 3, 2 do for _, s in { -1, 1 } do for a = 2, 4 do put(cx + s * a, G + 1, z, B.panca) end end end
        box(cx - 1, cx + 1, G + 1, G + 1, cz + 7, cz + 7, B.altare)
        put(cx - 1, G + 2, cz + 7, B.candela)
        put(cx + 1, G + 2, cz + 7, B.candela)
        for _, s in { -1, 1 } do put(cx + s * 3, G + 6, cz - 2, B.lampada); put(cx + s * 3, G + 6, cz + 6, B.lampada) end
        -- Before it: a fence the sand has gone through, a cart's wheel, somebody's pick-up.
        for a = -8, 8 do
            if math.abs(a) > 2 and hash(a, 5, 31) % 3 ~= 0 then put(cx + a, G + 1, cz - 15, B.palo); put(cx + a, G + 2, cz - 15, B.trave) end
        end
        tyres(cx + 5, cz - 12, 2)
        put(cx + 6, G + 1, cz - 12, B.barile)
        car(put, cx - 12, G, cz - 12, B.lamiera_blu, "van", 21)
    end

    -- ------------------------------------------------ the rest, for ever
    local function clear(x: number, z: number, far: number): boolean
        if math.abs(x - road(z)) < far then return false end
        for _, f in flats do if (x - f.x) ^ 2 + (z - f.z) ^ 2 < (f.r + 5) ^ 2 then return false end end
        return true
    end
    local function scatter(ctx: any)
        for cx = ctx.min_x // 16, ctx.max_x // 16 do
            for cz = ctx.min_z // 16, ctx.max_z // 16 do
                local h = hash(cx, cz, 41)
                local x, z = cx * 16 + 5 + h % 6, cz * 16 + 6 + (h // 8) % 5
                local y, rock = L.ground(x, z)
                local k = (h // 64) % 24
                if clear(x, z, verge(z) + 3) and not rock then
                    if k < 2 then car(core.set_block, x, y - 1, z, PAINTS[(h // 4096) % 5 + 1], if k == 0 then "van" else "car", h // 128)
                    elseif k < 8 then cactus(core.set_block, x, y, z, h // 2048)
                    elseif k == 8 then                                    -- ribs of something that was very big
                        for i = 0, 2 do
                            for _, s in { -1, 1 } do
                                for u = 0, 4 do core.set_block(x + s * (if u < 3 then 3 else 2), y + u, z - 4 + i * 4, B.osso) end
                                core.set_block(x + s, y + 5, z - 4 + i * 4, B.osso)
                            end
                            core.set_block(x, y + 5, z - 4 + i * 4, B.osso)
                        end
                    elseif k < 13 then
                        core.set_block(x, y + 1, z, B.sterpaglia)
                        core.set_block(x + 2, (L.ground(x + 2, z + 1)) + 1, z + 1, B.sterpaglia)
                    elseif k == 13 then
                        core.set_block(x, y + 1, z, B.barile)
                        core.set_block(x + 1, (L.ground(x + 1, z)) + 1, z, B.gomma)
                    end
                end
            end
        end
        for z = ctx.min_z - ctx.min_z % 24, ctx.max_z, 24 do           -- the telegraph, down the road's left side
            local x = math.floor(road(z)) - math.floor(verge(z)) - 2
            if not L.pass(z) and z >= ctx.min_z and x >= ctx.min_x + 2 and x + 2 <= ctx.max_x and clear(x, z, 5) then
                pole(core.set_block, x, (L.ground(x, z)), z, hash(x, z, 43) % 4 == 0)
            end
        end
    end

    -- What the wide road goes under, one every 96 metres: laid whole by its own hash, a piece of it in each chunk.
    local GREAT = 96
    local function great(ctx: any)
        for n = (ctx.min_z - 24) // GREAT, (ctx.max_z + 24) // GREAT do
            local z0 = n * GREAT + 40
            if z0 < L.OPEN + 60 or z0 > L.CANYON - 110 and z0 < L.MOUTH + 150 then continue end
            local x0 = math.floor(road(z0))
            if x0 + 60 < ctx.min_x or x0 - 60 > ctx.max_x then continue end
            local h = hash(n, 3, 61)
            local function lay(x: number, y: number, z: number, id: number)
                x, y, z = math.floor(x), math.floor(y), math.floor(z)
                if x >= ctx.min_x and x <= ctx.max_x and z >= ctx.min_z and z <= ctx.max_z and y > 0 and y < 63 then core.set_block(x, y, z, id) end
            end
            local function block(ax: number, bx: number, ay: number, by: number, az: number, bz: number, id: number | (number, number, number) -> number)
                for x = math.max(ax, ctx.min_x), math.min(bx, ctx.max_x) do
                    for z = math.max(az, ctx.min_z), math.min(bz, ctx.max_z) do
                        for y = ay, by do lay(x, y, z, if type(id) == "function" then id(x, y, z) else id :: number) end
                    end
                end
            end
            local kind = n % 5
            if kind == 0 then
                -- An arch of red rock, as thick as a house, over the whole road.
                for x = math.max(x0 - 32, ctx.min_x), math.min(x0 + 32, ctx.max_x) do
                    for z = math.max(z0 - 6, ctx.min_z), math.min(z0 + 6, ctx.max_z) do
                        local a = (x - x0) / 32
                        local under = 19 * math.sqrt(math.max(0, 1 - ((x - x0) / 21) ^ 2)) + noise(x, z, 5, 63) * 2.5
                        local over = 27 * math.sqrt(math.max(0, 1 - a * a)) + noise(x, z, 7, 65) * 4 - math.abs(z - z0) * 0.6
                        for y = 0, math.floor(over) do
                            if y >= under then lay(x, G + y, z, ({ B.roccia, B.roccia_chiara, B.roccia, B.roccia_scura })[(G + y) // 2 % 4 + 1]) end
                        end
                    end
                end
            elseif kind == 1 then
                -- A flyover broken in the middle, a bus hanging out of one of its ends.
                for _, s in { -1, 1 } do
                    for _, at in { 21, 36 } do block(x0 + s * at - 1, x0 + s * at + 1, G, G + 11, z0 - 3, z0 + 3, B.cemento) end
                    local from, to = 7 + h % 5, 44
                    for a = from, to do
                        local broken = a < from + 4 and hash(a, s, h % 997) % 3 == 0
                        block(x0 + s * a, x0 + s * a, G + 12, G + 13, z0 - 5, z0 + 5, function(_, y, z) return if broken and z % 2 == 0 then 0 elseif y == G + 13 then B.asfalto_rotto else B.cemento end)
                        for _, e in { -5, 5 } do if a % 4 ~= 0 then lay(x0 + s * a, G + 14, z0 + e, B.lamiera) end end
                    end
                    for k = 1, 5 do lay(x0 + s * from, G + 12 - k, z0 - 3 + k, B.catena) end
                end
                local s = if h % 2 == 0 then 1 else -1
                for a = 0, 9 do
                    block(math.min(x0 + s * (5 + a), x0 + s * (5 + a)), x0 + s * (5 + a), G + 14 + (a - 4) // 3, G + 17 + (a - 4) // 3, z0 - 1, z0 + 1, function(_, y, z)
                        return if y == G + 16 + (a - 4) // 3 and z ~= z0 and a % 3 > 0 then B.vetro_rotto elseif hash(a, y, z) % 4 == 0 then B.ruggine else B.lamiera_gialla
                    end)
                end
            elseif kind == 2 then
                -- The ribs of what the road killed, or what died of it.
                for i = -3, 3 do
                    local z = z0 + i * 6
                    local high = 17 - math.abs(i) * 1.6
                    for _, s in { -1, 1 } do
                        for u = 0, 26 do
                            local t = u / 26 * math.pi / 2
                            local x, y = x0 + s * math.cos(t) * (20 - math.abs(i)), G + math.sin(t) * high
                            lay(x, y, z, B.osso)
                            lay(x, y, z + 1, B.osso)
                            lay(x, y + 1, z, B.osso)
                        end
                    end
                    block(x0 - 1, x0 + 1, G + math.floor(high), G + math.floor(high) + 1, z - 2, z + 3, B.osso)
                end
            elseif kind == 3 then
                -- Hoardings on both sides, a gantry of dead signals over the road.
                for _, s in { -1, 1 } do
                    block(x0 + s * 19, x0 + s * 19, G + 1, G + 11, z0, z0, B.trave)
                    for q = -1, 1, 2 do block(x0 + s * 24 + q * 3, x0 + s * 24 + q * 3, G + 1, G + 6, z0 + 16, z0 + 16, B.trave) end
                    block(x0 + s * 24 - 6, x0 + s * 24 + 6, G + 7, G + 13, z0 + 16, z0 + 16, function(x, y, _)
                        return if hash(x // 2, y // 2, h) % 5 == 0 then B.ruggine elseif y % 6 == 1 or (x - x0) % 7 == 0 then B.lamiera_rossa else B.insegna
                    end)
                end
                block(x0 - 19, x0 + 19, G + 11, G + 11, z0, z0, B.lamiera_scura)
                block(x0 - 19, x0 + 19, G + 13, G + 13, z0, z0, B.lamiera_scura)
                for a = -18, 18 do if a % 3 == 0 then lay(x0 + a, G + 12, z0, B.trave) end end
                for _, a in { -10, 0, 10 } do
                    block(x0 + a - 1, x0 + a + 1, G + 8, G + 10, z0, z0, B.lamiera_scura)
                    lay(x0 + a, G + 9, z0, if h % 2 == 0 then B.faro_acceso else B.faro)
                end
            else
                -- An airliner that came down across it: the road goes through where its body broke.
                for a = -40, 40 do
                    if math.abs(a) < 16 then continue end
                    local r = 5 - math.max(0, math.abs(a) - 30) * 0.35
                    for dy = -5, 5 do
                        for dz = -5, 5 do
                            local d = math.sqrt(dy * dy + dz * dz)
                            if d > r + 0.3 or d < r - 0.9 or math.abs(a) < 19 and hash(a, dy, dz) % 2 == 0 then continue end
                            lay(x0 + a, G + 3 + dy, z0 + dz + a // 9, if dy == 1 and a % 3 == 0 then B.vetro_rotto elseif dy == 0 then B.lamiera_rossa
                                elseif hash(a, dy, dz) % 9 == 0 then B.ruggine else B.lamiera_bianca)
                        end
                    end
                end
                for u = 0, 13 do block(x0 + 34, x0 + 38 - u // 5, G + 8 + u, G + 8 + u, z0 + 4, z0 + 4, if u % 5 == 2 then B.lamiera_rossa else B.lamiera) end
                for u = 0, 24 do block(x0 - 30 - u // 3, x0 - 24 - u // 5, G + 2 + u // 7, G + 2 + u // 7, z0 - 6 - u, z0 - 6 - u, B.lamiera) end
            end
        end
    end

    local BANDS = { B.roccia, B.roccia, B.roccia_chiara, B.roccia, B.roccia_scura, B.roccia_scura, B.roccia_chiara, B.roccia }
    core.register_mapgen("wasteland:deserto", function(ctx)
        for x = ctx.min_x, ctx.max_x do
            for z = ctx.min_z, ctx.max_z do
                local h, rock = L.ground(x, z)
                core.set_block(x, 0, z, B.fondo)
                local tilt = if rock then math.floor(noise(x, z, 30, 45) * 3) else 0
                for y = 1, h - 4 do core.set_block(x, y, z, if y > G - 3 then BANDS[(y + tilt) % 8 + 1] else B.roccia) end
                for y = math.max(1, h - 3), h do
                    core.set_block(x, y, z, if rock then BANDS[(y + tilt) % 8 + 1] else B.sabbia)
                end
                -- The road, where the sand has not taken it back.
                local off = x - road(z)
                local a = math.abs(off)
                if a <= 4 and z >= L.DOOR_Z - 6 then
                    local buried = noise(x, z, 13, 47) > 0.63 or a > 3 and hash(x, z, 49) % 3 == 0
                    if not buried then
                        core.set_block(x, h, z, if a < 0.75 and z % 6 < 3 then B.asfalto_riga elseif hash(x, z, 51) % 13 == 0 then B.asfalto_rotto else B.asfalto)
                    end
                elseif not rock and hash(x, z, 53) % 211 == 0 then
                    core.set_block(x, h + 1, z, B.sasso)
                end
            end
        end
        scatter(ctx)
        if ctx.max_z > L.OPEN then great(ctx) end
        for sx = ctx.min_x // 16, ctx.max_x // 16 do
            for sz = ctx.min_z // 16, ctx.max_z // 16 do
                local s = squares[key(sx * 16, sz * 16)]
                if s then for c, id in s do core.set_block(sx * 16 + (c // 16) % 16, c // 256, sz * 16 + c % 16, id) end end
            end
        end
    end)
end

return L
