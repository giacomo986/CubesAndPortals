--!strict
-- The Morsalto under a player's hands, in the Secca's battle (secca.luau), and
-- all that is drawn of it: the ship and who is on her, the towers of wrecks, the
-- ropes, the gap in the fingers, the waves, the lighthouse. Whoever has the wheel
-- steers on this machine and tells the server; the others follow. The camera is
-- hers, behind the ship, turned by the mouse. After games/secca's nave.luau.
local L = require("./layout")
local M = require("./mondi")
local P = require("./secca_pianta")
local V = require("./mostra")
local S = { I = P.I }
local X, SEA = M.LIST[P.I].x, L.G + P.SEA
local phase, round, strain, breath = "", 1, 0.0, 0.0
local place = 0                             -- 0 ashore, 1 at the wheel, 2 aboard
local hands = 0
local ready = { 0.0, 0.0 }
local gap = { a = 0.0, t = 0.0, rate = 0.0, still = 0.0 }
type Tower = { life: number, at: number, up: number, yaw: number, gone: number, hook: number, face: number, hurt: number }
local towers: { Tower } = {}
local N = { x = P.MOOR[1], z = P.MOOR[2], yaw = P.MOOR[3], v = 0.0, roll = 0.0, pitch = 0.0, heave = 0.0 }
local to = { x = N.x, z = N.z, yaw = N.yaw, v = 0.0 }
local down: { [string]: boolean } = {}
local want, turn, pushx, pushz, told, bumped = 0.0, 0.0, 0.0, 0.0, 0.0, 0.0
local look, tilt, cam, calm = 0.0, 15.0, 0.0, 9.0
local shake, flash, fired, screamed, climbs = 0.0, 0.0, -9.0, -9.0, -9.0
local seen = false                          -- the camera is hers
local again = 0.0
type Shot = { x: number, y: number, z: number, tx: number, ty: number, tz: number, what: number, t: number }
local shots: { Shot } = {}
local hooks: { { x: number, z: number, tx: number, tz: number, got: number, t: number } } = {}
local waves: { number } = {}
local whirls: { { x: number, z: number, t: number, over: number } } = {}
local bursts: { { x: number, y: number, z: number, s: number, t: number } } = {}
type Puff = { x: number, y: number, z: number, vx: number, vy: number, vz: number, t: number, long: number, s: number }
local puffs: { Puff } = {}
local wake = 0.0
local ids: { [string]: number } = {}
local function model(name: string): number
    local m = ids[name] or 0
    if m == 0 then
        m = core.model_id(if string.find(name, ":") then name else "soglia:" .. name) or 0
        ids[name] = m
    end
    return m
end
local fx = core.render.fx
local function puff(x: number, y: number, z: number, s: number, long: number, vx: number, vy: number, vz: number)
    if #puffs > 160 then table.remove(puffs, 1) end
    table.insert(puffs, { x = x, y = y, z = z, s = s, long = long, vx = vx, vy = vy, vz = vz, t = 0 })
end
local function splash(x: number, z: number, s: number, n: number)
    for _ = 1, n do
        local a = math.random() * 2 * math.pi
        puff(x + math.cos(a) * s * 0.4, SEA + 1, z + math.sin(a) * s * 0.4, 2.4 + math.random() * 2, 1.5, math.cos(a) * s * 1.5, 7 + math.random() * 7, math.sin(a) * s * 1.5)
    end
end

function S.aboard(): boolean return place > 0 end
local function leaves()
    if not seen then return end
    seen = false
    core.view_mouse(false)
    core.fixed_view(0, 0, 0, 0)
    core.view(0)
    again = 0.4
