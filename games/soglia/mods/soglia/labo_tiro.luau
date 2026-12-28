--!strict
-- Dado as a die, on a player's machine (labo.luau says what he does and since when; labo_pianta.luau how long each takes): folded up,
-- thrown at the core, from it to a wall, down again as the room goes over, bigger every time; the face he stops on; and home.
local L = require("./layout")
local M = require("./mondi")
local P = require("./labo_pianta")
local V = require("./mostra")
local D = {}
local I = P.I
local X, G = M.LIST[I].x, L.G
local fx, box = core.render.fx, core.render.box
local LENS = 45
local CX, CY, CZ = X + P.CORE_AT[1], G + P.CORE_AT[2], P.CORE_AT[3]
local QUARTER = math.pi / 2
local does, at, n, good = "", -99.0, 0, 0
local side: number = -1
local fell = -1.0                           -- when the room was seen to be over
local wide = P.WIDE                         -- as it is drawn
local pitch0, pitch1, roll0, roll1 = 0.0, 0.0, 0.0, 0.0
local hits: { { x: number, y: number, z: number, s: number, t: number } } = {}
local px, py, pz = 0.0, 0.0, 0.0            -- where he was last drawn
local shook = -9.0
local close = false
local cube = 0
local function soft(u: number): number
    u = math.clamp(u, 0, 1)
    return u * u * (3 - 2 * u)
end
local function hit(s: number)
    table.insert(hits, { x = px, y = py, z = pz, s = s, t = V.clock })
    shook = V.clock
end
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function num(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "labo_girata" then
        if does == "gira" then fell = V.t end
        return
    elseif w[1] ~= "labo_dado" then return end
    local was = does
    does, at, n, good = w[2], num(3), num(4), num(5)
    local way: number = num(6)
    side = way
    fell = -1
    -- Every flight is some quarters more, so that he lands on a face.
    pitch0, roll0 = pitch1, roll1
    if does == "volo" then pitch0, pitch1, roll0, roll1, wide = 0, QUARTER * 6, 0, 0, P.WIDE
    elseif does == "salta" then
        roll1 = roll0 + (if way > 0 then QUARTER * 3 else -QUARTER * 3)
        hit(3 + wide)
        if was == "gira" or was == "scivola" then pitch1 = pitch0 + QUARTER end
    elseif does == "parete" then hit(2 + wide)
    elseif does == "gira" or does == "scivola" then pitch1 = pitch0 + QUARTER * 2
    elseif does == "fermo" then hit(4 + wide)
    elseif does == "torna" then hit(9) end
end)
local function since(): number return V.t - at end
local function rolling(): boolean return does == "gira" and fell < 0 and since() < P.ROLLS + 0.4 end
-- How far over the room is, as the eye sees it, in degrees.
function D.rolls(): number
    if not rolling() then return 0 end
    local k = soft(since() / P.ROLLS)
    local _, _, lz = core.player_look(1)
    lz = lz or -1
    return 90 * k * -side * (if lz < 0 then -1 else 1) * math.min(1, math.abs(lz) * 1.3)
end
function D.hint(): string?
    if does == "" or V.i ~= I or V.t - at > 12 then return nil end
    if does == "parete" then return "Adesso! Clicca e gira la stanza sotto Dado" end
    if does == "salta" or does == "volo" then return "Quando Dado tocca la parete, clicca: la stanza gira e lui ricade più grande" end
    if does == "fermo" then return "Che faccia esce?" end
    return if does == "torna" then nil else "Dado cade sul nocciolo"
