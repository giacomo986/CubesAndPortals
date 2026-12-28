--!strict
-- wasteland: the world of Tobia, the cursed groom (docs/SPOSI_E_ORCO.it.md).
-- A desert under a sandstorm that never ends: a road half buried, dunes, red
-- mesas, wrecks, the mechanic who lives in an overturned plane, the fort of
-- the raiders, all copies of one man, a little church, and past it a wide road
-- without an end (layout.luau). Nothing here is dressed for the wedding: that is
-- the cemetery's (docs/SPOSI_REGOLE.it.md).
--
-- predoni.luau: the raiders. invitati.luau: the mechanic, the caravan's four and
-- the first mission. buggy.luau, inseguimento.luau, tobia.luau: what is driven, the
-- chase after Tobia and what the veil does once he is caught. arpione.luau: the harpoon, for all of them.
-- pesa.luau: before it, at the weighbridge, how he is met and what comes out of him (colosso.luau draws it).
-- gara.luau: the race at the old track; pista.luau: the rivals' grapples and the public's bombs (pubblico.luau draws them).
-- divoratore.luau: the
-- Road Eater, fought with him (verme.luau is its shape, divora.luau how it is drawn). spurgo, fila, palo, tamburino, trainati, casellante.luau: the
-- companies met along the road (incontri.luau says where), which have
-- banda.luau in common, and cose.luau for what they carry.
-- missioni.luau: what there is to do, kept on the screen (elenco.luau). On a player's
-- machine only hud.luau, scena.luau and screen.luau run.
if core.side() == "client" then
    core.world_glow(0.34, 0.27, 0.20)
    require("@self/screen")("wasteland:lines")
    require("@self/hud")
    require("@self/scena")("wasteland:scena")
    require("@self/catene")("wasteland:catene")
    require("@self/corsa")
    require("@self/pubblico")
    require("@self/divora")
    require("@self/colosso")
    require("@self/missioni").shows("wasteland")
    require("@self/oscuro").shows("wasteland:oscuro")
    return
end

core.net.open()
core.world_storm(206, 138, 78)
core.mapgen_core(false)
core.mapgen_only("wasteland")

local L = require("@self/layout")
local B: { [string]: number } = { fondo = core.node_id("core:bedrock") }
local function node(name: string, r: number, g: number, b: number, light: number?, material: string?, open: boolean?): number
    local id = core.register_node("wasteland:" .. name, r, g, b, not open, light or 0, "", 0, 999, material or "stone")
    B[name] = id
    return id
end
type Box = { number }
-- Not core.node_glass: a shape lets light by as it is, and in the alpha pass
-- pews were drawn over one another in any order.
local function shape(name: string, boxes: { Box })
    for _, b in boxes do core.node_box(B[name], b[1], b[2], b[3], b[4], b[5], b[6]) end
end

node("sabbia", 214, 170, 110, 0, "sand")
node("roccia", 176, 92, 58)
node("roccia_chiara", 206, 134, 84)
node("roccia_scura", 134, 66, 48)
node("asfalto", 72, 68, 68)
node("asfalto_rotto", 88, 80, 74)
node("asfalto_riga", 190, 170, 110)
node("cemento", 150, 140, 126)
node("intonaco", 196, 178, 146)
node("lamiera", 156, 150, 140, 0, "metal")
node("lamiera_scura", 84, 78, 76, 0, "metal")
node("lamiera_bianca", 214, 206, 190, 0, "metal")
node("lamiera_rossa", 166, 62, 44, 0, "metal")
node("lamiera_blu", 72, 108, 134, 0, "metal")
node("lamiera_gialla", 206, 158, 58, 0, "metal")
node("ruggine", 142, 80, 46, 0, "metal")
node("gomma", 44, 42, 44, 0, "wool")
node("trave", 104, 84, 68, 0, "wood")
node("assi", 134, 102, 70, 0, "wood")
node("assi_bianche", 224, 214, 194, 0, "wood")
node("assi_grigie", 164, 152, 134, 0, "wood")
node("tegole", 116, 66, 54)
node("motore", 98, 94, 92, 0, "metal")
node("cassa", 146, 110, 66, 0, "wood")
node("banco", 124, 92, 62, 0, "wood")
node("barile", 92, 112, 100, 0, "metal")
node("barile_rosso", 176, 62, 44, 0, "metal")
node("pompa", 182, 66, 48, 0, "metal")
node("pompa_alta", 216, 206, 186, 0, "metal")
node("insegna", 216, 176, 70, 7, "metal")
node("stendardo", 150, 44, 38, 0, "wool")
node("sedile", 116, 64, 52, 0, "wool")
node("osso", 226, 212, 182)
node("cactus", 96, 134, 78, 0, "leaves")
node("altare", 226, 218, 202)
node("lista", 238, 226, 196, 0, "wood")
node("olio", 40, 34, 38)
node("lampada", 255, 206, 120, 14, "glass")
node("faro", 176, 170, 156, 0, "glass")
node("faro_acceso", 255, 226, 160, 12, "glass")
node("vetro", 156, 196, 200, 0, "glass")
core.node_glass(B.vetro, 90)
node("vetro_rotto", 120, 142, 142, 0, "glass")
core.node_glass(B.vetro_rotto, 110)
node("vetro_chiesa", 236, 180, 96, 8, "glass")
node("fuoco", 255, 150, 50, 14, "", true)
shape("fuoco", { { 0.2, 0, 0.2, 0.8, 0.5, 0.8 }, { 0.35, 0.5, 0.35, 0.65, 0.95, 0.65 } })
node("palo", 118, 96, 76, 0, "wood")
shape("palo", { { 0.38, 0, 0.38, 0.62, 1, 0.62 } })
node("catena", 92, 86, 82, 0, "metal")
shape("catena", { { 0.44, 0, 0.44, 0.56, 1, 0.56 } })
node("isolatore", 146, 190, 186, 0, "glass")
shape("isolatore", { { 0.35, 0, 0.35, 0.65, 0.4, 0.65 } })
node("campana", 172, 126, 66, 0, "metal")
shape("campana", { { 0.1, 0, 0.1, 0.9, 0.35, 0.9 }, { 0.22, 0.35, 0.22, 0.78, 1, 0.78 } })
node("croce", 212, 202, 182, 0, "wood")
shape("croce", { { 0.42, 0, 0.42, 0.58, 1, 0.58 }, { 0.15, 0.2, 0.42, 0.85, 0.36, 0.58 } })
node("spuntone", 110, 102, 98, 0, "metal")
shape("spuntone", { { 0.35, 0, 0.35, 0.65, 0.5, 0.65 }, { 0.43, 0.5, 0.43, 0.57, 1, 0.57 } })
node("rete", 110, 102, 96, 0, "metal")
shape("rete", { { 0, 0, 0.46, 0.08, 1, 0.54 }, { 0.3, 0, 0.47, 0.36, 1, 0.53 }, { 0.62, 0, 0.47, 0.68, 1, 0.53 }, { 0.92, 0, 0.46, 1, 1, 0.54 },
                { 0, 0.3, 0.47, 1, 0.36, 0.53 }, { 0, 0.66, 0.47, 1, 0.72, 0.53 } })
