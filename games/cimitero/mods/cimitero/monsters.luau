--!strict
-- The dead that fight, all in cubes (tools/creatures_sposi.py):
--   scheletro      a dead man in his burial suit; two or three at a time, wherever somebody goes
--   scudiero       behind a coffin's lid: slower, sturdy
--   spettro        an empty shroud that comes through the walls, and draws back once it has touched somebody
--   novelli        a dead pair that waltzes; first met alone on the avenue (novelli.luau)
--   prefiche, portatori    among the mausoleums (prefiche.luau, portatori.luau)
--   cerimoniere, campanaro in the cathedral (cerimoniere.luau, campanaro.luau)
--   velo           in the crypts, for the Novelli to wear (velo.luau)
--   gargoyle       from the cathedral's towers: hovers and throws stones
--   sposa di pietra  a statue that walks only while nobody looks at her
-- The first two are moved by lottatori.luau, the gargoyle by the engine, the rest from here.
local L = require("./layout")
local F = require("./lottatori")
local N = require("./novelli")
local A = require("./conta")
local M = {}

local function kind(name: string, health: number, speed: number, fight: string, damage: number, reach: number, every: number,
                    shot: number?, hover: number?, spawn_on: string?)
    core.register_mob("cimitero:" .. name, core.register_model("cimitero:" .. name, name .. ".gltf"), health, speed, fight, damage,
                      reach, every, if name == "scheletro" then "mobs:bone" else "", 1, shot, false, hover, false, spawn_on)
end
local NEVER = "mod:never"
local SASSO = core.register_model("cimitero:sasso", "sasso.gltf")
kind("scheletro", 22, 3.6, "worker", 0, 1, 1)
kind("scudiero", 40, 2.6, "worker", 0, 1, 1)
kind("gargoyle", 26, 3.0, "archer", 4, 20, 2.6, SASSO, 5, NEVER)
kind("spettro", 14, 2.4, "worker", 0, 1, 1)
kind("sposa_pietra", 60, 5.2, "worker", 0, 1, 1)
-- Nobody comes out of the dark by themselves here: whatever would is a gargoyle, which has nowhere to.
for _, m in { "mobs:zombie", "mobs:skeleton", "mobs:runner" } do core.mob_share(m, 1e-9) end
core.mob_share("cimitero:gargoyle", 1)
for _, m in { "scheletro", "scudiero" } do core.mob_voice("cimitero:" .. m, "mobs:skeleton") end

-- The nearest player to a place within r, whether they may be hurt or not.
local function nearest(x: number, y: number, z: number, r: number): (number?, number)
    local best: number?, far = nil, r
    for _, p in core.players() do
        local px, py, pz = core.player_pos(p)
        if px then
            local d = math.sqrt((px - x) ^ 2 + (py - y) ^ 2 + (pz - z) ^ 2)
            if d < far then best, far = p, d end
        end
    end
    return best, far
end

-- ------------------------------------------------------------ the spectres
type Ghost = { id: number, x: number, y: number, z: number, away: number, blows: number, t: number, hunts: number }
local ghosts: { Ghost } = {}
-- A blow of one of these: the damage, and which way it comes. duello.luau says whether it reaches.
local reaches: (number, number, number, number) -> boolean = function(p, damage) return core.damage(p, damage) ~= nil end
function M.on_blow(fn: (number, number, number, number) -> boolean) reaches = fn end

function M.ghost(x: number, y: number, z: number): number
    local id = core.spawn_mob("cimitero:spettro", x, y, z)
    A.born(id)
    if id ~= 0 then table.insert(ghosts, { id = id, x = x, y = y, z = z, away = 0, blows = 0, t = math.random() * 9, hunts = 0 }) end
    return id
end

