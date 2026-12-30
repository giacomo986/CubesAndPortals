--!strict
-- The count of Pepe's bombs, a player at a time, the same in every world of
-- the server. The number belongs to how many meetings a player has had, not to
-- the world they are in, so it grows whatever the order they find them in: up
-- LADDER, from 47, and one hundred is kept for the end. A place keeps the
-- number it was given: played again, it is the same bomb.
--
-- Other mods, all of it through events, and none of them needs this one to be there:
--   miccia:asks    { place, players = "3,5" }   the bomb of that place, for those who are there
--   miccia:number  { place, pepe, bruno, pepe_sound, pepe_ticks, bruno_sound, bruno_ticks }
--                  the answer, at once: his number and Bruno's, one more, as a line has
--                  them ("57", numero.luau), and the two of them said ("" where it
--                  was not recorded), "Prova numero <57>!" and "<58>."
--   miccia:met     { player, place }            they have seen it to the end
--   miccia:has     { place }                    an add-on's place is in the game
-- and from mods/keys, for the diary: keys:pages asked, keys:page answered.
local PLACES = require("./luoghi")
local V = require("./voci")

local LADDER = { 47, 50, 54, 57, 60, 64, 68, 71, 74, 78, 81, 85, 89, 93, 97 }
local TOP = 98                     -- the last whole one: Bruno says one more, and a hundred is for the end
local C = {}

core.event.define("miccia:asks", { fields = { place = "string", players = "string" }, cancellable = false })
core.event.define("miccia:number", { fields = { place = "string", pepe = "string", bruno = "string",
    pepe_sound = "string", pepe_ticks = "number", bruno_sound = "string", bruno_ticks = "number", knows = "boolean" }, cancellable = false })
core.event.define("miccia:met", { fields = { player = "number", place = "string" }, cancellable = false })
core.event.define("miccia:has", { fields = { place = "string" }, cancellable = false })

-- `got` the number each place was given, `seen` those they saw to the end,
-- `last` the highest they ever heard, their own or somebody else's, `knows` that
-- the two have said who they are, even if the rest was never heard.
type Record = { got: { [string]: number }, seen: { [string]: boolean }, last: number, knows: boolean }

function C.key(player: number): string           -- at most 64 bytes
    local id = string.gsub(core.player_key(player), ":", "")
    return string.sub(if id ~= "" then id else "name:" .. core.player_name(player), 1, 64)
end
local key = C.key
-- Read each time: another world may have written it since.
local function read(player: number): Record
    local r: Record = { got = {}, seen = {}, last = 0, knows = false }
    for name, value in string.gmatch(core.shared_storage_get(key(player)), "([%w_]+)=([%d%.%+]+)") do
        if name == nil or value == nil then continue end
        local n = tonumber((string.gsub(value, "%+", ""))) or 0
        if name == "last" then
            r.last = n
        elseif name == "knows" then
            r.knows = true
        else
            r.got[name] = n
            if string.sub(value, -1) == "+" then r.seen[name] = true end
        end
    end
    return r
end
local function write(player: number, r: Record)
    local out = { "last=" .. r.last }
    for _, p in PLACES do
        local n = r.got[p.key]
        if n then table.insert(out, `{p.key}={n}{if r.seen[p.key] then "+" else ""}`) end
    end
    if r.knows then table.insert(out, "knows=1") end
    if r.seen.cento then table.insert(out, "cento=100+") end      -- the end (cento.luau): no place, and in no count of them
    core.shared_storage_set(key(player), table.concat(out, ";"))
end

-- The places this player can find: those of the worlds this game has (each says so as it starts), and the add-on's.
local function places(r: Record): { typeof(PLACES[1]) }
    local out = {}
    for _, p in PLACES do
        if r.got[p.key] or core.shared_storage_get("has:" .. p.key) == "1" then table.insert(out, p) end
    end
    return out
end
function C.has(place: string) core.shared_storage_set("has:" .. place, "1") end
function C.there(place: string): boolean return core.shared_storage_get("has:" .. place) == "1" end
core.event.on("miccia:has", function(ev)
    C.has(ev.place)
    -- A plaza with the wasteland's gate is the whole game's, and in it are two worlds with no gate.
    if ev.place == "wasteland" then
        C.has("secca")
        C.has("soglia")
    end
end)

