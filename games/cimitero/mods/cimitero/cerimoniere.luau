--!strict
-- Il Cerimoniere di cera: a cleric three metres tall, a lit wick for a face.
--
-- Lit, he is soft: a blade goes in, does little and sticks. The lights one
-- throws put out his flame, and he sets where he stands: then he can be
-- broken. In a while a hand goes up round the wick, and he is lit again --
-- unless more lights reach it first.
--
-- He has no health to show: what is broken off him is height.
local K = require("./compagnia")
local C = require("./cose")
local T = K.new()
type Body = K.Body

local HP = 96
local PUTS_OUT = 5              -- lights
-- What is left of him: the file, what he has at most, how high the wick is, how far he reaches.
local SIZES = {
    { name = "cerimoniere", hp = 96, up = 2.55, reach = 6.6, long = 0.95 },
    { name = "cerimoniere_2", hp = 62, up = 2.0, reach = 5.4, long = 0.8 },
    { name = "cerimoniere_3", hp = 30, up = 1.42, reach = 4.2, long = 0.62 },
}
for i, s in SIZES do
    K.kind(s.name, HP, 1.1 + i * 0.5, "cimitero:cerimoniere")
    K.kind(s.name .. "_duro", HP, 1.1 + i * 0.5, "cimitero:cerimoniere")
end
K.model("cera")
K.model("goccia")

type Wax = { b: Body, size: number, hard: boolean, lights: number, key: string, rests: number, p: number, hit: boolean, a: number, sweep: number, lit: boolean, white: boolean }
type Pool = { x: number, y: number, z: number, t: number, key: string }
local all: { Wax } = {}
local pools: { Pool } = {}
local slowed: { [number]: boolean } = {}
local made = 0

T.add = function(x: number, y: number, z: number): boolean
    local h = K.floor(x, y, z)
    if h == nil then return false end
    local b = K.spawn(T, nil, "cerimoniere", x, h, z, 1)
    if b == nil then return false end
    made += 1
    local w: Wax = { b = b, size = 1, hard = false, lights = 0, key = "cero" .. made, rests = 2, p = 0, hit = false, a = 0, sweep = 0, lit = false, white = false }
    b.g, b.weight, b.home = w, 0.4, "comes"
    K.does(b, "lights", "riaccende")
    table.insert(all, w)
    K.tell("terra", x, h, z)
    K.sound("cerimoniere_accende", x, h, z)
    return true
end

local function flame(w: Wax)
    local s = SIZES[w.size]
    if w.hard then C.drop(w.key) else
        local left = 1 - w.lights / PUTS_OUT
        local where = C.on(w.b.id, s.up + 0.18)
        if w.white then C.light(w.key, where, 0.62 * s.long, 225, 240, 255) else C.light(w.key, where, (0.18 + 0.3 * left) * s.long, 255, 170, 70) end
    end
end

local function sets(w: Wax)
    local x, y, z = core.mob_pos(w.b.id)
    if x == nil or y == nil or z == nil then return end
    w.hard, w.lights, w.white = true, 0, false
    core.mob_place(w.b.id, x, y, z)
    K.does(w.b, "sets", "indurisce")
    K.becomes(w.b, SIZES[w.size].name .. "_duro")
    K.sound("cerimoniere_indurisce", x, y, z)
    K.tell("anello", x, y, z)
end

T.hit = function(b: Body, m: any, _: number, _: number, p: number): (number, boolean)
    local w = b.g :: Wax
    if w.hard then
        b.after = function() if b.does == "hard" then K.does(b, "cracks", "crepa") end end
        return m.damage, false
    end
    b.after = function() end
    -- In it goes, and it has to be pulled out again.
    if not m.up then K.duello.sticks(p, 0.55) end
    local x, y, z = core.mob_pos(b.id)
    if x and y and z then K.sound("cerimoniere_molle", x, y, z) end
    return 1, false
