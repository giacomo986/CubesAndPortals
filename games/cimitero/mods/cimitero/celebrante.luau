--!strict
-- The Celebrante: who read the bride her vows from the end to the beginning,
-- and killed her with them. It stood up in the priest's place, in wax and black
-- vestments, three times as tall; and it has never finished that mass.
--
-- He is met in a cathedral of his own (layout.luau, L.DUOMO; the way there is duomo.luau's) once the clock has struck, and
-- the bride is on the player's side: nothing can hurt her, his choir is hers to cut down, all over the church, and she
-- answers him.
--
-- Twelve candles go round his head (nozze.luau draws them, there is no other
-- sign of how he is); struck enough, one goes out. In three parts, and in each there is something else to be struck first
-- (punti.luau), or he hardly minds; and a great blow that nobody can stand under:
--   the mass         a vow covers him, read from books on desks all round the church. With the last of them broken it breaks.
--                    His flames struck back, and his choir brought down, wear the books out too.      The great blow: the litany,
--                    fire across the nave in bands, first some and then the others
--   the procession   with eight left. Three anchors hold a bell over the nave; broken -- by blades, or by him, who runs without
--                    looking -- it comes down on him.      The great blow: a censer as big as a house, down the nave and back
--   the blessing     with four he turns the church over (rovescio.luau), and it is fought on the vaults. Hearts of wax feed a sun over him:
--                    broken in time, it falls on him.      Or else, the great blow: everywhere, but where the bride has cleared it
--
-- Each blow is said before, where it lands is red (zone.luau), and after most of them he is open. Whoever falls begins again
-- from the part they had come to. In the end somebody comes who does not let the bride go, and does not say why.
local L = require("./layout")
local K = require("./compagnia")
local C = require("./cose")
local V = require("./volti")
local Talk = require("./talk")
local F = require("./faces")
local Z = require("./zone")
local P = require("./punti")
local V_ = require("./rovescio")               -- the church turned over: when what happens in it does
type Body = K.Body
local M = {}
-- Once all is said: the way home (init.luau).
M.done = function(_: number) end :: (number) -> ()
local T = K.new()

K.kind("celebrante", 1000, 2.0)
K.kind("corista", 14, 1.7)
K.kind("corista_rotto", 14, 1.7)
K.model("turibolo")
K.model("cero")
core.register_item("cimitero:chiave", 1)
K.model("chiave_held")

local FALCE = "cimitero:falce"
local BODY = 1.25                            -- how far from his middle he is still him
local WORTH = { 24, 30, 28 }                 -- what puts a candle out, in each part
-- What he reads, as he reads it; and as she says it.
local VOWS = {
    { ".erpmes eledef itresse id ottemorP", "Prometto di esserti fedele sempre." },
    { ".erolod len e aioig alleN", "Nella gioia e nel dolore." },
    { ".aittalam allen e etulas alleN", "Nella salute e nella malattia." },
    { ".irapes ic non etrom éhcniF", "Finché morte non ci separi." },
}

type Room = { x: number, y: number, z0: number, z1: number, half: number }
local stage, stage_t = "vuota", 0.0          -- vuota, attesa, arriva, lotta, volta, cade, torna, dopo
local room: Room = L.NAVE
local him: Body? = nil
local her = 0
local lit, wound, poise = 12, 0.0, 0.0
local most = 2                               -- candles that may go out before he gets up again
local desks = 0                              -- how many books this vow was read from
local bell, bell_t = "", 0.0                 -- the great bell: su, cade, posa
local sun, sun_t, great = 0.0, 0.0, 0.0      -- the sun over him; and how long since a great blow
local resume = 12                            -- how many burn as the next try begins
local vow, vows, out = 0.0, 0, 0             -- how whole it is, how many he has read, and how many candles went out in this opening
local target, rests, last = 0, 1.0, ""
local owed = ""                              -- a move due before any other
local music, away = 0, 0.0
local met: { [number]: boolean } = {}
local broken: { { number } } = {}            -- columns that are down
local made = 0

local function say(...: any) core.net.send(0, "nozze\t" .. table.concat({ ... }, "\t")) end
local function at(x: number, y: number, z: number): string return string.format("%.2f\t%.2f\t%.2f", x, y, z) end
local function sound(name: string, x: number, y: number, z: number) core.play_sound("cimitero:" .. name, x, y + 1.4, z) end
local function goes(what: string) stage, stage_t = what, 0 end
local function part(): number return if lit > 8 then 1 elseif lit > 4 then 2 else 3 end
local function quick(): number return if part() == 3 then 1.2 else 1 end
local function plays(name: string?)
    if music ~= 0 then core.sound_loop_stop(music) end
    music = if name then core.sound_loop("cimitero:" .. name, room.x, room.y + 5, (room.z0 + room.z1) / 2, 70, 0.55) else 0
end
local function here(x: number, y: number, z: number): boolean
    if L.upside(room.z0) then return L.upside(z) end
    return z > L.DUOMO.z0 + 2 and z < L.DUOMO.z1 and y > room.y - 3
end
local function guests(): { number }
    local list = {}
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x and y and z and core.health(p) > 0 and here(x, y, z) then table.insert(list, p) end
    end
    return list
end
local function kept(x: number, z: number): (number, number)
    return math.clamp(x, room.x - room.half, room.x + room.half), math.clamp(z, room.z0 + 1, room.z1 - 1)
end
local function stands(b: Body)
    local x, y, z = core.mob_pos(b.id)
    if x and y and z then core.mob_place(b.id, x, y, z) end
end
-- Where his head is as he does each thing: how high, how far before him.
local HEAD: { [string]: { number } } = {
    aperto = { 2.7, 2.2 }, crolla = { 4.1, 1.0 }, incastrato = { 2.8, 2.4 }, corre = { 4.1, 1.4 }, corre_carica = { 4.2, 1.2 }, passo = { 4.9, 0.3 },
    schianta = { 3.7, 1.7 }, schianta_carica = { 4.8, -0.7 }, spazza = { 4.6, 0.4 }, capovolge = { 4.6, -1.1 }, cade = { 2.6, 0 }, piove = { 4.6, -1.2 },
    afferra = { 2.9, 1.5 }, piomba = { 4.6, -0.6 }, atterra = { 2.9, 1.5 },
    litania = { 5.6, -1.2 }, suona = { 4.2, 0.6 }, raccoglie = { 4.9, 1.8 }, libera = { 5.4, -1.8 }, strappo = { 4.4, 0.4 }, si_alza = { 4.5, 0.3 },
}
local told: () -> ()
local function does(b: Body, what: string, clip: string)
    b.does, b.t, b.hits, b.clip = what, 0, 0, clip
    core.mob_act(b.id, clip, "")
    if b == him then told() end
end
local function comes(b: Body, seconds: number)
    rests = seconds / quick()
    does(b, "viene", "attesa")
end
local function open(b: Body): boolean return b.does == "aperto" or b.does == "crolla" or b.does == "incastrato" end

function told()
    local b = him
    if b == nil or stage ~= "lotta" and stage ~= "arriva" and stage ~= "attesa" and stage ~= "volta" and stage ~= "cade" then return say("ceri", 0, 0, 0, 5, 0, 0) end
    local h = HEAD[b.does] or { 5, 0 }
    -- And for the bar: what covers him now, how whole it is, how many are left of it.
    local guard, stem, of = "", "", 0
    if vow > 0 then guard, stem, of = "leggio", "cel_leggio", desks
    elseif sun > 0 then guard, stem, of = "cuore", "cel_cuore", 3
    elseif bell == "su" and not open(b) then guard, stem, of = "ancora", "cel_ancora", 3 end
    say("ceri", b.id, lit, string.format("%.2f", vow / 100), h[1], string.format("%.2f\t%.2f", b.fx * h[2], b.fz * h[2]), if stage == "lotta" then 1 else 0,
        string.format("%.3f", math.clamp(wound / WORTH[part()], 0, 1)), guard, if of > 0 then string.format("%.2f", P.left(stem, of)) else 0, if of > 0 then #P.list(stem) else 0)
end

-- ------------------------------------------------------------ the church, which he breaks and which is mended
local B_: { [string]: number }
local function cell(u: number, y: number, z: number)
    local id = L.duomo_at(B_, u, y, z) or 0
    if core.get_block(L.AX + u, y, z) ~= id then core.set_block(L.AX + u, y, z, id) end
end
local D = L.DUOMO
local rosy = 0                               -- how much of the great window is gone: rows of it
local function mends()
    for z = D.z0 + 10, D.z1 - 10, 10 do
        for _, s in { -1, 1 } do
            for a = 13, 15 do for dz = -1, 1 do for y = D.y + 2, D.y + 9 do cell(s * a, y, z + dz) end end end
        end
    end
    for u = -11, 11 do for y = D.y + 13, D.y + 36 do for z = D.z1 - 1, D.z1 do cell(u, y, z) end end end
    broken = {}
    rosy = 0
    core.net.send(0, "gloria\trosa\t0")
end
-- The window behind the altar gives way, from its middle outwards.
local function window_goes()
    if rosy <= 0 or rosy > 11 then return end
    for u = -11, 11 do
        for h = -11, 11 do
            local d = math.sqrt(u * u + h * h)
            if d < 10.6 and d // 1 + 1 == rosy then for z = D.z1 - 1, D.z1 do core.set_block(L.AX + u, D.y + 24 + h, z, 0) end end
        end
    end
    rosy += 1
end
local function shuts(shut: boolean)
    L.messa = shut                           -- the doors are duomo.luau's
    if shut then sound("duomo_porta", room.x, room.y, D.z0 + 2) end
end

-- ------------------------------------------------------------ what falls, and what runs along the ground
local function drop(x: number, z: number, late: number, hurts: number, r: number)
    x, z = kept(x, z)
    Z.adds("tonda", x, room.y, z, r + 0.3, 0, 1.15 + late, hurts, "cera", 0, 1, "cel")
end
-- A red circle that is only said: what comes is he.
local function warns(x: number, z: number, r: number, wait: number) Z.adds("tonda", x, room.y, z, r, 0, wait, 0, "", 0, 1, "cel") end
local GREAT: { [string]: string } = { cera = "celebrante_cera", fiamma = "celebrante_colonna", schianto = "celebrante_schianto" }
local function zones_step(dt: number)
    local heard: { [string]: boolean } = {}
    Z.step(dt, guests(), function(g)
        local s = GREAT[g.style]
        if s and not heard[s] then
            heard[s] = true
            sound(s, g.x, room.y, g.z)
            if g.style == "fiamma" then say("scossa", 5) end
        end
    end, "cel")
end

type Ring = { x: number, z: number, r: number, far: number, hurts: number, hit: { [number]: boolean } }
local rings: { Ring } = {}
local WAVE = 8.5
local function ring(x: number, z: number, far: number, hurts: number)
    local none: { [number]: boolean } = {}
    table.insert(rings, { x = x, z = z, r = 0.4, far = far, hurts = hurts, hit = none })
    C.burst("onda", x, room.y, z, WAVE, far, 0)
end
local function rings_step(dt: number)
    for i = #rings, 1, -1 do
        local g = rings[i]
        g.r += WAVE * dt
        for _, p in guests() do
            local x, y, z = core.player_pos(p)
            if x and y and z and not g.hit[p] then
                local d = math.sqrt((x - g.x) ^ 2 + (z - g.z) ^ 2)
                if math.abs(d - g.r) < 0.55 and y - room.y < 0.45 then
                    g.hit[p] = true
                    K.duello.reaches(p, g.hurts, (x - g.x) / math.max(d, 0.1), (z - g.z) / math.max(d, 0.1))
                end
            end
        end
        if g.r > g.far then table.remove(rings, i) end
    end
end

-- ------------------------------------------------------------ his own flames, which can be sent back
type Flame = { x: number, y: number, z: number, vx: number, vz: number, t: number, p: number, back: boolean, key: string }
local flames: { Flame } = {}
local struck: (number, number, number?) -> ()
local function flames_step(dt: number)
    local b = him
    for i = #flames, 1, -1 do
        local f = flames[i]
        f.t += dt
        local gone = f.t > 4
        local gx, gy, gz = core.player_pos(f.p)
        if f.back and b then
            local x, y, z = core.mob_pos(b.id)
            if x and y and z then
                local l = math.max(math.sqrt((x - f.x) ^ 2 + (z - f.z) ^ 2), 0.1)
                f.vx, f.vz = (x - f.x) / l * 19, (z - f.z) / l * 19
                f.y += (y + 3.2 - f.y) * math.min(1, dt * 5)
                if l < 1.3 then
                    gone = true
                    C.burst("fiammata", f.x, f.y - 0.5, f.z, 1.2)
                    sound("celebrante_spegne", x, y + 2, z)
                    struck(f.p, 9, 24)
                end
            end
        elseif gx and gy and gz then
            local l = math.max(math.sqrt((gx - f.x) ^ 2 + (gz - f.z) ^ 2), 0.1)
            local k = math.min(1, dt * (if f.t < 1.6 then 1.9 else 0))
            local v = 8 * quick()
            f.vx += ((gx - f.x) / l * v - f.vx) * k
            f.vz += ((gz - f.z) / l * v - f.vz) * k
            f.y += (room.y + 1.15 - f.y) * math.min(1, dt * 3)
            if l < 0.75 and gy < f.y + 0.4 and gy + 1.8 > f.y then
                gone = true
                C.burst("fiammata", f.x, f.y - 0.6, f.z, 0.6)
                K.duello.reaches(f.p, 4, (gx - f.x) / l, (gz - f.z) / l)
            end
        end
        f.x += f.vx * dt
        f.z += f.vz * dt
        if math.abs(f.x - room.x) > room.half + 3 or f.z < room.z0 - 4 or f.z > room.z1 + 4 then gone = true end
        if gone then
            C.drop(f.key)
            table.remove(flames, i)
        else
            C.light(f.key, C.at(f.x, f.y, f.z), 0.5, 255, if f.back then 220 else 130, if f.back then 160 else 50)
        end
    end
end

-- ------------------------------------------------------------ the censer, at the end of its chain
local cx, cy, cz, ca = 0.0, 0.0, 0.0, 0.0
local function hand(b: Body, x: number, z: number): (number, number)       -- the right one
    return x - b.fz * 1.3 + b.fx * 2.3, z + b.fx * 1.3 + b.fz * 2.3
end
local function censer(b: Body, x: number, y: number, z: number, dt: number)
    local hx, hz = hand(b, x, z)
    local t, d = b.t, b.does
    local gx, gy, gz, pull = hx + b.fx * math.sin(stage_t * 1.6) * 0.5, y + 0.75, hz + b.fz * math.sin(stage_t * 1.6) * 0.5, 6.0
    local yaw = math.atan2(b.fz, b.fx)
    if d == "spazza_carica" then
        gx, gy, gz = x + math.cos(yaw + 2.2) * 3.4, y + 0.6 + math.sin(math.min(1, t) * 3) * 0.6, z + math.sin(yaw + 2.2) * 3.4
    elseif d == "spazza" or d == "gira" then
        gx, gy, gz, pull = cx, cy, cz, 0         -- moved by the blow itself
    elseif d == "schianta_carica" then
        gx, gy, gz = x - b.fx * 1.6, y + 6.2, z - b.fz * 1.6
    elseif d == "schianta" then
        gx, gy, gz, pull = b.g.x, y + 0.05, b.g.z, 26
    elseif d == "corre" or d == "corre_carica" then
        gx, gy, gz, pull = hx - b.fx * 3, y + 0.8, hz - b.fz * 3, 12
    elseif d == "libera" or d == "litania" or d == "raccoglie" then
        -- Round him, by itself.
        gx, gy, gz, pull = x + math.cos(stage_t * 3) * 3.2, y + 2.6 + math.sin(stage_t * 2) * 0.5, z + math.sin(stage_t * 3) * 3.2, 9
    elseif open(b) then
        gx, gy, gz = hx - b.fz * 1.2, y + 0.05, hz + b.fx * 1.2
    end
    if pull > 0 then
        local k = 1 - math.exp(-dt * pull)
        cx, cy, cz = cx + (gx - cx) * k, cy + (gy - cy) * k, cz + (gz - cz) * k
    end
    local up = if open(b) then 0.5 elseif d == "schianta_carica" then 5.0 elseif d == "spazza" or d == "gira" then 2.7 else 3.4
    C.thing("cel_t", "cimitero:turibolo", cx, cy, cz, stage_t * 2, math.sin(stage_t * 3) * 0.12, 0, 1.75)
    C.line("cel_f", "cimitero:catena_sposa", C.on(b.id, up, hx - x, hz - z), C.at(cx, cy + 1.2, cz), 0.32, 0.35)
    C.light("cel_l", C.at(cx, cy + 0.35, cz), if d == "viene" then 0.35 else 0.75, 255, 110, 40)
end

-- ------------------------------------------------------------ the choir
local function choir(n: number)
    local where = P.list("cel_")
    for i = 1, n do
        local d = where[(i - 1) % math.max(#where, 1) + 1]
        local s = if i % 2 == 0 then 1 else -1
        local x, z = kept(if d then d.x - math.sign(d.x - room.x) * 2 else room.x + s * 5, (if d then d.z else (room.z0 + room.z1) / 2) + s * (1.4 + i // 3))
        local b = K.spawn(T, "coro", "corista", x, room.y, z, i)
        if b then
            b.home = "canta"
            b.rests = 2 + i * 1.3
            K.does(b, "rise", "rise")
            C.burst("anima", x, room.y, z)
        end
    end
end
-- What wears the vow out without a blow on its books: the one that is nearest its end.
local function frays(worth: number, p: number)
    local one: P.Point? = nil
    for _, d in P.list("cel_leggio") do if one == nil or d.life < one.life then one = d end end
    if one then P.hurts(one, worth, p) end
end
-- `worth`: what of the vow goes with it.
local function silenced(b: Body, p: number, fx: number, fz: number, worth: number?)
    local x, y, z = core.mob_pos(b.id)
    if x and y and z then
        sound("corista_cade", x, y, z)
        C.burst("anima", x, y, z)
    end
    K.falls(T, b, fx, fz)
    if vow > 0 then frays(worth or 11, p) end
    K.stile.pay(p, 1)
end
local function sings(b: Body, dt: number)
    b.t += dt
    local x, y, z = core.mob_pos(b.id)
    local hp = core.mob_life(b.id)
    if x == nil or y == nil or z == nil or hp == nil then
        T.bodies[b.id] = nil
        return
    end
    local p = K.nearest(x, y, z)
    if hp <= 1 then return silenced(b, if b.p ~= 0 then b.p else p, 0, 1) end
    K.wounds(b, "corista_rotto", 7)
    if K.reels(b, dt) then return end
    local px, _, pz = core.player_pos(p)
    if px == nil then return end
    local dx, dz = px - x, pz :: number - z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    if b.does == "fiato" then
        core.mob_face(b.id, px, pz :: number)
        if b.t > 0.75 then
            K.does(b, "nota", "nota")
            sound("corista_nota", x, y, z)
            C.burst("onda", x, y, z, 7, 4.6, 0)
            C.burst("note", x, y + 1.2, z, 1)
        end
    elseif b.does == "nota" then
        -- The one note, all round and not far: jumped, or left behind.
        local r = 0.4 + 7 * b.t
        if b.hits == 0 and r < 4.6 then
            for _, q in guests() do
                local ax, ay, az = core.player_pos(q)
                if ax and ay and az and math.abs(math.sqrt((ax - x) ^ 2 + (az - z) ^ 2) - r) < 0.5 and ay - room.y < 0.5 then
                    b.hits = 1
                    K.duello.reaches(q, 2, dx / flat, dz / flat)
                end
            end
        end
        if b.t > 0.9 then
            K.does(b, "canta", "canta")
            b.rests = 4 + math.random() * 3
        end
    else
        b.rests -= dt
        core.mob_face(b.id, px, pz :: number)
        if b.rests <= 0 and flat < 5.5 and K.F.may(p, -dx / flat, -dz / flat, flat) then
            K.F.takes(p)
            stands(b)
            K.does(b, "fiato", "fiato")
            K.glint(b)
            sound("corista_fiato", x, y, z)
        elseif b.t > 0.6 then
            b.t = 0
            if flat > 5 then
                K.act(b, "passo")
                local gx, gz = kept(px - dx / flat * 3.6, pz :: number - dz / flat * 3.6)
                core.mob_goto(b.id, gx // 1, room.y, gz // 1)
            else
                K.act(b, "canta")
                stands(b)
                if math.random() < 0.1 then sound("corista_canta", x, y, z) end
            end
        end
    end
end

-- ------------------------------------------------------------ a blow on him
local breaks: (Body) -> ()
local function vow_is()
    if desks > 0 then vow = 100 * P.left("cel_leggio", desks) end
    told()
end
local SPOTS = { { -9.5, 12 }, { 9.5, 26 }, { -9.5, 42 }, { 9.5, 52 }, { 9.5, 10 }, { -9.5, 27 }, { 9.5, 40 }, { -9.5, 55 } }
local function begins_vow(b: Body, voices: number)
    vows += 1
    desks, out, most = if vows == 1 then 3 else 2, 0, 2
    stands(b)
    does(b, "legge", "legge")
    local v = VOWS[if lit <= 1 then 4 else (vows - 1) % 3 + 1]
    b.g.vow = v
    say("voto", v[1])
    say("dice", "Il Celebrante", v[1])
    -- Less, once the priest has read it the right way round (borgo.luau).
    local life = if core.storage_get("borgo:celso_pace") == "1" then 15 else 24
    for i = 1, desks do
        local at_ = SPOTS[((vows - 1) * 3 + i - 1) % #SPOTS + 1]
        P.adds("cel_leggio" .. i, "leggio", room.x + at_[1], room.y, room.z0 + at_[2], life, 0.6, function()
            vow_is()
            if #P.list("cel_leggio") == 0 then breaks(b) end
        end, b.id)
    end
    vow = 100
    local x, y, z = core.mob_pos(b.id)
    if x and y and z then
        sound("celebrante_voto", x, y, z)
        sound("celebrante_say", x, y + 3, z)
    end
    choir(voices)
    told()
end
local function kneels(b: Body, seconds: number)
    stands(b)
    does(b, "crolla", "crolla")
    b.out = seconds
    poise = 0
    told()
end
function breaks(b: Body)
    vow, desks = 0, 0
    if stage ~= "lotta" then return end
    local x, y, z = core.mob_pos(b.id)
    if x == nil or y == nil or z == nil then return end
    say("rompe", at(x, y, z))
    sound("celebrante_spezza", x, y, z)
    say("scossa", 4)
    say("dice", "Lisandra", b.g.vow[2])
    V.feel(her, "angry")
    sound("celebrante_si", x, y, z)
    kneels(b, 6)
end
local ends: () -> ()
local function puts_out(b: Body, p: number)
    local was = part()
    lit -= 1
    out += 1
    wound = 0
    local x, y, z = core.mob_pos(b.id)
    if x and y and z then
        sound("celebrante_spegne", x, y + 2, z)
        say("spegne", at(x + b.fx * (if open(b) then 1.9 else 0), y + (if open(b) then 3.4 else 5), z + b.fz * (if open(b) then 1.9 else 0)))
    end
    say("scossa", 2.5)
    K.stile.gain(p, 10)
    K.stile.pay(p, 3)
    if lit <= 0 then
        ends()
    elseif part() ~= was then
        resume = lit
        owed = if part() == 2 then "chiama" else "capovolge"
        Z.clear("cel")
        comes(b, 0.3)
    elseif open(b) and out >= most then
        does(b, "si_alza", "si_alza")
    end
    told()
end
-- What a blow is worth on him: `on_vow` for what counts otherwise against the vow.
function struck(p: number, worth: number, on_vow: number?)
    local b = him
    if b == nil or stage ~= "lotta" or b.spent then return end
    if vow > 0 then
        if on_vow then frays(on_vow, p) else K.teaches(p, "leggii", "Finché i leggii tengono aperti i suoi libri, il voto lo copre. Rompili, o rimandagli le fiamme.") end
        return
    end
    if sun > 0 then return K.teaches(p, "cuori", "Il sole di cera lo copre. Spacca i cuori che lo nutrono, prima che finisca.") end
    -- Under its bell he is all chasuble: it is worth more to bring that down.
    if bell == "su" and not open(b) then
        worth *= 0.5
        K.teaches(p, "campana", "La campana lo protegge. Spezza le tre ancore, o fagliele travolgere mentre corre.")
    end
    wound += worth
    if b.does == "aperto" then K.act(b, "aperto") end
    if wound >= WORTH[part()] then puts_out(b, p) else told() end
end
T.hit = function(b: Body, m: any, fx: number, fz: number, _: number): (number, boolean)
    if b.g == "coro" then return K.sends(b, m, fx, fz) end
    return -1, false                          -- he is too big to be found so: T.slashed
end
T.shut = function(b: Body): boolean return b.g ~= "coro" or b.spent end
T.stepped = function(b: Body) if b.g == "coro" then K.does(b, "stagger", "stagger"); b.out = 0.6 end end
T.taunted = function() rests = 0 end
T.busy = function(busy: { [number]: number })
    local b = him
    if stage == "lotta" and b and b.does ~= "viene" and not open(b) then busy[target] = (busy[target] or 0) + 1 end
    for _, o in T.bodies do if o.does == "fiato" or o.does == "nota" then busy[target] = (busy[target] or 0) + 1 end end
end
T.slashed = function(p: number, x: number, y: number, z: number, m: any, fx: number, fz: number): boolean
    local any = false
    for _, f in flames do
        local far = math.sqrt((f.x - x) ^ 2 + (f.z - z) ^ 2)
        if not f.back and far < m.reach + 0.6 and math.abs(f.y - y - 1) < 1.9 and (far < 1 or ((f.x - x) * fx + (f.z - z) * fz) / far > -0.2) then
            f.back, f.t, f.p, any = true, 0, p, true
            sound("sposa_ribatte", f.x, f.y, f.z)
            C.burst("scoppio", f.x, f.y, f.z)
            K.stile.gain(p, 14)
        end
    end
    local b = him
    if b == nil or stage ~= "lotta" or b.spent then return any end
    local bx, by, bz = core.mob_pos(b.id)
    if bx == nil or by == nil or bz == nil then return any end
    -- On his hands he is longer than he is tall.
    if open(b) then bx, bz = bx + b.fx * 0.8, bz + b.fz * 0.8 end
    local dx, dz = bx - x, bz - z
    local far = math.max(math.sqrt(dx * dx + dz * dz), 0.05)
    if far > m.reach + BODY or y - by > 6 or far > BODY + 0.4 and (dx * fx + dz * fz) / far < math.min(m.wide, 0.6) then return any end
    local free = vow <= 0 and sun <= 0
    local hx, hz = bx - dx / far * BODY, bz - dz / far * BODY
    core.net.send(0, string.format("urto\t%.2f\t%.2f\t%.2f\t%d", hx, y + 1.3, hz, if free then 0 else 1))
    sound(if free then "colpo" else "parata", hx, y, hz)
    K.stile.hit(p, m.name, b.id, false)
    local worth = m.damage :: number
    if y - room.y > 1.1 then worth *= if part() == 2 then 2 else 1.3 end
    if free and not open(b) then
        poise += worth
        worth *= 0.5
        if poise > 80 and (b.does == "viene" or b.does == "fiamme" or b.does == "piove" or b.does == "schianta") then
            out, most = 0, 1
            kneels(b, 2.6)
        end
    end
    struck(p, worth)
    return true
end

-- ------------------------------------------------------------ his blows
local function picks(flat: number, aside: boolean): string
    if owed ~= "" then
        local it = owed
        owed = ""
        return it
    end
    local n = part()
    -- The great one, each so often.
    if great > (if n == 1 then 24 else 20) and (n == 1 or vow <= 0) and bell ~= "cade" then return if n == 1 then "litania" elseif n == 2 then "suona" else "sole" end
    local odds: { [string]: number }
    if n == 1 then
        odds = { spazza = if flat < 5.5 then 3 else 0, schianta = 1.6, piove = if flat > 5 then 2 else 1, fiamme = if flat > 4 then 2.4 else 0.8 }
    elseif n == 2 then
        odds = { spazza = if flat < 5.5 then 1.6 else 0, schianta = 1.2, corre = 3, gira = if flat < 7 then 2 else 0.6, fiamme = 1 }
    else
        odds = { spazza = if flat < 5.5 then 2 else 0, schianta = 1.6, corre = 1.3, gira = if flat < 7 then 1.8 else 0.5, piove = 1.4, fiamme = 1.2 }
    end
    -- Whoever hides among the aisles is rained on.
    if aside then odds = { piove = 2, fiamme = 1 } end
    odds[last] = nil
    local sum = 0.0
    for _, o in odds do sum += o end
    local k = math.random() * sum
    for name, o in odds do
        k -= o
        if k <= 0 then return name end
    end
    return "schianta"
end
local SUN = 9.5                              -- seconds there are for its hearts
local turns: (Body) -> ()
local MOVES: { [string]: (Body) -> () } = {
    spazza = function(b)
        does(b, "spazza_carica", "spazza_carica")
        b.slot = 0
        K.glint(b)
        local x, _, z = core.mob_pos(b.id)
        if x and z then warns(x, z, 5.6, 1.05 / quick()) end
    end,
    -- Up off the ground, before the altar, and the whole church burns in bands.
    litania = function(b)
        great = 0
        does(b, "litania", "litania")
        say("dice", "Il Celebrante", ".ibon arO")
        local x, y, z = core.mob_pos(b.id)
        if x and y and z then sound("celebrante_litania", x, y, z) end
        for _, p in guests() do K.teaches(p, "litania", "Il rosso è dove brucerà. Le fasce si alternano: passa su quella appena spenta.") end
    end,
    suona = function(b)
        great = 0
        does(b, "suona", "suona")
        b.slot = 0
        say("dice", "Il Celebrante", ".osnecni'L")
        for _, p in guests() do K.teaches(p, "incenso", "Il grande turibolo passa tre volte: esci dalla navata rossa.") end
    end,
    -- What he was before he was a priest: something that burns.
    sole = function(b)
        great = 0
        does(b, "raccoglie", "raccoglie")
        sun, sun_t = 1, 0
        b.g.safe = nil
        local x, y, z = core.mob_pos(b.id)
        if x and y and z then
            sound("celebrante_sole", x, y, z)
            for i = 1, 3 do
                local a = i * 2.094 + math.random()
                local hx, hz = kept(x + math.cos(a) * 9.5, z + math.sin(a) * 10.5)
                if math.abs(hx - x) + math.abs(hz - z) < 5 then hz = z + (if z > (room.z0 + room.z1) / 2 then -8 else 8) end
                P.adds("cel_cuore" .. i, "cuore", hx, room.y + 0.5, hz, 17, 0.6, function(p)
                    if #P.list("cel_cuore") > 0 or him ~= b or sun <= 0 then return end
                    -- It has nothing left to burn: down it comes.
                    sun = 0
                    say("scossa", 8)
                    core.net.send(0, `gloria\tsole\t{b.id}\t-1`)
                    sound("celebrante_libera", room.x, room.y, hz)
                    Z.clear("cel")
                    out, most = 0, 2
                    wound = WORTH[3] * 0.6
                    does(b, "strappo", "strappo")
                    b.g.falls = 7
                    if p ~= 0 then K.stile.gain(p, 30) end
                end, b.id)
            end
        end
        core.net.send(0, `gloria\tsole\t{b.id}\t{SUN}`)
        say("dice", "Lisandra", "I cuori! Spaccali, o qui non resta niente!")
        for _, p in guests() do K.teaches(p, "sole", "Spacca i tre cuori di cera. Se il sole si compie, si salva solo chi sta tra i petali di Lisandra.") end
    end,
    -- The procession begins: the window behind the altar goes, and what was asleep in the vault comes down on its chain.
    chiama = function(b)
        does(b, "capovolge", "capovolge")
        b.g.calls = true
        say("dice", "Il Celebrante", "!enoissecorP")
        plays("celebrante_tema_2")
        local x, y, z = core.mob_pos(b.id)
        if x and y and z then sound("celebrante_capovolge", x, y, z) end
    end,
    schianta = function(b) does(b, "schianta_carica", "schianta_carica"); b.g.x = nil; b.slot = 0; K.glint(b) end,
    piove = function(b)
        does(b, "piove", "piove")
        sound("celebrante_piove", room.x, room.y + 2, select(3, core.mob_pos(b.id)) :: number)
    end,
    fiamme = function(b) does(b, "fiamme", "fiamme"); K.glint(b) end,
    corre = function(b)
        does(b, "corre_carica", "corre_carica")
        K.glint(b)
        local x, y, z = core.mob_pos(b.id)
        if x and y and z then sound("celebrante_corre", x, y, z) end
        b.slot = 0
        told()
    end,
    gira = function(b)
        does(b, "gira_carica", "gira_carica")
        K.glint(b)
        local x, _, z = core.mob_pos(b.id)
        if x and z then warns(x, z, 7.4, 1.0 / quick()) end
    end,
    capovolge = function(b)
        turns(b)
    end,
}
-- What the censer meets at the end of its chain.
local function sweeps(b: Body, x: number, y: number, z: number, from: number, to: number, r: number, thick: number, high: number, damage: number)
    for _, p in guests() do
        local px, py, pz = core.player_pos(p)
        if px == nil or py == nil or pz == nil then continue end
        local dx, dz = px - x, pz - z
        local d = math.max(math.sqrt(dx * dx + dz * dz), 0.05)
        if math.abs(d - r) > thick or py - y > high then continue end
        local a = math.atan2(dz, dx)
        local lo, hi = math.min(from, to) - 0.25, math.max(from, to) + 0.25
        if (a - lo) % (2 * math.pi) < hi - lo and K.duello.reaches(p, damage, -math.sin(a) * math.sign(to - from), math.cos(a) * math.sign(to - from)) then b.hits += 1 end
    end
end
-- At the end of the nave: the wall, and what stood on either side.
local function crashes(b: Body, x: number, y: number, z: number)
    say("scossa", 7)
    sound("celebrante_muro", x, y, z)
    K.tell("botto", x + b.fx, y, z + b.fz)
    ring(x, z, 9, 3)
    for i = 0, 6 do drop(x + math.cos(i * 0.9) * (2.4 + i % 3 * 1.5), z - b.fz * (2 + i % 4 * 1.8), 0.15 + i * 0.12, 4, 1.3) end
    -- An anchor that stood there goes with it.
    for _, a in P.list("cel_ancora") do if (a.x - x) ^ 2 + (a.z - z) ^ 2 < 7 ^ 2 then P.hurts(a, 999, target) end end
    if L.upside(room.z0) then return end
    local n = 0
    for i = 0, 2 do
        local zz = if b.fz > 0 then D.z0 + 70 - i * 10 else D.z0 + 10 + i * 10
        for _, s in { -1, 1 } do
            local down = false
            for _, c in broken do if c[1] == s and c[2] == zz then down = true end end
            if down or n >= 2 then continue end
            n += 1
            table.insert(broken, { s, zz })
            for a = 13, 15 do for dz = -1, 1 do for yy = D.y + 3 + (dz + s) % 2, D.y + 9 - (a + dz) % 2 do core.set_block(L.AX + s * a, yy, zz + dz, 0) end end end
            for k = 0, 2 do C.burst("polvere", room.x + s * 12.5, room.y + k * 2.5, zz + 0.5) end
        end
    end
end
-- ------------------------------------------------------------ the great bell
local ANCHORS = { { -10.6, 14 }, { 10.6, 32 }, { -10.6, 50 } }
local function hangs(b: Body)
    bell, bell_t = "su", 0
    core.net.send(0, string.format("gloria\tcampana\tsu\t%.2f\t%.2f\t%.2f", room.x, room.y + 24, (room.z0 + room.z1) / 2))
    for i, a in ANCHORS do
        P.adds("cel_ancora" .. i, "ancora", room.x + a[1], room.y, room.z0 + a[2], 26, 0.7, function()
            say("scossa", 4)
            core.net.send(0, "gloria\tcampana\ttrema")
            if #P.list("cel_ancora") == 0 then bell, bell_t = "molla", 0 end
        end, -1)
    end
end
local function bell_step(b: Body, dt: number)
    if bell == "" then return end
    bell_t += dt
    local x, y, z = core.mob_pos(b.id)
    if x == nil or y == nil or z == nil then return end
    if bell == "molla" and bell_t > 0.3 and b.does ~= "corre" and b.does ~= "crolla" and b.does ~= "aperto" and b.does ~= "capovolge" then
        -- He looks up.
        bell, bell_t = "cade", 0
        stands(b)
        does(b, "suona", "strappo")
        b.g.held = true
        b.g.bx, b.g.bz = x, z
        sound("celebrante_fischio", x, y, z)
        Z.clear("cel")
        Z.adds("tonda", x, room.y, z, 5, 0, 1.5, 6, "schianto", 0, 1, "cel")
        core.net.send(0, string.format("gloria\tcampana\tcade\t%.2f\t%.2f\t%.2f\t1.5", x, room.y, z))
        say("dice", "Lisandra", "Adesso suona. Via di lì!")
    elseif bell == "cade" and bell_t > 1.5 then
        bell, bell_t = "posa", 0
        b.g.held = nil
        sound("celebrante_campanone", x, y, z)
        say("scossa", 11)
        C.burst("onda", x, room.y, z, 14, 16, 0)
        out, most = 0, 3
        kneels(b, 8.5)
    elseif bell == "posa" and bell_t > 12 and not open(b) then
        core.net.send(0, "gloria\tcampana\tvia")
        if part() == 2 then hangs(b) else bell = "" end
    end
end

local function fights(b: Body, dt: number)
    local x, y, z = core.mob_pos(b.id)
    local px, py, pz = core.player_pos(target)
    if x == nil or y == nil or z == nil or px == nil or py == nil or pz == nil then return end
    local dx, dz = px - x, pz - z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    dx, dz = dx / flat, dz / flat
    poise = math.max(0, poise - 4 * dt)
    great += dt
    window_goes()
    bell_step(b, dt)
    local t, d, q = b.t * quick(), b.does, quick()
    local was = t - dt * q
    local function aims() b.fx, b.fz = dx, dz; core.mob_face(b.id, px, pz) end
    local function when(at_: number): boolean return t >= at_ and was < at_ end
    if d == "viene" then
        rests -= dt
        -- Not from a corner: back where there is room, once he has run into the end of it.
        local mid = (room.z0 + room.z1) / 2
        if b.g.far then
            b.g.far -= dt
            if b.g.far <= 0 or math.abs(z - mid) < 13 then b.g.far = nil else
                rests = math.max(rests, 0.3)
                if b.t > 0.35 then
                    b.t = 0
                    K.act(b, "passo")
                    core.mob_goto(b.id, room.x // 1, room.y, (z + math.clamp(mid - z, -6, 6)) // 1)
                    if math.random() < 0.4 then sound("celebrante_passo", x, y, z) end
                end
                return
            end
        end
        if owed == "" and vow <= 0 and (part() == 1 or lit == 1 and out < 90) then
            begins_vow(b, if lit == 1 then 0 elseif vows < 3 then 3 else 2)
        elseif bell ~= "molla" and rests <= (if flat > 9 and owed == "" then -2 else 0) and (owed ~= "" or K.F.may(target, -dx, -dz, flat)) then
            K.F.takes(target)
            stands(b)
            aims()
            last = picks(flat, math.abs(px - room.x) > 13)
            MOVES[last](b)
        elseif b.t > 0.35 then
            b.t = 0
            local gx, gz = kept(px, pz)
            if flat > 4 and (gx - x) ^ 2 + (gz - z) ^ 2 > 4 then
                K.act(b, "passo")
                core.mob_goto(b.id, gx // 1, room.y, gz // 1)
                if math.random() < 0.3 then sound("celebrante_passo", x, y, z) end
            else
                K.act(b, "attesa")
                stands(b)
            end
            b.fx, b.fz = dx, dz
            if flat <= 4 then core.mob_face(b.id, px, pz) end
        end
    elseif d == "legge" then
        aims()
        if t > 2.2 then comes(b, 0.4) end
    elseif d == "spazza_carica" then
        if t < 0.7 then aims() end
        if t > 0.95 then
            does(b, "spazza", "spazza")
            ca = math.atan2(b.fz, b.fx) + 2.2
            sound("celebrante_turibolo", x, y, z)
        end
    elseif d == "spazza" then
        if t < 0.55 then
            -- From behind his right hand all the way round to his left. In the last part, and back.
            local way = if b.slot == 0 then -1 else 1
            local a0 = math.atan2(b.fz, b.fx) - way * 2.2
            local a = a0 + way * 4.4 * math.min(1, t / 0.5)
            local r = 3.4 + 1.6 * math.sin(math.min(1, t / 0.5) * math.pi)
            if b.hits == 0 then sweeps(b, x, y, z, ca, a, r, 1.5, 1.0, 5) end
            ca = a
            cx, cy, cz = x + math.cos(a) * r, y + 0.35, z + math.sin(a) * r
        elseif part() == 3 and b.slot == 0 then
            does(b, "spazza", "spazza")
            b.slot = 1
            sound("celebrante_turibolo", x, y, z)
        elseif t > 1.0 then
            comes(b, 1.1)
        end
    elseif d == "schianta_carica" then
        if t < 0.35 or b.slot == 0 then
            aims()
            local r = math.clamp(flat, 2.2, 8)
            b.g.x, b.g.z = kept(x + dx * r, z + dz * r)
            if t >= 0.3 then
                b.slot = 1
                Z.adds("tonda", b.g.x, room.y, b.g.z, 3, 0, 0.84 / q, 6, "schianto", 0, 1, "cel")
            end
        end
        if t > 0.98 then does(b, "schianta", "schianta") end
    elseif d == "schianta" then
        if when(0.16) then
            sound("celebrante_schianto", b.g.x, y, b.g.z)
            K.tell("botto", b.g.x, y, b.g.z)
            say("scossa", 4)
            ring(b.g.x, b.g.z, 10, 3)
        end
        if t > 1.5 then comes(b, 1.0) end
    elseif d == "piove" then
        aims()
        if when(0.5) then
            for _, p in guests() do
                local ax, _, az = core.player_pos(p)
                if ax and az then
                    drop(ax, az, 0, 4, 1.3)
                    drop(ax, az, 0.7, 4, 1.3)
                end
            end
            local a = math.random() * 6.28
            for i = 0, 6 do drop(px + math.cos(a + i * 0.9) * (2.8 + i % 2 * 1.8), pz + math.sin(a + i * 0.9) * (2.8 + i % 2 * 1.8), i * 0.09, 4, 1.3) end
        end
        if t > 1.7 then comes(b, 1.4) end
    elseif d == "fiamme" then
        aims()
        for i = 0, 2 do
            if when(0.85 + i * 0.22) then
                made += 1
                local s = i - 1
                local a = math.atan2(dz, dx) + s * 0.7
                table.insert(flames, { x = x + dx * 1.4 - dz * s, y = y + 4.4, z = z + dz * 1.4 + dx * s, vx = math.cos(a) * 7, vz = math.sin(a) * 7, t = 0, p = target, back = false, key = "cel_v" .. made })
                sound("celebrante_fiamma", x, y + 2, z)
            end
        end
        if t > 1.6 then comes(b, 1.6) end
    elseif d == "corre_carica" then
        -- Along the nave, the way there is more of it: straight at whoever is there.
        b.fx, b.fz = 0, if math.abs(pz - z) > 2 then math.sign(pz - z) elseif z > (room.z0 + room.z1) / 2 then -1 else 1
        core.mob_face(b.id, x, z + b.fz * 9)
        if t < 0.5 then core.mob_velocity(b.id, math.clamp(px - x, -1, 1) * 4, 0, 0) else
            stands(b)
            if b.slot == 0 then
                b.slot = 1
                Z.adds("striscia", x, room.y, z, math.abs((if b.fz > 0 then room.z1 else room.z0) - z) + 1, 4.4, 1.0 / q, 0, "", 0, b.fz, "cel")
            end
        end
        if t > 1.1 then
            does(b, "corre", "corre")
            told()
        end
    elseif d == "corre" then
        core.mob_velocity(b.id, 0, 0, b.fz * 14 * q)
        if (b.t * 4) // 1 ~= ((b.t - dt) * 4) // 1 then
            sound("celebrante_passo", x, y, z)
            C.burst("polvere", x, y, z)
            say("scossa", 1.2)
        end
        if b.hits == 0 and flat < 2.0 and py - y < 4.5 then
            b.hits = 1
            K.duello.reaches(target, 6, math.sign(px - x) * 0.8, b.fz * 0.6)
        end
        if b.fz > 0 and z > room.z1 - 1.2 or b.fz < 0 and z < room.z0 + 1.2 or b.t > 4.5 then
            stands(b)
            crashes(b, x, y, z)
            does(b, "incastrato", "incastrato")
            told()
        end
    elseif d == "incastrato" then
        if b.t > 3.6 then
            b.g.far = 4.5
            does(b, "si_alza", "si_alza")
            told()
        end
    elseif d == "gira_carica" then
        aims()
        if t > 0.9 then
            does(b, "gira", "gira")
            ca = math.atan2(b.fz, b.fx) + 1.5
        end
    elseif d == "gira" then
        -- Farther and farther out, and back in: under it there is room, and over it.
        local r = 2.2 + 4.4 * math.sin(math.min(1, t / 2.6) * math.pi)
        local a = ca - 7.4 * dt * q
        sweeps(b, x, y, z, ca, a, r, 0.95, 1.0, 5)
        ca = a
        cx, cy, cz = x + math.cos(a) * r, y + 0.35, z + math.sin(a) * r
        if (b.t / 0.8) // 1 ~= ((b.t - dt) / 0.8) // 1 then sound("celebrante_turibolo", x, y, z) end
        if t > 2.6 then kneels(b, 2.4) end
    elseif d == "crolla" then
        if b.t > 0.55 then does(b, "aperto", "aperto") end
    elseif d == "aperto" then
        if b.t > b.out then
            does(b, "si_alza", "si_alza")
            told()
        end
    elseif d == "si_alza" then
        if when(0.5) then
            told()
            V.feel(her, "plain")
            -- Up, and whoever is under him out of the way.
            for _, p in guests() do
                local ax, _, az = core.player_pos(p)
                if ax and az and (ax - x) ^ 2 + (az - z) ^ 2 < 9 then
                    local l = math.max(math.sqrt((ax - x) ^ 2 + (az - z) ^ 2), 0.1)
                    core.player_launch(p, (ax - x) / l * 8, 3, (az - z) / l * 8, 0.6)
                end
            end
        end
        if t > 1.35 then comes(b, 0.3) end
    elseif d == "litania" then
        -- Bands five wide, all across: one yes and one no, then the others, then the first again; and the last time twice as fast.
        core.mob_face(b.id, px, pz)
        for i = 0, 3 do
            local begins = ({ 0.7, 2.7, 4.3, 5.6 })[i + 1]
            if b.t >= begins and b.t - dt < begins then
                local wide = 5.4
                local n = math.ceil((room.z1 - room.z0 + 4) / wide)
                for k = 0, n - 1 do
                    if (k + i) % 2 == 0 then
                        Z.adds("striscia", room.x - room.half - 1.4, room.y, room.z0 - 1 + (k + 0.5) * wide, room.half * 2 + 2.8, wide, if i == 0 then 1.9 elseif i == 3 then 1.15 else 1.45, 6, "fiamma", 1, 0, "cel")
                    end
                end
            end
        end
        if b.t > 7.2 then
            if vow > 0 then comes(b, 1.6) else
                out, most = 0, 1
                kneels(b, 3)
            end
        end
    elseif d == "suona" then
        if b.g.held then return end                      -- the bell is on its way down
        for i = 0, 2 do
            local begins = 0.6 + i * 2.1
            if b.t >= begins and b.t - dt < begins then
                local wide = 8.4
                local lane = math.clamp(px, room.x - room.half + 3, room.x + room.half - 3)
                local way = if i % 2 == 0 then 1 else -1
                local from, long = (if way == 1 then room.z0 - 2 else room.z1 + 2), room.z1 - room.z0 + 4
                Z.adds("striscia", lane, room.y, from, long, wide, 1.7, 6, "fiamma", 0, way, "cel")
                core.net.send(0, string.format("gloria\tgigante\t%.2f\t%.2f\t%.2f\t%.2f\t1.7", lane, room.y, from, from + way * long))
                sound("celebrante_oscilla", lane, room.y + 4, pz)
            end
        end
        if b.t > 7.6 then
            out, most = 0, 1
            kneels(b, 2.6)
        end
    elseif d == "raccoglie" then
        sun_t += dt
        if b.t > 1.6 and (b.t / 1.7) // 1 ~= ((b.t - dt) / 1.7) // 1 and sun_t < SUN - 1 then drop(px, pz, 0, 4, 1.6) end
        if sun_t > SUN and b.g.safe == nil then
            -- Nobody was in time: one place is left, as far from him as she can clear it.
            b.g.safe = true
            Z.clear("cel")
            P.clear("cel_cuore")
            local a = math.atan2(pz - z, px - x) + (math.random() - 0.5) * 1.4
            local sx, sz = kept(x + math.cos(a) * 9, z + math.sin(a) * 9)
            Z.adds("salvo", sx, room.y, sz, 3.4, 60, 3.4, 9, "fiamma", 0, 1, "cel")
            core.net.send(0, string.format("gloria\tsalvo\t%.2f\t%.2f\t%.2f\t3.4", sx, room.y, sz))
            core.mob_place(her, sx, room.y, sz)
            core.mob_act(her, "calma", FALCE)
            say("petali", at(sx, room.y, sz))
            say("dice", "Lisandra", "Qui! Vicino a me!")
            say("voto", VOWS[4][1])
            say("dice", "Il Celebrante", VOWS[4][1])
        end
        if sun_t > SUN + 3.3 then
            sun = 0
            does(b, "libera", "libera")
            sound("celebrante_libera", x, y, z)
            say("scossa", 12)
            core.net.send(0, `gloria\tsole\t{b.id}\t0`)
        end
    elseif d == "libera" then
        if b.t > 1.7 then
            out, most = 0, 1
            kneels(b, 4.5)
        end
    elseif d == "strappo" then
        if b.t > 0.9 then kneels(b, b.g.falls or 6) end
    elseif d == "capovolge" and b.g.calls then
        if b.t > 1.7 and b.t - dt <= 1.7 then
            say("scossa", 10)
            rosy = 1
            core.net.send(0, "gloria\trosa\t1")
            sound("celebrante_spezza", room.x, room.y + 14, D.z1 - 4)
            sound("celebrante_campanone", room.x, room.y + 14, (room.z0 + room.z1) / 2)
            hangs(b)
            say("titolo", "La processione", "Sopra di lui, la campana che nessuno suonò")
        end
        if b.t > 2.6 then
            b.g.calls = nil
            great = 8
            owed = "corre"
            comes(b, 1.2)
        end
    end
end

-- ------------------------------------------------------------ the bride, for once with somebody
-- She fights her own fight: the choir is hers, one after the other, in the air or on the ground, wherever in the church they
-- are, so that who plays has their hands free for what covers him. When he is open she is on him too; when nothing covers him
-- she goes in now and then, and is gone again. What is about to burn she is not standing in when it does.
local reaping, reap_t, rested = 0, 0.0, 0.0
local prey, cuts, dashed, jabs = 0, 0, 0.0, 4.0     -- whom she is after; the blows they have had; until she may dash, or go for him
local back: { number }? = nil                       -- where she goes once she has struck him
local spoke, spoke_2 = false, false
local function flits(x: number, y: number, z: number, gx: number, gz: number)
    say("petali", at(x, y, z))
    core.mob_place(her, gx, room.y, gz)
    say("petali", at(gx, room.y, gz))
end
local function reaps(x: number, y: number, z: number, tx: number, ty: number, tz: number, near: boolean?)
    local dx, dz = tx - x, tz - z
    local l = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
    if near then core.mob_place(her, x, y, z) else
        say("petali", at(x, y, z))
        core.mob_place(her, tx - dx / l * 1.5, math.max(room.y, ty - 0.7), tz - dz / l * 1.5)
        say("petali", at(tx, ty, tz))
    end
    core.mob_face(her, tx, tz)
    core.mob_act(her, "", FALCE)                    -- from its beginning, though it is the one she is in
    core.mob_act(her, "miete", FALCE)
    say("arco", her, string.format("%.2f\t%.2f\t1", dx / l, dz / l))
    sound("sposa_falce", tx, ty, tz)
end
-- Somewhere near there that nothing is about to land on, nor in his arms.
local function refuge(x: number, z: number): (number?, number)
    local bx, _, bz
    if him then bx, _, bz = core.mob_pos(him.id) end
    for r = 2.5, 12, 1.6 do
        for k = 0, 9 do
            local a = k * 0.628 + r
            local gx, gz = kept(x + math.cos(a) * r, z + math.sin(a) * r)
            if Z.soon(gx, gz, "cel") == nil and (bx == nil or bz == nil or (gx - bx) ^ 2 + (gz - bz) ^ 2 > 16) and K.clear(gx, room.y, gz) then return gx, gz end
        end
    end
    return nil, 0
end
local function beside(dt: number)
    local x, y, z = core.mob_pos(her)
    local px, py, pz = core.player_pos(target)
    if x == nil or y == nil or z == nil or px == nil or py == nil or pz == nil then return end
    reap_t += dt
    rested -= dt
    dashed -= dt
    jabs -= dt
    local b = him
    if reaping ~= 0 then
        local o = T.bodies[reaping]
        if reap_t > 0.16 then
            local ox, oy, oz
            if o then ox, oy, oz = core.mob_pos(o.id) end
            reaping = 0
            if o and ox and oy and oz then
                cuts += 1
                if cuts >= 2 or o.does == "fly" then
                    silenced(o, target, ox - x, oz - z, 5)
                    prey, cuts, rested = 0, 0, 2.2
                    K.stile.gain(target, 5)
                else
                    core.net.send(0, string.format("urto\t%.2f\t%.2f\t%.2f\t0", ox, oy + 1.1, oz))
                    sound("colpo", ox, oy, oz)
                    K.does(o, "stagger", "stagger")
                    o.out = 1.0
                    rested = 0.62
                end
            end
        end
        return
    end
    if reap_t < 0.5 then return end
    if back then
        -- She has struck him: away again.
        flits(x, y, z, back[1], back[2])
        core.mob_act(her, "attesa", FALCE)
        back = nil
        reap_t = 0
        return
    end
    if b and b.does == "raccoglie" and b.g.safe then return end              -- she holds the one place left
    local soon = Z.soon(x, z, "cel")
    if soon and soon < 0.75 then
        local gx, gz = refuge(x, z)
        if gx then
            flits(x, y, z, gx, gz)
            core.mob_act(her, "attesa", FALCE)
            reap_t = 0.2
        end
        return
    end
    -- Whoever is up in the air is hers, however far.
    if rested <= 0 then
        for id, o in T.bodies do
            local ox, oy, oz = core.mob_pos(id)
            if o.g == "coro" and o.does == "fly" and ox and oy and oz and oy > room.y + 1.1 then
                reaps(x, y, z, ox, oy, oz)
                reaping, reap_t = id, 0
                if not spoke then
                    spoke = true
                    say("dice", "Lisandra", "Quello è mio.")
                end
                return
            end
        end
    end
    if b and open(b) and rested <= 0 then
        local bx, by, bz = core.mob_pos(b.id)
        if bx and by and bz then
            rested, reap_t = 1.7, 0
            local side = if vows % 2 == 0 then 1 else -1
            reaps(x, y, z, bx - b.fz * 1.4 * side, by + 0.7, bz + b.fx * 1.4 * side)
            core.mob_face(her, bx, bz)
            struck(target, 3)
            return
        end
    end
    -- The one she is after, or the next: the nearest, and rather one that is not by the player already.
    local o = T.bodies[prey]
    if o == nil or o.g ~= "coro" or o.spent then
        prey, cuts, o = 0, 0, nil
        local least = math.huge
        for id, c in T.bodies do
            if c.g ~= "coro" or c.spent then continue end
            local ox, _, oz = core.mob_pos(id)
            if ox == nil or oz == nil then continue end
            local d = math.sqrt((ox - x) ^ 2 + (oz - z) ^ 2) - 0.6 * math.min(math.sqrt((ox - px) ^ 2 + (oz - pz) ^ 2), 14)
            if d < least then prey, o, least = id, c, d end
        end
        if o and not spoke_2 then
            spoke_2 = true
            say("dice", "Lisandra", "Al coro ci penso io. Tu pensa a quello che lo copre!")
        end
    end
    if o then
        local ox, oy, oz = core.mob_pos(o.id)
        if ox and oy and oz then
            local d = math.sqrt((ox - x) ^ 2 + (oz - z) ^ 2)
            if d < 2.4 then
                if rested <= 0 then
                    reaps(x, y, z, ox, oy, oz, true)
                    reaping, reap_t = o.id, 0
                end
            elseif d > 7 and dashed <= 0 then
                dashed = 2.6
                local gx, gz = kept(ox + (x - ox) / d * 2, oz + (z - oz) / d * 2)
                flits(x, y, z, gx, gz)
                core.mob_face(her, ox, oz)
            elseif stage_t // 0.3 ~= (stage_t - dt) // 0.3 then
                core.mob_act(her, "incede", FALCE)
                core.mob_goto(her, ox // 1, room.y, oz // 1)
            end
            return
        end
    end
    -- Nobody left of the choir: him, if nothing covers him.
    if b and jabs <= 0 and rested <= 0 and vow <= 0 and sun <= 0 and b.does == "viene" and bell ~= "su" then
        local bx, by, bz = core.mob_pos(b.id)
        if bx and by and bz then
            jabs = 5.5 + math.random() * 2
            reap_t = -0.2
            local a = math.atan2(z - bz, x - bx)
            local gx, gz = kept(bx + math.cos(a) * 8, bz + math.sin(a) * 8)
            back = { gx, gz }
            reaps(x, y, z, bx, by + 0.7, bz)
            struck(target, 2)
            return
        end
    end
    if stage_t // 0.4 == (stage_t - dt) // 0.4 then return end
    -- And otherwise on his other side, moving.
    local gx, gz = px + 3, pz
    if b then
        local bx, _, bz = core.mob_pos(b.id)
        if bx and bz then
            local a = math.atan2(pz - bz, px - bx) + 2.0 + math.sin(stage_t * 0.35) * 0.9
            gx, gz = bx + math.cos(a) * 7.5, bz + math.sin(a) * 7.5
        end
    end
    gx, gz = kept(gx, gz)
    local flat = math.sqrt((gx - x) ^ 2 + (gz - z) ^ 2)
    if flat > 17 and dashed <= 0 then
        dashed = 2.6
        flits(x, y, z, gx, gz)
    elseif flat > 2.4 then
        core.mob_act(her, "incede", FALCE)
        core.mob_goto(her, gx // 1, room.y, gz // 1)
    else
        core.mob_act(her, "attesa", FALCE)
        core.mob_place(her, x, y, z)
        if b then
            local bx, _, bz = core.mob_pos(b.id)
            if bx and bz then core.mob_face(her, bx, bz) end
        end
    end
end
local function brings_her(x: number, z: number)
    her = core.spawn_mob("cimitero:sposa", x, room.y, z)
    if her == 0 then return end
    core.mob_undying(her, true)
    K.stile.spared[her] = true
    V.new(her, "lisandra", "plain")
    core.mob_act(her, "attesa", FALCE)
    say("petali", at(x, room.y, z))
    reaping, prey, cuts, back = 0, 0, 0, nil
end
local function sends_her()
    if her == 0 then return end
    K.stile.spared[her] = nil
    for _, p in core.players() do core.mob_unseen(her, p) end
    core.mob_remove(her)
    her = 0
end

-- ------------------------------------------------------------ from the first step in there to the last
local function bodies_go()
    for _, b in table.clone(T.bodies) do
        for _, p in core.players() do core.mob_unseen(b.id, p) end
        K.gone(T, b)
    end
    him = nil
    sends_her()
    rings, flames = {}, {}
    C.clear("cel_")
    P.clear("cel_")
    Z.clear("cel")
    bell, sun, desks, great = "", 0, 0, 0
    core.net.send(0, "gloria\tfine")
    say("ceri", 0, 0, 0, 5, 0, 0)
end
local function clears()
    bodies_go()
    plays(nil)
    say("camera", 0)
    say("buio", 0)
    room = L.NAVE
    mends()
    shuts(false)
    goes("vuota")
end
local function appears(x: number, z: number, y: number?)
    local b = K.spawn(T, { x = 0, z = 0, vow = VOWS[1] }, "celebrante", x, y or room.y, z, 0)
    if b == nil then return end
    him = b
    b.weight = 0
    b.spent = true
    b.fx, b.fz = 0, -1
    most = 2
    lit, wound, poise, vow, vows, out, owed, last = resume, 0, 0, 0, 0, 0, "", ""
    cx, cy, cz = x, room.y + 1, z
    core.mob_face(b.id, x, z - 9)
    does(b, "ferma", "legge")
    told()
end

local function actor(id: number, name: string, colour: string, voice: string, up: number): Talk.Actor
    return { id = id, name = name, colour = colour, voice = "cimitero:" .. voice, beat = 34, up = up, face = F.new(id) }
end
local function lisandra(): Talk.Actor return actor(her, "Lisandra", "190,170,235", "sposa_say", 1.5) end

local tried = false                          -- they have seen him turn it over before
local function on()
    local b = him
    if b == nil or stage ~= "arriva" then return end
    goes("lotta")
    b.spent = false
    if part() == 1 then tried = false end
    if part() == 2 then owed = "chiama" elseif part() == 3 then
        -- Come back to for the last part, he does it again at once.
        owed = "capovolge"
    end
    plays(if part() == 1 then "celebrante_tema" else "celebrante_tema_2")
    comes(b, 0.4)
end
local function begins(b: Body, p: number)
    goes("arriva")
    target = p
    shuts(true)
    local px, _, pz = core.player_pos(p)
    if px == nil or pz == nil then return end
    local x, z = kept(px + 2.2, pz + 0.5)
    brings_her(x, z)
    core.mob_face(b.id, px, pz)
    core.mob_act(b.id, "attesa", "")
    b.fx, b.fz = 0, 1
    say("camera", b.id, 1)
    say("titolo", "Il Celebrante", "La messa al contrario, nella chiesa che si è preso")
    K.duello.spares(p, 4)
    if met[p] then return end
    met[p] = true
    Talk.start(p, { lisandra = lisandra(), lui = actor(b.id, "Il Celebrante", "255,170,90", "celebrante_say", 5) }, {
        { who = "lui", say = ".odratir ni è asops aL" },
        { who = "lisandra", look = "scared", say = "«La sposa è in ritardo». Quel giorno ha cominciato così, e io non l'ho capito. Adesso sì." },
        { who = "lisandra", look = "angry", say = "I libri sui leggii: finché li legge lui, non lo tocca niente. Rompili. E i coristi, in alto!" },
    } :: { any }, on)
end

-- Over he turns it. In the dark everybody is taken where it is the other way up, and nobody is made there before there is a floor.
local moved = 0.0
local function takes_over(to: Room, x: number, z: number, y: number?)
    room = to
    rings, flames = {}, {}
    for i, p in core.players() do
        local px, py, pz = core.player_pos(p)
        if px and py and pz and core.health(p) > 0 and pz > D.z0 and L.in_duomo(pz) then
            K.duello.spares(p, 3)
            core.player_place(p, x + (i - 1) % 3, y or to.y + 0.05, z, 0, 0, 1)
        end
    end
end
local function there(to: Room, z: number): boolean
    for _, dz in { -8, 0, 8 } do
        local id = core.get_block(to.x // 1, to.y - 1, (z + dz) // 1)
        if id == nil or not core.node_solid(id) then return false end
    end
    return true
end
-- The church turned over, by the clock of rovescio.luau, which the lens keeps too: he pulls it up by the floor, round it goes
-- with all who stand on it, and they fall. What they fall through is the vaults' own air (layout.luau): in the flash of it
-- everybody is there, as high as that floor would be, and it is a fall in earnest.
local vt, crossed, lands = 0.0, 0.0, 0.0     -- its clock; when they went across, and he came down (0: not yet)
local landed: { [number]: boolean } = {}
function turns(b: Body)
    goes("volta")
    vt, crossed, lands = if tried then V_.AGAIN else 0, 0, 0
    tried = true
    landed = {}
    b.spent = true
    b.g.calls = nil
    P.clear("cel_")
    Z.clear("cel")
    rings, flames, sun = {}, {}, 0
    if bell ~= "" then core.net.send(0, "gloria\tcampana\tvia") end
    bell = ""
    for _, o in table.clone(T.bodies) do if o.g == "coro" then silenced(o, target, 0, 1) end end
    C.clear("cel_")
    local x, z = room.x, V_.MARK.him
    core.mob_place(b.id, x, room.y, z)
    core.mob_face(b.id, x, z - 9)
    b.fx, b.fz = 0, -1
    does(b, "afferra", "afferra")
    say("camera", 0)
    for i, p in guests() do
        K.duello.spares(p, 16)
        core.no_fall(p, 20)
        core.player_place(p, x + (i - 1) % 3, room.y + 0.05, V_.MARK.them, 0, 0, 1)
    end
    core.mob_place(her, x + 5, room.y, V_.MARK.them + 4)
    core.mob_face(her, x, z)
    core.mob_act(her, "attesa", FALCE)
    core.net.send(0, string.format("rovescio\tcomincia\t%.2f\t%d", vt, b.id))
    sound("celebrante_rovescia", x, room.y, z)
    say("dice", "Il Celebrante", ".enoizideneb aL")
end
local function turning(dt: number)
    local was = vt
    vt += dt
    local function when(at_: number): boolean return vt >= at_ and was < at_ end
    local TT, MARK = V_.T, V_.MARK
    if #guests() == 0 then
        away += dt
        if away > 3 then
            core.net.send(0, "rovescio\tfine")
            return clears()
        end
    else
        away = 0
    end
    local b = him
    if crossed == 0 then
        if b and when(TT.rips) then
            b.does = "capovolge"
            told()
            sound("celebrante_spezza", room.x, room.y, MARK.him)
        end
        if when(TT.turns + 0.5) then say("dice", "Lisandra", "Gira la chiesa. Sta girando la chiesa!") end
        if vt >= TT.falls and there(L.VOLTA, 1750) then
            crossed = vt
            bodies_go()
            takes_over(L.VOLTA, L.VOLTA.x, MARK.z, MARK.high)
            sound("celebrante_libera", room.x, MARK.high - 8, MARK.z)
        elseif vt > 14 then
            -- It never came: back in the nave, to try again.
            core.net.send(0, "rovescio\tfine")
            clears()
        end
        return
    end
    if b == nil then
        if lands == 0 and vt > crossed + 0.5 then
            appears(room.x, MARK.his, MARK.high - 6)
            b = him
            if b == nil then return clears() end
            does(b, "piomba", "piomba")
            core.net.send(0, `rovescio\tlui\t{b.id}`)
        end
        return
    end
    local x, y, z = core.mob_pos(b.id)
    if x == nil or y == nil or z == nil then return clears() end
    if lands == 0 then
        -- No slower than they: a body of his kind would come down like a leaf.
        core.mob_velocity(b.id, 0, -math.min(26, 8 + 24 * (vt - crossed - 0.5)), 0)
        if y < room.y + 0.6 or vt > crossed + 4 then
            lands = vt
            core.mob_place(b.id, x, room.y, z)
            does(b, "atterra", "atterra")
            sound("celebrante_atterra", x, room.y, z)
            K.tell("botto", x, room.y, z)
            C.burst("onda", x, room.y, z, 14, 15, 0)
            for i = 0, 5 do C.burst("polvere", x + math.cos(i * 1.05) * 3, room.y, z + math.sin(i * 1.05) * 3) end
        end
    end
    local down = vt > crossed + 5
    for _, p in guests() do
        if vt > crossed + 0.7 and not landed[p] and K.duello.ground(p) then
            landed[p] = true
            core.net.send(p, "rovescio\tatterra")
            local ax, ay, az = core.player_pos(p)
            if ax and ay and az then sound("celebrante_schianto", ax, ay, az) end
        end
        if landed[p] then down = true end
    end
    if down and her == 0 then
        brings_her(room.x + 3, MARK.z + 1.5)
        core.mob_face(her, room.x, MARK.his)
    end
    if lands > 0 and when(lands + 0.9) then
        say("titolo", "Il Celebrante", "La benedizione capovolta")
        plays("celebrante_tema_2")
    end
    if lands > 0 and down and vt > lands + 1.9 then
        core.net.send(0, "rovescio\tfine")
        say("dice", "Lisandra", "Ha girato la chiesa. Ha girato la chiesa!")
        great = 13
        b.g.x, b.g.z = room.x, MARK.his
        b.spent = false
        say("camera", b.id, 1)
        for _, p in guests() do K.duello.spares(p, 1.5) end
        goes("lotta")
        comes(b, 0.8)
        told()
    end
end

function ends()
    local b = him
    if b == nil then return end
    goes("cade")
    vow = 0
    b.spent = true
    stands(b)
    does(b, "cade", "death")
    local x, y, z = core.mob_pos(b.id)
    if x and y and z then
        sound("celebrante_cade", x, y, z)
        say("rompe", at(x, y, z))
    end
    for _, o in table.clone(T.bodies) do if o.g == "coro" then silenced(o, target, 0, 1) end end
    plays(nil)
    say("scossa", 5)
    say("dice", "Lisandra", "Sì. Lo voglio.")
    V.feel(her, "happy")
    core.mob_act(her, "calma", FALCE)
    resume = 12
    told()
    for _, p in guests() do K.duello.spares(p, 8) end
end

-- What is left to be said, in the church the right way up. She thinks it is over; somebody who counts comes to say that it is
-- not, and says it so that nobody could tell what she means: what is still to be fought is not to be known yet.
local function after(p: number)
    goes("dopo")
    core.net.send(p, "nozze\tscena\t" .. her)
    local gave = false
    local death = 0
    local actors: { [string]: Talk.Actor } = { lisandra = lisandra() }
    local function gives()
        if gave then return end
        gave = true
        core.storage_set("atto2", "fine")
        K.stile.pay(p, 60)
        if core.bag_count(p, "cimitero:chiave") == 0 then core.give_item(p, "cimitero:chiave", 1) end
    end
    local function comes_death()
        local x, y, z = core.mob_pos(her)
        local px, _, pz = core.player_pos(p)
        if x == nil or y == nil or z == nil or px == nil or pz == nil then return end
        -- On the side of the altar: between her and the way out there is nobody, and it is of no use.
        local l = math.max(math.sqrt((x - px) ^ 2 + (z - pz) ^ 2), 0.1)
        local ax, az = kept(x + (x - px) / l * 2.6 + 0.8, z + (z - pz) / l * 2.6)
        death = core.spawn_mob("cimitero:morte", ax, room.y, az)
        if death == 0 then return end
        core.mob_undying(death, true)
        K.stile.spared[death] = true
        V.new(death, "morte", "plain")
        core.mob_act(death, "clessidra", "cimitero:clessidra")
        core.mob_face(death, x, z)
        core.mob_face(her, ax, az)
        actors.morte = actor(death, "La Morte", "235,235,235", "morte_say", 1.7)
        sound("morte", ax, room.y, az)
        say("morte", at(ax, room.y, az))
    end
    local function goes_death()
        if death == 0 then return end
        local x, y, z = core.mob_pos(death)
        if x and y and z then
            say("morte", at(x, y, z))
            sound("morte", x, y, z)
        end
        K.stile.spared[death] = nil
        for _, q in core.players() do core.mob_unseen(death, q) end
        core.mob_remove(death)
        actors.morte = nil :: any
        death = 0
    end
    Talk.start(p, actors, {
        { who = "lisandra", look = "plain", say = "Senti? Le candele. Adesso bruciano e basta." },
        { who = "lisandra", look = "happy", say = "L'ho detto. Ad alta voce, e dritto. Mi tremavano le ginocchia, ma l'ho detto." },
        { who = "lisandra", look = "happy", say = "Allora è finita. Poso la falce e vado da lui. La strada la so: basta seguire la polvere." },
        { wait = 34, run = comes_death },
        { who = "morte", to = "lisandra", say = "La clessidra non si è fermata. Si è solo voltata." },
        { who = "lisandra", to = "morte", look = "scared", say = "Ma lui è spento. Le ho contate io, erano dodici." },
        { who = "morte", to = "lisandra", say = "Una candela spenta fa più buio. Non più notte." },
        { who = "lisandra", to = "morte", look = "angry", say = "Il patto l'ho rispettato. Tutto. Lasciami andare." },
        { who = "morte", to = "lisandra", say = "C'è una porta che non ha ancora bussato. Quando busserà, ti voglio in piedi.",
          run = function() if death ~= 0 then core.mob_act(death, "gira", "cimitero:clessidra") end end },
        { who = "lisandra", to = "morte", look = "scared", say = "Quale porta? Chi c'è dietro?" },
        { who = "morte", to = "lisandra", say = "Chi legge al contrario ha imparato da qualcuno.",
          run = function() if death ~= 0 then core.mob_act(death, "clessidra", "cimitero:clessidra") end end },
        { who = "morte", say = "La falce te la presta. Le cose prestate sanno tornare." },
        { who = "lisandra", to = "morte", look = "sad", say = "Non capisco." },
        { who = "morte", to = "lisandra", say = "Non ancora." },
        { wait = 24, run = goes_death },
        { who = "lisandra", look = "sad", say = "Non mi ha detto no. Ha detto «non ancora». Con lei fa differenza." },
        { who = "lisandra", look = "plain", say = "Allora resto. Tieni la falce: con te sa quando smettere. E questa gli pendeva dalla cintura, è la chiave di questo posto.", run = gives },
        { who = "lisandra", look = "happy", say = "Se vedi Tobia, digli che ho detto sì. Il resto glielo dico io. Non ancora." },
    } :: { any }, function()
        gives()
        goes_death()
        core.net.send(p, "nozze\tscena\t0")
        local x, y, z = core.mob_pos(her)
        if x and y and z then
            say("petali", at(x, y, z))
            sound("sposa_svanisce", x, y, z)
        end
        clears()
        if core.bag_count(p, FALCE) == 0 then K.duello.finds(p, FALCE) end
        core.notice(p, "La falce di Lisandra, in prestito, e la chiave del cimitero.  (+60 lumini)")
        M.done(p)
    end)
end

local function step(dt: number)
    stage_t += dt
    if stage == "vuota" then return end
    K.hush(1)
    local b = him
    if b then b.t += dt end
    if stage == "volta" then return turning(dt) end
    if stage == "torna" then
        -- And back again, once he has run out.
        moved -= dt
        if stage_t > 0.7 and stage_t - dt <= 0.7 then bodies_go() end
        if stage_t > 0.7 and her == 0 and moved <= 0 then
            moved = 0.4
            takes_over(L.NAVE, L.NAVE.x, D.mid - 5)
        end
        if her == 0 and stage_t > 1.6 and there(L.NAVE, D.mid) then
            mends()
                    brings_her(room.x, D.mid - 1)
            say("camera", 0)
            say("buio", 0)
        end
        if her ~= 0 and stage_t > 2.4 then
            for _, p in guests() do if K.duello.ground(p) then return after(p) end end
        end
        if stage_t > 16 then clears() end
        return
    end
    local all = guests()
    if #all == 0 then
        away += dt
        if away > 3 then return clears() end
    else
        away = 0
    end
    if stage == "dopo" then return end
    if b == nil or core.mob_pos(b.id) == nil then return clears() end
    if #all > 0 and not table.find(all, target) then target = all[1] end
    local x, y, z = core.mob_pos(b.id)
    if stage == "attesa" then
        for _, p in all do
            local px, py, pz = core.player_pos(p)
            if px and py and pz and math.abs(px - room.x) < 12 and pz > room.z0 + 8 and Talk.of(p) == nil and K.F.count(p, 16) <= 1 then return begins(b, p) end
        end
    elseif stage == "arriva" then
        if stage_t > 2.4 and Talk.of(target) == nil then on() end
    elseif stage == "lotta" then
        if #all > 0 then
            if math.random() < 0.004 and #all > 1 then target = all[math.random(#all)] end
            fights(b, dt)
            beside(dt)
        end
        for _, o in table.clone(T.bodies) do if o.g == "coro" and o.id ~= reaping then sings(o, dt) end end
        zones_step(dt)
        rings_step(dt)
        flames_step(dt)
    elseif stage == "cade" then
        if stage_t // 0.35 ~= (stage_t - dt) // 0.35 and stage_t < 3.6 and x and y and z then
            say("colata", at(x + math.random() * 3 - 1.5, y, z + math.random() * 3 - 1.5))
            sound("celebrante_cera", x, y, z)
        end
        if stage_t > 3.8 and stage_t - dt <= 3.8 then say("buio", 1) end
        if stage_t > 4.5 then
            goes("torna")
            moved = 0
        end
        return
    end
    if him and b.does ~= "afferra" and x and y and z then censer(b, x, y, z, dt) end
end
T.step = step

function M.start(nodes: { [string]: number })
    B_ = nodes
    -- From elsewhere, and for trying it: him, from that part on; 0, all of it forgotten.
    core.event.define("cimitero:celebrante", { fields = { part = "number" } })
    core.event.on("cimitero:celebrante", function(ev)
        local n = ev.part :: number
        if stage ~= "vuota" then clears() end
        table.clear(met)
        tried = false
        resume = ({ 12, 8, 4 })[math.max(n, 1)]
        if n > 0 then core.event.emit("cimitero:lisandra", { souls = -2 }) end
        core.storage_set("atto2", if n > 0 then "1" else "")
        if n > 0 then core.storage_set("borgo:orologio", "1") end
        for i = 1, 3 do core.storage_set("duomo:sigillo" .. i, if n > 0 then "1" else "") end
    end)
    local ticks = 0
    core.event.on("core:tick", function()
        ticks += 1
        if ticks % 10 ~= 0 then return end
        if ticks % 20 == 0 and him then told() end                  -- for whoever has come in since
        for _, p in core.players() do
            local x, y, z = core.player_pos(p)
            if x == nil or y == nil or z == nil then continue end
            if L.upside(z) and stage == "vuota" and core.health(p) > 0 then
                -- Left behind up there, or found there when the world is opened again.
                core.player_place(p, L.NAVE.x, L.NAVE.y, D.z0 + 14.5, 0, 0, 1)
            elseif stage == "vuota" and core.storage_get("atto2") == "1" and core.health(p) > 0 and z > D.z0 + 3 and z < D.z1 and there(L.NAVE, D.mid + 10) then
                mends()
                room = L.NAVE
                goes("attesa")
                appears(L.NAVE.x, D.mid + 16.5)
                if him == nil then goes("vuota") end
                return
            end
        end
    end)
end

return M
