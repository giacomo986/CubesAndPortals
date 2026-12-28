--!strict
-- The dead Lisandra calls up in the graveyard's battle, on a player's machine (cimi.luau says when; cimi_pianta.luau which of
-- them, from where, and by when): out of the ground, down the yard, off its edge, onto the core; and, let go, up. They are
-- the graveyard's own bodies on a skeleton that has these clips (tools/make_risorti_clips.py).
local L = require("./layout")
local M = require("./mondi")
local P = require("./cimi_pianta")
local V = require("./mostra")
local D = {}
local X, G = M.LIST[P.I].x, L.G
local fx = core.render.fx
local SMALL, BIG = 1.15, 1.9                -- how big they are in the yard, and beside the core
local WALL, REACH = 0.42, 0.80              -- the core's face ahead of whoever hangs on it, and how far up he is at it
local REST = 4.4                            -- seconds they are seen going
local LONG = { ris_graffia = 0.7, ris_morde = 1.1, ris_strappa = 1.2, ris_scava = 0.4, ris_pesta = 0.9 } :: { [string]: number }
local HIT = { ris_graffia = 0.12, ris_morde = 0.44, ris_strappa = 0.58, ris_scava = 0.5, ris_pesta = 0.60 } :: { [string]: number }
local LENS = 42
local rose, let = -99.0, -99.0              -- when they got up, and when they were let go
local voice, praying, heard = 0.0, 0.0, -9.0   -- how much of the call is done (0..1), how long she has been at it, and when that was
local gifts: { { x: number, y: number, z: number, t: number } } = {}
local puffs: { { x: number, z: number, t: number } } = {}
D.close = false                             -- whether there is a picture of the core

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
local function dead(who: string, x: number, y: number, z: number, yaw: number, pitch: number, scale: number, alpha: number, clip: string, at: number, clip2: string?, at2: number?, mix: number?)
    core.render.model(model(who), x, y, z, yaw, scale, pitch, 0, 0, alpha, nil, clip, at, clip2, at2 or 0, mix or 0, model("risorti"))
end
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    if string.sub(w[1], 1, 5) ~= "cimi_" then return end
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "cimi_voce" then voice, praying, heard = math.clamp(n(2), 0, 1), n(3), V.clock
    elseif w[1] == "cimi_voce_piu" then table.insert(gifts, { x = n(2), y = n(3), z = n(4), t = V.clock })
    elseif w[1] == "cimi_risorti" then rose, let = n(2), -99
    elseif w[1] == "cimi_riposo" then let = n(2) end
