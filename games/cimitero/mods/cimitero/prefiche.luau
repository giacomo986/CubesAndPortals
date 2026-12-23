--!strict
-- Le Prefiche: three hired mourners, veiled, tied to each other by one very
-- long handkerchief. They never lift a hand. While they weep the dead round
-- them do not stay down.
--
-- They weep in turns of a sob each; then all three breathe in, and the veil
-- sticks to the face; then the lament, and whoever fell there gets up again.
-- Struck as they weep they hardly notice. Struck with the breath in, one chokes
-- and so do all, and for a while they are three women in black.
--
-- The handkerchief is taut across the way: it trips whoever walks into it. It
-- can be jumped. Cut, it sends them off in three directions, till they have
-- tied it again.
local K = require("./compagnia")
local C = require("./cose")
local T = K.new()
type Body = K.Body

local HP = 34
local WIDE = 3.4               -- between one and the next
K.kind("prefica", HP, 3.4, "cimitero:prefica")
K.kind("prefica_rotta", HP, 4.4, "cimitero:prefica")
K.model("fazzoletto")

type Trio = { all: { Body }, does: string, t: number, x: number, y: number, z: number, a: number, cloth: number, key: string, trips: number, calls: number, first: boolean, p: number, side: { number } }
local trios: { Trio } = {}
local made = 0

T.add = function(x: number, y: number, z: number): boolean
    local h = K.floor(x, y, z)
    if h == nil then return false end
    made += 1
    local g: Trio = { all = {}, does = "come", t = 0, x = x, y = h, z = z, a = 0, cloth = 3, key = "fazzoletto" .. made, trips = 0, calls = 2, first = true, p = 0, side = {} }
    local p = K.nearest(x, y, z)
    local px, _, pz = core.player_pos(p)
    if px and pz then g.a = math.atan2(pz - z, px - x) end
    for i = -1, 1 do
        local ax, az = x - math.sin(g.a) * WIDE * i, z + math.cos(g.a) * WIDE * i
        local ah = K.floor(ax, h, az)
        local b = if ah and math.abs(ah - h) < 1.6 then K.spawn(T, g, "prefica", ax, ah :: number, az, i) else nil
        if b == nil then
            for _, o in g.all do K.gone(T, o) end
            return false
        end
        table.insert(g.all, b)
        K.tell("terra", ax, ah :: number, az)
    end
    for _, b in g.all do
        b.home = "seeks"
        K.does(b, "weeps", "piange")
    end
    table.insert(trios, g)
    K.sound("prefica_lamento", x, h, z)
    return true
end

local function alive(g: Trio): number return #g.all end
local function every(g: Trio, what: string, clip: string)
    g.does, g.t = what, 0
    for _, b in g.all do if b.does ~= "fly" and b.does ~= "down" then K.does(b, what, clip) end end
end
local LOOSE: { [string]: boolean } = { chokes = true, flees = true }

local function is(g: Trio, what: string): boolean return g.does == what end

T.hit = function(b: Body, m: any, fx: number, fz: number): (number, boolean)
    local g = b.g :: Trio
    if is(g, "breathes") then
        b.after = function()
            every(g, "chokes", "soffoca")
            K.sound("prefica_soffoca", g.x, g.y, g.z)
            K.tell("spezza", g.x, g.y + 1.2, g.z)
        end
        return m.damage * 1.5 // 1, false
    end
    if LOOSE[g.does] or alive(g) == 1 then return K.sends(b, m, fx, fz) end
    -- Weeping, it is as striking a curtain.
    b.after = function() end
    return 1, false
end
T.shut = function(b: Body): boolean
    local g = b.g :: Trio
    if LOOSE[g.does] then return false end
    return not is(g, "breathes") and alive(g) > 1
end
T.stepped = function(b: Body) if LOOSE[(b.g :: Trio).does] then K.does(b, "stagger", "stagger"); b.out = 0.6 end end

