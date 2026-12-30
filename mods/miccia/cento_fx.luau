--!strict
-- Number one hundred, on a player's machine (cento.luau says when), over the mod's own channel:
--   cento x y z on           it lies there; 2 lit, 0 no more
--   incolla x y z dx dz      it goes off: the ground about comes apart, as the world did, with another sky in the gaps; a piece
--                            of each world flies out, and they come back one by one, into one small world behind the two of
--                            them (dx, dz: towards whoever looks), and the ground with them. Then it goes up, and stays
--   mondo x y z              it is there
local fx, box = core.render.fx, core.render.box
local clock = 0.0
local bomb: { number }? = nil                   -- x y z, lit or not
local at: { number }? = nil                     -- x y z dx dz: it is glueing
local t = 0.0
local stays: { number }? = nil                  -- where the small world is
local model = 0

-- Seconds: it is all apart; each piece comes home; it is whole; it goes up; it is there.
local APART, HOME, EACH, WHOLE, RISES, LONG = 0.5, 3.8, 0.52, 8.1, 9.2, 12.5
local BEHIND, OVER = 7, 7.5                     -- where it is put together, and
local AFAR, HANGS = 15, 21                      -- where it goes from there: behind them, and how high (cento.luau has them too)
local SMALL, BIG = 0.34, 0.62                   -- the side of one of its blocks, then and later
local AHEAD = 0.5                               -- where the bomb lies
local GOLD = { 255, 214, 140 }

local function soft(u: number): number
    u = math.clamp(u, 0, 1)
    return u * u * (3 - 2 * u)
end

-- ------------------------------------------------ the small world: eight pieces, one from each corner of the story
local R, N = 8, 10
-- What is on top, under it, here and there, and in its middle.
local MADE: { { string } } = {
    -- Above: the arena, the graveyard, the laboratory with the chambers, the track.
    { "rocks:red_sand", "rocks:deepslate", "rocks:stone_bricks" },
    { "rocks:podzol", "core:dirt", "rocks:mossy_cobblestone" },
    { "rocks:smooth_stone", "rocks:smooth_stone", "timber:planks" },
    { "rocks:deepslate", "rocks:stone_bricks", "weather:snow" },
    -- Below, where it is looked at from: Inferno, the valley of the two armies with the moor, the skies, the wasteland.
    { "craft:brick", "infernoportal:obsidian", "rocks:lava" },
    { "core:grass", "core:dirt", "trees:leaves" },
    { "guard:cloud", "guard:cloud", "lakes:water" },
    { "core:sand", "rocks:sandstone", "oil:asphalt" },
}
local BRIGHT = { { 255, 110, 90 }, { 170, 150, 220 }, { 127, 233, 255 }, { 240, 240, 240 }, { 255, 130, 60 }, { 150, 220, 120 }, { 190, 225, 255 }, { 255, 200, 110 } }
local function side(i: number): (number, number, number)
    local n = i - 1
    return if n % 2 == 0 then -1 else 1, if n // 4 == 0 then 1 else -1, if n // 2 % 2 == 0 then -1 else 1
end
local function makes(i: number): { number }
    local m = MADE[i]
    local stone = core.node_id("core:stone")
    local function id(name: string): number
        local n = core.node_id(name)
        return if n and n ~= 0 then n else stone
    end
    local top, under, odd, heart = id(m[1]), id(m[2]), id(m[3]), id("rocks:lava")
    local sx, sy, sz = side(i)
    local list = table.create(N * N * N, 0)
    for y = 0, N - 1 do
        for z = 0, N - 1 do
            for x = 0, N - 1 do
                local cx, cy, cz = x + 0.5, y + 0.5, z + 0.5
                local r = math.sqrt(cx * cx + cy * cy + cz * cz)
                local h = math.noise(cx / r * 2.6 + i * 5.1, cy / r * 2.6, cz / r * 2.6)
                local high = R + (if h > 0.18 then 1.1 elseif h < -0.32 then -0.9 else 0)
                if r > high then continue end
                local q = math.noise(x * 0.43 + i, y * 0.43 + 9, z * 0.43)
                local what = if r > high - 1.1 then (if q > 0.22 then odd else top) elseif r > R - 4 then under elseif r > 2.4 then stone else heart
                -- Counted out from the middle of it all, whichever corner this is.
                local px, py, pz = if sx > 0 then x else N - 1 - x, if sy > 0 then y else N - 1 - y, if sz > 0 then z else N - 1 - z
                list[1 + px + pz * N + py * N * N] = what
            end
        end
    end
    return list
