--!strict
-- What a player's machine draws of the islands' battle (isole.luau): the
-- currents, the rods and their bolts, the islands coming down, the Manta and
-- who rides her, the charged clouds, the crack in the palm; and what to do now.
local L = require("./layout")
local M = require("./mondi")
local P = require("./isole_pianta")
local V = require("./mostra")
local D = require("./isole_ciclone")
local S = { I = P.I }
local G, X = L.G, M.LIST[P.I].x
type Rider = { x: number, y: number, z: number, tx: number, ty: number, tz: number, yaw: number, pitch: number, seen: number }
type Chunk = { x: number, y: number, z: number, vx: number, vy: number, vz: number, s: number, at: number, c: number }
local phase, round, how, charged, waits = "", 1, 0, false, false
local lit = { 0.0, 0.0, 0.0, 0.0 }
local full = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 }
local others: { [number]: Rider } = {}
local bolts: { { number } } = {}            -- from, to, how wide, when
local lamps: { { number } } = {}            -- the ones that gather: where, and when they strike
local darts: { { number } } = {}
local dives: { { number } } = {}
local chunks: { Chunk } = {}
local flash, sea = 0.0, false
local view = 0.0
local yaw, lean, pitch, was_yaw = 0.0, 0.0, 0.0, 0.0
local manta = 0

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "isole" then
        phase, round, lit, how, charged, waits = w[2], n(3), { n(4), n(5), n(6), n(7) }, n(8), n(9) == 1, n(10) == 1
    elseif w[1] == "isole_nubi" then full = { n(2), n(3), n(4), n(5), n(6), n(7) }
    elseif w[1] == "isole_via" then
        local r = others[n(2)]
        if r == nil then
            r = { x = n(3), y = n(4), z = n(5), tx = 0, ty = 0, tz = 0, yaw = 0, pitch = 0, seen = 0 }
            others[n(2)] = r
        end
        r.tx, r.ty, r.tz, r.yaw, r.pitch, r.seen = n(3), n(4), n(5), n(6), n(7), V.clock
    elseif w[1] == "isole_fulmine" then
        table.insert(bolts, { n(2), n(3), n(4), n(5), n(6), n(7), n(8), V.clock })
        flash = 0.8
    elseif w[1] == "isole_lampo" then table.insert(lamps, { n(2), n(3), n(4), n(5), V.t })
    elseif w[1] == "isole_dardo" then table.insert(darts, { n(2), n(3), n(4), n(5), n(6), n(7), V.clock })
    elseif w[1] == "isole_tuffo" then
        table.insert(dives, { n(2), n(3), n(4), V.clock })
        flash = 0.6
    elseif w[1] == "isole_crolla" then
        local q = P.RODS[n(2)]
        if q == nil then return end
        for _ = 1, 70 do
            local a, u = math.random() * 2 * math.pi, math.sqrt(math.random())
            table.insert(chunks, { x = X + q[1] + math.cos(a) * u * q[4], y = G + q[3] - math.random() * 5 * (1 - u), z = q[2] + math.sin(a) * u * q[4],
                vx = math.cos(a) * 1.5, vy = 0, vz = math.sin(a) * 1.5, s = 0.8 + math.random() * 1.8, at = V.clock + (1 - u) * P.FALLS, c = math.random(3) })
        end
    end
