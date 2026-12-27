--!strict
-- The laboratory as it stands, block by block: five places one after the other,
-- northwards (+z), each darker than the one before.
--
--   1 ingresso   z 0..15     the airtight door and its seven locks, then a
--                            corridor the fracture has bent (z 16..44)
--   2 officina   z 47..72    a bench for each world and a small trial behind it;
--                            Dado on the one in the middle
--   3 studio     z 75..88    the blackboard, the tape, the writing out of reach
--   4 sala       round z 114 the machine: ten arms round the breach, three levels
--   5 galleria   z 137..     the kart and the road that falls (fuga.luau)
--
-- Kept in a table and not in the world, so that what a fight has torn away can
-- be put back. Everything the other files need to know the place of is here.
local L = {}
type Cell = { number }

L.G = 20                                 -- the floor's block; a body stands on L.G + 1
L.CX, L.CZ = 0, 114                      -- the machine's middle
L.R = 22                                 -- its room's radius
L.PIT, L.GAL, L.TOP = 6, 28, 41          -- the pit's floor, the gallery's, the roof
L.DAIS = 5.5                             -- what never falls: the breach stands on it
L.BREACH = { x = 0.5, y = 27.5, z = 114.5 }
L.LEVER = { x = 0, y = 22, z = 106 }
L.KART = { x = 0, y = 29, z = 134 }
L.ARMS = 10
-- The two generators of its cage, each behind a net; and where a tentacle is planted (ospite.luau): between two arms.
L.GENS = { { x = -26, y = 21, z = 110 }, { x = 26, y = 21, z = 110 } }
L.PLANTS = {} :: { { x: number, z: number } }
for _, i in { 2, 5, 8 } do
    local a = i / 10 * 2 * math.pi - math.pi / 2
    table.insert(L.PLANTS, { x = math.floor(0.5 + math.cos(a) * 17.6), z = math.floor(114.5 + math.sin(a) * 17.6) })
end

local cols: { [number]: { [number]: { [number]: number } } } = {}
local function put(x: number, y: number, z: number, b: number)
    local a = cols[x]
    if a == nil then
        a = {}
        cols[x] = a
    end
    local c = a[z]
    if c == nil then
        c = {}
        a[z] = c
    end
    c[y] = (if b == 0 then nil else b) :: any
end
function L.at(x: number, y: number, z: number): number
    local a = cols[x]
    local c = if a then a[z] else nil
    return if c then c[y] or 0 else 0
end
local function box(x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, b: number)
    for x = math.min(x0, x1), math.max(x0, x1) do
        for z = math.min(z0, z1), math.max(z0, z1) do
            for y = math.min(y0, y1), math.max(y0, y1) do put(x, y, z, b) end
        end
    end
end
-- A room by its inside: a wall one thick all round, a floor and a roof.
local function room(x0: number, x1: number, z0: number, z1: number, y0: number, y1: number, wall: number, floor: number, roof: number)
    box(x0 - 1, y0 - 1, z0 - 1, x1 + 1, y1 + 1, z1 + 1, wall)
    box(x0 - 1, y0 - 1, z0 - 1, x1 + 1, y0 - 1, z1 + 1, floor)
    box(x0 - 1, y1 + 1, z0 - 1, x1 + 1, y1 + 1, z1 + 1, roof)
    box(x0, y0, z0, x1, y1, z1, 0)
end

-- What changes, by name: the cells, to be set all together.
L.cells = {} :: { [string]: { Cell } }
L.lamps = {} :: { Cell }                 -- every lamp: x y z and which (finale.luau puts them out)
local function note(name: string, x: number, y: number, z: number)
    local list = L.cells[name] or {}
    L.cells[name] = list
    table.insert(list, { x, y, z })
end

