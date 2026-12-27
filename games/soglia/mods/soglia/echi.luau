--!strict
-- The echo: a small copy of the enemy that walks the arena, the same cut as the
-- big one behind it, and what is done to it is done to that. It is how whoever
-- has no way to shoot fights: any blow the game has counts on it, a fist, a
-- blade, an arrow (the engine's own body and health: core.mob_life), and the
-- harder the weapon the more it opens the seams. With the core bare the echo
-- stands still, its own core bare too.
--
-- And the splinters: an echo that comes apart leaves three, and some of the
-- enemy's blows leave one where they land. Walked over they are picked up, and
-- anybody can throw them, at the body or at an echo.
local L = require("./layout")
local M = require("./mondi")
local E = {}
local KIND = "soglia:eco"
local LIFE = 34                             -- points of damage it stands before it comes apart
local BACK = 7                              -- seconds till the next
local WHOLE = 1000                          -- what the engine thinks it has
E.HOLDS = 5                                 -- splinters in one's hands
local LYING = 8                             -- on the ground of an arena

type Echo = { i: number, id: number, life: number, cool: number, blow: number, x: number, z: number, look: number }
type Splinter = { i: number, n: number, x: number, z: number, t: number }
type Thrown = { i: number, t: number, p: number, body: number, echo: number }
local echoes: { Echo } = {}
local lying: { Splinter } = {}
local flying: { Thrown } = {}
local held: { [number]: number } = {}
local again: { [number]: number } = {}      -- by world: when the next echo may come
local names = 0
local T = 0.0

-- What battaglia.luau does for this one.
type Battle = {
    there: (i: number) -> { number }, tells: (i: number, text: string) -> (), sound: (i: number, name: string) -> (),
    hurts: (p: number, n: number) -> (), ground: (i: number, dx: number, dz: number) -> (number, number),
    cracks: (i: number, n: number) -> (), core: (i: number, n: number) -> (), bare: (i: number) -> boolean, open: (i: number) -> boolean,
}
local B: Battle

core.register_mob(KIND, core.register_model(KIND, "eco.gltf"), WHOLE, 3.5, "worker", 0, 2.5, 1.0, "", 0, 0, false, nil, false, "soglia:never")
function E.mine(id: number): boolean return core.mob_kind(id) == KIND end

local function has(p: number, n: number)
    held[p] = math.clamp(n, 0, E.HOLDS)
    core.net.send(p, `mie\t{held[p]}`)
end
function E.count(p: number): number return held[p] or 0 end
function E.leaves(i: number, x: number, z: number)
    local dx, dz = B.ground(i, x - M.LIST[i].x, z)
    local n = 0
    for _, s in lying do if s.i == i then n += 1 end end
    if n >= LYING then return end
    names += 1
    local s = { i = i, n = names, x = M.LIST[i].x + dx, z = dz, t = T + 40 }
    table.insert(lying, s)
    B.tells(i, string.format("scheggia\t%d\t%.1f\t%.1f", s.n, s.x, s.z))
end
local function drops(k: number)
    local s = lying[k]
    table.remove(lying, k)
    B.tells(s.i, `raccolta\t{s.n}`)
end
local function gone(k: number)
    core.mob_remove(echoes[k].id)
    table.remove(echoes, k)
end
-- What that much damage on an echo is worth on the body.
local function struck(e: Echo, damage: number)
    if B.bare(e.i) then
        B.core(e.i, if damage >= 4 then 2 else 1)
        return
    end
    e.life -= damage
    B.cracks(e.i, 2 + math.min(damage, 8))
end

-- The first echo along a line, and how far; nothing if none is that near.
function E.along(i: number, x: number, y: number, z: number, dx: number, dy: number, dz: number, far: number): (number?, number)
    local best, at = nil, far
    for _, e in echoes do
        if e.i ~= i then continue end
        local ex, ey, ez = core.mob_pos(e.id)
        if ex == nil then continue end
        ey += 1.5
        local d = (ex - x) * dx + (ey - y) * dy + (ez - z) * dz
        if d > 0 and d < at and (x + dx * d - ex) ^ 2 + (z + dz * d - ez) ^ 2 < 1.7 and math.abs(y + dy * d - ey) < 1.7 then best, at = e.id, d end
    end
    return best, at
end
function E.hits(id: number, damage: number, x: number, z: number) core.mob_hurt(id, damage, x, z) end
-- One in a player's hands, thrown: `body` is what it does to the big one if it gets there.
function E.throws(p: number, i: number, secs: number, body: number, echo: number?): boolean
    if (held[p] or 0) < 1 then return false end
    has(p, held[p] - 1)
    table.insert(flying, { i = i, t = T + secs, p = p, body = body, echo = echo or 0 })
    return true
end
function E.clears(i: number?)
    for k = #echoes, 1, -1 do if i == nil or echoes[k].i == i then gone(k) end end
    for k = #lying, 1, -1 do if i == nil or lying[k].i == i then drops(k) end end
end

local sweep = 0.0
local function walks(e: Echo, list: { number })
    local x, y, z = core.mob_pos(e.id)
    if x == nil then return end
    e.x, e.z = x, z
    if y < L.G - 5 or math.abs(x - M.LIST[e.i].x) > 40 then
        core.mob_place(e.id, M.LIST[e.i].x + 0.5, L.G + 1.05, 0.5)
        return
    end
    if e.blow > 0 then
        if T < e.blow then return end
        -- Down on whoever is still there.
        e.blow, e.cool = 0, T + 2.0
        B.sound(e.i, "botto")
        for _, p in list do
            local px, py, pz = core.player_pos(p)
            if px == nil or math.abs(py - y) > 2.6 then continue end
            local dx, dz = px - x, pz - z
            local d = math.sqrt(dx * dx + dz * dz)
            if d < 3.7 then
                core.player_launch(p, dx / math.max(d, 0.4) * 8, 4, dz / math.max(d, 0.4) * 8, 0.6)
                B.hurts(p, 4)
            end
        end
        return
    end
    if B.bare(e.i) then core.mob_hunt(e.id, 0) return end
    local to, best = 0, 1e9
    for _, p in list do
        local px, _, pz = core.player_pos(p)
        if px == nil then continue end
        local d = (px - x) ^ 2 + (pz - z) ^ 2
        if d < best then to, best = p, d end
    end
    if best < 3.1 * 3.1 and T > e.cool then
        e.blow = T + 0.7
        core.mob_hunt(e.id, 0)
        B.tells(e.i, string.format("ecocolpo\t%d\t%.2f", e.id, e.blow))
    elseif T > e.look then
        e.look = T + 0.4
        core.mob_hunt(e.id, to)
    end
end

function E.tick(t: number, battle: Battle)
    T, B = t, battle
    for k = #flying, 1, -1 do
        local f = flying[k]
        if T < f.t then continue end
        table.remove(flying, k)
        if not B.open(f.i) then continue end
        if f.echo > 0 then
            local x, _, z = core.player_pos(f.p)
            core.mob_hurt(f.echo, 10, x or 0, z or 0)
        elseif f.body > 0 then
            if B.bare(f.i) then B.core(f.i, if f.body == 2 then 3 else 0) else B.cracks(f.i, 10) end
        end
        B.sound(f.i, "ferita")
    end
    for k = #echoes, 1, -1 do
        local e = echoes[k]
        local list = B.there(e.i)
        if #list == 0 or not B.open(e.i) then gone(k) continue end
        local left = core.mob_life(e.id)
        if left == nil then
            table.remove(echoes, k)
            continue
        end
        if left < WHOLE then
            core.mob_health(e.id, WHOLE)
            struck(e, WHOLE - left)
            B.tells(e.i, `ecoferita\t{e.id}`)
            if e.life <= 0 and not B.bare(e.i) then
                local x, _, z = core.mob_pos(e.id)
                B.tells(e.i, string.format("ecorotta\t%d\t%.1f\t%.1f", e.id, x or e.x, z or e.z))
                B.sound(e.i, "nocciolo")
                for n = 0, 2 do E.leaves(e.i, (x or e.x) + math.cos(n * 2.1) * 1.8, (z or e.z) + math.sin(n * 2.1) * 1.8) end
                again[e.i] = T + BACK
                gone(k)
                continue
            end
        end
        walks(e, list)
    end
    for k = #lying, 1, -1 do
        local s = lying[k]
        local taken = T > s.t or not B.open(s.i)
        if not taken then
            for _, p in B.there(s.i) do
                local x, y, z = core.player_pos(p)
                if x and (x - s.x) ^ 2 + (z - s.z) ^ 2 < 2.2 and y < L.G + 3 and (held[p] or 0) < E.HOLDS then
                    has(p, (held[p] or 0) + 1)
                    taken = true
                    break
                end
            end
        end
        if taken then drops(k) end
    end
    sweep -= 1
    if sweep > 0 then return end
    sweep = 10
    for i = 1, #M.LIST do
        local list = B.there(i)
        if #list == 0 or not B.open(i) then again[i] = T + 2.5 continue end
        local n = 0
        for _, e in echoes do if e.i == i then n += 1 end end
        -- One for each player, up to three.
        if n < math.min(3, #list) and T > (again[i] or 0) then
            again[i] = T + 1.5
            local a = math.random() * math.pi * 2
            local dx, dz = B.ground(i, math.cos(a) * 9, math.sin(a) * 9 - 4)
            local id = core.spawn_mob(KIND, M.LIST[i].x + dx + 0.5, L.G + 1.05, dz + 0.5)
            if id > 0 then
                core.mob_undying(id)
                table.insert(echoes, { i = i, id = id, life = LIFE, cool = T + 1.5, blow = 0, x = 0, z = 0, look = 0 })
            end
        end
        local ids = ""
        for _, e in echoes do if e.i == i then ids ..= `\t{e.id}` end end
        B.tells(i, "echi" .. ids)
        -- For whoever has just come in.
        for _, s in lying do if s.i == i then B.tells(i, string.format("scheggia\t%d\t%.1f\t%.1f", s.n, s.x, s.z)) end end
        for _, p in list do core.net.send(p, `mie\t{held[p] or 0}`) end
    end
end
return E
