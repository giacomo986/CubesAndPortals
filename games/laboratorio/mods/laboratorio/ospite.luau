--!strict
-- l'Ospite, which came in when the lever went down, fought in the machine's room
-- in four parts. Only the golden core hurts it, and the core is only seen when
-- something has been done to it:
--
--   1 la gabbia    it hangs in a cage of light; two generators behind nets feed
--                  it. A portal in there and one out here: what it throws goes
--                  through and breaks one, or a player does and pulls it out.
--   2 il crollo    the floor goes ring by ring, red first. It plants three
--                  tentacles: a way up, and cut at the knot they uncover it. The
--                  lava comes up, and whoever has the fire's key can shut it off.
--   3 il buio      only slices of it: an eye in the air, a breath, a bite. The
--                  torch makes it show, the frost keeps it: both, and it is open.
--   4 la macchina  it wants back into the breach. Held with the rope while seven
--                  arms light one by one, the last with Dado; then the machine
--                  fires, once, and nails it there.
--
-- Everything it does is said before it lands (mostro.luau draws it). Whoever
-- dies comes back in the part they were in; the fight waits for them.
local A = require("./arnesi")
local B = require("./nodi")
local L = require("./layout")
local S = require("./stato")
local D = require("./dado")
local C = require("./scarti")
local R = require("./stanze")
local O = {}
for _, n in { "segmento", "punta", "occhio", "palpebra", "fauci", "nocciolo", "zona_tonda", "zona_piena" } do core.register_model("laboratorio:" .. n, n .. ".gltf") end

local G, FLOOR = L.G, L.G + 1
local MX, MZ = 0.5, 114.5
local PART = 230                          -- what each part of it takes, for one player
O.part = 0                                -- 0 not yet, 1..4, 5 beaten
local x, y, z, yaw = MX, 27.5, MZ, 0.0    -- its middle
local gx, gy, gz, pace = MX, 27.5, MZ, 3.0   -- where it goes
local hp, most, crowd = 0.0, 0.0, 1
local clip, clip_left = "", 0.0
local open_until, shown = 0.0, 1.0
local since, attacks = 0.0, 0             -- since this part began; how many since it was last open
local alone = 0.0
type Later = { at: number, fn: () -> () }
local later: { Later } = {}
local function after(s: number, fn: () -> ()) table.insert(later, { at = A.clock + s, fn = fn }) end
local function open(): boolean return A.clock < open_until end
local function act(name: string, s: number) clip, clip_left = name, s end
local function opens(s: number)
    if open_until < A.clock then A.sound("nocciolo", x, y, z) end
    open_until = math.max(open_until, A.clock + s)
    attacks = 0
    act("hurt", 0.6)
end
local function inside(p: number): (number?, number, number)
    local px, py, pz = core.player_pos(p)
    if px == nil or (px - MX) ^ 2 + (pz - MZ) ^ 2 > 23.4 ^ 2 or A.players[p].looking > 0 then return nil, 0, 0 end
    return px, py, pz
