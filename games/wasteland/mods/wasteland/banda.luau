--!strict
-- What the six companies of the wasteland have in common: a body that takes
-- blows and is not the engine's to kill, whose turn it is to strike, and how a
-- blow lands on a player.
--
-- A blow is always announced: a red glint, a sound, a pose. No more than two at
-- a time go for the same player, a second apart, and none from behind their
-- back.
local C = require("./cose")
local A = require("./conta")
local L = require("./layout")
local W = {}

export type Body = {
    id: number, does: string, t: number, clip: string, held: string, hp: number, was: number, broken: boolean, hits: number, rests: number, slot: number, towed: boolean,
}
-- Somebody on a harpoon's rope (arpione.luau): how much they had whole; loses that much; let go; and whether they are done for.
export type Catch = { whole: number, hurts: (number) -> (), lets: () -> (), over: () -> boolean }
W.clock = 0.0
W.floor = function(_: number, _: number, _: number): number? return nil end :: (number, number, number) -> number?
W.beaten = function(_: number, _: number, _: number, _: number) end :: (number, number, number, number) -> ()
W.scrap = function(_: number, _: number): boolean return false end :: (number, number) -> boolean
-- Each file's own: called every tick; what is right clicked; what is left alive.
W.steps = {} :: { (number) -> () }
W.used = {} :: { (number, number) -> boolean }
W.bodies = {} :: { [number]: Body }
-- Whether a scene of its own is going on there: nobody else comes (pesa.luau).
W.quiet = function(_: number, _: number): boolean return false end :: (number, number) -> boolean
W.visited = function(_: number, _: number): boolean return false end :: (number, number) -> boolean      -- Pepe and Bruno are here (pesa.luau): the raiders go
-- Each kind offers who of its own a harpoon can take: the creature, how high it goes in, and what taking it does.
W.prey = {} :: { ((number, number, (number) -> Catch?) -> ()) -> () }

local WHOLE = 1000               -- what the engine believes they have: the real sum is kept here

function W.kind(name: string, speed: number)
    local kind = "wasteland:" .. name
    core.register_mob(kind, core.register_model(kind, name .. ".gltf"), WHOLE, speed, "worker", 0, 1, 1, "", 1, nil, false, nil, false, "mod:never")
end
function W.model(name: string) core.register_model("wasteland:" .. name, name .. ".gltf") end
function W.sound(name: string, x: number, y: number, z: number) core.play_sound("wasteland:" .. name, x, y + 1.2, z) end

function W.spawn(name: string, x: number, y: number, z: number, hp: number, slot: number?): Body?
    local id = core.spawn_mob("wasteland:" .. name, x, y, z)
    if id == 0 then return nil end
    A.born(id)
    core.mob_undying(id, true)
    local b: Body = { id = id, does = "", t = 0, clip = "", held = "", hp = hp, was = core.mob_life(id) or WHOLE, broken = false, hits = 0, rests = 0, slot = slot or 0, towed = false }
    W.bodies[id] = b
    return b
end
function W.act(b: Body, clip: string)
    if b.clip ~= clip then
        b.clip = clip
        core.mob_act(b.id, clip, b.held)
    end
end
function W.does(b: Body, what: string, clip: string)
    b.does, b.t = what, 0
    W.act(b, clip)
end
function W.becomes(b: Body, name: string)
    core.mob_become(b.id, "wasteland:" .. name)
    core.mob_undying(b.id, true)
    core.mob_act(b.id, b.clip, b.held)
end
-- What the blows since the last tick took off it. Not taken off b.hp: that is for whoever asks to say.
function W.blows(b: Body): number
    local now = core.mob_life(b.id)
    if now == nil then return 0 end
    local n = b.was - now
    b.was = now
    if now < WHOLE / 2 then
        core.mob_health(b.id, WHOLE)
        b.was = WHOLE
    end
    if n > 0 then b.hits += 1 end
    return math.max(n, 0)
end
function W.gone(b: Body)
    A.left(b.id)
    core.mob_remove(b.id)
    W.bodies[b.id] = nil
end
-- Dead: the engine has it fall by its own clip.
function W.falls(b: Body)
    local x, _, z = core.mob_pos(b.id)
    W.bodies[b.id] = nil
    core.mob_undying(b.id, false)
    core.mob_health(b.id, 1)
    core.mob_hurt(b.id, 9, x or 0, z or 0)
