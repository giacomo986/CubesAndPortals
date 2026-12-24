--!strict
-- What the companies of the cemetery's own dead have in common: bodies that
-- fly, fall, reel and get up; blows given and taken by the rules of the fight
-- (lottatori.luau); whose they are. Each company is a module that makes its own
-- with K.new and fills in what is different:
--
--   T.hit(b, m, fx, fz, p)   a blow of a player's: what it is worth (under 0: it
--                            is not that one it finds), and whether it glances
--   T.step(dt)               every tick
local A = require("./conta")
local K = {}

export type Body = {
    id: number, g: any, does: string, t: number, clip: string, held: string, y: number, still: number, out: number, after: (() -> ())?, spent: boolean,
    echoed: boolean?, slot: number, hits: number, rests: number, hp: number, weight: number, broken: boolean, home: string, p: number, fx: number, fz: number,
}
export type Troupe = {
    add: (x: number, y: number, z: number) -> boolean,
    bodies: { [number]: Body }, hit: (Body, any, number, number, number) -> (number, boolean), step: (number) -> (), busy: ({ [number]: number }) -> (),
    shut: (Body, number) -> boolean, grazed: (Body) -> (), stepped: (Body) -> (), taunted: () -> (), starts: (() -> ())?, slashed: (number, number, number, number, any, number, number) -> boolean,
}
K.F = nil :: any
K.duello = nil :: any
K.stile = nil :: any
K.clock = 0.0
K.pace = 1.0             -- how fast time goes for all of them: 0 while the clockmaker's own minute is stopped (orologiaio.luau)
K.hush = function(_: number) end :: (number) -> ()      -- the stone brides stay stone for so many seconds
K.floor = function(_: number, _: number, _: number): number? return nil end :: (number, number, number) -> number?
K.near = function(_: string, _: number, _: number, _: number, _: number): number return 0 end :: (string, number, number, number, number) -> number
K.all = {} :: { Troupe }

function K.new(): Troupe
    local t = {} :: Troupe
    t.bodies = {}
    t.hit = function(b, m, fx, fz) return K.sends(b, m, fx, fz) end
    t.step = function() end
    t.busy = function() end
    t.shut = function(b) return b.spent end
    t.grazed = function() end
    t.stepped = function(b) if b.does ~= "fly" and not b.spent then K.does(b, "stagger", "stagger"); b.out = 0.6 end end
    t.taunted = function() end
    t.slashed = function() return false end
    table.insert(K.all, t)
    return t
end
function K.whose(id: number): (Troupe?, Body?)
    for _, t in K.all do
        local b = t.bodies[id]
        if b then return t, b end
    end
    return nil, nil
end

function K.sound(name: string, x: number, y: number, z: number) core.play_sound("cimitero:" .. name, x, y + 1.2, z) end
function K.tell(kind: string, x: number, y: number, z: number) core.net.send(0, string.format("%s\t%.2f\t%.2f\t%.2f", kind, x, y, z)) end
-- The red glint that says one is about to.
function K.glint(b: Body)
    core.net.send(0, `lampo\t{b.id}\t1`)
    local x, y, z = core.mob_pos(b.id)
    if x and y and z then core.play_sound("cimitero:lampo", x, y + 2, z) end
end

function K.kind(name: string, health: number, speed: number, voice: string?)
    local kind = "cimitero:" .. name
    core.register_mob(kind, core.register_model(kind, name .. ".gltf"), health, speed, "worker", 0, 1, 1, "", 1, nil, false, nil, false, "mod:never")
    if voice then core.mob_voice(kind, voice) end
end
function K.model(name: string) core.register_model("cimitero:" .. name, name .. ".gltf") end

function K.spawn(t: Troupe, g: any, name: string, x: number, y: number, z: number, slot: number): Body?
    local id = core.spawn_mob("cimitero:" .. name, x, y, z)
    if id == 0 then return nil end
    A.born(id)
    core.mob_undying(id, true)
    local b: Body = { id = id, g = g, does = "", t = 0, clip = "", held = "", y = y, still = 0, out = 0, after = nil, spent = false, slot = slot, hits = 0, rests = 0,
                      hp = core.mob_life(id) or 1, weight = 1, broken = false, home = "", p = 0, fx = 0, fz = 1 }
    t.bodies[id] = b
    return b
end
function K.act(b: Body, clip: string)
    if b.clip ~= clip then
        b.clip = clip
        core.mob_act(b.id, clip, b.held)
    end
end
function K.does(b: Body, what: string, clip: string)
    b.does, b.t, b.hits = what, 0, 0
    K.act(b, clip)
