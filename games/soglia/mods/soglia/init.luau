--!strict
-- soglia: the threshold, where the last enemy is fought (docs/SOGLIA.it.md): a
-- ring in the black with its body in the middle, and seven portals to as many
-- worlds, each with a cut of it and one of its notches (`/battaglia`). The
-- body alone, to be looked at and measured: `/entita 1` to `6`.
--
-- corpo.luau: the body, four-dimensional, and how it is cut. mondi.luau: the
-- seven worlds, and the cut in each. layout.luau: the ground. battaglia.luau, on
-- the server: the fight. echi.luau: the echo, for whoever fights hand to hand,
-- and the splinters to throw. secca*.luau: the
-- Secca's own battle, on the ship, with Vela. cripta*.luau: the crypt's own battle, with Pepe and
-- Bruno. labo*.luau: the laboratory's, with Dado, in a room that turns.
-- valle*.luau: the valley's, with the soldiers and Basoalth. isole*.luau: the islands', in the air, with the
-- Manta and the owl men. ventre*.luau: the belly, after the seven. alto*.luau: the tallest, the ninth notch, and how it ends. schegge*.luau: pieces of the
-- game's other worlds, between an act and the next. cimi*.luau and strada*.luau: the graveyard's, with Lisandra, and the
-- wasteland's, with Tobia, two sides of one wall (parete.luau). mostra.luau and schermo.luau, on a player's machine:
-- the cuts and the light; the marks of its blows, and the screen.
if core.side() == "client" then
    core.world_glow(0.30, 0.26, 0.42)
    require("@self/mostra")
    require("@self/secca_schermo")
    require("@self/cripta_schermo")
    require("@self/labo_schermo")
    require("@self/valle_schermo")
    require("@self/isole_schermo")
    require("@self/cimi_schermo")
    require("@self/strada_schermo")
    require("@self/ventre_schermo")
    require("@self/alto_schermo")
    require("@self/schegge_schermo")
    require("@self/schermo")
    return
end

core.net.open()
core.world_sky(5, 3, 11)
core.mapgen_core(false)
core.mapgen_only("soglia")

local L = require("@self/layout")
local M = require("@self/mondi")
local C = require("@self/corpo")
local E = require("@self/echi")
local B = require("@self/battaglia")
local V = require("@self/ventre")
local H = require("@self/alto")
local S = require("@self/schegge")
local Y = require("@self/patto")
for i, name in C.BLOCKS do
    core.register_node("soglia:" .. name, 40, 28, 60, true, C.LIGHT[name] or 0, "", 0, 999, "stone")
end
-- The graveyard's: a cross, a stone on its edge, a railing, as in Lisandra's own world.
local function shape(name: string, boxes: { { number } })
    for _, b in boxes do core.node_box(core.node_id("soglia:" .. name), b[1], b[2], b[3], b[4], b[5], b[6]) end
end
shape("croce", { { 0.42, 0, 0.42, 0.58, 1, 0.58 }, { 0.2, 0.55, 0.42, 0.8, 0.7, 0.58 } })
shape("stele", { { 0.0, 0, 0.2, 1, 1, 0.8 } })
local bars_x: { { number } }, bars_z: { { number } } = { { 0, 0.7, 0.46, 1, 0.78, 0.54 } }, { { 0.46, 0.7, 0, 0.54, 0.78, 1 } }
for i = 0, 2 do
    local a = 0.1 + i * 0.33
    table.insert(bars_x, { a, 0, 0.45, a + 0.1, 1, 0.55 })
    table.insert(bars_z, { 0.45, 0, a, 0.55, 1, a + 0.1 })
end
shape("ringhiera_x", bars_x)
shape("ringhiera_z", bars_z)
core.register_item(B.GUN, 1)
core.item_counts_as(B.GUN, "tool")
core.register_model(B.GUN .. "_held", "portal_gun_held.gltf")
-- Provisional: one of each way of fighting, once, for whoever comes with an empty bag.
local KIT = { { B.GUN, 1 }, { "tools:sword", 1 }, { "archery:bow", 1 }, { "archery:arrow", 64 } } :: { { any } }
L.build()
core.event.on("core:pre_break", function(ev) ev.cancel = true end)
core.event.on("core:pre_place", function(ev) ev.cancel = true end)

