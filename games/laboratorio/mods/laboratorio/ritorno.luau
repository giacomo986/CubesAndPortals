--!strict
-- On a player's machine: the kart's view, the road coming down, what stands in
-- the dark behind it, and the last act, the
-- writing on the wall, the breach open again and what turns round in it.
local C = require("./schermo")
local L = require("./layout")
local on = C.on
local tr = core.hud.tr or function(t: string): string return t end
local clock = 0.0
local open = false
on.aperta = function(_, n) open = n[2] > 0 end
on.kart = function(_, n)
    local d = n[2] > 0
    core.view(if d then 5 else 0)
    core.body_model(0, if d then core.model_id("lab_core:kart") else 0)
end
local behind: { number }? = nil
on.guarda = function(_, n) behind = { n[2], n[3], n[4], 0 } end
local bits: { { number } } = {}
on.frana = function(_: { string }, n: { number })
    local x = core.player_pos(1)
    if x == nil then return end
    for _ = 1, 46 do
        table.insert(bits, { n[2] + math.random() * 20 - 10, n[3], n[4] + math.random() * 20 - 10, math.random() * 3 - 1.5, math.random() * 4, math.random() * 3 - 1.5, 0.6 + math.random() * 1.8, 0 })
    end
end
local power, act = 4, 0
local told, lit = -9.0, 0.0
on.corrente = function(_, n) power, act, told = n[2], n[3], clock end
local answer, answer_t = 0, 0.0
on.risponde = function(_, n) answer, answer_t = n[2], 0 end
local named = 0.0

core.event.on("core:tick", function(ev)
    local dt = ev.dt :: number
    clock += dt
    answer_t += dt
    if behind then
        behind[4] += dt
        if behind[4] > 60 then behind = nil end
    end
    -- Back in it, a room without power is dark, one with it is not; on the way out the red lamps are still on.
    local _, _, z = core.player_pos(1)
    if z and (open or clock - told < 5) then
        local need = if open then 9 elseif z >= 90 then 1 elseif z >= 74 then 3 else 2
        lit += ((if power >= need then 0 else 0.45) - lit) * math.min(1, dt * 2)
        C.dark = lit
    end
    named = math.clamp(named + (if act >= 2 then dt * 0.4 else -dt), 0, 1)
    for i = #bits, 1, -1 do
        local b = bits[i]
        b[8] += dt
        b[5] -= 14 * dt
        b[1] += b[4] * dt; b[2] += b[5] * dt; b[3] += b[6] * dt
        if b[8] > 2.4 then table.remove(bits, i) end
    end
end)

-- Something much bigger than a room, cut by the only three directions there
-- are here: cubes that swell and shrink where they are, and never move.
local BODY: { { number } } = {}
do
    local seed = 7
    local function r(): number
        seed = (seed * 16807) % 2147483647
        return seed / 2147483647
    end
    for i = 1, 74 do
        local a, h, d = r() * 2 * math.pi, r(), r()
        local wide = 6 + 26 * math.sin(math.min(1, h * 1.15) * math.pi) ^ 0.7
        BODY[i] = { math.cos(a) * wide * d ^ 0.6, h * 74 - 16, math.sin(a) * wide * 0.5 * d ^ 0.6, 5 + r() * 9, r() * 2 * math.pi, 0.25 + r() * 0.4 }
    end
end
local function shape(cx: number, cy: number, cz: number, k: number, light: number, a: number)
    for i, b in BODY do
        local s = b[4] * k * math.max(0, math.sin(clock * b[6] + b[5]) * 0.75 + 0.35)
        if s < 0.3 * k then continue end
        local x, y, z = cx + b[1] * k, cy + b[2] * k, cz + b[3] * k
        core.render.box(x, y, z, s, s, s, 12 + math.floor(26 * light), 8 + math.floor(12 * light), 20 + math.floor(44 * light), a)
        if i % 9 == 0 then
            core.render.fx("glow", x, y, z, s * 0.9, 150, 70, 220, math.floor(60 + 60 * light), 0.5)
        end
    end
    -- Two of its eyes, and what is gold in it, deep.
    for q = -1, 1, 2 do core.render.fx("glow", cx + q * 7 * k, cy + 44 * k, cz + 12 * k, 3.4 * k, 255, 160, 70, 210, 0.5) end
    core.render.fx("glow", cx, cy + 22 * k, cz + 10 * k, (5 + math.sin(clock * 1.3)) * k, 255, 200, 90, 150, 0.5)
end

