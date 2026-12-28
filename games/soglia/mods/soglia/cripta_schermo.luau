--!strict
-- What a player's machine draws of the crypt's battle (cripta.luau): the lumps
-- of powder, falling, lying and carried; the lava that rises; Bruno's ways, the
-- bomb and its bang, and its fuse seen through the shell. And what to do now.
local L = require("./layout")
local M = require("./mondi")
local P = require("./cripta_pianta")
local V = require("./mostra")
local D = require("./cripta_bomba")
local S = { I = P.I }
local G, X = L.G, M.LIST[P.I].x
type Lump = { x: number, y: number, z: number, t: number, by: number, from: number, seen: number }
type Way = { x: number, y: number, z: number, age: number, shut: number? }
local phase, round, got, heat, tide_at = "", 1, 0, 0.0, -99.0
local pepe, bruno = 0, 0
local lumps: { [number]: Lump } = {}
local ways: { [number]: Way } = {}
local bomb: { number }? = nil               -- from x y z, to x y z, how long, since
local bangs: { { number } } = {}
local smoke: { { number } } = {}            -- x y z dx dy dz size since life
local inside, stew = false, -9.0
local ids: { [string]: number } = {}
local function model(name: string): number
    local id = ids[name]
    if id == nil or id == 0 then
        id = core.model_id(name) or 0
        ids[name] = id
    end
    return id
end
local function puffs(x: number, y: number, z: number, n: number, spread: number, size: number)
    for _ = 1, n do
        table.insert(smoke, { x, y, z, (math.random() - 0.5) * spread, math.random() * spread * 0.4, (math.random() - 0.5) * spread, size * (0.6 + math.random() * 0.8), V.clock, 1.4 + math.random() * 1.6 })
    end
end

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "crip" then
        phase, round, got, heat, tide_at, pepe, bruno = w[2], n(3), n(4), n(5), n(7), n(8), n(9)
    elseif w[1] == "crip_polvere" then
        local old = lumps[n(2)]
        lumps[n(2)] = { x = n(3), y = n(4), z = n(5), t = n(6), by = n(7), from = if old then old.from else V.t, seen = V.clock }
    elseif w[1] == "crip_via" then lumps[n(2)] = nil
    elseif w[1] == "crip_dentro_pentola" then stew = V.clock
    elseif w[1] == "crip_varco" then
        local q = ways[n(2)]
        if n(3) == 1 then ways[n(2)] = { x = n(4), y = n(5), z = n(6), age = 0 }
        elseif q and q.shut == nil then q.shut = 0 end
    elseif w[1] == "crip_bomba" then bomb = { n(2), n(3), n(4), n(5), n(6), n(7), n(8), V.clock }
    elseif w[1] == "crip_dentro" then inside = n(2) == 1
    elseif w[1] == "crip_botto" then
        bomb = nil
        table.insert(bangs, { n(2), n(3), n(4), V.clock })
        puffs(n(2), n(3), n(4) + 2, 40, 16, 2.4)
    end
end)
core.event.on("core:tick", function(ev)
    local dt = ev.dt
    for k, w in ways do
        w.age += dt
        if w.shut then
            w.shut += dt
            if w.shut > 0.8 then ways[k] = nil end
        end
    end
    if bomb and V.clock - bomb[8] > bomb[7] then bomb = nil end
    for k = #bangs, 1, -1 do if V.clock - bangs[k][4] > 1.4 then table.remove(bangs, k) end end
    for k = #smoke, 1, -1 do
        local s = smoke[k]
        s[1] += s[4] * dt; s[2] += s[5] * dt; s[3] += s[6] * dt
        if V.clock - s[8] > s[9] then table.remove(smoke, k) end
    end
    for k, l in lumps do if V.clock - l.seen > 2 then lumps[k] = nil end end
    if V.i ~= S.I and (next(lumps) or next(ways)) then lumps, ways, bomb, inside = {}, {}, nil, false end
end)

local function mine(): number
    local n = 0
    for _, l in lumps do if l.by < 0 then n += 1 end end
    return n
end
-- What to do now, under the enemy's notches.
function S.hint(bare: boolean): string
    if D.falls() then return "La bomba grande sta arrivando: giù la testa" end
    if bare then return if not D.makes() then "Colpisci il nocciolo" elseif mine() > 0 then "Porta la polvere a Pepe: fa la bomba grande" else "Raccogli la polvere per la bomba grande, o colpisci il nocciolo" end
    if phase == "scalda" then return if round == 1 then "La bomba è pronta" else "Bruno scalda il congegno: tieni lontana l'eco" end
    if phase == "va" then return "La bomba è accesa!" end
    if mine() > 0 then return "Porta la polvere a Pepe, accanto alla pentola" end
    for _, l in lumps do if l.by == 0 then return if round == 3 then "La polvere è caduta lassù: passa dal portale" else "Raccogli la polvere nera" end end
    return "Colpisci i solchi viola, o la sua eco: ne cade polvere nera per la bomba"
