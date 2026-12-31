--!strict
-- Pepe "Miccia" and Bruno, and how the wall over the barrel of Dado's arm
-- (arma.luau) comes open. Nobody calls them: a button on the study's high
-- shelf, not to be pressed, puts the fourth axis out of true, and that opens
-- Bruno's own portal, here, with the two of them in it and as surprised as
-- anybody. Pepe has a new bomb: this one, he says, does not break, it glues.
-- Bruno says not here; it is lit already, and Pepe throws it at the wall.
-- Then off they go for more glue. Once: the wall stays open. The two are the
-- add-ons' (their models and recorded lines are copied here), and nobody says
-- here how Bruno came by what is on his wrist.
--
-- Kept (stato.luau): muro, the wall blown open. The bomb's number is mods/miccia's, which counts
-- every meeting with them; without it, this one's own.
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
local STAND: { [string]: { number } } = { pepe = { 2, 80 }, bruno = { 0, 79 } }
local BOMB = { 5.5, FLOOR + 0.9, 76.2 }        -- where it hits the wall
local SHAKES = 2.3                             -- seconds of the disturbance; the rift tears open near its end

local function lines(who: string, of: { [string]: { number } }): { [string]: T.Line }
    local out: { [string]: T.Line } = {}
    for text, l in of do out[text] = { sound = `laboratorio:{who}_line{string.format("%02d", l[1])}`, ticks = l[2] } end
    return out
end
local VOICED = {
    pepe = lines("pepe", { ["Questa volta no!"] = { 1, 23 }, ["...Quasi."] = { 2, 13 } }),
    bruno = lines("bruno", { ["Ti farai male, Pepe."] = { 1, 25 }, ["Quasi. Di nuovo."] = { 2, 30 }, ["Un attimo. Si deve scaldare."] = { 12, 42 } }),
}

local pepe_n, bruno_n = "62", "63"
core.event.on("core:world_ready", function()
    pcall(function()
        core.event.on("miccia:number", function(ev)
            if ev.place ~= "laboratorio" then return end
            pepe_n, bruno_n = ev.pepe, ev.bruno
            if ev.pepe_sound ~= "" then VOICED.pepe[`Prova numero <{pepe_n}>!`] = { sound = ev.pepe_sound, ticks = ev.pepe_ticks } end
            if ev.bruno_sound ~= "" then VOICED.bruno[`<{bruno_n}>.`] = { sound = ev.bruno_sound, ticks = ev.bruno_ticks } end
        end)
    end)
end)

-- "" nobody, "shaking" the disturbance, "opening" the rift, "here" come and waiting for somebody near,
-- "talking", "going" to the rift.
local state, since, caller = "", 0.0, 0
local actors: { [string]: T.Actor } = {}
local runs: { [string]: string } = {}          -- who is on his way, and what he has in his hand
local aims = false                             -- Pepe looks at what he throws at, and not at who listens
local sunk: { { id: number, at: number } } = {}

-- One that is no more is drawn falling dead: out of sight first, then away.
local function clears()
    for _, a in actors do
        local x, y, z = core.mob_pos(a.id)
        if x then core.mob_place(a.id, x, y - 60, z) end
        table.insert(sunk, { id = a.id, at = A.clock + 1 })
    end
    actors, runs, aims = {}, {}, false
end
-- `torn`: open by itself, and not steady.
local function rift(open: boolean, torn: boolean?)
    A.tell(0, "squarcio", if open then 1 else 0, RIFT[1], RIFT[2], RIFT[3], if torn then 1 else 0)
    if open then A.sound("portale", RIFT[1], RIFT[2], RIFT[3]) end
end
local function walk(who: string, x: number, z: number)
    local a = actors[who]
    if a == nil then return end
    runs[who] = if who == "pepe" and state ~= "going" then "laboratorio:bomba" else ""
    core.mob_act(a.id, "run", runs[who])
    core.mob_goto(a.id, x, FLOOR, z)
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
    A.tell(0, "botto_muro", BOMB[1], BOMB[2], BOMB[3])
    A.tell(0, "scossa", 1)
    A.sound("botto", BOMB[1], BOMB[2], BOMB[3])
    A.sound("crollo", 5.5, FLOOR + 1, 75)
    local pepe = actors.pepe
    if pepe then core.mob_wear(pepe.id, ON_SOOT, SOOT) end
end

-- He winds up looking at the wall, and the bomb leaves his hand at the top of the swing; it goes off where
-- it lands, against the wall.
local FLIGHT, SWING = 0.8, 0.4
local function winds(s: T.Scene)
    aims = true
    core.mob_act(s.actors.pepe.id, "bom_lancia", "laboratorio:bomba")
