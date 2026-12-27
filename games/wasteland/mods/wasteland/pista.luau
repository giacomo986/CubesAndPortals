--!strict
-- What makes the Grand Prix (gara.luau) hard, besides who drives in it.
--
-- The rivals' grapples: whoever has somebody ahead within a rope's reach takes
-- aim at them (a red line, for most of a second: who swerves then is missed),
-- fires, and for two seconds is pulled along by who is caught, who goes the
-- slower for it. The one ahead may be the player, and may be another of them.
-- The player's way out is a sharp turn or the nitro: the rope strains, and
-- snaps, and whoever held it loses the road for a moment. One at a time on the
-- player, and then some peace.
--
-- And the people of the wasteland who come to watch, along the edge, with
-- bombs made of paint tins: thrown at where somebody is about to be, red on
-- the ground while they fly. Who is there is hurt, and slowed. They are taken
-- by the harpoon and knocked down by the buggy as anybody is, and are there
-- again at the next race: they are its public, not enemies to be used up.
-- A harpoon on a bomb, or on who holds one, and it goes to whoever is behind
-- the player. There are more of them on the walls of the short way (L.short).
--
-- Each of the three has his own manner (`kind`): the first rams, the second is
-- always at his grapple, the third leaves oil behind him. And who is pulled
-- along on a rope, the player too, is slung ahead when it comes off.
-- How much there is of it all depends on the cup (LEVELS).
-- pubblico.luau is what a player's machine draws of it.
local L = require("./layout")
local C = require("./cose")
local W = require("./banda")
local B = require("./buggy")
local H = require("./arpione")
local M = {}
local Y, LAP = L.G + 1, L.LAP

-- One in the race, as gara.luau has them: `id` 0 is the player.
export type Racer = { id: number, d: number, lat: number, want: number, thinks: number, v: number, spin: number, boost: number, kind: number, rush: number }
type Hook = { by: Racer, to: Racer, does: string, t: number, lat: number, strain: number, was: number }
local NEAR, FAR = 6, 24                   -- how far ahead somebody is grappled
local AIMS, HOLDS, MISSED = 0.9, 2.0, 1.7 -- seconds, seconds, metres
local SLOWED, PULLED, SLUNG = 0.62, 4.5, 2.5
local hooks: { Hook } = {}
local ready: { [number]: number } = {}    -- when each of them may again
local peace = 0.0                         -- and when the player may be taken again
local burnt = 0.0                         -- until when a bomb slows the player
local slips = 0.0                         -- and until when they are on oil
-- For each cup: how many throw, along the track and on the short way; how many bombs at once; how long they, and those with
-- the grapples, wait; how much faster the three are; and how far from a bomb one is caught by it, in metres.
type Level = { posts: number, walls: number, bombs: number, waits: number, faster: number, round: number }
local LEVELS: { Level } = {
    { posts = 8, walls = 3, bombs = 2, waits = 1.35, faster = 0.6, round = 3 },
    { posts = 12, walls = 4, bombs = 3, waits = 1, faster = 1.6, round = 4 },
    { posts = 16, walls = 5, bombs = 4, waits = 0.7, faster = 2.6, round = 5 },
}
local level = LEVELS[1]
function M.harder(): number return level.faster end
-- Whom the player's own harpoon has, and until when it slings them on.
local tow: { to: Racer, t: number }? = nil
local slung = 0.0
local SLING = 1.5
local function winch(): boolean return (tonumber(core.storage_get("gara_coppa")) or 0) >= 2 end

local function at(d: number, lat: number): (number, number, number, number)
    local x, z, hx, hz = L.track(L.START + d)
    return x - hz * lat, z + hx * lat, hx, hz
end
local function sound(name: string, x: number, z: number) core.play_sound("wasteland:" .. name, x, Y + 1, z) end
-- 0 over, 1 takes aim, 2 holds, 3 has missed.
local function tells(p: number, h: Hook, state: number)
    local text = `rampino\t{h.by.id}\t{h.to.id}\t{state}`
    if h.to.id == 0 then B.tells(p, text) else core.net.send(0, text .. "\t0") end
