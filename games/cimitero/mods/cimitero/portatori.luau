--!strict
-- I Portatori: four gravediggers without a head and the coffin on their
-- shoulders; one body with eight legs, and the coffin its ram.
--
-- They stamp twice, all together, and go. Straight, while they are four: each
-- one brought down leaves his corner hanging, and the run bends that way. Into
-- a wall they stop dead and reel. Two of them can only drag it, and swing it
-- round. Down to one, it falls: open, and whoever was inside gets out -- but if
-- they went quickly, one after the other, it stays shut.
--
-- The lid is as good as a drumskin: whoever comes down on it is thrown high.
local K = require("./compagnia")
local C = require("./cose")
local T = K.new()
type Body = K.Body

local HP = 34
local UP = 1.52                -- how high they carry it
K.kind("portatore", HP, 3.6, "mobs:zombie")
K.kind("portatore_rotto", HP, 3.6, "mobs:zombie")
K.model("bara")
K.model("coperchio")

type Four = { all: { Body }, does: string, t: number, x: number, y: number, z: number, a: number, v: number, key: string, p: number, rests: number, began: number, hit: { [number]: number },
              roll: number, pitch: number, lift: number, lid: number, bump: number, spun: number, went: number, hy: { [number]: number } }
local fours: { Four } = {}
local made = 0
-- Ahead and across, from the middle: right front, left front, right back, left back.
local AT = { { 0.72, 0.42 }, { 0.72, -0.42 }, { -0.72, 0.42 }, { -0.72, -0.42 } }

T.add = function(x: number, y: number, z: number): boolean
    local h = K.floor(x, y, z)
    if h == nil then return false end
    made += 1
    local p = K.nearest(x, y, z)
    local px, _, pz = core.player_pos(p)
    local g: Four = { all = {}, does = "comes", t = 0, x = x, y = h, z = z, a = if px and pz then math.atan2(pz - z, px - x) else 0, v = 0, key = "bara" .. made, p = p, rests = 1.5, began = 0, hit = {},
                      roll = 0, pitch = 0, lift = UP, lid = 0, bump = 0, spun = 0, went = 0, hy = {} }
    for i = 1, 4 do
        local b = K.spawn(T, g, "portatore", x, h, z, i)
        if b == nil then
            for _, o in g.all do K.gone(T, o) end
            return false
        end
        b.home, b.weight = "seeks", 0.8
        K.does(b, "carries", "porta")
        table.insert(g.all, b)
    end
    table.insert(fours, g)
    K.tell("terra", x, h, z)
    K.sound("portatori_passo", x, h, z)
    return true
end

local function every(g: Four, what: string, clip: string)
    g.does, g.t, g.hit = what, 0, {}
    for _, b in g.all do K.does(b, "carries", clip) end
end

T.hit = function(b: Body, m: any, fx: number, fz: number): (number, boolean)
    local g = b.g :: Four
    if g.does == "alone" then return K.sends(b, m, fx, fz) end
    b.after = function() end
    -- With the coffin going at whoever it is, it is the coffin one strikes.
    if g.does == "charges" then return 0, true end
    return m.damage, false
end
T.stepped = function(b: Body) if (b.g :: Four).does == "alone" then K.does(b, "stagger", "stagger"); b.out = 0.6 end end
T.shut = function(b: Body): boolean return (b.g :: Four).does == "charges" end
T.busy = function(busy: { [number]: number })
    for _, g in fours do
        if g.does == "stamps" or g.does == "charges" or g.does == "swings" or g.does == "alone" and #g.all == 1 and (g.all[1].does == "tell" or g.all[1].does == "strike") then
            busy[g.p] = (busy[g.p] or 0) + 1
        end
    end
end

