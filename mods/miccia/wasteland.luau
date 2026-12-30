--!strict
-- The wasteland: the petrol station by the road, where Pepe looks for black
-- glue. Hard to miss. The bomb goes down a hole and only thumps; then up
-- comes all the oil there is.
local S = require("./scena")
local T = require("./talk")
local X, Y, Z = 44.5, 19, 128.5                 -- in the sun, between the station's roof and the road, which is on the +x side
local HOLE = { 42, 18, 132 }

local function hole(open: boolean)
    local oil = core.node_id("wasteland:olio")
    if oil == nil then return end
    core.set_block(HOLE[1], HOLE[2], HOLE[3], if open then 0 else oil)
    core.set_block(HOLE[1], HOLE[2] - 1, HOLE[3], oil)
end

local function steps(s: S.Show, new: boolean): { T.Step }
    local hx, hy, hz = HOLE[1] + 0.5, HOLE[2] + 0.2, HOLE[3] + 0.5
    return S.join({
        { who = "bruno", to = "pepe", look = "scared", say = "Pepe, quello è un distributore." },
        { who = "pepe", to = "bruno", look = "happy", say = "Appunto! Distribuisce. C'è scritto fuori." },
    }, if new then S.WHO else {
        { who = "pepe", look = "happy", say = "Oh, sei tu! Guarda dove metti i piedi, ho fatto un buco." },
    }, S.counts(s), {
        { who = "pepe", look = "happy", say = "Il segreto è la colla nera. Qui sotto ce n'è un lago!" },
        { who = "bruno", to = "pepe", look = "plain", say = "Si chiama petrolio, Pepe." },
        { ask = {
            { "Perché proprio nera?", {
                { who = "pepe", look = "plain", say = "Perché quella bianca l'ho finita." },
                { who = "bruno", look = "sad", say = "Sui miei calzini." },
            } },
            { "Qui sotto non c'è più niente.", {
                { who = "pepe", look = "happy", say = "Meglio! Vuol dire che c'è posto per la bomba." },
                { who = "bruno", look = "sad", say = "Il suo ragionamento non fa una piega. È quello che mi preoccupa." },
            } },
        }, silent = { { who = "pepe", look = "plain", say = "Zitti tutti. Voglio sentire quanto è profondo." } } },
        { who = "pepe", look = "happy", say = "La mollo giù, e il mondo si incolla da sotto!", run = function() S.lit(s) end },
        { wait = 34, run = function() S.throws(s, hx, hy, hz, 20, 1.1) end },
        { wait = 22, run = function() S.sound("tonfo", hx, hy, hz) end },
        { who = "pepe", to = "bruno", look = "sad", say = "...Tutto qui?" },
        { who = "bruno", to = "pepe", look = "scared", say = "Pepe. Trema.", run = function() S.sound("geyser", hx, hy + 1, hz) end },
        { who = "pepe", to = "bruno", look = "happy", say = "Certo che trema. È emozionata." },
        { who = "bruno", look = "scared", wait = 96, run = function()
            S.tell("geyser", hx, hy, hz, 4.2)
            S.act(s, "bruno", "bom_riparo")
            S.after(10, function()
                S.act(s, "pepe", "bom_tossisce")
                S.blackens(s)
            end)
            S.after(84, function()
                hole(false)
                S.act(s, "pepe", "")
                S.act(s, "bruno", "")
            end)
        end },
    }, S.QUASI, {
        { who = "pepe", to = "away", look = "sad", wait = 26 },
        { who = "pepe", to = "away", look = "sad", say = "Prima qui c'era l'erba. Me la ricordo." },
        { who = "bruno", to = "pepe", look = "sad", say = "Anch'io, Pepe." },
        { who = "pepe", to = "away", look = "sad", say = "Una cosa piccola può seccare tutto questo?" },
        { ask = {
            { "Una cosa sola non basta.", {
                { who = "pepe", look = "plain", say = "No, vero? È quello che dico sempre anch'io." },
                { who = "bruno", to = "pepe", look = "sad", say = "Non l'hai mai detto, Pepe." },
            } },
            { "Chi è stato, secondo te?", {
                { who = "pepe", look = "scared", say = "Chi è stato? Nessuno! Perché, si vede qualcosa?" },
                { who = "bruno", to = "pepe", look = "plain", say = "Si vede il petrolio, Pepe." },
            } },
            { "L'erba ricresce.", {
                { who = "pepe", look = "happy", say = "Dici? Allora la prossima la faccio verde." },
            } },
        }, silent = { { who = "bruno", to = "pepe", look = "sad", say = "No. Una cosa piccola no." } } },
        S.hint(),
    }, S.APRI, {
        { who = "bruno", to = "pepe", look = "scared", say = "Non toccarmi, Pepe. Goccioli." },
    })
end

return {
    place = "wasteland", rift = false, near = 6, holds = "miccia:bomba",
    spot = { x = X, y = Y, z = Z, dx = 1, dz = 0, see = 60, from = { X + 11, Y, Z } },
    stands = { pepe = { 0, -0.8 }, bruno = { 0, 0.8 } }, exit = { 0, 3 },
    calls = { { "pepe", "happy", "Il segreto è la colla nera. Qui sotto ce n'è un lago!" }, { "bruno", "plain", "Si chiama petrolio, Pepe." } },
    chases = {},
    laid = function(_) hole(true) end, ends = function(_) hole(false) end,
    steps = steps,
} :: S.Play
