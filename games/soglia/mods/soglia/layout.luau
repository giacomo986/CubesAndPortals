--!strict
-- The threshold: a ring of dark stone round a pit, broken at the rim, and
-- pieces of the worlds already eaten hanging in the black round it; and, 800
-- nodes apart, the ground of the seven worlds it is fought in (mondi.luau).
local L = {}
L.G = 64                                    -- the ring's top is walked on at G + 1
L.IN, L.OUT = 31, 76                        -- the ring, from its middle at 0, 0
L.SPAWN = { x = 0.5, y = 65.1, z = 62.5 }
L.BODY = { x = 0, y = 59, z = 0, scale = 1.5 }

local function noise(x: number, z: number): number
    local h = bit32.bxor(x * 374761393 % 4294967296, z * 668265263 % 4294967296)
    h = bit32.bxor(h, bit32.rshift(h, 13)) * 1274126177 % 4294967296
    return bit32.bxor(h, bit32.rshift(h, 16)) % 1000 / 1000
end
-- Pieces of other worlds: middle, half sides, and what they are made of, top and body.
local PIECES = {
    { -78, 74, -40, 7, 3, 6, "prato", "terra" }, { 70, 90, -62, 5, 5, 5, "camera", "camera" },
    { 92, 62, 18, 6, 2, 8, "moquette", "parati" }, { -84, 96, 58, 4, 6, 4, "parati", "parati" },
    { 34, 104, -88, 8, 2, 5, "prato", "terra" }, { -96, 58, 26, 5, 4, 5, "brace", "brace" },
    { 88, 48, 76, 6, 3, 6, "camera", "camera" }, { -30, 112, -74, 4, 3, 7, "moquette", "parati" },
    { -52, 44, -84, 6, 4, 4, "brace", "brace" }, { 84, 118, -8, 5, 3, 5, "prato", "terra" },
}
-- ------------------------------------------------ the seven arenas
local function wood(x: number, z: number, at: { { number } }, w: number): boolean
    for _, q in at do if x >= q[1] and x < q[1] + w and z >= q[2] and z < q[2] + w then return true end end
    return false
end
local CORNERS = { { -14, -13 }, { 12, -13 }, { -14, 11 }, { 12, 11 } }
local SIX = { { -18, 0 }, { 16, 0 }, { -10, -16 }, { 8, -16 }, { -10, 14 }, { 8, 14 } }
local WRECKS = { { -15, -9, 5, 3 }, { 9, -12, 3, 5 }, { -12, 10, 3, 5 }, { 11, 9, 6, 3 }, { -2, -17, 5, 3 } }
local BAGS = { { -14, -12, 7, 1 }, { 6, -12, 7, 1 }, { -4, -4, 7, 1 }, { -17, 3, 7, 1 }, { 10, 3, 7, 1 }, { -4, 12, 7, 1 } }
local function inside(x: number, z: number, list: { { number } }): boolean
    for _, q in list do if x >= q[1] and x < q[1] + q[3] and z >= q[2] and z < q[2] + q[4] then return true end end
    return false
end
-- For a place of an arena, from its middle: the ground, what is under it, and
-- what stands on it and how high. Nothing where there is no ground.
type Ground = (x: number, z: number, d: number, n: number) -> (string?, string?, string?, number?)
local GROUND: { Ground } = {
    -- A deck adrift, its masts broken.
    function(x, z, d, _)
        if math.abs(x) > 26 or d > 32 then return nil, nil, nil, nil end
        local rail = math.abs(x) >= 26 and z % 3 ~= 0
        local mast = wood(x, z, CORNERS, 2)
        return if z % 4 == 0 then "albero" else "assi", "albero", if mast or rail then "albero" else nil, if rail then 1 else 7 + x % 3
    end,
    -- The crypt: a channel of lava with four ways over it.
    function(x, z, d, n)
        if d > 29 - n * 3 then return nil, nil, nil, nil end
        local lava = d > 21 and d < 24.5 and math.abs(x) > 4 and math.abs(z) > 4 and z < 12
        return if lava then "lava" else "mattone", "mattone", if wood(x, z, SIX, 2) then "mattone" else nil, 5 + z % 3
    end,
    function(x, z, d, n)
        if d > 29 - n * 4 then return nil, nil, nil, nil end
        local path = math.abs(x) < 2
        local stone = not path and math.abs(x) > 5 and x % 7 < 2 and z % 6 == 0 and d < 25 and z < 20
        return if path then "ghiaia" else "erba", "terra", if stone then "lapide" else nil, 2 + n * 2 // 1
    end,
    function(x, z, d, n)
        if d > 29 - n * 4 then return nil, nil, nil, nil end
        return if math.abs(z) < 4 then "asfalto" else "sabbia", "sabbia", if inside(x, z, WRECKS) then "ruggine" else nil, 2 + (x * x + z) % 2
    end,
    function(x, z, d, _)
        if d > 29 then return nil, nil, nil, nil end
        local line = math.abs(d - 18) < 0.6 or ((x == 0 or z == 0) and d < 18)
        return if line then "riga" else "pavimento", "pannello", if wood(x, z, CORNERS, 3) then "pannello" else nil, 5
    end,
    function(x, z, d, n)
        if d > 29 - n * 3 then return nil, nil, nil, nil end
        local mud = n < 0.35
        return if mud then "terra" else "erba", "terra", if inside(x, z, BAGS) then "cemento" else nil, 2
    end,
    -- One island and five round it, touching.
    function(x, z, d, n)
        local near = d - 14
        for k = 0, 4 do
            local a = math.pi / 2 + k * math.pi * 0.4
            near = math.min(near, math.sqrt((x - 21 * math.cos(a)) ^ 2 + (z - 21 * math.sin(a)) ^ 2) - 8)
        end
        if near > -n then return if near < 3 and n > 0.45 then "nuvola" else nil, "nuvola", nil, nil end
        return "prato", "terra", if wood(x, z, { { -9, -7 }, { 7, -7 }, { -9, 6 }, { 7, 6 } }, 2) then "pietra" else nil, 4
    end,
}
-- A frame round a portal: its middle, 3 wide and 4 high, facing along z.
local function frames(ctx: any, id: any, x: number, y: number, z: number)
    if z < ctx.min_z or z > ctx.max_z then return end
    for i = -2, 2 do
        for j = -3, 2 do
            if x + i < ctx.min_x or x + i > ctx.max_x then continue end
            if math.abs(i) == 2 or j == 2 then core.set_block(x + i, y + j, z, if j == 2 or j == -3 then id.riga else id.pietra_b) end
        end
    end
