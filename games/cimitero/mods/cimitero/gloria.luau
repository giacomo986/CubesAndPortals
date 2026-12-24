--!strict
-- On a player's machine: the Celebrante's cathedral (duomo.luau, celebrante.luau).
-- The sky torn over it and what it drags along; the great censers over the
-- bridge; what is to be struck, with its thread of light to whom it serves;
-- and his great blows -- the bell, the censer as big as a house, the sun.
local L = require("./layout")
local squarcio = require("./squarcio")
local D = L.DUOMO
local AX = L.AX
local TAU = 2 * math.pi
local AT, last = 0.0, 0.0

type Point = { kind: string, x: number, y: number, z: number, share: number, to: number, shut: boolean, heard: number, born: number, hurt: number }
local points: { [string]: Point } = {}
type Burst = { kind: string, x: number, y: number, z: number, t: number }
local bursts: { Burst } = {}
type Pass = { x: number, y: number, z0: number, z1: number, wait: number, t: number }
local passes: { Pass } = {}
local swing, period, swing_heard = 0.0, 3.6, -99.0
local bell = { state = "", x = 0.0, y = 0.0, z = 0.0, t = 0.0, wait = 1.5, shake = 0.0, dx = 0.0, dz = 1.0, hx = 0.0, hy = 0.0, hz = 0.0 }
local sun = { id = 0, t = 0.0, long = 9.5, out = 9.0, how = 0, x = 0.0, y = 0.0, z = 0.0 }
local safe = { x = 0.0, y = 0.0, z = 0.0, t = 99.0, long = 3.4 }
local lifts, lift_t = 0.0, 9.0
local open = false                           -- the tear by the old altar
local rosy = 0.0                             -- since the window went; 0: it is whole

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    if w[1] ~= "gloria" then return end
    local function n(i: number): number return tonumber(w[i]) or 0 end
    local what = w[2]
    if what == "punto" then
        local p = points[w[3]]
        if p == nil then
            p = { kind = w[4], x = 0, y = 0, z = 0, share = 1, to = 0, shut = false, heard = AT, born = AT, hurt = 9 }
            points[w[3]] = p
        end
        if n(8) < p.share then p.hurt = 0 end
        p.x, p.y, p.z, p.share, p.to, p.shut, p.heard = n(5), n(6), n(7), n(8), n(9), n(10) == 1, AT
    elseif what == "via" then points[w[3]] = nil
    elseif what == "rotto" then
        local p = points[w[3]]
        if p then table.insert(bursts, { kind = p.kind, x = p.x, y = p.y, z = p.z, t = 0 }) end
        points[w[3]] = nil
    elseif what == "turiboli" then
        local t = n(3)
        -- Its own clock is let run, and put right little by little.
        local off = (t - swing + n(4) / 2) % n(4) - n(4) / 2
        swing = if AT - swing_heard > 3 or math.abs(off) > 0.5 then t else swing + off * 0.3
        period, swing_heard = n(4), AT
    elseif what == "campana" then
        if w[3] == "trema" then bell.shake = 1
        elseif w[3] == "via" then bell.state, bell.t = "via", 0
        else
            bell.state, bell.t = w[3], 0
            if w[3] == "su" then bell.hx, bell.hy, bell.hz = n(4), n(5), n(6) end
            bell.x, bell.y, bell.z, bell.wait = n(4), n(5), n(6), math.max(n(7), 0.5)
        end
    elseif what == "gigante" then table.insert(passes, { x = n(3), y = n(4), z0 = n(5), z1 = n(6), wait = n(7), t = 0 })
    elseif what == "sole" then
        if n(4) > 0 then sun.id, sun.t, sun.long, sun.how = n(3), 0, n(4), 0 else sun.out, sun.how, sun.id = 0, if n(4) < 0 then -1 else 1, 0 end
    elseif what == "salvo" then safe.x, safe.y, safe.z, safe.t, safe.long = n(3), n(4), n(5), 0, n(6)
    elseif what == "solleva" then lifts, lift_t = n(3), 0
    elseif what == "strappo" then open = n(3) == 1
    elseif what == "rosa" then rosy = if n(3) == 1 then math.max(rosy, 0.01) else 0
    elseif what == "fine" then
        bell.state, sun.id, passes = "", 0, {}
        for key in points do if string.sub(key, 1, 4) == "cel_" then points[key] = nil end end
    end