end)
core.event.on("core:tick", function(ev)
    local dt = ev.dt
    local here = V.i == S.I
    if here then
        core.cloud_sea(G - 46, G - 26)
        sea = true
    elseif sea then
        core.cloud_sea(0, 0)
        sea, how, phase = false, 0, ""
    end
    if flash > 0 then
        if here then core.sky_flash(flash) end
        flash = math.max(0, flash - dt * 2.5)
    end
    -- From behind her while one rides; at the eye again after.
    local want = if here and how == 2 then 11 else 0
    if want ~= view then
        core.view(want)
        core.player_clip(1, if want > 0 then "glide" else "")
        if want == 0 then core.body_turn(0, 0) end
        view = want
    end
    if view > 0 then core.body_turn(math.deg(pitch * 0.8), 0) end
    local lx, ly, lz = core.player_look(1)
    if lx then
        yaw = math.atan2(lx, -lz)
        pitch += (math.asin(math.clamp(ly, -1, 1)) - pitch) * math.min(1, dt * 5)
        local turn = ((yaw - was_yaw + math.pi) % (2 * math.pi) - math.pi) / math.max(dt, 0.001)
        lean += (math.clamp(turn * 0.4, -0.7, 0.7) - lean) * math.min(1, dt * 3)
        was_yaw = yaw
    end
    for id, r in others do
        local k = math.min(1, dt * 8)
        r.x += (r.tx - r.x) * k; r.y += (r.ty - r.y) * k; r.z += (r.tz - r.z) * k
        if V.clock - r.seen > 1 then others[id] = nil end
    end
    local function old(list: { { number } }, at: number, secs: number)
        for k = #list, 1, -1 do if V.clock - list[k][at] > secs then table.remove(list, k) end end
    end
    old(bolts, 8, 0.7); old(darts, 7, 0.35); old(dives, 4, 1.1)
    for k = #lamps, 1, -1 do if V.t > lamps[k][4] + 0.45 then table.remove(lamps, k) end end
    for k = #chunks, 1, -1 do
        local c = chunks[k]
        if V.clock < c.at then continue end
        c.vy -= 16 * dt
        c.x += c.vx * dt; c.y += c.vy * dt; c.z += c.vz * dt
        if c.y < G - 60 then table.remove(chunks, k) end
    end
end)
local function palm(): (number, number, number)
    local x, y, z = M.body(S.I, V.worlds[S.I], V.t)
    return x, y + P.CROWN, z
end
-- What to do now, under the enemy's notches.
function S.hint(bare: boolean): string
    if bare or D.on() then return D.hint(how == 2) or "Colpisci il nocciolo!" end
    if round == 1 then return if how == 1 then "Plana verso un parafulmine. Le correnti azzurre ti rimandano su" else "Tocca i quattro parafulmini: buttati dal bordo, le ali si aprono da sole" end
    if how ~= 2 then return "Sali sulla Manta: aspetta in fondo all'isola, oltre il bordo" end
    if round == 2 then return if charged then "Sei carico: vola contro la mano" else "Attraversa una nube carica. Accovacciati per scendere dalla Manta" end
    local _, y = core.player_pos(1)
    local _, top = palm()
    return if y and y < top + 9 then "Sali più in alto della mano" else "Picchia sulla crepa nel palmo, a tutta velocità"
end

local EARTH = { { 104, 74, 50 }, { 84, 128, 62 }, { 112, 112, 120 } }
-- face: which way she goes, as a player's yaw; a model turns the other way.
local function draws(x: number, y: number, z: number, face: number, up: number, roll: number, size: number, on: boolean)
    if manta == 0 then manta = core.model_id("soglia:manta") or 0 end
    if manta == 0 then return end
    core.render.model(manta, x, y, z, -face, size, up, roll, 0, 1, nil, "walk", V.clock * (if up > 0.2 then 1.5 else 0.9))
    if not on then return end
    -- The lightning she carries.
    local fx = core.render.fx
    for k = 0, 2 do
        local a, b = V.clock * 9 + k * 2.1, V.clock * 7 + k * 2.7 + 1
        fx("bolt", x + math.cos(a) * 4, y + 0.8, z + math.sin(a) * 4, 0.18, 190, 220, 255, 255, V.clock * 5 % 1, x + math.cos(b) * 4, y + 1.6, z + math.sin(b) * 4)
    end
    fx("glow", x, y + 1, z, 3.4 + math.sin(V.clock * 20) * 0.4, 150, 200, 255, 150, 0.3)
end
D.gives(draws)
-- Under the middle of whoever lies on her, along her own down.
local function carries(): boolean
    local x, y, z = core.player_pos(1)
    if how ~= 2 or x == nil then return false end
    local a = pitch * 0.8
    local d = 1.4 * math.sin(a)
    draws(x + d * math.sin(yaw), y + 0.9 - 1.4 * math.cos(a), z - d * math.cos(yaw), yaw, a, lean, 0.8, charged)
    return true