end
local function lets(p: number, i: number)
    local h = hooks[i]
    tells(p, h, 0)
    core.mob_act(h.by.id, "idle")
    ready[h.by.id] = W.clock + (if h.by.kind == 2 then 2.5 + math.random() * 2 else 11 + math.random() * 6) * level.waits
    if h.to.id == 0 then peace = W.clock + 6 end
    table.remove(hooks, i)
end
local function tied(o: Racer): boolean
    for _, h in hooks do if h.by == o or h.to == o then return true end end
    return tow ~= nil and tow.to == o
end

local function grapples(p: number, all: { Racer }, dt: number)
    for i = #hooks, 1, -1 do
        local h = hooks[i]
        local by, to = h.by, h.to
        h.t += dt
        local x, z = at(by.d, by.lat)
        if by.spin > 0 or to.spin > 0 and to.id ~= 0 or to.lat < -15 then
            if h.does == "tiene" then sound("corda_strappa", x, z) end
            lets(p, i)
        elseif h.does == "mira" then
            h.lat += math.clamp(to.lat - h.lat, -3 * dt, 3 * dt)
            if h.t < AIMS then continue end
            sound("arpione_spara", x, z)
            local gap = to.d - by.d
            if math.abs(to.lat - h.lat) > MISSED or gap > FAR + 6 or gap < 2 then
                tells(p, h, 3)
                h.does, h.t = "perso", 0
            else
                h.does, h.t, h.was = "tiene", 0, to.lat
                tells(p, h, 2)
                core.mob_act(by.id, "tira")
                local tx, tz = at(to.d, to.lat)
                sound("arpione_prende", tx, tz)
                C.burst("scoppio", tx, Y + 0.9, tz)
            end
        elseif h.does == "perso" then
            if h.t > 0.7 then lets(p, i) end
        else
            by.boost = math.max(by.boost, PULLED)
            if to.id == 0 then
                -- What a sharp turn and the nitro do to the rope.
                local aside = math.abs(to.lat - h.was) / dt
                h.was = to.lat
                local more = math.max(0, math.min(aside, 12) - 2.5) * 0.36 + (if to.v > B.TOP * SLOWED * 1.12 and h.t > 0.6 then 1.5 else 0)
                h.strain = math.max(0, h.strain + (if more > 0 then more else -0.5) * dt)
                core.net.send(p, string.format("strappo\t%.2f\t%.2f", math.min(1, h.strain), math.max(0, 1 - h.t / HOLDS)))
                if h.strain >= 1 then
                    by.spin = 0.9
                    by.boost = 0
                    sound("corda_strappa", x, z)
                    core.play_sound("wasteland:moltiplicato_hurt", x, Y + 1.5, z)
                    core.net.send(p, "grida\tCorda spezzata!")
                    lets(p, i)
                    continue
                end
            end
            if h.t > HOLDS or to.d - by.d < 2.6 then
                -- Let go with the speed it has got them.
                by.boost = SLUNG
                sound("corda_strappa", x, z)
                lets(p, i)
            end
        end
    end
    if #hooks >= 2 then return end
    for _, by in all do
        if by.id == 0 or by.spin > 0 or tied(by) then continue end
        if ready[by.id] == nil then ready[by.id] = W.clock + (if by.kind == 2 then 4 else 10 + math.random() * 8) * level.waits end
        if W.clock < ready[by.id] then continue end
        local best: Racer?, far = nil, FAR + 0.0
        for _, to in all do
            local gap = to.d - by.d
            if to == by or gap < NEAR or gap > FAR or to.spin > 0 or tied(to) or to.id == 0 and (W.clock < peace or to.lat < -15) then continue end
            -- The player sooner than another of him.
            local seems = if to.id == 0 then gap * 0.6 else gap
            if seems < far then best, far = to, seems end
        end
        if best == nil then
            ready[by.id] = W.clock + 0.5
            continue
        end
        local h: Hook = { by = by, to = best, does = "mira", t = 0, lat = best.lat, strain = 0, was = best.lat }
        table.insert(hooks, h)
        tells(p, h, 1)
        C.burst("lampo", 0, 0, 0, by.id, 2.1)
        if best.id == 0 then sound("tamburo_clic", at(best.d, best.lat)) end
        return
    end
end
-- How much of their speed somebody keeps, being held back.
function M.slowed(o: Racer): number
    for _, h in hooks do if h.does == "tiene" and h.to == o then return SLOWED end end
    if tow and tow.to == o then return 0.78 end
    return 1