core.render.pass("laboratorio:ritorno", 100, function()
    for _, b in bits do core.render.box(b[1], b[2], b[3], b[7], b[7] * 0.5, b[7], 128, 132, 142, 255) end
    local _, _, pz = core.player_pos(1)
    if behind then
        -- Closer than the laboratory, and nobody saw it come.
        local t = behind[4]
        shape(behind[1], behind[2], behind[3], 1.15, if t > 1.2 and t < 1.5 or t > 3.4 and t < 4.3 then 1 else 0.45, 255)
    elseif open and pz and pz > 140 then
        -- It stands where the laboratory was, over all of it, lit now and then from inside.
        local beat = clock * 0.37 % 1
        shape(0, 26, 92, 1.5, if beat < 0.08 then 1 else 0.12, 255)
    end
    -- What somebody taller burnt on the wall: soot, until there is light enough to read it.
    local w = L.WRITING
    if pz and pz > 72 and pz < 92 then
        local a = named
        if a < 1 then
            for i = 0, 17 do
                local s = 0.3 + (i * 7 % 5) * 0.09
                core.render.box(w.x - 4.2 + i * 0.5, w.y + math.sin(i * 2.1) * 0.35, w.z - 0.06, s, s * 1.5, 0.05, 20, 16, 16, math.floor(190 * (1 - a)))
            end
        end
        if a > 0 then
            core.render.text("TETRAKAR", w.x, w.y, w.z - 0.12, math.pi, 1.9, 255, 150 + math.floor(60 * math.sin(clock * 2)), 60, math.floor(255 * a))
            for i = 0, 5 do core.render.fx("glow", w.x - 4 + i * 1.6, w.y, w.z - 0.6, 1.3, 255, 140, 50, math.floor(70 * a), 0.5) end
        end
    end
    -- The breach: awake with the lever up, open with it down.
    local b = L.BREACH
    if act >= 3 and answer ~= 2 then
        -- Open for good: the black of the other side, with something in it that turns.
        core.render.fx("breach", b.x, b.y, b.z, 4.6, 200, 110, 255, 255, 0.55 + 0.05 * math.sin(clock * 1.4), b.x, b.y, b.z - 1)
        core.render.fx("glow", b.x, b.y, b.z - 0.4, 6 + math.sin(clock * 0.9), 150, 70, 220, 90, 0.5)
        for i = 0, 11 do
            local a = i / 12 * 2 * math.pi + clock * 0.5
            local q = 4.4 + math.sin(clock * 1.7 + i) * 0.5
            core.render.box(b.x + math.cos(a) * q, b.y + math.sin(a) * q, b.z - 0.5, 0.3, 0.3, 0.3, 58, 42, 84, 255)
        end
    elseif answer == 1 then
        core.render.fx("breach", b.x, b.y, b.z, 4.6, 255, 190, 90, 255, 0.1 + 0.05 * math.sin(clock * 2), b.x, b.y, b.z - 1)
        core.render.fx("ring", b.x, L.G + 2.2, b.z, 6 + 14 * (clock * 0.5 % 1), 255, 200, 100, 150, clock * 0.5 % 1)
    elseif answer == 2 then
        local t = answer_t
        core.render.fx("breach", b.x, b.y, b.z, 4.6, 255, 170, 90, 255, if t < 3 then t / 6 elseif t < 14 then 0.5 else math.min(1, 0.5 + (t - 14) / 6), b.x, b.y, b.z - 1)
        for i = 1, L.ARMS do
            local ax, az = L.arm(i, 7.2)
            core.render.fx("streak", ax, 31.8, az, 0.2 + 0.06 * math.sin(clock * 24 + i), 255, 206, 100, 220, 0.5, b.x, b.y, b.z)
        end
        if t > 4 and t < 14.5 then
            -- Far down the hole, something that had its back to us.
            local k = math.min(1, (t - 4) / 4) * math.min(1, (14.5 - t) * 2)
            local s = 1.5 + 2.4 * k
            core.render.model(C.model("laboratorio:occhio"), b.x, b.y, b.z - 0.4, math.pi * 2 * (1 - math.min(1, (t - 4) / 3)), s)
            core.render.fx("glow", b.x, b.y, b.z - 0.6, 5 * k, 255, 180, 80, 170, 0.5)
            for i = 0, 7 do
                local a = i / 8 * 2 * math.pi + clock * 0.3
                local q = 3.4 + math.sin(clock * 2 + i) * 0.4
                core.render.model(C.model("laboratorio:segmento"), b.x + math.cos(a) * q, b.y + math.sin(a) * q, b.z - 0.8 * k, 0, 1.3 * k, a)
            end
        end
        if t > 3 and t < 4.2 then core.render.fx("ring", b.x, L.G + 2.2, b.z, 24, 255, 190, 90, 255, (t - 3) / 1.2) end
    end
end)

core.hud.pass("laboratorio:nome", 190, function()
    if answer == 2 and answer_t > 7 and answer_t < 15 then
        local a = 255 * math.min(1, answer_t - 7, 15 - answer_t)
        core.hud.zoom(0.5, 0.06, core.hud.scale())
        C.text(0.5, 0.045, "TETRAKAR", 0.044, 255, 206, 120, a)
        core.hud.rect(0.5, 0.09, 0.9, 0.022, 10, 8, 16, math.floor(a * 0.85))
        core.hud.rect(0.5, 0.09, 0.89, 0.013, 255, 176, 70, math.floor(a))
    end
end)
return {}
