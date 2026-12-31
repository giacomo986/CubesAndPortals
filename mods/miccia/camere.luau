--!strict
-- The test chambers: a store room with no door, behind chamber 06 and over
-- its panels. There is a window up there, one block, and white panels past
-- it: a portal goes through where a body does not. The room is this file's,
-- put up in the rock as they come. The bomb is thrown into one of Bruno's
-- portals and comes out of the other, which is behind Pepe.
local S = require("./scena")
local T = require("./talk")
local X, Y, Z = 126.0, 25, -4.0                   -- clear of where one comes out of the panels
local X0, X1, Z0, Z1, HIGH = 117, 129, -7, -2, 30 -- its inside; the chamber's own wall is z -1
local WX, WY = 119, 25                            -- the window in that wall
-- What is kept there: bits of chambers that did not work.
local KEPT = { { 129, 25, -7, "emitter" }, { 128, 25, -7, "metal" }, { 128, 26, -7, "target" }, { 129, 25, -2, "metal" }, { 129, 26, -2, "metal" },
    { 128, 25, -2, "dispenser_bounce" }, { 129, 25, -3, "glass" }, { 117, 25, -2, "metal" }, { 117, 25, -7, "dispenser_speed" } }

local function built(): boolean
    if not core.loaded(X0, Y, Z0) or not core.loaded(X1 + 1, Y, 0) then return false end
    local metal, panel, light, floor = core.node_id("chambers_core:metal"), core.node_id("chambers_core:panel"), core.node_id("chambers_core:light"), core.node_id("chambers_core:floor")
    if metal == nil or panel == nil or light == nil or floor == nil then return false end
    if core.get_block(X0 - 1, Y, Z0 - 1) ~= metal or core.get_block(125, 27, -4) ~= 0 then
        for x = X0 - 1, X1 + 1 do
            for z = Z0 - 1, Z1 do
                for y = Y - 1, HIGH + 1 do
                    local wall = x < X0 or x > X1 or z < Z0
                    local id = if y == Y - 1 then floor elseif y == HIGH + 1 then (if x % 3 == 1 and z % 3 == 1 and not wall then light else metal) elseif wall then metal else 0
                    -- What a portal takes, straight across from the window.
                    if z < Z0 and x >= 118 and x <= 122 and y >= Y and y <= HIGH then id = panel end
                    core.set_block(x, y, z, id)
                end
            end
            for y = 29, HIGH + 1 do core.set_block(x, y, -1, metal) end      -- over the chamber's own wall
        end
        for _, k in KEPT do core.set_block(k[1] :: number, k[2] :: number, k[3] :: number, core.node_id("chambers_core:" .. k[4]) or 0) end
    end
    -- In a world from before, the window is four wide and two high.
    for x = 118, 121 do
        for y = 25, 26 do
            local id = if x == WX and y == WY then 0 else metal
            if core.get_block(x, y, -1) ~= id then core.set_block(x, y, -1, id) end
        end
    end
    return true
end

-- Two of Bruno's, small: the first before Pepe, the other at his back.
local function holes(s: S.Show): ({ number }, { number })
    local ax, ay, az = S.at(s, { 1.4, 2.1 })
    local bx, by, bz = S.at(s, { -2.0, 1.2 })
    return { ax, ay + 1.2, az }, { bx, by + 1.2, bz }
end

