--!strict
-- The Grand Prix of the Moltiplicati, at the old race track (L.RING): a side
-- mission for whoever has a buggy. Three trikes and the one who starts them,
-- all the same man: nobody can say who has won, and they want somebody else in
-- it. Two laps. The harpoon is allowed: whoever is ahead and is taken by it
-- pulls the buggy along, and it is slung past; whoever is beside or behind
-- spins round for a while. One of the three rams, one is always at his
-- grapple, one leaks oil; and the public throws bombs (pista.luau). Off the
-- track, on the sand past its kerbs, one goes slower, and past its tyres at
-- half; whoever stays there is put back on it and stands still for a while,
-- longer each time. A key does the
-- same for whoever is stuck, for less. There is a short way across the far bend
-- (L.short). Three cups, each harder than the one before: the first gives a
-- better exhaust, for good; the second a better winch; the third is of gold,
-- and rides on the buggy. Afterwards there is one's own time to beat.
--
-- The trikes keep about whoever races: one a long way ahead takes it easy, one
-- left behind tries harder, within what each of the three can do.
local L = require("./layout")
local C = require("./cose")
local W = require("./banda")
local B = require("./buggy")
local H = require("./arpione")
local P = require("./pista")
local T = require("./talk")
local signs = require("./segni")
local F = require("./faces")
local M = {}
local Y = L.G + 1
local LAPS, LAP = 2, L.LAP
local SPEED = { 19.6, 18.3, 17.0 }       -- metres a second: what each keeps by himself
local GRID = { { 3, -5.5 }, { 9, 5.5 }, { 15, -5.5 } }        -- how far behind the line, how far to the right
type Rival = { id: number, d: number, lat: number, want: number, thinks: number, v: number, spin: number, yaw: number, boost: number, kind: number, rush: number }
type Race = { p: number, does: string, t: number, dt: number, near: number, d: number, top: number, off: number, wrong: number, rivals: { Rival }, bumps: number, count: number, place: number, me: P.Racer, cup: number, hold: number, outs: number, stuck: number, asked: boolean, told: boolean, out: number }
local R: Race? = nil
local man = 0
local busy = 0.0

function M.on(p: number): boolean return R ~= nil and R.p == p end
local function won(): boolean return core.storage_get("gara") == "1" end
-- How many of the cups have been won, in their order.
local function cups(): number return if won() then math.clamp(tonumber(core.storage_get("gara_coppa")) or 1, 1, 3) else 0 end
local CUPS = { "bronzo", "argento", "oro" }
local function timed(cup: number): string return if cup == 1 then "gara_tempo" else "gara_tempo" .. cup end
local function best(cup: number): number? return tonumber(core.storage_get(timed(cup)) or "") end
local function says(p: number, text: string) core.net.send(p, "grida\t" .. text) end
local function at(d: number, lat: number): (number, number, number, number)
    local x, z, hx, hz = L.track(L.START + d)
    return x - hz * lat, z + hx * lat, hx, hz
