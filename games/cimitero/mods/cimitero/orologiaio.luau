--!strict
-- L'Orologiaio: he minds the clock in the square, and since it stopped he has
-- minded whoever makes it want to go. What he fights with is time:
--
--   a pin through the minute   he sets his lance in the ground, and where a
--                              player was a round of slow air stays: in it legs
--                              are lead
--   the spring                 he winds himself, four teeth, with a dial round
--                              him that says how far; at twelve he goes off, all
--                              the length of the lance
--   once more                  struck too much in too short a time, he is again
--                              where he was three seconds ago, and half as hurt
--
-- And what beats him: struck as the hand comes on twelve, it is his own minute
-- that stops. For three seconds nobody moves but whoever did it, and all the
-- blows they give come to those who took them together, at the end.
local K = require("./compagnia")
local C = require("./cose")
local T = K.new()
type Body = K.Body

local HP = 60
local WINDS, LATE = 1.2, 0.42    -- how long the spring takes, and how much of its end is the moment
local STOPS = 3.4                -- seconds nobody else has
local ROUND, HEAVY = 3.3, 0.42   -- of the slow air: how wide, and what is left of a pace in it
K.kind("orologiaio", HP, 2.6, "cimitero:orologiaio")
K.kind("orologiaio_rotto", HP, 2.6, "cimitero:orologiaio")

type Was = { t: number, x: number, y: number, z: number, hp: number }
type Bubble = { x: number, y: number, z: number, t: number }
type Keeper = { b: Body, was: { Was }, rests: number, pins: number, again: number, fx: number, fz: number, hit: boolean, from: { number }, p: number, moves: number, tick: number, told: boolean }
local all: { Keeper } = {}
local bubbles: { Bubble } = {}

T.add = function(x: number, y: number, z: number): boolean
    local h = K.floor(x, y, z)
    if h == nil then return false end
    local b = K.spawn(T, nil, "orologiaio", x, h, z, 1)
    if b == nil then return false end
    b.weight = 0.8
    local s: Keeper = { b = b, was = {}, rests = 2, pins = 1, again = 2, fx = 0, fz = 1, hit = false, from = { x, h, z }, p = 0, moves = 0, tick = 0, told = false }
    b.g, b.home = s, "walks"
    K.does(b, "walks", "ticchetta")
    table.insert(all, s)
    K.sound("orologiaio_say", x, h, z)
    C.burst("quadrante", x, h, z)
    return true
end

-- ------------------------------------------------------------ the minute stopped
type Held = { x: number, y: number, z: number, hp: number, clip: string }
local held: { [number]: Held } = {}
local stopped, by = 0.0, 0
local function stops(p: number, x: number, y: number, z: number)
    stopped, by = STOPS, p
    K.pace = 0
    table.clear(held)
    for _, t in K.all do
        for id, b in t.bodies do
            local ax, ay, az = core.mob_pos(id)
            local hp = core.mob_life(id)
            if ax and ay and az and hp then
                held[id] = { x = ax, y = ay, z = az, hp = hp, clip = b.clip }
                core.mob_place(id, ax, ay, az)
                if t == T then core.mob_act(id, "scarico", b.held) elseif string.find(core.mob_kind(id), "ombra") or string.find(core.mob_kind(id), "vetrata") then core.mob_act(id, "gelo", b.held) end
            end
        end
    end
    core.net.send(0, string.format("borgo\tfermo\t%.2f\t%.2f\t%.2f\t%.2f", x, y, z, STOPS))
    K.sound("tempo_fermo", x, y, z)
    K.stile.gain(p, 25)
