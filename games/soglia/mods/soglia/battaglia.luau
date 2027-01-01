--!strict
-- The battle of the parallel worlds, on the server. Seven worlds (mondi.luau),
-- in any order; each has one of the enemy's notches:
--
--   its seams are shot until the cut slips and the core is bare; the core is
--   shot, a few hits each time it shows, until the notch is gone. Then that
--   world closes, whoever is in it is sent back to the ring, and in the ones left
--   the enemy strikes faster and has the closed world's blow too (BLOWS), and the
--   players the help of whoever fought there (HELP).
--
-- A world with a battle of its own says itself when its core is bare: the Secca
-- (secca.luau), the crypt (cripta.luau), the graveyard and the wasteland, two sides of one wall
-- (cimi.luau, strada.luau, parete.luau), the laboratory (labo.luau), the valley (valle.luau),
-- the islands (isole.luau).
--
-- The seven shut, the ring turns inside out and swallows whoever is on it: the belly (ventre.luau).
--
-- Out of it, the ninth notch is fought on the ring, with the tallest (alto.luau).
--
-- Between an act and the next the cut slips, onto a piece of another of the game's worlds (schegge.luau).
--
-- Whoever cannot shoot has the echo and the splinters (echi.luau).
--
-- Nobody dies: whoever falls starts from the ring, and a notch taken is kept.
local C = require("./corpo")
local L = require("./layout")
local M = require("./mondi")
local E = require("./echi")
local A = require("./secca")
local K = require("./cripta")
local Q = require("./labo")
local W = require("./valle")
local S = require("./isole")
local Y = require("./cimi")
local Z = require("./strada")
local V = require("./ventre")
local H = require("./alto")
local F = require("./schegge")
local O = require("./patto")
local B = {}
local N = #M.LIST
local WINDOW = 10                           -- seconds the core stays bare
local AT_ONCE = 6                           -- hits it takes before it hides again
local EVERY = 0.3                           -- seconds between two shots
local OUT = 16                              -- below the ground by this: fallen

type Arena = M.State & { cracks: number, bare: number, took: number, next: number, own: boolean, empty: number, gone: number, sent: number }
type Blow = { i: number, kind: string, t: number, x: number, z: number, r: number, hurt: number, p: number, dx: number, dz: number }
type Player = { cool: number, safe: number, copy: number, dado: number, floats: number, down: number }
local T = 0.0                               -- the battle's clock, which the players' machines follow
local worlds: { Arena } = {}
local closed: { boolean } = {}
local blows: { Blow } = {}
local pools: { Blow } = {}                  -- lava that stays
local who: { [number]: Player } = {}
local gates: { { a: number, b: number } } = {}
local passage = false                       -- the way through the wall, open
local doors: { { number } } = {}            -- by world: the doors on its side 1 and on its side -1
local broad, troops = 14.0, 0.0
B.on = true
-- The worlds with a battle of their own.
type Own = {
    PER: number, late: number?, need: () -> number, cracked: () -> number, cracks: (n: number) -> (), opened: () -> (), hidden: () -> (), closed: () -> (), resets: () -> (),
    lure: () -> (number?, number?), caught: () -> (), tick: (t: number, dt: number, battle: any) -> (), mine: (id: number) -> boolean,
    -- Whether a shot from there gets to the core; whoever else can be shot; its own blow.
    reaches: ((x: number, y: number, z: number) -> boolean)?,
    along: ((x: number, y: number, z: number, dx: number, dy: number, dz: number, far: number) -> (number?, number))?,
    -- A blow that met the ground, or what stands on it: true if it was of any use. Who shoots without the gun in hand.
    struck: ((x: number, y: number, z: number, near: boolean) -> boolean)?,
    armed: ((p: number) -> boolean)?,
    -- Whoever fell out of the bottom: true if it has seen to them. What its own blow is called (TITLE).
    falls: ((p: number) -> boolean)?,
    title: string?,
    -- Where whoever is not where they seem is to be looked for, and what a push does to them; no echo there; seconds
    -- more of the bare core; the others' blows it is spared.
    at: ((p: number) -> (number?, number?, number?))?,
    pushed: ((p: number, dx: number, dy: number, dz: number) -> boolean)?,
    turn: any,
    still: boolean?, longer: number?, busy: boolean?, spares: { [string]: boolean }?,
    blow: ((list: { number }, hard: number, mark: (kind: string, delay: number, x: number, z: number, r: number, hurt: number, high: number) -> ()) -> ())?,
}
local OWN: { [number]: Own } = { [A.I] = A :: any, [K.I] = K :: any, [Q.I] = Q :: any, [W.I] = W :: any, [S.I] = S :: any, [Y.I] = Y :: any, [Z.I] = Z :: any }
function B.mine(id: number): boolean
    for _, o in OWN do if o.mine(id) then return true end end
    return H.mine(id) or F.mine(id) or O.mine(id)
