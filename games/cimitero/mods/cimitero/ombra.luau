--!strict
-- L'Ombra: what a player does in the village that stands still, done again a
-- moment later by something that was on the ground behind them. Every blow
-- they give is given back from where they gave it and the way they gave it: an
-- outline of ink stands there first, winding up, and then the shadow is in it.
--
-- It is nothing at all while it waits: a blade goes through it like water. It
-- is there only while it repeats, and a moment after. So: strike, be somewhere
-- else, and take it from behind. And whoever stands where the blow comes down
-- takes it, whichever side they are on: another of the dead, or another
-- shadow, twice as hard as a player would.
--
-- With nobody to copy, it begins by itself, and says so as all of them do.
local K = require("./compagnia")
local C = require("./cose")
local T = K.new()
type Body = K.Body

local HP = 34
local AFTER = 1.0                -- seconds from a blow to its echo
local SOLID = 0.85               -- how long it is there once the echo is over
K.kind("ombra", HP, 4.2, "cimitero:ombra")

type Echo = { at: number, m: any, x: number, y: number, z: number, fx: number, fz: number, mine: boolean, shown: boolean }
type Shade = { b: Body, queue: { Echo }, now: Echo?, done: number, solid: number, idle: number, side: number, walks: number, hit: boolean, p: number, wasted: number }
local all: { Shade } = {}

T.add = function(x: number, y: number, z: number): boolean
    local h = K.floor(x, y, z)
    if h == nil then return false end
    local b = K.spawn(T, nil, "ombra", x, h, z, 1)
    if b == nil then return false end
    local s: Shade = { b = b, queue = {}, now = nil, done = 0, solid = 0, idle = -1.5, side = if math.random() < 0.5 then -1 else 1, walks = 0, hit = false, p = 0, wasted = 0 }
    b.g, b.home = s, "lurks"
    K.does(b, "comes", "sorge")
    table.insert(all, s)
    K.sound("ombra_sorge", x, h, z)
    C.burst("inchiostro", x, h, z, 1)
    return true
end

local DOWN = { fly = true, down = true, rise = true, stagger = true }
local function there(s: Shade): boolean return DOWN[s.b.does] or s.b.does == "echo" or K.clock < s.solid end

T.hit = function(b: Body, m: any, fx: number, fz: number, p: number): (number, boolean)
    local s = b.g :: Shade
    if not there(s) and not b.echoed then
        local x, y, z = core.mob_pos(b.id)
        if x and y and z then
            C.burst("inchiostro", x, y + 0.9, z, 0)
            K.sound("ombra_vuota", x, y, z)
        end
        s.wasted += 1
        if s.wasted == 2 then K.teaches(p, "ombra", "L'Ombra c'è solo mentre ti ripete. Colpisci, spostati, e prendila alle spalle.") end
        return -1, false
    end
    table.clear(s.queue)
    s.now, s.solid, s.idle = nil, K.clock + SOLID, 0
    return K.sends(b, m, fx, fz)
end
T.shut = function(b: Body): boolean return not there(b.g :: Shade) end
T.stepped = function(b: Body) if there(b.g :: Shade) and b.does ~= "fly" then K.does(b, "stagger", "stagger"); b.out = 0.7 end end
T.busy = function(busy: { [number]: number }) for _, s in all do if s.now and s.now.mine then busy[s.p] = (busy[s.p] or 0) + 1 end end end
T.taunted = function() for _, s in all do s.idle = 9 end end