local function stand(g: Four, dt: number)
    local cs, sn = math.cos(g.a), math.sin(g.a)
    -- What the missing leave: the coffin leans to where nobody holds it.
    local roll, pitch, n = 0.0, 0.0, #g.all
    for _, b in g.all do
        local at = AT[b.slot]
        core.mob_place(b.id, g.x + cs * at[1] - sn * at[2], g.y, g.z + sn * at[1] + cs * at[2])
        core.mob_face(b.id, g.x + cs * 40, g.z + sn * 40)
        roll += at[2]
        pitch += at[1]
    end
    g.roll += (roll * 0.42 * (4 / math.max(n, 1)) / 1.7 - g.roll) * math.min(1, dt * 6)
    g.pitch += (pitch * 0.30 * (4 / math.max(n, 1)) / 2.9 - g.pitch) * math.min(1, dt * 6)
    local low = if n >= 4 then 0 elseif n == 3 then 0.12 else 0.42
    g.lift += (UP - low - g.lift) * math.min(1, dt * 6)
    g.lid = math.max(0, g.lid - dt * 2.4)
    local by = g.y + g.lift + (if g.does == "walks" then math.abs(math.sin(g.t * 5.2)) * 0.05 else 0)
    local yaw = math.atan2(-cs, -sn)
    -- It leans down on the side that is empty.
    C.thing(g.key .. "_b", "cimitero:bara", g.x, by, g.z, yaw, g.pitch, -g.roll)
    C.thing(g.key .. "_c", "cimitero:coperchio", g.x + sn * 0.42, by + 0.36, g.z - cs * 0.42, yaw, g.pitch, -g.roll + g.lid)
end

-- Whoever comes down on the lid goes up again.
local function springs(g: Four, dt: number)
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x == nil or y == nil or z == nil then continue end
        local was = g.hy[p] or y
        g.hy[p] = y
        local dx, dz = x - g.x, z - g.z
        local along, across = dx * math.cos(g.a) + dz * math.sin(g.a), -dx * math.sin(g.a) + dz * math.cos(g.a)
        local top = g.y + g.lift + 0.4
        if y < was - 0.02 and K.clock > g.bump and math.abs(along) < 1.35 and math.abs(across) < 0.75 and y < top + 0.55 and y > top - 0.9 then
            g.bump = K.clock + 0.6
            g.lid = 0.9
            core.player_launch(p, 0, 14.5, 0, 1.4)
            K.sound("portatori_coperchio", g.x, g.y, g.z)
            K.tell("anello", x, top - 0.1, z)
            K.stile.gain(p, 6)
            for _, b in g.all do if g.does == "walks" or g.does == "waits" then K.act(b, "solleva"); b.clip = "" end end
        end
    end

end

local function drops(g: Four)
    -- The last one is left with it on his back, and lets it go.
    local shut = K.clock - g.began < 9
    local yaw = math.atan2(-math.cos(g.a), -math.sin(g.a))
    C.thing(g.key .. "_b", "cimitero:bara", g.x, g.y + 0.02, g.z, yaw, 0, 0)
    if shut then
        C.thing(g.key .. "_c", "cimitero:coperchio", g.x + math.sin(g.a) * 0.42, g.y + 0.38, g.z - math.cos(g.a) * 0.42, yaw, 0, 0)
        K.sound("portatori_colpo", g.x, g.y, g.z)
        K.stile.pay(g.p, 8)
        K.stile.gain(g.p, 15)
    else
        C.thing(g.key .. "_c", "cimitero:coperchio", g.x + math.sin(g.a) * 1.0, g.y + 0.3, g.z - math.cos(g.a) * 1.0, yaw, 0, -2.4)
        K.sound("portatori_aperta", g.x, g.y, g.z)
        K.tell("botto", g.x, g.y, g.z)
        local id = core.spawn_mob("cimitero:scudiero", g.x, g.y + 0.3, g.z)
        K.F.add(id)
    end
    g.does, g.t = "alone", 0
    for _, b in g.all do K.does(b, "stagger", "stagger"); b.out = 0.9 end
end

