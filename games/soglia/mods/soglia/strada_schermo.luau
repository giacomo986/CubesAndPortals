--!strict
-- The wasteland's battle on a player's machine (strada.luau): the camera
-- behind the wheel, the harpoon's gun on the buggy's roof and where it aims, the
-- plates and the gears on the wall that runs, its wheels, Tobia's truck and his
-- copies, the ropes. And Lisandra's side, seen through the wall. The gun is
-- games/wasteland's (corsa.luau).
local L = require("./layout")
local M = require("./mondi")
local P = require("./strada_pianta")
local R = require("./parete")
local V = require("./mostra")
local S = { I = P.I }
local X, G = M.LIST[P.I].x, L.G
local fx = core.render.fx
local phase, round, weak, jam, horn = "", 1, 0.0, 0.0, 0.0
local turn: P.Turn = { a = 0, rate = 0, t = 0 }
local truck: P.Turn = { a = 0.5, rate = 0.33, t = 0 }
local gone = { false, false, false, false }
local driving = false
local strain = -1.0
local note, note_t = "", 0.0
local rolled, travelled, verso, again = 0.0, 0.0, -9.0, 0.0
local ropes: { [number]: number } = {}      -- by body, 0 one's own: the plate it holds
local others: { [number]: number } = {}
local gun = { yaw = 0.0, pitch = 0.0, fired = -9.0, winch = 0.0, x = 0.0, y = 0.0, z = 0.0, on = false }
type Shot = { by: number, tx: number, ty: number, tz: number, got: string, t: number }
local shots: { Shot } = {}
type Torn = { x: number, y: number, z: number, nx: number, nz: number, a: number, t: number }
local torn: { Torn } = {}
local copies: { number } = {}
-- Bombs, by their number: whose, when they get there, and struck back when. boom: where they went off.
type Bomb = { by: number, t: number, back: number, from: number, x: number, y: number, z: number, best: boolean }
local bombs: { [number]: Bomb } = {}
type Boom = { x: number, y: number, z: number, t: number, s: number }
local booms: { Boom } = {}
local empty: { [number]: number } = {}      -- places on the road with nothing there, and until when
local loads: { [number]: number } = {}      -- by body: what is on the roof
local thrown: { { by: number, kind: number, tx: number, ty: number, tz: number, t: number, sx: number, sy: number, sz: number } } = {}
local swung: { [number]: number } = {}
local laughs = -9.0
-- Tobia thrown: not on his truck; since when he is on a roof, in the core, and on his way back from where.
local away, up, inside = false, -9.0, -9.0
local back = { t = -9.0, x = 0.0, y = 0.0, z = 0.0, many = false }
local HOME = 1.4
type Puff = { x: number, y: number, z: number, t: number, s: number }
local puffs: { Puff } = {}
local ids: { [string]: number } = {}
local function model(name: string): number
    local m = ids[name] or 0
    if m == 0 then
        m = core.model_id("soglia:" .. name) or 0
        ids[name] = m
    end
    return m
end
core.register_key("soglia:buggy", "G", "Soglia: sali sul buggy o scendi")
local LIFT = 1.1
-- Behind the wheel, and turned some way towards the wall one goes round.
local function sees()
    local x, _, z = core.player_pos(1)
    local lx, _, lz = core.player_look(1)
    if x == nil or lx == nil then return end
    local hx, hz = X - x, P.Z - z
    local to = math.deg(math.atan2(-hx * lz + hz * lx, hx * lx + hz * lz))
    core.view_free(true, LIFT, math.clamp(to * 0.5, -48, 48))
end

