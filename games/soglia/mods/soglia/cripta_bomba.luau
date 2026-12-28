--!strict
-- The big bomb of the crypt's battle, on a player's machine (cripta.luau says when; cripta_pianta.luau where, and how long):
-- as it is made, down and down between Bruno's two doors, into the core, and what becomes of that.
local L = require("./layout")
local M = require("./mondi")
local P = require("./cripta_pianta")
local V = require("./mostra")
local D = {}
local X, G = M.LIST[P.I].x, L.G
local fx, box = core.render.fx, core.render.box
local LENS = 43
local R = 0.1165                            -- the model's own half width, and how far under its hand its middle is
local LOW = 0.16
local BLUE, GOLD = { 90, 190, 255 }, { 255, 176, 70 }
local HIT = P.FALL + P.FALLS + 0.4          -- when it is in the core
local HIGH = P.TOP - P.LOW
local made, making, grown = 0, false, -9.0  -- lumps in it; whether it is there; when it last grew
local fell, burst = -99.0, -99.0
local close = false
local ids: { [string]: number } = {}
local function model(name: string): number
    local m = ids[name] or 0
    if m == 0 then
        m = core.model_id("soglia:" .. name) or 0
        ids[name] = m
    end
    return m
end
local function soft(u: number): number
    u = math.clamp(u, 0, 1)
    return u * u * (3 - 2 * u)
end
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "crip_monta" then
        if n(3) ~= made then grown = V.clock end
        making, made = n(2) == 1, n(3)
    elseif w[1] == "crip_cade" then fell, making, made = n(2), false, 0
    elseif w[1] == "crip_scoppia" then burst = n(2) end
end)
function D.makes(): boolean return making end
function D.falls(): boolean return V.t >= fell and burst < fell end
-- The bomb with its middle there; tipped over by that much, its fuse behind it.
local function bomb(x: number, y: number, z: number, r: number, yaw: number, pitch: number, lit: boolean)
    local k = r / R
    local up, back = math.cos(pitch), math.sin(pitch)
    core.render.model(model("bomba_held"), x + LOW * k * back, y + LOW * k * up, z, if pitch ~= 0 then math.pi / 2 else yaw, k, pitch)
    if lit then
        local fxx, fyy = x + r * 1.75 * back, y + r * 1.75 * up
        fx("sparks", fxx, fyy, z, 0.6 + r * 1.1, 255, 214, 110, 255, V.clock * 4 % 1)
        fx("glow", fxx, fyy, z, 0.6 + r * (0.9 + 0.2 * math.sin(V.clock * 31)), 255, 180, 70, 230, 0.1)
    end