end

-- ------------------------------------------------ the player's own rope, and the sling
function M.towing(_: number, o: Racer): boolean return tow ~= nil and tow.to == o end
function M.tows(p: number, me: Racer, o: Racer): boolean
    local gap = o.d - me.d
    if tow or gap < 4.5 or gap > 27 or me.lat < -15 then return false end
    tow = { to = o, t = 0 }
    B.tells(p, `traino\t{o.id}`)
    core.play_sound("wasteland:moltiplicato_hurt", at(o.d, o.lat), Y + 1.5, (select(2, at(o.d, o.lat))))
    return true
end
-- Lets go of them; and if it has pulled for long enough, on one goes.
function M.slings(p: number): boolean
    local w = tow
    if w == nil or w.t < 0.35 then return false end
    tow = nil
    B.tells(p, "traino\t0")
    local o = w.to
    local x, z = at(o.d, o.lat)
    sound("corda_strappa", x, z)
    o.spin = math.max(o.spin, 1.1)
    if w.t > 0.7 then
        slung = W.clock + SLING
        core.net.send(p, "fionda")
        local px, py, pz = core.player_pos(p)
        if px and py and pz then core.play_sound("wasteland:arpione_spara", px, py + 1, pz) end
    end
    return true
end
local function pulls(p: number, me: Racer, dt: number)
    local w = tow
    if w == nil then return end
    w.t += dt
    local gap = w.to.d - me.d
    if w.t > HOLDS or gap < 3.4 or gap > 34 or w.to.spin > 0 or me.lat < -15 then
        w.t = math.max(w.t, 0.36)
        M.slings(p)
    end
end
-- What the player's buggy can do now: how fast, and how it steers.
function M.drives(): (number, number)
    local k, turn = 1.0, 2.5
    for _, h in hooks do if h.does == "tiene" and h.to.id == 0 then k = SLOWED end end
    if W.clock < burnt then k = math.min(k, 0.5) end
    if W.clock < slips then k, turn = math.min(k, 0.8), 0.7 end
    if tow then k *= if winch() then 1.24 else 1.17
    elseif W.clock < slung then k *= 1 + (if winch() then 0.52 else 0.38) * math.min(1, (slung - W.clock) / SLING * 1.6) end
    -- By half metres, since it is told to the player's machine whenever it changes; and a trace of how it steers, that a
    -- change of that alone is told too.
    return math.floor(B.TOP * k * 2 + 0.5) / 2 + turn * 0.001, turn
end

-- ------------------------------------------------ he who rams
type Ram = { by: Racer, to: Racer, t: number, hit: boolean }
local ram: Ram? = nil
local rams_at = 0.0
local WARNS, CHARGES = 0.8, 2.4
local function rams(p: number, all: { Racer }, dt: number)
    local a = ram
    if a then
        a.t += dt
        local by, to = a.by, a.to
        local gap = to.d - by.d
        if a.hit or by.spin > 0 or tied(by) or a.t > WARNS + CHARGES or math.abs(gap) > 22 or to.lat < -13.5 then
            ram, rams_at = nil, W.clock + (7 + math.random() * 5) * level.waits
            core.net.send(0, "sperona\t0\t0")
            return
        end
        by.want, by.thinks = to.lat, 1
        if a.t < WARNS then
            by.boost = if gap < 3 then -4 else 0.5
            by.want = math.clamp(to.lat + (if by.lat > to.lat then 4 else -4), -12, 12)
            return
        end
        by.boost = math.clamp(gap * 1.6, -5, 5.5)
        by.rush = 7
        if to.id ~= 0 and math.abs(gap) < 2.4 and math.abs(to.lat - by.lat) < 2 then
            a.hit = true
            to.spin = 1.3
            to.lat = math.clamp(to.lat + (if to.lat > by.lat then 2 else -2), -13, 13)
            local x, z = at(to.d, to.lat)
            sound("lamiera_urto", x, z)
            C.burst("scoppio", x, Y + 0.7, z)
        end
        return
    end
    if W.clock < rams_at then return end
    for _, by in all do
        if by.kind ~= 1 or by.spin > 0 or tied(by) then continue end
        local best: Racer?, far = nil, 16.0
        for _, to in all do
            local gap = to.d - by.d
            local seems = if to.id == 0 then math.abs(gap) * 0.6 else math.abs(gap)
            if to ~= by and gap > -5 and to.spin <= 0 and to.lat > -13 and seems < far then best, far = to, seems end
        end
        if best then
            ram = { by = by, to = best, t = 0, hit = false }
            core.net.send(0, `sperona\t{by.id}\t0`)
            if best.id == 0 then core.net.send(p, `sperona\t{by.id}\t1`) end
            sound("camion_clacson", at(by.d, by.lat))
        end
    end
