--!strict
-- The Road Eater, the wasteland's sentinel (docs/SPOSI_E_ORCO.it.md, act II): a
-- worm of tankers, trucks and a bus a hundred and eighty metres long, which
-- swims under the sand, drinks oil, and ate Tobia's caravan. Fought from the
-- buggy, with Tobia behind; each part goes on from where it was left:
--
--   1 the hunt: it breaks out of the sand where a red circle says and runs beside the road.
--     Four of its trucks are tankers, with a red ring: a harpoon in each, and pull it off
--   2 the boarding: Tobia is on its back and lets its arms strike him. Every blow leaves a
--     copy of him, which walks to one of its engines; the harpoon keeps the arms off them
--   3 the mouth: it goes after whoever drives, up to a gorge too narrow for it (layout.luau).
--     Stuck, with Tobia holding its mouth open, it is its heart the harpoon wants, three times
--
-- As in the chase nobody dies here: knocked out, they come to in the same part.
-- It is no creature: verme.luau has its shape, and divora.luau draws it.
local L = require("./layout")
local C = require("./cose")
local W = require("./banda")
local B = require("./buggy")
local H = require("./arpione")
local V = require("./verme")
local M = {}
for _, m in { "gola", "collo", "denti", "cuore", "benna", "cisterna", "telaio", "cassone", "coda", "tanica", "braccio", "ruote" } do core.register_model("wasteland:verme_" .. m, "verme_" .. m .. ".gltf") end

local Y = L.G + 1
local SIDE = 8.5                       -- how far from the road's middle it runs
local WANTED, PULLS = 5, 3             -- copies in its engines; pulls at its heart
type Fire = { at: number, side: number, t: number, done: boolean }
type Copy = { id: number, from: number, to: number, t: number, arm: string }
type Falling = { id: number, x: number, z: number, t: number }
type Rope = { p: number, t: number, what: string, i: number }
type Fight = {
    p: number, does: string, t: number, dt: number, head: number, v: number, places: { V.Place }, sent: number, dive: number, side: number,
    torn: { [number]: boolean }, rope: Rope?, next: number, turn: number, fires: { Fire }, swing: V.Swing?, copies: { Copy }, inside: number, struck: number, aboard: boolean,
    falling: { Falling }, round: number, step: number, pulls: number, lanes: number, burnt: boolean, chews: number, barks: number, engine: number, drums: number, broke: boolean, after: string,
}
local S: Fight? = nil
local made, again = 0, 0.0
local safe: { [number]: number } = {}
local function is(key: string): boolean return core.storage_get(key) == "1" end
function M.allied(): boolean return is("atto2_w") end
function M.over(): boolean return core.storage_get("atto2_w") == "fine" end
local function part(): number return math.clamp(tonumber(core.storage_get("divora_parte")) or 1, 1, 3) end
-- Whether Tobia is out with whoever drives, and not in his church.
function M.out(): boolean
    if S then return true end
    if not M.allied() then return false end
    for _ in B.driving do return true end
    return false
end
M.ended = function(_: number) end :: (number) -> ()

local function all(text: string) core.net.send(0, text) end
local function says(p: number, text: string) core.net.send(p, "grida\t" .. text) end
local function sound(name: string, x: number, z: number, y: number?) core.play_sound("wasteland:" .. name, x, y or Y + 2, z) end

