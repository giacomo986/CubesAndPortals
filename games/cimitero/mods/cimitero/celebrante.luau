--!strict
-- The Celebrante: who read the bride her vows from the end to the beginning,
-- and killed her with them. It stood up in the priest's place, in wax and black
-- vestments, three times as tall; and it has never finished that mass.
--
-- He is met in the cathedral once the bride has her ring back (lisandra.luau),
-- and she is on the player's side: nothing can hurt her, she cuts down those of
-- his choir that are thrown in the air, and answers him.
--
-- Twelve candles go round his head (nozze.luau draws them, there is no other
-- sign of how he is); struck enough, one goes out. In three parts:
--   the mass         a vow covers him, read backwards, and blades glance off it. What breaks it is how well one fights
--                    (stile.luau), his own flames struck back at him, and his choir brought down
--   the procession   with eight left: he runs down the nave and brings its columns down; from the air a blow counts double
--   the blessing     with four: he turns the church over, and it is fought on the vaults (layout.luau, VOLTA)
--
-- Each blow is said before, and after most of them he is open. Whoever falls begins again from the part they had come to.
local L = require("./layout")
local K = require("./compagnia")
local C = require("./cose")
local V = require("./volti")
local Talk = require("./talk")
local F = require("./faces")
type Body = K.Body
local M = {}
local T = K.new()

K.kind("celebrante", 1000, 2.0)
K.kind("corista", 14, 1.7)
K.kind("corista_rotto", 14, 1.7)
K.model("turibolo")
K.model("cero")
core.register_item("cimitero:chiave", 1)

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
local B: { [string]: number } = {}
local stage, stage_t = "vuota", 0.0          -- vuota, attesa, arriva, lotta, volta, cade, torna, dopo
local room: Room = L.NAVE
local him: Body? = nil
local her = 0
local lit, wound, poise = 12, 0.0, 0.0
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
    return L.in_nave(x, y, z)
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
    aperto = { 3.1, 1.9 }, crolla = { 3.4, 1.4 }, incastrato = { 3.0, 2.2 }, corre = { 3.6, 2.4 }, corre_carica = { 3.8, 2.1 },
    schianta = { 3.7, 2.1 }, schianta_carica = { 4.7, -0.9 }, spazza = { 4.4, 0.7 }, capovolge = { 4.6, 0.5 }, cade = { 2.6, 0 },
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
    local h = HEAD[b.does] or { 4.7, 0 }
    say("ceri", b.id, lit, string.format("%.2f", vow / 100), h[1], string.format("%.2f\t%.2f", b.fx * h[2], b.fz * h[2]))
end

-- ------------------------------------------------------------ the church, which he breaks and which is mended
local function cell(u: number, y: number, z: number)
    local id = L.cell(u, y, z) or 0
    if core.get_block(L.AX + u, y, z) ~= id then core.set_block(L.AX + u, y, z, id) end
end
local function mends()
    for z = 152, 201 do
        for u = -8, 8 do
            for y = L.G + 1, L.G + (if math.abs(u) >= 7 then 13 else 1) do cell(u, y, z) end
        end
    end
    broken = {}
end
-- The pews go, for there to be room.
local function clears_pews()
    for z = 152, 200 do
        local any = false
        for u = -6, 6 do
            if core.get_block(L.AX + u, L.G + 1, z) == B.panca then
                core.set_block(L.AX + u, L.G + 1, z, 0)
                any = true
            end
        end
        if any then for _, s in { -4.5, 4.5 } do C.burst("polvere", room.x + s, room.y, z) end end
    end
end
local function shuts(shut: boolean)
    local z = 150
    for u = -3, 3 do
        for y = L.G + 1, L.G + 8 - math.floor(u * u / 3) do
            if shut then core.set_block(L.AX + u, y, z, B.catene) elseif core.get_block(L.AX + u, y, z) == B.catene then core.set_block(L.AX + u, y, z, 0) end
        end
    end
    if shut then sound("sposa_catene", room.x, room.y, 152) end
end

