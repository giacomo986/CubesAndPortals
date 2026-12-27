--!strict
-- The threshold: a ring of dark stone round a pit, broken at the rim, and
-- pieces of the worlds already eaten hanging in the black round it.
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
function L.build()
    local id = setmetatable({}, { __index = function(_, k: string) return core.node_id("soglia:" .. k) end }) :: any
    core.register_mapgen("soglia:soglia", function(ctx)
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
