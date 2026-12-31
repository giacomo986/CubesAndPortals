--!strict
-- secca: the Secca, a sea of black mist between one world and the next, where
-- ships are lost and portals do not lead; the Morsalto goes there. In it is
-- the sentinel that took Vela's family: the Lantern, an anglerfish made of
-- wrecks whose lure is a lighthouse (docs/SECCA.it.md).
--
-- layout.luau: where things are, and what one walks on. forma.luau: the
-- Lantern's shape. lotta.luau: the fight, in three parts, on the server.
-- pezzi.luau: the parts of the Morsalto and how good each is.
-- scene.luau: Vela, before and after. On a player's machine nave.luau is the
-- ship under their hands and what is on the screen, mare.luau all that is
-- drawn: mist, beam, wrecks, Lantern, ships.
if core.side() == "client" then
    core.world_glow(0.20, 0.27, 0.29)
    require("@self/screen")("secca:lines")
    require("@self/nave")
    require("@self/mare")
    require("@self/missioni").shows("secca")
    return
end

core.net.open()
core.world_sky(15, 30, 34)
core.mapgen_core(false)
core.mapgen_only("secca")

local L = require("@self/layout")
local B: { [string]: number } = {}
local function node(name: string, r: number, g: number, b: number, material: string): number
    local id = core.register_node("secca:" .. name, r, g, b, true, 0, "", 0, 999, material)
    B[name] = id
    return id
end
-- What is under the feet where a model is seen. Aimed at, it is not there either: no black lines round nothing.
local function unseen(name: string): number
    local id = node(name, 90, 70, 54, "wood")
    core.node_glass(id, 0)
    core.node_selection_box(id, 0, 0, 0, 0.001, 0.001, 0.001)
    return id
end
unseen("nulla")
unseen("mezzo")
core.node_box(B.mezzo, 0, 0, 0, 1, 0.5, 1)
node("asse", 96, 72, 50, "wood")
node("asse_mezza", 96, 72, 50, "wood")
core.node_glass(B.asse_mezza)
core.node_box(B.asse_mezza, 0, 0.32, 0, 1, 0.5, 1)
node("asse_alta", 96, 72, 50, "wood")
core.node_glass(B.asse_alta)
core.node_box(B.asse_alta, 0, 0.82, 0, 1, 1, 1)
-- Unseen as well, of whatever shape: what one meets on the Morsalto's deck.
local shapes: { [string]: number } = {}
local made = 0
L.build(B, function(parts)
    local words = {}
    for i, p in parts do
        for k = 1, 6 do p[k] = math.round(p[k] * 1000) / 1000 end
        if p[1] == 0 and p[2] == 0 and p[3] == 0 and p[4] == 1 and p[5] == 1 and p[6] == 1 then return B.nulla end
        words[i] = table.concat(p, " ")
    end
    table.sort(words)
    local key = table.concat(words, "/")
    if shapes[key] == nil then
        made += 1
        local id = unseen(`nave_{made}`)
        for _, p in parts do core.node_box(id, p[1], p[2], p[3], p[4], p[5], p[6]) end
        shapes[key] = id
    end
    return shapes[key]
end)
core.event.on("core:pre_break", function(ev) ev.cancel = true end)
core.event.on("core:pre_place", function(ev) ev.cancel = true end)

local MADE: { [string]: { string } } = require("@self/corpo")
for _, names in MADE do
    for _, name in names do core.register_model("secca:" .. name, `lanterna_{name}.gltf`) end
end
core.register_model("secca:dente", "lanterna_dente.gltf")
for _, name in { "relitto", "relitto_vele", "niente", "zona_tonda", "zona_piena", "cannoniere", "mozzo", "camice", "camice_human", "camice_woman", "camice_mole", "camice_frog" } do
    core.register_model("secca:" .. name, name .. ".gltf")
end

-- Nothing lives here but her: no creature of the dark, no animal of the day.
local calm, sweep = false, 0.0
core.event.on("core:tick", function(ev)
    if not calm then
        calm = true
        core.set_day_cycle(false)
        core.set_time(0.5)
        core.set_peaceful(true)
    end
    sweep -= ev.dt
    if sweep > 0 then return end
    sweep = 0.5
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x == nil or y == nil or z == nil then continue end
        for _, id in core.mob_ids(x, y, z, 64, true) do
            local kind = core.mob_kind(id)
            if kind ~= "secca:vela" and string.sub(kind, 1, 7) ~= "miccia:" then core.mob_remove(id) end
        end
    end
end)

require("@self/pezzi")
local fight = require("@self/lotta")
local scene = require("@self/scene")
scene.start(fight)
require("@self/elenco")
