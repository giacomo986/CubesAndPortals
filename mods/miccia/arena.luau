--!strict
-- The arena: shut in a broom closet off the room everybody comes in by, and
-- knocking. The closet is this file's (the rock there is whole, so it is dug
-- as they come). His bomb is put together the wrong way round: it pulls, and
-- the demons that come go into it, down to a marble.
local S = require("./scena")
local T = require("./talk")
local X, Y, Z = 70.6, 20, 43.5                   -- in the closet, x 70..72, z 42..44; its door is in the room's east wall, x 69
local DOOR = { 69, 20, 43 }
local COMES = { "ghoul", "imp", "imp", "pinky" }
local INTO = { 59.0, 21.6, 45.6 }

local function door(name: string, model: string): number
    local id = core.register_node("miccia:" .. name, 120, 116, 110, true, 0, "upright", 0, 999, "metal")
    core.node_model(id, core.register_model("miccia:" .. name, model))
    core.node_box(id, 0.0, 0.0, 0.0, 1.0, 1.0, 0.1875)
    return id
end
local shut = door("ripostiglio", "ripostiglio.gltf")
local shut_top = door("ripostiglio_alto", "ripostiglio_alto.gltf")

local function dug(): boolean
    local rock, floor, light = core.node_id("yafps_core:wall"), core.node_id("yafps_core:floor"), core.node_id("yafps_core:light")
    if rock == nil or floor == nil or light == nil then return false end
    if not core.loaded(DOOR[1], DOOR[2], DOOR[3]) or not core.loaded(74, 20, 43) then return false end
    for x = 70, 72 do
        for z = 42, 44 do
            core.set_block(x, 19, z, floor)
            for y = 20, 22 do core.set_block(x, y, z, 0) end
            core.set_block(x, 23, z, (if x == 71 and z == 43 then light else rock) :: number)
        end
    end
    for y = 20, 21 do
        core.set_block(DOOR[1], y, DOOR[3], if y == 20 then shut else shut_top)
        core.set_facing(DOOR[1], y, DOOR[3], 1)
    end
    return true
end
local function opens(s: S.Show, p: number)
    if core.get_block(DOOR[1], DOOR[2], DOOR[3]) ~= shut then return end
    for _, id in core.mob_ids(64, 20, 64, 64, true) do if core.mob_kind(id) == "yafps_game:guardian" then return end end      -- not now
    for y = 20, 21 do core.set_block(DOOR[1], y, DOOR[3], 0) end
    S.sound("anta", DOOR[1] + 0.5, 21, DOOR[3] + 0.5)
    S.go(p)
end

local demons: { number } = {}
local pull, knock = 0, 0
local function every(s: S.Show)
    if s.state == "here" then
        knock -= 1
        if knock <= 0 then
            knock = 95 + math.random(60)
            S.sound("bussa", DOOR[1] + 0.5, 21, DOOR[3] + 0.5)
        end
        for _, p in core.players() do
            local x, y, z = core.player_pos(p)
            if x and math.abs(x - 69) < 1.5 and math.abs(z - 43.5) < 1.0 and math.abs(y - 20) < 2 then opens(s, p) end
        end
        return
    end
    if pull == 0 then
        return
    end
    pull -= 1
    for _, id in demons do
        local x, y, z = core.mob_pos(id)
        if x == nil then continue end
        local dx, dy, dz = INTO[1] - x, INTO[2] - 0.8 - y, INTO[3] - z
        local far = math.sqrt(dx * dx + dy * dy + dz * dz)
        -- Put along: nearer each tick, and quicker as it is nearer.
        if far < 1.1 or pull == 0 then
            S.sink(id)
        else
            local step = math.min(0.22 + 2.6 / far, far)
            core.mob_place(id, x + dx / far * step, y + dy / far * step, z + dz / far * step)
        end
    end
end

