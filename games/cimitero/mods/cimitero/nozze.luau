--!strict
-- On a player's machine: what lisandra.luau says of the fight in the court of
-- the wedding. The souls that go round her, which are all there is to show how
-- she is; the wake of her scythe; petals, and where the roses come down; her
-- name as she turns, and what she says as she fights.
local cielo = require("./cielo")
local AT = 0.0
type Bit = { kind: string, x: number, y: number, z: number, a: number, b: number, c: number, t: number, long: number }
local bits: { Bit } = {}
local LONG: { [string]: number } = { petali = 1.1, libera = 2.4, segno = 1.05, arco = 0.34, lancio = 1.0, morte = 2.2, rintocco = 2.0, quiete = 3.0 }
local whom, souls, shown = 0, 0, 0.0
local title, under, title_t = "", "", 9.0
local who, line, line_t = "", "", 9.0
local last = 0.0

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    if w[1] ~= "nozze" then return end
    local function n(i: number): number return tonumber(w[i]) or 0 end
    local k = w[2]
    if k == "anime" then whom, souls = n(3), n(4)
    elseif k == "titolo" then title, under, title_t = w[3], w[4], 0
    elseif k == "dice" then who, line, line_t = w[3], w[4], 0
    elseif k == "arco" then table.insert(bits, { kind = k, x = 0, y = 0, z = 0, a = n(3), b = math.atan2(n(5), n(4)), c = n(6), t = 0, long = LONG.arco })
    elseif LONG[k] then
        if k == "libera" then cielo.opens(0, n(3), n(4) - 1.1, n(5), true) end
        table.insert(bits, { kind = k, x = n(3), y = n(4), z = n(5), a = n(6), b = 0, c = 0, t = 0, long = LONG[k] })
    end
end)
core.event.on("core:tick", function(ev)
    AT += ev.dt
    title_t += ev.dt
    line_t += ev.dt
end)