end

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "secca" then
        phase, round, strain, breath = w[2], n(3), n(4), n(9)
        gap = { a = n(5), t = n(6), rate = n(7), still = n(8) }
    elseif w[1] == "secca_torri" then
        for k = 1, (#w - 1) // 6 do
            local o = towers[k]
            local i = 2 + (k - 1) * 6
            if o == nil then
                o = { life = 0, at = 0, up = 0, yaw = 0, gone = 0, hook = 0, face = k * 1.3, hurt = -9 }
                towers[k] = o
            end
            if n(i) < o.life then o.hurt = V.clock end
            o.life, o.at, o.up, o.yaw, o.gone, o.hook = n(i), n(i + 1), n(i + 2), n(i + 3), n(i + 4), n(i + 5)
        end
    elseif w[1] == "secca_bordo" then
        place, hands, ready = n(2), n(3), { n(4), n(5) }
        if place == 0 then leaves() end
    elseif w[1] == "secca_timone" then
        place = 1
        N.x, N.z, N.yaw, N.v, want, turn, pushx, pushz = n(2), n(3), n(4), n(5), 0, 0, 0, 0
        cam, look, tilt, calm = N.yaw, 0, 15, 9
    elseif w[1] == "secca_nave" then to = { x = n(2), z = n(3), yaw = n(4), v = n(5) }
    elseif w[1] == "secca_spinta" then
        pushx, pushz = n(2), n(3)
        shake = 1.2
        if n(4) == 1 then N.v, want = 0, 0 end
    elseif w[1] == "secca_sparo" then
        local yaw, side = n(4), n(5)
        local out = yaw + (if side == 1 then math.pi / 2 else -math.pi / 2)
        for k = -1, 1 do
            local x, z = n(2) - math.sin(yaw) * k * 4 - math.sin(out) * 4, n(3) - math.cos(yaw) * k * 4 - math.cos(out) * 4
            table.insert(shots, { x = x, y = SEA + 4, z = z, tx = n(6) + k * 1.6, ty = L.G + n(7) + k, tz = n(8) - k * 1.6, what = n(9), t = V.clock + math.abs(k) * 0.08 })
            for _ = 1, 3 do puff(X + x, SEA + 4, z, 1.7, 1.5, -math.sin(out) * 9 + math.random() * 4 - 2, 1.5, -math.cos(out) * 9 + math.random() * 4 - 2) end
        end
        flash, fired = 1, V.clock
        shake = math.max(shake, 0.45)
    elseif w[1] == "secca_arpione" then table.insert(hooks, { x = n(2), z = n(3), tx = n(4), tz = n(5), got = n(6), t = V.clock })
    elseif w[1] == "secca_rotta" then
        local q = P.TOWERS[n(2)]
        if q then
            table.insert(bursts, { x = X + q[1], y = SEA + 12, z = q[2], s = 15, t = V.clock })
            splash(X + q[1], q[2], 9, 16)
        end
        shake = math.max(shake, 0.7)
    elseif w[1] == "secca_nocciolo" then
        local x, y, z, s = M.body(S.I, V.worlds[S.I], V.t)
        table.insert(bursts, { x = x, y = y + 13 * s, z = z, s = 18, t = V.clock })
    elseif w[1] == "secca_sperone" then
        table.insert(bursts, { x = X + n(2), y = SEA + 5, z = n(3), s = 20, t = V.clock })
        splash(X + n(2), n(3), 10, 18)
        shake = 1.5
    elseif w[1] == "secca_urlo" then screamed = V.clock
    elseif w[1] == "secca_onda" then table.insert(waves, n(2))
    elseif w[1] == "secca_sale" then climbs = V.clock
    elseif w[1] == "secca_gorgo" then table.insert(whirls, { x = n(2), z = n(3), t = n(4), over = n(5) })
    end
end)
local function looks(): number return cam - math.rad(look) end
core.event.on("core:input", function(ev)
    local a = ev.action :: string
    local key = string.gsub(a, "_up$", "")
    if key == "key_w" or key == "key_s" or key == "key_a" or key == "key_d" then down[key] = key == a end
    if place == 0 or V.i ~= S.I then return end
    if a == "mouse_left" or a == "mouse_right" then
        core.net.send(0, string.format("%s\t%.3f", if a == "mouse_left" then "secca_fuoco" else "secca_destro", looks()))
        ev.cancel = true
    end
end)

-- ------------------------------------------------ at the wheel
local function sail(dt: number)
    if down.key_w then want = math.min(P.FAST - 2 + V.ship.vele, want + 11 * dt) elseif down.key_s then want = math.max(-4, want - 13 * dt)
    elseif want < 0 then want = math.min(0, want + 6 * dt) end
    N.v += math.clamp(want - N.v, -7.5 * dt, (5.0 + 0.6 * V.ship.motori) * dt)
    local wheel = (if down.key_a then 1 else 0) - (if down.key_d then 1 else 0)
    turn += (wheel * (0.42 + 0.40 * math.min(1, math.abs(N.v) / 8)) - turn) * (1 - math.exp(-dt * 2.8))
    N.yaw += turn * dt
    N.x += (-math.sin(N.yaw) * N.v + pushx) * dt
    N.z += (-math.cos(N.yaw) * N.v + pushz) * dt
    local k = math.exp(-dt * 1.9)
    pushx, pushz = pushx * k, pushz * k
    -- The towers, the quay, the edge, the enemy.
    for i, q in P.TOWERS do
        local o = towers[i]
        if o == nil or o.gone > 0 then continue end
        local dx, dz = N.x - q[1], N.z - q[2]
        local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
        if d < P.TOWER_R + 6 then
            N.x, N.z = q[1] + dx / d * (P.TOWER_R + 6), q[2] + dz / d * (P.TOWER_R + 6)
            if N.v > 6 then shake = 0.5 end
            N.v = math.min(N.v, 4.5)
        end
        -- A rope at its end holds her.
        if o.hook > 0 and d > P.ROPE then
            local over = d - P.ROPE
            N.x -= dx / d * over * math.min(1, dt * 3)
            N.z -= dz / d * over * math.min(1, dt * 3)
            if over > 5 then N.x, N.z = q[1] + dx / d * (P.ROPE + 5), q[2] + dz / d * (P.ROPE + 5) end
            shake = math.max(shake, 0.12 + 0.3 * strain)
        end
    end
    for _, o in whirls do
        if V.t < o.t or V.t > o.over then continue end
        local dx, dz = o.x - N.x, o.z - N.z
        local d = math.max(0.5, math.sqrt(dx * dx + dz * dz))
        if d < 34 then
            local f = 8.5 * (1 - d / 40)
            N.x += (dx / d * f - dz / d * f * 0.8) * dt
            N.z += (dz / d * f + dx / d * f * 0.8) * dt
        end
    end
    if math.abs(N.x) < 24 and N.z > 6.2 then N.z = 6.2 end
    local cx, cz = N.x, N.z - P.Z
    local r = math.max(0.1, math.sqrt(cx * cx + cz * cz))
    if r > P.FAR then
        N.x, N.z = cx / r * P.FAR, P.Z + cz / r * P.FAR
        N.v = math.min(N.v, 6)
    end
    -- Her bow gets there before her middle.
    local bx, bz = cx - math.sin(N.yaw) * 11, cz - math.cos(N.yaw) * 11
    local br = math.sqrt(bx * bx + bz * bz)
    local near = math.min(r, br)
    if near < P.BODY and phase ~= "fine" and not V.worlds[S.I].closed then
        if V.clock > bumped then
            bumped = V.clock + 0.7
            core.net.send(0, string.format("secca_qui\t%.2f\t%.2f\t%.3f\t%.2f", N.x, N.z, N.yaw, N.v))
            core.net.send(0, string.format("secca_urto\t%.2f", math.max(0, N.v)))
            shake = 0.6
        end
        local out = P.BODY - near
        N.x += cx / r * out
        N.z += cz / r * out
        N.v = math.min(N.v, 2)
    end
    told -= dt
    if told <= 0 then
        told = 0.1
        core.net.send(0, string.format("secca_qui\t%.2f\t%.2f\t%.3f\t%.2f", N.x, N.z, N.yaw, N.v))
    end
