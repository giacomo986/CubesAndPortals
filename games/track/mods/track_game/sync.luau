--!strict
-- track_game's races across two rooms: a race on the Inferno track runs in
-- the track's room, with the start and the finish, which keeps the race, and
-- in the Inferno's, which drives its half -- the bots there and the racers
-- who are there now (the "relay" race, init.luau's relay_step). This mod runs
-- in each, and the two talk through the shared store four times a second:
--
--   race_in:<ti>   the Inferno's racers and bots, where and how far round
--   race_out:<ti>  everybody's place from the track's room, and where they
--                  are: the places and the minimap over there too
--   race_res:<ti>  the board once the race is over, "<id>|rows"
--   race_fx<t|i>:<ti>  a power-up that reaches the other room (the
--                  lightning, the ink, a blue shell for a leader over there),
--                  by the room that used it: "<n>;kind,from,to;..."
--
-- A file of its own: init.luau is at Luau's 200 locals and at what the type
-- checker will take in one module. What it needs of init.luau is in `c`,
-- given once its locals are all there (Sync.c = {...}, at its end).

local Sync = {
    c = {} :: any,
    -- by track, name -> { place, of, 1 if in this room }
    places = {} :: { [number]: { [string]: { number } } },
    seen = {} :: { [string]: number },      -- an fx key -> the last event applied
    fx_n = -1,                              -- this room's last event (-1: not read yet)
    fx = {} :: { [number]: { string } },    -- this room's last events, by track
    told = {} :: { [string]: string },      -- a player -> the board (race_res id) shown
    relayed = {} :: { [string]: any },      -- the Inferno's: the bots driving its half
    sent = 0,                               -- the Inferno's next report
    quiet = true,                           -- the Inferno's report empty already
    -- a bot's wheel and what is done to it, either room (init.luau's)
    drive = (nil :: any) :: (any, any, any, number, number, number, number, number) -> (number, number, number),
}

function Sync.key(what: string, ti: number): string
    return `race_{what}:{ti}`
end

-- Whether track ti is one that runs in two rooms.
function Sync.split(ti: number?): boolean
    local tr = if ti ~= nil then Sync.c.TRACKS[ti] else nil
    return tr ~= nil and tr.key == "inferno"
end

-- What the other room wrote: "name,kind,x,z,laps,next,lapping,place,of;..." by name.
function Sync.read(what: string, ti: number): { [string]: { string } }
    local out = {}
    for _, e in string.split(core.shared_storage_get(Sync.key(what, ti)), ";") do
        local f = string.split(e, ",")
        if #f >= 9 then out[f[1]] = f end
    end
    return out
end

function Sync.entry(name: string, kind: string, x: number, z: number, laps: number, nxt: number,
                    lapping: boolean, place: number, of: number): string
    return string.format("%s,%s,%.1f,%.1f,%d,%d,%d,%d,%d", name, kind, x, z, laps, nxt,
                         if lapping then 1 else 0, place, of)
end

-- A power-up used in a race on the Inferno track, for the other room.
function Sync.emit(ti: number?, kind: string, from: string, to: string?)
    if ti == nil or not Sync.split(ti) then return end
    local key = `race_fx{if Sync.c.INFERNO then "i" else "t"}:{ti}`
    if Sync.fx_n < 0 then
        -- on from what is kept: the other room has seen up to there
        Sync.fx_n = tonumber(string.match(core.shared_storage_get(key), "^(%d+)")) or 0
    end
    Sync.fx_n += 1
    local list = Sync.fx[ti] or {}
    table.insert(list, `{kind},{from},{to or "-"}`)
    if #list > 6 then table.remove(list, 1) end
    Sync.fx[ti] = list
    core.shared_storage_set(key, `{Sync.fx_n};{table.concat(list, ";")}`)
end

-- The leader a blue shell from `thrower` flies for, when that is somebody
-- in the other room (by the last places heard).
function Sync.far_leader(ti: number?, thrower: string): string?
    local pl = if ti ~= nil then Sync.places[ti] else nil
    if pl == nil then return nil end
    local best, name = math.huge, nil
    for n, e in pl do
        if n ~= thrower and e[1] > 0 and e[1] < best then best, name = e[1], n end
    end
    if name ~= nil and pl[name][3] == 0 then return name end
    return nil
end

