--!strict
-- On a player's machine: what cose.luau says the enemies carry and hang from,
-- drawn, and what bursts out of them. `pass` is this world's own name for it.
type Thing = { kind: string, model: number, x: number, y: number, z: number, yaw: number, pitch: number, roll: number, scale: number,
               tx: number, ty: number, tz: number, tyaw: number, tpitch: number, troll: number, tscale: number,
               a: { string }, b: { string }, each: number, sag: number, r: number, g: number, bl: number, heard: number }
local things: { [string]: Thing } = {}
-- The ground that is about to be swept: a lane ahead of two creatures, or a round.
type Zone = { a: number, b: number, way: number, long: number, wide: number, x: number, y: number, z: number, on: boolean, t: number, heard: number }
local zones: { [string]: Zone } = {}
type Burst = { kind: string, x: number, y: number, z: number, a: number, b: number, c: number, t: number }
local bursts: { Burst } = {}
local LONG: { [string]: number } = { onda = 1.4, zampillo = 0.7, fiammata = 0.9, scoppio = 0.6, polvere = 0.8, anima = 1.0, note = 1.1, sparo = 0.35, vapore = 1.7, lampo = 0.8, morte = 1.6 }
local clock, last = 0.0, 0.0

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "via" then
        things[w[2]] = nil
        zones[w[2]] = nil
    elseif w[1] == "corsia" or w[1] == "tondo" then
        local q = zones[w[2]] or { a = 0, b = 0, way = n(5), long = 0, wide = 0, x = n(3), y = n(4), z = n(5), on = false, t = 0, heard = clock }
        zones[w[2]] = q
        q.heard = clock
        if w[1] == "corsia" then q.a, q.b, q.way, q.long, q.wide = n(3), n(4), n(5), n(6), n(7)
        else q.a, q.x, q.y, q.z, q.wide, q.on = 0, n(3), n(4), n(5), n(6), w[7] == "1" end
    elseif w[1] == "colpo_" then table.insert(bursts, { kind = w[2], x = n(3), y = n(4), z = n(5), a = n(6), b = n(7), c = n(8), t = 0 })
    elseif w[1] == "cosa" or w[1] == "filo" or w[1] == "luce" then
        local t = things[w[2]]
        if t == nil or t.kind ~= w[1] then
            t = { kind = w[1], model = 0, x = n(4), y = n(5), z = n(6), yaw = n(7), pitch = n(8), roll = n(9), scale = n(10), tx = 0, ty = 0, tz = 0, tyaw = 0,
                  tpitch = 0, troll = 0, tscale = 0, a = {}, b = {}, each = 0, sag = 0, r = 0, g = 0, bl = 0, heard = clock }
            things[w[2]] = t
        end
        t.heard = clock
        if w[1] == "cosa" then
            t.model = core.model_id(w[3])
            t.tx, t.ty, t.tz, t.tyaw, t.tpitch, t.troll, t.tscale = n(4), n(5), n(6), n(7), n(8), n(9), n(10)
            if (t.tx - t.x) ^ 2 + (t.tz - t.z) ^ 2 > 36 then t.x, t.y, t.z = t.tx, t.ty, t.tz end
        elseif w[1] == "filo" then
            t.model = core.model_id(w[3])
            t.a, t.b, t.each, t.sag, t.scale = string.split(w[4], ","), string.split(w[5], ","), math.max(n(6), 0.05), n(7), n(8)
        else
            t.a, t.scale, t.r, t.g, t.bl = string.split(w[3], ","), n(4), n(5), n(6), n(7)
        end
    end
end)
core.event.on("core:tick", function(ev)
    clock += ev.dt
    for key, t in things do if clock - t.heard > 6 then things[key] = nil end end
    for key, q in zones do if clock - q.heard > 3 then zones[key] = nil end end
end)

local function place(e: { string }): (number?, number, number)
    local function n(i: number): number return tonumber(e[i]) or 0 end
    if e[1] == "p" then return n(2), n(3), n(4) end
    local x, y, z = core.mob_pos(n(2))
    if x == nil or y == nil or z == nil then return nil, 0, 0 end
    return x + n(4), y + n(3), z + n(5)
end
local function round(from: number, to: number, k: number): number
    return from + ((to - from + math.pi) % (2 * math.pi) - math.pi) * k
end

-- On the ground as it lies there, a step up or a step down.
local function ground(x: number, y: number, z: number): number
    local _, _, _, down = core.raycast(x, y + 1.7, z, 0, -1, 0, 4)
    return if down then y + 1.7 - down + 0.06 else y + 0.06
