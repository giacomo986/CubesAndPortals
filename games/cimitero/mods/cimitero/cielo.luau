--!strict
-- On a player's machine: the sky that opens over a soul that is at peace.
-- Rays come down round it, it goes up through them with its arms open, and at
-- the top it is light and nothing else. anime.luau says when, and moves it;
-- a soul struck free of the bride has a shorter one (nozze.luau).
local R = require("./rise")
local C = {}

type Sky = { id: number, x: number, y: number, z: number, t: number, small: boolean }
local skies: { Sky } = {}
local AT, last = 0.0, 0.0

function C.opens(id: number, x: number, y: number, z: number, small: boolean)
    table.insert(skies, { id = id, x = x, y = y, z = z, t = 0, small = small })
end

local function smooth(a: number, b: number, t: number): number
    local u = math.clamp((t - a) / (b - a), 0, 1)
    return u * u * (3 - 2 * u)
end

local function draw()
    local dt = math.clamp(AT - last, 0, 0.1)
    last = AT
    local fx = core.render.fx
    local ex, _, ez = core.render.eye()
    for i = #skies, 1, -1 do
        local s = skies[i]
        s.t += dt
        local t = s.t
        local over = if s.small then 2.8 else R.OVER
        if t >= over then
            table.remove(skies, i)
            continue
        end
        local open = if s.small then smooth(0, 0.35, t) * (1 - smooth(1.5, 2.8, t)) else smooth(0, 1.6, t) * (1 - smooth(8.8, 11, t))
        local x, y, z = s.x, s.y, s.z
        local top = y + 13.5
        local down = if s.small then smooth(0, 0.4, t) else smooth(0.3, 1.7, t)
        local function dim(a: number): number return math.clamp(a * open, 0, 255) // 1 end

        -- Where the sky is open: a sun with its rays round it.
        fx("glow", x, top, z, 3 + 6 * open, 255, 226, 170, dim(150), 0)
        fx("glow", x, top, z, 1 + 2 * open, 255, 250, 235, dim(255), 0)
        for k = 0, if s.small then 5 else 11 do
            local o = k * (if s.small then 1.047 else 0.5236) + AT * 0.10
            local far = (5 + 3 * math.sin(k * 2.3 + AT * 0.7)) * open + 0.1
            fx("streak", x + math.cos(o) * far, top + 0.4 + math.sin(k * 1.7) * 0.8, z + math.sin(o) * far, 0.9, 255, 232, 180, dim(120), 0, x, top, z)
        end
        -- The rays, down to the ground and a little under it, each breathing on its own.
        for k = 0, if s.small then 3 else 8 do
            local o = k * (if s.small then 1.571 else 0.698) + math.sin(AT * 0.25 + k) * 0.25
            local r = if k % 3 == 0 then 0.5 else 1.5 + (k % 3) * 0.5
            local a = (60 + 45 * math.sin(AT * 1.1 + k * 2.1)) * (if s.small then 2.4 else 1)
            fx("streak", x + math.cos(o) * 0.4, top, z + math.sin(o) * 0.4, 0.75 + (k % 3) * 0.3, 255, 236, 190, dim(a), 0,
               x + math.cos(o) * r, top - (top - y + 5) * down, z + math.sin(o) * r)
        end
        if s.small then
            fx("ring", x, y + 0.05, z, 3.4, 255, 226, 170, dim(220), math.min(1, t / 1.5))
            continue
        end

        local flash = t - R.GONE
        local sx, sy, sz = x, y + R.up(t), z
        local mx, my, mz = core.mob_pos(s.id)
        if flash < 0 and mx and my and mz then sx, sy, sz = mx, my, mz end

        -- A curtain of light standing round the grave.
        for k = 0, 6 do
            local a, b = k * 0.8976 + AT * 0.12, (k + 1) * 0.8976 + AT * 0.12
            fx("aurora", x + math.cos(a) * 1.7, y, z + math.sin(a) * 1.7, 9 * down, 200, 224, 255, dim(120), 0, x + math.cos(b) * 1.7, y, z + math.sin(b) * 1.7)
        end
        -- And on the ground.
        fx("glow", x, y + 0.1, z, 2.6, 255, 224, 170, dim(70), 0)
        for k = 0, 1 do fx("ring", x, y + 0.05, z, 4.2, 255, 226, 170, dim(190), (AT * 0.42 + k * 0.5) % 1) end
        -- Motes going up with it, round and round.
        for k = 0, 33 do
            local u = (AT * (0.10 + (k % 5) * 0.018) + k * 0.381) % 1
            local o = k * 2.4 + u * 7
            local r = (0.6 + (k % 4) * 0.45) * (1 - u * 0.7)
            local a = math.min(1, u * 8) * (1 - u)
            local warm = k % 3 ~= 0
            fx("glow", x + math.cos(o) * r, y + u * 12.5, z + math.sin(o) * r, 0.10 + (k % 3) * 0.05, if warm then 255 else 170, 226, if warm then 170 else 255, dim(255 * a), 0)
        end

        if flash < 0 then
            -- The soul: a halo, and rays of its own that lengthen as it rises.
            local bright = smooth(0.6, R.GONE, t)
            fx("ring", sx, sy + 2.02, sz, 0.55, 255, 220, 130, dim(255 * smooth(1.2, 2.6, t)), 0.5)
            fx("glow", sx, sy + 1.0, sz, 1.2 + 1.6 * bright, 210, 230, 255, dim(60 + 110 * bright), 0)
            if ex and ez then
                local bx, bz = -(sz - ez), sx - ex
                local n = math.max(math.sqrt(bx * bx + bz * bz), 0.01)
                bx, bz = bx / n, bz / n
                for k = 0, 13 do
                    local o = k * 0.4488 + AT * 0.16
                    local far = (0.8 + 2.6 * bright) * (1 + 0.35 * math.sin(k * 2.7 + AT * 1.6))
                    local c, h = math.cos(o) * far, math.sin(o) * far
                    fx("streak", sx + bx * c, sy + 1.1 + h, sz + bz * c, 0.32, 255, 240, 205, dim(150 * bright), 0, sx, sy + 1.1, sz)
                end
            end
            -- The last of the way it is drawn up by the light.
            if t > R.GONE - 0.9 then
                local q = (t - R.GONE + 0.9) / 0.9
                fx("glow", sx, sy + 1.1, sz, 1 + 2.4 * q * q, 255, 250, 235, 255 * q // 1, 0)
            end
        else
            local my2 = y + R.HIGH + 1.1
            local q = math.min(1, flash / 1.3)
            if q < 1 then
                fx("glow", x, my2, z, 3.4 + 6 * q, 255, 246, 222, 255 * (1 - q) // 1, 0)
                fx("ring", x, my2, z, 9, 255, 238, 200, 255, q)
                fx("ring", x, y + 0.06, z, 9, 255, 230, 180, 200, q)
                for k = 0, 15 do
                    local o = k * 0.3927
                    local r = 1 + 7 * q
                    fx("streak", x + math.cos(o) * r * 0.3, my2 + math.sin(k * 2.2) * r * 0.1, z + math.sin(o) * r * 0.3, 0.3, 255, 244, 214, 255 * (1 - q) // 1, 0,
                       x + math.cos(o) * r, my2 + math.sin(k * 2.2) * r * 0.4, z + math.sin(o) * r)
                end
                -- What it was goes on up, and in.
                local h = my2 + (top - my2) * q * q
                fx("streak", x, my2 + (h - my2) * 0.3, z, 0.7, 255, 252, 240, 255 * (1 - q * 0.5) // 1, 0, x, h, z)
            end
            -- And a little of the light comes back down, like feathers.
            for k = 0, 25 do
                local o = k * 2.4 + math.sin(flash * 1.6 + k) * 0.35
                local r = (0.5 + (k % 7) * 0.45) * smooth(0, 1.2, flash)
                local h = my2 - flash * (1.5 + (k % 5) * 0.28) + (k % 3) * 0.5
                if h > y + 0.1 then
                    local a = math.min(1, (3.2 - flash) * 1.2)
                    fx("glow", x + math.cos(o) * r, h, z + math.sin(o) * r, 0.17, 255, 240, 205, math.clamp(230 * a, 0, 255) // 1, 0)
                end
            end
        end
    end
end

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    if w[1] == "ascende" then C.opens(tonumber(w[2]) or 0, tonumber(w[3]) or 0, tonumber(w[4]) or 0, tonumber(w[5]) or 0, false) end
end)
core.event.on("core:tick", function(ev) AT += ev.dt end)

function C.shows(pass: string) core.render.pass(pass, 74, draw) end

return C
