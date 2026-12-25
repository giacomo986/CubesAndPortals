--!strict
-- On a player's machine: the village that stands still (borgo.luau). The tear
-- one goes in by, a sky broken like a pane with the hours hung in it, people
-- and petals stopped halfway, that day lived again where it happened; and what
-- its enemies do to the world round them -- ink that repeats a blow, coloured
-- light with rules of its own, bubbles of slow time, and time that stops.
local L = require("./layout")
local P = L.BORGO
local AX, G = L.AX, L.G
local TAU = 2 * math.pi

local AT, last = 0.0, 0.0
local open, going, pages = false, false, "000"
local wave = 99.0                          -- since the clock started again
local soft = 0.0                           -- how much of the still people is gone, once it has

type Echo = { i: number, t: number, long: number }
type Blow = { x: number, y: number, z: number, yaw: number, clip: string, delay: number, reach: number, t: number }
type Light = { id: number, r: number, pools: { { kind: string, x: number, y: number, z: number } }, heard: number, a: number }
type Round = { x: number, y: number, z: number, r: number, t: number, long: number }
type Shut = { x: number, y: number, z: number, r: number, kind: string, t: number }
type Way = { x: number, y: number, z: number, x2: number, y2: number, z2: number, t: number }
type Burst = { kind: string, x: number, y: number, z: number, n: number, t: number }
local echo: Echo?
local blows: { Blow } = {}
local shades: { [number]: { solid: boolean, heard: number, k: number } } = {}
local lights: { [string]: Light } = {}
local shuts: { Shut } = {}
local rounds: { Round } = {}
local thrusts: { Way } = {}
local backs: { Way } = {}
local winds: { [number]: { t: number, long: number, late: number } } = {}
local bursts: { Burst } = {}
local inside, inside_t = "", 9.0
local stop: Round?
local grey = 0.0
local fall = 9.0

local COLOUR: { [string]: { number } } = { rosso = { 255, 70, 60 }, blu = { 90, 150, 255 }, oro = { 255, 205, 90 } }
local RULES: { [string]: string } = { rosso = "Luce rossa: ogni colpo vale doppio, dato e preso", blu = "Luce azzurra: qui non pesi più niente", oro = "Luce d'oro: guarisce chiunque ci stia, anche loro" }
local LONG: { [string]: number } = { inchiostro = 0.9, vetri = 0.9, lampo_luce = 0.6, quadrante = 1.0 }

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "colpo_" then
        if LONG[w[2]] then table.insert(bursts, { kind = w[2], x = n(3), y = n(4), z = n(5), n = n(6), t = 0 }) end
        return
    elseif w[1] ~= "borgo" then return end
    local what = w[2]
    if what == "stato" then
        open, going, pages = w[3] == "1", w[4] == "1", w[5] or "000"
        if not going then wave, soft = 99, 0 end
    elseif what == "orologio" then going, wave = true, 0
    elseif what == "eco" then echo = { i = n(3), t = 0, long = n(4) }
    elseif what == "cade" then fall = 0
    elseif what == "ombra" then table.insert(blows, { x = n(3), y = n(4), z = n(5), yaw = n(6), clip = w[7], delay = n(8), reach = n(9), t = 0 })
    elseif what == "ombre" then
        for _, e in string.split(w[3] or "", ",") do
            local q = string.split(e, ":")
            local id = tonumber(q[1])
            if id then
                local s = shades[id] or { solid = false, heard = AT, k = 0 }
                s.solid, s.heard = q[2] == "1", AT
                shades[id] = s
            end
        end
    elseif what == "luci" then
        local l: Light = lights[w[3]] or { id = 0, r = 0, pools = {}, heard = AT, a = 0 }
        l.id, l.r, l.heard = n(4), n(5), AT
        local was = if l.pools[1] then l.pools[1].x else 0
        l.pools = {}
        for i = 6, #w do
            local q = string.split(w[i], ",")
            if #q >= 4 then table.insert(l.pools, { kind = q[1], x = tonumber(q[2]) or 0, y = tonumber(q[3]) or 0, z = tonumber(q[4]) or 0 }) end
        end
        if #l.pools == 0 then
            lights[w[3]] = nil
            return
        end
        if l.pools[1].x ~= was then l.a = 0 end
        lights[w[3]] = l
    elseif what == "dentro" then
        inside, inside_t = w[3] or "", 0
    elseif what == "chiude" then table.insert(shuts, { x = n(3), y = n(4), z = n(5), r = n(6), kind = w[7], t = 0 })
    elseif what == "bolla" then table.insert(rounds, { x = n(3), y = n(4), z = n(5), r = n(6), long = n(7), t = 0 })
    elseif what == "carica" then winds[n(3)] = { t = 0, long = n(4), late = n(5) }
    elseif what == "affondo" then table.insert(thrusts, { x = n(3), y = n(4), z = n(5), x2 = n(6), y2 = n(4), z2 = n(7), t = 0 })
    elseif what == "riavvolge" then table.insert(backs, { x = n(3), y = n(4), z = n(5), x2 = n(6), y2 = n(7), z2 = n(8), t = 0 })
    elseif what == "fermo" then stop = { x = n(3), y = n(4), z = n(5), r = 0, long = n(6), t = 0 }
    elseif what == "riparte" then if stop then stop.t = math.max(stop.t, stop.long) end end
end)

