--!strict
-- l'Ospite on a player's machine: its body, the golden core, the cage, what it
-- throws, its tentacles link by link, the red on the floor before a blow, the
-- slices of it in the dark, the arms of the machine that hold it. ospite.luau
-- says what happens and when; nothing here decides anything.
local C = require("./schermo")
local L = require("./layout")
local P = require("./passo")
local M = {}
local MX, MZ, FLOOR = 0.5, 114.5, L.G + 1
local tr = core.hud.tr or function(t: string): string return t end
local on = C.on
local clock = 0.0

local goes = P.new()
local boss = { heard = -9.0, x = MX, y = 27.5, z = MZ, yaw = 0.0, open = false, shown = 1.0, see = 0.0, clip = "", t = 0.0, hp = 0.0, most = 1.0, part = 0, bright = 0.0, hit = 0.0, dead = -1.0, cold = 0.0, bar = 1.0 }
local LONG: { [string]: number } = { laser = 1.8, summon = 1.4, shoot = 0.9, hurt = 0.5, attack = 1.0, arrive = 2.55, death = 2.2 }
on.osp = function(w, n)
    boss.heard = clock
    P.says(goes, clock, { n[2], n[3], n[4], n[5] }, { [4] = true })
    boss.open, boss.shown = n[6] > 0, n[7]
    if boss.clip ~= w[8] then boss.clip, boss.t = w[8], 0 end
    boss.hp, boss.most, boss.part = n[9], n[10], n[11]
end
on.via = function() boss.heard, boss.dead = -9, -1 end
local cage = 0.0
local caged = false
on.gabbia = function(_, n) caged = n[2] > 0 end
local gen = { 1, 1, 0, 0 }                -- the generators' blows left, and the flash of the last
on.generatore = function(_, n) gen[n[2]] = n[3]; gen[n[2] + 2] = 1 end
local title, title_t = "", 9.0
on.parte = function(w, n)
    title, title_t = tr(w[3]), 0
    if n[2] == 1 then gen = { 1, 1, 0, 0 } end
end
on.colpo = function(_, n) if n[2] > 0 then boss.hit = 1 end end

type Orb = { x: number, y: number, z: number, vx: number, vy: number, vz: number, t: number }
local orbs: { [number]: Orb } = {}
on.sfera = function(_, n) orbs[n[2]] = { x = n[3], y = n[4], z = n[5], vx = n[6], vy = n[7], vz = n[8], t = 0 } end
type Splash = { x: number, y: number, z: number, t: number, big: number }
local splashes: { Splash } = {}
local function splash(x: number, y: number, z: number, big: number) if #splashes < 40 then table.insert(splashes, { x = x, y = y, z = z, t = 0, big = big }) end end
on.schizza = function(_, n)
    orbs[n[2]] = nil
    splash(n[3], n[4], n[5], 1)
end
on.schizzo = function(_, n) splash(n[2], n[3], n[4], 0.8) end
on.varco = function(_, n) splash(n[2], n[3] + 0.6, n[4], 1.2) end

-- The red: a round place, or a line to somewhere, filling up as the blow comes.
type Red = { x: number, y: number, z: number, wide: number, t: number, long: number, tx: number, tz: number, line: boolean, spike: boolean }
local reds: { Red } = {}
on.spunta = function(_, n) table.insert(reds, { x = n[2], y = n[3], z = n[4], wide = 1.7, t = 0, long = n[5], tx = 0, tz = 0, line = false, spike = true }) end
on.riga = function(_, n) table.insert(reds, { x = n[2], y = n[3], z = n[4], wide = 0.7, t = 0, long = n[7], tx = n[5], tz = n[6], line = true, spike = false }) end
local sweep: { a: number, to: number, warn: number, long: number, high: boolean, t: number }? = nil
on.spazza = function(_, n) sweep = { a = n[2], to = n[3], warn = n[4], long = n[5], high = n[6] > 0, t = 0 } end
local ray: { warn: number, long: number, t: number, v: { number } }? = nil
on.raggio = function(_, n) ray = { warn = n[2], long = n[3], t = 0, v = { n[4], n[5], n[6], n[7], n[8], n[9] } } end
on.sgombra = function()
    orbs, reds, sweep, ray = {}, {}, nil, nil
end
local bits: { { number } } = {}           -- of the floor, falling: x y z, vx vy vz, size, age
on.crolla = function(_, n)
    local r0 = if n[2] == 1 then 6 elseif n[2] == 2 then 11 else 16
    for _ = 1, 90 do
        local a, r = math.random() * 2 * math.pi, r0 + math.random() * 5.5
        table.insert(bits, { MX + math.cos(a) * r, 20.4, MZ + math.sin(a) * r, math.random() * 2 - 1, math.random() * 2, math.random() * 2 - 1, 0.4 + math.random() * 0.9, 0 })
    end
end
local plants: { [number]: { on: boolean, k: number, hit: number } } = {}
on.pianta = function(_, n)
    local p = plants[n[2]] or { on = true, k = 0.0, hit = 0.0 }
    plants[n[2]] = p
    p.on = n[3] > 0
end
on.nodo = function(_, n) if plants[n[2]] then plants[n[2]].hit = 1 end end
local dark = 0.0
on.buio = function(_, n) dark = n[2] end