end
local function arena(ctx: any, id: any, i: number)
    local X = 800 * i
    for x = math.max(ctx.min_x, X - 34), math.min(ctx.max_x, X + 34) do
        for z = math.max(ctx.min_z, -34), math.min(ctx.max_z, 34) do
            local dx = x - X
            local d = math.sqrt(dx * dx + z * z)
            local top, under, on, high = GROUND[i](dx, z, d, noise(x // 3, z // 3))
            if top == nil then continue end
            core.set_block(x, L.G, z, id[top])
            if top ~= "nuvola" then
                for y = L.G - 1 - math.floor(math.max(0, 28 - d) * (if i == 1 then 0.08 else 0.3) + noise(x // 2, z // 2) * 2), L.G - 1 do core.set_block(x, y, z, id[under :: string]) end
            end
            -- Clear about the portal back.
            if on and high and not (z > 21 and math.abs(dx) < 5) then
                for y = L.G + 1, L.G + high do core.set_block(x, y, z, id[on]) end
            end
        end
    end
    frames(ctx, id, X, L.G + 3, 26)
end

function L.build()
    local id = setmetatable({}, { __index = function(_, k: string) return core.node_id("soglia:" .. k) end }) :: any
    core.register_mapgen("soglia:soglia", function(ctx)
        for i = 1, #GROUND do
            if ctx.max_x >= 800 * i - 34 and ctx.min_x <= 800 * i + 34 and ctx.max_z >= -34 and ctx.min_z <= 34 then arena(ctx, id, i) end
        end
        if ctx.min_x > 200 then return end
        for x = ctx.min_x, ctx.max_x do
            for z = ctx.min_z, ctx.max_z do
                local d = math.sqrt(x * x + z * z)
                local n = noise(x // 3, z // 3)
                if d > L.IN + n * 1.5 and d < L.OUT - n * 7 then
                    local a = math.atan2(z, x) * 24 / math.pi % 1
                    local line = math.abs(d - 50) < 0.6 or (a < 0.045 and d > 50)
                    core.set_block(x, L.G, z, if line then id.riga elseif noise(x, z) < 0.3 then id.pietra_b else id.pietra)
                    local deep = 1 + math.floor(math.min(d - L.IN, L.OUT - 7 - d) * 0.45 + n * 3)
                    for y = L.G - math.max(deep, 1), L.G - 1 do core.set_block(x, y, z, id.pietra_b) end
                end
            end
        end
        for i = 1, 7 do
            local x = (i - 4) * 9
            frames(ctx, id, x, L.G + 3, math.floor(math.sqrt(46 * 46 - x * x)))
        end
        for _, p in PIECES do
            local px, py, pz, hx, hy, hz = p[1] :: number, p[2] :: number, p[3] :: number, p[4] :: number, p[5] :: number, p[6] :: number
            for x = math.max(ctx.min_x, px - hx), math.min(ctx.max_x, px + hx) do
                for z = math.max(ctx.min_z, pz - hz), math.min(ctx.max_z, pz + hz) do
                    local rim = math.max(math.abs(x - px) / hx, math.abs(z - pz) / hz)
                    local n = noise(x // 2, z // 2)
                    if rim > 1.05 - n * 0.5 then continue end
                    for y = py - math.floor((1.1 - rim) * hy * 1.6 + n * 2), py do
                        core.set_block(x, y, z, id[if y == py then p[7] else p[8]])
                    end
                end
            end
        end
    end)
end
return L
