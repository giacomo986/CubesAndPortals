--!strict
-- The Lantern, Vela's sentinel, fought in three parts, each gone on with from
-- where it was left:
--
--   1 the light: the lighthouse's beam sweeps the mist. Whoever stays in it sees the
--     sea mark red, and wrecks bite there; behind a wreck there is shade. Four shots
--     break each of the three chains that hold the lamp. The voices lie, Vela does not
--   2 the boarding: it has bitten the ship. On foot from its tail to its head, from one
--     shade to the next; crouching when it shakes; up the lighthouse, to put it out
--   3 the dark: it hunts by ear, and a ship at full sail is loud. Vela's scream shows
--     where it is and makes it open its mouth: there is its heart, for the guns
--
-- Nobody dies here: a ship that is sunk, or somebody thrown off, comes to in
-- the same part. The players' machines say where their ship is (nave.luau);
-- forma.luau has the Lantern's shape, mare.luau draws it.
local L = require("./layout")
local P = require("./pezzi")
local F = require("./forma")
local M = {}
local HITS, HEARTS = 4, 5                    -- shots for a chain; for the heart
local RANGE = 112              -- how far the guns carry; seconds between shots
local TEETH = 1.35                           -- seconds between the red and the bite
local R_TEETH = 8.5
local TURNING = 1.05                         -- radians a second of the lamp, on its back
type Ship = { x: number, z: number, yaw: number, v: number, seen: number, loud: number, cool: number, safe: number, scream: number, check: number, lit: number, passed: boolean, told: number }
type Bite = { x: number, z: number, t: number }
type Shot = { t: number, chain: number }
type Fight = {
    p: number, part: number, does: string, t: number, dt: number, after: string, ships: { [number]: Ship }, pose: F.Pose, swing: number, mouth: number, heart: number,
    beam: number, down: number, sweep: number, holds: number, bites: { Bite }, next: number, chains: { number }, shots: { Shot }, hearts: number,
    voice: number, barks: number, shake: number, warned: boolean, around: number, wait: number, tx: number, tz: number, shown: number, sent: number, sea: number, drums: number, gx: number, gz: number,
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
    vista = { "Vela: «Ci vede! Dietro una carcassa, presto!»", "Vela: «Fuori dalla luce! Il rosso morde!»", "Vela: «Gira! Metti un relitto fra noi e lei!»" },
    ombra = { "Vela: «Brava gente, qui dietro non arriva. Aspetta che passi.»", "Vela: «Zitti e fermi. Adesso gira dall'altra parte.»" },
    voci = { "Vela: «Non erano loro. Non erano loro. Avanti.»", "Vela: «Quella non è mia madre. Mia madre non mi ha mai detto di fermarmi.»", "Vela: «Se lo dice la nebbia, fate il contrario.»", "Vela: «Mio nonno non sapeva nemmeno che cos'è, la dritta.»" },
    botta = { "Vela: «Reggiti! La Morsalto ne ha prese di peggio.»", "Vela: «Quello era lo scafo. Lo scafo mi serve!»", "Vela: «Tappo, tura quel buco. No, non con il cappello!»" },
    catena = { "Vela: «Una di meno! Ferro, ricarica!»", "Vela: «Sentito come strillava? Ancora!»" },
    schiena = { "Vela: «Corri da un albero all'altro. Quando la luce passa, stai dietro qualcosa.»", "Vela: «Tutte queste navi. Qualcuno, a casa, le aspetta ancora.»", "Vela: «Non guardare giù. Io non guardo mai giù.»" },
    buio = { "Vela: «Piano. A vele piene ci sente fino a domani.»", "Vela: «Non la vedo. Ma lei adesso non vede noi. Siamo pari.»", "Vela: «Dimmi quando, e urlo. Era lei che chiamava me: stavolta la chiamo io.»" },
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
    if q == nil or s.t < q.safe or s.does == "nero" or s.does == "muore" then return false end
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
    local x, y, z = L.on(a + 0.5, 0.5, (L.back(a, 0) or 20) + 0.1)
    core.player_place(p, x, y, z, 0, -0.05, -1)
    q.safe = s.t + 3
end

-- ------------------------------------------------ the parts
local function begins(s: Fight, n: number)
    s.part, s.does, s.dt, s.bites, s.shots, s.next, s.mouth, s.heart, s.swing = n, "va", 0, {}, {}, 4, 0.25, 0, 0
    s.voice, s.barks, s.shake, s.warned = 9, s.t + 6, 9, false
    core.storage_set("lanterna_parte", tostring(n))
    local i = 0
    for p, q in s.ships do
        q.seen, q.lit, q.cool, q.scream, q.loud, q.safe, q.passed, q.check = 0, 0, 0, 0, 0, s.t + 3, false, 1
        if n == 2 then
            core.net.send(p, "piedi")
            M.back(s, p)
        else
            local t = math.pi * 0.5 + i * 0.35
            q.x, q.z, q.yaw, q.v = math.cos(t) * 135, math.sin(t) * 135, 0, 0
            q.yaw = math.atan2(q.x, q.z)
            core.player_place(p, L.HOLD.x, L.HOLD.y, L.HOLD.z, 0, 0, -1)
            core.net.send(p, string.format("posa\t%.2f\t%.2f\t%.3f", q.x, q.z, q.yaw))
        end
        i += 1
    end
    if n == 1 then
        s.pose = { x = 0, y = L.SEA + 7, z = 0, yaw = 0, pitch = 0 }
        s.beam, s.down, s.sweep, s.holds = 1.2, 0.35, 1, 0
        all("titolo\tLa luce")
        all("grida\tVela: «Prendi il timone. Dietro le carcasse la luce non arriva. Ferro, mira alle catene!»")
    elseif n == 2 then
        s.pose = { x = L.BACK.x, y = L.BACK.y, z = L.BACK.z, yaw = 0, pitch = 0 }
        s.beam, s.down = 0, 0.5
        all("titolo\tL'abbordaggio")
        all("grida\tVela: «Ha morso la nave e non la lascia. Le saliamo sulla schiena: fino al faro!»")
    else
        s.pose = { x = 0, y = L.SEA + 5, z = 0, yaw = 0, pitch = 0 }
        s.does, s.around, s.wait = "gira", -math.pi / 2, 7
        all("titolo\tIl buio")
        all("grida\tVela: «Spento. Adesso ci cerca a orecchio. Vai piano, e quando la vuoi vedere dimmelo: urlo io.»")
    end
    all("parte\t" .. n)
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
        beam = 0, down = 0.35, sweep = 1, holds = 0, bites = {}, next = 4, chains = broken, shots = {}, hearts = 0,
        voice = 9, barks = 6, shake = 9, warned = false, around = 0, wait = 9, tx = 0, tz = 0, shown = 0, sent = 0, sea = 0, drums = 0, gx = 0, gz = 0,
    }
    for _, q in core.players() do
        if core.player_pos(q) then
            s.ships[q] = { x = 0, z = 135, yaw = 0, v = 0, seen = 0, loud = 0, cool = 0, safe = 0, scream = 0, check = 1, lit = 0, passed = false, told = 0 }
            core.heal(q, 100)
        end
    end
    s.part = n or part()
    if s.part == 1 and chains(s) == 3 then s.chains = { 0, 0, 0 } end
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