-- The nearest there is between a place and a stretch of the cloth: how far, and where along it.
local function off(px: number, pz: number, ax: number, az: number, bx: number, bz: number): (number, number, number)
    local dx, dz = bx - ax, bz - az
    local q = math.clamp(((px - ax) * dx + (pz - az) * dz) / math.max(dx * dx + dz * dz, 0.01), 0.08, 0.92)
    local x, z = ax + dx * q, az + dz * q
    return math.sqrt((px - x) ^ 2 + (pz - z) ^ 2), x, z
end
local function stretches(g: Trio, fn: (number, number, number, number, number) -> ())
    if g.cloth <= 0 then return end
    for i = 1, #g.all - 1 do
        local ax, ay, az = core.mob_pos(g.all[i].id)
        local bx, _, bz = core.mob_pos(g.all[i + 1].id)
        if ax and ay and az and bx and bz then fn(ax, ay, az, bx, bz) end
    end
end

T.slashed = function(p: number, x: number, y: number, z: number, m: any, fx: number, fz: number): boolean
    local any = false
    for _, g in trios do
        if LOOSE[g.does] then continue end
        stretches(g, function(ax, ay, az, bx, bz)
            if any then return end
            local far, cx, cz = off(x, z, ax, az, bx, bz)
            if far > m.reach - 0.3 or math.abs(y - ay) > 2 or far > 0.7 and ((cx - x) * fx + (cz - z) * fz) / far < math.max(m.wide, 0.2) then return end
            any = true
            g.cloth -= if m.damage >= 6 then 2 else 1
            K.tell("urto", cx, ay + 1.15, cz)
            K.sound("prefica_stoffa", cx, ay, cz)
            if g.cloth <= 0 then
                C.clear(g.key)
                every(g, "flees", "strappa")
                K.sound("prefica_soffoca", g.x, g.y, g.z)
                K.stile.gain(p, 10)
            end
        end)
    end
    return any
end

local function trips(g: Trio)
    if K.clock < g.trips then return end
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x == nil or y == nil or z == nil then continue end
        stretches(g, function(ax, ay, az, bx, bz)
            local far, cx, cz = off(x, z, ax, az, bx, bz)
            if far < 0.38 and y - ay < 0.85 and y - ay > -1 and K.clock >= g.trips then
                g.trips = K.clock + 1.3
                -- Back the way they came.
                local a, _, c = core.player_look(p)
                local dx, dz = x - cx, z - cz
                local l = math.sqrt(dx * dx + dz * dz)
                if l < 0.05 then dx, dz, l = -(a or 0), -(c or 1), 1 end
                K.duello.reaches(p, 2, dx / l, dz / l)
                K.sound("prefica_stoffa", x, y, z)
            end
        end)
    end
end

local function raise(g: Trio)
    local got = K.F.raise(g.x, g.y, g.z, 17, 3)
    -- With nobody yet to call back, somebody who has been there longer.
    if got == 0 and K.F.count(g.p, 26) < 3 + g.calls then
        for _ = 1, g.calls do K.near("scheletro", g.x, g.y, g.z, 3 + math.random() * 3) end
    end
end

