--!strict
-- Where things are in the Secca, and the little of it that is blocks. The sea
-- of mist, the wrecks, the Lantern and the ships are drawn (mare.luau) and
-- sailed by numbers (nave.luau, lotta.luau); one walks in two places alone,
-- the Morsalto's deck and the Lantern's back, on blocks that are not seen,
-- under the models that are.
local L = {}
L.SEA = 21                                   -- where the mist's bank begins to thin: a ship's keel is a little under
L.ARENA = 165                                -- how far from the middle (0, 0) a ship may go
L.HOLD = { x = 0.5, y = -30, z = 0.5 }       -- where the body of whoever sails is kept, under it all
L.DECK = { x = 2400, y = 40, z = 0 }         -- the Morsalto's keel while she waits; her bow to -z
L.HIGH = 4                                   -- her deck over her keel
L.BACK = { x = 1200, y = 60, z = 0 }         -- the Lantern's middle while one walks on it, its nose to -z
-- The wrecks one hides behind: where, turned by, leaning, how big. Seven of
-- them, for the engine's eight balls of shade; SHADE is a ball's radius.
L.SHADE = 11.5
L.WRECKS = {
    { x = 78, z = 34, yaw = 0.5, roll = 0.5, s = 1.15 }, { x = 30, z = 92, yaw = 2.1, roll = -0.6, s = 1.1 }, { x = -52, z = 78, yaw = 3.9, roll = 0.45, s = 1.2 },
    { x = -96, z = 4, yaw = 1.2, roll = -0.5, s = 1.15 }, { x = -62, z = -80, yaw = 5.2, roll = 0.6, s = 1.1 }, { x = 24, z = -102, yaw = 0.2, roll = -0.45, s = 1.2 },
    { x = 94, z = -52, yaw = 2.7, roll = 0.55, s = 1.15 },
}
-- On its back, in its own measures (ahead, left, up): the old ship, the
-- lighthouse, and what one hides behind there with how wide its shade is.
L.OLD = { a = -6, l = 0, s = 1.25, sink = 2.6 }
L.TOWER = { a = 30, base = 19, top = 42 }
L.COVER = {
    { a = -37, l = -4, r = 2.6 }, { a = -28, l = 4, r = 2.8 }, { a = -19, l = -4, r = 3.0 }, { a = -6, l = 0, r = 5.5 },
    { a = 5, l = 4, r = 2.8 }, { a = 13, l = -4, r = 2.8 }, { a = 21, l = 3, r = 2.8 },
}
L.CHECKS = { -41, -23, -11, 9, 22 }

local S = require("./schiena")
-- As one walks it: its ribs stand up out of it, too high for a step. Their tops
-- are taken down and the way up to them filled, till no cell is more than half a
-- node over the one before; the feet are never further than that from the model.
do
    local up, long = S.UP, #S.UP
    local clipped: { { number } } = {}
    for i = 1, long do
        clipped[i] = table.clone(up[i])
        if i > 1 and i < long then
            for j, h in up[i] do
                local a, b = up[i - 1][j], up[i + 1][j]
                if h >= 0 and a >= 0 and b >= 0 then clipped[i][j] = math.min(h, math.ceil((a + b) / 2) + 1) end
            end
        end
    end
    for i = 1, long do up[i] = clipped[i] end
    for i = long - 1, 1, -1 do
        for j, h in up[i] do
            -- Not up to what only stands there, a mast's foot: one goes round it.
            local on = up[i + 1][j]
            if h >= 0 and on >= 0 and on <= up[i + 1][1 - S.SIDE] + 1 then up[i][j] = math.max(h, on - 1) end
        end
    end
end
-- How high its back is there, in nodes over its middle; nil where it falls away.
function L.back(a: number, l: number): number?
    local row = S.UP[math.floor(a) - S.FROM + 1]
    local h = if row then row[math.floor(l) - S.SIDE + 1] else nil
    return if h == nil or h < 0 then nil else h / 2
end
-- A place on it, in the world.
function L.on(a: number, l: number, up: number): (number, number, number)
    return L.BACK.x - l, L.BACK.y + up, L.BACK.z - a
end
-- The planks up round the lighthouse: the n-th half node of the climb, as an angle.
L.STEPS = 46
function L.turn(n: number): number return n * 0.3 + 2.6 end

