--!strict
-- A meeting with Pepe and Bruno, for whichever world it is in. The world says
-- where: its mod sends "miccia:stage" now and then for each player who is near
-- a place that will do (inferno: a fortress's bridge; backrooms: a house with
-- the light on), or the play itself, where the place is always the same (its
-- `spot`), and if that player has not had this meeting yet the two are put
-- there, quarrelling, until somebody comes close enough to be spoken to; or
-- they are only heard, until that player finds them (`hidden`, S.go).
-- What is said and done is the world's play (inferno.luau, front.luau...).
--
-- A place on the stage is { along, aside }: along towards whoever comes, aside
-- to their left. Sounds and drawings go over the mod's own channel (fx.luau).
local C = require("./conto")
local F = require("./faces")
local T = require("./talk")
local V = require("./voci")

export type At = { number }
export type Show = {
    x: number, y: number, z: number, dx: number, dz: number,
    actors: { [string]: T.Actor }, state: "hidden" | "opening" | "here" | "talking" | "going", since: number,
    rift: number?, called: number, calls: number, alone: number, told: boolean, number: number, soot: number,
    due: number?,                        -- somebody has found them (S.go): they begin with that player
    lamp: { number }?,                   -- where the play has moved its light: x y z, and which
    said: number,                        -- when the world last said they may be here
    with: { number },                    -- those they began with, whoever they speak to first
    doing: { [string]: string },         -- the clip each was last asked for (S.act)
    runs: { [string]: string },          -- who is on his way somewhere in the middle of it, and what he has in his hand (S.goes)
    looks: { [string]: { number } },     -- x z till: what one of them turns to instead of whoever is spoken to (S.looks)
}
-- Always there: whoever comes within `see` nodes brings them; /miccia here puts a player at `from`, looking that way.
export type Spot = { x: number, y: number, z: number, dx: number, dz: number, see: number, from: { number },
    inside: { number }?,                 -- where /evento puts them once the two are there: past what is in the way, or for a better sight; and what is looked at from there
}
export type Play = {
    place: string,
    rift: boolean,                       -- they come out of one, with a bang; or else they are there already
    stands: { [string]: At }, exit: At,
    near: number,                        -- nodes: whoever comes this close is spoken to
    notice: string?,                     -- what those about hear as they come
    calls: { { string } },               -- who, look, line: between the two of them while they wait
    lamp: { number }?,                   -- it is dark there: a light, along and up, and which (fx.luau)
    chases: { string },                  -- how the kinds begin of the creatures that leave them alone
    holds: string?,                      -- the item in Pepe's hand
    laid: ((Show) -> ())?,               -- what is put there before they are seen,
    ready: ((Show) -> boolean)?,         -- and whether it still can be
    steps: (Show, boolean) -> { T.Step },   -- the second: whoever they speak to never met them before
    spot: Spot?,
    hidden: boolean?,                    -- not to be seen until S.go: only their words, now and then; gone once the world says no more
    apart: number?,                      -- ticks between two of their words, when not CALL
    slow: boolean?,                      -- whoever goes by at speed (a kart) is not spoken to until they stop
    heard: ((Show, number, string) -> ())?,   -- a word from a player's machine
    waits: boolean?,                     -- seen, but they speak to nobody until S.go
    calm: number?,                       -- nodes: not with a creature that fights this close
    every: ((Show) -> ())?,              -- each tick, from the first to the last
    opens: ((Show, number) -> ())?,      -- /evento: found, as that player would have done it
    busy: ((Show) -> boolean)?,          -- being found takes them a moment: not to be spoken to before (S.go)
    ends: ((Show) -> ())?,               -- when it is over, however it is
    -- A place with more than one meeting in it (cento.luau): who has one to come, which bomb it is for those who are there,
    -- and what is kept of it instead of the place, once it has been heard; asked now and then, who to come to.
    wants: ((number) -> boolean)?,
    counts: (({ number }) -> number)?,
    heard_it: ((number, number) -> ())?,
    seeks: (() -> ())?,
    quiet: boolean?,                     -- out of their rift with no bang and no smoke
}

