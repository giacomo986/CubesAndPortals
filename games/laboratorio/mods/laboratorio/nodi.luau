--!strict
-- The laboratory's blocks, by a short name: lab_core's (the first laboratory's:
-- white panels a portal goes on, lava, valves, the breach) and this one's own
-- (tools/make_laboratorio_textures.py).
local B: { [string]: number } = {}
for _, name in { "steel", "lamp_off", "breach", "hazard", "panel", "glass", "generator", "valve_open", "valve_shut", "seal", "lava", "kart", "shell_low", "shell_high" } do
    B[name] = core.node_id("lab:" .. name)
end
local function node(name: string, r: number, g: number, b: number, light: number?, material: string?, open: boolean?, turn: string?): number
    local id = core.register_node("laboratorio:" .. name, r, g, b, not open, light or 0, turn or "", 0, 999, material or "metal")
    B[name] = id
    return id
end
local function shape(name: string, boxes: { { number } })
    for _, b in boxes do core.node_box(B[name], b[1], b[2], b[3], b[4], b[5], b[6]) end
end

node("pannello", 142, 150, 158)
node("pannello_scuro", 88, 96, 106)
node("pannello_riga", 142, 150, 158)
node("pavimento", 62, 68, 78, 0, "stone")
node("soffitto", 74, 80, 90)
node("griglia", 78, 84, 92)
node("anello_a", 104, 112, 124)
node("anello_b", 88, 94, 104)
node("anello_c", 73, 78, 87)
node("anello_rosso", 200, 60, 44, 7)
node("porta", 114, 120, 126)
node("banco", 112, 88, 62)
for _, k in { "pista", "inferno", "arena", "arpg", "chambers", "backrooms", "parkour" } do
    node("serratura_" .. k, 84, 88, 96, 3)
    node("accesa_" .. k, 120, 124, 130, 9)
    node("banco_" .. k, 112, 88, 62)
end
node("crepa", 120, 60, 180, 6, "stone")
node("crepa_muro", 130, 90, 170, 5, "stone")
node("lavagna", 36, 58, 50, 0, "stone")
node("legno", 104, 78, 54, 0, "wood")
node("cenere", 66, 64, 66, 0, "stone")
node("rete", 150, 156, 164)              -- stops a body; a portal's shot and light go through
core.node_glass(B.rete, 60)
node("macerie", 104, 104, 106, 0, "stone")
node("toppa", 158, 140, 116, 0, "stone")  -- a hole in a wall, filled in by somebody in a hurry
node("calcinacci", 104, 104, 106, 0, "stone")
shape("calcinacci", { { 0.05, 0, 0.1, 0.5, 0.28, 0.6 }, { 0.55, 0, 0.45, 0.95, 0.4, 0.9 }, { 0.6, 0, 0.05, 0.85, 0.14, 0.3 } })
node("braccio", 176, 130, 62)
node("braccio_giunto", 123, 91, 43)
node("braccio_luce", 90, 70, 50)
node("braccio_acceso", 255, 214, 110, 11)
node("braccio_rotto", 97, 72, 34)
node("presa", 120, 96, 60)
node("presa_accesa", 255, 206, 96, 9)
node("schermo_braccio", 120, 128, 138)
node("bersaglio", 200, 90, 80, 4, "wood")
node("bersaglio_ok", 90, 200, 110, 6, "wood")
node("quadrante", 60, 64, 70)
node("quadrante_giallo", 255, 190, 60, 8)
node("quadrante_verde", 60, 120, 70, 2)
node("quadrante_acceso", 110, 255, 130, 9)
node("pulsante", 200, 60, 44, 4)
node("tasto", 80, 84, 92)
node("tasto_giusto", 150, 235, 160, 5)
node("tasto_falso", 200, 70, 60, 3)
node("lampada", 255, 236, 200, 13, "glass")
node("lampada_rossa", 255, 80, 60, 7, "glass")
node("coperta", 74, 92, 112, 0, "wool")
shape("coperta", { { 0, 0, 0, 1, 0.45, 1 } })
node("appendiabiti", 96, 70, 48, 0, "wood")
shape("appendiabiti", { { 0.44, 0, 0.44, 0.56, 1, 0.56 }, { 0.2, 0.7, 0.45, 0.8, 0.78, 0.55 } })
node("nastro", 92, 74, 60, 4, "wood")
-- What stands inside the station's models (postazione.luau), to be walked into.
node("sotto", 60, 66, 74)
shape("sotto", { { 0.1, 0, 0.1, 0.9, 0.95, 0.9 } })              -- well inside: two faces in one place flicker
shape("nastro", { { 0.1, 0, 0.1, 0.9, 1, 0.9 } })
node("sgabello", 70, 52, 44, 0, "wool")
shape("sgabello", { { 0.4, 0, 0.4, 0.6, 0.45, 0.6 }, { 0.15, 0.45, 0.15, 0.85, 0.58, 0.85 }, { 0.12, 0.58, 0.2, 0.22, 1.1, 0.8 }, { 0.2, 0, 0.2, 0.8, 0.06, 0.8 } })
node("ringhiera", 150, 154, 160)
shape("ringhiera", { { 0.42, 0, 0.42, 0.58, 0.7, 0.58 }, { 0, 0.6, 0.4, 1, 0.7, 0.6 }, { 0.4, 0.6, 0, 0.6, 0.7, 1 } })
-- The lever of the accident, down as it was left, and up.
node("leva_giu", 172, 52, 44, 5)
shape("leva_giu", { { 0.25, 0, 0.25, 0.75, 0.25, 0.75 }, { 0.42, 0.15, 0, 0.58, 0.31, 0.5 }, { 0.3, 0.1, -0.12, 0.7, 0.36, 0.08 } })
node("leva_su", 172, 52, 44, 8)
shape("leva_su", { { 0.25, 0, 0.25, 0.75, 0.25, 0.75 }, { 0.42, 0.25, 0.42, 0.58, 0.9, 0.58 }, { 0.3, 0.8, 0.38, 0.7, 1, 0.62 } })
-- Rungs on the wall to the east of the cell, or to the west.
node("scala_e", 150, 154, 160)
shape("scala_e", { { 0.88, 0, 0.1, 1, 1, 0.2 }, { 0.88, 0, 0.8, 1, 1, 0.9 }, { 0.9, 0.2, 0.2, 1, 0.3, 0.8 }, { 0.9, 0.7, 0.2, 1, 0.8, 0.8 } })
node("scala_o", 150, 154, 160)
shape("scala_o", { { 0, 0, 0.1, 0.12, 1, 0.2 }, { 0, 0, 0.8, 0.12, 1, 0.9 }, { 0, 0.2, 0.2, 0.1, 0.3, 0.8 }, { 0, 0.7, 0.2, 0.1, 0.8, 0.8 } })
core.node_climbable(B.scala_e)
core.node_climbable(B.scala_o)
-- What a planted tentacle is held on by: nothing to see, the tentacle is drawn (tentacoli.luau).
node("appiglio", 80, 30, 110, 0, "", true)
core.node_model(B.appiglio, core.model_id("lab_core:hidden"))
core.node_climbable(B.appiglio)
-- The entrance's leaves: solid, and drawn by portone.luau.
node("portone", 110, 66, 44)
core.node_model(B.portone, core.model_id("lab_core:hidden"))
-- What is under the feet of whoever the platform brings up: the platform itself is drawn (mostro.luau).
node("sostegno", 110, 110, 120)
core.node_model(B.sostegno, core.model_id("lab_core:hidden"))
return B