end
local function throws(s: T.Scene)
    local id = s.actors.pepe.id
    core.mob_act(id, "bom_lancia")
    local x, y, z = core.mob_pos(id)
    if x == nil then return end
    local dx, dz = BOMB[1] - x, BOMB[3] - z
    local far = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    A.tell(0, "lancio", x + dx / far * 0.35, y + 1.2, z + dz / far * 0.35, BOMB[1], BOMB[2], BOMB[3], FLIGHT)
end
local function steps(): { T.Step }
    return {
        { who = "pepe", to = "bruno", look = "scared", say = "Bruno! Dove ci hai portati?" },
        { who = "bruno", to = "pepe", look = "scared", say = "Io niente. Si è aperto da solo." },
        { who = "pepe", look = "plain", say = "Ehi, c'è qualcuno! L'hai aperto tu?" },
        { ask = {
            { "Ho premuto un pulsante.", {
                { who = "bruno", look = "plain", say = "C'era scritto di non premerlo?" },
                { who = "pepe", to = "bruno", look = "happy", say = "Allora l'avrei premuto anch'io." },
            } },
            { "Non ne ho idea.", {
                { who = "pepe", look = "happy", say = "Nemmeno noi. Siamo in tre." },
            } },
        }, silent = { { who = "pepe", look = "plain", say = "Non parla. Dev'essere lo spavento." } } },
        { who = "pepe", to = "bruno", look = "happy", say = "Già che siamo qui, gliela faccio vedere!" },
        { who = "pepe", look = "happy", say = `Prova numero <{pepe_n}>!` },
        { who = "bruno", to = "pepe", look = "plain", say = `<{bruno_n}>.` },
        { who = "bruno", to = "pepe", look = "plain", say = "Quella con il formaggio conta." },
        { who = "pepe", look = "happy", say = "Questa non rompe: incolla. Le metti vicino due pezzi e, bum, un pezzo solo." },
        { who = "pepe", look = "happy", say = "Quel muro laggiù ha una toppa. È perfetto!", run = function(s) A.tell(0, "miccia", s.actors.pepe.id) end },
        { who = "bruno", to = "pepe", look = "angry", say = "No, Pepe. Qui no. Non è casa nostra. Mettila via." },
        { who = "pepe", to = "bruno", look = "scared", say = "Eh. L'ho già accesa." },
        { who = "bruno", to = "pepe", look = "scared", say = "Ti farai male, Pepe." },
        { who = "pepe", look = "happy", say = "Questa volta no!" },
        { who = "pepe", look = "happy", wait = math.floor(SWING * 20), run = winds },
        { who = "pepe", look = "happy", wait = math.floor(FLIGHT * 20), run = throws },
        { who = "pepe", to = "bruno", look = "scared", wait = 40, run = function(s)
            aims = false
            core.mob_act(s.actors.pepe.id, "")
            blows()
        end },
        { who = "bruno", to = "pepe", look = "plain", say = "Non è incollato." },
        { who = "pepe", to = "bruno", look = "scared", say = "È... meno incollato di prima." },
        { who = "bruno", to = "pepe", look = "sad", say = "Quasi. Di nuovo." },
        { who = "pepe", look = "happy", say = "Però guarda, dentro c'era un tubo! Tienilo tu. Se incolla qualcosa, metà del merito è mio." },
        { who = "bruno", look = "plain", say = "Non è un tubo. Non farglielo toccare." },
        { who = "pepe", to = "away", look = "sad", say = "Prima o poi ne incollo uno grande." },
        { who = "bruno", to = "pepe", look = "sad", say = "Lo so, Pepe." },
        { who = "pepe", to = "bruno", look = "happy", say = "Serve più colla! Bruno, apri!" },
        { who = "bruno", to = "pepe", look = "plain", say = "Un attimo. Si deve scaldare.",
            run = function(s) core.mob_act(s.actors.bruno.id, "bom_congegno") end },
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
    A.tell(0, "miccia", 0)
    state = ""
    V.shows()
end
local function comes(): boolean
    for _, who in { "pepe", "bruno" } do
        local id = core.spawn_mob("laboratorio:" .. who, RIFT[1], FLOOR - 60, RIFT[3])
        if id == 0 then
            clears()
            return false
        end
        core.mob_undying(id, true)
        actors[who] = { id = id, name = if who == "pepe" then "Pepe" else "Bruno", colour = if who == "pepe" then "255,150,70" else "120,190,255",
            -- No such sound: what was not recorded is only read, as in the add-on.
            voice = `laboratorio:{who}_talk`, beat = 20, up = if who == "pepe" then 1.1 else 1.6, face = F.new(id, who), lines = VOICED[who] }
    end
    core.mob_act(actors.pepe.id, "", "laboratorio:bomba")
    return true
end
local shaken = 0.0                             -- until then the button does nothing more
local was: boolean? = nil                      -- seen over again: how the wall was, and will be after
local function shakes(x: number, y: number, z: number)
    shaken = A.clock + SHAKES + 1
    A.tell(0, "disturbo", SHAKES, x, y, z)
    A.tell(0, "scossa", 0.35)
    A.sound("disturbo", x, y, z)
end
-- For an admin (mods/miccia's /evento): all of it again before the wall, whatever has been done here, and the wall as it was after.
function V.again(p: number)
    if O.part ~= 0 then
        A.tell(p, "avviso", "Qui adesso si combatte. Prima finisci lo scontro.")
        return
    end
    if was == nil then was = S.is("muro") end
    V.sets(false)
    core.player_place(p, 1, FLOOR, 76, 0, 0, 1)
    shakes(L.ARMA.pulsante[1] + 1.1, L.ARMA.pulsante[2] + 0.5, L.ARMA.pulsante[3] + 0.5)
    state, since, caller = "shaking", A.clock, p
end
core.event.on("core:world_ready", function()
    pcall(function() core.event.on("miccia:shows", function(ev) if ev.what == "laboratorio" then V.again(ev.player) end end) end)
end)
table.insert(R.used, function(p: number, _: number, x: number, y: number, z: number): boolean
    local b = L.ARMA.pulsante
    if x ~= b[1] or y ~= b[2] or z ~= b[3] then return false end
    A.sound("scatto", x + 1, y + 0.5, z + 0.5)
    if state ~= "" or A.clock < shaken then return true end
    shakes(x + 1.1, y + 0.5, z + 0.5)
    if S.is("muro") or O.part ~= 0 or not S.is("dado") then
        A.tell(p, "avviso", "Il laboratorio trema. Questa volta non esce nessuno.")
    else
        state, since, caller = "shaking", A.clock, p
    end
    return true
end)

-- Whoever is near enough to be spoken to: who pressed, before others.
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
local shut = false                             -- the rift they fell out of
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
        elseif runs[who] then                  -- there
            core.mob_act(a.id, "", runs[who])
            runs[who] = nil
        end
    end
    F.tick(faces)
    if aims then core.mob_face(actors.pepe.id, BOMB[1], BOMB[3]) end      -- talk.luau turns him to who listens
    local age = A.clock - since
    if state == "shaking" then
        if age < SHAKES - 0.7 then return end
        state, since = "opening", A.clock
        if not comes() then
            state = ""
            return
        end
        shut = false
        rift(true, true)
    elseif state == "opening" and age > 0.7 then
        state, since = "here", A.clock
        for who, a in actors do
            core.mob_place(a.id, RIFT[1] + (if who == "pepe" then 0.4 else -0.5), FLOOR, RIFT[3])
            walk(who, STAND[who][1], STAND[who][2])
        end
        A.tell(0, "sbuffo", RIFT[1], RIFT[2], RIFT[3])
        A.sound("botto", RIFT[1], RIFT[2], RIFT[3])
        A.tell(0, "avviso", "Uno squarcio, giù nello studio. E due voci spaventate.")
        D.says("Non doveva uscire nessuno. Uno dei due ha una bomba. Prevedo un muro in meno.", true)
    elseif state == "here" then
        if age < 2.5 then return end
        if not shut then
            shut = true
            rift(false)
        end
        if age > 90 then return leaves() end      -- nobody came down to them
        if going then return end
        local p = listener()
        if p == 0 then return end
        state, caller = "talking", p
        local there = { tostring(p) }
        for q in A.players do if q ~= p then table.insert(there, tostring(q)) end end
        pcall(core.event.emit, "miccia:asks", { place = "laboratorio", players = table.concat(there, ",") })
        T.start(p, actors, steps(), function(s)
            leaves()
            if S.is("muro") then
                for _, q in T.with(s) do
                    if core.player_pos(q) then pcall(core.event.emit, "miccia:met", { player = q, place = "laboratorio" }) end
                end
            end
            if S.is("muro") then D.says("Avevo calcolato che quel muro resistesse a tutto. Non li avevo calcolati.", true) end
        end)
    elseif state == "going" and (age > 6 or age > 0.8 and not going) then
        A.tell(0, "scintille", RIFT[1], RIFT[2], RIFT[3])
        clears()
        rift(false)
        state = ""
        if was ~= nil then
            local whole = not was
            was = nil
            if whole then V.sets(false) end
        end
    end
end
return V
