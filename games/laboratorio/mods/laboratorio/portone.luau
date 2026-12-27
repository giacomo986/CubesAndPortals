--!strict
-- What a player's machine draws of the entrance: two rusty leaves with teeth
-- that bite into each other. With the seventh key they creep apart in jerks,
-- stick half way, strain, and give all at once with a bang. The cells they
-- fill are solid and drawn as nothing (nodi.luau); the server takes them away
-- as the leaves give (stanze.luau, which keeps the same times).
local C = require("./schermo")
local L = require("./layout")

local HALF, JERK = 0.45, 0.25                    -- how far before it sticks; seconds to a jerk
local WIDE = 2.85                                -- a leaf's way into the wall
local X, Y, Z = 0.5, L.G + 1, 14.56
local state, age = 0, 0.0                        -- 0 shut, 1 opening, 2 open
local dust: { { number } } = {}                  -- x y z dx dy dz size age life
local bang = 9.0                                 -- seconds since it gave

local function puff(x: number, y: number, z: number, dx: number, dy: number, dz: number, size: number)
    table.insert(dust, { x, y, z, dx, dy, dz, size, 0, 0.9 + math.random() * 1.1 })
end
C.on.portone = function(_, n)
    state, age = math.floor(n[2]), n[3] or 0
    if state == 1 then bang = 9 end
end

-- How far open, 0..1, so long after the seventh key.
local function way(t: number): number
    if t < L.GATE.sticks then
        local jerks = L.GATE.sticks / JERK
        local n = t / JERK
        local done = math.floor(n) + math.min(1, (n % 1) * 2.4) ^ 2
        return HALF * done / jerks
    elseif t < L.GATE.gives then return HALF end
    local k = (t - L.GATE.gives) / 0.2
    if k < 1 then return HALF + (1 - HALF) * k * k end
    return 1 - 0.05 * math.abs(math.sin((k - 1) * 2.2)) * math.exp(-(k - 1) * 0.9)      -- off the end, and back
end

local jerked = -1
core.event.on("core:tick", function(ev)
    local dt = ev.dt :: number
    bang += dt
    for i = #dust, 1, -1 do
        local d = dust[i]
        d[1] += d[4] * dt; d[2] += d[5] * dt; d[3] += d[6] * dt
        d[4] *= 1 - 2 * dt; d[6] *= 1 - 2 * dt
        d[8] += dt
        if d[8] >= d[9] then table.remove(dust, i) end
    end
    if state ~= 1 then return end
    local before = age
    age += dt
    local n = math.floor(age / JERK)
    if age < L.GATE.sticks and n ~= jerked then
        jerked = n
        C.shake = math.max(C.shake, 0.14)
        for _ = 1, 3 do puff(X + (math.random() - 0.5) * 5, Y + 3.9, Z - 0.5, 0, -0.9 - math.random(), -0.2, 0.12 + math.random() * 0.16) end
        C.spark(X + (if n % 2 == 0 then 1 else -1) * (0.4 + math.random() * 2), if math.random() < 0.5 then Y + 0.05 else Y + 3.95, Z - 0.5, 0.25)
    elseif age >= L.GATE.sticks and age < L.GATE.gives and math.random() < dt * 9 then
        local side = if math.random() < 0.5 then -1 else 1
        C.spark(X + side * (WIDE * HALF + math.random() * 0.4), Y + math.random() * 4, Z - 0.4, 0.3)
        puff(X + side * 2.4, Y + 3.9, Z - 0.5, 0, -1, -0.2, 0.15)
    end
    if before < L.GATE.gives and age >= L.GATE.gives then
        bang = 0
        for _, side in { -1, 1 } do
            for k = 0, 5 do C.spark(X + side * 2.6, Y + 0.3 + k * 0.7, Z - 0.5, 0.7) end
            for _ = 1, 16 do
                puff(X + side * (1.6 + math.random()), Y + math.random() * 4, Z - 0.6, -side * math.random() * 1.6, 0.2 + math.random() * 0.5, -0.6 - math.random() * 2.2, 0.3 + math.random() * 0.4)
            end
        end
    end
    if age > L.GATE.gives + 1.5 then state = 2 end
end)

core.render.pass("laboratorio:portone", 90, function()
    local _, _, z = core.player_pos(1)
    if z == nil or z > 48 then return end
    local k, shiver = if state == 1 then way(age) else state / 2, 0.0
    if state == 1 and age < L.GATE.gives then
        shiver = if age < L.GATE.sticks then 0.008 else 0.012 + 0.03 * (age - L.GATE.sticks) / (L.GATE.gives - L.GATE.sticks)
    end
    for _, side in { -1, 1 } do
        local sx, sy = shiver * math.sin(C.clock * 71 + side), shiver * math.sin(C.clock * 83 + side * 2)
        core.render.model(C.model(if side < 0 then "laboratorio:portone_a" else "laboratorio:portone_b"), X + side * WIDE * k + sx, Y + sy, Z, 0, 1)
    end
    if bang < 0.45 then
        local a = 1 - bang / 0.45
        core.render.fx("glow", X, Y + 2, Z, 4, 255, 200, 130, math.floor(150 * a), 0)
        core.render.fx("ring", X, Y + 2, Z - 0.4, 1 + 7 * bang / 0.45, 235, 215, 190, math.floor(170 * a), bang / 0.45)
    end
    for _, d in dust do
        local q = d[8] / d[9]
        core.render.fx("smoke", d[1], d[2], d[3], d[7] * (1 + q * 1.6), 122, 88, 62, 190, q)
    end
end)
return nil