node("scala", 128, 100, 72, 0, "wood")
shape("scala", { { 0.1, 0, 0.88, 0.2, 1, 1 }, { 0.8, 0, 0.88, 0.9, 1, 1 }, { 0.2, 0.2, 0.9, 0.8, 0.3, 1 }, { 0.2, 0.7, 0.9, 0.8, 0.8, 1 } })
core.node_climbable(B.scala)
node("panca", 214, 204, 184, 0, "wood")
shape("panca", { { 0.05, 0, 0.1, 0.95, 0.45, 0.8 }, { 0.05, 0.45, 0.1, 0.95, 1, 0.22 } })
node("candela", 255, 220, 160, 9, "", true)
shape("candela", { { 0.42, 0, 0.42, 0.58, 0.4, 0.58 } })
node("sterpaglia", 164, 130, 78, 0, "leaves", true)
shape("sterpaglia", { { 0.2, 0, 0.45, 0.8, 0.5, 0.55 }, { 0.45, 0, 0.2, 0.55, 0.6, 0.8 } })
node("sasso", 160, 104, 72)
shape("sasso", { { 0.2, 0, 0.25, 0.75, 0.35, 0.8 } })

L.build(B)
core.event.on("core:pre_break", function(ev) ev.cancel = true end)
core.event.on("core:pre_place", function(ev) ev.cancel = true end)

-- The way home, in the gate, said to the other rooms as the cemetery's is.
local X, Y, Z = L.PLACES.gate.x + 0.5, L.G + 2, L.DOOR_Z + 0.5
core.set_portal(0, X, Y, Z + 0.1)
local door_said = false
core.event.on("core:tick", function(_)
    if door_said then return end
    door_said = true
    core.set_day_cycle(false)
    core.set_time(0.36)
    for k = 0, 1 do
        if core.portal_room(k) == "" then core.portal_park(k) end
    end
    if core.portal_room(0) == "" then
        door_said = core.room_portal_set("door", X, Y, Z, 0, 1, 0.5, 1.0)
    end
end)

local predoni = require("@self/predoni")
local meetings = require("@self/incontri")
for _, name in { "spurgo", "fila", "palo", "tamburino", "trainati", "casellante" } do meetings.companies[name] = (require(`@self/{name}`) :: any).add end
-- A drum has somebody to drum for.
meetings.companies.moltiplicato = function(x: number, y: number, z: number): boolean return predoni.come(x, y, z, nil) ~= 0 end
local drum = require("@self/tamburino")
predoni.led = drum.says
require("@self/palo").friends = function(x: number, z: number): boolean return predoni.near(x, z, 45) > 0 end
local chase = require("@self/inseguimento")
require("@self/invitati")(B, predoni)
local eater = require("@self/divoratore")
local tobia = require("@self/tobia")
tobia.start(require("@self/banda").used, function(): boolean return chase.caught() and not eater.out() end, eater)
eater.ended = tobia.ended
eater.elsewhere = require("@self/gara").on
require("@self/buggy").elsewhere = eater.elsewhere
require("@self/elenco")

-- The souls put right here, for whoever counts them all (mods/pact).
local counts = 0.0
core.event.on("core:tick", function(ev)
    counts -= ev.dt
    if counts > 0 then return end
    counts = 3
    core.event.emit("pact:paid", { world = "wasteland", souls = tonumber(core.storage_get("anime")) or 0 })
end)