end
-- The gun of these arenas, provisional: the real ones will want what each player brings.
B.GUN = "soglia:raggio"

local function count(): number
    local n = 0
    for i = 1, N do if closed[i] then n += 1 end end
    return n
end
B.count = count
local function need(): number return 36 + 5 * count() end
local function id(i: number): string return M.LIST[i].id end
local function did(name: string): boolean
    for i = 1, N do if id(i) == name then return closed[i] end end
    return false
end
local function fresh(i: number): Arena
    return { from = M.LIST[i].shut, form = M.LIST[i].shut, at = -99, core = 0, cracks = 0, bare = 0, took = 0, next = 4, own = false, empty = 0, gone = 0, sent = 0, turn = if OWN[i] then OWN[i].turn else nil }
end
local function player(p: number): Player
    local q = who[p]
    if q == nil then
        q = { cool = 0, safe = 0, copy = 0, dado = 0, floats = 0, down = 0 }
        who[p] = q
    end
    return q
end
-- Everybody standing in a world (0: on the ring).
local function there(i: number): { number }
    local list = {}
    for _, p in core.players() do
        local x = core.player_pos(p)
        if x and M.where(x) == i then table.insert(list, p) end
    end
    return list
end
local function tells(i: number, text: string) for _, p in there(i) do core.net.send(p, text) end end
local function at(p: number): (number, number, number)
    local x, y, z = core.player_pos(p)
    local o = OWN[M.where(x or 0)]
    if o and o.at then
        local ax, ay, az = o.at(p)
        if ax and ay and az then return ax, ay, az end
    end
    return x or 0, y or 0, z or 0
end
local function pushes(p: number, dx: number, dy: number, dz: number, secs: number)
    local o = OWN[M.where((core.player_pos(p)) or 0)]
    if not (o and o.pushed and o.pushed(p, dx, dy, dz)) then core.player_launch(p, dx, dy, dz, secs) end
end
local function sound(i: number, name: string)
    for _, p in there(i) do
        local x, y, z = at(p)
        core.play_sound("soglia:" .. name, x, y + 2, z)
    end
end
local function state(i: number): string
    local w = worlds[i]
    return string.format("mondo\t%d\t%d\t%d\t%d\t%.2f\t%.1f\t%d\t%d\t%.1f", i, if closed[i] then 1 else 0, w.from, w.form, w.at, if OWN[i] then OWN[i].cracked() else w.cracks, if OWN[i] then OWN[i].need() else need(), w.core, math.max(0, w.bare - T))
end
local function goes(i: number, form: number)
    local w = worlds[i]
    if w.form == form then return end
    w.from, w.form, w.at = w.form, form, T
    core.net.send(0, state(i))
end
local function saves()
    local s = ""
    for i = 1, N do s ..= if closed[i] then "1" else "0" end
    core.storage_set("battaglia", s)
end