local S = {}
local PLAY: Play? = nil
local shows: { Show } = {}
local now = 0
local OPENING, OUT, IN, AWAY = 12, 50, 14, 110   -- ticks: a rift torn wide, open after them, open before it shuts on them; the walk to it
local CALL, LAZY = 150, 600                       -- ticks between two words while they wait; and with nobody near before they go
local RIFT, WIDE = 1.3, 48                        -- nodes: half a rift's height; one meeting in this much of the world
local ON_SOOT = 3                                 -- core.mob_wear's slot: the face has 1 and 2
local FADES = 10 * 20                             -- ticks each look of the soot stays
local SOOT: { number } = {}

local again: { [number]: boolean } = {}           -- who asked to see it once more (/miccia)
local rest: { [number]: number } = {}             -- no sooner than this tick for them
local rifts = 0

-- Things to do some ticks from now.
local later: { { at: number, fn: () -> () } } = {}
function S.after(ticks: number, fn: () -> ()) table.insert(later, { at = now + ticks, fn = fn }) end

function S.tell(what: string, ...: number)
    local w = { what }
    for _, n in { ... } do table.insert(w, string.format("%.2f", n)) end
    core.net.send(0, table.concat(w, "\t"))
end
function S.at(s: Show, at: At): (number, number, number)
    return s.x + s.dx * at[1] + s.dz * at[2], s.y, s.z + s.dz * at[1] - s.dx * at[2]
end
function S.sound(name: string, x: number, y: number, z: number) core.play_sound("miccia:" .. name, x, y, z) end

local function rift_open(x: number, y: number, z: number): number
    rifts += 1
    S.tell("rift_open", rifts, x, y, z, RIFT)
    S.sound("portal", x, y, z)
    return rifts
end
local function rift_close(id: number) S.tell("rift_close", id) end

-- A creature that is no more is drawn falling dead: these go out of sight
-- first, under the ground, and are taken away from there.
local function sink(id: number)
    local x, y, z = core.mob_pos(id)
    if x == nil then return end
    core.mob_place(id, x, y - 60, z)
    S.after(20, function() core.mob_remove(id) end)
end
S.sink = sink
local function drops(s: Show)
    local i = table.find(shows, s)
    if i then table.remove(shows, i) end
    if s.rift then rift_close(s.rift) end
    s.rift = nil
    S.tell("fuse", 0)
    S.tell("lamp", s.x, s.y, s.z, 0)
    for _, a in s.actors do sink(a.id) end
    if PLAY and PLAY.ends then PLAY.ends(s) end
end

local function lights(play: Play, s: Show)
    local l = play.lamp
    if s.lamp then S.tell("lamp", s.lamp[1], s.lamp[2], s.lamp[3], s.lamp[4])
    elseif l then S.tell("lamp", s.x + s.dx * l[1], s.y + l[2], s.z + s.dz * l[1], l[3]) end
end

function S.setup(play: Play)
    PLAY = play
    for _, who in { "pepe", "bruno" } do
        core.register_mob("miccia:" .. who, core.register_model("miccia:" .. who, who .. ".gltf"), 1000, 2.6, "worker", 0, 1, 1, "", 1, nil, false, nil, false, "mod:never")
        F.setup(who)
    end
    core.register_item("miccia:bomba", 1)
    core.register_model("miccia:bomba_held", "bomb_held.gltf")
    for n = 1, 6 do SOOT[n] = core.register_model(`miccia:pepe_soot_{n}`, `pepe_soot_{n}.gltf`) end
end

-- The two of them, there. False if there is no room for creatures.
local function comes(play: Play, s: Show, under: boolean): boolean
    for _, who in { "pepe", "bruno" } do
        local ax, ay, az = S.at(s, play.stands[who])
        local id = core.spawn_mob("miccia:" .. who, ax, if under then ay - 60 else ay, az)
        if id == 0 then
            for _, a in s.actors do core.mob_remove(a.id) end
            s.actors = {}
            return false
        end
        core.mob_undying(id, true)
        s.actors[who] = { id = id, name = if who == "pepe" then "Pepe" else "Bruno", colour = if who == "pepe" then "255,150,70" else "120,190,255",
            -- No such sound: a line that was not recorded is only read.
            voice = `miccia:{who}_talk`, beat = 20, up = if who == "pepe" then 1.1 else 1.6, face = F.new(id, who), lines = V[who] }
    end
    if play.holds then core.mob_act(s.actors.pepe.id, "", play.holds) end
    return true