function S.drives(): boolean return driving end
core.event.on("core:input", function(ev)
    local a = ev.action :: string
    if V.i ~= P.I then return end
    if a == "key_soglia:buggy" then core.net.send(0, "strada_buggy")
    elseif driving and a == "mouse_left" then
        ev.cancel = true
        local x, y, z, dx, dy, dz = core.cursor_ray()
        if x then core.net.send(0, string.format("strada_arpione\t%.2f\t%.2f\t%.2f\t%.4f\t%.4f\t%.4f", x, y, z, dx, dy, dz)) end
    elseif driving and a == "mouse_right" then
        ev.cancel = true
        core.net.send(0, "strada_clacson")
    end
end)
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "strada" then
        phase, round = w[2], n(3)
        turn = { a = n(4), rate = n(5), t = n(6) }
        truck = { a = n(7), rate = n(8), t = n(9) }
        V.worlds[P.I].turn = turn
        for k = 1, 4 do gone[k] = string.sub(w[10], k, k) == "1" end
        jam, horn, weak, away = n(11), n(12), n(13), n(14) == 1
    elseif w[1] == "strada_guida" then
        driving = w[2] == "1"
        core.view(if driving then 6.5 else 0)
        core.view_free(driving, LIFT)
        core.body_model(0, if driving then model("buggy") else 0)
        strain, gun.on = -1, false
    elseif w[1] == "strada_guidano" then
        others = {}
        for k = 2, #w do others[n(k)] = V.clock end
    elseif w[1] == "strada_tira" then strain = n(2)
    elseif w[1] == "strada_corda" then ropes[n(2)] = if n(3) > 0 then n(3) else nil
    elseif w[1] == "strada_tiro" then
        table.insert(shots, { by = n(2), tx = n(3), ty = n(4), tz = n(5), got = w[6], t = V.clock })
        if n(2) == 0 then gun.fired = V.clock end
    elseif w[1] == "strada_strappo" then
        table.insert(torn, { x = n(2), y = n(3), z = n(4), nx = n(5), nz = n(6), a = n(7), t = V.clock })
    elseif w[1] == "strada_copia" then
        table.insert(copies, V.clock)
        laughs = V.clock
    elseif w[1] == "strada_bomba" then bombs[n(3)] = { by = n(2), t = n(4), back = 0, from = 0, x = 0, y = 0, z = 0, best = false }
    elseif w[1] == "strada_devia" then
        local b = bombs[n(3)]
        if b then b.back, b.from, b.best = n(4), V.t, n(5) == 1 end
        swung[n(2)] = V.clock
    elseif w[1] == "strada_scoppia" then
        local b = bombs[n(3)]
        if b then
            table.insert(booms, { x = b.x, y = b.y, z = b.z, t = V.clock, s = 6 })
            bombs[n(3)] = nil
        end
    elseif w[1] == "strada_botto" then table.insert(booms, { x = n(2), y = n(3), z = n(4), t = V.clock, s = 11 })
    elseif w[1] == "strada_vuoto" then empty[n(2)] = n(3)
    elseif w[1] == "strada_carico" then
        loads[n(2)] = if n(3) > 0 then n(3) else nil
        if n(3) == P.TOBIA then up, away = V.clock, true end
    elseif w[1] == "strada_dentro" then inside = V.clock
    elseif w[1] == "strada_fuori" then
        back = { t = V.clock, x = n(2), y = n(3), z = n(4), many = n(5) == 1 }
        inside, away = -9, false
        if back.many then table.insert(booms, { x = back.x, y = back.y, z = back.z, t = V.clock, s = 22 }) end
    elseif w[1] == "strada_lancio" then
        table.insert(thrown, { by = n(2), kind = n(6), tx = n(3), ty = n(4), tz = n(5), t = V.clock, sx = 0, sy = 0, sz = 0 })
        if n(2) == 0 then gun.fired = V.clock end
    elseif w[1] == "strada_dice" then note, note_t = w[2], 3
    elseif w[1] == "strada_verso" then verso = V.clock end
end)
core.event.on("core:tick", function(ev)
    local dt = ev.dt
    note_t -= dt
    rolled += turn.rate * 15 * dt
    if driving and V.i == P.I then sees() end
    travelled += math.abs(truck.rate) * P.TRUCK * dt
    if driving and V.i ~= P.I then
        driving = false
        core.view_free(false)
        core.view(0)
        core.body_model(0, 0)
        again = 0.4
    end
    if again > 0 then
        again -= dt
        if again <= 0 and V.i ~= P.I and V.i ~= 1 and V.i ~= 3 then core.view(0) end
    end
    for k = #shots, 1, -1 do if V.clock - shots[k].t > 0.7 then table.remove(shots, k) end end
    for k = #torn, 1, -1 do if V.clock - torn[k].t > 2.2 then table.remove(torn, k) end end
    for k = #booms, 1, -1 do if V.clock - booms[k].t > 0.9 then table.remove(booms, k) end end
    for k = #thrown, 1, -1 do if V.clock - thrown[k].t > 0.7 then table.remove(thrown, k) end end
    for k, b in bombs do if V.t > (if b.back > 0 then b.back else b.t + 1) then bombs[k] = nil end end
    for k = #copies, 1, -1 do if V.clock - copies[k] > 1.4 then table.remove(copies, k) end end
    for k = #puffs, 1, -1 do
        puffs[k].t += dt
        if puffs[k].t > 0.9 then table.remove(puffs, k) end
    end
end)
-- What to do now, under the enemy's notches.
function S.hint(bare: boolean): string
    if not driving then return "Sali sul buggy, accanto al portale" end
    if loads[0] == P.TOBIA then return "Guarda il nocciolo e lancia Tobia: tasto sinistro" end
    if V.clock - inside < P.INSIDE + 0.5 then return "Tobia è nel nocciolo, e non è solo" end
    if loads[0] then return if bare then "Guarda il nocciolo e lancia: tasto sinistro" else "Lancia la carcassa contro il muro: tasto sinistro" end
    if bare then return if away then "Mira al nocciolo: tasto sinistro, arpione" else "Arpiona Tobia sul suo camion e lancialo nel nocciolo: tasto sinistro" end
    if strain >= 0 then
        return if round == 3 then "Corda tesa: vai nel verso opposto a Tobia!" else "Corda tesa: vai nel verso opposto al muro!"
    end
    if round == 2 and V.t > jam then return if V.t < horn then "La copia sta arrivando agli ingranaggi" else "Affianca il camion di Tobia e suona, o tira una carcassa negli ingranaggi" end
    if round == 2 then return "Ingranaggi fermi: arpiona una piastra, presto!" end
    return "Mira a una piastra illuminata: tasto sinistro, arpione"
end

-- ------------------------------------------------ in the world
local function put(name: string, x: number, y: number, z: number, yaw: number, scale: number, pitch: number?, roll: number?)
    core.render.model(model(name), x, y, z, yaw, scale, pitch or 0, roll or 0)
end
local function cable(ax: number, ay: number, az: number, bx: number, by: number, bz: number, sag: number)
    local dx, dy, dz = bx - ax, by - ay, bz - az
    local n = math.clamp(math.ceil(math.sqrt(dx * dx + dy * dy + dz * dz) / 0.7), 1, 90)
    for i = 0, n do
        local q = i / n
        core.render.box(ax + dx * q, ay + dy * q - math.sin(q * math.pi) * sag, az + dz * q, 0.17, 0.17, 0.17, 214, 178, 120, 255)
    end