local eye = { x = 0.0, y = 0.0, z = 0.0, t = 9.0, long = 0.0, breath = -1.0, mx = 0.0, my = 0.0, mz = 0.0, bite = -1.0, lit = 0.0 }
on.occhio = function(_, n) eye.x, eye.y, eye.z, eye.t, eye.long, eye.breath, eye.bite = n[2], n[3], n[4], 0, 9, -1, -1 end
on.fiato = function(_, n)
    eye.mx, eye.my, eye.mz, eye.breath = n[5], n[6], n[7], 0
    table.insert(reds, { x = n[5], y = n[6], z = n[7], wide = 2.2, t = 0, long = n[8], tx = 0, tz = 0, line = false, spike = false })
end
on.morso = function() eye.bite, eye.long = 0, 0 end
on.svela = function(_, n) eye.lit = n[5]; splash(n[2], n[3], n[4], 1.6) end
on.gela = function(_, n) boss.cold = n[5] end
on.sparisce = function() eye.long, boss.cold = 0, 0 end

local hooks: { [number]: number } = {}    -- 1 the rope alone, 2 with the coil that gives it the shock
on.gancio = function(_, n) hooks[n[2]] = (if n[3] > 0 then n[3] else nil) :: any end
local coil = false                        -- on this player's own gun
on.bobina = function(_, n) coil = n[2] > 0 end
-- The platform on its way up (ospite.luau): which rings of it, and how long it has been coming.
local lift = { mask = 0, t = 0.0, lock = 9.0, left = 0.0 }
on.piatto = function(_, n)
    if n[2] > 0 and (lift.mask == 0 or math.abs(lift.t - n[3]) > 0.35) then lift.t = n[3] end
    -- Up there, it is drawn a moment more, until the blocks that take its place are seen.
    if n[2] == 0 and lift.mask > 0 and lift.t > L.LIFT.waits + L.LIFT.takes - 0.5 then lift.left = 1.5 else lift.mask, lift.left = n[2], 0 end
end
on.agganciata = function() lift.lock = 0 end
local arms = { n = 0, k = 0.0, hands = 0, nailed = false, flash = 0.0 }
on.bracci = function(_, n) arms.n, arms.k, arms.hands = n[2], n[3], n[4] end
on.braccio = function(_, n) arms.flash = 1; arms.n = n[2] end
on.inchioda = function() arms.nailed, arms.flash = true, 2 end
local pull = { id = 0, p = 0, t = 9.0 }
on.tira = function(_, n) pull.id, pull.p, pull.t = n[2], n[3], 0 end
local in_hand = ""
local came: { number }? = nil
on.arriva = function(_, n) came = { n[2], n[3], n[4], 0 } end
on.muore = function(_, n)
    boss.dead, boss.x, boss.y, boss.z = 0, n[2], n[3], n[4]
    arms.nailed = false
end

core.event.on("core:tick", function(ev)
    local dt = ev.dt :: number
    clock += dt
    boss.t += dt
    boss.hit = math.max(0, boss.hit - dt * 4)
    boss.cold = math.max(0, boss.cold - dt)
    boss.bright += ((if boss.open then 1 else 0) - boss.bright) * math.min(1, dt * 7)
    boss.see += (boss.shown - boss.see) * math.min(1, dt * 6)
    boss.bar += (boss.hp / math.max(boss.most, 1) - boss.bar) * math.min(1, dt * 5)
    if boss.dead >= 0 then
        boss.dead += dt
        if boss.dead > 4 then boss.dead, boss.heard = -1, -9 end
    end
    if boss.part ~= 4 and boss.part ~= 0 then arms.nailed, arms.n, arms.k = false, 0, 0; hooks = {} end
    cage += ((if caged then 1 else 0) - cage) * math.min(1, dt * 4)
    gen[3] = math.max(0, gen[3] - dt * 2); gen[4] = math.max(0, gen[4] - dt * 2)
    title_t += dt; pull.t += dt
    lift.t += dt; lift.lock += dt
    if lift.left > 0 then
        lift.left -= dt
        if lift.left <= 0 then lift.mask = 0 end
    end
    local shows = if coil and boss.part == 4 and core.held_item(1) == "lab:rope_gun" then "laboratorio:rampino_bobina_held" else ""
    if shows ~= in_hand then
        in_hand = shows
        core.held_model(shows)
    end
    arms.flash = math.max(0, arms.flash - dt * 1.4)
    C.dark += (dark - C.dark) * math.min(1, dt * 2.5)
    for id, o in orbs do
        o.t += dt
        if o.t > 7.5 then orbs[id] = nil end
    end
    for i = #splashes, 1, -1 do
        splashes[i].t += dt
        if splashes[i].t > 0.7 then table.remove(splashes, i) end
    end
    for i = #reds, 1, -1 do
        reds[i].t += dt
        if reds[i].t > reds[i].long + (if reds[i].spike then 0.7 else 0.1) then table.remove(reds, i) end
    end
    for i = #bits, 1, -1 do
        local b = bits[i]
        b[8] += dt
        b[5] -= 16 * dt
        b[1] += b[4] * dt; b[2] += b[5] * dt; b[3] += b[6] * dt
        if b[8] > 1.8 then table.remove(bits, i) end
    end
    if sweep then
        sweep.t += dt
        if sweep.t > sweep.warn + sweep.long + 0.4 then sweep = nil end
    end
    if ray then
        ray.t += dt
        if ray.t > ray.warn + ray.long then ray = nil end
    end
    for i, p in plants do
        p.hit = math.max(0, p.hit - dt * 5)
        p.k = math.clamp(p.k + (if p.on then dt * 1.2 else -dt * 1.8), 0, 1)
        if p.k <= 0 and not p.on then plants[i] = nil end
    end
    eye.t += dt; eye.lit = math.max(0, eye.lit - dt)
    if eye.breath >= 0 then eye.breath += dt end
    if eye.bite >= 0 then eye.bite += dt end
    if came then
        came[4] += dt
        if came[4] > 6.2 then came = nil end
    end
end)