-- ------------------------------------------------ on the server: the blocks
local cells: { [number]: { [number]: number } } = {}
local function key(x: number, z: number): number return (x // 16) * 65536 + z // 16 end
local function put(x: number, y: number, z: number, id: number)
    x, y, z = math.floor(x), math.floor(y), math.floor(z)
    local k = key(x, z)
    local s = cells[k] or {}
    cells[k] = s
    s[(y + 128) * 256 + x % 16 * 16 + z % 16] = id
end
function L.build(B: { [string]: number })
    for x = -2, 2 do
        for z = -2, 2 do put(x, L.HOLD.y - 1, z, B.nulla) end
    end
    -- The deck, her rail, what stands on it.
    local D = L.DECK
    for a = -13, 12 do
        local half = if a < 6 then 3 elseif a < 9 then 2 else 1
        for r = -4, 3 do
            local inside = r >= -half and r < half
            if inside then put(D.x + r, D.y + L.HIGH - 1, D.z - a, B.nulla) end
            if not inside or a == 12 or a <= -10 then
                for y = 0, 3 do put(D.x + r, D.y + L.HIGH + y, D.z - a, B.nulla) end
            end
        end
    end
    -- The Lantern's back, two nodes thick, whole nodes and halves.
    for a = -44, 37 do
        for l = -14, 13 do
            local h = L.back(a, l)
            if h == nil then continue end
            local x, z = L.BACK.x - l - 1, L.BACK.z - a - 1
            local y = L.BACK.y + math.floor(h)
            if h % 1 ~= 0 then put(x, y, z, B.mezzo) end
            put(x, y - 1, z, B.nulla)
            put(x, y - 2, z, B.nulla)
        end
    end
    -- The old ship, lying on it: one goes round her sides, and stands on her
    -- deck only when all is over (scene.luau).
    local top = L.old_deck()
    for a = -22, 8 do
        local half = if a < 2 then 4 elseif a < 6 then 3 else 2
        for l = -half, half - 1 do
            local x, z = L.BACK.x - l - 1, L.BACK.z - a - 1
            local y = L.BACK.y + math.floor(top)
            for h = L.BACK.y + math.floor(L.back(a, l) or 0), y - 1 do put(x, h, z, B.nulla) end
            if top % 1 ~= 0 then put(x, y, z, B.mezzo) end
            if l == -half or l == half - 1 or a == 8 or a < -17 then
                for h = 0, 3 do put(x, y + 1 + h, z, B.nulla) end
            end
        end
    end
    -- The planks round the lighthouse, and the ledge under its lamp.
    local T = L.TOWER
    for n = 0, L.STEPS do
        for k = -1, 1 do
            local t = L.turn(n + k * 0.33)
            for _, r in { 3.6, 4.3, 5.0, 5.6 } do
                local x, y, z = L.on(T.a + math.cos(t) * r, math.sin(t) * r, T.base + n * 0.5)
                put(x, y, z, if n % 2 == 0 then B.asse_mezza else B.asse_alta)
            end
        end
    end
    for a = -5, 4 do
        for l = -5, 4 do
            local d = math.sqrt((a + 0.5) ^ 2 + (l + 0.5) ^ 2)
            local x, y, z = L.on(T.a + a + 0.5, l + 0.5, 0)
            if d < 3 then
                for h = T.base - 3, T.top - 1 do put(x, y + h, z, B.nulla) end
            elseif d < 5 then
                -- Not over the last of the climb.
                local t = math.atan2(l + 0.5, a + 0.5)
                local last = (L.turn(L.STEPS) - t) % (2 * math.pi)
                if last > 2.2 or last < 0.2 then put(x, y + T.top - 1, z, B.asse) end
            end
        end
    end
    core.register_mapgen("secca:secca", function(ctx)
        for sx = ctx.min_x // 16, ctx.max_x // 16 do
            for sz = ctx.min_z // 16, ctx.max_z // 16 do
                local s = cells[key(sx * 16, sz * 16)]
                if s then
                    for c, id in s do
                        local y = c // 256 - 128
                        core.set_block(sx * 16 + c // 16 % 16, y, sz * 16 + c % 16, id)
                    end
                end
            end
        end
    end)
end
-- The old ship's deck, over the Lantern's middle: a whole number of halves.
function L.old_deck(): number
    return math.round(((L.back(L.OLD.a, 0) or 18) - L.OLD.sink + L.HIGH * L.OLD.s) * 2) / 2
end
return L