function C.seen(player: number, place: string): boolean return read(player).seen[place] == true end
-- Who the two are is said once, whatever was heard after it.
function C.knows(player: number): boolean
    local r = read(player)
    if r.knows then return true end
    for _ in r.seen do return true end
    return false
end
function C.told(player: number)
    local r = read(player)
    if r.knows then return end
    r.knows = true
    write(player, r)
end
-- How many they have seen, and how many there are.
function C.found(player: number): (number, number)
    local r, n = read(player), 0
    local all = places(r)
    for _, p in all do if r.seen[p.key] then n += 1 end end
    return n, #all
end

-- The next one over `top`, with `left` more to come after it: the next of the
-- ladder while there are rungs enough, else as far as leaves room for the rest.
local function next_over(top: number, left: number): number
    if top >= 100 then return math.floor(top) + 1 end             -- after the end they go on, one at a time
    for i, n in LADDER do
        if n > top then
            if #LADDER - i >= left then return n end
            break
        end
    end
    if top < TOP then return math.floor(top) + math.clamp((TOP - math.floor(top)) // (left + 1), 1, 3) end
    -- 98.1 to 98.9, then 98.91 to 98.99.
    local tenths = math.floor(top * 100 + 0.5)
    return (if tenths % 100 < 90 then tenths + 10 else math.min(tenths + 1, TOP * 100 + 99)) / 100
end

-- The bomb of that place for those who are there: the one it has already, or
-- a number above the highest any of them has heard.
function C.number(place: string, players: { number }): number
    local top, left, known, fresh = 0, 0, 0, false
    for _, p in players do
        local r = read(p)
        top = math.max(top, r.last)
        local had = r.got[place]
        -- Begun and never seen, with others heard since: it would be a step back.
        if had and (r.seen[place] or had >= r.last) then known = math.max(known, had) else fresh = true end
        local mine = 0
        for _, q in places(r) do if q.key ~= place and r.got[q.key] == nil then mine += 1 end end
        left = math.max(left, mine)
    end
    local n = if fresh and not (known > 0 and known >= top) then next_over(top, left) else known
    for _, p in players do
        local r = read(p)
        if not r.seen[place] then r.got[place] = n end
        r.last = math.max(r.last, n)
        write(p, r)
    end
    return n
end
-- As a line has it, and Bruno's, who always says one more.
function C.lines(n: number): (string, string)
    local function line(m: number): string return (string.gsub(string.format("%.2f", m), "%.?0+$", "")) end
    return line(n), line(n + 1)
end
-- Seen to the end; `heard`: the number it was said to have, to them too.
function C.met(player: number, place: string, heard: number?)
    local r = read(player)
    if r.seen[place] then return end
    if heard then
        r.got[place] = heard
        r.last = math.max(r.last, heard)
    end
    if r.got[place] == nil then
        C.number(place, { player })
        r = read(player)
    end
    r.seen[place] = true
    write(player, r)
end
-- The end: a hundred, for those who have seen all the others.
function C.ready(player: number): boolean
    local n, all = C.found(player)
    return n > 0 and n == all
end
function C.ends(player: number)
    local r = read(player)
    r.seen.cento, r.got.cento, r.last = true, 100, math.max(r.last, 100)
    write(player, r)
end
-- And after it: the next one for those who are there, and that they heard it.
function C.after(players: { number }): number
    local top = 100
    for _, p in players do top = math.max(top, read(p).last) end
    return math.floor(top) + 1
end
function C.heard(player: number, n: number)
    local r = read(player)
    r.last = math.max(r.last, n)
    write(player, r)
end
-- What is said of a place this player has not found (not `here`, which they are leaving), or that there is
-- none left: one of the three easiest, not always the same, for whoever cannot make head or tail of it.
function C.hint(player: number, here: string): { who: string, look: string, say: string }
    local r, left = read(player), {}
    for _, p in places(r) do
        if p.hint and p.key ~= here and not r.seen[p.key] and #left < 3 then table.insert(left, p.hint) end
    end
    if #left > 0 then return left[math.random(#left)] end
    return { who = "pepe", look = "happy", say = "Dove la provo adesso non te lo dico. Voglio vedere la tua faccia!" }
end

core.event.on("miccia:asks", function(ev)
    local list = {}
    for n in string.gmatch(ev.players, "%d+") do table.insert(list, tonumber(n) or 0) end
    local pepe, bruno = C.lines(C.number(ev.place, list))
    local p, b = V.pepe[`Prova numero <{pepe}>!`], V.bruno[`<{bruno}>.`]
    local knows = #list > 0                    -- all of them, who the two are
    for _, q in list do knows = knows and C.knows(q) end
    core.event.emit("miccia:number", { place = ev.place, pepe = pepe, bruno = bruno,
        pepe_sound = if p then p.sound else "", pepe_ticks = if p then p.ticks else 0, bruno_sound = if b then b.sound else "", bruno_ticks = if b then b.ticks else 0, knows = knows })
end)
core.event.on("miccia:met", function(ev) C.met(ev.player, ev.place) end)

-- ================================================================= the diary

local TITLE = "Le prove di Pepe"
-- A row for each place, the found ones in the order of their numbers, and an
-- empty line for each of the others.
function C.rows(player: number): { string }
    local r = read(player)
    local all = places(r)
    local found: { { number | string } } = {}
    for _, p in all do if r.seen[p.key] then table.insert(found, { r.got[p.key], p.page }) end end
    table.sort(found, function(a, b) return (a[1] :: number) < (b[1] :: number) end)
    local rows, left = {}, #all - #found
    if r.seen.cento then table.insert(rows, "Prova 0. Il giorno che tutto si è rotto. Non è stato lui.") end
    if r.seen.cento then      -- before one found after it: a place that came with an add-on
        local at = 1
        while found[at] and (found[at][1] :: number) < 100 do at += 1 end
        table.insert(found, at, { 100, "Con dentro un pezzo di tutte le altre. Ha incollato." })
    end
    for _, f in found do table.insert(rows, `Prova {f[1]}. {f[2]}`) end
    for _ = 1, left do table.insert(rows, "Prova ...") end
    if r.seen.cento then
        table.insert(rows, "Le hai viste tutte. Dopo la cento viene la centouno.")
    elseif #found == #all then
        table.insert(rows, "Le hai viste tutte. Pepe dice che ne manca una.")
    else
        table.insert(rows, `Ne hai viste {#found} su {#all}.`)
    end
    return rows
end
local function show(player: number)
    local name, rows = `miccia:p{player}`, C.rows(player)
    local step = math.min(0.8, 12 / #rows)              -- closer together when they are all there, or the button is off the screen
    core.ui_define(name, 24, 3.4 + #rows * step)
    core.ui_label(name, 0.5, 0.4, TITLE)
    for i, row in rows do core.ui_label(name, 0.9, 0.7 + i * step, row) end
    core.ui_button(name, "close", 9.5, 1.8 + #rows * step, 5, 1.1, "Chiudi")
    core.ui_show(name, true, player)
end
core.event.on("core:ui_click", function(ev)
    if string.sub(ev.panel, 1, 8) == "miccia:p" and ev.id == "close" then core.ui_show(ev.panel, false, ev.player) end
end)
core.command("prove", "-- Pepe's tests: the bombs you have seen, and how many are left")
core.event.on("core:command", function(ev)
    if ev.name ~= "prove" then return end
    if C.found(ev.player) == 0 then
        core.notice(ev.player, "Non hai ancora visto nessuna prova di Pepe. Se senti un botto, segui il rumore.")
    else
        show(ev.player)
    end
end)
-- The engineer's diary (mods/keys, /journal) has it as a page, where there is one.
core.event.on("core:world_ready", function()
    pcall(function()
        core.event.on("keys:pages", function(ev)
            if C.found(ev.player) == 0 then return end
            for i, row in C.rows(ev.player) do
                core.event.emit("keys:page", { title = if i == 1 then TITLE else "", text = row })
            end
        end)
    end)
end)

-- For the admin command (init.luau): every one of them found, the end still to come.
function C.finds_all(player: number)
    local r = read(player)
    local all = places(r)
    for i, p in all do
        if not r.seen[p.key] then r.got[p.key], r.seen[p.key] = LADDER[i] or TOP, true end
        r.last = math.max(r.last, r.got[p.key])
    end
    r.seen.cento, r.got.cento = false, nil :: any
    write(player, r)
end
-- For the admin command (init.luau): what is kept of them, and it set or cleared.
function C.kept(player: number): string return core.shared_storage_get(key(player)) end
function C.clear(player: number) core.shared_storage_set(key(player), "") end
function C.is(place: string): boolean
    for _, p in PLACES do if p.key == place then return true end end
    return false
end
return C