L.GATE = { sticks = 2.5, gives = 3.7 }       -- the entrance, seconds after the seventh key: stuck half way, open
L.LOCKS = {
    { key = "pista", x = -4, y = 22, z = 14 }, { key = "inferno", x = -4, y = 24, z = 14 }, { key = "arena", x = -3, y = 26, z = 14 },
    { key = "arpg", x = 0, y = 26, z = 14 }, { key = "chambers", x = 3, y = 26, z = 14 }, { key = "backrooms", x = 4, y = 24, z = 14 },
    { key = "parkour", x = 4, y = 22, z = 14 },
}
-- Each world's bench in the workshop, and where the piece of Dado its trial gives lies.
L.BENCHES = {
    inferno = { x = -13, z = 55, px = -18.5, py = 15, pz = 51.5 },
    arena = { x = -13, z = 65, px = -14.5, py = 22, pz = 60.5 },
    arpg = { x = -13, z = 72, px = -18.5, py = 21, pz = 68.9 },
    parkour = { x = 13, z = 55, px = 20.5, py = 32, pz = 50.5 },
    chambers = { x = 13, z = 64, px = 18.5, py = 21, pz = 59.5 },
    backrooms = { x = 13, z = 72, px = 21.5, py = 21, pz = 70.5 },
    pista = { x = -5, z = 71, px = -8.5, py = 22, pz = 71.5 },
} :: { [string]: { x: number, z: number, px: number, py: number, pz: number } }
L.BEAM = { 17, 37, 51 }                  -- where the rope is meant to hold: the lit middle of the beam
L.VALVE0 = { -22, 16, 51 }               -- the workshop's, under its lava
L.TARGETS = { { -27, 22, 58 }, { -27, 24, 60 }, { -27, 23, 62 } }
L.BUTTONS = { { 23, 22, 66 }, { 23, 22, 67 }, { 23, 22, 68 }, { 23, 22, 69 } }
L.DIAL = { x0 = -12, x1 = -6, y = 24, z = 73, button = { -9, 22, 73 } }
L.DADO = { x = 0.5, y = 22, z = 60.5 }
L.TAPE = { 7, 22, 77 }                   -- the recorder, a cabinet as tall as a player
L.STATION = { x = 7.5, z = 83, wall = 9.98, up = 26.5 }     -- the desk, and the middle of the screen over it
-- What Dado's arm is made of, walled in in the study and behind the net (arma.luau); the third runs about.
-- And the button that brings in who can open that wall (miccia.luau), on the high shelf.
L.ARMA = { canna = { 5.5, 22.7, 74.6 }, cella = { 9.5, 21.1, 36.0 }, pulsante = { -10, 30, 85 } } :: { [string]: { number } }
L.HOOK = { -6, 33, 85 }                  -- the lit end the rope holds on to, before that shelf
L.VALVES = { { -23, 9, 114 }, { 23, 9, 114 }, { 0, 9, 137 } }
-- The platform that comes up out of the pit when the floor has fallen: seconds before it starts, and on its way.
L.LIFT = { waits = 1.6, takes = 6.4 }
-- Where its top is, so long after the lava began to go down.
function L.lift(t: number): number
    local k = math.clamp((t - L.LIFT.waits) / L.LIFT.takes, 0, 1)
    k = if k < 0.1 then k * k / 0.2 else math.min(1, (k - 0.05) / 0.95)
    return L.PIT + 1 + (L.G - L.PIT) * k
end
-- The three arms that never started, and the coil each still has.
L.COILS = { 8, 9, 10 }
L.COIL_R = 12.0                          -- how far out it lies
L.WRITING = { x = 0.5, y = 30.5, z = 88.9 }
L.BOARD = { x = -8.92, y = 24.5, z = 82.0 }

function L.arm(i: number, r: number): (number, number)
    local a = (i - 0.5) / L.ARMS * 2 * math.pi - math.pi / 2     -- the first beside the way in, the last too
    return L.CX + 0.5 + math.cos(a) * r, L.CZ + 0.5 + math.sin(a) * r
end