end

local function lump(x: number, y: number, z: number, size: number)
    core.render.box(x, y, z, 0.6 * size, 0.5 * size, 0.6 * size, 26, 20, 32, 255)
    core.render.box(x + 0.16 * size, y + 0.24 * size, z - 0.1 * size, 0.36 * size, 0.3 * size, 0.36 * size, 52, 38, 66, 255)
    core.render.box(x - 0.2 * size, y + 0.2 * size, z + 0.14 * size, 0.16 * size, 0.16 * size, 0.16 * size, 255, 150, 60, 255)
end
local function lit(x: number, y: number, z: number)
    core.render.fx("sparks", x, y, z, 0.35, 255, 200, 90, 255, V.clock * 4 % 1)
    core.render.fx("glow", x, y, z, 0.5 + 0.1 * math.sin(V.clock * 23), 255, 170, 60, 240, 0)
end
core.render.pass("soglia:cripta", 101, function()
    if V.i ~= S.I then return end
    local fx = core.render.fx
    D.draw()
    -- The lava: red cracks of light first, then over everything but the tombs.
    local since = V.t - tide_at
    local up = P.tide(since)
    if since > 0 and since < P.WARN then
        local k = 90 + 70 * math.sin(V.clock * 14)
        for row = -9, 9 do
            local z = row * 3
            core.render.box(X, G + 1.03, z, 2 * math.sqrt(29 * 29 - z * z), 0.02, 0.5, 255, 90, 20, k // 1)
        end
    elseif up > 0 then
        for row = -14, 14 do
            local z = row * 2
            local h = up + math.sin(V.clock * 1.8 + row * 0.4) * 0.012
            core.render.box(X, G + 1 + h / 2, z, 2 * math.sqrt(29.5 * 29.5 - z * z), h, 2, 255, 92 + 5 * math.sin(row * 0.9 + V.clock) // 1, 18, 236)
        end
        for f = 0, 11 do
            local a = f * 2.4 + V.clock // 1.3
            local r = 5 + f * 1.9
            fx("flame", X + math.cos(a) * r, G + 1.4 + up, math.sin(a) * r, 0.7, 255, 150, 40, 255, (V.clock / 1.3 + f * 0.1) % 1)
        end
    end
    local carried = 0
    for _, l in lumps do
        if l.by ~= 0 then
            if l.by < 0 then carried += 1 continue end
            local x, y, z = core.mob_pos(l.by)
            if x then lump(x, y + 2.3 + 0.1 * math.sin(V.clock * 3), z, 0.8) end
        elseif V.t < l.t then
            -- Off the shell, turning over as it comes.
            local k = math.clamp((V.t - l.from) / math.max(0.1, l.t - l.from), 0, 1)
            local x, y, z = X + (l.x - X) * k, G + 22 + (l.y - G - 22) * k + 26 * k * (1 - k), -33 + (l.z + 33) * k
            lump(x, y, z, 1.7)
            fx("streak", x, y, z, 0.3, 180, 110, 255, 200, 0.5, x - (l.x - X) * 0.07, y - 1.4 * (1 - 2 * k), z - (l.z + 33) * 0.07)
        else
            local y = math.max(l.y, G + 1 + up) + 0.35 + 0.06 * math.sin(V.clock * 2.5)
            lump(l.x, y, l.z, 1)
            fx("glow", l.x, y, l.z, 1.1, 255, 150, 60, 170, 0.3)
            fx("streak", l.x, y, l.z, 0.16, 255, 160, 70, 150, 0.5, l.x, y + 5, l.z)
        end
    end
    -- The cauldron, and the light over it when one has something for it.
    local px, py, pz = X + 14.5, G + 4.2, 17.5
    fx("smoke", px, py + 0.4 + V.clock % 1.6, pz, 0.6 + V.clock % 1.6 * 0.5, 90, 80, 96, 150 * (1 - V.clock % 1.6 / 1.6) // 1, V.clock % 1.6 / 1.6)
    if V.clock - stew < 0.8 then
        local u = (V.clock - stew) / 0.8
        fx("sparks", px, py, pz, 2.4, 255, 170, 70, 255, u)
        fx("ring", px, py, pz, 2.2, 255, 160, 70, 255, u)
    end
    if carried > 0 then
        fx("streak", px, py, pz, 0.35, 255, 190, 90, 220, 0.5, px, py + 12, pz)
        fx("glow", px, py + 0.3, pz, 1.8 + 0.3 * math.sin(V.clock * 5), 255, 180, 80, 220, 0.3)
    end
    if round == 3 and phase == "polvere" and next(lumps) and carried == 0 then
        fx("streak", X + P.IN[1] + 0.5, G + 6, P.IN[2] + 0.5, 0.3, 120, 200, 255, 210, 0.5, X + P.IN[1] + 0.5, G + 16, P.IN[2] + 0.5)
    end
    -- Bruno's device as it warms up.
    if phase == "scalda" and round > 1 then
        local x, y, z = core.mob_pos(bruno)
        if x then
            fx("vortex", x, y + 1.1, z, 0.5 + heat * 1.4, 110, 200, 255, 220, 0.5)
            fx("ring", x, y + 0.1, z, 3.6, 110, 200, 255, 140, 0.5)
            for k = 0, 9 do
                local a = k / 10 * 2 * math.pi
                local on = k / 10 < heat
                core.render.box(x + math.cos(a) * 1.3, y + 2.3, z + math.sin(a) * 1.3, 0.2, 0.2, 0.2, if on then 120 else 40, if on then 220 else 50, if on then 255 else 70, 255)
            end
        end
    end
    for _, w in ways do
        local open = if w.shut then 1 - w.shut / 0.8 else math.min(w.age / 0.6, 1)
        local size = if w.z < -20 then 6 else 1.4
        fx("glow", w.x, w.y, w.z, size * 2.2, 110, 200, 255, 120 * open // 1, 0)
        fx("rift", w.x, w.y, w.z, size, 110, 200, 255, 255, if w.shut then 1 - 0.5 * open else 0.5 * open)
    end
    local b = bomb
    if b then
        local k = math.clamp((V.clock - b[8]) / b[7], 0, 1)
        local x, y, z = b[1] + (b[4] - b[1]) * k, b[2] + (b[5] - b[2]) * k + 7 * b[7] * k * (1 - k), b[3] + (b[6] - b[3]) * k
        core.render.model(model("soglia:bomba_held"), x, y, z, V.clock * 5, if b[7] > 1 then 2 else 1, V.clock * 9)
        lit(x, y + 0.3, z)
        fx("jet", x, y, z, 0.25, 255, 190, 90, 220, 0.5, x + (b[1] - b[4]) * 0.05, y, z + (b[3] - b[6]) * 0.05)
    end
    if inside then
        -- One small light, walking about in there.
        local x, y, z = X + 0.5 + math.sin(V.clock * 1.3) * 5, G + 13 + math.sin(V.clock * 2.7) * 1.5, -31.5
        fx("glow", x, y, z, 3.2, 255, 180, 80, 255, 0.2)
        fx("sparks", x, y, z, 1.6, 255, 210, 120, 255, V.clock * 3 % 1)
        fx("ring", x, y, z, 5, 110, 200, 255, 150, V.clock % 1)
    end
    for _, q in bangs do
        local u = (V.clock - q[4]) / 1.4
        fx("glow", q[1], q[2], q[3], 34 * (1 - u), 255, 200, 110, 255 * (1 - u) // 1, u)
        fx("sparks", q[1], q[2], q[3], 26, 255, 170, 70, 255, u)
        fx("ring", q[1], q[2], q[3], 40, 255, 190, 110, 255, u)
        fx("ring", q[1], q[2] - 6, q[3] + 4, 28, 190, 120, 255, 255, math.min(1, u * 1.4))
    end
    for _, s in smoke do
        local k = (V.clock - s[8]) / s[9]
        fx("smoke", s[1], s[2], s[3], s[7] * (1 + k * 1.6), 84, 78, 84, 210, k)
    end
end)
-- The three lumps the bomb takes: in the cauldron, in hand, or still to come.
core.hud.pass("soglia:cripta", 91, function()
    if V.i ~= S.I then return end
    D.hud()
    if V.worlds[S.I].closed or phase == "aperto" or phase == "fine" or phase == "" then return end
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    local own = mine()
    for k = 1, 3 do
        local x = 0.5 + (k - 2) * 0.034 * wide
        core.hud.rect(x, 0.128, 0.026, 0.02, 10, 6, 18, 200)
        if k <= got then core.hud.rect(x, 0.128, 0.02, 0.014, 255, 160, 60, 250)
        elseif k <= got + own then core.hud.rect(x, 0.128, 0.02, 0.014, 120, 84, 170, 250) end
    end
    if phase == "scalda" and round > 1 then
        core.hud.rect(0.5, 0.15, 0.304, 0.012, 10, 6, 18, 200)
        core.hud.rect(0.5 - 0.15 * (1 - heat) * wide, 0.15, 0.3 * math.clamp(heat, 0, 1), 0.007, 110, 200, 255, 250)
    end
end)
return S
