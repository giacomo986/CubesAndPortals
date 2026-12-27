--!strict
-- What a player's machine draws of Pepe and Bruno's visit (miccia.luau): the
-- rift they come and go by, the smoke, the bomb with its fuse lit and thrown, the bang, the
-- the
-- fourth axis out of true before it; and the sign under the button that does that.
local C = require("./schermo")
local L = require("./layout")
local tr = core.hud.tr or function(t: string): string return t end

local OPENING, CLOSING, SIZE = 0.7, 0.8, 1.3
local way: { x: number, y: number, z: number, age: number, shut: number?, torn: boolean }? = nil
local holder = 0                         -- who has the lit bomb in the hand
local bomb: { number }? = nil            -- in the air: from x y z, to x y z, how long, age
local quake: { number }? = nil           -- how long, x y z of the button, age
local tears: { { number } } = {}         -- x y z size age
local flashes: { { number } } = {}       -- x y z size age
local smoke: { { number } } = {}         -- x y z dx dy dz size age life
local chips: { { number } } = {}         -- x y z dx dy dz side age

local function puffs(x: number, y: number, z: number, n: number, spread: number)
    for _ = 1, n do
        table.insert(smoke, { x, y, z, (math.random() - 0.5) * spread, 0.3 + math.random() * 0.7, (math.random() - 0.5) * spread,
            0.25 + math.random() * 0.35, 0, 1.2 + math.random() * 1.4 })
    end
end
C.on.squarcio = function(_, n)
    if n[2] > 0 then way = { x = n[3], y = n[4], z = n[5], age = 0, torn = n[6] == 1 }
    elseif way and way.shut == nil then way.shut = 0 end
end
C.on.sbuffo = function(_, n)
    table.insert(flashes, { n[2], n[3], n[4], 1.0, 0 })
    puffs(n[2], n[3], n[4], 18, 1.4)
end
C.on.miccia = function(_, n) holder = math.floor(n[2]) end
C.on.lancio = function(_, n)
    holder = 0
    bomb = { n[2], n[3], n[4], n[5], n[6], n[7], n[8], 0 }
end
C.on.disturbo = function(_, n) quake = { n[2], n[3], n[4], n[5], 0 } end
C.on.botto_muro = function(_, n)
    bomb = nil
    table.insert(flashes, { n[2], n[3], n[4], 2.8, 0 })
    puffs(n[2], n[3] + 0.4, n[4], 44, 3.2)
    for _ = 1, 26 do
        table.insert(chips, { n[2] + (math.random() - 0.5) * 2, n[3] + math.random() * 1.6, n[4] - 0.8,
            (math.random() - 0.5) * 5, 1.5 + math.random() * 4, 1 + math.random() * 5, 0.08 + math.random() * 0.2, 0 })
    end
end

core.event.on("core:tick", function(ev)
    local dt = ev.dt :: number
    local w = way
    if w then
        w.age += dt
        if w.shut then
            w.shut += dt
            if w.shut >= CLOSING then way = nil end
        end
    end
    if bomb then
        bomb[8] += dt
        if bomb[8] > bomb[7] + 0.3 then bomb = nil end
    end
    local q = quake
    C.flutter = 0
    if q then
        q[5] += dt
        local k = math.sin(math.pi * math.min(1, q[5] / q[1]))
        C.flutter = k * (if math.sin(q[5] * 47) + math.sin(q[5] * 31) > 0 then 1 else 0.25)
        C.shake = math.max(C.shake, 0.3 * k)
        if math.random() < dt * 9 * k then
            table.insert(tears, { math.random() * 17 - 8, L.G + 1.6 + math.random() * 6, 76 + math.random() * 11, 0.4 + math.random() * 0.7, 0 })
        end
        if q[5] >= q[1] then quake = nil end
    end
    for i = #tears, 1, -1 do
        tears[i][5] += dt
        if tears[i][5] > 0.55 then table.remove(tears, i) end
    end
    for i = #flashes, 1, -1 do
        flashes[i][5] += dt
        if flashes[i][5] > 0.5 then table.remove(flashes, i) end
    end
    for i = #smoke, 1, -1 do
        local s = smoke[i]
        s[1] += s[4] * dt; s[2] += s[5] * dt; s[3] += s[6] * dt
        s[4] *= 1 - dt; s[6] *= 1 - dt
        s[8] += dt
        if s[8] >= s[9] then table.remove(smoke, i) end
    end
    for i = #chips, 1, -1 do
        local c = chips[i]
        c[8] += dt
        if c[2] > L.G + 1 + c[7] / 2 or c[5] > 0 then
            c[5] -= 14 * dt
            c[1] += c[4] * dt; c[2] = math.max(L.G + 1 + c[7] / 2, c[2] + c[5] * dt); c[3] += c[6] * dt
        end
        if c[8] > 4 then table.remove(chips, i) end
    end
end)