-- ------------------------------------------------------------ what falls, and what runs along the ground
type Drop = { x: number, z: number, t: number, hurts: number, r: number, key: string, down: boolean }
local drops: { Drop } = {}
local function drop(x: number, z: number, late: number, hurts: number, r: number)
    made += 1
    x, z = math.clamp(x, room.x - 17, room.x + 17), math.clamp(z, room.z0, room.z1)
    table.insert(drops, { x = x, z = z, t = -late, hurts = hurts, r = r, key = "cel_c" .. made, down = false })
end
local function reach(x: number, z: number, r: number, high: number, damage: number): boolean
    local any = false
    for _, p in guests() do
        local px, py, pz = core.player_pos(p)
        if px and py and pz and (px - x) ^ 2 + (pz - z) ^ 2 < r * r and py - room.y < high then
            local l = math.max(math.sqrt((px - x) ^ 2 + (pz - z) ^ 2), 0.05)
            any = K.duello.reaches(p, damage, (px - x) / l, (pz - z) / l) or any
        end
    end
    return any
end
local function drops_step(dt: number)
    for i = #drops, 1, -1 do
        local d = drops[i]
        local was = d.t
        d.t += dt
        if was < 0 and d.t >= 0 or was == 0 then say("cera", at(d.x, room.y, d.z)) end
        if not d.down and d.t > 1.12 then
            d.down = true
            say("colata", at(d.x, room.y, d.z))
            sound("celebrante_cera", d.x, room.y, d.z)
            reach(d.x, d.z, d.r, 2.2, d.hurts)
            C.thing(d.key, "cimitero:cera", d.x, room.y, d.z, i, 0, 0, 1.3)
        end
        if d.t > 3.4 then
            C.drop(d.key)
            table.remove(drops, i)
        end
    end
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
        if not L.upside(room.z0) and math.abs(f.x - room.x) > 17 or L.upside(room.z0) and math.abs(f.x - room.x) > 7.4 or f.z < room.z0 - 2 or f.z > room.z1 + 10 then gone = true end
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
    return x - b.fz * 1.35 + b.fx * 0.9, z + b.fx * 1.35 + b.fz * 0.9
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
    elseif open(b) then
        gx, gy, gz = hx - b.fz * 1.2, y + 0.05, hz + b.fx * 1.2
    end
    if pull > 0 then
        local k = 1 - math.exp(-dt * pull)
        cx, cy, cz = cx + (gx - cx) * k, cy + (gy - cy) * k, cz + (gz - cz) * k
    end
    local up = if open(b) then 1.0 elseif d == "schianta_carica" then 5.4 elseif d == "spazza" or d == "gira" then 2.5 else 2.3
    C.thing("cel_t", "cimitero:turibolo", cx, cy, cz, stage_t * 2, math.sin(stage_t * 3) * 0.12, 0, 1.75)
    C.line("cel_f", "cimitero:catena_sposa", C.on(b.id, up, hx - x, hz - z), C.at(cx, cy + 1.2, cz), 0.32, 0.35)
    C.light("cel_l", C.at(cx, cy + 0.35, cz), if d == "viene" then 0.35 else 0.75, 255, 110, 40)
end