end
local made = false
local function piece(i: number, x: number, y: number, z: number, yaw: number, big: number)
    if made then core.render.blocks(950 + i, x, y, z, yaw, big) else core.render.blocks(950 + i, x, y, z, yaw, big, N, N, N, makes(i)) end
end
-- The corner `i` of the world whose middle is there, turned so.
local function corner(i: number, x: number, y: number, z: number, yaw: number, big: number): (number, number, number)
    local sx, sy, sz = side(i)
    local c, s = math.cos(yaw), math.sin(yaw)
    local ox, oz = sx * N / 2 * big, sz * N / 2 * big
    return x + ox * c + oz * s, y + (if sy > 0 then 0 else -N * big), z + oz * c - ox * s
end
local function whole(x: number, y: number, z: number, yaw: number, big: number)
    for i = 1, 8 do
        local px, py, pz = corner(i, x, y, z, yaw, big)
        piece(i, px, py, pz, yaw, big)
    end
    made = true
end
local function gone()
    if made then for i = 1, 8 do core.render.blocks(950 + i) end end
    made = false
end

-- ------------------------------------------------ the ground, apart
local W, OUT = 12, 3                            -- a tile's side, and how many of them each way from the middle
local DEEP = 6
local LIFT = { 0, 1.6, 6.5, 11 }                -- how far up a tile goes, by how far off it is; and some go down
type Tile = { x0: number, z0: number, ring: number, up: number, turn: number, slab: boolean, floor: number }
local tiles: { Tile } = {}
local slabs = false
local apart = false
local function lays(x: number, y: number, z: number)
    tiles = {}
    local bx, bz = math.floor(x) - W // 2, math.floor(z) - W // 2
    for i = -OUT, OUT do
        for j = -OUT, OUT do
            local ring = math.max(math.abs(i), math.abs(j))
            local n = math.noise(i * 0.77 + 3.1, j * 0.83, 1.7)
            local tile: Tile = { x0 = bx + i * W, z0 = bz + j * W, ring = ring, up = LIFT[ring + 1] * (1 + n * 0.8) * (if (i * 2 + j) % 5 == 0 then -0.6 else 1),
                turn = math.noise(i * 0.9, j * 0.7, 8.3) * 0.9, slab = false, floor = y }
            -- The lowest ground in it, by nine of its columns: what is under is drawn from there down.
            local low = math.huge
            for a = 1, W, 5 do
                for b = 1, W, 5 do
                    for h = 8, -14, -1 do
                        local block = core.get_block(tile.x0 + a, math.floor(y) + h, tile.z0 + b)
                        if block and core.node_solid(block) then
                            low = math.min(low, math.floor(y) + h)
                            break
                        elseif h == -14 then low = math.min(low, math.floor(y) - 15) end
                    end
                end
            end
            tile.floor = low
            table.insert(tiles, tile)
        end
    end
end
local function under(n: number): { number }
    local dirt, stone = core.node_id("core:dirt"), core.node_id("core:stone")
    local list = table.create(W * W * DEEP, 0)
    for y = 0, DEEP - 1 do
        for z = 0, W - 1 do
            for x = 0, W - 1 do
                local edge = math.min(x, z, W - 1 - x, W - 1 - z)
                local hangs = DEEP - 2.4 - 2 * math.noise(x * 0.31 + n * 3.3, z * 0.31, 0.4) - math.min(edge, 3) * 0.7
                if y < hangs then continue end
                list[1 + x + z * W + y * W * W] = if y > DEEP - 3 then dirt else stone
            end
        end
    end
    return list
