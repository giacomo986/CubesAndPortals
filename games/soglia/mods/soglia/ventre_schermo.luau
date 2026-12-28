--!strict
-- What a player's machine draws of the belly (ventre.luau): the dark and the few
-- lights in it, Vela's scream and the lies as they come out of a mouth, what
-- closes behind, what the taller copy remembers, the two shadows, and the
-- square that shuts. And what to do now.
local L = require("./layout")
local P = require("./ventre_pianta")
local V = require("./mostra")
local S = { I = -1, passed = false }
local G, X = L.G + 1, P.X
local room, turn, since, from, front, listens, heat, lit, out = 0, 1, 0.0, 0.0, 0.0, 0.0, 0.0, false, 0.0
local MEMORY = { 0, 11, 9, 13, 0 }
type Call = { side: number, t: number, text: string }
local calls: { Call } = {}
local bites: { { number } } = {}            -- x, z, when
local shades: { { side: number, tall: boolean, t: number } } = {}
local memory: { room: number, t: number }? = nil
local fold, lost = -9.0, -9.0
local over = 0.0                            -- when the ring turns inside out
local held = false
local ids: { [string]: number } = {}
local function model(name: string): number
    local id = ids[name]
    if id == nil or id == 0 then
        id = core.model_id(name) or 0
        ids[name] = id
    end
    return id
end
function S.here(): boolean return V.i == S.I and not V.apart end

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "ventre" then
        if n(2) ~= room then calls, bites, shades = {}, {}, {} end
        room, turn, since, from, listens, heat, lit, out = n(2), n(3), n(4), n(5), n(7), n(8), n(9) == 1, n(10)
        front = if math.abs(front - n(6)) > 1.5 then n(6) else front + (n(6) - front) * 0.4
    elseif w[1] == "vurlo" then table.insert(calls, { side = n(2), t = V.clock, text = "" })
    elseif w[1] == "vvoce" then table.insert(calls, { side = n(2), t = V.clock, text = w[4] or "" })
    elseif w[1] == "vombre" then
        shades = { { side = n(2), tall = true, t = V.clock }, { side = n(3), tall = false, t = V.clock } }
    elseif w[1] == "vascolta" then listens = n(2)
    elseif w[1] == "vmorso" then table.insert(bites, { n(2), n(3), n(4) })
    elseif w[1] == "vricordo" then memory = { room = n(2), t = n(3) }
    elseif w[1] == "vpiega" then fold = V.clock
    elseif w[1] == "vsbaglia" then lost = V.clock
    elseif w[1] == "rovescia" then over = n(2)
    elseif w[1] == "passato" then S.passed = n(2) == 1
    end
end)
core.event.on("core:input", function(ev)
    if S.here() and ev.action == "mouse_right" and room == P.LAST and not lit then
        core.net.send(0, "congegno")
        ev.cancel = true
    end
end)
local clear = false
core.event.on("core:tick", function(ev)
    local dt = ev.dt
    for k = #calls, 1, -1 do if V.clock - calls[k].t > 3.4 then table.remove(calls, k) end end
    for k = #bites, 1, -1 do if V.t > bites[k][3] + 0.8 then table.remove(bites, k) end end
    if memory and V.t > memory.t + (MEMORY[memory.room] or 0) + 1 then memory = nil end
    local here = S.here()
    if here ~= held then
        held = here
        if here then core.world_glow(0.055, 0.05, 0.075) else core.world_glow(0.30, 0.26, 0.42) end
        clear = not here
    end
    if clear then
        clear = false
        for k = 5, 8 do core.mist_light(k, 0, 0, 0, 0, 0, 0, 0) end
    end
end)

local function mouth(side: number, far: number): (number, number)
    local w, h = P.WAYS[side], P.ROOMS[room].half + far
    return X + 0.5 + w[1] * h, P.ROOMS[room].z + 0.5 + w[2] * h