-- The rope on it: the right button with the rope gun, while there is something to hold.
local wants = false
C.free = function(a: string): boolean
    if boss.part ~= 4 or arms.nailed or core.held_item(1) ~= "lab:rope_gun" then return false end
    if a == "mouse_right" then
        wants = true
        core.net.send(0, "aggancia 1")
        return true
    elseif a == "mouse_left" and wants then
        wants = false
        core.net.send(0, "aggancia 0")
        return true
    end
    return false
end

-- A link of it, between two places.
local function link(ax: number, ay: number, az: number, bx: number, by: number, bz: number, s: number, name: string?)
    local dx, dy, dz = bx - ax, by - ay, bz - az
    local flat = math.sqrt(dx * dx + dz * dz)
    core.render.model(C.model(name or "laboratorio:segmento"), (ax + bx) / 2, (ay + by) / 2, (az + bz) / 2, math.atan2(-dx, -dz), s, math.atan2(dy, flat), 0, if dark > 0.8 then 0.1 else 0)
end
-- A rope or a cable of it, taut and trembling by `shakes`.
local function line(ax: number, ay: number, az: number, bx: number, by: number, bz: number, name: string, shakes: number)
    local long = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2 + (bz - az) ^ 2)
    local n = math.clamp(math.ceil(long / 0.8), 1, 60)
    local px, py, pz = ax, ay, az
    for i = 1, n do
        local k = i / n
        local off = math.sin(k * math.pi) * shakes * math.sin(clock * 17 + k * 9)
        local qx, qy, qz = ax + (bx - ax) * k, ay + (by - ay) * k + off, az + (bz - az) * k
        link(px, py, pz, qx, qy, qz, math.sqrt((qx - px) ^ 2 + (qy - py) ^ 2 + (qz - pz) ^ 2) * 1.02, name)
        px, py, pz = qx, qy, qz
    end
end
type V = { number }
local function chain(pts: { V }, s0: number, s1: number)
    local n = #pts
    for i = 1, n - 1 do
        local a, b = pts[i], pts[i + 1]
        link(a[1], a[2], a[3], b[1], b[2], b[3], s0 + (s1 - s0) * i / n, if i == n - 1 then "laboratorio:punta" else nil)
    end
end
local function bend(p0: V, p1: V, p2: V, n: number, out: { V })
    for i = 0, n do
        local t = i / n
        local u = 1 - t
        table.insert(out, { p0[1] * u * u + 2 * p1[1] * u * t + p2[1] * t * t, p0[2] * u * u + 2 * p1[2] * u * t + p2[2] * t * t, p0[3] * u * u + 2 * p1[3] * u * t + p2[3] * t * t })
    end
end
local function red(r: Red)
    local k = math.min(1, r.t / r.long)
    if r.t > r.long then return end
    if r.line then
        local dx, dz = r.tx - r.x, r.tz - r.z
        local n = 7
        for i = 0, n do
            local q = i / n
            core.render.box(r.x + dx * q, r.y + 0.06, r.z + dz * q, 0.5, 0.03, 0.5, 255, 50, 36, if q <= k then 230 else 90)
        end
        return
    end
    core.render.model(C.model("laboratorio:zona_tonda"), r.x, r.y + 0.07, r.z, 0, r.wide, 0, 0, 0, 0.9)
    core.render.model(C.model("laboratorio:zona_piena"), r.x, r.y + 0.06, r.z, 0, r.wide * k, 0, 0, 0, 0.55)
end

