--!strict
-- What Dado tells each player to do now, all through the fight: one thing at a
-- time, looked at from what they have in hand and what they have already done.
-- He says it when it changes and again when nothing moves; the bar on the left
-- (elenco.luau) keeps it written; schermo.luau draws a mark on the place meant.
-- In pieces he goes on talking: first of all how to put him together.
local A = require("./arnesi")
local B = require("./nodi")
local D = require("./dado")
local L = require("./layout")
local O = require("./ospite")
local G = {}

type Step = { key: string, say: string, x: number?, y: number?, z: number?, soon: boolean? }
local AGAIN = 11.0                        -- seconds before he says the same thing once more
local MX, MZ = L.CX + 0.5, L.CZ + 0.5
local WHITES = { { -2, 98 }, { 3, 98 }, { -2, 130 }, { 3, 130 } }    -- in the room (layout.luau)
local GUNS: { [string]: boolean } = { ["lab:pistol"] = true, ["lab:shotgun"] = true, ["lab:chaingun"] = true }

local function step(key: string, say: string, x: number?, y: number?, z: number?, soon: boolean?): Step
    return { key = key, say = say, x = x, y = y, z = z, soon = soon }
end
-- The nearest to them of some places.
local function near(px: number, pz: number, list: { { number } }): (number?, number)
    local best: number?, bz, far = nil, 0.0, math.huge
    for _, c in list do
        local d = (c[1] - px) ^ 2 + (c[2] - pz) ^ 2
        if d < far then best, bz, far = c[1], c[2], d end
    end
    return best, bz
end

local function shoot(p: number, v: any): Step
    if not GUNS[core.held_item(p)] then return step("arma", "Il nocciolo è aperto! Prendi in mano la pistola o il fucile.", v.x, v.y, v.z, true) end
    if core.held_item(p) == "lab:shotgun" and A.players[p].shells <= 0 then return step("scarico", "Cartucce finite. Prendi in mano la pistola: non si scarica mai.", v.x, v.y, v.z, true) end
    return step("spara", "Spara al nocciolo d'oro! Tasto sinistro.", v.x, v.y, v.z, true)
end
local function pieces(p: number): Step
    local head, body = D.parts()
    if head.by == 0 then return step("testa", "Sono in due pezzi. Passa sopra la mia testa per prenderla.", head.x, head.y + 0.4, head.z) end
    if head.by ~= p then return step("scorta", "La testa ce l'ha qualcun altro. Tienigli lontano quella cosa.") end
    return step("corpo", "Porta la testa al corpo, poi tieni premuto il destro per tre secondi.", body.x, body.y + 0.6, body.z)
end

