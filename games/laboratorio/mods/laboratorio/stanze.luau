--!strict
-- The first three places and what there is to do in them: the airtight door and
-- its seven locks, the workshop with a small trial at each world's bench and a
-- piece of Dado behind each, the study with the tape. What is done stays done
-- (stato.luau); what the world shows of it is asked again every two seconds
-- (`shows`), so that a door is open for whoever comes in next month too.
local A = require("./arnesi")
local B = require("./nodi")
local L = require("./layout")
local S = require("./stato")
local D = require("./dado")
local T = require("./talk")
local R = {}

local WORLD: { [string]: string } = { pista = "la Pista", inferno = "l'Inferno", arena = "l'Arena", arpg = "il Santuario", chambers = "le Camere", backrooms = "le Backrooms", parkour = "il Parkour" }
local PIECE: { [string]: string } = { pista = "pezzo_batteria", inferno = "pezzo_gamba", arena = "pezzo_braccio", arpg = "pezzo_gamba", chambers = "pezzo_busto", backrooms = "pezzo_antenna", parkour = "pezzo_braccio" }
for _, name in { "portone_a", "portone_b" } do core.register_model("laboratorio:" .. name, name .. ".gltf") end
for _, name in { "pezzo_batteria", "pezzo_gamba", "pezzo_braccio", "pezzo_busto", "pezzo_antenna" } do core.register_model("laboratorio:" .. name, name .. ".gltf") end
local SPOT = "laboratorio:pezzo"
core.ecs.component(SPOT, { "t" })

-- ------------------------------------------------- the world as it should be
local wants: { [string]: number } = {}      -- by the name of its cells: this block, or -1 as it was built
function R.want(name: string, b: number)
    wants[name] = b
    if b < 0 then L.back(name) else L.set(name, b) end
end
local function shows()
    for _, k in L.LOCKS do
        local b = if S.is("chiave:" .. k.key) then B["accesa_" .. k.key] else B["serratura_" .. k.key]
        if core.get_block(k.x, k.y, k.z) ~= b then core.set_block(k.x, k.y, k.z, b) end
    end
    for name, b in wants do
        for _, c in L.cells[name] or {} do
            local w = if b < 0 then L.at(c[1], c[2], c[3]) else b
            if core.get_block(c[1], c[2], c[3]) ~= w then core.set_block(c[1], c[2], c[3], w) end
        end
    end
end
local lit: { [string]: number } = {}         -- the pieces lying about, by their bench
local open = { arena = false, backrooms = false, pista = false } :: { [string]: boolean }   -- shown only when that trial is done
local function pieces()
    D.pieces = S.count("pezzo")
    for w, b in L.BENCHES do
        local there = not S.is("pezzo:" .. w) and (open[w] == nil or open[w])
        if there and lit[w] == nil then
            local id = core.ecs.spawn(SPOT, b.px, b.py, b.pz)
            if id then
                core.ecs.visible(id, true)
                core.ecs.model(id, core.model_id("laboratorio:" .. PIECE[w]))
                lit[w] = id
            end
        elseif not there and lit[w] then
            core.ecs.kill(lit[w])
            lit[w] = nil
        end
    end
end
-- The entrance: 0 shut, 1 opening (portone.luau draws it), 2 open.
local gate, turned, again_at = 0, 0.0, 0.0
local function gate_told(p: number) A.tell(p, "portone", gate, A.clock - turned) end
local function gate_opens()
    gate, turned = 1, A.clock
    R.want("porta1", -1)
    gate_told(0)
    A.sound("portone", 0.5, 24, 14)
end
local function gate_step()
    if again_at > 0 and A.clock >= again_at then
        again_at = 0
        gate_opens()
    end
    if gate ~= 1 or A.clock - turned < L.GATE.gives then return end
    gate = 2
    R.want("porta1", 0)
    A.sound("portone_botto", 0.5, 24, 14)
    A.tell(0, "scossa", 0.9)