local function draw()
    local dt = math.clamp(AT - last, 0, 0.1)
    last = AT
    local fx = core.render.fx
    shown += (souls - shown) * math.min(1, dt * 5)
    local x, y, z = core.mob_pos(whom)
    if whom ~= 0 and x and y and z and souls > 0 then
        for i = 1, souls do
            local o = AT * 1.5 + i / souls * 2 * math.pi
            local up = 1.15 + math.sin(AT * 2 + i * 1.7) * 0.35
            local r = 1.05 + math.sin(AT * 0.9 + i) * 0.12
            local sx, sy, sz = x + math.cos(o) * r, y + up, z + math.sin(o) * r
            fx("glow", sx, sy, sz, 0.26, 150, 200, 255, 230, 0.3)
            fx("glow", sx, sy, sz, 0.11, 240, 250, 255, 255, 0.3)
            for j = 1, 4 do
                local q = o - j * 0.13
                fx("glow", x + math.cos(q) * r, sy - j * 0.02, z + math.sin(q) * r, 0.17 - j * 0.03, 120, 140, 255, 120 - j * 24, 0.3)
            end
        end
    end
    for i = #bits, 1, -1 do
        local s = bits[i]
        s.t += dt
        local t = s.t / s.long
        if t >= 1 then
            table.remove(bits, i)
            continue
        end
        local out = 1 - t
        if s.kind == "petali" then
            for j = 0, 25 do
                local o = j * 2.4 + t * 5
                local r = 0.25 + t * (0.7 + (j % 5) * 0.3)
                local up = 0.2 + (j % 9) * 0.22 + math.sin(t * 3 + j) * 0.2
                fx("smoke", s.x + math.cos(o) * r, s.y + up, s.z + math.sin(o) * r, 0.13, 120, 34, 74, 240 * out // 1, 0.1)
                if j % 3 == 0 then fx("glow", s.x + math.cos(o) * r, s.y + up, s.z + math.sin(o) * r, 0.16, 180, 90, 255, 150 * out // 1, 0.3) end
            end
        elseif s.kind == "libera" then
            -- Up, and out over the wall.
            for j = 0, 14 do
                local q = math.max(0, t - j * 0.018)
                local r = 0.7 * math.sin(q * 9)
                fx("glow", s.x + math.cos(q * 11) * r, s.y + q * q * 22, s.z + math.sin(q * 11) * r, 0.42 - j * 0.02, 190, 225, 255, (240 - j * 14) * out // 1, 0.3)
            end
            if t < 0.3 then fx("ring", s.x, s.y - 0.9, s.z, 3, 170, 210, 255, 240, t / 0.3) end
        elseif s.kind == "segno" then
            local k = math.min(1, t * 1.15)
            fx("ring", s.x, s.y + 0.06, s.z, 1.35, 230, 60, 120, 230, 0.55)
            fx("glow", s.x, s.y + 0.1, s.z, 0.3 + 0.7 * k, 210, 40, 110, 150, 0.3)
            for j = 0, 4 do
                local o = j * 1.257 + AT * 2
                fx("smoke", s.x + math.cos(o) * 0.35, s.y + 7 * (1 - k) + j * 0.1, s.z + math.sin(o) * 0.35, 0.2, 120, 30, 70, 255, 0.1)
            end
        elseif s.kind == "lancio" then
            for j = 0, 17 do
                local o = j * 2.4
                fx("smoke", s.x + math.cos(o) * t * 1.6, s.y + t * 7 - t * t * 2 + j % 4 * 0.2, s.z + math.sin(o) * t * 1.6, 0.16, 130, 34, 78, 255 * out // 1, 0.1)
            end
        elseif s.kind == "arco" then
            -- c: 1 from her right, -1 back, 2 the whole of it.
            local ax, ay, az = core.mob_pos(s.a)
            if ax and ay and az then
                local wide = if s.c == 2 then 6.28 else 3.4
                for j = 0, 33 do
                    local q = j / 33
                    if q > t * 2.4 then break end
                    local o = s.b + (if s.c == 2 then q * wide else (0.5 - q) * wide * s.c * -1)
                    for m = 0, 1 do
                        local r = 2.5 + m * 0.65
                        fx("glow", ax + math.cos(o) * r, ay + 0.85, az + math.sin(o) * r, 0.18 + 0.2 * q, 170, 220, 255, 150 * out // 1, 0.25)
                    end
                end
            end
        elseif s.kind == "morte" then
            for j = 0, 15 do
                local o = j * 0.4 - t * 2
                fx("smoke", s.x + math.cos(o) * (1.2 - t * 0.4), s.y + 0.3 + (j % 6) * 0.45, s.z + math.sin(o) * (1.2 - t * 0.4), 1.1, 16, 14, 22, 220 * out // 1, 0.4)
            end
            fx("ring", s.x, s.y + 0.08, s.z, 3.4, 235, 235, 245, 220, t)
        elseif s.kind == "rintocco" then
            for j = 0, 2 do if t > j * 0.15 then fx("ring", s.x, s.y + 0.5, s.z, 7, 255, 210, 150, 200 * out // 1, math.min(1, t - j * 0.15)) end end
        end
    end
end

return function(pass: string)
    core.render.pass(pass, 73, draw)
    core.hud.pass(pass .. "_testi", 62, function()
        if title_t < 4.2 then
            local a = 255 * math.clamp(math.min(title_t * 1.4, (4.2 - title_t) * 1.2), 0, 1) // 1
            core.hud.rect(0.5, 0.215, 0.9, 0.004, 214, 180, 255, a)
            core.hud.text(0.5, 0.15, title, 0.10, 1, 240, 232, 250, a)
            core.hud.text(0.5, 0.25, under, 0.036, 1, 200, 170, 235, a)
        end
        if line_t < 3.8 then
            local a = 255 * math.clamp(math.min(line_t * 4, (3.8 - line_t) * 2), 0, 1) // 1
            core.hud.text(0.5, 0.72, who, 0.030, 1, 190, 170, 235, a)
            core.hud.text(0.5, 0.765, line, 0.038, 1, 244, 240, 250, a)
        end
    end)
end
