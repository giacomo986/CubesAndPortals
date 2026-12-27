--!strict
-- What a player's machine draws once l'Ospite is beaten: the laboratory about
-- to change phase in the fourth dimension (fuga.luau says when). Inside, the
-- alarm, tremors, and slits in the air; outside, over the road, the sky come
-- open on other universes (core.sky_cosmos), pieces of their worlds adrift on
-- both sides, and in the universes next door somebody racing the same road.
local C = require("./schermo")
local L = require("./layout")
local tr = core.hud.tr or function(t: string): string return t end

-- Round the road fuga.luau lays, and clear of it: which, x, y over the gallery, z, size.
local ISLES: { { any } } = {
    { "borgo", 43, 13, 174, 1.65 },
    { "cimitero", -46, 19, 177, 1.27 },
    { "canyon", 52, 9, 208, 0.99 },
    { "inferno", -43, -9, 208, 1.60 },
    { "santuario", 30, -6, 242, 1.60 },
    { "laboratorio", -25, -7, 179, 0.99 },
    { "bosco", -43, 8, 273, 1.05 },
    { "borgo", -73, 21, 193, 0.96 },
    { "cimitero", -77, 14, 279, 0.99 },
    { "canyon", -101, 1, 194, 1.63 },
    { "inferno", -105, 7, 281, 1.24 },
    { "santuario", -138, 5, 205, 1.33 },
    { "laboratorio", -84, -8, 259, 1.27 },
    { "bosco", -154, 2, 288, 1.61 },
    { "borgo", -78, 6, 304, 1.04 },
    { "cimitero", -178, -9, 315, 0.99 },
    { "canyon", -82, 12, 331, 1.08 },
    { "inferno", -155, -10, 344, 1.42 },
    { "santuario", -100, -7, 316, 0.92 },
    { "laboratorio", -93, -11, 403, 1.65 },
    { "bosco", -62, -11, 339, 1.19 },
    { "borgo", -55, 3, 415, 1.10 },
    { "cimitero", -31, -2, 316, 1.52 },
    { "canyon", -14, -6, 418, 1.42 },
    { "inferno", 0, 23, 319, 1.49 },
    { "santuario", -36, 17, 401, 0.95 },
    { "laboratorio", 36, 9, 420, 0.93 },
    { "bosco", -38, 16, 441, 1.22 },
    { "borgo", 33, 15, 458, 1.65 },
    { "cimitero", -42, -11, 468, 1.64 },
    { "canyon", 55, -11, 479, 1.01 },
    { "inferno", -27, 23, 479, 1.13 },
}
for i, isle in ISLES do isle[6] = i * 2.4 end      -- which way it faces, to begin with
local PLANET = { -0.42, 0.2, 1 }                   -- ahead, where the road sets off and where it ends
local SEEN = 170                                   -- how far off a piece is drawn

local phase = false
local sky = 0.0
local slits: { { number } } = {}                   -- x y z size age
local gone: { { number } } = {}                    -- a square of road that went: x y z age
C.on.fase = function(_, n) phase = n[2] > 0 end
local falls = C.on.frana
C.on.frana = function(w, n)
    falls(w, n)
    table.insert(gone, { n[2], n[3], n[4], 0 })
end

-- The road's middle, square after square, once this player is in a kart; how
-- far along it they are. The others drive the same road some squares ahead,
-- each in an up and down of their own.
local road: { { number } } = {}
local along = 1.0
local OTHERS = {                                   -- to the side, up, upside down, squares ahead, colour
    { 6, 15, true, 4.2, 255, 150, 90 }, { -17, 3, false, 3.4, 110, 255, 190 }, { 18, -2, false, 2.8, 130, 170, 255 },
} :: { { any } }
local driving = false
C.on.strada = function(_, n)
    if n[2] <= 1 then road = {} end
    for i = 3, #n - 2, 3 do table.insert(road, { n[i], n[i + 1], n[i + 2] }) end
end
local was = C.on.kart
C.on.kart = function(w, n)
    was(w, n)
    driving = n[2] > 0
    along = 1