end
local function camera(dt: number)
    local mx, my = core.view_mouse(true)
    if mx and (math.abs(mx) > 0.01 or math.abs(my) > 0.01) then
        look = (look + mx + 180) % 360 - 180
        tilt = math.clamp(tilt + my * 0.8, 3, 48)
        calm = 0
    end
    calm += dt
    cam += P.off(cam, N.yaw) * (1 - math.exp(-dt * 3))
    local s = shake * shake * 0.8
    core.fixed_view(X + N.x - math.sin(N.yaw) * 4 + math.sin(V.clock * 61) * s, SEA + 13 + math.sin(V.clock * 53) * s, N.z - math.cos(N.yaw) * 4 + math.sin(V.clock * 47) * s,
        40, -math.deg(cam) + look, tilt, 66)
end
local function heave(x: number, z: number): number
    -- What a wave does to whatever is there.
    local up = 0.0
    local d = math.sqrt(x * x + (z - P.Z) ^ 2)
    for _, t in waves do
        local r = P.BODY - 4 + (V.t - t) * P.WAVE
        if V.t > t then up += 4.5 * math.exp(-((d - r) / 6) ^ 2) end
    end
    return up
end
core.event.on("core:tick", function(ev)
    local dt = math.min(ev.dt, 0.1)
    if V.i ~= S.I then
        if place > 0 or seen then
            place = 0
            leaves()
        end
        phase, towers, waves, whirls = "", {}, {}, {}
    end
    if again > 0 then
        again -= dt
        if again <= 0 and not seen then core.view(0) end
    end
    if V.i ~= S.I then return end
    shake, flash = math.max(0, shake - dt * 1.3), math.max(0, flash - dt * 5)
    if place == 1 then
        if not seen then
            seen = true
            core.view(0)
            core.view_mouse(true)
        end
        sail(dt)
    else
        local k = 1 - math.exp(-dt * 9)
        N.x, N.z, N.yaw, N.v = N.x + (to.x - N.x) * k, N.z + (to.z - N.z) * k, N.yaw + P.off(N.yaw, to.yaw) * k, to.v
        if place == 2 and not seen then
            seen, cam = true, N.yaw
            core.view(0)
            core.view_mouse(true)
        end
    end
    N.roll += (math.clamp(-turn * N.v * 0.022, -0.17, 0.17) + math.sin(V.clock * 0.7) * 0.02 - N.roll) * (1 - math.exp(-dt * 2))
    local bow, stern = heave(N.x - math.sin(N.yaw) * 10, N.z - math.cos(N.yaw) * 10), heave(N.x + math.sin(N.yaw) * 10, N.z + math.cos(N.yaw) * 10)
    N.pitch += (math.atan2(bow - stern, 20) + math.sin(V.clock * 0.55 + 1) * 0.018 - N.pitch) * (1 - math.exp(-dt * 9))
    N.heave = (bow + stern) / 2 + math.sin(V.clock * 0.8) * 0.3
    if seen then camera(dt) end
    for k = #waves, 1, -1 do if (V.t - waves[k]) * P.WAVE > P.FAR + 10 then table.remove(waves, k) end end
    for k = #whirls, 1, -1 do if V.t > whirls[k].over then table.remove(whirls, k) end end
    for k = #shots, 1, -1 do if V.clock - shots[k].t > 0.7 then
        local o = shots[k]
        if o.what == 0 then splash(X + o.tx, o.tz, 2, 3) else table.insert(bursts, { x = X + o.tx, y = o.ty, z = o.tz, s = if o.what == 3 then 3 else 7, t = V.clock }) end
        table.remove(shots, k)
    end end
    for k = #hooks, 1, -1 do if V.clock - hooks[k].t > 0.9 then table.remove(hooks, k) end end
    for k = #bursts, 1, -1 do if V.clock - bursts[k].t > 0.9 then table.remove(bursts, k) end end
    for k, o in towers do
        if V.t < o.up and V.t < o.at then o.face += P.off(o.face, o.yaw) * (1 - math.exp(-dt * 7)) end
        if o.gone > 0 and o.gone > V.t - 0.3 then
            -- Onto the one that goes with it, or away from the ship.
            local q = P.TOWERS[k]
            o.face = math.atan2(q[1] - N.x, q[2] - N.z)
            for j, r in towers do if j ~= k and r.gone > V.t - 0.4 then o.face = math.atan2(-(P.TOWERS[j][1] - q[1]), -(P.TOWERS[j][2] - q[2])) end end
        end
        if o.at > 0 and V.t > o.at and V.t - dt <= o.at then
            local q = P.TOWERS[k]
            for s = 1, 6 do splash(X + q[1] - math.sin(o.yaw) * s * 6, q[2] - math.cos(o.yaw) * s * 6, 4, 4) end
            shake = math.max(shake, 0.6)
        end
    end
    wake -= dt
    if wake <= 0 and math.abs(N.v) > 2 then
        wake = 0.08
        for _, side in { -3.2, 3.2 } do
            local a = 6 - math.random() * 14
            puff(X + N.x + math.cos(N.yaw) * side - math.sin(N.yaw) * a, SEA - 0.2 + N.heave, N.z - math.sin(N.yaw) * side - math.cos(N.yaw) * a, 1.6, 2.0, math.cos(N.yaw) * side * 1.3, 1.1, -math.sin(N.yaw) * side * 1.3)
        end
    end
    for k = #puffs, 1, -1 do
        puffs[k].t += dt
        if puffs[k].t > puffs[k].long then table.remove(puffs, k) end
    end
end)