-- One blow, one of them: whoever has least to do.
local function begun(p: number, m: any, x: number, y: number, z: number, fx: number, fz: number)
    if K.pace == 0 then return end
    local best: Shade? = nil
    for _, s in all do
        if s.p ~= p or DOWN[s.b.does] or s.b.does == "comes" or #s.queue >= 3 then continue end
        if best == nil or #s.queue < #best.queue then best = s end
    end
    if best == nil then return end
    local h = K.floor(x, y, z)
    if h == nil then return end
    best.idle = 0
    local last = best.queue[#best.queue]
    local at = math.max(K.clock + AFTER, if last then last.at + math.min(last.m.free, 0.6) else 0)
    local go = math.min(m.step * 0.09, 0.9)
    table.insert(best.queue, { at = at, m = m, x = x + fx * go, y = h, z = z + fz * go, fx = fx, fz = fz, mine = false, shown = false })
end

local function shows(e: Echo)
    e.shown = true
    core.net.send(0, string.format("borgo\tombra\t%.2f\t%.2f\t%.2f\t%.3f\t%s\t%.2f\t%.2f", e.x, e.y, e.z, math.atan2(-e.fx, -e.fz), e.m.clip, math.max(e.at - K.clock, 0.1), e.m.reach))
    K.sound("ombra_eco", e.x, e.y, e.z)
end

-- What it does lands on whoever is there.
local function cuts(s: Shade, e: Echo)
    local m = e.m
    for _, q in core.players() do
        local x, y, z = core.player_pos(q)
        if x == nil or y == nil or z == nil then continue end
        local dx, dz = x - e.x, z - e.z
        local far = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
        if far < math.min(m.reach, 3.4) and math.abs(y - e.y) < 1.7 and (far < 0.6 or (dx * e.fx + dz * e.fz) / far > math.max(m.wide, -0.2)) then
            K.duello.reaches(q, math.clamp(m.damage, 3, 6), e.fx, e.fz)
        end
    end
    for _, t in K.all do
        for id in table.clone(t.bodies) do
            if id == s.b.id then continue end
            local x, y, z = core.mob_pos(id)
            if x == nil or y == nil or z == nil then continue end
            local dx, dz = x - e.x, z - e.z
            local far = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
            if far < m.reach + 0.3 and math.abs(y - e.y) < 2.6 and (far < 0.8 or (dx * e.fx + dz * e.fz) / far > m.wide) and K.crosses(id, m, 2, e.fx, e.fz, s.p) then
                K.stile.gain(s.p, 10)
                C.burst("inchiostro", x, y + 1, z, 2)
            end
        end
    end
end

local function step(s: Shade, dt: number): boolean
    local b = s.b
    b.t += dt
    local x, y, z = core.mob_pos(b.id)
    local hp = core.mob_life(b.id)
    if x == nil or y == nil or z == nil or hp == nil then
        T.bodies[b.id] = nil
        return false
    end
    local p, far = K.nearest(x, y, z)
    if p == 0 or far > 60 then
        K.gone(T, b)
        return false
    end
    s.p = p
    local px, py, pz = core.player_pos(p)
    if px == nil or py == nil or pz == nil or dt == 0 then return true end
    if hp <= 1 and b.does ~= "fly" then
        C.burst("inchiostro", x, y + 0.6, z, 3)
        K.sound("ombra_death", x, y, z)
        K.falls(T, b, 0, 0)
        K.stile.pay(p, 6)
        K.stile.gain(p, 12)
        return false
    end
    if K.reels(b, dt) then return true end
    if b.does == "comes" then
        if b.t > 1 then K.does(b, "lurks", "specchio") end
        return true
    end
    local dx, dz = px - x, pz - z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    local e = s.now
    if b.does == "echo" and e then
        local m = e.m
        local hits = if #m.hits > 0 then m.hits else { 0.35 }
        while s.done < #hits and b.t >= hits[s.done + 1] do
            s.done += 1
            cuts(s, e)
        end
        if b.t >= math.min(m.long, 1) then
            s.now, s.solid, s.idle = nil, K.clock + SOLID, 0
            K.does(b, "lurks", "specchio")
        end
        return true
    end
    -- The next one due: its outline first.
    local n = s.queue[1]
    if n then
        if not n.shown and n.at - K.clock < 0.95 then shows(n) end
        if K.clock >= n.at then
            table.remove(s.queue, 1)
            s.now, s.done = n, 0
            C.burst("inchiostro", x, y + 0.5, z, 0)
            core.mob_place(b.id, n.x, n.y, n.z)
            core.mob_face(b.id, n.x + n.fx * 9, n.z + n.fz * 9)
            b.clip = ""
            K.does(b, "echo", n.m.clip)
            K.sound("ombra_colpo", n.x, n.y, n.z)
            return true
        end
    else
        s.idle += dt
        if s.idle > 4 and flat < 9 and math.abs(py - y) < 2 and K.F.may(p, -dx, -dz, flat) then
            -- Nothing to copy: one of its own, from where it will be.
            K.F.takes(p)
            s.idle = 0
            local MINE = { clip = "duel_moon", long = 0.76, free = 0.6, hits = { 0.32 }, damage = 4, reach = 3.0, wide = -0.2, step = 0, stop = 0.7, does = "push", name = "ombra" }
            local ax, az = px - dx / flat * 1.7, pz - dz / flat * 1.7
            local h = K.floor(ax, py, az)
            if h then
                K.glint(b)
                table.insert(s.queue, { at = K.clock + 0.9, m = MINE, x = ax, y = h, z = az, fx = dx / flat, fz = dz / flat, mine = true, shown = false })
            end
        end
    end
    -- About them, always opposite: as their own would be.
    s.walks -= dt
    if s.walks <= 0 then
        s.walks = 0.5
        if math.random() < 0.15 then s.side = -s.side end
        local a = math.atan2(-dz, -dx) + s.side * 0.5
        local gx, gz = px + math.cos(a) * 4.4, pz + math.sin(a) * 4.4
        local h = K.floor(gx, py, gz)
        if h and math.abs(h - y) < 2 and flat < 30 then
            K.act(b, "passo")
            core.mob_goto(b.id, gx // 1, h // 1, gz // 1)
        else
            s.side = -s.side
            K.act(b, "specchio")
            core.mob_face(b.id, px, pz)
            if flat > 14 then
                local at = K.floor(px - dx / flat * 4, py, pz - dz / flat * 4)
                if at then core.mob_place(b.id, px - dx / flat * 4, at, pz - dz / flat * 4) end
            end
        end
    end
    return true
end

local clocked = 0.0
T.step = function(dt: number)
    clocked += dt
    for i = #all, 1, -1 do if not step(all[i], dt) then table.remove(all, i) end end
    -- Which of them are there and which are not, for the players' machines.
    if clocked > 0.12 and #all > 0 then
        clocked = 0
        local list = {}
        for _, s in all do table.insert(list, `{s.b.id}:{if there(s) then 1 else 0}`) end
        core.net.send(0, "borgo\tombre\t" .. table.concat(list, ","))
    end
end
T.starts = function() K.duello.begun = begun end
return T