end
local function puts(play: Play, x: number, y: number, z: number, dx: number, dz: number): Show?
    local s: Show = {
        x = x, y = y, z = z, dx = dx, dz = dz, actors = {}, state = "here", since = now,
        called = now, calls = 0, alone = now, told = false, number = 0, soot = 0, said = now, with = {}, doing = {}, runs = {}, looks = {},
    }
    if play.ready and not play.ready(s) then return nil end
    if play.hidden then
        s.state = "hidden"
    elseif not comes(play, s, play.rift) then
        return nil
    end
    if play.laid then play.laid(s) end
    if play.rift and not play.hidden then
        s.state, s.rift = "opening", rift_open(x, y + RIFT, z)
    end
    table.insert(shows, s)
    return s
end

local function apart(s: Show, p: number): number
    local px, py, pz = core.player_pos(p)
    if px == nil then return math.huge end
    return math.sqrt((px - s.x) ^ 2 + (py - s.y) ^ 2 + (pz - s.z) ^ 2)
end
local function wants(p: number, place: string): boolean
    if again[p] then return true end
    local play = PLAY
    if play and play.wants then return play.wants(p) end
    return not C.seen(p, place)
end

-- The world's word that this will do, for that player (core.event miccia:stage).
function S.stage(p: number, x: number, y: number, z: number, dx: number, dz: number)
    local play = PLAY
    if play == nil or T.of(p) or now < (rest[p] or 0) or #shows >= 6 then return end
    for _, s in shows do
        if (s.x - x) ^ 2 + (s.z - z) ^ 2 < WIDE * WIDE then
            s.said = now
            return
        end
    end
    if wants(p, play.place) then puts(play, x, y, z, dx, dz) end
end
-- And that there is one not far, but they are not there yet: a bang, from that way, now and then.
local lured: { [number]: number } = {}
function S.lure(p: number, x: number, y: number, z: number)
    local play = PLAY
    if play == nil or now < (lured[p] or 0) or #shows > 0 or not wants(p, play.place) then return end
    lured[p] = now + 45 * 20
    S.tell("far", x, y, z)
    S.sound("botto", x, y, z)
end
function S.again(p: number)
    again[p], rest[p] = true, 0
end
-- /miccia here, where the place is the play's own.
function S.brings(p: number)
    local at = if PLAY then PLAY.spot else nil
    if at then core.player_place(p, at.from[1], at.from[2], at.from[3], -at.dx, 0, -at.dz) end
end
-- That player has found them: a barrel broken, a door opened, a rope thrown.
function S.go(p: number)
    local play = PLAY
    if play == nil or T.of(p) or not wants(p, play.place) then return end
    for _, s in shows do
        if apart(s, p) < WIDE and (s.state == "hidden" or s.state == "here") then
            if play.busy and play.busy(s) then return end
            s.due = p
            return
        end
    end
end

-- For /evento (evento.luau), of the meeting that player is by: how far it is, or nil with none there.
local function by(p: number): Show?
    for _, s in shows do if apart(s, p) < WIDE then return s end end
    return nil :: Show?
end
function S.near(p: number): string?
    local s = by(p)
    return if s then s.state else nil
end
-- There they are: that player looks their way, from the best place for it if there is one (`inside`), and has a word from
-- them now, whenever the last one was. One placing: it is done at the end of the tick, and a second undid the first.
function S.meets(p: number)
    local s = by(p)
    local x, y, z = core.player_pos(p)
    if s == nil or x == nil then return end
    local at = if PLAY then PLAY.spot else nil
    local to = if at then at.inside else nil
    if to then x, y, z = to[1], to[2], to[3] end
    if to and to[6] then
        core.player_place(p, x, y, z, to[4] - x, to[5] - y - 1.6, to[6] - z)
        s.called = -100000
        return
    end
    local dx, dz = s.x - x, s.z - z
    local far = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
    core.player_place(p, x, y, z, dx / far, 0, dz / far)
    s.called = -100000
end
function S.opens(p: number)
    local s, play = by(p), PLAY
    if s and play and play.opens and s.state ~= "talking" and s.state ~= "going" then play.opens(s, p) end
