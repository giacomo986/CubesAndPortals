--!strict
-- The last act. Months later: the laboratory is dark, and Dado has kept one
-- lamp lit. Three keys more, from the cemetery, the wasteland and the
-- lighthouse, go into the three arms that were empty, and the power comes back
-- a room at a time. The tape has its missing word again; the light reaches the
-- writing high on the study's wall, which is the same word. Then the lever: up,
-- and down, by whoever chooses to. The breach opens, and something answers.
--
-- That word is said here for the first time in the game, and nowhere before:
-- docs/SPOSI_REGOLE.it.md.
local A = require("./arnesi")
local B = require("./nodi")
local L = require("./layout")
local S = require("./stato")
local D = require("./dado")
local R = require("./stanze")
local T = require("./talk")
local M = {}

-- The keys of the other three worlds, carried here: each is that world's own item, known here by the same name.
local ITEM: { [string]: string } = { cimitero = "cimitero:chiave", wasteland = "wasteland:chiave_mondo", faro = "secca:chiave_faro" }
local HELD: { [string]: string } = { cimitero = "chiave_cimitero_held", wasteland = "chiave_wasteland_held", faro = "chiave_faro_held" }
for w, item in ITEM do
    core.register_item(item, 1)
    core.register_model(item .. "_held", HELD[w] .. ".gltf")
end
local ARM: { [string]: number } = { cimitero = 8, wasteland = 9, faro = 10 }

local function act(): number return tonumber(S.get("atto")) or 0 end
local function returned(): boolean return S.is("fuori") end
-- The rooms the power has reached: the machine's, then the workshop and the corridor, then the study.
local function lights()
    local n = if returned() then S.count_new() else 4
    for _, c in L.lamps do
        local z = c[3]
        if z > 138 then continue end
        local need = if z >= 90 then 1 elseif z >= 74 then 3 else 2
        local on = n >= need
        if z >= 90 and not returned() then continue end   -- the fight's
        local b = if on then c[4] else B.lamp_off
        if core.get_block(c[1], c[2], c[3]) ~= b then core.set_block(c[1], c[2], c[3], b) end
    end
    if returned() then A.tell(0, "corrente", n, act()) end
end
local function arms()
    for i = 1, L.ARMS do
        local lit = false
        for _, w in S.NEW do if ARM[w] == i then lit = S.is("chiave:" .. w) end end
        if i <= 7 then lit = S.count_new() == 3 end
        L.set("luce" .. i, if lit then B.braccio_acceso else B.braccio_luce)
        L.set("presa" .. i, if lit then B.presa_accesa else B.presa)
    end
end
function M.keys(p: number)
    for _, item in ITEM do if core.bag_count(p, item) == 0 then core.give_item(p, item, 1) end end
end
-- 0 back with nothing done; 1 the power on; 2 the word heard.
function M.sets(n: number)
    for _, w in S.NEW do S.set("chiave:" .. w, if n >= 1 then "1" else "") end
    S.set("atto", tostring(n))
    lights()
    arms()
end
local lever, met = 0, false
function M.stops()
    lever, met = 0, false
    A.tell(0, "risponde", 0)
    core.set_block(L.LEVER.x, L.LEVER.y, L.LEVER.z, B.leva_giu)
    lights()
    if returned() then arms() end
end

local LINES: { [string]: string } = {
    cimitero = "Questa sa di terra bagnata. Ottavo braccio. Luce in sala.",
    wasteland = "Questa è piena di sabbia. Nono braccio. Luce in officina.",
    faro = "Questa gira al contrario, come i fari. Decimo braccio. Luce nello studio.",
}
local function socket(p: number, x: number, y: number, z: number): boolean
    if not returned() then
        A.tell(p, "avviso", "Una presa per una chiave. Sette si somigliano, tre sono rimaste vuote.")
        return true
    end
    for _, w in S.NEW do
        for _, c in L.cells["presa" .. ARM[w]] do
            if c[1] ~= x or c[2] ~= y or c[3] ~= z then continue end
            if S.is("chiave:" .. w) then return true end
            if core.bag_count(p, ITEM[w]) == 0 then
                A.sound("sbagliato", x, y, z)
                A.tell(p, "avviso", if w == "cimitero" then "Vuota. Sul bordo c'è incisa una campana." elseif w == "wasteland" then "Vuota. Sul bordo c'è inciso un bullone." else "Vuota. Sul bordo c'è inciso un faro.")
                return true
            end
            S.set("chiave:" .. w, "1")
            A.sound("braccio", x, y, z)
            A.sound("macchina", 0, 26, 114)
            A.tell(0, "scossa", 0.4)
            D.says(LINES[w], true)
            if S.count_new() == 3 then
                S.set("atto", "1")
                A.tell(0, "avviso", "Dieci chiavi. La corrente torna in tutto il laboratorio.")
            end
            lights()
            arms()
            return true
        end
    end
    A.tell(p, "avviso", "Questa chiave ha già fatto il suo.")
    return true
end