end
-- Shut and opened again, to be looked at (init.luau's command).
function R.gate()
    gate = 0
    R.want("porta1", -1)
    gate_told(0)
    again_at = A.clock + 2
end
-- Everything after the state: once at the start, and after a command has changed it.
function R.sets()
    open.arena, open.backrooms, open.pista = false, false, false
    gate = if S.count("chiave") == 7 then 2 else 0
    R.want("porta1", if gate == 2 then 0 else -1)
    gate_told(0)
    R.want("porta2", if S.is("dado") then 0 else -1)
    R.want("porta3", if S.is("nastro") then 0 else -1)
    R.want("lava0", if S.is("valvola0") then 0 else -1)
    R.want("muro", if S.is("muro") then 0 else -1)
    R.want("calcinacci", if S.is("muro") then B.calcinacci else -1)
    core.set_block(L.VALVE0[1], L.VALVE0[2], L.VALVE0[3], if S.is("valvola0") then B.valve_shut else B.valve_open)
    for _, t in L.TARGETS do core.set_block(t[1], t[2], t[3], B.bersaglio) end
    pieces()
    shows()
    if S.is("dado") then
        if not D.up() then D.stands(L.DADO.x, L.G + 1, L.DADO.z - 1.6) end
    else D.on_bench() end
end

-- ----------------------------------------------------------------- the locks
local function lock(p: number, key: string)
    if S.is("chiave:" .. key) then return end
    local k = L.LOCKS[1]
    for _, o in L.LOCKS do if o.key == key then k = o end end
    if core.bag_count(p, "keys:" .. key) == 0 then
        A.sound("sbagliato", k.x, k.y, k.z)
        return A.tell(p, "avviso", "Qui va la chiave di un mondo che non hai ancora finito.")
    end
    S.set("chiave:" .. key, "1")
    core.set_block(k.x, k.y, k.z, B["accesa_" .. key])
    A.sound("serratura", k.x, k.y, k.z)
    A.tell(0, "scintille", k.x + 0.5, k.y + 0.5, k.z - 0.2)
    if S.count("chiave") == 7 then
        gate_opens()
        A.tell(0, "avviso", "Sette giri di chiave. Il portone si muove. Male.")
    end
end

-- ---------------------------------------------------------------- the trials
local GIVES: { [string]: string } = {
    chambers = "La pistola dei portali. La rete ferma te, non i colpi: un portale di là, uno di qua.", arena = "Pistola e fucile. Tre bersagli, tutti insieme.",
    parkour = "La corda. Nel pozzo qui accanto aggancia la trave che brilla, in alto.", backrooms = "La torcia. Nello stanzino buio puntala sui quattro tasti: quello giusto si accende.",
    arpg = "Il gelo. Ferma anche una ghigliottina, per un momento.", pista = "Il banco prova: ferma la luce sul verde.",
    inferno = "La vasca è piena. La valvola è sul fondo, e la chiave del fuoco ce l'hai.",
}
local DONE = "Questa prova è già risolta: il suo pezzo è sul robot."
local hit: { [number]: boolean } = {}
local hit_at = 0.0
table.insert(A.shots, function(_: number, ox: number, oy: number, oz: number, dx: number, dy: number, dz: number, far: number): boolean
    local x, y, z = math.floor(ox + dx * (far + 0.05)), math.floor(oy + dy * (far + 0.05)), math.floor(oz + dz * (far + 0.05))
    if core.get_block(x, y, z) ~= B.bersaglio then return false end
    for i, t in L.TARGETS do
        if t[1] == x and t[2] == y and t[3] == z then
            hit[i], hit_at = true, A.clock
            core.set_block(x, y, z, B.bersaglio_ok)
            A.sound("bersaglio", x, y, z)
        end
    end
    if hit[1] and hit[2] and hit[3] and not open.arena then
        open.arena = true
        pieces()
        A.sound("pezzo", L.BENCHES.arena.px, 22, L.BENCHES.arena.pz)
    end
    return true
end)
local snap, held = 0.0, 0.0
table.insert(A.frosts, function(_: number, x: number, _: number, z: number)
    if (x + 14.5) ^ 2 + (z - 69) ^ 2 < 7 ^ 2 then
        held = A.clock + 5
        R.want("scatto", 0)
        A.tell(0, "scintille", -14.5, 22, 69)
    end
end)
local right, seen, wrong = math.random(4), 0.0, 0.0
table.insert(A.torches, function(p: number, x: number, _: number, z: number)
    if x < 17 or z < 65 or z > 73 then return end
    local b = L.BUTTONS[right]
    core.set_block(b[1], b[2], b[3], B.tasto_giusto)
    seen = A.clock + 6
    A.tell(p, "avviso", "Il tasto acceso è quello giusto. Premilo con il destro.")
end)
local light, way, tick = 0, 1, 0.0
local MID = (L.DIAL.x1 - L.DIAL.x0) // 2
local function dial(i: number, b: number) core.set_block(L.DIAL.x0 + i, L.DIAL.y, L.DIAL.z, b) end
local function plain(i: number): number return if i == MID then B.quadrante_verde else B.quadrante end

local function button(p: number, x: number, y: number, z: number): boolean
    if x == L.DIAL.button[1] and y == L.DIAL.button[2] and z == L.DIAL.button[3] then
        if open.pista or S.is("pezzo:pista") then return true end
        if light == MID then
            open.pista = true
            for i = 0, L.DIAL.x1 - L.DIAL.x0 do dial(i, B.quadrante_acceso) end
            A.sound("pezzo", x, y, z)
            pieces()
        else
            A.sound("sbagliato", x, y, z)
            A.tell(p, "avviso", "Sul verde. Non prima, non dopo.")
        end
        return true
    end
    for i, b in L.BUTTONS do
        if b[1] == x and b[2] == y and b[3] == z then
            if S.is("pezzo:backrooms") or open.backrooms then
                A.sound(if i == right then "pezzo" else "sbagliato", x, y, z)
                A.tell(p, "avviso", if S.is("pezzo:backrooms") then DONE else "Il pezzo del robot è uscito, qui a destra.")
                return true
            end
            if i == right then
                A.tell(p, "avviso", "Il pezzo del robot è uscito, qui a destra.")
                open.backrooms = true
                A.sound("pezzo", x, y, z)
                pieces()
            else
                core.set_block(x, y, z, B.tasto_falso)
                wrong = A.clock + 1
                right = math.random(4)
                A.sound("sbagliato", x, y, z)
                A.hurts(p, 1)
                A.tell(p, "avviso", "Non era quello. Punta la torcia sui tasti: quello giusto si accende.")
            end
            return true
        end
    end
    return false
end

-- Somebody at a trial with that bench's tool still in the bag, or on the bench.
local asked = 0.0
local PLACE: { { any } } = {
    { "parkour", "lab:rope_gun", 16, 23, 48, 55, "Qui serve la corda: prendila in mano (tasti da 1 a 9, borsa con E).", "Qui serve la corda. È sul banco accanto al pozzo." },
    { "backrooms", "lab:torch", 17, 23, 66, 72, "Qui serve la torcia: prendila in mano (tasti da 1 a 9, borsa con E).", "Qui serve la torcia. È sul banco fuori dallo stanzino." },
}
local function reminds()
    for _, w in PLACE do
        if S.is("pezzo:" .. w[1]) or open[w[1]] then continue end
        for p in A.players do
            local x, _, z = core.player_pos(p)
            if x and x > w[3] and x < w[4] and z > w[5] and z < w[6] and core.held_item(p) ~= w[2] then
                A.tell(p, "avviso", if core.bag_count(p, w[2]) > 0 then w[7] else w[8])
            end
        end
    end
end

-- A torch in the hand is lit: the button it is pointed at shows itself, if it is
-- the one.
local function shines()
    for p in A.players do
        local x, y, z = core.player_pos(p)
        if x == nil or x < 17 or x > 24 or z < 65 or z > 73 or core.held_item(p) ~= "lab:torch" then continue end
        local dx, dy, dz = core.player_look(p)
        if dx == nil then continue end
        local a, b, c = core.raycast(x, y + A.EYE, z, dx, dy, dz, 8)
        local o = L.BUTTONS[right]
        if a == o[1] and b == o[2] and c == o[3] then
            if core.get_block(o[1], o[2], o[3]) ~= B.tasto_giusto then
                core.set_block(o[1], o[2], o[3], B.tasto_giusto)
                A.sound("bersaglio", o[1], o[2], o[3])
                A.tell(p, "avviso", "Il tasto acceso è quello giusto. Premilo con il destro.")
            end
            seen = A.clock + 4
        end
    end
end

local function trials(dt: number)
    shines()
    if A.clock > asked then
        asked = A.clock + 5
        reminds()
    end
    if next(hit) and not open.arena and A.clock - hit_at > 6 then
        hit = {}
        for _, t in L.TARGETS do core.set_block(t[1], t[2], t[3], B.bersaglio) end
    end
    if seen > 0 and A.clock > seen or wrong > 0 and A.clock > wrong then
        seen, wrong = 0, 0
        for _, b in L.BUTTONS do core.set_block(b[1], b[2], b[3], B.tasto) end
    end
    -- The hatch: open a moment, shut the rest; it throws out whoever it catches.
    snap -= dt
    if snap <= 0 and A.clock > held then
        local shut = wants.scatto == -1
        snap = if shut then 0.3 else 1.5
        R.want("scatto", if shut then 0 else -1)
        if not shut then
            A.sound("scatto", -14.5, 22, 69)
            for p in A.players do
                local x, y, z = core.player_pos(p)
                if x and x > -15.6 and x < -13.7 and z > 67.7 and z < 70.3 and y < L.G + 3 then
                    A.hurts(p, 2, 1, 0, 6)
                    core.player_place(p, -13, L.G + 1, 69, 1, 0, 0)
                end
            end
        end
    end
    tick -= dt
    if tick <= 0 and not S.is("pezzo:pista") and not open.pista then
        tick = 0.13
        dial(light, plain(light))
        light += way
        if light <= 0 or light >= L.DIAL.x1 - L.DIAL.x0 then way = -way end
        dial(light, if light == MID then B.quadrante_acceso else B.quadrante_giallo)
    end
    for w, id in lit do
        local b = L.BENCHES[w]
        core.ecs.set(id, "yaw", A.clock * 1.2)
        for p in A.players do
            local x, y, z = core.player_pos(p)
            if x and (x - b.px) ^ 2 + (z - b.pz) ^ 2 < 1.7 ^ 2 and math.abs(y + 0.8 - b.py) < 2 then
                S.set("pezzo:" .. w, "1")
                A.sound("pezzo", x, y, z)
                pieces()
                A.tell(0, "pezzo", D.pieces)
                A.tell(0, "avviso", if D.pieces < 7 then "Un pezzo del robot sul banco." else "I sette pezzi ci sono tutti. Al banco in mezzo, tieni premuto il destro.")
                break
            end
        end
    end
end

-- ------------------------------------------------------------------ the study
local tape = { name = "Nastro", colour = "214,196,150", voice = "laboratorio:nastro", beat = 24, up = 1 }
local function voice(): T.Actor
    local a = D.actor()
    return { id = a.id, name = tape.name, colour = tape.colour, voice = tape.voice, beat = tape.beat, up = tape.up, face = a.face }
end
local function wakes(p: number)
    T.start(p, { dado = D.actor() }, {
        { who = "dado", say = "Sette pezzi. Contati. Grazie." },
        { who = "dado", say = "Ti aspettavo per le otto. Non ho segnato di quale anno." },
        { ask = {
            { "Mi conosci?", {
                { who = "dado", say = "Ti ho passato le chiavi inglesi per undici anni." },
                { who = "dado", say = "Eri più alto. No. Eri uguale. Quello più alto era un altro." } } },
            { "Che cosa sei?", {
                { who = "dado", say = "Assistente. Si vede dalla targa. La targa è sull'altro lato." } } },
        } },
        { who = "dado", say = "Se mi rompo di nuovo, sai come si fa: testa, corpo, tre secondi." },
        { who = "dado", say = "La macchina è oltre lo studio. Prima ascolta il nastro. Me l'hai chiesto tu." },
    }, function() end)
end
D.mended = function(first: boolean)
    if not first then return end
    S.set("dado", "1")
    R.want("porta2", 0)
    A.sound("porta", 0, 22, 74)
    local p = A.nearest(L.DADO.x, L.G + 1, L.DADO.z)
    if p ~= 0 then wakes(p) end
end
R.tape_whole = function(_: number) end :: (p: number) -> ()     -- the last act's (finale.luau)
local function plays(p: number)
    if T.of(p) then return end
    if not D.up() then return A.tell(p, "avviso", "Il nastro gira a vuoto.") end
    if S.get("atto") ~= "" and S.get("atto") ~= "0" then return R.tape_whole(p) end
    A.sound("nastro", L.TAPE[1], L.TAPE[2], L.TAPE[3])
    A.tell(0, "gira", 1)
    T.start(p, { nastro = voice(), dado = D.actor() }, {
        { who = "nastro", say = "Giorno quattromila e qualcosa. Sette chiavi su dieci, e la macchina si accende lo stesso." },
        { who = "nastro", say = "Ho guardato dentro. Una cosa di là ha guardato me." },
        { who = "nastro", say = "Si muove in una direzione che qui non c'è. Se ne vedono soltanto le fette." },
        { who = "nastro", say = "Le ho dato un nome. Una cosa con un nome si può fermare. L'ho chiamata..." },
        { run = function() A.sound("nastro_taglio", L.TAPE[1], L.TAPE[2], L.TAPE[3]) A.tell(0, "gira", 0) end },
        { wait = 26 },
        { who = "dado", say = "Il nastro finisce lì." },
        { ask = {
            { "È la mia voce.", {
                { who = "dado", say = "Un po' più stanca. Per il resto sì." } } },
            { "Manca una parola.", {
                { who = "dado", say = "Quella parola me l'hai fatta cancellare tu." },
                { who = "dado", say = "Anche dal muro. Ma lassù non ci arrivavo." } } },
        } },
        { who = "dado", say = "La porta della macchina è aperta. La leva è già giù. Io non l'ho toccata." },
    }, function(s, whole)
        A.tell(0, "gira", 0)
        if not whole then return end
        S.set("nastro", "1")
        R.want("porta3", 0)
        A.sound("porta", 0, 22, 90)
    end)
end

-- ----------------------------------------------------------------- the clicks
R.used = {} :: { (p: number, id: number, x: number, y: number, z: number) -> boolean }   -- the other files': true if it was theirs
core.event.on("core:used", function(ev)
    local p, id = ev.player :: number, ev.id :: number
    if A.players[p] == nil then return end
    ev.cancel = true
    for _, fn in R.used do if fn(p, id, ev.x, ev.y, ev.z) then return end end
    for _, k in L.LOCKS do if id == B["serratura_" .. k.key] then return lock(p, k.key) end end
    if button(p, ev.x, ev.y, ev.z) then return end
    for w in L.BENCHES do
        if id == B["banco_" .. w] then
            if A.give(p, w) then A.sound("preso", ev.x, ev.y, ev.z) end
            return A.tell(p, "avviso", if S.is("pezzo:" .. w) then DONE else GIVES[w])
        end
    end
    if id == B.valve_open and ev.x == L.VALVE0[1] and ev.z == L.VALVE0[3] then
        S.set("valvola0", "1")
        core.set_block(ev.x, ev.y, ev.z, B.valve_shut)
        A.sound("leva", ev.x, ev.y, ev.z)
        R.want("lava0", 0)
    elseif id == B.nastro then plays(p)
    elseif id == B.leva_giu and S.get("atto") == "" then
        A.tell(p, "avviso", "È già abbassata. Sul metallo c'è l'impronta di una mano grande come la tua.")
    elseif id == B.lavagna then
        A.tell(p, "avviso", "Un cubo tagliato a fette. Le fette non tornano: ne avanza sempre una.")
    end
end)
core.event.on("core:pre_break", function(ev) ev.cancel = true end)
core.event.on("core:pre_place", function(ev) ev.cancel = true end)

-- Where each comes back to after dying: it moves with the fight.
local homes: { [number]: string } = {}
local function rehomes(p: number)
    local x, y, z = A.home(p)
    local at = `{x} {y} {z}`
    if homes[p] == at then return end
    homes[p] = at
    core.player_spawn(p, x, y, z)
end
table.insert(A.goes, function(p) homes[p] = nil end)
table.insert(A.comes, function(p)
    rehomes(p)
    if S.is("dado") then A.give_all(p) end
    A.tell(p, "pezzo", D.pieces)
    gate_told(p)
end)

local again, first, wrote = 0.0, true, {} :: { [number]: boolean }
function R.step(dt: number)
    if next(A.players) == nil then return end
    for p in A.players do rehomes(p) end
    if first then
        first = false
        R.sets()
    end
    gate_step()
    again -= dt
    if again <= 0 then
        again = 2
        shows()
        for p in A.players do
            local x, _, z = core.player_pos(p)
            if x and z > 75 and z < 89 and S.is("nastro") and not wrote[p] and D.up() then
                wrote[p] = true
                D.says("Lassù c'è una scritta bruciata. Chi l'ha fatta arrivava più in alto di noi.", true)
            end
        end
    end
    trials(dt)
end
return R
