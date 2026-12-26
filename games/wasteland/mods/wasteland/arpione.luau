--!strict
-- The harpoon on the buggy's roof. It fires whenever its driver says so:
-- whoever has something of their own to be hooked is asked first (M.first: the
-- chase after Tobia, the Road Eater, the race); then it takes the enemy nearest
-- to where the buggy points, whichever way they stand (W.prey: each kind says
-- who of its own can be taken, and how); with nobody there it goes out as far
-- as its rope and comes back.
--
-- Whoever it takes is hauled in and dragged behind the buggy, and every metre
-- of ground costs them, down to the last. Up to three at a time, one behind the
-- other. Standing still drags nobody: after a while they work the point out.
-- corsa.luau draws the gun, the ropes, and the mark on whoever would be taken.
local L = require("./layout")
local W = require("./banda")
local C = require("./cose")
local B = require("./buggy")
local M = {}

-- fn(player): whether the shot was for them, and has been fired.
M.first = {} :: { (number) -> boolean }
local FAR, EVERY, MOST = 28, 1.1, 3
local KILLS = 70                 -- metres of ground that finish the hardiest
local BEHIND, APART = 5.2, 2.2   -- how far back the first is dragged, and each further one

type Haul = { p: number, id: number, c: W.Catch, x: number, y: number, z: number, vy: number, len: number, still: number, dust: number, slam: number }
local hauls: { Haul } = {}
local cool: { [number]: number } = {}
local taught: { [number]: boolean } = {}

-- Where a driver's mouse aims, from their camera (corsa.luau): nobody there, and the gun chooses by itself.
type Aim = { x: number, y: number, z: number, dx: number, dy: number, dz: number, t: number }
local aim: { [number]: Aim } = {}
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    if w[1] ~= "punto" then return end
    local p = ev.player :: number
    aim[p] = nil
    local n: { number } = {}
    for i = 2, 7 do
        local v = tonumber(w[i])
        if v == nil or v ~= v or math.abs(v) > 1e5 then return end
        table.insert(n, v)
    end
    local x, y, z = core.player_pos(p)
    local long = math.sqrt(n[4] ^ 2 + n[5] ^ 2 + n[6] ^ 2)
    if x == nil or y == nil or z == nil or long < 0.5 or (n[1] - x) ^ 2 + (n[2] - y) ^ 2 + (n[3] - z) ^ 2 > 24 * 24 then return end
    aim[p] = { x = n[1] - x, y = n[2] - y, z = n[3] - z, dx = n[4] / long, dy = n[5] / long, dz = n[6] / long, t = W.clock }
end)
-- How far off the crosshair that point is, for that player: 0 on it, 1 as far as it may be, more is out.
-- Nothing when nobody is aiming.
function M.off(p: number, ax: number, ay: number, az: number, loose: number?): number?
    local a = aim[p]
    local x, y, z = core.player_pos(p)
    if a == nil or W.clock - a.t > 1 or x == nil or y == nil or z == nil then return nil end
    local dx, dy, dz = ax - x - a.x, ay - y - a.y, az - z - a.z
    local along = dx * a.dx + dy * a.dy + dz * a.dz
    if along < 1 then return 99 end
    local out = math.sqrt(math.max(0, dx * dx + dy * dy + dz * dz - along * along))
    return out / ((1.1 + along * 0.07) * (loose or 1))
end
-- Whether that player would hit it: they aim at it, or do not aim at all.
function M.on(p: number, ax: number, ay: number, az: number, loose: number?): boolean
    return (M.off(p, ax, ay, az, loose) or 0) <= 1
end

local function hauled(id: number): boolean
    for _, h in hauls do if h.id == id then return true end end
    return false
end
local function has(p: number): number
    local n = 0
    for _, h in hauls do if h.p == p then n += 1 end end
    return n
end

