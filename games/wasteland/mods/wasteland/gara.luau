--!strict
-- The Grand Prix of the Moltiplicati, at the old race track (L.RING): a side
-- mission for whoever has a buggy. Three trikes and the one who starts them,
-- all the same man: nobody can say who has won, and they want somebody else in
-- it. Two laps. The harpoon is allowed: whoever it takes spins round for a
-- while. Off the track one is put back on it. The first time it is won there
-- is a better exhaust for the buggy, for good; afterwards there is one's own
-- time to beat.
--
-- The trikes keep about whoever races: one a long way ahead takes it easy, one
-- left behind tries harder, within what each of the three can do.
local L = require("./layout")
local C = require("./cose")
local W = require("./banda")
local B = require("./buggy")
local H = require("./arpione")
local T = require("./talk")
local signs = require("./segni")
local F = require("./faces")
local M = {}
local Y = L.G + 1
local LAPS, LAP = 2, L.LAP
local SPEED = { 19.6, 18.3, 17.0 }       -- metres a second: what each keeps by himself
local GRID = { { 3, -5.5 }, { 9, 5.5 }, { 15, -5.5 } }        -- how far behind the line, how far to the right
type Rival = { id: number, d: number, lat: number, want: number, thinks: number, v: number, spin: number, yaw: number }
type Race = { p: number, does: string, t: number, dt: number, near: number, d: number, top: number, off: number, wrong: number, rivals: { Rival }, bumps: number, count: number, place: number }
local R: Race? = nil
local man = 0
local busy = 0.0

function M.on(p: number): boolean return R ~= nil and R.p == p end
local function won(): boolean return core.storage_get("gara") == "1" end
local function best(): number? return tonumber(core.storage_get("gara_tempo") or "") end
local function says(p: number, text: string) core.net.send(p, "grida\t" .. text) end
local function at(d: number, lat: number): (number, number, number, number)
    local x, z, hx, hz = L.track(L.START + d)
    return x - hz * lat, z + hx * lat, hx, hz