-- 1: a portal in the niche, one in the room, through, and the generator out.
local function cage(p: number, px: number, py: number, pz: number, v: any): Step?
    if v.gens[1] + v.gens[2] == 0 then return step("schiva", "La gabbia è spenta. Schiva tre attacchi: poi il nocciolo si apre.", nil) end
    if math.abs(px - MX) > 22.5 then
        local n = if px < MX then 1 else 2
        local g = L.GENS[n]
        if v.gens[n] > 0 then return step("stacca", "Il generatore è lì. Avvicinati e premi il destro per staccarlo.", g.x + 0.5, g.y + 1, g.z + 0.5) end
        return step("esci", "Fatto. Torna fuori dallo stesso portale.")
    end
    if core.held_item(p) ~= "lab:portal_gun" then return step("pistola", "Prendi in mano la pistola dei portali.") end
    local s = A.players[p]
    -- The generator nearest to them, of those that still turn, and whether a portal of theirs is in there.
    local n = if v.gens[1] == 0 then 2 elseif v.gens[2] == 0 then 1 elseif px < MX then 1 else 2
    local blue, orange = s.blue, s.orange
    local function niche(at: A.Portal?): number
        if at == nil or math.abs(at.x - MX) < 22.5 then return 0 end
        return if at.x < MX then 1 else 2
    end
    for k = 1, 2 do if v.gens[k] > 0 and (niche(blue) == k or niche(orange) == k) then n = k end end
    local within = niche(blue) == n or niche(orange) == n
    if not within then
        local gx = if n == 1 then L.GENS[1].x - 2.0 else L.GENS[2].x + 3.0
        -- One already in the room stays: the other goes in there.
        if niche(orange) ~= 0 or orange == nil and blue ~= nil and niche(blue) == 0 then
            return step("dentro_destro", "Mira al bianco dietro la rete. Portale con il destro.", gx, 22.5, 114.5)
        end
        return step("dentro_sinistro", "Mira al bianco dietro la rete. Portale con il sinistro.", gx, 22.5, 114.5)
    end
    local here = if niche(blue) == n then orange else blue
    if here == nil or niche(here) ~= 0 then
        local wx, wz = near(px, pz, WHITES)
        if niche(blue) == n then return step("fuori_destro", "Adesso un bianco da questa parte. Portale con il destro.", wx, 22.5, wz + 0.5) end
        return step("fuori_sinistro", "Adesso un bianco da questa parte. Portale con il sinistro.", wx, 22.5, wz + 0.5)
    end
    return step("entra", "I due portali sono uniti. Entra in questo qui.", here.x, here.y, here.z)
end
-- 2: up, and the knots; or down there, with the fire's key, the valves.
local function crumbles(p: number, px: number, py: number, pz: number, v: any): Step?
    if v.floor[3] then return step("anelli", "Via dai lastroni rossi: cadono. Schiva, e il nocciolo si apre.") end
    local knots, valves = {}, {}
    for i, t in v.plants do if t.hp > 0 then table.insert(knots, { L.PLANTS[i].x + 0.5, L.PLANTS[i].z + 0.5 }) end end
    for _, c in L.VALVES do if core.get_block(c[1], c[2], c[3]) == B.valve_open then table.insert(valves, { c[1] + 0.5, c[3] + 0.5 }) end end
    local kx, kz = near(px, pz, knots)
    if py < L.G - 1 then
        if v.warm and core.bag_count(p, "keys:inferno") > 0 then
            local wx, wz = near(px, pz, valves)
            if wx then return step("valvola", "La chiave del fuoco ti protegge. Chiudi le tre valvole sul fondo: destro.", wx, L.VALVES[1][2] + 0.5, wz) end
        end
        return step("sali", "Sei caduto. Vai contro un tentacolo e tieni premuto avanti: si sale.", kx, py + 1.5, kz)
    end
    if py < L.GAL - 1 then return step("galleria", "Sali sulla galleria: le scale, la corda o un tentacolo.", kx, 25, kz) end
    if kx == nil then return step("ricresce", "Il tentacolo ricresce fra poco. Intanto schiva.") end
    if not GUNS[core.held_item(p)] then return step("arma_nodo", "Prendi in mano la pistola o il fucile.", kx, 23, kz) end
    return step("nodo", "Spara al nodo che brilla a metà del tentacolo. Tagliato quello, si apre il nocciolo.", kx, 23, kz)
end
-- 3: the torch, then the frost, then the guns.
local function dark(p: number, v: any): Step?
    local e = v.eye
    local held = core.held_item(p)
    if e.does ~= "occhio" and e.does ~= "fiato" then
        if held ~= "lab:torch" then return step("torcia", "Prendi in mano la torcia. Fra poco si apre un occhio.") end
        return step("aspetta", "Torcia pronta. Aspetta l'occhio, e scansati quando soffia.")
    end
    if e.shown < A.clock then
        if held ~= "lab:torch" then return step("torcia_ora", "L'occhio è lì! Prendi in mano la torcia.", e.x, e.y, e.z, true) end
        return step("lampo", "Punta la torcia sull'occhio e premi il destro!", e.x, e.y, e.z, true)
    end
    if held ~= "lab:frost" then return step("gelo_ora", "Si vede! Adesso prendi in mano il gelo.", e.x, e.y, e.z, true) end
    return step("gela", "Vai vicino all'occhio e premi il destro: il gelo lo ferma.", e.x, e.y, e.z, true)