end
-- What colour the souls are, room by room: a little of the world it was.
local HUE = { { 0.72, 0.62, 0.34 }, { 0.74, 0.78, 0.92 }, { 0.62, 0.74, 0.86 }, { 0.70, 0.46, 0.34 }, { 0.44, 0.62, 0.80 } }
-- The light: called by mostra.luau in place of a world's.
function S.lights()
    local r = P.ROOMS[math.max(1, room)]
    local last = room == P.LAST
    local x, z = X + 0.5, r.z + 0.5
    core.mist(0.006, 0.004, 0.012, if last then 0.020 else 0.040, L.G - 6, 0.02, 6)
    -- The souls put in order, which light the way a little: they drift about, by the mouths.
    local a = V.clock * 0.2
    local beat = 0.8 + 0.2 * math.sin(V.clock * 1.7)
    local listening = room == 3 and V.t > listens - 1.2 and V.t < listens + 2.5
    local dim = if listening then 0.25 else 1
    local d = r.half * 0.62
    local hue = HUE[math.max(1, room)]
    for k = 1, 3 do
        local q = a + k * 2.1
        core.mist_light(k, x + math.cos(q) * d, G + 2.6 + math.sin(V.clock * 0.7 + k) * 0.5, z + math.sin(q) * d, if last then 20 else 11, hue[1] * beat * dim, hue[2] * beat * dim, hue[3] * beat * dim)
    end
    -- What closes in, seen by its seams; and the scream, for a moment.
    core.mist_light(4, x, G + 2.5, r.z + front - 0.5, 9, 0.9, 0.35, 1.5)
    local lx, ly, lz, li = x, G + 3.0, z, 0.0
    for _, c in calls do
        local u = (V.clock - c.t) / 3.4
        if c.text == "" and u < 1 then
            local mx, mz = mouth(c.side, 2)
            lx, lz, li = mx, mz, (1 - u) * 1.4
        end
    end
    core.mist_light(5, lx, ly, lz, 10, 0.6 * li, 0.85 * li, 1.1 * li)
    local m = memory
    local warm = if m and m.room == room and V.t < m.t + MEMORY[m.room] and m.room == 2 then 1 else 0
    core.mist_light(6, x - 3, G + 2, r.z - 4, 13, 1.5 * warm * beat, 0.7 * warm * beat, 0.25 * warm)
    local gate = if last and lit then (if out > 0 then 1 else 0.3 + 0.5 * heat / 16) else 0
    core.mist_light(7, x, G + 3, r.z + P.DOOR[3] + 1.5, 16, 0.45 * gate, 0.9 * gate, 1.3 * gate)
    core.mist_light(8, x, G + 9, z, if last then 34 else 1, if last then 0.30 else 0, if last then 0.30 else 0, if last then 0.42 else 0)
end

V.inside = S.lights

-- A cube of what it is made of, breathing.
local function flesh(x: number, y: number, z: number, s: number, k: number)
    local ex, ey, ez = core.render.eye()
    if ex and ey and ez and math.abs(ex - x) < s / 2 + 0.3 and math.abs(ey - y) < s / 2 + 0.3 and math.abs(ez - z) < s / 2 + 0.3 then return end
    if k % 7 == 0 then core.render.box(x, y, z, s, s * 0.3, s, 150, 78, 230, 255) elseif k % 2 == 0 then core.render.box(x, y, z, s, s, s, 40, 29, 58, 255) else core.render.box(x, y, z, s, s, s, 24, 17, 36, 255) end
