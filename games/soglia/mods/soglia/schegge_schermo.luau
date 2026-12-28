--!strict
-- What a player's machine does in a splinter (schegge.luau): the camera that world is played
-- with, the mouse, the light, and all that is not made of blocks or a creature.
local L = require("./layout")
local V = require("./mostra")
local P = require("./schegge_pianta")
local S = {}
local G = L.G + 1
local fx = core.render.fx
local READY = 3.4
local phase, k, since, won, left, hp, coins, ammo = "", 0, 0.0, false, 0, 0.0, 0, 0
local X = 0.0
local full = 150.0
local seen, holds, cool = false, false, 0.0 -- the camera set; the left button down
local put_back = 0.0
local glowing = 0                           -- whose light things are seen by, 0 the battle's own
local rope = false
type Spot = { x: number, y: number, z: number, t: number }
local splashes: { Spot } = {}
local rows: { { z: number, t: number } } = {}
local ghost: { number } = {}
local ghost_t, ghost_mine = 0.0, false
local lap, lap_ghost = 0.0, 0.0
local killed: { [number]: number } = {}
local shots: { { x: number, z: number, vx: number, vz: number, t: number } } = {}
local rays: { { x: number, z: number, far: number, t: number } } = {}
local edge = { x = 0.0, way = 1, t = 0.0, hits = 0, struck = -9.0, at = 0.0 }
local towers: { [number]: number } = {}
local fired: { [number]: number } = {}
local cuts: Spot? = nil
local drunk, empty = -9.0, -9.0
local ids: { [string]: number } = {}
local function model(name: string): number
    local m = ids[name] or 0
    if m == 0 then
        m = core.model_id("soglia:" .. name) or 0
        ids[name] = m
    end
    return m
end
local function plays(): boolean return phase == "gioco" end
function S.on(): boolean return phase ~= "" and phase ~= "taglio" end
function S.name(): string return if k > 0 then P.LIST[k].name else "" end

local function camera()
    seen = true
    if k == P.KART then
        core.view(6.5)
        core.view_free(true, 1.1)
        core.body_model(0, model("buggy"))
    elseif k == P.SPARA then core.top_view_at(X + 0.5, G, 1, 30, 180, 65, 0.5)
    elseif k == P.SALTI then core.side_view(40, 180, 24, 0.5)
    elseif k == P.LANDA then core.iso_view(14, 45, 52, 55, 0.5) end
end
local function eye()
    if not seen then return end
    seen = false
    if k == P.KART then
        core.view_free(false)
        core.view(0)
        core.body_model(0, 0)
    elseif k == P.SPARA then core.top_view_at(X, G, 0, 0)
    elseif k == P.SALTI then core.side_view(0)
    elseif k == P.LANDA then core.iso_view(0) end
    if rope then core.rope(false) end
    rope = false
end
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "sscheggia" then
        if w[2] ~= phase then
            if w[2] == "" then
                eye()
                put_back = 0.5
            elseif w[2] == "taglio" then
                splashes, rows, ghost, killed, shots, rays, towers, fired, cuts = {}, {}, {}, {}, {}, {}, {}, {}, nil
                lap, drunk, empty, edge.hits, edge.struck, holds = 0, -9, -9, 0, -9, false
            elseif w[2] == "via" then full = math.max(1, n(7)) end
        end
        phase, k, since, won, left, hp, coins, ammo = w[2], n(3), n(4), n(5) == 1, n(6), n(7), n(8), n(9)
        X = P.x(math.max(1, k))
    elseif w[1] == "scrolla" then table.insert(rows, { z = n(2), t = V.clock })
    elseif w[1] == "sfantasma" then ghost_t, ghost_mine, ghost = n(2), n(3) == 1, {}
    elseif w[1] == "sorma" then for _, q in string.split(w[2], ",") do table.insert(ghost, tonumber(q) or 0) end
    elseif w[1] == "sgiro" then lap, lap_ghost = n(2), n(3)
    elseif w[1] == "sabbattuto" then killed[n(2)] = V.clock
    elseif w[1] == "scolpo" then table.insert(shots, { x = n(2), z = n(3), vx = n(4), vz = n(5), t = n(6) })
    elseif w[1] == "sraggio" then table.insert(rays, { x = n(2), z = n(3), far = n(4), t = V.clock })
    elseif w[1] == "sbordo" then edge.x, edge.way, edge.t, edge.hits = n(2), n(3), n(4), n(5)
    elseif w[1] == "scolpito" then edge.at, edge.struck, edge.hits = n(2), V.clock, n(3)
    elseif w[1] == "sschizzo" then table.insert(splashes, { x = n(2), y = n(3), z = n(4), t = V.clock })
    elseif w[1] == "spianta" then towers[n(2)] = V.clock
    elseif w[1] == "storre" then fired[n(2)] = V.clock
    elseif w[1] == "sfendente" then cuts = { x = n(2), y = 0, z = n(3), t = V.clock }
    elseif w[1] == "spozione" then drunk = V.clock
    elseif w[1] == "svuoto" then empty = V.clock end