end
-- A light thrown at him is one less for the wick.
T.shut = function(b: Body): boolean
    local w = b.g :: Wax
    if w.hard then
        if b.does == "lights" then K.does(b, "hard", "duro"); b.t = 3 end
        return b.does ~= "hard" and b.does ~= "cracks"
    end
    if not w.lit then return true end          -- he has only just come
    w.lights += 1
    if w.lights >= PUTS_OUT then sets(w) end
    return true
end
T.stepped = function() end
T.busy = function(busy: { [number]: number })
    for _, w in all do if w.b.does == "arm" or w.b.does == "throws" or w.b.does == "swells" or w.b.does == "sprays" then busy[w.p] = (busy[w.p] or 0) + 1 end end
end
T.taunted = function() for _, w in all do w.rests = 0 end end

local function pool(x: number, y: number, z: number)
    local h = K.floor(x, y, z)
    if h == nil then return end
    for _, o in pools do if (o.x - x) ^ 2 + (o.z - z) ^ 2 < 0.8 then o.t = 0; return end end
    made += 1
    table.insert(pools, { x = x, y = h, z = z, t = 0, key = "cera" .. made })
end

local function step(w: Wax, dt: number): boolean
    local b, s = w.b, SIZES[w.size]
    b.t += dt
    local x, y, z = core.mob_pos(b.id)
    local hp = core.mob_life(b.id)
    if x == nil or y == nil or z == nil or hp == nil then
        T.bodies[b.id] = nil
        C.drop(w.key)
        return false
    end
    local p, far = K.nearest(x, y, z)
    if p == 0 or far > 64 then
        K.gone(T, b)
        C.drop(w.key)
        return false
    end
    w.p = p
    local px, py, pz = core.player_pos(p)
    if px == nil or py == nil or pz == nil then return true end
    local dx, dz = px - x, pz - z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    dx, dz = dx / flat, dz / flat
    if hp <= 1 then
        C.drop(w.key)
        K.sound("cerimoniere_cade", x, y, z)
        K.falls(T, b, dx, dz)
        for i = 0, 2 do pool(x + math.cos(i * 2.1) * 0.8, y, z + math.sin(i * 2.1) * 0.8) end
        K.stile.pay(p, 14)
        K.stile.gain(p, 20)
        return false
    end
    -- A length of him gone.
    local next_ = SIZES[w.size + 1]
    if next_ and hp <= next_.hp then
        w.size += 1
        w.hard = false
        K.becomes(b, next_.name)
        K.does(b, "lights", "riaccende")
        K.sound("cerimoniere_rompe", x, y, z)
        K.tell("botto", x, y, z)
        C.burst("scoppio", x, y + s.up, z)
        for i = 0, 3 do pool(x + math.cos(i * 1.6) * 1.5, y, z + math.sin(i * 1.6) * 1.5) end
        K.stile.gain(p, 10)
        w.rests = 1
        return true
    end
    if b.does == "sets" then
        if b.t > 0.4 then K.does(b, "hard", "duro") end
    elseif b.does == "hard" or b.does == "cracks" then
        if b.does == "cracks" and b.t > 0.4 then
            K.does(b, "hard", "duro")
            b.t = w.sweep
        end
        if b.does == "hard" then w.sweep = b.t end
        if b.does == "hard" and b.t > 5.5 then
            K.does(b, "lights", "riaccende")
            K.sound("cerimoniere_accende", x, y, z)
        end
    elseif b.does == "lights" then
        if b.t > 1.15 and w.hard then
            w.hard = false
            K.becomes(b, s.name)
        end
        if b.t > 1.7 then
            w.lit = true
            K.does(b, "comes", "passo")
            w.rests = math.max(w.rests, 0.6)
        end
    elseif b.does == "arm" then
        core.mob_face(b.id, px, pz)
        if b.t > 0.75 then
            K.does(b, "throws", "braccio")
            b.fx, b.fz, w.hit = dx, dz, false
            K.sound("cerimoniere_braccio", x, y, z)
            local up = s.up * 0.72
            C.line(w.key .. "_a", "cimitero:goccia", C.on(b.id, up, dx * 0.7 * s.long - dz * 0.4, dz * 0.7 * s.long + dx * 0.4), C.at(x + dx * s.reach, y + 1.0, z + dz * s.reach), 0.24, 0.25, 1.35 * s.long)
        end
    elseif b.does == "throws" then
        if not w.hit and b.t > 0.1 and b.t < 0.42 then
            local along, across = (px - x) * b.fx + (pz - z) * b.fz, math.abs((px - x) * b.fz - (pz - z) * b.fx)
            if along > 0 and along < s.reach and across < 0.65 and math.abs(py - y) < 1.5 then
                w.hit = true
                K.duello.reaches(p, 5, b.fx, b.fz)
            end
        end
        if b.t > 0.5 then C.drop(w.key .. "_a") end
        if b.t > 1 then
            K.does(b, "comes", "passo")
            w.rests = 1.4 + math.random()
        end
    elseif b.does == "swells" then
        core.mob_face(b.id, px, pz)
        if b.t > 0.98 then
            K.does(b, "sprays", "spruzzo")
            w.a, w.hit = math.atan2(dz, dx), false
            K.sound("cerimoniere_spruzzo", x, y, z)
        end
    elseif b.does == "sprays" then
        -- From one side to the other of where they were.
        if b.t > 0.12 and b.t < 0.72 then
            local a = w.a - 0.65 + (b.t - 0.12) / 0.6 * 1.3
            local r = s.reach * 0.75
            if (b.t * 20) // 1 ~= ((b.t - dt) * 20) // 1 then
                C.burst("zampillo", x + math.cos(a) * 0.5, y + s.up, z + math.sin(a) * 0.5, x + math.cos(a) * r, z + math.sin(a) * r, 0)
                pool(x + math.cos(a) * r * (0.55 + math.random() * 0.45), y, z + math.sin(a) * r * (0.55 + math.random() * 0.45))
            end
            if not w.hit and flat < r + 0.4 and dx * math.cos(a) + dz * math.sin(a) > 0.93 and math.abs(py - y) < 1.8 then
                w.hit = true
                K.duello.reaches(p, 4, dx, dz)
            end
        end
        if b.t > 1.1 then
            w.white = false
            K.does(b, "comes", "passo")
            w.rests = 1.8 + math.random()
        end
    else
        w.rests -= dt
        if w.rests <= 0 and flat < s.reach and math.abs(py - y) < 3 and K.F.may(p, -dx, -dz, flat) then
            K.F.takes(p)
            core.mob_place(b.id, x, y, z)
            if flat > 3.2 and math.random() < 0.6 then K.does(b, "arm", "alza") else
                K.does(b, "swells", "gonfia")
                w.white = true
            end
            K.glint(b)
        elseif b.t > 0.4 then
            b.t = 0
            if flat > 2.4 then
                K.act(b, "passo")
                core.mob_goto(b.id, px // 1, (py + 0.01) // 1, pz // 1)
            else
                K.act(b, "fermo")
                core.mob_face(b.id, px, pz)
            end
        end
    end
    flame(w)
    return true
end

T.step = function(dt: number)
    for i = #all, 1, -1 do if not step(all[i], dt) then table.remove(all, i) end end
    for i = #pools, 1, -1 do
        local o = pools[i]
        o.t += dt
        if o.t > 11 or #pools > 26 and i == 1 then
            C.drop(o.key)
            table.remove(pools, i)
        else
            C.thing(o.key, "cimitero:cera", o.x, o.y + 0.02 + (i % 5) * 0.004, o.z, i, 0, 0, math.min(1, 0.4 + o.t * 3) * (if o.t > 9 then (11.2 - o.t) / 2.2 else 1))
        end
    end
    if #pools == 0 and next(slowed) == nil then return end
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        local inside = false
        if x and y and z then for _, o in pools do if (o.x - x) ^ 2 + (o.z - z) ^ 2 < 0.62 and math.abs(o.y - y) < 0.35 then inside = true end end end
        if inside ~= (slowed[p] == true) then
            slowed[p] = if inside then true else nil
            core.player_factors(p, if inside then 0.42 else 1, 1, 1, 1, "cera")
        end
    end
end
return T
