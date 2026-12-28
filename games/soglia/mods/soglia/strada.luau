--!strict
-- The wasteland's battle, on the server (strada_pianta.luau: the road and the
-- plates; strada_schermo.luau: the buggy, its gun, what is seen). The wall runs
-- round in the middle of a ring of road, on wheels, and whoever is here goes after
-- it in a buggy with the harpoon. A plate is taken with it and torn off: with the rope
-- tight, that is, by going the other way from the wall's. Three times:
--
--   1  the plates are bare: hook one, and turn round;
--   2  it runs too fast and keeps them shut with its gears: beside Tobia's truck,
--      the horn; one of his copies goes into the gears, and it slows down and gapes;
--   3  Tobia has hooked it as well, and pulls his way: pull the other. It turns
--      about every so often, and he with it.
--
-- All the while it throws bombs at whoever drives, and one struck in time goes back where it came
-- from; and the harpoon takes hold of the wrecks on the road as well, to be thrown at it: into the
-- gears, they stop them for a while without a copy.
--
-- Bare, the core takes harpoons, bombs and wrecks. The graveyard is the wall's other side (parete.luau).
local L = require("./layout")
local M = require("./mondi")
local P = require("./strada_pianta")
local R = require("./parete")
local W = {}
local I, G = P.I, L.G
local X = M.LIST[I].x
W.I = I
W.PER = 4
W.busy = true
W.still = true
W.longer = 8
W.late = 0                                  -- longer before the cut slips: he is on his way back
W.spares = { cimitero = true, laboratorio = true, basoalth = true } :: { [string]: boolean }
local NEED = 100
local RATE = { 0.20, 0.42, 0.26 }           -- how fast the wall goes round, by act: radians a second
local TOP, BACK = 21, 7                     -- a buggy, ahead and back
local HORN, JAMS = 5.0, 11.0                -- from one copy to the next, and the seconds it holds the gears
local BY = 17                               -- how near the truck the horn is heard

local BUGGY = core.register_model("soglia:buggy", "buggy.gltf")
for _, n in { "buggy_fermo", "torretta", "torretta_argano", "torretta_culla", "torretta_braccio_d", "torretta_braccio_s", "arpione", "fune_w", "manovella",
    "camion", "ruota", "tobia", "rottame", "antenna", "vedetta", "jeep_wreck", "bomb_held", "nocciolo_tobia" } do core.register_model("soglia:" .. n, n .. ".gltf") end
for _, l in { "plain", "happy", "angry", "scared", "sad", "shut", "right" } do core.register_model("soglia:tobia_eyes_" .. l, "tobia_eyes_" .. l .. ".gltf") end
for _, l in { "plain", "happy", "angry", "scared", "sad", "open" } do core.register_model("soglia:tobia_mouth_" .. l, "tobia_mouth_" .. l .. ".gltf") end

type Battle = {
    there: (i: number) -> { number }, tells: (i: number, text: string) -> (), sound: (i: number, name: string) -> (),
    hurts: (p: number, n: number) -> (), bares: (i: number) -> (), points: (i: number) -> number, count: () -> number, open: (i: number) -> boolean,
    core: (i: number, n: number) -> (), bare: (i: number) -> boolean, holds: (i: number, secs: number) -> (),
}
type Driver = { t: number, idle: number, drive: number, x: number, z: number, vx: number, vz: number, v: number, cool: number, again: number }
-- t: when it is there; back: struck, and when it gets to the wall.
type Bomb = { id: number, p: number, t: number, back: number }
local bombs: { Bomb } = {}
local serial, next_bomb = 0, 0.0
local loads: { [number]: number } = {}      -- by place on the road: when there is one again
local carries: { [number]: number } = {}    -- by player: which they have on the roof
local swings: { [number]: number } = {}
type Hook = { plate: number, strain: number, slack: number }
local B: Battle
local T = 0.0
local phase, was, empty = "", 1, 0.0
local cracks = 0.0
local drivers: { [number]: Driver } = {}
local hooks: { [number]: Hook } = {}
local gone: { boolean } = { false, false, false, false }
local turn: P.Turn = { a = 0, rate = 0, t = 0 }
local truck: P.Turn = { a = 0.5, rate = 0.33, t = 0 }
local jam, horn, turns = 0.0, 0.0, 0.0
local said: { { t: number, text: string } } = {}
local spoken = 0.0
local after: { { t: number, run: () -> () } } = {}
local told_weak, told_bombs = false, false
-- Tobia himself: away from his truck (on a roof, in the air), in the core, and a plate gone with him.
local away, inside, prize = false, false, false
W.turn = turn

