--!strict
-- The valley of Basoalth: at the village's well, between two armies. The bomb
-- goes down the well, and what comes up are flowers; for as long as they
-- fall nobody shoots (front_game listens to miccia:peace).
local S = require("./scena")
local T = require("./talk")
local X, Y, Z = 132.5, 20, 135.6                -- south of the well, which is in the middle of the village
local WELL = { 132.5, 20.1, 132.5 }

local function steps(s: S.Show, new: boolean): { T.Step }
    return S.join({
        { who = "bruno", to = "pepe", look = "scared", say = "Pepe, qui si sparano addosso." },
        { who = "pepe", to = "bruno", look = "happy", say = "Per questo ci siamo venuti! Quella di oggi incolla due eserciti." },
    }, if new then S.WHO else {
        { who = "pepe", look = "happy", say = "Oh, sei tu! Stai giù, che oggi fischia." },
    }, S.counts(s), {
        { who = "pepe", look = "plain", say = "Va messa proprio in mezzo. Il centro esatto è il pozzo." },
        { who = "bruno", to = "pepe", look = "plain", say = "Il centro esatto è la bandiera." },
        { who = "pepe", to = "bruno", look = "angry", say = "Quella è occupata." },
        { ask = {
            { "Perché si combattono?", {
                { who = "bruno", look = "sad", say = "Non se lo ricordano. Gliel'ho chiesto." },
                { who = "pepe", look = "plain", say = "A tutti e due. Hanno detto: hanno cominciato loro." },
            } },
            { "Così sparano a voi.", {
                { who = "pepe", look = "scared", say = "A noi? E perché? Noi non siamo contro nessuno." },
                { who = "bruno", look = "sad", say = "È quello che li confonde." },
            } },
        }, silent = { { who = "bruno", to = "pepe", look = "scared", say = "Questa era vicina. Sbrigati, Pepe." } } },
        { who = "pepe", look = "happy", say = "Pronti? Giù nel pozzo!", run = function() S.lit(s) end },
        { wait = 36, run = function() S.throws(s, WELL[1], WELL[2], WELL[3], 22, 1.6) end },
        { who = "bruno", to = "pepe", look = "scared", say = "Giù la testa!", run = function() S.act(s, "bruno", "bom_riparo") end },
        { wait = 56, run = function()
            S.tell("petals", WELL[1], WELL[2] + 0.4, WELL[3])
            S.sound("petali", WELL[1], WELL[2] + 1, WELL[3])
            core.event.emit("miccia:peace", { secs = 24 })
            S.act(s, "pepe", "bom_stupore")
        end },
        { who = "pepe", to = "bruno", look = "scared", say = "...Fiori?" },
        { who = "bruno", look = "plain", say = "Ascoltate.", run = function() S.up(s, "bruno") end },
        { who = "bruno", look = "happy", wait = 60, run = function() S.act(s, "bruno", "bom_stupore") end },
        { who = "bruno", look = "happy", say = "Non spara più nessuno.", run = function()
            S.up(s, "pepe")
            S.up(s, "bruno")
        end },
        { who = "pepe", to = "bruno", look = "sad", say = "Però non ha incollato niente." },
        { who = "bruno", to = "pepe", look = "happy", say = "Quasi, Pepe. Questa era la più bella." },
        { ask = {
            { "Potresti farne altre così.", {
                { who = "pepe", look = "scared", say = "Così? Ma è venuta sbagliata!" },
                { who = "bruno", to = "pepe", look = "plain", say = "Magari era quella giusta." },
            } },
            { "Quanto dura?", {
                { who = "bruno", look = "sad", say = "Poco. Però adesso sanno com'è." },
            } },
        }, silent = { { who = "pepe", look = "plain", say = "Ho un petalo in un orecchio." } } },
        { who = "pepe", to = "away", look = "sad", say = "Bruno, se uno rompe una cosa grande, dopo gli sparano?" },
        { who = "bruno", to = "pepe", look = "sad", say = "A te no, Pepe. Dovrebbero prima prendere me." },
        S.hint(),
    }, S.APRI)
end

return {
    place = "front", rift = false, lamp = { 0.8, 1.9, 1 }, near = 6, holds = "miccia:bomba",
    spot = { x = X, y = Y, z = Z, dx = 0, dz = 1, see = 60, from = { X, Y, Z + 9 } },
    stands = { pepe = { 0, -0.8 }, bruno = { 0, 0.8 } }, exit = { 1, -3 },
    calls = { { "bruno", "scared", "Giù la testa!" }, { "pepe", "happy", "È solo un temporale. Bello forte!" } },
    chases = {},
    -- Shells carve the village for good: they stand there if there is ground and room.
    ready = function(s)
        local x, y, z = math.floor(s.x), s.y, math.floor(s.z)
        for a = -1, 1 do
            if not core.node_solid(core.get_block(x + a, y - 1, z)) or core.node_solid(core.get_block(x + a, y, z)) or core.node_solid(core.get_block(x + a, y + 1, z)) then return false end
        end
        return true
    end,
    steps = steps,
} :: S.Play