end
-- They have touched, the player and he: whether that was it.
function M.rammed(_: number, o: { id: number }): boolean
    local a = ram
    if a == nil or a.by.id ~= o.id or a.t < WARNS or a.to.id ~= 0 then return false end
    a.hit = true
    return true
end

-- ------------------------------------------------ and he who leaks
type Patch = { d: number, lat: number, t: number, n: number, own: number }
local oil: { Patch } = {}
local oils, oil_at = 0, 0.0
local function leaks(p: number, all: { Racer }, dt: number)
    for i = #oil, 1, -1 do
        local s = oil[i]
        s.t += dt
        if s.t > 15 then
            C.drop("olio" .. s.n)
            table.remove(oil, i)
            continue
        end
        local x, z, hx, hz = at(s.d, s.lat)
        C.thing("olio" .. s.n, "wasteland:pozza", x, Y + 0.03, z, s.n, 0, 0, 1.45 * math.min(1, s.t * 4, (15 - s.t) * 2))
        for _, o in all do
            local gap = (o.d - s.d + LAP / 2) % LAP - LAP / 2
            if o.id == s.own or s.t < 0.4 or o.spin > 0 or math.abs(gap) > 1.7 or math.abs(o.lat - s.lat) > 1.9 or o.v < 5 then continue end
            if o.id == 0 then
                if W.clock < slips then continue end
                slips = W.clock + 1.1
                local side = if math.random() < 0.5 then -5 else 5
                core.player_launch(p, math.clamp(hx * o.v * 0.8 - hz * side, -15.5, 15.5), 0, math.clamp(hz * o.v * 0.8 + hx * side, -15.5, 15.5), 0.35)
                core.net.send(p, "grida\tOlio!")
            else
                o.spin = 0.9
                o.v *= 0.7
            end
            sound("spurgo_scivola", x, z)
        end
    end
    if W.clock < oil_at then return end
    for _, by in all do
        if by.kind ~= 3 or by.spin > 0 or by.v < 8 or #oil >= 4 then continue end
        for _, to in all do
            local gap = by.d - to.d
            if to ~= by and gap > 5 and gap < 45 then
                oils += 1
                table.insert(oil, { d = by.d - 1.9, lat = by.lat, t = 0, n = oils, own = by.id })
                oil_at = W.clock + (4.5 + math.random() * 4) * level.waits
                sound("spurgo_getto", at(by.d, by.lat))
                return
            end
        end
    end
end

-- ------------------------------------------------ whoever has come to watch
W.kind("abitante", 3)
core.register_item("wasteland:bomba", 1)
W.model("bomba_held")
local SEEN = 115
local THROWS, FLIES = 0.75, 1.3                  -- the clip's own moment of letting go; in the air
local NARROW = 0.72                              -- of a bomb's round, on the short way: there is no room there
type Watcher = { id: number, d: number, lat: number, x: number, y: number, z: number, does: string, t: number, next: number, tx: number, tz: number, hp: number, out: boolean, towed: boolean, wall: number?, empty: number }
-- `to`: sent back by the player, and at whom.
type Bomb = { n: number, x0: number, y0: number, z0: number, x: number, z: number, t: number, long: number, r: number, to: Racer? }
local watchers: { Watcher } = {}
local bombs: { Bomb } = {}
local thrown = 0
local mine = 0.0                                  -- when one may be thrown at the player again