end
core.render.pass("soglia:isole", 104, function()
    if V.i ~= S.I then return end
    D.draw(phase == "aperto")
    if V.worlds[S.I].closed then
        carries()
        return
    end
    local fx = core.render.fx
    -- The currents: puffs in a spiral, and light running up through them.
    local low, span = G - 18, P.WIND_TOP + 20
    for _, w in P.WINDS do
        local x, z = X + w[1], w[2]
        for k = 0, 13 do
            local h = (V.clock * 7 + k * span / 14) % span
            local u, a = h / span, k * 2.4 + V.clock * 0.8
            fx("smoke", x + math.cos(a) * 1.8, low + h, z + math.sin(a) * 1.8, 2.0 + u * 1.5, 150, 205, 255, 170, 0.15 + u * 0.7)
        end
        for k = 0, 5 do
            local h = (V.clock * 16 + k * span / 6) % span
            local a = k * 1.05 + V.clock * 0.5
            local ox, oz = math.cos(a) * 2.6, math.sin(a) * 2.6
            fx("streak", x + ox, low + h, z + oz, 0.22, 120, 220, 255, 255, 0.5, x + ox, low + h + 5, z + oz)
        end
        fx("ring", x, G + 1, z, P.WIND_R + 0.5 * math.sin(V.clock * 2), 120, 210, 255, 200, 0.4)
    end
    local bx, top, bz = palm()
    if round == 1 and phase == "lotta" then
        for k, q in P.RODS do
            local x, y, z = X + q[1] + 0.5, G + q[3] + 8.2, q[2] + 0.5
            if lit[k] > 0 then
                if V.t < lit[k] + P.HOLDS + 0.6 then
                    fx("bolt", x, y, z, 0.35, 255, 245, 170, 255, V.clock * 4 % 1, bx + q[1] * 0.45, top - P.CROWN + 2, bz + (q[2] + 12) * 0.4)
                    fx("glow", x, y, z, 2.4, 255, 240, 170, 255, 0.1)
                end
            else
                fx("glow", x, y, z, 1.4 + 0.4 * math.sin(V.clock * 5), 255, 220, 120, 230, 0.2)
                fx("streak", x, y, z, 0.35, 255, 225, 130, 200, 0.5, x, y + 12, z)
                fx("ring", x, G + q[3] + 1.1, z, 3, 255, 220, 120, 230, 0.4)
            end
        end
    elseif round == 2 and phase == "lotta" then
        for k, c in P.CLOUDS do
            local x, y, z = X + c[1], G + c[2], c[3]
            local ready = V.t > full[k]
            for n = 0, 7 do
                local a = n * 0.785 + V.clock * 0.25
                local r = 3.4 + math.sin(n * 2.3) * 1.2
                fx("smoke", x + math.cos(a) * r, y + math.sin(n * 1.9 + V.clock * 0.6) * 1.8, z + math.sin(a) * r, 3.6, if ready then 96 else 60, if ready then 112 else 66, if ready then 168 else 86, 220, 0.25)
            end
            if ready then
                for n = 0, 1 do
                    local a, b = V.clock * 6 + n * 3, V.clock * 4.3 + n * 2 + 2
                    fx("bolt", x + math.cos(a) * 4, y + math.sin(b) * 2, z + math.sin(a) * 4, 0.25, 200, 225, 255, 255, V.clock * 4 % 1, x + math.cos(b) * 4, y - math.sin(a) * 2, z + math.sin(b) * 4)
                end
                fx("glow", x, y, z, 5 + math.sin(V.clock * 9), 140, 190, 255, 160, 0.3)
                if how == 2 and not charged then fx("ring", x, y, z, P.CLOUD_R, 170, 215, 255, 230, 0.3) end
            end
        end
    elseif round == 3 and phase == "lotta" then
        local beat = 1 + 0.2 * math.sin(V.clock * 6)
        for n = 0, 6 do
            local a = n * 0.9
            local r = 2 + n * 0.9
            fx("streak", bx + math.cos(a) * 0.6, top + 0.5, bz + math.sin(a) * 0.6, 0.8 * beat, 200, 130, 255, 255, 0.3, bx + math.cos(a) * r, top + 0.7, bz + math.sin(a) * r)
        end
        fx("glow", bx, top + 1.5, bz, 5 * beat, 190, 110, 255, 230, 0.2)
        fx("ring", bx, top + 1, bz, P.CROWN_R, 220, 160, 255, 255, 0.3)
        for n = 0, 4 do
            local u = (V.clock * 0.5 + n / 5) % 1
            fx("ring", bx, top + 44 * (1 - u) + 2, bz, P.CROWN_R * (1.5 - u * 0.6), 220, 160, 255, 210 * u // 1, 0.3)
        end
    end
    -- The Manta: round the hand by herself, waiting beyond the edge, or under whoever rides.
    if not carries() and waits then
        local wx, wy, wz = X + P.WAIT[1], G + P.WAIT[2] + math.sin(V.clock * 1.4) * 0.5, P.WAIT[3]
        draws(wx, wy - 1.4, wz, 0, 0, math.sin(V.clock * 0.9) * 0.08, 0.8, false)
        fx("streak", wx, wy + 2, wz, 0.3, 150, 215, 255, 200, 0.5, wx, wy + 14, wz)
        fx("ring", wx, wy, wz, 6, 150, 215, 255, 210, 0.4)
    elseif how ~= 2 and next(others) == nil then
        local a = V.clock * 0.16
        if not D.pack() then draws(X + math.cos(a) * 46, G + 24 + math.sin(V.clock * 0.4) * 5, -8 + math.sin(a) * 40, a + math.pi, 0, -0.25, 1, false) end
    end
    for _, r in others do draws(r.x, r.y - 0.5, r.z, r.yaw, r.pitch * 0.8, 0, 0.8, false) end
    for _, b in lamps do
        local u = math.clamp((V.t - b[5]) / math.max(0.1, b[4] - b[5]), 0, 1)
        if V.t < b[4] then
            fx("glow", b[1], b[2], b[3], 0.8 + 2.4 * u, 255, 240, 170, 120 + 130 * u // 1, 0.2)
            fx("ring", b[1], b[2], b[3], P.BOLT_R * (2 - u), 255, 90, 60, 255, 0.3)
            fx("ring", b[1], b[2], b[3], P.BOLT_R, 255, 60, 40, 150 + 100 * math.sin(V.clock * 20) // 1, 0.4)
        else
            local k = (V.t - b[4]) / 0.45
            fx("bolt", b[1], b[2] + 26, b[3], 0.9, 255, 245, 190, 255, k, b[1], b[2], b[3])
            fx("sparks", b[1], b[2], b[3], 2.6, 255, 240, 170, 200, k)
        end
    end
    for _, b in bolts do
        local u = (V.clock - b[8]) / 0.7
        fx("bolt", b[1], b[2], b[3], 1.1, 255, 248, 190, 255, u, b[4], b[5], b[6])
        fx("bolt", b[1], b[2], b[3], 0.5, 190, 215, 255, 255, u, b[4] + 3, b[5], b[6] + 2)
        fx("sparks", b[4], b[5], b[6], b[7], 200, 140, 255, 255, u)
        fx("glow", b[4], b[5], b[6], b[7] * (1 - u), 255, 230, 180, 255 * (1 - u) // 1, u)
    end
    for _, b in dives do
        local u = (V.clock - b[4]) / 1.1
        fx("ring", b[1], b[2] + 1, b[3], 26, 220, 150, 255, 255, u)
        fx("sparks", b[1], b[2] + 1, b[3], 16, 230, 170, 255, 255, u)
        fx("glow", b[1], b[2] + 1, b[3], 13 * (1 - u), 240, 200, 255, 255 * (1 - u) // 1, u)
    end
    for _, d in darts do
        local u = (V.clock - d[7]) / 0.35
        fx("streak", d[1], d[2], d[3], 0.2, 255, 210, 120, 230, u, d[1] + (d[4] - d[1]) * u, d[2] + (d[5] - d[2]) * u, d[3] + (d[6] - d[3]) * u)
    end
    for _, c in chunks do
        if V.clock < c.at then continue end
        local k = EARTH[c.c]
        core.render.box(c.x, c.y, c.z, c.s, c.s, c.s, k[1], k[2], k[3], 255)
    end
end)
core.hud.pass("soglia:isole", 94, function()
    if V.i == S.I then D.hud() end
end)
return S