end
local function swept(dt: number)
    for _, q in zones do
        q.t += dt
        local a = (0.42 + 0.25 * math.sin(q.t * (9 + math.min(q.t, 1) * 9))) * math.min(1, q.t * 5)
        if q.a ~= 0 then
            local ax, ay, az = core.mob_pos(q.a)
            local bx, by, bz = core.mob_pos(q.b)
            if ax == nil or ay == nil or az == nil or bx == nil or by == nil or bz == nil then continue end
            local x, y, z = (ax + bx) / 2, (ay + by) / 2, (az + bz) / 2
            local c, s = math.cos(q.way), math.sin(q.way)
            local n = math.ceil(q.long / 1.75)
            for i = 0, n - 1 do
                for _, w in { -1.5, -0.5, 0.5, 1.5 } do
                    local px, pz = x + c * (i + 0.5) * 1.75 + s * w * q.wide / 2, z + s * (i + 0.5) * 1.75 - c * w * q.wide / 2
                    core.render.model(core.model_id("wasteland:zona_riga_piena"), px, ground(px, y, pz), pz, math.atan2(-c, -s), 1.75, 0, 0, 0, a * math.clamp(q.t * 5 - i * 0.18, 0, 1))
                end
            end
        else
            core.render.model(core.model_id("wasteland:zona_tonda"), q.x, q.y + 0.07, q.z, 0, q.wide, 0, 0, 0, 0.8)
            core.render.model(core.model_id("wasteland:zona_piena"), q.x, q.y + 0.06, q.z, 0, q.wide * (if q.on then 1 else math.min(1, q.t / 1.2)), 0, 0, 0, if q.on then a * 0.6 else a)
        end
    end
end

