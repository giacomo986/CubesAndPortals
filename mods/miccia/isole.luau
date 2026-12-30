--!strict
-- The floating islands: on one with no bridge to it (skies says which, the
-- nearest to where everybody comes), so only by glider. Pepe drops his bomb
-- over the edge, where there is nothing to break; the wind brings it back up.
local S = require("./scena")
local T = require("./talk")

local function steps(s: S.Show, new: boolean): { T.Step }
    local ex, _, ez = S.at(s, { -13, 0 })
    return S.join({
        { who = "pepe", look = "happy", say = "Qui non disturbo proprio nessuno!" },
        { who = "bruno", look = "sad", say = "L'ha scelta perché qui non può rompere niente." },
        { who = "pepe", to = "bruno", look = "plain", say = "Sotto c'è solo il vuoto. E il vuoto non si rompe." },
    }, if new then S.WHO else {
        { who = "pepe", look = "happy", say = "Oh, sei tu! Volando! Allora si può fare." },
    }, S.counts(s), {
        { who = "pepe", look = "happy", say = "La lascio cadere, e scoppia lontano da tutti. Una prova educata." },
        { ask = {
            { "E laggiù cosa incolla?", {
                { who = "pepe", look = "scared", say = "...A questo non avevo pensato." },
                { who = "bruno", look = "plain", say = "Strano." },
            } },
            { "Senza ponte, come tornate?", {
                { who = "bruno", look = "plain", say = "Abbiamo la nostra porta." },
                { who = "pepe", look = "happy", say = "Il ponte lo incollo dopo!" },
            } },
        }, silent = { { who = "pepe", look = "happy", say = "Senti che silenzio. Nemmeno un coccio." } } },
        { who = "pepe", look = "happy", say = "Ciao, bomba!", run = function() S.lit(s) end },
        { wait = 40, run = function() S.throws(s, ex, s.y - 26, ez, 44, 9) end },
        { who = "pepe", to = "bruno", look = "plain", say = "Uno... due... tre..." },
        { who = "bruno", to = "pepe", look = "plain", say = "Niente." },
        { who = "bruno", look = "scared", wait = 30, run = function() S.sound("fischio", ex, s.y - 4, ez) end },
        { who = "bruno", to = "pepe", look = "scared", say = "Pepe. Qui il vento va in su." },
        { who = "pepe", look = "scared", wait = 38, run = function()
            local x, _, z = S.at(s, { -2.2, -1.2 })
            S.tell("toss", ex, s.y - 12, ez, x, s.y + 1.7, z, 1.7, 3.2)
            S.after(34, function() S.tell("drift", x, s.y + 1.7, z, x + s.dx * 1.2, s.y + 1.5, z + s.dz * 1.2, 4.5) end)
        end },
        { who = "pepe", look = "scared", say = "...È tornata." },
        { who = "pepe", look = "scared", wait = 44, run = function()
            local x, _, z = S.at(s, { -1.2, -1.0 })
            S.tell("still")
            S.bang(s, x, s.y + 1.5, z, true)
        end },
    }, S.QUASI, {
        { who = "pepe", to = "away", look = "sad", wait = 24 },
        { who = "pepe", to = "away", look = "sad", say = "Una volta ne ho buttata via una. Tanto tempo fa." },
        { who = "bruno", to = "pepe", look = "sad", say = "Lo so." },
        { who = "pepe", to = "away", look = "sad", say = "Speravo che non tornasse su." },
        { ask = {
            { "Che cosa aveva rotto?", {
                { who = "pepe", look = "scared", say = "Niente! Chi ha detto rotto? Io ho detto buttata." },
                { who = "bruno", to = "pepe", look = "sad", say = "Va bene, Pepe." },
            } },
            { "A volte il vento gira.", {
                { who = "pepe", look = "plain", say = "Dici che può anche portare indietro le cose belle?" },
                { who = "bruno", to = "pepe", look = "happy", say = "Ha appena portato qualcuno in visita." },
            } },
        }, silent = { { who = "bruno", to = "pepe", look = "sad", say = "Vieni via dal bordo, Pepe." } } },
        S.hint(),
    }, S.APRI)
end

return {
    place = "skies", rift = false, near = 5, holds = "miccia:bomba",
    stands = { pepe = { 0, -0.8 }, bruno = { 0, 0.8 } }, exit = { 2, 2.6 },
    calls = { { "pepe", "happy", "Qui non disturbo proprio nessuno!" }, { "bruno", "scared", "Non guardare di sotto, Pepe." } },
    chases = { "skies:owlman" },
    steps = steps,
} :: S.Play