end
-- A door lying flat (or standing across x), open by that much.
local function door(x: number, y: number, z: number, r: number, c: { number }, flat: boolean, open: number)
    if open <= 0 then return end
    r *= open
    local n = 9
    for k = -n, n do
        local q = k / (n + 0.5)
        local w = math.sqrt(1 - q * q) * r * 2
        if flat then box(x, y, z + q * r, w, 0.05, r / n * 1.1, 8, 10, 26, 255) else box(x, y + q * r, z, 0.05, r / n * 1.1, w, 8, 10, 26, 255) end
    end
    for k = 0, 35 do
        local a = k / 36 * 2 * math.pi
        local p, q = math.cos(a) * r, math.sin(a) * r
        local s = 0.34 + 0.10 * math.sin(a * 5 + V.clock * 9)
        if flat then box(x + p, y, z + q, s, 0.22, s, c[1], c[2], c[3], 255) else box(x, y + q, z + p, 0.22, s, s, c[1], c[2], c[3], 255) end
    end
    fx("glow", x, y, z, r * 2.2, c[1], c[2], c[3], 80 * open // 1, 0.4)
end
local function looks(px: number, py: number, pz: number, tx: number, ty: number, tz: number, fov: number)
    local dx, dy, dz = tx - px, ty - py, tz - pz
    core.render.camera(LENS, px, py, pz, math.atan2(dx, -dz), math.atan2(dy, math.sqrt(dx * dx + dz * dz)), fov)
    close = true
end
local BX, BZ = X + P.BOMB[1], P.BOMB[2]
local SX, SZ = X + P.SHAFT[1], P.SHAFT[2]
local CX, CY, CZ = X + P.HEART[1], G + P.HEART[2], P.HEART[3]
local GREAT = P.BIG[4]

local function building()
    if not making then return end
    local was, now = P.BIG[math.max(1, made)], P.BIG[math.min(4, made + 1)]
    local u = math.clamp((V.clock - grown) / 0.5, 0, 1)
    local r = if made == 0 then now else was + (now - was) * (1 + 0.35 * math.sin(u * math.pi) * (1 - u)) * soft(u * 1.6)
    -- Struck, it shivers.
    local beat = (V.clock / 0.8) % 1
    r *= 1 + 0.02 * math.sin(beat * 40) * (1 - beat)
    bomb(BX, G + 1 + r, BZ, r, 0.5, 0, false)
    fx("ring", BX, G + 1.1, BZ, r + 1.0 + 0.15 * math.sin(V.clock * 4), 255, 170, 70, 180, 0.3)
    if u < 1 then
        fx("sparks", BX, G + 1 + r, BZ, r * 2.4, 255, 190, 90, 255, u)
        fx("smoke", BX, G + 1.4, BZ, r * 2, 90, 80, 96, 170 * (1 - u) // 1, u)
    end
end
local function shaft(t: number)
    -- The door under it; and the two of the shaft.
    local first = soft((t - P.DOOR) / 0.35) * soft((P.FALL + 0.7 - t) / 0.3)
    door(BX, G + 1.08, BZ, GREAT * 1.35, BLUE, true, first)
    local two = soft((t - P.DOOR) / 0.35) * soft((P.FALL + P.FALLS + 0.5 - t) / 0.3)
    door(SX, G + P.TOP, SZ, GREAT * 1.4, GOLD, true, two)
    door(SX, G + P.LOW, SZ, GREAT * 1.4, BLUE, true, two)
    if t < P.FALL then
        local d = math.max(0, t - P.DOOR - 0.2)
        local y = G + 1 + GREAT - d * d * 14
        if y > G - GREAT then bomb(BX, y, BZ, GREAT, 0.5, 0, false) end
        return
    end
    local s = t - P.FALL
    if s < P.FALLS then
        local far = P.SLOW / 2 * s * s
        local fast = P.SLOW * s
        local lit = t > P.LIT
        local y = G + P.TOP - far % HIGH
        bomb(SX, y, SZ, GREAT, 0.5 + s * 2, 0, lit)
        -- What it leaves behind it, the longer the faster it is.
        local long = math.min(HIGH, fast * 0.09)
        for j = 1, 12 do
            local yy = y + long * j / 12
            if yy > G + P.TOP then yy -= HIGH end
            local a = (1 - j / 13) * math.min(1, fast / 40)
            fx("glow", SX, yy, SZ, GREAT * (1.7 - j * 0.07), if lit then 255 else 120, if lit then 150 else 190, if lit then 60 else 255, 120 * a // 1, 0.4)
        end
        if fast > 45 then
            -- The air goes down with it.
            for j = 0, 9 do
                local a = j * 0.628 + V.clock * 3
                local yy = G + P.LOW + (j * 0.37 - V.clock * 3.1) % 1 * HIGH
                box(SX + math.cos(a) * 2.9, yy, SZ + math.sin(a) * 2.9, 0.08, 2.4, 0.08, 255, 214, 160, 150)
            end
        end
        local beat = far % HIGH / math.max(fast, 1)
        if beat < 0.12 then fx("ring", SX, G + P.TOP - 0.1, SZ, 3.4 + beat * 14, 255, 190, 100, 220, beat / 0.12) end
        return
    end
end
local function core_of_it(t: number)
    local x, y, z = X + P.SIDE[1], G + P.SIDE[2], P.SIDE[3]
    local open = soft((t - P.FALL - P.FALLS + 0.5) / 0.3) * soft((HIT + 0.7 - t) / 0.3)
    door(x, y, z, GREAT * 1.4, GOLD, false, open)
    local u = (t - P.FALL - P.FALLS) / 0.4
    if u >= 0 and u < 1 then
        local px, pz = x + (CX - x) * u, z + (CZ - z) * u
        bomb(px, y, pz, GREAT, 0, math.pi / 2, true)
        for j = 1, 8 do fx("glow", px + j * 0.7, y, pz, GREAT * 1.9 - j * 0.2, 255, 170, 70, 150 - j * 15, 0.4) end
    end
    if u < 1 then return end
    -- Swallowed: it burns in there, and wants out.
    local s = t - HIT
    local swell = 6.6 + math.sin(s * (8 + s * 6)) * 0.35 * s
    fx("glow", CX, CY, CZ, swell * 1.5 + s * 1.2, 255, 120 - s * 14, 30, 90 + 34 * s // 1, 0.2)
    for j = 0, 13 do
        -- Light through the cracks of it.
        if j > s * 5 then break end
        local a, b = j * 2.4, math.sin(j * 1.7) * 0.9
        local dx, dy, dz = math.cos(a) * math.cos(b), math.sin(b), math.abs(math.sin(a)) * math.cos(b)
        local far = 6.4 + (0.6 + 0.4 * math.sin(V.clock * 20 + j)) * (1.5 + s * 1.6)
        fx("streak", CX + dx * 5.6, CY + dy * 5.6, CZ + dz * 5.6, 0.7, 255, 220, 130, 255, 0.4, CX + dx * far, CY + dy * far, CZ + dz * far)
    end
    for _, at in P.BOOMS do
        local v = (t - at) / 0.5
        if v > 0 and v < 1 then
            fx("ring", CX, CY, CZ, 13, 255, 200, 110, 255 * (1 - v) // 1, v)
            fx("sparks", CX, CY, CZ, 12, 255, 190, 90, 255, v)
        end
    end
end
local function boom(t: number)
    -- White, and then a mushroom.
    fx("glow", CX, CY, CZ, 60 * (1 - soft(t / 0.9)), 255, 244, 214, 255 * (1 - soft(t / 0.9)) // 1, 0)
    local v = math.min(1, t / 1.6)
    fx("ring", CX, CY, CZ, 58, 255, 210, 130, 255 * (1 - v) // 1, v)
    fx("ring", CX, CY - 8, CZ + 6, 44, 255, 150, 70, 255 * (1 - v) // 1, math.min(1, t / 1.2))
    fx("sparks", CX, CY, CZ, 40, 255, 190, 90, 255, v)
    local fade = 1 - soft((t - 2.6) / 2.4)
    if fade <= 0 then return end
    local up = 1 - math.exp(-t * 1.3)
    for j = 0, 27 do
        local a, ring = j * 2.4, j % 4
        local hot = math.clamp(1.3 - t * 0.7 - ring * 0.12, 0, 1)
        local far = (2.5 + ring * 2.6) * (0.4 + up)
        local roll = math.sin(t * 1.6 + j) * 0.8
        fx("smoke", CX + math.cos(a) * far, CY + 2 + up * 11 - ring * 1.1 + roll, CZ + 13 + math.sin(a) * far * 0.7, 6.5 + up * 4, 74 + 181 * hot // 1, 62 + 90 * hot // 1, 62 - 10 * hot // 1, 255 * fade // 1, 0.08 + t * 0.07)
    end
    for j = 0, 9 do
        fx("smoke", CX + math.sin(j * 3 + t) * 1.4, CY - 9 + j * 2.1 * (0.4 + up), CZ + 13, 5.4, 92, 74, 66, 255 * fade // 1, 0.08 + t * 0.07)
    end
    for j = 0, 17 do
        -- Pieces of it, everywhere.
        local a, b = j * 2.4, 6 + j % 5 * 4
        local s = 1.5 - j % 3 * 0.35
        box(CX + math.cos(a) * b * t, CY + (7 + j % 4 * 3) * t - 9 * t * t, CZ + 4 + math.abs(math.sin(a)) * b * t, s, s, s, 255, 190, 80, 255)
    end
end
function D.draw()
    close = false
    building()
    local t = V.t - fell
    if t >= 0 and burst < fell and t < P.BOOMS[#P.BOOMS] + 1 then
        shaft(t)
        core_of_it(t)
        local mx, my, mz = X + 13.66, G + P.HIGH, 13.2
        if t > 1.9 and t < P.FALL + P.FALLS - 0.1 then
            -- The match they both have hold of.
            if t > 2.4 and t < P.LIT then
                local g = math.sin((V.clock * 2 * math.pi) / 1.2) * 0.06
                for j = -3, 3 do
                    local red = j == 3
                    box(mx + g + j * 0.07, my + 1.02 + j * 0.035, mz, if red then 0.10 else 0.075, if red then 0.09 else 0.05, if red then 0.09 else 0.05, if red then 220 else 226, if red then 56 else 190, if red then 40 else 130, 255)
                end
            end
            local w = soft((t - P.LIT) / 0.4)
            looks(mx - 0.9 * w, my + 1.35 + 0.1 * w, mz - 2.5 - 0.5 * w, mx, my + 0.86, mz, 52)
        elseif t >= P.FALL + P.FALLS - 0.1 then
            local s = t - HIT
            local shake = 0.0
            for _, at in P.BOOMS do if t > at and t < at + 0.4 then shake = 0.4 * (1 - (t - at) / 0.4) end end
            looks(CX + 3 + math.sin(V.clock * 60) * shake, CY + 3 + math.sin(V.clock * 71) * shake, CZ + 14 - math.clamp(s, 0, 3) * 0.5, CX + 2.5 * (1 - soft(s)), CY, CZ, 70)
        end
    end
    local b = V.t - burst
    if burst >= fell and b >= 0 and b < 5.2 then
        boom(b)
        -- And the two of them.
        if b > 0.1 then
            local mx, my, mz = X + 13.66, G + P.HIGH, 13.2
            looks(mx - 2.0, my + 1.5, mz - 3.6, mx, my + 0.6, mz + 0.4, 50)
            if b < 1.4 then fx("smoke", mx, my + 0.8, mz + 0.4, 3 * (0.6 + b), 60, 52, 52, 190 * (1 - b / 1.4) // 1, b / 1.4) end
        end
    end
end
function D.hud()
    if not close then return end
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    local w, h = 0.60, 0.38
    local x = 1 - (w / 2 + 0.03) * wide
    core.hud.rect(x, 0.50, w + 0.022, h + 0.022, 24, 16, 14, 255)
    core.hud.rect(x, 0.50, w + 0.010, h + 0.010, 255, 160, 70, 255)
    core.hud.camera(LENS, x, 0.50, w, h)
end
return D