local form, tour = -1, 0.0                  -- -1: the battle's own cut
local function tell(p: number) core.net.send(p, `forma\t{if form < 0 then B.ring() else form}`) end
core.command("entita", "[1 dita | 2 mano | 3 guscio | 4 gabbia | 5 girata | 6 parete | 0 niente | giro | misura] -- the last enemy's body, cut in that way; giro: one after the other, then the battle's own; misura: how much each costs this machine", "admin")
core.event.on("core:command", function(ev)
    if ev.name ~= "entita" then return end
    local n = tonumber(ev.args)
    if n and n >= 0 and n <= #C.CUTS and n % 1 == 0 then
        form, tour = n, 0
        tell(0)
    elseif ev.args == "giro" then
        form, tour = 1, 9
        tell(0)
    elseif ev.args == "misura" then
        tour = 0
        core.net.send(ev.player, "misura")
    else
        core.notice(ev.player, "/entita 1-6 | 0 | giro | misura")
    end
end)
-- For mods/miccia's /evento: the crypt; the last fight from one of the folds, from the crack or from the lever; and an ally's
-- great move, a moment after one is in their world. What is kept of the battle goes on from there.
local moves: { { at: number, i: number } } = {}
local spared: { [number]: number } = {}                 -- who has come to look, not to fight: the first minute no blow is their last
local function shows(p: number, what: string, n: number)
    if what == "cripta" or what == "mossa" then
        local i = if what == "cripta" then 2 else math.clamp(n, 1, #M.LIST)
        B.opens(i)
        S.led[p] = true
        core.player_place(p, M.LIST[i].x + 0.5, L.G + 1.2, 18, 0, 0.1, -1)      -- not before the way back: a blow would push them through it
        if what == "mossa" then table.insert(moves, { at = 7, i = i }) end
    elseif what == "piega" or what == "crepa" or what == "leva" then
        core.player_place(p, L.SPAWN.x, L.SPAWN.y, L.SPAWN.z, 0, 0.2, -1)
        B.last(if what == "piega" then #M.LIST elseif what == "crepa" then 8 else 9)
        if what == "piega" then H.straight(math.clamp(n, 1, 4)) end
    else return end
    spared[p] = 60
    core.notice(p, "La battaglia salvata riprende da qui. /battaglia capo la ricomincia.")
end
core.event.on("core:world_ready", function()
    pcall(function() core.event.on("miccia:shows", function(ev) shows(ev.player, ev.what, ev.n) end) end)
end)
core.event.on("core:tick", function(ev)
    for k = #moves, 1, -1 do
        local m = moves[k]
        m.at -= ev.dt
        if m.at <= 0 then
            table.remove(moves, k)
            B.bares(m.i)
        end
    end
    for p, left in table.clone(spared) do
        spared[p] = if left > ev.dt then left - ev.dt else nil
        local health = core.health(p)
        if core.player_pos(p) and health > 0 and health < 60 then core.heal(p, 100) end
    end
end)
core.command("battaglia", "[capo | N | N atto | 8 | 8 stanza | 9 | 9 tolti | piega N | scheggia K | anime N | apri N | togli N | ferma | via] -- capo: from the start; N: into world N (1 Secca, 2 cripta, 3 cimitero, 4 wasteland, 5 laboratorio, 6 Basoalth, 7 isole; 0 the ring), from its act 1, 2 or 3; 8: the belly, from its room 1 to 5; 9: the tallest, the rest behind one, with 0 to 7 of its tools gone, 8 when only the man is left, 9 the lever; piega: the tallest stunned already, and the first, second, third or last side of the ring to fold; scheggia: a piece of another world, 1 parkour, 2 kart, 3 shooter, 4 platforms, 5 arena, 6 towers, 7 wasteland, 8 backrooms; anime: as if that many souls were put right, or their real number again; apri: its core bare; togli: its notch gone; ferma, via: the enemy's blows off and on", "admin")
core.event.on("core:command", function(ev)
    if ev.name ~= "battaglia" then return end
    local w = string.split(ev.args :: string, " ")
    local n = tonumber(w[2] or w[1])
    local known = n ~= nil and n % 1 == 0 and n >= 0 and n <= #M.LIST
    if ev.args == "capo" then B.resets()
    elseif w[1] == "8" then
        -- With the worlds as they are: it counts for a notch only if the seven are shut.
        V.resets()
        V.takes({ ev.player }, math.clamp(tonumber(w[2]) or 1, 1, 5) // 1)
    elseif w[1] == "scheggia" then
        S.resets()
        B.slips(ev.player, math.clamp(tonumber(w[2]) or 1, 1, 8) // 1)
    elseif w[1] == "9" then
        B.last(math.clamp(tonumber(w[2]) or 0, 0, 9) // 1)
    elseif w[1] == "piega" then
        B.last(#M.LIST)
        H.straight(math.clamp(tonumber(w[2]) or 1, 1, 4) // 1)
    elseif w[1] == "anime" then Y.forces(tonumber(w[2]))
    elseif ev.args == "ferma" or ev.args == "via" then B.on = ev.args == "via"
    elseif known and n and n > 0 and w[1] == "apri" then B.bares(n)
    elseif known and n and n > 0 and w[1] == "togli" then B.closes(n)
    elseif known and n and (w[2] == nil or tonumber(w[1])) then
        n = tonumber(w[1]) or n
        if w[2] and n > 0 and n <= #M.LIST then B.act(n, math.clamp(tonumber(w[2]) or 1, 1, 3) // 1) end
        if n == 0 then core.player_place(ev.player, L.SPAWN.x, L.SPAWN.y, L.SPAWN.z, 0, 0.2, -1)
        else core.player_place(ev.player, M.LIST[n].x + 0.5, L.G + 1.1, 23.5, 0, 0.1, -1) end
    else
        core.notice(ev.player, "/battaglia capo | 0-9 | piega 1-4 | scheggia 1-8 | anime N | apri N | togli N | ferma | via")
    end
end)
core.event.on("core:net_message", function(ev)
    if ev.text == "spara" then B.shoots(ev.player) return end
    if ev.text == "mena" then B.strikes(ev.player) return end
    if ev.text == "leva" then H.pulls(ev.player) return end
    local held, far = string.match(ev.text :: string, "^piega\t(%d)\t([%d%.]+)$")
    if held then H.folds(ev.player, tonumber(held) or 0, tonumber(far) or 0) return end
    if ev.text == "usa" then S.uses(ev.player) return end
    if ev.text == "congegno" then V.lights(ev.player) return end
    if ev.text == "lancia" then B.throws(ev.player) return end
    -- What a player's machine measured, said back to them.
    local said = string.match(ev.text :: string, "^detto\t(.+)$")
    if said then
        core.chat(ev.player, string.sub(said, 1, 200))
        core.log(`soglia: {string.sub(said, 1, 200)}`)
    end
end)

local calm, sweep = false, 0.0
local seen: { [number]: boolean } = {}   -- who has been put on the ring, facing it
local function puts(p: number) core.player_place(p, L.SPAWN.x, L.SPAWN.y, L.SPAWN.z, 0, 0.2, -1) end
core.event.on("core:tick", function(ev)
    if not calm then
        calm = true
        core.set_day_cycle(false)
        core.set_time(0.5)
        core.set_peaceful(true)
    end
    B.tick(ev.dt)
    if tour > 0 then
        tour -= ev.dt
        if tour <= 0 then
            form += 1
            tour = 9
            if form > #C.CUTS then form, tour = -1, 0 end
            tell(0)
        end
    end
    sweep -= ev.dt
    if sweep > 0 then return end
    sweep = 0.5
    tell(0)   -- for whoever has just come in
    local now: { [number]: boolean } = {}
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x == nil or y == nil or z == nil then continue end
        if not seen[p] then
            puts(p)
            for _, k in KIT do if core.bag_count(p, k[1]) == 0 then core.give_item(p, k[1], k[2]) end end
        else B.falls(p, x, y) end
        now[p] = true
        for _, id in core.mob_ids(x, y, z, 64, true) do if not E.mine(id) and not B.mine(id) then core.mob_remove(id) end end
    end
    seen = now
end)