end
-- How far apart a tile is, 0 to 1 and back: the farthest come home first, each with one of the pieces.
local function off(tile: Tile): number
    local home = HOME + (OUT - tile.ring) * EACH * 2
    if t > home + 0.45 then return 0 end
    local out = soft((t - APART - tile.ring * 0.12) / 1.3)
    if t < home then return out end
    local k = (t - home) / 0.45
    return out * (1 - k * k)
end
local FAR = 4096
local function ground(x: number, y: number, z: number)
    local out: { number } = {}
    local function puts(x0: number, z0: number, x1: number, z1: number, a: number, lift: number, dx: number, dz: number)
        local c, s = math.cos(a), math.sin(a)
        local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
        local n = #out
        out[n + 1], out[n + 2], out[n + 3], out[n + 4] = x0, z0, x1, z1
        local m = { c, 0, s, cx - c * cx - s * cz + dx, 0, 1, 0, lift, -s, 0, c, cz + s * cx - c * cz + dz }
        table.move(m, 1, 12, n + 5, out)
    end
    local px, _, pz = core.player_pos(1)
    px, pz = px or x, pz or z
    for n, tile in tiles do
        local cx, cz = tile.x0 + W / 2, tile.z0 + W / 2
        -- Whoever stands on one stays where they are.
        local far = math.max(math.abs(cx - px :: number), math.abs(cz - pz :: number))
        local k = off(tile) * soft((far - W / 2 - 0.5) / 4) * (if tile.ring == 0 then 0 else 1)
        local away = 0.16 * k
        local dx, dz = (cx - x) * away, (cz - z) * away
        local lift = (tile.up + 0.35 * math.sin(clock * 1.3 + n * 1.7)) * k
        local a = tile.turn * k
        puts(tile.x0, tile.z0, tile.x0 + W, tile.z0 + W, a, lift, dx, dz)
        local bx, by, bz = cx + dx, tile.floor + lift - DEEP + 0.95, cz + dz
        if slabs then core.render.blocks(1000 + n, bx, by, bz, a, 0.999) else core.render.blocks(1000 + n, bx, by, bz, a, 0.999, W, DEEP, W, under(n)) end
    end
    slabs = true
    local x0, z0, x1, z1 = tiles[1].x0, tiles[1].z0, tiles[#tiles].x0 + W, tiles[#tiles].z0 + W
    puts(x0 - FAR, z0 - FAR, x0, z1 + FAR, 0, 0, 0, 0)
    puts(x1, z0 - FAR, x1 + FAR, z1 + FAR, 0, 0, 0, 0)
    puts(x0, z0 - FAR, x1, z0, 0, 0, 0, 0)
    puts(x0, z1, x1, z1 + FAR, 0, 0, 0, 0)
    core.render.world_pieces(out)
    apart = true
end
local function together()
    if apart then core.render.world_pieces() end
    apart = false
    if slabs then for n = 1, #tiles do core.render.blocks(1000 + n) end end
    slabs = false
end

-- ------------------------------------------------ how it goes
local shook = false
local LAMP, lamp = 6, false                     -- core.mist_light's slot: light on it from below, where it is looked at from
local function shines(x: number, y: number, z: number, k: number)
    core.mist_light(LAMP, x, y, z, 30, 0.74 * k, 0.76 * k, 0.84 * k)
    lamp = k > 0
end
local function ends()
    together()
    core.sky_cosmos(0, 0, 1, 0)
    if shook then core.view_roll(0, true) end
    shook = false
    at, bomb = nil, nil
end
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "cento" then
        bomb = if n(5) > 0 then { n(2), n(3), n(4), n(5) } else nil
    elseif w[1] == "incolla" then
        local ex, _, ez = core.render.eye()
        if ex and ez and (ex - n(2)) ^ 2 + (ez - n(4)) ^ 2 > 90 * 90 then return end      -- a world away
        at, t = { n(2), n(3), n(4), n(5), n(6) }, 0
        lays(n(2), n(3), n(4))
    elseif w[1] == "mondo" and at == nil then stays = { n(2), n(3), n(4) } end
end)
-- Where a piece is, and how it is turned: out of the bomb, round about, and home.
local function flies(i: number, a: { number }): (number, number, number, number)
    local mx, my, mz = a[1] - a[4] * BEHIND, a[2] + OVER, a[3] - a[5] * BEHIND
    local yaw = 0.35 * t
    local hx, hy, hz = corner(i, mx, my, mz, yaw, SMALL)
    local turn = i * math.pi / 4 + 0.55 * t
    local ox, oy, oz = mx + math.cos(turn) * 12, my - 1.5 + 4 * math.sin(i * 2.4) + 0.5 * math.sin(clock * 1.7 + i), mz + math.sin(turn) * 12
    local out = 1 - (1 - math.clamp((t - APART - i * 0.05) / 1.5, 0, 1)) ^ 3
    local bx, by, bz = a[1] + a[4] * AHEAD, a[2] + 0.4, a[3] + a[5] * AHEAD
    ox, oy, oz = bx + (ox - bx) * out, by + (oy - by) * out, bz + (oz - bz) * out
    local home = math.clamp((t - HOME - (i - 1) * EACH) / 0.55, 0, 1) ^ 2.2
    return ox + (hx - ox) * home, oy + (hy - oy) * home, oz + (hz - oz) * home, yaw + (1 - home) * (2.2 * math.sin(i) + t * 0.6)
