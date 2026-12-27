--!strict
-- Pepe "Miccia" and Bruno, called by a bell on the study's high shelf. They come
-- out of a rift with one more bomb: this one, Pepe says, does not break, it
-- glues. It blows out the piece of wall where the barrel of Dado's arm
-- (arma.luau) was walled in, and off they go for more glue. Once: the wall
-- stays open. The two are the add-ons' (their models and recorded lines are
-- copied here), and nobody says here how Bruno came by what is on his wrist.
--
-- Kept (stato.luau): muro, the wall blown open.
local A = require("./arnesi")
local B = require("./nodi")
local D = require("./dado")
local F = require("./faces")
local L = require("./layout")
local O = require("./ospite")
local R = require("./stanze")
local S = require("./stato")
local T = require("./talk")
local V = {}

for _, who in { "pepe", "bruno" } do
    core.register_mob("laboratorio:" .. who, core.register_model("laboratorio:" .. who, who .. ".gltf"), 1000, 2.6, "worker", 0, 1, 1, "", 1, nil, false, nil, false, "mod:never")
    F.setup(who)
end
core.register_item("laboratorio:bomba", 1)
core.register_model("laboratorio:bomba_held", "bomb_held.gltf")
local SOOT = core.register_model("laboratorio:pepe_soot", "pepe_soot_1.gltf")
local ON_SOOT = 3                              -- core.mob_wear's slot: the face has 1 and 2

local FLOOR = L.G + 1
local RIFT = { -3.5, FLOOR + 1.3, 81.5 }       -- the middle of the way they come and go by
local STAND: { [string]: { number } } = { pepe = { 3, 78 }, bruno = { 1, 79 } }
local AT_WALL = { 5, 77 }                      -- where Pepe kneels, and where the bomb lies
local BOMB = { 5.5, FLOOR, 76.35 }

local function lines(who: string, of: { [string]: { number } }): { [string]: T.Line }
    local out: { [string]: T.Line } = {}
    for text, l in of do out[text] = { sound = `laboratorio:{who}_line{string.format("%02d", l[1])}`, ticks = l[2] } end
    return out
end
local VOICED = {
    pepe = lines("pepe", { ["Questa volta no!"] = { 1, 23 }, ["...Quasi."] = { 2, 13 } }),
    bruno = lines("bruno", { ["Ti farai male, Pepe."] = { 1, 25 }, ["Quasi. Di nuovo."] = { 2, 30 }, ["Un attimo. Si deve scaldare."] = { 12, 42 } }),
}

-- "" nobody, "opening" the rift, "here" come and waiting for somebody near,
-- "talking", "going" to the rift.
local state, since, caller = "", 0.0, 0
local actors: { [string]: T.Actor } = {}
local sunk: { { id: number, at: number } } = {}

-- One that is no more is drawn falling dead: out of sight first, then away.
local function clears()
    for _, a in actors do
        local x, y, z = core.mob_pos(a.id)
        if x then core.mob_place(a.id, x, y - 60, z) end
        table.insert(sunk, { id = a.id, at = A.clock + 1 })
    end
    actors = {}
end
local function rift(open: boolean)
    A.tell(0, "squarcio", if open then 1 else 0, RIFT[1], RIFT[2], RIFT[3])
    if open then A.sound("portale", RIFT[1], RIFT[2], RIFT[3]) end
end
local function walk(who: string, x: number, z: number)
    local a = actors[who]
    if a then core.mob_goto(a.id, x, FLOOR, z) end
end
local function leaves()
    state, since = "going", A.clock
    rift(true)
    walk("pepe", math.floor(RIFT[1]), math.floor(RIFT[3]))
    walk("bruno", math.floor(RIFT[1]), math.floor(RIFT[3]))
end

local function blows()
    S.set("muro", "1")
    V.shows()
    A.tell(0, "botto_muro", BOMB[1], BOMB[2] + 0.5, BOMB[3])
    A.tell(0, "scossa", 1)
    A.sound("botto", BOMB[1], BOMB[2] + 0.5, BOMB[3])
    A.sound("crollo", 5.5, FLOOR + 1, 75)
    local pepe = actors.pepe
    if pepe then core.mob_wear(pepe.id, ON_SOOT, SOOT) end