end
-- Along the wall, up, and out of its face, to the world.
local function wall(a: number, along: number, up: number, out: number): (number, number, number)
    local x, z = P.spot(a, along, out)
    return X + x, G + up, z
end
-- The gun in its pieces, on that body as it is drawn in this very picture.
local FOOT, ALONG, TRUNNION, DRUM, BED = 1.58, -0.18, 0.26, 0.16, 0.08
local PIVOT, TIP = { 0.1, 0.44, 0.06 }, { 0.34, -0.22 }
local CRANK = { 0.37, 1.28, -0.66 }
local RELOADS = 0.95
local function fixed(id: number, name: string, right: number, up: number, ahead: number, yaw: number, pitch: number, roll: number?)
    local x, y, z, a, b, c = core.body_spot(id, right, up, ahead, yaw, pitch, roll or 0)
    if x then core.render.model(model(name), x, y, z, a, 1, b, c) end
end
local function soft(t: number): number
    t = math.clamp(t, 0, 1)
    return t * t * (3 - 2 * t)
end
local function cannon(id: number, yaw: number, pitch: number, since: number, winch: number): (number?, number, number)
    local kick = if since < 1 then math.exp(-since * 9) else 0
    pitch += kick * 0.22 * math.cos(since * 26)
    local bent = if since < 0.34 then 0 else soft((since - 0.34) / 0.5)
    local cp, sp, cy, sy = math.cos(pitch), math.sin(pitch), math.cos(yaw), math.sin(yaw)
    local function on(r: number, u: number, a: number): (number, number, number)
        a -= kick * 0.09
        local far = a * cp - u * sp
        return r * cy - far * sy, FOOT + TRUNNION + a * sp + u * cp, ALONG + r * sy + far * cy
    end
    fixed(id, "torretta", 0, FOOT, ALONG, yaw, 0)
    fixed(id, "torretta_argano", 0, FOOT + DRUM, ALONG, yaw, winch)
    local r0, u0, a0 = on(0, 0, 0)
    fixed(id, "torretta_culla", r0, u0, a0, yaw, pitch)
    for _, s in { -1, 1 } do
        local q = s * (0.28 - 0.62 * bent)
        local r, u, a = on(s * PIVOT[1], PIVOT[3], PIVOT[2])
        local cq, sq = math.cos(q), math.sin(q)
        fixed(id, if s > 0 then "torretta_braccio_d" else "torretta_braccio_s", r, u, a,
            math.atan2(cy * sq + sy * cp * cq, cy * cp * cq - sy * sq), math.asin(math.clamp(sp * cq, -1, 1)), math.atan2(sp * sq, cp))
    end
    if since > 0.55 then
        local left = 1 - soft((since - 0.55) / (RELOADS - 0.55))
        local r, u, a = on(0, BED + 0.1 * left, -0.45 * left)
        fixed(id, "arpione", r, u, a, yaw, pitch)
    end
    fixed(id, "manovella", CRANK[1], CRANK[2], CRANK[3], 0, winch * 0.2)
    local x, y, z = core.body_spot(id, on(0, BED, 0.1))
    return x, y, z
end
-- How a gun on that body is turned to point there.
local function points_at(id: number, tx: number, ty: number, tz: number): (number, number)
    local ox, oy, oz = core.body_spot(id, 0, FOOT + TRUNNION, ALONG)
    if ox == nil then return 0, 0.03 end
    local dx, dy, dz = tx - ox, ty - oy, tz - oz
    local along = { 0.0, 0.0, 0.0 }
    for i, w in { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } } do
        local ax, ay, az = core.body_spot(id, w[1], FOOT + TRUNNION + w[2], ALONG + w[3])
        if ax then along[i] = dx * (ax - ox) + dy * (ay - oy) + dz * (az - oz) end
    end
    return math.atan2(-along[1], along[3]), math.clamp(math.atan2(along[2], math.sqrt(along[1] ^ 2 + along[3] ^ 2)), -0.35, 0.8)
end
local function plate(k: number, a: number): (number, number, number)
    local q = P.PLATES[k]
    return wall(a, q[1], q[2], P.FACE * q[3])