-- ------------------------------------------------ in the world
local function aboard(r: number, u: number, a: number): (number, number, number)
    local s, c = math.sin(N.yaw), math.cos(N.yaw)
    local sr, cr = math.sin(N.roll), math.cos(N.roll)
    local right, high = r * cr + u * sr, u * cr - r * sr
    return X + N.x + c * right - s * a, SEA - 1.5 + N.heave + high + a * math.sin(N.pitch), N.z - s * right - c * a
end
local function person(name: string, r: number, u: number, a: number, turned: number, clip: string)
    local x, y, z = aboard(r, u, a)
    core.render.model(model(name), x, y, z, N.yaw + turned, 1, N.pitch, N.roll, 0, 1, nil, clip, (V.clock + r * 3) % 60)
    if name == "vela" then
        local open = clip == "point"
        core.render.model(model("vela_eyes_" .. (if V.clock % 4.3 < 0.13 then "shut" elseif phase == "fine" then "happy" else "angry")), x, y, z, N.yaw + turned, 1, N.pitch, N.roll)
        core.render.model(model("vela_mouth_" .. (if open then "open" elseif phase == "fine" then "happy" else "angry")), x, y, z, N.yaw + turned, 1, N.pitch, N.roll)
    end
end
local function ship()
    local x, y, z = X + N.x, SEA - 1.5 + N.heave, N.z
    for _, name in { "scafo", "cabina", "prua", "cannoni", "motori", "vele" } do
        local clip, at = "idle", V.clock % 6
        if name == "motori" then at = V.clock * (0.35 + math.abs(N.v) / 6) % (4 / 3)
        elseif name == "cannoni" and V.clock - fired < 1.1 then clip, at = "fire", V.clock - fired end
        core.render.model(model(`morsalto_{name}_{V.ship[name]}`), x, y, z, N.yaw, 1, N.pitch, N.roll, 0, 1, nil, clip, at)
    end
    if hands > 0 then person("robot:robot", 0, P.HIGH, -5.9, 0, "idle") end
    for k = 2, math.min(hands, 5) do person("robot:robot", if k % 2 == 0 then -2.2 else 2.2, P.HIGH, 3.5 - k, if k % 2 == 0 then math.pi / 2 else -math.pi / 2, "idle") end
    person("vela", 0, P.HIGH + 0.02, 10.6, 0, if V.clock - screamed < 1.6 then "point" else "idle")
    person("cannoniere", 2.0, P.HIGH, 2.6, -math.pi / 2, if flash > 0.1 then "chop" else "idle")
    for a = -2, 2 do
        local px, py, pz = aboard(0, -1.2, a * 4.2)
        fx("glow", px, py, pz, 4.6 + math.sin(V.clock * 2 + a) * 0.4, 120, 205, 255, 80, 0.3)
    end