end)
core.event.on("core:tick", function(ev)
    AT += ev.dt
    for key, p in points do if AT - p.heard > 5 then points[key] = nil end end
end)

local fx = core.render.fx
local ids: { [string]: number } = {}
local function model(name: string): number
    if (ids[name] or 0) == 0 then ids[name] = core.model_id("cimitero:" .. name) end
    return ids[name]
end
local function lot(i: number): number
    local v = math.sin(i * 127.1 + 11.7) * 43758.5453
    return v - math.floor(v)
end
local function smooth(a: number, b: number, t: number): number
    local u = math.clamp((t - a) / (b - a), 0, 1)
    return u * u * (3 - 2 * u)
end
-- Links from there to there, each so long.
local function chain(ax: number, ay: number, az: number, bx: number, by: number, bz: number, size: number)
    local dx, dy, dz = bx - ax, by - ay, bz - az
    local long = math.sqrt(dx * dx + dy * dy + dz * dz)
    local n = math.clamp(math.ceil(long / (0.34 * size)), 1, 46)
    local yaw, pitch = math.atan2(-dx, -dz), math.atan2(dy, math.sqrt(dx * dx + dz * dz))
    for i = 1, n do
        local q = (i - 0.5) / n
        core.render.model(model("catena_sposa"), ax + dx * q, ay + dy * q, az + dz * q, yaw, long / n / 0.3, pitch, 0)
    end
end
local function flame(x: number, y: number, z: number, s: number, i: number)
    local b = 1 + 0.14 * math.sin(AT * 17 + i * 2.3) + 0.08 * math.sin(AT * 31 + i)
    fx("glow", x, y + s * 0.9, z, s * 2.2 * b, 255, 130, 50, 110, 0.3)
    fx("glow", x + math.sin(AT * 7 + i) * 0.08 * s, y + s * 1.2, z, s * 0.8 * b, 255, 170, 80, 230, 0.3)
    fx("glow", x, y + s * 0.6, z, s * 0.6, 255, 244, 214, 255, 0.3)
end

-- ------------------------------------------------------------ the sky, and what it drags along
local SKY = { x = AX + 0.5, y = 112.0, z = 1800.0 }
local cracks: { { number } } = {}
for i = 0, 11 do
    local a, r = i / 12 * TAU + lot(i + 50) * 0.4, 34.0
    local x, y, z = SKY.x + math.cos(a) * r, SKY.y + math.sin(a) * r, SKY.z
    for k = 1, 5 do
        a += (lot(i * 7 + k + 60) - 0.5) * 0.9
        r = 16 + 18 * lot(i * 5 + k + 90)
        local nx, ny, nz = x + math.cos(a) * r, y + math.sin(a) * r * 0.8, z - r * 0.9
        if ny < 34 then break end
        table.insert(cracks, { x, y, z, nx, ny, nz, 6 * (1 - k / 8), k })
        x, y, z = nx, ny, nz
    end