end)
core.event.on("core:input", function(ev)
    if phase == "" or phase == "taglio" then return end
    local a = ev.action :: string
    if a == "mouse_left_up" then holds = false
    elseif a == "mouse_left" and (k == P.SPARA or k == P.LANDA or k == P.TORRI) then
        holds = true
        ev.cancel = true
    elseif a == "mouse_right" then
        if k == P.PARKOUR then
            rope = not rope
            if core.rope(rope) == 0 then rope = false end
        elseif k == P.TORRI or k == P.LANDA then core.net.send(0, "usa") end
        ev.cancel = true
    elseif a == "key_space" then rope = false end
end)
core.event.on("core:tick", function(ev)
    local dt = ev.dt
    cool -= dt
    if holds and cool <= 0 and plays() then
        cool = 0.3
        core.net.send(0, "spara")
    end
    -- What was being ridden puts the camera back a little after it is left: after that.
    if S.on() and not seen and V.t - since > (if phase == "via" then 0.6 else 0) then camera() end
    if glowing > 0 and not V.apart then
        glowing = 0
        core.world_glow(0.30, 0.26, 0.42)
    end
    if put_back > 0 then
        put_back -= dt
        if put_back <= 0 and phase == "" then for q = 5, 8 do core.mist_light(q, 0, 0, 0, 0, 0, 0, 0) end end
    end
    for n = #splashes, 1, -1 do if V.clock - splashes[n].t > 0.7 then table.remove(splashes, n) end end
    for n = #rows, 1, -1 do if V.clock - rows[n].t > 1.6 then table.remove(rows, n) end end
    for n = #shots, 1, -1 do if V.t - shots[n].t > 5 then table.remove(shots, n) end end
    for n = #rays, 1, -1 do if V.clock - rays[n].t > 0.25 then table.remove(rays, n) end end
end)

