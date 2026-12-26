--!strict
-- I Trainati: two motorcyclists with a chain taut between them. Each rides his
-- own machine: it speeds up, leans into a bend, brakes in a skid; the chain is
-- only what is between the two, and it sweeps whatever it goes through.
--
-- On foot: they line up, the ground between them goes red, and they come: jump
-- the chain, crouch under it, step out of its way, or have something solid
-- between, which it wraps round, and they are thrown into each other. Every two
-- charges they go round you with the chain low, and that one is only jumped.
-- After it their engines are hot: that is the moment to strike.
--
-- In the buggy: they come up on either side and pull the chain over it, now
-- from ahead and now from behind. Swerve out from between them, ram one off
-- the road, or harpoon him. Alive: hands up, tied with their own chain.
local A = require("./conta")
local W = require("./banda")
local C = require("./cose")
local L = require("./layout")
local B = require("./buggy")
local HP, WIDE, FAST = 30, 3.5, 17
local FAR = 15                   -- how far off a charge begins
local ROUND, SPIN = 4.4, 2.5     -- the ring they ride about somebody, and how fast (radians)
W.kind("trainato", 6)
W.kind("trainato_rotto", 6)
W.kind("trainato_piedi", 3)
W.model("catena")

local T = {}
type Rider = { b: W.Body, side: number, x: number, y: number, z: number, vx: number, vz: number, a: number, hurt: number, stuck: number }
type Pair = { l: Rider, r: Rider, does: string, t: number, a: number, key: string, p: number, runs: number, hums: number, held: number, low: boolean,
              where: { [number]: number }, hit: { [number]: boolean }, tx: number, tz: number, spin: number, turned: number, way: number, ready: number, slow: { [number]: number }, towed: number }
local all: { Pair } = {}
local made = 0

local function both(g: Pair, fn: (Rider) -> ())
    fn(g.l)
    fn(g.r)
end
local function goes(g: Pair, what: string, clip: string)
    g.does, g.t = what, 0
    both(g, function(r) W.does(r.b, what, clip) end)
