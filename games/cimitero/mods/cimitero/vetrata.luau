--!strict
-- La Vetrata: a saint that got down out of the window of the village church,
-- with the sun of that day still behind it. Where its light falls the rules are
-- its own, for whoever stands there:
--
--   red    every blow is worth two, given and taken
--   blue   nobody weighs anything: a leap is four metres, and a fall is slow
--   gold   what is broken mends
--
-- It is glass and rings hollow: a blow does it harm only from inside one of its
-- lights. And there it is that it strikes: it shuts its arms, and the pool with
-- them, on whoever is standing in it.
local K = require("./compagnia")
local C = require("./cose")
local T = K.new()
type Body = K.Body

local HP = 64
local R = 2.6                    -- of a pool
local LASTS = 13.0
K.kind("vetrata", HP, 2.0, "cimitero:vetrata")
K.kind("vetrata_rotta", HP, 2.0, "cimitero:vetrata")
K.model("scheggia")

type Pool = { kind: string, x: number, y: number, z: number }
type Shard = { key: string, x: number, y: number, z: number, vx: number, vz: number, t: number }
type Saint = { b: Body, pools: { Pool }, age: number, rests: number, moves: number, shuts: Pool?, shards: { Shard }, p: number, key: string, told: number, fx: number, fz: number }
local all: { Saint } = {}
local made = 0

T.add = function(x: number, y: number, z: number): boolean
    local h = K.floor(x, y, z)
    if h == nil then return false end
    local b = K.spawn(T, nil, "vetrata", x, h, z, 1)
    if b == nil then return false end
    b.weight = 0.55
    made += 1
    local s: Saint = { b = b, pools = {}, age = 99, rests = 3, moves = 0, shuts = nil, shards = {}, p = 0, key = "vetro" .. made, told = 0, fx = 0, fz = 1 }
    b.g, b.home = s, "keeps"
    K.does(b, "keeps", "veglia")
    table.insert(all, s)
    K.sound("vetrata_luce", x, h, z)
    C.burst("vetri", x, h + 1.4, z)
    return true
end

local DOWN = { fly = true, down = true, rise = true, stagger = true }
local function pool_at(x: number, y: number, z: number): (Pool?, Saint?)
    for _, s in all do
        for _, o in s.pools do if (x - o.x) ^ 2 + (z - o.z) ^ 2 < R * R and y - o.y > -1 and y - o.y < 7 then return o, s end end
    end
    return nil, nil
end

T.hit = function(b: Body, m: any, fx: number, fz: number, p: number): (number, boolean)
    local x, y, z = core.player_pos(p)
    if not DOWN[b.does] and not b.echoed and (x == nil or pool_at(x, y :: number, z :: number) == nil) then
        local ax, ay, az = core.mob_pos(b.id)
        if ax and ay and az then K.sound("vetrata_suona", ax, ay, az) end
        K.teaches(p, "vetrata", "Il vetro suona a vuoto: la Vetrata si rompe solo se la colpisci stando dentro una delle sue luci.")
        b.after = function() end
        return 0, true
    end
    local s = b.g :: Saint
    if b.does == "lights" or b.does == "shuts" then s.rests, s.shuts = 1.5, nil end
    if m.damage >= 6 then C.burst("vetri", x or 0, 0, z or 0) end
    return K.sends(b, m, fx, fz)
end
T.busy = function(busy: { [number]: number }) for _, s in all do if s.b.does == "shuts" or s.b.does == "aims" or s.b.does == "throws" then busy[s.p] = (busy[s.p] or 0) + 1 end end end
T.taunted = function() for _, s in all do s.rests = 0 end end
T.shut = function(b: Body): boolean return false end

local function tells(s: Saint)
    local parts = { "borgo\tluci", s.key, tostring(s.b.id), string.format("%.2f", R) }
    for _, o in s.pools do table.insert(parts, string.format("%s,%.2f,%.2f,%.2f", o.kind, o.x, o.y, o.z)) end
    core.net.send(0, table.concat(parts, "\t"))
    s.told = 1.2
end

