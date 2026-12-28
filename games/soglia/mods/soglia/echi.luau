--!strict
-- The echo: a small copy of the enemy that walks the arena, the same cut as the
-- big one behind it, and what is done to it is done to that. It is how whoever
-- has no way to shoot fights: any blow the game has counts on it, a fist, a
-- blade, an arrow (the engine's own body and health: core.mob_life), and the
-- harder the weapon the more it opens the seams. It strikes in two ways, in turn:
-- a tentacle all the way round it, low (jumped) or high (crouched under), and a
-- thrust along the ground at one player, who steps aside. With the body's core
-- bare the echo keeps its own shut, and blows glance off it; a blow of its own
-- leaves it open a moment, and that is when its core is struck.
--
-- Whoever the graveyard's blow has sent up cannot get away: the echo is up too,
-- and strikes nobody till a while after they are down.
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
local ROUND, FAR = 7.0, 10.0                -- how far the tentacle goes, round it and along the ground
local WARN, TURN, THRUST = 1.0, 1.2, 0.8    -- seconds: the red of the first, its going round, the red of the second
local OPEN, TAKES = 1.7, 2                  -- how long a blow leaves it open, and the hits on its core it takes then
local LYING = 8                             -- on the ground of an arena

type Echo = { i: number, id: number, life: number, cool: number, x: number, z: number, look: number,
    -- Its blow: which ("" none), when it lands and is over, which way, and who it has struck.
    kind: string, turn: number, at: number, over: number, a: number, way: number, high: boolean, was: number, hit: { [number]: boolean },
    open: number, took: number, up: boolean, shy: number }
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
    cracks: (i: number, n: number) -> (), core: (i: number, n: number) -> (), bare: (i: number) -> boolean, still: (i: number) -> boolean, floats: (p: number) -> boolean, open: (i: number) -> boolean,
    -- Where it goes instead of after a player, and what happens if it gets there (cripta.luau).
    lure: (i: number) -> (number?, number?), caught: (i: number) -> (),
}
local B: Battle

core.register_mob(KIND, core.register_model(KIND, "eco.gltf"), WHOLE, 3.5, "worker", 0, 2.5, 1.0, "", 0, 0, false, nil, false, "soglia:never")
function E.mine(id: number): boolean return core.mob_kind(id) == KIND end

local function has(p: number, n: number)
    held[p] = math.clamp(n, 0, E.HOLDS)
    core.net.send(p, `mie\t{held[p]}`)