-- The tape, to its end.
R.tape_whole = function(p: number)
    A.sound("nastro", L.TAPE[1], L.TAPE[2], L.TAPE[3])
    A.tell(0, "gira", 2)
    local a = D.actor()
    T.start(p, { nastro = { id = a.id, name = "Nastro", colour = "214,196,150", voice = "laboratorio:nastro", beat = 24, up = 1, face = a.face }, dado = a }, {
        { who = "nastro", say = "Si muove in una direzione che qui non c'è. Se ne vedono soltanto le fette." },
        { who = "nastro", say = "Le ho dato un nome." },
        { who = "nastro", say = "L'ho chiamata Tetrakar. Tetra, quattro." },
        { who = "nastro", say = "Perché una cosa con un nome si può fermare." },
        { run = function()
            S.set("atto", "2")
            lights()
            A.tell(0, "scossa", 0.6)
        end },
        { wait = 40 },
        { who = "dado", say = "Eccola. La parola." },
        { who = "dado", say = "Me l'hai fatta cancellare perché, a dirla, si gira." },
        { ask = {
            { "Dove l'ho già vista?", {
                { who = "dado", say = "Alza gli occhi. Adesso la luce ci arriva." },
                { who = "dado", say = "L'ha scritta chi arrivava lassù. Tu, ma più alto." } } },
            { "E adesso?", {
                { who = "dado", say = "Adesso la macchina ha dieci chiavi. Sette tengono un secondo. Dieci tengono una porta." },
                { who = "dado", say = "Alza gli occhi, prima. È sul muro." } } },
        } },
        { who = "dado", say = "La leva è dove l'hai lasciata. Stavolta sai cosa c'è di là." },
    }, function() end)
end

-- The lever, up and then down. Asked, and answered by one who means it.
local function pulls(p: number)
    if act() < 2 then
        return A.tell(p, "avviso", if act() == 1 then "Non ancora. Nello studio il nastro è tornato indietro da solo." else "È dove l'hai lasciata. Senza corrente non muove niente.")
    end
    if T.of(p) then return end
    if act() >= 3 then
        -- The way there stays open: whoever wants to, whenever they want to.
        local goes = false
        T.start(p, { dado = D.actor() }, {
            { who = "dado", say = "Di là non ci sono scale. Si cade in piedi, di solito. Vai?" },
            { ask = {
                { "Andiamo di là.", { { who = "dado", say = "Prendi quello che sai usare. Il resto lo smonto io quando arrivo.", run = function() goes = true end } } },
                { "Non ancora.", { { who = "dado", say = "Il buco resta aperto. Ci metto davanti una sedia, così nessuno ci cade per sbaglio." } } },
            } },
        }, function()
            if not goes then return end
            if not core.room_send(p, "soglia") then A.tell(p, "avviso", "La breccia trema e non tiene. Riprova fra un momento.") end
        end)
        return
    end
    if lever == 0 then
        lever = 1
        core.set_block(L.LEVER.x, L.LEVER.y, L.LEVER.z, B.leva_su)
        A.sound("leva", 0, 22, 106)
        A.sound("macchina", 0, 26, 114)
        A.tell(0, "risponde", 1)
        D.says("Su. Fin qui si può ancora tornare indietro.", true)
        return
    end
    if lever ~= 1 then return end
    T.start(p, { dado = D.actor() }, {
        { who = "dado", say = "L'altra volta l'hai abbassata per vedere. Adesso?" },
        { ask = {
            { "Per chiuderla.", { { run = function(_: T.Scene) M.falls() end } } },
            { "Non ancora.", { { who = "dado", say = "Bene. La leva non va da nessuna parte. Neanch'io." } } },
        }, silent = { { who = "dado", say = "Ci pensiamo ancora un po'." } } },
    }, function() end)
end
function M.falls()
    if lever ~= 1 then return end
    lever = 2
    core.set_block(L.LEVER.x, L.LEVER.y, L.LEVER.z, B.leva_giu)
    A.sound("leva", 0, 22, 106)
    core.play_sound("lab_core:ospite_arrive", 0.5, 27, 114.5)
    A.tell(0, "scossa", 1)
    A.tell(0, "risponde", 2)
end
table.insert(R.used, function(p: number, id: number, x: number, y: number, z: number): boolean
    if id == B.presa or id == B.presa_accesa then return socket(p, x, y, z) end
    if returned() and (id == B.leva_giu or id == B.leva_su) then
        pulls(p)
        return true
    end
    return false
end)

local again, spent = 0.0, 0.0
function M.step(dt: number)
    again -= dt
    if again <= 0 then
        again = 2
        lights()
        if returned() then arms() end
        -- Back: he is where he said he would be.
        if returned() and not met and S.count_new() < 3 and act() == 0 and D.up() then
            local x, y, z = D.place()
            local p, far = A.nearest(x, y, z)
            if p ~= 0 and far < 6 and A.players[p].looking <= 0 and not T.of(p) then
                met = true
                T.start(p, { dado = D.actor() }, {
                    { who = "dado", say = "Ho tenuto accesa la luce. Una. Le altre costavano troppo." },
                    { who = "dado", say = "Dopo la strada ho contato i pezzi. I tuoi ci sono tutti." },
                    { ask = {
                        { "Che cos'era, là fuori?", { { who = "dado", say = "Quello che è caduto bussava soltanto. Chi è di casa sta ancora di là." } } },
                        { "Come stai?", { { who = "dado", say = "Sette pezzi. Contati ogni sera." } } },
                    } },
                    { who = "dado", say = "Tre prese vuote, in sala. Quando hai le tre chiavi, sai dove vanno." },
                }, function() end)
            end
        end
    end
    if lever == 2 then
        spent += dt
        if spent > 17 then
            lever, spent = 3, 0
            S.set("atto", "3")
            A.tell(0, "risponde", 3)
            D.says("Ha sentito il suo nome. Si è girata. Adesso tocca a noi andare di là.", true)
            A.tell(0, "avviso", "La breccia resta aperta. Tasto destro sulla leva per passare.")
        end
    end
end
table.insert(A.comes, function(_: number) again = 0 end)
return M
