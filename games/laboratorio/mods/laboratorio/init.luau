--!strict
-- laboratorio: the engineer's laboratory, where it all began, met twice.
--
-- First with seven keys: the door, the workshop where Dado is put together
-- again, the study and its tape, then the machine and l'Ospite, and out over a
-- road that falls. Then, at the end of the story, with three keys more: the
-- machine whole, the word that was missing, and the lever.
--
--   layout.luau    the place, block by block; nodi.luau its blocks
--   arnesi.luau    the players, their tools, the portals, what lies about
--   stato.luau     what the world remembers
--   stanze.luau    the locks, the seven trials, the study
--   dado.luau      the robot, whole and in pieces
--   ospite.luau    the fight, in four parts; scarti.luau what falls off it
--   guida.luau     what Dado tells each player to do, one step at a time
--   arma.luau      a mission on the side: Dado's arm, and his shooting
--   miccia.luau    Pepe and Bruno, brought in by a disturbance, open a wall; visita.luau what is seen of it
--   fuga.luau      the kart and the road; finale.luau the last act
--   schermo.luau, mostro.luau, ritorno.luau, cielo.luau, portone.luau   a player's machine: the hands,
--                  l'Ospite, the road and the last act, the sky over the road, the entrance
--   elenco.luau    what there is to do (missioni.luau shows it)
if core.side() == "client" then
    require("@self/screen")("laboratorio:lines")
    require("@self/schermo")
    require("@self/mostro")
    require("@self/ritorno")
    require("@self/cielo")
    require("@self/visita")
    require("@self/portone")
    require("@self/postazione")
    require("@self/missioni").shows("laboratorio")
    return
end

core.net.open()
core.world_sky(4, 4, 8)
core.mapgen_core(false)
core.mapgen_only("laboratorio")

local B = require("@self/nodi")
local L = require("@self/layout")
L.build(B)
core.register_mapgen("laboratorio:luogo", L.ground)
core.set_portal(0, 0.5, L.G + 2, -0.4)

local A = require("@self/arnesi")
local S = require("@self/stato")
local D = require("@self/dado")
for _, n in { "consolle", "armadio", "registratore", "rullo", "megaschermo" } do core.register_model("laboratorio:" .. n, n .. ".gltf") end
core.register_model("laboratorio:lastra", "lastra.gltf")
for _, n in { "corda", "cavo", "rampino", "bobina_scossa", "piattaforma1", "piattaforma2", "piattaforma3" } do core.register_model("laboratorio:" .. n, n .. ".gltf") end
core.register_model("laboratorio:rampino_bobina_held", "rampino_bobina_held.gltf")
for _, n in { "borgo", "cimitero", "canyon", "inferno", "santuario", "laboratorio", "bosco" } do core.register_model("laboratorio:isola_" .. n, "isola_" .. n .. ".gltf") end
local R = require("@self/stanze")
local O = require("@self/ospite")
local H = require("@self/guida")
local W = require("@self/arma")
local V = require("@self/miccia")
W.wall = V.sets
local G = require("@self/fuga")
local Z = require("@self/finale")
local T = require("@self/talk")
local E = require("@self/elenco")
E.guide = H.hint
E.side = W.task
require("@self/missioni").start("laboratorio", "Il laboratorio", E.now, E.all)

require("@self/segni").over(function() return if D.up() then D.id else 0 end, 1.5, function(_)
    return W.sign() or (if S.is("dado") and not S.is("nastro") then "next" else nil)
end)
-- Ledges to drop from, floors that fall away: everybody comes in cushioned boots (mods/falls)
core.event.on("core:world_ready", function() pcall(core.event.emit, "falls:shod", {}) end)
core.event.on("core:net_message", function(ev) T.heard(ev.player :: number, ev.text :: string) end)
core.event.on("core:tick", function(ev)
    local dt = ev.dt :: number
    A.step(dt)
    T.tick()
    if next(A.players) == nil then
        O.nobody()
        return
    end
    R.step(dt)
    D.step(dt)
    O.step(dt)
    H.step(dt)
    W.step(dt)
    V.step(dt)
    G.step(dt)
    Z.step(dt)
end)

-- For trying it: from any point of it.
core.command("laboratorio", "<chiavi|portone|officina|studio|arma|armato|1|2|3|4|fuga|ritorno|nome|leva|capo> -- the engineer's laboratory, from there", "admin")
core.event.on("core:command", function(ev)
    if ev.name ~= "laboratorio" then return end
    local p = ev.player :: number
    local word = string.lower(string.match(ev.args :: string, "^%s*(%S*)") or "")
    local function upto(n: number)        -- done: 1 the keys, 2 Dado, 3 the tape, 4 l'Ospite, 5 out
        for _, w in S.WORLDS do
            S.set("chiave:" .. w, if n >= 1 then "1" else "")
            S.set("pezzo:" .. w, if n >= 2 then "1" else "")
        end
        S.set("valvola0", if n >= 2 then "1" else "")
        S.set("dado", if n >= 2 then "1" else "")
        S.set("nastro", if n >= 3 then "1" else "")
        S.set("vinto", if n >= 4 then "1" else "")
        S.set("fuori", if n >= 5 then "1" else "")
        for _, w in S.NEW do S.set("chiave:" .. w, "") end
        if n < 2 then W.sets(false) end
        S.set("atto", "")
        S.set("parte", "")
        O.stops()
        G.stops()
        Z.stops()
        R.sets()
    end
    local function to(x: number, y: number, z: number) core.player_place(p, x, y, z, 0, 0, 1) end
    local function seven() for _, w in S.WORLDS do if core.bag_count(p, "keys:" .. w) == 0 then core.give_item(p, "keys:" .. w, 1) end end end
    if word == "chiavi" then seven()
    elseif word == "capo" then
        upto(0)
        to(0.5, L.G + 1, 2.5)
    elseif word == "portone" then        -- the entrance opening, again
        to(0.5, L.G + 1, 7.5)
        R.gate()
    elseif word == "officina" then
        upto(1)
        seven()
        to(0.5, L.G + 1, 49.5)
    elseif word == "arma" then           -- Dado's arm, from the asking: the rest stays as it is
        if S.is("dado") then O.stops() else upto(2) end
        W.sets(false)
        A.give_all(p)
        to(0.5, L.G + 1, 55.5)
    elseif word == "armato" then W.sets(true)
    elseif word == "studio" then
        upto(2)
        A.give_all(p)
        to(0.5, L.G + 1, 76.5)
    elseif word == "1" or word == "2" or word == "3" or word == "4" then
        upto(3)
        A.give_all(p)
        seven()
        to(0.5, L.G + 1, 95.5)
        O.from(tonumber(word) or 1)
    elseif word == "fuga" then
        upto(4)
        A.give_all(p)
        to(2.5, L.GAL + 1, 133.5)
        G.opens()
    elseif word == "ritorno" or word == "nome" or word == "leva" then
        upto(5)
        A.give_all(p)
        Z.sets(if word == "ritorno" then 0 elseif word == "nome" then 1 else 2)
        if word == "ritorno" then Z.keys(p) end
        if word == "nome" then to(0.5, L.G + 1, 78.5) else to(0.5, L.G + 1, 96.5) end
    else
        core.chat(p, "/laboratorio <chiavi|portone|officina|studio|arma|armato|1|2|3|4|fuga|ritorno|nome|leva|capo>")
        return
    end
    core.notice(p, "Laboratorio: " .. word)
end)