end
-- 4: a coil on the rope gun, then the rope on it until the seven arms are lit.
local function machine(p: number, v: any): Step?
    if v.nailed then return shoot(p, v) end
    if v.arms >= 6 and not D.up() then return pieces(p) end
    if not A.players[p].coil then
        local px, _, pz = core.player_pos(p)
        local coils = {}
        for _, i in L.COILS do table.insert(coils, { L.arm(i, L.COIL_R) }) end
        local cx, cz = near(px or MX, pz or MZ, coils)
        return step("bobina", "La corda da sola lo tiene e basta. Passa sopra una bobina, ai bracci spenti: si monta sul rampino.", cx, L.G + 2.2, cz, true)
    end
    if A.players[p].hooked > 0 then
        if v.arms >= 6 then return step("ultimo", "Ultimo braccio. Lo tengo io: tu non mollare la corda.", nil) end
        return step("tieni", "Agganciato! Tieni in mano la corda e schiva: ogni scossa lo rende più solido, e un braccio in più lo afferra.")
    end
    if core.held_item(p) ~= "lab:rope_gun" then return step("corda", "Prendi in mano la corda con la bobina. È quella che gli dà la scossa.", v.x, v.y, v.z, true) end
    return step("aggancia", "Mira alla creatura e premi il destro una volta. Se ti colpisce, si sgancia: riaggancia.", v.x, v.y, v.z, true)
end

local function now(p: number): Step?
    local v = O.view()
    if v.part < 1 or v.part > 4 or D.does ~= "va" and D.does ~= "giu" or core.health(p) <= 0 then return nil end
    local px, py, pz = core.player_pos(p)
    if px == nil then return nil end
    if pz < 91 and py > L.G - 1 and py < L.GAL then return step("fuori", "La sala è di qua. Rientra dalla porta: si apre da sola.", 0.5, 22.5, 92.5) end
    if v.part == 4 then return machine(p, v) end
    if v.open then return shoot(p, v) end
    -- Out of the pit first, and an eye that is open does not wait: then him.
    local busy = v.part == 2 and py < L.G - 1 or v.part == 3 and (v.eye.does == "occhio" or v.eye.does == "fiato")
    if D.does == "giu" and not busy then return pieces(p) end
    if v.part == 1 then return cage(p, px, py, pz, v) end
    if v.part == 2 then return crumbles(p, px, py, pz, v) end
    return dark(p, v)
end

local said: { [number]: { key: string, at: number, hint: string } } = {}
-- What is written on the bar for them.
function G.hint(p: number): string?
    local s = said[p]
    return if s and s.key ~= "" then s.hint else nil
end
local think = 0.0
function G.step(dt: number)
    think -= dt
    if think > 0 then return end
    think = 0.2
    for p in said do if A.players[p] == nil then said[p] = nil end end
    for p in A.players do
        local s = said[p]
        if s == nil then
            s = { key = "", at = -99.0, hint = "" }
            said[p] = s
        end
        local to = now(p)
        if to == nil then
            if s.key ~= "" then A.tell(p, "segna") end
            s.key = ""
            continue
        end
        if to.x then A.tell(p, "segna", to.x, to.y, to.z) else A.tell(p, "segna") end
        s.hint = to.say
        -- He lets his last line be read, unless this one cannot wait.
        if (to.key ~= s.key or A.clock - s.at > AGAIN) and D.quiet(p) > (if to.soon then 1.6 else 4.5) then
            s.key, s.at = to.key, A.clock
            D.tells(p, to.say)
        end
    end
end
return G
