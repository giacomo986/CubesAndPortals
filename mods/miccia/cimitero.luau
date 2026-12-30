--!strict
-- The graveyard: under a seventh heap of turned earth, far off and with no
-- lantern on it (cimitero/scavi.luau lays it and says who dug). A bomb that
-- makes no noise, out of good manners; the dead hear it all the same.
local S = require("./scena")
local T = require("./talk")
local DEEP, UP = 1.9, 34                          -- metres under, and ticks to come up

-- Not of the companies the graveyard counts: nobody moves these but this file.
local dead: { { id: number, x: number, z: number } } = {}
local rising, sinking = 0, 0
local function every(s: S.Show)
    if rising > 0 or sinking > 0 then
        local k = if rising > 0 then 1 - rising / UP else sinking / UP
        for _, d in dead do
            core.mob_place(d.id, d.x, s.y - DEEP * (1 - k), d.z)
            core.mob_face(d.id, s.x, s.z)
        end
        if rising > 0 then rising -= 1 end
        if sinking > 0 then
            sinking -= 1
            if sinking == 0 then
                for _, d in dead do core.mob_remove(d.id) end
                dead = {}
            end
        end
    elseif #dead > 0 and s.state == "talking" then
        for _, d in dead do core.mob_place(d.id, d.x, s.y, d.z) end
    end
end
local function rises(s: S.Show)
    dead = {}
    for i = 0, 5 do
        local a = 0.5 + i * 1.05
        local x, z = math.floor(s.x + math.cos(a) * 5.2) + 0.5, math.floor(s.z + math.sin(a) * 5.2) + 0.5
        if core.node_solid(core.get_block(math.floor(x), s.y, math.floor(z))) or not core.node_solid(core.get_block(math.floor(x), s.y - 1, math.floor(z))) then continue end
        local id = core.spawn_mob("cimitero:scheletro", x, s.y - DEEP, z)
        if id == 0 then continue end
        core.mob_undying(id, true)
        table.insert(dead, { id = id, x = x, z = z })
        S.sound("terra", x, s.y, z)
        S.tell("puff", x, s.y + 0.1, z)
    end
    rising = UP
end

local function steps(s: S.Show, new: boolean): { T.Step }
    return S.join({
        { who = "pepe", look = "angry", say = "Ehi! Piano con quella pala!" },
        { who = "bruno", look = "plain", say = "Buonasera. Scusa la terra." },
        { who = "pepe", look = "happy", say = "Sotto si lavora benissimo. Fresco, silenzio, nessuno che bussa." },
    }, if new then { S.WHO[2], S.WHO[3] } else {
        { who = "pepe", look = "happy", say = "E poi guarda chi scava! Chi altro poteva essere?" },
    }, S.counts(s), {
        { who = "pepe", look = "plain", say = "Qui dormono, allora l'ho fatta silenziosa. Una bomba che fa rumore è maleducata." },
        { who = "bruno", to = "pepe", look = "happy", say = "Questa è una buona idea, Pepe." },
        { ask = {
            { "Come si fa una bomba silenziosa?", {
                { who = "pepe", look = "happy", say = "Si avvolge in un calzino di lana!" },
                { who = "bruno", look = "sad", say = "Mio." },
            } },
            { "Chi c'è sepolto qui?", {
                { who = "bruno", look = "sad", say = "Gente di prima." },
                { who = "pepe", to = "bruno", look = "scared", say = "Prima di cosa?" },
                { who = "bruno", to = "pepe", look = "sad", say = "Solo prima, Pepe." },
            } },
        }, silent = { { who = "pepe", look = "plain", say = "Parla piano anche tu." } } },
        { who = "pepe", look = "happy", say = "Shh. Accendo.", run = function() S.lit(s) end },
        { who = "pepe", look = "happy", wait = 70, run = function()
            local x, y, z = core.mob_pos(s.actors.pepe.id)
            if x == nil then return end
            S.after(24, function()
                S.tell("fuse", 0)
                S.act(s, "pepe", "")
                S.tell("hush", x, y, z)
            end)
        end },
        { who = "pepe", look = "happy", say = "Non ho sentito niente. Perfetta!" },
        { who = "bruno", look = "scared", wait = 40, run = function() rises(s) end },
        { who = "bruno", to = "pepe", look = "scared", say = "Loro sì, Pepe." },
        { who = "pepe", look = "scared", wait = 30 },
        { who = "bruno", look = "plain", say = "Scusate. Dormite pure." },
        { wait = 44, run = function() sinking = UP end },
    }, S.QUASI, {
        { who = "pepe", to = "away", look = "sad", say = "Bruno, secondo te ce l'avevano con me?" },
        { who = "bruno", to = "pepe", look = "plain", say = "No. Volevano sapere che ore sono." },
        { who = "pepe", to = "bruno", look = "scared", say = "E che ore sono?" },
        { ask = {
            { "Mezzanotte. Sempre.", {
                { who = "bruno", look = "sad", say = "Da quando si è rotto, sì." },
                { who = "pepe", to = "away", look = "sad", say = "...Lo aggiusto, promesso. Anche l'orologio." },
            } },
            { "È tardi.", {
                { who = "pepe", to = "away", look = "sad", say = "Tardi per cosa?" },
                { who = "bruno", to = "pepe", look = "happy", say = "Per la nanna. Il resto si fa in tempo." },
            } },
        }, silent = { { who = "bruno", to = "pepe", look = "plain", say = "Tardi. Andiamo." } } },
        S.hint(),
    }, S.APRI)
end

return {
    place = "cimitero", rift = false, lamp = { 0.9, 2.0, 2 }, hidden = true, near = 5, holds = "miccia:bomba",
    stands = { pepe = { 0, -0.8 }, bruno = { 0, 0.8 } }, exit = { 2.6, 0 },
    calls = { { "pepe", "plain", "Bruno, mi è entrata la terra in un orecchio." }, { "bruno", "plain", "Zitto, Pepe. Qui dormono." } },
    chases = {},
    every = every,
    -- Their heap: the graveyard digs it open (cimitero/scavi.luau); if nobody does it is gone with them.
    laid = function(s)
        local heap = core.node_id("cimitero:tumulo_spoglio")
        if heap then core.set_block(math.floor(s.x), s.y, math.floor(s.z), heap) end
    end,
    ends = function(s)
        if core.get_block(math.floor(s.x), s.y, math.floor(s.z)) == core.node_id("cimitero:tumulo_spoglio") then core.set_block(math.floor(s.x), s.y, math.floor(s.z), 0) end
        for _, d in dead do core.mob_remove(d.id) end
        dead, rising, sinking = {}, 0, 0
    end,
    steps = steps,
} :: S.Play
