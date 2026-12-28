--!strict
-- What a player's machine draws of the laboratory's battle (labo.luau): the
-- room going over, the brakes, the floor that bites, the machine's arms on the
-- cage and the plate that throws one in; Dado in pieces; and what to do now.
local L = require("./layout")
local M = require("./mondi")
local P = require("./labo_pianta")
local V = require("./mostra")
local D = require("./labo_tiro")
local S = { I = P.I }
local G, X = L.G, M.LIST[P.I].x
local phase, round, q, next_turn, hold, dado, mend, since = "", 1, 0, 0.0, 0.0, 0, -1.0, 0.0
local pulled: { boolean } = {}
local turn: { at: number, dir: number }? = nil
local rolled, blink = false, 0.0
local sparks: { { number } } = {}           -- x y z since kind
local lines: { { number } } = {}            -- where a Scarto will come down: x y z x z since

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "labo" then
        phase, round, q, next_turn, hold, dado, mend, since = w[2], n(3), n(4), n(6), n(7), n(8), n(9), n(10)
        for s = 1, 4 do pulled[s] = string.sub(w[5], s, s) == "1" end
    elseif w[1] == "labo_giro" then turn = { at = n(2), dir = n(3) }
    elseif w[1] == "labo_girata" then
        q, turn, blink = n(2), nil, if n(3) == 1 then 0 else 1
    elseif w[1] == "labo_leva" then
        pulled[n(2)] = true
        local x, y, z = P.brake(n(2), q, 1)
        table.insert(sparks, { X + x, G + y, z, V.clock, 1 })
    elseif w[1] == "fermato" or w[1] == "labo_schizzo" or w[1] == "labo_varco" then
        table.insert(sparks, { n(2), n(3), n(4), V.clock, if w[1] == "fermato" then 2 elseif w[1] == "labo_schizzo" then 3 else 4 })
    elseif w[1] == "labo_riga" then table.insert(lines, { n(2), n(3), n(4), n(5), n(6), V.clock })
    end
end)
core.event.on("core:tick", function(ev)
    blink = math.max(0, blink - ev.dt * 3.2)
    for k = #sparks, 1, -1 do if V.clock - sparks[k][4] > 0.8 then table.remove(sparks, k) end end
    for k = #lines, 1, -1 do if V.clock - lines[k][6] > 0.7 then table.remove(lines, k) end end
    local t = turn
    if t and (V.i ~= S.I or V.t > t.at + P.TURN + 1.5) then
        turn, t = nil, nil
    end
    local angle = 0.0
    if t and V.t > t.at then
        -- The room goes over about the way to the cage. Looking along it the picture
        -- turns with it; across it there is nothing to turn about, and it goes dark.
        local k = math.clamp((V.t - t.at) / P.TURN, 0, 1)
        k = k * k * (3 - 2 * k)
        local _, _, lz = core.player_look(1)
        lz = lz or -1
        angle = 90 * k * t.dir * (if lz < 0 then -1 else 1) * math.min(1, math.abs(lz) * 1.3)
        if math.abs(lz) < 0.7 then blink = math.max(blink, k * (1 - math.abs(lz))) end
    end
    if V.i == S.I and angle == 0 then angle = D.rolls() end
    if angle ~= 0 or rolled then
        core.view_roll(angle, true)
        rolled = angle ~= 0
    end
end)

local SIDES = {
    "Il freno è sulla parete destra: colpisci i solchi o l'eco e la stanza gira",
    "Il freno è sul soffitto: colpisci i solchi o l'eco e la stanza gira",
    "Il freno è sulla parete sinistra: colpisci i solchi o l'eco e la stanza gira",
}
-- What to do now, under the enemy's notches.
function S.hint(bare: boolean): string
    local said = D.hint()
    if said then return said end
    if bare then
        local _, _, z = core.player_pos(1)
        return if z and z < P.IN_CAGE then "Colpisci il nocciolo!" else "Tasto destro su Dado: lancialo nella gabbia. O sali tu sulla piastra"
    end
    if mend >= 0 then return "Dado è a pezzi: stagli accanto e si rimonta" end
    if phase == "blocca" then return if round == 1 then "Dado sta fermando la gabbia" else "Dado ferma la gabbia: tieni lontano tutto da lui" end
    local best = 9
    for _, s in P.WANTS[round] do if not pulled[s] then best = math.min(best, P.slot(s, q)) end end
    if best == 0 then return "Tira il freno acceso" end
    return SIDES[best] or "Freni tirati"
end

local function eye_out(x: number, y: number, z: number, r: number): boolean
    local ex, ey, ez = core.render.eye()
    return ex == nil or ey == nil or ez == nil or (ex - x) ^ 2 + (ey - y) ^ 2 + (ez - z) ^ 2 > r * r
