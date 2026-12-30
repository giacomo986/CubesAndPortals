--!strict
-- The Moltiplicati: raiders, every one the same man, whom the fracture copied
-- on his way somewhere else. They are alive and know it: struck down to a
-- quarter of their health they throw down what they carry and run, and are
-- worth as much as killed ones (docs/SPOSI_E_ORCO.it.md asks no more of a
-- player than that). They hold the fort and come along the road by twos; how
-- many there are is said here, and beaten they do not come again (conta.luau).
--
-- Workers to the engine, so that the day does not burn them: sent after the
-- players from here (core.mob_hunt).
local L = require("./layout")
local A = require("./conta")
local W = require("./banda")
local F = require("./frusta")
local M = {}
-- What a drum near there tells them (tamburino.luau): "round", "all", "lost", or nothing.
M.led = function(_: number, _: number): string return "" end :: (number, number) -> string
local G, FORT = L.G, L.PLACES.fort

-- Nobody comes out of the dark by themselves here: whatever would is this one, which has nowhere to.
core.register_mob("wasteland:nessuno", 0, 1, 1, "melee", 0, 1, 1, "", 1, nil, false, nil, false, "mod:never")
core.mob_share("wasteland:nessuno", 1)
for _, m in { "mobs:zombie", "mobs:skeleton", "mobs:runner" } do core.mob_share(m, 1e-9) end
core.register_mob("wasteland:moltiplicato", core.register_model("wasteland:moltiplicato", "moltiplicato.gltf"), 22, 3.3, "worker", 3, 1.7, 1.0)

-- What they come with, picked up along the road: each his own, and thrown down when he gives up.
local ARMS = { "giratubi", "catena_arma", "piede" }
for _, name in ARMS do
    core.register_item("wasteland:" .. name, 1)
    core.register_model(`wasteland:{name}_held`, name .. "_held.gltf")