-- Three of them, about halfway between it and whoever it is for: never one on another, nor where there is no floor.
local function lights(s: Saint, x: number, y: number, z: number, px: number, pz: number)
    s.pools, s.age = {}, 0
    local kinds = { "rosso", "blu", "oro" }
    local turn = math.random() * 6.28
    for i = 1, 3 do
        local kind = table.remove(kinds, math.random(#kinds)) :: string
        for try = 0, 7 do
            local a = turn + i * 2.094 + try * 0.35
            local r = 3.6 - try * 0.15
            local ax, az = (x + px) / 2 + math.cos(a) * r, (z + pz) / 2 + math.sin(a) * r
            local h = K.floor(ax, y, az)
            local free = h ~= nil and math.abs(h - y) < 1.2
            for _, o in s.pools do if (o.x - ax) ^ 2 + (o.z - az) ^ 2 < (R * 1.9) ^ 2 then free = false end end
            if free and h then
                table.insert(s.pools, { kind = kind, x = ax, y = h, z = az })
                break
            end
        end
    end
    tells(s)
end

local function shards(s: Saint, dt: number)
    for i = #s.shards, 1, -1 do
        local o = s.shards[i]
        o.t += dt
        o.x += o.vx * dt
        o.z += o.vz * dt
        local gone = o.t > 1.5 or core.node_solid(core.get_block(o.x // 1, o.y // 1, o.z // 1))
        for _, q in core.players() do
            local x, y, z = core.player_pos(q)
            if x and y and z and (x - o.x) ^ 2 + (z - o.z) ^ 2 < 0.65 and o.y - y > -0.2 and o.y - y < 1.9 then
                gone = true
                K.duello.reaches(q, 3, o.vx / 13, o.vz / 13)
            end
        end
        if gone then
            C.drop(o.key)
            C.burst("vetri", o.x, o.y, o.z, 1)
            table.remove(s.shards, i)
        else
            C.thing(o.key, "cimitero:scheggia", o.x, o.y, o.z, math.atan2(-o.vx, -o.vz), 0, o.t * 14, 1.5)
        end
    end
end

local function step(s: Saint, dt: number): boolean
    local b = s.b
    b.t += dt
    local x, y, z = core.mob_pos(b.id)
    local hp = core.mob_life(b.id)
    local function ends()
        s.pools = {}
        tells(s)
        C.clear(s.key)
    end
    if x == nil or y == nil or z == nil or hp == nil then
        T.bodies[b.id] = nil
        ends()
        return false
    end
    local p, far = K.nearest(x, y, z)
    if p == 0 or far > 60 then
        K.gone(T, b)
        ends()
        return false
    end
    s.p = p
    local px, py, pz = core.player_pos(p)
    if px == nil or py == nil or pz == nil or dt == 0 then return true end
    K.wounds(b, "vetrata_rotta", HP / 2)
    if hp <= 1 and b.does ~= "fly" then
        ends()
        C.burst("vetri", x, y + 1.4, z, 3)
        K.sound("vetrata_death", x, y, z)
        K.falls(T, b, 0, 0)
        K.stile.pay(p, 12)
        K.stile.gain(p, 16)
        return false
    end
    s.age += dt
    s.told -= dt
    if s.told <= 0 then tells(s) end
    shards(s, dt)
    if K.reels(b, dt) then return true end
    local dx, dz = px - x, pz - z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    if b.does == "" or b.does == "keeps" then
        s.rests -= dt
        if s.age > LASTS and flat < 16 then
            core.mob_place(b.id, x, y, z)
            core.mob_face(b.id, px, pz)
            K.does(b, "lights", "accende")
            K.sound("vetrata_luce", x, y, z)
            return true
        end
        if s.rests <= 0 and flat < 13 and math.abs(py - y) < 6 and K.F.may(p, -dx, -dz, flat) then
            local o, whose = pool_at(px, py, pz)
            K.F.takes(p)
            K.glint(b)
            core.mob_place(b.id, x, y, z)
            core.mob_face(b.id, px, pz)
            if o and whose == s and math.random() < 0.65 then
                s.shuts = o
                K.does(b, "shuts", "accende")
                core.net.send(0, string.format("borgo\tchiude\t%.2f\t%.2f\t%.2f\t%.2f\t%s", o.x, o.y, o.z, R, o.kind))
                K.sound("vetrata_chiude", o.x, o.y, o.z)
            else
                K.does(b, "aims", "mira")
            end
            return true
        end
        s.moves -= dt
        if s.moves <= 0 then
            s.moves = 0.7
            -- Not far, and not too near: there is no hand in all that glass that holds a blade.
            local want = 5.5
            if math.abs(flat - want) > 1.4 then
                local gx, gz = px - dx / flat * want, pz - dz / flat * want
                local h = K.floor(gx, y, gz)
                if h then
                    K.act(b, "scorre")
                    core.mob_goto(b.id, gx // 1, h // 1, gz // 1)
                    return true
                end
            end
            K.act(b, "veglia")
            core.mob_place(b.id, x, y, z)
            core.mob_face(b.id, px, pz)
        end
    elseif b.does == "lights" then
        if b.t > 0.8 and b.t - dt <= 0.8 then
            lights(s, x, y, z, px, pz)
            C.burst("lampo_luce", x, y + 1.8, z)
        end
        if b.t > 1.4 then
            K.does(b, "keeps", "veglia")
            s.rests = 1.6
        end
    elseif b.does == "shuts" then
        local o = s.shuts
        if o == nil then K.does(b, "keeps", "veglia") elseif b.t > 1.05 then
            C.burst("vetri", o.x, o.y + 0.4, o.z, 2)
            for _, q in core.players() do
                local ax, ay, az = core.player_pos(q)
                if ax and ay and az and (ax - o.x) ^ 2 + (az - o.z) ^ 2 < R * R and ay - o.y < 2.4 then
                    local l = math.max(math.sqrt((ax - o.x) ^ 2 + (az - o.z) ^ 2), 0.1)
                    K.duello.reaches(q, 5, (ax - o.x) / l, (az - o.z) / l)
                end
            end
            local i = table.find(s.pools, o)
            if i then table.remove(s.pools, i) end
            s.shuts, s.rests = nil, 2.6 + math.random()
            if #s.pools == 0 then s.age = 99 end
            tells(s)
            K.does(b, "ends", "chiude")
        end
    elseif b.does == "aims" then
        core.mob_face(b.id, px, pz)
        if b.t > 0.75 then
            K.does(b, "throws", "schegge")
            K.sound("vetrata_schegge", x, y, z)
            local a = math.atan2(dz, dx)
            for i = -1, 1 do
                made += 1
                table.insert(s.shards, { key = s.key .. "s" .. made, x = x + math.cos(a) * 0.8, y = y + 1.25, z = z + math.sin(a) * 0.8, vx = math.cos(a + i * 0.24) * 13, vz = math.sin(a + i * 0.24) * 13, t = 0 })
            end
        end
    elseif b.t > 0.8 then
        s.rests = math.max(s.rests, 2 + math.random())
        K.does(b, "keeps", "veglia")
    end
    return true
end

local mends = 0.0
local lit: { [number]: string } = {}
T.step = function(dt: number)
    for i = #all, 1, -1 do if not step(all[i], dt) then table.remove(all, i) end end
    mends -= dt
    local D = K.duello
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        local kind = ""
        if x and y and z and #all > 0 then
            local o = pool_at(x, y, z)
            if o then kind = o.kind end
        end
        if kind ~= (lit[p] or "") then
            lit[p] = kind
            D.fierce[p] = if kind == "rosso" then 2 else nil
            D.moon[p] = if kind == "blu" then true else nil
            core.net.send(p, "borgo\tdentro\t" .. kind)
        end
        if kind == "oro" and mends <= 0 and core.health(p) > 0 then core.heal(p, 1) end
    end
    if mends <= 0 then
        mends = 0.9
        -- It mends the dead as well: it does not look who is in it.
        for _, t in K.all do
            for id in t.bodies do
                local x, y, z = core.mob_pos(id)
                if x == nil or y == nil or z == nil then continue end
                local o = pool_at(x, y, z)
                local hp, most = core.mob_life(id)
                if o and o.kind == "oro" and hp and hp > 1 and most and hp < most then core.mob_health(id, hp + 1) end
            end
        end
    end
end
return T