-- ------------------------------------------------ the guns
local function first_chain(s: Fight): number?
    for i, h in s.chains do if h < HITS then return i end end
    return nil
end
local function fires(p: number)
    local s = S
    local q = if s then s.ships[p] else nil
    if s == nil or q == nil or s.part == 2 or s.does == "nero" or s.does == "muore" or s.does == "morde" or s.t < q.cool then return end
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
            if s.does == "gira" or s.does == "muore" then continue end
            s.hearts += 1
            all("cuore\t" .. s.hearts)
            near(s, "ruggito")
            tells(s)
            s.does, s.dt, s.shown = "scarta", 0, 0.6
            if s.hearts >= HEARTS then
                s.does, s.dt = "muore", 0
                all("muore")
                all("grida\tVela: «È finita. È finita davvero. Fermi i cannoni.»")
            else barks(s, "cuore") end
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
                s.does, s.dt = "morde", 0
                all("morde")
                all("grida\tVela: «Il faro pende! Viene verso di noi... Tenetevi!»")
            else barks(s, "catena") end
        else sound("catena_colpo", x, y, z) end
    end
end

-- ------------------------------------------------ part one
local function light(s: Fight, dt: number)
    local lx, ly, lz = F.tip(s.pose, s.swing)
    ly -= F.LIGHT
    -- It turns towards whoever is nearest; the arm swings slowly, and more with each chain gone.
    local best: Ship?, far = nil, math.huge
    for _, q in s.ships do
        local d = q.x * q.x + q.z * q.z
        if d < far then best, far = q, d end
    end
    if best == nil then return end
    local b = best :: Ship
    s.pose.yaw = F.turned(s.pose.yaw, math.atan2(-b.x, -b.z), (0.12 + chains(s) * 0.02) * dt)
    s.pose.y = L.SEA + 7 + math.sin(s.t * 0.5) * 0.8
    s.swing = math.sin(s.t * 0.31) * 0.22 + math.sin(s.t * 1.3) * 0.03 * chains(s)
    -- The beam: seeking, back and forth over the side they are on; found, it stays on them.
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
    local q = found or b
    local flat = math.sqrt((q.x - lx) ^ 2 + (q.z - lz) ^ 2)
    local want = math.atan2(-(q.x - lx), -(q.z - lz))
    local off = F.off(s.beam, want)
    if found then
        s.holds = 1.5
        s.beam = F.turned(s.beam, want, 0.42 * dt)
    elseif s.holds > 0 then
        -- Lost behind something: it looks at the place a while.
        s.holds -= dt
        s.beam += math.sin(s.t * 3) * 0.05 * dt
        if s.holds <= 0 then s.sweep = if math.random() < 0.5 then 1 else -1 end
    else
        s.beam += s.sweep * 0.34 * dt
        if off * s.sweep < -1.0 then s.sweep = -s.sweep end
    end
    s.down += (math.clamp(math.atan2(ly - L.SEA - 3, math.max(flat, 20)), 0.15, 0.9) - s.down) * math.min(1, dt * 1.5)
    -- The wrecks bite where it looks.
    s.next -= dt
    if s.next <= 0 then
        for p, o in s.ships do
            if o.seen < 0.85 then continue end
            s.next = 1.15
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
            if hurts(s, p, 1) then core.player_launch(p, 8.5 * side, 6, 2, 0.6) end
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
    for p, o in s.ships do core.net.send(p, string.format("rumore\t%.2f", o.loud)) end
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
        for p, o in s.ships do
            local ox, oz = o.x - c.x, o.z - c.z
            local a = -(ox * math.sin(c.yaw) + oz * math.cos(c.yaw))
            local b = ox * math.cos(c.yaw) - oz * math.sin(c.yaw)
            if a > -30 and a < 50 and math.abs(b) < 21 and hurts(s, p, 5) then
                sound("morso", o.x, L.SEA + 5, o.z)
                if s.does == "nero" then return end
                core.net.send(p, string.format("spinta\t%.2f\t%.2f", math.cos(c.yaw) * (if b > 0 then 22 else -22), -math.sin(c.yaw) * (if b > 0 then 22 else -22)))
                barks(s, "botta")
            end
        end
        if ahead < -70 or s.dt > 16 then
            s.does, s.dt = "scarta", 1.2
        end
    elseif s.does == "scarta" then
        -- Down, and away.
        c.pitch += (-0.5 - c.pitch) * math.min(1, dt * 1.5)
        c.y -= 11 * dt * math.min(1, s.dt)
        c.x, c.z = c.x - math.sin(c.yaw) * 24 * dt, c.z - math.cos(c.yaw) * 24 * dt
        s.mouth += (0.5 - s.mouth) * math.min(1, dt * 3)
        s.heart += (0 - s.heart) * math.min(1, dt * 2)
        if s.dt > 4.2 then
            s.does, s.dt, s.wait = "gira", 0, 5.5 - s.hearts * 0.6
            s.around = math.atan2(c.z - q.z, c.x - q.x)
            c.y, c.pitch = L.SEA - 30, 0
        end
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
    elseif s.does == "morde" then
        -- The lamp hanging by nothing much, it comes on with its mouth open.
        local q = s.ships[s.p]
        s.mouth += (1 - s.mouth) * math.min(1, dt * 2.5)
        s.swing = math.sin(s.dt * 5) * 0.5 * math.exp(-s.dt * 0.3)
        local c = s.pose
        c.yaw = F.turned(c.yaw, math.atan2(-(q.x - c.x), -(q.z - c.z)), 1.1 * dt)
        local d = math.sqrt((q.x - c.x) ^ 2 + (q.z - c.z) ^ 2)
        if d > 34 and s.dt > 0.8 then
            local v = math.min(46, 12 * s.dt)
            c.x, c.z = c.x - math.sin(c.yaw) * v * dt, c.z - math.cos(c.yaw) * v * dt
        end
        if s.dt > 1.2 and d <= 38 or s.dt > 6 then
            near(s, "morso")
            all("botta")
            dark(s, "schiena")
        end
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
    core.sound_loop_pitch(s.drums, if s.does == "carica" or s.does == "morde" then 1.25 else 1)
