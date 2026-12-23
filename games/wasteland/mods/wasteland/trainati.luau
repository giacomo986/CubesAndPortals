--!strict
-- I Trainati: two motorcyclists with a chain taut between them, at the height
-- of a chest, and the cans of a wedding car behind. They come down on both
-- sides of whoever is on the road and sweep what is in the middle.
--
-- They accelerate together and the chain whistles: then one crouches, or jumps,
-- or has something between: whatever stands solid in the way of the chain has
-- it wrapped round, and the two of them thrown into each other. Alive: hands
-- up, tied with their own chain.
local A = require("./conta")
local W = require("./banda")
local C = require("./cose")
local HP, WIDE, FAST = 30, 3.5, 13
W.kind("trainato", 6)
W.kind("trainato_rotto", 6)
W.kind("trainato_piedi", 3)
W.model("catena")

local T = {}
type Pair = { l: W.Body, r: W.Body, does: string, t: number, x: number, y: number, z: number, a: number, wide: number, key: string, side: number, p: number, along: number, hums: number, hit: { [number]: boolean }, tx: number, tz: number, runs: number, held: number }
local all: { Pair } = {}
local made = 0
function T.add(x: number, y: number, z: number): boolean
    local p = W.nearest(x, y, z)
    local px, py, pz = core.player_pos(p)
    if px == nil then return false end
    local dx, dz = x - px, z - pz
    local d = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
    -- From afar: they are heard first.
    for _, r in { 24, 18, 12 } do
        local ax, az = px + dx / d * r, pz + dz / d * r
        local h = W.floor(ax, py, az)
        if h == nil then continue end
        local a = math.atan2(-dz, -dx)
        local sx, sz = math.sin(a) * WIDE, math.cos(a) * WIDE
        if not (W.clear(ax - sx, h, az + sz) and W.clear(ax + sx, h, az - sz)) then continue end
        local l = W.spawn("trainato", ax - math.sin(a) * WIDE, h, az + math.cos(a) * WIDE, HP, -1)
        local e = W.spawn("trainato", ax + math.sin(a) * WIDE, h, az - math.cos(a) * WIDE, HP, 1)
        if l == nil or e == nil then
            if l then W.gone(l) end
            if e then W.gone(e) end
            return false
        end
        made += 1
        local g: Pair = { l = l, r = e, does = "lines", t = 0, x = ax, y = h, z = az, a = a, wide = WIDE, key = "catena" .. made, side = if made % 2 == 0 then 1 else -1, p = p, along = 0, hums = 0, hit = {}, tx = px, tz = pz, runs = 0, held = 0 }
        table.insert(all, g)
        return true
    end
    return false
end

local function both(g: Pair, fn: (W.Body, number) -> ())
    fn(g.l, -1)
    fn(g.r, 1)
end
local function goes(g: Pair, what: string, clip: string)
    g.does, g.t = what, 0
    both(g, function(b) W.does(b, what, clip) end)
end
local function place_of(g: Pair, side: number): (number, number)
    return g.x + math.sin(g.a) * g.wide * side, g.z - math.cos(g.a) * g.wide * side