end
-- Up to them, whoever has stopped too far to be spoken to, if there is room to stand. (An arena puts them back at its start.)
function S.closer(p: number)
    local s, play = by(p), PLAY
    if s == nil or play == nil or apart(s, p) <= 6.5 or play.busy and play.busy(s) then return end
    local at = play.spot
    if at and (at.from[1] - s.x) ^ 2 + (at.from[2] - s.y) ^ 2 + (at.from[3] - s.z) ^ 2 < 6.5 ^ 2 then return S.brings(p) end
    -- Shells may have dug the ground in front of them: then as near to that as there is ground, a step or two aside, up or down.
    local far = math.min(play.near, 5) - 0.8
    for _, up in { 0, 1, -1, -2 } do
        for _, off in { { 0, 0 }, { 0, 1 }, { 0, -1 }, { -1, 0 }, { -1, 1 }, { -1, -1 }, { 0, 2 }, { 0, -2 }, { -1, 2 }, { -1, -2 } } do
            local x, y, z = S.at(s, { far + off[1], off[2] })
            y += up
            local cx, cy, cz = math.floor(x), math.floor(y + 0.01), math.floor(z)
            if core.node_solid(core.get_block(cx, cy - 1, cz)) and not core.node_solid(core.get_block(cx, cy, cz)) and not core.node_solid(core.get_block(cx, cy + 1, cz)) then
                local dx, dz = s.x - x, s.z - z
                local d = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
                core.player_place(p, x, y, z, dx / d, 0, dz / d)
                return
            end
        end
    end
end

-- ============================================================ what a play does

-- Pepe's number, and Bruno's.
function S.counts(s: Show): { T.Step }
    local pepe, bruno = C.lines(s.number)
    return {
        { who = "pepe", look = "happy", say = `Prova numero <{pepe}>!`, run = function() s.told = true end },
        { who = "bruno", to = "pepe", look = "plain", say = `<{bruno}>.` },
    }
end
-- To whoever has never met them, wherever it happens.
S.WHO = {
    { who = "pepe", look = "scared", say = "Ehi! C'è qualcuno. Da quanto sei lì?" },
    { who = "pepe", look = "happy", say = "Io sono Pepe, detto Miccia. Lui è Bruno.",
        run = function(scene) for _, q in T.with(scene) do C.told(q) end end },
    { who = "bruno", to = "pepe", look = "plain", say = "Miccia ti ci chiami solo tu." },
} :: { T.Step }
-- Where the next one is: said for whoever the scene is played to, as it is reached.
function S.hint(): T.Step
    return { run = function(scene)
        local h = C.hint(scene.player, if PLAY then PLAY.place else "")
        table.insert(scene.todo, 1, { who = h.who, look = h.look, say = h.say })
    end }
end
-- It has gone off in his hand, or under his nose: black, and less so as time goes by.
function S.blackens(s: Show)
    local pepe = s.actors.pepe.id
    s.soot += 1
    local mine = s.soot
    for n = 1, #SOOT + 1 do
        S.after((n - 1) * FADES, function()
            if s.soot == mine and core.mob_pos(pepe) then core.mob_wear(pepe, ON_SOOT, SOOT[n] or 0) end
        end)
    end
end
function S.act(s: Show, who: string, clip: string, item: string?)
    local a = s.actors[who]
    if a == nil then return end
    s.doing[who] = clip
    core.mob_act(a.id, clip, item)
end
-- Off to somewhere in the middle of it, running: at the pace they go, walking they were on ice.
function S.goes(s: Show, who: string, x: number, y: number, z: number, item: string?)
    local a = s.actors[who]
    if a == nil then return end
    S.act(s, who, "run", item)
    s.runs[who] = item or ""
    core.mob_goto(a.id, x, y, z)
end
-- Up again, whatever he was at: from the ground as one gets up from it, and not in a jump; and on his feet, just so.
local UP: { [string]: { any } } = { bom_riparo = { "bom_riparo_su", 16 }, bom_china = { "bom_china_su", 11 } }
function S.up(s: Show, who: string)
    local rises = UP[s.doing[who] or ""]
    if rises == nil then return S.act(s, who, "") end
    S.act(s, who, rises[1])
    S.after(rises[2], function() if s.doing[who] == rises[1] then S.act(s, who, "") end end)
