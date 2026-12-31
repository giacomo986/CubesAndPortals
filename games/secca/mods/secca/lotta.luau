--!strict
-- The Lantern, Vela's sentinel, fought in three parts, each gone on with from
-- where it was left:
--
--   1 the light: the lighthouse's beam looks about the mist by itself, and turns to what it
--     hears: full sails, guns, a dash. Whoever stays in it sees the sea mark red, and wrecks
--     bite there; behind a wreck there is shade. Four shots break each of the three chains
--     that hold the lamp. The voices lie, Vela does not. The chains gone, it hangs there
--     dazed: one lies alongside its tail and throws the grapples
--   2 the boarding: on foot from its tail to its head, from one shade to the next;
--     crouching when it shakes; up the lighthouse, to put it out
--   3 the dark: it hunts by ear, and a ship at full sail is loud. Vela's scream shows
--     where it is and makes it open its mouth: there is its heart, for the guns. Hit there
--     it goes under, but it carries on over whoever is before it, and its tail comes down
--     where they are; then it is lost in the mist, and comes back from another side, with
--     shadows of itself on the others
--
-- Space: a dash, out of all of it for an instant, which is heard.
-- Nobody dies here: a ship that is sunk, or somebody thrown off, comes to in
-- the same part. The players' machines say where their ship is (nave.luau);
-- forma.luau has the Lantern's shape, mare.luau draws it.
local L = require("./layout")
local P = require("./pezzi")
local F = require("./forma")
local M = {}
local HITS, HEARTS = 4, 5                    -- shots for a chain; for the heart
local RANGE = 120              -- how far the guns carry; seconds between shots
local TEETH, EVERY = 1.6, 1.6                -- seconds between the red and the bite; and from one red to the next
local R_TEETH = 7                            -- hard over, or the sails down, and one is out of it in time
-- The beam: how long it has to have somebody in it before it goes after them, how fast it then turns (radians a second:
-- full sail across it is about as much), and how long it loses them for once they have been bitten.
local KNOWN, FOLLOWS, BLIND = 0.5, 0.2, 3
-- What it hears of, 0 to 1.5: how loud a thing has to be; and a sail faster than this is not quiet.
local HEARS, QUIET = 0.5, 7.5
-- A bite throws the gunner down: seconds before the guns answer again. Longer than the lamp is blind for, or being bitten
-- would be the moment to fire in peace, and running about shooting the quickest way through.
local STUNS = 5
local SLAP, R_SLAP = 1.8, 11                 -- its tail: seconds from the red to the blow, how wide
local TURNING = 1.05                         -- radians a second of the lamp, on its back
type Ship = { x: number, z: number, yaw: number, v: number, seen: number, loud: number, cool: number, safe: number, scream: number, check: number, lit: number, passed: boolean, told: number,
    dash: number, listen: number, times: number, hx: number, hz: number, ht: number, bit: number }
type Bite = { x: number, z: number, t: number }
type Shot = { t: number, chain: number }
type Fight = {
    p: number, part: number, does: string, t: number, dt: number, after: string, ships: { [number]: Ship }, pose: F.Pose, swing: number, mouth: number, heart: number,
    beam: number, down: number, bites: { Bite }, next: number, chains: { number }, shots: { Shot }, hearts: number,
    blind: number, voice: number, barks: number, shake: number, warned: boolean, around: number, wait: number, tx: number, tz: number, shown: number, sent: number, sea: number, drums: number, gx: number, gz: number,
    goal: number, rests: number, ear: number, late: number, earx: number, earz: number, eye: number, flank: number, slap: Bite?, slaps: number, tail: number,
}
local S: Fight? = nil
M.ended = function(_: number) end :: (number) -> ()

local function all(text: string) core.net.send(0, text) end
local function says(p: number, text: string) core.net.send(p, "grida\t" .. text) end
local function sound(name: string, x: number, y: number, z: number) core.play_sound("secca:" .. name, x, y, z) end
local function near(s: Fight, name: string)
    -- Heard aboard, wherever it comes from.
    for p, q in s.ships do
        if s.part == 2 then
            local x, y, z = core.player_pos(p)
            if x and y and z then sound(name, x, y + 2, z) end
        else sound(name, q.x, L.SEA + 6, q.z) end
    end
end
function M.on(): boolean return S ~= nil end
function M.over(): boolean return core.storage_get("lanterna") == "guida" end
local function part(): number return math.clamp(tonumber(core.storage_get("lanterna_parte")) or 1, 1, 3) end

local WALLS: { { x: number, y: number, z: number, r: number } } = {}
for _, w in L.WRECKS do table.insert(WALLS, { x = w.x, y = L.SEA + 4, z = w.z, r = L.SHADE }) end
local COVERS: { { x: number, y: number, z: number, r: number } } = {}
for _, c in L.COVER do
    local x, y, z = L.on(c.a, c.l, (L.back(c.a, c.l) or 15) + c.r * 0.6)
    table.insert(COVERS, { x = x, y = y, z = z, r = c.r })
end
local LAMP = { x = 0.0, y = 0.0, z = 0.0 }
LAMP.x, LAMP.y, LAMP.z = L.on(L.TOWER.a, 0, L.TOWER.top + 2.5)