end
-- Whatever stands in the way of the chain: where.
local function post(g: Pair): (number?, number)
    local ax, az = place_of(g, -1)
    local bx, bz = place_of(g, 1)
    for i = 1, 13 do
        local x, z = ax + (bx - ax) * i / 14, az + (bz - az) * i / 14
        if core.node_solid(core.get_block(x // 1, (g.y + 1.1) // 1, z // 1)) then return x, z end
    end
    return nil, 0
end
-- They have had enough: off the saddle, hands up, tied with it.
local function gives_up(g: Pair)
    C.clear(g.key)
    g.does, g.t = "tied", 0
    both(g, function(b)
        local x, y, z = core.mob_pos(b.id)
        W.becomes(b, "trainato_piedi")
        W.does(b, "tied", "arrende")
        A.beaten(b.id)
        if x then W.beaten(g.p, x, y, z) end
    end)
    core.play_sound("wasteland:resa", g.x, g.y + 1.5, g.z)
end

local function step(g: Pair, dt: number): boolean
    g.t += dt
    if W.bodies[g.l.id] == nil or W.bodies[g.r.id] == nil or core.mob_pos(g.l.id) == nil or core.mob_pos(g.r.id) == nil then
        C.clear(g.key)
        both(g, function(b) if W.bodies[b.id] then W.gone(b) end end)
        return false
    end
    local p, far = W.nearest(g.x, g.y, g.z)
    if p == 0 or far > 90 or g.does == "tied" and g.t > 14 then
        C.clear(g.key)
        both(g, W.gone)
        return false
    end
    g.p = p
    local px, _, pz = core.player_pos(p)
    if px == nil then return true end
    local least = math.huge
    both(g, function(b)
        b.hp -= W.blows(b)
        least = math.min(least, b.hp)
        if not b.broken and b.hp < HP / 2 and g.does ~= "tied" then
            b.broken = true
            W.becomes(b, "trainato_rotto")
        end
    end)
    if g.does == "tied" then return true end
    if least <= HP / 4 and g.does ~= "wraps" then
        gives_up(g)
        return true
    end
    local dx, dz = px - g.x, pz - g.z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    g.hums -= dt
    if g.hums <= 0 then
        g.hums = 0.9
        W.sound("trainati_motore", g.x, g.y, g.z)
    end
    local function moves(v: number): boolean
        local x, z = g.x + math.cos(g.a) * v * dt, g.z + math.sin(g.a) * v * dt
        if not W.clear(x, g.y, z) or not W.clear(x + math.cos(g.a), g.y, z + math.sin(g.a)) then return false end
        -- As wide apart as there is room for: they close up past what is in the way.
        local function fits(w: number): boolean
            local sx, sz = math.sin(g.a) * w, -math.cos(g.a) * w
            return W.clear(x + sx, g.y, z + sz) and W.clear(x - sx, g.y, z - sz)
        end
        if fits(math.min(WIDE, g.wide + 3 * dt)) then g.wide = math.min(WIDE, g.wide + 3 * dt) end
        while g.wide > 0.8 and not fits(g.wide) do g.wide = math.max(0.8, g.wide - 0.3) end
        g.x, g.z = x, z
        g.y = W.settle(x, g.y, z, dt)
        return true
    end
    if g.does == "lines" then
        -- Round, to have them in the middle, at a run's length.
        local wide = math.atan2(dz, dx)
        if flat < 14 then wide += g.side * 2.3 end
        g.a = W.turn(g.a, wide, dt * 2.6)
        if not moves(if flat > 24 then 11 else 7) then
            g.side = -g.side
            g.a += g.side * dt * 5
            g.held += dt
            if g.held > 6 then
                -- No way out of there: they ride off.
                C.clear(g.key)
                both(g, W.gone)
                return false
            end
        else g.held = math.max(0, g.held - dt) end
        local off = math.abs((math.atan2(dz, dx) - g.a + math.pi) % (2 * math.pi) - math.pi)
        if g.t > 1.2 and flat > 12 and flat < 26 and off < 0.16 and W.may(p, g.x, g.z) then
            W.takes(p, 3)
            goes(g, "revs", "impenna")
            both(g, function(b) W.glint(b) end)
            W.sound("trainati_accelera", g.x, g.y, g.z)
            W.sound("trainati_catena", g.x, g.y, g.z)
        end
    elseif g.does == "revs" then
        g.a = W.turn(g.a, math.atan2(dz, dx), dt * 2)
        moves(2)
        if g.t > 0.95 then
            goes(g, "runs", "moto")
            g.hit = {}
            g.runs += 1
            g.along = -flat
            g.tx, g.tz = px, pz
        end
    elseif g.does == "runs" then
        local before = {} :: { [number]: number }
        local c, s = math.cos(g.a), math.sin(g.a)
        for _, q in core.players() do
            local ax, _, az = core.player_pos(q)
            if ax then before[q] = (ax - g.x) * c + (az - g.z) * s end
        end
        local went = moves(FAST)
        g.along += FAST * dt
        local wx, wz = post(g)
        if wx then
            goes(g, "wraps", "impiglia")
            g.tx, g.tz = wx, wz
            W.sound("trainati_groviglio", wx, g.y, wz)
            return true
        end
        for _, q in core.players() do
            local ax, ay, az = core.player_pos(q)
            local was = before[q]
            if ax == nil or was == nil or g.hit[q] then continue end
            local now = (ax - g.x) * c + (az - g.z) * s
            if was >= -0.2 and now <= 0.2 and math.abs(-(ax - g.x) * s + (az - g.z) * c) < g.wide then
                g.hit[q] = true
                both(g, function(b) W.act(b, "strappo") end)
                if core.player_crouching(q) or ay - g.y > 0.7 then W.sound("trainati_catena", ax, ay, az)
                else W.reaches(q, 5, c, s, 8) end
            end
        end
        if not went or g.along > 15 then
            goes(g, "skids", "sbanda")
            g.side = -g.side
        end
    elseif g.does == "skids" then
        moves(math.max(0, 9 - g.t * 9))
        g.a += g.side * dt * 1.6
        -- Stopped a moment after two runs: engines to cool, and within reach.
        if g.t > (if g.runs % 2 == 0 then 2.6 else 1.1) then goes(g, "lines", "guida") end
    elseif g.does == "wraps" then
        g.wide = math.max(0.75, g.wide - dt * 9)
        g.a += dt * math.max(0, 9 - g.t * 9)
        g.x += (g.tx - g.x) * math.min(1, dt * 7)
        g.z += (g.tz - g.z) * math.min(1, dt * 7)
        if g.t > 0.35 and g.t - dt <= 0.35 then C.burst("scoppio", g.x, g.y + 1, g.z) end
        if g.t > 1.7 then
            gives_up(g)
            return true
        end
    end
    both(g, function(b, side)
        local x, z = place_of(g, side)
        core.mob_place(b.id, x, W.settle(x, g.y, z, 1), z)
        core.mob_face(b.id, x + math.cos(g.a) * 30, z + math.sin(g.a) * 30)
    end)
    C.line(g.key .. "_c", "wasteland:catena", C.on(g.l.id, 1.1), C.on(g.r.id, 1.1), 0.3, if g.does == "runs" or g.does == "revs" then 0.03 else 0.35)
    return true
end
table.insert(W.steps, function(dt: number) for i = #all, 1, -1 do if not step(all[i], dt) then table.remove(all, i) end end end)
-- For the booth, whose legs are as good as a post: where a chain is running, and to have it caught.
function T.catches(x: number, z: number, r: number): boolean
    for _, g in all do
        if g.does == "runs" and (g.x - x) ^ 2 + (g.z - z) ^ 2 < (r + 1) ^ 2 then
            goes(g, "wraps", "impiglia")
            g.tx, g.tz = x, z
            W.sound("trainati_groviglio", x, g.y, z)
            return true
        end
    end
    return false
end
return T