-- The light: from mostra.luau, in place of the belly's. True if this is where one is.
V.splinter = function(): boolean
    local x = core.player_pos(1)
    local n = if x then P.where(x) else 0
    if n == 0 then
        glowing = 0
        return false
    end
    local s = P.LIST[n]
    local m, l = s.mist, s.lamp
    if glowing ~= n then
        glowing = n
        if n == P.BUIO then core.world_glow(0.10, 0.09, 0.05) else core.world_glow(0.50, 0.47, 0.60) end
    end
    local at = P.x(n)
    core.mist(m[1], m[2], m[3], m[4], L.G - 6, 0.03, 10)
    if n == P.BUIO then
        -- Its lamps come and go; the door's does not.
        local _, _, z = core.player_pos(1)
        local on = if math.sin(V.clock * 23) * math.sin(V.clock * 3.1) > 0.55 then 0.15 else 1
        core.mist_light(1, x :: number, G + 3.2, z, 11, 1.1 * on, 0.95 * on, 0.45 * on)
        local e = P.HALL[#P.HALL]
        core.mist_light(2, at + e[1] + 0.5, G + 2, e[2] + 0.5, 14, 0.5, 1.1, 1.5)
        core.mist_light(3, 0, 0, 0, 0, 0, 0, 0)
        core.mist_light(4, 0, 0, 0, 0, 0, 0, 0)
        return true
    end
    core.mist_light(1, 0, 0, 0, 0, 0, 0, 0)
    if n == P.ARENA then
        core.mist_light(2, at + 0.5, G + 6.5, 0.5, 24, l[1], l[2], l[3])
        core.mist_light(3, at - 9, G + 5, -9, 15, l[1], l[2] * 0.6, l[3] * 0.5)
        core.mist_light(4, at + 9, G + 5, 9, 15, l[1], l[2] * 0.6, l[3] * 0.5)
        return true
    end
    core.mist_light(2, at, G + 60, 20, 130, l[1], l[2], l[3])
    core.mist_light(3, at - 60, G + 70, -20, 140, l[1] * 0.6, l[2] * 0.6, l[3] * 0.8)
    -- From under it, but where the camera looks down.
    if n == P.SPARA or n == P.LANDA then core.mist_light(4, 0, 0, 0, 0, 0, 0, 0) else core.mist_light(4, at + 30, G - 26, -20, 70, 0.8, 0.35, 1.6) end
    return true
end

local PLATE = { { 58, 42, 84 }, { 30, 22, 44 }, { 150, 78, 230 } }
local function flesh(x: number, y: number, z: number, w: number, h: number, d: number, n: number, a: number?)
    local c = PLATE[n % 3 + 1]
    core.render.box(x, y, z, w, h, d, c[1], c[2], c[3], a or 255)
end
-- A cube of the enemy with its core in the middle of a face.
local function cube(x: number, y: number, z: number, s: number, n: number)
    flesh(x, y, z, s, s, s, n % 2)
    core.render.box(x, y, z, s * 0.42, s * 1.06, s * 1.06, 150, 78, 230, 255)
    core.render.box(x, y, z, s * 0.34, s * 1.12, s * 0.34, 255, 206, 96, 255)
end
local function prize(x: number, y: number, z: number)
    local t = V.clock
    core.render.box(x, y + math.sin(t * 2) * 0.15, z, 0.7, 0.7, 0.7, 255, 214, 110, 255)
    fx("glow", x, y, z, 2.6, 255, 200, 90, 210, 0.3)
    fx("ring", x, y - 0.9, z, 2.4, 255, 214, 120, 200, t * 0.7 % 1)
end
local DRAWS: { (u: number) -> () } = {
    function(_)
        prize(X + 0.5, G + 1.4, P.GOAL + 0.5)
        for _, r in rows do
            local u = V.clock - r.t
            for x = -2, 2 do
                local late = math.max(0, u - (x * 7 % 5) * 0.04)
                core.render.box(X + x + 0.5, G - 0.5 - 9 * late * late, r.z + 0.5, 0.96, 0.96, 0.96, 120, 132, 150, 255 * math.clamp(1.6 - u, 0, 1) // 1)
            end
        end
        -- Where the rope holds.
        for q = 0, 3 do
            local a = V.clock * 1.5 + q * math.pi / 2
            core.render.box(X + 0.5 + math.cos(a) * 1.4, G + 11.7, -19.5 + math.sin(a) * 1.4, 0.3, 0.1, 0.3, 255, 214, 110, 255)
        end
        fx("glow", X + 0.5, G + 11.6, -19.5, 2.2, 255, 200, 90, 170, 0.3)
    end,
    function(u)
        local t = if phase == "gioco" then u else 0
        local gx, gz, yaw
        if ghost_mine and #ghost >= 4 then
            local n = #ghost // 2
            local f = math.clamp(t / 0.5, 0, n - 1.001)
            local i = math.floor(f)
            f -= i
            local ax, az, bx, bz = ghost[i * 2 + 1], ghost[i * 2 + 2], ghost[i * 2 + 3], ghost[i * 2 + 4]
            gx, gz = ax + (bx - ax) * f, az + (bz - az) * f
            yaw = if math.abs(bx - ax) + math.abs(bz - az) > 0.05 then math.atan2(ax - bx, az - bz) else 0
        else
            local x, z, dx, dz = P.round(-0.018 + math.max(0, t - 0.8) / (ghost_t - 0.8) * 1.018)
            gx, gz, yaw = x, z, math.atan2(-dx, -dz)
        end
        if t < ghost_t + 1 then core.render.model(model("buggy"), X + gx, G, gz, yaw, 1, 0, 0, 0, 120, nil, "idle", V.clock) end
        -- The line, and arrows along the bends.
        for q = -4, 4 do core.render.box(X + 25 + q, G + 5, -0.5, 0.9, 0.5, 0.3, if q % 2 == 0 then 240 else 30, if q % 2 == 0 then 240 else 26, if q % 2 == 0 then 250 else 40, 255) end
        for _, side in { -5.6, 5.6 } do core.render.box(X + 25.5 + side, G + 2.5, -0.5, 0.35, 5, 0.35, 90, 60, 150, 255) end
        for q = 0, 23 do
            local x, z, dx, dz = P.round(q / 24)
            local lit = (V.clock * 6 - q) % 24 < 3
            core.render.box(X + x + dz * 5.6, G + 1.4, z - dx * 5.6, 0.4, 0.5, 0.4, if lit then 255 else 150, if lit then 200 else 78, if lit then 90 else 230, 255)
        end
    end,
    function(u)
        local t = if phase == "gioco" then u else 0
        for n = 0, 26 do
            local wave, i = n // 9, n % 9
            local from = 0.5 + wave * 9.5 + (if wave == 0 then math.abs(i - 4) * 0.45 elseif wave == 1 then i * 0.75 else i // 3 * 1.8)
            if t < from or phase ~= "gioco" then continue end
            local x0 = if wave == 0 then (i - 4) * 2.3 elseif wave == 1 then (if i % 2 == 0 then -5 else 5) else (i % 3 - 1) * 7
            local amp = if wave == 1 then 4.5 elseif wave == 2 then 2.6 else 0
            local v = t - from
            local gone = killed[n + 1]
            if gone then v -= V.clock - gone end
            local x, z = x0 + math.sin(v * 1.5 + i * 0.7) * amp, 19 - v * 4.6
            if z < -19 then continue end
            if gone then
                local q = (V.clock - gone) / 0.6
                if q < 1 then
                    fx("sparks", X + x, G + 1, z, 3, 255, 200, 110, 255, q)
                    fx("ring", X + x, G + 1, z, 3.4, 214, 130, 255, 255, q)
                end
            else cube(X + x, G + 0.95 + math.sin(V.clock * 4 + n) * 0.1, z, if wave == 2 then 1.9 else 1.6, n) end
        end
        for _, b in shots do
            local v = V.t - b.t
            local x, z = X + b.x + b.vx * v, b.z + b.vz * v
            core.render.box(x, G + 1, z, 0.5, 0.5, 0.5, 255, 80, 60, 255)
            fx("glow", x, G + 1, z, 1.1, 255, 80, 60, 220, 0.3)
        end
        for _, r in rays do fx("beam", X + r.x, G + 1, r.z + 0.6, 0.14, 150, 214, 255, 255, (V.clock - r.t) / 0.25, X + r.x, G + 1, r.z + r.far) end
        -- Wings, for whoever flies.
        local px, _, pz = core.player_pos(1)
        if px then
            for _, s in { -1, 1 } do
                core.render.box(px + s * 0.85, G + 0.9, pz - 0.1, 0.9, 0.14, 0.7, 86, 200, 240, 255)
                core.render.box(px + s * 1.35, G + 0.9, pz + 0.35, 0.2, 0.2, 1.1, 236, 240, 255, 255)
                fx("jet", px + s * 0.6, G + 0.8, pz - 0.7, 0.35, 120, 214, 255, 255, 0.5, px + s * 0.6, G + 0.8, pz - 1.9 - math.sin(V.clock * 40) * 0.2)
            end
        end
        -- The stars go down under it.
        for q = 0, 39 do
            local x, z = q * 37 % 60 - 30, 26 - (q * 13.7 + V.clock * (7 + q % 5 * 3)) % 56
            core.render.box(X + x, G - 7 - q % 4 * 3, z, 0.18, 0.05, 0.9, 170, 160, 255, 200)
        end
    end,
    function(_)
        local wait = edge.t - V.t
        local x = edge.x
        if phase == "gioco" and wait <= 0 then x += edge.way * (3.6 + 1.9 * edge.hits) * -wait end
        x = math.clamp(x, -17.5, 17.5)
        local a = if wait > 0 and edge.hits > 0 then math.clamp(1 - wait / 1.3, 0, 1) else 1
        -- Three nodes high, and as thin as a sheet.
        for j = 0, 9 do
            flesh(X + x + 0.5, G + 0.155 + j * 0.31, 0.5, 0.16, 0.3, 1.4, j, 255 * a // 1)
        end
        core.render.box(X + x + 0.5, G + 3.16, 0.5, 0.24, 0.16, 1.4, 255, 206, 96, 255 * a // 1)
        fx("glow", X + x + 0.5, G + 3.2, 1.3, 1.1, 255, 200, 90, 200 * a // 1, 0.3)
        local q = (V.clock - edge.struck) / 0.8
        if q < 1 then
            fx("ring", X + edge.at + 0.5, G + 3, 2, 5, 255, 214, 120, 255, q)
            for n = 0, 11 do core.render.box(X + edge.at + 0.5 + (n % 4 - 1.5) * q * 4, G + 0.3 + n * 0.26 - q * q * 3 + q * 2, 0.5, 0.3, 0.3, 0.3, 150, 78, 230, 255 * (1 - q) // 1) end
        end
    end,
    function(_) end,
    function(u)
        local e = P.WAY[#P.WAY]
        local t = V.clock
        for q = 0, 4 do
            local h, w = 0.4 + q * 0.62, 1.5 - math.abs(q - 1.5) * 0.42
            core.render.box(X + e[1] + 0.5, G + h, e[2] + 0.5, w, 0.62, w, 90 + q * 20, 205, 255, 235)
        end
        fx("glow", X + e[1] + 0.5, G + 1.6, e[2] + 0.5, 4, 110, 210, 255, 170, 0.3)
        local d = if phase == "gioco" then u * 2.1 elseif phase == "fine" and not won then P.WALK else 0
        local x, z = P.along(P.WAY, d)
        local y = G + 1.7 + math.sin(t * 5) * 0.14
        if hp > 0 or phase == "via" then
            core.render.box(X + x + 0.5, y, z + 0.5, 1.25, 1.25, 1.25, 255, 206, 96, 255)
            fx("glow", X + x + 0.5, y, z + 0.5, 3.2, 255, 190, 80, 190, 0.3)
            -- Its shell, a piece less for every sixth of it that is gone.
            local n = math.ceil(12 * math.clamp(hp / full, 0, 1))
            for q = 0, n - 1 do
                local a = q * 2.4 + t * 0.7
                local up = (q % 4 - 1.5) * 0.7
                flesh(X + x + 0.5 + math.cos(a) * 1.4, y + up, z + 0.5 + math.sin(a) * 1.4, 0.72, 0.72, 0.72, q)
            end
            for _, s in { -1, 1 } do core.render.box(X + x + 0.5 + s * 0.45, G + 0.35, z + 0.5 + math.sin(t * 7 + s) * 0.4, 0.35, 0.75, 0.35, 30, 22, 44, 255) end
        elseif phase == "fine" and V.t - since < 1 then fx("sparks", X + x, y, z, 7, 255, 200, 90, 255, V.t - since) end
        for n, q in P.PADS do
            local px, pz = X + q[1] + 0.5, q[2] + 0.5
            local up = towers[n]
            if up == nil then
                if coins > 0 then
                    core.render.box(px, G + 1 + math.sin(t * 3 + n) * 0.15, pz, 0.35, 0.35, 0.35, 255, 214, 110, 255)
                    fx("ring", px, G + 0.1, pz, 2.4, 255, 214, 120, 190, (t * 0.6 + n * 0.2) % 1)
                end
                continue
            end
            local ex, _, ez = core.render.eye()
            if ex and ez and math.abs(ex - px) < 1.1 and math.abs(ez - pz) < 1.1 then continue end
            local grow = math.clamp((t - up) / 0.5, 0, 1)
            for h = 0, 2 do core.render.box(px, G + (0.4 + h * 0.8) * grow, pz, 1.5 - h * 0.3, 0.78 * grow, 1.5 - h * 0.3, if h % 2 == 0 then 96 else 132, if h % 2 == 0 then 104 else 140, if h % 2 == 0 then 124 else 160, 255) end
            local yaw = math.atan2(px - X - x - 0.5, pz - z - 0.5)
            core.render.model(model("mg"), px, G + 2.45 * grow, pz, yaw, 1.4, 0, 0, 0, 255, nil, "idle", 0)
            local f = t - (fired[n] or -9)
            if f < 0.18 then
                fx("beam", px, G + 2.9, pz, 0.08, 255, 214, 120, 255, f / 0.18, X + x + 0.5, y, z + 0.5)
                fx("sparks", X + x + 0.5, y, z + 0.5, 1.4, 255, 214, 120, 255, f / 0.18)
            end
        end
    end,
    function(_)
        local c = cuts
        if c and V.clock - c.t < 0.3 then
            local u = (V.clock - c.t) / 0.3
            for q = 0, 15 do
                local a = -u * 6.3 + q * 0.12
                core.render.box(X + c.x + math.cos(a) * 2.2, G + 1, c.z + math.sin(a) * 2.2, 0.45, 0.08, 0.45, 226, 236, 255, 235 - q * 14)
            end
        end
        if V.clock - drunk < 1 then
            local x, y, z = core.player_pos(1)
            if x then fx("ring", x, y + 0.2, z, 4, 255, 90, 120, 255, V.clock - drunk) end
        end
    end,
    function(u)
        local e = P.HALL[#P.HALL]
        prize(X + e[1] + 0.5, G + 1.6, e[2] + 1.5)
        -- What comes behind: it fills the corridor, a little after where it is.
        if phase ~= "gioco" or hp < -1 then return end
        local sx, sz = P.along(P.HALL, math.max(0, hp - 1.5))
        for n = 0, 26 do
            local a, b, c = n % 3 - 1, n // 3 % 3, n // 9 - 1
            local s = 0.95 + math.sin(u * 6 + n * 1.7) * 0.14
            flesh(X + sx + 0.5 + a, G + 0.5 + b * 1.25, sz + 0.5 + c, s, s * 1.15, s, if n % 6 == 0 then 2 else n % 2)
        end
    end,
}
core.render.pass("soglia:schegge", 105, function()
    if not S.on() or k == 0 then return end
    DRAWS[k](V.t - since)
    for _, s in splashes do fx("sparks", s.x, s.y, s.z, 2.6, 190, 120, 255, 255, (V.clock - s.t) / 0.7) end
end)

local RULES = {
    "Il pavimento cade: corri. Poi i muri, e il tasto destro lancia la corda alla trave",
    "Un giro solo: arriva prima del fantasma",
    "A D W S per muoverti, tasto sinistro per sparare: abbattine 18",
    "Di lato è sottile come una linea: saltagli tre volte sul bordo",
    "Dieci Scarti, quattordici colpi. Finiti quelli, resta la spada",
    "Tasto destro sulle basi: costruisci le torri. Il nocciolo non deve arrivare al cristallo",
    "Un'orda e una pozione sola: tasto sinistro colpisce tutto intorno, tasto destro beve",
    "Questo portale è cucito male. Cammina verso la luce, e non farti raggiungere",
}
function S.hint(): string
    if k == 0 then return "" end
    if phase == "via" then return RULES[k] end
    if phase == "fine" then return "" end
    if k == P.PARKOUR then return if rope then "Lasciati andare quando sei in avanti: salto" else "Corri. In aria, contro un muro, continua a correre"
    elseif k == P.KART then return if ghost_mine then "Batti il tuo giro migliore" else "Batti il fantasma"
    elseif k == P.SPARA then return "Abbattine 18, e schiva il rosso"
    elseif k == P.SALTI then return "Saltagli sul bordo d'oro"
    elseif k == P.ARENA then return if V.clock - empty < 2 then "Scarico! Passa alla spada" else "Fai contare ogni colpo"
    elseif k == P.TORRI then return if coins > 0 then "Tasto destro vicino a una base: una torre" else "Spara al nocciolo anche tu"
    elseif k == P.LANDA then return if ammo > 0 then "Tasto destro: la pozione" else "La pozione è finita: resisti"
    end
    return "Verso la luce"
end
core.hud.pass("soglia:schegge", 94, function()
    if phase == "" then return end
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    local function word(x: number, y: number, text: string, size: number, r: number, g: number, b: number, a: number)
        core.hud.text(x + 0.0015 * wide, y + 0.002, text, size, 1, 0, 0, 0, a * 0.75 // 1)
        core.hud.text(x, y, text, size, 1, r, g, b, a)
    end
    local u = V.t - since
    if phase == "taglio" then
        -- The picture comes apart in strips, and each goes its own way into the dark.
        local q = math.clamp(u / 1.5, 0, 1)
        for n = 0, 11 do
            local late = math.clamp(q * 1.7 - (n * 5 % 12) / 12 * 0.7, 0, 1)
            if late <= 0 then continue end
            local h = 1 / 12
            local w = 4 * late * late
            core.hud.rect(if n % 2 == 0 then -1.5 + w / 2 else 2.5 - w / 2, (n + 0.5) * h, w, h * 1.02, if n % 3 == 0 then 58 else 14, if n % 3 == 0 then 38 else 8, if n % 3 == 0 then 96 else 24, 255)
        end
        word(0.5, 0.45, "Il taglio scivola", 0.05, 226, 200, 255, 255 * math.clamp(q * 3, 0, 1) // 1)
        return
    end
    if phase == "via" then
        local n = math.ceil(READY - 0.4 - u)
        if n >= 1 and n <= 3 then word(0.5, 0.40, tostring(n), 0.09, 255, 214, 110, 255) end
        return
    end
    if phase == "fine" then
        word(0.5, 0.36, if won then "Superata" else "Perduta", 0.07, if won then 255 else 200, if won then 214 else 150, if won then 110 else 220, 255)
        if k == P.KART and lap > 0 then word(0.5, 0.46, string.format("%.1f s  /  %.1f s", lap, lap_ghost), 0.032, 236, 230, 255, 255) end
        return
    end
    -- What is left of the time, and what there is to count.
    local s = math.max(0, P.LIST[k].secs - u)
    local f = s / P.LIST[k].secs
    core.hud.rect(0.5, 0.083, 0.364, 0.010, 10, 6, 18, 190)
    core.hud.rect(0.5 - 0.18 * (1 - f) * wide, 0.083, 0.36 * f, 0.006, 140, 214, 255, 245)
    local text = ""
    if k == P.KART then text = string.format("%.1f s  /  %.1f s", u, ghost_t)
    elseif k == P.SPARA then text = string.format("%d / 18", 27 - left)
    elseif k == P.SALTI then text = string.format("%d / 3", edge.hits)
    elseif k == P.ARENA or k == P.LANDA then text = string.format("× %d", left) end
    if text ~= "" then word(0.5, 0.135, text, 0.03, 255, 236, 200, 255) end
    if k == P.ARENA then
        for n = 1, 14 do core.hud.rect(0.5 + (n - 7.5) * 0.016 * wide, 0.168, 0.009, 0.022, if n <= ammo then 255 else 60, if n <= ammo then 206 else 48, if n <= ammo then 96 else 80, 245) end
    elseif k == P.TORRI then
        for n = 1, coins do core.hud.rect(0.5 + (n - (coins + 1) / 2) * 0.03 * wide, 0.140, 0.018, 0.022, 255, 206, 96, 250) end
    end
end)
return S