local here = false
local void_ = false                        -- there, or anywhere else with nothing under it
core.event.on("core:tick", function(ev)
    AT += ev.dt
    local _, _, z = core.player_pos(1)
    local now_here = z ~= nil and L.in_borgo(z)
    here = now_here
    local now_void = z ~= nil and L.nowhere(z)
    if now_void ~= void_ then
        void_ = now_void
        -- The sea of cloud under it only there: the crypt lies lower than that.
        if void_ then core.cloud_sea(4, 14) else core.cloud_sea(0, 0) end
    end
    if not void_ then core.world_glow(0.40, 0.35, 0.52)
    elseif not here then core.world_glow(0.62, 0.46, 0.56)          -- the cathedral, and the way to it
    else
        local k = if going then math.clamp(wave / 4, 0, 1) else 0
        core.world_glow((0.62 + 0.18 * k) * (1 - 0.45 * grey), (0.52 + 0.14 * k) * (1 - 0.35 * grey), (0.42 + 0.04 * k) * (1 + 0.35 * grey))
    end
end)

local function smooth(a: number, b: number, t: number): number
    local u = math.clamp((t - a) / (b - a), 0, 1)
    return u * u * (3 - 2 * u)
end
-- The same every time for the same number: what hangs in the void hangs where it did.
local function lot(i: number): number
    local v = math.sin(i * 127.1 + 11.7) * 43758.5453
    return v - math.floor(v)
end

local fx = core.render.fx
local ids: { [string]: number } = {}
local function model(name: string): number
    if (ids[name] or 0) == 0 then ids[name] = core.model_id("cimitero:" .. name) end
    return ids[name]
end

-- The rim of an arch that is open (archi.luau): beads of light running up both sides and over, three wide and four high.
local function rim(x: number, y: number, z: number)
    for k = 0, 43 do
        local d = (k / 44 * 11 + AT * 0.5) % 11
        local u, v = if d < 4 then -1.5 elseif d < 7 then d - 5.5 else 1.5, if d < 4 then d - 2 elseif d < 7 then 2 else 9 - d
        fx("glow", x + u, y + v, z, 0.2 + 0.08 * math.sin(AT * 3 + k), 255, 206, 130, 210, 0.2)
        if k % 4 == 0 then fx("glow", x + u, y + v, z, 0.6, 186, 120, 255, 90, 0.3) end
    end
end

-- ------------------------------------------------------------ the sky, and the hour
local NUMERALS = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII" }
local cracks: { { number } } = {}
local SKY = { x = AX + 0.5, y = 104, z = 1290 }
do
    -- From where it gave way, above the church, out and down, forking.
    for i = 0, 10 do
        local a, r = i / 11 * TAU + lot(i) * 0.4, 30.0
        local x, y, z = SKY.x + math.cos(a) * r, SKY.y + math.sin(a) * r, SKY.z
        for k = 1, 5 do
            a += (lot(i * 9 + k) - 0.5) * 0.8
            r = 14 + 14 * lot(i * 5 + k)
            local nx, ny, nz = x + math.cos(a) * r, y + math.sin(a) * r * 0.8, z - r * 0.6
            if ny < 30 then break end
            table.insert(cracks, { x, y, z, nx, ny, nz, 5.5 * (1 - k / 8), k })
            if k == 2 or k == 4 then
                local b = a + (if lot(i + k) > 0.5 then 0.8 else -0.8)
                table.insert(cracks, { nx, ny, nz, nx + math.cos(b) * 20, ny + math.sin(b) * 14, nz - 9, 2.2, k + 1 })
            end
            x, y, z = nx, ny, nz
        end
    end