end
-- One of these bodies taken: its own step sees to the wounds and to the end, and does nothing else while it is towed.
function W.caught(b: Body, whole: number, lets: () -> ()): Catch
    b.towed, b.clip = true, ""
    W.act(b, "trascinato")
    return {
        whole = whole,
        hurts = function(n: number) b.hp -= n end,
        lets = function()
            b.towed = false
            lets()
        end,
        over = function(): boolean return W.bodies[b.id] == nil end,
    }
end
function W.glint(b: Body, up: number?) C.burst("lampo", 0, 0, 0, b.id, up or 2.1) end

function W.nearest(x: number, y: number, z: number): (number, number)
    local p, far = 0, math.huge
    for _, q in core.players() do
        local ax, ay, az = core.player_pos(q)
        if ax then
            local d = math.sqrt((ax - x) ^ 2 + (az - z) ^ 2) + math.abs(ay - y) * 0.5
            if d < far then p, far = q, d end
        end
    end
    return p, far
end
function W.clear(x: number, y: number, z: number): boolean
    local h = W.floor(x, y, z)
    return h ~= nil and math.abs(h - y) < 1.6
end
function W.settle(x: number, y: number, z: number, dt: number): number
    local h = W.floor(x, y, z)
    return if h then y + math.clamp(h - y, -7 * dt, 7 * dt) else y
end
function W.turn(a: number, to: number, most: number): number
    return a + math.clamp((to - a + math.pi) % (2 * math.pi) - math.pi, -most, most)
end
-- Whether nothing solid stands between two places.
function W.open(x: number, y: number, z: number, tx: number, ty: number, tz: number): boolean
    local dx, dy, dz = tx - x, ty - y, tz - z
    local d = math.sqrt(dx * dx + dy * dy + dz * dz)
    if d < 0.1 then return true end
    local _, _, _, wall = core.raycast(x, y, z, dx / d, dy / d, dz / d, d)
    return wall == nil or wall >= d - 0.3
end

-- Turns. `busy` holds those about to strike each player, for as long as they say.
local busy: { [number]: { number } } = {}
local struck: { [number]: number } = {}
function W.may(p: number, x: number, z: number): boolean
    local ax, _, az = core.player_pos(p)
    if ax and L.calm(ax, az :: number) then return false end
    local list = busy[p] or {}
    busy[p] = list
    for i = #list, 1, -1 do if list[i] < W.clock then table.remove(list, i) end end
    if #list >= 2 or W.clock - (struck[p] or -9) < 1 then return false end
    local px, _, pz = core.player_pos(p)
    local lx, _, lz = core.player_look(p)
    if px == nil or lx == nil then return false end
    local dx, dz = x - px, z - pz
    local far = math.sqrt(dx * dx + dz * dz)
    local flat = math.sqrt(lx * lx + lz * lz)
    return far < 1.5 or flat < 0.3 or (dx * lx + dz * lz) / (far * flat) > 0.35
end
function W.takes(p: number, seconds: number)
    local list = busy[p] or {}
    busy[p] = list
    struck[p] = W.clock
    table.insert(list, W.clock + seconds)
end
local safe: { [number]: number } = {}
-- A blow on a player: taken, and thrown that way. Not twice in the same moment.
function W.reaches(p: number, damage: number, fx: number, fz: number, push: number?): boolean
    if W.clock < (safe[p] or 0) or core.player_pos(p) == nil then return false end
    safe[p] = W.clock + 0.6
    core.damage(p, damage)
    if core.player_pos(p) and (push or 0) > 0 then core.player_launch(p, fx * (push :: number), 4, fz * (push :: number), 0.5) end
    return true
end

function W.step(dt: number)
    W.clock += dt
    for id, b in W.bodies do
        b.t += dt
        if core.mob_life(id) == nil then W.bodies[id] = nil end
    end
    for _, fn in W.steps do fn(dt) end
    C.step(dt)
end
-- How many of all these are near there.
function W.count(x: number, z: number, r: number): number
    local n = 0
    for id in W.bodies do
        local ax, _, az = core.mob_pos(id)
        if ax and (ax - x) ^ 2 + (az - z) ^ 2 < r * r then n += 1 end
    end
    return n
end
return W