local function steps(s: S.Show, new: boolean): { T.Step }
    local into, out = holes(s)
    local lies = { S.at(s, { -0.9, 1.5 }) }
    return S.join({
        { who = "bruno", look = "scared", say = "Da dove arrivi? Qui non c'è la porta." },
        { who = "pepe", to = "bruno", look = "happy", say = "Dal muro, Bruno! Come noi." },
    }, if new then { S.WHO[2], S.WHO[3] } else {
        { who = "pepe", look = "happy", say = "E poi è una vecchia conoscenza. Occhio alle scope!" },
    }, S.counts(s), {
        { who = "pepe", look = "plain", say = "Qui le stanze provano la gente. Oggi la gente prova una stanza." },
        { ask = {
            { "Che stanza è questa?", {
                { who = "bruno", look = "plain", say = "Un ripostiglio. Ci tengono le scope e gli errori." },
                { who = "pepe", look = "happy", say = "Siamo in ottima compagnia!" },
            } },
            { "Chi ti ha dato quel congegno?", {
                { who = "bruno", look = "sad", say = "Me l'ha affidato qualcuno. Non era per me." },
                { who = "pepe", to = "bruno", look = "scared", say = "Ah no? E per chi era?" },
                { who = "bruno", to = "away", look = "sad", say = "...Si deve scaldare." },
            } },
        }, silent = { { who = "bruno", to = "pepe", look = "scared", say = "Non toccare quel bottone, Pepe." }, { who = "pepe", to = "bruno", look = "scared", say = "Quale bottone?" } } },
        { who = "pepe", to = "bruno", look = "happy", say = "Bruno, aprimi un buco. Questa la mando lontano!" },
        { who = "bruno", to = "pepe", look = "plain", say = "Quanto lontano?" },
        { who = "pepe", to = "bruno", look = "happy", say = "Il più lontano possibile!", run = function()
            S.lit(s)
            S.tell("rift_open", 91, into[1], into[2], into[3], 0.6)
            S.tell("rift_open", 92, out[1], out[2], out[3], 0.6)
            S.sound("portal", into[1], into[2], into[3])
        end },
        { who = "pepe", look = "happy", wait = 40, run = function()
            S.throws(s, into[1], into[2], into[3], 12, 0.5)
            S.after(20, function()
                S.tell("portal", into[1], into[2], into[3])
                S.tell("portal", out[1], out[2], out[3])
                S.tell("toss", out[1], out[2], out[3], lies[1], lies[2] + 0.02, lies[3], 0.6, 0.35)
            end)
            S.after(32, function()
                S.tell("bomb", lies[1], lies[2] + 0.02, lies[3], 1)
                S.sound("passo_bruno", lies[1], lies[2], lies[3])
                S.tell("rift_close", 91)
                S.tell("rift_close", 92)
            end)
        end },
        { who = "pepe", to = "bruno", look = "happy", say = "Visto? Dov'è finita?" },
        { who = "bruno", to = "pepe", look = "scared", say = "Dietro di te." },
        { who = "pepe", to = "bruno", look = "plain", say = "Dietro dove?" },
        { who = "pepe", look = "scared", wait = 46, run = function()
            S.tell("bomb", lies[1], lies[2], lies[3], 0)
            S.bang(s, lies[1], lies[2] + 0.5, lies[3], true)
        end },
    }, S.QUASI, {
        { who = "pepe", to = "bruno", look = "angry", say = "Avevo detto lontano!" },
        { who = "bruno", to = "pepe", look = "plain", say = "Ha fatto il giro del mondo. Più lontano di così." },
        { who = "pepe", to = "away", look = "sad", say = "Secondo te qui c'è qualcuno che guarda quando sbagliamo?" },
        { who = "bruno", to = "pepe", look = "sad", say = "Qui sì. È pieno di occhi." },
        { who = "pepe", to = "away", look = "sad", say = "Allora ha visto tutto." },
        { ask = {
            { "Ha visto uno che ci riprova.", {
                { who = "pepe", look = "happy", say = "...Detta così suona meglio." },
                { who = "bruno", look = "happy", say = "È così, Pepe." },
            } },
            { "Tutto cosa?", {
                { who = "pepe", look = "scared", say = "Niente. La bomba. Cosa, se no?" },
            } },
        }, silent = { { who = "bruno", to = "pepe", look = "happy", say = "Ha visto uno che ci riprova." } } },
        S.hint(),
    }, S.APRI)
end

return {
    place = "chambers", rift = false, lamp = { 0.9, 2.2, 1 }, near = 5.4, holds = "miccia:bomba",
    spot = { x = X, y = Y, z = Z, dx = -1, dz = 0, see = 40, from = { 119.5, 20, 9 }, inside = { X - 4.6, Y, Z } },
    stands = { pepe = { 0, 0.8 }, bruno = { 0, -0.8 } }, exit = { -2, 0 },
    calls = { { "bruno", "plain", "Pepe, in questa stanza non c'è la porta." }, { "pepe", "happy", "Appunto! Così non ci disturba nessuno." } },
    chases = {},
    ready = function(_) return built() end,
    steps = steps,
} :: S.Play
