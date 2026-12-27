--!strict
-- Dado's arm: a mission on the side. He has a welding arm in his own drawings
-- and none on him; with it he shoots. Three pieces of it, each got with a tool
-- the workshop has given: the barrel walled in in the study (the rope, up to a
-- button that brings in Pepe and Bruno: miccia.luau), the
-- cell behind a net in the crooked corridor (the portals), the sight on the
-- back of the Spazzino, which runs from whoever comes near (the frost). Put on
-- by hand like the rest of him, tried on four Scarti come out of a crack; and
-- from then on he shoots for good: at what is thrown at him, at the Scarti, at
-- the core when it is open (ospite.luau, scarti.luau).
--
-- Kept (stato.luau): arma "" not asked yet, 1 looking for it, 2 on him and to
-- be tried, 3 done; arma:canna, arma:cella, arma:mirino.
local A = require("./arnesi")
local C = require("./scarti")
local D = require("./dado")
local L = require("./layout")
local M = require("./missioni")
local O = require("./ospite")
local S = require("./stato")
local T = require("./talk")
local W = {}

local PARTS = { "canna", "cella", "mirino" }
local FOUND: { [string]: string } = { canna = "La canna del braccio di Dado.", cella = "La cella del braccio di Dado.", mirino = "Il mirino del braccio di Dado." }
local WHERE: { [string]: string } = {
    canna = "La canna: è murata nello studio, dietro la toppa. Sullo scaffale alto c'è un pulsante da non premere: sali con la corda e premilo.",
    cella = "La cella: nel corridoio storto, dietro la rete. Un portale di là, uno di qua.",
    mirino = "Il mirino: in officina, sulla schiena dello Spazzino. Scappa: fermalo con il gelo e toccalo.",
}
local FREED = "La canna: nello studio, nel buco che hanno fatto Pepe e Bruno."
local function where(w: string): string return if w == "canna" and S.is("muro") then FREED else WHERE[w] end
-- Where to go for it now, and whether it is there to be taken.
local function spot(w: string): { number }
    if w ~= "canna" or S.is("muro") then return L.ARMA[w] end
    local b = L.ARMA.pulsante
    return { b[1] + 1.1, b[2] - 0.1, b[3] + 0.5 }