local function ghosts_move(dt: number)
    for i = #ghosts, 1, -1 do
        local g = ghosts[i]
        if core.mob_life(g.id) == nil then
            table.remove(ghosts, i)
            continue
        end
        g.t += dt
        local p, far = nearest(g.x, g.y, g.z, 70)
        if p == nil then
            A.left(g.id)
            core.mob_remove(g.id)
            table.remove(ghosts, i)
            continue
        end
        local px, py, pz = core.player_pos(p)
        if px == nil then continue end
        local blows = core.mob_blows(g.id)
        if blows > g.blows then g.blows, g.away = blows, 0.9 end
        local dx, dz = px - g.x, pz - g.z
        local d = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
        local speed = 0.0
        if g.away > 0 then
            g.away -= dt
            speed = -4.0
        elseif far < 50 then
            speed = 2.6
            g.hunts += dt
            if d < 1.15 and math.abs(py - g.y) < 1.8 then
                reaches(p, 3, dx / d, dz / d)
                core.play_sound("cimitero:spettro_attack", g.x, g.y + 1, g.z)
                g.away = 2.0
            end
        end
        -- Sideways a little as it comes, and up and down on the air.
        local side = math.sin(g.t * 1.3) * 1.1
        g.x += (dx / d * speed - dz / d * side) * dt
        g.z += (dz / d * speed + dx / d * side) * dt
        g.y += math.clamp(py + 0.25 + math.sin(g.t * 2) * 0.2 - g.y, -2 * dt, 2 * dt)
        core.mob_place(g.id, g.x, g.y, g.z)
        core.mob_face(g.id, px, pz)
    end
end

-- ------------------------------------------------------------ the stone brides
type Bride = { id: number, home: { x: number, z: number }, place: string, walks: boolean, rests: number }
local brides: { Bride } = {}
for i, h in L.BRIDES do
    A.meets("sposa" .. i, { { 0, "sposa_pietra" } })
    table.insert(brides, { id = 0, home = h, place = "sposa" .. i, walks = false, rests = 0 })
end

local function looked_at(x: number, y: number, z: number): boolean
    for _, p in core.players() do
        local px, py, pz = core.player_pos(p)
        local lx, ly, lz = core.player_look(p)
        if px == nil or lx == nil then continue end
        local ey = py + 1.5
        local dx, dy, dz = x - px, y + 1.1 - ey, z - pz
        local d = math.sqrt(dx * dx + dy * dy + dz * dz)
        if d > 60 then continue end
        if d < 0.6 then return true end
        dx, dy, dz = dx / d, dy / d, dz / d
        if dx * lx + dy * ly + dz * lz < 0.6 then continue end
        local _, _, _, wall = core.raycast(px, ey, pz, dx, dy, dz, d)
        if wall == nil or wall > d - 1 then return true end
    end
    return false
end

-- They stand where they are for that long: not even they come between somebody and a soul that goes home (anime.luau).
local hush = 0.0
function M.hush(seconds: number) hush = math.max(hush, seconds) end