local function alone(g: Four, b: Body, dt: number, px: number, py: number, pz: number)
    b.t += dt
    if K.reels(b, dt) then return end
    local x, y, z = core.mob_pos(b.id)
    if x == nil or y == nil or z == nil then return end
    local dx, dz = px - x, pz - z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    dx, dz = dx / flat, dz / flat
    if b.does == "tell" then
        core.mob_face(b.id, px, pz)
        if b.t > 0.6 then
            K.does(b, "strike", "strike")
            b.fx, b.fz = dx, dz
            core.mob_velocity(b.id, dx * math.clamp((flat - 1.2) * 4, 0, 7), 1.6, dz * math.clamp((flat - 1.2) * 4, 0, 7))
        end
    elseif b.does == "strike" then
        if b.hits == 0 and b.t > 0.12 then
            if b.t > 0.3 then b.hits = 1 end
            if flat < 2.2 and math.abs(py - y) < 1.6 and dx * b.fx + dz * b.fz > 0.3 then
                b.hits = 1
                K.duello.reaches(g.p, 4, b.fx, b.fz)
            end
        end
        if b.t > 0.6 then
            K.does(b, "seeks", "cerca")
            b.rests = 1.4
        end
    else
        K.act(b, "cerca")
        b.rests -= dt
        if b.rests <= 0 and flat < 4 and K.F.may(g.p, -dx, -dz, flat) then
            K.F.takes(g.p)
            core.mob_place(b.id, x, y, z)
            K.does(b, "tell", "tell")
            K.glint(b)
        elseif b.t > 0.4 then
            b.t = 0
            core.mob_goto(b.id, px // 1, (py + 0.01) // 1, pz // 1)
        end
    end
end

-- A body's own way along the ground, turning only so fast. False where there is no way.
local function goes(g: Four, dt: number, v: number): boolean
    local cs, sn = math.cos(g.a), math.sin(g.a)
    local nx, nz = g.x + cs * v * dt, g.z + sn * v * dt
    local s = if v < 0 then -1 else 1
    if not K.clear(nx + cs * 1.3 * s, g.y, nz + sn * 1.3 * s) or not K.clear(nx + cs * s - sn * 0.5, g.y, nz + sn * s + cs * 0.5) or not K.clear(nx + cs * s + sn * 0.5, g.y, nz + sn * s - cs * 0.5) then return false end
    g.x, g.z = nx, nz
    g.y = K.settle(nx, g.y, nz, dt)
    return true
end

local function step(g: Four, dt: number): boolean
    g.t += dt
    for i = #g.all, 1, -1 do
        local b = g.all[i]
        local hp = core.mob_life(b.id)
        if hp == nil then
            T.bodies[b.id] = nil
            table.remove(g.all, i)
            continue
        end
        K.wounds(b, "portatore_rotto", HP / 2)
        if hp <= 1 and b.does ~= "fly" then
            table.remove(g.all, i)
            if g.began == 0 then g.began = K.clock end
            local x, y, z = core.mob_pos(b.id)
            K.falls(T, b, math.cos(g.a), math.sin(g.a))
            if x and y and z then
                K.sound("portatori_colpo", x, y, z)
                -- He can be wept back on to his feet: a man like any other, by then.
                K.F.remember(x, y, z, "scheletro")
            end
            K.stile.pay(g.p, 3)
            K.stile.gain(g.p, 6)
            if #g.all > 1 and g.does ~= "alone" then
                every(g, "stumbles", "inciampa")
                g.went = 0.9
            end
        end
    end
    local p, far = K.nearest(g.x, g.y, g.z)
    if #g.all == 0 or p == 0 or far > 64 then
        for _, b in g.all do K.gone(T, b) end
        if #g.all > 0 or g.does == "over" and g.t > 6 or p == 0 or far > 64 then
            C.clear(g.key)
            return false
        end
        if g.does ~= "over" then
            if g.does ~= "alone" then drops(g) end
            g.does, g.t = "over", 0
        end
        return true
    end
    g.p = p
    local px, py, pz = core.player_pos(p)
    if px == nil or py == nil or pz == nil then return true end
    if #g.all == 1 and g.does ~= "alone" then drops(g) end
    if g.does == "alone" then
        alone(g, g.all[1], dt, px, py, pz)
        return true
    end
    local dx, dz = px - g.x, pz - g.z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    local to = math.atan2(dz, dx)
    local off = math.abs((to - g.a + math.pi) % (2 * math.pi) - math.pi)
    if g.does == "comes" then
        if g.t > 1 then every(g, "walks", "passo") end
    elseif g.does == "walks" then
        if g.t % 0.6 < dt then K.sound("portatori_passo", g.x, g.y, g.z) end
        g.rests -= dt
        if #g.all == 2 then
            -- Dragged after whoever it is, and swung.
            g.a = K.turn(g.a, to, dt * 1.3)
            for _, b in g.all do K.act(b, "trascina") end
            if flat > 1.6 then goes(g, dt, 1.3) end
            if g.rests <= 0 and flat < 3.6 and K.F.may(p, -dx / flat, -dz / flat, flat) then
                K.F.takes(p)
                every(g, "swings", "solleva")
                for _, b in g.all do K.glint(b) end
                g.spun = 0
            end
        else
            g.a = K.turn(g.a, to, dt * 1.1)
            if flat > 9 then goes(g, dt, 1.7) elseif flat < 5 then goes(g, dt, -1.3) end
            if g.rests <= 0 and flat > 3.5 and flat < 15 and off < 0.25 and math.abs(py - g.y) < 2.5 and K.F.may(p, -dx / flat, -dz / flat, flat) then
                K.F.takes(p)
                every(g, "stamps", "pesta")
                K.glint(g.all[1])
                K.sound("portatori_pesta", g.x, g.y, g.z)
            end
        end
    elseif g.does == "stamps" then
        g.a = K.turn(g.a, to, dt * 1.2)
        if g.t > 0.28 and g.t - dt <= 0.28 or g.t > 0.72 and g.t - dt <= 0.72 then C.burst("polvere", g.x + math.cos(g.a), g.y, g.z + math.sin(g.a)) end
        if g.t > 0.98 then
            every(g, "charges", "carica")
            g.went = 0
            K.sound("portatori_carica", g.x, g.y, g.z)
        end
    elseif g.does == "charges" then
        -- It bends to the side that has lost a pair of legs.
        local lean = 0.0
        for _, b in g.all do lean += AT[b.slot][2] end
        g.a -= lean * 1.9 * dt * (if #g.all == 3 then 1 else 0)
        local v = math.min(9.5, 4 + g.t * 14)
        g.went += v * dt
        if g.went % 1.6 < v * dt then C.burst("polvere", g.x - math.cos(g.a), g.y, g.z - math.sin(g.a)) end
        for _, q in core.players() do
            local x, y, z = core.player_pos(q)
            if x == nil or y == nil or z == nil or g.hit[q] then continue end
            local ex, ez = x - g.x, z - g.z
            local along, across = ex * math.cos(g.a) + ez * math.sin(g.a), -ex * math.sin(g.a) + ez * math.cos(g.a)
            if along > -1.2 and along < 1.6 and math.abs(across) < 0.95 and y - g.y < 1.5 and y - g.y > -1.5 then
                g.hit[q] = 1
                K.duello.reaches(q, 6, math.cos(g.a), math.sin(g.a))
            end
        end
        if not goes(g, dt, v) then
            K.sound("portatori_colpo", g.x, g.y, g.z)
            K.tell("botto", g.x + math.cos(g.a) * 1.5, g.y, g.z + math.sin(g.a) * 1.5)
            every(g, "stumbles", "inciampa")
            g.went, g.lid = 2.6, 0.7
        elseif g.went > 14 then
            every(g, "stumbles", "inciampa")
            g.went = 0.9
        end
    elseif g.does == "swings" then
        if g.t > 0.75 then
            if g.t - dt <= 0.75 then K.sound("portatori_carica", g.x, g.y, g.z) end
            g.a += dt * 8.4
            g.spun += dt * 8.4
            for _, b in g.all do K.act(b, "carica") end
            if flat < 2.5 and math.abs(py - g.y) < 1.1 and not g.hit[p] then
                g.hit[p] = 1
                K.duello.reaches(p, 5, dx / flat, dz / flat)
            end
        end
        if g.spun > 6.6 then
            every(g, "stumbles", "inciampa")
            g.went = 1.6
        end
    elseif g.does == "stumbles" then
        if g.t > g.went then
            every(g, "walks", "passo")
            g.rests = 1.2 + math.random()
        end
    end
    stand(g, dt)
    springs(g, dt)
    return true
end

T.taunted = function() for _, g in fours do g.rests = 0 end end
T.step = function(dt: number)
    for i = #fours, 1, -1 do if not step(fours[i], dt) then table.remove(fours, i) end end
end
return T