end
W.wall = function(_: boolean) end :: (boolean) -> ()     -- the wall whole, or blown (init.luau: miccia.luau's)
for _, w in PARTS do core.register_model("laboratorio:arma_" .. w, `arma_{w}.gltf`) end
local LYING = "laboratorio:arma"
core.ecs.component(LYING, { "t" })
for _, n in { "spazzino", "spazzino_mirino" } do
    core.register_mob("laboratorio:" .. n, core.register_model("laboratorio:" .. n, n .. ".gltf"), 1000, 6.2, "worker", 0, 1, 1, "", 1, nil, false, nil, false, "mod:never")
end

local function has(w: string): boolean return S.is("arma:" .. w) end
local function count(): number
    local n = 0
    for _, w in PARTS do if has(w) then n += 1 end end
    return n
end
-- Not in the middle of the fight, nor on the road out.
local function calm(): boolean return S.is("dado") and O.part == 0 and (not S.is("vinto") or S.is("fuori")) end

local lying: { [string]: number } = {}
local function clears()
    for _, id in lying do core.ecs.kill(id) end
    lying = {}
end
local function found(w: string, x: number, y: number, z: number)
    if S.get("arma") ~= "1" or has(w) then return end
    S.set("arma:" .. w, "1")
    A.sound("pezzo", x, y, z)
    A.tell(0, "scintille", x, y + 0.6, z)
    A.tell(0, "avviso", FOUND[w])
    if count() == 3 then D.says("Ci sono tutti e tre. Vieni qui, e tieni premuto il destro su di me.", true) end
end

-- ---------------------------------------------------------------- the Spazzino
local sweeper = { id = 0, ice = 0.0, think = 0.0, kind = "" }
local function sweeps(dt: number)
    local kind = "laboratorio:" .. (if has("mirino") then "spazzino" else "spazzino_mirino")
    if sweeper.id == 0 or core.mob_pos(sweeper.id) == nil then
        sweeper.id, sweeper.kind = core.spawn_mob(kind, 9.5, L.G + 1, 68.5), kind
        if sweeper.id == 0 then return end
        core.mob_undying(sweeper.id, true)
    elseif sweeper.kind ~= kind then
        sweeper.kind = kind
        core.mob_become(sweeper.id, kind)
        core.mob_undying(sweeper.id, true)
    end
    local x, y, z = core.mob_pos(sweeper.id)
    if x == nil then return end
    local p = A.nearest(x, y, z)
    local px, py, pz = core.player_pos(p)
    local far = if p ~= 0 and px then math.sqrt((px - x) ^ 2 + (pz - z) ^ 2) else 99
    if A.clock < sweeper.ice then
        if far < 1.8 and math.abs(py - y) < 2 then
            if S.get("arma") == "1" and not has("mirino") then
                sweeper.ice = 0
                found("mirino", x, y, z)
            end
        end
        return
    end
    sweeper.think -= dt
    if sweeper.think > 0 then return end
    local scared = far < 7 and not has("mirino")
    if not scared and core.mob_going(sweeper.id) then return end
    sweeper.think = if scared then 0.45 else 1.5 + math.random() * 2
    -- Somewhere on the workshop's floor: away from them, and not past them.
    local best, tx, tz = -math.huge, x, z
    for _ = 1, 10 do
        local ax, az = math.random(-12, 12), math.random(49, 71)
        if core.get_block(ax, L.G + 1, az) ~= 0 then continue end
        local worth = math.random() * 3
        if scared and px then
            local way = (ax + 0.5 - x) * (px - x) + (az + 0.5 - z) * (pz - z)
            worth += math.sqrt((ax - px) ^ 2 + (az - pz) ^ 2) - (if way > 0 then 9 else 0)
        end
        if worth > best then best, tx, tz = worth, ax, az end
    end
    core.mob_goto(sweeper.id, math.floor(tx), L.G + 1, math.floor(tz))
end
table.insert(A.frosts, function(_: number, x: number, _: number, z: number)
    if sweeper.id == 0 then return end
    local sx, sy, sz = core.mob_pos(sweeper.id)
    if sx == nil or (sx - x) ^ 2 + (sz - z) ^ 2 > 7.5 ^ 2 then return end
    sweeper.ice = A.clock + 5
    core.mob_goto(sweeper.id, math.floor(sx), math.floor(sy), math.floor(sz))
    core.mob_velocity(sweeper.id, 0, 0, 0)
    A.tell(0, "ghiaccio", sx, sy, sz, 5)
end)

-- ----------------------------------------------------------------- what he says
local function offers(p: number)
    T.start(p, { dado = D.actor() }, {
        { who = "dado", say = "Ho fatto due conti. Colpi che prendo prima di smontarmi: cinque. Colpi che so dare: zero." },
        { who = "dado", say = "Nei disegni ho un braccio da saldatore. Puntato bene, salda anche chi non vuole." },
        { ask = {
            { "Rimontiamolo.", {
                { who = "dado", say = "Tre pezzi. La canna l'hanno murata nello studio, il giorno che ho mirato alla macchinetta del caffè." },
                { who = "dado", say = "Io i muri non li apro. Sullo scaffale alto c'è un pulsante: disturba la quarta dimensione. C'è scritto di non premerlo." },
                { who = "dado", say = "L'ultima volta un armadio è finito in giardino. Potrebbe toccare al muro. È l'unica idea che ho." },
                { who = "dado", say = "La cella è nel corridoio storto, dietro la rete. Portali." },
                { who = "dado", say = "Il mirino ce l'ha lo Spazzino. Pulisce qui da anni e scappa da chiunque. Fermalo con il gelo." },
                { run = function() if S.get("arma") == "" then S.set("arma", "1") end end } } },
            { "Che cosa ci faresti?", {
                { who = "dado", say = "Difendermi. E poi quello che fai tu, ma con più precisione." },
                { who = "dado", say = "Se ci ripensi, sono qui. Non ho altri impegni da un po'." } } },
            { "Non adesso.", { { who = "dado", say = "Va bene. Resto fragile." } } },
        } },
    }, function() end)
end
A.words.parla = function(p: number)
    if T.of(p) or not D.up() or not calm() then return end
    local x, y, z = core.player_pos(p)
    local dx, dy, dz = D.place()
    if x == nil or (x - dx) ^ 2 + (y - dy) ^ 2 + (z - dz) ^ 2 > 5 ^ 2 then return end
    local st = S.get("arma")
    if st == "" then return offers(p) end
    if st == "1" and count() < 3 then
        for _, w in PARTS do if not has(w) then return D.tells(p, where(w)) end end
    elseif st == "2" then D.tells(p, "Mira a quello intero. Quello mezzo e mezzo non c'è.")
    elseif st == "3" then D.tells(p, "Braccio carico. Tu indica, io saldo.") end
end
-- Put on him, by hand (dado.luau).
D.fitted = function()
    S.set("arma", "2")
    D.arms(true)
    clears()
    D.says("Tre secondi netti. Spostati un momento: provo.", true)
end

-- ------------------------------------------------------------------ the trying
local wave, wait = 0, 0.0
local CRACKS = { { -11.5, 58.5 }, { 11.5, 62.5 }, { -10.5, 69.5 }, { 10.5, 50.5 } }
local function tries(dt: number)
    if O.part ~= 0 then
        wave, wait = 0, 0
        return
    end
    local here = false
    for p in A.players do
        local x, _, z = core.player_pos(p)
        if x and z > 47 and z < 73 and math.abs(x) < 15 then here = true end
    end
    if not here or not D.up() then return end
    wait += dt
    if C.count() > 0 or wait < (if wave == 0 then 4 else 2) then return end
    if wave == 2 then
        wave = 0
        S.set("arma", "3")
        A.sound("pezzo", 0.5, 22, 60)
        for p, s in A.players do s.shells = math.max(s.shells, 24); A.tell(p, "colpi", s.shells, s.bullets) end
        D.says("Quattro. Due erano miei. Forse tre. Da adesso sparo anch'io.", true)
        return
    end
    wave += 1
    wait = 0
    for k = 1, 2 do
        local c = CRACKS[(wave - 1) * 2 + k]
        C.comes(c[1], L.G + 1, c[2])
    end
    D.says(if wave == 1 then "Qualcosa è uscito da una crepa. Comodo: mi serviva un bersaglio." else "Altri due. La crepa è generosa.", true)
end

-- ------------------------------------------------------------------ his shooting
local EVERY, BITE, CORE = 0.9, 8, 4      -- seconds between shots, what a Scarto takes, what the core takes
local cool, fends = 0.0, 0.0
local function shoots(dt: number)
    cool -= dt
    fends -= dt
    if cool > 0 or not D.up() or T.about(D.id) or D.holds() then return end
    local x, y, z = D.place()
    y += 0.95
    local function bolt(tx: number, ty: number, tz: number)
        cool = EVERY
        D.points(tx, tz)
        A.tell(0, "saetta", x, y, z, tx, ty, tz)
        A.sound("dado_spara", x, y, z)
    end
    -- What is flying at him, now and then.
    if fends <= 0 then
        local ox, oy, oz = O.fends(x, y, z, 5)
        if ox then
            fends = 2.5
            return bolt(ox, oy, oz)
        end
    end
    local tx, ty, tz, id = C.near(x, y, z, 15)
    if tx then
        local dx, dy, dz = tx - x, ty - y, tz - z
        local l = math.max(math.sqrt(dx * dx + dy * dy + dz * dz), 0.1)
        local _, _, _, wall = core.raycast(x, y, z, dx / l, dy / l, dz / l, l)
        if wall == nil or wall > l - 0.6 then
            bolt(tx, ty, tz)
            core.mob_hurt(id, BITE, x, z)
            return
        end
    end
    local cx, cy, cz = O.strikes(x, y, z, CORE)
    if cx then bolt(cx, cy, cz) end
end

-- -------------------------------------------------------------------- the lists
function W.task(_: number): M.Task?
    if not S.is("dado") then return nil end
    local st = S.get("arma")
    local hint = "Dado ha qualcosa da chiederti. Guardalo da vicino e premi il destro."
    if st == "1" and count() == 3 then hint = "Vai da Dado e tieni premuto il destro per tre secondi."
    elseif st == "1" then
        for _, w in PARTS do if not has(w) then hint = where(w) break end end
    elseif st == "2" then hint = "In officina: prova il braccio con Dado contro quello che esce dalle crepe."
    elseif st == "3" then hint = "Dado spara con te." end
    return { title = "Il braccio di Dado", hint = hint, have = if st == "1" then count() else nil, of = if st == "1" then 3 else nil, done = st == "3", side = true }
end
function W.sign(): "new" | "next" | nil
    if not calm() then return nil end
    local st = S.get("arma")
    return if st == "" then "new" elseif st == "1" and count() == 3 then "next" else nil
end
-- From the beginning, or as it is at the end (init.luau's command).
function W.sets(done: boolean)
    for _, w in PARTS do S.set("arma:" .. w, if done then "1" else "") end
    S.set("arma", if done then "3" else "")
    wave, wait = 0, 0
    clears()
    W.wall(done)
    D.arms(done)
end

local think, first, marked = 0.0, true, {} :: { [number]: boolean }
function W.step(dt: number)
    if first then
        first = false
        D.arms((tonumber(S.get("arma")) or 0) >= 2)
    end
    local st = S.get("arma")
    if O.part == 0 and C.count() > 0 then C.step(dt) end     -- (in the fight ospite.luau moves them)
    if st == "2" then tries(dt) end
    if D.armed then shoots(dt) end
    if not S.is("dado") then return end
    if O.part == 0 then sweeps(dt) end
    D.fit = st == "1" and count() == 3 and calm()
    if st == "1" then
        for _, w in { "canna", "cella" } do
            local at = L.ARMA[w]
            if has(w) or w == "canna" and not S.is("muro") then
                if lying[w] then core.ecs.kill(lying[w]) end
                lying[w] = nil
                continue
            end
            if lying[w] == nil then
                local id = core.ecs.spawn(LYING, at[1], at[2], at[3])
                if id then
                    core.ecs.visible(id, true)
                    core.ecs.model(id, core.model_id("laboratorio:arma_" .. w))
                    lying[w] = id
                end
            else core.ecs.set(lying[w], "yaw", A.clock * 1.2) end
            for p in A.players do
                local x, y, z = core.player_pos(p)
                if x and (x - at[1]) ^ 2 + (z - at[3]) ^ 2 < 1.7 ^ 2 and math.abs(y - at[2]) < 1.8 then
                    found(w, x, y, z)
                    break
                end
            end
        end
    end
    think -= dt
    if think > 0 then return end
    think = 0.3
    A.tell(0, "dado_qui", if calm() and D.up() then D.id else 0)
    -- The mark on the nearest piece still to be had, or on him.
    for p in marked do if A.players[p] == nil then marked[p] = nil end end
    for p in A.players do
        local x, _, z = core.player_pos(p)
        local best, mx, my, mz = 45 ^ 2, nil :: number?, 0.0, 0.0
        if st == "1" and calm() and x and not T.of(p) then
            if D.fit then
                local dx, dy, dz = D.place()
                mx, my, mz = dx, dy + 1.6, dz
            else
                for _, w in PARTS do
                    if has(w) then continue end
                    local ax: number?, ay, az = nil, 0.0, 0.0
                    if w == "mirino" then
                        if sweeper.id ~= 0 then ax, ay, az = core.mob_pos(sweeper.id) end
                    else
                        local s = spot(w)
                        ax, ay, az = s[1], s[2], s[3]
                    end
                    if ax == nil then continue end
                    local d = (ax - x) ^ 2 + (az - z) ^ 2
                    if d < best then best, mx, my, mz = d, ax, ay + 0.6, az end
                end
            end
        end
        if mx then
            marked[p] = true
            A.tell(p, "segna", mx, my, mz)
        elseif marked[p] then
            marked[p] = nil
            A.tell(p, "segna")
        end
    end
end
return W