-- A power-up from the other room's half of the race (Sync.emit there): the
-- lightning and the ink on the racers here, a blue shell out of this room's
-- mouth for the leader if the leader is here.
function Sync.apply(ti: number, ev: { string })
    local c = Sync.c
    local kind, from, to = ev[1], ev[2] or "", ev[3] or "-"
    local r = c.races[ti]
    if kind == "bolt" or kind == "ink" then
        for q, o in c.players do
            if o.driving and o.race == ti and o.name ~= from then
                c.tell(q, `fx {kind}go {from}`)
                if kind == "ink" then
                    c.tell(q, `fx ink {c.INK}`)
                elseif o.star <= 0 then
                    c.hit(q, o, `{from}'s lightning`)
                    o.slow = c.SLOW
                    c.zapped[`p{q}`] = c.now()
                    c.tell(q, `fx slow {c.SLOW}`)
                end
            end
        end
        if kind == "bolt" and r ~= nil then
            for _, b in r.bots do
                if b.name ~= from and not b.away then c.bot_zap(b, `{from}'s lightning`) end
            end
        end
    elseif kind == "blue" then
        local tp, tb = nil, nil
        for q, o in c.players do
            if o.name == to and o.driving then tp = q end
        end
        if tp == nil and r ~= nil then
            for _, b in r.bots do
                if b.name == to and not b.away then tb = b end
            end
        end
        if tp == nil and tb == nil then return end
        -- out of B into the Inferno, out of D into the track's room
        local x = if c.INFERNO then c.FRAME_INFERNO - 1.5 else c.FRAME_TRACK + 1.5
        local z = if c.INFERNO then -4.5 else -28
        local id = c.spawn_thing("blue", x, c.GROUND + 3, z, -1)
        if id then
            local t = c.things[id]
            t.track, t.target, t.bot = ti, tp, tb
        end
        core.log(`track_game: {from}'s blue shell over from the other room, for {to}`)
    end
end