end
local function goes_on()
    K.pace = 1
    core.net.send(0, "borgo\triparte")
    for id, h in held do
        local t, b = K.whose(id)
        local hp = core.mob_life(id)
        if t == nil or b == nil or hp == nil then continue end
        core.mob_act(id, h.clip, b.held)
        local took = h.hp - hp
        if took > 0 and b.does ~= "" then
            -- All of it, now.
            b.after = nil
            local px, _, pz = core.player_pos(by)
            local dx, dz = h.x - (px or h.x), h.z - (pz or h.z - 1)
            local l = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
            K.does(b, "fly", "airborne")
            core.mob_velocity(id, dx / l * 6, math.min(5 + took * 0.12, 9), dz / l * 6)
            C.burst("scoppio", h.x, h.y + 1, h.z)
            K.sound("spada_forte", h.x, h.y, h.z)
        end
    end
    local x, y, z = core.player_pos(by)
    if x and y and z then K.sound("tempo_riparte", x, y, z) end
    table.clear(held)
end

T.hit = function(b: Body, m: any, fx: number, fz: number, p: number): (number, boolean)
    local s = b.g :: Keeper
    if K.pace == 0 then
        b.after = function() end
        return m.damage, false
    end
    if b.does == "rewinds" then return 0, true end
    if b.does == "winds" then
        local x, y, z = core.mob_pos(b.id)
        if b.t > WINDS - LATE and x and y and z then
            b.after = function()
                K.does(b, "spent", "scarico")
                s.rests = 3
                stops(p, x, y, z)
            end
            return m.damage + 4, false
        end
        -- Too soon: it goes on winding.
        b.after = function() end
        K.teaches(p, "orologiaio", "Troppo presto. Colpisci l'Orologiaio quando la lancetta arriva sulle dodici, e il tempo si ferma per lui.")
        return m.damage, false
    end
    return K.sends(b, m, fx, fz)
end
T.shut = function(b: Body): boolean return b.does == "rewinds" end
T.busy = function(busy: { [number]: number }) for _, s in all do if s.b.does == "winds" or s.b.does == "goes" or s.b.does == "pins" then busy[s.p] = (busy[s.p] or 0) + 1 end end end
T.taunted = function() for _, s in all do s.rests = 0 end end

