--!strict
-- The arpg's moor: in a barrel, away from the road, among those one breaks
-- without a thought (arpg_game/botte.luau says which it is, and who broke
-- it). It had water in it: the powder is wet, and all it makes is smoke.
local S = require("./scena")
local T = require("./talk")

local function steps(s: S.Show, new: boolean): { T.Step }
    return S.join({
        { who = "pepe", look = "angry", say = "Ehi! Quella era casa mia!" },
        { who = "bruno", look = "plain", say = "Era una botte." },
        { who = "pepe", to = "bruno", look = "angry", say = "Non è una botte, è un laboratorio. Era." },
    }, if new then { S.WHO[2], S.WHO[3] } else {
        { who = "pepe", look = "happy", say = "Ah, sei tu! Bussare, la prossima volta." },
    }, S.counts(s), {
        { who = "pepe", look = "happy", say = "Qui fuori i morti camminano. Ma dentro una botte non ti cerca nessuno!" },
        { who = "bruno", look = "plain", say = "Ci ha trovati la prima persona che è passata." },
        { ask = {
            { "Io rompo tutte le botti.", {
                { who = "bruno", look = "sad", say = "Si era capito." },
                { who = "pepe", look = "happy", say = "Di solito dentro ci sono monete. Stavolta c'eravamo noi!" },
            } },
            { "Ci stavate in due?", {
                { who = "pepe", look = "happy", say = "Benissimo! Basta respirare a turno." },
                { who = "bruno", look = "sad", say = "Il suo turno era sempre più lungo." },
            } },
        }, silent = { { who = "pepe", look = "sad", say = "Ho una scheggia dove non dico." } } },
        { who = "pepe", look = "happy", say = "Però la bomba è salva. State a vedere!", run = function() S.lit(s) end },
        { who = "bruno", to = "pepe", look = "scared", say = "Pepe, nella botte c'era l'acqua." },
        { who = "pepe", to = "bruno", look = "plain", say = "Un dito! Un dito d'acqua." },
        { who = "pepe", look = "scared", wait = 110, run = function()
            local x, y, z = core.mob_pos(s.actors.pepe.id)
            if x == nil then return end
            S.tell("fuse", 0)
            S.tell("fog", x + s.dx * 0.4, y + 0.9, z + s.dz * 0.4, 4)
            S.sound("vapore", x, y + 1, z)
            S.after(30, function()
                S.act(s, "pepe", "bom_tossisce")
                S.act(s, "bruno", "bom_tossisce")
            end)
            S.after(104, function()
                S.act(s, "pepe", "")
                S.act(s, "bruno", "")
            end)
        end },
    }, S.QUASI, {
        { who = "pepe", to = "bruno", look = "angry", say = "Nemmeno il botto! Questa non la conto." },
        { who = "bruno", to = "pepe", look = "plain", say = "Contala, contala." },
        { who = "pepe", to = "away", look = "sad", say = "In una botte si sta bene. Nessuno ti chiede niente." },
        { who = "bruno", to = "pepe", look = "sad", say = "E cosa dovrebbero chiederti?" },
        { who = "pepe", to = "away", look = "sad", say = "...Niente. Appunto." },
        { ask = {
            { "A me puoi dirlo.", {
                { who = "pepe", look = "sad", say = "Un'altra volta. Quando ne faccio una che funziona." },
                { who = "bruno", look = "sad", say = "Lo dice da un pezzo." },
            } },
            { "Cercate un'altra botte?", {
                { who = "pepe", look = "happy", say = "Una con la porta!" },
                { who = "bruno", look = "plain", say = "Si chiama casa, Pepe." },
            } },
        }, silent = { { who = "bruno", to = "pepe", look = "plain", say = "Vieni. Ti asciugo la testa." } } },
        S.hint(),
    }, S.APRI)
end

return {
    place = "arpg", rift = false, hidden = true, near = 5, holds = "miccia:bomba",
    stands = { pepe = { 0, -0.8 }, bruno = { 0, 0.8 } }, exit = { 2.6, 0 },
    calls = { { "pepe", "plain", "Bruno, fai la botte." }, { "bruno", "plain", "La sto facendo, Pepe. Zitto." } },
    chases = { "arpg_core:zombie", "arpg_core:skeleton", "arpg_core:imp" },
    steps = steps,
} :: S.Play