local function body(x: number, y: number, z: number, yaw: number)
    local clip, t = boss.clip, boss.t
    if clip == "" or t > (LONG[clip] or 9) then clip, t = "idle", clock % 60 end
    if boss.dead >= 0 then clip, t = "death", math.min(boss.dead, 2.19) end
    local gone = if boss.dead > 1.4 then math.min(1, (boss.dead - 1.4) / 1.6) else 0.04 + 0.05 * math.sin(clock * 1.7) + (1 - boss.see) * 0.7
    if boss.see > 0.02 then
        core.render.model(C.model("lab_core:ospite"), x, y - 2.7, z, yaw, 2, if boss.open then -0.16 else 0, 0, math.max(0, gone), 1, if boss.cold > 0 then 3 else nil, clip, t)
    end
    if boss.dead >= 1 then return end
    local fx, fz = math.sin(yaw), -math.cos(yaw)
    local b = boss.bright
    local out = 1.6 + 1.1 * b
    local cx, cy, cz = x + fx * out, y - 0.2, z + fz * out
    if boss.see > 0.3 then
        local s = (0.9 + 1.2 * b) * (1 + 0.08 * math.sin(clock * 9)) + boss.hit * 0.3
        core.render.model(C.model("laboratorio:nocciolo"), cx, cy, cz, clock * 1.3, s, clock * 0.7)
        core.render.fx("glow", cx, cy, cz, 0.7 + 2.4 * b + boss.hit, 255, 196, 70, math.floor(70 + 130 * b), 0.5)
        if b > 0.3 then
            core.render.fx("ring", x + fx * out, cy - 0.4, cz, 1 + 3.4 * (clock * 1.4 % 1), 255, 206, 90, math.floor(200 * b), clock * 1.4 % 1)
            for k = 0, 5 do
                local a = clock * 0.8 + k / 6 * 2 * math.pi
                core.render.fx("streak", cx, cy, cz, 0.1, 255, 214, 110, math.floor(150 * b), 0.5, cx - fz * math.cos(a) * 3, cy + math.sin(a) * 3, cz + fx * math.cos(a) * 3)
            end
        end
        if boss.hit > 0.5 then core.render.fx("sparks", cx, cy, cz, 1.4, 255, 220, 130, 255, 1 - boss.hit) end
    end
    if boss.cold > 0 then core.render.fx("frost", x, y - 2.6, z, 3.4, 160, 220, 255, 255, 0.4) end
end

