--!strict
-- Il Campanaro: a hunchback on a rope that comes down out of the dark. He has
-- not set foot on the ground since they stopped burying people here.
--
-- He swings over whoever is below, out of a sword's reach: one gets to him with
-- a second leap, or off somebody's head. The rope pulled to him twice, and its
-- creak, are the kick to come, both feet first. Then the toll, given with the
-- forehead: a ring goes out along the ground, to be jumped.
--
-- What is struck in the air is as much the rope as him. Cut, he is down, and
-- knows nothing of being down -- till he finds another end to climb.
local K = require("./compagnia")
local C = require("./cose")
local T = K.new()
type Body = K.Body

local HP = 56
local HIGH = 9.0                 -- how far up the rope is lost to sight
local ROPE = 5                   -- blows it takes
K.kind("campanaro", HP, 1.8, "cimitero:campanaro")
K.kind("campanaro_rotto", HP, 1.8, "cimitero:campanaro")
K.model("fune")
K.model("campana")

type Ringer = { b: Body, x: number, y: number, z: number, a: number, s: number, key: string, p: number, rests: number, kicks: number, rope: number, hit: { [number]: boolean }, ring: number, rx: number, ry: number, rz: number,
                fx: number, fz: number, up: number }
local all: { Ringer } = {}
local made = 0

T.add = function(x: number, y: number, z: number): boolean
    local h = K.floor(x, y, z)
    if h == nil then return false end
    local b = K.spawn(T, nil, "campanaro", x, h + HIGH - 1, z, 1)
    if b == nil then return false end
    made += 1
    local w: Ringer = { b = b, x = x, y = h, z = z, a = 0, s = 0, key = "fune" .. made, p = 0, rests = 2.5, kicks = 0, rope = ROPE, hit = {}, ring = -1, rx = 0, ry = 0, rz = 0, fx = 0, fz = 1, up = HIGH - 1 }
    b.g, b.home = w, "ground"
    K.does(b, "comes", "sale")
    table.insert(all, w)
    K.sound("campanaro_fune", x, h + 4, z)
    return true
end

local DOWN = { ground = true, fly = true, down = true, rise = true, stagger = true, begs = true }

T.hit = function(b: Body, m: any, fx: number, fz: number, p: number): (number, boolean)
    local w = b.g :: Ringer
    if DOWN[b.does] then return K.sends(b, m, fx, fz) end
    if b.does == "comes" or b.does == "climbs" then return 0, true end
    b.after = function()
        w.rope -= if m.damage >= 6 then 2 else 1
        w.a += 0.5
        local x, y, z = core.mob_pos(b.id)
        if x == nil or y == nil or z == nil then return end
        K.sound("campanaro_fune", x, y + 1, z)
        if w.rope <= 0 then
            C.clear(w.key)
            K.does(b, "fly", "airborne")
            core.mob_velocity(b.id, fx * 2, 2, fz * 2)
            K.sound("campanaro_cade", x, y, z)
            K.tell("spezza", x, y + 2, z)
            K.stile.gain(p, 14)
            w.rests = 11
        end
    end
    return m.damage, false
end
T.stepped = function(b: Body)
    local w = b.g :: Ringer
    if DOWN[b.does] then
        if b.does ~= "fly" then K.does(b, "stagger", "stagger"); b.out = 0.7 end
    else
        w.a += 0.9
    end
end
T.shut = function(b: Body): boolean return b.does == "comes" or b.does == "climbs" end
T.busy = function(busy: { [number]: number })
    for _, w in all do if w.b.does == "pulls" or w.b.does == "kicks" or w.b.does == "lifts" then busy[w.p] = (busy[w.p] or 0) + 1 end end
end
T.taunted = function() for _, w in all do if not DOWN[w.b.does] then w.rests = 0 end end end

local function rope(w: Ringer) C.line(w.key .. "_f", "cimitero:fune", C.at(w.x, w.y + HIGH + 2, w.z), C.on(w.b.id, 2.0), 0.5) end