end
local function bed(x: number, z: number, r: number, k: number)
    for row = 0, 5 do
        local dz = ((row + 0.5) / 3 - 1) * r
        core.render.box(x, G + 0.04, z + dz, 2 * math.sqrt(r * r - dz * dz), 0.02, r / 3, 255, 44, 30, 70 + 120 * k // 1)
    end
end
-- Somebody who is not there any more.
local function ghost(name: string, x: number, z: number, yaw: number, size: number, alpha: number, clip: string, y: number?)
    core.render.model(model(name), x, G + (y or 0), z, yaw, size, 0, 0, 0, alpha / 255, nil, clip, V.clock)
end
-- Whoever walks in here, as they are; and the taller one, who was the same and a little longer.
local WAS = 0.45
local function self(x: number, z: number, yaw: number, tall: number, alpha: number, clip: string, coat: boolean?)
    core.render.player(x, G, z, yaw, 1, 0, 0, alpha / 255, clip, V.clock, nil, 0, 0, tall, 0, if coat then model("soglia:camice") else 0)
end
local function remembers(m: { room: number, t: number })
    local r = P.ROOMS[m.room]
    local t = V.t - m.t
    local long = MEMORY[m.room]
    if t < 0 or t > long then return end
    local a = 210 * math.clamp(math.min(t, long - t) / 1.2, 0, 1) // 1
    local fx = core.render.fx
    -- Near the way in: whoever has just come, and stands there, sees it too.
    local x, z = X + (if m.room == 4 then 0 else 3), r.z + 7.5
    if m.room == 2 then
        -- The little girl among the wreck, on fire; he walks up to her, and the lab coat comes off.
        local gx, gz = x - 3.2, z - 4.5
        local near = math.clamp(t / 4.5, 0, 1)
        ghost("soglia:vela", gx, gz, 1.2, 0.56, a, "crouch_idle")
        self(gx + 1.5 + 5.5 * (1 - near), gz + 0.4 + 2.2 * (1 - near), if near < 1 then 1.2 else math.pi / 2 + 0.2, WAS, a, if near < 1 then "walk" elseif t < 7 then "chop" else "crouch_idle", t < 5)
        local fire = math.clamp((7.2 - t) / 1.4, 0, 1)
        for k = 0, 5 do
            local q = k * 1.05
            if fire > 0 then fx("flame", gx + math.cos(q) * 0.7, G + 0.6 + (k % 3) * 0.3, gz + math.sin(q) * 0.7, 0.75 * fire, 255, 150, 50, 255, (V.clock * 0.9 + k * 0.17) % 1) end
            fx("flame", gx - 2 + k * 1.3, G + 0.5, gz - 2.2 + math.sin(k * 2.2), 0.9, 255, 130, 40, 230 * a / 210 // 1, (V.clock * 0.7 + k * 0.29) % 1)
        end
        if t > 5 then
            local k = math.clamp((t - 5) / 1.6, 0, 1)
            core.render.model(model("soglia:camice"), gx + 0.9 * (1 - k), G + 0.5 - 0.3 * k, gz + 0.2 * (1 - k), 0.7 + k, 1, -1.35 * k, 0, 0, a / 255)
        end
        fx("smoke", gx, G + 2 + t % 2, gz - 1, 1.4, 60, 54, 60, 120 * a / 210 // 1, t % 2 / 2)
    elseif m.room == 3 then
        -- Asleep on the floor of a white room; then up, listening.
        local up = t > 3.2
        self(x - 2.5, z - 3.5, if up then math.pi + math.sin(t * 0.8) * 0.9 else 0.6, WAS, a, if up then "idle" else "sleep", true)
        -- The days, scratched one by one.
        for k = 0, math.min(29, t * 5 // 1) do core.render.box(x - 6 + k * 0.4, G + 2.2, r.z - 9.93, 0.07, if k % 5 == 4 then 0.75 else 0.5, 0.03, 70, 74, 92, a) end
    elseif m.room == 4 then
        local bx, bz = x + 1.4, z - 2.6
        local flee = math.clamp((t - 6.4) / 3, 0, 1)
        self(x - 0.6, bz - 0.3, if t < 6 then -math.pi / 2 else 0, WAS, a, if t > 3.6 and t < 6 then "chop" elseif t > 9 then "duel_guard" else "idle")
        ghost("soglia:pepe", bx + 1.2 + flee * 7, bz + 1 + flee * 4, if flee > 0 then -2.2 else math.pi / 2, 1, a * (1 - flee) // 1, if flee > 0 then "run" else "idle")
        ghost("soglia:bruno", bx + flee * 7.4, bz + flee * 4, if flee > 0 then -2.2 else math.pi / 2, 1, a * (1 - flee) // 1, if flee > 0 then "run" else "idle")
        if t > 4 and t < 9.4 then
            -- The device, from one wrist to the other.
            local k = math.clamp((t - 4) / 1.4, 0, 1)
            local px, pz = x - 0.3 + (bx - x + 0.3) * k + flee * 7.4, bz + flee * 4
            fx("glow", px, G + 1.2, pz, 0.8, 110, 200, 255, 255 * (1 - flee) // 1, 0.2)
            fx("ring", px, G + 1.2, pz, 1.1, 110, 200, 255, 200 * (1 - flee) // 1, t % 1)
        end
        if t > 8.6 then
            -- And it closes on him.
            local k = math.clamp((t - 8.6) / 3.2, 0, 1)
            for n = 0, 25 do
                local q, h = n * 2.4, n / 26
                local d = 0.5 + 3.6 * (1 - k) + (n % 3) * 0.25
                flesh(x - 0.6 + math.cos(q) * d, G + 0.3 + h * 2.7, bz - 0.3 + math.sin(q) * d, 0.35 + 0.75 * k, n)
            end
        end
    end
end

core.render.pass("soglia:ventre", 102, function()
    local fx = core.render.fx
    if V.i == 0 and over > V.t then
        -- The ring turning inside out: it comes up all round, and over.
        local k = math.clamp(1 - (over - V.t) / 4, 0, 1)
        local ex, _, ez = core.render.eye()
        if ex and ez then
            for n = 0, 89 do
                local q, h = n * 0.35, n % 9 / 8
                local d = 34 - 25 * k - 6 * h * k
                flesh(ex + math.cos(q) * d, G - 6 + (h * 26 + 4) * k, ez + math.sin(q) * d, 3 + 3 * k, n)
            end
        end
        return
    end
    if not S.here() or room == 0 then return end
    local r = P.ROOMS[room]
    local x, z = X + 0.5, r.z
    local last = room == P.LAST
    -- One's own light: Bruno's device, on the wrist.
    local ex, ey, ez = core.render.eye()
    local dx, dy, dz = core.player_look(1)
    local quiet = room == 3 and V.t > listens - 0.2 and V.t < listens + 2.4
    if ex and ey and ez and dx and dy and dz then core.light_beam(ex, ey, ez, dx, dy, dz, if quiet then 0 else 15, 30, 0.42, 0.55, 0.72) end
    -- The souls.
    local d = r.half * 0.62
    for k = 1, 3 do
        local q = V.clock * 0.2 + k * 2.1
        local sx, sy, sz = x + math.cos(q) * d, G + 2.6 + math.sin(V.clock * 0.7 + k) * 0.5, z + 0.5 + math.sin(q) * d
        fx("glow", sx, sy, sz, 0.55, 170, 215, 255, 220, 0.2)
        fx("streak", sx, sy, sz, 0.1, 150, 205, 255, 130, 0.5, x + math.cos(q - 0.12) * d, sy - 0.3, z + 0.5 + math.sin(q - 0.12) * d)
    end
    if memory and memory.room == room then remembers(memory) end
    -- What closes from behind: over the whole room, or as wide as the way in.
    if not last and room ~= 3 and front < r.half + P.DEEP + 1.5 then
        local narrow = front > r.half + 1
        local wide, high = if narrow then 3 else r.half * 2 + 1, if narrow then 4 else math.min(r.high, 7)
        local s = if narrow then 1.0 else 1.9
        local n = 0
        for i = 0, math.ceil(wide / s) - 1 do
            for j = 0, math.ceil(high / s) - 1 do
                n += 1
                local swell = 0.5 + 0.5 * math.sin(V.clock * 2.3 + n * 1.7)
                flesh(x - wide / 2 + (i + 0.5) * s, G + (j + 0.5) * s, z + front + s * 0.6 - swell * 0.7, s * (0.85 + 0.3 * swell), n)
            end
        end
        for k = 0, 4 do
            local u = (V.clock * 0.7 + k * 0.2) % 1
            fx("streak", x + (k - 2) * wide / 5, G + 0.5 + k % 3, z + front - 0.6 - u * 1.6, 0.12, 170, 100, 255, 200 * (1 - u) // 1, 0.5, x + (k - 2) * wide / 5, G + 0.5 + k % 3, z + front)
        end
    end
    for _, c in calls do
        local w = P.WAYS[c.side]
        local mx, mz = mouth(c.side, 1)
        local age = V.clock - c.t
        if c.text == "" then
            -- The scream: rings in the air, out of the mouth and across the room.
            for k = 0, 3 do
                local u = (age - k * 0.28) / 1.5
                if u > 0 and u < 1 then
                    local px, pz = mx - w[1] * u * 7, mz - w[2] * u * 7
                    for q = 0, 13 do
                        local a = q / 14 * 2 * math.pi
                        local s = 0.8 + u * 1.7
                        core.render.box(px + w[2] * math.cos(a) * s, G + 1.9 + math.sin(a) * s * 0.8, pz + w[1] * math.cos(a) * s, 0.12, 0.12, 0.12, 170, 220, 255, 230 * (1 - u) // 1)
                    end
                end
            end
        else
            local a = 255 * math.clamp(math.min(age * 3, (3.4 - age)), 0, 1) // 1
            core.render.text(core.hud.tr(c.text), mx - w[1] * 0.4, G + 2.4 + math.sin(age * 9) * 0.03, mz - w[2] * 0.4, if c.side == 1 then math.pi / 2 elseif c.side == 3 then -math.pi / 2 else 0, 0.42, 196, 130, 255, a, 6, 2)
            fx("glow", mx + w[1], G + 1.6, mz + w[2], 1.2, 150, 70, 230, a * 0.6 // 1, 0.3)
        end
    end
    for _, s in shades do
        -- From the middle into a mouth: the robot everybody is, or the taller one.
        local age = V.clock - s.t
        if age > 4.2 then continue end
        local w = P.WAYS[s.side]
        local far = -1 + math.clamp(age / 3.8, 0, 1) * (r.half + 5)
        local yaw = if s.side == 1 then math.pi / 2 elseif s.side == 3 then -math.pi / 2 else 0
        local a = 235 * math.clamp(math.min(age * 2, 4.2 - age), 0, 1) // 1
        self(x + w[1] * far, z + 0.5 + w[2] * far, yaw, if s.tall then WAS else 0, a, "walk")
        fx("glow", x + w[1] * far, G + 1.2, z + 0.5 + w[2] * far, 1.6, 90, 130, 190, a // 3, 0.2)
    end
    if room == 3 then
        -- It listens: eyes of light all over the walls.
        local k = math.clamp((V.t - listens + 1.3) / 1.3, 0, 1) * math.clamp((listens + 2.6 - V.t) * 3, 0, 1)
        if k > 0 then
            for n = 0, 35 do
                local q = n / 36 * 2 * math.pi
                local c, s = math.cos(q), math.sin(q)
                local m = (r.half + 0.3) / math.max(math.abs(c), math.abs(s))
                local h = 1.4 + (n * 7 % 11) * 0.55
                core.render.box(x + c * m, G + h, z + 0.5 + s * m, 0.5, 0.5 * k, 0.5, 255, 70, 60, 230 * k // 1)
            end
        end
    end
    for _, b in bites do
        local late = V.t - b[3]
        if late < 0 then bed(X + b[1], z + b[2], 1.8, math.clamp(1 + late, 0, 1)) else
            local h = if late < 0.12 then late / 0.12 else math.clamp((0.8 - late) / 0.5, 0, 1)
            for n = 0, 4 do
                local q = n * 1.26
                local p = if n == 0 then 0 else 1
                flesh(X + b[1] + math.cos(q) * p, G + 2.6 * h * (if n == 0 then 1 else 0.6) - 0.7, z + b[2] + math.sin(q) * p, 1.3, n + 1)
            end
            fx("ring", X + b[1], G + 0.1, z + b[2], 2.6, 200, 140, 255, 255, late / 0.8)
        end
    end
    if last then
        local gx, gz = X + P.DOOR[1], z + P.DOOR[3]
        if not lit and V.t > from then
            fx("ring", gx, G + 0.1, gz + 1, 3 + math.sin(V.clock * 2) * 0.3, 110, 200, 255, 200, V.clock * 0.6 % 1)
            fx("glow", gx, G + 1.9, gz, 0.9, 110, 200, 255, 150, 0.2)
        elseif lit and out == 0 then
            fx("vortex", gx, G + 1.9, gz, 0.4 + 1.5 * heat / 16, 110, 200, 255, 235, 0.5)
            for k = 0, 15 do
                local a = k / 16 * 2 * math.pi - math.pi / 2
                local on = k / 16 < heat / 16
                core.render.box(gx + math.cos(a) * 1.9, G + 1.9 + math.sin(a) * 1.7, gz + 0.3, 0.2, 0.2, 0.1, if on then 120 else 40, if on then 220 else 50, if on then 255 else 70, 255)
            end
        elseif out > 0 then
            fx("rift", gx, G + 1.9, gz, 1.9, 110, 200, 255, 255, math.min(0.5, (V.t - out)))
            fx("glow", gx, G + 1.9, gz, 4, 110, 200, 255, 160, 0)
        end
        -- The tall one: with his back to whoever comes in, by the fountain; then he follows.
        local px, _, pz = core.player_pos(1)
        if px and pz then
            local sx, sz = x + 3.4, z + 3.2
            local yaw = 0.4
            local clip = "idle"
            if lit then
                local k = math.clamp(heat / 16, 0, 1)
                sx, sz = sx + (gx + 3 - sx) * k, sz + (gz + 3 - sz) * k
                clip = if k < 1 then "walk" else "idle"
                yaw = if k < 1 then 0.1 else math.pi / 4
            elseif (px - sx) ^ 2 + (pz - sz) ^ 2 < 49 then yaw = math.atan2(sx - px, sz - pz) end
            self(sx, sz, yaw, WAS, 200, clip)
            fx("glow", sx, G + 1.2, sz, 1.8, 90, 130, 190, 70, 0.2)
        end
        if lit then
            -- The square closes from all round.
            local edge = r.half - 11 * math.clamp(heat / 16, 0, 1)
            local n = 0
            for q = 0, 47 do
                local a = q / 48 * 2 * math.pi
                for h = 0, 2 do
                    n += 1
                    local swell = 0.5 + 0.5 * math.sin(V.clock * 2.6 + n * 1.3)
                    local m = edge + 7.5 - swell * 0.8
                    local fz = z - 7 + math.sin(a) * m
                    if math.abs(fz - z) > r.half + 2 then continue end
                    flesh(x + math.cos(a) * m, G + 0.9 + h * 2.4, fz, 2.6 + swell, n)
                end
            end
        end
    end
end)

function S.hint(): string
    if room == 0 then return "" end
    if V.t < from and room ~= P.LAST and (memory ~= nil or turn == 1) then return if room == 1 then "Sei dentro" else "Un ricordo che non è tuo" end
    if V.clock - lost < 3 then return "Strada sbagliata: sei tornato all'inizio, e si chiude più in fretta" end
    if room == 3 then
        if V.t > listens - 1.3 and V.t < listens + 2.4 then return "FERMO: ti ascolta" end
        return "Quando ascolta, resta immobile. L'urlo arriva proprio allora"
    end
    if room == 4 then return "L'urlo non arriva più. Segui l'ombra più alta" end
    if room == P.LAST then
        if out > 0 then return "Passa dallo squarcio!" end
        if lit then return "Il congegno si scalda: resisti, e schiva il rosso" end
        return "Tasto destro davanti alla porta vuota: accendi il congegno di Bruno"
    end
    return "Segui l'urlo di Vela. Le voci mentono"
end
core.hud.pass("soglia:ventre", 92, function()
    local age = V.clock - fold
    if age < 0.35 and S.here() then core.hud.rect(0.5, 0.5, 4, 1.2, 4, 2, 8, 255 * (1 - age / 0.35) // 1) end
    if not S.here() then
        if V.i == 0 and over > V.t then core.hud.rect(0.5, 0.5, 4, 1.2, 6, 3, 12, 255 * math.clamp(1 - (over - V.t) / 1.2, 0, 1) // 1) end
        return
    end
    if room == 3 then
        local k = V.t - listens
        if k > 0 and k < 2.4 then core.hud.rect(0.5, 0.5, 4, 1.2, 60, 8, 10, 70) end
    end
end)
return S