end
local function sky(z: number)
    fx("glow", SKY.x, SKY.y, SKY.z + 2, 120, 200, 50, 60, 120, 0)
    fx("breach", SKY.x, SKY.y, SKY.z, 36, 255, 120, 90, 255, 0.62, SKY.x, SKY.y - 30, SKY.z - 110)
    for i, c in cracks do
        fx("bolt", c[1], c[2], c[3], c[7], 255, 160, 130, 235 * (0.65 + 0.35 * math.sin(AT * 1.6 - c[8] * 0.7 + i)) // 1, 0, c[4], c[5], c[6])
    end
    -- Benches, stones, candles: all of it on its way up there.
    for i = 1, 34 do
        local u = (AT * (0.012 + lot(i) * 0.012) + lot(i + 20)) % 1
        local a = lot(i + 40) * TAU + u * 2.5
        local r = 34 + 40 * lot(i + 60) * (1 - u * 0.5)
        local px, py, pz = SKY.x + math.cos(a) * r, 18 + u * 80, 1440 + lot(i + 80) * 190 + u * 60
        if math.abs(pz - z) > 150 then continue end
        local small = math.sin(u * math.pi)
        core.render.model(model(({ "cero", "ancora", "leggio", "cero" })[i % 4 + 1]), px, py, pz, AT * 0.2 + i, (2 + 3 * lot(i)) * small, AT * 0.13 * (if i % 2 == 0 then 1 else -1) + i, AT * 0.1)
    end
end

-- ------------------------------------------------------------ the way
local function way(x: number, z: number)
    for i, c in D.ceri do
        if math.abs(c[2] - z) < 130 then flame(AX + c[1] + 0.5, c[4] + 3, c[2] + 0.5, 1.5, i) end
    end
    if AT - swing_heard < 3 and z > 1450 then
        for i, cz in D.swings do
            local q = swing / (period / 2) + i * 0.5
            local a = math.sin(q * math.pi) * 0.42
            local top, long = 45.0, 22.6
            local cx, cy = AX + 0.5 + math.sin(a) * long, top - math.cos(a) * long
            core.render.model(model("turibolo"), cx, cy - 1.9, cz, 0, 4.2, 0, 0)
            chain(cx, cy + 1.2, cz, AX + 0.5, top, cz, 2.4)
            fx("glow", cx, cy - 1, cz, 2.6, 255, 110, 40, 170, 0.3)
            for j = 1, 5 do
                local b = math.sin((q - j * 0.05) * math.pi) * 0.42
                fx("smoke", AX + 0.5 + math.sin(b) * long, top - math.cos(b) * long - 0.6, cz, 0.7 + j * 0.2, 150, 120, 130, 120 - j * 18, 0.4)
            end
        end
    end
end
local function church(x: number, y: number, z: number)
    -- Candles nobody holds, all the way up; and the light that falls through the window.
    for i = 1, 44 do
        local cx = AX + 0.5 + (lot(i) - 0.5) * 22
        local cz = 1600 + lot(i + 100) * 66
        local cy = D.y + 9 + lot(i + 200) * 16 + math.sin(AT * 0.5 + i) * 0.5
        core.render.model(model("cero"), cx, cy, cz, i, 1.7)
        fx("glow", cx, cy + 1.05, cz, 0.55 + 0.08 * math.sin(AT * 19 + i), 255, 176, 90, 210, 0.3)
        fx("glow", cx, cy + 0.98, cz, 0.2, 255, 244, 214, 255, 0.3)
    end
    local wx, wy, wz = AX + 0.5, D.y + 24, D.z1 + 0.5
    if rosy == 0 then
        for i = 0, 6 do
            local a = i / 7 * TAU + AT * 0.02
            local c = ({ { 255, 90, 90 }, { 150, 110, 255 }, { 255, 200, 110 } })[i % 3 + 1]
            fx("streak", wx + math.cos(a) * 7, wy + math.sin(a) * 7, wz - 2, 1.5, c[1], c[2], c[3], 34, 0.2, wx + math.cos(a) * 10, D.y, wz - 34 - i % 3 * 8)
        end
    else
        -- Gone: what was behind it looks in.
        local k = smooth(0, 1.4, rosy)
        fx("glow", wx, wy, wz + 6, 26 * k, 255, 80, 60, 150 * k // 1, 0)
        fx("breach", wx, wy, wz + 9, 15 * k, 255, 110, 80, 255, 0.62, wx, wy - 10, wz - 40)
        for i = 0, 7 do
            local a = i / 8 * TAU + AT * 0.1
            fx("bolt", wx + math.cos(a) * 9 * k, wy + math.sin(a) * 9 * k, wz + 4, 1.2, 255, 170, 120, (120 + 100 * math.sin(AT * 5 + i * 2)) // 1, 0, wx + math.cos(a + 0.3) * 15 * k, wy + math.sin(a + 0.3) * 13 * k, wz - 6)
        end
        if rosy < 3.4 then
            -- And the window itself, down the whole nave.
            for i = 0, 79 do
                local late = lot(i) * 0.5
                local t = rosy - late
                if t < 0 then continue end
                local a, r = lot(i + 30) * TAU, 10 * math.sqrt(lot(i + 60))
                local sx, sy, sz = wx + math.cos(a) * r * (1 + t * 0.2), wy + math.sin(a) * r + 3 * t - 4.6 * t * t, wz - t * (12 + lot(i + 90) * 16)
                if sy < D.y then continue end
                core.render.model(model("scheggia"), sx, sy, sz, t * 5 + i, 4 + lot(i + 5) * 5, t * 7, i)
                if i % 4 == 0 then fx("glow", sx, sy, sz, 0.8, 255, 150, 130, 150, 0.3) end
            end
        end
    end
    if z > 1590 and y < D.y + 30 then
        for i = 1, 26 do
            local u = (AT * 0.05 * (0.5 + lot(i + 11)) + lot(i + 12)) % 1
            fx("glow", x + (lot(i + 13) - 0.5) * 24, D.y + u * 14, z + (lot(i + 14) - 0.5) * 24, 0.09, 255, 200, 140, 200 * math.sin(u * math.pi) // 1, 0.3)
        end
    end
end

-- ------------------------------------------------------------ what is to be struck
local SIZE: { [string]: number } = { leggio = 1.35, ancora = 1.5, cuore = 1.7, sigillo = 2.0 }
local HIGH: { [string]: number } = { leggio = 1.5, ancora = 1.0, cuore = 0.9, sigillo = 1.4 }
local HUE: { [string]: { number } } = { leggio = { 255, 170, 80 }, ancora = { 200, 150, 255 }, cuore = { 255, 80, 60 }, sigillo = { 255, 90, 80 } }
local function strike(dt: number)
    for _, p in points do
        p.hurt += dt
        local s, up, c = SIZE[p.kind] or 1, HIGH[p.kind] or 1, HUE[p.kind] or HUE.leggio
        local come = smooth(0, 0.5, AT - p.born)
        local jolt = math.max(0, 1 - p.hurt * 5) * 0.14
        local beat = if p.kind == "cuore" then 1 + 0.10 * math.max(0, math.sin(AT * 7)) ^ 3 else 1
        local y = p.y + (if p.kind == "cuore" then 0.35 + math.sin(AT * 1.8 + p.x) * 0.2 else 0)
        local yaw = if p.kind == "cuore" then AT * 0.8 elseif p.kind == "leggio" then (if p.x > AX then math.pi / 2 else -math.pi / 2) else 0
        core.render.model(model(p.kind), p.x + math.sin(AT * 60) * jolt, y - 2.5 * (1 - come), p.z + math.cos(AT * 53) * jolt, yaw, s * beat, 0, math.sin(AT * 50) * jolt)
        local cy = y + up
        if p.shut then
            for m = 0, 1 do
                local o = AT * (if m == 0 then 0.5 else -0.4)
                for j = 0, 11 do
                    local a = o + j / 12 * TAU
                    core.render.model(model("catena_sposa"), p.x + math.cos(a) * 1.25, cy + math.sin(a * 2 + m * 1.6) * 0.5, p.z + math.sin(a) * 1.25, -a, 1.9)
                end
            end
            continue
        end
        -- Here, says the light, however far away one is.
        local k = 0.5 + 0.5 * math.sin(AT * 4)
        fx("glow", p.x, cy, p.z, 1.6 + 0.5 * k, c[1], c[2], c[3], (70 + 60 * k) // 1, 0.4)
        fx("ring", p.x, p.y + 0.08, p.z, 1.9, c[1], c[2], c[3], 220, AT * 0.8 % 1)
        fx("streak", p.x, p.y + 0.2, p.z, 0.35, c[1], c[2], c[3], 60, 0.2, p.x, p.y + 9, p.z)
        -- How much of it is left, round it.
        for j = 0, 15 do
            if j / 16 < p.share then
                local a = j / 16 * TAU - AT * 0.7
                fx("glow", p.x + math.cos(a) * 1.15, cy, p.z + math.sin(a) * 1.15, 0.16, 255, 236, 200, 255, 0.3)
            end
        end
        -- And whom it serves.
        local tx, ty, tz
        if p.to == -1 and bell.state == "su" then tx, ty, tz = bell.hx, bell.hy, bell.hz elseif p.to > 0 then
            tx, ty, tz = core.mob_pos(p.to)
            if ty then ty += 3.6 end
        end
        if tx and ty and tz then
            if p.to == -1 then chain(p.x, cy + 0.6, p.z, tx, ty + 2, tz, 2.2) end
            fx("bolt", p.x, cy, p.z, 0.32, c[1], c[2], c[3], (130 + 70 * k) // 1, 0.1, tx, ty, tz)
            for j = 0, 3 do
                local q = (AT * 0.6 + j / 4) % 1
                fx("glow", p.x + (tx - p.x) * q, cy + (ty - cy) * q, p.z + (tz - p.z) * q, 0.42, 255, 230, 190, 230, 0.3)
            end
        end
    end
end

-- ------------------------------------------------------------ the great blows
local function the_bell(dt: number)
    local b = bell
    if b.state == "" then return end
    b.t += dt
    b.shake = math.max(0, b.shake - dt * 0.6)
    local x, y, z, roll = b.hx, b.hy, b.hz, math.sin(AT * 1.1) * 0.05 + math.sin(AT * 19) * 0.12 * b.shake
    if b.state == "su" then
        y += 14 * (1 - smooth(0, 1.6, b.t))
        chain(x, y + 4.6, z, x, D.y + 41, z, 3)
    elseif b.state == "cade" then
        local k = math.min(1, b.t / b.wait)
        -- Over him first, then down.
        local over = smooth(0, 0.55, k)
        local down = math.max(0, (k - 0.55) / 0.45) ^ 2
        x, z = x + (b.x - x) * over, z + (b.z - z) * over
        y += (b.y - y) * down
        roll = math.sin(AT * 14) * 0.1 * (1 - down)
        fx("streak", x, y + 3, z, 2.2 * down, 255, 210, 150, 150 * down // 1, 0.2, x, y + 16, z)
        if k >= 1 then
            b.state, b.t = "posa", 0
            -- It rolls off him, to the side nobody looks from.
            local px, _, pz = core.player_pos(1)
            local dx, dz = b.x - (px or b.x), b.z - (pz or b.z - 1)
            local l = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
            b.dx, b.dz = dx / l, dz / l
            table.insert(bursts, { kind = "botto", x = b.x, y = b.y, z = b.z, t = 0 })
        end
    elseif b.state == "posa" then
        local k = smooth(0, 0.8, b.t)
        x, y, z = b.x + b.dx * 5.4 * k, b.y + 1.9 * k, b.z + b.dz * 5.4 * k
        roll = 1.25 * k + math.sin(b.t * 9) * 0.1 * math.exp(-b.t)
    elseif b.state == "via" then
        x, z, y, roll = b.x + b.dx * 5.4, b.z + b.dz * 5.4, b.y + 1.9 - b.t * 5, 1.25
        if b.t > 1.8 then b.state = "" end
    end
    core.render.model(model("campana"), x, y, z, 0.4, 8.6, 0, roll)
    fx("glow", x, y + 2.5, z, 5, 255, 190, 110, 60, 0.3)
end
local function censer(dt: number)
    for i = #passes, 1, -1 do
        local g = passes[i]
        g.t += dt
        local t = (g.t - g.wait) / 0.75 + 0.35                    -- 0 to 1 while it goes by, down the whole of the nave
        if t > 1.5 then
            table.remove(passes, i)
            continue
        end
        local from, to = g.z0, g.z1
        local q = if t < 0 then -0.10 * math.min(1, g.t * 2) else smooth(0, 1, t) * 1.1 - 0.05
        local z = from + (to - from) * q
        local mid = (from + to) / 2
        local long = 44.0
        local y = g.y + 0.2 + ((z - mid) / long) ^ 2 * 13
        core.render.model(model("turibolo"), g.x, y, z, AT * 2, 9.5, math.atan2(z - mid, long) * 0.8, 0)
        chain(g.x, y + 7, z, g.x, g.y + 40, mid, 3.4)
        fx("glow", g.x, y + 2.4, z, 7, 255, 110, 40, 200, 0.2)
        fx("glow", g.x, y + 2.2, z, 3, 255, 220, 150, 220, 0.2)
        if t > 0 then
            for j = 1, 12 do
                local back = z - (to - from) * 0.022 * j
                fx("glow", g.x + math.sin(j * 2.1) * 2, y + 0.8 + j * 0.12, back, 2.6 - j * 0.15, 255, 150 - j * 8, 50, 190 - j * 14, 0.3)
                if j % 3 == 0 then fx("smoke", g.x + math.cos(j) * 2.5, y + 2, back, 2.4, 70, 50, 56, 130, 0.4) end
            end
        end
    end
end
local function the_sun(dt: number)
    sun.out += dt
    if sun.id ~= 0 then
        sun.t += dt
        local x, y, z = core.mob_pos(sun.id)
        if x and y and z then
            sun.x, sun.y, sun.z = x, y + 11, z
            local k = math.clamp(sun.t / sun.long, 0, 1)
            local r = 1 + 4.2 * k
            local ex, ey, ez = core.render.eye()
            local b = 1 + 0.05 * math.sin(AT * 11)
            fx("glow", x, sun.y, z, r * 2.6 * b, 255, 70, 30, (90 + 90 * k) // 1, 0.1)
            fx("glow", x, sun.y, z, r * 1.5, 255, 140, 50, 230, 0.1)
            fx("glow", x, sun.y, z, r * 0.9, 255, 236, 180, 255, 0.1)
            fx("breach", x, sun.y, z, r * 0.9, 255, 170, 80, 200, 0.55, ex, ey, ez)
            for i = 0, 8 do
                local a = i / 9 * TAU + AT * 0.7
                local h = math.sin(AT * 1.3 + i * 2) * 0.6
                fx("bolt", x + math.cos(a) * r, sun.y + h * r, z + math.sin(a) * r, 0.5, 255, 190, 90, 220, 0, x + math.cos(a + 0.5) * r * 2.1, sun.y + h * r * 2.2, z + math.sin(a + 0.5) * r * 2.1)
            end
            for i = 0, 23 do
                local u = (AT * 0.8 + lot(i)) % 1
                local a = lot(i + 7) * TAU
                fx("glow", x + math.cos(a) * 13 * (1 - u), y + 0.4 + (sun.y - y) * u, z + math.sin(a) * 13 * (1 - u), 0.3, 255, 180, 90, 255 * math.sin(u * math.pi) // 1, 0.3)
            end
        end
    elseif sun.out < 1.8 and sun.how ~= 0 then
        local t = sun.out / 1.8
        local gone = 1 - t
        if sun.how < 0 then
            -- Down on him.
            local y = sun.y - 9 * math.min(1, t * 3)
            fx("glow", sun.x, y, sun.z, 9 * gone, 255, 180, 90, 230 * gone // 1, 0.1)
            for i = 0, 19 do
                local a = i * 2.4
                fx("streak", sun.x + math.cos(a) * t * 8, y + math.sin(i) * 2, sun.z + math.sin(a) * t * 8, 0.4 * gone, 255, 200, 120, 240 * gone // 1, 0.3, sun.x + math.cos(a) * t * 12, y - t * 4, sun.z + math.sin(a) * t * 12)
            end
        else
            for m = 0, 3 do
                local q = t * 1.3 - m * 0.1
                if q > 0 and q < 1 then fx("ring", sun.x, sun.y - 10.6 + m * 1.6, sun.z, 46, 255, 150 + m * 25, 80, 255, q) end
            end
            fx("glow", sun.x, sun.y - 5, sun.z, 40 * t + 6, 255, 210, 150, 210 * gone // 1, 0)
        end
    end
    safe.t += dt
    if safe.t < safe.long + 1.2 then
        -- What she keeps clear.
        local a = math.clamp(math.min(safe.t * 4, (safe.long + 1.2 - safe.t) * 2), 0, 1)
        fx("ring", safe.x, safe.y + 0.12, safe.z, 3.5, 170, 240, 255, 255 * a // 1, 0.72)
        fx("field", safe.x, safe.y + 0.8, safe.z, 3.5, 150, 220, 255, 170 * a // 1, 0.4)
        for i = 0, 29 do
            local o = i / 30 * TAU + AT * 1.6
            local up = (AT * 0.7 + i * 0.37) % 1
            fx("glow", safe.x + math.cos(o) * 3.3, safe.y + up * 3, safe.z + math.sin(o) * 3.3, 0.24, 210, 170, 255, 240 * a * (1 - up) // 1, 0.3)
        end
        fx("streak", safe.x, safe.y, safe.z, 1.4, 190, 230, 255, 90 * a // 1, 0.2, safe.x, safe.y + 24, safe.z)
    end
end
-- The church turned over: what was on the ground goes up, round whoever is there.
local function lifting(dt: number, x: number, y: number, z: number)
    if lift_t > lifts then return end
    lift_t += dt
    local k = lift_t / math.max(lifts, 0.1)
    for i = 0, 45 do
        local a, r = lot(i) * TAU, 3 + 15 * lot(i + 9)
        local up = (lift_t * (3 + 5 * lot(i + 19)) + lot(i + 29) * 5) % 26
        local kind = ({ "scheggia", "cero", "foglio" })[i % 3 + 1]
        core.render.model(model(kind), x + math.cos(a + up * 0.05) * r, y - 2 + up, z + math.sin(a + up * 0.05) * r, AT + i, if i % 3 == 0 then 3.6 else 2, AT * 1.2 + i, i, 0, math.sin(math.min(1, k * 1.05) * math.pi) ^ 0.4)
    end
    for i = 0, 11 do
        local a = i / 12 * TAU + lift_t
        fx("streak", x + math.cos(a) * 9, y - 1, z + math.sin(a) * 9, 0.12, 255, 200, 150, 120, 0.3, x + math.cos(a) * 9, y + 14, z + math.sin(a) * 9)
    end
end
local function bursting(dt: number)
    for i = #bursts, 1, -1 do
        local s = bursts[i]
        s.t += dt
        local t = s.t / 1.3
        if t >= 1 then
            table.remove(bursts, i)
            continue
        end
        local gone = 1 - t
        if s.kind == "botto" then
            for m = 0, 2 do if t > m * 0.12 then fx("ring", s.x, s.y + 0.12 + m * 0.5, s.z, 16, 255, 220, 160, 255 * gone // 1, math.min(1, t - m * 0.12)) end end
            for j = 0, 23 do
                local a = j * 2.4
                fx("smoke", s.x + math.cos(a) * (3 + t * 9), s.y + 0.5 + t * 2, s.z + math.sin(a) * (3 + t * 9), 2 + t * 2, 170, 150, 140, 170 * gone // 1, t)
            end
            fx("glow", s.x, s.y + 2, s.z, 9 * gone, 255, 230, 180, 230 * gone // 1, 0.2)
        else
            local c, up = HUE[s.kind] or HUE.leggio, HIGH[s.kind] or 1
            fx("sparks", s.x, s.y + up, s.z, 3, c[1], c[2], c[3], 255, t)
            fx("ring", s.x, s.y + 0.1, s.z, 6, c[1], c[2], c[3], 255 * gone // 1, t)
            fx("glow", s.x, s.y + up, s.z, 3.4 * gone, 255, 230, 200, 240 * gone // 1, 0.2)
            for j = 0, 15 do
                local a, v = j * 2.4, 3 + j % 4 * 1.6
                local kind = if s.kind == "leggio" then "foglio" else "scheggia"
                core.render.model(model(kind), s.x + math.cos(a) * v * t, s.y + up + 4 * t - 7 * t * t + j % 3 * 0.3, s.z + math.sin(a) * v * t, a + t * 6, if kind == "foglio" then 2 else 2.6, t * 8 + j, t * 5, 0, gone)
            end
        end
    end
end

local function draw()
    local dt = math.clamp(AT - last, 0, 0.1)
    last = AT
    swing += dt
    local x, y, z = core.player_pos(1)
    if x == nil or y == nil or z == nil then return end
    if not L.in_duomo(z) then
        if (z - D.tear.z) ^ 2 < 70 * 70 and y > L.G - 4 and open then squarcio(D.tear.x, D.tear.y + 0.75, D.tear.z, AT) end
        return
    end
    if rosy > 0 then rosy += dt end
    if not L.upside(z) then
        if z < D.z0 + 4 then
            sky(z)
            squarcio(D.back.x, D.back.y + 0.75, D.back.z, AT)
        end
        way(x, z)
        if z > 1540 then church(x, y, z) end
    else
        sky(z)
    end
    strike(dt)
    the_bell(dt)
    censer(dt)
    the_sun(dt)
    lifting(dt, x, y, z)
    bursting(dt)
end
return function(pass: string) core.render.pass(pass, 77, draw) end