end

core.event.on("core:net_message", function(ev)
    local p = ev.player :: number
    local text = ev.text :: string
    if text == "fuoco" then return fires(p) elseif text == "urlo" then return screams(p) elseif text == "spegni" then return puts_out(p) end
    local w = string.split(text, "\t")
    if w[1] ~= "nave" then return end
    local s = S
    local q = if s then s.ships[p] else nil
    local x, z, yaw, v = tonumber(w[2]), tonumber(w[3]), tonumber(w[4]), tonumber(w[5])
    if s == nil or q == nil or s.part == 2 or s.does == "nero" then return end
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
core.command("secca", "1 | 2 | 3 | fine | capo | pezzo <scafo|cabina|prua|cannoni|motori|vele|tutti> <1-3> -- the Lantern from that part on; the ending; all of it over again; a part of the Morsalto at that level", "admin")
core.event.on("core:command", function(ev)
    if ev.name ~= "secca" then return end
    local p, what = ev.player :: number, ev.args :: string
    local part, level = string.match(what, "^pezzo (%a+) (%d)$")
    if part and level then
        P.set(part, tonumber(level) or 0)
        return
    end
    if what == "capo" or what == "1" or what == "2" or what == "3" or what == "fine" then
        for _, k in { "lanterna", "lanterna_parte", "lanterna_catene" } do core.storage_set(k, "") end
        all("guida\t0")
    end
    if what == "capo" then M.stops()
    elseif what == "fine" then
        M.starts(p, 3)
        local s = S
        if s then dark(s, "finale") end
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