local function comes()
    for k = 1, level.posts do
        -- None by the line, where there is the start to be made and where one comes in.
        local d = 70 + (LAP - 110) * (k - 0.5) / level.posts
        local lat = if k % 3 == 0 then -14.6 else 14.6
        local x, z = at(d, lat)
        -- And none in the way of the short one.
        local s = L.short(x, z)
        if s and lat < 0 then continue end
        table.insert(watchers, { id = 0, d = d, lat = lat, x = x, y = Y, z = z, does = "", t = 0, next = 0, tx = 0, tz = 0, hp = 1, out = false, towed = false, empty = 0 })
    end
    for k = 1, level.walls do
        local q = L.POSTS[k]
        local x, z, hx, hz = L.short_at(q.s)
        x, z = x - hz * q.l, z + hx * q.l
        table.insert(watchers, { id = 0, d = (L.near(x, z)) - L.START, lat = -30, x = x, y = Y + 3, z = z, does = "", t = 0, next = 0, tx = 0, tz = 0, hp = 1, out = false, towed = false, wall = q.s, empty = 0 })
    end
end
local function off(w: Watcher)
    w.out = true
    if w.id == 0 then return end
    local x, y, z = core.mob_pos(w.id)
    if x and y and z then
        C.burst("polvere", x, y, z)
        core.play_sound("wasteland:moltiplicato_hurt", x, y + 1.5, z)
    end
    core.mob_undying(w.id, false)
    core.mob_health(w.id, 1)
    core.mob_hurt(w.id, 9, w.x, w.z)
    w.id = 0
end
table.insert(W.prey, function(offer: (number, number, (number) -> W.Catch?) -> ())
    for _, w in watchers do
        if w.id == 0 or w.towed then continue end
        offer(w.id, 1.2, function(_: number): W.Catch?
            w.towed = true
            core.mob_act(w.id, "trascinato")
            return {
                whole = 1,
                hurts = function(n: number)
                    w.hp -= n
                    if w.hp <= 0 and not w.out then off(w) end
                end,
                lets = function() if not w.out then off(w) end end,
                over = function(): boolean return w.out end,
            }
        end)
    end
end)

local function bursts(p: number, all: { Racer }, b: Bomb)
    core.net.send(0, string.format("scoppia\t%.2f\t%.2f\t%.1f", b.x, b.z, b.r))
    sound("bomba_scoppia", b.x, b.z)
    for _, o in all do
        if o.id == 0 then continue end
        local x, z = at(o.d, o.lat)
        local far = (x - b.x) ^ 2 + (z - b.z) ^ 2
        if far < b.r * b.r or b.to == o and far < 81 then
            if b.to then o.spin = 2 end
            o.spin = math.max(o.spin, 1.2)
            o.v *= 0.5
        end
    end
    for _, q in core.players() do
        local x, y, z = core.player_pos(q)
        if x == nil or y == nil or z == nil or math.abs(y - Y) > 3 then continue end
        local dx, dz = x - b.x, z - b.z
        local d = math.sqrt(dx * dx + dz * dz)
        if d > b.r + 0.4 or b.to and q == p then continue end
        -- It hurts, and never kills: the race is what is lost by it.
        local hp = core.health(q)
        if hp > 2 then core.damage(q, math.min(3, hp - 2)) end
        core.net.send(q, "botta")
        if q == p then burnt = W.clock + 1.6
        else core.player_launch(q, dx / math.max(d, 0.1) * 7, 4, dz / math.max(d, 0.1) * 7, 0.4) end
    end
end
local function flies(x0: number, y0: number, z0: number, x: number, z: number, long: number, r: number, to: Racer?)
    thrown += 1
    table.insert(bombs, { n = thrown, x0 = x0, y0 = y0, z0 = z0, x = x, z = z, t = long, long = long, r = r, to = to })
    core.net.send(0, string.format("bomba\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.1f\t%d", x0, y0, z0, x, z, long, r, thrown))
    sound("bomba_lancia", x0, z0)
