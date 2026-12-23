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
for _, m in { "mobs:zombie", "mobs:skeleton", "mobs:runner" } do core.mob_share(m, 0.001) end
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
type Bride = { id: number, home: { x: number, z: number }, again: number, walks: boolean, rests: number }
local brides: { Bride } = {}
for _, h in L.BRIDES do table.insert(brides, { id = 0, home = h, again = 0, walks = false, rests = 0 }) end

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

local function brides_move(dt: number)
    for _, b in brides do
        local hx, hy, hz = b.home.x + 0.5, L.G + 1, b.home.z + 0.5
        if b.id ~= 0 and core.mob_life(b.id) == nil then b.id, b.again = 0, 180 end
        if b.id == 0 then
            b.again -= dt
            local p = nearest(hx, hy, hz, 44)
            if p and b.again <= 0 and not looked_at(hx, hy, hz) then b.id = core.spawn_mob("cimitero:sposa_pietra", hx, hy, hz) end
            continue
        end
        local x, y, z = core.mob_pos(b.id)
        if x == nil then continue end
        local p, far = nearest(x, y, z, 60)
        if p == nil then
            core.mob_remove(b.id)
            b.id, b.again = 0, 0
            continue
        end
        local px, py, pz = core.player_pos(p)
        b.rests -= dt
        if looked_at(x, y, z) or b.rests > 0 or px == nil then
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
            F.add(id)
            return id
        end
    end
    return 0
end

-- The dead come in companies, and the next is not due before the last is nearly done with.
local due: { [number]: number } = {}
local danced: { [number]: boolean } = {}      -- who has met the Novelli
-- Off the avenue each place has its own two: the first met alone, then the other to make it harder, then as it comes.
type Place = { name: string, first: string, second: string, alone: number }
local PLACES: { Place } = {
    { name = "mausolei", first = "prefiche", second = "portatori", alone = 0.6 },
    { name = "cattedrale", first = "cerimoniere", second = "campanaro", alone = 0.6 },
    { name = "cripta", first = "velo", second = "novelli", alone = 0.3 },
}
local met: { [number]: { [string]: number } } = {}
local function place_of(x: number, y: number, z: number): Place?
    local u = math.abs(x - L.AX)
    if y < L.G - 1 then return PLACES[3] end
    if z > 151 and z < 214 and u < 16 then return PLACES[2] end
    if u > 16 and z > 56 and z < 150 then return PLACES[1] end
    return nil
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
local function whose(p: number, place: Place, x: number, y: number, z: number)
    local seen = met[p] or {}
    met[p] = seen
    local n = seen[place.name] or 0
    local first = n == 0 or n > 1 and math.random() < 0.75
    local second = n == 1 or n > 1 and (not first or math.random() > place.alone)
    local came = false
    if first then came = calls(place.first, p, x, y, z) end
    if second then came = calls(place.second, p, x, y, z) or came end
    if came then seen[place.name] = n + 1 end
end
local function company(p: number, x: number, y: number, z: number)
    local there = F.count(p, 30)
    if there > 1 or L.in_crypt(x, y, z) or L.at_becchino(x, z) or z < 46 or L.at_court(x, y, z) then return end
    due[p] = (due[p] or 3) - 2
    if (due[p] :: number) > 0 then return end
    due[p] = 9 + math.random() * 7
    local place = place_of(x, y, z)
    if place then
        if there == 0 then
            due[p] = 16 + math.random() * 10
            whose(p, place, x, y, z)
        end
        return
    end
    -- The Novelli: the first time alone, up the avenue; then now and again, with two to go round them.
    local again = danced[p] and z > 80 and math.random() < 0.22
    if there == 0 and y > L.G and (again or not danced[p] and z > 54) then
        local came = false
        if not danced[p] and math.abs(x - L.AX) < 12 and z < 90 then came = N.add(L.AX + 0.5, y, z + 12) else
            for _ = 1, 8 do
                local a = math.random() * math.pi * 2
                came = came or N.add(x + math.cos(a) * 10, y, z + math.sin(a) * 10)
            end
        end
        if came then
            if again then for _ = 1, 2 do M.near("scheletro", x, y, z, 8) end end
            danced[p] = true
            return
        end
    end
    local n = math.random(2, 4) - there
    for i = 1, n do
        M.near(if i == 1 and z > 80 and math.random() < 0.45 then "scudiero" else "scheletro", x, y, z, 7 + math.random() * 4)
    end
    core.play_sound("mobs:skeleton_say", x, y + 1, z)
end

local function who_comes(dt: number)
    owed += dt
    if owed < 2 then return end
    owed = 0
    for i = #gargoyles, 1, -1 do
        if core.mob_life(gargoyles[i]) == nil then table.remove(gargoyles, i) end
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
        if haunted and mine < 2 and F.count(p, 24) < 3 and math.random() < 0.25 then
            local a = math.random() * math.pi * 2
            M.ghost(x + math.cos(a) * 20, y + 1, z + math.sin(a) * 20)
        end
        -- Gargoyles: down from the towers on whoever comes up to the great door.
        if #gargoyles == 0 and y > L.G - 1 and math.abs(u) < 26 and z > 118 and z < 149 and math.random() < 0.2 then
            for _, t in L.TOWERS do
                local id = core.spawn_mob("cimitero:gargoyle", L.AX + (t.x - L.AX) * 0.6, L.G + 8, t.z - 9)
                if id ~= 0 then table.insert(gargoyles, id) end
            end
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