end
local turned = 0.0
local function sky(dt: number)
    -- A hole in the evening, turning; once the clock has struck it closes.
    local shut = if going then smooth(0.5, 7, wave) else 0
    if shut < 1 then
        fx("glow", SKY.x, SKY.y, SKY.z + 2, 95, 150, 80, 230, 120 * (1 - shut) // 1, 0)
        fx("breach", SKY.x, SKY.y, SKY.z, 30, 214, 130, 255, 255, if shut > 0 then 0.6 + 0.39 * shut else 0.62, SKY.x, SKY.y - 25, SKY.z - 100)
        for i, c in cracks do
            local beat = 0.65 + 0.35 * math.sin(AT * 1.3 - c[8] * 0.7 + i)
            fx("bolt", c[1], c[2], c[3], c[7], 214, 170, 255, 235 * beat * (1 - shut) // 1, 0, c[4], c[5], c[6])
        end
    end
    -- The hours, hung round it: still, until it is allowed to be later.
    if going then turned += dt * smooth(0, 5, wave) * 0.12 end
    for i, s in NUMERALS do
        local a = i / 12 * TAU + turned
        local x, y = SKY.x - math.sin(a) * 62, SKY.y + math.cos(a) * 50
        local z = SKY.z - 40
        if i == 11 and not going then fx("glow", x, y, z + 1, 20, 255, 150, 70, 170, 0) end
        core.render.text(s, x, y, z, math.pi, 13, 255, if i == 11 then 200 else 224, if i == 11 then 120 else 190, if i == 11 then 255 else 190)
    end
end

local function clock()
    local c = P.clock
    -- 11.07; then on, too fast at first, like somebody making up for lost time.
    local minutes = 667.0
    if going then minutes += if wave < 90 then smooth(0.4, 6, wave) * 60 + wave * 0.4 else AT / 6 else minutes += math.sin(AT * 9) * 0.06 * math.max(0, math.sin(AT * 0.9)) end
    local m, h = minutes % 60 / 60 * TAU, minutes / 720 % 1 * TAU
    core.render.model(model("lancetta_minuti"), c.x, c.y, c.z - 0.25, 0, 2.6, 0, m)
    core.render.model(model("lancetta_ore"), c.x, c.y, c.z - 0.12, 0, 2.6, 0, h)
    fx("glow", c.x, c.y, c.z - 0.6, 7, 255, 214, 140, if going then 120 else 60, 0.3)
    for i = 0, 11 do
        local a = i / 12 * TAU
        fx("glow", c.x - math.sin(a) * 4.6, c.y + math.cos(a) * 4.6, c.z - 0.3, if i % 3 == 0 then 0.55 else 0.3, 255, 226, 150, 230, 0.2)
    end
end

-- ------------------------------------------------------------ who was in the street
type Still = { model: string, clip: string, at: number, x: number, z: number, yaw: number }
local STILL: { Still } = {
    { model = "anima_sarta", clip = "walk", at = 0.3, x = -6.5, z = 1070.5, yaw = 0.6 }, { model = "anima_fabbro", clip = "wave", at = 0.5, x = -7, z = 1080.5, yaw = -1.4 },
    { model = "anima_moglie", clip = "walk", at = 0.55, x = 3, z = 1078.5, yaw = 3.0 }, { model = "anima_campanaro", clip = "run", at = 0.2, x = 7, z = 1080.5, yaw = -2.6 },
    { model = "anima_sarta", clip = "wave", at = 0.6, x = -8, z = 1115.5, yaw = 2.7 }, { model = "anima_moglie", clip = "wave", at = 0.35, x = 7, z = 1117.5, yaw = -2.6 },
    { model = "anima_campanaro", clip = "idle", at = 0.8, x = 12, z = 1119.5, yaw = -2.9 }, { model = "anima_fabbro", clip = "run", at = 0.35, x = -13, z = 1126.5, yaw = 1.7 },
}
local function still(px: number, pz: number)
    for i, s in STILL do
        local x, z = AX + s.x, s.z + 0.0
        if (x - px) ^ 2 + (z - pz) ^ 2 > 60 * 60 or soft >= 1 then continue end
        core.render.model(model(s.model), x, P.y, z, s.yaw, 1, 0, 0, soft, 0.55, 0, s.clip, s.at)
        if soft > 0 then
            for k = 0, 4 do fx("glow", x + math.sin(k * 2.4) * 0.4, P.y + 0.4 + k * 0.35 + soft * 3, z + math.cos(k * 2.4) * 0.4, 0.2, 255, 224, 170, 220 * (1 - soft) // 1, 0.3) end
        end
    end
    -- Petals, rice, drops from the well: in the air where they were. Those near enough shiver.
    for i = 0, 129 do
        local x, z = px + (lot(i) * 44 - px) % 44 - 22, pz + (lot(i + 200) * 44 - pz) % 44 - 22
        local up = 0.4 + lot(i + 400) * 6
        if going then up = (up - wave * (0.5 + lot(i) * 0.4)) % 6.4 end
        local near = math.max(0, 1 - ((x - px) ^ 2 + (z - pz) ^ 2) / 9)
        x += math.sin(AT * 14 + i) * 0.05 * near
        local rose = i % 3
        fx("glow", x, P.y + up, z, 0.09 + (i % 4) * 0.02, 255, if rose == 0 then 150 elseif rose == 1 then 236 else 210, if rose == 0 then 170 elseif rose == 1 then 214 else 120, 215, 0.2)
    end
end

local function papers()
    for i, o in P.pages do
        if string.sub(pages, i, i) == "1" then continue end
        local y = P.y + 1.2 + math.sin(AT * 1.6 + i) * 0.14
        core.render.model(model("foglio"), o.x, y, o.z, AT * 0.9, 1.3, 0.25, 0)
        fx("glow", o.x, y, o.z, 1.1, 255, 220, 150, 130, 0.3)
        fx("streak", o.x, y, o.z, 0.7, 255, 226, 160, 120, 0, o.x, y + 16, o.z)          -- seen from the shops, over the edge
        fx("ring", o.x, P.y + 0.05, o.z, 1.8, 255, 214, 140, 170, (AT * 0.5 + i * 0.3) % 1)
    end
end

-- ------------------------------------------------------------ that day, again
type Actor = { model: string, tint: number?, scale: number?, does: { { any } } }     -- { from, clip, u, w, yaw } and how to get to the next
local PLAYS: { { Actor } } = {
    { { model = "eco_sposo", does = { { 0, "ride", 0.9, 0, 1.57 }, { 8.6, "attesa", 0.9, 0, 1.57 }, { 11.5, "saluta", 0.9, 0, 1.57 }, { 14.0, "corre", 0.9, 0, 0 }, { 17.5, "corre", -1, -9, 0 } } },
      { model = "eco_sposa", does = { { 0, "attesa", -0.9, 0, -1.57 }, { 5.2, "ride", -0.9, 0, -1.57 }, { 13.4, "saluta", -0.9, 0, -0.4 } } } },
    { { model = "anima_prete", does = { { 0, "attesa", 0, 0.8, 3.14 }, { 8.8, "cera", 0, 0.8, 3.14 } } },
      { model = "celebrante", scale = 0.7, does = { { 4.6, "attesa", 0, -1.8, 3.14 }, { 13.0, "legge", 0, -1.8, 3.14 } } } },
    { { model = "celebrante", scale = 0.7, does = { { 0, "legge", 0, -1.7, 3.14 } } }, { model = "eco_sposa", does = { { 0, "attesa", 0, 1.3, 0 }, { 4.8, "prega", 0, 1.3, 0 } } } },
    { { model = "eco_sposa", does = { { 0, "risponde", 1.6, 0.6, 0 }, { 5.0, "attesa", 1.6, 0.6, 0 }, { 8.6, "cade", 1.6, 0.6, 0 } } },
      { model = "anima_moglie", does = { { 0, "idle", -2.4, 2.4, 0 }, { 5.0, "wave", -2.4, 2.4, 0 } } }, { model = "anima_fabbro", does = { { 0, "idle", 3.2, 2.6, 0 }, { 5.0, "wave", 3.2, 2.6, 0 } } } },
    { { model = "morte", does = { { 0, "idle", 1.3, 0, 1.57 }, { 9.2, "clessidra", 1.3, 0, 1.57 } } }, { model = "eco_sposa", does = { { 0, "attesa", -1.0, 0, -1.57 }, { 4.8, "firma", -1.0, 0, -1.57 }, { 10, "attesa", -1.0, 0, -1.57 } } } },
}
local function relive(dt: number, px: number, pz: number)
    -- Where one still is, it glitters.
    local now = echo
    local on = if now then now.i else 0
    for i, e in P.echoes do
        if on == i or (e.x - px) ^ 2 + (e.z - pz) ^ 2 > 70 * 70 then continue end
        fx("ring", e.x, P.y + 0.06, e.z, 2.6, 180, 220, 255, 140, (AT * 0.35 + i * 0.2) % 1)
        for k = 0, 9 do
            local u = (AT * 0.22 + k * 0.1) % 1
            local o = k * 2.4 + u * 4
            fx("glow", e.x + math.cos(o) * (1.4 - u), P.y + u * 2.8, e.z + math.sin(o) * (1.4 - u), 0.16, 190, 226, 255, 230 * math.sin(u * math.pi) // 1, 0.3)
        end
    end
    if now == nil then return end
    now.t += dt
    local t = now.t
    if t > now.long then
        echo = nil
        return
    end
    local e = P.echoes[now.i]
    local a = smooth(0, 1.2, t) * (1 - smooth(now.long - 1.6, now.long, t))
    local x, z = e.x, e.z
    -- A round of that day's own light.
    for k = 0, 15 do
        local o, o2 = k / 16 * TAU, (k + 1) / 16 * TAU
        fx("aurora", x + math.cos(o) * 4.4, P.y, z + math.sin(o) * 4.4, 1.6 * a, 255, 214, 150, 90 * a // 1, 0, x + math.cos(o2) * 4.4, P.y, z + math.sin(o2) * 4.4)
    end
    fx("ring", x, P.y + 0.05, z, 6, 255, 226, 170, 230, math.min(1, t / 1.6))
    fx("glow", x, P.y + 2.4, z, 3.6, 255, 210, 150, 60 * a // 1, 0.2)
    for k = 0, 23 do
        local u = (AT * 0.12 + lot(k)) % 1
        local o = lot(k + 30) * TAU
        local r = 4.2 * math.sqrt(lot(k + 60))
        fx("glow", x + math.cos(o) * r, P.y + u * 3.4, z + math.sin(o) * r, 0.09, 255, 236, 190, 220 * a * math.sin(u * math.pi) // 1, 0.2)
    end
    for _, who in PLAYS[now.i] do
        for k = #who.does, 1, -1 do
            local d = who.does[k]
            if t < d[1] then continue end
            local n = who.does[k + 1]
            local u, w = d[3], d[4]
            if n and d[2] == "corre" then
                local q = math.clamp((t - d[1]) / (n[1] - d[1]), 0, 1)
                u, w = u + (n[3] - u) * q, w + (n[4] - w) * q
            end
            core.render.model(model(who.model), x + u, P.y, z + w, d[5], who.scale or 1, 0, 0, 1 - a * smooth(who.does[1][1], who.does[1][1] + 1.2, t), 0.78, 0, d[2], t - d[1])
            fx("glow", x + u, P.y + 1, z + w, 1.5, 200, 220, 255, 60 * a // 1, 0.3)
            break
        end
    end
    if now.i == 4 and t > 5 then
        -- And over her head, the sky.
        local q = smooth(5, 6.2, t) * a
        for k = 0, 8 do
            local o = k / 9 * TAU + lot(k)
            local r = 5 * q
            fx("bolt", x, P.y + 5, z, 0.5, 200, 150, 255, 255 * q // 1, AT % 1, x + math.cos(o) * r, P.y + 5 + math.sin(k * 2.1) * 1.2, z + math.sin(o) * r)
        end
        fx("glow", x, P.y + 5, z, 3, 255, 236, 220, 230 * q // 1, 0.2)
    elseif now.i == 2 then
        -- What he came out of: a crack over the house, and the light he comes down by.
        local q = smooth(0.4, 1.6, t) * a
        for k = 0, 6 do
            local o = k / 7 * TAU + lot(k + 9)
            fx("bolt", x, P.y + 6, z - 1.8, 0.4, 200, 150, 255, 230 * q // 1, AT % 1, x + math.cos(o) * 3 * q, P.y + 6 + math.sin(k * 2.1), z - 1.8 + math.sin(o) * 3 * q)
        end
        local down = q * (1 - smooth(6, 8, t))
        fx("streak", x, P.y, z - 1.8, 1.4, 200, 150, 255, 200 * down // 1, 0, x, P.y + 6, z - 1.8)
        fx("glow", x, P.y + 6, z - 1.8, 2.2, 230, 200, 255, 220 * q // 1, 0.2)
    end
    if now.i == 2 and t > 8.8 then
        for k = 0, 9 do
            local u = (AT * 0.5 + k * 0.1) % 1
            fx("glow", x + math.cos(k * 2.4) * 0.6, P.y + 2.4 * (1 - u), z + 0.8 + math.sin(k * 2.4) * 0.6, 0.22, 255, 236, 190, 210 * a // 1, 0.3)
        end
    end
end

-- ------------------------------------------------------------ the three, and what they do to it
local function around(x: number, y: number, z: number, r: number, c: { number }, a: number)
    fx("ring", x, y, z, r / 0.4, c[1], c[2], c[3], math.clamp(a * 1.5, 0, 255) // 1, 0.4)
end
-- Part of one, bead by bead, from the top of the hour on.
local function part(x: number, y: number, z: number, r: number, size: number, c: { number }, a: number, to: number)
    local n = math.clamp(r * 14 // 1, 16, 44)
    for k = 0, n do
        if k / n > to then break end
        local o = k / n * TAU
        fx("glow", x + math.cos(o) * r, y + 0.06, z + math.sin(o) * r, size, c[1], c[2], c[3], a // 1, 0)
    end
end
local VIOLET, GOLD, BRASS = { 186, 110, 255 }, { 255, 214, 110 }, { 255, 190, 90 }
local function ink(dt: number)
    for id, s in shades do
        if AT - s.heard > 1 then
            shades[id] = nil
            continue
        end
        local x, y, z = core.mob_pos(id)
        if x == nil or y == nil or z == nil then continue end
        s.k += ((if s.solid then 1 else 0) - s.k) * math.min(1, dt * 12)
        -- A puddle it stands in, and it comes off it like smoke; there, it has an edge.
        for k = 0, 6 do
            local u = (AT * 0.5 + k / 7) % 1
            local o = k * 2.4 + AT
            fx("smoke", x + math.cos(o) * (0.55 - u * 0.2), y + 0.1 + u * 1.9, z + math.sin(o) * (0.55 - u * 0.2), 0.34 + u * 0.3, 14, 8, 24, 170 * (1 - u) // 1, u)
        end
        fx("ring", x, y + 0.04, z, 1.5, 60, 30, 96, 190, (AT * 0.6 + id * 0.37) % 1)
        if s.solid then
            core.outline(id, 196, 120, 255, 3, 255)
            fx("glow", x, y + 1.1, z, 1.7, 150, 80, 255, 130 * s.k // 1, 0.3)
            for k = 0, 5 do
                local o = k * 1.047 + AT * 5
                fx("streak", x + math.cos(o) * 0.8, y + 0.3 + k * 0.3, z + math.sin(o) * 0.8, 0.12, 200, 130, 255, 220 * s.k // 1, 0.3, x + math.cos(o + 0.8) * 0.8, y + 0.5 + k * 0.3, z + math.sin(o + 0.8) * 0.8)
            end
        end
    end
    -- One's own blow, left where it was given, about to be given again.
    for i = #blows, 1, -1 do
        local b = blows[i]
        b.t += dt
        if b.t > b.delay + 0.55 then
            table.remove(blows, i)
            continue
        end
        local q = math.clamp(b.t / b.delay, 0, 1)
        local fade = if b.t > b.delay then 1 - (b.t - b.delay) / 0.55 else 1
        core.render.model(model("ombra"), b.x, b.y, b.z, b.yaw, 1, 0, 0, 0.55 * (1 - q) + (1 - fade), 0.3 + 0.4 * q, 0, b.clip, math.max(0, b.t - b.delay + 0.25))
        around(b.x, b.y + 0.05, b.z, b.reach + 0.5, VIOLET, 110 * fade)
        part(b.x, b.y + 0.08, b.z, b.reach + 0.5, 0.30, VIOLET, 255 * fade, q)
        fx("glow", b.x, b.y + 0.2, b.z, 1.4 + q, 120, 60, 220, 110 * q * fade // 1, 0.3)
        if b.t > b.delay then
            local u = (b.t - b.delay) / 0.55
            local fxx, fzz = -math.sin(b.yaw), -math.cos(b.yaw)
            for k = 0, 11 do
                local o = b.yaw + (k / 11 - 0.5) * 2.4
                local r = b.reach * (0.55 + 0.45 * u)
                fx("glow", b.x - math.sin(o) * r, b.y + 1.0, b.z - math.cos(o) * r, 0.6, 150, 70, 255, 240 * (1 - u) // 1, 0.3)
                fx("smoke", b.x - math.sin(o) * r, b.y + 1.0, b.z - math.cos(o) * r, 0.55, 12, 6, 20, 220 * (1 - u) // 1, u)
            end
            fx("ring", b.x + fxx, b.y + 1, b.z + fzz, b.reach + 1, 190, 120, 255, 230, u)
        end
    end
end

local function glass(dt: number)
    for key, l in lights do
        if AT - l.heard > 3 then
            lights[key] = nil
            continue
        end
        l.a = math.min(1, l.a + dt * 1.6)
        local sx, sy, sz = core.mob_pos(l.id)
        for i, o in l.pools do
            local c = COLOUR[o.kind] or COLOUR.oro
            local a = l.a * (0.85 + 0.15 * math.sin(AT * 2.3 + i))
            -- The shaft it comes down in, from a window that is not there any more.
            for k = 0, 4 do
                local w = (k - 2) * l.r * 0.36
                fx("streak", o.x + w, o.y, o.z + math.sin(k * 2) * 0.5, l.r * 0.75, c[1], c[2], c[3], 85 * a // 1, 0, o.x + w - 3.5, o.y + 13, o.z + 6)
            end
            fx("glow", o.x, o.y + 0.12, o.z, l.r * 1.25, c[1], c[2], c[3], 120 * a // 1, 0.1)
            around(o.x, o.y + 0.05, o.z, l.r, c, 235 * a)
            -- The tracery of the window, on the ground.
            for k = 0, 7 do
                local v = k * TAU / 8 + 0.39
                fx("streak", o.x + math.cos(v) * l.r * 0.42, o.y + 0.07, o.z + math.sin(v) * l.r * 0.42, 0.09, 255, 246, 230, 170 * a // 1, 0.2, o.x + math.cos(v) * l.r, o.y + 0.07, o.z + math.sin(v) * l.r)
            end
            around(o.x, o.y + 0.06, o.z, l.r * 0.42, { 255, 246, 230 }, 150 * a)
            for k = 0, 13 do
                local u = (AT * (if o.kind == "blu" then 0.35 else 0.16) + lot(k + i * 20)) % 1
                local v, r = lot(k + 50) * TAU, l.r * math.sqrt(lot(k + 90)) * 0.95
                local up = if o.kind == "rosso" then (1 - u) * 3 else u * (if o.kind == "blu" then 5 else 2.6)
                fx("glow", o.x + math.cos(v) * r, o.y + up, o.z + math.sin(v) * r, 0.13, c[1] // 2 + 127, c[2] // 2 + 127, c[3] // 2 + 127, 235 * a * math.sin(u * math.pi) // 1, 0.2)
            end
            if sx and sy and sz then fx("streak", sx, sy + 1.9, sz, 0.35, c[1], c[2], c[3], 120 * a // 1, 0, o.x, o.y + 0.2, o.z) end
        end
        if sx and sy and sz then
            for k = 0, 11 do
                local o = k / 12 * TAU + AT * 0.2
                local c = COLOUR[({ "rosso", "blu", "oro" })[k % 3 + 1]]
                fx("streak", sx, sy + 2.0, sz, 0.3, c[1], c[2], c[3], 130, 0, sx + math.cos(o) * 1.7, sy + 2.0 + math.sin(o) * 1.7, sz)
            end
        end
    end
    for i = #shuts, 1, -1 do
        local s = shuts[i]
        s.t += dt
        local q = s.t / 1.05
        if q > 1 then
            table.remove(shuts, i)
            continue
        end
        local c = COLOUR[s.kind] or COLOUR.oro
        local r = s.r * (1 - q)
        around(s.x, s.y + 0.07, s.z, s.r, { 255, 255, 255 }, 130 + 40 * math.sin(s.t * 30))
        for k = 0, 11 do
            -- Panes, coming up round the edge and leaning in.
            local o = k / 12 * TAU + q
            local rr = s.r * (1 - q * q * 0.85)
            core.render.model(model("scheggia"), s.x + math.cos(o) * rr, s.y + 0.2 + 1.4 * smooth(0, 0.4, q), s.z + math.sin(o) * rr, -o, 2.2, 0.4 + q, 0)
            fx("streak", s.x + math.cos(o) * rr, s.y, s.z + math.sin(o) * rr, 0.4, c[1], c[2], c[3], 220, 0.2, s.x + math.cos(o) * r, s.y + 3, s.z + math.sin(o) * r)
        end
        fx("glow", s.x, s.y + 1, s.z, 1 + 2 * q, c[1], c[2], c[3], 230 * q // 1, 0.2)
    end
end

-- A dial, flat on the ground or standing towards whoever looks.
local function dial(x: number, y: number, z: number, r: number, a: number, m: number, h: number)
    around(x, y, z, r, BRASS, a)
    for k = 0, 11 do
        local o = k / 12 * TAU
        fx("streak", x + math.cos(o) * r * 0.84, y, z + math.sin(o) * r * 0.84, 0.10, 255, 236, 180, a // 1, 0.2, x + math.cos(o) * r * 0.98, y, z + math.sin(o) * r * 0.98)
    end
    fx("streak", x, y, z, 0.16, 255, 246, 214, a // 1, 0.2, x + math.cos(m) * r * 0.8, y, z + math.sin(m) * r * 0.8)
    fx("streak", x, y, z, 0.22, 255, 246, 214, a // 1, 0.2, x + math.cos(h) * r * 0.5, y, z + math.sin(h) * r * 0.5)
end
local function hours(dt: number, ex: number, ez: number)
    for i = #rounds, 1, -1 do
        local b = rounds[i]
        b.t += dt
        if b.t > b.long then
            table.remove(rounds, i)
            continue
        end
        local a = smooth(0, 0.35, b.t) * (1 - smooth(b.long - 0.6, b.long, b.t))
        local r = b.r * smooth(0, 0.35, b.t)
        dial(b.x, b.y + 0.07, b.z, r, 220 * a, AT * 0.5, AT * 0.05)
        -- The skin of it: a shell of it, and the hours drifting in it.
        fx("field", b.x, b.y + 0.4, b.z, r, 120, 190, 255, 170 * a // 1, if b.t < b.long - 0.6 then 0.45 else 0.5 + (b.t - b.long + 0.6) * 0.8)
        for k = 0, 7 do
            local o = k / 8 * TAU + AT * 0.25
            local rr = r * (0.5 + 0.4 * lot(k))
            local x, z = b.x + math.cos(o) * rr, b.z + math.sin(o) * rr
            core.render.text(NUMERALS[(k * 5) % 12 + 1], x, b.y + 0.6 + lot(k + 7) * 1.6, z, math.atan2(x - ex, z - ez) + math.pi, 0.36, 190, 226, 255, 220 * a // 1)
        end
    end
    -- Winding up: a dial behind the shoulders, and the last of it is gold. There, and only there, a blow stops the clock.
    for id, w in winds do
        w.t += dt
        local x, y, z = core.mob_pos(id)
        if w.t > w.long + 0.1 or x == nil or y == nil or z == nil then
            winds[id] = nil
            continue
        end
        local q = w.t / w.long
        local from = 1 - w.late / w.long
        local late = q >= from
        local bx, bz = -(z - ez), x - ex
        local n = math.max(math.sqrt(bx * bx + bz * bz), 0.01)
        bx, bz = bx / n, bz / n
        local r = if late then 1.75 + 0.12 * math.sin(w.t * 40) else 1.6
        for k = 0, 39 do
            local u = (k + 0.5) / 40
            local o = u * TAU
            local gold = u > from
            local c = if gold then GOLD else { 160, 200, 255 }
            fx("glow", x + bx * math.sin(o) * r, y + 1.85 + math.cos(o) * r, z + bz * math.sin(o) * r, if gold then 0.42 else 0.2, c[1], c[2], c[3], if gold or u < q then 255 else 110, 0)
        end
        fx("streak", x, y + 1.85, z, 0.2, 255, 250, 230, 255, 0.3, x + bx * math.sin(q * TAU) * r, y + 1.85 + math.cos(q * TAU) * r, z + bz * math.sin(q * TAU) * r)
        if late then
            core.outline(id, 255, 214, 110, 4, 255)
            fx("glow", x, y + 1.85, z, 2.8, 255, 214, 110, 200, 0.3)
        end
    end
    for i = #thrusts, 1, -1 do
        local s = thrusts[i]
        s.t += dt
        local q = s.t / 0.5
        if q > 1 then
            table.remove(thrusts, i)
            continue
        end
        for k = 0, 5 do
            local a, b = k / 6, (k + 0.8) / 6
            fx("streak", s.x + (s.x2 - s.x) * a, s.y, s.z + (s.z2 - s.z) * a, 0.8 * (1 - q), 255, 200, 110, 235 * (1 - q) // 1, 0.2, s.x + (s.x2 - s.x) * b, s.y, s.z + (s.z2 - s.z) * b)
            fx("ring", s.x + (s.x2 - s.x) * a, s.y, s.z + (s.z2 - s.z) * a, 1.3, 160, 210, 255, 200, q)
        end
    end
    -- Back along the way he came.
    for i = #backs, 1, -1 do
        local s = backs[i]
        s.t += dt
        local q = s.t / 0.9
        if q > 1 then
            table.remove(backs, i)
            continue
        end
        for k = 0, 5 do
            local u = k / 5
            local a = math.clamp(1 - math.abs(q - u) * 2.2, 0, 1)
            if a > 0 then core.render.model(model("orologiaio"), s.x + (s.x2 - s.x) * u, s.y + (s.y2 - s.y) * u, s.z + (s.z2 - s.z) * u, u * 3, 1, 0, 0, 1 - a * 0.7, 0.5, 0, "riavvolge", s.t) end
        end
        fx("streak", s.x, s.y + 1, s.z, 0.5, 120, 190, 255, 200 * (1 - q) // 1, 0.2, s.x2, s.y2 + 1, s.z2)
        dial(s.x2, s.y2 + 0.08, s.z2, 1.7, 230 * (1 - q), -s.t * 14, -s.t * 3)
    end
    local f = stop
    if f then
        f.t += dt
        if f.t > f.long + 0.5 then
            stop = nil
        else
            -- A ring that goes out and leaves everything still, and the dial of the time that is left.
            local out = math.min(1, f.t / 0.7)
            if out < 1 then
                fx("ring", f.x, f.y + 0.3, f.z, 26, 214, 232, 255, 255, out)
                fx("ring", f.x, f.y + 1, f.z, 14, 230, 240, 255, 255, out)
            end
            local x, y, z = core.player_pos(1)
            if x and y and z then
                local leftover = math.clamp(1 - f.t / f.long, 0, 1)
                part(x, y + 0.08, z, 1.5, 0.26, GOLD, 255, leftover)
            end
            for k = 0, 39 do
                fx("glow", f.x + (lot(k) - 0.5) * 22, f.y + 0.4 + lot(k + 70) * 4, f.z + (lot(k + 140) - 0.5) * 22, 0.12, 220, 236, 255, 235, 0.2)
            end
            for id in shades do core.outline(id, 230, 240, 255, 3, 255) end
        end
    end
    grey += ((if stop and stop.t < stop.long then 1 else 0) - grey) * math.min(1, dt * 7)
end

local function bursting(dt: number)
    for i = #bursts, 1, -1 do
        local s = bursts[i]
        s.t += dt
        local t = s.t / LONG[s.kind]
        if t >= 1 then
            table.remove(bursts, i)
            continue
        end
        local a = 1 - t
        if s.kind == "inchiostro" then
            local many = if s.n >= 2 then 18 else 9
            for k = 0, many - 1 do
                local o, r = k * 2.4, (0.3 + lot(k) * (if s.n >= 2 then 2.8 else 1.2)) * math.sqrt(t)
                local up = (1 + lot(k + 9) * 2.4) * t - 3.4 * t * t
                fx("smoke", s.x + math.cos(o) * r, s.y + up, s.z + math.sin(o) * r, 0.3 + 0.3 * a, 12, 6, 22, 240 * a // 1, t)
            end
            fx("ring", s.x, s.y, s.z, if s.n >= 2 then 3.4 else 1.5, 180, 110, 255, 210, t)
        elseif s.kind == "vetri" then
            for k = 0, 10 + 4 * s.n do
                local o, r = k * 2.4, 3.2 * lot(k + 3) * math.sqrt(t)
                local up = (2 + lot(k) * 3) * t - 5 * t * t
                local c = COLOUR[({ "rosso", "blu", "oro" })[k % 3 + 1]]
                if k % 3 == 0 then core.render.model(model("scheggia"), s.x + math.cos(o) * r, s.y + up, s.z + math.sin(o) * r, t * 9 + k, 0.8 * a, t * 7 + k, k) end
                fx("glow", s.x + math.cos(o) * r, s.y + up, s.z + math.sin(o) * r, 0.3 * a, c[1], c[2], c[3], 255 * a // 1, 0.2)
            end
            fx("sparks", s.x, s.y, s.z, 1.8, 255, 240, 220, 255, t)
            fx("ring", s.x, s.y, s.z, 2.4, 255, 236, 210, 220, t)
        elseif s.kind == "lampo_luce" then
            fx("glow", s.x, s.y, s.z, 5 * a + 0.5, 255, 240, 214, 255 * a // 1, 0.1)
            for k = 0, 17 do
                local o = k / 18 * TAU
                local c = COLOUR[({ "rosso", "blu", "oro" })[k % 3 + 1]]
                fx("streak", s.x, s.y, s.z, 0.6, c[1], c[2], c[3], 230 * a // 1, 0, s.x + math.cos(o) * 7 * t, s.y + math.sin(k * 1.9) * 2 * t, s.z + math.sin(o) * 7 * t)
            end
        else
            dial(s.x, s.y + 0.1 + t * (if s.n == 1 then 0.4 else 1.6), s.z, 1 + 1.6 * t, 255 * a, t * 20, t * 4)
            fx("glow", s.x, s.y + 1, s.z, 2 * a, 255, 210, 130, 180 * a // 1, 0.2)
        end
    end
end

local function draw()
    local dt = math.clamp(AT - last, 0, 0.1)
    last = AT
    local x, y, z = core.player_pos(1)
    if x == nil or y == nil or z == nil then return end
    local ex, _, ez = core.render.eye()
    if not here then
        if open and (z - P.tear.z) ^ 2 + (x - P.tear.x) ^ 2 < 90 * 90 and y > G - 4 then rim(P.tear.x, P.tear.y, P.tear.z - 0.55) end
        if ez and L.in_borgo(ez) then
            -- Seen through the arch: the place's own sky, and who stands in its street.
            sky(0)
            clock()
            still(ex or x, ez)
        end
    else
        if going then
            if wave < 99 then wave += dt end
            soft = if wave >= 98 then 1 else smooth(1.2, 5, wave)
        end
        sky(dt)
        clock()
        still(x, z)
        papers()
        relive(dt, x, z)
        rim(P.back.x, P.back.y, P.back.z + 0.55)
        if wave < 5 then
            -- Seven minutes past, and then eight: it goes out from the tower over everything.
            for k = 0, 3 do
                local q = (wave - k * 0.4) / 3.6
                if q > 0 and q < 1 then fx("ring", P.clock.x, P.y + 0.3 + k * 0.5, P.clock.z - 2, 110, 255, 226, 150, 255, q) end
            end
            fx("glow", P.clock.x, P.clock.y, P.clock.z - 2, 16 * (1 - wave / 5) + 4, 255, 236, 190, 255 * (1 - wave / 5) // 1, 0)
            fx("streak", P.clock.x, P.clock.y, P.clock.z, 5 * (1 - wave / 5), 255, 236, 190, 230 * (1 - wave / 5) // 1, 0, P.clock.x, 170, P.clock.z + 60)
        end
    end
    ink(dt)
    glass(dt)
    hours(dt, ex or x, ez or z)
    bursting(dt)
end

return function(pass: string)
    core.render.pass(pass, 76, draw)
    core.hud.pass(pass .. "_segni", 58, function()
        if grey > 0.01 then
            core.hud.rect(0.5, 0.5, 4, 1.2, 120, 138, 168, 88 * grey // 1)
            core.hud.rect(0.5, 0.04, 4, 0.08, 6, 8, 14, 235 * grey // 1)
            core.hud.rect(0.5, 0.96, 4, 0.08, 6, 8, 14, 235 * grey // 1)
            if stop then core.hud.text(0.5, 0.12, "Il tempo è fermo. Il tuo no.", 0.040, 1, 240, 246, 255, 255 * grey // 1) end
        end
        fall += 0.016
        if fall < 0.8 then core.hud.rect(0.5, 0.5, 4, 1.2, 240, 232, 255, 230 * (1 - fall / 0.8) // 1) end
        inside_t += 0.016
        local c = COLOUR[inside]
        if c then
            for k = 0, 5 do
                local a = 60 * (1 - k / 6) // 1
                core.hud.rect(0.5, 0.012 * (k + 0.5), 4, 0.012, c[1], c[2], c[3], a)
                core.hud.rect(0.5, 1 - 0.012 * (k + 0.5), 4, 0.012, c[1], c[2], c[3], a)
            end
            local a = 255 * math.clamp(math.min(inside_t * 5, 1), 0, 1) * (if inside_t > 3.5 then 0.6 else 1) // 1
            core.hud.text(0.5, 0.835, RULES[inside], 0.032, 1, c[1] // 2 + 127, c[2] // 2 + 127, c[3] // 2 + 127, a)
        end
    end)
end