end
-- The same one, looking otherwise.
function K.becomes(b: Body, name: string)
    core.mob_become(b.id, "cimitero:" .. name)
    core.mob_undying(b.id, true)
    core.mob_act(b.id, b.clip, b.held)
end
-- Its wounds, once half its health is gone.
function K.wounds(b: Body, name: string, least: number)
    local hp = core.mob_life(b.id)
    if hp and hp <= least and not b.broken then
        b.broken = true
        K.becomes(b, name)
        local x, y, z = core.mob_pos(b.id)
        if x and y and z then
            K.tell("spezza", x, y + 1.2, z)
            K.sound("novelli_crepa", x, y, z)
        end
    end
end
-- As lottatori.luau has its own dead take a blow. For T.hit.
function K.sends(b: Body, m: any, fx: number, fz: number): (number, boolean)
    local flying = b.does == "fly"
    b.after = function()
        local what = K.F.sent(b.id, m, fx, fz, flying, b.weight)
        K.does(b, what, if what == "fly" then "airborne" else what)
        b.out = m.stop
    end
    return m.damage, false
end
-- What a body in the air, on its back or reeling does by itself; true while it does. Then it `home`s.
function K.reels(b: Body, dt: number): boolean
    local x, y, z = core.mob_pos(b.id)
    if x == nil or y == nil or z == nil then return true end
    b.still = if math.abs(y - b.y) < 0.004 then b.still + dt else 0
    b.y = y
    if b.does == "fly" then
        if b.t > 0.25 and b.still > 0.1 then
            K.does(b, "down", "down")
            K.tell("terra", x, y, z)
        end
    elseif b.does == "down" then
        if b.t > 0.7 then K.does(b, "rise", "rise") end
    elseif b.does == "rise" then
        if b.t > 0.8 then K.does(b, b.home, "") end
    elseif b.does == "stagger" then
        if b.t > math.max(b.out, 0.4) then K.does(b, b.home, "") end
    else
        return false
    end
    return true
end
-- A blow of one of them that lands on another: as good as a player's, and nothing of what it is guards it.
function K.crosses(id: number, m: any, times: number, fx: number, fz: number, p: number): boolean
    local _, b = K.whose(id)
    if b == nil or b.spent then return false end
    local x, y, z = core.mob_pos(id)
    if x == nil or y == nil or z == nil then return false end
    b.echoed = true
    local full = K.F.struck(id, m, fx, fz, p)
    b.echoed = nil
    if full <= 0 then return false end
    local r = core.mob_hurt(id, math.ceil(full * times), x - fx, z - fz)
    K.F.thrown(id)
    core.net.send(0, string.format("urto\t%.2f\t%.2f\t%.2f\t0", x, y + 1.1, z))
    K.stile.hit(p, "eco", id, r == 2)
    return true
end
-- A word on what somebody has not understood yet: once each, while the world is on.
local taught: { [string]: boolean } = {}
function K.teaches(p: number, what: string, says: string)
    local key = what .. p
    if taught[key] then return end
    taught[key] = true
    core.notice(p, says)
end
-- Dead: the engine has it fall by its own clip.
function K.falls(t: Troupe, b: Body, fx: number, fz: number)
    local x, _, z = core.mob_pos(b.id)
    t.bodies[b.id] = nil
    core.mob_undying(b.id, false)
    core.mob_hurt(b.id, 9999, (x or 0) - fx, (z or 0) - fz)
end
function K.gone(t: Troupe, b: Body)
    A.left(b.id)
    core.mob_remove(b.id)
    t.bodies[b.id] = nil
end

function K.nearest(x: number, y: number, z: number): (number, number)
    local p, far = 0, math.huge
    for _, q in core.players() do
        local ax, ay, az = core.player_pos(q)
        if ax and ay and az then
            local d = math.sqrt((ax - x) ^ 2 + (az - z) ^ 2) + math.abs(ay - y)
            if d < far then p, far = q, d end
        end
    end
    return p, far
end
-- Whether one may stand there, coming from about that height.
function K.clear(x: number, y: number, z: number): boolean
    local h = K.floor(x, y, z)
    return h ~= nil and math.abs(h - y) < 1.1
end
function K.settle(x: number, y: number, z: number, dt: number): number
    local h = K.floor(x, y, z)
    return if h then y + math.clamp(h - y, -5 * dt, 5 * dt) else y
end
function K.turn(a: number, to: number, most: number): number
    return a + math.clamp((to - a + math.pi) % (2 * math.pi) - math.pi, -most, most)
end

return K