end
core.event.on("core:input", function(ev)
    if V.i ~= I or does == "" or does == "torna" or does == "mano" or V.t - at > 12 then return end
    if ev.action == "mouse_left" or ev.action == "mouse_right" then
        core.net.send(0, "labo_gira")
        ev.cancel = true
    end
end)
-- Where he is: from the core's middle.
local function place(): (number, number, number)
    local s = since()
    local r = wide / 2
    local top, out = P.CORE_R + r, P.CAGE_R - r
    if does == "volo" then
        local u = math.clamp(s / P.FLIES, 0, 1)
        local x0, y0, z0 = X + P.DADO[1] - CX, G + 1.6 - CY, P.DADO[2] - CZ
        return x0 * (1 - u), y0 * (1 - u) + math.sin(u * math.pi) * 5, z0 + (top - z0) * u
    elseif does == "salta" then
        local u = math.clamp(s / P.HOPS, 0, 1)
        local to = -side
        local x0, y0, z0 = 0.0, top, 0.0
        if n == 0 then y0, z0 = 0, top end
        return to * out * u, y0 * (1 - u) + math.sin(u * math.pi) * 4, z0 * (1 - u)
    elseif does == "parete" then return side * out, -0.9 * math.max(0, s - 1.1), 0
    elseif does == "gira" then
        if fell < 0 then return side * out, 0, 0 end
        local u = math.clamp((V.t - fell) / math.max(0.15, P.ROLLS + P.DROPS - (fell - at)), 0, 1)
        return 0, out + (top - out) * u * u, 0
    elseif does == "scivola" then
        local u = math.clamp(s / P.DROPS, 0, 1)
        return side * out * (1 - u), top * u + math.sin(u * math.pi) * 2, 0
    elseif does == "fermo" then
        local u = soft(s / 1.0)
        local z = (top + 6.5) * u
        if s > P.SLAMS - 0.3 then
            local k = math.clamp((s - P.SLAMS + 0.3) / 0.3, 0, 1)
            z = z + 1.5 * math.sin(k * math.pi) - 7.0 * k * k
        end
        return 0, top * (1 - u) + math.sin(u * math.pi) * 3 - 1 * u, z
    end
    -- Home, rolling up as he goes.
    local u = math.clamp(s / P.HOME, 0, 1)
    local x1, y1, z1 = X + P.DADO[1] - CX, G + 1.6 - CY, P.DADO[2] - CZ
    return x1 * u, (-1) * (1 - u) + y1 * u + math.sin(u * math.pi) * 8, (top + 1) * (1 - u) + z1 * u
end
local function looks(x: number, y: number, z: number, tx: number, ty: number, tz: number, fov: number)
    local dx, dy, dz = tx - x, ty - y, tz - z
    core.render.camera(LENS, x, y, z, math.atan2(dx, -dz), math.atan2(dy, math.sqrt(dx * dx + dz * dz)), fov)
    close = true
