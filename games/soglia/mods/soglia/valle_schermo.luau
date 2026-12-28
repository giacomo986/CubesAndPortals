--!strict
-- What a player's machine draws of the valley's battle (valle.luau): the arm
-- and the fist that comes down, Basoalth on it, the charges, the tank and the
-- helicopter, who shoots at what; and what to do now.
local C = require("./corpo")
local L = require("./layout")
local M = require("./mondi")
local P = require("./valle_pianta")
local V = require("./mostra")
local D = require("./valle_tregua")
local S = { I = P.I }
local G, X = L.G, M.LIST[P.I].x
type Fist = { x: number, z: number, at: number, up: number, held: boolean, born: number, gone: number? }
local phase, round, loaded, mine = "", 1, 0, false
local charges = { 0.0, 0.0, 0.0 }
local fist: Fist? = nil
local shots: { { number } } = {}
local booms: { { number } } = {}
local smoke: { { number } } = {}
local chips: { { number } } = {}
local ways: { { number } } = {}
local fired = -9.0
local aim, shake = 0.0, 0.0
local ids: { [string]: number } = {}
local function model(name: string): number
    local id = ids[name]
    if id == nil or id == 0 then
        id = core.model_id("soglia:" .. name) or 0
        ids[name] = id
    end
    return id
end
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "valle" then
        phase, round, charges, loaded, mine = w[2], n(3), { n(4), n(5), n(6) }, n(7), n(8) == 1
    elseif w[1] == "valle_pugno" then fist = { x = n(2), z = n(3), at = n(4), up = n(5), held = n(6) == 1, born = V.t }
    elseif w[1] == "valle_su" then if fist then fist.gone = V.t end
    elseif w[1] == "valle_sparo" then table.insert(shots, { n(2), n(3), n(4), n(5), n(6), n(7), V.clock })
    elseif w[1] == "valle_scheggia" then table.insert(chips, { n(2), n(3), n(4), V.clock })
    elseif w[1] == "valle_carro" then
        fired = V.clock
        table.insert(shots, { X + P.TANK[1], G + 3.2, P.TANK[2] - 5, n(2), n(3), n(4), V.clock, 1 })
    elseif w[1] == "labo_varco" and V.i == S.I then table.insert(ways, { n(2), n(3), n(4), V.clock })
    elseif w[1] == "valle_botto" then
        table.insert(booms, { n(2), n(3), n(4), n(5), V.clock })
        for _ = 1, 16 do table.insert(smoke, { n(2), n(3), n(4), (math.random() - 0.5) * 9, math.random() * 5, (math.random() - 0.5) * 9, 1.4 + math.random() * 1.6, V.clock, 1.2 + math.random() * 1.4 }) end
    end
end)
core.event.on("core:tick", function(ev)
    local dt = ev.dt
    local function old(list: { { number } }, at: number, secs: number)
        for k = #list, 1, -1 do if V.clock - list[k][at] > secs then table.remove(list, k) end end
    end
    old(shots, 7, 0.3); old(booms, 5, 0.9); old(chips, 4, 0.5); old(ways, 4, 0.8)
    for k = #smoke, 1, -1 do
        local s = smoke[k]
        s[1] += s[4] * dt; s[2] += s[5] * dt; s[3] += s[6] * dt
        if V.clock - s[8] > s[9] then table.remove(smoke, k) end
    end
    local f = fist
    if f and (V.i ~= S.I or (f.gone and V.t > f.gone + 1.2) or V.t > f.up + 3) then fist = nil end
end)
function S.near(): boolean
    local f = fist
    if f == nil or V.i ~= S.I or V.t < f.at or f.gone then return false end
    local x, _, z = core.player_pos(1)
    return x ~= nil and math.abs(x - f.x) < 9 and math.abs(z - f.z) < 11
end
function S.at_gun(): boolean
    if V.i ~= S.I then return false end
    local x, y, z = core.player_pos(1)
    return x ~= nil and (x - X - P.GUN[1]) ^ 2 + (z - P.GUN[2] - 1) ^ 2 < 3 and y < G + 3