-- ------------------------------------------------------------ the choir
local function choir(n: number)
    for i = 1, n do
        local s = if i % 2 == 0 then 1 else -1
        local x, z = room.x + s * 5.2, room.z0 + 4 + ((target ~= 0 and (core.player_pos(target)) and select(3, core.player_pos(target)) :: number or room.z0) - room.z0) * 0.8 + (i // 2) * 3 - 4
        x, z = kept(x, z)
        local b = K.spawn(T, "coro", "corista", x, room.y, z, i)
        if b then
            b.home = "canta"
            b.rests = 2 + i * 1.3
            K.does(b, "rise", "rise")
            C.burst("anima", x, room.y, z)
        end
    end
end
local function silenced(b: Body, p: number, fx: number, fz: number)
    local x, y, z = core.mob_pos(b.id)
    if x and y and z then
        sound("corista_cade", x, y, z)
        C.burst("anima", x, y, z)
    end
    K.falls(T, b, fx, fz)
    if vow > 0 then vow = math.max(0.5, vow - 17) end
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
local function begins_vow(b: Body, voices: number)
    vows += 1
    vow, out = if core.storage_get("borgo:celso_pace") == "1" then 60 else 100, 0       -- less, once the priest has read it the right way round (borgo.luau)
    stands(b)
    does(b, "legge", "legge")
    local v = VOWS[if lit <= 1 then 4 else (vows - 1) % 3 + 1]
    b.g.vow = v
    say("voto", v[1])
    say("dice", "Il Celebrante", v[1])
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
local function breaks(b: Body)
    vow = 0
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
        owed = if part() == 2 then "corre" else "capovolge"
        comes(b, 0.3)
        if owed == "corre" then
            say("dice", "Il Celebrante", "!enoissecorP")
            plays("celebrante_tema_2")
        end
    elseif open(b) and out >= 2 then
        does(b, "si_alza", "si_alza")
    end
    told()
end
-- What a blow is worth on him: `on_vow` for what counts otherwise against the vow.
function struck(p: number, worth: number, on_vow: number?)
    local b = him
    if b == nil or stage ~= "lotta" or b.spent then return end
    if vow > 0 then
        local r = K.stile.rank(p)
        vow -= on_vow or worth * (if r >= 4 then 0.95 elseif r == 3 then 0.65 elseif r == 2 then 0.4 else 0.16)
        if vow <= 0 then breaks(b) else told() end
        return
    end
    wound += worth
    if b.does == "aperto" then K.act(b, "aperto") end
    if wound >= WORTH[part()] then puts_out(b, p) end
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
    local free = vow <= 0
    local hx, hz = bx - dx / far * BODY, bz - dz / far * BODY
    core.net.send(0, string.format("urto\t%.2f\t%.2f\t%.2f\t%d", hx, y + 1.3, hz, if free then 0 else 1))
    sound(if free then "colpo" else "parata", hx, y, hz)
    K.stile.hit(p, m.name, b.id, false)
    local worth = m.damage :: number
    if y - room.y > 1.1 then worth *= if part() == 2 then 2 else 1.3 end
    if free and not open(b) then
        poise += worth
        worth *= 0.5
        if poise > 70 and b.does ~= "corre" and b.does ~= "capovolge" and b.does ~= "corre_carica" then kneels(b, 2.6) end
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
local MOVES: { [string]: (Body) -> () } = {
    spazza = function(b) does(b, "spazza_carica", "spazza_carica"); b.slot = 0; K.glint(b) end,
    schianta = function(b) does(b, "schianta_carica", "schianta_carica"); b.g.x = nil; K.glint(b) end,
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
        told()
    end,
    gira = function(b) does(b, "gira_carica", "gira_carica"); K.glint(b) end,
    capovolge = function(b)
        does(b, "capovolge", "capovolge")
        b.spent = true
        local x, y, z = core.mob_pos(b.id)
        if x and y and z then sound("celebrante_capovolge", x, y, z) end
        say("dice", "Il Celebrante", ".enoizideneb aL")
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
    if L.upside(room.z0) then return end
    local n = 0
    for _, zz in (if b.fz > 0 then { 200, 192, 184 } else { 152, 160, 168 }) do
        for _, s in { -1, 1 } do
            local down = false
            for _, c in broken do if c[1] == s and c[2] == zz then down = true end end
            if down or n >= 2 then continue end
            n += 1
            table.insert(broken, { s, zz })
            for yy = L.G + 3 + (zz // 8 + s) % 2, L.G + 9 do
                core.set_block(L.AX + s * 8, yy, zz, 0)
                if yy < L.G + 6 then core.set_block(L.AX + s * 7, yy, zz, 0) end
            end
            for i = 0, 2 do C.burst("polvere", room.x + s * 7.5, room.y + i * 2.5, zz + 0.5) end
        end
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
    local t, d, q = b.t * quick(), b.does, quick()
    local was = t - dt * q
    local function aims() b.fx, b.fz = dx, dz; core.mob_face(b.id, px, pz) end
    local function when(at_: number): boolean return t >= at_ and was < at_ end
    if d == "viene" then
        rests -= dt
        if owed == "" and vow <= 0 and (part() == 1 or lit == 1 and out < 90) then
            begins_vow(b, if lit == 1 then 0 elseif vows < 3 then 4 else 2)
        elseif rests <= (if flat > 9 and owed == "" then -2 else 0) and (owed ~= "" or K.F.may(target, -dx, -dz, flat)) then
            K.F.takes(target)
            stands(b)
            aims()
            last = picks(flat, math.abs(px - room.x) > 8)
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
        if t < 0.75 then
            aims()
            local r = math.clamp(flat, 2.2, 7)
            b.g.x, b.g.z = kept(x + dx * r, z + dz * r)
        elseif when(0.75) or b.hits == 0 and t < 0.95 then
            b.hits = 1
            say("segno", at(b.g.x, y, b.g.z), 0.4)
        end
        if t > 0.98 then does(b, "schianta", "schianta") end
    elseif d == "schianta" then
        if when(0.16) then
            sound("celebrante_schianto", b.g.x, y, b.g.z)
            K.tell("botto", b.g.x, y, b.g.z)
            say("scossa", 4)
            reach(b.g.x, b.g.z, 1.9, 1.8, 6)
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
        if t < 0.8 then core.mob_velocity(b.id, math.clamp(px - x, -1, 1) * 2.6, 0, 0) else stands(b) end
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
    elseif d == "capovolge" then
        if b.t > 1.7 and b.t - dt <= 1.7 then
            say("scossa", 9)
            say("buio", 1)
        end
        if b.t > 2.4 then goes("volta") end
    end
end

-- ------------------------------------------------------------ the bride, for once with somebody
local reaping, reap_t, rested = 0, 0.0, 0.0
local spoke = false
local function reaps(x: number, y: number, z: number, tx: number, ty: number, tz: number)
    say("petali", at(x, y, z))
    local dx, dz = tx - x, tz - z
    local l = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
    core.mob_place(her, tx - dx / l * 1.5, math.max(room.y, ty - 0.7), tz - dz / l * 1.5)
    core.mob_face(her, tx, tz)
    core.mob_act(her, "miete", FALCE)
    say("petali", at(tx, ty, tz))
    say("arco", her, string.format("%.2f\t%.2f\t1", dx / l, dz / l))
    sound("sposa_falce", tx, ty, tz)
end
local function beside(dt: number)
    local x, y, z = core.mob_pos(her)
    local px, py, pz = core.player_pos(target)
    if x == nil or y == nil or z == nil or px == nil or py == nil or pz == nil then return end
    reap_t += dt
    rested -= dt
    local b = him
    if reaping ~= 0 then
        local o = T.bodies[reaping]
        if reap_t > 0.16 then
            reaping = 0
            rested = 1.2
            if o then
                local ox, _, oz = core.mob_pos(o.id)
                silenced(o, target, (ox or x) - x, (oz or z) - z)
                K.stile.gain(target, 8)
            end
        end
        return
    end
    if reap_t < 0.6 then return end
    -- Whoever is up in the air is hers.
    if rested <= 0 then
        for id, o in T.bodies do
            local ox, oy, oz = core.mob_pos(id)
            if o.g == "coro" and o.does == "fly" and ox and oy and oz and oy > room.y + 1.1 and (ox - x) ^ 2 + (oz - z) ^ 2 < 18 ^ 2 then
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
    if b and open(b) and rested <= 0 and stage == "lotta" then
        local bx, by, bz = core.mob_pos(b.id)
        if bx and by and bz then
            rested, reap_t = 1.7, 0
            reaps(x, y, z, bx - b.fz * 1.4 * (if vows % 2 == 0 then 1 else -1), by + 0.7, bz + b.fx * 1.4 * (if vows % 2 == 0 then 1 else -1))
            core.mob_face(her, bx, bz)
            struck(target, 3)
            return
        end
    end
    if stage_t // 0.4 == (stage_t - dt) // 0.4 then return end
    local flat = math.sqrt((px - x) ^ 2 + (pz - z) ^ 2)
    if flat > 13 then
        say("petali", at(x, y, z))
        local gx, gz = kept(px + 2.5, pz + 1.5)
        core.mob_place(her, gx, room.y, gz)
        say("petali", at(gx, room.y, gz))
    elseif flat > 4.6 then
        core.mob_act(her, "incede", FALCE)
        local gx, gz = kept(px + (if x > px then 2.8 else -2.8), pz)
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
    for _, d in drops do C.drop(d.key) end
    drops, rings, flames = {}, {}, {}
    C.clear("cel_")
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
local function appears(x: number, z: number)
    local b = K.spawn(T, { x = 0, z = 0, vow = VOWS[1] }, "celebrante", x, room.y, z, 0)
    if b == nil then return end
    him = b
    b.weight = 0
    b.spent = true
    b.fx, b.fz = 0, -1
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

local function on()
    local b = him
    if b == nil or stage ~= "arriva" then return end
    goes("lotta")
    b.spent = false
    if part() == 2 then owed = "corre" elseif part() == 3 then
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
    clears_pews()
    local px, _, pz = core.player_pos(p)
    if px == nil or pz == nil then return end
    local x, z = kept(px + 2.2, pz + 0.5)
    brings_her(x, z)
    core.mob_face(b.id, px, pz)
    core.mob_act(b.id, "attesa", "")
    b.fx, b.fz = 0, 1
    say("camera", b.id, 1)
    say("titolo", "Il Celebrante", "La messa al contrario")
    K.duello.spares(p, 4)
    if met[p] then return end
    met[p] = true
    Talk.start(p, { lisandra = lisandra(), lui = actor(b.id, "Il Celebrante", "255,170,90", "celebrante_say", 5) }, {
        { who = "lui", say = ".odratir ni è asops aL" },
        { who = "lisandra", look = "scared", say = "«La sposa è in ritardo». Quel giorno ha cominciato così, e io ho chiesto scusa." },
        { who = "lisandra", look = "angry", say = "Finché legge non lo tocca niente. Combatti bene: la bellezza non la sopporta. E i coristi, in alto!" },
    } :: { any }, on)
end

-- Over he turns it. In the dark everybody is taken where it is the other way up, and nobody is made there before there is a floor.
local moved = 0.0
local function takes_over(to: Room, x: number, z: number)
    room = to
    for i, p in core.players() do
        local px, py, pz = core.player_pos(p)
        if px and py and pz and core.health(p) > 0 and (L.in_nave(px, py, pz) or L.upside(pz)) then
            K.duello.spares(p, 3)
            core.player_place(p, x + (i - 1) % 3, to.y + 0.05, z, 0, 0, 1)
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
local function turning(dt: number)
    moved -= dt
    if stage_t < 0.7 then return end
    if stage_t - dt < 0.7 then
        bodies_go()
        moved = 0
    end
    if moved <= 0 and him == nil then
        moved = 0.4
        takes_over(L.VOLTA, L.VOLTA.x, 712.5)
    end
    if him == nil and stage_t > 1.6 and there(L.VOLTA, 720) then
        appears(room.x, 728.5)
        brings_her(room.x + 2.4, 713)
        local b = him
        if b then
            b.g.x, b.g.z = room.x, 728
            say("camera", b.id, 1)
        end
        say("buio", 0)
        say("titolo", "Il Celebrante", "La benedizione capovolta")
        say("dice", "Lisandra", "Ha girato la chiesa. Ha girato la chiesa!")
        plays("celebrante_tema_2")
        moved = 99
    end
    local b = him
    if b and moved > 50 then
        if moved < 97 then
            b.spent = false
            goes("lotta")
            comes(b, 0.6)
        end
    elseif stage_t > 14 then
        clears()                               -- it never came: back in the nave, to try again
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

-- What is left to be said, in the church the right way up.
local function after(p: number)
    goes("dopo")
    core.net.send(p, "nozze\tscena\t" .. her)
    local gave = false
    local function gives()
        if gave then return end
        gave = true
        core.storage_set("atto2", "fine")
        K.stile.pay(p, 60)
        if core.bag_count(p, "cimitero:chiave") == 0 then core.give_item(p, "cimitero:chiave", 1) end
    end
    Talk.start(p, { lisandra = lisandra() }, {
        { who = "lisandra", look = "plain", say = "Senti? Le candele. Adesso bruciano e basta." },
        { who = "lisandra", look = "happy", say = "L'ho detto. Ad alta voce, e dritto. Mi tremavano le ginocchia, ma l'ho detto." },
        { who = "lisandra", look = "plain", say = "Questa prendila tu. Con me non sapeva quando smettere. Con te sì: l'ho guardata tutto il tempo." },
        { who = "lisandra", look = "plain", say = "E questa gli pendeva dalla cintura. È la chiave di questo posto. Chi entra e chi esce, adesso, lo decidono i vivi.", run = gives },
        { who = "lisandra", look = "happy", say = "Se vedi Tobia, digli che ho detto sì. L'anello glielo metto io, questa volta." },
    } :: { any }, function()
        gives()
        core.net.send(p, "nozze\tscena\t0")
        local x, y, z = core.mob_pos(her)
        if x and y and z then
            say("petali", at(x, y, z))
            sound("sposa_svanisce", x, y, z)
        end
        L.messa = false
        clears()
        if core.bag_count(p, FALCE) == 0 then K.duello.finds(p, FALCE) end
        core.notice(p, "La falce di Lisandra, e la chiave del cimitero.  (+60 lumini)")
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
            takes_over(L.NAVE, L.NAVE.x, 178.5)
        end
        if her == 0 and stage_t > 1.6 and there(L.NAVE, 180) then
            mends()
            clears_pews()
            brings_her(room.x, 182.5)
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
            if px and py and pz and math.abs(px - room.x) < 7.5 and pz < 202 and pz > z :: number - 8 and Talk.of(p) == nil and K.F.count(p, 16) <= 1 then return begins(b, p) end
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
        drops_step(dt)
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
    if him and x and y and z then censer(b, x, y, z, dt) end
end
T.step = step

function M.start(nodes: { [string]: number })
    B = nodes
    -- From elsewhere, and for trying it: him, from that part on; 0, all of it forgotten.
    core.event.define("cimitero:celebrante", { fields = { part = "number" } })
    core.event.on("cimitero:celebrante", function(ev)
        local n = ev.part :: number
        if stage ~= "vuota" then clears() end
        table.clear(met)
        resume = ({ 12, 8, 4 })[math.max(n, 1)]
        if n > 0 then core.event.emit("cimitero:lisandra", { souls = -2 }) end
        core.storage_set("atto2", if n > 0 then "1" else "")
        if n > 0 then core.storage_set("borgo:orologio", "1") end
        L.messa = n > 0
    end)
    L.messa = core.storage_get("atto2") == "1"
    local ticks = 0
    core.event.on("core:tick", function()
        ticks += 1
        if ticks % 10 ~= 0 then return end
        L.messa = core.storage_get("atto2") == "1"
        if ticks % 20 == 0 and him then told() end                  -- for whoever has come in since
        for _, p in core.players() do
            local x, y, z = core.player_pos(p)
            if x == nil or y == nil or z == nil then continue end
            if L.upside(z) and stage == "vuota" and core.health(p) > 0 then
                -- Left behind up there, or found there when the world is opened again.
                core.player_place(p, L.NAVE.x, L.NAVE.y, 197, 0, 0, -1)
            elseif stage == "vuota" and L.messa and core.health(p) > 0 and L.in_nave(x, y, z) and there(L.NAVE, 180) then
                mends()
                room = L.NAVE
                goes("attesa")
                appears(L.NAVE.x, 180.5)
                if him == nil then goes("vuota") end
                return
            end
        end
    end)
end

return M