end
-- An arm of the machine: from the room's mouth to a corner of the cage, three
-- lengths with their joints, and the hand on it.
local function arm(side: number, k: number)
    local pts = { { side * 13.5, 2, -26 }, { side * 15.4, 9, -30 }, { side * 13.2, 16, -31.5 }, { side * 9, 19 + side * 3, -33.4 } }
    local reach = k * 3
    for n = 1, 3 do
        local u = math.clamp(reach - n + 1, 0, 1)
        if u <= 0 then break end
        local a, b = pts[n], pts[n + 1]
        local steps = 9
        for s = 0, steps - 1 do
            local f = (s + 0.5) / steps * u
            local x, y, z = X + 0.5 + a[1] + (b[1] - a[1]) * f, G + a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f
            local w = 1.5 - 0.2 * n
            if s % 3 == 1 then core.render.box(x, y, z, w + 0.24, 0.5, w + 0.24, 236, 168, 40, 255) else core.render.box(x, y, z, w, 1, w, 92, 104, 118, 255) end
        end
        core.render.box(X + 0.5 + a[1] + (b[1] - a[1]) * u, G + a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u, 2, 2, 2, 60, 70, 84, 255)
    end
    if k >= 1 then
        local h = pts[4]
        for f = -1, 1 do core.render.box(X + 0.5 + h[1] - side * 1.4, G + h[2] + f * 1.7, h[3] - 1.2, 3, 0.8, 2.6, 236, 168, 40, 255) end
        core.render.fx("sparks", X + 0.5 + h[1] - side * 2, G + h[2], h[3] - 1, 2.4, 255, 200, 110, 255, (V.clock * 1.7 + side * 0.25) % 1)
    end
