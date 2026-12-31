--!strict
-- The Backrooms: in the endless suburb, in one of the few houses with the
-- light on, which is on because of Bruno: whoever is lost should have somewhere
-- to go. The well hidden one: the suburb is over the poolrooms, and a house in
-- fifteen has a light. The bomb is a cheesecake, and does nothing it should,
-- but it is good.
local S = require("./scena")
local T = require("./talk")

-- A table, and the cake on it: the wick in the middle, unlit and lit.
local TABLE = core.register_node("miccia:tavolo", 150, 106, 62, true, 0, "", 0, 0, "wood")
core.node_box(TABLE, 0, 0.67, 0, 1, 0.75, 1)
for _, at in { { 0.05, 0.05 }, { 0.83, 0.05 }, { 0.05, 0.83 }, { 0.83, 0.83 } } do
    core.node_box(TABLE, at[1], 0, at[2], at[1] + 0.12, 0.67, at[2] + 0.12)
end
local MODEL = core.register_model("miccia:torta", "torta.gltf")
local function cake(name: string, light: number): number
    local id = core.register_node("miccia:" .. name, 236, 200, 110, false, light)
    core.node_model(id, MODEL)
    core.node_box(id, 0.3, 0, 0.3, 0.7, 0.05, 0.7)   -- what a hand can point at: nearly nothing
    return id
end
local CAKE, LIT = cake("torta", 0), cake("torta_accesa", 9)

local function cell(s: S.Show, up: number): (number, number, number)
    return math.floor(s.x), math.floor(s.y + 0.01) + up, math.floor(s.z)
end
local function puts(s: S.Show, id: number)
    local x, y, z = cell(s, 1)
    core.set_block(x, y, z, id)
end

local function steps(s: S.Show, new: boolean): { T.Step }
    local out: { T.Step } = {}
    local function add(list: { T.Step }) for _, step in list do table.insert(out, step) end end
    add({ { who = "bruno", to = "pepe", look = "scared", say = "Pepe. C'è qualcuno alla porta." } })
    if new then
        add(S.WHO)
    else
        add({ { who = "pepe", look = "happy", say = "Sei tu! Allora la luce si vede davvero." } })
    end
    add({
        { who = "bruno", to = "pepe", look = "happy", say = "Te l'avevo detto. Una luce accesa si vede da lontano." },
        { ask = {
            { "L'avete accesa voi?", {
                { who = "bruno", look = "plain", say = "Io. Se uno si perde, gli serve un posto dove andare." },
            } },
            { "C'è odore di formaggio.", {
                { who = "pepe", look = "happy", say = "Che naso! È la prova nuova." },
                { who = "bruno", to = "pepe", look = "plain", say = "È una torta, Pepe." },
            } },
        }, silent = { { who = "pepe", look = "happy", say = "Vieni avanti. Non esplode. Cioè, non subito." } } },
    })
    add(S.counts(s))
    add({
        { who = "pepe", look = "angry", say = "Ma no! L'ultima era solo formaggio. Non conta." },
        { who = "bruno", look = "plain", say = "Quella con il formaggio conta." },
        { who = "pepe", look = "happy", say = "Questa invece fila. Se fila, attacca. Se attacca, incolla. È scienza!" },
        { who = "pepe", to = "away", look = "plain", say = "Hai visto le case qui fuori? Tutte uguali, e dentro non c'è nessuno." },
        { who = "bruno", to = "pepe", look = "plain", say = "Qualcuno tornerà." },
        { who = "pepe", to = "away", look = "sad", say = "E se non trovano più la strada per colpa... per colpa di qualcuno?" },
        { who = "pepe", to = "away", look = "sad", wait = 30 },
        { who = "bruno", to = "pepe", look = "sad", say = "Per questo c'è la luce." },
        { who = "pepe", to = "away", look = "sad", wait = 30 },
        { who = "pepe", look = "happy", say = "Allora! Chi soffia? Cioè, chi accende?" },
        { ask = {
            { "Prima esprimi un desiderio.", {
                { who = "pepe", look = "sad", say = "Già fatto. È sempre lo stesso." },
                { who = "bruno", look = "sad", say = "Non dirlo, sennò non si avvera." },
            } },
            { "Io esco un attimo.", {
                { who = "bruno", look = "happy", say = "Buona idea. Vengo anch'io." },
                { who = "pepe", look = "angry", say = "Fermi lì! È solo una torta!" },
            } },
        }, silent = { { who = "pepe", look = "happy", say = "Chi tace accende. Faccio io!" } } },
        { who = "pepe", look = "happy", wait = 34, run = function()
            local x, y, z = cell(s, 1)
            S.looks(s, "pepe", x + 0.5, z + 0.5, 60)
            S.act(s, "pepe", "bom_accende")
            S.after(12, function()             -- the match is there
                puts(s, LIT)
                S.tell("wick", x + 0.5, y, z + 0.5)
            end)
        end },
        { who = "bruno", to = "pepe", look = "scared", say = "Ti farai male, Pepe.", run = function() S.up(s, "pepe") end },
        { who = "pepe", to = "bruno", look = "happy", say = "Questa volta no!" },
        { who = "pepe", look = "scared", wait = 52, run = function()
            local x, y, z = cell(s, 1)
            puts(s, 0)
            S.tell("splat", x + 0.5, y, z + 0.5)
            S.sound("splat", x + 0.5, y, z + 0.5)
            S.act(s, "pepe", "bom_riparo")
            S.act(s, "bruno", "bom_riparo")
        end },
        { who = "pepe", to = "bruno", look = "angry", say = "...Quasi.", run = function()
            S.up(s, "pepe")
            S.up(s, "bruno")
        end },
        { who = "bruno", look = "plain", wait = 34 },
        { who = "bruno", to = "pepe", look = "happy", say = "...È buona." },
        { who = "pepe", to = "bruno", look = "scared", say = "Cosa?" },
        { who = "bruno", to = "pepe", look = "happy", say = "La torta. È venuta buona.", run = function(scene)
            for _, p in T.with(scene) do
                core.heal(p, 20)
                core.notice(p, "Un pezzo di torta ti è volato in mano. È buona davvero.")
            end
        end },
        { who = "pepe", look = "happy", say = "Allora qualcosa ha funzionato!", run = function() S.act(s, "pepe", "bom_esulta") end },
        { run = function() S.up(s, "pepe") end },
        S.hint(),
        { who = "pepe", to = "bruno", look = "happy", say = "Bruno, apri!" },
        { who = "bruno", to = "pepe", look = "plain", say = "Un attimo. Si deve scaldare.", run = function() S.act(s, "bruno", "bom_congegno") end },
        { who = "bruno", look = "happy", say = "La luce la lascio accesa." },
    })
    return out
end

return {
    place = "backrooms", rift = false, near = 4.4, lamp = { 1.3, 2.5, 2 },
    -- The table is the middle of it, against the back of the room; the door is in front.
    stands = { pepe = { 0, -1.2 }, bruno = { 0, 1.2 } }, exit = { -1, 0 },
    calls = { { "bruno", "scared", "Ti farai male, Pepe." }, { "pepe", "happy", "Questa volta no!" } },
    chases = { "backrooms:" },
    ready = function(s)
        local x, y, z = cell(s, 0)
        local here, over = core.get_block(x, y, z), core.get_block(x, y + 1, z)
        return (here == 0 or here == TABLE) and (over == 0 or over == CAKE or over == LIT)
    end,
    laid = function(s)
        local x, y, z = cell(s, 0)
        core.set_block(x, y, z, TABLE)
        puts(s, CAKE)
    end,
    steps = steps,
} :: S.Play
