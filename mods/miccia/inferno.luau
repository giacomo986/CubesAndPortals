--!strict
-- The Inferno: on a bridge of a fortress, broken off halfway, which Pepe means
-- to glue. The easy one to find: whoever walks on a fortress meets them. His
-- bomb goes off before he lights it, since everything there is lit already --
-- and he asks who lit it, looking away (docs/STORY.md: he thinks he did).
local S = require("./scena")
local T = require("./talk")

local function steps(s: S.Show, new: boolean): { T.Step }
    local out: { T.Step } = {}
    local function add(list: { T.Step }) for _, step in list do table.insert(out, step) end end
    add({
        { who = "bruno", to = "pepe", look = "scared", say = "Pepe, qui no. Guarda dove siamo." },
        { who = "pepe", to = "bruno", look = "happy", say = "Appunto! Un ponte rotto a metà. È perfetto per provare la colla." },
    })
    if new then
        add(S.WHO)
    else
        add({ { who = "pepe", look = "happy", say = "Oh, sei tu! Arrivi giusto in tempo." } })
    end
    add(S.counts(s))
    add({
        { who = "pepe", look = "plain", say = "Questa volta la miccia è bella lunga. Dove ho messo i fiammiferi?" },
        { ask = {
            { "Servono fiammiferi, qui?", {
                { who = "bruno", look = "happy", say = "Ecco. È quello che dicevo io." },
                { who = "pepe", look = "angry", say = "Un bravo artificiere usa i suoi." },
            } },
            { "Vuoi una mano?", {
                { who = "pepe", look = "happy", say = "No, no. Accendere è la parte più bella." },
                { who = "bruno", look = "sad", say = "Dopo c'è scappare." },
            } },
        }, silent = { { who = "pepe", look = "plain", say = "In questa tasca no. Nell'altra nemmeno." } } },
        -- Nobody has lit it.
        { who = "bruno", to = "pepe", look = "scared", say = "Pepe. Fuma.", run = function() S.tell("fuse", s.actors.pepe.id) end },
        { who = "pepe", to = "bruno", look = "plain", say = "Certo che fuma. Qui fuma tutto." },
        { who = "bruno", to = "pepe", look = "scared", say = "La bomba, Pepe." },
        { who = "pepe", look = "scared", say = "...Ah." },
        { who = "pepe", look = "scared", wait = 44, run = function()
            local x, y, z = core.mob_pos(s.actors.pepe.id)
            if x == nil then return end
            S.tell("fuse", 0)
            S.tell("boom", x + s.dx * 0.3, y + 0.8, z + s.dz * 0.3)
            S.sound("botto", x, y + 0.8, z)
            S.act(s, "pepe", "bom_tossisce")
            S.act(s, "bruno", "bom_riparo")
            S.blackens(s)
        end },
        { who = "pepe", to = "bruno", look = "angry", say = "...Quasi.", run = function()
            S.up(s, "pepe")
            S.up(s, "bruno")
        end },
        { who = "bruno", to = "pepe", look = "sad", say = "Quasi. Di nuovo." },
        { who = "pepe", look = "angry", say = "Non l'avevo nemmeno accesa! Questa non vale." },
        { who = "bruno", look = "plain", say = "Vale, vale." },
        { who = "pepe", to = "away", look = "sad", wait = 30 },
        { who = "pepe", to = "away", look = "sad", say = "Bruno... secondo te chi l'ha acceso, tutto questo fuoco?" },
        { who = "bruno", to = "pepe", look = "sad", say = "Non tu, Pepe." },
        { who = "pepe", to = "away", look = "sad", say = "Mica ho detto che sono stato io." },
        { who = "pepe", to = "away", look = "sad", wait = 34 },
        { ask = {
            { "Sembra il nucleo di una macchina.", {
                { who = "pepe", look = "scared", say = "Una macchina? Allora qualcuno l'ha costruita." },
                { who = "bruno", look = "plain", say = "Qualcuno, sì." },
            } },
            { "Forse brucia da sempre.", {
                { who = "pepe", look = "plain", say = "Da sempre no. Io me lo ricordo, il mondo di prima." },
            } },
        }, silent = { { who = "bruno", to = "pepe", look = "plain", say = "Andiamo, Pepe. Qui si scotta." } } },
        S.hint(),
        { who = "pepe", to = "bruno", look = "happy", say = "Bruno, apri!" },
        { who = "bruno", to = "pepe", look = "plain", say = "Un attimo. Si deve scaldare.", run = function() S.act(s, "bruno", "bom_congegno") end },
        { who = "bruno", look = "happy", say = "Ah. È già caldo." },
    })
    return out
end

return {
    place = "inferno", rift = true, lamp = { 0.9, 1.9, 1 }, near = 5.5, holds = "miccia:bomba",
    stands = { pepe = { 0, -0.75 }, bruno = { 0, 0.75 } }, exit = { -3, 0 },
    notice = "Un botto, qui vicino. E due voci che litigano.",
    calls = { { "bruno", "scared", "Ti farai male, Pepe." }, { "pepe", "happy", "Questa volta no!" } },
    chases = { "inferno:", "mobs:" },
    steps = steps,
} :: S.Play