end
local function someone(): (number, number, number, number)
    local list = {}
    for p, s in A.players do if inside(p) and A.clock >= s.grace then table.insert(list, p) end end
    if #list == 0 then return 0, 0, 0, 0 end
    local p = list[math.random(#list)]
    local px, py, pz = inside(p)
    return p, px :: number, py, pz
end
-- Which way each of them is going: a spike comes up where they will be.
local went: { [number]: { number } } = {}
local function goes(dt: number)
    for p in A.players do
        local px, py, pz = core.player_pos(p)
        if px == nil then continue end
        local w = went[p] or { px, pz, 0, 0 }
        went[p] = w
        local k = math.min(1, dt * 6)
        w[3] += ((px - w[1]) / dt - w[3]) * k
        w[4] += ((pz - w[2]) / dt - w[4]) * k
        w[1], w[2] = px, pz
        if math.abs(w[3]) > 12 or math.abs(w[4]) > 12 then w[3], w[4] = 0, 0 end
    end
end

-- ------------------------------------------------------------------- the room
local function lamps(on: boolean)
    for _, c in L.cells.luci do
        if L.at(c[1], c[2], c[3]) == B.lampada then core.set_block(c[1], c[2], c[3], if on then B.lampada else B.lamp_off) end
    end
    for i = 1, L.ARMS do
        for _, q in { 8, 13 } do
            local a = i / L.ARMS * 2 * math.pi - math.pi / 2 + (if q == 8 then 0.3 else 0)
            local lx, lz = math.floor(L.CX + math.cos(a) * q + 0.5), math.floor(L.CZ + math.sin(a) * q + 0.5)
            if core.get_block(lx, G, lz) ~= 0 then core.set_block(lx, G, lz, if on then L.at(lx, G, lz) else B.lamp_off) end
        end
    end
    A.tell(0, "buio", if on then 0 else 1)
end
local floor = { true, true, true }
local function falls(n: number, warn: number)
    L.set("anello" .. n, B.anello_rosso)
    A.tell(0, "anello", n, warn)
    A.sound("avviso", MX, 22, MZ)
    after(warn, function()
        floor[n] = false
        L.set("anello" .. n, 0)
        if n == 2 then for i = 1, 9 do L.set("schermo" .. i, 0) end end
        A.sound("crollo", MX, 20, MZ)
        A.tell(0, "scossa", 1)
        A.tell(0, "crolla", n)
    end)
end
local levels: { [number]: { { number } } } = {}
local lava = 6                            -- how high it stands: 6 is none
local function lava_to(to: number)
    while lava ~= to do
        local up = to > lava
        local at = if up then lava + 1 else lava
        local list = levels[at]
        if list == nil then
            list = {}
            for bx = L.CX - 23, L.CX + 23 do
                for bz = L.CZ - 23, L.CZ + 23 do
                    if (bx - L.CX) ^ 2 + (bz - L.CZ) ^ 2 < (L.R + 0.5) ^ 2 and L.at(bx, at, bz) == 0 then table.insert(list, { bx, bz }) end
                end
            end
            levels[at] = list
        end
        for _, c in list do
            local now = core.get_block(c[1], at, c[2])
            if up and now == 0 then core.set_block(c[1], at, c[2], B.lava) elseif not up and now == B.lava then core.set_block(c[1], at, c[2], 0) end
        end
        lava = if up then at else at - 1
        return
    end
end
local function valves(): number
    local n = 0
    for _, v in L.VALVES do if core.get_block(v[1], v[2], v[3]) == B.valve_open then n += 1 end end
    return n
end

-- The tentacles it plants: a column to climb, with a knot to cut.
local plants: { { hp: number, back: number } } = {}
local KNOT = 23.0
local function plant_cells(i: number, b: number)
    local q = L.PLANTS[i]
    for by = L.PIT + 1, L.GAL + 1 do
        for _, d in { { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
            local bx, bz = q.x + d[1], q.z + d[2]
            local now = core.get_block(bx, by, bz)
            if b ~= 0 and (now == 0 or now == B.lava) or b == 0 and now == B.appiglio then core.set_block(bx, by, bz, if b == 0 and by <= lava then B.lava else b) end
        end
    end
end
local function plants_it(i: number)
    plants[i] = { hp = 60 * crowd, back = 0 }
    plant_cells(i, B.appiglio)
    A.tell(0, "pianta", i, 1)
    A.sound("pianta", L.PLANTS[i].x, 24, L.PLANTS[i].z)
end
local function unplants()
    for i in plants do
        plant_cells(i, 0)
        A.tell(0, "pianta", i, 0)
    end
    plants = {}
end

-- ---------------------------------------------------------------- what it does
local function ground(px: number, py: number, pz: number): number
    local _, _, _, d = core.raycast(px, py + 0.5, pz, 0, -1, 0, 12)
    return if d then py + 0.5 - d else py
end
-- Three spikes, one after the other, each where somebody is going.
local function spikes()
    act("summon", 1.2)
    for k = 0, 2 do
        after(k * 0.5, function()
            local p, px, py, pz = someone()
            if p == 0 then return end
            local w = went[p] or { 0, 0, 0, 0 }
            px += math.clamp(w[3], -6, 6) * 0.45
            pz += math.clamp(w[4], -6, 6) * 0.45
            local fy = ground(px, py, pz)
            A.tell(0, "spunta", px, fy, pz, 0.85)
            after(0.85, function()
                A.sound("spuntone", px, fy, pz)
                for q in A.players do
                    local ax, ay, az = core.player_pos(q)
                    if ax and (ax - px) ^ 2 + (az - pz) ^ 2 < 1.75 ^ 2 and ay > fy - 1 and ay < fy + 2.4 then A.hurts(q, 4, 0, 0, 1) end
                end
                local dx, dy, dz = D.place()
                if D.up() and (dx - px) ^ 2 + (dz - pz) ^ 2 < 1.7 ^ 2 and math.abs(dy - fy) < 2 then D.hit(dx - px, dz - pz) end
            end)
        end)
    end
end
-- A tentacle round the room, at the ankles (jump) or at the head (crouch).
local sweep = { on = false, a = 0.0, to = 0.0, v = 0.0, high = false, hit = {} :: { [number]: boolean } }
local function sweeps()
    local p, px, _, pz = someone()
    if p == 0 then return end
    local way = if math.random() < 0.5 then 1 else -1
    local a = math.atan2(pz - MZ, px - MX) - way * 1.3
    local high = math.random() < 0.45
    act("attack", 2.4)
    A.tell(0, "spazza", a, a + way * 2.7, 1.1, 1.15, if high then 1 else 0)
    A.sound("tentacolo", MX, 23, MZ)
    after(1.1, function()
        sweep = { on = true, a = a, to = a + way * 2.7, v = way * 2.7 / 1.15, high = high, hit = {} }
    end)
end
local function sweeping(dt: number)
    if not sweep.on then return end
    local was = sweep.a
    sweep.a += sweep.v * dt
    local function under(ax: number, az: number): boolean
        local r = math.sqrt((ax - MX) ^ 2 + (az - MZ) ^ 2)
        if r < 5.5 or r > 20 then return false end
        local at = math.atan2(az - MZ, ax - MX)
        local d = (at - was + math.pi) % (2 * math.pi) - math.pi
        return if sweep.v > 0 then d >= -0.04 and d <= sweep.a - was + 0.04 else d <= 0.04 and d >= sweep.a - was - 0.04
    end
    for p in A.players do
        local ax, ay, az = core.player_pos(p)
        if ax == nil or sweep.hit[p] or not under(ax, az) then continue end
        local over = ay - FLOOR
        local struck = if sweep.high then over > -0.5 and over < 2.6 and not core.player_crouching(p) else over > -1 and over < 0.75
        if struck then
            sweep.hit[p] = true
            local s = if sweep.v > 0 then 1 else -1
            A.hurts(p, 4, -math.sin(sweep.a) * s, math.cos(sweep.a) * s, 9)
        end
    end
    if D.up() and not sweep.hit[-1] then
        local dx, dy, dz = D.place()
        if math.abs(dy - FLOOR) < 1.5 and under(dx, dz) then
            sweep.hit[-1] = true
            if math.random() < 0.5 then D.hit(-math.sin(sweep.a), math.cos(sweep.a)) end
        end
    end
    if (sweep.to - sweep.a) * sweep.v <= 0 then sweep.on = false end
end
-- A cut of light across the room; a plate stands in its way, once.
local ray = { on = false, t = 0.0, ax = 0.0, ay = 0.0, az = 0.0, bx = 0.0, by = 0.0, bz = 0.0 }
local RAY = 1.5
local function bends(bx: number, by: number, bz: number)
    for i = 1, 9 do
        for _, c in L.cells["schermo" .. i] or {} do
            if c[1] == bx and c[2] == by and c[3] == bz then
                after(0.7, function()
                    for _, e in L.cells["schermo" .. i] do core.set_block(e[1], e[2], e[3], if e[2] == FLOOR and floor[2] then B.braccio_rotto else 0) end
                    A.sound("rotto", bx, by, bz)
                end)
                return
            end
        end
    end
end
local function rays()
    local p, px, py, pz = someone()
    if p == 0 then return end
    local dx, dz = px - x, pz - z
    local l = math.max(math.sqrt(dx * dx + dz * dz), 0.5)
    local wide = 5.5
    local s = if math.random() < 0.5 then 1 else -1
    ray.ax, ray.ay, ray.az = px - dz / l * wide * s, py + 0.6, pz + dx / l * wide * s
    ray.bx, ray.by, ray.bz = px + dz / l * wide * s, py + 0.6, pz - dx / l * wide * s
    act("laser", 1.2 + RAY)
    A.sound("carica", x, y, z)
    A.tell(0, "raggio", 1.2, RAY, ray.ax, ray.ay, ray.az, ray.bx, ray.by, ray.bz)
    after(1.2, function()
        ray.on, ray.t = true, 0
        A.sound("raggio", x, y, z)
    end)
end
local bent: { [number]: boolean } = {}
local function raying(dt: number)
    if not ray.on then return end
    ray.t += dt
    local k = math.min(1, ray.t / RAY)
    local tx, ty, tz = ray.ax + (ray.bx - ray.ax) * k, ray.ay + (ray.by - ray.ay) * k, ray.az + (ray.bz - ray.az) * k
    local dx, dy, dz = tx - x, ty - y, tz - z
    local l = math.sqrt(dx * dx + dy * dy + dz * dz)
    dx, dy, dz = dx / l, dy / l, dz / l
    -- From in front of it: the breach's own ring does not stop it.
    local ox, oy, oz = x + dx * 2, y + dy * 2, z + dz * 2
    local cx, cy, cz, far = core.raycast(ox, oy, oz, dx, dy, dz, 50)
    if cx and core.get_block(cx, cy, cz) == B.schermo_braccio and not bent[cx * 100 + cz] then
        bent[cx * 100 + cz] = true
        bends(cx, cy, cz)
    end
    for p in A.players do
        local ax, ay, az = core.player_pos(p)
        if ax then
            local d, along = A.near_line(ox, oy, oz, dx, dy, dz, ax, ay + 0.8, az)
            if d < 0.85 and along > 0 and along < (far or 50) + 0.4 then A.hurts(p, 5, dx, dz, 3) end
        end
    end
    if D.up() then
        local ax, ay, az = D.place()
        local d, along = A.near_line(ox, oy, oz, dx, dy, dz, ax, ay + 0.7, az)
        if d < 0.7 and along > 0 and along < (far or 50) and math.random() < 0.12 then D.hit(dx, dz) end
    end
    if k >= 1 then
        ray.on = false
        bent = {}
    end
end
-- What it throws.
type Orb = { id: number, x: number, y: number, z: number, vx: number, vy: number, vz: number, t: number, through: number }
local orbs: { Orb } = {}
local orb_id = 0
local gens = { 1, 1 }
local function breaks(n: number)
    local g = L.GENS[n]
    gens[n] = 0
    A.sound("generatore", g.x, g.y, g.z)
    A.sound("rotto", g.x, g.y, g.z)
    A.tell(0, "generatore", n, 0)
    A.tell(0, "scossa", 0.6)
    L.set("generatore" .. n, 0)
    D.says(if gens[1] + gens[2] > 0 then "Uno. Ne resta un altro, dalla parte opposta." else "Zero generatori. Zero gabbia. Forse era meglio la gabbia.", true)
end
-- Pulled out by hand, by whoever went in there through their own portals.
table.insert(R.used, function(_: number, id: number, bx: number, _: number, _: number): boolean
    if id ~= B.generator then return false end
    for n, g in L.GENS do if gens[n] > 0 and O.part == 1 and math.abs(bx - g.x) < 3 then breaks(n) end end
    return true
end)
-- The valves in the pit, shut by hand: with all three the lava goes down.
table.insert(R.used, function(_: number, id: number, bx: number, by: number, bz: number): boolean
    if id ~= B.valve_open or by > L.G - 6 then return false end
    core.set_block(bx, by, bz, B.valve_shut)
    A.sound("leva", bx, by, bz)
    return true
end)
local function orb_said(o: Orb) A.tell(0, "sfera", o.id, o.x, o.y, o.z, o.vx, o.vy, o.vz) end
local function throws()
    local p, px, py, pz = someone()
    if p == 0 then return end
    -- At Dado, one time in four: he sees to it.
    if D.up() and math.random() < 0.25 then
        local dx, dy, dz = D.place()
        px, py, pz = dx, dy, dz
    end
    orb_id += 1
    local fx, fz = math.sin(yaw), -math.cos(yaw)
    local sx, sy, sz = x + fx * 2.2, y - 0.4, z + fz * 2.2
    local dx, dy, dz = px - sx, py + 0.9 - sy, pz - sz
    local l = math.max(math.sqrt(dx * dx + dy * dy + dz * dz), 0.1)
    local v = 11
    local o: Orb = { id = orb_id, x = sx, y = sy, z = sz, vx = dx / l * v, vy = dy / l * v, vz = dz / l * v, t = 0, through = 0 }
    table.insert(orbs, o)
    act("shoot", 0.8)
    core.play_sound("lab_core:ospite_throw", sx, sy, sz)
    orb_said(o)
end
local function flies(dt: number)
    for i = #orbs, 1, -1 do
        local o = orbs[i]
        o.t += dt
        o.through -= dt
        -- Out of a portal, near a generator: drawn to it.
        for n, g in L.GENS do
            if gens[n] > 0 and math.abs(o.x - g.x) < 3.4 and math.abs(o.z - g.z) < 11 then
                local dx, dy, dz = g.x + 0.5 - o.x, g.y + 1 - o.y, g.z + 0.5 - o.z
                local l = math.max(math.sqrt(dx * dx + dy * dy + dz * dz), 0.1)
                local k = math.min(1, dt * 5)
                o.vx += (dx / l * 11 - o.vx) * k; o.vy += (dy / l * 11 - o.vy) * k; o.vz += (dz / l * 11 - o.vz) * k
                orb_said(o)
            end
        end
        local nx, ny, nz = o.x + o.vx * dt, o.y + o.vy * dt, o.z + o.vz * dt
        local gone = o.t > 7
        local tx, ty, tz, ux, uy, uz = A.through(o.x, o.y, o.z, nx, ny, nz)
        if tx and o.through <= 0 then
            o.x, o.y, o.z, o.vx, o.vy, o.vz = tx, ty, tz, ux / dt, uy / dt, uz / dt
            o.t, o.through = 0, 0.2
            A.sound("portale", tx, ty, tz)
            orb_said(o)
            continue
        end
        local b = core.get_block(math.floor(nx), math.floor(ny), math.floor(nz))
        if core.node_solid(b) and b ~= B.breach and b ~= B.shell_low and b ~= B.shell_high then
            gone = true
            for n, g in L.GENS do
                if gens[n] > 0 and b == B.generator and math.abs(nx - g.x) < 3 then
                    breaks(n)
                end
            end
        else o.x, o.y, o.z = nx, ny, nz end
        if not gone and o.t > 0.15 then
            for p in A.players do
                local px, py, pz = core.player_pos(p)
                if px and (px - nx) ^ 2 + (pz - nz) ^ 2 < 0.95 ^ 2 and ny > py - 0.3 and ny < py + 2.1 then
                    A.hurts(p, 3, o.vx / 11, o.vz / 11, 4)
                    gone = true
                    break
                end
            end
            local dx, dy, dz = D.place()
            if D.up() and (dx - nx) ^ 2 + (dz - nz) ^ 2 < 0.9 and math.abs(dy + 0.7 - ny) < 1.1 then
                D.hit(o.vx, o.vz)
                gone = true
            end
        end
        if gone then
            A.tell(0, "schizza", o.id, o.x, o.y, o.z)
            core.play_sound("lab_core:ospite_splash", o.x, o.y, o.z)
            table.remove(orbs, i)
        end
    end
end

-- -------------------------------------------------------------------- the parts
local next_do, wave, waves = 0.0, 0.0, 0
local warm = false                        -- the lava has gone up
local eye = { does = "", t = 0.0, x = 0.0, y = 0.0, z = 0.0, dx = 0.0, dz = 0.0, mx = 0.0, my = 0.0, mz = 0.0, shown = 0.0, cold = 0.0 }
local arms, holds, nailed = 0, 0.0, false -- the last part's
local TITLE = { "La gabbia", "Il crollo", "Il buio", "La macchina" }

-- The platform: the floor that has fallen comes back as the plates kept down in
-- the pit, up through where the lava was, with whoever is down there on them.
-- Drawn by mostro.luau; what bears them is a layer nobody sees, a step under
-- its top, and a push at a time keeps them level with it.
local lift = { on = false, t = 0.0, mask = 0, layer = 0, push = 0.0, say = 0.0, drain = 0.0, rings = {} :: { { number } } }
local function bears(at: number)
    if at == lift.layer then return end
    for _, c in lift.rings do
        if lift.layer > L.PIT and core.get_block(c[1], lift.layer, c[2]) == B.sostegno then core.set_block(c[1], lift.layer, c[2], 0) end
        if at > L.PIT then
            local now = core.get_block(c[1], at, c[2])
            if now == 0 or now == B.lava then core.set_block(c[1], at, c[2], B.sostegno) end
        end
    end
    lift.layer = at
end
local function on_plate(px: number, pz: number): boolean
    local r = math.sqrt((px - MX) ^ 2 + (pz - MZ) ^ 2)
    local n = if r < 11 then 1 elseif r < 16 then 2 else 3
    return r > L.DAIS - 0.4 and bit32.band(lift.mask, bit32.lshift(1, n - 1)) ~= 0
end
local function lifts()
    if floor[1] and floor[2] and floor[3] then return end
    unplants()
    lift.on, lift.t, lift.mask, lift.layer, lift.push, lift.say, lift.drain, lift.rings = true, 0, 0, 0, 0, 0, 0, {}
    for n = 1, 3 do
        if floor[n] then continue end
        lift.mask += bit32.lshift(1, n - 1)
        for _, c in L.cells["anello" .. n] do if c[2] == G then table.insert(lift.rings, { c[1], c[3] }) end end
    end
    for k = 0, 1 do after(k * 1.5, function() A.sound("allarme", MX, 24, MZ) end) end
    after(L.LIFT.waits, function()
        A.sound("piattaforma", MX, 16, MZ)
        A.tell(0, "scossa", 0.5)
    end)
    D.says("Mando su la piattaforma di riserva. Chi è giù si tenga: sale anche lui.", true)
end
local function unlifts()
    if not lift.on then return end
    bears(0)
    lift.on = false
    A.tell(0, "piatto", 0, 0)
end
-- True when it is up and locked.
local function lifting(dt: number): boolean
    lift.t += dt
    lift.push -= dt; lift.say -= dt; lift.drain -= dt
    if lift.drain <= 0 and lava > 6 then
        lift.drain = 0.12
        lava_to(6)
    end
    local top = L.lift(lift.t)
    if lift.say <= 0 then
        lift.say = 0.2
        A.tell(0, "piatto", lift.mask, lift.t)
    end
    if lift.t < L.LIFT.waits then return false end
    bears(math.floor(top - 1.35))
    if lift.push <= 0 then
        lift.push = 0.1
        for p, s in A.players do
            local px, py, pz = inside(p)
            s.grace = math.max(s.grace, A.clock + 0.5)
            if px and py < top + 0.25 and on_plate(px, pz) then
                core.player_launch(p, 0, math.clamp(3.3 + (top + 0.12 - py) * 4, 1, 9), 0, 0.6, true)
            end
        end
    end
    if D.up() then
        local dx, dy, dz = D.place()
        if dy < top and dy < FLOOR - 0.5 and on_plate(dx, dz) then D.moves(dx, top, dz) end
    end
    return lift.t >= L.LIFT.waits + L.LIFT.takes
end
local function clears()
    unlifts()
    for _, o in orbs do A.tell(0, "schizza", o.id, o.x, o.y, o.z) end
    orbs, later = {}, {}
    sweep.on, ray.on, open_until, attacks = false, false, 0, 0
    A.tell(0, "sgombra")
    C.clear()
end
-- The room as a part finds it.
local function room(n: number)
    lamps(n ~= 3)
    if n == 1 then
        gens = { 1, 1 }
        for i = 1, 2 do L.back("generatore" .. i) end
        L.back("bianchi")
    end
    if n ~= 2 then
        unplants()
        for k = 1, 3 do
            if not floor[k] or n == 1 then
                floor[k] = true
                L.back("anello" .. k)
            end
        end
        for i = 1, 9 do L.back("schermo" .. i) end
        while lava > 6 do lava_to(6) end
        for p in A.players do
            local px, py, pz = inside(p)
            if px and py < FLOOR and on_plate(px, pz) then      -- (come up with the platform: where they are)
                core.player_place(p, px, FLOOR + 0.05, pz)
            elseif px and py < G then
                local l = math.max(math.sqrt((px - MX) ^ 2 + (pz - MZ) ^ 2), 0.1)
                core.player_place(p, MX + (px - MX) / l * 14, FLOOR + 0.2, MZ + (pz - MZ) / l * 14)
            end
        end
    end
    if n >= 2 then
        gens = { 0, 0 }
        for i = 1, 2 do L.set("generatore" .. i, 0) end
        for p in A.players do
            A.close(p)
            -- Nobody is left behind a net without a way out.
            local px, _, pz = core.player_pos(p)
            if px and math.abs(px - MX) > 22.5 and math.abs(pz - MZ) < 6 then core.player_place(p, MX + (if px > MX then 16 else -16), FLOOR + 0.2, MZ) end
        end
        L.set("bianchi", 0)
    end
    for _, v in L.VALVES do core.set_block(v[1], v[2], v[3], B.valve_open) end
    for i = 1, L.ARMS do
        L.set("luce" .. i, B.braccio_luce)
        L.set("presa" .. i, B.presa)
    end
end
local function begins(n: number)
    clears()
    O.part, since, next_do, wave, waves = n, 0, A.clock + 3, A.clock + 9, 0
    S.set("parte", tostring(n))
    room(n)
    shown, warm, arms, holds, nailed = 1, false, 0, 0, false
    eye.does, eye.shown, eye.cold = "", 0, 0
    crowd = 1 + 0.5 * math.max(0, A.count() - 1)
    for p in A.players do A.give_all(p) end      -- no part of it can be done without its tool
    most = PART * 4 * crowd
    hp = PART * (5 - n) * crowd
    A.tell(0, "parte", n, TITLE[n])
    x, y, z = MX, 27.5, MZ
    gx, gy, gz = x, y, z
    A.tell(0, "gabbia", if n == 1 then 1 else 0)
    if n == 1 then
        D.says("Quello non l'ho assunto io.", true)
        after(3.4, function() D.says("La gabbia prende corrente dai due generatori. Pistola dei portali: attraverso la rete si spara.", true) end)
    elseif n == 2 then
        D.says("Il pavimento è a tre anelli. Quando è rosso, è già tardi.", true)
        after(2, function() falls(1, 3) end)
        after(14, function()
            D.says("L'anello di mezzo. Verso il muro.", true)
            falls(2, 3)
        end)
        after(28, function()
            D.says("Anche quello fuori. Le scale, la corda, i tentacoli: tutto quello che sale.", true)
            falls(3, 3.6)
            for i = 1, 3 do after(0.6 * i, function() plants_it(i) end) end
        end)
        after(35, function() warm = true end)
    elseif n == 3 then
        D.says("Piattaforma agganciata. La luce no. La luce era sua.", true)
        A.sound("spegne", MX, 26, MZ)
    else
        for _, s in A.players do s.coil, s.hooked = false, 0 end
        D.says("Vuole tornare di là. Se torna, impara. La corda lo tiene, ma ci vuole la scossa.", true)
        after(4.2, function() D.says("Tre bracci non sono mai partiti. Le bobine però sono buone. Montane una sul rampino!", true) end)
        A.sound("macchina", MX, 26, MZ)
    end
end

local door, shut = 0.0, 0                 -- the way in from the study: 0 open, -1 shut
local function dies()
    clears()
    shut = 0
    R.want("porta3", 0)
    O.part = 5
    S.set("vinto", "1")
    S.set("parte", "")
    A.tell(0, "muore", x, y, z)
    A.sound("urlo", x, y, z)
    after(2.4, function()
        A.sound("spegne", MX, 26, MZ)
        for i = 1, L.ARMS do
            L.set("luce" .. i, B.braccio_luce)
            L.set("presa" .. i, B.presa)
        end
        lamps(false)
        A.tell(0, "buio", 0.55)
        A.tell(0, "scossa", 1)
        D.says("Sette su dieci. Reggeva una volta sola. Era questa.", true)
    end)
end
-- So much off its life; the part ends when its share of it is gone.
local function takes(damage: number)
    hp -= damage
    A.tell(0, "colpo", 1)
    if clip_left <= 0 then act("hurt", 0.4) end
    local least = most / 4 * (4 - O.part)
    if hp > least then return end
    hp = least
    if O.part == 4 then return dies() end
    local n = O.part + 1
    A.sound("urlo", x, y, z)
    A.tell(0, "scossa", 0.8)
    clears()
    O.part = -n                          -- between two parts: it reels, nobody is struck
    since = 0
    if n == 3 then lifts() end
end
-- Dado's shot at the core from there, if it is open and in sight: where it lands.
function O.strikes(sx: number, sy: number, sz: number, damage: number): (number?, number, number)
    if O.part < 1 or O.part > 4 or not open() or shown < 0.5 then return nil, 0, 0 end
    local cx, cy, cz = x + math.sin(yaw) * 2.7, y - 0.2, z - math.cos(yaw) * 2.7
    local dx, dy, dz = cx - sx, cy - sy, cz - sz
    local l = math.max(math.sqrt(dx * dx + dy * dy + dz * dz), 0.1)
    local _, _, _, wall = core.raycast(sx, sy, sz, dx / l, dy / l, dz / l, l)
    if wall and wall < l - 2.5 then return nil, 0, 0 end
    takes(damage)
    return cx, cy, cz
end
-- One of the things it throws, near there and not come through a portal: gone, and where it was.
function O.fends(px: number, py: number, pz: number, far: number): (number?, number, number)
    for i, o in orbs do
        if o.t > 0.25 and (o.x - px) ^ 2 + (o.y - py) ^ 2 + (o.z - pz) ^ 2 < far ^ 2 and (px - o.x) * o.vx + (pz - o.z) * o.vz > 0 then
            table.remove(orbs, i)
            A.tell(0, "schizza", o.id, o.x, o.y, o.z)
            core.play_sound("lab_core:ospite_splash", o.x, o.y, o.z)
            return o.x, o.y, o.z
        end
    end
    return nil, 0, 0
end
-- What the core takes.
table.insert(A.shots, function(p: number, ox: number, oy: number, oz: number, dx: number, dy: number, dz: number, far: number, damage: number): boolean
    if O.part < 1 or O.part > 4 then return false end
    for i, t in plants do
        if t.hp > 0 then
            local q = L.PLANTS[i]
            local d, along = A.near_line(ox, oy, oz, dx, dy, dz, q.x + 0.5, KNOT, q.z + 0.5)
            if d < 1.15 and along > 0 and along < far + 1 then
                t.hp -= damage
                A.tell(0, "nodo", i)
                if t.hp <= 0 then
                    t.back = A.clock + 16
                    plant_cells(i, 0)
                    A.tell(0, "pianta", i, 0)
                    A.sound("ferita", q.x, KNOT, q.z)
                    opens(6.5)
                    D.says("Tagliato! Il nocciolo, adesso!", true)
                end
                return true
            end
        end
    end
    if shown < 0.5 then return false end
    local fx, fz = math.sin(yaw), -math.cos(yaw)
    local reach = if open() then 2.7 else 1.6
    local d, along = A.near_line(ox, oy, oz, dx, dy, dz, x + fx * reach, y - 0.2, z + fz * reach)
    if open() and d < 1.35 and along > 0 and along < far + 1.5 then
        takes(damage)
        return true
    end
    local e, on = A.near_line(ox, oy, oz, dx, dy, dz, x, y, z)
    if e < 2.6 and on > 0 and on < far + 1 then
        A.tell(p, "colpo", 0)
        return true
    end
    return false
end)

-- One thing after another, at whoever is there.
local function acts(list: { () -> () }, every: number, uncovers: boolean)
    if A.clock < next_do or open() or sweep.on or ray.on then return end
    if uncovers and attacks >= 3 then
        opens(5)
        next_do = A.clock + 5.6
        return
    end
    attacks += 1
    next_do = A.clock + every
    list[math.random(#list)]()
end
local function drops_some(n: number, per: number)
    if waves >= n or A.clock < wave or C.count() >= 3 then return end
    waves += 1
    wave = A.clock + 13
    for _ = 1, per do
        local a = math.random() * 2 * math.pi
        local r = if O.part == 2 and not floor[3] then 20.5 else 14
        local sx, sz = MX + math.cos(a) * r, MZ + math.sin(a) * r
        C.comes(sx, if r > 20 then L.GAL + 1 else FLOOR, sz)
    end
end

local rises, helped, jolt = 0.0, 0.0, 0.0
local PARTS = {} :: { (dt: number) -> () }
PARTS[1] = function(_: number)
    if gens[1] + gens[2] > 0 then
        gx, gy, gz = MX, 27.5, MZ
        if A.clock >= next_do then
            next_do = A.clock + (if since < 12 then 3.2 else 2.5)
            attacks += 1
            if attacks % 4 == 0 then spikes() else throws() end
        end
        drops_some(2, 1)
        return
    end
    if since > 0 and not warm then
        warm = true                       -- (here: the cage has gone)
        A.tell(0, "gabbia", 0)
        A.sound("urlo", x, y, z)
        A.tell(0, "scossa", 1)
        opens(7)
        next_do = A.clock + 8
        D.says("Solo il nocciolo. Quello d'oro. Il resto non c'è.", true)
    end
    local a = A.clock * 0.35
    gx, gy, gz = MX + math.cos(a) * 3.5, 25.6 + math.sin(A.clock * 0.7) * 0.8, MZ + math.sin(a) * 3.5
    acts({ sweeps, spikes, rays, throws, sweeps }, 3.4, true)
    drops_some(3, 1)
end
PARTS[2] = function(dt: number)
    local a = A.clock * 0.3
    local high = if floor[3] then 27 else 32
    gx, gy, gz = MX + math.cos(a) * 5, high + math.sin(A.clock * 0.6), MZ + math.sin(a) * 5
    acts(if floor[2] then { sweeps, spikes, rays } else { spikes, rays, throws, throws }, 3.3, floor[3])
    drops_some(3, 1)
    for i, t in plants do
        if t.hp <= 0 and A.clock > t.back then plants_it(i) end
    end
    rises -= dt
    if warm and rises <= 0 then
        local left = valves()
        rises = if left > 0 then 0.8 else 0.12
        lava_to(if left > 0 then 17 else 6)
        if left == 0 and lava <= 6 then
            warm = false
            opens(9)
            D.says("Senza calore si apre da sola. Nove secondi. Forse otto.", true)
        end
    end
    -- Whoever falls, he pulls up: once in a while, and only while he stands.
    if D.up() and not floor[2] and A.clock > helped then
        for p in A.players do
            local px, py, pz = inside(p)
            if px and py < G - 3 and py > lava + 1 and core.bag_count(p, "keys:inferno") == 0 then
                helped = A.clock + 14
                local dx, dy, dz = D.place()
                D.act("lancia")
                A.tell(0, "tira", D.id, p)
                D.says("Preso! La prossima volta avvisa.", true)
                after(0.35, function() core.player_place(p, dx + 0.8, dy + 0.2, dz) end)
                break
            end
        end
    end
end
PARTS[3] = function(dt: number)
    gx, gy, gz = x, y, z
    local both = eye.shown > A.clock and eye.cold > A.clock
    shown = if eye.shown > A.clock or open() then 1 else 0
    if both and not open() then
        opens(6.5)
        eye.does = "ferma"
        eye.shown, eye.cold = open_until, open_until
        D.says("Tutta intera! Per poco! Spara!", true)
    end
    eye.t -= dt
    if eye.does == "ferma" then
        if not open() then
            eye.does, eye.t = "via", 1.6
            A.tell(0, "sparisce")
        end
        return
    end
    if eye.t > 0 then return end
    if eye.does == "" or eye.does == "via" then
        local p, px, py, pz = someone()
        if p == 0 then
            eye.t = 0.5
            return
        end
        -- A slice of it, six or seven steps off, wherever there is room.
        for _ = 1, 8 do
            local a = math.random() * 2 * math.pi
            local ex, ez = px + math.cos(a) * 6.5, pz + math.sin(a) * 6.5
            local r = math.sqrt((ex - MX) ^ 2 + (ez - MZ) ^ 2)
            eye.x, eye.y, eye.z = ex, ground(px, py, pz) + 2.6, ez
            if r < 20 and r > 7 then break end
        end
        eye.does, eye.t = "occhio", 2.8
        eye.shown, eye.cold = 0, 0
        x, y, z = eye.x, eye.y + 0.4, eye.z
        A.tell(0, "occhio", eye.x, eye.y, eye.z, 2.8)
        A.sound("avviso", eye.x, eye.y, eye.z)
        if D.up() then core.mob_face(D.id, eye.x, eye.z) end
    elseif eye.does == "occhio" then
        local p, px, py, pz = someone()
        if p == 0 then px, py, pz = eye.x + 3, FLOOR, eye.z end
        local fy = ground(px, py, pz)
        eye.does, eye.t, eye.mx, eye.my, eye.mz = "fiato", 1.1, px, fy, pz
        core.play_sound("lab_core:ospite_breath", eye.x, eye.y, eye.z)
        A.tell(0, "fiato", eye.x, eye.y, eye.z, px, fy, pz, 1.1)
    elseif eye.does == "fiato" then
        eye.does, eye.t = "via", 2.0
        if eye.shown > A.clock or eye.cold > A.clock then
            eye.does, eye.t = "fiato", 0.3       -- held: it does not bite, and waits
            return
        end
        A.tell(0, "morso", eye.x, eye.y, eye.z, eye.mx, eye.my, eye.mz)
        A.sound("morso", eye.mx, eye.my + 1, eye.mz)
        for q in A.players do
            local ax, ay, az = core.player_pos(q)
            if ax and (ax - eye.mx) ^ 2 + (az - eye.mz) ^ 2 < 2.3 ^ 2 and math.abs(ay - eye.my) < 2.5 then
                local l = math.max(math.sqrt((eye.mx - eye.x) ^ 2 + (eye.mz - eye.z) ^ 2), 0.1)
                A.hurts(q, 6, (eye.mx - eye.x) / l, (eye.mz - eye.z) / l, 7)
            end
        end
        if D.up() then
            local dx, _, dz = D.place()
            if (dx - eye.mx) ^ 2 + (dz - eye.mz) ^ 2 < 2 ^ 2 then D.hit(eye.mx - eye.x, eye.mz - eye.z) end
        end
        drops_some(3, 1)
    end
end
table.insert(A.torches, function(p: number, ox: number, oy: number, oz: number, dx: number, dy: number, dz: number)
    if O.part ~= 3 or eye.does == "" or eye.does == "via" then return end
    local vx, vy, vz = eye.x - ox, eye.y - oy, eye.z - oz
    local l = math.sqrt(vx * vx + vy * vy + vz * vz)
    if l > 22 or (vx * dx + vy * dy + vz * dz) / math.max(l, 0.1) < 0.86 then return end
    eye.shown = A.clock + 7               -- time to change what is in hand
    A.tell(0, "svela", eye.x, eye.y, eye.z, 7)
    A.sound("ferita", eye.x, eye.y, eye.z)
    if eye.cold < A.clock then A.tell(p, "avviso", "La torcia la mostra. Il gelo la tiene ferma.") end
end)
table.insert(A.frosts, function(p: number, ox: number, oy: number, oz: number)
    if O.part ~= 3 or eye.does == "" or eye.does == "via" then return end
    if (eye.x - ox) ^ 2 + (eye.z - oz) ^ 2 > 10.5 ^ 2 then return end
    eye.cold = A.clock + 7
    A.tell(0, "gela", eye.x, eye.y, eye.z, 7)
    if eye.shown < A.clock then A.tell(p, "avviso", "Il gelo tiene ferma la fetta. La torcia la fa vedere tutta.") end
end)
A.words.aggancia = function(p: number, w: { string })
    local s = A.players[p]
    if w[2] ~= "1" then
        s.hooked = 0
        return
    end
    local px, py, pz = inside(p)
    if O.part ~= 4 or nailed or px == nil or core.held_item(p) ~= "lab:rope_gun" then return end
    local dx, dy, dz = core.player_look(p)
    if dx == nil then return end
    local d, along = A.near_line(px, py + A.EYE, pz, dx, dy, dz, x, y, z)
    if d < 4.5 and along > 0 then
        s.hooked = A.clock
        A.sound("tentacolo", x, y, z)
    end
end
PARTS[4] = function(dt: number)
    gx, gy, gz = MX, 27.5, MZ
    if nailed then
        open_until = A.clock + 1
        return
    end
    local n = 0                           -- how many ropes give it the shock: those with a coil on the gun
    for p, s in A.players do
        local px, py, pz = inside(p)
        if px and not s.coil then
            for _, i in L.COILS do
                local cx, cz = L.arm(i, L.COIL_R)
                if (px - cx) ^ 2 + (pz - cz) ^ 2 < 1.7 ^ 2 and math.abs(py - FLOOR) < 2.5 then
                    s.coil = true
                    A.sound("ripara", cx, FLOOR + 1, cz)
                    A.sound("preso", cx, FLOOR + 1, cz)
                    A.tell(p, "avviso", "Bobina montata sul rampino. Adesso la corda dà la scossa.")
                    break
                end
            end
        end
        A.tell(p, "bobina", if s.coil then 1 else 0)
        if s.hooked > 0 then
            if px and core.held_item(p) == "lab:rope_gun" then n += if s.coil then 1 else 0 else s.hooked = 0 end
        end
    end
    -- What it takes, a shock after another: each makes it a little more of this side, until an arm can hold it.
    if n > 0 and A.clock >= jolt then
        jolt = A.clock + 0.8
        A.sound("scarica", x, y, z)
    end
    local stuck = arms == 6 and not D.up()
    if n > 0 and not (stuck and holds > 0.92) then holds += dt / 5.5 * (0.7 + 0.3 * n)
    elseif n == 0 then holds = math.max(0, holds - dt / 9) end
    gx, gy = MX + math.sin(A.clock * 9) * (if n > 0 then 0.5 else 0), 27.5 + math.sin(A.clock * 7) * (if n > 0 then 0.35 else 0)
    A.tell(0, "bracci", arms, holds, n)
    for p, s in A.players do A.tell(0, "gancio", p, if s.hooked <= 0 then 0 elseif s.coil then 2 else 1) end
    if holds >= 1 then
        holds = 0
        arms += 1
        L.set("luce" .. arms, B.braccio_acceso)
        L.set("presa" .. arms, B.presa_accesa)
        A.sound("braccio", L.arm(arms, 16), 24, 114)
        A.tell(0, "braccio", arms)
        if arms == 6 then D.says("Il settimo non fa contatto. Lo tengo io. Voi tenete lui.", true) end
        if arms == 7 then
            nailed = true
            later = {}
            sweep.on, ray.on = false, false
            C.clear()
            for _, s in A.players do s.hooked = 0 end
            A.sound("macchina", MX, 26, MZ)
            A.tell(0, "inchioda")
            A.tell(0, "scossa", 1)
            for p in A.players do A.tell(0, "gancio", p, 0) end
            after(1.4, function()
                opens(1)
                D.says("Inchiodato! Finitelo prima che finisca la corrente!", true)
            end)
            open_until = 0
            return
        end
    end
    acts({ sweeps, spikes, rays, spikes }, if n > 0 then 3.6 else 4.4, false)
    drops_some(3, 1)
end

-- Where Dado stands, part by part.
D.job = function(_: number): (number?, number, number, string)
    local dx, dy, dz = D.place()
    if S.is("vinto") then
        -- He keeps the light on: with them as far as the gallery's edge, and not a step out on the road.
        local q = A.nearest(dx, dy, dz)
        local _, _, qz = core.player_pos(q)
        if qz and qz > 136 then return -6.5, L.GAL + 1, 133.5, "" end
    end
    if O.part < 1 or O.part > 4 then return nil, 0, 0, "" end
    if O.part == 4 then
        local ax, az = L.arm(7, 14.7)
        return ax, FLOOR, az, if arms >= 6 then "regge" else ""
    elseif O.part == 2 and not floor[2] then
        local ax, az = L.arm(3, 20.4)
        return ax, L.GAL + 1, az, ""
    end
    local p = A.nearest(dx, dy, dz)
    local px, _, pz = core.player_pos(p)
    if px == nil then return nil, 0, 0, "" end
    -- By them, but not where they are: a step to the side, away from it.
    local l = math.max(math.sqrt((px - MX) ^ 2 + (pz - MZ) ^ 2), 0.1)
    local r = math.clamp(l + 1.5, 13, 19)
    local a = math.atan2(pz - MZ, px - MX) + 0.24
    return MX + math.cos(a) * r, FLOOR, MZ + math.sin(a) * r, if O.part == 3 then "lampada" else ""
end

-- --------------------------------------------------------------------- its time
local waits = 0.0
local begun = false
local into = 1
-- The alarm, the lamps gone, and it comes out of the breach already striking.
local function arrives(n: number)
    begun, into = true, n
    waits = 7.2
    O.part = -1
    since = 0
    shut = -1
    R.want("porta3", -1)
    for k = 0, 3 do after(k * 1.5, function() A.sound("allarme", MX, 30, MZ) end) end
    A.tell(0, "allarme", 6)
    A.tell(0, "avviso", "ALLARME. Qualcosa sta passando dalla breccia.")
    lamps(false)
    after(1.6, function()
        A.tell(0, "arriva", L.BREACH.x, L.BREACH.y, L.BREACH.z)
        core.play_sound("lab_core:ospite_arrive", L.BREACH.x, L.BREACH.y, L.BREACH.z)
    end)
    after(4.5, function()
        A.tell(0, "scossa", 1)
        A.sound("urlo", MX, 27, MZ)
        spikes()
    end)
    after(6, function() lamps(true) end)
end
function O.from(n: number)
    clears()
    room(n)
    arrives(n)
end
function O.stops()
    clears()
    if shut ~= 0 then
        shut = 0
        R.want("porta3", 0)
    end
    O.part, begun = 0, false
    A.tell(0, "via")
    room(1)
    if S.is("vinto") then lamps(false) end
end
-- How it stands, for whoever has to say what to do (guida.luau).
function O.view()
    local fx, fz = math.sin(yaw), -math.cos(yaw)
    return { part = O.part, open = open(), gens = gens, floor = floor, warm = warm, plants = plants, eye = eye, arms = arms, nailed = nailed,
             x = x + fx * 2.2, y = y, z = z + fz * 2.2 }
end
function O.nobody()
    if O.part ~= 0 then O.stops() end
end
A.home = function(_: number): (number, number, number)
    if O.part ~= 0 and O.part < 5 then
        if not floor[3] then return MX, L.GAL + 1, MZ - 20.4 end
        return MX, FLOOR, 95.5
    elseif O.part == 5 and not S.is("fuori") then return 2.5, L.GAL + 1, 133.5 end
    return 0.5, FLOOR, 2.5
end

function O.step(dt: number)
    goes(dt)
    for i = #later, 1, -1 do
        local l = later[i]
        if l and A.clock >= l.at then
            table.remove(later, i)
            l.fn()
        end
    end
    if O.part == 5 then return end
    if O.part == 0 then
        if S.is("vinto") or not S.is("nastro") then return end
        for p in A.players do
            local px, _, pz = inside(p)
            if px and pz > 94.5 then
                local n = math.clamp(tonumber(S.get("parte")) or 0, 0, 4)
                if n > 1 then O.from(n) else arrives(1) end
                break
            end
        end
        return
    end
    since += dt
    clip_left -= dt
    if clip_left <= 0 then clip = "" end
    if O.part == -1 then
        if since >= 3.5 then A.tell(0, "osp", x, y, z, yaw, 0, 1, if since < 6 then "arrive" else "", hp, most, 0) end
        if since >= waits then
            begins(into)
            next_do = A.clock + 0.8
        end
        return
    elseif O.part < 0 then
        gx, gy, gz = MX, 27.5, MZ
        if lift.on then
            if lifting(dt) then
                begins(-O.part)
                A.sound("portone_botto", MX, FLOOR, MZ)
                A.tell(0, "scossa", 1)
                A.tell(0, "agganciata")
            end
        elseif since > 3.2 then begins(-O.part) end
    end
    -- The door is shut behind them, and opens for whoever comes up to it from outside.
    door -= dt
    if door <= 0 then
        door = 0.5
        local want = -1
        for p in A.players do
            local px, _, pz = core.player_pos(p)
            if px and pz > 74 and pz < 92.5 then want = 0 end
        end
        if want ~= shut then
            shut = want
            R.want("porta3", want)
        end
    end
    -- Nobody in the room: it waits.
    local any = false
    for p in A.players do if inside(p) then any = true end end
    alone = if any then 0 else alone + dt
    if O.part > 0 and any then
        PARTS[O.part](dt)
        if O.part > 0 then
            sweeping(dt)
            raying(dt)
            flies(dt)
        end
    end
    C.step(dt)
    if O.part == 5 then return end
    -- It drifts to where it is going, stops while it is open, and turns to whoever is nearest.
    local dx, dy, dz = gx - x, gy - y, gz - z
    local l = math.sqrt(dx * dx + dy * dy + dz * dz)
    if l > 0.02 and not (open() and O.part ~= 4) then
        local k = math.min(1, pace * dt / l)
        x += dx * k; y += dy * k; z += dz * k
    end
    local p = A.nearest(x, y, z)
    local px, _, pz = core.player_pos(p)
    if p ~= 0 and px and not ray.on then
        local d = (math.atan2(px - x, -(pz - z)) - yaw + math.pi) % (2 * math.pi) - math.pi
        yaw += math.clamp(d, -1.6 * dt, 1.6 * dt)
    end
    A.tell(0, "osp", x, y, z, yaw, if open() then 1 else 0, shown, clip, hp, most, O.part)
end
return O