end
local function sound(name: string, x: number, z: number) core.play_sound("wasteland:" .. name, x, Y + 1, z) end
local function clock(t: number): string return string.format("%d:%04.1f", t // 60, t % 60) end

local function over(r: Race)
    for _, o in r.rivals do if core.mob_pos(o.id) then core.mob_remove(o.id) end end
    core.net.send(0, "gara\t0")
    if B.driving[r.p] then B.pulls(r.p) end
    R = nil
end
local function starts(p: number)
    if R then return end
    local x, z, hx, hz = at(-9, -4.5)
    local yaw = math.atan2(-hx, -hz)
    if B.driving[p] == nil then B.gets_in(p, { x = x, y = Y, z = z, yaw = yaw }) else core.player_place(p, x, Y + 0.2, z, hx, 0, hz) end
    if B.driving[p] == nil then return end
    B.stays(p)
    local r: Race = { p = p, does = "conta", t = 0, dt = 0, near = (L.near(x, z)), d = -9, top = -9, off = 0, wrong = 0, rivals = {}, bumps = 0, count = 4, place = 4 }
    for i, g in GRID do
        local ax, az = at(-g[1], g[2])
        local id = core.spawn_mob("wasteland:moltiplicato", ax, Y + 0.32, az)
        if id == 0 then continue end
        core.mob_undying(id, true)
        core.mob_act(id, "idle")
        table.insert(r.rivals, { id = id, d = -g[1], lat = g[2], want = g[2], thinks = 3 + i, v = 0, spin = 0, yaw = 0 })
    end
    R = r
    core.net.send(p, "titolo\tIl Gran Premio dei Moltiplicati")
end

local function ends(r: Race)
    local time = r.t
    r.does, r.dt = "fine", 0
    B.pulls(r.p, 9, 2.5)
    sound("campana", r.rivals[1] and (at(0, 0)) or 0, L.RING.z)
    if r.place > 1 then
        core.net.send(r.p, `titolo\t{r.place}° su {#r.rivals + 1}`)
        says(r.p, "Ha vinto un altro di lui. Parla con chi dà il via, e si ricomincia.")
        return
    end
    local was = best()
    local record = was == nil or time < was
    if record then core.storage_set("gara_tempo", string.format("%.2f", time)) end
    core.net.send(r.p, "titolo\tPrimo!")
    if not won() then
        core.storage_set("gara", "1")
        W.scrap(r.p, 25)
        core.notice(r.p, `Vinto in {clock(time)}. Venticinque rottami, e una marmitta da corsa: il buggy va più forte, per sempre.`)
    elseif record then
        W.scrap(r.p, 8)
        core.notice(r.p, `Nuovo record: {clock(time)}. Otto rottami.`)
    else core.notice(r.p, `Primo, in {clock(time)}. Il tuo record resta {clock(was or time)}.`) end
end

local function rivals_move(r: Race, dt: number, px: number, pz: number)
    local faster = B.TOP - 21
    local last = r.d > (LAPS - 0.4) * LAP
    for i, o in r.rivals do
        local gap = o.d - r.d
        local want = SPEED[i] + faster + math.clamp(-gap * 0.06, -3.5, if last then 0.8 else 2)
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
            o.want = math.random() * 18 - 9
        end
        -- Round whoever of them is just ahead.
        for _, q in r.rivals do
            local far = q.d - o.d
            if q ~= o and far > 0 and far < 6 and math.abs(q.lat - o.lat) < 2.6 then o.want = math.clamp(o.lat + (if o.lat > q.lat then 4 else -4), -11, 11) end
        end
        if o.spin <= 0 then o.lat += math.clamp(o.want - o.lat, -4 * dt, 4 * dt) end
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
            if d and d.v > o.v + 1.5 then o.spin = 0.9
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
            r.off = if (L.beside(x, z)) > 9 or math.abs(go) >= 30 then r.off + dt else 0
            if r.off > 1.8 then
                r.off = 0
                r.d = r.top - 4
                local ax, az, hx, hz = at(r.d, 0)
                r.near = (L.near(ax, az))
                core.player_place(r.p, ax, Y + 0.2, az, hx, 0, hz)
                says(r.p, "Fuori pista. Si riprende da dove si è usciti.")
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
    local best_: Rival?, far = nil, 26.0
    local bx, bz = 0.0, 0.0
    for _, o in r.rivals do
        local ax, _, az = core.mob_pos(o.id)
        if ax == nil or az == nil or o.spin > 0 then continue end
        local dx, dz = ax - x, az - z
        local d = math.sqrt(dx * dx + dz * dz)
        local off = H.off(p, ax, Y + 1.2, az, 1.6)
        if d < far and (if off then off <= 1 else d < 5 or (dx * lx + dz * lz) / d > 0) then best_, far, bx, bz = o, d, ax, az end
    end
    if best_ == nil then return false end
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
    local go = false
    local again: { any } = won() and {
        { who = "via", say = "Sei tu! Da quando hai vinto litighiamo di meno. Uno di me ti ha dedicato una curva." },
    } or {
        { who = "via", say = "Gran Premio dei Moltiplicati. Corriamo in tre. Do il via, corro e protesto: sempre io." },
        { who = "via", say = "Vinco ogni volta. E ogni volta arrivo anche secondo e terzo. Sul podio non so più chi abbracciare." },
        { who = "via", say = "Ci serve qualcuno che non sia io. Almeno si capisce chi ha perso." },
    }
    local time = best()
    if time then table.insert(again, { who = "via", say = `Il tempo da battere è {clock(time)}.` }) end
    if not B.given() then
        table.insert(again, { who = "via", say = "Però a piedi no. Trovati qualcosa con le ruote, e torna." })
        T.start(p, actors, again, function() end)
        return
    end
    table.insert(again, { ask = {
        { "Come si corre?", {
            { who = "via", say = "Due giri. L'arpione è ammesso: chi lo prende gira su se stesso per un po'. L'ha proposto uno di me. Poi si è pentito." },
            { who = "via", say = "Se esci di pista ti rimettiamo dentro. Se scendi, ti ritiri. Se vinci, prendi la marmitta: era di un me che non aveva la macchina." },
        } },
        { "Sono qui per questo.", {} },
    } })
    table.insert(again, { ask = {
        { "Si corre.", { { who = "via", say = "In griglia. E niente spinte. Lo dico a me, soprattutto.", run = function() go = true end } } },
        { "Un'altra volta.", { { who = "via", say = "Va bene. Intanto ne faccio una da solo. In tre." } } },
    } })
    T.start(p, actors, again, function(_: any, _whole: boolean) if go then starts(p) end end)
end
signs.over(function() return if R then 0 else man end, 1.9, function(): signs.Sign return if B.given() and not won() then "new" else nil end)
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
-- For trying it: there, with the buggy beside; `now`: on the grid at once.
function M.tries(p: number, now: boolean)
    if R then over(R) end
    B.gives()
    if B.driving[p] then B.gets_out(p) end
    if now then return starts(p) end
    local x, z, hx, hz = at(-4, 13)
    B.leaves(p, x, Y, z, math.atan2(-hx, -hz))
    core.player_place(p, x + hx * 4, Y, z + hz * 4, hx, 0, hz)
end
return M