core.render.pass("laboratorio:ospite", 100, function()
    -- What it came through.
    local a = came
    if a then
        local x, y, z, t = a[1], a[2], a[3], a[4]
        core.render.fx("breach", x, y, z, 4.6, 175, 80, 255, 255, math.min(t / 6, 1), x, y, z - 1)
        if t < 3 then
            for k = 0, 39 do
                local f = (t * 0.55 + k * 0.6180339) % 1
                local r, ang, s = 7 * (1 - f) ^ 1.5 + 0.1, k * 2.39996 + f * 5, 0.06 + 0.1 * (1 - f)
                core.render.box(x + math.cos(ang) * r, y + math.sin(ang) * r * 0.9, z + math.sin(k * 1.7) * (1 - f) * 1.5, s, s, s, 200 + (k % 3) * 25, 120 + (k % 4) * 30, 255, math.floor(255 * math.min(1, f * 3)))
            end
        end
        if t > 0.6 and t < 5.4 then
            local beat = math.floor(t * 10)
            for n = 0, 1 do
                local a1 = (beat * 2.3 + n * 3.1) % (2 * math.pi)
                local a2 = a1 + 1.2 + (beat * 1.7 + n) % 2.4
                core.render.fx("bolt", x + math.cos(a1) * 4.6, y + math.sin(a1) * 4.6, z, 0.07, 200, 150, 255, 220, (t * 10) % 1, x + math.cos(a2) * 4.6, y + math.sin(a2) * 4.6, z)
            end
        end
        if t >= 2.9 and t < 4.1 then
            local k = (t - 2.9) / 1.2
            core.render.fx("glow", x, y, z, 9 * (1 - 0.5 * k), 235, 190, 255, math.floor(255 * (1 - k)), k)
            core.render.fx("ring", x, FLOOR + 1.2, z, 20, 190, 90, 255, 255, k)
            core.render.fx("sparks", x, y, z, 7, 230, 170, 255, 255, k)
        end
    end
    for _, r in reds do red(r) end
    for _, r in reds do
        if not r.spike or r.t < r.long then continue end
        local k = r.t - r.long
        local h = 3.2 * (if k < 0.1 then k / 0.1 elseif k < 0.35 then 1 else math.max(0, 1 - (k - 0.35) / 0.3))
        for i = 0, 2 do
            local y0 = r.y - 3 + h + i
            link(r.x, y0, r.z, r.x + 0.01, y0 + 1, r.z, 1 - i * 0.18, if i == 2 then "laboratorio:punta" else nil)
        end
        if k < 0.3 then core.render.fx("smoke", r.x, r.y + 0.3, r.z, 1.6, 90, 80, 96, 170, k / 0.3) end
    end
    for _, b in bits do core.render.box(b[1], b[2], b[3], b[7], b[7], b[7], 86, 92, 104, 255) end
    for _, o in orbs do
        local t = o.t
        local x, y, z = o.x + o.vx * t, o.y + o.vy * t, o.z + o.vz * t
        local v = math.max(math.sqrt(o.vx ^ 2 + o.vy ^ 2 + o.vz ^ 2), 0.1)
        local back = math.min(2.4, v * t)
        core.render.model(C.model("lab_core:ospite_orb"), x, y - 0.45, z, t * 2, 1.5, 0, 0, 0, 1, 0, "idle", t % 0.8)
        core.render.fx("glow", x, y, z, 1.1 + 0.12 * math.sin(t * 25), 200, 90, 255, 180, 0.5)
        if back > 0.1 then core.render.fx("streak", x - o.vx / v * back, y - o.vy / v * back, z - o.vz / v * back, 0.32, 190, 80, 255, 200, 0.5, x, y, z) end
    end
    for _, s in splashes do
        local k = s.t / 0.7
        core.render.fx("glow", s.x, s.y, s.z, 1.7 * s.big * (1 - 0.4 * k), 230, 140, 255, math.floor(230 * (1 - k)), k)
        core.render.fx("ring", s.x, s.y, s.z, (0.4 + 2.4 * k) * s.big, 190, 70, 255, 255, k)
        core.render.fx("sparks", s.x, s.y, s.z, 1.2 * s.big, 235, 160, 255, 255, k)
        core.render.fx("smoke", s.x, s.y, s.z, s.big, 110, 40, 170, 150, k)
    end
    -- He pulls somebody up.
    if pull.t < 0.5 then
        local x, y, z = core.mob_pos(pull.id)
        local tx, ty, tz = core.body_spot(pull.p, 0, 1, 0)
        if tx == nil then tx, ty, tz = core.player_pos(1) end
        if x and tx then core.render.fx("streak", x, y + 1, z, 0.12, 255, 220, 140, 255, 0.5, tx, ty + 0.8, tz) end
    end
    if clock - boss.heard > 1 and boss.dead < 0 then return end
    local v = if #goes.said > 0 then P.at(goes, clock) else { MX, 27.5, MZ, 0 }
    if boss.dead < 0 then boss.x, boss.y, boss.z, boss.yaw = v[1], v[2], v[3], v[4] end
    local x, y, z, yaw = boss.x, boss.y, boss.z, boss.yaw
    body(x, y, z, yaw)
    -- The cage, and what feeds it.
    if cage > 0.03 then
        core.render.fx("field", x, y, z, 4.7 + 0.1 * math.sin(clock * 3), 176, 110, 255, math.floor(220 * cage), 0.25)
        for n, g in L.GENS do
            if gen[n] <= 0 then continue end
            local s = if n == 1 then 1 else -1
            local gxx, gyy, gzz = g.x + 0.5, g.y + 1.2, g.z + 0.9
            -- Which one it is, and how far down, from across the room.
            local fall = clock * 0.8 % 1
            for k = 0, 2 do core.render.fx("ring", gxx, g.y + 5.2 - (fall + k) % 3, gzz, 1.1, 220, 170, 255, 200, 0.5) end
            core.render.fx("glow", gxx, gyy, gzz, 1.6 + 0.2 * math.sin(clock * 11) + gen[n + 2] * 2, 190, 120, 255, 200, 0.5)
            core.render.fx("bolt", gxx, gyy, gzz, 0.09, 200, 140, 255, 220, clock * 6 % 1, x - s * 4, y - 1.5, z)
            core.render.fx("streak", gxx, gyy, gzz, 0.14, 170, 90, 255, 140, 0.5, x - s * 4, y - 1.5, z)
        end
    end
    -- The sweep: where it will pass, then the arm itself.
    local w = sweep
    if w then
        local h = if w.high then FLOOR + 1.75 else FLOOR + 0.35
        if w.t < w.warn then
            local k = w.t / w.warn
            for r = 6, 19, 2.6 do
                for i = 0, 15 do
                    local q = w.a + (w.to - w.a) * (i + 0.5) / 16
                    core.render.box(MX + math.cos(q) * r, if w.high then h else FLOOR + 0.07, MZ + math.sin(q) * r, 0.55, 0.03, 0.55, 255, 50, 36, if i / 16 <= k then 210 else 80)
                end
            end
        end
        local go = math.clamp((w.t - w.warn) / w.long, 0, 1)
        local q = w.a + (w.to - w.a) * go - (if w.t < w.warn then (w.to - w.a) * 0.12 * w.t / w.warn else 0)
        local out = math.clamp(w.t / w.warn, 0, 1) * (if w.t > w.warn + w.long then math.max(0, 1 - (w.t - w.warn - w.long) / 0.4) else 1)
        local lift = if w.t < w.warn then (1 - w.t / w.warn) * 4 else 0
        local pts: { V } = {}
        local dx, dz = math.cos(q), math.sin(q)
        bend({ x + dx * 1.2, y - 1.6, z + dz * 1.2 }, { MX + dx * 5, y - 1, MZ + dz * 5 }, { MX + dx * 6.5, h + lift, MZ + dz * 6.5 }, 7, pts)
        for i = 1, math.floor(13 * out) do
            local r = 6.5 + i
            local lag = (if w.to > w.a then -1 else 1) * i * 0.012 * (if go > 0 then 1 else 0)
            table.insert(pts, { MX + math.cos(q + lag) * r, h + lift + math.sin(i * 0.9 + clock * 5) * 0.1, MZ + math.sin(q + lag) * r })
        end
        chain(pts, 1.25, 0.75)
    end
    -- The cut of light.
    local c = ray
    if c then
        local fx, fz = math.sin(yaw), -math.cos(yaw)
        local ex, ey, ez = x + fx * 1.8, y + 0.6, z + fz * 1.8
        local p = c.v
        if c.t < c.warn then
            local k = c.t / c.warn
            core.render.fx("glow", ex, ey, ez, 0.5 + 2.2 * k, 255, 70, 60, 230, 0.5)
            for i = 0, 11 do
                local q = i / 11
                core.render.box(p[1] + (p[4] - p[1]) * q, p[2] - 0.5, p[3] + (p[6] - p[3]) * q, 0.6, 0.03, 0.6, 255, 50, 36, if q <= k then 220 else 90)
            end
            core.render.fx("streak", ex, ey, ez, 0.04, 255, 60, 50, 170, 0.5, p[1], p[2] - 0.5, p[3])
        else
            local k = (c.t - c.warn) / c.long
            local tx, ty, tz = p[1] + (p[4] - p[1]) * k, p[2], p[3] + (p[6] - p[3]) * k
            local dx, dy, dz = tx - ex, ty - ey, tz - ez
            local l = math.sqrt(dx * dx + dy * dy + dz * dz)
            dx, dy, dz = dx / l, dy / l, dz / l
            local _, _, _, far = core.raycast(ex, ey, ez, dx, dy, dz, 50)
            local d = far or 50
            for i = 1, 3 do core.render.fx("streak", ex, ey, ez, 0.16 + 0.16 * i, 255, 50 + 60 * (3 - i), 60 + 40 * (3 - i), 240 // i, 0.5, ex + dx * d, ey + dy * d, ez + dz * d) end
            core.render.fx("glow", ex, ey, ez, 2.4, 255, 90, 80, 240, 0.5)
            core.render.fx("glow", ex + dx * d, ey + dy * d, ez + dz * d, 1.8, 255, 120, 90, 240, 0.5)
            core.render.fx("sparks", ex + dx * d, ey + dy * d, ez + dz * d, 1.6, 255, 190, 120, 255, clock * 3 % 1)
        end
    end
    -- The floor coming back: the plates out of the pit, what is left of the lava running off them, and the lock.
    if lift.mask > 0 and lift.t > L.LIFT.waits - 0.4 then
        local top = L.lift(lift.t)
        local jar = if lift.t > L.LIFT.waits then 0.02 * math.sin(clock * 60) else 0
        for n = 1, 3 do
            if bit32.band(lift.mask, bit32.lshift(1, n - 1)) ~= 0 then core.render.model(C.model("laboratorio:piattaforma" .. n), MX, top + jar - (if lift.left > 0 then 0.03 else 0.01), MZ, 0, 1) end
        end
        local cools = math.clamp(1 - (lift.t - L.LIFT.waits) / L.LIFT.takes, 0, 1)
        for i = 0, if lift.left > 0 then -1 else 27 do
            local a = i / 28 * 2 * math.pi
            local r = if i % 2 == 0 then 21.6 else 6
            local q = (clock * 0.8 + i * 0.37) % 1
            local sx, sz = MX + math.cos(a) * r, MZ + math.sin(a) * r
            core.render.fx("smoke", sx, top + q * 2.2, sz, 0.7 + q * 1.4, 190, 180, 172, math.floor(90 * (1 - q)), q)
            if cools > 0.1 then core.render.fx("glow", sx, top - 0.5 - q * 2, sz, 0.5 * (1 - q) + 0.15, 255, 130, 40, math.floor(220 * cools), 0.5) end
            if i % 7 == 0 then core.render.fx("sparks", MX + math.cos(a) * 21.9, top - 0.6, MZ + math.sin(a) * 21.9, 1.1, 255, 200, 120, 255, q) end
        end
    end
    if lift.lock < 1.2 then
        local q = lift.lock / 1.2
        core.render.fx("ring", MX, FLOOR + 0.3, MZ, 8 + 15 * q, 235, 225, 210, math.floor(200 * (1 - q)), q)
        for i = 0, 23 do
            local a = i / 24 * 2 * math.pi
            local r = if i % 2 == 0 then 21 else 13.5
            core.render.fx("smoke", MX + math.cos(a) * r, FLOOR + 0.3 + q * 2, MZ + math.sin(a) * r, 1 + q * 2, 200, 195, 190, math.floor(170 * (1 - q)), q)
        end
    end
    -- What it has planted.
    for i, p in plants do
        local qx, qz = L.PLANTS[i].x + 0.5, L.PLANTS[i].z + 0.5
        local pts: { V } = {}
        local sway = math.sin(clock * 1.1 + i) * 0.2
        bend({ x, y - 1.4, z }, { (x + qx) / 2, 38, (z + qz) / 2 }, { qx, 31, qz }, 14, pts)
        for yy = 30, 6, -1 do table.insert(pts, { qx + math.sin(yy * 0.5 + clock * 1.3) * 0.12 + sway * 0.2, yy, qz + math.cos(yy * 0.45 + clock) * 0.12 }) end
        while #pts > math.max(2, math.floor(39 * p.k)) do table.remove(pts) end
        chain(pts, 1.1, 1.15)
        if p.k > 0.8 then
            core.render.model(C.model("laboratorio:nocciolo"), qx, 23, qz, clock, 2.1 + p.hit * 0.5, 0, 0, 0, 1)
            core.render.fx("glow", qx, 23, qz, 1.9 + 0.2 * math.sin(clock * 5) + p.hit, 255, 120, 70, 190, 0.5)
        end
    end
    -- The dark: an eye in a slit of the air, its breath, its jaws.
    if boss.part == 3 then
        local fade = if eye.long > 0 then math.min(1, eye.t * 2) else 0
        if fade > 0 then
            local px, py, pz = core.player_pos(1)
            local yw = if px then math.atan2(px - eye.x, -(pz - eye.z)) else 0
            core.render.fx("rift", eye.x, eye.y, eye.z, 1.5, 150, 70, 220, 255, 0.5)
            local pitch = if px then math.atan2(py + 1.4 - eye.y, math.sqrt((px - eye.x) ^ 2 + (pz - eye.z) ^ 2)) else 0
            local shut = math.abs(math.sin(clock * 0.9)) ^ 12
            core.render.model(C.model("laboratorio:occhio"), eye.x + math.sin(yw) * 0.3, eye.y, eye.z - math.cos(yw) * 0.3, yw, 1 - shut * 0.3, pitch)
            core.render.fx("glow", eye.x, eye.y, eye.z, 1.5, 255, 170, 60, 110, 0.5)
        end
        if eye.breath >= 0 and eye.breath < 1.4 then
            for k = 0, 6 do
                local q = (eye.breath * 0.9 + k / 7) % 1
                core.render.fx("smoke", eye.x + (eye.mx - eye.x) * q, eye.y + (eye.my + 1 - eye.y) * q, eye.z + (eye.mz - eye.z) * q, 0.5 + q, 130, 110, 150, 120, q)
            end
        end
        if eye.bite >= 0 and eye.bite < 0.75 then
            local q = math.min(1, eye.bite / 0.16)
            local yw = math.atan2(eye.mx - eye.x, -(eye.mz - eye.z))
            local alpha = if eye.bite > 0.45 then 1 - (eye.bite - 0.45) / 0.3 else 1
            core.render.model(C.model("laboratorio:fauci"), eye.x + (eye.mx - eye.x) * q, eye.y - 1.2 + (eye.my + 0.4 - eye.y + 1.2) * q, eye.z + (eye.mz - eye.z) * q, yw, 1.5, -0.15, 0, 1 - alpha)
        end
        if eye.lit > 0 then core.render.fx("ring", eye.x, eye.y, eye.z, 1 + 3 * (clock * 2 % 1), 255, 236, 180, 180, clock * 2 % 1) end
    end
    -- The rope, and the arms that hold it.
    if boss.part == 4 then
        if not coil and not arms.nailed then
            for _, i in L.COILS do
                local cx, cz = L.arm(i, L.COIL_R)
                local up = FLOOR + 1.15 + 0.12 * math.sin(clock * 2 + i)
                core.render.model(C.model("laboratorio:bobina_scossa"), cx, up, cz, clock * 1.2, 1.5, 0.3)
                core.render.fx("glow", cx, up, cz, 1.1 + 0.15 * math.sin(clock * 9 + i), 110, 220, 255, 150, 0.5)
                core.render.fx("ring", cx, FLOOR + 0.05, cz, 0.6 + 1.1 * (clock * 0.7 % 1), 110, 220, 255, 190, clock * 0.7 % 1)
                -- Out of the dead arm it was in, a spark now and then.
                if (clock * 1.3 + i * 0.37) % 1 < 0.22 then
                    local ax, az = L.arm(i, L.COIL_R + 2.5)
                    core.render.fx("bolt", ax, FLOOR + 3, az, 0.2, 150, 230, 255, 255, clock * 9 % 1, cx, up, cz)
                end
            end
        end
        for p, how in hooks do
            local hx, hy, hz = core.body_spot(p, 0.35, 1.05, 0.4)
            if hx == nil then
                -- Out of the gun as its own holder sees it: ahead of the eye, right and low.
                hx, hy, hz = core.player_pos(1)
                local lx, ly, lz = core.player_look(1)
                if hx and lx then
                    local flat = math.max(0.01, math.sqrt(lx * lx + lz * lz))
                    local rx, rz = -lz / flat, lx / flat
                    hx = hx + lx * 0.9 + rx * 0.3 + ly * lx / flat * 0.33
                    hy = hy + 1.62 + ly * 0.9 - flat * 0.33
                    hz = hz + lz * 0.9 + rz * 0.3 + ly * lz / flat * 0.33
                end
            end
            if hx then
                local fx, fy, fz = hx :: number, hy :: number, hz :: number
                local long = math.sqrt((x - fx) ^ 2 + (y - fy) ^ 2 + (z - fz) ^ 2)
                -- It ends in the flesh round the core, with the grapnel in it.
                local reach = math.max(0.3, 1 - 1.7 / math.max(long, 2))
                local tx, ty, tz = fx + (x - fx) * reach, fy + (y - fy) * reach, fz + (z - fz) * reach
                line(fx, fy, fz, tx, ty, tz, "laboratorio:corda", 0.14)
                link(tx, ty, tz, tx + (x - fx) / long, ty + (y - fy) / long, tz + (z - fz) / long, 1, "laboratorio:rampino")
                if how > 1 then
                    -- The coil's shocks, one after another along the rope, and into it.
                    for k = 0, 1 do
                        local q = (clock / 0.8 + k * 0.5) % 1
                        local e = math.min(1, q + 0.16)
                        local ax, ay, az = fx + (tx - fx) * q, fy + (ty - fy) * q, fz + (tz - fz) * q
                        core.render.fx("bolt", ax, ay, az, 0.22, 150, 230, 255, 255, clock * 9 % 1, fx + (tx - fx) * e, fy + (ty - fy) * e, fz + (tz - fz) * e)
                        core.render.fx("glow", ax, ay, az, 0.25 + 0.5 * q, 130, 225, 255, 200, 0.5)
                    end
                    local q = clock / 0.8 % 0.5 * 2
                    core.render.fx("glow", x, y, z, 3.2 + q, 120, 215, 255, math.floor(130 * (1 - q)), 0.5)
                    for k = 0, 2 do
                        local a, b = clock * 3.1 + k * 2.1, math.sin(clock * 5 + k * 1.7)
                        if (clock * 4 + k * 0.33) % 1 < 0.55 then
                            core.render.fx("bolt", tx, ty, tz, 0.3, 150, 230, 255, 255, (clock * 8 + k * 0.3) % 1, x + math.cos(a) * 2.4, y + b * 2, z + math.sin(a) * 2.4)
                        end
                    end
                end
            end
        end
        for i = 1, arms.n do
            local ax, az = L.arm(i, 7.2)
            local s = 0.42 + 0.1 * math.sin(clock * 30 + i)
            line(ax, 31.8, az, x, y, z, "laboratorio:cavo", 0.04)
            if arms.nailed then core.render.fx("streak", ax, 31.8, az, s, 255, 206, 100, 255, 0.5, x, y, z) end
            core.render.fx("glow", ax, 31.8, az, if arms.nailed then 1.6 else 0.9, 255, 214, 120, 190, 0.5)
        end
        if arms.nailed then
            core.render.fx("glow", x, y, z, 5 + arms.flash * 4, 255, 220, 140, 120, 0.5)
            core.render.fx("bolt", x - 4, y - 3, z, 0.1, 255, 230, 160, 255, clock * 8 % 1, x + 4, y + 3, z)
        end
        if arms.flash > 0 then core.render.fx("ring", MX, FLOOR + 1.2, MZ, 24, 255, 214, 120, 255, 1 - math.min(1, arms.flash)) end
    end
    if boss.dead >= 0 then
        local k = math.min(1, boss.dead / 3)
        core.render.fx("glow", x, y, z, 3 + 9 * k, 255, 210, 130, math.floor(255 * (1 - k)), k)
        core.render.fx("sparks", x, y, z, 7, 255, 220, 150, 255, boss.dead * 0.9 % 1)
        core.render.fx("ring", x, y - 1, z, 22, 255, 200, 110, 255, k)
        core.render.fx("vortex", x, y, z, 5 * (1 - k) + 0.5, 160, 80, 255, 220, k)
    end
end)

-- What is over it all: its life, without a name for it, the part's own title, and a word when a blow must be got out of.
core.hud.pass("laboratorio:ospite", 110, function()
    if not core.engine_hud_on() then return end
    local w = sweep
    if w and w.t < w.warn + 0.35 then
        core.hud.zoom(0.5, 0.42, core.hud.scale())
        C.text(0.5, 0.42, if w.high then tr("GIÙ!") else tr("SALTA!"), 0.055, 255, 96, 70, 255)
    end
    if clock - boss.heard < 1 and boss.part ~= 0 then
        core.hud.zoom(0.5, 0.06, core.hud.scale())
        C.text(0.5, 0.045, "???", 0.034, 224, 190, 255, 255)
        local wide, asp = 0.62, core.hud.aspect()
        core.hud.rect(0.5, 0.083, wide + 0.012, 0.024, 10, 8, 16, 220)
        local f = math.clamp(boss.bar, 0, 1)
        core.hud.rect(0.5 - wide * (1 - f) / 2 / asp, 0.083, wide * f, 0.014, if boss.open then 255 else 168, if boss.open then 200 else 74, if boss.open then 90 else 232, 255)
        for i = 1, 3 do core.hud.rect(0.5 + wide * (i / 4 - 0.5) / asp, 0.083, 0.004, 0.024, 10, 8, 16, 255) end
    end
    if title_t < 3.4 then
        core.hud.zoom(0.5, 0.3, core.hud.scale())
        C.text(0.5, 0.3, title, 0.07, 240, 226, 255, 255 * math.min(1, title_t * 3, (3.4 - title_t) * 2))
    end
    if boss.part == 4 and boss.dead < 0 and clock - boss.heard < 1 and not arms.nailed then
        core.hud.zoom(0.5, 0.84, core.hud.scale())
        local asp = core.hud.aspect()
        for i = 1, 7 do
            local f = if i <= arms.n then 1 elseif i == arms.n + 1 then arms.k else 0
            local bx = 0.5 + (i - 4) * 0.075 / asp
            core.hud.rect(bx, 0.80, 0.066, 0.02, 14, 12, 18, 210)
            if f > 0 then core.hud.rect(bx - 0.03 * (1 - f) / asp, 0.80, 0.06 * f, 0.013, 255, 206, 96, 255) end
        end
        core.hud.bar(0.79)
    end
end)
return M