local function step(w: Ringer, dt: number): boolean
    local b = w.b
    b.t += dt
    local x, y, z = core.mob_pos(b.id)
    local hp = core.mob_life(b.id)
    if x == nil or y == nil or z == nil or hp == nil then
        T.bodies[b.id] = nil
        C.clear(w.key)
        return false
    end
    local p, far = K.nearest(x, y, z)
    if p == 0 or far > 64 then
        K.gone(T, b)
        C.clear(w.key)
        return false
    end
    w.p = p
    local px, py, pz = core.player_pos(p)
    if px == nil or py == nil or pz == nil then return true end
    K.wounds(b, "campanaro_rotto", HP / 2)
    if hp <= 1 and b.does ~= "fly" then
        C.clear(w.key)
        K.sound("campanaro_cade", x, y, z)
        K.falls(T, b, 0, 0)
        K.stile.pay(p, 12)
        K.stile.gain(p, 15)
        return false
    end
    -- The ring on the ground, wherever he is by now.
    if w.ring >= 0 then
        w.ring += dt
        local r = w.ring * 7
        for _, q in core.players() do
            local ax, ay, az = core.player_pos(q)
            if ax == nil or ay == nil or az == nil or w.hit[q] then continue end
            local d = math.sqrt((ax - w.rx) ^ 2 + (az - w.rz) ^ 2)
            if math.abs(d - r) < 0.45 and ay - w.ry < 0.55 and ay - w.ry > -1.5 then
                w.hit[q] = true
                K.duello.reaches(q, 4, (ax - w.rx) / math.max(d, 0.1), (az - w.rz) / math.max(d, 0.1))
            end
        end
        if r > 9.5 then w.ring = -1 end
    end
    if DOWN[b.does] then
        w.rests -= dt
        if K.reels(b, dt) then return true end
        if b.does ~= "begs" then K.does(b, "begs", "goffo") end
        local dx, dz = x - px, z - pz
        local l = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
        if w.rests <= 0 and math.abs(y - (K.floor(x, y, z) or y)) < 0.3 then
            -- There was another end of it somewhere.
            w.x, w.y, w.z, w.up, w.rope, w.kicks = x, y, z, 0, ROPE, 0
            K.does(b, "climbs", "sale")
            K.sound("campanaro_fune", x, y + 2, z)
        elseif l < 3 and hp < HP / 2 then
            K.act(b, "implora")
            core.mob_face(b.id, px, pz)
        elseif b.t > 0.7 then
            b.t = 0
            K.act(b, "goffo")
            core.mob_goto(b.id, (x + dx / l * 4) // 1, (y + 0.01) // 1, (z + dz / l * 4) // 1)
        end
        return true
    end
    -- Where the rope's end has him: `s` from the middle along fx, fz; `up` over the ground.
    local dx, dz = px - w.x, pz - w.z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    local want, up = 0.0, 2.7
    if b.does == "comes" then
        up = 2.7
        w.up += (up - w.up) * math.min(1, dt * 1.6)
        if w.up < 3 then K.does(b, "hangs", "dondola") end
    elseif b.does == "climbs" then
        w.up = math.min(6, w.up + dt * 3.4)
        if b.t > 1.9 then K.does(b, "comes", "sale") end
    elseif b.does == "hangs" then
        w.rests -= dt
        w.a = math.max(0.35, w.a - dt * 0.3)
        want = math.sin(K.clock * 1.9) * 2.4 * w.a
        -- The rope goes along up there with whoever it is under it.
        local v = math.min(3.2, math.max(0, flat - 1.5) * 1.4) * dt
        w.x += dx / flat * v
        w.z += dz / flat * v
        w.y = K.settle(w.x, w.y, w.z, dt)
        if flat > 0.6 then
            local a = K.turn(math.atan2(w.fz, w.fx), math.atan2(dz, dx), dt * 1.5)
            w.fx, w.fz = math.cos(a), math.sin(a)
        end
        if w.rests <= 0 and flat < 6 and math.abs(py - w.y) < 3 and K.F.may(p, (x - px) / flat, (z - pz) / flat, flat) then
            K.F.takes(p)
            if w.kicks >= 2 then
                w.kicks = 0
                K.does(b, "lifts", "alza_testa")
            else
                K.does(b, "pulls", "tira")
                w.fx, w.fz = dx / flat, dz / flat
            end
            K.glint(b)
            K.sound("campanaro_fune", x, y + 1, z)
        end
    elseif b.does == "pulls" then
        -- Back, and up: that is where it will come from.
        want, up = -3.2, 3.4
        if b.t > 0.5 and b.t - dt <= 0.5 then K.sound("campanaro_fune", x, y + 1, z) end
        if b.t < 0.8 then w.fx, w.fz = dx / flat, dz / flat end
        if b.t > 1 then
            K.does(b, "kicks", "calcio")
            w.hit = {}
            w.kicks += 1
            K.sound("salto", x, y, z)
        end
    elseif b.does == "kicks" then
        local u = math.clamp(b.t / 1.0, 0, 1)
        want = -3.2 + 7.4 * u
        up = 3.4 - 2.85 * math.sin(math.clamp(u * 1.05, 0, 1) * math.pi) ^ 0.8
        if not w.hit[p] and (px - x) ^ 2 + (pz - z) ^ 2 < 1.5 ^ 2 and math.abs(py - y) < 1.5 and u > 0.12 and u < 0.85 then
            w.hit[p] = true
            K.duello.reaches(p, 5, w.fx, w.fz)
        end
        if b.t > 1.25 then
            K.does(b, "hangs", "dondola")
            w.a, w.rests = 1.3, 1.6 + math.random()
        end
    elseif b.does == "lifts" then
        up = 2.2
        C.thing(w.key .. "_b", "cimitero:campana", x + w.fx * 0.62, y + 0.75, z + w.fz * 0.62, 0, 0, 0, 0.8)
        if b.t > 0.8 then
            K.does(b, "tolls", "rintocco")
            w.hit, w.ring, w.rx, w.ry, w.rz = {}, 0, w.x, K.floor(w.x, w.y, w.z) or w.y, w.z
            C.burst("onda", w.rx, w.ry, w.rz, 7, 9.5)
            core.play_sound("cimitero:rintocco", x, y + 1, z)
        end
    elseif b.does == "tolls" then
        up = 2.2
        C.thing(w.key .. "_b", "cimitero:campana", x + w.fx * 0.62, y + 0.75, z + w.fz * 0.62, 0, math.sin(b.t * 14) * 0.3 * math.exp(-b.t * 2), 0, 0.8)
        if b.t > 1.5 then
            C.drop(w.key .. "_b")
            K.does(b, "hangs", "dondola")
            w.rests = 1.5 + math.random()
        end
    end
    w.s += (want - w.s) * math.min(1, dt * (if b.does == "kicks" then 14 else 5))
    if b.does ~= "comes" and b.does ~= "climbs" then w.up += (up - w.up) * math.min(1, dt * (if b.does == "kicks" then 14 else 4)) end
    local ax, az = w.x + w.fx * w.s, w.z + w.fz * w.s
    core.mob_place(b.id, ax, w.y + w.up + w.s * w.s * 0.035, az)
    core.mob_face(b.id, ax + w.fx * 20, az + w.fz * 20)
    rope(w)
    return true
end

T.step = function(dt: number)
    for i = #all, 1, -1 do if not step(all[i], dt) then table.remove(all, i) end end
end
return T