local function step(g: Trio, dt: number): boolean
    g.t += dt
    for i = #g.all, 1, -1 do
        local b = g.all[i]
        local hp = core.mob_life(b.id)
        if hp == nil then
            T.bodies[b.id] = nil
            table.remove(g.all, i)
            continue
        end
        K.wounds(b, "prefica_rotta", HP / 2)
        if hp <= 1 and b.does ~= "fly" then
            table.remove(g.all, i)
            C.clear(g.key)
            local x, y, z = core.mob_pos(b.id)
            K.falls(T, b, 0, 0)
            if x and y and z then K.sound("prefica_soffoca", x, y, z) end
            if g.p ~= 0 then
                K.stile.pay(g.p, if #g.all == 0 then 10 else 4)
                K.stile.gain(g.p, 8)
            end
            if #g.all == 1 then
                -- One mourner is no mourning.
                g.cloth = 0
                every(g, "flees", "fuga")
            end
        end
    end
    if #g.all == 0 then return false end
    local x, y, z = 0.0, 0.0, 0.0
    for _, b in g.all do
        local bx, by, bz = core.mob_pos(b.id)
        x += bx or g.x
        y += by or g.y
        z += bz or g.z
    end
    g.x, g.y, g.z = x / #g.all, y / #g.all, z / #g.all
    local p, far = K.nearest(g.x, g.y, g.z)
    if p == 0 or far > 60 then
        for _, b in g.all do K.gone(T, b) end
        C.clear(g.key)
        return false
    end
    g.p = p
    local px, _, pz = core.player_pos(p)
    if px == nil or pz == nil then return true end

    if g.does == "come" then
        if g.t > 1 then every(g, "weeps", "piange") end
    elseif g.does == "weeps" then
        if g.t % 3 < dt then K.sound("prefica_piange", g.x, g.y, g.z) end
        if g.t > (if g.first then 3 else 6) and far < 26 then
            g.first = false
            every(g, "breathes", "respira")
            for _, b in g.all do K.glint(b) end
            K.sound("prefica_respira", g.x, g.y, g.z)
        end
    elseif g.does == "breathes" then
        if g.t > 1.35 then
            every(g, "laments", "lamento")
            K.sound("prefica_lamento", g.x, g.y, g.z)
        end
    elseif g.does == "laments" then
        if g.t > 0.7 and g.t - dt <= 0.7 then raise(g) end
        if g.t > 2 then every(g, "weeps", "piange") end
    elseif g.does == "chokes" then
        if g.t > 3.2 then every(g, "weeps", "piange") end
    elseif g.does == "flees" then
        -- Each her own way, and in the end back to the others.
        for _, b in g.all do
            b.t += dt
            if K.reels(b, dt) then continue end
            if g.t > 0.6 then K.act(b, "fuga") end
            if b.t > 0.7 and g.t > 0.6 then
                b.t = 0
                local bx, by, bz = core.mob_pos(b.id)
                if bx and by and bz then
                    local dx, dz = bx - px, bz - pz
                    local l = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
                    local a = math.atan2(dz, dx) + b.slot * 0.8 + (math.random() - 0.5)
                    if l < 12 then core.mob_goto(b.id, (bx + math.cos(a) * 5) // 1, (by + 0.01) // 1, (bz + math.sin(a) * 5) // 1) end
                end
            end
        end
        if #g.all > 1 and g.t > 8 then
            g.cloth = 3
            g.a = math.atan2(pz - g.z, px - g.x)
            every(g, "gathers", "fuga")
        end
        return true
    elseif g.does == "gathers" then
        local there = true
        for _, b in g.all do
            b.t += dt
            local ax, az = g.x - math.sin(g.a) * WIDE * b.slot, g.z + math.cos(g.a) * WIDE * b.slot
            local bx, by, bz = core.mob_pos(b.id)
            if bx and by and bz and (bx - ax) ^ 2 + (bz - az) ^ 2 > 2 then
                there = false
                if b.t > 0.5 then
                    b.t = 0
                    core.mob_goto(b.id, ax // 1, (by + 0.01) // 1, az // 1)
                end
            end
        end
        if there or g.t > 4 then every(g, "weeps", "piange") end
        return true
    end
    for _, b in g.all do
        b.t += dt
        if (b.does == "fly" or b.does == "down" or b.does == "rise" or b.does == "stagger") and K.reels(b, dt) then continue end
        if b.does == "seeks" then K.does(b, g.does, if g.does == "chokes" then "soffoca" elseif g.does == "laments" then "lamento" else "piange") end
        core.mob_face(b.id, px, pz)
    end
    if g.cloth > 0 then
        for i = 1, #g.all - 1 do
            C.line(g.key .. "_" .. i, "cimitero:fazzoletto", C.on(g.all[i].id, 1.3), C.on(g.all[i + 1].id, 1.3), 0.5, if g.does == "breathes" then 0.05 elseif g.does == "chokes" then 0.6 else 0.22)
        end
        if g.does ~= "chokes" then trips(g) end
    end
    return true
end

T.step = function(dt: number)
    for i = #trios, 1, -1 do if not step(trios[i], dt) then table.remove(trios, i) end end
end
return T