end
core.event.on("core:tick", function(ev) clock += ev.dt end)
local last = 0.0
core.render.pass("miccia:cento", 42, function()
    local now = core.render.time()
    local dt = math.clamp(now - last, 0, 0.1)
    last = now
    local b = bomb
    if b then
        if model == 0 then model = core.model_id("miccia:cento_held") end
        core.render.model(model, b[1], b[2] + 0.40, b[3], 0.6, 1.5, 0, 0)
        if b[4] > 1 then
            local tx, tz = b[1] - 0.33 * math.sin(0.6), b[3] - 0.33 * math.cos(0.6)       -- the end of its wick
            fx("sparks", tx, b[2] + 0.62, tz, 0.3, 255, 214, 120, 255, clock * 4 % 1)
            fx("glow", tx, b[2] + 0.62, tz, 0.4 + 0.08 * math.sin(clock * 23), 255, 190, 90, 240, 0)
        end
    end
    local a = at
    if a == nil then
        local m = stays
        if m == nil then return end
        local ex, _, ez = core.render.eye()
        if ex == nil or ez == nil or (ex - m[1]) ^ 2 + (ez - m[3]) ^ 2 > 180 * 180 then
            gone()
            if lamp then shines(0, 0, 0, 0) end
            return
        end
        local y = m[2] + 0.4 * math.sin(clock * 0.5)
        whole(m[1], y, m[3], 0.06 * clock, BIG)
        shines(m[1] + 4, y - 12, m[3] + 3, 1)
        fx("glow", m[1], y, m[3], 8, GOLD[1], GOLD[2], GOLD[3], 46, 0.2)
        return
    end
    t += dt
    if t >= LONG then
        stays = { a[1] - a[4] * AFAR, a[2] + HANGS, a[3] - a[5] * AFAR }
        ends()
        return
    end
    -- The sky behind this one shows while it is all apart.
    local open = soft((t - APART) / 1.2) * (1 - soft((t - WHOLE) / 1.6))
    core.sky_cosmos(open, 0.3, 0.35, -0.9)
    if t > APART and t < HOME + 8 * EACH then ground(a[1], a[2], a[3]) else together() end
    if t > APART then bomb = nil end
    local mx, my, mz = a[1] - a[4] * BEHIND, a[2] + OVER, a[3] - a[5] * BEHIND
    -- Every blow of it is felt.
    local shake = if t > APART then math.max(0, 1 - (t - APART) / 0.8) else 0
    for i = 1, 8 do
        local ago = t - HOME - (i - 1) * EACH - 0.55
        if ago > 0 and ago < 0.35 then shake = math.max(shake, 0.5 * (1 - ago / 0.35)) end
    end
    if shake > 0 or shook then
        core.view_roll(math.sin(clock * 47) * shake * 0.6, true)
        shook = shake > 0
    end
    if t < APART then return end
    if t < RISES then
        for i = 1, 8 do
            local x, y, z, yaw = flies(i, a)
            piece(i, x, y, z, yaw, SMALL * math.clamp((t - APART) / 0.5, 0.05, 1))
            local c = BRIGHT[i]
            local start = HOME + (i - 1) * EACH
            local k = (t - start) / 0.55
            if k < 0 then fx("glow", x, y + 1.6, z, 2.6, c[1], c[2], c[3], 70, 0.2)
            elseif k < 1 then
                -- A thread of light it comes in along.
                fx("beam", x, y + 1.6, z, 0.10, c[1], c[2], c[3], 230, 0.3, mx, my, mz)
            else
                local ago = (k - 1) * 0.55
                if ago < 0.5 then
                    fx("glow", mx, my, mz, 6 * (1 - ago / 0.5) + 2, c[1], c[2], c[3], 255 * (1 - ago / 0.5) // 1, ago)
                    fx("sparks", mx, my, mz, 4, 255, 230, 170, 255, ago / 0.5)
                end
            end
        end
        made = true
        shines(mx + a[4] * 9, my - 4, mz + a[5] * 9, 0.45 * soft((t - APART) / 0.5))
        -- The seams, gold until it is all one.
        local held = math.clamp((t - HOME) / (WHOLE - HOME), 0, 1)
        fx("glow", mx, my, mz, 2 + 5 * held, GOLD[1], GOLD[2], GOLD[3], 120 * held // 1, 0.2)
    else
        local k = soft((t - RISES) / (LONG - RISES))
        local x, y, z = a[1] - a[4] * (BEHIND + (AFAR - BEHIND) * k), a[2] + OVER + (HANGS - OVER) * k, a[3] - a[5] * (BEHIND + (AFAR - BEHIND) * k)
        whole(x, y, z, 0.35 * t + (0.06 * clock - 0.35 * t) * k, SMALL + (BIG - SMALL) * k)
        shines(x + a[4] * 9 * (1 - k) + 4 * k, y - 4 - 8 * k, z + a[5] * 9 * (1 - k) + 3 * k, 0.45 + 0.55 * k)
        fx("glow", x, y, z, 7 + k, GOLD[1], GOLD[2], GOLD[3], (120 - 74 * k) // 1, 0.2)
    end
    local ago = t - WHOLE
    if ago > 0 and ago < 1.4 then
        -- It holds: a wave of light goes out over the ground from it.
        fx("ring", a[1], a[2] + 0.1, a[3], 46, GOLD[1], GOLD[2], GOLD[3], 255, ago / 1.4)
        fx("ring", a[1], a[2] + 0.3, a[3], 30, 255, 250, 230, 255, ago / 1.4)
        fx("glow", mx, my, mz, 12 * (1 - ago / 1.4), 255, 240, 200, 255 * (1 - ago / 1.4) // 1, ago)
    end
    -- What rises in the gaps, slowly.
    if open > 0.05 then
        for n = 0, 39 do
            local k = (clock * 0.12 + n * 0.0713) % 1
            local turn, far = n * 2.39996, 7 + n % 9 * 3.4
            local s = 0.10 * math.sin(k * math.pi) * open
            box(a[1] + math.cos(turn) * far, a[2] - 1 + k * 13, a[3] + math.sin(turn) * far, s, s, s, 214, 190, 255, 230)
        end
    end
end)
core.hud.pass("miccia:cento", 60, function()
    if at == nil then return end
    local u = if t < APART then soft(t / APART) * 0.9 else 1 - soft((t - APART) / 0.7)
    if u > 0 then core.hud.rect(0.5, 0.5, 4, 1.2, 255, 246, 228, 255 * u // 1) end
    local ago = t - WHOLE
    if ago > -0.05 and ago < 0.5 then core.hud.rect(0.5, 0.5, 4, 1.2, 255, 246, 220, 150 * (1 - math.clamp(ago / 0.5, 0, 1)) // 1) end
end)
return nil