end
local function middle(g: Pair): (number, number, number) return (g.l.x + g.r.x) / 2, (g.l.y + g.r.y) / 2, (g.l.z + g.r.z) / 2 end
local function solid(x: number, y: number, z: number): boolean return core.node_solid(core.get_block(x // 1, y // 1, z // 1)) end
local function around(a: number): number return (a + math.pi) % (2 * math.pi) - math.pi end

-- Up a step as anybody; down, from as high as a motorcycle jumps.
local function rides(x: number, y: number, z: number): boolean
    local h = W.floor(x, y, z)
    return h ~= nil and h - y < 1.6 and y - h < 6
end
-- Towards that velocity, as hard as he may; about what is in the way, if there is a way about. False: stuck.
local function drives(r: Rider, vx: number, vz: number, most: number, dt: number): boolean
    local v = math.sqrt(vx * vx + vz * vz)
    if v > 2 then
        local to = math.atan2(vz, vx)
        local ahead = math.min(1.2 + v * 0.22, 5)
        for _, o in { 0, 0.4, -0.4, 0.8, -0.8, 1.3, -1.3, 1.9, -1.9, 2.6, -2.6 } do
            local c, s = math.cos(to + o), math.sin(to + o)
            if rides(r.x + c * ahead, r.y, r.z + s * ahead) and rides(r.x + c * ahead / 2, r.y, r.z + s * ahead / 2) then
                vx, vz = c * v, s * v
                break
            end
        end
    end
    local dx, dz = vx - r.vx, vz - r.vz
    local d = math.sqrt(dx * dx + dz * dz)
    local k = if d > most * dt then most * dt / d else 1
    r.vx += dx * k
    r.vz += dz * k
    local x, z = r.x + r.vx * dt, r.z + r.vz * dt
    if not rides(x, r.y, z) then
        -- Nowhere to go but over it: they are motorcycles.
        r.stuck += dt
        local h = if r.stuck > 0.5 then W.floor(x, r.y, z) else nil
        if h == nil or math.abs(h - r.y) > 2.3 then
            r.vx, r.vz = r.vx * 0.3, r.vz * 0.3
            return false
        end
        r.y = h
    else r.stuck = math.max(0, r.stuck - dt * 0.5) end
    r.x, r.z = x, z
    local h = W.floor(x, r.y, z)
    if h then r.y += math.clamp(h - r.y, -12 * dt, 9 * dt) end
    return true
end
-- Where his wheels point: the way he goes, a little after he goes there, which is what a skid is.
local function points(r: Rider, dt: number, to: number?, fast: number?)
    local v = math.sqrt(r.vx * r.vx + r.vz * r.vz)
    local want = to or (if v > 1.5 then math.atan2(r.vz, r.vx) else r.a)
    r.a = W.turn(r.a, want, (fast or 5) * dt)
end

-- The way to come at them from here that has the most room, the nearest to straight.
local function lane(g: Pair, px: number, py: number, pz: number, from: number): number
    local best, most = from, -99.0
    for _, o in { 0, 0.5, -0.5, 1, -1, 1.6, -1.6, 2.3, -2.3 } do
        local a = from + o
        local c, s = math.cos(a), math.sin(a)
        local n = -math.abs(o) * 0.8
        for i = -FAR, 9, 3 do
            for _, side in { -WIDE, WIDE } do
                if W.clear(px + c * i + s * side, py, pz + s * i - c * side) then n += 1 end
            end
            if i < -4 then
                for w = -3, 3 do if solid(px + c * i + s * w, py + 1.6, pz + s * i - c * w) then n -= 0.5 end end
            end
        end
        if n > most then best, most = a, n end
    end
    return best
end
-- Which of the two rides on which side of that way: as they are, so that they never cross.
local function sides(g: Pair)
    local s, c = math.sin(g.a), math.cos(g.a)
    local function off(r: Rider): number return r.x * s - r.z * c end
    if off(g.l) <= off(g.r) then g.l.side, g.r.side = -1, 1 else g.l.side, g.r.side = 1, -1 end
end
local function lines(g: Pair)
    g.ready = 0
    goes(g, "lines", "guida")
    local px, py, pz = core.player_pos(g.p)
    local x, _, z = middle(g)
    if px == nil or py == nil or pz == nil then return end
    g.a = lane(g, px, py, pz, math.atan2(pz - z, px - x))
    sides(g)
end

function T.add(x: number, y: number, z: number): boolean
    local p = W.nearest(x, y, z)
    local px, py, pz = core.player_pos(p)
    if px == nil then return false end
    local dx, dz = x - px, z - pz
    local d = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
    -- From afar: they are heard first.
    for _, r in { 26, 20, 14 } do
        local ax, az = px + dx / d * r, pz + dz / d * r
        local h = W.floor(ax, py, az)
        if h == nil then continue end
        local a = math.atan2(-dz, -dx)
        local sx, sz = math.sin(a) * WIDE, math.cos(a) * WIDE
        if not (W.clear(ax - sx, h, az + sz) and W.clear(ax + sx, h, az - sz)) then continue end
        local one = W.spawn("trainato", ax - sx, h, az + sz, HP, -1)
        local two = W.spawn("trainato", ax + sx, h, az - sz, HP, 1)
        if one == nil or two == nil then
            if one then W.gone(one) end
            if two then W.gone(two) end
            return false
        end
        made += 1
        local function rider(b: W.Body, side: number): Rider
            return { b = b, side = side, x = ax + sx * side, y = h, z = az - sz * side, vx = 0, vz = 0, a = a, hurt = 0, stuck = 0 }
        end
        local g: Pair = { l = rider(one, -1), r = rider(two, 1), does = "", t = 0, a = a, key = "catena" .. made, p = p, runs = 0, hums = 0, held = 0, low = false,
                          where = {}, hit = {}, tx = px, tz = pz, spin = 0, turned = 0, way = 1, ready = 0, slow = {}, towed = 0 }
        table.insert(all, g)
        lines(g)
        W.sound("trainati_accelera", ax, h, az)
        return true
    end
    return false
end

-- Whatever tall thing stands in the way of the chain: where.
local function post(g: Pair): (number?, number)
    local _, y = middle(g)
    for i = 1, 13 do
        local q = i / 14
        local x, z = g.l.x + (g.r.x - g.l.x) * q, g.l.z + (g.r.z - g.l.z) * q
        if solid(x, y + 1.1, z) and solid(x, y + 2.1, z) then return x, z end
    end
    return nil, 0
end
local function lets_go(g: Pair)
    for p in g.slow do B.pulls(p) end
    g.slow = {}
    C.clear(g.key)
end
-- They have had enough: off the saddle, hands up, tied with it.
local function gives_up(g: Pair)
    lets_go(g)
    g.does, g.t = "tied", 0
    both(g, function(r)
        W.becomes(r.b, "trainato_piedi")
        W.does(r.b, "tied", "arrende")
        A.beaten(r.b.id)
        W.beaten(g.p, r.x, r.y, r.z)
    end)
    local x, y, z = middle(g)
    core.play_sound("wasteland:resa", x, y + 1.5, z)
end
local function wraps(g: Pair, x: number, z: number)
    goes(g, "wraps", "impiglia")
    C.drop(g.key .. "_z")
    g.tx, g.tz = x, z
    local _, y = middle(g)
    W.sound("trainati_groviglio", x, y, z)
end

-- The chain, over whoever it has gone past since the last tick.
local function sweeps(g: Pair, damage: number, again: boolean)
    local l, r = g.l, g.r
    local dx, dz = r.x - l.x, r.z - l.z
    local long = math.max(dx * dx + dz * dz, 0.01)
    for _, q in core.players() do
        local x, y, z = core.player_pos(q)
        if x == nil or y == nil or z == nil then continue end
        local now = (x - l.x) * dz - (z - l.z) * dx
        local was = g.where[q]
        g.where[q] = now
        local k = ((x - l.x) * dx + (z - l.z) * dz) / long
        if was == nil or was * now > 0 or was == now or k < 0.04 or k > 0.96 or g.hit[q] and not again then continue end
        g.hit[q] = true
        local d = B.driving[q]
        local up = y - (l.y + (r.y - l.y) * k)
        both(g, function(e) W.act(e.b, "strappo") end)
        if d == nil and (up > (if g.low then 0.35 else 0.7) or not g.low and core.player_crouching(q)) then
            W.sound("trainati_catena", x, y, z)
            continue
        end
        local vx, vz = (l.vx + r.vx) / 2, (l.vz + r.vz) / 2
        if g.does == "ring" then vx, vz = x - g.tx, z - g.tz end
        local v = math.max(math.sqrt(vx * vx + vz * vz), 0.1)
        if W.reaches(q, damage, vx / v, vz / v, if d then 0 elseif g.low then 5 else 8) then
            C.burst("scoppio", x, y + 0.9, z)
            W.sound("trainati_groviglio", x, y, z)
            if d then
                -- Caught by the bumper: it holds for a moment.
                g.slow[q] = 1.1
                B.pulls(q, 10, 2.5)
            end
        end
    end
end
-- Whose turn it is: whoever is not looking is told by the noise, and by the ground, after a while.
local function may(g: Pair, patience: number): boolean
    local x, _, z = middle(g)
    if W.may(g.p, x, z) then return true end
    if g.t < patience then return false end
    local px, _, pz = core.player_pos(g.p)
    local lx, _, lz = core.player_look(g.p)
    return px ~= nil and pz ~= nil and lx ~= nil and lz ~= nil and W.may(g.p, px + lx * 4, pz + lz * 4)
end
local function warns(g: Pair, held: number)
    W.takes(g.p, held)
    both(g, function(r) W.glint(r.b) end)
    local x, y, z = middle(g)
    W.sound("trainati_accelera", x, y, z)
    W.sound("trainati_catena", x, y, z)
end

-- The chain is so long and no longer: whoever is pulled out goes back towards the other.
local function tied(g: Pair, dt: number)
    local dx, dz = g.r.x - g.l.x, g.r.z - g.l.z
    local d = math.sqrt(dx * dx + dz * dz)
    if d < 10 then return end
    local k = math.min((d - 10) * 12, 60) * dt / d
    g.l.vx += dx * k
    g.l.vz += dz * k
    g.r.vx -= dx * k
    g.r.vz -= dz * k
end

local function on_foot(g: Pair, px: number, py: number, pz: number, dt: number)
    local c, s = math.cos(g.a), math.sin(g.a)
    -- How far along the way each is, 0 at whoever they are after; and how far to a side.
    local function along(r: Rider): number return (r.x - px) * c + (r.z - pz) * s end
    if g.does == "lines" then
        local off = 0.0
        both(g, function(r)
            local tx, tz = px - c * FAR + s * WIDE * r.side, pz - s * FAR - c * WIDE * r.side
            local dx, dz = tx - r.x, tz - r.z
            local d = math.sqrt(dx * dx + dz * dz)
            off = math.max(off, d)
            local v = math.min(d * 2, if d > 14 then 15 else 11)
            local free = drives(r, dx / math.max(d, 0.1) * v, dz / math.max(d, 0.1) * v, 24, dt)
            points(r, dt, if d < 2.5 then g.a else nil, 5)
            if not free then g.held += dt end
        end)
        g.ready = if off < 2.2 then g.ready + dt else 0
        if g.ready > 0.35 and may(g, 3) then
            goes(g, "revs", "impenna")
            g.low = false
            warns(g, 3)
        elseif g.t > 5 then
            -- Not from there, then: some other way.
            g.held += 2
            local was = g.a
            lines(g)
            if math.abs(around(g.a - was)) < 0.3 then g.a = was + (if math.random() < 0.5 then 1 else -1) * (1 + math.random()) sides(g) end
        end
    elseif g.does == "revs" then
        local x, _, z = middle(g)
        g.a = W.turn(g.a, math.atan2(pz - z, px - x), dt * 1.2)
        both(g, function(r)
            drives(r, c * 1.5, s * 1.5, 20, dt)
            points(r, dt, g.a, 8)
        end)
        if g.t > 0.9 then
            goes(g, "runs", "moto")
            g.hit, g.where = {}, {}
            g.runs += 1
        end
    elseif g.does == "runs" then
        local x, _, z = middle(g)
        local far = (x - px) * c + (z - pz) * s
        -- They bend after whoever runs, as much as two tied together can.
        if far < -4 then g.a = W.turn(g.a, math.atan2(pz - z, px - x), dt * 0.9) end
        local stuck = false
        both(g, function(r)
            local side = (r.x - x) * s - (r.z - z) * c
            local fix = math.clamp((WIDE * r.side - side) * 3, -6, 6)
            if not drives(r, c * FAST + s * fix, s * FAST - c * fix, 42, dt) then stuck = true end
            points(r, dt, nil, 8)
        end)
        local wx, wz = post(g)
        if wx then return wraps(g, wx, wz) end
        sweeps(g, 5, false)
        if stuck and g.t > 0.4 or far > 10 or g.t > 2.6 then
            goes(g, "turns", "sbanda")
            both(g, function(r) C.burst("polvere", r.x, r.y, r.z) end)
        end
    elseif g.does == "turns" then
        -- Round on the spot, the back wheel out, each on his own side.
        both(g, function(r)
            drives(r, 0, 0, 17, dt)
            r.a += r.side * dt * 3.3 * math.max(0, 1 - g.t * 0.3)
        end)
        if g.t > 0.95 then
            if g.runs % 3 == 2 then
                local room = true
                for i = 0, 11 do
                    local o = i / 12 * 2 * math.pi
                    if not W.clear(px + math.cos(o) * ROUND, py, pz + math.sin(o) * ROUND) then room = false end
                end
                if room and not L.calm(px, pz) then
                    g.runs += 1
                    goes(g, "gathers", "moto")
                    g.tx, g.tz, g.turned, g.low = px, pz, 0, true
                    g.spin = math.atan2(g.l.z - pz, g.l.x - px)
                    g.way = if math.random() < 0.5 then 1 else -1
                    warns(g, 7)
                    return
                end
                g.runs += 1
            end
            lines(g)
        end
    elseif g.does == "gathers" or g.does == "ring" then
        -- Whoever walks out of it is out of it: it comes after them, slower than they are.
        local dx, dz = px - g.tx, pz - g.tz
        local d = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
        local k = math.min(2 * dt / d, 1)
        g.tx += dx * k
        g.tz += dz * k
        local turning = if g.does == "ring" then SPIN * math.min(1, 0.4 + g.t) else 0
        g.spin += g.way * turning * dt
        g.turned += turning * dt
        local stuck, off = false, 0.0
        for i, r in { g.l, g.r } do
            local o = g.spin + (i - 1) * math.pi
            local ox, oz = g.tx + math.cos(o) * ROUND - r.x, g.tz + math.sin(o) * ROUND - r.z
            off = math.max(off, math.sqrt(ox * ox + oz * oz))
            local vx, vz = -math.sin(o) * ROUND * turning * g.way + ox * 5, math.cos(o) * ROUND * turning * g.way + oz * 5
            local v = math.sqrt(vx * vx + vz * vz)
            if v > 16 then vx, vz = vx / v * 16, vz / v * 16 end
            if not drives(r, vx, vz, 60, dt) then stuck = true end
            points(r, dt, o + g.way * math.pi / 2, 9)
        end
        if g.does == "gathers" then
            if g.t > 1.2 and off < 1.5 then
                goes(g, "ring", "moto")
                g.hit, g.where = {}, {}
            elseif g.t > 3.5 then lines(g) end
        else
            local wx, wz = post(g)
            if wx then return wraps(g, wx, wz) end
            sweeps(g, 2, true)
            if g.turned > 4.5 * math.pi or stuck and g.t > 0.5 or d > 9 then
                goes(g, "cools", "sbanda")
                g.low = false
            end
        end
    elseif g.does == "cools" then
        both(g, function(r) drives(r, 0, 0, 16, dt) end)
        if g.t > 0.7 and g.t - dt <= 0.7 then both(g, function(r) W.act(r.b, "guida") end) end
        if g.t // 0.5 ~= (g.t - dt) // 0.5 then both(g, function(r) C.burst("polvere", r.x, r.y, r.z) end) end
        if g.t > 3 then lines(g) end
    else lines(g) end
end

-- After a buggy, wherever it goes.
local function on_wheels(g: Pair, px: number, py: number, pz: number, d: any, dt: number)
    local lx, _, lz = core.player_look(g.p)
    if lx == nil or lz == nil then return end
    local flat = math.max(math.sqrt(lx * lx + lz * lz), 0.01)
    if g.does == "lines" or string.sub(g.does, 1, 2) ~= "b_" then
        goes(g, "b_comes", "moto")
        g.low, g.ready = false, 0
        C.drop(g.key .. "_z")
        local x, _, z = middle(g)
        g.a = math.atan2(lz, lx)
        g.way = if (x - px) * lx + (z - pz) * lz > 0 then 1 else -1
        sides(g)
        W.sound("trainati_accelera", x, py, z)
    end
    g.a = W.turn(g.a, math.atan2(lz, lx), dt * 1.6)
    local c, s = math.cos(g.a), math.sin(g.a)
    local v = d.v :: number
    -- Ahead of it, or behind it: from there to the other end is one pull of the chain.
    local at = if g.does == "b_pulls" then -g.way * 9 else g.way * 8
    local wide = WIDE + (if g.does == "b_comes" then 1 else 0)
    local off = 0.0
    both(g, function(r)
        local ax, az = r.x - px, r.z - pz
        local ahead, side = ax * c + az * s, ax * s - az * c
        off = math.max(off, math.abs(ahead - at) * 0.6, math.abs(side - wide * r.side))
        local go = if g.does == "b_pulls" then -g.way * 13 else math.clamp((at - ahead) * 2, -10, 12)
        local over = math.clamp((wide * r.side - side) * 3, -9, 9)
        -- Not through it, to get to the other side.
        if math.abs(ahead) < 4 and math.abs(side) < 2.6 and g.does == "b_comes" then over = (if side < 0 then -1 else 1) * 9 end
        local vx, vz = c * (v + go) + s * over, s * (v + go) - c * over
        local most = math.sqrt(vx * vx + vz * vz)
        if most > 33 then vx, vz = vx / most * 33, vz / most * 33 end
        drives(r, vx, vz, 48, dt)
        points(r, dt, if v < 3 then g.a else nil, 7)
        -- Rammed: the heavier wins.
        r.hurt -= dt
        if ax * ax + az * az < 2.3 * 2.3 and r.hurt <= 0 then
            r.hurt = 2.5
            r.b.hp -= 12
            local n = math.max(math.sqrt(ax * ax + az * az), 0.1)
            r.vx += ax / n * 15
            r.vz += az / n * 15
            W.act(r.b, "sbanda")
            C.burst("scoppio", r.x, r.y + 0.8, r.z)
            W.sound("lamiera_urto", r.x, r.y, r.z)
            if g.does ~= "b_comes" then
                goes(g, "b_comes", "moto")
                W.act(r.b, "sbanda")
                g.ready = -0.8
            end
        end
    end)
    if g.does == "b_comes" then
        g.ready = if off < 2.4 then g.ready + dt else math.min(g.ready, 0)
        if g.ready > 0.5 and may(g, 0) then
            goes(g, "b_revs", "impenna")
            warns(g, 2)
        end
    elseif g.does == "b_revs" then
        if g.t > 0.9 then
            goes(g, "b_pulls", "moto")
            g.hit, g.where = {}, {}
        end
    elseif g.does == "b_pulls" then
        local wx, wz = post(g)
        if wx then return wraps(g, wx, wz) end
        sweeps(g, 4, false)
        local x, _, z = middle(g)
        if ((x - px) * c + (z - pz) * s) * -g.way > 8 or g.t > 2.2 then
            goes(g, "b_comes", "moto")
            g.way, g.ready = -g.way, -0.6
        end
    end
end

-- Shut in somewhere while whoever they are after goes on: they come at them again from over a dune.
local function again(g: Pair, px: number, py: number, pz: number)
    local from = math.random() * 2 * math.pi
    for i = 0, 11 do
        local o = from + i * 0.52
        local x, z = px + math.cos(o) * 25, pz + math.sin(o) * 25
        local h = W.floor(x, py, z)
        local sx, sz = math.sin(o) * WIDE, math.cos(o) * WIDE
        if h == nil or not W.clear(x + sx, h, z - sz) or not W.clear(x - sx, h, z + sz) then continue end
        g.l.x, g.l.y, g.l.z, g.r.x, g.r.y, g.r.z = x + sx, h, z - sz, x - sx, h, z + sz
        both(g, function(r) r.vx, r.vz, r.stuck, r.a = 0, 0, 0, o + math.pi end)
        W.sound("trainati_accelera", x, h, z)
        lines(g)
        return
    end
end

local function step(g: Pair, dt: number): boolean
    g.t += dt
    if W.bodies[g.l.b.id] == nil or W.bodies[g.r.b.id] == nil or core.mob_pos(g.l.b.id) == nil or core.mob_pos(g.r.b.id) == nil then
        lets_go(g)
        both(g, function(r) if W.bodies[r.b.id] then W.gone(r.b) end end)
        return false
    end
    local mx, my, mz = middle(g)
    local p, far = W.nearest(mx, my, mz)
    if p == 0 or far > 120 or g.does == "tied" and g.t > 14 or g.held > 12 then
        lets_go(g)
        both(g, function(r) W.gone(r.b) end)
        return false
    end
    g.p = p
    for q, left in g.slow do
        g.slow[q] = left - dt
        if left <= dt then
            g.slow[q] = nil
            B.pulls(q)
        end
    end
    local px, py, pz = core.player_pos(p)
    if px == nil or py == nil or pz == nil then return true end
    local least = math.huge
    both(g, function(r)
        local b = r.b
        b.hp -= W.blows(b)
        least = math.min(least, b.hp)
        if not b.broken and b.hp < HP / 2 and g.does ~= "tied" then
            b.broken = true
            W.becomes(b, "trainato_rotto")
        end
    end)
    if g.does == "tied" then return true end
    if g.does == "towed" then
        if least <= 0 then
            C.clear(g.key)
            both(g, function(r)
                A.beaten(r.b.id)
                W.beaten(g.p, r.x, r.y, r.z)
                W.falls(r.b)
            end)
            return false
        end
        local one = if g.l.b.id == g.towed then g.l else g.r
        local two = if one == g.l then g.r else g.l
        local x, y, z = core.mob_pos(one.b.id)
        if x == nil or y == nil or z == nil then return true end
        one.x, one.y, one.z, one.vx, one.vz = x, y, z, 0, 0
        local dx, dz = two.x - x, two.z - z
        local d = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
        local over = math.max(0, d - 3.2)
        two.x -= dx / d * over
        two.z -= dz / d * over
        two.y = W.settle(two.x, two.y, two.z, dt)
        two.vx, two.vz = 0, 0
        core.mob_place(two.b.id, two.x, two.y, two.z)
        core.mob_face(two.b.id, x, z)
        C.line(g.key .. "_c", "wasteland:catena", C.on(g.l.b.id, 0.45), C.on(g.r.b.id, 0.45), 0.3, 0.05)
        return true
    end
    if least <= HP / 4 and g.does ~= "wraps" then
        gives_up(g)
        return true
    end
    g.held = math.max(0, g.held - dt * 0.3)
    if far > 13 and math.max(g.l.stuck, g.r.stuck) > 1.6 then again(g, px, py, pz) end
    g.hums -= dt
    if g.hums <= 0 then
        g.hums = 0.9
        W.sound("trainati_motore", mx, my, mz)
    end
    local d = B.driving[p]
    if g.does ~= "wraps" then tied(g, dt) end
    if g.does == "wraps" then
        -- Round and round it, always shorter, until they meet.
        for i, r in { g.l, g.r } do
            local dx, dz = r.x - g.tx, r.z - g.tz
            local o = math.atan2(dz, dx) + dt * math.max(0, 10 - g.t * 9)
            local far_ = math.max(0.8, math.sqrt(dx * dx + dz * dz) - dt * 9)
            r.x, r.z = g.tx + math.cos(o) * far_, g.tz + math.sin(o) * far_
            if W.clear(r.x, r.y, r.z) then r.y = W.settle(r.x, r.y, r.z, dt) end
            r.a = o + math.pi / 2
        end
        if g.t > 0.4 and g.t - dt <= 0.4 then C.burst("scoppio", g.tx, my + 1, g.tz) end
        if g.t > 1.7 then
            gives_up(g)
            return true
        end
    elseif d and (d.v > 5 or string.sub(g.does, 1, 2) == "b_" and d.v > 1.5) then on_wheels(g, px, py, pz, d, dt)
    else
        if string.sub(g.does, 1, 2) == "b_" then lines(g) end
        on_foot(g, px, py, pz, dt)
    end
    both(g, function(r)
        core.mob_place(r.b.id, r.x, r.y, r.z)
        core.mob_face(r.b.id, r.x + math.cos(r.a) * 30, r.z + math.sin(r.a) * 30)
    end)
    -- What is about to be swept, on the ground.
    local zone = g.key .. "_z"
    if g.does == "revs" or g.does == "runs" then
        mx, my, mz = middle(g)
        local long = math.clamp((px - mx) * math.cos(g.a) + (pz - mz) * math.sin(g.a) + 7, 0, 28)
        C.lane(zone, g.l.b.id, g.r.b.id, g.a, long, WIDE)
    elseif g.does == "b_revs" or g.does == "b_pulls" then
        C.lane(zone, g.l.b.id, g.r.b.id, if g.way > 0 then g.a + math.pi else g.a, if g.does == "b_revs" then 13 else 6, WIDE)
    elseif g.does == "gathers" or g.does == "ring" then C.ring(zone, g.tx, my, g.tz, ROUND, g.does == "ring")
    else C.drop(zone) end
    local taut = g.does == "runs" or g.does == "revs" or g.does == "ring" or g.does == "b_pulls" or g.does == "b_revs"
    local up = if g.low then 0.45 else 1.1
    C.line(g.key .. "_c", "wasteland:catena", C.on(g.l.b.id, up), C.on(g.r.b.id, up), 0.3, if taut then 0.03 else 0.3)
    return true
end
table.insert(W.steps, function(dt: number) for i = #all, 1, -1 do if not step(all[i], dt) then table.remove(all, i) end end end)

-- For the booth, whose legs are as good as a post: where a chain is running, and to have it caught.
function T.catches(x: number, z: number, r: number): boolean
    for _, g in all do
        local mx, _, mz = middle(g)
        if (g.does == "runs" or g.does == "ring") and (mx - x) ^ 2 + (mz - z) ^ 2 < (r + 1) ^ 2 then
            wraps(g, x, z)
            return true
        end
    end
    return false
end
-- One of them on a harpoon's rope: his saddle goes over, and the chain brings the other along.
table.insert(W.prey, function(offer)
    for _, g in all do
        if g.does == "tied" or g.does == "wraps" or g.does == "towed" then continue end
        both(g, function(r)
            offer(r.b.id, 1.1, function()
                lets_go(g)
                goes(g, "towed", "down")
                g.towed = r.b.id
                g.low = false
                W.sound("trainati_groviglio", r.x, r.y, r.z)
                local c = W.caught(r.b, HP, "down", function() lines(g) end)
                c.hurts = function(n: number) both(g, function(o) o.b.hp -= n end) end
                return c
            end)
        end)
    end
end)
return T