-- ------------------------------------------------ the portals
local function links()
    for i = 1, N do
        local g = gates[i]
        if g == nil and not closed[i] then
            local ax, ay, az = M.gate(i)
            local bx, by, bz = M.back(i)
            local a = core.portal_open(ax, ay, az, 0, 1, 0, 1.5, 2, 1)
            local b = core.portal_open(bx, by, bz, 0, -1, 0, 1.5, 2, 1)
            if a >= 0 and b >= 0 then
                gates[i] = { a = a, b = b }
                core.portal_link(a, b)
            end
        elseif g and closed[i] then
            core.portal_close(M.gate(i))
            core.portal_close(M.back(i))
            gates[i] = nil :: any
        end
    end
    -- The graveyard and the wasteland are the two sides of one wall.
    local both = not closed[Y.I] and not closed[Z.I]
    if both and not passage then
        local ax, ay, az, aw = M.wall(Y.I)
        local bx, by, bz, bw = M.wall(Z.I)
        local a = core.portal_open(ax, ay, az, 0, aw, 0, 1.5, 2, 1)
        local b = core.portal_open(bx, by, bz, 0, bw, 0, 1.5, 2, 1)
        if a >= 0 and b >= 0 then
            passage = true
            core.portal_link(a, b)
        end
    elseif passage and not both then
        passage = false
        for _, i in { Y.I, Z.I } do
            local x, y, z = M.wall(i)
            core.portal_close(x, y, z)
        end
    end
    -- Bruno's: every world left opens on the next one left.
    local left = {}
    for i = 1, N do
        if not closed[i] then table.insert(left, i)
        elseif doors[i] then
            core.portal_close(M.door(i, 1))
            core.portal_close(M.door(i, -1))
            doors[i] = nil :: any
        end
    end
    if not did("cripta") or #left < 2 then
        for i in doors do
            core.portal_close(M.door(i, 1))
            core.portal_close(M.door(i, -1))
        end
        doors = {}
        return
    end
    for _, i in left do
        if doors[i] == nil then
            local x, y, z = M.door(i, 1)
            local a = core.portal_open(x, y, z, 1, -1, 0, 1, 1.5, 2)
            x, y, z = M.door(i, -1)
            local b = core.portal_open(x, y, z, 1, 1, 0, 1, 1.5, 2)
            if a >= 0 and b >= 0 then doors[i] = { a, b } end
        end
    end
    for k, i in left do
        local to = left[k % #left + 1]
        if doors[i] and doors[to] then core.portal_link(doors[i][1], doors[to][2]) end
    end
end

-- ------------------------------------------------ blows taken
local function away(p: number, line: string)
    if H.raises(p) then
        player(p).safe = T + 3
        core.net.send(p, "dice\t" .. line)
        return
    end
    core.player_place(p, L.SPAWN.x, L.SPAWN.y, L.SPAWN.z, 0, 0.1, -1)
    core.heal(p, 100)
    player(p).safe = T + 3
    core.net.send(p, "nero")
    core.net.send(p, "dice\t" .. line)
end
local DEATH = { "La Morte: «Non ancora. Risali.»", "La Morte: «Ti ho già visto cadere. Più in alto di così.»", "La Morte: «Il posto è occupato. Torna a lavorare.»" }
local function hurts(p: number, n: number)
    local q = player(p)
    if T < q.safe or n <= 0 then return end
    if did("wasteland") and T > q.copy then
        q.copy, q.safe = T + 18, T + 1.2
        core.net.send(p, "dice\tTobia: «Quello l'ha preso una mia copia. Tanto ricresce.»")
        return
    end
    q.safe = T + 0.9
    core.net.send(p, "botta")
    local x, y, z = at(p)
    core.play_sound("soglia:ferita", x, y + 1, z)
    if core.health(p) - n >= 1 then
        core.damage(p, n)
    elseif did("laboratorio") and T > q.dado then
        q.dado, q.safe = T + 40, T + 4
        core.heal(p, 12)
        core.net.send(p, "dice\tDado: «Rimontato. Non farne un'abitudine.»")
    else
        away(p, DEATH[math.random(#DEATH)])
    end
end

-- ------------------------------------------------ the enemy's blows
local TITLE: { [string]: string } = {
    secca = "Torri dal pavimento", cripta = "Il nocciolo cola lava", cimitero = "Sottosopra", wasteland = "Il serpente",
    laboratorio = "Un quarto di giro", scariche = "Scariche dal soffitto", schegge = "Piovono frammenti", fulmini = "La mano chiama i fulmini", raggio = "Un faro vi ha visti: fuori dalla striscia", gorgo = "Si apre un gorgo", onda = "Arriva l'onda: di prua!", basoalth = "Il pugno", isole = "Raffica: dietro un riparo",
}
local function mark(i: number, kind: string, delay: number, x: number, z: number, r: number, hurt: number, p: number?, dx: number?, dz: number?)
    local b = { i = i, kind = kind, t = T + delay, x = x, z = z, r = r, hurt = hurt, p = p or 0, dx = dx or 0, dz = dz or 0 }
    table.insert(blows, b)
    tells(i, string.format("segno\t%s\t%.1f\t%.1f\t%.1f\t%.2f\t%.2f\t%.2f", kind, x, z, r, b.t, b.dx, b.dz))
end
-- The nearest place with ground under it, from there towards the middle.
local function ground(i: number, dx: number, dz: number): (number, number)
    for k = 10, 0, -1 do
        local x, z = dx * k / 10, dz * k / 10
        if core.raycast(M.LIST[i].x + x, L.G + 2.5, z, 0, -1, 0, 4) then return x, z end
    end
    return 0, 0
end
type Attack = (i: number, list: { number }, hard: number) -> ()
local BLOWS: { [string]: Attack } = {
    -- Wrecks' towers through the ground: one under each, others about.
    secca = function(i, list, hard)
        for _, p in list do
            local x, _, z = at(p)
            mark(i, "torre", 1.25, x, z, 2.3, 5)
            for _ = 1, 2 + hard do
                local a, d = math.random() * math.pi * 2, 5 + math.random() * 8
                mark(i, "torre", 1.25 + math.random() * 0.8, x + math.cos(a) * d, z + math.sin(a) * d, 2.3, 5)
            end
        end
    end,
    -- Gouts of the core's fire, which burn where they land.
    cripta = function(i, list, hard)
        for _, p in list do
            local x, _, z = at(p)
            for n = 0, 1 + hard // 2 do
                local a, d = math.random() * math.pi * 2, n * 5
                mark(i, "lava", 1.3 + n * 0.25, x + math.cos(a) * d, z + math.sin(a) * d, 3, 4)
            end
        end
    end,
    -- The world upside down for a while, and splinters where each was.
    cimitero = function(i, list, _)
        for _, p in list do
            local x, _, z = at(p)
            player(p).floats = T + 5.2
            core.no_fall(p, 9)   -- up with hardly any weight, and down with all of it
            core.player_launch(p, 0, 8.5, 0, 1.5)
            core.body_movement(p, 6, 9, 0, 8, -2.2, 24)
            mark(i, "scheggia", 5.4, x, z, 4.5, 6)
        end
    end,
    -- It crosses from one side to the other: a strip of the ground.
    wasteland = function(i, list, hard)
        for n, p in list do
            if n > 2 then break end
            local x, _, z = at(p)
            local along = math.random() < 0.5
            mark(i, "serpente", 1.5, x, z, 2.6, 6, 0, if along then 1 else 0, if along then 0 else 1)
            if hard >= 3 then mark(i, "serpente", 2.6, x, z, 2.6, 6, 0, if along then 0 else 1, if along then 1 else 0) end
        end
    end,
    -- Whoever is there is a quarter of the way round; the discharge is where they come out.
    laboratorio = function(i, list, _)
        for _, p in list do
            local x, _, z = at(p)
            local nx, nz = ground(i, -z, x - M.LIST[i].x)
            mark(i, "giro", 1.5, x, z, 0, 0, p)
            mark(i, "scarica", 2.9, M.LIST[i].x + nx, nz, 3.6, 5)
        end
    end,
    basoalth = function(i, list, _)
        local x, _, z = at(list[math.random(#list)])
        mark(i, "pugno", 1.9, x, z, 7, 8)
    end,
    isole = function(i, _, _)
        local a = math.random() * math.pi * 2
        mark(i, "raffica", 1.7, M.LIST[i].x, 0, 0, 2, 0, math.cos(a), math.sin(a))
    end,
}
local function strikes(i: number)
    local w, list, hard = worlds[i], there(i), count()
    w.next = T + math.max(2.6, 6 - 0.55 * hard) * (0.85 + math.random() * 0.3) * (if F.slow(i) then 1.8 else 1)
    if #list == 0 then return end
    local kinds = {}
    local spared = if OWN[i] then OWN[i].spares else nil
    for k = 1, N do if closed[k] and not (spared and spared[id(k)]) then table.insert(kinds, id(k)) end end
    -- Its own blow and one of the others', in turn.
    w.own = not w.own or #kinds == 0
    local kind = if w.own then id(i) else kinds[math.random(#kinds)]
    local special = if w.own and OWN[i] then OWN[i].blow else nil
    tells(i, "colpo\t" .. TITLE[if special then OWN[i].title or "schegge" else kind])
    sound(i, "avviso")
    if special then
        special(list, hard, function(what, delay, x, z, r, hurt, high) mark(i, what, delay, x, z, r, hurt, 0, high, 0) end)
        return
    end
    BLOWS[kind](i, list, hard)
    -- Five seconds of it in the air: the same again on one's feet before the next.
    if kind == "cimitero" then w.next += 4.5 end
end
local function lands(b: Blow)
    local X = M.LIST[b.i].x
    if b.kind == "giro" then
        local x, y, z = core.player_pos(b.p)
        if x == nil or y == nil or z == nil or M.where(x) ~= b.i then return end
        local lx, ly, lz = core.player_look(b.p)
        local nx, nz = ground(b.i, -z, x - X)
        core.player_place(b.p, X + nx, math.max(y, L.G + 1.1), nz, -lz, ly, lx or -1)
        return
    end
    for _, p in there(b.i) do
        local x, y, z = at(p)
        if b.kind == "raffica" then
            -- Behind something as high as a man, the wind goes by.
            if y < L.G + 1.6 and core.raycast(x, L.G + 1.9, z, -b.dx, 0, -b.dz, 4) then continue end
            pushes(p, b.dx * 14, 5, b.dz * 14, 1.2)
            hurts(p, b.hurt)
            continue
        end
        if y > L.G + 9 then continue end
        local dx, dz = x - b.x, z - b.z
        if b.kind == "serpente" then
            if math.abs(dx * b.dz - dz * b.dx) < b.r + 0.3 and y < L.G + 4.5 then
                pushes(p, b.dx * 9, 6, b.dz * 9, 0.8)
                hurts(p, b.hurt)
            end
            continue
        end
        local d = math.sqrt(dx * dx + dz * dz)
        if d > b.r + 0.3 then continue end
        if b.kind == "torre" then pushes(p, 0, 11, 0, 0.8)
        elseif b.kind == "pugno" then pushes(p, dx / math.max(d, 0.5) * 11, 7, dz / math.max(d, 0.5) * 11, 0.9) end
        hurts(p, b.hurt)
    end
    if b.kind == "lava" then
        b.t = T + 5
        table.insert(pools, b)
    end
    -- What comes down hard leaves a splinter to throw back.
    -- Not where the hands are busy with something else.
    local busy = OWN[b.i] ~= nil and OWN[b.i].busy == true
    if not busy and (b.kind == "pugno" or b.kind == "scheggia" or (b.kind == "torre" and math.random() < 0.3)) then E.leaves(b.i, b.x, b.z) end
    sound(b.i, if b.kind == "torre" or b.kind == "serpente" or b.kind == "pugno" then "botto" else "ferita")
end

-- ------------------------------------------------ its notches
local HELP: { [string]: string } = {
    secca = "Vela: «Un dito di meno! Morsalto, bordata: da adesso spariamo dentro tutti gli altri mondi!»",
    cripta = "Bruno: «Bum. Vi ho aperto delle porte: da un mondo all'altro senza tornare all'anello.»",
    cimitero = "Lisandra: «La gabbia la tengo aperta io. Voi pensate al nocciolo.»",
    wasteland = "Tobia: «Una mia copia per ognuno. Prende lei il primo colpo.»",
    laboratorio = "Dado: «Se cadete vi rimonto. Per una volta tocca a me.»",
    basoalth = "Un soldato: «Rossi e blu, stesso bersaglio! Dove non ci siete voi, ci siamo noi.»",
    isole = "La Manta plana sotto i mondi rimasti: chi cade nel vuoto, lo riprende lei.",
}
-- The seven are shut: that long, and whoever is on the ring is in the belly.
local swallow = 0.0
local rises = 0.0                           -- when the tallest comes out, with somebody on the ring
function B.swallows(secs: number) swallow = T + secs end
-- It is over: home, where there are chairs out.
H.finished = function()
    for _, p in core.players() do
        if core.room() == "" or not core.room_send(p, "") then away(p, "La Soglia è vuota. Non c'è più niente, qui, che guardi.") end
    end
end
V.finished = function()
    for _, p in core.players() do
        local x = core.player_pos(p)
        if x and V.inside(x) then away(p, "Nina: «Capitano! Ne è uscito uno in più. Quello più alto... chi è?»") end
    end
    core.net.send(0, "tacca\t0\t1")
    core.net.send(0, "passato\t1")
    rises = T + 7
    for k = 0, N do sound(k, if k == 0 then "ruggito" else "campana") end
end
function B.closes(i: number)
    if closed[i] then return end
    closed[i] = true
    H.closed(i)
    worlds[i].gone = T + 5
    core.log(`soglia: {id(i)} chiuso, {count()} su {N}`)
    worlds[i].bare = 0
    for k = #blows, 1, -1 do if blows[k].i == i then table.remove(blows, k) end end
    E.clears(i)
    if OWN[i] then OWN[i].closed() end
    saves()
    core.net.send(0, state(i))
    core.net.send(0, string.format("tacca\t%d\t%d", i, M.NOTCHES - count()))
    if count() == N then B.swallows(9) end
    core.net.send(0, "dice\t" .. HELP[id(i)])
    for k = 0, N do sound(k, if k == i then "ruggito" else "campana") end
end
function B.bares(i: number)
    local w = worlds[i]
    if closed[i] or w.bare > 0 then return end
    goes(i, M.LIST[i].open)
    w.bare = T + M.CHANGE + math.max(6, WINDOW - 0.5 * count()) + (if did("cimitero") then 3 else 0) + (if OWN[i] then OWN[i].longer or 0 else 0)
    w.took = 0
    core.net.send(0, state(i))
    if OWN[i] then OWN[i].opened() end
    tells(i, "scoperto")
    sound(i, "nocciolo")
end
local function hides(i: number)
    local w = worlds[i]
    -- An act is over: before the next, the cut slips.
    if OWN[i] and w.took >= OWN[i].PER then F.soon(i, OWN[i].late) end
    w.bare, w.cracks = 0, 0
    goes(i, M.LIST[i].shut)
    if OWN[i] then OWN[i].hidden() end
    core.net.send(0, state(i))
end
local function cracks(i: number, n: number)
    local w = worlds[i]
    if closed[i] or w.bare > 0 then return end
    if OWN[i] then
        OWN[i].cracks(n)
        return
    end
    w.cracks += n
    if w.cracks >= need() then B.bares(i) end
end
-- Hits on the core, when it is bare.
local function core_hit(i: number, n: number)
    local w = worlds[i]
    if closed[i] or w.bare <= 0 or n <= 0 then return end
    w.core += n
    w.took += n
    if w.core >= M.CORE then B.closes(i)
    elseif w.took >= (if OWN[i] then OWN[i].PER elseif did("cripta") then 4 else AT_ONCE) then hides(i)
    else core.net.send(0, state(i)) end
end
local BATTLE = {
    there = there, tells = tells, sound = sound, hurts = hurts, ground = ground, cracks = cracks, core = core_hit,
    bare = function(i: number): boolean return worlds[i].bare > 0 end,
    -- It does not close for that long yet, unless it has had enough.
    holds = function(i: number, secs: number)
        local w = worlds[i]
        if w.bare <= 0 or w.bare >= T + secs then return end
        w.bare = T + secs
        core.net.send(0, state(i))
    end,
    still = function(i: number): boolean return OWN[i] ~= nil and OWN[i].still == true end,
    -- Up, or just down again: nobody to strike.
    floats = function(p: number): boolean
        local q = player(p)
        return q.floats > 0 or T < q.down + 1.6
    end,
    open = function(i: number): boolean return not closed[i] end,
    lure = function(i: number): (number?, number?)
        if OWN[i] then return OWN[i].lure() end
        return nil, nil
    end,
    caught = function(i: number) if OWN[i] then OWN[i].caught() end end,
    waits = function(i: number, secs: number) worlds[i].next = math.max(worlds[i].next, T + secs) end,
    moves = E.moves, alone = E.away,
    bares = B.bares, count = count,
    points = function(i: number): number return worlds[i].core end,
}
-- What a player's look meets: which part of the body (0 none) or which echo, and how far.
type Aim = { i: number, x: number, y: number, z: number, dx: number, dy: number, dz: number, far: number, got: number, echo: number?, stopped: boolean }
local function aims(p: number): Aim?
    local x, y, z = core.player_pos(p)
    local dx, dy, dz = core.player_look(p)
    if x == nil or y == nil or z == nil or dx == nil then return nil end
    y += 1.62
    local i = M.where(x)
    local far = 130
    local _, _, _, wall = core.raycast(x, y, z, dx, dy, dz, far)
    if wall then far = wall end
    local got, echo, stopped = 0, nil, false
    if i > 0 and not closed[i] then
        local bx, by, bz, s, yaw = M.body(i, worlds[i], T)
        local along
        local c, n = math.cos(yaw), math.sin(yaw)
        local ox, oz = x - bx, z - bz
        got, along = C.hits(M.cut(i, worlds[i], T), (ox * c - oz * n) / s, (y - by) / s - C.N / 2, (ox * n + oz * c) / s, dx * c - dz * n, dy, dx * n + dz * c, far / s)
        if got > 0 then far = along * s end
        echo, far = E.along(i, x, y, z, dx, dy, dz, far)
        local o = OWN[i]
        if o and o.along then
            local other, near = o.along(x, y, z, dx, dy, dz, far)
            if other then echo, far = other, near end
        end
        if echo then got = 0 end
        if got == C.CORE and o and o.reaches and not o.reaches(x, y, z) then got, stopped = 0, true end
    end
    if H.on() then
        local other, near = H.along(x, y, z, dx, dy, dz, far)
        if other then echo, far, got, stopped = other, near, 0, false end
    end
    if F.inside(x) then
        local other, near = F.along(x, y, z, dx, dy, dz, far)
        if other then echo, far, got, stopped = other, near, 0, false end
    end
    return { i = i, x = x, y = y, z = z, dx = dx, dy = dy, dz = dz, far = far, got = got, echo = echo, stopped = stopped }
end
function B.shoots(p: number)
    local q = player(p)
    if T < q.cool then return end
    local px = core.player_pos(p)
    if px and F.inside(px) and F.fires(p) then
        q.cool = T + EVERY - 0.03
        return
    end
    local a = aims(p)
    if a == nil then return end
    local o = OWN[a.i]
    if core.held_item(p) ~= B.GUN and not (o and o.armed and o.armed(p)) then return end
    q.cool = T + EVERY - 0.03
    if a.stopped then tells(a.i, string.format("fermato\t%.1f\t%.1f\t%.1f", a.x + a.dx * a.far * 0.6, a.y + a.dy * a.far * 0.6, a.z + a.dz * a.far * 0.6)) end
    if a.echo then E.hits(a.echo, if E.mine(a.echo) then 2 else 7, a.x, a.z)
    elseif a.got == C.CORE then core_hit(a.i, 1)
    elseif a.got > 0 then cracks(a.i, if a.got == C.SEAM then 3 else 1)
    elseif o and o.struck then o.struck(a.x + a.dx * a.far, a.y + a.dy * a.far, a.z + a.dz * a.far, false) end
    core.play_sound("soglia:colpo", a.x, a.y, a.z)
    tells(a.i, string.format("sparo\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%d", a.x, a.y - 0.37, a.z, a.x + a.dx * a.far, a.y + a.dy * a.far, a.z + a.dz * a.far,
        if a.got == C.CORE then 2 elseif a.got == C.SEAM then 3 elseif a.got > 0 or a.echo then 1 else 0))
end
-- A blade, or a fist, on the core itself: for whoever has got next to it.
function B.strikes(p: number)
    local q = player(p)
    if T < q.cool then return end
    local a = aims(p)
    if a == nil or a.far > 5.5 then return end
    local o = OWN[a.i]
    if a.got == 0 and a.echo == nil and o and o.struck and o.struck(a.x + a.dx * a.far, a.y + a.dy * a.far, a.z + a.dz * a.far, true) then
        q.cool = T + 0.45
        sound(a.i, "ferita")
        return
    end
    if a.got ~= C.CORE then return end
    q.cool = T + 0.45
    core_hit(a.i, 1)
    tells(a.i, string.format("sparo\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t2", a.x + a.dx * a.far * 0.9, a.y + a.dy * a.far * 0.9, a.z + a.dz * a.far * 0.9, a.x + a.dx * a.far, a.y + a.dy * a.far, a.z + a.dz * a.far))
    sound(a.i, "ferita")
end
-- A splinter thrown: it goes where the look goes, and takes its time.
function B.throws(p: number)
    local q = player(p)
    if T < q.cool then return end
    local a = aims(p)
    if a == nil or a.i == 0 or closed[a.i] then return end
    local secs = math.max(0.12, a.far / 48)
    if not E.throws(p, a.i, secs, if a.got == C.CORE then 2 elseif a.got > 0 then 1 else 0, a.echo) then return end
    q.cool = T + 0.45
    core.play_sound("soglia:lancio", a.x, a.y, a.z)
    tells(a.i, string.format("lancio\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.2f\t%d", a.x, a.y - 0.32, a.z, a.x + a.dx * a.far, a.y + a.dy * a.far, a.z + a.dz * a.far, secs,
        if a.got == C.CORE then 2 elseif a.got > 0 or a.echo then 1 else 0))
end

function B.starts(text: string?)
    closed, worlds, blows, pools = {}, {}, {}, {}
    for i = 1, N do
        closed[i] = text ~= nil and string.sub(text, i, i) == "1"
        worlds[i] = fresh(i)
    end
    for i = 1, N do core.net.send(0, state(i)) end
end
-- Out of a splinter, and into the act that waited.
F.back = function(i: number, who: { number }, won: boolean, _: number)
    local w = worlds[i]
    if w then w.next, w.empty = T + (if won then 9 else 5), 0 end
    for _, p in who do
        core.net.send(p, "nero")
        core.heal(p, if won then 100 else 8)
        player(p).safe = T + 3
        if i == 0 or closed[i] then core.player_place(p, L.SPAWN.x, L.SPAWN.y, L.SPAWN.z, 0, 0.1, -1)
        else core.player_place(p, M.LIST[i].x + 0.5, L.G + 1.1, 23.5, 0, 0.1, -1) end
        core.net.send(p, if won then "dice\tIl taglio si richiude. Là dentro si muove più piano, per un po'." else "dice\tIl taglio si richiude. Non hai perso niente: solo tempo.")
    end
end
-- Whoever is in a world, onto splinter k now.
function B.slips(p: number, k: number)
    local x = core.player_pos(p)
    local i = if x then math.max(0, M.where(x)) else 0
    F.slips(i, if i > 0 then there(i) else { p }, k)
end
function B.resets()
    F.resets()
    E.clears()
    for _, o in OWN do o.resets() end
    B.starts(nil)
    V.resets()
    H.resets()
    swallow, rises = 0, 0
    saves()
    for _, p in core.players() do away(p, "La Morte: «Dall'inizio, allora. La clessidra non si offende.»") end
end
-- The seven shut and the belly behind one, with k of the tallest's tools gone (alto.luau).
function B.last(k: number)
    F.resets()
    for i = 1, N do
        if closed[i] then continue end
        closed[i] = true
        E.clears(i)
        if OWN[i] then OWN[i].closed() end
        core.net.send(0, state(i))
    end
    saves()
    blows, swallow, rises = {}, 0, 0
    core.storage_set("ventre", "9")
    H.resets()
    H.starts(k)
end
-- World i from its beginning, open again if it was shut, and whoever stood on the ring after them all gone.
function B.opens(i: number)
    if H.on() then H.resets() end
    if closed[i] then
        closed[i], worlds[i] = false, fresh(i)
        saves()
    end
    swallow, rises = 0, 0
    B.act(i, 1)
end
-- World i from the beginning of one of its acts (the crypt's three bombs).
function B.act(i: number, act: number)
    local w = worlds[i]
    if closed[i] then return end
    w.core, w.bare, w.cracks = (act - 1) * M.CORE // 3, 0, 0
    goes(i, M.LIST[i].shut)
    if OWN[i] then OWN[i].resets() end
    core.net.send(0, state(i))
end
-- Which cut stands in the middle of the ring: a further one for every notch.
function B.ring(): number return if H.empty() then 0 elseif count() == N then (if V.done() then 4 else 6) else math.min(6, count() + 1) end

local sweep, turned = 0.0, false
local was_in: { [number]: number } = {}
function B.tick(dt: number)
    T += dt
    links()
    F.tick(T, dt)
    for _, p in core.players() do
        local x = core.player_pos(p)
        if x == nil then continue end
        local i = M.where(x)
        if was_in[p] == 0 and i > 0 and not closed[i] and not H.on() then F.enters(i, p) end
        was_in[p] = i
    end
    E.tick(T, BATTLE)
    V.tick(T, dt)
    if count() == N and V.done() and not H.done() and not H.on() and #there(0) > 0 then
        if rises == 0 then rises = T + 5 end
        if T > rises then
            rises = 0
            H.starts()
        end
    end
    H.tick(T, dt, BATTLE)
    O.tick(dt, not H.on() and not (count() == N and not H.done()))
    if count() == N and not V.done() then
        -- Whoever is on the ring, now or when they come back to it.
        local ring = {}
        for _, p in core.players() do
            local x = core.player_pos(p)
            if x and M.where(x) == 0 then table.insert(ring, p) end
        end
        if #ring > 0 then
            if swallow == 0 then B.swallows(6) end
            if not turned and T > swallow - 4 then
                turned = true
                for _, p in ring do
                    core.net.send(p, string.format("rovescia\t%.2f", swallow))
                    core.net.send(p, "dice\tLa soglia si rovescia come un guanto. Non c'è dove andare.")
                end
                sound(0, "ruggito")
            end
            if T > swallow then
                swallow, turned = 0, false
                V.takes(ring)
            end
        end
    end
    for _, o in OWN do o.tick(T, dt, BATTLE) end
    for k = #blows, 1, -1 do
        local b = blows[k]
        if T >= b.t then
            table.remove(blows, k)
            lands(b)
        end
    end
    for k = #pools, 1, -1 do
        local b = pools[k]
        if T > b.t or closed[b.i] then table.remove(pools, k) continue end
        for _, p in there(b.i) do
            local x, y, z = at(p)
            if y < L.G + 1.6 and (x - b.x) ^ 2 + (z - b.z) ^ 2 < b.r * b.r then hurts(p, 2) end
        end
    end
    local volley, held = false, did("basoalth")
    broad -= dt
    if broad <= 0 then broad, volley = 14, did("secca") end
    troops += dt
    local shot = held and troops > 1.5
    if troops > 1.5 then troops = 0 end
    for i = 1, N do
        local w = worlds[i]
        local list = there(i)
        if closed[i] then
            if T > w.gone and not H.on() then for _, p in list do away(p, if count() == N then "La Morte: «Ne restano due. Quelle non hanno una porta. Vi trovano loro.»" else "La Morte: «Questo non serve più a nessuno. Chiudo.»") end end
            continue
        end
        if w.bare > 0 then
            -- In the air nobody gets at the echo: the core waits for them.
            for _, p in list do
                if player(p).floats > 0 then
                    w.bare += dt
                    break
                end
            end
            if T > w.bare then hides(i) end
        end
        if #list > 0 then
            if w.empty > 0 then w.next, w.empty = T + 3.5, 0 end
            if B.on and T > w.next and not F.waits(i) then strikes(i) end
            if volley and w.bare == 0 then
                cracks(i, 9)
                tells(i, "bordata")
                sound(i, "cannonata")
            end
        elseif F.waits(i) then w.empty = 0
        else
            -- Left alone it mends, unless the soldiers hold it; a notch never comes back.
            w.empty += dt
            if w.empty > 25 and not held then
                w.cracks = math.max(0, w.cracks - 2 * dt)
                if w.empty > 40 and w.core > 0 then w.core, w.empty = w.core - 1, 30 end
            end
        end
        if shot then cracks(i, 1) end
    end
    for p, q in who do
        if q.floats > 0 and T > q.floats then
            q.floats, q.down = 0, T
            core.body_movement(p)
        end
    end
    sweep -= dt
    if sweep > 0 then return end
    sweep = 0.5
    core.net.send(0, string.format("ora\t%.2f", T))
    for i = 1, N do core.net.send(0, state(i)) end
    core.net.send(0, `passato\t{if V.done() then 1 else 0}`)
    core.net.send(0, `altofatto\t{if H.done() then 1 else 0}`)
    local now = {}
    for _, p in core.players() do now[p] = player(p) end
    who = now
end
-- Below the ground by enough: true if it has been seen to.
function B.falls(p: number, x: number, y: number): boolean
    if F.inside(x) then
        if y > L.G - 9 then return false end
        F.falls(p)
        return true
    end
    if V.inside(x) or y > L.G - OUT then return false end
    if H.on() then
        away(p, DEATH[math.random(#DEATH)])
        return true
    end
    local i = M.where(x)
    local q = player(p)
    if q.floats > 0 then
        q.floats = 0
        core.body_movement(p)
    end
    local o = OWN[i]
    if o and o.falls and not closed[i] and o.falls(p) then return true end
    if i > 0 and did("isole") and not closed[i] then
        core.player_place(p, M.LIST[i].x + 0.5, L.G + 1.2, 18, 0, 0.1, -1)
        q.safe = T + 2.5
        core.net.send(p, "dice\tLa Manta ti riprende al volo e ti riposa sul mondo.")
    else
        away(p, DEATH[math.random(#DEATH)])
    end
    return true
end
B.starts(core.storage_get("battaglia"))
return B
