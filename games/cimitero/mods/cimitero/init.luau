--!strict
-- cimitero: the world of Lisandra, the cursed bride (docs/SPOSI_E_ORCO.it.md).
-- A graveyard where it is always night, under a low violet sky: a gate of
-- wrought iron, an avenue of cypresses, a plaza with a hooded lady in marble,
-- mausoleums, the gravedigger's hut, a ruined cathedral with its rose window
-- alight, an ossuary and a flooded crypt under it, and hills of graves beyond
-- the wall that never end (layout.luau).
--
-- One comes in from a crypt below the gate, seen from the eyes, and out of its
-- door the camera steps back: from there it is a stage's (regia.luau) and the
-- fight a performance (duello.luau).
--
-- monsters.luau: the dead that fight; lottatori.luau: those that do it by
-- turns; novelli.luau: the pair that waltzes; prefiche, portatori, cerimoniere,
-- campanaro, velo.luau: the companies met further on, which have compagnia.luau
-- in common, and cose.luau (scena.luau on a player's machine) for what they
-- carry. anime.luau: the gravedigger, the souls and the first mission.
-- lisandra.luau: the bride herself, in the court behind the altar (nozze.luau on
-- a player's machine, volti.luau for her face); the bell up in the tower opens it.
-- celebrante.luau: who killed her, in the cathedral, with the bride for once on
-- the player's side; its last part is fought on the vaults (layout.luau, VOLTA).
-- borgo.luau: what comes between the two, the bride's village where the minute of
-- the wedding has not passed yet, with what happened that day, three souls and
-- three enemies of its own (ombra, vetrata, orologiaio.luau; vuoto.luau draws it).
-- duomo.luau: the way to the Celebrante's own cathedral (gloria.luau draws what moves
-- there, and his great blows); punti.luau: what is struck there to get at him;
-- rovescio.luau: the church turned over. archi.luau: the arches one walks through to
-- both; lontano.luau: what is seen from far off, there before it is seen.
-- velo_sposa.luau: her veil, in the flooded crypt. missioni.luau: what there is to
-- do, kept on the screen (elenco.luau).
-- stile.luau: how well a player fights, tolled by a bell. On a player's
-- machine only hud.luau, regia.luau, scena.luau and screen.luau run.
--
-- Nobody digs or builds here: it is hallowed ground.
if core.side() == "client" then
    core.world_glow(0.40, 0.35, 0.52)
    require("@self/screen")("cimitero:lines")
    require("@self/hud")
    require("@self/regia")
    require("@self/scena")("cimitero:scena")
    require("@self/mucchi")("cimitero:mucchi")
    require("@self/nozze")("cimitero:nozze")
    require("@self/rosso")("cimitero:rosso")
    require("@self/cielo").shows("cimitero:cielo")
    require("@self/vuoto")("cimitero:vuoto")
    require("@self/gloria")("cimitero:gloria")
    require("@self/rovescio").shows("cimitero:rovescio")
    require("@self/missioni").shows("cimitero")
    require("@self/oscuro").shows("cimitero:oscuro")
    return
end

core.net.open()
core.world_sky(30, 19, 46)
core.mapgen_core(false)
core.mapgen_only("cimitero")

local L = require("@self/layout")

local B: { [string]: number } = { fondo = core.node_id("core:bedrock") }
local function node(name: string, r: number, g: number, b: number, solid: boolean?, light: number?, material: string?): number
    -- Read by the light of lamps far apart: the colours are kept a little lighter than they are meant to look.
    local k = if light then 1 else 1.4
    r, g, b = math.min(255, r * k // 1), math.min(255, g * k // 1), math.min(255, b * k // 1)
    local id = core.register_node("cimitero:" .. name, r, g, b, solid ~= false, light or 0, "", 0, 999, material or "stone")
    B[name] = id
    return id
end
type Box = { number }
-- Not core.node_glass: a shape lets light by as it is, and the alpha pass
-- draws its boxes over one another in any order.
local function shape(name: string, boxes: { Box })
    for _, b in boxes do core.node_box(B[name], b[1], b[2], b[3], b[4], b[5], b[6]) end
end

node("erba", 62, 60, 74, true, nil, "soil")
node("terra", 54, 42, 46, true, nil, "soil")
node("ghiaia", 92, 88, 98, true, nil, "gravel")
node("lastra", 104, 100, 114)
node("lastra_scura", 74, 70, 86)
node("pietra", 88, 86, 100)
node("pietra_scura", 58, 56, 70)
node("mattoni", 90, 86, 102)
node("mattoni_rotti", 76, 74, 90)
node("marmo", 190, 186, 200)
node("marmo_scuro", 112, 106, 126)
node("ossa", 196, 186, 160)
node("teschio", 206, 198, 172)
node("ardesia", 48, 46, 66)
node("assi", 84, 62, 56, true, nil, "wood")
node("tronco", 66, 54, 56, true, nil, "wood")
node("cipresso", 30, 52, 50, true, nil, "leaves")
node("tappeto", 110, 28, 52, true, nil, "wool")
node("bronzo", 150, 106, 60, true, nil, "metal")
node("ferro", 40, 38, 48, true, nil, "metal")
node("vetro_viola", 150, 80, 220, true, 9, "glass")
node("vetro_blu", 70, 110, 230, true, 9, "glass")
node("vetro_rosso", 220, 50, 80, true, 9, "glass")
node("vetro_oro", 250, 190, 90, true, 11, "glass")
node("lanterna", 200, 175, 255, true, 15, "glass")
node("lanterna_piccola", 170, 150, 240, true, 11, "glass")

local bars_x: { Box }, bars_z: { Box } = {}, {}
for i = 0, 2 do
    local a = 0.1 + i * 0.33
    table.insert(bars_x, { a, 0, 0.45, a + 0.1, 1, 0.55 })
    table.insert(bars_z, { 0.45, 0, a, 0.55, 1, a + 0.1 })
end
table.insert(bars_x, { 0, 0.7, 0.46, 1, 0.78, 0.54 })
table.insert(bars_z, { 0.46, 0.7, 0, 0.54, 0.78, 1 })
node("ringhiera_x", 40, 38, 48, true, nil, "metal")
shape("ringhiera_x", bars_x)
node("ringhiera_z", 40, 38, 48, true, nil, "metal")
shape("ringhiera_z", bars_z)
node("palo", 44, 42, 54, true, nil, "metal")
shape("palo", { { 0.4, 0, 0.4, 0.6, 1, 0.6 } })
node("lapide", 120, 116, 130)
shape("lapide", { { 0.15, 0, 0.4, 0.85, 0.75, 0.6 }, { 0.25, 0.75, 0.4, 0.75, 0.9, 0.6 } })
node("lapide_rotta", 104, 100, 116)
shape("lapide_rotta", { { 0.15, 0, 0.4, 0.85, 0.3, 0.6 }, { 0.15, 0.3, 0.4, 0.5, 0.55, 0.6 } })
node("croce", 128, 124, 138)
shape("croce", { { 0.42, 0, 0.42, 0.58, 1, 0.58 }, { 0.2, 0.55, 0.42, 0.8, 0.7, 0.58 } })
node("stele", 206, 202, 216)
shape("stele", { { 0.0, 0, 0.2, 1, 1, 0.8 } })
node("mezza", 104, 100, 114)
core.node_box(B.mezza, 0, 0, 0, 1, 0.5, 1)
node("gradino", 74, 70, 86)
core.node_box(B.gradino, 0, 0, 0, 1, 0.5, 1)
node("panca", 78, 56, 52, true, nil, "wood")
core.node_box(B.panca, 0, 0, 0.1, 1, 0.45, 0.8)
core.node_box(B.panca, 0, 0.45, 0.65, 1, 1, 0.8)
node("bara", 88, 58, 48, true, nil, "wood")
core.node_box(B.bara, 0, 0, 0.0, 1, 0.55, 1)
node("candela", 255, 214, 150, false, 9, "")
shape("candela", { { 0.42, 0, 0.42, 0.58, 0.4, 0.58 } })
-- The same two things in a church that has been turned over.
node("candela_giu", 255, 214, 150, false, 11, "")
shape("candela_giu", { { 0.42, 0.6, 0.42, 0.58, 1, 0.58 } })
node("panca_giu", 78, 56, 52, true, nil, "wood")
core.node_box(B.panca_giu, 0, 0.55, 0.1, 1, 1, 0.8)
core.node_box(B.panca_giu, 0, 0, 0.65, 1, 0.55, 0.8)
node("fiamma", 180, 130, 255, false, 14, "")
shape("fiamma", { { 0.3, 0, 0.3, 0.7, 0.5, 0.7 }, { 0.4, 0.5, 0.4, 0.6, 0.85, 0.6 } })
-- The mission's braziers: spent, and with a soul's flame.
node("braciere", 52, 48, 60, true, nil, "metal")
shape("braciere", { { 0.4, 0, 0.4, 0.6, 0.5, 0.6 }, { 0.2, 0.5, 0.2, 0.8, 0.75, 0.8 } })
node("braciere_acceso", 150, 220, 255, true, 14, "metal")
shape("braciere_acceso", { { 0.4, 0, 0.4, 0.6, 0.5, 0.6 }, { 0.2, 0.5, 0.2, 0.8, 0.75, 0.8 }, { 0.35, 0.75, 0.35, 0.65, 1, 0.65 } })
node("fiore", 150, 110, 200, false, nil, "leaves")
shape("fiore", { { 0.46, 0, 0.46, 0.54, 0.3, 0.54 }, { 0.36, 0.3, 0.36, 0.64, 0.45, 0.64 } })
-- What climbs all over the court of the wedding; and what shuts its doors, no metal of this world.
node("rosa", 74, 44, 78, true, nil, "leaves")
node("catene", 170, 120, 255, true, 10, "metal")
shape("catene", { { 0.1, 0, 0.44, 0.2, 1, 0.56 }, { 0.45, 0, 0.44, 0.55, 1, 0.56 }, { 0.8, 0, 0.44, 0.9, 1, 0.56 }, { 0, 0.3, 0.45, 1, 0.4, 0.55 }, { 0, 0.75, 0.45, 1, 0.85, 0.55 } })
node("acqua", 24, 26, 44, false, nil, "")
core.node_liquid(B.acqua, 190)
-- Earth turned over not long ago: a shovel finds what is under it (scavi.luau).
node("tumulo", 112, 82, 84, true, nil, "dirt")
shape("tumulo", { { 0, 0, 0, 1, 0.45, 1 } })
core.node_model(B.tumulo, core.register_model("cimitero:tumulo", "tumulo.gltf"))
node("tumulo_spoglio", 112, 82, 84, true, nil, "dirt")      -- the last, with no lantern
shape("tumulo_spoglio", { { 0, 0, 0, 1, 0.45, 1 } })
core.node_model(B.tumulo_spoglio, core.register_model("cimitero:tumulo_spoglio", "tumulo_spoglio.gltf"))
node("tumulo_aperto", 70, 48, 34, false, nil, "dirt")
shape("tumulo_aperto", { { 0, 0, 0, 1, 0.1, 1 } })
core.node_model(B.tumulo_aperto, core.register_model("cimitero:tumulo_aperto", "tumulo_aperto.gltf"))
core.register_model("cimitero:zolla", "zolla.gltf")
-- The stone hands at the lady's feet: shut round the blade, and open (duello.luau).
node("mani_chiuse", 190, 186, 200, false, 12)
shape("mani_chiuse", { { 0.1, 0, 0.3, 0.9, 0.12, 0.7 }, { 0.08, 0.12, 0.34, 0.24, 0.6, 0.66 }, { 0.76, 0.12, 0.34, 0.92, 0.6, 0.66 },
    { 0.24, 0.36, 0.26, 0.6, 0.46, 0.36 }, { 0.4, 0.5, 0.26, 0.76, 0.6, 0.36 }, { 0.24, 0.5, 0.64, 0.6, 0.6, 0.74 }, { 0.4, 0.36, 0.64, 0.76, 0.46, 0.74 } })
node("mani_aperte", 190, 186, 200, false, 14)
shape("mani_aperte", { { 0.1, 0, 0.3, 0.9, 0.12, 0.7 }, { 0, 0.12, 0.3, 0.12, 0.3, 0.7 }, { 0.88, 0.12, 0.3, 1, 0.3, 0.7 },
    { 0.1, 0.1, 0.1, 0.18, 0.2, 0.3 }, { 0.82, 0.1, 0.1, 0.9, 0.2, 0.3 }, { 0.3, 0.02, 0.08, 0.38, 0.12, 0.3 }, { 0.62, 0.02, 0.08, 0.7, 0.12, 0.3 } })

-- Il Borgo Fermo (borgo.luau): a village, once, and the wax on it.
node("ciottoli", 118, 108, 104, true, nil, "gravel")
node("lastra_chiara", 150, 140, 134)
node("prato", 78, 88, 66, true, nil, "soil")
node("intonaco", 168, 146, 120)
node("intonaco_scuro", 128, 104, 96)
node("intonaco_rosa", 176, 126, 122)
node("trave", 70, 48, 42, true, nil, "wood")
node("tegola", 128, 62, 52)
node("finestra", 255, 206, 120, true, 11, "glass")
node("lampione", 255, 214, 150, true, 14, "glass")
node("cera", 210, 196, 164)
node("cera_bassa", 210, 196, 164)
core.node_box(B.cera_bassa, 0, 0, 0, 1, 0.4, 1)
node("quadrante", 255, 240, 206, true, 13, "glass")
node("buca", 150, 44, 44, true, nil, "metal")
shape("buca", { { 0.42, 0, 0.42, 0.58, 0.6, 0.58 }, { 0.22, 0.6, 0.3, 0.78, 1, 0.7 }, { 0.3, 0.82, 0.27, 0.7, 0.88, 0.3 } })
-- The village's own, with what is painted over each (tools/make_buche.py): borgo.luau puts them where the plain ones are.
for _, who in { "sarta", "fabbro", "campanaro", "forno", "sposa" } do
    node("buca_" .. who, 150, 44, 44, true, 7, "metal")
    shape("buca_" .. who, { { 0.1, 0, 0.1, 0.9, 1, 0.9 } })
    core.node_model(B["buca_" .. who], core.register_model("cimitero:buca_" .. who, `buca_{who}.gltf`))
end
node("leva", 200, 150, 70, true, 8, "metal")
shape("leva", { { 0.1, 0, 0.1, 0.9, 0.3, 0.9 }, { 0.3, 0.3, 0.42, 0.7, 0.9, 0.58 }, { 0.15, 0.45, 0.4, 0.85, 0.75, 0.6 }, { 0.46, 0.6, 0.1, 0.54, 0.68, 0.9 } })

L.build(B)

core.event.on("core:pre_break", function(ev) ev.cancel = true end)
core.event.on("core:pre_place", function(ev) ev.cancel = true end)

-- The way home stands at the crypt's far end, facing its stairs. Started from the
-- game's rooms file it is said to the other rooms as "door", which the gate on
-- the sandbox's plaza links to (mods/gates), as the sky islands do.
local X, Y, Z = L.AX + 0.5, L.CRIPTA_Y + 2, L.DOOR_Z + 0.5
core.set_portal(0, X, Y, Z + 0.1)
local door_said = false
core.event.on("core:tick", function(_)
    if door_said then return end
    door_said = true
    core.set_day_cycle(false)
    core.set_time(0)
    for k = 0, 1 do
        if core.portal_room(k) == "" then core.portal_park(k) end
    end
    if core.portal_room(0) == "" then
        door_said = core.room_portal_set("door", X, Y, Z, 0, 1, 0.5, 1.0)
    end
end)

local homeward: { [number]: number } = {}      -- seconds until they are taken back from the cathedral
local stile = require("@self/stile")
local monsters = require("@self/monsters")
local duello = require("@self/duello")
local lottatori = require("@self/lottatori")
duello.start(stile, lottatori)
lottatori.start(duello)
require("@self/novelli").start(lottatori, duello, stile, monsters.floor_near)
-- The companies: what each of them is, is in its own file.
local K = require("@self/compagnia")
K.F, K.duello, K.stile, K.floor, K.near = lottatori, duello, stile, monsters.floor_near, monsters.near
for _, name in { "prefiche", "portatori", "cerimoniere", "campanaro", "velo", "ombra", "vetrata", "orologiaio" } do monsters.company(name, (require(`@self/{name}`) :: any).add) end
monsters.on_blow(duello.reaches)
require("@self/anime")(B, stile, monsters, require("@self/scavi")(B, stile, duello))
require("@self/lisandra").start(B)
K.hush = monsters.hush
local cele = require("@self/celebrante")
cele.start(B)
local borgo = require("@self/borgo")
borgo.start(B)
local duomo = require("@self/duomo")
duomo.start(B)
require("@self/archi").start(B, borgo.open, duomo.reached)
require("@self/lontano").start(borgo.open, function() return duomo.reached() > 0 end)
-- When all is said: the falce first, then home.
cele.done = function(p) homeward[p] = 7 end
require("@self/velo_sposa")
require("@self/armi").start()
do
    local Talk = require("@self/talk")
    require("@self/mano").start(B, duello.looks, function(p) return Talk.of(p) ~= nil or lottatori.count(p, 12) > 0 end, duello.holds)
end
require("@self/elenco")
require("@self/oscuro").start("cimitero")
-- Nobody flies here but who runs the place, the server's admins and its owner (asked by Giacomo, 26 December). Said again now
-- and then: a role is given while one plays, and whoever has just come in has a body of their own.
do
    local again = 0.0
    core.event.on("core:tick", function(ev)
        again -= ev.dt
        if again > 0 then return end
        again = 0.5
        for _, p in core.players() do core.player_fly(p, core.has_perm(p, "admin")) end
    end)
end

-- Whoever is born here opens their eyes in the crypt. Whoever falls gets up at
-- the last place on the way they had come to, not back at the beginning.
local PLACES = { 42, 76, 144, 197 }   -- past the crypt's door, before the lady, before the cathedral's, before its altar
local here: { [number]: boolean } = {}
local reached: { [number]: number } = {}
local fell: { [number]: number } = {}
core.event.on("core:died", function(ev)
    local p = ev.player :: number
    local z = reached[p]               -- where they were: by now the body is up again elsewhere
    fell[p] = PLACES[1]
    if z and L.in_borgo(z) then
        fell[p] = -1
        return
    elseif z and L.in_duomo(z) then
        fell[p] = -2
        return
    end
    for _, at in PLACES do if z and z > at + 4 then fell[p] = at end end
end)
core.event.on("core:tick", function(ev)
    for p, t in homeward do
        homeward[p] = t - ev.dt
        if t <= 0 then
            homeward[p] = nil
            duomo.comes_back(p)
        end
    end
    local now: { [number]: boolean } = {}
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x == nil then
            now[p] = here[p]
            continue
        end
        now[p] = true
        if fell[p] == -1 and core.health(p) > 0 then
            borgo.enters(p)
            fell[p] = nil
        elseif fell[p] == -2 and core.health(p) > 0 then
            duomo.enters(p)
            fell[p] = nil
        elseif fell[p] and core.health(p) > 0 then
            core.player_place(p, L.AX + 0.5, L.G + 1, fell[p] + 0.5, 0, 0, 1)
            fell[p] = nil
        elseif not here[p] and not L.in_crypt(x, y, z) then
            core.player_place(p, X, L.CRIPTA_Y + 1, L.DOOR_Z + 3, 0, 0, 1)
        else
            reached[p] = z
        end
    end
    here = now
end)

-- The souls put right here, for whoever counts them all (mods/pact): the candle's ten when he is out.
local counts = 0.0
core.event.on("core:tick", function(ev)
    counts -= ev.dt
    if counts > 0 then return end
    counts = 3
    core.event.emit("pact:paid", { world = "cimitero", souls = (tonumber(core.storage_get("anime")) or 0) + (if core.storage_get("atto2") == "fine" then 10 else 0) })
end)