end
-- A place on it, and which way it goes there; past its ends, straight on.
local function spot(q: number): (number, number, number, number)
    local i = math.clamp(math.floor(q), 1, #road - 1)
    local a, b = road[i], road[i + 1]
    local before, after = road[math.max(1, i - 1)], road[math.min(#road, i + 2)]
    local k = q - i
    local dx = (b[1] - before[1]) * (1 - k) + (after[1] - a[1]) * k
    local dz = (b[3] - before[3]) * (1 - k) + (after[3] - a[3]) * k
    return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k, math.atan2(dx, dz)
end

local shook = 0.0
core.event.on("core:tick", function(ev)
    local dt = ev.dt :: number
    local x, y, z = core.player_pos(1)
    if x == nil then return end
    sky += ((if phase then 1 else 0) - sky) * math.min(1, dt * 1.2)
    if sky < 0.004 then sky = 0 end
    core.sky_cosmos(sky, PLANET[1], PLANET[2], PLANET[3])
    if phase and z < 141 then
        C.alarm = math.max(C.alarm, 1)
        shook -= dt
        if shook <= 0 then
            shook = 2.5 + math.random() * 4
            C.shake = math.max(C.shake, 0.25 + math.random() * 0.35)
        end
        if math.random() < dt * 2.2 then
            table.insert(slits, { x + math.random() * 24 - 12, y + math.random() * 7, z + math.random() * 24 - 12, 0.4 + math.random() * 1.1, 0 })
        end
    end
    for i = #slits, 1, -1 do
        slits[i][5] += dt
        if slits[i][5] > 0.8 then table.remove(slits, i) end
    end
    for i = #gone, 1, -1 do
        gone[i][4] += dt
        if gone[i][4] > 1.1 then table.remove(gone, i) end
    end
    if driving and #road > 2 then
        local best, far = along, math.huge
        for i, q in road do
            local d = (q[1] - x) ^ 2 + (q[3] - z) ^ 2
            if d < far then best, far = i, d end
        end
        along += (best - along) * math.min(1, dt * 1.5)
    end
end)

core.render.pass("laboratorio:cielo", 80, function()
    for _, s in slits do
        core.render.fx("rift", s[1], s[2], s[3], s[4], 176, 90, 255, 255, s[5] / 0.8)
        core.render.fx("glow", s[1], s[2], s[3], s[4] * 1.6, 176, 110, 255, math.floor(110 * (1 - s[5] / 0.8)), 0)
    end
    for _, g in gone do
        local k = g[4] / 1.1
        core.render.fx("ring", g[1], g[2] + 0.3, g[3], 3 + 13 * k, 176, 110, 255, math.floor(255 * (1 - k)), k)
        core.render.fx("glow", g[1], g[2], g[3], 7, 150, 90, 255, math.floor(170 * (1 - k)), k)
    end
    local x, y, z = core.player_pos(1)
    if x == nil or sky <= 0 or z < 128 then return end
    local t = C.clock
    for i, s in ISLES do
        local at = L.GAL + 1 + s[3] + 1.3 * math.sin(t * 0.35 + i * 1.7)
        local far = math.sqrt((s[2] - x) ^ 2 + (at - y) ^ 2 + (s[4] - z) ^ 2)
        if far > SEEN then continue end
        local size = s[5] * sky * math.min(1, (SEEN - far) / 30)
        local over = i % 6 == 0                    -- one in six hangs the other way up
        core.render.model(C.model("laboratorio:isola_" .. s[1]), s[2], at, s[4], s[6] + t * (if i % 2 == 0 then 0.05 else -0.04), size,
            0.1 * math.sin(t * 0.21 + i), 0.12 * math.sin(t * 0.17 + i * 2.3) + (if over then math.pi else 0))
        core.render.fx("glow", s[2], at - 6 * size, s[4], 9 * size, 120, 90, 255, math.floor(34 * sky), 0)
    end
    -- Stones, in a box of air that goes along with whoever looks.
    for i = 0, 53 do
        local a, b, c = i * 0.6180 % 1, i * 0.7549 % 1, i * 0.5698 % 1
        local sx = x + (a * 90 - x + t * 0.6) % 90 - 45
        local sz = z + (c * 90 - z) % 90 - 45
        local sy = L.GAL + 1 + b * 44 - 20
        if math.abs(sy - L.GAL - 3) < 7 then sy += 14 end          -- never at a driver's head
        local e = 0.25 + (i * 7 % 10) * 0.09
        if i % 9 == 0 then core.render.fx("glow", sx, sy, sz, e * 2, 190, 140, 255, 150, 0)
        else core.render.box(sx, sy, sz, e, e * 0.8, e * 1.1, 66, 60, 78, 255) end
    end
    -- The same race, next door.
    if not driving or #road < 3 then return end
    for n, o in OTHERS do
        local flip = o[3] :: boolean
        local over = if flip then -1 else 1
        local function place(q: number): (number, number, number, number)
            local a, b, c, yaw = spot(q)
            return a - math.cos(yaw) * o[1], b + o[2], c + math.sin(yaw) * o[1], yaw
        end
        local me = along + o[4] + 0.8 * math.sin(t * 0.6 + n * 2)
        for k = -10, 26 do
            local q = math.floor(me * 2) / 2 + k / 4
            local px, py, pz, yaw = place(q)
            local fade = math.min(1, (27 - k) / 9, (k + 11) / 5) * sky
            local cx, cz = math.cos(yaw), -math.sin(yaw)
            core.render.model(C.model("laboratorio:lastra"), px, py - 0.12 * over, pz, yaw, fade)
            for s = -1, 1, 2 do core.render.fx("glow", px + cx * 2.2 * s, py, pz + cz * 2.2 * s, 0.6, o[5], o[6], o[7], math.floor(230 * fade), 0) end
        end
        local kx, ky, kz, yaw = place(me)
        core.render.model(C.model("lab_core:kart"), kx, ky + 0.05 * over, kz, yaw, 1.5, 0, if flip then math.pi else 0)
        core.render.model(C.model("lab_core:robot"), kx, ky + 0.05 * over, kz, yaw, 1.5, 0, if flip then math.pi else 0, 0, 1, 0, "drive_idle", t % 10)
        local bx, bz = math.sin(yaw), math.cos(yaw)
        core.render.fx("jet", kx - bx * 1.3, ky + 0.5 * over, kz - bz * 1.3, 0.4, o[5], o[6], o[7], 255, 0, kx - bx * 3.6, ky + 0.5 * over, kz - bz * 3.6)
        core.render.fx("glow", kx, ky + 0.8 * over, kz, 2.4, o[5], o[6], o[7], 90, 0)
    end
end)

core.hud.pass("laboratorio:fase", 110, function()
    if not phase or not core.engine_hud_on() then return end
    local _, _, z = core.player_pos(1)
    if z == nil or z > 141 then return end
    local beat = 0.6 + 0.4 * math.sin(C.clock * 6)
    core.hud.zoom(0.5, 0.06, core.hud.scale())
    core.hud.rect(0.5, 0.055, 0.62, 0.044, 60, 8, 8, 190)
    C.text(0.5, 0.055, tr("VARIAZIONE DI FASE NELLA QUARTA DIMENSIONE"), 0.024, 255, 90 + 100 * beat, 70, 150 + 105 * beat)
end)
return nil
