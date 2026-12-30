--!strict
-- The trials: beside the pad after the second rope, the two of them falling
-- for ever, out of a portal and into the one under it. A rope from the rope
-- gun stops them (their own machine tells of the shot: init.luau's `rope`).
-- The bomb stays in there, falls faster and faster, and goes off twice.
local S = require("./scena")
local T = require("./talk")
local CX, CZ, LOW, TOP = -95, 10.5, 16, 42       -- the way they fall
local X, Y, Z = -95.5, 30, 3.0                   -- where they come down, on the pad
local FAST = 13                                   -- m/s: they are to be seen going by
local caught = 0                                  -- ticks they have been on the rope

local function every(s: S.Show)
    if s.state ~= "here" then return end
    local pepe, bruno = s.actors.pepe.id, s.actors.bruno.id
    if caught > 0 then
        caught += 1
        if caught == 24 then
            for _, who in { "pepe", "bruno" } do
                core.mob_velocity(s.actors[who].id, 0, 0, 0)
                core.mob_place(s.actors[who].id, S.at(s, if who == "pepe" then { 0, -0.8 } else { 0, 0.8 }))
                S.act(s, who, "")
            end
            S.sound("tonfo", s.x, s.y, s.z)
            S.tell("puff", s.x, s.y + 0.3, s.z)
        end
        return
    end
    for i, id in { pepe, bruno } do
        local x, y, z = core.mob_pos(id)
        if x == nil then continue end
        -- In the middle of the two openings, or what comes out of one would miss the other.
        if math.abs(x - CX) > 1.3 or math.abs(z - CZ) > 1.3 or y < LOW - 2 then
            core.mob_place(id, CX + (if i == 1 then -0.6 else 0.6), TOP - 2.5 - i * 3, CZ)
        end
        core.mob_velocity(id, 0, -FAST, 0)
    end
end
local function catches(s: S.Show, p: number, dx: number, dy: number, dz: number)
    local x, y, z = core.player_pos(p)
    if x == nil then return end
    -- The nearest the shot comes to where they fall, seen from over it.
    local flat = dx * dx + dz * dz
    if flat < 0.02 then return end
    local t = ((CX - x) * dx + (CZ - z) * dz) / flat
    local ex, ey, ez = x + dx * t, y + 1.6 + dy * t, z + dz * t
    if t < 0 or t > 45 or (ex - CX) ^ 2 + (ez - CZ) ^ 2 > 2.2 ^ 2 or ey < LOW - 2 or ey > TOP + 2 then return end
    caught = 1
    for _, who in { "pepe", "bruno" } do
        local id = s.actors[who].id
        local bx, by, bz = core.mob_pos(id)
        if bx == nil then continue end
        S.tell("rope", x + dx * 0.6 - dz * 0.25, y + 1.3 + dy * 0.6, z + dz * 0.6 + dx * 0.25, id, 1.1)
        core.mob_place(id, bx, math.clamp(by, Y - 3, Y + 5), bz)
        core.mob_velocity(id, (s.x - bx) / 1.1, 9 + (Y - math.clamp(by, Y - 3, Y + 5)), (s.z - bz) / 1.1)
        S.act(s, who, "bom_vola")
    end
    S.sound("corda", CX, y + 1, CZ)
    S.tell("spin", CX, TOP - 0.3, CZ, LOW + 0.3, 300)
    S.after(34, function() S.go(p) end)
end
local function heard(s: S.Show, p: number, text: string)
    local dx, dy, dz = core.player_look(p)
    if text == "rope" and caught == 0 and dx then catches(s, p, dx, dy, dz) end
end
-- The rope that was not shot, straight at where they fall.
local function opens(s: S.Show, p: number)
    local x, y, z = core.player_pos(p)
    if x == nil or caught > 0 then return end
    local dx, dy, dz = CX - x, Y + 1 - y - 1.6, CZ - z
    local far = math.sqrt(dx * dx + dy * dy + dz * dz)
    catches(s, p, dx / far, dy / far, dz / far)
end
local function gate(open: boolean)
    if not open then
        core.portal_close(CX, LOW, CZ)
        core.portal_close(CX, TOP, CZ)
        return
    end
    local low = core.portal_open(CX, LOW, CZ, 2, 1, 0, 1.6, 1.6, 1)
    local top = core.portal_open(CX, TOP, CZ, 2, -1, 0, 1.6, 1.6, 2)
    if low >= 0 and top >= 0 then core.portal_link(low, top) end
end

local function steps(s: S.Show, new: boolean): { T.Step }
    return S.join({
        { who = "pepe", look = "happy", say = "Terra! Terra vera! Bruno, senti com'è ferma!" },
        { who = "bruno", look = "plain", say = "Grazie. Cominciavo a contare i giri." },
        { who = "pepe", look = "happy", say = "Quattrocentododici!" },
    }, if new then { S.WHO[2], S.WHO[3] } else {
        { who = "pepe", look = "happy", say = "Ah, sei tu! Lo dicevo che prima o poi passava qualcuno." },
    }, S.counts(s), {
        { who = "pepe", look = "plain", say = "Solo che la bomba è rimasta là dentro." },
        { who = "bruno", to = "pepe", look = "scared", say = "Accesa, Pepe?" },
        { who = "pepe", to = "bruno", look = "happy", say = "Un po' sì." },
        { ask = {
            { "Come ci siete finiti?", {
                { who = "bruno", look = "sad", say = "Ho aperto un'uscita sotto i piedi." },
                { who = "pepe", look = "happy", say = "E l'altra sopra la testa. Così non ci perdevamo!" },
            } },
            { "E adesso cosa succede?", {
                { who = "pepe", look = "happy", say = "Cade sempre più forte. Quando scoppia, incolla il sopra col sotto!" },
                { who = "bruno", look = "scared", say = "Facciamo un passo indietro." },
            } },
        }, silent = { { who = "pepe", look = "sad", say = "Mi gira la testa. Dal basso in alto." } } },
        { who = "bruno", to = "pepe", look = "scared", say = "Pepe. Il fischio è cambiato." },
        { who = "bruno", look = "scared", wait = 30, run = function()
            S.tell("spin", 0, 0, 0, 0, 0)
            S.bang(s, CX, 24, CZ, false)
        end },
        { who = "pepe", to = "bruno", look = "angry", say = "...Quasi." },
        { wait = 26, run = function()
            S.bang(s, CX, 36, CZ, false)
            S.tell("fog", CX, 36, CZ, 0.8)
        end },
        { who = "pepe", to = "bruno", look = "scared", say = "...Quasi." },
        { who = "bruno", to = "pepe", look = "sad", say = "Quasi. Due volte." },
        { who = "pepe", to = "away", look = "sad", say = "Mentre cadevo ho pensato: se non arrivo mai in fondo, non rompo niente." },
        { who = "bruno", to = "pepe", look = "plain", say = "E nemmeno aggiusti niente." },
        { who = "pepe", to = "bruno", look = "happy", say = "...È vero! Non ci avevo pensato." },
        { who = "bruno", look = "plain", say = "Ci hai tirati fuori al volo. È la seconda volta." },
        { who = "pepe", to = "bruno", look = "scared", say = "La seconda? E la prima quand'è stata?" },
        { ask = {
            { "Già. Quando?", {
                { who = "bruno", to = "away", look = "sad", say = "...Dicevo così." },
                { who = "pepe", to = "bruno", look = "plain", say = "Non dici mai così." },
            } },
            { "Non ero io.", {
                { who = "bruno", look = "sad", say = "No. Però era uguale." },
                { who = "pepe", to = "bruno", look = "scared", say = "Uguale come?" },
            } },
        }, silent = { { who = "bruno", to = "away", look = "sad", say = "...Dicevo così." } } },
        S.hint(),
        { who = "pepe", to = "bruno", look = "happy", say = "Bruno, apri! Ma di lato, stavolta." },
        S.APRI[2],
    })
end

return {
    place = "parkour", rift = false, near = 4, waits = true,
    spot = { x = X, y = Y, z = Z, dx = 0, dz = -1, see = 46, from = { -92.5, 30, 0.8 }, inside = { -94.6, 30, 0.2 } },
    stands = { pepe = { -7.5, 0 }, bruno = { -7.5, 0 } }, exit = { 0, 3 },
    calls = { { "pepe", "scared", "Bruno! Siamo caduti!" }, { "bruno", "plain", "Lo so. Da dieci minuti." } },
    chases = {},
    laid = function(_)
        caught = 0
        gate(true)
    end,
    ends = function(_)
        gate(false)
        S.tell("spin", 0, 0, 0, 0, 0)
    end,
    every = every, heard = heard, opens = opens,
    steps = steps,
} :: S.Play