end

local function steps(): { T.Step }
    return {
        { who = "bruno", to = "pepe", look = "scared", say = "Ti farai male, Pepe." },
        { who = "pepe", to = "bruno", look = "happy", say = "Questa volta no!" },
        { who = "pepe", look = "happy", say = "Hai suonato tu? Nessuno suona mai il campanello!" },
        { who = "bruno", to = "pepe", look = "plain", say = "C'è scritto di non suonarlo. L'ho scritto io." },
        { ask = {
            { "C'è un muro da aprire.", {
                { who = "pepe", look = "happy", say = "Solo uno?" },
                { who = "bruno", to = "pepe", look = "angry", say = "Pepe." },
            } },
            { "Ho sbagliato campanello.", {
                { who = "pepe", look = "happy", say = "Tardi. Ho già acceso la miccia." },
                { who = "bruno", to = "pepe", look = "scared", say = "Dimmi che non l'hai accesa." },
                { who = "pepe", to = "bruno", look = "plain", say = "Quasi." },
            } },
        }, silent = { { who = "pepe", look = "happy", say = "Non parla. Dev'essere l'emozione." } } },
        { who = "pepe", look = "happy", say = "Prova numero sessantadue! Questa non rompe: incolla. Le metti vicino due pezzi e, bum, un pezzo solo." },
        { who = "bruno", to = "pepe", look = "plain", say = "Sessantatré. Quella con il formaggio conta." },
        { who = "pepe", look = "happy", say = "Quel muro laggiù ha una toppa. È perfetto!", run = function()
            walk("pepe", AT_WALL[1], AT_WALL[2])
        end },
        { who = "pepe", wait = 30 },
        { who = "pepe", look = "happy", wait = 24, run = function(s) core.mob_act(s.actors.pepe.id, "crouch_idle", "laboratorio:bomba") end },
        { who = "pepe", look = "happy", wait = 14, run = function(s)
            core.mob_act(s.actors.pepe.id, "crouch_idle")
            A.tell(0, "bomba", BOMB[1], BOMB[2], BOMB[3])
        end },
        { who = "bruno", look = "scared", say = "Tu stai dietro di me.", run = function(s)
            core.mob_act(s.actors.pepe.id, "")
            walk("pepe", -1, 80)
        end },
        { who = "pepe", look = "scared", wait = 26 },
        { who = "pepe", to = "bruno", look = "scared", wait = 40, run = blows },
        { who = "bruno", to = "pepe", look = "plain", say = "Non è incollato." },
        { who = "pepe", to = "bruno", look = "scared", say = "È... meno incollato di prima." },
        { who = "bruno", to = "pepe", look = "sad", say = "Quasi. Di nuovo." },
        { who = "pepe", look = "happy", say = "Però guarda, dentro c'era un tubo! Tienilo tu. Se incolla qualcosa, metà del merito è mio." },
        { who = "bruno", look = "plain", say = "Non è un tubo. Non farglielo toccare." },
        { who = "pepe", to = "away", look = "sad", say = "Prima o poi ne incollo uno grande." },
        { who = "bruno", to = "pepe", look = "sad", say = "Lo so, Pepe." },
        { who = "pepe", to = "bruno", look = "happy", say = "Serve più colla! Bruno, apri!" },
        { who = "bruno", to = "pepe", look = "plain", say = "Un attimo. Si deve scaldare." },
    }
end

-- The wall as it should be now; and from the beginning, or blown already (arma.luau).
function V.shows()
    R.want("calcinacci", if S.is("muro") then B.calcinacci else -1)
    R.want("muro", if S.is("muro") then 0 else -1)
end
function V.sets(done: boolean)
    S.set("muro", if done then "1" else "")
    if state == "talking" then T.stop(caller) end
    clears()
    rift(false)
    state = ""
    V.shows()