-- The other room's new power-ups, every step; none from before this room
-- was looking (a server started again).
function Sync.take(ti: number)
    local key = `race_fx{if Sync.c.INFERNO then "t" else "i"}:{ti}`
    local v = core.shared_storage_get(key)
    local n = tonumber(string.match(v, "^(%d+)")) or 0
    local seen = Sync.seen[key]
    Sync.seen[key] = n
    if seen == nil or n <= seen then return end
    local list = string.split(v, ";")
    for i = 2, #list do
        if n - (#list - i) > seen then Sync.apply(ti, string.split(list[i], ",")) end
    end
end

-- The track's room, four times a second: everybody in race r by how far
-- round -- laps, then lines, then how near the next one; those in the
-- Inferno's half as it says (race_in) -- each player's place and lap to
-- their HUD, where everybody is to their minimap ("mm <track> x,z,k;..."
-- with k 0 for the one told, 1 a bot, 2 another player), and all of it to
-- the Inferno's room (race_out). Whoever has finished counts first.
function Sync.order(r: any, ti: number, gates: { any })
    local c = Sync.c
    local split = Sync.split(ti)
    local peer = if split then Sync.read("in", ti) else {}
    local function ahead(laps: number, nxt: number, lapping: boolean, x: number, z: number): number
        local passed = if not lapping then 0 elseif nxt == 1 then #gates else nxt - 1
        local g = gates[nxt]
        local left = if g ~= nil then math.abs((if g.axis == "x" then x else z) - (g.at + 0.5)) else 0
        return (laps * #gates + passed) * 100000 - left
    end
    -- each: name, x, z, kind, its player here (or nil), its bot, in this room, ahead
    local list: { any } = {}
    for q in r.members do
        local s = c.players[q]
        if s ~= nil and s.race == ti then
            table.insert(list, { name = s.name, x = s.x, z = s.z, kind = "p", p = q, home = true,
                                 ahead = ahead(s.laps, s.next, s.lapping, s.x, s.z) })
        end
    end
    for _, b in r.bots do
        local e = if b.away then peer[b.name] else nil
        if e ~= nil then
            b.x, b.z = tonumber(e[3]) or b.x, tonumber(e[4]) or b.z
            b.laps, b.next, b.lapping = tonumber(e[5]) or b.laps, tonumber(e[6]) or b.next, e[7] == "1"
        end
        if not b.done then
            table.insert(list, { name = b.name, x = b.x, z = b.z, kind = "b", b = b, home = not b.away,
                                 ahead = ahead(b.laps, b.next, b.lapping, b.x, b.z) })
        end
    end
    for name in r.away do
        local e = peer[name]
        if e ~= nil then
            local x, z = tonumber(e[3]) or 0, tonumber(e[4]) or 0
            table.insert(list, { name = name, x = x, z = z, kind = "p", home = false,
                                 ahead = ahead(tonumber(e[5]) or 0, tonumber(e[6]) or 1, e[7] == "1", x, z) })
        end
    end
    table.sort(list, function(a: any, b: any): boolean return a.ahead > b.ahead end)
    local done = #r.order
    local places, out = {}, {}
    for k, e in list do
        if e.b ~= nil then e.b.place = k end
        if e.p ~= nil then
            local s = c.players[e.p]
            s.place, s.of = done + k, done + #list
            c.tell(e.p, `pos {done + k} {done + #list}`)
            c.tell(e.p, `racelap {math.min(s.laps + 1, c.RACE_LAPS)} {c.RACE_LAPS}`)
        end
        places[e.name] = { done + k, done + #list, if e.home then 1 else 0 }
        table.insert(out, Sync.entry(e.name, e.kind, e.x, e.z, 0, 0, false, done + k, done + #list))
    end
    if split then
        Sync.places[ti] = places
        core.shared_storage_set(Sync.key("out", ti), table.concat(out, ";"))
    end
    for _, e in list do
        if e.p == nil then continue end
        local dots = {}
        for _, o in list do
            local k: number = if o.kind == "b" then 1 elseif o.p == e.p then 0 else 2
            table.insert(dots, string.format("%.1f,%.1f,%d", o.x :: number, o.z :: number, k))
        end
        c.tell(e.p, `mm {ti} {table.concat(dots, ";")}`)
    end
end

-- The Inferno's side, four times a second: its racers and bots to the
-- track's room (race_in), and from there (race_out) everybody's place and
-- where they are, for the places and the minimap of the racers here; the
-- board once it is over, to whoever raced it (race_res).
function Sync.relay(ti: number, r: any, dt: number)
    local c = Sync.c
    Sync.sent -= dt
    if Sync.sent > 0 then return end
    Sync.sent = 0.25
    if r ~= nil then
        local out = {}
        for q in r.members do
            local s = c.players[q]
            table.insert(out, Sync.entry(s.name, "p", s.x, s.z, s.laps, s.next, s.lapping, 0, 0))
        end
        for _, b in r.bots do
            table.insert(out, Sync.entry(b.name, "b", b.x, b.z, b.laps, b.next, b.lapping, 0, 0))
        end
        core.shared_storage_set(Sync.key("in", ti), table.concat(out, ";"))
        Sync.quiet = false
    elseif not Sync.quiet then
        core.shared_storage_set(Sync.key("in", ti), "")
        Sync.quiet = true
    end
    local all = Sync.read("out", ti)
    -- who is here now: a racer's name -> where
    local here_now: { [string]: { number } } = {}
    if r ~= nil then
        for q in r.members do
            local s = c.players[q]
            here_now[s.name] = { s.x, s.z }
        end
        for _, b in r.bots do here_now[b.name] = { b.x, b.z } end
    end
    local places = {}
    for name, e in all do
        places[name] = { tonumber(e[8]) or 0, tonumber(e[9]) or 0, if here_now[name] ~= nil then 1 else 0 }
    end
    Sync.places[ti] = if next(all) ~= nil then places else nil
    if r ~= nil then
        for _, b in r.bots do
            local pl = places[b.name]
            if pl ~= nil then b.place = pl[1] end
        end
    end
    for q, s in c.players do
        local pl = places[s.name]
        if s.race == ti and s.driving and pl ~= nil then
            s.place, s.of = pl[1], pl[2]
            c.tell(q, `pos {pl[1]} {pl[2]}`)
            c.tell(q, `racelap {math.min(s.laps + 1, c.RACE_LAPS)} {c.RACE_LAPS}`)
            -- the minimap: those here where they are now, the others where
            -- the track's room last saw them
            local dots = {}
            for name, e in all do
                local at = here_now[name]
                local x: number = if at then at[1] else tonumber(e[3]) or 0
                local z: number = if at then at[2] else tonumber(e[4]) or 0
                local k = if e[2] == "b" then 1 elseif name == s.name then 0 else 2
                table.insert(dots, string.format("%.1f,%.1f,%d", x, z, k))
            end
            c.tell(q, `mm {ti} {table.concat(dots, ";")}`)
        elseif s.place ~= 0 and (s.race == nil or pl == nil) then
            s.place, s.of = 0, 0
            c.tell(q, "pos 0 0")
        end
    end
    -- Over: its board, once, to everybody here who raced it.
    local id, rows = string.match(core.shared_storage_get(Sync.key("res", ti)), "^(%d+)|(.*)$")
    if id ~= nil then
        for q, s in c.players do
            if (s.race == ti or s.fin == ti) and Sync.told[s.name] ~= id then
                Sync.told[s.name] = id
                c.tell(q, `results {rows}`)
                c.tell(q, "racelap 0 0")
                if s.race == ti then s.race, s.armed, s.lapping = nil, false, false end
                s.fin = ti
                -- The prize-giving is at the finish: back there for it, on
                -- foot (init.luau's to_podium), its camera on the podium as
                -- they arrive (race_back).
                core.notice(q, "The race is over: to the podium")
                c.to_podium(q, s, ti)
            end
        end
    end
end

-- Driven in with the board already out: a finisher who left the podium for
-- this room before the race closed saw it at the finish, and is not sent
-- back for it (2026-12-06, the winner walked out of the portal on foot).
function Sync.arrive(name: string, ti: number)
    local id = string.match(core.shared_storage_get(Sync.key("res", ti)), "^(%d+)|")
    if id ~= nil then Sync.told[name] = id end
end

-- A bot driven into the other room takes its power-up with it: the last
-- two words of init.luau's bot_state, "<item> <uses>" or "- 0".
function Sync.bot_item(b: any, w: { string })
    if w[11] ~= nil and w[11] ~= "-" then
        b.item, b.uses, b.use_at = w[11], tonumber(w[12]) or 1, Sync.c.now() + 1
    end
end

-- A race kept in the store by a server stopped mid-race is no race now
-- (the track's room, at load).
function Sync.forget()
    for ti in Sync.c.TRACKS do
        if Sync.split(ti) then
            core.shared_storage_set(Sync.key("out", ti), "")
            core.shared_storage_set(Sync.key("res", ti), "")
        end
    end
end

Sync.wrong = require("./contromano")

return Sync