local function brides_move(dt: number)
    hush = math.max(0, hush - dt)
    for _, b in brides do
        local hx, hy, hz = b.home.x + 0.5, L.G + 1, b.home.z + 0.5
        if b.id ~= 0 and core.mob_life(b.id) == nil then b.id = 0 end
        if b.id == 0 then
            local waits = A.next(b.place, 0)
            if waits and nearest(hx, hy, hz, 44) and not looked_at(hx, hy, hz) then
                A.brings(waits, function(what)
                    b.id = core.spawn_mob("cimitero:" .. what, hx, hy, hz)
                    A.born(b.id)
                    return b.id ~= 0
                end)
            end
            continue
        end
        local x, y, z = core.mob_pos(b.id)
        if x == nil then continue end
        local p, far = nearest(x, y, z, 60)
        if p == nil then
            A.left(b.id)
            core.mob_remove(b.id)
            b.id = 0
            continue
        end
        local px, py, pz = core.player_pos(p)
        b.rests -= dt
        if looked_at(x, y, z) or b.rests > 0 or hush > 0 or px == nil then
            if b.walks then
                b.walks = false
                core.mob_place(b.id, x, y, z)
                if far < 16 then core.play_sound("cimitero:pietra", x, y + 1, z) end
            end
        elseif far < 1.7 then
            reaches(p, 6, (px - x) / math.max(far, 0.1), (pz - z) / math.max(far, 0.1))
            core.play_sound("cimitero:sposa_pietra_attack", x, y + 1, z)
            b.rests, b.walks = 3, true
        elseif far < 40 then
            b.walks = true
            core.mob_goto(b.id, px // 1, (py + 0.01) // 1, pz // 1)
        end
    end
end

-- ------------------------------------------------------------ who comes, and where
local gargoyles: { number } = {}
local owed = 0.0
local function floor_near(x: number, y: number, z: number): number?
    for _, d in { 0, 1, -1, 2, -2, 3, -3, 4 } do
        local h = y // 1 + d
        if core.node_solid(core.get_block(x // 1, h - 1, z // 1)) and not core.node_solid(core.get_block(x // 1, h, z // 1))
            and not core.node_solid(core.get_block(x // 1, h + 1, z // 1)) then
            return h
        end
    end
    return nil
end

M.floor_near = floor_near
local companies: { [string]: (number, number, number) -> boolean } = { novelli = N.add }
function M.company(name: string, add: (number, number, number) -> boolean) companies[name] = add end
-- Any of them, there: for another mod, and /cimitero.
core.event.define("cimitero:compagnia", { fields = { name = "string", x = "number", y = "number", z = "number" } })
core.event.on("cimitero:compagnia", function(ev)
    local add = companies[ev.name :: string]
    if add then add(ev.x :: number, ev.y :: number, ev.z :: number) end
end)
-- Another mod, or /cimitero novelli, may call the pair there.
core.event.define("cimitero:novelli", { fields = { x = "number", y = "number", z = "number" } })
core.event.on("cimitero:novelli", function(ev) N.add(ev.x :: number, ev.y :: number, ev.z :: number) end)

-- One of a kind on the ground, r away from there or thereabouts. 0 where there is no room.
function M.near(name: string, x: number, y: number, z: number, r: number): number
    for _ = 1, 10 do
        local a = math.random() * math.pi * 2
        local ax, az = x + math.cos(a) * r, z + math.sin(a) * r
        local h = floor_near(ax, y, az)
        if h then
            core.net.send(0, string.format("terra\t%.2f\t%.2f\t%.2f", ax, h, az))
            local id = core.spawn_mob("cimitero:" .. name, ax // 1 + 0.5, h, az // 1 + 0.5)
            A.born(id)
            F.add(id)
            return id
        end
    end
    return 0
end

-- The dead come in companies, and the next is not due before the last is nearly done with, nor where the last was met. How
-- many there are is written here, and nowhere else (conta.luau): on the avenue each meeting waits so far along it; off it each
-- place has its own two companies, the first met alone, then the other, then together.
A.meets("viale", {
    { 54, "novelli" },
    { 62, "scheletro", "scheletro" },
    { 72, "scheletro", "scheletro", "scheletro" },
    { 84, "scudiero", "scheletro" },
    { 96, "scudiero", "scheletro", "scheletro" },
    { 108, "novelli", "scheletro", "scheletro" },
    { 120, "scheletro", "scheletro", "scheletro", "scheletro" },
    { 132, "scudiero", "scudiero", "scheletro" },
})
A.meets("mausolei", { { 0, "prefiche" }, { 0, "portatori" }, { 0, "scheletro", "scheletro", "scheletro" }, { 0, "prefiche", "scudiero" }, { 0, "portatori", "prefiche" } })
A.meets("cattedrale", { { 0, "cerimoniere" }, { 0, "campanaro" }, { 0, "scudiero", "scheletro", "scheletro" }, { 0, "cerimoniere", "campanaro" } })
A.meets("cripta", { { 0, "velo" }, { 0, "velo", "scheletro", "scheletro" }, { 0, "velo", "novelli" } })
local SPETTRO = { 0, "spettro" }
A.meets("spettri_mausolei", { SPETTRO, SPETTRO, SPETTRO, SPETTRO })
A.meets("spettri_cattedrale", { SPETTRO, SPETTRO, SPETTRO })
A.meets("spettri_cripta", { SPETTRO, SPETTRO, SPETTRO })
A.meets("torri", { { 0, "gargoyle", "gargoyle" } })
local due: { [number]: number } = {}
local last: { [number]: { m: A.Meeting, x: number, z: number } } = {}
local function place_of(x: number, y: number, z: number): string
    local u = math.abs(x - L.AX)
    if y < L.G - 1 then return "cripta" end
    if z > 151 and z < 214 and u < 16 then return "cattedrale" end
    if u > 16 and z > 56 and z < 150 then return "mausolei" end
    return "viale"
end
-- One of a company, as near as there is room for it. In sight, if it can be, and never on top of anybody.
local function calls(name: string, p: number, x: number, y: number, z: number): boolean
    local a, _, c = core.player_look(p)
    local look = math.atan2(c or 1, a or 0)
    for i = 0, 11 do
        local o = look + (if i % 2 == 0 then 1 else -1) * (i // 2) * 0.5
        for _, r in { 9, 6 } do
            local ax, az = x + math.cos(o) * r, z + math.sin(o) * r
            local h = floor_near(ax, y, az)
            if h == nil or math.abs(h - y) > 2 then continue end
            local _, _, _, wall = core.raycast(x, y + 1.4, z, math.cos(o), 0, math.sin(o), r)
            if (wall == nil or wall >= r) and companies[name](ax, h, az) then return true end
        end
    end
    return false
end
local function company(p: number, x: number, y: number, z: number)
    local there = F.count(p, 30)
    if there > 1 or L.in_crypt(x, y, z) or L.at_becchino(x, z) or z < 46 or L.at_court(x, y, z) then return end
    due[p] = (due[p] or 3) - 2
    if (due[p] :: number) > 0 then return end
    local m = A.next(place_of(x, y, z), z)
    if m == nil then return end
    local was = last[p]
    if was and was.m ~= m and (was.x - x) ^ 2 + (was.z - z) ^ 2 < 12 * 12 then return end
    due[p] = 9 + math.random() * 7
    local came = A.brings(m, function(what)
        if what == "scheletro" or what == "scudiero" then return M.near(what, x, y, z, 7 + math.random() * 4) ~= 0 end
        if there > 0 then return false end
        due[p] = 16 + math.random() * 10
        -- The first dance is up the avenue, in the middle of it.
        if what == "novelli" and m.at == 54 and math.abs(x - L.AX) < 12 and N.add(L.AX + 0.5, y, z + 12) then return true end
        return calls(what, p, x, y, z)
    end)
    if came then
        last[p] = { m = m, x = x, z = z }
        core.play_sound("mobs:skeleton_say", x, y + 1, z)
    end
end

local function who_comes(dt: number)
    owed += dt
    if owed < 2 then return end
    owed = 0
    for i = #gargoyles, 1, -1 do
        local id = gargoyles[i]
        local gx, gy, gz = core.mob_pos(id)
        if core.mob_life(id) == nil then table.remove(gargoyles, i)
        elseif gx and nearest(gx, gy, gz, 62) == nil then       -- before the engine does it for them
            A.left(id)
            core.mob_remove(id)
            table.remove(gargoyles, i)
        end
    end
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x == nil then continue end
        local u = x - L.AX
        company(p, x, y, z)
        -- Spectres: among the mausoleums, in the cathedral and below; never at the gate.
        local mine = 0
        for _, g in ghosts do if (g.x - x) ^ 2 + (g.z - z) ^ 2 < 50 * 50 then mine += 1 end end
        local haunted = (math.abs(u) > 18 or z > 145 or y < L.G - 1) and z > 56 and not L.at_court(x, y, z)
        local place = place_of(x, y, z)
        if haunted and place ~= "viale" and mine < 2 and F.count(p, 24) < 3 and math.random() < 0.12 then
            local m = A.next("spettri_" .. place, 0)
            local a = math.random() * math.pi * 2
            if m then A.brings(m, function() return M.ghost(x + math.cos(a) * 20, y + 1, z + math.sin(a) * 20) ~= 0 end) end
        end
        -- Gargoyles: down from the towers on whoever comes up to the great door.
        local tower = A.next("torri", 0)
        if tower and #gargoyles == 0 and y > L.G - 1 and math.abs(u) < 26 and z > 118 and z < 149 and math.random() < 0.2 then
            local k = 0
            A.brings(tower, function(what)
                k += 1
                local t = L.TOWERS[k]
                local id = core.spawn_mob("cimitero:" .. what, L.AX + (t.x - L.AX) * 0.6, L.G + 8, t.z - 9)
                A.born(id)
                if id ~= 0 then table.insert(gargoyles, id) end
                return id ~= 0
            end)
            core.play_sound("cimitero:gargoyle_say", L.AX, L.G + 14, 144)
        end
    end
end

core.event.on("core:tick", function(ev)
    ghosts_move(ev.dt)
    brides_move(ev.dt)
    who_comes(ev.dt)
end)

return M