type Seen = { id: number, up: number, far: number, grab: (number) -> W.Catch?, x: number, y: number, z: number }
-- Whom it would take now.
local function aims(p: number): Seen?
    local x, y, z = core.player_pos(p)
    local lx, _, lz = core.player_look(p)
    if x == nil or y == nil or z == nil or lx == nil or lz == nil then return nil end
    local flat = math.max(math.sqrt(lx * lx + lz * lz), 0.01)
    local list: { Seen } = {}
    local function offer(id: number, up: number, grab: (number) -> W.Catch?)
        local ax, ay, az = core.mob_pos(id)
        if ax == nil or ay == nil or az == nil or hauled(id) or core.mob_life(id) == nil then return end
        local dx, dz = ax - x, az - z
        local d = math.sqrt(dx * dx + dz * dz)
        local ahead = (dx * lx + dz * lz) / (math.max(d, 0.1) * flat)
        if d > FAR or math.abs(ay - y) > 14 then return end
        local off = M.off(p, ax, ay + up, az)
        if off == nil and d > 6 and ahead < -0.2 or off and off > 1 then return end
        table.insert(list, { id = id, up = up, far = if off then off * 10 + d * 0.1 else d * (1.6 - 0.6 * ahead), grab = grab, x = ax, y = ay + up, z = az })
    end
    for _, fn in W.prey do fn(offer) end
    table.sort(list, function(a: Seen, b: Seen): boolean return a.far < b.far end)
    for i, s in list do
        if i > 5 then break end
        if W.open(x, y + 1.9, z, s.x, s.y, s.z) then return s end
    end
    return nil
end

local function fires(p: number)
    if B.driving[p] == nil or W.clock < (cool[p] or 0) then return end
    local x, y, z = core.player_pos(p)
    local lx, _, lz = core.player_look(p)
    if x == nil or y == nil or z == nil or lx == nil or lz == nil then return end
    cool[p] = W.clock + EVERY
    for _, fn in M.first do if fn(p) then return end end
    local s = if has(p) < MOST then aims(p) else nil
    if s == nil then
        -- As far as there is nothing in the way, and back.
        local flat = math.max(math.sqrt(lx * lx + lz * lz), 0.01)
        local dx, dy, dz = lx / flat, 0.0, lz / flat
        local a = aim[p]
        if a and W.clock - a.t <= 1 then
            -- At what is under the crosshair, from the roof.
            local from = math.sqrt(a.x * a.x + a.y * a.y + a.z * a.z) + 1.5
            local cx, cy, cz = x + a.x + a.dx * from, y + a.y + a.dy * from, z + a.z + a.dz * from
            local _, _, _, seen = core.raycast(cx, cy, cz, a.dx, a.dy, a.dz, 26)
            local go = seen or 26
            dx, dy, dz = cx + a.dx * go - x, cy + a.dy * go - y - 1.9, cz + a.dz * go - z
            local long = math.max(math.sqrt(dx * dx + dy * dy + dz * dz), 0.1)
            dx, dy, dz = dx / long, dy / long, dz / long
        end
        local _, _, _, wall = core.raycast(x, y + 1.9, z, dx, dy, dz, 24)
        local far = math.max(2, (wall or 24) - 0.4)
        B.shot(p, x + dx * far, y + (if dy == 0 then 1.5 else 1.9 + dy * far), z + dz * far, "no")
        return
    end
    B.shot(p, s.x, s.y, s.z, "preso")
    W.sound("arpione_prende", s.x, s.y - 1.2, s.z)
    C.burst("scoppio", s.x, s.y, s.z)
    local c = s.grab(p)
    if c == nil then return end
    local d = math.sqrt((s.x - x) ^ 2 + (s.z - z) ^ 2)
    table.insert(hauls, { p = p, id = s.id, c = c, x = s.x, y = s.y - s.up, z = s.z, vy = 0, len = d, still = 0, dust = 0, slam = 0 })
    core.net.send(p, `traina\t{s.id}\t1`)
    c.hurts(c.whole * 0.1)
    if not taught[p] then
        taught[p] = true
        core.net.send(p, "grida\tPreso. Adesso corri: ogni metro di strada gli costa.")
    end
end
core.event.on("core:net_message", function(ev) if ev.text == "arpione" then fires(ev.player :: number) end end)