end
local function flat(x: number, y: number, z: number, s: number, r: number, g: number, b: number, a: number)
    -- A square of light on the wall he keeps to.
    for k = 0, 3 do
        local u = if k % 2 == 0 then (if k == 0 then -s else s) else 0
        local v = if k % 2 == 1 then (if k == 1 then -s else s) else 0
        box(x, y + u, z + v, 0.3, if v == 0 then 0.35 else s * 2, if u == 0 then 0.35 else s * 2, r, g, b, math.clamp(a, 0, 255) // 1)
    end
end
function D.draw(bare: boolean)
    close = false
    for k = #hits, 1, -1 do if V.clock - hits[k].t > 0.8 then table.remove(hits, k) end end
    for _, o in hits do
        local u = (V.clock - o.t) / 0.8
        fx("sparks", o.x, o.y, o.z, o.s * 1.4, 160, 236, 255, 255, u)
        fx("ring", o.x, o.y, o.z, o.s * 1.7, 255, 200, 110, 255 * (1 - u) // 1, u)
    end
    local s = since()
    if does == "" or s < 0 or s > 14 then
        -- He is there to be taken.
        if bare then
            local x, z = X + P.DADO[1], P.DADO[2]
            fx("ring", x, G + 1.1, z, 1.7 + 0.2 * math.sin(V.clock * 5), 127, 233, 255, 220, 0.4)
            local y = G + 3.0 + 0.15 * math.sin(V.clock * 3)
            if cube == 0 then cube = core.model_id("soglia:dado_tiro") or 0 end
            core.render.model(cube, x, y, z, V.clock * 1.6, 0.42, 0.6, 0)
        end
        return
    end
    if cube == 0 then cube = core.model_id("soglia:dado_tiro") or 0 end
    if does == "mano" then
        local x, z = X + P.DADO[1], P.DADO[2]
        looks(x - 1.6, G + 2.2, z + 2.6, x, G + 1.7, z, 50)
        return
    end
    if does == "torna" and s > P.HOME then
        if s < P.HOME + 2.2 then
            local x, z = X + P.DADO[1], P.DADO[2]
            looks(x - 1.6, G + 2.3, z + 2.8, x, G + 1.8, z, 50)
        end
        return
    end
    -- He grows when he has come down, all at once and a little too much.
    local want = P.wide(if does == "gira" then good - 1 else good)
    if does == "fermo" then want *= 1 + 0.45 * soft(s / 1.0) elseif does == "torna" then want = 0.9 + (P.wide(good) - 0.9) * (1 - soft(s / 1.1)) end
    wide += (want - wide) * 0.18
    local x, y, z = place()
    px, py, pz = CX + x, CY + y, CZ + z
    local long = if does == "volo" then P.FLIES elseif does == "salta" then P.HOPS elseif does == "gira" then P.ROLLS + P.DROPS elseif does == "scivola" then P.DROPS else 0.2
    local u = math.clamp(if does == "gira" then (if fell < 0 then 0 else (V.t - fell) / P.DROPS) else s / long, 0, 1)
    local yaw, pitch, roll = 0.0, pitch0 + (pitch1 - pitch0) * u, roll0 + (roll1 - roll0) * u
    if does == "fermo" then
        -- Round and round; a one; and the six he was made with.
        pitch, roll = 0, 0
        if s < P.ONE then
            local v = 1 - (1 - s / P.ONE) ^ 2
            yaw, pitch = math.pi * (1 + 6 * (1 - v)), 2 * math.pi * 3 * (1 - v)
        else yaw = math.pi * (1 - soft((s - P.SIX + 0.35) / 0.35)) end
        if s > P.SLAMS then px += math.sin(V.clock * 70) * 0.15 end
    elseif does == "torna" then pitch, roll = s * 9, s * 5
    elseif does == "parete" then
        -- He holds on, and it is not easy.
        roll += 0.04 * math.sin(V.clock * 34) * math.min(1, s)
    end
    local squash = if V.clock - shook < 0.18 and does ~= "fermo" then 1 + 0.16 * (1 - (V.clock - shook) / 0.18) else 1
    core.render.model(cube, px, py, pz, yaw, wide * squash, pitch, roll)
    fx("glow", px, py, pz, wide * 1.5, 110, 226, 255, 70, 0.3)
    if does == "parete" then
        local left = math.clamp(1 - s / P.STAYS, 0, 1)
        local on = V.clock * 6 % 1 < 0.6
        local wx = CX + side * (P.CAGE_R + 0.2)
        flat(wx, CY, CZ, wide * 0.5 + 0.6 + 5 * left, 255, if on then 226 else 150, 90, 250)
        flat(wx, CY, CZ, wide * 0.5 + 0.7, 255, 226, 90, 250)
        fx("glow", wx, CY, CZ, 6 + wide, 255, 210, 110, 150, 0.3)
        -- Which way it goes: that wall up, and over.
        for k = 0, 8 do
            local a = (k / 8 * 0.9 + V.clock * 0.7 % 0.1) * QUARTER
            local r = P.CAGE_R - 1.4
            box(CX + side * math.cos(a) * r, CY + math.sin(a) * r, CZ + 9, 0.55, 0.55, 0.3, 255, 214, 110, 230)
        end
    elseif does == "fermo" then
        looks(CX + 3.4, CY + 0.6, pz + wide * 0.5 + 6.2, px, py, pz, 58)
        if s > P.SIX and s < P.SLAMS then
            local v = (s - P.SIX) / (P.SLAMS - P.SIX)
            fx("ring", px, py, pz + wide * 0.5, 3 + v * 9, 127, 233, 255, 255 * (1 - v) // 1, v)
            for a = 0, 5 do
                local q = a / 6 * 2 * math.pi + V.clock
                fx("streak", px, py, pz + wide * 0.5, 0.5, 150, 240, 255, 230, 0.3, px + math.cos(q) * (4 + 7 * v), py + math.sin(q) * (4 + 7 * v), pz + wide * 0.5)
            end
        elseif s >= P.SLAMS then
            -- Six at a time.
            local v = (s - P.SLAMS) * 2 % 1
            for a = 0, 5 do
                local q = a / 6 * 2 * math.pi + 0.5
                fx("streak", CX + math.cos(q) * 5, CY + math.sin(q) * 5, CZ + 3, 1.1, 255, 230, 150, 255, 0.4, CX + math.cos(q) * (7 + 10 * v), CY + math.sin(q) * (7 + 10 * v), CZ + 5 + 6 * v)
                fx("sparks", CX + math.cos(q) * 6, CY + math.sin(q) * 6, CZ + 4, 5, 255, 210, 120, 255, v)
            end
            fx("glow", CX, CY, CZ, 15 + 4 * v, 255, 220, 140, 150, 0.2)
        end
    end
end
function D.hud()
    local wider = 1 / math.max(core.hud.aspect(), 0.1)
    local s = since()
    if does == "parete" and s < P.STAYS then
        local left = 1 - s / P.STAYS
        core.hud.text(0.5, 0.33, "Gira!", 0.05 + 0.006 * math.sin(V.clock * 14), 1, 255, 220, 110, 255)
        core.hud.rect(0.5, 0.385, 0.206, 0.014, 10, 6, 18, 200)
        core.hud.rect(0.5 - 0.1 * (1 - left) * wider, 0.385, 0.2 * left, 0.008, 255, 214, 110, 250)
    end
    if not close then return end
    local w, h = 0.60, 0.38
    local x = 1 - (w / 2 + 0.03) * wider
    core.hud.rect(x, 0.50, w + 0.022, h + 0.022, 10, 14, 20, 255)
    core.hud.rect(x, 0.50, w + 0.010, h + 0.010, 127, 233, 255, 255)
    core.hud.camera(LENS, x, 0.50, w, h)
end
return D