local function steps(s: S.Show, new: boolean): { T.Step }
    return S.join({
        { who = "pepe", look = "scared", say = "Fermo! ...Ah. Non hai le corna." },
        { who = "pepe", to = "bruno", look = "angry", say = "Visto? Non eravamo chiusi dentro. Ci eravamo nascosti." },
        { who = "bruno", to = "pepe", look = "plain", say = "Eravamo chiusi dentro." },
    }, if new then { S.WHO[2], S.WHO[3] } else {
        { who = "pepe", look = "happy", say = "E poi sapevo che passavi. Passi sempre!" },
    }, S.counts(s), {
        { who = "pepe", look = "happy", say = "Questa è al contrario: invece di spingere, tira." },
        { who = "bruno", to = "pepe", look = "plain", say = "L'hai montata al contrario, Pepe." },
        { who = "pepe", to = "bruno", look = "angry", say = "È quello che ho detto!" },
        { ask = {
            { "E cosa tira?", {
                { who = "pepe", look = "happy", say = "Tutto! I pezzi del mondo si tirano fra loro, e il mondo è aggiustato." },
                { who = "bruno", look = "sad", say = "E noi in mezzo." },
            } },
            { "Qui è pieno di mostri.", {
                { who = "pepe", look = "angry", say = "Li ho visti. Uno mi ha morso un calzino!" },
                { who = "bruno", to = "pepe", look = "sad", say = "Era un mio calzino." },
            } },
        }, silent = { { who = "bruno", look = "scared", say = "Meglio fare in fretta. Il bussare si sentiva." } } },
        { who = "bruno", to = "pepe", look = "scared", say = "Pepe. Abbiamo visite.", run = function()
            demons = {}
            for i, name in COMES do
                local id = core.spawn_mob("yafps_game:visita_" .. name, 61.0 + i, 20, 54.5 + i % 2 * 2)      -- in from the hub, by its door
                if id == 0 then continue end
                table.insert(demons, id)
                core.mob_goto(id, 58 + i, 20, 46 + i % 2)
            end
            -- Out of the closet, one on each side of where it goes off as seen from the closet's door; and one after
            -- the other: together they got stuck in it.
            S.goes(s, "pepe", 63.4, 20, 46.6, "miccia:bomba")
            S.after(20, function() S.goes(s, "bruno", 62.4, 20, 42.4) end)
            s.lamp = { 62.5, 23.2, 44.5, 3 }
        end },
        { who = "pepe", look = "happy", say = "Benissimo! State a vedere.", run = function() S.lit(s) end },
        { wait = 30, run = function() S.throws(s, INTO[1], INTO[2], INTO[3], 14, 1.0) end },
        { who = "bruno", look = "scared", wait = 78, run = function()
            pull = 56
            S.tell("suck", INTO[1], INTO[2], INTO[3], 2.8)
            S.sound("risucchio", INTO[1], INTO[2], INTO[3])
            S.act(s, "bruno", "bom_riparo")
            S.after(58, function()
                demons = {}
                S.tell("marble", INTO[1], 20.12, INTO[3], 40)
                S.up(s, "bruno")
            end)
        end },
        { who = "bruno", look = "scared", say = "È diventata una biglia. Con i mostri dentro." },
    }, S.QUASI, {
        { who = "pepe", to = "away", look = "sad", say = "Bruno, e se ci finiva dentro qualcuno che non c'entrava?" },
        { who = "bruno", to = "pepe", look = "plain", say = "Non è successo." },
        { who = "pepe", to = "away", look = "sad", say = "Ma se succede?" },
        { who = "bruno", to = "pepe", look = "happy", say = "Per questo vengo anch'io." },
        { ask = {
            { "Che ne fate della biglia?", {
                { who = "bruno", look = "plain", say = "La metto con le altre." },
                { who = "pepe", to = "bruno", look = "scared", say = "Quali altre?" },
            } },
            { "Vi guardate le spalle.", {
                { who = "pepe", look = "happy", say = "Io guardo le sue. Lui si distrae sempre." },
                { who = "bruno", to = "pepe", look = "plain", say = "Sì, Pepe." },
            } },
        }, silent = { { who = "pepe", look = "scared", say = "Dentro si muove qualcosa. Meglio non scuoterla." } } },
        S.hint(),
    }, S.APRI)
end

return {
    place = "arena", rift = false, lamp = { 0.4, 2.2, 1 }, near = 3, waits = true, holds = "miccia:bomba",
    spot = { x = X, y = Y, z = Z, dx = -1, dz = 0, see = 40, from = { 65.5, 20, 43.5 } },
    -- Off from the room, between the two of them: back into the closet they jumped about at its door.
    stands = { pepe = { 0.1, 0.5 }, bruno = { -0.7, -0.5 } }, exit = { 9.4, 1.1 },
    calls = { { "pepe", "scared", "Ehi! C'è qualcuno di simpatico, là fuori?" }, { "bruno", "scared", "Smetti di bussare, Pepe. Ci sentono." } },
    chases = { "yafps_game:ghoul", "yafps_game:imp", "yafps_game:pinky", "yafps_game:gazer", "yafps_game:harrower" },
    ready = function(_) return dug() end,
    every = every, opens = opens,
    ends = function(_)
        for _, id in demons do core.mob_remove(id) end
        demons, pull = {}, 0
    end,
    steps = steps,
} :: S.Play