local function draw()
    local dt = math.clamp(clock - last, 0, 0.1)
    last = clock
    local k = 1 - math.exp(-dt * 20)
    swept(dt)
    local fx = core.render.fx
    for _, t in things do
        if t.kind == "cosa" then
            t.x, t.y, t.z = t.x + (t.tx - t.x) * k, t.y + (t.ty - t.y) * k, t.z + (t.tz - t.z) * k
            t.yaw, t.pitch, t.roll, t.scale = round(t.yaw, t.tyaw, k), round(t.pitch, t.tpitch, k), round(t.roll, t.troll, k), t.scale + (t.tscale - t.scale) * k
            core.render.model(t.model, t.x, t.y, t.z, t.yaw, t.scale, t.pitch, t.roll)
        elseif t.kind == "filo" then
            local ax, ay, az = place(t.a)
            local bx, by, bz = place(t.b)
            if ax == nil or bx == nil then continue end
            local dx, dy, dz = bx - ax, by - ay, bz - az
            local long = math.sqrt(dx * dx + dy * dy + dz * dz)
            local n = math.clamp(math.ceil(long / t.each), 1, 60)
            local ox, oy, oz = ax, ay, az
            for i = 1, n do
                local q = i / n
                local px, py, pz = ax + dx * q, ay + dy * q - math.sin(q * math.pi) * t.sag, az + dz * q
                local vx, vy, vz = px - ox, py - oy, pz - oz
                core.render.model(t.model, (px + ox) / 2, (py + oy) / 2, (pz + oz) / 2, math.atan2(-vx, -vz), t.scale, math.atan2(vy, math.sqrt(vx * vx + vz * vz)), 0)
                ox, oy, oz = px, py, pz
            end
        else
            local x, y, z = place(t.a)
            if x then
                local s = t.scale * (1 + 0.12 * math.sin(clock * 23) + 0.08 * math.sin(clock * 37))
                fx("glow", x, y, z, s * 1.9, t.r, t.g, t.bl, 90, 0.3)
                fx("glow", x, y + s * 0.3, z, s, t.r, t.g, t.bl, 230, 0.3)
                fx("glow", x, y, z, s * 0.45, 255, 250, 235, 255, 0.3)
            end
        end
    end
    for i = #bursts, 1, -1 do
        local s = bursts[i]
        s.t += dt
        local t = s.t / (LONG[s.kind] or 0.6)
        if t >= 1 then
            table.remove(bursts, i)
            continue
        end
        if s.kind == "onda" then
            -- a: how fast it goes, b: how far.
            local r = math.min(s.t * s.a, s.b)
            local a = 230 * (1 - t) // 1
            for j = 0, 31 do
                local o = j / 32 * 2 * math.pi
                local o2 = (j + 1) / 32 * 2 * math.pi
                fx("streak", s.x + math.cos(o) * r, s.y + 0.18, s.z + math.sin(o) * r, 0.16, 255, 205, 120, a, 0.35, s.x + math.cos(o2) * r, s.y + 0.18, s.z + math.sin(o2) * r)
                if j % 4 == 0 then fx("glow", s.x + math.cos(o) * r, s.y + 0.3, s.z + math.sin(o) * r, 0.5, 255, 190, 90, a // 2, 0.3) end
            end
        elseif s.kind == "zampillo" then
            -- a, b: where to; c: 0 wax, 1 oil.
            for j = 0, 13 do
                local q = math.clamp(t * 1.6 - j * 0.03, 0, 1)
                local w = math.sin(j * 4.1) * 0.5 * q
                local dx, dz = s.a - s.x, s.b - s.z
                local x, z = s.x + dx * q - dz * w * 0.12, s.z + dz * q + dx * w * 0.12
                local y = s.y * (1 - q) + (s.y - 1.4) * q + math.sin(q * math.pi) * 0.8 + math.sin(j * 7.7) * 0.15
                if s.c > 0 then fx("smoke", x, y, z, 0.3 + q * 0.3, 30, 24, 34, 235, 0.15) else fx("glow", x, y, z, 0.22 + q * 0.14, 255, 226, 170, 220, 0.3) end
            end
        elseif s.kind == "fiammata" then
            for j = 0, 11 do
                local o = j * 2.4
                local r = (s.a + 0.2) * math.sqrt((j + 1) / 12)
                fx("glow", s.x + math.cos(o) * r, s.y + 0.2 + t * (1 + j % 3 * 0.5), s.z + math.sin(o) * r, 0.7 * (1 - t) + 0.2, 255, 140 + j % 4 * 25, 50, 230 * (1 - t) // 1, 0.3)
            end
            fx("smoke", s.x, s.y + 1.2 + t * 2, s.z, 1 + t * 1.4, 50, 40, 40, 150 * (1 - t) // 1, t)
        elseif s.kind == "scoppio" then
            fx("sparks", s.x, s.y, s.z, 1.5, 255, 210, 150, 255, t)
            fx("ring", s.x, s.y, s.z, 1.6, 255, 200, 140, 210, t)
        elseif s.kind == "polvere" then
            for j = 0, 5 do fx("smoke", s.x + math.cos(j) * t * 1.4, s.y + 0.3 + t * 0.6, s.z + math.sin(j) * t * 1.4, 0.6 + t, 150, 130, 120, 150 * (1 - t) // 1, t) end
        elseif s.kind == "anima" then
            -- Up out of the ground, where one of the dead is called back.
            for j = 0, 9 do
                local o = j * 0.63 + t * 6
                fx("glow", s.x + math.cos(o) * 0.7 * (1 - t), s.y + t * 2.2 * (j / 10 + 0.2), s.z + math.sin(o) * 0.7 * (1 - t), 0.22, 180, 130, 255, 220 * (1 - t) // 1, 0.3)
            end
        elseif s.kind == "morte" then
            for j = 0, 15 do
                local o = j * 0.4 - t * 2
                fx("smoke", s.x + math.cos(o) * (1.2 - t * 0.4), s.y + 0.3 + (j % 6) * 0.45, s.z + math.sin(o) * (1.2 - t * 0.4), 1.1, 16, 14, 22, 220 * (1 - t) // 1, 0.4)
            end
            fx("ring", s.x, s.y + 0.08, s.z, 3.4, 235, 235, 245, 220, t)
        elseif s.kind == "note" then
            fx("ring", s.x, s.y, s.z, 1 + s.a, 255, 200, 110, 200 * (1 - t) // 1, t)
        elseif s.kind == "lampo" then
            -- The glint that says a blow is coming, over the creature that is `a`.
            local x, y, z = core.mob_pos(s.a)
            if x then
                local q = math.sin(math.min(1, t * 1.2) * math.pi)
                fx("glow", x, y + s.b, z, 0.2 + 0.7 * q, 255, 70, 60, 255, 0.2)
                fx("glow", x, y + s.b, z, 0.1 + 0.25 * q, 255, 235, 210, 255, 0.2)
            end
        elseif s.kind == "vapore" then
            -- Steam out of a flue: a: how big.
            for j = 0, 3 do
                local q = math.clamp(t * 1.25 - j * 0.08, 0, 1)
                if q > 0 then
                    fx("smoke", s.x + math.sin(j * 2.6 + s.x) * 0.25 * q * s.a + q * 0.5, s.y + q * 1.9 * s.a, s.z + math.cos(j * 2.6) * 0.25 * q * s.a, (0.25 + q * 0.8) * s.a, 226, 220, 210, 170 * (1 - q) // 1, 0.4)
                end
            end
        elseif s.kind == "sparo" then
            fx("streak", s.x, s.y, s.z, 0.09 * (1 - t), 255, 240, 200, 255 * (1 - t) // 1, 0.3, s.a, s.b, s.c)
            fx("glow", s.x, s.y, s.z, 0.8 * (1 - t), 255, 220, 150, 255, 0.3)
        end
    end
end

return function(pass: string) core.render.pass(pass, 71, draw) end