local function done(h: Haul, dead: boolean)
    core.net.send(h.p, `traina\t{h.id}\t0`)
    if dead then
        C.burst("polvere", h.x, h.y, h.z)
        W.sound("lamiera_urto", h.x, h.y, h.z)
    else
        h.c.lets()
        W.sound("corda_strappa", h.x, h.y, h.z)
    end
end

-- One tick of it: false, it is over.
local function drags(h: Haul, behind: number, dt: number): boolean
    if core.mob_life(h.id) == nil or h.c.over() then
        done(h, true)
        return false
    end
    local x, y, z = core.player_pos(h.p)
    if x == nil or y == nil or z == nil or B.driving[h.p] == nil or L.calm(x, z) then
        done(h, false)
        return false
    end
    h.len = math.max(BEHIND + APART * (behind - 1), h.len - 14 * dt)
    local dx, dz = h.x - x, h.z - z
    local d = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
    if d > 60 then
        done(h, false)
        return false
    end
    local nx, nz = h.x, h.z
    if d > h.len then
        local go = math.min(d - h.len, 40 * dt)
        nx, nz = h.x - dx / d * go, h.z - dz / d * go
    end
    local gone = math.sqrt((nx - h.x) ^ 2 + (nz - h.z) ^ 2)
    local ground = W.floor(nx, h.y, nz) or W.floor(nx, y, nz)
    h.slam -= dt
    if ground and ground - h.y > 1.7 or ground == nil and h.y <= y + 1 then
        -- Against something: over it, and the worse for it.
        if h.slam <= 0 then
            h.slam = 0.7
            C.burst("scoppio", nx, h.y + 0.8, nz)
            W.sound("lamiera_urto", nx, h.y, nz)
            h.c.hurts(h.c.whole * 0.12)
        end
        h.y = math.max(h.y, ground or y)
        h.vy = 0
    else
        local low = ground or y
        h.vy -= 26 * dt
        h.y += h.vy * dt
        if h.y <= low then
            local hard = h.vy < -9
            h.y = low
            h.vy = if gone / dt > 9 and math.random() < 0.09 then 3.2 else 0
            if hard then
                C.burst("polvere", nx, low, nz)
                h.c.hurts(h.c.whole * 0.15)
            end
        end
    end
    h.x, h.z = nx, nz
    core.mob_place(h.id, h.x, h.y, h.z)
    core.mob_face(h.id, x, z)
    h.still = if gone > 1.5 * dt then 0 else h.still + dt
    if h.still > 6 then
        core.net.send(h.p, "grida\tDa fermi non si trascina nessuno: si è liberato.")
        done(h, false)
        return false
    end
    h.dust += gone
    if h.dust > 3.5 then
        h.dust = 0
        C.burst("polvere", h.x, h.y, h.z)
    end
    if gone > 0 then h.c.hurts(gone * h.c.whole / KILLS) end
    return true
end

local tells = 0.0
local told: { [number]: string } = {}
table.insert(W.steps, function(dt: number)
    local n: { [number]: number } = {}
    for i = #hauls, 1, -1 do n[hauls[i].p] = (n[hauls[i].p] or 0) + 1 end
    for i = #hauls, 1, -1 do
        local h = hauls[i]
        local behind = n[h.p]
        n[h.p] -= 1
        if not drags(h, behind, dt) then table.remove(hauls, i) end
    end
    tells -= dt
    local look = tells <= 0
    if look then tells = 0.15 end
    for p in B.driving do
        -- How the buggy sits, for the gun on its roof.
        local pitch, roll, dx, dy, dz = core.player_tilt(p)
        if pitch then core.net.send(p, string.format("assetto\t%.3f\t%.3f\t%.2f\t%.2f\t%.2f", pitch, roll, dx, dy, dz)) end
        if not look then continue end
        local s = if has(p) < MOST then aims(p) else nil
        local text = if s then string.format("mira\t%d\t%.1f", s.id, s.up) else "mira\t0\t0"
        if told[p] ~= text then
            told[p] = text
            core.net.send(p, text)
        end
    end
    for p in told do if B.driving[p] == nil then told[p], aim[p] = nil, nil end end
end)
return M