-- True: Vela's. False: those of whom it has taken, which send the ship into the light.
local VOICES = {
    "Una voce: «Vela! Di qua! Vieni verso la luce, è casa!»",
    "Una voce: «Tutta a dritta, piccola. C'è il molo. Lo vedi, il molo?»",
    "Una voce: «Fermate la nave. Qui è sicuro. Fermatela, su.»",
    "Una voce: «Vela, sono io. Ho freddo. Avvicinati.»",
    "Una voce: «Ammaina, siamo arrivati! Siamo arrivati!»",
    "Una voce: «Esci da lì dietro. Fatti vedere. Quanto sei cresciuta?»",
}
M.VOICES = VOICES                           -- heard from the deck too, before (scene.luau)
local SAID: { [string]: { string } } = {
    vista = { "Vela: «Ci vede! Dietro una carcassa, presto!»", "Vela: «Fuori dalla luce! Il rosso morde!»", "Vela: «Gira! Metti un relitto fra noi e lei!»", "Vela: «Vira, a vele piene! Quel faro gira piano.»" },
    ombra = { "Vela: «Brava gente, qui dietro non arriva. Aspetta che passi.»", "Vela: «Zitti e fermi. Adesso gira dall'altra parte.»" },
    voci = { "Vela: «Non erano loro. Non erano loro. Avanti.»", "Vela: «Quella non è mia madre. Mia madre non mi ha mai detto di fermarmi.»", "Vela: «Se lo dice la nebbia, fate il contrario.»", "Vela: «Mio nonno non sapeva nemmeno che cos'è, la dritta.»" },
    botta = { "Vela: «Reggiti! La Morsalto ne ha prese di peggio.»", "Vela: «Quello era lo scafo. Lo scafo mi serve!»", "Vela: «Tappo, tura quel buco. No, non con il cappello!»", "Vela: «Ferro è a gambe all'aria! Al riparo, finché non si rialza!»" },
    catena = { "Vela: «Una di meno! Ferro, ricarica!»", "Vela: «Sentito come strillava? Ancora!»" },
    schiena = { "Vela: «Corri da un albero all'altro. Quando la luce passa, stai dietro qualcosa.»", "Vela: «Tutte queste navi. Qualcuno, a casa, le aspetta ancora.»", "Vela: «Non guardare giù. Io non guardo mai giù.»" },
    buio = { "Vela: «Piano. A vele piene ci sente fino a domani.»", "Vela: «Non la vedo. Ma lei adesso non vede noi. Siamo pari.»", "Vela: «Dimmi quando, e urlo. Era lei che chiamava me: stavolta la chiamo io.»" },
    sente = { "Vela: «Ci ha sentiti! Giù le vele, e via di qui!»", "Vela: «Zitti! Quando facciamo rumore si gira.»", "Vela: «Le vele piene cantano. Ammaina, che ci sente!»" },
    posto = { "Vela: «Ha capito da dove spariamo! Cambia posto!»", "Vela: «Due colpi e via! Mai tre dallo stesso posto!»" },
    pende = { "Vela: «Alla coda! Accosta alla coda, e piano!»", "Vela: «È stordita, non morta. Sbrighiamoci!»", "Vela: «I rampini sono pronti. Portaci alla coda!»" },
    coda = { "Vela: «La coda! Via dal rosso!»", "Vela: «Affonda, ma non da sola! Scansati!»", "Vela: «Attento alla coda! Scatta!»" },
    dove = { "Vela: «È sparita. Occhi aperti: torna da un'altra parte.»", "Vela: «La nebbia se l'è mangiata. Ascolta da dove torna.»" },
    ombre = { "Vela: «Quante sono?! No... una sola è vera. Se urlo, le altre spariscono!»", "Vela: «Sono ombre, tranne una! Dimmelo, e urlo!»" },
    cuore = { "Vela: «Quello è il suo cuore! Ancora!»", "Vela: «Le ha fatto male. Bene.»" },
}
local last: { [string]: number } = {}
local function barks(s: Fight, when: string)
    local lines = SAID[when]
    local n = math.random(#lines)
    if n == last[when] then n = n % #lines + 1 end
    last[when] = n
    s.barks = s.t + 8
    for p in s.ships do says(p, lines[n]) end
end

local function chains(s: Fight): number
    local n = 0
    for _, h in s.chains do if h >= HITS then n += 1 end end
    return n
end
local function tells(s: Fight)
    all(string.format("conto\t%d\t%d\t%d\t%d\t%d", s.part, s.chains[1], s.chains[2], s.chains[3], s.hearts))
end
local function dark(s: Fight, after: string)
    s.does, s.dt, s.after = "nero", 0, after
    all("nero")
end
-- A blow taken: never the last one.
local function hurts(s: Fight, p: number, n: number): boolean
    local q = s.ships[p]
    if q == nil or s.t < q.safe or s.does == "nero" or s.does == "muore" or s.does == "aggancia" then return false end
    q.safe = s.t + 1.4
    if s.part ~= 2 then n = P.blow(n) end
    core.net.send(p, "botta")
    if core.health(p) - n < 1 then
        core.heal(p, 100)
        if s.part == 2 then
            q.lit = 0
            says(p, "Vela: «Ti ho preso. Respira. Si riparte da qui.»")
            core.net.send(p, "nero")
            M.back(s, p)
        else
            for r in s.ships do core.heal(r, 100) end
            all("grida\tVela: «Pompe! Tutti alle pompe! Ci rialziamo.»")
            dark(s, "daccapo")
        end
        return true
    end
    core.damage(p, n)
    return true
end
function M.back(s: Fight, p: number)
    local q = s.ships[p]
    local a = L.CHECKS[q.check]
    local l = L.ASIDE[q.check]
    local x, y, z = L.on(a + 0.5, l, (L.back(a, l) or 20) + 0.1)
    core.player_place(p, x, y, z, 0, -0.05, -1)
    q.safe = s.t + 3
end

-- ------------------------------------------------ the parts
local function begins(s: Fight, n: number)
    s.part, s.does, s.dt, s.bites, s.shots, s.next, s.mouth, s.heart, s.swing = n, "va", 0, {}, {}, 4, 0.25, 0, 0
    s.voice, s.barks, s.shake, s.warned = 9, s.t + 6, 9, false
    s.ear, s.late, s.goal, s.rests, s.eye, s.slap, s.slaps, s.tail = 0, 0, 0, 2, 0, nil, 0, 0
    core.storage_set("lanterna_parte", tostring(n))
    local i = 0
    for p, q in s.ships do
        q.seen, q.lit, q.cool, q.scream, q.loud, q.safe, q.passed, q.check = 0, 0, 0, 0, 0, s.t + (if n == 2 then 9 else 3), false, 1
        q.dash, q.listen, q.times, q.ht, q.bit = 0, s.t + 2, 0, 0, 0
        if n == 2 then
            core.net.send(p, "piedi")
            M.back(s, p)
        else
            local t = math.pi * 0.5 + i * 0.35
            q.x, q.z, q.yaw, q.v = math.cos(t) * 135, math.sin(t) * 135, 0, 0
            q.yaw = math.atan2(q.x, q.z)
            if n == 1 and chains(s) == 3 then
                -- The chains were broken already: there is only its tail to come up to.
                q.x, q.z, q.yaw = -20 + i * 26, 110, 0
            end
            core.player_place(p, L.HOLD.x, L.HOLD.y, L.HOLD.z, 0, 0, -1)
            core.net.send(p, string.format("posa\t%.2f\t%.2f\t%.3f", q.x, q.z, q.yaw))
        end
        i += 1
    end
    if n == 1 then
        -- On their side, but looking elsewhere: the first chain is in range from the nearest wreck.
        s.pose = { x = 0, y = L.SEA + 7, z = 0, yaw = 2.5, pitch = 0 }
        s.beam, s.down, s.blind, s.goal = 0.9, 0.4, 0, 0.2
        if chains(s) == 3 then
            s.does, s.next = "pende", 5
            all("titolo\tL'abbordaggio")
        else
            all("titolo\tLa luce")
            all("grida\tVela: «Prendi il timone. Non sa dove siamo: finché andiamo piano ci cerca a caso. Ferro, mira alle catene!»")
        end
    elseif n == 2 then
        s.pose = { x = L.BACK.x, y = L.BACK.y, z = L.BACK.z, yaw = 0, pitch = 0 }
        s.beam, s.down = 0, 0.5
        all("titolo\tL'abbordaggio")
        all("grida\tVela: «Ci siamo sopra. Il faro è laggiù, sulla testa: arriviamoci, e spegniamolo!»")
    else
        s.pose = { x = 0, y = L.SEA + 5, z = 0, yaw = 0, pitch = 0 }
        s.does, s.around, s.wait, s.hearts = "gira", -math.pi / 2, 7, math.min(s.hearts, HEARTS - 1)
        all("titolo\tIl buio")
        all("grida\tVela: «Spento. Adesso ci cerca a orecchio. Vai piano, e quando la vuoi vedere dimmelo: urlo io.»")
    end
    all(string.format("parte\t%d\t%d", n, s.flank))
    tells(s)
end

function M.starts(p: number, n: number?)
    if S then M.stops() end
    local broken = { 0, 0, 0 }
    if n == nil then
        local i = 1
        for w in string.gmatch(core.storage_get("lanterna_catene") or "", "%d+") do
            broken[i] = if (tonumber(w) or 0) >= HITS then HITS else 0
            i += 1
            if i > 3 then break end
        end
    end
    local s: Fight = {
        p = p, part = 1, does = "nero", t = 0, dt = 0, after = "va", ships = {}, pose = { x = 0, y = L.SEA + 7, z = 0, yaw = 0, pitch = 0 }, swing = 0, mouth = 0, heart = 0,
        beam = 0, down = 0.35, bites = {}, next = 4, chains = broken, shots = {}, hearts = 0,
        blind = 0, voice = 9, barks = 6, shake = 9, warned = false, around = 0, wait = 9, tx = 0, tz = 0, shown = 0, sent = 0, sea = 0, drums = 0, gx = 0, gz = 0,
        goal = 0, rests = 0, ear = 0, late = 0, earx = 0, earz = 0, eye = 0, flank = 1, slap = nil, slaps = 0, tail = 0,
    }
    for _, q in core.players() do
        if core.player_pos(q) then
            s.ships[q] = { x = 0, z = 135, yaw = 0, v = 0, seen = 0, loud = 0, cool = 0, safe = 0, scream = 0, check = 1, lit = 0, passed = false, told = 0,
                           dash = 0, listen = 0, times = 0, hx = 0, hz = 0, ht = 0, bit = 0 }
            core.heal(q, 100)
        end
    end
    s.part = n or part()
    S = s
    dark(s, "comincia")
end
function M.stops()
    local s = S
    if s == nil then return end
    if s.sea ~= 0 then core.sound_loop_stop(s.sea) end
    if s.drums ~= 0 then core.sound_loop_stop(s.drums) end
    S = nil
    all("fine")
end

-- ------------------------------------------------ what it hears
-- Something loud where that ship is: the lamp turns there, or nearly. `sharp`: a gun or a dash, whose place it learns:
-- at the third from one place the wrecks bite there too, shade or no shade.
local function heard(s: Fight, p: number, q: Ship, sharp: boolean)
    if s.part ~= 1 or s.does ~= "va" then return end
    local o, out = math.random() * 2 * math.pi, math.random() * (if sharp then 5 else 13)
    s.earx, s.earz = q.x + math.cos(o) * out, q.z + math.sin(o) * out
    s.late = if s.ear <= 0 then 0.8 else math.min(s.late, 0.4)
    if s.ear <= 0 and s.eye == 0 then
        sound("ascolta", q.x, L.SEA + 8, q.z)
        if s.barks < s.t + 5 then barks(s, "sente") end
    end
    s.ear = 6
    all(string.format("sentito\t%d\t%.2f\t%.2f", p, q.x, q.z))
    if not sharp then return end
    if (q.x - q.hx) ^ 2 + (q.z - q.hz) ^ 2 < 13 * 13 and s.t - q.ht < 9 then q.times += 1 else q.times, q.hx, q.hz = 1, q.x, q.z end
    q.ht = s.t
    if q.times >= 3 and s.t > q.bit then
        q.bit = s.t + 3
        table.insert(s.bites, { x = q.x, z = q.z, t = TEETH + 0.3 })
        all(string.format("zanne\t%.2f\t%.2f\t%.2f\t%.2f", q.x, q.z, R_TEETH, TEETH + 0.3))
        sound("zanne_sotto", q.x, L.SEA + 3, q.z)
        if q.times == 3 then barks(s, "posto") end
    end
end
local function dashes(p: number, side: number)
    local s = S
    local q = if s then s.ships[p] else nil
    if s == nil or q == nil or s.part == 2 or s.does == "nero" or s.does == "muore" or s.does == "aggancia" or s.t < q.dash then return end
    q.dash = s.t + P.dash() - 0.3
    q.safe = math.max(q.safe, s.t + 0.6)
    q.loud += 0.45
    heard(s, p, q, true)
    sound("scatto", q.x, L.SEA + 5, q.z)
    all(string.format("scatto\t%d\t%.2f\t%.2f\t%.3f\t%d", p, q.x, q.z, q.yaw, math.clamp(side, -1, 1)))
end

-- ------------------------------------------------ the guns
local function first_chain(s: Fight): number?
    for i, h in s.chains do if h < HITS then return i end end
    return nil
end
local function fires(p: number)
    local s = S
    local q = if s then s.ships[p] else nil
    if s == nil or q == nil or s.part == 2 or s.does == "nero" or s.does == "muore" or s.does == "pende" or s.does == "aggancia" or s.t < q.cool then return end
    q.cool = s.t + P.reload()
    local sy = L.SEA + 3
    local hx, hz = -math.sin(q.yaw), -math.cos(q.yaw)
    local tx, ty, tz, what = q.x + hx * 80, L.SEA + 1.0, q.z + hz * 80, "acqua"
    if s.part == 1 then
        local x, y, z = F.tip(s.pose, s.swing)
        local i = first_chain(s)
        if i and (x - q.x) ^ 2 + (z - q.z) ^ 2 < RANGE * RANGE then
            if q.seen > 0.35 then
                if s.t > q.told then
                    q.told = s.t + 6
                    says(p, "Vela: «Con quella luce negli occhi Ferro non vede niente! Prima all'ombra.»")
                end
                tx, ty, tz = x + math.random() * 24 - 12, y + 6, z + math.random() * 24 - 12
            else
                tx, ty, tz, what = x, y - 3 - i, z, "catena"
                for k = 1, P.hits() do table.insert(s.shots, { t = 0.6 + 0.15 * k, chain = i }) end
            end
        elseif i and s.t > q.told then
            q.told = s.t + 6
            says(p, "Vela: «Troppo lontano. Avvicinati al faro, poi torna dietro.»")
        end
        q.loud += 0.9
        heard(s, p, q, true)
    else
        local x, y, z = F.spot(s.pose, F.HEART[1] + 16, F.HEART[2], F.HEART[3])
        local far = (x - q.x) ^ 2 + (z - q.z) ^ 2
        if s.heart > 0.5 and far < 100 * 100 then
            tx, ty, tz, what = x, y, z, "cuore"
            table.insert(s.shots, { t = 0.6, chain = 0 })
        elseif s.t > q.told then
            q.told = s.t + 7
            says(p, "Vela: «Al buio non si spara. Falla aprire, quella bocca: urlo io.»")
        end
        q.loud += 0.35
    end
    sound("cannonata", q.x, sy + 4, q.z)
    all(string.format("sparo\t%d\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%s", p, q.x, sy, q.z, tx, ty, tz, what))
end
local function screams(p: number)
    local s = S
    local q = if s then s.ships[p] else nil
    if s == nil or q == nil or s.part ~= 3 or s.does == "nero" or s.does == "muore" or s.t < q.scream then return end
    q.scream = s.t + P.breath()
    q.loud += 0.5
    s.shown = 3.6
    s.tx, s.tz = q.x, q.z
    sound("vela_urlo", q.x, L.SEA + 8, q.z)
    all(string.format("urlo\t%d\t%.2f\t%.2f", p, q.x, q.z))
    if s.does == "gira" then s.wait = math.min(s.wait, 1.2) end
end
local function lands(s: Fight, dt: number)
    for i = #s.shots, 1, -1 do
        local o = s.shots[i]
        o.t -= dt
        if o.t > 0 then continue end
        table.remove(s.shots, i)
        if o.chain == 0 then
            if s.does ~= "carica" then continue end
            s.hearts += 1
            all("cuore\t" .. s.hearts)
            near(s, "ruggito")
            tells(s)
            -- It is hit, and goes under: not quietly.
            s.does, s.dt, s.shown, s.slap, s.slaps, s.tail = "affonda", 0, 1.2, nil, 0, 0
            barks(s, "cuore")
            return
        end
        local h = s.chains[o.chain]
        if h >= HITS then
            local n = first_chain(s)
            if n == nil then continue end
            o.chain, h = n, s.chains[n]
        end
        s.chains[o.chain] = h + 1
        local x, y, z = F.tip(s.pose, s.swing)
        tells(s)
        if h + 1 == HITS then
            core.storage_set("lanterna_catene", table.concat({ tostring(s.chains[1]), tostring(s.chains[2]), tostring(s.chains[3]) }, " "))
            all("rompe\t" .. o.chain)
            near(s, "catena_rompe")
            near(s, "ruggito")
            if chains(s) == 3 then
                s.does, s.dt, s.next, s.bites = "pende", 0, 4, {}
                for r, o in s.ships do
                    if o.seen > 0 then core.net.send(r, "vista\t0") end
                    o.seen = 0
                end
                all("titolo\tL'abbordaggio")
                all("grida\tVela: «Il faro pende, la bestia è stordita! Accosta alla coda: le saltiamo addosso noi!»")
            else barks(s, "catena") end
        else sound("catena_colpo", x, y, z) end
    end
end

-- ------------------------------------------------ part one
-- Where it looks next, of itself: a wreck, or by it, not the one it has just looked at.
local function elsewhere(s: Fight, lx: number, lz: number): number
    for _ = 1, 8 do
        local w = L.WRECKS[math.random(#L.WRECKS)]
        local a = math.atan2(-(w.x - lx), -(w.z - lz)) + math.random() * 0.8 - 0.4
        if math.abs(F.off(s.beam, a)) > 0.6 then return a end
    end
    return s.beam + 2.2
end
local function light(s: Fight, dt: number)
    local lx, ly, lz = F.tip(s.pose, s.swing)
    ly -= F.LIGHT
    -- Whoever is nearest, for Vela's words alone: the lamp does not know of them.
    local best: Ship?, far = nil, math.huge
    for _, q in s.ships do
        local d = q.x * q.x + q.z * q.z
        if d < far then best, far = q, d end
    end
    if best == nil then return end
    local b = best :: Ship
    s.pose.y = L.SEA + 7 + math.sin(s.t * 0.5) * 0.8
    s.swing = math.sin(s.t * 0.31) * 0.22 + math.sin(s.t * 1.3) * 0.03 * chains(s)
    -- Its ear: a ship at full sail, and whatever is loud (fires, dashes).
    local loudest, noisy = 0.0, nil :: Ship?
    for p, q in s.ships do
        local sails = math.clamp((math.abs(q.v) - QUIET) / 5, 0, 1) * 0.75
        q.loud = math.clamp(q.loud + (sails - q.loud) * math.min(1, dt * 0.9), 0, 1.5)
        if q.loud > loudest then loudest, noisy = q.loud, q end
        if q.loud > HEARS and s.t > q.listen then
            q.listen = s.t + 1.6
            heard(s, p, q, false)
        end
    end
    local dx, dy, dz = F.beam(s.beam, s.down)
    local found: Ship? = nil
    local function on(q: Ship): boolean return F.lit(lx, ly, lz, dx, dy, dz, q.x, L.SEA + 4, q.z, WALLS) end
    for p, q in s.ships do
        local was = q.seen
        q.seen = math.clamp(q.seen + (if on(q) then dt * P.found() else -dt * 1.6), 0, 1.6)
        if on(q) then found = q end
        if was <= 0.05 and q.seen > 0.05 then core.net.send(p, "vista\t1") sound("faro_trova", q.x, L.SEA + 6, q.z)
        elseif was > 0.05 and q.seen <= 0.05 then core.net.send(p, "vista\t0") end
        if q.seen > 0.9 and s.barks < s.t then barks(s, "vista") end
    end
    s.blind = math.max(0, s.blind - dt)
    -- 0: it looks about. 1: it has heard something, or lost somebody, and looks there. 2: it sees them, and stays on them.
    local eye, flat = 0, 95.0
    if found and found.seen >= KNOWN and s.blind <= 0 then
        eye = 2
        s.earx, s.earz, s.ear, s.late = found.x, found.z, 4, 0
        flat = math.sqrt((found.x - lx) ^ 2 + (found.z - lz) ^ 2)
        s.beam = F.turned(s.beam, math.atan2(-(found.x - lx), -(found.z - lz)), FOLLOWS * dt)
    elseif s.ear > 0 and s.blind <= 0 then
        eye = 1
        s.late -= dt
        if s.late <= 0 then
            s.ear -= dt
            -- As long as the noise lasts the place it hears goes with the ship: at full sail one does not outrun it. Quiet
            -- again, it is left with the last place it heard.
            if noisy and loudest > HEARS then
                local k = math.min(1, dt * 2.5)
                s.earx += (noisy.x - s.earx) * k
                s.earz += (noisy.z - s.earz) * k
            end
            flat = math.sqrt((s.earx - lx) ^ 2 + (s.earz - lz) ^ 2)
            s.beam = F.turned(s.beam, math.atan2(-(s.earx - lx), -(s.earz - lz)) + math.sin(s.t * 1.5) * (0.26 - 0.18 * math.min(loudest, 1)), (0.6 + math.min(loudest, 1.2)) * dt)   -- the louder, the quicker
            -- Nothing there: it goes and looks elsewhere.
            if s.ear <= 0 then s.goal, s.rests = elsewhere(s, lx, lz), 0.3 end
        end
    elseif math.abs(F.off(s.beam, s.goal)) < 0.03 then
        s.rests -= dt
        s.beam += math.sin(s.t * 2) * 0.03 * dt
        if s.rests <= 0 then s.goal, s.rests = elsewhere(s, lx, lz), 0.5 + math.random() * 1.2 end
    else s.beam = F.turned(s.beam, s.goal, 0.36 * dt) end
    if eye ~= s.eye then
        s.eye = eye
        all("occhio\t" .. eye)
    end
    -- Its body comes round after its lamp, slowly, and faster with each chain gone.
    s.pose.yaw = F.turned(s.pose.yaw, s.beam, (0.10 + chains(s) * 0.02) * dt)
    s.down += (math.clamp(math.atan2(ly - L.SEA - 3, math.max(flat, 20)), 0.15, 0.9) - s.down) * math.min(1, dt * 1.5)
    -- The wrecks bite where it looks.
    s.next -= dt
    if s.next <= 0 then
        for p, o in s.ships do
            if o.seen < 0.85 then continue end
            s.next = EVERY
            local a = TEETH * math.max(o.v, 0) * 0.9
            local x, z = o.x - math.sin(o.yaw) * a, o.z - math.cos(o.yaw) * a
            table.insert(s.bites, { x = x, z = z, t = TEETH })
            all(string.format("zanne\t%.2f\t%.2f\t%.2f\t%.2f", x, z, R_TEETH, TEETH))
            sound("zanne_sotto", x, L.SEA + 3, z)
        end
    end
    for i = #s.bites, 1, -1 do
        local o = s.bites[i]
        o.t -= dt
        if o.t > 0 then continue end
        table.remove(s.bites, i)
        sound("zanne", o.x, L.SEA + 4, o.z)
        for p, r in s.ships do
            if (r.x - o.x) ^ 2 + (r.z - o.z) ^ 2 < R_TEETH * R_TEETH and hurts(s, p, 3) then
                sound("scafo", r.x, L.SEA + 4, r.z)
                if s.part ~= 1 or s.does == "nero" then return end
                r.cool = math.max(r.cool, s.t + STUNS)
                core.net.send(p, "cannoni\t" .. STUNS)
                -- The splash hides them: it looks elsewhere, and has to find them again.
                s.blind, s.ear, s.goal, s.rests = BLIND, 0, elsewhere(s, lx, lz), 0.3
                if math.random() < 0.6 then barks(s, "botta") end
            end
        end
    end
    -- Against it, or a wreck, one is hurt and pushed (nave.luau pushes).
    for p, r in s.ships do
        local ahead = -(r.x * math.sin(s.pose.yaw) + r.z * math.cos(s.pose.yaw))
        local aside = r.x * math.cos(s.pose.yaw) - r.z * math.sin(s.pose.yaw)
        if (ahead / 62) ^ 2 + (aside / 27) ^ 2 < 1 and hurts(s, p, 3) then
            sound("scafo", r.x, L.SEA + 4, r.z)
            says(p, "Vela: «Non addosso! Quella è la bocca di una bestia, non un porto!»")
        end
    end
    s.voice -= dt
    if s.voice <= 0 then
        s.voice = 15 + math.random() * 6
        near(s, "voce")
        local text = VOICES[math.random(#VOICES)]
        for p in s.ships do core.net.send(p, "voce\t" .. text) end
        s.barks = s.t + 4.5
        s.gx = 1
    elseif s.barks < s.t then
        if s.gx == 1 then
            s.gx = 0
            barks(s, "voci")
        elseif b.seen <= 0 and F.shaded(lx, ly, lz, b.x, L.SEA + 4, b.z, WALLS) then
            barks(s, "ombra")
            s.barks = s.t + 14
        end
    end
end

-- The chains gone, it hangs there: the lamp swings about and sees nothing, and what it is made of thrashes. One goes
-- alongside its tail, slowly, and throws the grapples (boards).
local function hangs(s: Fight, dt: number)
    local c = s.pose
    s.swing += (math.sin(s.t * 1.7) * 0.5 - s.swing) * math.min(1, dt * 3)
    s.beam = c.yaw + s.swing * 2 + math.sin(s.t * 0.9) * 0.8
    s.down = 0.6 + 0.3 * math.sin(s.t * 2.1)
    s.mouth += (0.55 + 0.35 * math.sin(s.t * 1.3) - s.mouth) * math.min(1, dt * 2)
    c.y += (L.SEA + 1 + math.sin(s.t * 0.8) * 0.5 - c.y) * math.min(1, dt * 0.8)
    c.yaw += math.sin(s.t * 0.35) * 0.02 * dt
    s.next -= dt
    if s.next <= 0 then
        s.next = 4.5
        for _, q in s.ships do
            -- Not on whoever is there already: that is the way, and is not to be taken from them.
            local there = false
            for _, side in { 1, -1 } do
                local x, z = F.board(c, side)
                if (q.x - x) ^ 2 + (q.z - z) ^ 2 < 15 * 15 then there = true end
            end
            if there then continue end
            local a = TEETH * math.max(q.v, 0) * 0.9
            local x, z = q.x - math.sin(q.yaw) * a, q.z - math.cos(q.yaw) * a
            table.insert(s.bites, { x = x, z = z, t = TEETH })
            all(string.format("zanne\t%.2f\t%.2f\t%.2f\t%.2f", x, z, R_TEETH, TEETH))
            sound("zanne_sotto", x, L.SEA + 3, z)
        end
    end
    for i = #s.bites, 1, -1 do
        local o = s.bites[i]
        o.t -= dt
        if o.t > 0 then continue end
        table.remove(s.bites, i)
        sound("zanne", o.x, L.SEA + 4, o.z)
        for p, r in s.ships do
            if (r.x - o.x) ^ 2 + (r.z - o.z) ^ 2 < R_TEETH * R_TEETH and hurts(s, p, 3) then
                sound("scafo", r.x, L.SEA + 4, r.z)
                if s.does == "nero" then return end
            end
        end
    end
    if s.barks < s.t then
        barks(s, "pende")
        s.barks = s.t + 12
    end
end
local function boards(p: number)
    local s = S
    local q = if s then s.ships[p] else nil
    if s == nil or q == nil or s.does ~= "pende" then return end
    for _, side in { 1, -1 } do
        local x, z = F.board(s.pose, side)
        if (q.x - x) ^ 2 + (q.z - z) ^ 2 < (F.NEAR + 1.5) ^ 2 and math.abs(q.v) < 7 then
            s.does, s.dt, s.flank, s.bites = "aggancia", 0, side, {}
            all(string.format("aggancia\t%d\t%d", p, side))
            for _, r in s.ships do sound("rampini", r.x, L.SEA + 6, r.z) end
            for r in s.ships do says(r, "Vela: «Rampini fuori! Tira! Adesso siamo noi che abbordiamo lei!»") end
            return
        end
    end
end

-- ------------------------------------------------ part two
local function boarded(s: Fight, dt: number)
    s.beam = (s.beam + TURNING * dt) % (2 * math.pi)
    local first: number?, most = nil, -99
    for p, q in s.ships do
        local x, y, z = core.player_pos(p)
        if x == nil or y == nil or z == nil then continue end
        local a = L.BACK.z - z
        q.x, q.z = x, z
        if a > most then first, most = p, a end
        for i, c in L.CHECKS do if a > c and i > q.check then q.check = i end end
        if y < L.BACK.y + 1 or L.back(a, L.BACK.x - x) == nil and y < L.BACK.y + 5 then
            q.safe = 0
            core.net.send(p, "nero")
            says(p, "Vela: «Presa la cima! Ti tiro su. Non guardare giù, te l'avevo detto.»")
            hurts(s, p, 2)
            M.back(s, p)
            continue
        end
        -- The lamp goes by: in its light, in nobody's shade.
        local flat = math.sqrt((x - LAMP.x) ^ 2 + (z - LAMP.z) ^ 2)
        local up = y > L.BACK.y + L.TOWER.base + 2.5 and flat < 8
        local dx, dy, dz = F.beam(s.beam, math.atan2(LAMP.y - y - 1, math.max(flat, 1)))
        if not up and flat > 9 and F.lit(LAMP.x, LAMP.y, LAMP.z, dx, dy, dz, x, y + 1.0, z, COVERS) then
            q.lit += dt
            if q.lit > 0.16 and not q.passed then
                q.passed = true
                if hurts(s, p, 3) then
                    sound("scotta", x, y + 1, z)
                    core.player_launch(p, 0, 4, 9, 0.4)
                    if math.random() < 0.5 then says(p, "Vela: «Quando passa la luce, stai dietro qualcosa! Un albero, una carcassa, me!»") end
                end
            end
        elseif q.lit > 0 then
            q.lit = 0
            q.passed = false
        end
    end
    if first then
        local _, y = core.player_pos(first)
        local flat = math.sqrt((s.ships[first].x - LAMP.x) ^ 2 + (s.ships[first].z - LAMP.z) ^ 2)
        s.down = math.atan2(LAMP.y - (y or 0) - 1, math.max(flat, 1))
    end
    -- It shakes itself, and says so.
    s.shake -= dt
    if s.shake < 1.7 and not s.warned then
        s.warned = true
        all("scossa\t1.7")
        near(s, "scossa")
        for p in s.ships do says(p, "Vela: «Si scrolla! Giù, tieniti basso!»") end
    end
    if s.shake <= 0 then
        s.shake, s.warned = 11 + math.random() * 5, false
        all("scossa\t0")
        near(s, "scafo")
        local side = if math.random() < 0.5 then 1 else -1
        for p, q in s.ships do
            if core.player_crouching(p) then continue end
            -- On the planks round the lighthouse one stumbles: thrown off, it would be all the climb again.
            local _, y = core.player_pos(p)
            local high = (y or 0) > L.BACK.y + L.TOWER.base + 1.5 and (q.x - LAMP.x) ^ 2 + (q.z - LAMP.z) ^ 2 < 8 * 8
            if hurts(s, p, 1) then core.player_launch(p, (if high then 1.6 else 8.5) * side, if high then 3 else 6, if high then 0 else 2, 0.6) end
        end
    end
    if s.barks < s.t then
        barks(s, "schiena")
        s.barks = s.t + 13
    end
end
local function puts_out(p: number)
    local s = S
    if s == nil or s.part ~= 2 or s.does ~= "va" or s.ships[p] == nil then return end
    local x, y, z = core.player_pos(p)
    if x == nil or y == nil or z == nil then return end
    if y < L.BACK.y + L.TOWER.top - 1.5 or (x - LAMP.x) ^ 2 + (z - LAMP.z) ^ 2 > 7 * 7 then return end
    s.does, s.dt = "spento", 0
    all("spento")
    near(s, "faro_spento")
    near(s, "ruggito")
    all("grida\tVela: «Spento... Non sento più nessuno. No, aspetta. Sento lei.»")
end

-- ------------------------------------------------ part three
local SPEED = 27
-- Whoever is before it is bitten, and thrown aside. True: somebody was.
local function runs_over(s: Fight, n: number): boolean
    local c = s.pose
    for p, o in s.ships do
        local ox, oz = o.x - c.x, o.z - c.z
        local a = -(ox * math.sin(c.yaw) + oz * math.cos(c.yaw))
        local b = ox * math.cos(c.yaw) - oz * math.sin(c.yaw)
        if a > -30 and a < 50 and math.abs(b) < 21 and hurts(s, p, n) then
            sound("morso", o.x, L.SEA + 5, o.z)
            if s.does ~= "nero" then
                core.net.send(p, string.format("spinta\t%.2f\t%.2f", math.cos(c.yaw) * (if b > 0 then 22 else -22), -math.sin(c.yaw) * (if b > 0 then 22 else -22)))
                barks(s, "botta")
            end
            return true
        end
    end
    return false
end
-- Lost in the mist. It comes back from another side, and once it has been hurt there are shadows of it on the others,
-- which are drawn as it is, turned round the ship by that much (mare.luau), and dissolve in a scream, or near.
local function lost(s: Fight, q: Ship, prey: number)
    local c = s.pose
    s.does, s.dt, s.wait = "gira", 0, 5.5 - s.hearts * 0.6
    s.around = math.atan2(c.z - q.z, c.x - q.x) + (if math.random() < 0.5 then 1 else -1) * (1.6 + math.random() * 1.3)
    c.x, c.z = q.x + math.cos(s.around) * 118, q.z + math.sin(s.around) * 118
    c.y, c.pitch, s.mouth, s.heart = L.SEA - 30, 0, 0.12, 0
    local n = math.clamp(s.hearts, 0, 3)
    local w = { "finti", tostring(prey) }
    -- The first where the prey looks as they go round, or nobody would see one; all well apart from each other and from it.
    local taken = { 0.0 }
    for i = 1, n do
        local best, most = 0.0, -1.0
        for try = 0, 7 do
            local o = if i == 1 and try < 4 then math.atan2(-math.cos(q.yaw), -math.sin(q.yaw)) - s.around - 0.7 + math.random() - 0.5 else math.random() * 2 * math.pi
            local least = 9.0
            for _, t in taken do least = math.min(least, math.abs((o - t + math.pi) % (2 * math.pi) - math.pi)) end
            if least > most and not (i == 1 and try >= 4 and most > 0.7) then best, most = o, least end
        end
        table.insert(taken, best)
        table.insert(w, string.format("%.2f", best))
    end
    all(table.concat(w, "\t"))
    barks(s, if n > 0 then "ombre" else "dove")
    s.voice = 17
end
local function hunts(s: Fight, dt: number)
    s.shown = math.max(0, s.shown - dt)
    local q = s.ships[s.p]
    local prey = s.p
    -- After the loudest.
    for p, o in s.ships do
        o.loud = math.clamp(o.loud + (math.clamp(math.abs(o.v) / 12, 0, 1) - o.loud) * math.min(1, dt * 0.8), 0, 1.5)
        if q == nil or o.loud > q.loud + 0.2 then q, prey = o, p end
    end
    if q == nil then return end
    s.p = prey
    local c = s.pose
    if s.does == "gira" then
        -- Round them in the dark, out of sight; the louder they are, the sooner it comes.
        s.around += 0.3 * dt
        local x, z = q.x + math.cos(s.around) * 118, q.z + math.sin(s.around) * 118
        local dx, dz = x - c.x, z - c.z
        local d = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
        local v = math.min(d * 1.5, 48)
        c.x, c.z = c.x + dx / d * v * dt, c.z + dz / d * v * dt
        c.yaw = F.turned(c.yaw, math.atan2(-(q.x - c.x), -(q.z - c.z)), 1.6 * dt)
        c.y += (L.SEA + 5 - c.y) * math.min(1, dt)
        c.pitch += (0 - c.pitch) * math.min(1, dt * 2)
        s.mouth += (0.12 - s.mouth) * math.min(1, dt * 2)
        s.heart = 0
        s.wait -= dt * (0.45 + q.loud * 1.1)
        if s.wait <= 0 and d < 25 then
            s.does, s.dt = "carica", 0
            s.next = 0
            all("carica")
            sound("arriva", q.x + (c.x - q.x) * 0.3, L.SEA + 5, q.z + (c.z - q.z) * 0.3)
            for p in s.ships do says(p, "Vela: «Arriva! Adesso, fammi urlare!»") end
        end
    elseif s.does == "carica" then
        local dx, dz = q.x - c.x, q.z - c.z
        local d = math.sqrt(dx * dx + dz * dz)
        local ahead = -(dx * math.sin(c.yaw) + dz * math.cos(c.yaw))
        if s.dt < 0.9 then return end
        -- Towards the noise, till it is near: then straight on. Screamed at, it comes slower, its mouth open.
        local hears = 0.10 + 0.22 * math.min(q.loud, 1)
        if d > 45 then c.yaw = F.turned(c.yaw, math.atan2(-dx, -dz), hears * dt) end
        local v = if s.shown > 0 then SPEED * 0.55 else SPEED
        c.x, c.z = c.x - math.sin(c.yaw) * v * dt, c.z - math.cos(c.yaw) * v * dt
        local open = s.shown > 0 and d < 110
        s.mouth += ((if open then 1 elseif d < 50 then 0.7 else 0.3) - s.mouth) * math.min(1, dt * 5)
        s.heart += ((if open then 1 else 0) - s.heart) * math.min(1, dt * 6)
        if runs_over(s, 4) then
            if s.does == "nero" then return end
            -- One bite, and down it goes: its body is long, and would have them twice.
            s.does, s.dt = "scarta", 1.2
            return
        end
        if ahead < -70 or s.dt > 16 then
            s.does, s.dt = "scarta", 1.2
        end
    elseif s.does == "affonda" then
        -- What it had in it still carries it on: whoever stays before it is run over.
        s.heart += (0 - s.heart) * math.min(1, dt * 2)
        s.mouth += (0.7 - s.mouth) * math.min(1, dt * 3)
        local over = if s.hearts >= HEARTS then 2 else 1
        local o = s.slap
        if s.dt < 1.1 then
            c.pitch += (-0.12 - c.pitch) * math.min(1, dt * 2)
            c.x, c.z = c.x - math.sin(c.yaw) * SPEED * 0.8 * dt, c.z - math.cos(c.yaw) * SPEED * 0.8 * dt
            runs_over(s, 3)
        elseif o == nil and s.slaps < over and s.tail <= 0 then
            -- And its tail comes up, over them.
            local a = SLAP * 0.7 * math.max(q.v, 0)
            local x, z = q.x - math.sin(q.yaw) * a, q.z - math.cos(q.yaw) * a
            s.slap = { x = x, z = z, t = SLAP }
            s.slaps += 1
            all(string.format("coda\t%.2f\t%.2f\t%.2f\t%.2f", x, z, R_SLAP, SLAP))
            near(s, "coda")
            if s.slaps == 1 then barks(s, "coda") end
        elseif o then
            o.t -= dt
            local dx, dz = o.x - c.x, o.z - c.z
            local d = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
            c.yaw = F.turned(c.yaw, math.atan2(dx, dz), 2.3 * dt)
            local v = math.clamp((d - 62) / math.max(o.t, 0.25), -26, 36)
            c.x, c.z = c.x + dx / d * v * dt, c.z + dz / d * v * dt
            c.y += (L.SEA - 5 - c.y) * math.min(1, dt * 2)
            c.pitch += ((if o.t > 0.25 then -0.55 else 0.06) - c.pitch) * math.min(1, dt * (if o.t > 0.25 then 2.6 else 11))
            if o.t <= 0 then
                s.slap, s.tail = nil, 1.1
                for p, r in s.ships do
                    sound("coda_batte", r.x + (o.x - r.x) * 0.4, L.SEA + 4, r.z + (o.z - r.z) * 0.4)
                    local ox, oz = r.x - o.x, r.z - o.z
                    local far = math.sqrt(ox * ox + oz * oz)
                    if far < R_SLAP and hurts(s, p, 4) then
                        sound("scafo", r.x, L.SEA + 4, r.z)
                        if s.does == "nero" then return end
                        far = math.max(far, 0.5)
                        core.net.send(p, string.format("spinta\t%.2f\t%.2f", ox / far * 24, oz / far * 24))
                        barks(s, "botta")
                    end
                end
            end
        else
            s.tail -= dt
            if s.slaps >= over then
                c.pitch += (-0.16 - c.pitch) * math.min(1, dt * 1.5)
                c.y -= 11 * dt * math.min(1, 1.2 - s.tail)
                if s.hearts >= HEARTS then
                    if s.tail <= 0.6 then
                        s.does, s.dt = "muore", 0
                        all("muore")
                        all("grida\tVela: «È finita. È finita davvero. Fermi i cannoni.»")
                    end
                elseif s.tail < -1.3 then lost(s, q, prey) end
            else c.pitch += (-0.3 - c.pitch) * math.min(1, dt * 2) end
        end
    elseif s.does == "scarta" then
        -- Down, and away.
        c.pitch += (-0.5 - c.pitch) * math.min(1, dt * 1.5)
        c.y -= 11 * dt * math.min(1, s.dt)
        c.x, c.z = c.x - math.sin(c.yaw) * 24 * dt, c.z - math.cos(c.yaw) * 24 * dt
        s.mouth += (0.5 - s.mouth) * math.min(1, dt * 3)
        s.heart += (0 - s.heart) * math.min(1, dt * 2)
        if s.dt > 4.2 then lost(s, q, prey) end
    end
    s.voice -= dt
    if s.voice <= 0 and s.does == "gira" then
        s.voice = 17
        barks(s, "buio")
    end
end

local function rests(s: Fight)
    core.storage_set("lanterna", "finita")
    core.storage_set("lanterna_parte", "")
    core.storage_set("lanterna_catene", "")
    local p = s.p
    local list = table.clone(s.ships)
    M.stops()
    local i = 0
    for q in list do
        core.heal(q, 100)
        core.net.send(q, "piedi")
        core.player_place(q, L.BACK.x - 1.6 - i % 2, L.BACK.y + L.old_deck() + 0.1, L.BACK.z - (L.OLD.a + 2) + i // 2, 0.3, 0, -1)
        i += 1
    end
    all("dopo")
    M.ended(p)
end
-- Back aboard, after the end.
function M.again(_: number) all("nero") end

local function moves(s: Fight, dt: number)
    s.t += dt
    s.dt += dt
    local anybody = false
    for p in s.ships do
        if core.player_pos(p) == nil then s.ships[p] = nil else
            anybody = true
            if s.ships[s.p] == nil then s.p = p end
        end
    end
    if not anybody then return M.stops() end
    lands(s, dt)
    if s.does == "nero" then
        if s.dt > 1.15 then
            if s.after == "finale" then return rests(s) end
            begins(s, if s.after == "schiena" then 2 elseif s.after == "buio" then 3 else s.part)
        end
    elseif s.does == "pende" then hangs(s, dt)
    elseif s.does == "aggancia" then
        if s.dt > 5.4 then dark(s, "schiena") end
    elseif s.does == "spento" then
        if s.dt > 3.4 then dark(s, "buio") end
    elseif s.does == "muore" then
        local c = s.pose
        s.mouth += (0.8 - s.mouth) * math.min(1, dt)
        s.heart = math.max(0, 1 - s.dt / 4)
        s.shown = 1
        c.pitch += (0.16 - c.pitch) * math.min(1, dt * 0.6)
        c.y -= 1.2 * dt
        if s.dt > 6 then dark(s, "finale") end
    elseif s.part == 1 then light(s, dt)
    elseif s.part == 2 then boarded(s, dt)
    else hunts(s, dt) end
    if S ~= s then return end
    -- What the players' machines need to draw it.
    s.sent -= dt
    if s.sent <= 0 then
        s.sent = 0.066
        local c = s.pose
        all(string.format("pesce\t%s\t%.2f\t%.2f\t%.2f\t%.3f\t%.3f\t%.3f\t%.2f\t%.2f\t%.3f\t%.3f\t%.2f", s.does, c.x, c.y, c.z, c.yaw, c.pitch, s.swing, s.mouth, s.heart, s.beam, s.down, s.shown))
        if s.part ~= 2 then
            for p, o in s.ships do core.net.send(p, string.format("rumore\t%.2f", o.loud)) end
            for p, q in s.ships do all(string.format("nave\t%d\t%.2f\t%.2f\t%.3f\t%.2f", p, q.x, q.z, q.yaw, q.v)) end
        end
    end
    -- What is heard under it all.
    local q = s.ships[s.p]
    local x, y, z = q.x, L.SEA + 4, q.z
    if s.part == 2 then y = L.BACK.y + 20 end
    if s.sea == 0 then s.sea = core.sound_loop("secca:mare", x, y, z, 90, 0.55) end
    if s.drums == 0 then s.drums = core.sound_loop("secca:tamburi", x, y, z, 90, 0.0) end
    core.sound_loop_move(s.sea, x, y, z)
    core.sound_loop_move(s.drums, x, y, z)
    core.sound_loop_gain(s.drums, if s.does == "muore" or s.does == "nero" then 0 elseif s.does == "gira" then 0.22 else 0.5)
    core.sound_loop_pitch(s.drums, if s.does == "carica" or s.does == "affonda" or s.does == "pende" then 1.25 else 1)
end

core.event.on("core:net_message", function(ev)
    local p = ev.player :: number
    local text = ev.text :: string
    if text == "fuoco" then return fires(p) elseif text == "urlo" then return screams(p) elseif text == "spegni" then return puts_out(p) elseif text == "rampini" then return boards(p) end
    local w = string.split(text, "\t")
    if w[1] == "scatto" then return dashes(p, tonumber(w[2]) or 0) end
    if w[1] ~= "nave" then return end
    local s = S
    local q = if s then s.ships[p] else nil
    local x, z, yaw, v = tonumber(w[2]), tonumber(w[3]), tonumber(w[4]), tonumber(w[5])
    if s == nil or q == nil or s.part == 2 or s.does == "nero" or s.does == "aggancia" then return end
    if x == nil or z == nil or yaw == nil or v == nil or x ~= x or z ~= z or yaw ~= yaw or v ~= v or x * x + z * z > 200 * 200 or math.abs(yaw) > 1000 then return end
    q.x, q.z, q.yaw, q.v = x, z, yaw, math.clamp(v, -6, 18)
end)
core.event.on("core:tick", function(ev)
    local s = S
    if s then moves(s, ev.dt) end
end)
core.event.on("core:died", function(ev)
    local s = S
    if s and s.ships[ev.player :: number] then core.heal(ev.player :: number, 100) end
end)

-- For trying it.
core.command("secca", "1 | abbordo | 2 | 3 | fine | capo | pezzo <scafo|cabina|prua|cannoni|motori|vele|tutti> <1-3> -- the Lantern from that part on (abbordo: its chains already broken); the ending; all of it over again; a part of the Morsalto at that level", "admin")
core.event.on("core:command", function(ev)
    if ev.name ~= "secca" then return end
    local p, what = ev.player :: number, ev.args :: string
    local part, level = string.match(what, "^pezzo (%a+) (%d)$")
    if part and level then
        P.set(part, tonumber(level) or 0)
        return
    end
    if what == "capo" or what == "1" or what == "2" or what == "3" or what == "abbordo" or what == "fine" then
        for _, k in { "lanterna", "lanterna_parte", "lanterna_catene" } do core.storage_set(k, "") end
        all("guida\t0")
    end
    if what == "capo" then M.stops()
    elseif what == "fine" then
        M.starts(p, 3)
        local s = S
        if s then dark(s, "finale") end
    elseif what == "abbordo" then
        core.storage_set("lanterna_catene", table.concat({ tostring(HITS), tostring(HITS), tostring(HITS) }, " "))
        M.starts(p)
    elseif tonumber(what) then M.starts(p, tonumber(what)) end
end)
-- Whoever comes in late.
local tell = 0.0
core.event.on("core:tick", function(ev)
    tell -= ev.dt
    if tell > 0 then return end
    tell = 3
    if M.over() then all("guida\t1") end
end)
-- What a trial reads.
function M.state(): Fight? return S end
return M
