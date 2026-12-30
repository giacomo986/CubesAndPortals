--!strict
-- miccia: Pepe "Miccia" and Bruno, one meeting in every world of the story
-- (docs/STORY.md). This mod is linked into all of those worlds, as mods/keys
-- is. What it keeps of a player is shared by them all (conto.luau): the number
-- of the bomb, which only ever grows, the meetings had and those still to
-- find, on a page of the diary (/prove, and /journal where there is one). In
-- the worlds whose meeting is made here it plays it (scena.luau, and the
-- world's own file); the first meeting, the laboratory's and the crypt's are
-- their own mods', which only ask for the number.
if core.side() == "client" then
    require("@self/screen")("miccia:lines")
    require("@self/fx")
    require("@self/botti")
    require("@self/cento_fx")
    require("@self/bracciale")
    -- The trials' rope, shot: the server is told, since who hangs on it are not blocks (parkour.luau).
    core.event.on("core:input", -20, function(ev)
        if ev.action == "mouse_right" and core.held_item(1) == "parkour:rope_gun" then core.net.send(0, "rope") end
    end)
    return
end

core.net.open()
local C = require("@self/conto")
local S = require("@self/scena")
local T = require("@self/talk")
local ROOM = core.room()
-- Which worlds there are to look in: each says so as it starts, and the plaza for those behind its openings,
-- which may not have been yet. Those with a gate of their own there are said by mods/gates.
if C.is(ROOM) and ROOM ~= "sandbox" then C.has(ROOM) end     -- the plaza's is the add-on's to say
if ROOM == "sandbox" then
    for k = 0, 27 do
        local room = core.portal_room(k)
        if C.is(room) and room ~= "sandbox" then C.has(room) end
    end
end
require("@self/bracciale")
local cento = if ROOM == "sandbox" then require("@self/cento") else nil
local E = require("@self/evento")
if cento then
    S.setup(cento.play)
    E.cento = function(p: number, what: string) cento.force(p, what, true) end
elseif ROOM == "inferno" then S.setup(require("@self/inferno"))
elseif ROOM == "backrooms" then S.setup(require("@self/backrooms"))
elseif ROOM == "wasteland" then S.setup(require("@self/wasteland"))
elseif ROOM == "front" then S.setup(require("@self/front"))
elseif ROOM == "arena" then S.setup(require("@self/arena"))
elseif ROOM == "parkour" then S.setup(require("@self/parkour"))
elseif ROOM == "skies" then S.setup(require("@self/isole"))
elseif ROOM == "arpg" then S.setup(require("@self/landa"))
elseif ROOM == "cimitero" then S.setup(require("@self/cimitero"))
elseif ROOM == "pista" then S.setup(require("@self/pista"))
elseif ROOM == "chambers" then S.setup(require("@self/camere"))
elseif ROOM == "secca" then S.setup(require("@self/secca"))
end

-- From the world's own mod, for a player near a place that will do: `far` when
-- it is only somewhere about, and a bang from there is all they get; what they
-- were hidden by, opened or broken; and to it, to bring a player to one (/miccia here).
core.event.define("miccia:stage", { fields = { player = "number", x = "number", y = "number", z = "number", dx = "number", dz = "number", far = "boolean" }, cancellable = false })
core.event.define("miccia:go", { fields = { player = "number" }, cancellable = false })
core.event.on("miccia:go", function(ev) S.go(ev.player) end)
-- And for whoever has a world to stop while they talk: a player has begun to listen, or is done; nobody shoots for so long.
core.event.define("miccia:talk", { fields = { player = "number", on = "boolean" }, cancellable = false })
core.event.define("miccia:peace", { fields = { secs = "number" }, cancellable = false })
core.event.define("miccia:where", { fields = { player = "number" }, cancellable = false })
core.event.on("miccia:stage", function(ev)
    if ev.far then S.lure(ev.player, ev.x, ev.y, ev.z) else S.stage(ev.player, ev.x, ev.y, ev.z, ev.dx, ev.dz) end
end)
core.event.on("core:net_message", function(ev)
    T.heard(ev.player, ev.text)
    S.heard(ev.player, ev.text)
end)
core.event.on("core:tick", function()
    S.tick()
    E.tick()
end)

core.command("miccia", "[here|again|found PLACE|all|clear|end|next] -- Pepe and Bruno: go where they are, see them again, set what you have found; in the sandbox, the last bomb, or the one after", "admin")
core.event.on("core:command", function(ev)
    if ev.name ~= "miccia" then return end
    local what, place = string.match(ev.args, "^%s*(%S*)%s*(%S*)")
    if what == "here" or what == "again" then
        S.again(ev.player)
        if what == "here" then
            S.brings(ev.player)
            core.event.emit("miccia:where", { player = ev.player })
        end
    elseif what == "clear" then
        C.clear(ev.player)
        S.again(ev.player)
    elseif what == "all" then
        C.finds_all(ev.player)
    elseif cento and (what == "end" or what == "next") then
        cento.force(ev.player, what)
    elseif what == "found" and place and C.is(place) then
        C.met(ev.player, place)
    end
    core.chat(ev.player, "miccia: " .. C.kept(ev.player))
end)