end
-- The echoes of a world, put somewhere else all at once (labo.luau's turn); they strike nobody for a while.
function E.moves(i: number, to: (x: number, y: number, z: number) -> (number, number, number))
    for _, e in echoes do
        if e.i ~= i then continue end
        local x, y, z = core.mob_pos(e.id)
        if x == nil then continue end
        if e.kind ~= "" then B.tells(i, `ecocolpo\t{e.id}\t-`) end
        e.kind, e.cool, e.open = "", T + 3, 0
        core.mob_place(e.id, to(x, y, z))
    end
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
    if B.lure(e.i) then
        -- Struck on its way there, it stops a moment.
        e.shy = T + 1.8
        core.mob_hunt(e.id, 0)
    end
    if B.bare(e.i) then
        if T > e.open then
            B.tells(e.i, `ecochiusa\t{e.id}`)
            return
        end
        e.took += 1
        B.core(e.i, 1)
        if e.took >= TAKES then
            e.open = 0
            B.tells(e.i, `ecoaperta\t{e.id}\t0`)
        end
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
-- Out of the way, for so long: something is to be seen.
function E.away(i: number, secs: number)
    for k = #echoes, 1, -1 do
        local e = echoes[k]
        if e.i == i then
            B.tells(i, string.format("ecorotta\t%d\t%.1f\t%.1f", e.id, e.x, e.z))
            gone(k)
        end
    end
    again[i] = math.max(again[i] or 0, T + secs)
end
function E.clears(i: number?)
    for k = #echoes, 1, -1 do if i == nil or echoes[k].i == i then gone(k) end end
    for k = #lying, 1, -1 do if i == nil or lying[k].i == i then drops(k) end end
end

local sweep = 0.0
-- The tentacle of an echo on whoever it meets.
local function lashes(e: Echo, list: { number }, x: number, y: number, z: number)
    local gone = math.clamp((T - e.at) / TURN, 0, 1) * 2 * math.pi
    for _, p in list do
        local px, py, pz = core.player_pos(p)
        if px == nil or e.hit[p] then continue end
        local dx, dz, over = px - x, pz - z, py - y
        local d = math.sqrt(dx * dx + dz * dz)
        if e.kind == "affondo" then
            local ax, az = math.cos(e.a), math.sin(e.a)
            local along = dx * ax + dz * az
            if along > -0.5 and along < FAR and math.abs(dx * az - dz * ax) < 1.1 and over > -1.5 and over < 2 then
                e.hit[p] = true
                core.player_launch(p, ax * 9, 4, az * 9, 0.6)
                B.hurts(p, 5)
            end
        elseif d < ROUND then
            local at = (math.atan2(dz, dx) - e.a) * e.way % (2 * math.pi)
            if at < e.was - 0.04 or at > gone + 0.04 then continue end
            if if e.high then over > -0.5 and over < 2.6 and not core.player_crouching(p) else over > -1 and over < 0.7 then
                e.hit[p] = true
                local q = e.a + gone * e.way
                core.player_launch(p, -math.sin(q) * e.way * 8, 4, math.cos(q) * e.way * 8, 0.6)
                B.hurts(p, 4)
            end
        end
    end
    e.was = gone
end
local function walks(e: Echo, list: { number })
    local x, y, z = core.mob_pos(e.id)
    if x == nil then return end
    e.x, e.z = x, z
    if y < L.G - 5 or math.abs(x - M.LIST[e.i].x) > 40 then
        core.mob_place(e.id, M.LIST[e.i].x + 0.5, L.G + 1.05, 0.5)
        return
    end
    -- Upside down with everybody else.
    local up, near, best = false, 0, 1e9
    for _, p in list do
        local px, _, pz = core.player_pos(p)
        if px == nil then continue end
        if B.floats(p) then up = true continue end
        local d = (px - x) ^ 2 + (pz - z) ^ 2
        if d < best then near, best = p, d end
    end
    if up ~= e.up then
        e.up = up
        B.tells(e.i, `ecosu\t{e.id}\t{if up then 1 else 0}`)
    end
    if up then
        if e.kind ~= "" then B.tells(e.i, `ecocolpo\t{e.id}\t-`) end
        e.kind, e.cool, e.open = "", T + 1, 0
        core.mob_hunt(e.id, 0)
        return
    end
    if e.kind ~= "" then
        if T >= e.at then lashes(e, list, x, y, z) end
        if T >= e.over then
            e.kind, e.open, e.took = "", T + OPEN, 0
            e.cool = e.open + 0.7 + math.random() * 0.6
            B.tells(e.i, string.format("ecoaperta\t%d\t%.2f", e.id, e.open))
        end
        return
    end
    if T < e.open or near == 0 then return end
    local lx, lz = B.lure(e.i)
    if lx and lz then
        if T < e.shy then return end
        if (lx - x) ^ 2 + (lz - z) ^ 2 < 5 then
            e.shy = T + 5
            B.caught(e.i)
        elseif T > e.look then
            e.look = T + 0.5
            core.mob_hunt(e.id, 0)
            core.mob_goto(e.id, math.floor(lx), math.floor(y + 0.5), math.floor(lz))
        end
        return
    end
    if T > e.cool and best < (if e.turn % 2 == 0 then ROUND - 1.5 else FAR - 1.5) ^ 2 then
        core.mob_hunt(e.id, 0)
        e.turn += 1
        e.hit = {}
        if e.turn % 2 == 1 then
            -- All the way round, from behind whoever is nearest.
            local px, _, pz = core.player_pos(near)
            e.kind, e.high, e.way = "giro", math.random() < 0.45, if math.random() < 0.5 then 1 else -1
            e.a = math.atan2((pz or z) - z, (px or x) - x) + math.pi
            e.at, e.over, e.was = T + WARN, T + WARN + TURN, 0
        else
            -- At one of those it can reach.
            local some = {}
            for _, p in list do
                local px, _, pz = core.player_pos(p)
                if px and (px - x) ^ 2 + (pz - z) ^ 2 < (FAR - 1) ^ 2 then table.insert(some, p) end
            end
            local px, _, pz = core.player_pos(some[math.random(#some)] or near)
            e.kind, e.high, e.way = "affondo", false, 1
            e.a = math.atan2((pz or z) - z, (px or x) - x)
            e.at, e.over = T + THRUST, T + THRUST + 0.3
        end
        B.tells(e.i, string.format("ecocolpo\t%d\t%s\t%.2f\t%.2f\t%.3f\t%d\t%d", e.id, e.kind, e.at, e.over, e.a, e.way, if e.high then 1 else 0))
        B.sound(e.i, "tentacolo")
    elseif T > e.look then
        e.look = T + 0.4
        core.mob_hunt(e.id, near)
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
        if #list == 0 or not B.open(i) or B.still(i) then again[i] = T + 2.5 continue end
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
                local e: Echo = { i = i, id = id, life = LIFE, cool = T + 1.5, x = 0, z = 0, look = 0,
                    kind = "", turn = 0, at = 0, over = 0, a = 0, way = 1, high = false, was = 0, hit = {}, open = 0, took = 0, up = false, shy = 0 }
                table.insert(echoes, e)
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