end
core.render.pass("soglia:labo", 102, function()
    if V.i ~= S.I then return end
    local fx = core.render.fx
    D.draw(phase == "aperto" and mend < 0)
    local wants = P.WANTS[round] or P.WANTS[1]
    if phase == "freni" or phase == "blocca" then
        for _, s in wants do
            local slot = P.slot(s, q)
            local down = pulled[s]
            for part = 0, 4 do
                local x, y, z = P.brake(s, q, 0.15 + part * 0.32)
                if part == 0 then core.render.box(X + x, G + y, z, 1.1, 1.1, 1.1, 70, 80, 94, 255)
                elseif part > 1 then core.render.box(X + x, G + y, z + (part - 1) * (if down then 0.3 else -0.12), 0.22, 0.34, 0.22, 200, 206, 214, 255) end
            end
            local x, y, z = P.brake(s, q, 1.75)
            z += if down then 1.1 else -0.45
            local r, g, b = 255, 70, 50
            if down then r, g, b = 90, 255, 130 end
            core.render.box(X + x, G + y, z, 0.46, 0.46, 0.46, r, g, b, 255)
            fx("glow", X + x, G + y, z, if down then 0.8 else 1.3 + 0.4 * math.sin(V.clock * 6), r, g, b, 220, 0.2)
            if slot == 0 and not down and not turn then fx("streak", X + x, G + y + 0.5, z, 0.3, 255, 110, 80, 220, 0.5, X + x, G + y + 9, z) end
        end
    end
    -- The lamps' floor.
    if P.slot(P.LIVE, q) == 0 and phase == "freni" and not turn then
        for n = 0, 7 do
            local k = V.clock * 2.3 + n * 0.37
            local c, u = k // 1, k % 1
            local h = (c * 7919 + n * 104729) % 9973 / 9973
            local g = (c * 6841 + n * 15485863) % 7919 / 7919
            local x, z = X + 0.5 + (h - 0.5) * 27, P.LIVE_Z[1] + g * (P.LIVE_Z[2] - P.LIVE_Z[1])
            fx("bolt", x, G + 1.15, z, 0.16, 120, 200, 255, 255, u, x + (g - 0.5) * 6, G + 1.15, z + (h - 0.5) * 6)
        end
    end
    -- The machine's arms, and the plate.
    if phase == "blocca" or phase == "aperto" then
        local k = if phase == "aperto" then 1 else math.clamp(hold, 0, 1) * 0.96
        if mend >= 0 then k *= 0.7 + 0.05 * math.sin(V.clock * 9) end
        arm(1, k)
        arm(-1, k)
    end
    local px, pz = X + P.PAD[1], P.PAD[2]
    core.render.box(px, G + 1.06, pz, 3.2, 0.12, 3.2, 70, 80, 94, 255)
    if phase == "aperto" then
        core.render.box(px, G + 1.14, pz, 2.4, 0.06, 2.4, 255, 214, 110, 255)
        for n = 0, 2 do
            local u = (V.clock * 0.9 + n / 3) % 1
            fx("ring", px, G + 1.2 + u * 5, pz - u * 3, 2.6 - u, 255, 210, 100, 255 * (1 - u) // 1, 0.5)
        end
        fx("streak", px, G + 1.2, pz, 0.5, 255, 210, 110, 200, 0.5, px, G + 14, pz - 14)
    end
    -- Dado, in pieces, and the hands on him.
    if mend >= 0 then
        local x, z = X + P.DADO[1], P.DADO[2]
        fx("sparks", x, G + 1.6, z, 1.2, 255, 220, 130, 255, V.clock * 1.6 % 1)
        fx("ring", x, G + 1.1, z, 3.3, 127, 233, 255, 200, 0.5)
        fx("streak", x, G + 2, z, 0.3, 127, 233, 255, 200, 0.5, x, G + 9, z)
        for n = 0, 11 do
            local a = n / 12 * 2 * math.pi
            local on = n / 12 < mend
            core.render.box(x + math.cos(a) * 1.4, G + 2.6, z + math.sin(a) * 1.4, 0.2, 0.2, 0.2, if on then 127 else 40, if on then 233 else 50, if on then 255 else 70, 255)
        end
    end
    for _, l in lines do
        for n = 0, 9 do
            local u = (n + 0.5) / 10
            core.render.box(l[1] + (l[4] - l[1]) * u, l[2] + 0.03, l[3] + (l[5] - l[3]) * u, 0.4, 0.03, 0.4, 255, 50, 36, 210)
        end
    end
    for _, s in sparks do
        local u = (V.clock - s[4]) / 0.8
        if s[5] == 1 then
            fx("sparks", s[1], s[2], s[3], 2.4, 130, 255, 160, 255, u)
            fx("ring", s[1], s[2], s[3], 3, 130, 255, 160, 255, u)
        elseif s[5] == 2 then
            fx("ring", s[1], s[2], s[3], 3, 120, 200, 255, 255, u)
            fx("bolt", s[1] - 3, s[2] + 2, s[3], 0.3, 150, 210, 255, 255, u, s[1] + 3, s[2] - 2, s[3])
        elseif s[5] == 3 then fx("sparks", s[1], s[2], s[3], 2.6, 190, 120, 255, 255, u)
        else fx("rift", s[1], s[2], s[3], 1.3, 190, 120, 255, 255, u) end
    end
    -- The alarm, before it goes over.
    local t = turn
    if t and V.t < t.at then
        local on = V.clock * 3 % 1 < 0.55
        for n = 0, 5 do
            local z = 20 - n * 8
            local x, y = X + 0.5 + t.dir * 15.8, G + 17.5
            if on and eye_out(x, y, z, 2) then
                fx("glow", x, y, z, 3.4, 255, 60, 40, 255, 0.2)
                -- Which way it goes: that wall is coming down.
                fx("streak", x, y, z, 0.5, 255, 80, 50, 240, 0.5, x, y - 8, z)
            end
        end
    end
end)
core.hud.pass("soglia:labo", 92, function()
    if V.i ~= S.I then return end
    if blink > 0 then core.hud.rect(0.5, 0.5, 4, 1.2, 4, 6, 10, 255 * math.min(1, blink * 1.1) // 1) end
    D.hud()
    if V.worlds[S.I].closed or phase == "aperto" or phase == "fine" or phase == "" then return end
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    local wants = P.WANTS[round] or P.WANTS[1]
    for k, s in wants do
        local x = 0.5 + (k - (#wants + 1) / 2) * 0.034 * wide
        core.hud.rect(x, 0.128, 0.026, 0.02, 10, 6, 18, 200)
        if pulled[s] then core.hud.rect(x, 0.128, 0.02, 0.014, 90, 255, 130, 250) else core.hud.rect(x, 0.128, 0.02, 0.014, 150, 40, 34, 250) end
    end
    local f, r, g, b = 0.0, 236, 168, 40
    if mend >= 0 then f, r, g, b = mend, 127, 233, 255
    elseif phase == "blocca" then f, r, g, b = hold, 255, 214, 110
    else f = math.clamp((next_turn - V.t) / 24, 0, 1) end
    core.hud.rect(0.5, 0.15, 0.304, 0.012, 10, 6, 18, 200)
    core.hud.rect(0.5 - 0.15 * (1 - math.clamp(f, 0, 1)) * wide, 0.15, 0.3 * math.clamp(f, 0, 1), 0.007, r, g, b, 250)
end)
return S