end
-- Foam, and what is marked on the sea: cubes, turned to nothing and the same from every side.
local function cube(x: number, y: number, z: number, w: number, h: number, r: number, g: number, b: number, a: number)
    core.render.box(x, y, z, w, h, w, r, g, b, a // 1)
end
local function line(x: number, y: number, z: number, wide: number, r: number, g: number, b: number, a: number, tx: number, ty: number, tz: number)
    local dx, dy, dz = tx - x, ty - y, tz - z
    local n = math.clamp(math.ceil(math.sqrt(dx * dx + dy * dy + dz * dz) / math.max(0.55, wide * 1.6)), 1, 60)
    for i = 0, n do
        local k = i / n
        cube(x + dx * k, y + dy * k, z + dz * k, wide, wide, r, g, b, a)
    end
end
-- A wreck stood on its stern: how far it is over, and which way.
local function lean(o: Tower): number
    if o.at == 0 or V.t > o.up then return 0 end
    if V.t < o.at - 0.35 then return -0.16 * math.clamp(1 - (o.at - 0.35 - V.t) / 1.2, 0, 1) end
    if V.t < o.at then
        local k = 1 - (o.at - V.t) / 0.35
        return -0.16 + 1.68 * k * k
    end
    return 1.52 * math.clamp((o.up - V.t) / 1.2, 0, 1)
end
local function tower(k: number, o: Tower)
    local q = P.TOWERS[k]
    local size = if round == 1 then 1.45 else 1.75
    local over, sunk = lean(o), 0.0
    if o.gone > 0 then
        local s = V.t - o.gone
        if s > 4.5 then return end
        over = 1.5 * math.min(1, s / 1.3) ^ 2
        sunk = math.max(0, s - 1.1) ^ 2 * 2.6
    end
    -- Two ropes tight bend it over.
    if o.hook > 0 then over += 0.45 * strain + math.sin(V.clock * 31) * 0.02 * strain end
    local ache = V.clock - o.hurt
    if ache < 0.4 then over += math.sin(ache * 40) * 0.06 * (1 - ache / 0.4) end
    if o.hook > 0 then o.face += P.off(o.face, math.atan2(-(N.x - q[1]), -(N.z - q[2]))) * 0.05 end
    local pitch = math.pi / 2 - over
    local x, z = X + q[1], q[2]
    local half = 12.5 * size - 4
    local fx_, fz_ = -math.sin(o.face), -math.cos(o.face)
    local cx, cy, cz = x + fx_ * math.cos(pitch) * half, SEA - 1 + math.sin(pitch) * half - sunk, z + fz_ * math.cos(pitch) * half
    -- Not round the camera, when she passes close.
    local ex, ey, ez = core.render.eye()
    local close = false
    if seen and ex and ey and ez then
        local ux, uy, uz = fx_ * math.cos(pitch), math.sin(pitch), fz_ * math.cos(pitch)
        local along = math.clamp((ex - x) * ux + (ey - SEA) * uy + (ez - z) * uz, 0, half * 2 + 8)
        close = (ex - x - ux * along) ^ 2 + (ey - SEA - uy * along) ^ 2 + (ez - z - uz * along) ^ 2 < 13 * 13
    end
    if not close then
        core.render.model(model("relitto"), cx, cy, cz, o.face, size, pitch)
        core.render.model(model("relitto_vele"), cx, cy, cz, o.face, size, pitch)
    end
    if o.gone > 0 then return end
    -- The enemy's hold on it: violet from the sea up along the keel.
    local beat = 0.75 + 0.25 * math.sin(V.clock * 3 + k)
    for i = 0, 4 do
        local a, b = i * 7.0, i * 7.0 + 6
        local s = if i % 2 == 0 then 1.4 else -1.4
        local bx, by, bz = x - fx_ * 1.2 - fz_ * s, SEA, z - fz_ * 1.2 + fx_ * s
        line(bx + fx_ * math.cos(pitch) * a, by + math.sin(pitch) * a, bz + fz_ * math.cos(pitch) * a, 0.9 * beat, 176, 96, 255, 255,
            bx + fx_ * math.cos(pitch) * b, by + math.sin(pitch) * b, bz + fz_ * math.cos(pitch) * b)
    end
    fx("glow", x, SEA + 2, z, 11 * beat, 150, 80, 255, 120, 0.3)
    if phase ~= "lotta" then return end
    -- What it still stands, over it; the red where it comes down.
    if round == 1 then
        for i = 1, P.LIFE // 2 do
            if i * 2 <= o.life then fx("glow", x + (i - (P.LIFE // 2 + 1) / 2) * 3, SEA + 43, z, 1.5, 255, 196, 90, 240, 0.2) end
        end
    elseif round == 2 and o.hook == 0 then fx("ring", x, SEA + 15, z, 7 + math.sin(V.clock * 5), 120, 214, 255, 210, 0.3) end
    if o.at > V.t then
        local u = math.clamp(1 - (o.at - V.t) / 1.9, 0, 1)
        local ax, az = -math.sin(o.yaw), -math.cos(o.yaw)
        local a = 130 + 110 * math.sin(V.clock * (10 + 14 * u))
        -- Tiles on the sea, filling from its foot out as it comes.
        for i = 0, 12 do
            local d = 3 + i * 3
            for s = -2, 2 do
                local lit = i / 13 <= u
                cube(x + ax * d - az * s * P.HALF * 0.45, SEA + 0.9, z + az * d + ax * s * P.HALF * 0.45, 2.0, 0.12, 255, if lit then 70 else 40, 30, if lit then a else 80)
            end
        end
    end
end
local function rope(ax: number, ay: number, az: number, bx: number, by: number, bz: number, slack: number)
    local px, py, pz = ax, ay, az
    for i = 1, 10 do
        local k = i / 10
        local x, y, z = ax + (bx - ax) * k, ay + (by - ay) * k - math.sin(k * math.pi) * slack, az + (bz - az) * k
        line(px, py, pz, 0.34, 236, 196, 130, 255, x, y, z)
        px, py, pz = x, y, z
    end
end
-- The lighthouse she lit again, which now works for her.
local function lighthouse(t: number)
    local x, z = X + P.LIGHT[1], P.LIGHT[2]
    local top = SEA + 38
    core.render.model(model("faro"), x, top, z, 0.6, 1)
    core.render.model(model("lume"), x, top, z, 0.6, 1)
    local y = top - 13.5
    fx("glow", x, y, z, 11, 255, 214, 130, 120, 0.3)
    fx("glow", x, y, z, 4, 255, 246, 214, 230, 0.3)
    local tx, ty, tz = X + math.sin(V.clock * 0.3) * 70, SEA, P.Z + 40
    if phase == "aperto" then tx, ty, tz = X, L.G + 19, P.Z
    elseif round == 3 then
        local a = P.gap(gap, t)
        tx, tz = X + math.sin(a) * P.BODY, P.Z + math.cos(a) * P.BODY
    else
        for k, o in towers do if o.at > t then tx, ty, tz = X + P.TOWERS[k][1], SEA + 14, P.TOWERS[k][2] end end
    end
    local dx, dy, dz = tx - x, ty - y, tz - z
    local d = math.sqrt(dx * dx + dy * dy + dz * dz)
    core.mist_beam(x, y, z, dx / d, dy / d, dz / d, 7, 260, 1.7, 1.3, 0.75)
end
local function opening(t: number)
    local a = P.gap(gap, t)
    local ax, az = math.sin(a), math.cos(a)
    local still = t < gap.still
    local r, g, b = 176, 96, 255
    if still then r, g, b = 255, 214, 110 end
    local x, z = X + ax * (P.BODY - 4), P.Z + az * (P.BODY - 4)
    local beat = 1 + 0.12 * math.sin(V.clock * 6)
    fx("glow", x, SEA + 9, z, (if still then 15 else 8) * beat, r, g, b, 210, 0.3)
    -- Two posts of light, and the lane one comes in by.
    local wide = if still then math.sin(P.OPEN) * P.BODY else 4
    for _, s in { -1, 1 } do
        local px, pz = x + az * s * wide, z - ax * s * wide
        cube(px, SEA + 13, pz, 1.1, 28, r, g, b, if still then 235 else 150)
        if still then line(px, SEA + 1.2, pz, 0.7, r, g, b, 220, px + ax * 52, SEA + 1.5, pz + az * 52) end
    end
    for i = 0, 5 do
        local d = 56 - (V.clock * 16 + i * 9.4) % 56
        local cx, cz = x + ax * d, z + az * d
        for _, s in { -1, 1 } do
            line(cx, SEA + 1.2, cz, 0.8, r, g, b, if still then 240 else 130, cx + ax * 4 + az * s * 5, SEA + 1.6, cz + az * 4 - ax * s * 5)
        end
    end
end
-- Which way the guns bear, on the side one looks at: gold when something is there.
local function aims()
    local side = if P.off(N.yaw, looks()) > 0 then 1 else -1
    local yaw = N.yaw + side * math.pi / 2
    local far = if phase == "aperto" then P.RANGE + 12 else P.RANGE
    local got = false
    local function there(x: number, z: number)
        local dx, dz = x - N.x, z - N.z
        local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
        if d < far and (-dx * math.sin(yaw) - dz * math.cos(yaw)) / d > math.cos(P.ARC) then got = true end
    end
    if phase == "aperto" then there(0, P.Z) elseif round == 1 then for k, o in towers do if o.gone == 0 then there(P.TOWERS[k][1], P.TOWERS[k][2]) end end else return end
    local loaded = V.t > ready[if side == 1 then 1 else 2]
    local r, g, b, a = 150, 200, 220, 90
    if got then r, g, b, a = 255, 206, 90, if loaded then 230 else 110 end
    for _, s in { -1, 1 } do
        local q = yaw + s * P.ARC
        line(X + N.x - math.sin(q) * 9, SEA + 1.4, N.z - math.cos(q) * 9, 0.45, r, g, b, a, X + N.x - math.sin(q) * 46, SEA + 1.4, N.z - math.cos(q) * 46)
    end
    for i = 0, 7 do
        local p, q = yaw + P.ARC * (i / 4 - 1), yaw + P.ARC * ((i + 0.6) / 4 - 1)
        line(X + N.x - math.sin(p) * 46, SEA + 1.4, N.z - math.cos(p) * 46, 0.45, r, g, b, a, X + N.x - math.sin(q) * 46, SEA + 1.4, N.z - math.cos(q) * 46)
    end
end
core.render.pass("soglia:secca", 105, function()
    if V.i ~= S.I then return end
    local t = V.t
    ship()
    lighthouse(t)
    local lx, ly, lz = aboard(0, 7.2, -8.8)
    core.mist_light(5, lx, ly, lz, 18, 0.8, 0.55, 0.28)
    core.mist_light(6, X + N.x, SEA + 5, N.z, if flash > 0 then 36 else 0, 1.6 * flash, 1.0 * flash, 0.4 * flash)
    core.mist_light(7, X + N.x, SEA - 3.5, N.z, 17, 0.28, 0.6, 0.95)
    -- From over the shoulder of whoever looks, where its halo is not seen.
    local back = if seen then looks() else 0
    core.mist_light(8, X + N.x + math.sin(back) * 75, SEA + 48, N.z + math.cos(back) * 75, 135, 0.60, 0.86, 0.90)
    if V.worlds[S.I].closed then return end
    for k, o in towers do
        tower(k, o)
        if o.hook > 0 then
            local ax, ay, az = aboard(if P.off(N.yaw, math.atan2(-(P.TOWERS[k][1] - N.x), -(P.TOWERS[k][2] - N.z))) > 0 then -2 else 2, 5, -10)
            rope(ax, ay, az, X + P.TOWERS[k][1], SEA + 20, P.TOWERS[k][2], math.max(0.4, 9 - strain * 9) * math.clamp((P.ROPE - math.sqrt((N.x - P.TOWERS[k][1]) ^ 2 + (N.z - P.TOWERS[k][2]) ^ 2)) / 20, 0, 1) + 0.3)
            fx("glow", X + P.TOWERS[k][1], SEA + 20, P.TOWERS[k][2], 2.6, 255, 220, 150, 230, 0.3)
        end
    end
    if round == 3 and phase == "lotta" then opening(t) end
    if seen and phase ~= "fine" then aims() end
    for _, at in waves do
        local r = P.BODY - 4 + (t - at) * P.WAVE
        if t < at then
            fx("ring", X, SEA + 2, P.Z, P.BODY + 8 * math.sin(V.clock * 12), 255, 70, 50, 255, 0.4)
            continue
        end
        -- A wall of water in cubes, foam on top.
        local n = math.floor(r * 0.95)
        local tall = 6.5 * math.clamp((t - at) * 2, 0, 1) * math.clamp((P.FAR + 12 - r) / 25, 0, 1)
        for i = 0, n - 1 do
            local a = i / n * 2 * math.pi
            local h = tall * (0.85 + 0.15 * math.sin(i * 1.7 + V.clock * 5))
            local x, z = X + math.sin(a) * r, P.Z + math.cos(a) * r
            cube(x, SEA - 1 + h / 2, z, 5.6, h, 44, 104, 122, 235)
            cube(x + math.sin(a) * 1.2, SEA - 0.7 + h, z + math.cos(a) * 1.2, 4.6, 0.9, 206, 240, 246, 245)
            if i % 4 == 0 then fx("smoke", x, SEA + 1 + h, z, 4, 190, 226, 232, 120, 0.35) end
        end
    end
    for _, o in whirls do
        local k = math.clamp((t - o.t) / 0.8, 0, 1) * math.clamp((o.over - t) / 0.6, 0, 1)
        if t < o.t then
            fx("ring", X + o.x, SEA + 1.5, o.z, 24 + math.sin(V.clock * 12), 255, 70, 50, 255, 0.4)
            continue
        end
        for i = 0, 71 do
            local u = (i / 72 + V.clock * -0.16) % 1
            local r = 4 + u * 26 * k
            local a = i * 2.1 + V.clock * (2.2 - u * 1.2)
            local x, z = X + o.x + math.cos(a) * r, o.z + math.sin(a) * r
            cube(x, SEA - 1 + u * 1.8, z, 1.2 + u * 1.6, 0.7, 120 + i % 3 * 40, 196 + i % 3 * 20, 212 + i % 3 * 16, 235 * k)
        end
        fx("ring", X + o.x, SEA + 1.4, o.z, 10, 255, 70, 50, 220, 0.3)
        fx("vortex", X + o.x, SEA + 1, o.z, 6 * k, 90, 60, 160, 255, 0.5)
    end
    for _, o in shots do
        local u = (V.clock - o.t) / 0.7
        if u < 0 or u > 1 then continue end
        local function at(k: number): (number, number, number)
            k = math.max(0, k)
            return X + o.x + (o.tx - o.x) * k, o.y + (o.ty - o.y) * k + math.sin(k * math.pi) * 5, o.z + (o.tz - o.z) * k
        end
        local x, y, z = at(u)
        local bx, by, bz = at(u - 0.16)
        fx("streak", x, y, z, 0.8, 255, 180, 90, 240, 0.3, bx, by, bz)
        fx("glow", x, y, z, 2.4, 255, 210, 130, 230, 0.3)
    end
    for _, o in hooks do
        local u = math.min(1, (V.clock - o.t) / 0.35)
        if o.got > 0 and u >= 1 then continue end
        local back = if V.clock - o.t > 0.35 then 1 - (V.clock - o.t - 0.35) / 0.55 else 1
        rope(X + N.x, SEA + 5, N.z, X + o.x + (o.tx - o.x) * u * back, SEA + 5 + 14 * u * back, o.z + (o.tz - o.z) * u * back, 1)
    end
    -- Vela's scream, from the bow to the middle, ring in ring.
    local s = V.clock - screamed
    if s < 2.6 then
        local dx, dz = -N.x, P.Z - N.z
        local d = math.max(1, math.sqrt(dx * dx + dz * dz))
        dx, dz = dx / d, dz / d
        for k = 0, 6 do
            local far = (s - k * 0.18) * 60
            if far < 1 or far > d then continue end
            local r, a = 1.5 + far * 0.2, 215 * (1 - far / d) // 1
            local cx, cy, cz = X + N.x + dx * (9 + far), SEA + 7, N.z + dz * (9 + far)
            for j = 0, 17 do
                local u, v = j / 18 * 2 * math.pi, (j + 1) / 18 * 2 * math.pi
                fx("streak", cx - dz * math.cos(u) * r, cy + math.sin(u) * r, cz + dx * math.cos(u) * r, 0.3 + far * 0.006, 186, 236, 250, a, 0.3, cx - dz * math.cos(v) * r, cy + math.sin(v) * r, cz + dx * math.cos(v) * r)
            end
        end
    end
    for _, o in bursts do
        local u = (V.clock - o.t) / 0.9
        fx("sparks", o.x, o.y, o.z, o.s, 255, 200, 120, 255, u)
        fx("glow", o.x, o.y, o.z, o.s * 0.8 * (1 - u), 255, 190, 100, 240 * (1 - u) // 1, u)
    end
    for _, o in puffs do
        local u = o.t / o.long
        local k = (1 - math.exp(-o.t * 2)) / 2
        fx("smoke", o.x + o.vx * k, o.y + o.vy * k * (1 - u * 0.6), o.z + o.vz * k, o.s * (0.8 + u * 1.6), 128, 168, 176, 150 * (1 - u) // 1, u)
    end
    -- Rags of mist that go by, near: what tells the eye it moves.
    for i = 0, 13 do
        local wide = 64
        local gx, gz = (i * 37.7 + V.clock * 1.1) % (wide * 2) - wide, (i * 61.3 + i * i * 7) % (wide * 2) - wide
        local px, pz = X + N.x + (gx - N.x) % (wide * 2) - wide, N.z + (gz - N.z) % (wide * 2) - wide
        local d = math.sqrt((px - X - N.x) ^ 2 + (pz - N.z) ^ 2)
        local a = 34 * math.clamp((wide - d) / 20, 0, 1) * math.clamp((d - 9) / 12, 0, 1)
        if a > 1 then fx("smoke", px, SEA + 1 + math.sin(i * 2.3 + V.clock * 0.2) * 1.5, pz, 9 + i % 4 * 2, 74, 108, 116, a // 1, 0.4) end
    end
end)

-- What to do now, under the enemy's notches.
function S.hint(bare: boolean): string
    if place == 0 then return "Sali sulla Morsalto: dalla passerella in fondo al molo" end
    if bare then return "Metti il fianco verso il nocciolo e fai fuoco" end
    if round == 1 then return "Affianca le torri e spara. Quando si abbattono, colpiscile a terra" end
    if round == 2 then
        local n = 0
        for _, o in towers do if o.hook > 0 then n += 1 end end
        return if n == 0 then "Arpiona una torre da vicino" elseif n == 1 then "Arpiona anche una seconda torre, vicina alla prima" else "Allontanati da tutte e due, a tutte vele"
    end
    return if V.t < gap.still then "Dentro il varco, di prua e a tutte vele!" else "Mettiti davanti al varco, poi fai urlare Vela"
end
core.hud.pass("soglia:secca", 91, function()
    if V.i ~= S.I or not seen then return end
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    local more = round >= 2 and phase == "lotta"
    local base = 0.835
    core.hud.bar(base - (if more then 0.13 else 0.08))
    local function bar(x: number, y: number, q: number, name: string, r: number, g: number, b: number)
        q = math.clamp(q, 0, 1)
        core.hud.rect(x, y, 0.206, 0.016, 8, 12, 16, 190)
        core.hud.rect(x - 0.1 * (1 - q) * wide, y, 0.2 * q, 0.009, r, g, b, 245)
        core.hud.text(x, y - 0.022, name, 0.017, 1, 214, 226, 230, 230)
    end
    local load = P.load(V.ship.cannoni) / (1 + 0.3 * math.max(0, hands - 1))
    for i = 1, 2 do
        local q = 1 - (ready[i] - V.t) / load
        bar(0.5 + (if i == 1 then -0.24 else 0.24) * wide, base, q, if i == 1 then "Cannoni di sinistra" else "Cannoni di destra", if q >= 1 then 255 else 130, if q >= 1 then 206 else 150, if q >= 1 then 90 else 170)
    end
    bar(0.5, base, math.max(0, N.v) / P.FAST, "Vele", 226, 214, 184)
    if round == 3 and phase == "lotta" then
        core.hud.rect(0.5 + 0.2 * (P.RAM / P.FAST - 0.5) * wide, base, 0.003, 0.02, 255, 120, 80, 255)
        bar(0.5, base - 0.05, 1 - (breath - V.t) / P.breath(V.ship.prua), "Urlo di Vela", 196, 236, 246)
    elseif round == 2 and phase == "lotta" then bar(0.5, base - 0.05, strain, "Tiro delle corde", 255, 150 - 80 * strain // 1, 90) end
    local keys = if round == 2 then "Vele: W S    Timone: A D    Sinistro: cannoni    Destro: arpione" elseif round == 3 then "Vele: W S    Timone: A D    Sinistro: cannoni    Destro: urlo di Vela" else "Vele: W S    Timone: A D    Sinistro: cannoni"
    if place == 2 then keys = if round == 2 then "Sinistro: cannoni    Destro: arpione" elseif round == 3 then "Sinistro: cannoni    Destro: urlo di Vela" else "Sinistro: cannoni" end
    core.hud.text(0.5, base + 0.026, keys, 0.017, 1, 190, 204, 208, 210)
    if V.clock - climbs < 1.4 then core.hud.text(0.5, 0.3, "Di prua!", 0.04, 1, 180, 240, 255, 255 * math.min(1, 1.4 - (V.clock - climbs)) // 1) end
end)
return S
