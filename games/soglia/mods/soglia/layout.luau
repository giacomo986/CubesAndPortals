--!strict
-- The threshold: a ring of dark stone round a pit, broken at the rim, and
-- pieces of the worlds already eaten hanging in the black round it; and, 800
-- nodes apart, the ground of the seven worlds it is fought in (mondi.luau).
local A = require("./secca_pianta")
local P = require("./cripta_pianta")
local Q = require("./labo_pianta")
local W = require("./valle_pianta")
local S = require("./isole_pianta")
local Y = require("./cimi_pianta")
local Z = require("./strada_pianta")
local V = require("./ventre_pianta")
local F = require("./schegge_pianta")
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
-- For a place of an arena, from its middle: the ground, what is under it, and
-- what stands on it and how high. Nothing where there is no ground.
type Ground = (x: number, z: number, d: number, n: number) -> (string?, string?, string?, number?)
local GROUND: { Ground } = {
    A.ground,
    P.ground,
    Y.ground,
    Z.ground,
    Q.ground,
    W.ground,
    S.ground,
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
-- How far an arena goes from its middle: x from, to; z from, to.
local function box(i: number): { number }
    if i == Z.I then return Z.BOX end
    if i == Y.I then return Y.BOX end
    local half = if i == S.I then S.HALF else 34
    return { -half, half, -half, half }
end
local function arena(ctx: any, id: any, i: number)
    local X = 800 * i
    local b = box(i)
    for x = math.max(ctx.min_x, X + b[1]), math.min(ctx.max_x, X + b[2]) do
        for z = math.max(ctx.min_z, b[3]), math.min(ctx.max_z, b[4]) do
            local dx = x - X
            local d = math.sqrt(dx * dx + z * z)
            local top, under, on, high = GROUND[i](dx, z, d, noise(x // 3, z // 3))
            if top == nil then continue end
            core.set_block(x, L.G, z, id[top])
            if top ~= "nuvola" then
                for y = L.G - 1 - math.floor(math.max(0, 28 - d) * (if i == A.I then 0 else 0.3) + noise(x // 2, z // 2) * 2), L.G - 1 do core.set_block(x, y, z, id[under :: string]) end
            end
            -- Clear about the portal back.
            if on and high and not (z > 21 and math.abs(dx) < 5) then
                for y = L.G + 1, L.G + high do core.set_block(x, y, z, id[on]) end
            end
        end
    end
    local function sets(x: number, y: number, z: number, name: string)
        x, y = X + x, L.G + y
        if x >= ctx.min_x and x <= ctx.max_x and z >= ctx.min_z and z <= ctx.max_z then core.set_block(x, y, z, id[name]) end
    end
    if i == A.I then A.builds(sets) end
    if i == Q.I then Q.builds(sets) end
    if i == S.I then S.builds(sets) end
    if i == Y.I then Y.builds(sets) end
    if i == P.I then
        P.builds(sets)
        frames(ctx, id, X + P.IN[1], L.G + 3, P.IN[2])
        frames(ctx, id, X + P.OUT[1], L.G + P.UP + 3, P.OUT[2])
    end
    -- The way through the wall, from the graveyard to the wasteland.
    if i == Y.I then frames(ctx, id, X + Y.THROUGH[1], L.G + 3, Y.THROUGH[2]) end
    if i == Z.I then frames(ctx, id, X + Z.THROUGH[1], L.G + 3, Z.THROUGH[2]) end
    frames(ctx, id, X, L.G + 3, 26)
end

function L.build()
    local id = setmetatable({}, { __index = function(_, k: string) return core.node_id("soglia:" .. k) end }) :: any
    core.register_mapgen("soglia:soglia", function(ctx)
        for i = 1, #GROUND do
            local b = box(i)
            if ctx.max_x >= 800 * i + b[1] and ctx.min_x <= 800 * i + b[2] and ctx.max_z >= b[3] and ctx.min_z <= b[4] then arena(ctx, id, i) end
        end
        -- The belly, past them all: its rooms are hollow in what they are made of.
        local b = V.BOX
        if ctx.max_x >= V.X + b[1] and ctx.min_x <= V.X + b[2] and ctx.max_z >= b[3] and ctx.min_z <= b[4] then
            for x = math.max(ctx.min_x, V.X + b[1]), math.min(ctx.max_x, V.X + b[2]) do
                for z = math.max(ctx.min_z, b[3]), math.min(ctx.max_z, b[4]) do
                    for y = 0, 17 do
                        local name = V.cell(x - V.X, y, z)
                        if name then core.set_block(x, L.G + y, z, id[name]) end
                    end
                end
            end
        end
        -- The splinters of the other worlds, past that.
        for k, s in F.LIST do
            local X = F.x(k)
            if ctx.max_x < X - s.half or ctx.min_x > X + s.half or ctx.max_z < -s.deep or ctx.min_z > s.deep then continue end
            for x = math.max(ctx.min_x, X - s.half), math.min(ctx.max_x, X + s.half) do
                for z = math.max(ctx.min_z, -s.deep), math.min(ctx.max_z, s.deep) do
                    for y = -3, 13 do
                        local name = F.cell(k, x - X, y, z)
                        if name then core.set_block(x, L.G + y, z, id[name]) end
                    end
                end
            end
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