end
-- What to do now, under the enemy's notches.
function S.hint(bare: boolean): string
    if bare or D.on() then return D.hint() or "Colpisci il nocciolo!" end
    local f = fist
    local down = f ~= nil and V.t > f.at and f.gone == nil
    if S.at_gun() and not down then return "Tasto sinistro: mitragliatrice" end
    if round == 1 then return if down then "Il pugno è a terra: colpiscilo!" else "Fai cadere il pugno su una carica: stacci sopra e spostati all'ultimo" end
    if round == 2 then
        if mine then return "Porta il colpo al carro dei blu, a sinistra" end
        if loaded == 0 then return "Prendi un colpo di carro dalle casse dei rossi, a destra" end
        return if down then "Il carro spara! Colpisci anche tu il pugno" else "Il carro è carico: spara appena il pugno è a terra"
    end
    return if down then "Basoalth lo tiene: sali dalle nocche e colpisci la crepa in cima" else "Fatti picchiare vicino: Basoalth terrà giù il pugno"
end

local SKIN = { { 58, 42, 84 }, { 38, 28, 58 }, { 150, 78, 230 } }
local function block(x: number, y: number, z: number, w: number, h: number, d: number, k: number)
    local ex, ey, ez = core.render.eye()
    if ex and ey and ez and math.abs(ex - x) < w / 2 + 0.2 and math.abs(ey - y) < h / 2 + 0.2 and math.abs(ez - z) < d / 2 + 0.2 then return end
    local c = SKIN[k]
    core.render.box(x, y, z, w, h, d, c[1], c[2], c[3], 255)
end
-- The arm: from the big hand, up and over, down to the fist's wrist.
local function arm(x: number, y: number, z: number)
    local sx, sy, sz = X + 0.5, G + 26, -46
    for s = 0, 15 do
        local u = (s + 0.5) / 16
        local px, pz = sx + (x - sx) * u, sz + (z - sz) * u
        local py = sy + (y - sy) * u + math.sin(u * math.pi) * 15
        local w = 6.4 - u * 1.6 + math.sin(s * 2.1) * 0.4
        block(px, py, pz, w, w, w, if s % 4 == 3 then 3 elseif s % 2 == 0 then 1 else 2)
    end
end
local function machine(name: string, x: number, y: number, z: number, yaw: number, scale: number)
    local id = model(name)
    if id > 0 then core.render.model(id, x, y, z, yaw, scale) end