end
-- For so many ticks he looks there: at what he throws at, at what he lights.
function S.looks(s: Show, who: string, x: number, z: number, ticks: number) s.looks[who] = { x, z, now + ticks } end
-- The bomb goes off there, and whoever is by it takes cover, coughs, and gets up again.
function S.bang(s: Show, x: number, y: number, z: number, black: boolean)
    S.tell("fuse", 0)
    S.tell("boom", x, y, z)
    S.sound("botto", x, y, z)
    S.act(s, "bruno", "bom_riparo")
    if black then
        S.act(s, "pepe", "bom_tossisce")
        S.blackens(s)
    end
    S.after(44, function()
        if s.state ~= "talking" then return end
        S.up(s, "pepe")
        S.up(s, "bruno")
    end)
end
-- Lit, in his hand.
function S.lit(s: Show)
    S.act(s, "pepe", "", "miccia:bomba")
    S.tell("fuse", s.actors.pepe.id)
end
-- Pepe throws it, there: it is in the air for so many ticks, and so high over the straight line.
-- He turns to where it goes, and it leaves his hand when the clip has it out before him (make_famiglia_clips.py, THROWN).
function S.throws(s: Show, x: number, y: number, z: number, ticks: number, high: number)
    local pepe = s.actors.pepe.id
    S.looks(s, "pepe", x, z, 24 + ticks)
    S.act(s, "pepe", "bom_lancia", "miccia:bomba")
    S.after(8, function()
        local px, py, pz = core.mob_pos(pepe)
        if px == nil then return end
        S.act(s, "pepe", "bom_lancia")
        local dx, dz = x - px, z - pz
        local far = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
        S.tell("fuse", 0)
        S.tell("toss", px + dx / far * 0.35, py + 1.2, pz + dz / far * 0.35, x, y, z, ticks / 20, high)
        S.sound("passo_pepe", px, py, pz)
    end)
    S.after(24, function() if s.doing.pepe == "bom_lancia" then S.act(s, "pepe", "") end end)
end
S.QUASI = {
    { who = "pepe", to = "bruno", look = "angry", say = "...Quasi." },
    { who = "bruno", to = "pepe", look = "sad", say = "Quasi. Di nuovo." },
} :: { T.Step }
S.APRI = {
    { who = "pepe", to = "bruno", look = "happy", say = "Bruno, apri!" },
    { who = "bruno", to = "pepe", look = "plain", say = "Un attimo. Si deve scaldare.",
        run = function(scene) core.mob_act(scene.actors.bruno.id, "bom_congegno") end },
} :: { T.Step }
-- All of a play's lists of steps, one after the other.
function S.join(...: { T.Step }): { T.Step }
    local out: { T.Step } = {}
    for _, list in { ... } do for _, step in list do table.insert(out, step) end end
    return out
end

-- ==================================================================== the days

local function leaves(play: Play, s: Show)
    s.state, s.since = "going", now
    S.tell("fuse", 0)
    local x, y, z = S.at(s, play.exit)
    s.rift = rift_open(x, y + RIFT, z)
    s.looks = {}
    for _, who in { "pepe", "bruno" } do
        F.feel(s.actors[who].face, "plain", 0)
        S.goes(s, who, math.floor(x), math.floor(y + 0.01), math.floor(z))
    end
end
local function begins(play: Play, s: Show, p: number)
    s.state, s.since = "talking", now
    local there = { p }
    for _, q in core.players() do if q ~= p and apart(s, q) < 12 then table.insert(there, q) end end
    s.with = there
    s.number = if play.counts then play.counts(there) else C.number(play.place, there)
    local new = not C.knows(p)
    T.start(p, s.actors, play.steps(s, new), function(scene, whole)
        if s.told then
            for _, q in T.with(scene) do
                if core.player_pos(q) == nil or q ~= scene.player and not whole then continue end
                local kept = play.heard_it
                if kept then
                    kept(q, s.number)
                    again[q] = nil
                    continue
                end
                local fresh = not C.seen(q, play.place)
                C.met(q, play.place, s.number)
                again[q] = nil
                if fresh then
                    S.after(50, function()
                        local n, all = C.found(q)
                        if core.player_pos(q) then core.notice(q, `Le prove di Pepe: {n} su {all}. Scrivi /prove per rileggerle.`) end
                    end)
                end
            end
        end
        for _, q in core.players() do rest[q] = math.max(rest[q] or 0, now + 600) end
        if table.find(shows, s) then leaves(play, s) end
    end, function(q, on) core.event.emit("miccia:talk", { player = q, on = on }) end)