end
table.insert(R.used, function(p: number, _: number, x: number, y: number, z: number): boolean
    local b = L.ARMA.campanello
    if x ~= b[1] or y ~= b[2] or z ~= b[3] then return false end
    A.sound("campanello", x + 1, y + 0.5, z + 0.5)
    if state ~= "" then return true end
    if S.is("muro") or O.part ~= 0 or not S.is("dado") then
        A.tell(p, "avviso", "Lontano, un botto. Poi qualcuno dice: quasi.")
        return true
    end
    for _, who in { "pepe", "bruno" } do
        local id = core.spawn_mob("laboratorio:" .. who, RIFT[1], FLOOR - 60, RIFT[3])
        if id == 0 then
            clears()
            return true
        end
        core.mob_undying(id, true)
        actors[who] = { id = id, name = if who == "pepe" then "Pepe" else "Bruno", colour = if who == "pepe" then "255,150,70" else "120,190,255",
            -- No such sound: what was not recorded is only read, as in the add-on.
            voice = `laboratorio:{who}_talk`, beat = 20, up = if who == "pepe" then 1.1 else 1.6, face = F.new(id, who), lines = VOICED[who] }
    end
    core.mob_act(actors.pepe.id, "", "laboratorio:bomba")
    state, since, caller = "opening", A.clock, p
    rift(true)
    return true
end)

-- Whoever is near enough to be spoken to: who rang, before others.
local function listener(): number
    local x, y, z = core.mob_pos(actors.bruno.id)
    if x == nil then return 0 end
    local best, near = 0, 6.0
    for p in A.players do
        local px, py, pz = core.player_pos(p)
        if px == nil or T.of(p) then continue end
        local d = math.sqrt((px - x) ^ 2 + (py - y) ^ 2 + (pz - z) ^ 2)
        if d < 6 and p == caller then return p end
        if d < near then best, near = p, d end
    end
    return best
end

local steps_at = 0.0
function V.step(_: number)
    for i = #sunk, 1, -1 do
        if A.clock >= sunk[i].at then
            core.mob_remove(sunk[i].id)
            table.remove(sunk, i)
        end
    end
    if state == "" then return end
    local faces: { F.Face } = {}
    local going = false
    local tread = A.clock >= steps_at
    if tread then steps_at = A.clock + 0.42 end
    for who, a in actors do
        table.insert(faces, a.face)
        local x, y, z = core.mob_pos(a.id)
        if x == nil then
            V.sets(S.is("muro"))
            return
        elseif core.mob_going(a.id) then
            going = true
            if tread then A.sound("passo_" .. who, x, y, z) end
        end
    end
    F.tick(faces)
    local age = A.clock - since
    if state == "opening" and age > 0.7 then
        state, since = "here", A.clock
        for who, a in actors do
            core.mob_place(a.id, RIFT[1] + (if who == "pepe" then 0.4 else -0.5), FLOOR, RIFT[3])
            walk(who, STAND[who][1], STAND[who][2])
        end
        A.tell(0, "sbuffo", RIFT[1], RIFT[2], RIFT[3])
        A.sound("botto", RIFT[1], RIFT[2], RIFT[3])
        A.tell(0, "avviso", "Un botto, giù nello studio. E due voci che litigano.")
        D.says("Hanno risposto. Copriti le orecchie. Io non ne ho.", true)
    elseif state == "here" then
        if age > 2.5 and age < 3 then rift(false) end
        if age > 90 then return leaves() end      -- nobody came down to them
        if going then return end
        local p = listener()
        if p == 0 then return end
        state, caller = "talking", p
        T.start(p, actors, steps(), function()
            leaves()
            if S.is("muro") then D.says("Avevo calcolato che quel muro resistesse a tutto. Non li avevo calcolati.", true) end
        end)
    elseif state == "going" and (age > 6 or age > 0.8 and not going) then
        A.tell(0, "scintille", RIFT[1], RIFT[2], RIFT[3])
        clears()
        rift(false)
        state = ""
    end
end
return V