end
M.arms = function(id: number, i: number) core.mob_act(id, "", "wasteland:" .. ARMS[(i - 1) % #ARMS + 1]) end
-- Whether what they are given is the chain, which has its own way of striking (frusta.luau).
function M.chained(i: number): boolean return (i - 1) % #ARMS == 1 end
local armed = 0
local seen_one: { [number]: boolean } = {}

type Raider = { id: number, arm: number, home: { number }?, flees: number, after: number?, calls: number, said: string, side: number, goes: number, towed: boolean }
local all: { Raider } = {}
local beaten: (number, number, number, number) -> () = function(_, _, _, _) end
-- fn(player, x, y, z): one gave up or fell near that player.
function M.on_beaten(fn: (number, number, number, number) -> ()) beaten = fn end

local function floor_near(x: number, y: number, z: number): number?
    for _, d in { 0, 1, -1, 2, -2, 3, -3, 4, -4, 5, 6 } do
        local h = y // 1 + d
        if core.node_solid(core.get_block(x // 1, h - 1, z // 1)) and not core.node_solid(core.get_block(x // 1, h, z // 1))
            and not core.node_solid(core.get_block(x // 1, h + 1, z // 1)) then
            return h
        end
    end
    return nil
end
M.floor_near = floor_near

local function nearest(x: number, z: number, r: number): (number?, number)
    local best: number?, far = nil, r
    for _, p in core.players() do
        local px, _, pz = core.player_pos(p)
        if px then
            local d = math.sqrt((px - x) ^ 2 + (pz - z) ^ 2)
            if d < far then best, far = p, d end
        end
    end
    return best, far
end

-- `arm`: which of the arms, or the next one.
function M.come(x: number, y: number, z: number, home: { number }?, arm: number?): number
    local h = floor_near(x, y, z)
    if h == nil then return 0 end
    local id = core.spawn_mob("wasteland:moltiplicato", x // 1 + 0.5, h, z // 1 + 0.5)
    A.born(id)
    armed += 1
    local mine = arm or armed
    M.arms(id, mine)
    if id ~= 0 then
        local r: Raider = { id = id, arm = mine, home = home, flees = 0, calls = math.random() * 4, said = "", side = if #all % 2 == 0 then 1 else -1, goes = 0, towed = false }
        table.insert(all, r)
        if M.chained(mine) then F.bears(id, 3, function() return r.after, r.flees <= 0 and not r.towed end) end
    end
    return id
end

local POSTS = { { -17, 0 }, { -12, 5 }, { 3, -8 }, { 6, 4 }, { -3, 13 }, { 11, 9 } }
for k in POSTS do A.meets("forte" .. k, { { 0, "moltiplicato" } }) end
local TWO = { "moltiplicato", "moltiplicato" }
A.meets("strada", { { 112, TWO[1], TWO[2] }, { 150, TWO[1], TWO[2] }, { 190, TWO[1], TWO[2] }, { 225, TWO[1], TWO[2] }, { 260, TWO[1], TWO[2] }, { 300, TWO[1], TWO[2] }, { 385, TWO[1], TWO[2] } })
local owed = 0.0
core.event.on("core:tick", function(ev)
    local dt = ev.dt :: number
    for i = #all, 1, -1 do
        local r = all[i]
        local hp, whole = core.mob_life(r.id)
        local x, y, z = core.mob_pos(r.id)
        if hp == nil or x == nil then
            table.remove(all, i)
            continue
        end
        if r.towed then continue end
        local p, far = nearest(x, z, 90)
        if p == nil then
            A.left(r.id)
            core.mob_remove(r.id)
            table.remove(all, i)
            continue
        end
        if r.flees > 0 then
            r.flees -= dt
            if r.flees <= 0 or far > 45 then
                A.left(r.id)
                core.mob_remove(r.id)
                table.remove(all, i)
            end
            continue
        end
        if hp <= whole / 4 then
            r.flees = 7
            A.beaten(r.id)
            core.mob_undying(r.id)
            core.mob_act(r.id, "", "")
            core.mob_hunt(r.id, 0)
            local px, _, pz = core.player_pos(p)
            if px then
                local d = math.max(math.sqrt((x - px) ^ 2 + (z - pz) ^ 2), 0.1)
                core.mob_goto(r.id, (x + (x - px) / d * 40) // 1, y // 1, (z + (z - pz) / d * 40) // 1)
            end
            core.play_sound("wasteland:resa", x, y + 1.5, z)
            beaten(p, x, y, z)
            if not seen_one[p] then
                seen_one[p] = true
                core.notice(p, "Si è arreso: conta già come battuto, e i rottami sono tuoi. Lascialo andare.")
            end
            continue
        end
        if W.visited(x, z) then      -- not while somebody is told something there: off they go, unbeaten
            r.flees = 7
            core.mob_act(r.id, "", "")
            core.mob_hunt(r.id, 0)
            local px, _, pz = core.player_pos(p)
            if px then
                local d = math.max(math.sqrt((x - px) ^ 2 + (z - pz) ^ 2), 0.1)
                core.mob_goto(r.id, (x + (x - px) / d * 40) // 1, y // 1, (z + (z - pz) / d * 40) // 1)
            end
            continue
        end
        r.calls -= dt
        local said = M.led(x, z)
        if said ~= r.said then
            r.said, r.goes = said, 0
            if said == "round" or said == "lost" then
                core.mob_hunt(r.id, 0)
                r.after = nil
                if said == "lost" then core.play_sound("wasteland:moltiplicato_say", x, y + 1.5, z) end
            end
        end
        if said == "round" or said == "lost" then
            r.goes -= dt
            local px, _, pz = core.player_pos(p)
            if r.goes <= 0 and px and far < 40 then
                r.goes = 0.8
                local a = math.atan2(z - pz, x - px) + r.side * 0.6
                local w = 5 + r.id % 3
                -- Round them, at arm's length and a half; or this way and that, with nobody to say which.
                if said == "round" then core.mob_goto(r.id, (px + math.cos(a) * w) // 1, y // 1, (pz + math.sin(a) * w) // 1)
                else core.mob_goto(r.id, (x + math.random(-5, 5)) // 1, y // 1, (z + math.random(-5, 5)) // 1) end
            end
            continue
        end
        local ax, _, az = core.player_pos(p)
        local sees = far < (if r.home then 22 else 40) and not (ax and L.calm(ax, az :: number))
        if sees and r.after ~= p then
            r.after = p
            core.mob_hunt(r.id, p)
            core.play_sound("wasteland:moltiplicato_say", x, y + 1.5, z)
        elseif not sees and r.after then
            r.after = nil
            core.mob_hunt(r.id, 0)
            if r.home then core.mob_goto(r.id, r.home[1], r.home[2], r.home[3]) end
        elseif r.after and r.calls <= 0 then
            r.calls = 5 + math.random() * 5
            core.play_sound("wasteland:moltiplicato_say", x, y + 1.5, z)
        end
    end
    owed += dt
    if owed < 2 then return end
    owed = 0
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x == nil then continue end
        if (x - FORT.x) ^ 2 + (z - FORT.z) ^ 2 < 70 * 70 then            -- the fort's own
            for k, at in POSTS do
                local hx, hz = FORT.x + at[1], FORT.z + at[2]
                local m = A.next("forte" .. k, 0)
                if m and (x - hx) ^ 2 + (z - hz) ^ 2 > 24 * 24 then
                    A.brings(m, function() return M.come(hx, G + 1, hz, { hx, G + 1, hz }) ~= 0 end)
                end
            end
        elseif #all < 4 and z < L.OPEN and not L.calm(x, z) and not W.quiet(x, z) and math.random() < 0.06 then     -- two, from over a dune; past there the road is Tobia's
            local m = A.next("strada", z)
            local a = math.random() * math.pi * 2
            if m then
                A.brings(m, function()
                    a += 0.1
                    return M.come(x + math.cos(a) * 30, y, z + math.sin(a) * 30, nil) ~= 0
                end)
            end
        end
    end
end)

-- On a harpoon's rope: a creature the engine keeps the health of, kept here for as long as it lasts.
-- `after`: when they are let go alive; `ends`: when they are not.
function M.towed(id: number, after: (number) -> (), ends: () -> ()): W.Catch
    local hp, whole = core.mob_life(id)
    local left, gone = hp or 1, false
    core.mob_undying(id, true)
    core.mob_hunt(id, 0)
    core.mob_act(id, "trascinato", "")
    return {
        whole = whole,
        hurts = function(n: number)
            left -= n
            if left > 0 or gone then return end
            gone = true
            ends()
            local x, _, z = core.mob_pos(id)
            core.mob_undying(id, false)
            core.mob_health(id, 1)
            core.mob_hurt(id, 9, x or 0, z or 0)
        end,
        lets = function()
            core.mob_undying(id, false)
            core.mob_act(id, "", "")
            after(math.max(1, left // 1))
        end,
        over = function(): boolean return gone end,
    }
end
table.insert(W.prey, function(offer)
    for _, r in all do
        if r.flees > 0 or r.towed then continue end
        offer(r.id, 1.1, function(p: number)
            r.towed, r.after = true, nil
            return M.towed(r.id, function(left: number)
                r.towed = false
                M.arms(r.id, r.arm)
                core.mob_hurt(r.id, math.max(1, (core.mob_life(r.id) or 1) - left), 0, 0)
            end, function()
                local x, y, z = core.mob_pos(r.id)
                A.beaten(r.id)
                if x and y and z then beaten(p, x, y, z) end
            end)
        end)
    end
end)

function M.near(x: number, z: number, r: number): number
    local n = 0
    for _, a in all do
        local ax, _, az = core.mob_pos(a.id)
        if ax and a.flees <= 0 and (ax - x) ^ 2 + (az - z) ^ 2 < r * r then n += 1 end
    end
    return n
end
return M