end
function S.heard(p: number, text: string)
    local play = PLAY
    if play == nil or play.heard == nil or T.of(p) or not wants(p, play.place) then return end
    for _, s in table.clone(shows) do if s.state == "here" or s.state == "hidden" then play.heard(s, p, text) end end
end
-- What they say to each other while nobody has spoken to them.
local function says(play: Play, s: Show)
    local call = play.calls[s.calls % #play.calls + 1]
    s.calls += 1
    s.called = now - (if s.calls % 2 == 1 and #play.calls > 1 then (play.apart or CALL) - 34 else 0)   -- the answer comes at once
    local a = s.actors[call[1]]
    local line = V[call[1]][call[3]]
    if line == nil then return end
    if a == nil then
        core.play_sound(line.sound, s.x, s.y + 1, s.z)
        return
    end
    local x, y, z = core.mob_pos(a.id)
    if x == nil then return end
    core.play_sound(line.sound, x, y + a.up, z)
    F.feel(a.face, call[2], line.ticks + 20)
    F.talk(a.face, line.ticks)
end
local was: { [number]: { number } } = {}          -- where each was a tick ago, and how fast that is
local function about(play: Play, s: Show): (number, number)   -- who is spoken to, or 0; and how far the nearest is who has not had it
    local best, near = 0, math.huge
    for _, p in core.players() do
        if not wants(p, play.place) then continue end
        local d = apart(s, p)
        if d < near then
            near = d
            best = if d <= play.near and core.health(p) > 0 and T.of(p) == nil then p else 0
            if play.slow and best ~= 0 and (was[p] == nil or was[p][4] > 1.5) then best = 0 end
        end
    end
    return best, near
end
local function chases(play: Play, s: Show)
    for _, id in core.mob_ids(s.x, s.y, s.z, 26, true) do
        local kind = core.mob_kind(id)
        for _, begin in play.chases do
            if string.sub(kind, 1, #begin) == begin then
                sink(id)
                break
            end
        end
    end
end

-- Nobody hits that player while they wait to find them.
function S.calms(p: number)
    local s, play = by(p), PLAY
    if s and play then chases(play, s) end
end

function S.tick()
    now += 1
    for i = #later, 1, -1 do
        if now >= later[i].at then
            local fn = later[i].fn
            table.remove(later, i)
            fn()
        end
    end
    local faces: { F.Face } = {}
    for _, s in shows do for _, a in s.actors do table.insert(faces, a.face) end end
    F.tick(faces)
    T.tick()
    local play = PLAY
    if play == nil then return end
    if play.slow then
        for _, p in core.players() do
            local x, _, z = core.player_pos(p)
            local w = was[p]
            if x == nil or z == nil then continue end
            if w == nil then was[p] = { x, 0, z, 99 }
            else
                w[4] = w[4] * 0.8 + 0.2 * 20 * math.sqrt((x - w[1]) ^ 2 + (z - w[3]) ^ 2)
                w[1], w[3] = x, z
            end
        end
    end
    local at = play.spot
    if at and now % 20 == 0 then
        for _, p in core.players() do
            local x, y, z = core.player_pos(p)
            if x and (x - at.x) ^ 2 + (y - at.y) ^ 2 + (z - at.z) ^ 2 < at.see * at.see then S.stage(p, at.x, at.y, at.z, at.dx, at.dz) end
        end
    end
    if play.seeks and now % 20 == 0 and #shows == 0 then play.seeks() end
    for _, s in table.clone(shows) do
        if play.every then play.every(s) end
        for who, at in s.looks do
            local a = s.actors[who]
            if a and now < at[3] and not core.mob_going(a.id) then core.mob_face(a.id, at[1], at[2]) else s.looks[who] = nil end
        end
        -- Into the rift, each as he gets to it: they are after the same place, and pushed each other about before it.
        if s.state == "going" then
            local ex, _, ez = S.at(s, play.exit)
            for who, a in s.actors do
                local x, y, z = core.mob_pos(a.id)
                if x == nil or (x - ex) ^ 2 + (z - ez) ^ 2 > 0.8 ^ 2 and (core.mob_going(a.id) or now - s.since <= 16) then continue end
                S.tell("portal", x, y + 0.9, z)
                sink(a.id)
                s.actors[who] = nil
            end
        end
        local going, gone = false, false
        for who, a in s.actors do
            local x, y, z = core.mob_pos(a.id)
            if x == nil then
                gone = true
            elseif core.mob_going(a.id) then
                going = true
                if now % 9 == 0 then S.sound("passo_" .. who, x, y, z) end
            elseif s.runs[who] then            -- there
                S.act(s, who, "", s.runs[who])
                s.runs[who] = nil
            end
        end
        local age = now - s.since
        -- The light, told again now and then for whoever has only just come.
        if s.state ~= "opening" and s.state ~= "hidden" and now % 20 == 0 then lights(play, s) end
        if gone then
            for p in table.clone(rest) do if core.player_pos(p) == nil then rest[p] = nil end end
            drops(s)
        elseif s.state == "hidden" then
            local _, near = about(play, s)
            local p = s.due
            if near < WIDE then s.alone = now end
            if p and core.player_pos(p) and T.of(p) == nil and comes(play, s, false) then
                S.tell("puff", s.x, s.y + 1, s.z)
                S.sound("puff", s.x, s.y + 1, s.z)
                begins(play, s, p)
            elseif now - s.alone > LAZY or now - s.said > 100 then
                drops(s)
            elseif near < 30 and now - s.called >= (play.apart or CALL) and #play.calls > 0 then
                says(play, s)
            end
        elseif s.state == "opening" then
            if age < OPENING then continue end
            -- Out of the rift, in the smoke of the bang.
            for who, a in s.actors do core.mob_place(a.id, S.at(s, play.stands[who])) end
            lights(play, s)
            if not play.quiet then
                S.tell("puff", s.x, s.y + 1, s.z)
                S.sound("botto", s.x, s.y + 1, s.z)
            end
            local rift = s.rift
            s.state, s.since, s.rift = "here", now, nil
            s.called, s.alone = now - CALL + 30, now
            if rift then S.after(OUT, function() rift_close(rift) end) end
            if play.notice then
                for _, p in core.players() do if apart(s, p) < WIDE and wants(p, play.place) then core.notice(p, play.notice) end end
            end
        elseif s.state == "here" then
            local p, near = about(play, s)
            if play.waits then p = 0 end
            if p ~= 0 and play.calm and core.monsters_near(s.x, s.y, s.z, play.calm) > 0 then p = 0 end
            if s.due and core.player_pos(s.due) and T.of(s.due) == nil then p = s.due end
            if now % 10 == 0 then
                if near < 16 then chases(play, s) end
                local pepe, bruno = s.actors.pepe.id, s.actors.bruno.id
                local px, _, pz = core.mob_pos(pepe)
                local bx, _, bz = core.mob_pos(bruno)
                if px and bx then
                    core.mob_face(pepe, bx, bz)
                    core.mob_face(bruno, px, pz)
                end
            end
            if near < WIDE then s.alone = now end
            if p ~= 0 then
                begins(play, s, p)
            elseif now - s.alone > LAZY then
                drops(s)
            elseif near < 30 and now - s.called >= (play.apart or CALL) and #play.calls > 0 then
                says(play, s)      -- for whoever is looking for them to hear
            end
        elseif s.state == "talking" then
            if now % 10 == 0 then chases(play, s) end
        elseif s.state == "going" and (age > AWAY or not going and age > 16) then
            -- Into the rift: a burst where each goes, and it shuts behind them.
            for _, a in s.actors do
                local x, y, z = core.mob_pos(a.id)
                if x then S.tell("portal", x, y + 0.9, z) end
            end
            local rift = s.rift
            s.rift = nil
            if rift then S.after(IN, function() rift_close(rift) end) end
            drops(s)
        end
    end
end
return S