end
-- The player's harpoon on a bomb in the air, or on whoever has one in their hand: it goes to whoever is behind, or, there
-- being nobody, to the nearest ahead. `sure`: how near to the crosshair there is something else to be taken.
function M.snatches(p: number, all: { Racer }, sure: number): boolean
    local px, _, pz = core.player_pos(p)
    if px == nil or pz == nil then return false end
    local best, bx, by, bz = math.min(sure, 1), 0.0, 0.0, 0.0
    local bomb: number?, who: Watcher? = nil, nil
    for i, b in bombs do
        if b.to then continue end
        local q = 1 - b.t / b.long
        local x, z = b.x0 + (b.x - b.x0) * q, b.z0 + (b.z - b.z0) * q
        local y = b.y0 + (Y + 0.2 - b.y0) * q + math.sin(q * math.pi) * 5
        local far = math.sqrt((x - px) ^ 2 + (z - pz) ^ 2)
        if far > 30 then continue end
        -- Nobody aiming, it takes the one that is coming down on them.
        local off = H.off(p, x, y, z, 2.2) or if far < 16 and sure >= 5 then 0.5 else 9
        if off < best then best, bomb, who, bx, by, bz = off, i, nil, x, y, z end
    end
    for _, w in watchers do
        if w.id == 0 or w.out or w.towed or W.clock < w.empty or w.does == "lancia" and w.t >= THROWS then continue end
        local far = math.sqrt((w.x - px) ^ 2 + (w.z - pz) ^ 2)
        if far > 28 then continue end
        local off = H.off(p, w.x, w.y + 1.5, w.z, 1.5) or if far < 20 and sure > 5 then 0.8 else 9
        if off < best then best, bomb, who, bx, by, bz = off, nil, w, w.x, w.y + 1.8, w.z end
    end
    if bomb == nil and who == nil then return false end
    if bomb then
        core.net.send(0, `ripresa\t{bombs[bomb].n}`)
        table.remove(bombs, bomb)
    end
    if who then
        who.does, who.empty, who.next = "tifo", W.clock + 6, W.clock + 7
        core.mob_act(who.id, "tifo", "")
        core.play_sound("wasteland:moltiplicato_hurt", who.x, who.y + 1.5, who.z)
    end
    B.shot(p, bx, by, bz, "no")
    sound("arpione_prende", bx, bz)
    C.burst("scoppio", bx, by, bz)
    local me = all[1]
    local to: Racer?, near = nil, 1e9
    for _, o in all do
        if o.id == 0 then continue end
        local gap = me.d - o.d
        -- One who is far behind has had enough.
        local seems = if gap > 0 and gap < 45 then gap elseif gap <= 0 then 100 - gap else 300 + gap
        if seems < near then to, near = o, seems end
    end
    if to then
        local x, z = at(to.d + to.v * 1.1, to.lat)
        flies(bx, by, bz, x, z, 1.1, level.round, to)
    end
    core.net.send(p, "grida\tRispedita!")
    return true