end)
function D.calls(): boolean return V.clock - heard < 0.3 end
function D.voice(): number return voice end
-- Up and about, and not let go yet.
function D.up(): boolean return V.t >= rose and V.t < rose + P.BLOWS[#P.BLOWS] + 0.5 and let < rose end
-- The ones of stone are not where they stand while they are at it.
function D.away(): boolean return V.t >= rose + 0.6 and (let < rose and V.t < rose + 14 or let >= rose and V.t < let + REST) end

-- Out from the core's middle at one's place, and up along its face.
local function normal(q: P.Dead): (number, number, number, number, number, number)
    local cu, su = math.cos(q.up), math.sin(q.up)
    local dx, dz = math.sin(q.round), math.cos(q.round)
    return dx * cu, su, dz * cu, -dx * su, cu, -dz * su
end
-- Where one stands to be at it, and how one is turned.
local function post(q: P.Dead): (number, number, number, number, number)
    local nx, ny, nz, ux, uy, uz = normal(q)
    local cx, cy, cz = X + 0.5, G + P.CORE, P.HEART
    if q.up >= 1 then return cx + nx * P.FACE, cy + ny * P.FACE - 0.1, cz + nz * P.FACE, math.atan2(nx, nz) + q.round, 0 end
    local out, high = P.FACE + WALL * BIG, REACH * BIG
    return cx + nx * out - ux * high, cy + ny * out - uy * high, cz + nz * out - uz * high, math.atan2(nx, nz), -q.up
end
local function gold(x: number, y: number, z: number, s: number)
    core.render.box(x, y, z, s, s, s, 255, 196, 84, 255)
    core.render.box(x, y, z, s * 1.12, s * 0.5, s * 0.5, 255, 232, 150, 255)
end
-- Earth thrown up where one comes out.
local function earth(x: number, y: number, z: number, u: number, k: number)
    for j = 0, 6 do
        local a = j * 2.4 + k
        local d = 0.35 + u * (0.7 + j % 3 * 0.35)
        local s = 0.24 * (1 - u * 0.6)
        core.render.box(x + math.cos(a) * d, y + math.max(0.05, math.sin(u * math.pi) * (0.7 + j % 3 * 0.4)), z + math.sin(a) * d, s, s, s, 74, 58, 44, 255)
    end
end

-- One of them, at t since they were called.
local function acts(q: P.Dead, k: number, t: number)
    local t1 = t - q.born
    if t1 < 0 then return end
    local ghost = if q.who == "spettro" then 0.75 else 1
    local flies = q.who == "gargoyle"
    local x0, y0, z0 = X + q.x, G + 1 + q.y - (if q.from == "pietra" then 1 else 0), q.z
    local edge = P.EDGE + 0.8
    if t1 < P.OUT then
        if q.from == "terra" then
            local yaw = math.atan2(-(X + q.lane - x0), 3) * 0.6
            dead(q.who, x0, G + 1, z0, yaw, 0, SMALL, ghost, "ris_esce", t1)
            if t1 < 1.1 then
                fx("glow", x0, G + 1.3, z0, 1.6 * (1 - t1 / 1.1) + 0.4, 130, 220, 255, 190, 0.3)
                earth(x0, G + 1, z0, t1 / 1.1, k)
            end
        else
            -- Stone: it shakes on its stand, dust comes off it, and it is not stone any more.
            local shake = math.sin(V.clock * 60 + k) * 0.05 * (t1 / P.OUT)
            dead(q.who, x0 + shake, y0, z0, math.atan2(-(X + q.lane - x0), z0 - edge), 0, if flies then 1.5 else 1.7, 1, "ris_salto", 0.02)
            fx("smoke", x0, y0 + 0.8, z0, 1.6 * t1 / P.OUT + 0.4, 190, 186, 180, 150, t1 / P.OUT)
        end
        return
    end
    local start = if flies then 1.5 elseif q.from == "pietra" then 1.7 else SMALL
    local t2 = t1 - P.OUT
    if t2 < q.run then
        -- To its lane, and down it.
        local lx = X + q.lane
        local side = math.abs(lx - x0)
        local d = t2 / q.run * (side + z0 - edge)
        local x, z, yaw = lx, z0, 0.0
        if d < side then
            local u = d / side
            x, z, yaw = x0 + (lx - x0) * u, z0, math.atan2(-(lx - x0), 0.6)
        else x, z, yaw = lx, z0 - (d - side), 0 end
        local down = math.max(0, y0 - G - 1) * (1 - soft(t2 / 0.35))
        dead(q.who, x, G + 1 + down, z, yaw :: number, 0, start, ghost, "ris_corre", (t2 + k * 0.13) % 0.5, "ris_esce", 1.79, math.clamp(1 - t2 / 0.2, 0, 1))
        fx("glow", x, G + 1.7, z, 1.7, 110, 200, 255, 46, 0.3)
        if math.random() < 0.05 and #puffs < 40 then table.insert(puffs, { x = x, z = z, t = V.clock }) end
        return
    end
    local px, py, pz, yaw, pitch = post(q)
    local nx, ny, nz = normal(q)
    local t3 = t2 - q.run
    local leap = q.lands - q.born - P.OUT - q.run
    if t3 < leap then
        local u = t3 / leap
        local sx, sy, sz = if flies then x0 else X + q.lane, if flies then y0 else G + 1, if flies then z0 else edge
        local x, y, z = sx + (px - sx) * u, sy + (py - sy) * u + math.sin(u * math.pi) * (if flies then 9 else 4.5), sz + (pz - sz) * u
        local face = math.atan2(-(px - sx), -(pz - sz))
        dead(q.who, x, y, z, face + (yaw - face) * soft((u - 0.7) / 0.3), pitch * soft((u - 0.7) / 0.3), start + (BIG - start) * soft(u), ghost, "ris_salto", if flies and u > 0.2 and u < 0.8 then 0.5 + math.sin(V.clock * 9) * 0.12 else u * 0.99)
        fx("glow", x, y + 1, z, 2.4, 120, 210, 255, 130, 0.3)
        for j = 1, 3 do
            local v = math.max(0, u - j * 0.04)
            fx("glow", sx + (px - sx) * v, sy + (py - sy) * v + math.sin(v * math.pi) * (if flies then 9 else 4.5) + 1, sz + (pz - sz) * v, 1.8 - j * 0.35, 120, 210, 255, 100 - j * 25, 0.3)
        end
        return
    end
    -- On it.
    local t4 = t3 - leap
    local long = LONG[q.job]
    local last = P.BLOWS[#P.BLOWS] - 1.0
    if t4 < 0.35 then
        fx("sparks", px + nx * 0.3, py + 1.2, pz + nz * 0.3, 2.6, 180, 230, 255, 255, t4 / 0.35)
    end
    if t > last and q.up < 1 then
        -- All together.
        local at = t - last
        dead(q.who, px, py, pz, yaw, pitch, BIG, ghost, "ris_tutti", math.min(at, 0.99), q.job, t4 % long, math.clamp(1 - at / 0.2, 0, 1))
        return
    end
    dead(q.who, px, py, pz, yaw, pitch, BIG, ghost, q.job, t4 % long, "ris_salto", 0.99, math.clamp(1 - t4 / 0.18, 0, 1))
    local beat = t4 / long % 1
    local _, _, _, ux, uy, uz = normal(q)
    local hx, hy, hz = px + (ux * 0.95 - nx * WALL) * BIG, py + (uy * 0.95 - ny * WALL) * BIG, pz + (uz * 0.95 - nz * WALL) * BIG
    if q.up >= 1 then hx, hy, hz = px, py + 0.3, pz end
    if q.job == "ris_strappa" then
        if beat > 0.52 and beat < 0.72 then
            local g = soft((beat - 0.52) / 0.18)
            local h, a = 0.9 + 0.62 * g, 0.42 - 0.44 * g
            gold(px + (ux * h - nx * a) * BIG, py + (uy * h - ny * a) * BIG, pz + (uz * h - nz * a) * BIG, 1.0)
        elseif beat >= 0.72 then
            local f = (beat - 0.72) * long
            gold(px + ux * 1.52 * BIG + nx * f * 16, py + uy * 1.52 * BIG + f * 9 - f * f * 26, pz + uz * 1.52 * BIG + nz * f * 16, 1.0)
        end
        if t4 > long * 0.55 then core.render.box(hx - nx * 0.1, hy, hz - nz * 0.1, 1.15, 1.15, 1.15, 74, 34, 92, 255) end
    elseif q.job == "ris_scava" then
        for j = 0, 2 do
            local f = (V.clock * 2.2 + j / 3 + k * 0.1) % 1
            local s = 0.5 * (1 - f * 0.5)
            core.render.box(hx + nx * f * 3 + (j - 1) * f, hy + f * 5 - f * f * 7, hz + nz * f * 3, s, s, s, 255, 196, 84, 255)
        end
    elseif q.job == "ris_graffia" and t4 > 0.6 then
        for j = -1, 1 do core.render.box(hx + nx * 0.05 + nz * j * 0.35, hy - 0.2, hz + nz * 0.05 - nx * j * 0.35, 0.16, 1.3, 0.16, 74, 34, 92, 255) end
    end
    local after = (beat - HIT[q.job]) % 1 * long
    if after < 0.25 then fx("sparks", hx + nx * 0.4, hy, hz + nz * 0.4, 2.2, 255, 210, 120, 255, after / 0.25) end
end
-- Let go: off it, each looks at its hands, and up they go.
local function goes(q: P.Dead, k: number, t: number)
    local px, py, pz, yaw = post(q)
    local nx, ny, nz = normal(q)
    local s = t - k % 6 * 0.08
    if s < 0 then
        dead(q.who, px, py, pz, yaw, 0, BIG, 1, "ris_tutti", 0.99)
        return
    end
    local off = 1 - (1 - math.min(1, s / 0.9)) ^ 3
    local rises = math.max(0, s - 1.0)
    local x, y, z = px + nx * off * 7, py + ny * off * 3 + rises * rises * 2.2, pz + nz * off * 7
    local fade = 1 - soft((s - 2.4) / 1.6)
    if fade <= 0.01 then return end
    dead(q.who, x, y, z, yaw + math.pi * soft((s - 0.3) / 0.8), 0, BIG, 0.85 * fade, "ris_anima", math.min(s * 0.85, 2.95))
    fx("glow", x, y + 1.4, z, 3.2, 150, 224, 255, 120 * fade // 1, 0.3)
    fx("glow", x, y + 1.6, z, 0.7, 230, 248, 255, 230 * fade // 1, 0.2)
end

-- While she calls: candles round her that come alight, her scythe, what comes to her from every grave, and hands.
local function prayer()
    if not D.calls() then return end
    local cx, cz = X + P.CALL[1], P.CALL[2]
    if praying > 0.55 then
        core.render.model(model("falce_held"), cx, G + 1.82, cz - 0.33, 0, 1, math.pi / 2)
        fx("glow", cx, G + 3.0, cz - 0.33, 0.6 + 0.2 * math.sin(V.clock * 6), 150, 224, 255, 170, 0.2)
    end
    if praying <= 0 then return end
    for j = 0, 11 do
        local a = j / 12 * 2 * math.pi
        local x, z = cx + math.sin(a) * 2.6, cz + math.cos(a) * 2.6
        core.render.model(model("cero"), x, G + 1, z, 0, 1.5)
        if voice * 12 > j then
            fx("glow", x, G + 1.95, z, 0.75 + 0.1 * math.sin(V.clock * 12 + j), 140, 220, 255, 255, 0.2)
        end
    end
    fx("ring", cx, G + 1.1, cz, 2.6 + 5 * (V.clock * 0.5 % 1), 140, 220, 255, 200 * (1 - V.clock * 0.5 % 1) // 1, 0.3)
    fx("glow", cx, G + 1.3, cz + 0.4, 3 + voice * 3, 120, 205, 255, 26 + 34 * voice // 1, 0.3)
    for k, q in P.DEAD do
        if q.from ~= "terra" then continue end
        local x, z = X + q.x, q.z
        -- A light in the ground, that goes to her; and past the half of it, hands.
        fx("glow", x, G + 1.15, z, 0.6 + voice * 1.4, 120, 210, 255, 90 + 130 * voice // 1, 0.3)
        local u = (V.clock * 0.45 + k * 0.37) % 1
        if k / #P.DEAD < 0.3 + voice then
            local w = soft(u)
            fx("glow", x + (cx - x) * w, G + 1.2 + math.sin(w * math.pi) * 2.6 + w * 0.8, z + (cz - z) * w, 0.32, 190, 236, 255, 200 * math.sin(u * math.pi) * (1 - w * 0.6) // 1, 0.2)
        end
        if voice > 0.35 + (k * 0.618 % 1) * 0.6 then
            dead(q.who, x, G + 1, z, k * 1.3, 0, SMALL, 1, "ris_esce", (0.20 + 0.055 * math.sin(V.clock * 5 + k * 2)) * 1.8)
        end
    end
    for k = #gifts, 1, -1 do
        local g = gifts[k]
        local u = (V.clock - g.t) / 0.7
        if u > 1 then table.remove(gifts, k) continue end
        local w = soft(u)
        for j = 0, 4 do
            local v = math.max(0, w - j * 0.05)
            fx("glow", g.x + (cx - g.x) * v, g.y + (G + 2.4 - g.y) * v + math.sin(v * math.pi) * 2, g.z + (cz - g.z) * v, 1.3 - j * 0.2, 170, 234, 255, 255 - j * 45, 0.2)
        end
    end
end
local function looks(px: number, py: number, pz: number, tx: number, ty: number, tz: number, fov: number)
    local dx, dy, dz = tx - px, ty - py, tz - pz
    core.render.camera(LENS, px, py, pz, math.atan2(dx, -dz), math.atan2(dy, math.sqrt(dx * dx + dz * dz)), fov)
    D.close = true
end
function D.count(): number
    local n = 0
    for _, q in P.DEAD do if V.t - rose > q.lands then n += 1 end end
    return n
end
function D.draw()
    D.close = false
    prayer()
    for k = #puffs, 1, -1 do
        local s = puffs[k]
        local u = (V.clock - s.t) / 0.7
        if u > 1 then table.remove(puffs, k) else fx("smoke", s.x, G + 1.3, s.z, 1.2 + u, 120, 112, 104, 110 * (1 - u) // 1, u) end
    end
    local t = V.t - rose
    local cx, cy, cz = X + 0.5, G + P.CORE, P.HEART
    local ends = P.BLOWS[#P.BLOWS]
    if let < rose and t >= 0 and t < ends + 0.5 then
        for k, q in P.DEAD do acts(q, k, math.min(t, ends - 0.01)) end
        for n, at in P.BLOWS do
            local v = (t - at) / 0.45
            if v > 0 and v < 1 then
                fx("ring", cx, cy, cz, 10 + n * 2, 255, 214, 140, 255 * (1 - v) // 1, v)
                fx("ring", cx, cy, cz, 7 + n * 2, 150, 224, 255, 255 * (1 - v) // 1, v)
                fx("glow", cx, cy, cz, 9 * (1 - v), 255, 240, 200, 200 * (1 - v) // 1, v)
            end
        end
        -- The picture: from ahead as they come, and round it as they work.
        if t > 3.3 then
            -- (From the side until the last of them is over: the way they come is full of them.)
            local w = soft((t - 5.8) / 2.4)
            local a, far = 1.2 - 1.0 * w, 14.2
            local shake = 0.0
            for _, at in P.BLOWS do if t > at and t < at + 0.35 then shake = 0.25 * (1 - (t - at) / 0.35) end end
            looks(cx + math.sin(a) * far, cy + 3.4 - 1.4 * w + math.sin(V.clock * 70) * shake, cz + math.cos(a) * far, cx, cy + 0.6, cz, 66)
        end
    end
    local gone = V.t - let
    if let >= rose and gone >= 0 and gone < REST then
        for k, q in P.DEAD do goes(q, k, gone) end
        if gone < 0.6 then
            local v = gone / 0.6
            fx("sparks", cx, cy, cz, 15, 180, 232, 255, 255, v)
            fx("ring", cx, cy, cz, 20, 180, 232, 255, 255 * (1 - v) // 1, v)
        end
        if gone < REST - 0.6 then looks(cx - 3, cy + 2 + gone * 1.6, cz + 31, cx, cy + 2 + gone * gone * 0.8, cz, 52) end
    end
end
function D.hud()
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    if D.calls() then
        -- How much of it is done.
        local w = 0.34
        core.hud.rect(0.5, 0.138, w + 0.008, 0.018, 16, 20, 30, 220)
        core.hud.rect(0.5 - w / 2 * (1 - voice) * wide, 0.138, w * voice, 0.010, 150, 224, 255, 255)
    end
    if D.close then
        local w, h = 0.60, 0.38
        local x = 1 - (w / 2 + 0.03) * wide
        core.hud.rect(x, 0.50, w + 0.022, h + 0.022, 14, 18, 28, 255)
        core.hud.rect(x, 0.50, w + 0.010, h + 0.010, 130, 190, 226, 255)
        core.hud.camera(LENS, x, 0.50, w, h)
        if D.up() then core.hud.text(x, 0.50 + h / 2 + 0.034, `Risorti × {D.count()}`, 0.03, 1, 196, 234, 255, 255) end
    end
end
return D
