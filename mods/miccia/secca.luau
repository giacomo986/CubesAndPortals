--!strict
-- The Shoal: on the Morsalto's deck, among the voices that lie to whoever
-- hears them out of the mist, one does not: Bruno's, from the stern. Whoever
-- goes to look finds them (secca/scene.luau says when: never in the fight).
local S = require("./scena")
local T = require("./talk")

local function steps(s: S.Show, new: boolean): { T.Step }
    local bx, by, bz = S.at(s, { -1, -9 })
    local fx, fy, fz = S.at(s, { -16, -40 })
    return S.join({
        { who = "pepe", look = "scared", say = "Chi va là? Sei vero?" },
        { who = "bruno", to = "pepe", look = "plain", say = "È vero, Pepe. Le bugie non hanno le scarpe." },
    }, if new then { S.WHO[2], S.WHO[3] } else {
        { who = "pepe", look = "happy", say = "Oh, sei proprio tu! Tra tutte le voci hai scelto la nostra." },
    }, S.counts(s), {
        { who = "pepe", look = "happy", say = "La nebbia è tutta strappata. Oggi incollo la nebbia." },
        { who = "bruno", to = "pepe", look = "plain", say = "La nebbia non si incolla." },
        { who = "pepe", to = "bruno", look = "happy", say = "Per questo la prova è interessante!" },
        { ask = {
            { "Qui le voci mentono tutte.", {
                { who = "bruno", look = "plain", say = "Tutte. La mia no." },
            } },
            { "Che ci fate su questa nave?", {
                { who = "bruno", look = "plain", say = "Vela lo sa. Ha detto di non toccare niente." },
                { who = "pepe", look = "happy", say = "E io non tocco niente. La butto fuori!" },
            } },
        }, silent = { { who = "bruno", look = "scared", say = "Zitti. Adesso ne parla un'altra." } } },
        { who = "pepe", look = "happy", say = "Bomba in mare!", run = function() S.lit(s) end },
        { wait = 40, run = function()
            S.throws(s, bx, by - 3.2, bz, 24, 1.6)
            S.after(32, function()
                S.sound("tuffo", bx, by - 2, bz)
                S.tell("drift", bx, by - 3.1, bz, fx, by - 3.1, fz, 14)
            end)
        end },
        { who = "pepe", look = "scared", say = "...Galleggia." },
        { who = "bruno", to = "pepe", look = "plain", say = "Quella di ferro?" },
        { who = "pepe", to = "bruno", look = "angry", say = "Dentro c'è molta aria!" },
        { who = "bruno", look = "plain", say = "Se ne va, Pepe." },
        { who = "pepe", look = "sad", wait = 60 },
        { who = "pepe", look = "scared", wait = 60, run = function()
            S.tell("splash", fx, by - 3.2, fz)
            S.tell("far", fx, by - 2, fz)
            S.sound("onda", bx, by, bz)
        end },
    }, S.QUASI, {
        { who = "bruno", to = "pepe", look = "sad", say = "Per un momento però la nebbia si è aperta." },
        { who = "pepe", to = "away", look = "sad", wait = 26 },
        { who = "pepe", to = "away", look = "sad", say = "Bruno, là fuori ho sentito anche la mia, di voce." },
        { who = "bruno", to = "pepe", look = "sad", say = "E cosa diceva?" },
        { who = "pepe", to = "away", look = "sad", say = "Diceva: sono stato io." },
        { ask = {
            { "La nebbia dice le bugie.", {
                { who = "pepe", look = "sad", say = "...Tutte?" },
                { who = "bruno", to = "pepe", look = "happy", say = "Tutte, Pepe." },
            } },
            { "A fare cosa?", {
                { who = "pepe", look = "scared", say = "Non l'ha detto. Le voci non finiscono mai le frasi." },
                { who = "bruno", to = "pepe", look = "sad", say = "Andiamo via di qui, Pepe." },
            } },
        }, silent = { { who = "bruno", to = "pepe", look = "sad", say = "La nebbia dice le bugie, Pepe." } } },
        S.hint(),
    }, S.APRI)
end

return {
    place = "secca", rift = false, lamp = { 0.9, 2.1, 1 }, hidden = true, near = 5, apart = 320, holds = "miccia:bomba",
    stands = { pepe = { 0, -0.8 }, bruno = { 0, 0.8 } }, exit = { -1.8, 0 },
    calls = { { "bruno", "scared", "Ti farai male, Pepe." } },
    chases = {},
    steps = steps,
} :: S.Play