local function step(s: Keeper, dt: number): boolean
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
    K.wounds(b, "orologiaio_rotto", HP / 2)
    if hp <= 1 and b.does ~= "fly" then
        C.burst("quadrante", x, y, z, 1)
        K.sound("orologiaio_death", x, y, z)
        K.falls(T, b, 0, 0)
        K.stile.pay(p, 14)
        K.stile.gain(p, 16)
        return false
    end
    -- Where he was, and how he was: three seconds of it.
    s.tick -= dt
    if s.tick <= 0 and b.does ~= "rewinds" then
        s.tick = 0.25
        if math.abs((K.floor(x, y, z) or y) - y) < 0.3 then table.insert(s.was, { t = K.clock, x = x, y = y, z = z, hp = hp }) end
        while #s.was > 0 and K.clock - s.was[1].t > 3.2 do table.remove(s.was, 1) end
    end
    local first = s.was[1]
    if s.again > 0 and first and K.clock - first.t > 1.2 and first.hp - hp >= 20 and b.does ~= "fly" and b.does ~= "rewinds" and b.does ~= "spent" then
        s.again -= 1
        K.does(b, "rewinds", "riavvolge")
        s.from = { x, y, z }
        core.net.send(0, string.format("borgo\triavvolge\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f", x, y, z, first.x, first.y, first.z))
        K.sound("orologiaio_riavvolge", x, y, z)
        core.mob_health(b.id, math.ceil(hp + (first.hp - hp) * 0.5))
        return true
    end
    if b.does == "rewinds" then
        if b.t > 0.35 and first then core.mob_place(b.id, first.x, first.y, first.z) end
        if b.t > 0.9 then
            table.clear(s.was)
            K.does(b, "walks", "ticchetta")
            s.rests = 0.6
        end
        return true
    end
    if K.reels(b, dt) then return true end
    local dx, dz = px - x, pz - z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    if b.does == "spent" then
        if b.t > 1.2 then K.does(b, "walks", "ticchetta") end
    elseif b.does == "pins" then
        core.mob_face(b.id, px, pz)
        if b.t > 1.05 and b.t - dt <= 1.05 then
            local h = K.floor(px, py, pz)
            if h then
                table.insert(bubbles, { x = px, y = h, z = pz, t = 0 })
                core.net.send(0, string.format("borgo\tbolla\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f", px, h, pz, ROUND, 7))
                K.sound("orologiaio_bolla", px, h, pz)
            end
        end
        if b.t > 1.6 then
            K.does(b, "walks", "ticchetta")
            s.rests = 0.5
        end
    elseif b.does == "winds" then
        if b.t < WINDS - 0.15 then
            s.fx, s.fz = dx / flat, dz / flat
            core.mob_face(b.id, px, pz)
        end
        if b.t > WINDS then
            K.does(b, "goes", "affondo")
            s.hit = false
            s.from = { x, y, z }
            K.sound("orologiaio_affondo", x, y, z)
            core.net.send(0, string.format("borgo\taffondo\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f", x, y + 1.1, z, x + s.fx * 7.5, z + s.fz * 7.5))
        end
    elseif b.does == "goes" then
        if b.t < 0.2 then
            local k = math.min(1, b.t / 0.16) * 5
            local ax, az = s.from[1] + s.fx * k, s.from[3] + s.fz * k
            local h = K.floor(ax, y, az)
            if h and math.abs(h - y) < 1.1 then core.mob_place(b.id, ax, h, az) end
        end
        if not s.hit and b.t < 0.3 then
            for _, q in core.players() do
                local ax, ay, az = core.player_pos(q)
                if ax == nil or ay == nil or az == nil then continue end
                local ox, oz = ax - s.from[1], az - s.from[3]
                local along, off = ox * s.fx + oz * s.fz, math.abs(ox * s.fz - oz * s.fx)
                if along > -0.3 and along < 7.5 and off < 0.85 and math.abs(ay - s.from[2]) < 1.5 then s.hit = K.duello.reaches(q, 6, s.fx, s.fz) or s.hit end
            end
        end
        if b.t > 0.95 then
            K.does(b, "walks", "ticchetta")
            s.rests = 1.8 + math.random()
        end
    else
        s.rests -= dt
        if s.rests <= 0 and flat < 8 and math.abs(py - y) < 2.5 and K.F.may(p, -dx, -dz, flat) then
            K.F.takes(p)
            core.mob_place(b.id, x, y, z)
            core.mob_face(b.id, px, pz)
            if s.pins <= 0 then
                s.pins = 2
                K.does(b, "pins", "segna")
                K.glint(b)
            else
                s.pins -= 1
                K.does(b, "winds", "carica")
                core.net.send(0, string.format("borgo\tcarica\t%d\t%.2f\t%.2f", b.id, WINDS, LATE))
                K.sound("orologiaio_carica", x, y, z)
            end
            return true
        end
        s.moves -= dt
        if s.moves <= 0 then
            s.moves = 0.6
            if flat > 4.4 then
                K.act(b, "passo")
                core.mob_goto(b.id, px // 1, (py + 0.01) // 1, pz // 1)
            else
                K.act(b, "ticchetta")
                core.mob_place(b.id, x, y, z)
                core.mob_face(b.id, px, pz)
            end
        end
    end
    return true
end

local slow: { [number]: boolean } = {}
T.step = function(dt: number)
    for i = #all, 1, -1 do if not step(all[i], dt) then table.remove(all, i) end end
    for i = #bubbles, 1, -1 do
        bubbles[i].t += dt
        if bubbles[i].t > 7 then table.remove(bubbles, i) end
    end
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        local inside = false
        if x and y and z and K.pace > 0 then
            for _, o in bubbles do if (x - o.x) ^ 2 + (y - o.y) ^ 2 + (z - o.z) ^ 2 < ROUND * ROUND then inside = true end end
        end
        if inside ~= (slow[p] or false) then
            slow[p] = inside
            core.player_factors(p, if inside then HEAVY else 1, 1, 1, 1, "orologio")
        end
    end
end
-- What does not stop when all the rest does.
core.event.on("core:tick", function(ev)
    if stopped <= 0 then return end
    stopped -= ev.dt
    for id, h in held do if core.mob_life(id) then core.mob_place(id, h.x, h.y, h.z) end end
    if stopped <= 0 then goes_on() end
end)
return T
