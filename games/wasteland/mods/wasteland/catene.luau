--!strict
-- On a player's machine: the chains in the raiders' fists (frusta.luau), link by
-- link. They hang by their own weight from the hand, wherever its clip
-- takes it (core.mob_hand), and what is left over drags along the ground after
-- whoever walks; for a lash they are whirled overhead and thrown down ahead.
type Chain = { x: { number }, y: { number }, z: { number }, ox: { number }, oy: { number }, oz: { number }, heard: number, seen: number, lash: number, way: number, owed: number }
local all: { [number]: Chain } = {}
local LINKS, EACH = 11, 0.27
local STEP = 1 / 90
local clock, last = 0.0, 0.0
local ids: { [string]: number } = {}
local function model(name: string): number
    local m = ids[name] or 0
    if m == 0 then
        m = core.model_id("wasteland:" .. name)
        ids[name] = m
    end
    return m
end

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local id = tonumber(w[2])
    if id == nil then return end
    if w[1] == "catena" then
        if w[3] ~= "1" then
            all[id] = nil
            return
        end
        local c = all[id]
        if c then c.heard = clock else all[id] = { x = {}, y = {}, z = {}, ox = {}, oy = {}, oz = {}, heard = clock, seen = -9, lash = -9, way = 0, owed = 0 } end
    elseif w[1] == "sferza" then
        local c = all[id]
        if c then c.lash, c.way = clock, tonumber(w[3]) or 0 end
    end
end)
core.event.on("core:tick", function(ev)
    clock += ev.dt
    for id, c in all do if clock - c.heard > 3 then all[id] = nil end end
end)

-- One moment of it: hx, hy, hz the fist, floor the ground under whoever holds it.
local function moves(c: Chain, hx: number, hy: number, hz: number, floor: number, dt: number)
    local t = clock - c.lash
    local fx, fz = -math.sin(c.way), -math.cos(c.way)
    local rx, rz = -fz, fx
    c.x[1], c.y[1], c.z[1] = hx, hy, hz
    for i = 2, LINKS do
        local x, y, z = c.x[i], c.y[i], c.z[i]
        local down = y <= floor + 0.05
        local keeps = if down then 0.86 else 0.985                     -- it scrapes, on the ground
        local nx, ny, nz = x + (x - c.ox[i]) * keeps, y + (y - c.oy[i]) * 0.985 - 17 * dt * dt, z + (z - c.oz[i]) * keeps
        c.ox[i], c.oy[i], c.oz[i] = x, y, z
        -- Where the arm sends it, during a lash; and how much of a say it has.
        local far = (i - 1) * EACH
        local pull = 0.0
        local tx, ty, tz = 0.0, 0.0, 0.0
        if t < 0.6 then
            pull = math.min(1, t * 3) * 0.22
            local a = t * 13 - i * 0.16
            tx, ty, tz = hx + (fx * math.cos(a) + rx * math.sin(a)) * far * 0.8, hy + 0.35 + math.sin(a) * 0.12, hz + (fz * math.cos(a) + rz * math.sin(a)) * far * 0.8
        elseif t < 0.95 then
            pull = if t < 0.86 then 0.5 else 0.2
            -- From behind and above, over, and flat ahead: the end last, as a whip's.
            local q = math.clamp((t - 0.6) / 0.17 - i * 0.045, 0, 1)
            local a = (1 - q * q) * 2.3
            local low = (hy - floor) * q * (far / ((LINKS - 1) * EACH))
            tx, ty, tz = hx + fx * math.cos(a) * far, hy + math.sin(a) * far - low, hz + fz * math.cos(a) * far
        end
        if pull > 0 then nx, ny, nz = nx + (tx - nx) * pull, ny + (ty - ny) * pull, nz + (tz - nz) * pull end
        c.x[i], c.y[i], c.z[i] = nx, math.max(ny, floor + 0.04), nz
    end
    for _ = 1, 7 do
        for i = 2, LINKS do
            local dx, dy, dz = c.x[i] - c.x[i - 1], c.y[i] - c.y[i - 1], c.z[i] - c.z[i - 1]
            local d = math.max(math.sqrt(dx * dx + dy * dy + dz * dz), 0.001)
            local k = (d - EACH) / d
            local a = if i == 2 then 0 else 0.5
            c.x[i - 1] += dx * k * a
            c.y[i - 1] += dy * k * a
            c.z[i - 1] += dz * k * a
            c.x[i] -= dx * k * (1 - a)
            c.y[i] = math.max(c.y[i] - dy * k * (1 - a), floor + 0.04)
            c.z[i] -= dz * k * (1 - a)
        end
    end
end

return function(pass: string)
    core.render.pass(pass, 71, function()
        local dt = math.clamp(clock - last, 0, 0.1)
        last = clock
        for id, c in all do
            local x, y, z = core.mob_pos(id)
            local hx, hy, hz = core.mob_hand(id)
            if x == nil or y == nil or z == nil or hx == nil or hy == nil or hz == nil then continue end
            if clock - c.seen > 0.4 or (c.x[1] - hx) ^ 2 + (c.z[1] - hz) ^ 2 > 9 then
                -- Just seen, or put somewhere else: hanging, and the rest in a heap at the feet.
                for i = 1, LINKS do
                    c.x[i], c.y[i], c.z[i] = hx + i * 0.02, math.max(y + 0.04, hy - (i - 1) * EACH), hz + (i % 2) * 0.05
                    c.ox[i], c.oy[i], c.oz[i] = c.x[i], c.y[i], c.z[i]
                end
            end
            c.seen = clock
            c.owed = math.min(c.owed + dt, 0.1)
            while c.owed >= STEP do
                c.owed -= STEP
                moves(c, hx, hy, hz, y, STEP)
            end
            local px, py, pz = hx, hy, hz
            local yaw, pitch = 0.0, 0.0
            for i = 2, LINKS do
                local ax, ay, az = c.x[i], c.y[i], c.z[i]
                local vx, vy, vz = ax - px, ay - py, az - pz
                yaw, pitch = math.atan2(-vx, -vz), math.atan2(vy, math.sqrt(vx * vx + vz * vz))
                core.render.model(model("catena"), (ax + px) / 2, (ay + py) / 2, (az + pz) / 2, yaw, 1, pitch, if i % 2 == 0 then 0 else math.pi / 2)
                px, py, pz = ax, ay, az
            end
            core.render.model(model("lucchetto"), px, py + 0.03, pz, yaw, 1, pitch, 0)
            local t = clock - c.lash
            if t > 0.8 and t < 0.92 then core.render.fx("sparks", px, y + 0.1, pz, 0.8, 255, 210, 140, 230, (t - 0.8) / 0.12) end
        end
    end)
end