end
core.render.pass("soglia:valle", 103, function()
    if V.i ~= S.I then return end
    D.draw()
    local fx = core.render.fx
    local f = fist
    local tx, tz = X, -50.0
    if f then
        local high, down = 0.0, V.t >= f.at
        if not down then
            local k = math.clamp((V.t - f.born) / math.max(0.1, f.at - f.born), 0, 1)
            high = 34 * (1 - k ^ 3)
            -- Its shadow, closing on where it will be.
            local beat = 0.55 + 0.45 * math.sin(V.clock * (8 + k * 14))
            for n = 0, 10 do
                local z = f.z + P.DEEP + n * (P.FRONT - P.DEEP) / 10
                core.render.box(f.x, G + 1.05, z, (P.WIDE * 2 + 1.6) * (0.4 + 0.6 * k), 0.02, 1, 255, 40, 24, 80 + 110 * beat // 1)
            end
        elseif f.gone then high = 34 * math.clamp((V.t - f.gone) / 1.1, 0, 1) ^ 1.6
        end
        if not down or f.gone or V.t < f.at + 0.4 then
            -- In the air, as it is laid in blocks once it is down.
            block(f.x, G + 3.5 + high, f.z - 1, 9, 5, 7, 1)
            for n = 0, 3 do block(f.x - 3.4 + n * 2.3, G + 2.2 + high, f.z + 4, 1.9, 3, 4, 2) end
            block(f.x, G + 6.1 + high, f.z, 3, 0.3, 4, 3)
        end
        arm(f.x, G + 8.5 + high, f.z - 3)
        block(f.x, G + 7.4 + high, f.z - 3, 5.4, 4, 2.4, 2)
        if down and not f.gone then
            tx, tz = f.x, f.z
            local u = math.clamp((V.t - f.at) / 0.8, 0, 1)
            if u < 1 then
                fx("ring", f.x, G + 1.2, f.z, 13, 255, 190, 120, 255, u)
                fx("sparks", f.x, G + 1.5, f.z, 9, 255, 200, 130, 255, u)
            end
            if f.held then
                -- Basoalth, up out of the ground behind it, with his arms on it.
                local age = V.t - f.at
                local id = model("basoalth_giant")
                local shiver = math.sin(V.clock * 31) * 0.12
                if id > 0 then core.render.model(id, f.x + shiver, G - 20 + 13 * math.clamp(age / 0.9, 0, 1), f.z - 8, math.pi, 0.62, 0, 0, 0, 1, nil, "smash", 0.9 + 0.1 * math.sin(V.clock * 3)) end
                fx("glow", f.x, G + 7, f.z - 0.5, 2.4 + 0.5 * math.sin(V.clock * 8), 190, 110, 255, 230, 0.2)
                fx("streak", f.x, G + 6.5, f.z, 0.4, 200, 130, 255, 230, 0.5, f.x, G + 17, f.z)
                fx("sparks", f.x + math.sin(V.clock * 5) * 4, G + 5, f.z - 4, 3, 255, 150, 60, 255, V.clock * 1.8 % 1)
            end
        end
    end
    -- The charges, and which are there.
    if round == 1 and phase == "lotta" then
        for k, c in P.CHARGES do
            local x, z = X + c[1], c[2]
            local ready = V.t > charges[k]
            core.render.box(x, G + 1.12, z, 2.4, 0.24, 2.4, 70, 74, 66, 255)
            core.render.box(x, G + 1.3, z, 1.5, 0.2, 1.5, if ready then 220 else 60, if ready then 60 else 56, 40, 255)
            if ready then
                local on = V.clock * 1.6 % 1 < 0.5
                fx("glow", x, G + 1.6, z, if on then 1.5 else 0.7, 255, 80, 50, 230, 0.2)
                for q = 0, 23 do
                    local a = q / 24 * 2 * math.pi
                    core.render.box(x + math.cos(a) * P.NEAR, G + 1.04, z + math.sin(a) * P.NEAR, 0.34, 0.03, 0.34, 255, 190, 70, 190)
                end
                fx("streak", x, G + 1.6, z, 0.22, 255, 150, 60, 170, 0.5, x, G + 8, z)
            end
        end
    end
    -- The blues' tank, its turret after the fist; the wrecks; the mounted gun.
    local ax, az = X + P.TANK[1], P.TANK[2]
    local want = math.atan2(tx - ax, -(tz - az))
    aim += ((want - aim + math.pi) % (2 * math.pi) - math.pi) * 0.06
    local kick = math.clamp(1 - (V.clock - fired) / 0.5, 0, 1)
    machine("tank_hull", ax, G + 1, az, 0, 1)
    machine("tank_turret", ax, G + 2.5, az + 0.3, -aim, 1)
    machine("tank_gun", ax + math.sin(aim) * (1.4 - kick), G + 3.1, az + 0.3 - math.cos(aim) * (1.4 - kick), -aim, 1)
    if kick > 0 then
        local mx, mz = ax + math.sin(aim) * 5.2, az - math.cos(aim) * 5.2
        fx("glow", mx, G + 3.1, mz, 3 * kick, 255, 210, 120, 255, 0)
        fx("smoke", mx, G + 3.4, mz, 2, 150, 140, 130, 200 * kick // 1, 1 - kick)
    end
    machine("tank_wreck", X - 9, G + 0.9, -17, 0.8, 1)
    machine("jeep_wreck", X + 19, G + 0.9, 2, 2.2, 1)
    local gx, gz = X + P.GUN[1], P.GUN[2] - 0.6
    machine("mg_tripod", gx, G + 1, gz, 0, 1)
    local lx, ly, lz = core.player_look(1)
    local at = S.at_gun()
    local mid = model("mg")
    if mid > 0 then core.render.model(mid, gx, G + 2.2, gz, if at then -math.atan2(lx or 0, -(lz or -1)) else 0, 1.1, if at then math.asin(math.clamp(ly or 0, -1, 1)) else 0) end
    -- The reds' shells, and one in one's arms.
    for k = 0, 5 do
        local id = model("shell")
        if id > 0 then core.render.model(id, X + P.DUMP[1] - 1.2 + k % 3 * 1.1, G + 1.5 + k // 3 * 0.7, P.DUMP[2], 0, 3.4, math.pi / 2) end
    end
    if round == 2 and phase == "lotta" then
        if mine then fx("streak", ax, G + 5, az, 0.35, 90, 150, 255, 230, 0.5, ax, G + 16, az)
        elseif loaded < 2 then fx("streak", X + P.DUMP[1], G + 2, P.DUMP[2], 0.35, 255, 110, 80, 230, 0.5, X + P.DUMP[1], G + 13, P.DUMP[2]) end
    end
    -- The helicopter, round the field, and its rockets when the hand is open.
    local turn = V.clock * 0.22
    local hx, hy, hz = X + math.cos(turn) * 34, G + 21 + math.sin(V.clock * 0.7) * 1.5, 4 + math.sin(turn) * 26
    local heli = model("heli")
    if heli > 0 then core.render.model(heli, hx, hy, hz, math.pi - turn, 1.1, -0.08, 0.16, 0, 1, nil, "spin", V.clock) end
    if phase == "aperto" then
        local x, y, z, k = M.body(S.I, V.worlds[S.I], V.t)
        for n = 0, 1 do
            local u = (V.clock * 0.9 + n * 0.5) % 1
            local bx, by, bz = x + math.sin(V.clock // 1 * 2.4 + n) * 8, y + C.N * k * 0.55, z + 17
            local px, py, pz = hx + (bx - hx) * u, hy + (by - hy) * u, hz + (bz - hz) * u
            if u < 0.85 then fx("jet", px, py, pz, 0.5, 255, 190, 90, 255, 0.5, px - (bx - hx) * 0.05, py - (by - hy) * 0.05, pz - (bz - hz) * 0.05)
            else fx("sparks", bx, by, bz, 5, 255, 180, 80, 255, (u - 0.85) / 0.15) end
        end
    end
    for _, s in shots do
        local u = (V.clock - s[7]) / 0.3
        if s[8] then fx("jet", s[1] + (s[4] - s[1]) * math.min(1, u * 1.2), s[2] + (s[5] - s[2]) * u, s[3] + (s[6] - s[3]) * math.min(1, u * 1.2), 0.7, 255, 220, 140, 255, 0.5, s[1] + (s[4] - s[1]) * u * 0.7, s[2] + (s[5] - s[2]) * u * 0.7, s[3] + (s[6] - s[3]) * u * 0.7)
        elseif u < 0.6 then
            fx("beam", s[1], s[2], s[3], 0.04, 255, 220, 130, 230, u, s[4], s[5], s[6])
            fx("glow", s[1], s[2], s[3], 0.5, 255, 210, 120, 255, u)
        end
    end
    for _, s in chips do
        local u = (V.clock - s[4]) / 0.5
        fx("sparks", s[1], s[2], s[3], 1.7, 214, 130, 255, 255, u)
    end
    for _, s in ways do fx("rift", s[1], s[2], s[3], 1.5, 190, 60, 60, 255, (V.clock - s[4]) / 0.8) end
    for _, b in booms do
        local u = (V.clock - b[5]) / 0.9
        fx("glow", b[1], b[2], b[3], b[4] * (1 - u), 255, 200, 110, 255 * (1 - u) // 1, u)
        fx("sparks", b[1], b[2], b[3], b[4], 255, 170, 70, 255, u)
        fx("ring", b[1], b[2] - 0.8, b[3], b[4] * 1.4, 255, 190, 110, 255, u)
    end
    for _, s in smoke do
        local k = (V.clock - s[8]) / s[9]
        fx("smoke", s[1], s[2], s[3], s[7] * (1 + k), 90, 82, 74, 200, k)
    end
end)
core.hud.pass("soglia:valle", 93, function()
    if V.i ~= S.I then return end
    D.hud()
    if phase ~= "lotta" or V.worlds[S.I].closed then return end
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    if round == 2 then
        for k = 1, 2 do
            local x = 0.5 + (k - 1.5) * 0.034 * wide
            core.hud.rect(x, 0.128, 0.026, 0.02, 10, 6, 18, 200)
            if k <= loaded then core.hud.rect(x, 0.128, 0.02, 0.014, 255, 190, 80, 250)
            elseif k == loaded + 1 and mine then core.hud.rect(x, 0.128, 0.02, 0.014, 200, 90, 70, 250) end
        end
    end
    local f = fist
    if f and V.t > f.at and f.gone == nil then
        local u = math.clamp((f.up - V.t) / math.max(1, f.up - f.at), 0, 1)
        core.hud.rect(0.5, 0.15, 0.304, 0.012, 10, 6, 18, 200)
        core.hud.rect(0.5 - 0.15 * (1 - u) * wide, 0.15, 0.3 * u, 0.007, 214, 130, 255, 250)
    end
end)
return S