end
local function sound(name: string, x: number, z: number) core.play_sound("wasteland:" .. name, x, Y + 1, z) end
local function clock(t: number): string return string.format("%d:%04.1f", t // 60, t % 60) end

local function over(r: Race)
    for _, o in r.rivals do if core.mob_pos(o.id) then core.mob_remove(o.id) end end
    P.ends()
    core.net.send(0, "gara\t0")
    core.net.send(r.p, "fuori\t0\t0\t0")
    if B.driving[r.p] then B.pulls(r.p) end
    R = nil
end
local function starts(p: number, cup: number)
    if R then return end
    local x, z, hx, hz = at(-9, -4.5)
    local yaw = math.atan2(-hx, -hz)
    if B.driving[p] == nil then B.gets_in(p, { x = x, y = Y, z = z, yaw = yaw }) else core.player_place(p, x, Y + 0.2, z, hx, 0, hz) end
    if B.driving[p] == nil then return end
    B.stays(p)
    local r: Race = { p = p, does = "conta", t = 0, dt = 0, near = (L.near(x, z)), d = -9, top = -9, off = 0, wrong = 0, rivals = {}, bumps = 0, count = 4, place = 4,
        me = { id = 0, d = -9, lat = -4.5, want = 0, thinks = 0, v = 0, spin = 0, boost = 0, kind = 0, rush = 0 }, cup = cup, hold = 0, outs = 0, stuck = 0, asked = false, told = false, out = 0 }
    for i, g in GRID do
        local ax, az = at(-g[1], g[2])
        local id = core.spawn_mob("wasteland:moltiplicato", ax, Y + 0.32, az)
        if id == 0 then continue end
        core.mob_undying(id, true)
        core.mob_act(id, "idle")
        table.insert(r.rivals, { id = id, d = -g[1], lat = g[2], want = g[2], thinks = 3 + i, v = 0, spin = 0, yaw = 0, boost = 0, kind = i, rush = 0 })
    end
    R = r
    P.starts(cup)
    core.heal(p, 100)
    core.net.send(p, if cup == 1 then "titolo\tCoppa di bronzo" elseif cup == 2 then "titolo\tCoppa d'argento" else "titolo\tCoppa d'oro")
end

local function ends(r: Race)
    local time = r.t
    r.does, r.dt = "fine", 0
    core.net.send(r.p, "fuori\t0\t0\t0")
    P.quiet(r.p)
    B.pulls(r.p, 9, 2.5)
    sound("campana", r.rivals[1] and (at(0, 0)) or 0, L.RING.z)
    if r.place > 1 then
        core.net.send(r.p, `titolo\t{r.place}° su {#r.rivals + 1}`)
        says(r.p, "Ha vinto un altro di lui. Parla con chi dà il via, e si ricomincia.")
        return
    end
    local was = best(r.cup)
    local record = was == nil or time < was
    if record then core.storage_set(timed(r.cup), string.format("%.2f", time)) end
    core.net.send(r.p, "titolo\tPrimo!")
    if r.cup > cups() then
        core.storage_set("gara_coppa", tostring(r.cup))
        C.burst("fiammata", (at(r.d, 0)), Y + 1, (select(2, at(r.d, 0))))
    end
    if r.cup == 2 and was == nil then
        W.scrap(r.p, 40)
        core.notice(r.p, `Coppa d'argento in {clock(time)}. Quaranta rottami, e un verricello da corsa: la fionda lancia più forte, per sempre.`)
    elseif r.cup == 3 and was == nil then
        W.scrap(r.p, 80)
        core.notice(r.p, `Coppa d'oro in {clock(time)}. Ottanta rottami, e la coppa viaggia sul buggy: la vedono tutti.`)
    elseif not won() then
        core.storage_set("gara", "1")
        W.scrap(r.p, 25)
        core.notice(r.p, `Vinto in {clock(time)}. Venticinque rottami, e una marmitta da corsa: il buggy va più forte, per sempre.`)
    elseif record then
        W.scrap(r.p, 8)
        core.notice(r.p, `Nuovo record: {clock(time)}. Otto rottami.`)
    else core.notice(r.p, `Primo, in {clock(time)}. Il tuo record resta {clock(was or time)}.`) end
end

-- Back on it, at the nearest point: of the short way, for whoever is in there. Standing still for so long.
-- Seconds one may be on the sand, and past the tyres; and how much of the speed there is on each.
local KERB, SANDS, OUT, SAND, HALF = 8.9, 4, 2.5, 0.72, 0.5
-- 0 on the track, or the short way; 1 on the sand beside it; 2 past the tyres.
local function where(x: number, z: number): number
    local s, l = L.short(x, z)
    if s and math.abs(l) < 6.6 then return 0 end
    if (L.beside(x, z)) > 1 then return 2 end
    local _, lat = L.near(x, z)
    return if math.abs(lat) > KERB then 1 else 0
end
local function back_on(r: Race, x: number, z: number, long: number)
    local s = L.short(x, z)
    local ax, az, hx, hz
    if s and L.cutting(x, z) then ax, az, hx, hz = L.short_at(s)
    else ax, az, hx, hz = at(r.d, 0) end
    r.near = (L.near(ax, az))
    r.off, r.stuck, r.hold = 0, 0, long
    P.spares(r.p, long)
    core.player_place(r.p, ax, Y + 0.2, az, hx, 0, hz)
    B.stays(r.p)
    C.burst("polvere", ax, Y, az)
    core.play_sound("wasteland:camion_frena", ax, Y + 1, az)
end
core.event.on("core:net_message", function(ev)
    local r = R
    if ev.text == "in_pista" and r and r.p == ev.player and r.does == "corre" and r.hold <= 0 then r.asked = true end
end)

local function rivals_move(r: Race, dt: number, px: number, pz: number)
    local faster = B.TOP - 21
    local last = r.d > (LAPS - 0.4) * LAP
    for i, o in r.rivals do
        local gap = o.d - r.d
        local want = SPEED[i] + faster + P.harder() + math.clamp(-gap * 0.08, -3, if gap < -50 then 7 elseif last then 1.6 else 4)
        -- Pulled along by whoever they have grappled; held back by whoever has them.
        want = (want + o.boost) * P.slowed(o)
        -- The sand is the same for them.
        if math.abs(o.lat) > KERB then want *= 0.85 end
        o.boost = math.max(0, o.boost - 2.2 * dt)
        if o.spin > 0 then
            o.spin -= dt
            want = 2
        end
        if r.does == "fine" then want = 9 end
        o.v += math.clamp(want - o.v, -12 * dt, 7 * dt)
        o.d += o.v * dt
        o.thinks -= dt
        if o.thinks <= 0 then
            o.thinks = 2.5 + math.random() * 3
            o.want = math.random() * 15 - 7.5
        end
        -- Round whoever of them is just ahead.
        for _, q in r.rivals do
            local far = q.d - o.d
            if q ~= o and far > 0 and far < 6 and math.abs(q.lat - o.lat) < 2.6 then o.want = math.clamp(o.lat + (if o.lat > q.lat then 4 else -4), -11, 11) end
        end
        if o.spin <= 0 then o.lat += math.clamp(o.want - o.lat, -(4 + o.rush) * dt, (4 + o.rush) * dt) end
        o.rush = math.max(0, o.rush - 10 * dt)
        local x, z, hx, hz = at(o.d, o.lat)
        o.yaw = math.atan2(-hx, -hz)
        core.mob_place(o.id, x, Y + 0.32, z)
        core.mob_face(o.id, x + hx * 10, z + hz * 10)
        -- Wheel to wheel: the faster of the two gets the better of it.
        if r.does == "corre" and W.clock > r.bumps and (x - px) ^ 2 + (z - pz) ^ 2 < 2.2 ^ 2 then
            r.bumps = W.clock + 1
            sound("lamiera_urto", x, z)
            C.burst("scoppio", (x + px) / 2, Y + 0.7, (z + pz) / 2)
            local mine = if (px - x) * -hz + (pz - z) * hx > 0 then 1 else -1
            o.lat = math.clamp(o.lat - mine * 1.6, -13, 13)
            o.want = o.lat - mine * 3
            local d = B.driving[r.p]
            if P.rammed(r.p, o) then core.player_launch(r.p, math.clamp(hx * o.v * 0.7 - hz * mine * 10, -15.5, 15.5), 2.5, math.clamp(hz * o.v * 0.7 + hx * mine * 10, -15.5, 15.5), 0.45)
            elseif d and d.v > o.v + 1.5 then o.spin = 0.9
            else core.player_launch(r.p, math.clamp(hx * o.v * 0.8 - hz * mine * 6, -15.5, 15.5), 0, math.clamp(hz * o.v * 0.8 + hx * mine * 6, -15.5, 15.5), 0.3) end
        end
    end
end

local function races(r: Race, dt: number)
    r.dt += dt
    local x, _, z = core.player_pos(r.p)
    if x == nil or z == nil or B.driving[r.p] == nil then
        if x then says(r.p, "Chi scende si ritira. Loro continuano finché non trovano chi ha vinto.") end
        return over(r)
    end
    if r.does == "conta" then
        local n = 4 - math.floor(r.dt)
        if n ~= r.count and n >= 0 then
            r.count = n
            if n <= 3 then
                core.net.send(r.p, "conto\t" .. n)
                sound(if n > 0 then "tamburo_clic" else "camion_clacson", x, z)
            end
        end
        if r.dt > 4 then
            r.does, r.dt = "corre", 0
            B.pulls(r.p)
        end
    else
        if r.does == "corre" then r.t += dt end
        -- How far they have got, by where they are: no more of it at a time than one can drive.
        local near = L.near(x, z)
        local go = (near - r.near + LAP / 2) % LAP - LAP / 2
        if math.abs(go) < 30 then
            r.d += go
            r.near = near
        end
        r.top = math.max(r.top, r.d)
        if r.does == "corre" then
            local driven = B.driving[r.p]
            r.hold = math.max(0, r.hold - dt)
            local out = if r.hold > 0 then 0 elseif math.abs(go) >= 30 then 2 else where(x, z)
            r.off = if out > 0 then r.off + dt else 0
            r.out = out
            local may = if out == 2 then OUT else SANDS
            r.stuck = if r.hold <= 0 and r.dt > 4 and driven and driven.v < 1.2 then r.stuck + dt else 0
            if r.off > 0.5 or r.hold > 0 or r.stuck > 1.2 then
                r.told = true
                core.net.send(r.p, string.format("fuori\t%.2f\t%.2f\t%d", if r.off > 0.5 then math.max(0.01, may - r.off) else 0, r.hold, if r.stuck > 1.2 then 1 else 0))
            elseif r.told then
                r.told = false
                core.net.send(r.p, "fuori\t0\t0\t0")
            end
            if r.asked then
                r.asked = false
                back_on(r, x, z, 1.5)
            elseif r.off > may then
                r.outs += 1
                -- Nothing is gained by it: from where the furthest was that they had got.
                r.d = math.min(r.d, r.top)
                back_on(r, x, z, math.min(1.5 + r.outs * 0.5, 4))
                says(r.p, "Fuori pista: penalità.")
            elseif r.top - r.d > 25 and W.clock > r.wrong then
                r.wrong = W.clock + 4
                says(r.p, "Contromano!")
            end
        end
        if r.does == "corre" then
            r.place = 1
            for _, o in r.rivals do if o.d > r.d then r.place += 1 end end
            if r.d >= LAPS * LAP then ends(r) end
        end
        if r.does == "corre" then
            local driven = B.driving[r.p]
            local _, lat = L.near(x, z)
            r.me.d, r.me.lat, r.me.v = r.d, lat, if driven then driven.v else 0
            local all: { P.Racer } = { r.me }
            for _, o in r.rivals do table.insert(all, o) end
            P.steps(r.p, all, dt)
            if r.hold <= 0 then
                local top, turn = P.drives()
                B.pulls(r.p, if r.out == 2 then math.min(top, B.TOP * HALF) elseif r.out == 1 then math.floor(top * SAND * 2) / 2 + turn * 0.001 else top, turn)
            end
        end
        rivals_move(r, dt, x, z)
        if r.does == "fine" and r.dt > 5 then return over(r) end
    end
    local text = string.format("gara\t1\t%d\t%d\t%d\t%d\t%.1f\t%d", math.clamp(r.d // LAP + 1, 1, LAPS), LAPS, r.place, #r.rivals + 1, r.t, if r.does == "corre" then 1 else 0)
    for _, o in r.rivals do text ..= string.format("\t%d\t%.2f\t%.1f\t%.2f", o.id, o.yaw, o.v, math.max(0, o.spin)) end
    core.net.send(0, text)
end

-- The harpoon, in the race: the nearest of them, if any is in reach.
table.insert(H.first, function(p: number): boolean
    local r = R
    if r == nil or r.p ~= p or r.does ~= "corre" then return false end
    local x, _, z = core.player_pos(p)
    local lx, _, lz = core.player_look(p)
    if x == nil or z == nil or lx == nil or lz == nil then return false end
    -- Fired again, it lets go at once of whoever it is holding.
    if P.slings(p) then return true end
    local best_: Rival?, far = nil, 26.0
    local bx, bz = 0.0, 0.0
    local all: { P.Racer } = { r.me }
    for _, o in r.rivals do table.insert(all, o) end
    local sure = 9.0
    for _, o in r.rivals do
        local ax, _, az = core.mob_pos(o.id)
        if ax == nil or az == nil or o.spin > 0 or P.towing(p, o) then continue end
        local dx, dz = ax - x, az - z
        local d = math.sqrt(dx * dx + dz * dz)
        local off = H.off(p, ax, Y + 1.2, az, 1.6)
        if d < far and (if off then off <= 1 else d < 5 or (dx * lx + dz * lz) / d > 0) then best_, far, bx, bz, sure = o, d, ax, az, off or 5 end
    end
    -- A bomb, or whoever is about to throw it, if that is what the crosshair is on.
    if P.snatches(p, all, sure) then return true end
    if best_ == nil then return false end
    if P.tows(p, r.me, best_) then
        B.shot(p, bx, Y + 1, bz, "preso")
        sound("arpione_prende", bx, bz)
        return true
    end
    B.shot(p, bx, Y + 1.3, bz, "triciclo")
    best_.spin = 2.6
    best_.v *= 0.35
    sound("arpione_prende", bx, bz)
    core.play_sound("wasteland:moltiplicato_hurt", bx, Y + 1.5, bz)
    C.burst("scoppio", bx, Y + 1, bz)
    return true
end)

-- ------------------------------------------------ whoever starts it
local STAND = { 6, 12.5 }                -- past the line, and to the outside: where one comes in from
local function speaks(p: number)
    local actors: { [string]: T.Actor } = { via = { id = man, name = "Il direttore di gara", colour = "236,186,120", voice = "wasteland:mormorio_man", beat = 22, up = 1.5, face = F.new(man) } }
    local go = 0
    local again: { any } = won() and {
        if cups() == 3 then { who = "via", say = "Tre coppe su tre. Ne abbiamo parlato a lungo: per noi hai vinto tu. Uno di me si è astenuto." }
        else { who = "via", say = "Sei tu! Da quando hai vinto litighiamo di meno. Uno di me ti ha dedicato una curva." },
        if cups() == 3 then nil :: any else { who = "via", say = "Però c'è un'altra coppa. Più bombe, più rampini, e io più nervoso." },
    } or {
        { who = "via", say = "Gran Premio dei Moltiplicati. Corriamo in tre. Do il via, corro e protesto: sempre io." },
        { who = "via", say = "Vinco ogni volta. E ogni volta arrivo anche secondo e terzo. Sul podio non so più chi abbracciare." },
        { who = "via", say = "Ci serve qualcuno che non sia io. Almeno si capisce chi ha perso." },
    }
    local time = best(math.max(1, cups()))
    if time then table.insert(again, { who = "via", say = `Il tempo da battere è {clock(time)}.` }) end
    if not B.given() then
        table.insert(again, { who = "via", say = "Però a piedi no. Trovati qualcosa con le ruote, e torna." })
        T.start(p, actors, again, function() end)
        return
    end
    table.insert(again, { ask = {
        { "Come si corre?", {
            { who = "via", say = "Due giri. L'arpione è ammesso: aggancia chi hai davanti, ti fai tirare, e quando la corda si stacca parti come una fionda." },
            { who = "via", say = "Il rampino ce l'abbiamo anche noi. Se uno di me ti aggancia, sterza di scatto o dai il nitro: la corda non regge." },
            { who = "via", say = "E occhio al pubblico, che tira le bombe. Non è cattiveria: applaudire non gliel'ha insegnato nessuno. Con l'arpione gliele rimandi, e finiscono a chi ti segue." },
            { who = "via", say = "Sulla sabbia si va piano, e se ci resti ti rimettiamo in pista noi, fermo a riflettere: ogni volta di più. Se scendi, ti ritiri. Se vinci, prendi la marmitta: era di un me che non aveva la macchina." },
        } },
        { "Chi corre?", {
            { who = "via", say = "Io, tre volte. Quello rosso sperona. Quello giallo vive attaccato al rampino. Quello blu perde olio, e dice che è una strategia." },
            { who = "via", say = "Sul rettilineo di ritorno, prima dell'ultima curva, a sinistra c'è un passaggio fra i rottami: più corto, stretto, e pieno di gente che tira. Nessuno di me ci va. Votiamo sempre." },
        } },
        { "Sono qui per questo.", {} },
    } })
    -- The cups there are to race for: those won, and the one after.
    local races_: { any } = {}
    local function offers(cup: number, label: string)
        if cup > cups() + 1 then return end
        table.insert(races_, { label, { { who = "via", say = "In griglia. E niente spinte. Lo dico a me, soprattutto.", run = function() go = cup end } } })
    end
    offers(3, "Si corre: coppa d'oro.")
    offers(2, "Si corre: coppa d'argento.")
    offers(1, "Si corre: coppa di bronzo.")
    table.insert(races_, { "Un'altra volta.", { { who = "via", say = "Va bene. Intanto ne faccio una da solo. In tre." } } })
    table.insert(again, { ask = races_ })
    T.start(p, actors, again, function(_: any, _whole: boolean) if go > 0 then starts(p, go) end end)
end
signs.over(function() return if R then 0 else man end, 1.9, function(): signs.Sign return if B.given() and cups() < 3 then "new" else nil end)
table.insert(W.used, function(p: number, id: number): boolean
    if id == 0 or id ~= man then return false end
    if R == nil and not T.of(p) and B.driving[p] == nil then speaks(p) end
    return true
end)

-- The whole ring is made and sent while somebody is about it (as the
-- cemetery's lontano.luau): at the buggy's speed the ground was seen arriving.
local ahead: { [number]: boolean } = {}
local function looks_after()
    B.TOP = if won() then 23 else 21
    local now: { [number]: boolean } = {}
    local close = false
    local mx, mz = at(STAND[1], STAND[2])
    for _, p in core.players() do
        local x, _, z = core.player_pos(p)
        local about = x ~= nil and z ~= nil and (L.beside(x, z)) < 60 and x > 75
        if about ~= (ahead[p] == true) then
            for k, to in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
                core.stream_ahead(p, k, L.RING.x + to[1] * 100, Y, L.RING.z + to[2] * 65, if about then 4 else 0)
            end
        end
        if about then now[p] = true end
        if x and z and (x - mx) ^ 2 + (z - mz) ^ 2 < 130 * 130 then close = true end
    end
    ahead = now
    if man ~= 0 and core.mob_pos(man) == nil then man = 0 end
    if close and man == 0 then
        man = core.spawn_mob("wasteland:moltiplicato", mx, Y, mz)
        if man ~= 0 then
            core.mob_undying(man, true)
            core.mob_act(man, "", "wasteland:piede")
        end
    elseif not close and man ~= 0 then
        core.mob_remove(man)
        man = 0
    end
    -- The cups that have been won, on their oil drums beside him; and the gold one on the buggy too.
    for n = 1, 3 do
        if close and n <= cups() then
            local x, z, hx, hz = at(STAND[1] + 1.6 + n * 1.1, STAND[2] + 1)
            C.thing("coppa" .. n, "wasteland:coppa_" .. n, x, Y, z, math.atan2(-hz, hx), 0, 0, 1.3)
        else C.drop("coppa" .. n) end
    end
    if cups() == 3 then for p in B.driving do B.tells(p, "coppa") end end
end
local asked: { [number]: number } = {}
table.insert(W.steps, function(dt: number)
    local r = R
    if r then races(r, dt) end
    busy -= dt
    if busy <= 0 then
        busy = 1
        looks_after()
    end
    if man == 0 then return end
    local mx, mz, hx, hz = at(STAND[1], STAND[2])
    core.mob_place(man, mx, Y, mz)
    local p, far = W.nearest(mx, Y, mz)
    local x, _, z = core.player_pos(p)
    if x == nil or z == nil or r then
        core.mob_face(man, mx + hz * 9, mz - hx * 9)
        return
    end
    if far < 18 and not T.of(p) then core.mob_face(man, x, z) end
    if far > 14 or T.of(p) or W.clock < (asked[p] or 0) then return end
    if B.driving[p] then
        asked[p] = W.clock + 15
        says(p, "Il direttore di gara fa segno di scendere: vuole parlarti.")
    elseif far < 4.5 then
        asked[p] = W.clock + 12
        speaks(p)
    end
end)
-- For trying it: there, with the buggy beside; or on the grid at once, for that cup: "2" is the first, as it always was.
function M.tries(p: number, which: string)
    local cup = table.find(CUPS, which) or if which == "2" then 1 else nil
    if R then over(R) end
    B.gives()
    if B.driving[p] then B.gets_out(p) end
    if cup then return starts(p, cup) end
    local x, z, hx, hz = at(-4, 13)
    B.leaves(p, x, Y, z, math.atan2(-hx, -hz))
    core.player_place(p, x + hx * 4, Y, z + hz * 4, hx, 0, hz)
end
return M