end
local function throws(p: number, all: { Racer }, dt: number)
    for i = #bombs, 1, -1 do
        local b = bombs[i]
        b.t -= dt
        if b.t <= 0 then
            table.remove(bombs, i)
            bursts(p, all, b)
        end
    end
    local px, _, pz = core.player_pos(p)
    if px == nil or pz == nil then return end
    local driven = B.driving[p]
    for _, w in watchers do
        if w.out or w.towed then continue end
        local far = math.sqrt((w.x - px) ^ 2 + (w.z - pz) ^ 2)
        if w.id == 0 then
            if far > SEEN then continue end
            if w.wall == nil then w.y = W.floor(w.x, Y + 1, w.z) or Y end
            w.id = core.spawn_mob("wasteland:abitante", w.x, w.y, w.z)
            if w.id == 0 then continue end
            core.mob_undying(w.id, true)
            w.does, w.next = "tifo", W.clock + math.random() * 2
            core.mob_act(w.id, "tifo", "wasteland:bomba")
        elseif far > SEEN + 25 then
            core.mob_remove(w.id)
            w.id = 0
            continue
        end
        -- Too near the edge: that is on whoever stands there.
        if far < 2 and driven and driven.v > 6 then
            off(w)
            sound("lamiera_urto", w.x, w.z)
            continue
        end
        w.t += dt
        core.mob_place(w.id, w.x, w.y, w.z)
        if w.does == "lancia" then
            core.mob_face(w.id, w.tx, w.tz)
            if w.t >= THROWS and w.t - dt < THROWS then
                core.mob_act(w.id, "bomba", "")
                flies(w.x, w.y + 2, w.z, w.tx, w.tz, FLIES, level.round * (if w.wall then NARROW else 1))
            elseif w.t > 1.5 then
                w.does, w.next = "tifo", W.clock + (3.5 + math.random() * 3) * level.waits
                core.mob_act(w.id, "tifo", "wasteland:bomba")
            end
            continue
        end
        core.mob_face(w.id, px, pz)
        if w.empty > 0 and W.clock >= w.empty then
            w.empty = 0
            core.mob_act(w.id, "tifo", "wasteland:bomba")
        end
        if W.clock < w.next or #bombs >= level.bombs + (if w.wall then 1 else 0) then continue end
        if w.wall then
            -- On the walls they have eyes for nobody else.
            local s, l = L.short(px, pz)
            if s == nil or not L.cutting(px, pz) or W.clock < mine or driven == nil or driven.v < 5 then continue end
            local to = s + driven.v * (THROWS + FLIES)
            if to < w.wall - 24 or to > w.wall + 20 then continue end
            mine = W.clock + 1.5 * level.waits
            local x, z, hx, hz = L.short_at(math.min(to + math.random() * 3, L.CUT - 4))
            local aside = math.clamp(l + math.random() * 2 - 1, -3.4, 3.4)
            w.does, w.t, w.tx, w.tz = "lancia", 0, x - hz * aside, z + hx * aside
            core.mob_act(w.id, "bomba", "wasteland:bomba")
            C.burst("lampo", 0, 0, 0, w.id, 2.3)
            continue
        end
        -- At where somebody will be when it comes down.
        local best: Racer?, bx, bz = nil, 0.0, 0.0
        for _, o in all do
            if o.v < 5 or o.id == 0 and (W.clock < mine or o.lat < -14) then continue end
            local ahead = o.d + o.v * (THROWS + FLIES)
            local gap = (ahead - w.d + LAP / 2) % LAP - LAP / 2
            if math.abs(gap) > 20 then continue end
            if best == nil or o.id == 0 or math.random() < 0.4 and best.id ~= 0 then
                best = o
                bx, bz = at(ahead + math.random() * 3 - 1, math.clamp(o.lat + math.random() * 3 - 1.5, -12, 12))
            end
        end
        if best == nil then continue end
        if best.id == 0 then mine = W.clock + 3.2 * level.waits end
        w.does, w.t, w.tx, w.tz = "lancia", 0, bx, bz
        core.mob_act(w.id, "bomba", "wasteland:bomba")
        C.burst("lampo", 0, 0, 0, w.id, 2.3)
    end
end

function M.starts(cup: number)
    M.ends()
    level = LEVELS[cup]
    peace, mine, burnt = W.clock + 9, W.clock + 6, 0
    rams_at, oil_at = W.clock + 12, W.clock + 9
    comes()
end
function M.ends()
    for _, w in watchers do if w.id ~= 0 and core.mob_pos(w.id) then core.mob_remove(w.id) end end
    table.clear(watchers)
    table.clear(bombs)
    table.clear(hooks)
    table.clear(ready)
    for _, s in oil do C.drop("olio" .. s.n) end
    table.clear(oil)
    tow, ram, slung, slips = nil, nil, 0, 0
    core.net.send(0, "pista")
end
-- Every tick of the race, before anybody moves; `player` first.
function M.steps(p: number, all: { Racer }, dt: number)
    pulls(p, all[1], dt)
    grapples(p, all, dt)
    rams(p, all, dt)
    leaks(p, all, dt)
    throws(p, all, dt)
end
-- The player has been put back on the track, and stands there for so long: no rope is left on them, and nobody goes for
-- them until they are off again.
function M.spares(p: number, long: number)
    for i = #hooks, 1, -1 do if hooks[i].to.id == 0 then lets(p, i) end end
    if tow then
        tow = nil
        B.tells(p, "traino\t0")
    end
    local a = ram
    if a and a.to.id == 0 then
        ram = nil
        core.net.send(0, "sperona\t0\t0")
    end
    local till = W.clock + long + 2
    peace, mine, rams_at = math.max(peace, till), math.max(mine, till), math.max(rams_at, till)
    slung, slips, burnt = 0, 0, 0
end
-- Whether any of the ropes is still out: the race is over, and they are let go.
function M.quiet(p: number)
    for i = #hooks, 1, -1 do lets(p, i) end
    if tow then B.tells(p, "traino\t0") end
    if ram then core.net.send(0, "sperona\t0\t0") end
    tow, ram, slung = nil, nil, 0
end
return M
