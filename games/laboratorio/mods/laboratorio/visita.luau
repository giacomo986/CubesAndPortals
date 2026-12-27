--!strict
-- What a player's machine draws of Pepe and Bruno's visit (miccia.luau): the
-- rift they come and go by, the smoke, the bomb with its fuse lit, the bang;
-- and the sign under their bell.
local C = require("./schermo")
local L = require("./layout")
local tr = core.hud.tr or function(t: string): string return t end

local OPENING, CLOSING, SIZE = 0.7, 0.8, 1.3
local way: { x: number, y: number, z: number, age: number, shut: number? }? = nil
local bomb: { number }? = nil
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
    if n[2] > 0 then way = { x = n[3], y = n[4], z = n[5], age = 0 }
    elseif way and way.shut == nil then way.shut = 0 end
end
C.on.sbuffo = function(_, n)
    table.insert(flashes, { n[2], n[3], n[4], 1.0, 0 })
    puffs(n[2], n[3], n[4], 18, 1.4)
end
C.on.bomba = function(_, n) bomb = { n[2], n[3], n[4], 0 } end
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
        bomb[4] += dt
        if bomb[4] > 12 then bomb = nil end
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

core.render.pass("laboratorio:visita", 90, function()
    local w = way
    if w then
        local open = if w.shut then 1 - w.shut / CLOSING else math.min(w.age / OPENING, 1)
        core.render.fx("glow", w.x, w.y, w.z, SIZE * 2.2, 110, 200, 255, math.floor(110 * open), 0)
        core.render.fx("rift", w.x, w.y, w.z, SIZE, 110, 200, 255, 255, if w.shut then 1 - 0.5 * open else 0.5 * open)
        core.render.fx("glow", w.x, w.y, w.z, SIZE * 0.7, 200, 170, 255, math.floor(70 * open), 0)
    end
    local b = bomb
    if b then
        core.render.model(C.model("laboratorio:bomba_held"), b[1], b[2] + 0.28, b[3], 0, 1)
        core.render.fx("sparks", b[1], b[2] + 0.44, b[3], 0.12, 255, 200, 90, 255, b[4] * 4 % 1)
        core.render.fx("glow", b[1], b[2] + 0.44, b[3], 0.18 + 0.05 * math.sin(b[4] * 23), 255, 170, 60, 200, 0)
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
        local bell = L.ARMA.campanello
        local bx, by, bz = bell[1] + 1.02, bell[2] - 0.42, bell[3] + 0.5
        core.render.box(bx, by, bz, 0.03, 0.5, 1.9, 206, 170, 112, 255)
        core.render.text(tr("MICCIA E BRUNO, MURI E BOTTI"), bx + 0.03, by + 0.12, bz, -math.pi / 2, 0.085, 60, 36, 20, 255)
        core.render.text(tr("NON SUONARE"), bx + 0.03, by - 0.12, bz, -math.pi / 2, 0.17, 180, 40, 30, 255)
    end
end)
return nil