function L.build(B: { [string]: number })
    local G = L.G
    -- 1: the way in.
    room(-5, 5, 0, 13, G + 1, G + 7, B.pannello, B.pavimento, B.soffitto)
    box(-6, G + 2, 0, -6, G + 2, 13, B.pannello_riga)
    box(6, G + 2, 0, 6, G + 2, 13, B.pannello_riga)
    box(-1, G + 1, -1, 1, G + 3, -1, B.steel)
    box(0, G + 1, -1, 0, G + 2, -1, 0)
    for _, z in { 3, 10 } do
        box(-1, G + 8, z, 1, G + 8, z, B.lampada)
        for _, x in { -6, 6 } do box(x, G + 4, z, x, G + 4, z + 1, B.lampada) end
    end
    box(-6, G, 14, 6, G + 8, 15, B.pannello_scuro)
    for x = -2, 2 do
        for y = G + 1, G + 4 do
            put(x, y, 14, B.portone)
            put(x, y, 15, 0)
            note("porta1", x, y, 14)
        end
    end
    box(-3, G + 1, 14, -3, G + 5, 14, B.steel)
    box(3, G + 1, 14, 3, G + 5, 14, B.steel)
    box(-3, G + 5, 14, 3, G + 5, 14, B.steel)
    for _, k in L.LOCKS do put(k.x, k.y, k.z, B["serratura_" .. k.key]) end
    for _, x in { -5, 5 } do box(x, G + 1, 1, x, G + 1, 4, B.banco) end
    -- The corridor: slid sideways and up, the cracks showing where.
    for n, c in { { 16, 20, 0, 0 }, { 21, 25, 1, 0 }, { 26, 29, 3, 1 }, { 30, 33, 4, 1 }, { 34, 37, 3, 0 }, { 38, 41, 1, 0 }, { 42, 45, 0, 0 } } do
        local z0, z1, dx, y = c[1], c[2], c[3], G + c[4]
        room(dx - 2, dx + 2, z0, z1, y + 1, y + 4, B.pannello, B.pavimento, B.soffitto)
        if n > 1 then
            for x = dx - 3, dx + 3 do
                put(x, y, z0, B.crepa)
                put(x, y + 5, z0, B.crepa)
            end
            for h = y, y + 5 do
                put(dx - 3, h, z0, B.crepa_muro)
                put(dx + 3, h, z0, B.crepa_muro)
            end
        end
        put(dx, y + 5, z0 + 2, if n % 3 == 0 then B.lampada_rossa else B.lampada)
        if n % 3 ~= 0 then put(dx + (if n % 2 == 0 then 3 else -3), y + 3, z0 + 2, B.lampada) end
    end
    -- Open again from one piece to the next: a room's own end wall was put over the last one's.
    for _, c in { { 15, -2, 2, 0 }, { 20, -1, 2, 0 }, { 25, 1, 3, 1 }, { 29, 2, 5, 1 }, { 33, 2, 5, 1 }, { 37, 1, 3, 0 }, { 41, -1, 2, 0 }, { 45, -1, 1, 0 } } do
        for z = c[1], c[1] + 1 do box(c[2], G + 1 + c[4], z, c[3], G + 4, z, 0) end
    end
    -- A niche off it, behind a net, white inside and white across from it.
    room(8, 10, 34, 37, G + 1, G + 4, B.pannello_scuro, B.pavimento, B.soffitto)
    box(7, G + 1, 35, 7, G + 3, 36, B.rete)
    box(6, G + 1, 35, 6, G + 3, 36, 0)
    box(11, G + 1, 34, 11, G + 3, 37, B.panel)
    box(0, G + 1, 35, 0, G + 3, 36, B.panel)
    put(9, G + 5, 36, B.lampada)
    -- 2: the workshop.
    room(-14, 14, 47, 72, G + 1, G + 8, B.pannello, B.pavimento, B.soffitto)
    for _, x in { -15, 15 } do box(x, G + 2, 47, x, G + 2, 72, B.pannello_riga) end
    box(-1, G + 1, 45, 1, G + 3, 46, 0)
    for _, x in { -9, 0, 9 } do for _, z in { 51, 60, 68 } do box(x, G + 9, z, x + 1, G + 9, z, B.lampada) end end
    -- A lamp over each bench, on the wall, and between them.
    for _, x in { -15, 15 } do for _, z in { 47, 55, 56, 64, 65, 72 } do put(x, G + 4, z, B.lampada) end end
    for _, x in { -13, -4, 4, 13 } do put(x, G + 5, 73, B.lampada) end
    for _, x in { -11, -5, 5, 11 } do put(x, G + 4, 46, B.lampada) end
    for _, x in { -1, 2 } do box(x, G + 8, 60, x, G + 8, 60, B.lampada) end
    for name, b in L.BENCHES do
        local out = if b.x < -6 then -1 elseif b.x > 6 then 1 else 0
        put(b.x, G + 1, b.z, B["banco_" .. name])
        if out ~= 0 then put(b.x + out, G + 1, b.z, B.banco) end
    end
    box(-1, G + 1, 60, 2, G + 1, 60, B.banco)
    -- inferno: a basin, its valve at the bottom.
    room(-21, -16, 49, 53, 15, G + 5, B.pannello_scuro, B.steel, B.soffitto)
    box(-15, G + 1, 49, -15, G + 5, 53, 0)
    box(-15, G, 49, -15, G, 53, B.hazard)
    for x = -21, -16 do
        for z = 49, 53 do
            for y = 15, 19 do
                if x ~= -16 or z ~= 49 then
                    put(x, y, z, B.lava)
                    note("lava0", x, y, z)
                end
            end
        end
    end
    box(-16, 15, 49, -16, G, 49, B.scala_e)
    put(L.VALVE0[1], L.VALVE0[2], L.VALVE0[3], B.valve_open)
    put(-19, G + 6, 51, B.lampada_rossa)
    -- arena: three targets at the end of a lane.
    room(-26, -16, 57, 63, G + 1, G + 6, B.pannello_scuro, B.pavimento, B.soffitto)
    box(-15, G + 2, 57, -15, G + 6, 63, 0)
    box(-15, G + 1, 57, -15, G + 1, 63, B.banco)
    for _, t in L.TARGETS do put(t[1], t[2], t[3], B.bersaglio) end
    box(-22, G + 7, 58, -22, G + 7, 62, B.lampada)
    -- arpg: a hatch that snaps.
    room(-20, -17, 67, 70, G + 1, G + 4, B.pannello_scuro, B.pavimento, B.soffitto)
    box(-16, G + 1, 66, -15, G + 4, 71, B.steel)
    for z = 68, 69 do
        for y = G + 1, G + 2 do
            put(-16, y, z, 0)
            put(-15, y, z, B.porta)
            note("scatto", -15, y, z)
        end
    end
    put(-18, G + 5, 68, B.lampada)
    -- parkour: a shaft, a ledge and a beam to hang from.
    room(16, 22, 48, 54, G + 1, 38, B.pannello_scuro, B.pavimento, B.soffitto)
    box(15, G + 1, 49, 15, G + 5, 53, 0)
    box(19, 31, 48, 22, 31, 53, B.steel)
    box(19, 31, 48, 19, 31, 53, B.hazard)
    box(17, 37, 48, 17, 37, 54, B.legno)
    box(L.BEAM[1], L.BEAM[2], 50, L.BEAM[1], L.BEAM[2], 52, B.presa_accesa)
    put(17, 39, 49, B.lampada)
    put(21, 39, 52, B.lampada)
    -- chambers: a net three high, white behind it.
    room(16, 20, 57, 62, G + 1, G + 7, B.pannello_scuro, B.pavimento, B.soffitto)
    box(15, G + 1, 58, 15, G + 3, 61, B.rete)
    box(15, G + 4, 58, 15, G + 7, 61, 0)
    box(21, G + 1, 58, 21, G + 3, 61, B.panel)
    box(21, G + 5, 58, 21, G + 7, 61, B.panel)
    box(15, G + 1, 65, 15, G + 3, 67, B.panel)
    put(18, G + 8, 59, B.lampada)
    -- backrooms: a closet round a corner, black.
    room(17, 22, 66, 71, G + 1, G + 3, B.cenere, B.pavimento, B.soffitto)
    box(15, G + 1, 69, 16, G + 2, 70, 0)
    box(18, G + 1, 67, 18, G + 3, 71, B.cenere)
    for _, b in L.BUTTONS do put(b[1], b[2], b[3], B.tasto) end
    -- pista: the dial of the test bench, on the north wall.
    for x = L.DIAL.x0, L.DIAL.x1 do put(x, L.DIAL.y, L.DIAL.z, if x == (L.DIAL.x0 + L.DIAL.x1) // 2 then B.quadrante_verde else B.quadrante) end
    put(L.DIAL.button[1], L.DIAL.button[2], L.DIAL.button[3], B.pulsante)
    -- 3: the study.
    room(-9, 9, 75, 88, G + 1, 33, B.pannello, B.legno, B.soffitto)
    box(-10, G + 1, 74, 10, G + 1, 74, B.pannello_scuro)
    for z = 73, 74 do box(-1, G + 1, z, 1, G + 3, z, 0) end
    for x = -1, 1 do
        for y = G + 1, G + 3 do
            put(x, y, 74, B.porta)
            note("porta2", x, y, 74)
        end
    end
    box(-10, G + 2, 78, -10, G + 6, 85, B.lavagna)
    box(-10, G + 1, 78, -10, G + 1, 85, B.legno)
    -- The engineer's station (postazione.luau draws it over these).
    box(7, G + 1, 79, 7, G + 1, 86, B.sotto)
    box(9, G + 1, 79, 9, G + 2, 86, B.sotto)
    box(L.TAPE[1], G + 1, L.TAPE[3], L.TAPE[1], G + 2, L.TAPE[3], B.nastro)
    put(5, G + 1, 82, B.sgabello)
    box(-9, G + 1, 76, -8, G + 1, 77, B.coperta)
    put(5, G + 1, 88, B.appendiabiti)
    put(5, G + 2, 88, B.appendiabiti)
    box(-6, 29, 89, 6, 32, 89, B.cenere)
    box(-9, 28, 84, -8, 28, 86, B.legno)                             -- a high shelf, and the hook before it
    put(L.HOOK[1], L.HOOK[2], L.HOOK[3], B.presa_accesa)
    put(-10, 31, 85, B.lampada)
    put(L.ARMA.pulsante[1], L.ARMA.pulsante[2], L.ARMA.pulsante[3], B.pulsante)
    -- A pillar by the door with a hole in it, patched: the barrel is in there.
    box(3, G + 1, 75, 7, G + 3, 75, B.pannello)
    box(4, G + 1, 74, 6, G + 3, 74, 0)
    for x = 4, 6 do
        for y = G + 1, G + 3 do
            if y == G + 3 and x == 4 then continue end
            put(x, y, 75, B.toppa)
            note("muro", x, y, 75)
        end
    end
    for _, c in { { 4, 76 }, { 6, 76 }, { 7, 76 }, { 3, 77 } } do note("calcinacci", c[1], G + 1, c[2]) end
    for _, x in { -5, 5 } do put(x, G + 4, 74, B.lampada) end
    for _, z in { 78, 83, 87 } do put(10, 32, z, B.lampada) end
    for _, z in { 77, 86 } do put(-10, G + 5, z, B.lampada) end
    for _, x in { -4, 4 } do put(x, G + 4, 89, B.lampada) end
    put(-10, 28, 82, B.lampada_rossa)
    -- 4: the machine's room, round.
    local cx, cz, R = L.CX, L.CZ, L.R
    for x = cx - R - 2, cx + R + 2 do
        for z = cz - R - 2, cz + R + 2 do
            local r = math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2)
            if r >= R + 1.6 then continue end
            if r >= R + 0.5 then
                for y = L.PIT, L.TOP do
                    put(x, y, z, if y == G + 2 or y == L.GAL + 2 then B.pannello_riga elseif y < G then B.steel elseif y % 7 == 0 then B.pannello_scuro else B.pannello)
                end
                continue
            end
            put(x, L.PIT, z, B.steel)
            put(x, L.TOP, z, if r > 5 then B.soffitto else B.steel)
            if r < L.DAIS then
                for y = L.PIT, G + 1 do put(x, y, z, if r > 4.4 then B.hazard else B.steel) end
            else
                local n = if r < 11 then 1 elseif r < 16 then 2 else 3
                -- What the lever stands on stays.
                local keep = math.abs(x) <= 1 and math.abs(z - L.LEVER.z) <= 1
                for y = G - 1, G do
                    put(x, y, z, if keep then B.steel elseif n == 1 then B.anello_a elseif n == 2 then B.anello_b else B.anello_c)
                    if not keep then note("anello" .. n, x, y, z) end
                end
            end
            if r >= R - 3 then put(x, L.GAL, z, if r < R - 2 then B.griglia else B.anello_b) end
        end
    end
    -- What light there is: round the wall, under the gallery and over it, and in the pit.
    for i = 0, 19 do
        local a = i / 20 * 2 * math.pi
        local x, z = math.floor(cx + math.cos(a) * (R + 1) + 0.5), math.floor(cz + math.sin(a) * (R + 1) + 0.5)
        for _, y in { G + 4, L.GAL + 4 } do
            if L.at(x, y, z) ~= 0 then
                put(x, y, z, B.lampada)
                note("luci", x, y, z)
            end
        end
        if L.at(x, 12, z) ~= 0 then put(x, if i % 2 == 0 then 12 else 16, z, B.lampada_rossa) end
    end
    -- The breach's ring, standing on the dais.
    for a = 0, 63 do
        local t = a / 64 * 2 * math.pi
        local x, y = math.floor(cx + math.cos(t) * 5 + 0.5), math.floor(27 + math.sin(t) * 5 + 0.5)
        put(x, y, cz, B.breach)
        if math.abs(x - cx) > 3 and y < 27 then box(x, G + 2, cz, x, y - 1, cz, B.steel) end
    end
    -- The ten arms: a column from the pit to the roof, a beam to the middle, its lights, its key and a shield of plate.
    for i = 1, L.ARMS do
        -- A lamp let into the floor on either side, where the steps go.
        for _, q in { 8, 13 } do
            local a = i / L.ARMS * 2 * math.pi - math.pi / 2 + (if q == 8 then 0.3 else 0)
            local x, z = math.floor(cx + math.cos(a) * q + 0.5), math.floor(cz + math.sin(a) * q + 0.5)
            put(x, G, z, B.lampada)
        end
        local ax, az = L.arm(i, 18)
        for x = math.floor(ax) - 2, math.floor(ax) + 2 do
            for z = math.floor(az) - 2, math.floor(az) + 2 do
                local d = math.sqrt((x + 0.5 - ax) ^ 2 + (z + 0.5 - az) ^ 2)
                if d < 1.25 then for y = L.PIT, L.TOP - 1 do put(x, y, z, if y % 5 == 0 then B.braccio_giunto else B.braccio) end end
                -- Round it a shelf that stays when the floor goes.
                if d >= 1.25 and d < 2.4 and L.at(x, G, z) ~= 0 then
                    put(x, G, z, B.griglia)
                    put(x, G - 1, z, 0)
                    note("mensole", x, G, z)
                end
            end
        end
        for k = 0, 22 do
            local r = 18 - k * 0.5
            local x, z = L.arm(i, r)
            local y = math.floor(36 - k * 0.22)
            for h = y, y + 1 do
                put(math.floor(x), h, math.floor(z), if k % 5 == 2 and h == y then B.braccio_luce else B.braccio)
                if k % 5 == 2 and h == y then note("luce" .. i, math.floor(x), h, math.floor(z)) end
            end
        end
        local kx, kz = L.arm(i, 16.2)
        local sx, sz = math.floor(kx), math.floor(kz)
        put(sx, G + 1, sz, B.braccio)
        put(sx, G + 2, sz, B.presa)
        note("presa" .. i, sx, G + 2, sz)
        for h = 23, 31, 4 do
            local x, z = L.arm(i, 16.9)
            put(math.floor(x), h + 1, math.floor(z), B.braccio_luce)
            note("luce" .. i, math.floor(x), h + 1, math.floor(z))
        end
        -- The shield: a plate four wide and three high, between two arms.
        local mid = i / L.ARMS * 2 * math.pi - math.pi / 2
        for w = -1.6, 1.6, 0.4 do
            local x = math.floor(cx + 0.5 + math.cos(mid) * 13.5 - math.sin(mid) * w)
            local z = math.floor(cz + 0.5 + math.sin(mid) * 13.5 + math.cos(mid) * w)
            if i ~= 10 and L.at(x, G + 1, z) == 0 then
                for y = G + 1, G + 3 do
                    put(x, y, z, B.schermo_braccio)
                    note("schermo" .. i, x, y, z)
                end
            end
        end
    end
    -- Ladders on the wall, from the pit's floor up through the gallery.
    for _, s in { { -1, -9 }, { 1, -9 }, { -1, 9 }, { 1, 9 } } do
        local z = cz + s[2]
        local x = cx + s[1] * 23
        while L.at(x, 24, z) ~= 0 or L.at(x, L.PIT, z) == 0 do x -= s[1] end
        for y = L.PIT + 1, L.GAL do put(x, y, z, if s[1] < 0 then B.scala_o else B.scala_e) end
        note("scale", x, L.GAL + 1, z)
    end
    -- The rail of the gallery, with gaps to jump from.
    for i = 0, 119 do
        local a = i / 120 * 2 * math.pi
        if i % 12 > 7 then continue end
        local x, z = math.floor(cx + math.cos(a) * (R - 3) + 0.5), math.floor(cz + math.sin(a) * (R - 3) + 0.5)
        if L.at(x, L.GAL, z) ~= 0 and L.at(x, L.GAL + 1, z) == 0 then put(x, L.GAL + 1, z, B.ringhiera) end
    end
    for _, v in L.VALVES do put(v[1], v[2], v[3], B.valve_open) end
    -- The generators' niches, east and west: a net in front, white at one end, the generator at the other.
    for n, g in L.GENS do
        local s = if n == 1 then -1 else 1
        room(if s < 0 then -28 else 24, if s < 0 then -24 else 28, 110, 118, G + 1, G + 4, B.pannello_scuro, B.pavimento, B.soffitto)
        for x = 21, 23 do
            for z = 111, 117 do
                for y = G + 1, G + 4 do
                    if L.at(s * x, y, z) ~= 0 then put(s * x, y, z, if L.at(s * (x + 1), y, z) == 0 or x == 23 then B.rete else 0) end
                end
            end
        end
        box(s * 24, G + 1, 119, s * 28, G + 3, 119, B.panel)
        box(s * 29, G + 1, 111, s * 29, G + 3, 117, B.panel)      -- and across the back, in plain sight of the room
        box(s * 26, G + 5, 112, s * 26, G + 5, 116, B.lampada)
        put(g.x, g.y, g.z, B.generator)
        put(g.x, g.y + 1, g.z, B.generator)
        note("generatore" .. n, g.x, g.y, g.z)
        note("generatore" .. n, g.x, g.y + 1, g.z)
    end
    -- White panels to stand before, on either side of the way in and across from it.
    for _, z in { 98, 130 } do
        for _, x in { -3, 2 } do
            for k = x, x + 1 do
                for y = G + 1, G + 3 do
                    put(k, y, z, B.panel)
                    note("bianchi", k, y, z)
                end
            end
        end
    end
    -- In from the study, and the lever before the breach.
    for z = 89, 93 do
        local r = cz - z
        if r >= R + 0.5 then
            box(-2, G + 1, z, 2, G + 4, z, B.steel)
            box(-1, G + 1, z, 1, G + 3, z, 0)
            box(-2, G, z, 2, G, z, B.hazard)
        end
    end
    for x = -1, 1 do
        for y = G + 1, G + 3 do
            put(x, y, 90, B.porta)
            note("porta3", x, y, 90)
        end
    end
    put(L.LEVER.x, G + 1, L.LEVER.z, B.steel)
    put(L.LEVER.x, L.LEVER.y, L.LEVER.z, B.leva_giu)
    -- 5: out of the gallery to the north, shut until it is beaten.
    box(-9, L.GAL, 138, 8, L.GAL + 6, 143, B.pannello_scuro)
    box(-9, L.GAL, 138, 8, L.GAL, 143, B.steel)
    box(-8, L.GAL + 1, 138, 7, L.GAL + 5, 143, 0)
    for z = 133, 137 do
        for x = -7, 6 do
            local r = math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2)
            if r >= R + 0.5 then
                for y = L.GAL + 1, L.GAL + 4 do
                    local shut = r < R + 1.6
                    put(x, y, z, if shut then B.seal else 0)
                    if shut then note("uscita", x, y, z) end
                end
                put(x, L.GAL, z, B.steel)
            end
        end
    end
    box(-6, L.GAL + 6, 140, -6, L.GAL + 6, 141, B.lampada_rossa)
    box(5, L.GAL + 6, 140, 5, L.GAL + 6, 141, B.lampada_rossa)
    for x, a in cols do
        for z, c in a do
            for y, b in c do if b == B.lampada or b == B.lampada_rossa then table.insert(L.lamps, { x, y, z, b }) end end
        end
    end
end

-- For the escape's own (fuga.luau), before the ground is made.
L.box = box
L.put = put

-- The world's own ground: nothing but this.
function L.ground(ctx: any)
    for x = ctx.min_x, ctx.max_x do
        local a = cols[x]
        if a then
            for z = ctx.min_z, ctx.max_z do
                local c = a[z]
                if c then for y, b in c do core.set_block(x, y, z, b) end end
            end
        end
    end
end
-- Put back as it was, between those places: only what is another now.
function L.restore(x0: number, z0: number, x1: number, z1: number)
    for x = x0, x1 do
        for z = z0, z1 do
            for y = L.PIT, L.TOP do
                local b = L.at(x, y, z)
                if core.get_block(x, y, z) ~= b then core.set_block(x, y, z, b) end
            end
        end
    end
end
function L.set(name: string, b: number)
    for _, c in L.cells[name] or {} do core.set_block(c[1], c[2], c[3], b) end
end
-- And one of those lists as it was built.
function L.back(name: string)
    for _, c in L.cells[name] or {} do core.set_block(c[1], c[2], c[3], L.at(c[1], c[2], c[3])) end
end

return L