-- What Tobia has to say about it: he has one talent, and knows which. By when; never twice running.
local SAID: { [string]: { string } } = {
    strada = {
        "Tobia: «Guida pure. Se cado, ne resta un altro.»",
        "Tobia: «Una volta ci siamo trovati in undici a decidere dove cenare. Non abbiamo cenato.»",
        "Tobia: «Ho provato a giocare a carte da solo. Baravamo tutti.»",
        "Tobia: «Undici giacche, una misura sola, nessuno che paghi. Il sarto mi odia.»",
        "Tobia: «Non è immortalità. È cattiva gestione del magazzino.»",
        "Tobia: «Dicono che ognuno è unico. A me l'hanno ritirato.»",
        "Tobia: «Ho litigato con me stesso. Ho perso. C'erano testimoni, e davano ragione all'altro.»",
        "Tobia: «Se mi perdi per strada non tornare indietro. Sono di facile sostituzione.»",
    },
    botta = {
        "Tobia: «Il buggy non si sdoppia. L'ho chiesto al Meccanico.»",
        "Tobia: «Quello era per me, temo. Hai rubato il colpo a un professionista.»",
        "Tobia: «Prendere le botte è il mio mestiere. Non portarmi via il lavoro.»",
        "Tobia: «Se colpiscono te, resti in uno solo. Non è pratico. Schiva.»",
    },
    cisterna = {
        "Tobia: «Lui, a colpirlo, diminuisce. Che invidia.»",
        "Tobia: «Strappata. Magari con me bastasse tirare.»",
        "Tobia: «A lui si staccano i pezzi. A me si aggiungono. Ci completiamo.»",
    },
    copia = {
        "Tobia: «Buongiorno. In fondo a destra, dentro il motore. Tocca tutto.»",
        "Tobia: «Eccone un altro. Somiglia a mio padre. Cioè, a me.»",
        "Tobia: «Hai il papillon storto. Anch'io. Lasciamo perdere.»",
        "Tobia: «In società non ho mai avuto tanto successo. Di solito ero uno, e bastava.»",
        "Tobia: «Colpisce forte. Con i predoni venivo più piccolo.»",
        "Tobia: «La madre di Lisandra ne voleva uno diverso. Continuo a farne di uguali.»",
        "Tobia: «Ah ah! Scusate. È che ogni volta mi sembra una buona idea.»",
    },
    preso = {
        "Tobia: «Preso. Era il più simpatico. Per fortuna era identico agli altri.»",
        "Tobia: «Quello lo conoscevo appena.»",
        "Tobia: «Pazienza. Ho delle rimanenze.»",
        "Tobia: «Non piangetemi. Non tutti insieme, almeno: siamo in tanti.»",
    },
    dentro = {
        "Tobia: «Dentro. Adesso siamo in due a non capire niente di motori.»",
        "Tobia: «È entrato in giacca. Sono riconoscibile anche nell'olio.»",
        "Tobia: «Un altro a bordo. Comincio a essere traffico.»",
        "Tobia: «Io a cena non reggo nemmeno me. Lui ne ha già mandati giù parecchi.»",
        "Tobia: «Ho sentito che là dentro litigano su chi comanda. Sono sempre io.»",
    },
    fuga = {
        "Tobia: «Ci segue. Mi ha già assaggiato una volta, e ne vuole ancora.»",
        "Tobia: «Più veloce. Io posso permettermi di cadere. Tu sei in edizione limitata.»",
        "Tobia: «Potrei buttarmi per distrarlo. L'ho già fatto due volte, e non se n'è accorto nessuno. Siamo discreti.»",
    },
}
local last: { [string]: number } = {}
local function barks(s: Fight, when: string)
    local lines = SAID[when]
    local n = math.random(#lines)
    if n == last[when] then n = n % #lines + 1 end
    last[when] = n
    s.barks = s.t + 9
    says(s.p, lines[n])
end

-- As the engine takes it: no more than 16 metres a second along an axis.
local function throw(p: number, vx: number, vz: number) core.player_launch(p, math.clamp(vx, -15.5, 15.5), 0, math.clamp(vz, -15.5, 15.5), 0.45) end
local function quiet(s: Fight)
    s.fires, s.falling, s.swing, s.copies, s.lanes = {}, {}, nil, {}, 0
    all("strada")
    all("calma")
end
local function lets_go(s: Fight, broken: boolean)
    if s.rope == nil then return end
    s.rope = nil
    all("fune\tno\t0\t0")
    if broken then
        local x, _, z = core.player_pos(s.p)
        sound("corda_strappa", x or 0, z or 0)
    end
end
local function ends(s: Fight, wait: number)
    quiet(s)
    lets_go(s, false)
    core.sound_loop_stop(s.engine)
    core.sound_loop_stop(s.drums)
    all("verme\tvia")
    B.pulls(s.p)
    S, again = nil, wait
end
local function lays(s: Fight, places: { V.Place })
    s.places, s.sent = places, 0
end

local begins: (Fight, number) -> ()
-- A blow taken here: never the last one.
local function hurts(s: Fight, p: number, n: number, fx: number, fz: number, push: number)
    if s.t < (safe[p] or 0) or s.does == "nero" or s.does == "muore" then return end
    safe[p] = s.t + 1.3
    local x, _, z = core.player_pos(p)
    if x == nil or z == nil then return end
    sound("lamiera_urto", x, z)
    core.net.send(p, "botta")
    if s.rope and s.rope.p == p then
        lets_go(s, true)
        says(p, "La corda è saltata.")
    elseif math.random() < 0.5 then barks(s, "botta") end
    if core.health(p) - n < 1 then
        core.heal(p, 100)
        if p == s.p then
            all("nero")
            says(p, "Il buggy si è ribaltato. Tobia lo rimette dritto, da solo, in quattro.")
            quiet(s)
            s.does, s.dt, s.after = "nero", 0, "daccapo"
        end
        return
    end
    core.damage(p, n)
    throw(p, fx * push, fz * push)
end

-- ------------------------------------------------ its line
local function under(s: Fight)
    s.does, s.dt, s.fires, s.swing = "sotto", 0, {}, nil
    local _, _, z = core.player_pos(s.p)
    s.head = (z or 0) - 14
    lays(s, { { z = s.head - 400, side = 0, y = V.DOWN }, { z = s.head + 2000, side = 0, y = V.DOWN } })
end
local T_OUT = 2.4
local function erupts(s: Fight)
    local _, _, pz = core.player_pos(s.p)
    local d = B.driving[s.p]
    if pz == nil or d == nil then return end
    local v = math.clamp(d.v, 10, 24)
    local z = pz + v * T_OUT + 5
    -- Not under one of the great things of the road.
    local off = (z - 40 + 48) % 96 - 48
    if math.abs(off) < 20 then z += 20 - off end
    s.side = -s.side
    s.does, s.dt, s.broke = "esce", 0, false
    s.head = z - 25 * T_OUT
    s.v = 25
    s.dive = if s.inside >= WANTED or part() == 1 then z + 420 else math.huge
    local places: { V.Place } = {
        { z = z - 600, side = s.side * 0.3, y = V.DOWN }, { z = z - 10, side = s.side * 0.3, y = V.DOWN }, { z = z + 6, side = s.side * 0.45, y = V.UP + 5 },
        { z = z + 18, side = s.side * 0.8, y = V.UP + 6 }, { z = z + 38, side = s.side, y = V.UP },
    }
    lays(s, places)
    all(string.format("sfonda\t%.2f\t%.2f\t%.2f\t7", V.road(z) + s.side * 0.38, z, T_OUT))
    sound("verme_sotto", V.road(z), z)
end
-- More of its line, ahead of its head: it winds a little; past `dive` it goes down.
local function goes_on(s: Fight)
    local n = #s.places
    local e = s.places[n]
    if e.z > s.head + 90 or e.y < Y then return end
    if e.z > s.dive then table.insert(s.places, { z = e.z + 28, side = s.side, y = V.DOWN })
    else table.insert(s.places, { z = e.z + 45, side = s.side + math.sin(e.z / 37) * 1.4, y = V.UP }) end
    while #s.places > 3 and s.places[2].z < s.head - V.LONG - 60 do table.remove(s.places, 1) end
    s.sent = 0
end
-- How far aside of its middle somebody is, and how far behind its nose; and how high it is there.
local function about(s: Fight, x: number, z: number): (number, number, number)
    local behind = s.head - z
    local wx, wy = V.point(s.places, s.head, behind, s.swing)
    return x - wx, behind, wy
end

-- ------------------------------------------------ what it does to who drives beside it
local function attacks(s: Fight, dt: number, every: number)
    local x, _, z = core.player_pos(s.p)
    if x == nil or z == nil then return end
    local side, behind, high = about(s, x, z)
    s.next -= dt
    if s.next <= 0 and behind > 8 and behind < V.LONG - 8 and high > Y + 2 and math.abs(side) < 18 then
        s.next = every
        s.turn += 1
        local dir = if side > 0 then 1 else -1
        if s.turn % 3 == 0 then
            s.swing = { at = behind, dir = dir, t = 0, wait = 1.15 }
            all(string.format("frusta\t%.1f\t%d\t1.15", behind, dir))
            sound("camion_frena", x, z)
        else
            table.insert(s.fires, { at = behind, side = dir, t = 0, done = false })
            all(string.format("vampa\t%.1f\t%d\t1.1", behind, dir))
            sound("spurgo_conato", x, z)
        end
    end
    local w = s.swing
    if w then
        w.t += dt
        if w.t > w.wait + 1 then s.swing = nil end
    end
    for i = #s.fires, 1, -1 do
        local f = s.fires[i]
        f.t += dt
        if f.t < 1.1 then continue end
        if not f.done then
            f.done = true
            sound("verme_fiamma", x, z)
        end
        if f.t > 1.8 then
            table.remove(s.fires, i)
            continue
        end
        for p in B.driving do
            local ax, _, az = core.player_pos(p)
            if ax == nil or az == nil then continue end
            local a, b = about(s, ax, az)
            if math.abs(b - f.at) < 3.6 and a * f.side > 0 and math.abs(a) < 13.5 then hurts(s, p, 2, 0, 0, 0) end
        end
    end
end
-- Against its side one is thrown off it; under it, where it arches, there is room.
local function touches(s: Fight)
    for p in B.driving do
        local x, _, z = core.player_pos(p)
        if x == nil or z == nil then continue end
        local a, b, h = about(s, x, z)
        local wide = if b < 7 then 5 else V.HALF + 1
        if b > -5 and b < V.LONG and math.abs(a) < wide and h > Y - 2 and h < Y + 5.6 then
            local o = if a > 0 then 1 else -1
            hurts(s, p, 2, o * 10, 0, 1)
            if s.t >= (safe[p] or 0) - 1 then throw(p, o * 9, s.v * 0.8) end
        end
    end
end
local function falls_on(s: Fight, x: number, z: number, wait: number)
    made += 1
    local hx, hz = V.heading(s.places, s.head)
    local nx, _, nz = V.point(s.places, s.head, -3)
    table.insert(s.falling, { id = made, x = x, z = z, t = wait })
    all(string.format("cade\tv%d\trottame\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t0.5\t%.2f\t%.2f", made, nx, nz, x, z, wait, hx * 0.01, hz * 0.01))
end
local function things_fall(s: Fight, dt: number)
    for i = #s.falling, 1, -1 do
        local o = s.falling[i]
        o.t -= dt
        if o.t > 0 then continue end
        table.remove(s.falling, i)
        C.burst("scoppio", o.x, Y + 0.5, o.z, 2)
        C.burst("polvere", o.x, Y, o.z)
        sound("lamiera_urto", o.x, o.z)
        for p in B.driving do
            local x, _, z = core.player_pos(p)
            if x and z and (x - o.x) ^ 2 + (z - o.z) ^ 2 < 2.4 * 2.4 then hurts(s, p, 2, 0, 0, 0) end
        end
    end
end

-- ------------------------------------------------ the parts
begins = function(s: Fight, n: number)
    quiet(s)
    lets_go(s, false)
    s.aboard, s.next, s.struck, s.barks = false, 5, 4, s.t + 5
    core.storage_set("divora_parte", tostring(n))
    all("parte\t" .. n)
    if n == 3 then
        s.does, s.dt, s.after = "nero", 0, "fuga"
        all("nero")
    else
        under(s)
        if n == 2 then says(s.p, "Tobia: «Adesso tocca a me. Stagli di fianco: salto su e mi faccio picchiare. Modestamente, sono portato.»")
        else says(s.p, "Quattro delle sue cisterne hanno un anello rosso. Affiancalo, arpione, e tieni la corda tesa finché si strappano.") end
    end
end
-- Whether that player is about something else out there: the race.
M.elsewhere = function(_: number): boolean return false end :: (number) -> boolean
function M.starts(p: number)
    if S then ends(S, 0) end
    table.clear(safe)
    local x, _, z = core.player_pos(p)
    if x == nil or z == nil then return end
    local torn: { [number]: boolean } = {}
    for w in string.gmatch(core.storage_get("divora_cisterne") or "", "%d+") do torn[tonumber(w) or 0] = true end
    local s: Fight = {
        p = p, does = "sotto", t = 0, dt = 0, head = z - 14, v = 20, places = {}, sent = 0, dive = 0, side = if math.random() < 0.5 then 1 else -1,
        torn = torn, rope = nil, next = 5, turn = 0, fires = {}, swing = nil, copies = {}, inside = 0, struck = 4, aboard = false,
        falling = {}, round = 0, step = 0, pulls = 0, lanes = 0, burnt = false, chews = 0, barks = 0,
        engine = core.sound_loop("wasteland:verme_motore", x, Y, z, 120, 0.9), drums = core.sound_loop("wasteland:inseguimento", x, Y, z, 160, 0.5), broke = false, after = "",
    }
    S = s
    core.sound_loop_pitch(s.drums, 0.88)
    core.net.send(p, "titolo\tIl Divoratore di strade")
    sound("verme_ruggito", x, z)
    begins(s, part())
    for k in V.CISTERNS do if s.torn[k] then all("strappa\t" .. k .. "\t0") end end
end

-- ------------------------------------------------ the harpoon
local function fires(p: number): boolean
    local s = S
    if s == nil then return false end
    if s.rope then return true end
    local x, y, z = core.player_pos(p)
    local lx, _, lz = core.player_look(p)
    if x == nil or y == nil or z == nil or lx == nil or lz == nil then return false end
    local tx, ty, tz, hit = x + lx * 20, Y + 1.6, z + lz * 20, "no"
    local far = 17
    local rope: Rope? = nil
    local arm: Copy? = nil
    if s.does == "fuori" or s.does == "esce" then
        if part() == 1 then
            for k, i in V.CISTERNS do
                if s.torn[k] then continue end
                local ax, ay, az = V.point(s.places, s.head, V.behind(i), s.swing)
                local d = math.sqrt((ax - x) ^ 2 + (az - z) ^ 2)
                if d < far and ay > Y + 1 and ay < Y + 9 and H.on(p, ax, ay + 0.4, az, 1.6) then far, tx, ty, tz, hit, rope = d, ax, ay + 0.4, az, "anello", { p = p, t = 0, what = "cisterna", i = k } end
            end
        else
            for _, c in s.copies do
                if c.arm ~= "alza" then continue end
                local ax, ay, az = V.point(s.places, s.head, (c.from + c.to) / 2, s.swing)
                local d = math.sqrt((ax - x) ^ 2 + (az - z) ^ 2)
                if d < far + 3 and H.on(p, ax, ay + 3, az, 2.6) then far, tx, ty, tz, hit, arm = d, ax, ay + 4, az, "braccio", c end
            end
        end
    elseif s.does == "aperta" then
        local hx, hz = V.heading(s.places, s.head)
        local ax, ay, az = V.point(s.places, s.head, 3)
        local dx, dz = x - ax, z - az
        local d = math.sqrt(dx * dx + dz * dz)
        if d < 27 and (dx * hx + dz * hz) / math.max(d, 0.1) > 0.55 and H.on(p, ax, ay, az, 2.6) then tx, ty, tz, hit, rope = ax, ay, az, "anello", { p = p, t = 0, what = "cuore", i = 0 } end
    end
    if hit == "no" then return false end
    B.shot(p, tx, ty, tz, hit)
    if arm then
        arm.arm = "rotto"
        all("braccio\t" .. arm.id .. "\trotto")
        sound("verme_braccio", tx, tz)
        core.net.send(p, "colpito")
    elseif rope then
        s.rope = rope
        sound("arpione_prende", tx, tz)
        all(string.format("fune\t%s\t%d\t%.1f", rope.what, rope.i, if rope.what == "cuore" then 2.2 else 2.5))
        says(p, if rope.what == "cuore" then "Preso il cuore. Vai via, tira!" else "Preso. Resta vicino e tieni la corda tesa!")
    end
    return true
end
local function rope_holds(s: Fight, dt: number)
    local r = s.rope
    if r == nil then return end
    local x, _, z = core.player_pos(r.p)
    if x == nil or z == nil then return lets_go(s, true) end
    if r.what == "cisterna" then
        local behind = V.behind(V.CISTERNS[r.i])
        local ax, ay, az = V.point(s.places, s.head, behind, s.swing)
        if (ax - x) ^ 2 + (az - z) ^ 2 > 25 * 25 or ay < Y - 1 then
            lets_go(s, true)
            says(r.p, if ay < Y - 1 then "Si è tuffato: la corda è saltata." else "Troppo lontano: la corda è saltata.")
            return
        end
        r.t += dt
        if r.t < 2.5 then return end
        lets_go(s, false)
        s.torn[r.i] = true
        local n, text = 0, ""
        for k in V.CISTERNS do
            if s.torn[k] then
                n += 1
                text ..= k .. " "
            end
        end
        core.storage_set("divora_cisterne", text)
        all(string.format("strappa\t%d\t%d", r.i, if x > ax then 1 else -1))
        sound("verme_strappo", ax, az)
        core.heal(r.p, 5)
        if n < #V.CISTERNS then barks(s, "cisterna") else
            says(s.p, "Quattro su quattro. Si tuffa: ha sete, adesso, e se la prende con te.")
            s.dive = math.min(s.dive, s.head + 40)
            s.after = "due"
        end
    else
        local ax, _, az = V.point(s.places, s.head, 0)
        local d = math.sqrt((ax - x) ^ 2 + (az - z) ^ 2)
        if d > 15 then r.t += dt end
        if d > 40 then
            lets_go(s, true)
            return
        end
        if r.t < 2.2 then return end
        lets_go(s, false)
        s.pulls += 1
        all("cuore\t" .. s.pulls)
        sound("verme_ruggito", ax, az)
        sound("verme_strappo", ax, az)
        core.heal(r.p, 6)
        s.does, s.dt = "strazio", 0
    end
end

-- ------------------------------------------------ Tobia on its back
local HOME = V.behind(V.TOBIA)
local WALK = 6.4
local function boards(s: Fight, dt: number)
    if not s.aboard then
        if s.head - HOME < s.places[1].z or select(2, V.line(s.places, s.head - HOME)) < V.UP - 0.5 then return end
        s.aboard = true
        s.struck = 2.6
        all("tobia\tsopra")
        says(s.p, "Tobia: «Sono su. Quando mi colpiscono ne cade uno: tieni i bracci lontani da lui, con l'arpione. Da lui, non da me.»")
        return
    end
    s.struck -= dt
    if s.struck <= 0 and #s.copies == 0 and s.inside < WANTED then
        s.struck = 3.2
        made += 1
        local dir = if made % 2 == 0 then 1 else -1
        table.insert(s.copies, { id = made, from = HOME + 1.5 * dir, to = HOME + 2.35 * V.EACH * dir, t = -0.9, arm = "" })
        all(string.format("copia_v\t%d\t%.1f\t%.1f\t%.1f\t0.9", made, HOME + 1.5 * dir, HOME + 2.35 * V.EACH * dir, WALK))
        local x, y, z = V.point(s.places, s.head, HOME)
        core.play_sound("wasteland:tobia_ride", x, y + 3, z)
        sound("verme_braccio", x, z)
        barks(s, "copia")
    end
    for i = #s.copies, 1, -1 do
        local c = s.copies[i]
        c.t += dt
        if c.arm == "" and c.t > 0.5 then
            c.arm = "alza"
            all(string.format("braccio\t%d\talza\t%.1f\t%.2f", c.id, (c.from + c.to) / 2, WALK / 2 - 0.5))
            if s.inside == 0 then says(s.p, "Un braccio! Vuole quello nuovo: arpione, clic sinistro.") end
        elseif c.arm == "alza" and c.t > WALK / 2 then
            table.remove(s.copies, i)
            all("braccio\t" .. c.id .. "\tprende")
            local x, _, z = V.point(s.places, s.head, (c.from + c.to) / 2)
            sound("verme_mastica", x, z)
            barks(s, "preso")
        elseif c.t > WALK then
            table.remove(s.copies, i)
            s.inside += 1
            all(string.format("dentro\t%d\t%d", c.id, s.inside))
            local x, _, z = V.point(s.places, s.head, c.to)
            sound("verme_strappo", x, z)
            core.heal(s.p, 3)
            if s.inside < WANTED then barks(s, "dentro") else
                says(s.p, "Tobia: «Cinque di me nello stesso motore. Non so lui, ma io non ne reggo uno a cena.»")
                s.does, s.dt = "tossisce", 0
                s.fires, s.swing = {}, nil
                sound("verme_ruggito", x, z)
            end
        end
    end
end

-- ------------------------------------------------ beside it: parts one and two
local function beside(s: Fight, dt: number)
    local x, _, z = core.player_pos(s.p)
    if x == nil or z == nil then return end
    local n = part()
    if s.does == "sotto" then
        local d = B.driving[s.p]
        s.v = math.clamp((if d then d.v else 0) + (z - 12 - s.head) * 0.8, 0, 32)
        if s.barks < s.t then barks(s, "strada") end
        if s.dt > 4.5 and d and d.v > 8 then return erupts(s) end
        if s.dt > 16 and s.dt - dt <= 16 then says(s.p, "Si sente sotto le ruote. Esce solo se corri: Maiusc dà gas.") end
        return
    end
    goes_on(s)
    if s.does == "esce" then
        s.v = 25
        if not s.broke and s.dt >= T_OUT then
            s.broke = true
            local ex, _, ez = V.point(s.places, s.head, 0)
            sound("verme_sfonda", ex, ez)
            sound("verme_ruggito", ex, ez)
            for p in B.driving do
                local ax, _, az = core.player_pos(p)
                if ax and az and (ax - ex) ^ 2 + (az - ez) ^ 2 < 49 then hurts(s, p, 3, if ax > ex then 12 else -12, 10, 1) end
            end
        end
        if s.dt > T_OUT + 1.6 then s.does, s.dt = "fuori", 0 end
        touches(s)
        return
    end
    -- It keeps abreast, with what is wanted of it by the player's side: neither can be left behind for good.
    local behind = s.head - z
    local want = HOME
    if n == 1 then
        local best = math.huge
        for k, i in V.CISTERNS do
            local b = V.behind(i)
            if not s.torn[k] and math.abs(b - behind) < best then best, want = math.abs(b - behind), b end
        end
    end
    s.v += math.clamp(math.clamp(18.5 + (want - behind) * 0.35, 13, 25) - s.v, -9 * dt, 9 * dt)
    if s.does == "tossisce" then
        if s.dt > 3.4 then begins(s, 3) end
        return
    end
    touches(s)
    rope_holds(s, dt)
    attacks(s, dt, if n == 1 then 3.4 else 5)
    if n == 2 then boards(s, dt) end
    if S ~= s or s.does ~= "fuori" then return end
    if s.barks < s.t and n == 1 then barks(s, "strada") end
    if s.head > s.dive and select(2, V.line(s.places, s.head - V.LONG)) < Y - 5 then
        if s.after == "due" then
            s.after = ""
            begins(s, 2)
        else under(s) end
    end
end

-- ------------------------------------------------ the mouth: part three
local FROM = L.CANYON - 640
local JAM = L.MOUTH + 1
local function flight(s: Fight)
    local i = 0
    for p in B.driving do
        core.player_place(p, L.road(FROM) + i * 4, Y + 0.2, FROM - i * 3, 0, 0, 1)
        i += 1
    end
    s.does, s.dt, s.head, s.v, s.next, s.chews = "arriva", 0, FROM - 60, 0, 3, 0
    lays(s, { { z = FROM - 900, side = 0, y = V.UP }, { z = L.MOUTH + 400, side = 0, y = V.UP } })
    all("tobia\tdietro")
end
local function gorge(s: Fight)
    s.head, s.v, s.does, s.dt = JAM, 0, "incastra", 0
    s.falling = {}
    lays(s, { { z = FROM - 900, side = 0, y = V.UP }, { z = L.MOUTH + 400, side = 0, y = V.UP } })
    all("incastra")
    local x, _, z = V.point(s.places, s.head, 0)
    sound("verme_sfonda", x, z)
    sound("verme_ruggito", x, z)
    B.pulls(s.p, 16, 2.8)
end
local function chased(s: Fight, dt: number)
    local x, _, z = core.player_pos(s.p)
    if x == nil or z == nil then return end
    if s.does == "arriva" then
        if s.dt > 1.8 then
            s.does, s.dt = "insegue", 0
            sound("verme_ruggito", x, z - 40)
            says(s.p, "Tobia: «Ha smesso di scappare. Adesso scappiamo noi: dritto, fino alla gola, dove la strada si stringe!»")
            s.barks = s.t + 7
        end
        return
    end
    local gap = z - s.head
    s.chews -= dt
    s.v = if s.chews > 0 then 7 else math.clamp(19 + (gap - 17) * 0.5, 11, 29)
    if gap < 5.5 and s.chews <= 0 then
        s.chews = 1.6
        sound("verme_mastica", x, z)
        all("morde")
        hurts(s, s.p, 3, 0, 15, 1)
    end
    s.next -= dt
    if s.next <= 0 and gap < 45 then
        s.next = 1.55
        local d = B.driving[s.p]
        local v = if d then d.v else 15
        local wide = L.pass(z + v * 1.25) or 13
        local tz = z + v * 1.25 + 1
        local side = math.clamp(x - V.road(z), -wide + 2, wide - 2)
        falls_on(s, V.road(tz) + side, tz, 1.25)
        if wide > 9 then falls_on(s, V.road(tz) + side + (if side > 0 then -1 else 1) * (5 + math.random() * 2), tz + 3, 1.35) end
        sound("camion_getta", x, z - 12)
    end
    things_fall(s, dt)
    if s.barks < s.t then barks(s, "fuga") end
    if s.head > JAM - 3 and z > L.MOUTH + 7 then return gorge(s) end
    if s.head > JAM - 3 then s.head, s.v = JAM - 3, 0 end
end
local FAN = { 1.35, 0.85 }                       -- red, then fire
local function burns(s: Fight)
    local hx, hz = V.heading(s.places, s.head)
    local ax, _, az = V.point(s.places, s.head, 0)
    for p in B.driving do
        local x, _, z = core.player_pos(p)
        if x == nil or z == nil then continue end
        local dx, dz = x - ax, z - az
        local right, ahead = -dx * hz + dz * hx, dx * hx + dz * hz
        local far, turn = math.sqrt(dx * dx + dz * dz), math.atan2(right, ahead)
        if ahead < 0 or far > V.REACH then continue end
        for k = 1, V.LANES do
            if k % 2 == s.lanes and math.abs(turn - V.lane(k)) < 0.14 then hurts(s, p, 3, hx * 6, hz * 6, 1) end
        end
    end
end
local PATTERN = { { "sputa", "sputa", "aperta" }, { "fuoco", "fuoco", "aperta" }, { "fuoco", "sputa", "fuoco", "aperta" } }
local function does_next(s: Fight)
    local list = PATTERN[math.min(s.pulls + 1, PULLS)]
    s.step = s.step % #list + 1
    s.does, s.dt, s.burnt, s.next = list[s.step], 0, false, 0.2
    if s.does == "fuoco" then
        s.lanes = 1 - s.lanes
        all(string.format("ventaglio\t%d\t%.2f\t%.2f", s.lanes, FAN[1], FAN[2]))
        local x, _, z = V.point(s.places, s.head, 0)
        sound("spurgo_conato", x, z)
    elseif s.does == "aperta" then
        all("aperta\t1")
        says(s.p, ({ "Tobia: «La tengo aperta io! Il cuore, mentre mastica me!»", "Tobia: «Ancora! Non mi digerisce. Ci sta provando con il quarto.»",
                     "Tobia: «L'ultima! Qui dentro ho finito le copie. Adesso comincio a tenerci!»" })[s.pulls + 1])
        local x, y, z = V.point(s.places, s.head, 0)
        core.play_sound("wasteland:tobia_ride", x, y, z)
    end
end
local function stuck(s: Fight, dt: number)
    local x, _, z = core.player_pos(s.p)
    if x == nil or z == nil then return end
    local ax, _, az = V.point(s.places, s.head, 0)
    local hx, hz = V.heading(s.places, s.head)
    things_fall(s, dt)
    if s.does == "incastra" then
        if s.dt > 1.4 and s.dt - dt <= 1.4 then
            says(s.p, "Tobia: «È incastrato. Io entro. Non fare quella faccia: l'altra volta ci ho messo un minuto, a uscirne in dodici.»")
            all("tobia\tbocca")
        end
        if s.dt > 4.5 then does_next(s) end
        return
    elseif s.does == "strazio" then
        if s.pulls >= PULLS then
            s.does, s.dt = "muore", 0
            B.stays(s.p)
            all("aperta\t0")
            all("muore")
            quiet(s)
            -- Seen from in front, whichever way whoever pulled it out was going.
            core.player_place(s.p, ax + hx * 27, Y + 0.2, az + hz * 27, -hx, 0.06, -hz)
            sound("verme_muore", ax, az)
            says(s.p, "Il cuore è fuori. Il Divoratore di strade si spegne, un camion alla volta.")
            return
        end
        if s.dt > 1.6 then
            all("aperta\t0")
            s.step = 0
            does_next(s)
        end
        return
    end
    for p in B.driving do
        local bx, _, bz = core.player_pos(p)
        if bx and bz and (bx - ax) ^ 2 + (bz - az) ^ 2 < 9.5 ^ 2 then hurts(s, p, 2, hx * 13, hz * 13, 1) end
    end
    if s.does == "sputa" then
        s.next -= dt
        if s.next <= 0 and s.dt < 2.4 then
            s.next = 0.8
            local d = B.driving[s.p]
            local lx, _, lz = core.player_look(s.p)
            local v = if d then d.v else 0
            falls_on(s, x + (lx or 0) * v * 0.7, z + (lz or 0) * v * 0.7, 1.2)
            local a = math.random() * math.pi * 2
            falls_on(s, x + math.cos(a) * 6, z + math.sin(a) * 6, 1.4)
            sound("camion_getta", ax, az)
        end
        if s.dt > 4 then does_next(s) end
    elseif s.does == "fuoco" then
        if s.dt > FAN[1] and s.dt < FAN[1] + FAN[2] then
            if not s.burnt then
                s.burnt = true
                sound("verme_fiamma", ax, az)
            end
            burns(s)
        end
        if s.dt > FAN[1] + FAN[2] + 0.35 then does_next(s) end
    elseif s.does == "aperta" then
        rope_holds(s, dt)
        if s.does == "aperta" and s.rope == nil and s.dt > 7 then
            all("aperta\t0")
            says(s.p, "Si è richiusa. Tobia la riapre: arpione alla mano.")
            does_next(s)
        end
    end
end

local function rests(s: Fight)
    core.storage_set("atto2_w", "fine")
    core.storage_set("divora_parte", "")
    core.storage_set("divora_cisterne", "")
    core.storage_set("anime", tostring((tonumber(core.storage_get("anime")) or 0) + 10))
    local c, p = L.PLACES.church, s.p
    ends(s, 5)
    local i = 0
    for q in table.clone(B.driving) do
        B.gets_out(q, { x = c.x + 9 + i * 3, y = Y, z = c.z - 18, yaw = math.pi })
        core.heal(q, 100)
        core.player_place(q, c.x + 0.5 + i, Y, c.z - 1.5, 0, 0, 1)
        i += 1
    end
    core.play_sound("wasteland:campana", c.x, L.G + 17, c.z)
    all("petrolio\t1")
    M.ended(p)
end

local function moves(s: Fight, dt: number)
    s.t += dt
    s.dt += dt
    local x, _, z = core.player_pos(s.p)
    if x == nil or z == nil or B.driving[s.p] == nil then return ends(s, 4) end
    if s.does == "nero" then
        if s.dt > 1.1 then
            if s.after == "daccapo" then
                s.after = ""
                if part() == 3 then flight(s) else
                    core.player_place(s.p, V.road(z), Y + 0.2, z, 0, 0, 1)
                    s.inside = 0
                    begins(s, part())
                end
            elseif s.after == "fuga" then
                s.after = ""
                flight(s)
            else return rests(s) end
        end
    elseif s.does == "muore" then
        if s.dt > 6 then
            s.does, s.dt, s.after = "nero", 0, "fine"
            all("nero")
        end
    elseif part() < 3 then
        if z < L.OPEN - 10 or s.t > 5 and s.does == "fuori" and math.abs(s.head - z) > 330 then
            says(s.p, "Il Divoratore è tornato sotto la sabbia. Aspetta te, sulla strada larga.")
            return ends(s, 6)
        end
        beside(s, dt)
    elseif s.does == "arriva" or s.does == "insegue" then chased(s, dt) else stuck(s, dt) end
    if S ~= s then return end
    s.head += s.v * dt
    s.sent -= dt
    if s.sent <= 0 then
        s.sent = 2
        local text = "linea"
        for _, q in s.places do text ..= string.format("\t%.1f,%.2f,%.2f", q.z, q.side, q.y) end
        all(text)
        core.net.send(s.p, "passeggero\t1")
    end
    all(string.format("verme\t%.2f\t%.2f\t%s\t%d\t%d\t%d", s.head, s.v, s.does, part(), s.inside, s.pulls))
    local ex, ey, ez = V.point(s.places, s.head, 4)
    core.sound_loop_move(s.engine, ex, math.max(ey, Y - 2), ez)
    core.sound_loop_pitch(s.engine, 0.7 + s.v / 45)
    core.sound_loop_gain(s.engine, if s.does == "muore" then math.max(0, 0.9 - s.dt * 0.3) else 0.9)
    core.sound_loop_move(s.drums, x, Y + 2, z)
    if s.does == "muore" then core.sound_loop_gain(s.drums, 0) end
end

table.insert(H.first, fires)
local rides = false
table.insert(W.steps, function(dt: number)
    local s = S
    if s then return moves(s, dt) end
    again -= dt
    if again > 0 then return end
    again = 0.5
    if M.over() then all("petrolio\t1") end
    if not M.allied() then return end
    for p in B.driving do
        core.net.send(p, "passeggero\t1")
        local x, _, z = core.player_pos(p)
        if x and z and z > L.OPEN + 60 and math.abs(x - L.road(z // 1)) < 45 and not M.elsewhere(p) then return M.starts(p) end
        if not rides then
            rides = true
            says(p, "Tobia: «Sto comodo. Guida pure: se cado, ne resta un altro.»")
        end
    end
end)
-- For trying it: in the buggy on the wide road, at that part; 4, with it stuck in the gorge.
local pending: { p: number, n: number, t: number }? = nil
function M.tries(p: number, n: number)
    if S then ends(S, 1) end
    core.storage_set("atto2_w", "1")
    core.storage_set("divora_cisterne", if n > 1 then "1 2 3 4" else "")
    core.storage_set("divora_parte", tostring(math.min(n, 3)))
    B.gives()
    local z = L.OPEN + 90
    if B.driving[p] == nil then B.gets_in(p, { x = L.road(z), y = Y, z = z, yaw = math.pi }) else core.player_place(p, L.road(z), Y + 0.2, z, 0, 0, 1) end
    again = 1
    pending = { p = p, n = n, t = 0.4 }
end
table.insert(W.steps, function(dt: number)
    local w = pending
    if w == nil then return end
    w.t -= dt
    if w.t > 0 then
        again = 1
        return
    end
    pending = nil
    M.starts(w.p)
    local s = S
    if w.n > 3 and s then
        local z = L.MOUTH + 24
        core.player_place(w.p, L.road(z), Y + 0.2, z, 0, 0, 1)
        gorge(s)
    end
end)
return M