end
local function one(id: number, dt: number)
    local a = P.turn(turn, V.t)
    local held = ropes[id]
    local tx, ty, tz
    for _, s in shots do if s.by == id then tx, ty, tz = s.tx, s.ty, s.tz end end
    if held then tx, ty, tz = plate(held, a) end
    if tx == nil and id == 0 then
        local x, y, z, dx, dy, dz = core.cursor_ray()
        if x then tx, ty, tz = x + dx * 45, y + dy * 45, z + dz * 45 end
    end
    local yaw, pitch = 0.0, 0.03
    if tx and ty and tz then yaw, pitch = points_at(id, tx, ty, tz) end
    local since = if id == 0 then V.clock - gun.fired else 9
    if id == 0 then
        local q = 1 - math.exp(-dt * 12)
        gun.yaw += ((yaw - gun.yaw + math.pi) % (2 * math.pi) - math.pi) * q
        gun.pitch += (pitch - gun.pitch) * q
        gun.winch += dt * (if since < 0.2 then -70 elseif since < RELOADS then 24 elseif held then 5 else 0)
        yaw, pitch = gun.yaw, gun.pitch
    end
    local gx, gy, gz = cannon(id, yaw, pitch, since, if id == 0 then gun.winch else 0)
    if gx == nil then return end
    if held then
        local px, py, pz = plate(held, a)
        local tight = if id == 0 then math.clamp(strain * 2, 0, 1) else 0.5
        local shiver = tight * 0.12 * math.sin(V.clock * 60)
        cable(gx, gy, gz, px, py + shiver, pz, 3.2 * (1 - tight))
        put("arpione", px, py, pz, math.atan2(gx - px, gz - pz), 2.4)
        if tight > 0.5 then fx("sparks", px, py, pz, 2.4, 255, 200, 120, 255, V.clock * 2.2 % 1) end
    end
    for _, s in shots do
        if s.by ~= id then continue end
        local u = (V.clock - s.t) / 0.25
        if u > 1 and s.got ~= "no" then
            if held == nil then
                local v = math.clamp((u - 1) / 1.6, 0, 1)
                fx("sparks", s.tx, s.ty, s.tz, if s.got == "cuore" then 6 else 2.5, 255, 200, 110, 255, v)
                fx("glow", s.tx, s.ty, s.tz, (if s.got == "cuore" then 9 else 2) * (1 - v), 255, 200, 110, 255 * (1 - v) // 1, v)
            end
            continue
        end
        local k = if u <= 1 then u else math.max(0, 1 - (u - 1) / 1.8)
        local px, py, pz = gx + (s.tx - gx) * k, gy + (s.ty - gy) * k, gz + (s.tz - gz) * k
        cable(gx, gy, gz, px, py, pz, 0.5)
        put("arpione", px, py, pz, math.atan2(-(s.tx - gx), -(s.tz - gz)), 2.2)
    end
end
local function person(x: number, y: number, z: number, yaw: number, clip: string, at: number, eyes: string, mouth: string, scale: number?, alpha: number?)
    core.render.model(model("tobia"), x, y, z, yaw, scale or 1, 0, 0, 0, alpha or 1, nil, clip, at)
    core.render.model(model("tobia_eyes_" .. eyes), x, y, z, yaw, scale or 1, 0, 0, 0, alpha or 1, nil, clip, at, nil, nil, nil, model("tobia"))
    core.render.model(model("tobia_mouth_" .. mouth), x, y, z, yaw, scale or 1, 0, 0, 0, alpha or 1, nil, clip, at, nil, nil, nil, model("tobia"))
end
-- Where he stands on his truck.
local function deck(): (number, number, number)
    local b = P.turn(truck, V.t)
    local way = if truck.rate >= 0 then 1 else -1
    local r = P.TRUCK
    return X + math.sin(b) * r - math.cos(b) * way * 1.2, G + 2.92, P.Z + math.cos(b) * r + math.sin(b) * way * 1.2
end
-- The k-th of him round the core, that far from it, from its middle.
local function round_it(k: number, r: number): (number, number, number)
    local h = 1 - 2 * ((k * 0.618034) % 1)
    local c = k * 2.39996 + V.clock * (if k % 2 == 0 then 0.9 else -0.7)
    local f = math.sqrt(math.max(0, 1 - h * h))
    return math.sin(c) * f * r, h * r * 0.8, math.cos(c) * f * r
end
local FITS: { { clip: string, long: number } } = { { clip = "pesa_colpito", long = 1.0 }, { clip = "laugh", long = 3.0 }, { clip = "bocca_vola", long = 0.5 }, { clip = "bug_ride", long = 1.2 } }
local function him()
    -- Up on the roof of whoever took him.
    for id, kind in loads do
        if kind ~= P.TOBIA then continue end
        local x, y, z, yaw = core.body_spot(id, 0, 1.75, -1.15, 0, 0, 0)
        if x == nil then continue end
        local u = soft((V.clock - up) / 0.55)
        if u < 1 then
            local ax, ay, az = deck()
            person(ax + (x - ax) * u, ay + (y - ay) * u + math.sin(u * math.pi) * 6, az + (z - az) * u, V.clock * 9, "bocca_vola", V.clock % 0.5, "scared", "open", 1.35)
        else
            person(x, y, z, yaw, "dorso_surf", V.clock % 1.4, if V.clock % 3.7 < 0.13 then "shut" else "plain", "plain", 1.2)
        end
    end
    -- In the core: one, two, four, and so on, each laughing at every blow.
    local t = V.clock - inside
    local cx, cy, cz = X + 0.5, G + P.CORE, P.Z
    if t < P.INSIDE + 0.6 then
        local a = P.turn(turn, V.t)
        local step = P.INSIDE / 6
        local many = math.min(P.MANY, 2 ^ (t // step + 1))
        for k = 1, many do
            local born = if k < 3 then 0 else (math.ceil(math.log(k, 2) - 1e-6) - 1) * step
            local fresh = math.clamp((t - born) / 0.3, 0, 1)
            -- They come out of both faces of the wall, where whoever threw him sees them.
            local side = if k % 2 == 0 then 1 else -1
            local r = if k < 3 then 0 else 2 + 11 * math.sqrt(k / P.MANY)
            local c = k * 2.39996 + V.clock * 0.8 * side
            local px, py, pz = wall(a, math.cos(c) * r * soft(fresh), P.CORE - 2 + math.sin(c) * r * 0.85 * soft(fresh), side * (8 + r * soft(fresh) + math.sin(V.clock * 14 + k) * 0.5))
            local fit = FITS[k % #FITS + 1]
            person(px, py, pz, a + (if side > 0 then math.pi else 0), fit.clip, (V.clock + k * 0.37) % fit.long, if k % 3 == 0 then "shut" else "happy", "open", 2.4)
            if fresh < 1 then fx("smoke", px, py + 2, pz, 3.4, 214, 178, 255, 200 * (1 - fresh) // 1, fresh) end
        end
        local beat = t / step % 1
        fx("ring", cx, cy, cz, 6 + t * 3, 214, 178, 255, 255 * (1 - beat) // 1, beat)
        fx("sparks", cx, cy, cz, 7 + t * 2, 255, 200, 120, 255, beat)
    end
    -- Out of it: all of them every way, and the one that counts back to his truck.
    local u = (V.clock - back.t) / HOME
    if u < 1 then
        local ax, ay, az = deck()
        local s = soft(u)
        local x, y, z = back.x + (ax - back.x) * s, back.y + (ay - back.y) * s + math.sin(u * math.pi) * 9, back.z + (az - back.z) * s
        person(x, y, z, V.clock * 7, "bocca_vola", V.clock % 0.5, "happy", "open", 1.35)
        fx("smoke", x, y + 1, z, 1.6, 214, 178, 255, 150, 0.4)
        if back.many then
            for k = 2, P.MANY do
                local px, py, pz = round_it(k, 13 + u * 32)
                local v = math.clamp(u * 1.25 - k % 5 * 0.05, 0, 1)
                if v < 0.8 then person(back.x + px, back.y + py + u * 7 - u * u * 16, back.z + pz, V.clock * 8 + k, "bocca_vola", (V.clock + k * 0.1) % 0.5, "scared", "open", 2.4)
                else fx("smoke", back.x + px, back.y + py + u * 7 - u * u * 16, back.z + pz, 3, 214, 178, 255, 200 * (1 - v) * 5 // 1, v) end
            end
        end
    end
end
-- What has been taken off the road, how big and how high it sits.
local SIZE = { jeep_wreck = 0.42, ruota = 0.85, rottame = 1.0 } :: { [string]: number }
local function load(kind: number, x: number, y: number, z: number, yaw: number, pitch: number, roll: number, k: number)
    local name = P.LOADS[kind]
    if name then put(name, x, y, z, yaw, SIZE[name] * k, pitch, roll) end
end
local function throwing()
    -- On the road, with a ring for whoever could take them.
    for k = 1, #P.LOADS do
        if V.t < (empty[k] or 0) then continue end
        local x, z = P.lies(k)
        x += X
        local name = P.LOADS[k]
        put(name, x, G + (if name == "ruota" then 1.45 else 1), z, k * 1.7, SIZE[name] * 1.7, 0, if name == "ruota" then math.pi / 2 else 0)
        if driving and loads[0] == nil then
            fx("ring", x, G + 1.15, z, 3 + math.sin(V.clock * 4 + k) * 0.2, 120, 214, 255, 210, 0.3)
            fx("glow", x, G + 4.2 + math.sin(V.clock * 3 + k) * 0.2, z, 0.8, 120, 214, 255, 255, 0.2)
        end
    end
    him()
    for id, kind in loads do
        if kind == P.TOBIA then continue end
        local x, y, z, a, b, c = core.body_spot(id, 0, 3.2 + math.sin(V.clock * 9) * 0.04, -0.5, 0.4, 0, 0)
        if x then load(kind, x, y, z, a, b, c, 1) end
    end
    for _, o in thrown do
        if o.sx == 0 then
            local x, y, z = core.body_spot(o.by, 0, 3.2, -0.5)
            if x then o.sx, o.sy, o.sz = x, y, z else continue end
        end
        local u = math.clamp((V.clock - o.t) / 0.7, 0, 1)
        local x, y, z = o.sx + (o.tx - o.sx) * u, o.sy + (o.ty - o.sy) * u + math.sin(u * math.pi) * 3, o.sz + (o.tz - o.sz) * u
        if o.kind == P.TOBIA then person(x, y, z, V.clock * 9, "bocca_vola", V.clock % 0.5, "scared", "open", 1.35 + u * 0.35)
        else load(o.kind, x, y, z, V.clock * 9, V.clock * 7, 0, 1 + u * 0.8) end
        fx("smoke", x, y, z, 2.2, 150, 122, 88, 120, 0.4)
    end
    for _, b in bombs do
        local x, y, z = core.body_spot(b.by, 0, 1.4, 0)
        if x == nil then continue end
        local hx, hy, hz = X, G + 15, P.Z
        local bx, by, bz
        local struck = b.back > 0
        local left = b.t - V.t
        if struck then
            local u = math.clamp((V.t - b.from) / math.max(0.1, b.back - b.from), 0, 1)
            bx, by, bz = b.x + (hx - b.x) * u, b.y + (hy - b.y) * u + math.sin(u * math.pi) * 3, b.z + (hz - b.z) * u
            for j = 1, 5 do
                local v = math.max(0, u - j * 0.03)
                fx("glow", b.x + (hx - b.x) * v, b.y + (hy - b.y) * v + math.sin(v * math.pi) * 3, b.z + (hz - b.z) * v, 1.9 - j * 0.25, 255, 214, 110, 220 - j * 35, 0.3)
            end
        else
            local u = math.clamp(1 - left / P.BOMB, 0, 1)
            bx, by, bz = hx + (x - hx) * u, hy + (y - hy) * u + math.sin(u * math.pi) * 9, hz + (z - hz) * u
            b.x, b.y, b.z = bx, by, bz
            -- It closes round whoever it is for: red, and gold when it is time.
            local now = left < P.STRIKE
            local r = 1.8 + math.max(0, left) * 3.4
            for j = 0, 23 do
                local c = j / 24 * 2 * math.pi + V.clock * 1.5
                core.render.box(x + math.sin(c) * r, G + 1.15, z + math.cos(c) * r, 0.34, 0.1, 0.34, 255, if now then 214 else 70, if now then 90 else 44, 245)
            end
            fx("ring", x, G + 1.2, z, 1.8, 255, if now then 214 else 70, if now then 90 else 44, 230, 0.3)
        end
        put("bomb_held", bx, by, bz, V.clock * 6, 4.4, V.clock * 5)
        fx("glow", bx, by, bz, 2.4 + math.sin(V.clock * 30) * 0.4, 255, 90, 50, 210, 0.2)
        fx("sparks", bx, by + 0.8, bz, 1.2, 255, 210, 120, 255, V.clock * 3 % 1)
    end
    -- The blow: a long blade of light round the buggy.
    for id, at in swung do
        local u = (V.clock - at) / 0.35
        local x, y, z = core.body_spot(id, 0, 1.5, 0)
        if u > 1 or x == nil then continue end
        for j = 0, 25 do
            local c = V.clock * 3 + j * 0.13 + u * 5
            core.render.box(x + math.sin(c) * 3, y, z + math.cos(c) * 3, 0.1 + j * 0.014, 0.16, 0.1 + j * 0.014, 255, 226, 150, 255 * (1 - u) // 1)
        end
    end
    for _, o in booms do
        local u = (V.clock - o.t) / 0.9
        fx("sparks", o.x, o.y, o.z, o.s, 255, 200, 110, 255, u)
        fx("ring", o.x, o.y, o.z, o.s, 255, 150, 80, 255, u)
        fx("glow", o.x, o.y, o.z, o.s * (1 - u), 255, 190, 100, 240 * (1 - u) // 1, u)
        for j = 0, 9 do
            local c = j * 2.4
            fx("smoke", o.x + math.sin(c) * u * o.s * 0.7, o.y + (j % 3) * u * 2, o.z + math.cos(c) * u * o.s * 0.7, o.s * 0.35, 70, 58, 52, 200 * (1 - u) // 1, u)
        end
    end
end
-- A gear, flat on the wall's face, its teeth going round.
local function gear(a: number, along: number, up: number, face: number, r: number, spin: number)
    local x, y, z = wall(a, along, up, (P.FACE + 0.5) * face)
    for k = 0, 13 do
        local c = spin + k / 14 * 2 * math.pi
        local px, py, pz = wall(a, along + math.cos(c) * r, up + math.sin(c) * r, (P.FACE + 0.6) * face)
        core.render.box(px, py, pz, 1.05, 1.05, 1.05, 122, 92, 66, 255)
        if k % 2 == 0 then
            px, py, pz = wall(a, along + math.cos(c) * (r + 0.9), up + math.sin(c) * (r + 0.9), (P.FACE + 0.6) * face)
            core.render.box(px, py, pz, 0.8, 0.8, 0.8, 150, 112, 74, 255)
        end
        if k % 3 == 0 then
            for q = 1, 3 do
                px, py, pz = wall(a, along + math.cos(c) * r * q / 4, up + math.sin(c) * r * q / 4, (P.FACE + 0.5) * face)
                core.render.box(px, py, pz, 0.7, 0.7, 0.7, 84, 62, 48, 255)
            end
        end
    end
    fx("glow", x, y, z, 1.2, 214, 130, 255, 230, 0.2)
end
local GEARS = { { -4.0, 8.5, 4.0 }, { 4.6, 7.0, 3.4 } }
local DECK = 1.92                           -- the truck's
local last = 0.0
core.render.pass("soglia:strada", 105, function()
    -- From the graveyard he is seen through the wall, for a moment out of his truck.
    if V.i == R.CIM and not V.worlds[P.I].closed then
        person(X + P.THROUGH[1] + 1.5, G + 1, P.THROUGH[2] - 5.5, math.pi + 0.3, "idle", V.clock % 2, if V.clock % 4.1 < 0.13 then "shut" else "plain", "plain")
        return
    end
    if V.i ~= P.I then return end
    local dt = math.clamp(V.clock - last, 0, 0.1)
    last = V.clock
    local q = V.worlds[P.I]
    local a = P.turn(turn, V.t)
    -- What it runs on.
    for k = -2, if q.closed then -3 else 2 do
        for _, s in { -1, 1 } do
            local x, _, z = wall(a, k * 7.5, 0, s * 4.6)
            put("ruota", x, G + 3.2, z, a + math.pi / 2, 2.3, -rolled / 2.2)
        end
    end
    if math.random() < 0.5 and math.abs(turn.rate) > 0.05 then
        local x, _, z = wall(a, (math.random() - 0.5) * 36, 0, (math.random() - 0.5) * 12)
        table.insert(puffs, { x = x, y = G + 1.4, z = z, t = 0, s = 2.2 })
    end
    local locked = phase == "lotta" and round == 2 and V.t > jam
    if phase == "lotta" then
        for k = 1, #P.PLATES do
            if gone[k] then continue end
            local p = P.PLATES[k]
            local held = false
            for _, h in ropes do if h == k then held = true end end
            local tug = if held then math.max(0, strain) else 0
            -- Of blocks, as all the rest of it; prised off its place the harder it is pulled.
            for u = -2, 2 do for v = -2, 2 do
                local x, y, z = wall(a, p[1] + u * 1.15, p[2] + v * 1.15, (P.FACE + 0.35 + tug * (0.8 + v * 0.25)) * p[3])
                local rim = math.abs(u) == 2 or math.abs(v) == 2
                core.render.box(x, y, z, 1.12, 1.12, 1.12, if rim then 156 else 112, if rim then 116 else 84, if rim then 78 else 62, 255)
            end end
            local x, y, z = wall(a, p[1], p[2], (P.FACE + 1.5) * p[3])
            if locked then
                for u = -3, 3 do
                    local bx, by, bz = wall(a, p[1] + u, p[2] + u * 0.8, (P.FACE + 1.2) * p[3])
                    core.render.box(bx, by, bz, 0.9, 0.9, 0.9, 60, 46, 86, 255)
                end
            else
                local beat = 0.75 + 0.25 * math.sin(V.clock * 6 + k)
                for c = 0, 3 do
                    local s1, s2 = if c % 2 == 0 then -1 else 1, if c < 2 then -1 else 1
                    local cx, cy, cz = wall(a, p[1] + s1 * 3.3, p[2] + s2 * 3.3, (P.FACE + 1.0) * p[3])
                    fx("glow", cx, cy, cz, 1.1 * beat, 255, 206, 96, 255, 0.2)
                end
                fx("glow", x, y, z, 2.2 * beat, 255, 190, 90, 220, 0.2)
            end
        end
        if round == 2 then
            for _, g in GEARS do
                for _, s in { -1, 1 } do gear(a, g[1], g[2], s, g[3], if locked then V.clock * 2.4 * (if g[1] < 0 then 1 else -1) else 0.3 + math.sin(V.clock * 40) * 0.02) end
            end
            if not locked then
                -- The copy, doing its best.
                for _, s in { -1, 1 } do
                    local x, y, z = wall(a, 0.6, 7.0, (P.FACE + 1.6) * s)
                    person(x, y, z, a + (if s > 0 then math.pi else 0), "bocca_regge", V.clock % 1.6, "scared", "open", 1.6)
                    fx("sparks", x, y + 1, z, 2.6, 255, 190, 100, 255, V.clock * 1.7 % 1)
                end
            end
        end
    end
    if V.t < weak then
        for n = 0, 9 do
            local x, y, z = wall(a, math.cos(n * 2.4) * n * 1.8, 14 + math.sin(n * 2.4) * n * 1.4, (P.FACE + 1) * (if n % 2 == 0 then 1 else -1))
            fx("glow", x, y, z, 3 + math.sin(V.clock * 5 + n), 230, 190, 255, 210, 0.2)
        end
    end
    -- Tobia, his truck, and his own rope in the last act.
    if not q.closed then
        local b = P.turn(truck, V.t)
        local way = if truck.rate >= 0 then 1 else -1
        local tx, tz = X + math.sin(b) * P.TRUCK, P.Z + math.cos(b) * P.TRUCK
        -- Ahead is (-sin yaw, -cos yaw).
        local yaw = math.atan2(-math.cos(b) * way, math.sin(b) * way)
        local hx, hz = -math.sin(yaw), -math.cos(yaw)
        local bob = math.sin(V.clock * 17) * 0.03
        put("camion", tx, G + 1 + bob, tz, yaw, 1, math.sin(V.clock * 11) * 0.004)
        for _, at in { 5.6, -2.4, -4.48, -6.56 } do
            for _, side in { -2.0, 2.0 } do put("ruota", tx - hz * side + hx * at, G + 1.98, tz + hx * side + hz * at, yaw, 1, -travelled / 0.98) end
        end
        for _, side in { -1.2, 1.2 } do fx("glow", tx - hz * side + hx * 7.6, G + 3, tz + hx * side + hz * 7.6, 1.3, 255, 226, 160, 200, 0.3) end
        if math.random() < 0.6 then table.insert(puffs, { x = tx - hx * 8, y = G + 1.4, z = tz - hz * 8, t = 0, s = 1.5 }) end
        local lx, ly, lz = tx - hx * 1.2, G + 1 + DECK + bob, tz - hz * 1.2
        local laugh = V.clock - laughs
        local ex, _, ez = core.player_pos(1)
        local face = if ex and ez then math.atan2(-(ex - lx), -(ez - lz)) else yaw
        if not away and V.clock - back.t > HOME then person(lx, ly, lz, face, if laugh < 1.1 then "copia_esce" else "idle", if laugh < 1.1 then laugh else V.clock % 2,
            if V.clock % 4.3 < 0.13 then "shut" elseif phase == "fine" then "sad" else "plain", if laugh < 0.8 then "open" else "plain", 1.35) end
        -- The core is open: he is what to throw.
        if driving and q.bare > 0 and not away and loads[0] == nil and V.clock - back.t > HOME then
            fx("ring", lx, ly + 0.2, lz, 3.4 + math.sin(V.clock * 5) * 0.4, 255, 206, 96, 255, 0.3)
            fx("glow", lx, ly + 4.6 + math.sin(V.clock * 3) * 0.3, lz, 1.4, 255, 206, 96, 255, 0.2)
        end
        for _, t0 in copies do
            local u = math.clamp((V.clock - t0) / 1.3, 0, 1)
            local wx, wy, wz = wall(a, 0.6, 7.0, (P.FACE + 1.6) * (if math.cos(b - a) >= 0 then 1 else -1))
            local x, y, z = lx + (wx - lx) * u, ly + (wy - ly) * u + math.sin(u * math.pi) * 9, lz + (wz - lz) * u
            person(x, y, z, V.clock * 9, "bocca_vola", V.clock % 0.5, "scared", "open", 1.4)
            fx("jet", x, y + 1, z, 0.8, 214, 178, 255, 230, 0.5, x - (wx - lx) * 0.06, y, z - (wz - lz) * 0.06)
        end
        if round == 3 and phase == "lotta" then
            local s = if math.cos(b - a) >= 0 then 1 else -1
            local wx, wy, wz = wall(a, 16 * way, 12, P.FACE * s)
            cable(lx, ly + 1.4, lz, wx, wy, wz, 0.6)
            put("arpione", wx, wy, wz, math.atan2(lx - wx, lz - wz), 2.6)
        end
    end
    -- The buggies: one's own waiting, and the guns on those that go.
    if not driving then
        local bx, bz = X + P.YARD[1], P.YARD[2]
        put("buggy_fermo", bx, G + 1, bz, -0.85, 1)
        fx("ring", bx, G + 1.1, bz, 3.2, 255, 206, 96, 230, V.clock * 0.7 % 1)
        fx("glow", bx, G + 4.4 + math.sin(V.clock * 3) * 0.2, bz, 0.9, 255, 206, 96, 255, 0.2)
    else one(0, dt) end
    for id in others do one(id, dt) end
    throwing()
    if driving then
        local sx, sy, sz = core.body_spot(0, 0, 0.2, -1.6)
        if sx and math.random() < 0.35 then table.insert(puffs, { x = sx, y = sy, z = sz, t = 0, s = 0.8 }) end
    end
    for _, t in torn do
        local u = (V.clock - t.t) / 2.2
        for k = 0, 24 do
            local i, j = k % 5 - 2, k // 5 - 2
            local d = u * (16 + (k * 7 % 5) * 3)
            core.render.box(t.x + t.nx * d + t.nz * i * (1.1 + u * 2), t.y + j * (1.1 + u) + u * 10 - u * u * 34, t.z + t.nz * d - t.nx * i * (1.1 + u * 2), 1.05, 1.05, 1.05, 140, 104, 72, 255)
        end
        if u < 0.4 then
            fx("sparks", t.x, t.y, t.z, 9, 255, 200, 120, 255, u / 0.4)
            fx("ring", t.x, t.y, t.z, 10, 214, 130, 255, 255, u / 0.4)
        end
    end
    for _, s in puffs do fx("smoke", s.x, s.y + s.t, s.z, s.s * (1 + s.t), 150, 122, 88, 130 * (1 - s.t / 0.9) // 1, s.t / 0.9) end
    -- By the road: what the wasteland is made of.
    for k = 0, 11 do
        local c = k / 12 * 2 * math.pi + 0.2
        local r = P.OUT + 2.6
        local x, z = X + math.sin(c) * r, P.Z + math.cos(c) * r
        if z > 8 then continue end
        if k % 3 == 0 then
            put("antenna", x, G + 1, z, c, 2.6)
            fx("glow", x, G + 9, z, 0.8, 255, 70, 50, if V.clock * 0.8 % 1 < 0.5 then 255 else 60, 0.2)
        else put("rottame", x, G + 1, z, c * 3, 2.0) end
    end
end)
core.hud.pass("soglia:strada", 94, function()
    if V.i ~= P.I then return end
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    if V.t < weak and phase == "lotta" then core.hud.text(0.5, 0.13, "Punto debole: colpisci adesso", 0.024, 1, 255, 200, 110, 200 + 50 * math.sin(V.clock * 8) // 1) end
    if V.clock - verso < 2 then core.hud.text(0.5, 0.3, "Il muro si gira!", 0.05, 1, 255, 120, 90, 255) end
    if not driving then return end
    core.hud.text(0.5, core.hud.above(0.84), if round == 2 then "Sinistro: arpione, lancio   Destro: rimanda le bombe, clacson   G: scendi" else "Sinistro: arpione, lancio   Destro: rimanda le bombe   G: scendi", 0.017, 1, 226, 218, 240, 170)
    for _, b in bombs do
        if b.by ~= 0 or b.back > 0 or b.t < V.t then continue end
        local now = b.t - V.t < P.STRIKE
        core.hud.text(0.5, 0.27, if now then "Destro!" else "Una bomba: aspetta il cerchio", if now then 0.05 else 0.026, 1, 255, if now then 214 else 130, 90, 255)
    end
    if note_t > 0 then core.hud.text(0.5, 0.34, note, 0.026, 1, 255, 214, 150, 255 * math.clamp(note_t, 0, 1) // 1) end
    if strain >= 0 then
        local k = math.clamp(strain, 0, 1)
        core.hud.rect(0.5, 0.40, 0.308, 0.022, 10, 6, 18, 200)
        core.hud.rect(0.5 - 0.15 * (1 - k) * wide, 0.40, 0.3 * k, 0.014, 255, 200 - 110 * k // 1, 90, 250)
        core.hud.text(0.5, 0.425, "Tiro della corda", 0.018, 1, 240, 226, 200, 230)
    elseif V.t < jam and round == 2 and phase == "lotta" then
        local k = math.clamp((jam - V.t) / 11, 0, 1)
        core.hud.rect(0.5, 0.40, 0.308, 0.016, 10, 6, 18, 200)
        core.hud.rect(0.5 - 0.15 * (1 - k) * wide, 0.40, 0.3 * k, 0.009, 214, 178, 255, 250)
    end
end)
return S