local HAND = { 0.27, 0.74, 0.26 }          -- where Pepe's bomb has its fuse
local function lit(x: number, y: number, z: number)
    core.render.fx("sparks", x, y, z, 0.2, 255, 200, 90, 255, C.clock * 4 % 1)
    core.render.fx("glow", x, y, z, 0.24 + 0.06 * math.sin(C.clock * 23), 255, 170, 60, 230, 0)
end
core.render.pass("laboratorio:visita", 90, function()
    local w = way
    if w then
        local open = if w.shut then 1 - w.shut / CLOSING else math.min(w.age / OPENING, 1)
        -- By itself it opens crooked, and does not hold still.
        local jolt = if w.torn then 0.05 * math.sin(C.clock * 61) + 0.04 * math.sin(C.clock * 37) else 0
        local r, g = if w.torn then 170 else 110, if w.torn then 120 else 200
        core.render.fx("glow", w.x, w.y, w.z, SIZE * 2.2, r, g, 255, math.floor(110 * open), 0)
        core.render.fx("rift", w.x + jolt, w.y, w.z - jolt, SIZE * (1 + jolt), r, g, 255, 255, if w.shut then 1 - 0.5 * open else 0.5 * open)
        if w.torn and math.random() < 0.3 then
            local a = math.random() * 2 * math.pi
            core.render.fx("bolt", w.x, w.y, w.z, 0.12, 205, 150, 255, 220, 0.3, w.x + math.cos(a) * 1.8, w.y + math.sin(a) * 1.8, w.z + (math.random() - 0.5) * 2)
        end
        core.render.fx("glow", w.x, w.y, w.z, SIZE * 0.7, 200, 170, 255, math.floor(70 * open), 0)
    end
    local b = bomb
    if b then
        local k = math.min(1, b[8] / b[7])
        local x, y, z = b[1] + (b[4] - b[1]) * k, b[2] + (b[5] - b[2]) * k + 5.2 * k * (1 - k), b[3] + (b[6] - b[3]) * k
        core.render.model(C.model("laboratorio:bomba_held"), x, y, z, b[8] * 5, 1, b[8] * 9)
        lit(x, y + 0.16, z)
        core.render.fx("streak", x + (b[1] - b[4]) * 0.12, y - 0.6 * (0.5 - k), z + (b[3] - b[6]) * 0.12, 0.1, 255, 190, 90, 160, 0, x, y, z)
    end
    if holder ~= 0 then
        local x, y, z = core.body_spot(holder, HAND[1], HAND[2], HAND[3])
        if x then lit(x, y, z) end
    end
    local q = quake
    if q then
        for n = 0, 3 do
            local k = q[5] * 0.9 - n * 0.35
            if k > 0 and k < 1 then core.render.fx("ring", q[2], q[3], q[4], 1 + 13 * k, 176, 110, 255, math.floor(230 * (1 - k)), k) end
        end
        core.render.fx("vortex", q[2], q[3], q[4], 0.9, 176, 110, 255, 200, 0)
    end
    for _, t in tears do
        core.render.fx("rift", t[1], t[2], t[3], t[4], 176, 90, 255, 255, t[5] / 0.55)
        core.render.fx("glow", t[1], t[2], t[3], t[4] * 1.6, 176, 110, 255, math.floor(120 * (1 - t[5] / 0.55)), 0)
    end
    for _, f in flashes do
        local k = f[5] / 0.5
        core.render.fx("glow", f[1], f[2], f[3], f[4], 255, 190, 90, 255, k)
        core.render.fx("sparks", f[1], f[2], f[3], f[4], 255, 170, 60, 255, k)
        core.render.fx("ring", f[1], f[2] - 0.4, f[3], f[4] * 1.2, 255, 160, 70, 255, k)
    end
    for _, c in chips do core.render.box(c[1], c[2], c[3], c[7], c[7], c[7], 74, 72, 74, 255) end
    for _, s in smoke do
        local k = s[8] / s[9]
        core.render.fx("smoke", s[1], s[2], s[3], s[7] * (1 + k * 1.8), 84, 80, 80, 220, k)
    end
    local x, _, z = core.player_pos(1)
    if x and z > 74 and z < 89 then
        local at = L.ARMA.pulsante
        local bx, by, bz = at[1] + 1.02, at[2] - 0.42, at[3] + 0.5
        core.render.box(bx, by, bz, 0.03, 0.5, 1.9, 206, 170, 112, 255)
        core.render.text(tr("TARATURA DEL QUARTO ASSE"), bx + 0.03, by + 0.12, bz, -math.pi / 2, 0.085, 60, 36, 20, 255)
        core.render.text(tr("NON PREMERE"), bx + 0.03, by - 0.12, bz, -math.pi / 2, 0.17, 180, 40, 30, 255)
    end
end)
return nil