function W.mine(_: number): boolean return false end
local function round(): number return math.clamp(B.points(I) // W.PER + 1, 1, 3) end
function W.need(): number return NEED end
function W.cracked(): number return cracks end
local function shut(): boolean return phase == "lotta" and round() == 2 and T > jam end
local function sends()
    local text = ""
    for k = 1, #gone do text ..= if gone[k] then "1" else "0" end
    B.tells(I, string.format("strada\t%s\t%d\t%.4f\t%.4f\t%.2f\t%.4f\t%.4f\t%.2f\t%s\t%.2f\t%.2f\t%.1f\t%d", phase, round(), turn.a, turn.rate, turn.t, truck.a, truck.rate, truck.t, text, jam, horn, R.till(I), if away then 1 else 0))
end
local function spins(rate: number)
    turn.a, turn.t, turn.rate = P.turn(turn, T) % (2 * math.pi), T, rate
    sends()
end
local function drives(rate: number) truck.a, truck.t, truck.rate = P.turn(truck, T) % (2 * math.pi), T, rate end
local function says(wait: number, text: string)
    spoken = math.max(T, spoken) + wait
    table.insert(said, { t = spoken, text = text })
    spoken += 3.4
end
local function hush() said, spoken = {}, 0 end
local function later(secs: number, run: () -> ()) table.insert(after, { t = T + secs, run = run }) end
local function sound(name: string, x: number, y: number, z: number) core.play_sound("soglia:" .. name, X + x, y, z) end
-- What somebody did, said to everybody here: whose body it is, 0 for their own.
local function about(p: number, name: string, rest: string)
    local body = core.player_body(p)
    for _, q in B.there(I) do core.net.send(q, `{name}\t{if q == p then 0 elseif body == 0 then -1 else body}\t{rest}`) end
end
-- Where a plate is, and which way its face looks.
local function plate(k: number): (number, number, number, number, number)
    local q = P.PLATES[k]
    local a = P.turn(turn, T)
    local x, z = P.spot(a, q[1], P.FACE * q[3])
    return x, G + q[2], z, math.sin(a) * q[3], math.cos(a) * q[3]
end

-- ------------------------------------------------ the buggies
local function gets_in(p: number)
    if drivers[p] then return end
    local x, _, z = core.player_pos(p)
    if x == nil then return end
    drivers[p] = { t = T, idle = core.sound_loop("soglia:buggy_minimo", x, G + 1, z, 30, 0.45), drive = core.sound_loop("soglia:buggy_corre", x, G + 1, z, 45, 0), x = x, z = z, vx = 0, vz = 0, v = 0, cool = 0, again = 0 }
    core.body_movement(p, BACK, TOP, 0, 8, -25, 12)
    core.body_drive(p, 14, 30, 2.5, 0.6, 1.7, 2.4)
    core.body_model(p, BUGGY)
    core.player_place(p, X + P.YARD[1], G + 1.1, P.YARD[2], 0.75, 0, -0.66)
    core.net.send(p, "strada_guida\t1")
    core.play_sound("soglia:buggy_parte", x, G + 1.6, z)
end
local function lets(p: number, why: string?)
    if hooks[p] == nil then return end
    hooks[p] = nil
    about(p, "strada_corda", `0`)
    if why then
        core.net.send(p, "strada_dice\t" .. why)
        local x, y, z = core.player_pos(p)
        if x then core.play_sound("soglia:corda_strappa", x, y + 1, z) end
    end
end
-- Back to his truck, from there; many: out of the core, with all the others of him.
local function home(x: number, y: number, z: number, many: boolean)
    away, inside = false, false
    B.tells(I, string.format("strada_fuori\t%.1f\t%.1f\t%.1f\t%d", x, y, z, if many then 1 else 0))
end
-- Off that roof.
local function drops(p: number)
    if carries[p] ~= P.TOBIA then return end
    carries[p] = nil
    about(p, "strada_carico", "0")
    local x, y, z = core.player_pos(p)
    home(x or X, (y or G) + 3, z or P.Z, false)
end
local function gets_out(p: number, stays: boolean)
    local d = drivers[p]
    if d == nil then return end
    lets(p)
    drops(p)
    if carries[p] then
        carries[p] = nil
        about(p, "strada_carico", "0")
    end
    drivers[p] = nil
    core.sound_loop_stop(d.idle)
    core.sound_loop_stop(d.drive)
    core.body_drive(p, 0, 0, 0, 0, 0.6, 0)
    core.body_movement(p)
    core.body_model(p, core.model_id("robot:robot"))
    core.net.send(p, "strada_guida\t0")
    if stays then d.again = T + 3 end
end
-- Off the road, or fallen: back on it, further on, already going.
function W.falls(p: number): boolean
    local d = drivers[p]
    local x, _, z = core.player_pos(p)
    if x == nil then return false end
    lets(p, "Di nuovo in strada. La corda non ha retto.")
    if d == nil then
        core.player_place(p, X + 0.5, G + 1.1, 23, 0, 0, -1)
        return true
    end
    local a = math.atan2(x - X, z - P.Z)
    local w = if turn.rate >= 0 then 1 else -1
    core.player_place(p, X + math.sin(a) * P.MID, G + 1.2, P.Z + math.cos(a) * P.MID, math.cos(a) * w, 0, -math.sin(a) * w)
    B.hurts(p, 2)
    return true
end

-- ------------------------------------------------ the harpoon
local function opens()
    if phase ~= "lotta" then return end
    cracks = NEED
    sends()
    B.bares(I)
end
local function cracked(n: number, mine: boolean?)
    if phase ~= "lotta" then return end
    if mine then
        n *= R.takes(I, T)
        R.opens(I, T)
    end
    cracks = math.min(NEED, cracks + n)
    sends()
    if cracks >= NEED then later(0.7, opens) end
end
function W.cracks(n: number) cracked(n * 0.2) end
local function tears(p: number, k: number)
    hooks[p] = nil
    gone[k] = true
    local x, y, z, nx, nz = plate(k)
    about(p, "strada_corda", `0`)
    B.tells(I, string.format("strada_strappo\t%.1f\t%.1f\t%.1f\t%.2f\t%.2f\t%.2f", X + x, y, z, nx, nz, P.turn(turn, T)))
    B.sound(I, "botto")
    sound("lamiera_urto", x, y, z)
    local r = round()
    cracked(if r == 1 then 34 else 50, true)
    local all = true
    for _, g in gone do if not g then all = false end end
    if all then gone = { false, false, false, false } end
    hush()
    if cracks < NEED then
        says(0.2, if r == 1 then "Una piastra in meno. Con tutto il rispetto per chi l'ha montata."
            elseif r == 2 then "Strappata. Dite grazie alla copia. Io le ho già scritto."
            else "La sento cedere. Ancora una volta, ognuno dalla sua parte.")
    end
end
-- Something of the road's, or a bomb of its own, on the wall.
local function lands(x: number, y: number, z: number, n: number, load: boolean)
    B.sound(I, "botto")
    B.tells(I, string.format("strada_botto\t%.1f\t%.1f\t%.1f\t%d", X + x, y, z, if load then 1 else 2))
    if B.bare(I) then B.core(I, if load then 2 else 1) return end
    if phase ~= "lotta" then return end
    if load and shut() then
        -- Into the teeth of them.
        jam = T + 6
        hush()
        says(0, "Negli ingranaggi! Oggi la copia può restare a casa.")
        spins(if turn.rate >= 0 then 0.09 else -0.09)
        later(6, function() if phase == "lotta" and round() == 2 and T > jam then spins(if turn.rate >= 0 then RATE[2] else -RATE[2]) end end)
    end
    cracked(n, true)
end
-- ------------------------------------------------ Tobia, thrown
local function truck_at(): (number, number)
    local a = P.turn(truck, T)
    return X + math.sin(a) * P.TRUCK, P.Z + math.cos(a) * P.TRUCK
end
local function takeable(): boolean return phase == "aperto" and B.bare(I) and not away end
local function takes(p: number)
    away = true
    carries[p] = P.TOBIA
    B.holds(I, 8)
    about(p, "strada_carico", tostring(P.TOBIA))
    sends()
    hush()
    says(0.2, "Sono sul suo tetto. Miri al nocciolo: da qui la vista è ottima. La dignità, meno.")
end
local function bursts()
    local x, y, z = X + 0.5, G + P.CORE, P.Z
    prize = true
    home(x, y, z, true)
    B.sound(I, "botto")
    sound("tobia_ride", 0.5, y, z)
    hush()
    says(1.2, "Rieccomi. Uscendo ho portato via una piastra. Uno di me, almeno.")
end
local function enters()
    if not B.bare(I) then
        home(X + 0.5, G + P.CORE, P.Z, false)
        return
    end
    inside = true
    B.holds(I, P.INSIDE + 2)
    B.tells(I, "strada_dentro")
    B.sound(I, "lamiera_urto")
    hush()
    says(0.3, "Permesso. Buonasera. Buonasera. Buonasera. Vedo che ci conosciamo tutti.")
    -- He laughs when he is struck, and in there he is struck a great deal.
    W.late = 2.6
    next_bomb = math.max(next_bomb, T + P.INSIDE + 2)
    for k, at in P.BLOWS do
        later(at, function()
            if not inside then return end
            sound("tobia_ride", 0.5, G + P.CORE, P.Z)
            sound("lamiera_urto", 0.5, G + P.CORE, P.Z)
            if k == #P.BLOWS then bursts() end
            B.core(I, 1)
        end)
    end
end
local function throws_him(p: number, ox: number, oy: number, oz: number, dx: number, dy: number, dz: number)
    carries[p] = nil
    about(p, "strada_carico", "0")
    local ax, ay, az = X + 0.5 - ox, G + P.CORE - oy, P.Z - oz
    local along = ax * dx + ay * dy + az * dz
    local on = B.bare(I) and along > 2 and math.sqrt(math.max(0, ax * ax + ay * ay + az * az - along * along)) < 6 + along * 0.05
    local tx, ty, tz = X + 0.5, G + P.CORE, P.Z
    if not on then tx, ty, tz = ox + dx * 40, math.max(G + 2, oy + dy * 40), oz + dz * 40 end
    about(p, "strada_lancio", string.format("%.1f\t%.1f\t%.1f\t%d\t%d", tx, ty, tz, P.TOBIA, if on then 1 else 0))
    core.play_sound("soglia:lancio", ox, oy, oz)
    B.holds(I, 3)
    later(0.7, function()
        if on then enters() return end
        home(tx, ty, tz, false)
        hush()
        says(0, "Mancato. Non se la prenda: anch'io ogni tanto non mi trovo.")
    end)
end
local function throws(p: number, ox: number, oy: number, oz: number, dx: number, dy: number, dz: number)
    local kind = carries[p]
    if kind == P.TOBIA then
        throws_him(p, ox, oy, oz, dx, dy, dz)
        return
    end
    carries[p] = nil
    about(p, "strada_carico", "0")
    -- Where it meets the wall's middle, seen from there; past its ends it is lost.
    local a = P.turn(turn, T + 0.7)
    local nx, nz = math.sin(a), math.cos(a)
    local across = dx * nx + dz * nz
    local ax, az = ox - X, oz - P.Z
    local u = if math.abs(across) > 0.05 then -(ax * nx + az * nz) / across else -1
    local tx, ty, tz, on = ox + dx * 55, oy + dy * 55, oz + dz * 55, false
    if u > 0 and u < P.FAR + 20 then
        local x, y, z = ox + dx * u, oy + dy * u, oz + dz * u
        local along = (x - X) * math.cos(a) - (z - P.Z) * math.sin(a)
        if math.abs(along) < 19 and y > G - 1 and y < G + 34 then tx, ty, tz, on = x, y, z, true end
    end
    about(p, "strada_lancio", string.format("%.1f\t%.1f\t%.1f\t%d\t%d", tx, ty, tz, kind, if on then 1 else 0))
    core.play_sound("soglia:lancio", ox, oy, oz)
    if on then later(0.7, function() lands(tx - X, ty, tz, 13, true) end) end
end
-- A bomb, for whoever drives: it goes where they go.
local function bombs_away(p: number)
    serial += 1
    table.insert(bombs, { id = serial, p = p, t = T + P.BOMB, back = 0 })
    about(p, "strada_bomba", string.format("%d\t%.2f", serial, T + P.BOMB))
    sound("avviso", 0, G + 14, P.Z)
end
-- The blow that sends it back: true if there was one to strike, in time or not.
local function strikes(p: number): boolean
    if T < (swings[p] or 0) then return true end
    for _, b in bombs do
        if b.p ~= p or b.back > 0 or b.t - T > P.SOON then continue end
        swings[p] = T + 0.45
        local x, y, z = core.player_pos(p)
        if x == nil then return true end
        if b.t - T > P.STRIKE then
            core.net.send(p, "strada_dice\tTroppo presto: aspetta che il cerchio si chiuda")
            core.play_sound("soglia:spada", x, y + 1, z)
            return true
        end
        b.back = T + 0.8
        about(p, "strada_devia", string.format("%d\t%.2f\t%d", b.id, b.back, if b.t - T < 0.3 then 1 else 0))
        core.play_sound("soglia:spada_forte", x, y + 1, z)
        core.play_sound("soglia:lamiera_urto", x, y + 1, z)
        if #said == 0 and math.random() < 0.35 then says(0, ({ "Rispedita al mittente. Che servizio.", "Ha un bel rovescio. Il muro meno.", "Le restituisce le cose. Mi piace." })[math.random(3)]) end
        return true
    end
    return false
end
local function ticks_bombs()
    for k = #bombs, 1, -1 do
        local b = bombs[k]
        if b.back > 0 then
            if T >= b.back then
                table.remove(bombs, k)
                lands((math.random() - 0.5) * 8, G + 13 + math.random() * 4, P.Z, 11, false)
            end
            continue
        end
        if T < b.t then continue end
        table.remove(bombs, k)
        local x, y, z = core.player_pos(b.p)
        if x == nil or M.where(x) ~= I then continue end
        about(b.p, "strada_scoppia", tostring(b.id))
        core.play_sound("soglia:botto", x, y + 1, z)
        if drivers[b.p] == nil then continue end
        B.hurts(b.p, 4)
        local r = math.max(1, math.sqrt((x - X) ^ 2 + (z - P.Z) ^ 2))
        local out = if r > P.MID then -1 else 1
        core.player_launch(b.p, (x - X) / r * 7 * out, 5, (z - P.Z) / r * 7 * out, 0.5)
        local h = hooks[b.p]
        if h then h.strain *= 0.4 end
    end
end
local function fires(p: number, w: { string })
    local d = drivers[p]
    local x, y, z = core.player_pos(p)
    if d == nil or x == nil or T < d.cool then return end
    local n: { number } = {}
    for i = 2, 7 do
        local v = tonumber(w[i])
        if v == nil or v ~= v or math.abs(v) > 1e5 then return end
        table.insert(n, v)
    end
    local l = math.sqrt(n[4] ^ 2 + n[5] ^ 2 + n[6] ^ 2)
    if l < 0.5 or (n[1] - x) ^ 2 + (n[2] - y) ^ 2 + (n[3] - z) ^ 2 > 24 * 24 then return end
    local ox, oy, oz, dx, dy, dz = n[1], n[2], n[3], n[4] / l, n[5] / l, n[6] / l
    d.cool = T + P.EVERY
    if hooks[p] then
        lets(p)
        return
    end
    if carries[p] then
        throws(p, ox, oy, oz, dx, dy, dz)
        return
    end
    -- How far off the line something is, for how far it is: less than 1 is hit.
    local function off(tx: number, ty: number, tz: number, wide: number): number
        local ax, ay, az = tx - ox, ty - oy, tz - oz
        local along = ax * dx + ay * dy + az * dz
        if along < 2 or (tx - x) ^ 2 + (tz - z) ^ 2 > P.FAR * P.FAR then return 99 end
        return math.sqrt(math.max(0, ax * ax + ay * ay + az * az - along * along)) / (wide + along * 0.05)
    end
    local tx, ty, tz, got = ox + dx * 50, oy + dy * 50, oz + dz * 50, "no"
    local hx, hz = truck_at()
    if takeable() and off(hx, G + 4.5, hz, 4.5) < 1 then
        tx, ty, tz, got = hx, G + 4.5, hz, "tobia"
        d.cool = T + 0.8
        takes(p)
    elseif B.bare(I) then
        if off(X + 0.5, G + P.CORE, P.Z, 4.5) < 1 then
            tx, ty, tz, got = X + 0.5, G + P.CORE, P.Z, "cuore"
            later(0.25, function()
                if not B.bare(I) then return end
                B.core(I, 1)
                B.sound(I, "botto")
            end)
        end
    elseif phase == "lotta" then
        local best = 1.0
        local hit = 0
        for k = 1, #P.PLATES do
            if gone[k] then continue end
            local px, py, pz, nx, nz = plate(k)
            local o = off(X + px, py, pz, 3.6)
            if o < best and nx * (x - X - px) + nz * (z - pz) > 4 then best, hit, tx, ty, tz = o, k, X + px, py, pz end
        end
        if hit > 0 then
            if shut() then
                got = "chiuso"
                core.net.send(p, "strada_dice\tGli ingranaggi la tengono chiusa: serve una copia di Tobia")
            else
                got = "preso"
                hooks[p] = { plate = hit, strain = 0, slack = 0 }
                about(p, "strada_corda", `{hit}`)
            end
        end
    end
    -- A wreck on the road, if one looks at it: the nearest thing wins.
    if got == "no" or got == "chiuso" then
        local best = 1.0
        for k = 1, #P.LOADS do
            if T < (loads[k] or 0) then continue end
            local lx, lz = P.lies(k)
            local o = off(X + lx, G + 1.8, lz, 2.6)
            if o < best then best, tx, ty, tz, got = o, X + lx, G + 1.8, lz, "carico" .. k end
        end
        local k = tonumber(string.sub(got, 7))
        if string.sub(got, 1, 6) == "carico" and k then
            loads[k] = T + P.NEW
            carries[p] = k
            d.cool = T + 0.7
            B.tells(I, string.format("strada_vuoto\t%d\t%.1f", k, T + P.NEW))
            about(p, "strada_carico", tostring(k))
        end
    end
    about(p, "strada_tiro", string.format("%.1f\t%.1f\t%.1f\t%s", tx, ty, tz, got))
    core.play_sound("soglia:arpione_spara", x, y + 1.9, z)
    if got ~= "no" then core.play_sound("soglia:" .. (if got == "chiuso" then "lamiera_urto" else "arpione_prende"), tx, ty, tz) end
end
-- One tick of a rope: how hard it is pulled the other way from where the plate goes.
local function pulls(p: number, h: Hook, dt: number)
    local d = drivers[p]
    local x, _, z = core.player_pos(p)
    if d == nil or x == nil then return end
    local px, _, pz, nx, nz = plate(h.plate)
    local rx, rz = x - X - px, z - pz
    local far = math.sqrt(rx * rx + rz * rz)
    if far > P.FAR + 12 then lets(p, "Troppo lontano: la corda si è spezzata") return end
    if (nx * rx + nz * rz) / math.max(1, far) < -0.25 then lets(p, "La piastra è girata dall'altra parte: la corda si è spezzata") return end
    -- The plate's own way, and how much of the buggy's is against it.
    local ox, oz = px, pz - P.Z
    local vx, vz = oz * turn.rate, -ox * turn.rate
    local way = if turn.rate >= 0 then 1 else -1
    local r = math.max(1, math.sqrt((x - X) ^ 2 + (z - P.Z) ^ 2))
    local along = (d.vx * (z - P.Z) - d.vz * (x - X)) / r * way
    local apart = math.sqrt((d.vx - vx) ^ 2 + (d.vz - vz) ^ 2)
    local good = along < -4 and apart > 9
    h.strain = math.max(0, h.strain + dt * (if good then math.clamp((apart - 6) / 14, 0.4, 1.3) else -0.35))
    if h.strain >= P.PULLS * (if round() == 3 then 1.25 else 1) then tears(p, h.plate) end
end
local function horns(p: number)
    local d = drivers[p]
    local x, y, z = core.player_pos(p)
    if d == nil or x == nil then return end
    if strikes(p) then return end
    core.play_sound("soglia:camion_clacson", x, y + 1, z)
    if takeable() then
        local hx, hz = truck_at()
        if (x - hx) ^ 2 + (z - hz) ^ 2 > BY * BY then return end
        if carries[p] then core.net.send(p, "strada_dice\tPrima lancia quello che hai sul tetto") else takes(p) end
        return
    end
    if phase ~= "lotta" or round() ~= 2 or T < horn then return end
    local a = P.turn(truck, T)
    local tx, tz = math.sin(a) * P.TRUCK, P.Z + math.cos(a) * P.TRUCK
    if (x - X - tx) ^ 2 + (z - tz) ^ 2 > BY * BY then
        core.net.send(p, "strada_dice\tTroppo lontano: suona accanto al camion di Tobia")
        return
    end
    horn = T + HORN + JAMS
    B.tells(I, string.format("strada_copia\t%.2f", T))
    sound("tobia_ride", tx, G + 4, tz)
    hush()
    says(0, ({ "Vado io. Cioè, va lui.", "Un'altra copia. Sono generoso con me stesso.", "Questa aveva degli impegni. Li ha disdetti." })[math.random(3)])
    later(1.3, function()
        if phase ~= "lotta" then return end
        jam = T + JAMS
        B.sound(I, "lamiera_urto")
        spins(if turn.rate >= 0 then 0.09 else -0.09)
        later(JAMS, function() if phase == "lotta" and round() == 2 then spins(if turn.rate >= 0 then RATE[2] else -RATE[2]) end end)
    end)
end
core.event.on("core:net_message", function(ev)
    local text = ev.text :: string
    if string.sub(text, 1, 7) ~= "strada_" or B == nil then return end
    local w = string.split(text, "\t")
    local p = ev.player :: number
    local x, y, z = core.player_pos(p)
    if x == nil or M.where(x) ~= I then return end
    if w[1] == "strada_arpione" then fires(p, w)
    elseif w[1] == "strada_clacson" then horns(p)
    elseif w[1] == "strada_buggy" then
        if drivers[p] then
            local d = drivers[p]
            if d.v < 6 then gets_out(p, true) end
        elseif (x - X - P.YARD[1]) ^ 2 + (z - P.YARD[2]) ^ 2 < 25 and y < G + 4 then gets_in(p) end
    end
end)

-- ------------------------------------------------ how it goes
local function begins(first: boolean)
    cracks, phase, jam, horn = 0, "lotta", 0, 0
    gone = { false, false, false, false }
    turns = T + 12
    next_bomb = math.max(next_bomb, T + (if first then 14 else 5))
    local r = round()
    W.late = 0
    if prize then
        prize = false
        gone[1], cracks = true, if r == 1 then 34 else 50
    end
    drives(if r == 3 then RATE[3] * 1.0 else 0.33)
    spins(RATE[r])
    if not first then return end
    if r == 1 then
        says(0.8, "Buonasera. Il muro corre, io corro, lei salga sul buggy: c'è una corsia libera.")
        says(0, "Arpioni una piastra, poi inverta la marcia. Lui di qua, lei di là.")
        says(9, "Dall'altra parte qualcuno taglia. Con molta eleganza, direi.")
    elseif r == 2 then
        says(0.8, "Ha accelerato, e tiene le piastre chiuse con gli ingranaggi.")
        says(0, "Si affianchi e suoni il clacson. Ho una copia che non aspetta altro. Non lo sa ancora.")
    else
        says(0.8, "Adesso l'ho arpionato anch'io. Io tiro nel suo verso, lei tiri nell'altro.")
        says(0, "Ogni tanto si gira. Mi giro anch'io: sono un uomo di parola.")
    end
end
function W.opened()
    for p in hooks do lets(p) end
    phase = "aperto"
    after = {}
    hush()
    spins(0.07)
    drives(0.2)
    says(0.3, "È aperto. Mi arpioni e mi lanci dentro, per cortesia. Al resto penso io. Tutti io.")
    says(3, "Se preferisce, va bene anche un arpione. Non mi offendo. Qualcuno di me, forse.")
end
function W.hidden()
    if inside then bursts() end
    for p in drivers do drops(p) end
    local r = round()
    if r == was then says(0, "Si è richiuso. Poco male, un altro giro: sono qui per questo.") end
    begins(r ~= was)
    was = r
end
function W.closed()
    for p in hooks do lets(p) end
    if inside then bursts() end
    for p in drivers do drops(p) end
    prize = false
    phase = "fine"
    after = {}
    hush()
    spins(0)
    says(1.0, "Si è fermato. Di là c'era qualcuno. Per una volta non avevo voglia di ridere.")
end
function W.resets()
    if B == nil then return end
    for p in drivers do gets_out(p, false) end
    phase, was, empty, after, hooks, bombs, loads = "", 1, 0, {}, {}, {}, {}
    away, inside, prize = false, false, false
    hush()
end
function W.lure(): (number?, number?) return nil, nil end
function W.caught() end
W.title = "schegge"
-- On the road, where whoever drives is about to be.
function W.blow(list: { number }, hard: number, mark: (kind: string, delay: number, x: number, z: number, r: number, hurt: number, high: number) -> ())
    for _, p in list do
        local x, _, z = core.player_pos(p)
        if x == nil then continue end
        local d = drivers[p]
        if d == nil then
            mark("scheggia", 1.6, x, z, 2.6, 3, 0)
            continue
        end
        local a = math.atan2(x - X, z - P.Z)
        local r = math.max(P.IN, math.sqrt((x - X) ^ 2 + (z - P.Z) ^ 2))
        local av = (d.vx * (z - P.Z) - d.vz * (x - X)) / (r * r)
        for n = 0, 2 + hard // 2 do
            local late = 1.5 + n * 0.35
            local b = a + av * late
            local out = P.MID + (math.random() - 0.5) * 12
            mark("scheggia", late, X + math.sin(b) * out, P.Z + math.cos(b) * out, 3.0, 4, 0)
        end
    end
end

local sweep, posts = 0.0, 0.0
function W.tick(t: number, dt: number, battle: Battle)
    T, B = t, battle
    for k = #after, 1, -1 do
        local a = after[k]
        if a and T >= a.t then
            table.remove(after, k)
            a.run()
        end
    end
    local list = B.there(I)
    local here: { [number]: boolean } = {}
    for _, p in list do here[p] = true end
    for p in drivers do if not here[p] then gets_out(p, false) end end
    local s = said[1]
    if s and T >= s.t then
        table.remove(said, 1)
        B.tells(I, `dice\tTobia: «{s.text}»`)
    end
    for p, d in drivers do
        local x, y, z = core.player_pos(p)
        if x == nil then continue end
        local k = math.min(1, dt * 8)
        d.vx += ((x - d.x) / dt - d.vx) * k
        d.vz += ((z - d.z) / dt - d.vz) * k
        d.x, d.z = x, z
        d.v = math.sqrt(d.vx ^ 2 + d.vz ^ 2)
        local q = math.clamp(d.v / TOP, 0, 1.4)
        core.sound_loop_move(d.idle, x, y + 0.5, z)
        core.sound_loop_move(d.drive, x, y + 0.5, z)
        core.sound_loop_gain(d.idle, 0.4 * (1 - math.min(1, q * 2)))
        core.sound_loop_gain(d.drive, math.min(0.5, q * 1.2))
        core.sound_loop_pitch(d.drive, 0.6 + q * 0.75)
        if y < G - 5 then W.falls(p) end
    end
    if phase == "fine" then return end
    if #list == 0 or not B.open(I) then
        empty += dt
        if empty > 5 and phase ~= "" then
            phase, after, hooks = "", {}, {}
            away, inside, prize = false, false, false
            hush()
        end
        return
    end
    empty = 0
    if phase == "" then
        was = round()
        begins(true)
    end
    for _, p in list do
        local x, y, z = core.player_pos(p)
        if x and drivers[p] == nil and (x - X - P.YARD[1]) ^ 2 + (z - P.YARD[2]) ^ 2 < 5 and y < G + 3 then gets_in(p) end
    end
    for p, h in hooks do pulls(p, h, dt) end
    ticks_bombs()
    if T > next_bomb then
        next_bomb = T + math.max(4.5, 8 - 0.5 * B.count()) + math.random() * 2
        for p, d in drivers do if d.v > 3 or T - d.t > 12 then bombs_away(p) end end
        -- The first time, how it is done.
        if serial > 0 and not told_bombs then
            told_bombs = true
            hush()
            says(0, "Le tira delle bombe. Quando il cerchio si chiude, gliela rimandi: tasto destro.")
            says(6, "E la roba per strada è di tutti: la arpioni, e la tiri in faccia al muro.")
        end
    end
    if phase == "lotta" and round() == 3 and T > turns then
        turns = T + 14
        B.sound(I, "avviso")
        B.tells(I, "strada_verso")
        later(1.2, function()
            if phase ~= "lotta" then return end
            spins(-turn.rate)
            drives(-truck.rate)
            for p in hooks do lets(p, "Il muro si è girato: la corda si è allentata") end
        end)
    end
    if R.weak(I, T) ~= told_weak then
        told_weak = not told_weak
        if told_weak then says(0, "Da questa parte si è aperta una crepa. Non sono stato io. Colpisca lì!") end
        sends()
    end
    posts -= dt
    if posts <= 0 then
        posts = 0.1
        for p in drivers do
            local h = hooks[p]
            core.net.send(p, string.format("strada_tira\t%.2f", if h then math.clamp(h.strain / (P.PULLS * (if round() == 3 then 1.25 else 1)), 0, 1) else -1))
        end
    end
    sweep -= dt
    if sweep > 0 then return end
    sweep = 0.5
    sends()
    for _, q in list do
        local text = "strada_guidano"
        for p in drivers do if p ~= q then text ..= "\t" .. core.player_body(p) end end
        core.net.send(q, text)
    end
end
return W
