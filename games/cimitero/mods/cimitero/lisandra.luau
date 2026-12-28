--!strict
-- Lisandra, the cursed bride: the first of this world's two bosses, in the
-- court behind the altar where she was to be married (layout.luau, L.CORTE).
--
-- She is fought and not killed. What is struck off her is not life: nine souls
-- go round her, and enough blows set one free (nozze.luau draws them; there is
-- no other sign of how she is). In three times:
--   the bride    with her scythe: she mows, throws it, goes into her veil and comes out behind
--   the guests   with six souls left: rings along the ground, a crook that pulls, a waltz, black roses; two of the
--                dead called to their feet
--   the scythe   with three: it has had enough of being held. She hangs in chains, weeping, and it fights by itself
-- And then she has to be told her name, which the seamstress's soul has kept (anime.luau): a wrong one wakes the
-- scythe. Told it, she is quiet, and Death comes for the first time.
--
-- Each blow is said before: a glint, a sound, a pose. After each she is open for a while: the scythe is in the stone,
-- or not in her hands, or she is on her knees. Struck while she is not, she takes half of it and in the end parries. The
-- scythe as it flies can be struck back at her.
--
-- And the ground is hers: all through it she marks places of it in red, and what is marked comes up a moment later
-- (zone.luau). Thorns under whoever stands still; lanes where she cuts the air from afar; the crack her scythe leaves
-- ahead of it; the petals of the floor's rose, half of them and then the other half; where the scythe comes down.
--
-- One gets here by the bell: nobody rang it for her, and the door behind the altar has stayed shut.
local L = require("./layout")
local K = require("./compagnia")
local C = require("./cose")
local oscuro = require("./oscuro")
local V = require("./volti")
local Talk = require("./talk")
local signs = require("./segni")
local Z = require("./zone")
local F = require("./faces")
type Body = K.Body
local M = {}
local T = K.new()
local COURT = L.CORTE

local FALCE = "cimitero:falce"
core.register_item(FALCE, 1)
core.item_counts_as(FALCE, "weapon")
K.model("falce_held")
K.model("falce")
K.model("catena_sposa")
K.model("rovo")
core.register_item("wasteland:fede", 1)              -- the ring, brought here from the groom's world (games/wasteland, invitati.luau)
core.register_model("wasteland:fede_held", "fede_held.gltf")
core.register_item("cimitero:clessidra", 1)
K.model("clessidra_held")
V.setup("lisandra")
V.setup("morte")
K.kind("lisandra", 1000, 2.3)
-- The same, when there is nobody to fight in her any more.
core.register_mob("cimitero:sposa", core.register_model("cimitero:sposa", "lisandra.gltf"), 1000, 2.0, "worker", 0, 1, 1, "", 1, nil, false, nil, false, "mod:never")
K.kind("morte", 1000, 1.6)
K.kind("falce_viva", 1000, 1)

local SOULS = 9
local WORTH = { 26, 28, 24 }                -- what sets one free, in each of the three times
local REACH = 3.4
local LINES = {
    { "Sei in ritardo. La campana ha già suonato.", "La falce ha fame. Scappa, finché la tengo io." },
}

local B: { [string]: number } = {}
local stage = "vuota"           -- vuota, aspetta, arriva, lotta, falce, cade, nome, scena, calma
local stage_t = 0.0
local bride: Body? = nil
local souls, wound, poise, guard, guard_t = SOULS, 0.0, 0.0, 0, 0.0
local resume = SOULS            -- where the next try begins
local target, rests, turns, last = 0, 1.0, 0, ""
local caught, away = false, 0.0
local met: { [number]: boolean } = {}
local music = 0
local called = 0.0              -- seconds before the guests may be called again
local dest_x, dest_z = 0.0, 0.0
local chains = 0
local first = ""                -- a move owed, before any other
local soon: (() -> ())? = nil   -- the fight, once she has turned round
local falls: () -> ()

local function say(...: any) core.net.send(0, "nozze\t" .. table.concat({ ... }, "\t")) end
local function at(x: number, y: number, z: number): string return string.format("%.2f\t%.2f\t%.2f", x, y, z) end
local function sound(name: string, x: number, y: number, z: number) core.play_sound("cimitero:sposa_" .. name, x, y + 1.2, z) end
local function goes(what: string) stage, stage_t = what, 0 end
local function time_(): number return if souls > 6 then 1 elseif souls > 3 then 2 else 3 end

local function plays(name: string?)
    if music ~= 0 then core.sound_loop_stop(music) end
    music = if name then core.sound_loop("cimitero:" .. name, COURT.x, COURT.y + 4, COURT.z, 60, 0.55) else 0
end
local function shuts(shut: boolean)
    for _, c in L.CHIUSA do core.set_block(c[1], c[2], c[3], if shut then B.catene else 0) end
    if shut then sound("catene", COURT.x, COURT.y, COURT.z - 18) end
end
-- Who is in there to be fought.
local function inside(x: number, y: number, z: number, r: number): boolean
    return (x - COURT.x) ^ 2 + (z - COURT.z) ^ 2 < r * r and y > L.G - 1
end
local function guests(): { number }
    local list = {}
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x and y and z and core.health(p) > 0 and inside(x, y, z, COURT.wall) then table.insert(list, p) end
    end
    return list
end
-- Not out of the ring they fight in.
local function kept(x: number, z: number, r: number): (number, number)
    local dx, dz = x - COURT.x, z - COURT.z
    local d = math.sqrt(dx * dx + dz * dz)
    if d <= r then return x, z end
    return COURT.x + dx / d * r, COURT.z + dz / d * r
end

-- What she does, by name and clip; `bare`: with nothing in her hands.
local function does(b: Body, what: string, clip: string, bare: boolean?)
    b.does, b.t, b.hits, b.clip = what, 0, 0, clip
    b.held = if bare then "" else FALCE
    core.mob_act(b.id, clip, b.held)
end
local function stands(b: Body)
    local x, y, z = core.mob_pos(b.id)
    if x and y and z then core.mob_place(b.id, x, y, z) end
end
local function comes(b: Body, seconds: number)
    rests = seconds * (if souls <= 6 then 0.55 else 0.75)
    does(b, "viene", "attesa")
end

-- ------------------------------------------------------------ the scythe, when it is in nobody's hands
type Falce = { does: string, t: number, x: number, y: number, z: number, yaw: number, pitch: number, roll: number, fx: number, fz: number, gx: number, gz: number,
               a: number, n: number, hit: boolean, long: number, ox: number, oy: number, oz: number, mx: number, mz: number, body: Body? }
local falce: Falce? = nil
local FLAT, DOWN = 0.0, math.rad(90)       -- its blade level with the ground, or under the shaft

local function falce_at(x: number, y: number, z: number, what: string): Falce
    local f: Falce = { does = what, t = 0, x = x, y = y, z = z, yaw = 0, pitch = 0, roll = FLAT, fx = 0, fz = 1, gx = x, gz = z, a = 0, n = 0, hit = false, long = 0, ox = x, oy = y, oz = z, mx = x, mz = z }
    falce = f
    return f
end
local function falce_does(f: Falce, what: string)
    f.does, f.t, f.hit, f.ox, f.oy, f.oz = what, 0, false, f.x, f.y, f.z
end
local function falce_goes()
    if falce and falce.body then K.gone(T, falce.body) end
    falce = nil
    C.drop("nozze_falce")
end
local function falce_draw(f: Falce)
    C.thing("nozze_falce", FALCE, f.x, f.y, f.z, f.yaw, f.pitch, f.roll, if f.body then 1.45 else 1)
end

-- ------------------------------------------------------------ the ground in red
local sown = 3.0                -- seconds to the next thorns under somebody's feet
local soon_: { { t: number, fn: () -> () } } = {}
local goal = ""                 -- what she does when she comes out of her veil, if not strike
local half = 0                  -- which petals of the rose are next
local function later(t: number, fn: () -> ()) table.insert(soon_, { t = t, fn = fn }) end
local function rose(x: number, z: number, r: number?, wait: number?)
    x, z = kept(x, z, COURT.r + 1)
    Z.adds("tonda", x, COURT.y, z, r or 1.35, 0, wait or 1.05, 4, "rovi")
end
-- From there that way, as far as there is floor. `hurts` 0: only to say where something else will pass.
local function lane(x: number, z: number, fx: number, fz: number, long: number, wide: number, wait: number, hurts: number, style: string)
    Z.adds("striscia", x, COURT.y, z, long, wide, wait, hurts, style, fx, fz)
end
local function turned(fx: number, fz: number, by: number): (number, number)
    local c, n = math.cos(by), math.sin(by)
    return fx * c - fz * n, fx * n + fz * c
end
local HEARD: { [string]: { string } } = { rovi = { "rovi" }, taglio = { "gira" }, petalo = { "batte" }, schianto = { "strappa" } }
local function ground_step(dt: number)
    for i = #soon_, 1, -1 do
        local w = soon_[i]
        w.t -= dt
        if w.t <= 0 then
            table.remove(soon_, i)
            w.fn()
        end
    end
    local heard: { [string]: boolean } = {}
    Z.step(dt, guests(), function(g)
        local h = HEARD[g.style]
        if h == nil or heard[g.style] then return end
        heard[g.style] = true
        sound(h[1], if g.kind == "striscia" then g.x + g.fx * g.a / 2 else g.x, COURT.y, if g.kind == "striscia" then g.z + g.fz * g.a / 2 else g.z)
        say("scossa", if g.style == "petalo" then 2.5 else 1)
    end)
end
-- Thorns where somebody has stood too long; with the guests about, two more where they are going.
local function sows(dt: number, every: number, more: number)
    sown -= dt
    if sown > 0 then return end
    sown = every * (0.85 + math.random() * 0.3)
    for _, p in guests() do
        local x, _, z = core.player_pos(p)
        if x and z then rose(x, z, 2.0, 1.15) end
        for i = 1, more do
            later(i * 0.32, function()
                local ax, _, az = core.player_pos(p)
                if ax and az and (stage == "lotta" or stage == "falce") then rose(ax, az, 1.7, 1.0) end
            end)
        end
    end
end

-- ------------------------------------------------------------ rings along the ground
type Ring = { x: number, z: number, r: number, hit: { [number]: boolean } }
local rings = {} :: { Ring }
local RING = 8.5                          -- metres a second
local function rings_step(dt: number)
    for i = #rings, 1, -1 do
        local g = rings[i]
        g.r += RING * dt
        for _, p in guests() do
            local x, y, z = core.player_pos(p)
            if x and y and z and not g.hit[p] then
                local d = math.sqrt((x - g.x) ^ 2 + (z - g.z) ^ 2)
                if math.abs(d - g.r) < 0.55 and y - COURT.y < 0.45 then
                    g.hit[p] = true
                    K.duello.reaches(p, 4, (x - g.x) / math.max(d, 0.1), (z - g.z) / math.max(d, 0.1))
                end
            end
        end
        if g.r > 14 then table.remove(rings, i) end
    end
end

-- ------------------------------------------------------------ a soul set free
local function told()
    local who = if falce and falce.body then falce.body.id elseif bride then bride.id else 0
    say("anime", who, if stage == "lotta" or stage == "arriva" or stage == "falce" then souls else 0)
end
local function clears_up(b: Body?)
    rings, soon_, sown, goal = {}, {}, 3, ""
    Z.clear()
    C.clear("nozze_")
    if b and falce and falce.body == nil then falce = nil end
end

local function third(b: Body)
    -- It goes from her hand, and she up after it and no further: chains out of the pillars.
    clears_up(b)
    falce_goes()
    local x, y, z = core.mob_pos(b.id)
    goes("falce")
    b.spent = true
    b.does, b.t = "appesa", 0
    does(b, "appesa", "appesa", true)
    V.feel(b.id, "scared")
    chains = 4
    local f = falce_at(x or COURT.x, (y or COURT.y) + 2, z or COURT.z, "sale")
    local h = K.spawn(T, "falce", "falce_viva", f.x, f.y, f.z, 2)
    f.body = h
    if h then h.weight = 0 end
    sound("grido", f.x, f.y, f.z)
    sound("catene", f.x, f.y, f.z)
    say("dice", "Lisandra", "Non la tengo più. Non la tengo più!")
    say("scossa", 5)
    plays("sposa_tema_2")
    told()
end

local function second(b: Body)
    clears_up(b)
    if falce then falce_goes() end
    b.spent = true
    does(b, "muta", "crolla")
    V.feel(b.id, "sad")
    say("dice", "Lisandra", "Non sono io. È lei che mi tiene.")
    sound("crolla", COURT.x, COURT.y, COURT.z)
    first = "invoca"
end

local function free(x: number, y: number, z: number, p: number)
    souls -= 1
    wound = 0
    if souls == 8 or souls == 5 then first = "rosone" end       -- the first soul gone, in each of the two times she fights in
    sound("libera", x, y, z)
    say("libera", at(x, y + 1.1, z))
    K.stile.gain(p, 10)
    K.stile.pay(p, 2)
    told()
end

T.hit = function(b: Body, m: any, _: number, _: number, p: number): (number, boolean)
    local x, y, z = core.mob_pos(b.id)
    if x == nil or y == nil or z == nil then return -1, false end
    local worth = m.damage :: number
    if b.g == "falce" then
        local f = falce
        if f == nil or stage ~= "falce" or f.does == "sale" then return -1, false end
        local open = f.does == "piantata"
        b.after = function() end
        wound += if open then worth else worth * 0.4
        if wound >= WORTH[3] then
            free(x, y, z, p)
            if chains > 1 then
                chains -= 1
                C.drop("nozze_c" .. (chains + 1))
                sound("catena", COURT.x, COURT.y + 1, COURT.z)
            end
            if souls <= 0 then falls() elseif open then f.t = math.max(f.t, f.long - 0.35) end
        end
        return math.max(1, worth // 1), not open
    end
    if stage ~= "lotta" then return -1, false end
    local open = b.does == "piantata" or b.does == "aperta" or b.does == "crolla" or b.does == "vuota" or b.does == "colpita"
    local stays = function() if b.does ~= "miete" and b.does ~= "rimiete" and b.does ~= "valzer" then core.mob_place(b.id, x, y, z) end end
    b.after = stays
    if b.does == "para" then return 1, true end
    if open then
        if b.does == "vuota" or b.does == "colpita" then b.after = function() stays(); does(b, "colpita", "colpita", true) end end
    else
        poise += worth + (if m.breaks then 14 else 0)
        guard = if guard_t > 0 then guard + 1 else 1
        guard_t = 2.2
        worth *= 0.5
        if m.breaks and string.sub(b.does, -7) == "_carica" or poise >= 46 then
            -- Run through as she draws back, or struck too often: down on one knee.
            poise, guard = 0, 0
            b.after = function()
                stays()
                does(b, "crolla", "crolla")
                sound("crolla", x, y, z)
                K.tell("spezza", x, y + 1.2, z)
            end
        elseif b.does == "viene" and guard >= 4 then
            guard = 0
            b.after = function()
                stays()
                does(b, "para", "para")
                sound("para", x, y, z)
            end
            return 1, true
        end
    end
    wound += worth
    if wound >= WORTH[time_()] then
        local was = time_()
        free(x, y, z, p)
        if time_() ~= was then
            resume = souls
            b.after = function() if time_() == 2 then second(b) else third(b) end end
        end
    end
    return math.max(1, m.damage // 1), false
end
T.shut = function(b: Body): boolean return b.spent or b.g ~= "falce" and b.does == "para" end
T.stepped = function() end
T.taunted = function() rests = 0 end
T.busy = function(busy: { [number]: number })
    if stage == "lotta" and bride and bride.does ~= "viene" or stage == "falce" then busy[target] = (busy[target] or 0) + 1 end
end

-- The bell, and the scythe as it goes by: neither is a creature, and a blade finds them.
local rung = 0.0
local function open_(): boolean return core.storage_get("campana") == "1" end
local function ring(p: number)
    if rung > 0 then return end
    rung = 4
    local x, y, z = L.CAMPANA.x, L.CAMPANA.y, L.CAMPANA.z
    core.play_sound("cimitero:sposa_campana", x, y, z)
    for _, q in core.players() do
        local ax, ay, az = core.player_pos(q)
        if q ~= p and ax and ay and az then core.play_sound("cimitero:sposa_campana", ax, ay + 12, az) end
    end
    say("rintocco", at(x, y, z))
    if not open_() then
        core.storage_set("campana", "1")
        core.notice(p, "La campana delle nozze ha suonato. Dietro l'altare si è aperta una porta.")
    end
end
T.slashed = function(p: number, x: number, y: number, z: number, m: any, fx: number, fz: number): boolean
    if (x - L.CAMPANA.x) ^ 2 + (z - L.CAMPANA.z) ^ 2 < 4 ^ 2 and math.abs(y + 1.5 - L.CAMPANA.y) < 3 then
        ring(p)
        return true
    end
    local f = falce
    if f == nil or not (f.does == "va" or f.does == "torna" or f.does == "giostra") then return false end
    local dx, dz = f.x - x, f.z - z
    local far = math.sqrt(dx * dx + dz * dz)
    if far > m.reach + 0.9 or math.abs(f.y - y - 1) > 1.9 or far > 1 and (dx * fx + dz * fz) / far < -0.1 then return false end
    sound("ribatte", f.x, f.y - 1, f.z)
    C.burst("scoppio", f.x, f.y, f.z)
    K.stile.gain(p, 16)
    core.net.send(p, "scossa\t4")
    if f.does == "giostra" then
        falce_does(f, "piantata")
        f.long = 2.8
        f.y = COURT.y + 0.9
        K.tell("botto", f.x, COURT.y, f.z)
    else
        falce_does(f, "ribattuta")
    end
    return true
end

-- ------------------------------------------------------------ her blows
local function reach(b: Body, x: number, y: number, z: number, r: number, wide: number, high: number, damage: number)
    for _, p in guests() do
        local px, py, pz = core.player_pos(p)
        if px == nil or py == nil or pz == nil then continue end
        local dx, dz = px - x, pz - z
        local d = math.max(math.sqrt(dx * dx + dz * dz), 0.05)
        if d < r and (dx * b.fx + dz * b.fz) / d > wide and py - y < high and py - y > -1.5 then
            b.hits += 1
            K.duello.reaches(p, damage, dx / d, dz / d)
        end
    end
end
local MOVES: { [string]: (Body, number) -> () } = {
    miete = function(b) does(b, "miete_carica", "miete_carica"); turns = 0; K.glint(b) end,
    lancia = function(b) does(b, "lancia_carica", "lancia_carica"); K.glint(b) end,
    svanisce = function(b)
        does(b, "svanisce", "svanisce")
        local x, y, z = core.mob_pos(b.id)
        if x and y and z then sound("svanisce", x, y, z) end
    end,
    tagli = function(b) does(b, "tagli_carica", "miete_carica"); turns = 0; K.glint(b) end,
    rosone = function(b)
        goal = "rosone"
        does(b, "svanisce", "svanisce")
        local x, y, z = core.mob_pos(b.id)
        if x and y and z then sound("svanisce", x, y, z) end
    end,
    batte = function(b) does(b, "batte", "batte"); turns = 0; K.glint(b) end,
    aggancia = function(b) does(b, "aggancia_carica", "lancia_carica"); K.glint(b) end,
    valzer = function(b) does(b, "valzer_carica", "miete_carica"); K.glint(b) end,
    bouquet = function(b) does(b, "bouquet", "bouquet") end,
    invoca = function(b)
        does(b, "invoca", "invoca")
        called = 24
        local x, y, z = core.mob_pos(b.id)
        if x and y and z then sound("invoca", x, y, z) end
    end,
}
local function picks(flat: number): string
    if first ~= "" then
        local it = first
        first = ""
        return it
    end
    local odds: { [string]: number }
    if time_() == 1 then
        odds = if flat < 4.4 then { miete = 2.4, svanisce = 1.6, lancia = 0.8, tagli = 1.6, rosone = 1 } else { lancia = 1.8, tagli = 2.4, svanisce = if flat > 9 then 3.4 else 1.6, rosone = 0.9 }
    else
        odds = if flat < 4.4 then { miete = 1.6, svanisce = 1.4, batte = 1.3, valzer = 1.4, bouquet = 0.8, rosone = 1.6, tagli = 1.1 } else { lancia = 1.4, aggancia = 2, bouquet = if flat > 9 then 0.6 else 1.4, tagli = 1.6, rosone = 1.3, svanisce = if flat > 9 then 4 else 1.4, batte = if flat > 11 then 0 else 1 }
        if called <= 0 and K.F.count(target, 26) <= 1 then odds.invoca = 1.5 end
    end
    odds[last] = nil
    local sum = 0.0
    for _, o in odds do sum += o end
    local k = math.random() * sum
    for name, o in odds do
        k -= o
        if k <= 0 then return name end
    end
    return "miete"
end

local function fights(b: Body, dt: number)
    local x, y, z = core.mob_pos(b.id)
    local px, py, pz = core.player_pos(target)
    if x == nil or y == nil or z == nil or px == nil or py == nil or pz == nil then return end
    local dx, dz = px - x, pz - z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    dx, dz = dx / flat, dz / flat
    guard_t -= dt
    called -= dt
    poise = math.max(0, poise - 3 * dt)
    local t, d = b.t, b.does
    local function aims() b.fx, b.fz = dx, dz; core.mob_face(b.id, px, pz) end
    local function lunges(most: number)
        local v = math.clamp((flat - 1.7) * 5, 0, most)
        core.mob_velocity(b.id, b.fx * v, 0.6, b.fz * v)
    end
    -- Not while she is on her knees: then the ground is theirs.
    if d ~= "aperta" and d ~= "crolla" and d ~= "muta" and d ~= "piantata" and d ~= "rosone" and d ~= "rosone_b" and d ~= "bouquet" then
        sows(dt, if time_() == 1 then 5 else 4.4, if time_() == 1 then 0 else 2)
    end
    if d == "viene" then
        rests -= dt
        -- From far she comes nearer first, for a while.
        if rests <= (if flat > 7 then -1.0 else 0) and K.F.may(target, -dx, -dz, flat) then
            K.F.takes(target)
            stands(b)
            aims()
            last = picks(flat)
            MOVES[last](b, flat)
        elseif t > 0.3 then
            b.t = 0
            local cx, cz = kept(px, pz, COURT.r)
            if flat > 3 and (cx - x) ^ 2 + (cz - z) ^ 2 > 2 then
                K.act(b, "incede")
                core.mob_goto(b.id, cx // 1, COURT.y, cz // 1)
            else
                K.act(b, "attesa")
                stands(b)
                core.mob_face(b.id, px, pz)
            end
        end
    elseif d == "miete_carica" then
        if t < 0.5 then aims() end
        if t > 0.62 then
            does(b, "miete", "miete")
            lunges(9)
            sound("falce", x, y, z)
            say("arco", b.id, string.format("%.2f\t%.2f\t1", b.fx, b.fz))
        end
    elseif d == "miete" then
        if b.hits == 0 and t > 0.06 and t < 0.27 then reach(b, x, y, z, REACH, -0.1, 1.05, 5) end
        if t > 0.42 then
            if turns == 0 and (time_() == 2 or math.random() < 0.6) then
                turns = 1
                aims()
                does(b, "rimiete", "rimiete")
            else
                comes(b, 1.1)
            end
        end
    elseif d == "rimiete" then
        if t < 0.12 then aims() end
        if t >= 0.14 and t - dt < 0.14 then
            lunges(9)
            sound("falce", x, y, z)
            say("arco", b.id, string.format("%.2f\t%.2f\t-1", b.fx, b.fz))
        end
        if b.hits == 0 and t > 0.2 and t < 0.42 then reach(b, x, y, z, REACH, -0.1, 1.05, 5) end
        if t > 0.8 then comes(b, 1.2) end
    elseif d == "lancia_carica" then
        if t < 0.35 then aims() end
        if t >= 0.35 and t - dt < 0.35 then lane(x + b.fx * 0.8, z + b.fz * 0.8, b.fx, b.fz, math.clamp(flat + 4, 8, 13), 3.2, 0.62, 0, "") end
        if t > 0.7 then does(b, "lancia", "lancia") end
    elseif d == "lancia" then
        if t > 0.12 and b.held ~= "" then
            b.held = ""
            core.mob_act(b.id, "lancia", "")
            local f = falce_at(x + b.fx * 1.4, y + 1.05, z + b.fz * 1.4, "va")
            f.fx, f.fz = b.fx, b.fz
            f.gx, f.gz = kept(x + b.fx * math.clamp(flat + 3.5, 7, 13), z + b.fz * math.clamp(flat + 3.5, 7, 13), COURT.wall - 3)
            sound("lancio", x, y, z)
        end
        if t > 0.5 then does(b, "vuota", "vuota", true) end
    elseif d == "vuota" then
        core.mob_face(b.id, px, pz)
        if falce == nil then does(b, "riprende", "riprende") end
    elseif d == "riprende" then
        if t > 0.5 then comes(b, 0.7) end
    elseif d == "colpita" then
        if t > 0.44 then if falce then does(b, "vuota", "vuota", true) else does(b, "riprende", "riprende") end end
    elseif d == "svanisce" then
        if t > 0.46 then
            b.spent = true
            say("petali", at(x, y, z))
            if goal ~= "" then
                dest_x, dest_z = COURT.x, COURT.z
                b.does, b.t = "sparita", 0
                return
            end
            -- To one side of whoever she is after, as their camera sees it: never from behind it.
            local a = math.rad(K.duello.yaw(target))
            local s = if math.random() < 0.5 then 1 else -1
            local o = math.rad(70 + math.random() * 40) * s
            local cx, cz = math.sin(a + o), -math.cos(a + o)
            local ox, oz = kept(px + cx * 2.7, pz + cz * 2.7, COURT.r + 1)
            if (ox - px) ^ 2 + (oz - pz) ^ 2 < 2 then ox, oz = kept(px - cx * 2.7, pz - cz * 2.7, COURT.r + 1) end
            dest_x, dest_z = ox, oz
            b.does, b.t = "sparita", 0
        end
    elseif d == "sparita" then
        core.mob_place(b.id, dest_x, COURT.y - 4, dest_z)
        if t >= 0.12 and t - dt < 0.12 then
            say("petali", at(dest_x, COURT.y, dest_z))
            sound("rose", dest_x, COURT.y, dest_z)
        end
        if t > 0.5 then
            core.mob_place(b.id, dest_x, COURT.y, dest_z)
            core.mob_face(b.id, px, pz)
            b.spent = false
            K.glint(b)
            if goal ~= "" then
                goal, turns, half = "", 0, math.random(0, 1)
                does(b, "rosone", "invoca")
            else
                does(b, "alza", "alza")
            end
        end
    elseif d == "rosone" then
        -- In the middle of the rose on the floor: four of its petals, then the other four, on her beat.
        if t >= 0.15 and t - dt < 0.15 then
            Z.adds("spicchi", COURT.x, COURT.y, COURT.z, COURT.r + 1, half, 1.3, 5, "petalo")
            sound("invoca", x, y, z)
        end
        if t > 1.07 then does(b, "rosone_b", "batte") end
    elseif d == "rosone_b" then
        local most = if time_() == 1 then 2 else 3
        if t >= 0.42 and t - dt < 0.42 then
            turns += 1
            half = 1 - half
            if turns < most then Z.adds("spicchi", COURT.x, COURT.y, COURT.z, COURT.r + 1, half, 1.02, 5, "petalo") end
        end
        if turns < most and t > 1.06 then does(b, "rosone_b", "batte")
        elseif turns >= most and t > 0.7 then
            does(b, "aperta", "in_ginocchio")
            b.out = 2.0
        end
    elseif d == "tagli_carica" then
        if t < 0.5 then aims() end
        if t > 0.55 then does(b, "tagli", "miete") end
    elseif d == "tagli" then
        -- The air cut from where she stands: what is ahead of the blade opens a moment after it.
        if t < 0.1 then aims() end
        if t >= 0.1 and t - dt < 0.1 then
            sound("falce", x, y, z)
            say("arco", b.id, string.format("%.2f\t%.2f\t%d", b.fx, b.fz, if turns % 2 == 0 then 1 else -1))
            local wide = if turns == 2 then 1 else 0
            for i = -wide, wide do
                local ax, az = turned(b.fx, b.fz, i * 0.42)
                lane(x + ax * 1.2, z + az * 1.2, ax, az, 14, 2, 0.8, 4, "taglio")
            end
        end
        if t > 0.5 then
            turns += 1
            if turns < (if time_() == 1 then 2 else 3) then does(b, "tagli", if turns % 2 == 1 then "rimiete" else "miete") else comes(b, 1.2) end
        end
    elseif d == "alza" then
        if t < 0.46 then aims() end
        if t > 0.6 then does(b, "cala", "cala") end
    elseif d == "cala" then
        if t >= 0.1 and t - dt < 0.1 then
            sound("cala", x, y, z)
            K.tell("botto", x + b.fx * 2, y, z + b.fz * 2)
            say("scossa", 2)
            local px2, pz2 = px - x, pz - z
            local along, across = px2 * b.fx + pz2 * b.fz, math.abs(px2 * b.fz - pz2 * b.fx)
            if along > -0.3 and along < 3.7 and across < 1.0 and py - y < 1.6 then K.duello.reaches(target, 6, b.fx, b.fz) end
            local wide = if time_() == 1 then 0 else 1
            for i = -wide, wide do
                local ax, az = turned(b.fx, b.fz, i * 0.6)
                lane(x + ax * 2.2, z + az * 2.2, ax, az, 9, 1.8, 0.75, 4, "schianto")
            end
        end
        if t > 0.36 then does(b, "piantata", "piantata") end
    elseif d == "piantata" then
        if t > 1.9 then
            does(b, "strappa", "strappa")
            sound("strappa", x, y, z)
        end
    elseif d == "strappa" then
        if t > 0.5 then comes(b, 0.5) end
    elseif d == "para" then
        if t > 0.4 then
            last = if math.random() < 0.5 then "svanisce" else "miete"
            aims()
            MOVES[last](b, flat)
        end
    elseif d == "crolla" then
        if t > 0.3 then does(b, "aperta", "in_ginocchio"); b.out = 2.5 end
    elseif d == "aperta" then
        if t > b.out then does(b, "si_rialza", "si_rialza") end
    elseif d == "si_rialza" then
        if t > 0.6 then comes(b, 0.4) end
    elseif d == "batte" then
        if t >= 0.38 and t - dt < 0.38 then
            local none: { [number]: boolean } = {}
            table.insert(rings, { x = x, z = z, r = 0.4, hit = none })
            C.burst("onda", x, y, z, RING, 12.5, 1)
            sound("batte", x, y, z)
            say("scossa", 1.5)
            if turns < 2 then Z.adds("tonda", x, COURT.y, z, 3.2, 0, 0.7, 4, "schianto") end        -- and at her feet, with the next
        end
        if t > 0.7 then
            turns += 1
            if turns < 3 then does(b, "batte", "batte") else
                does(b, "aperta", "in_ginocchio")
                b.out = 1.5
            end
        end
    elseif d == "aggancia_carica" then
        if t < 0.3 then aims() end
        if t >= 0.3 and t - dt < 0.3 then lane(x + b.fx, z + b.fz, b.fx, b.fz, 11.9, 1.7, 0.52, 0, "") end
        if t > 0.6 then
            does(b, "aggancia", "aggancia")
            sound("catena", x, y, z)
            caught = false
        end
    elseif d == "aggancia" then
        local long = if t < 0.22 then t / 0.22 * 11 elseif t < 0.45 then 11 else math.max(1.5, 11 * (1 - (t - 0.45) / 0.25))
        if t < 0.72 then
            C.line("nozze_g", "cimitero:catena_sposa", C.on(b.id, 1.15, b.fx * 1.9, b.fz * 1.9), C.at(x + b.fx * (1.9 + long), y + 1.0, z + b.fz * (1.9 + long)), 0.3, 0)
        else
            C.drop("nozze_g")
        end
        if not caught and b.hits == 0 and t > 0.08 and t < 0.45 then
            local along, across = (px - x) * b.fx + (pz - z) * b.fz, math.abs((px - x) * b.fz - (pz - z) * b.fx)
            if along > 0 and along < 1.9 + long and across < 0.8 and py - y < 1.5 then
                b.hits = 1
                caught = K.duello.reaches(target, 2, -b.fx, -b.fz)
                if caught then
                    core.player_launch(target, -b.fx * math.clamp((flat - 2) * 3.4, 0, 15.5), 3.2, -b.fz * math.clamp((flat - 2) * 3.4, 0, 15.5), 0.7)
                    sound("catena", px, py, pz)
                end
            end
        end
        if t > 0.9 then
            if caught then
                aims()
                last = "valzer"
                MOVES.valzer(b, flat)
            else
                does(b, "aperta", "in_ginocchio")
                b.out = 1.5
            end
        end
    elseif d == "valzer_carica" then
        aims()
        if t > 0.6 then does(b, "valzer", "valzer") end
    elseif d == "valzer" then
        local v = if (x - COURT.x) ^ 2 + (z - COURT.z) ^ 2 > (COURT.r + 1) ^ 2 then 0 else 4.4
        b.fx += (dx - b.fx) * math.min(1, dt * 3)
        b.fz += (dz - b.fz) * math.min(1, dt * 3)
        core.mob_velocity(b.id, b.fx * v, 0, b.fz * v)
        if (t * 1000) // 360 ~= ((t - dt) * 1000) // 360 then
            sound("gira", x, y, z)
            say("arco", b.id, string.format("%.2f\t%.2f\t2", b.fx, b.fz))
            b.hits = 0
            rose(x, z, 1.5, 0.95)                    -- thorns where she has danced
        end
        if b.hits == 0 then reach(b, x, y, z, 2.9, -1, 1.3, 4) end
        if t > 2.3 then
            stands(b)
            does(b, "aperta", "in_ginocchio")
            b.out = 1.8
        end
    elseif d == "bouquet" then
        if t < 0.4 then aims() end
        if t >= 0.6 and t - dt < 0.6 then
            sound("rose", x, y, z)
            say("lancio", at(x, y + 2.2, z))
            for _, p in guests() do
                local ax, _, az = core.player_pos(p)
                if ax and az then rose(ax, az) end
            end
            local a = math.random() * 6.28
            for i = 1, 5 do rose(px + math.cos(a + i * 1.257) * 2.7, pz + math.sin(a + i * 1.257) * 2.7) end
        end
        if t > 1.0 then comes(b, 1.0) end
    elseif d == "invoca" then
        if t >= 0.95 and t - dt < 0.95 then
            for _ = 1, 2 do
                local id = K.near("scheletro", px, py, pz, 5.5)
                local ax, ay, az = core.mob_pos(id)
                if ax and ay and az then C.burst("anima", ax, ay, az) end
            end
        end
        if t > 1.4 then comes(b, 0.8) end
    elseif d == "muta" then
        if t >= 1.5 and t - dt < 1.5 then
            does(b, "muta", "invoca")
            b.t = 1.5
            V.feel(b.id, "angry")
            sound("grido", x, y, z)
            K.tell("botto", x, y, z)
            say("scossa", 4)
            plays("sposa_tema_2")
            for _, p in guests() do
                local ax, _, az = core.player_pos(p)
                if ax and az and (ax - x) ^ 2 + (az - z) ^ 2 < 49 then
                    local l = math.max(math.sqrt((ax - x) ^ 2 + (az - z) ^ 2), 0.1)
                    core.player_launch(p, (ax - x) / l * 9, 4, (az - z) / l * 9, 0.7)
                end
            end
        end
        if t > 2.6 then
            b.spent = false
            comes(b, 0.2)
        end
    end
end

-- The scythe she has thrown: out, a turn there, and back to her hand; or struck back, into her.
local function thrown(b: Body, f: Falce, dt: number)
    local bx, by, bz = core.mob_pos(b.id)
    if bx == nil or by == nil or bz == nil then return end
    f.yaw += 11 * dt
    local function cuts()
        if f.hit then return end
        for _, p in guests() do
            local x, y, z = core.player_pos(p)
            if x and y and z and (x - f.x) ^ 2 + (z - f.z) ^ 2 < 1.7 ^ 2 and y - COURT.y < 1.35 then
                f.hit = true
                K.duello.reaches(p, 5, f.fx, f.fz)
            end
        end
    end
    if f.does == "va" then
        local k = math.min(1, f.t / 0.8)
        k = 1 - (1 - k) ^ 2
        f.x, f.z = f.ox + (f.gx - f.ox) * k, f.oz + (f.gz - f.oz) * k
        cuts()
        if f.t > 1.15 then
            falce_does(f, "torna")
            sound("lancio", f.x, f.y, f.z)
        end
    elseif f.does == "torna" then
        local k = math.min(1, (f.t / 0.95) ^ 2)
        local nx, nz = f.ox + (bx - f.ox) * k, f.oz + (bz - f.oz) * k
        local l = math.max(math.sqrt((bx - f.ox) ^ 2 + (bz - f.oz) ^ 2), 0.1)
        f.fx, f.fz = (bx - f.ox) / l, (bz - f.oz) / l
        f.x, f.z = nx, nz
        cuts()
        if k >= 1 then falce_goes() end
    elseif f.does == "ribattuta" then
        local k = math.min(1, f.t / 0.3)
        f.x, f.z, f.y = f.ox + (bx - f.ox) * k, f.oz + (bz - f.oz) * k, f.oy + math.sin(k * math.pi) * 0.7
        f.yaw += 8 * dt
        if k >= 1 then
            falce_goes()
            does(b, "aperta", "in_ginocchio")
            b.out = 3.2
            poise = 0
            sound("crolla", bx, by, bz)
            K.tell("spezza", bx, by + 1.2, bz)
            C.burst("scoppio", bx, by + 1, bz)
        end
    end
end

-- And by itself.
local function alone(f: Falce, dt: number)
    local px, py, pz = core.player_pos(target)
    if px == nil or py == nil or pz == nil then return end
    local quick = if souls <= 1 then 1.3 else 1
    local function to(x: number, y: number, z: number, rate: number)
        local k = 1 - math.exp(-dt * rate)
        f.x, f.y, f.z = f.x + (x - f.x) * k, f.y + (y - f.y) * k, f.z + (z - f.z) * k
    end
    local dx, dz = px - f.x, pz - f.z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    local facing = math.atan2(-dx, -dz)
    local t = f.t
    if f.does == "sale" then
        to(COURT.x, COURT.y + 4.5, COURT.z, 2)
        f.yaw += 9 * dt
        f.pitch = math.rad(80)
        if t > 1.8 then
            falce_does(f, "ronda")
            f.a = math.atan2(f.z - pz, f.x - px)
            f.long = 1.4
            f.n = 0
        end
    elseif f.does == "ronda" then
        f.a += 1.0 * dt * quick
        local x, z = kept(px + math.cos(f.a) * 4.6, pz + math.sin(f.a) * 4.6, COURT.r + 1.5)
        to(x, COURT.y + 1.5 + math.sin(t * 3) * 0.2, z, 3.2)
        f.yaw = K.turn(f.yaw, facing, 6 * dt)
        f.pitch += (math.rad(75) - f.pitch) * math.min(1, dt * 6)
        f.roll = DOWN
        if t > f.long / quick and K.F.may(target, -dx, -dz, flat) then
            K.F.takes(target)
            f.n += 1
            if f.body then K.glint(f.body) end
            falce_does(f, if f.n % 2 == 1 then "alza" else "corre")
            f.a = math.atan2(f.z - pz, f.x - px)
        end
    elseif f.does == "alza" then
        -- Up, and back over what would be its shoulder.
        to(px + math.cos(f.a) * 4.2, COURT.y + 3.1, pz + math.sin(f.a) * 4.2, 6)
        f.yaw = K.turn(f.yaw, facing, 9 * dt)
        f.pitch += (math.rad(125) - f.pitch) * math.min(1, dt * 8)
        -- Where it comes down is settled, and red, well before it does.
        local set = 0.2 / quick
        if t >= set and t - dt < set then
            f.mx, f.mz = kept(px, pz, COURT.r + 2)
            Z.adds("tonda", f.mx, COURT.y, f.mz, 2.4, 0, 0.8 / quick - set + 0.26, 5, "schianto")
        end
        if t > 0.8 / quick then
            local mx, mz = f.mx - f.x, f.mz - f.z
            local l = math.max(math.sqrt(mx * mx + mz * mz), 0.01)
            falce_does(f, "cala")
            f.fx, f.fz = mx / l, mz / l
            f.gx, f.gz = f.mx - f.fx * 1.3, f.mz - f.fz * 1.3
            sound("falce", f.x, f.y, f.z)
        end
    elseif f.does == "cala" then
        local k = math.min(1, t / 0.24)
        f.x, f.y, f.z = f.ox + (f.gx - f.ox) * k, f.oy + (COURT.y + 1.0 - f.oy) * k * k, f.oz + (f.gz - f.oz) * k
        f.pitch = math.rad(125 - 175 * k)
        if k >= 1 then
            sound("cala", f.x, COURT.y, f.z)
            local ex, ez = f.x + f.fx * 1.3, f.z + f.fz * 1.3
            K.tell("botto", ex, COURT.y, ez)
            say("scossa", 2.5)
            for i = 0, 2 do                          -- and what flies off it, further on
                local ax, az = turned(f.fx, f.fz, (i - 1) * 0.9)
                rose(ex + ax * 4.2, ez + az * 4.2, 1.6, 0.75)
            end
            falce_does(f, "piantata")
            f.long = 2.4
        end
    elseif f.does == "piantata" then
        f.pitch = math.rad(-50 + math.sin(t * 40) * (if t > f.long - 0.6 then 5 else 0.8))
        f.roll = DOWN
        if t > f.long then
            falce_does(f, "ronda")
            f.a = math.atan2(f.z - pz, f.x - px)
            f.long = 1.3
            sound("strappa", f.x, COURT.y, f.z)
        end
    elseif f.does == "corre" then
        -- Off to the edge, level, turning faster and faster.
        local x, z = kept(COURT.x + math.cos(f.a) * 12, COURT.z + math.sin(f.a) * 12, 12)
        to(x, COURT.y + 0.75, z, 4.5)
        f.pitch += (0 - f.pitch) * math.min(1, dt * 8)
        f.roll += (FLAT - f.roll) * math.min(1, dt * 8)
        f.yaw += math.min(12, t * 15) * dt
        local set = 0.5 / quick
        if t >= set and t - dt < set then
            f.fx, f.fz = dx / flat, dz / flat
            lane(f.x, f.z, f.fx, f.fz, 24.5, 3.5, 1.5 / quick, 0, "")
        end
        if t > 1.0 / quick then
            falce_does(f, "giostra")
            f.a = 0
            sound("lancio", f.x, f.y, f.z)
        end
    elseif f.does == "volta" then
        f.yaw += 13 * dt
        if t > 0.5 / quick then
            falce_does(f, "giostra")
            sound("lancio", f.x, f.y, f.z)
        end
    elseif f.does == "giostra" then
        local v = 12.5 * quick
        f.yaw += 12 * dt
        f.x += f.fx * v * dt
        f.z += f.fz * v * dt
        for _, p in guests() do
            local x, y, z = core.player_pos(p)
            if x and y and z and not f.hit and (x - f.x) ^ 2 + (z - f.z) ^ 2 < 2.1 ^ 2 and y - COURT.y < 1.15 then
                f.hit = true
                K.duello.reaches(p, 5, f.fx, f.fz)
            end
        end
        local out = (f.x - COURT.x) * f.fx + (f.z - COURT.z) * f.fz
        if out > 0 and not inside(f.x, COURT.y, f.z, 12.5) then
            f.a += 1
            if f.a < 3 then
                -- About, and through again.
                falce_does(f, "volta")
                f.fx, f.fz = dx / flat, dz / flat
                lane(f.x, f.z, f.fx, f.fz, 24.5, 3.5, 1.4 / quick, 0, "")
            else
                falce_does(f, "piantata")
                f.long = 2.6
                f.y = COURT.y + 1
                f.yaw = math.atan2(-f.fx, -f.fz)
                sound("cala", f.x, COURT.y, f.z)
                K.tell("botto", f.x, COURT.y, f.z)
            end
        end
    end
    local h = f.body
    if h then
        -- Where a blow finds it: along the shaft, and lower as it is stuck there.
        core.mob_place(h.id, f.x, math.max(COURT.y, f.y - 0.75), f.z)
        h.spent = f.does == "sale"
    end
end

-- ------------------------------------------------------------ how it ends
function falls()
    local b, f = bride, falce
    if b == nil or f == nil then return end
    goes("cade")
    Z.clear()
    told()
    if f.body then
        K.gone(T, f.body)
        f.body = nil
    end
    falce_does(f, "cade")
    f.gx, f.gz = COURT.x + 1.6, COURT.z + 13.2
    sound("ribatte", f.x, f.y, f.z)
    sound("grido", f.x, f.y, f.z)
    plays(nil)
    say("scossa", 5)
    resume = 3
end

local function quiet(b: Body)
    -- No longer one of those that fight.
    core.mob_become(b.id, "cimitero:sposa")
    core.mob_undying(b.id, true)
    K.stile.spared[b.id] = true
    b.spent = true
end

local function falling(b: Body, f: Falce, dt: number)
    local t = stage_t
    if f.does == "cade" then
        local k = math.min(1, t / 1.3)
        f.x, f.z, f.y = f.ox + (f.gx - f.ox) * k, f.oz + (f.gz - f.oz) * k, f.oy + (COURT.y + 0.12 - f.oy) * k + math.sin(k * math.pi) * 3.5
        f.yaw += 10 * dt * (1 - k)
        f.pitch, f.roll = f.pitch * (1 - k), f.roll * (1 - k)
        if k >= 1 then
            f.does = "terra"
            f.pitch, f.roll, f.yaw = 0, 0, 1.2
            sound("para", f.x, f.y, f.z)
            for i = 1, 4 do C.drop("nozze_c" .. i) end
            sound("catene", COURT.x, COURT.y, COURT.z)
        end
    end
    local k = math.clamp((t - 1.4) / 0.8, 0, 1)
    core.mob_place(b.id, COURT.x, COURT.y + 1.3 * (1 - k * k), COURT.z)
    if k >= 1 then
        does(b, "piange", "piange", true)
        quiet(b)
        V.new(b.id, "lisandra", "sad")
        shuts(false)
        core.storage_set("lisandra", "nome")
        goes("nome")
    end
end

local function actor(id: number, name: string, colour: string, voice: string, up: number): Talk.Actor
    return { id = id, name = name, colour = colour, voice = "cimitero:" .. voice, beat = 34, up = up, face = F.new(id) }
end

local death = 0
local function death_goes()
    local id = death
    death = 0
    if id ~= 0 then oscuro.goes(id, function() K.stile.spared[id] = nil end) end
end
-- The lens comes near for everybody who hears it.
local function lens(id: number): (number, boolean) -> ()
    return function(q: number, on: boolean) core.net.send(q, "nozze\tscena\t" .. (if on then id else 0)) end
end
local function names(b: Body, p: number)
    goes("scena")
    local actors: { [string]: Talk.Actor } = { lisandra = actor(b.id, "Lisandra", "190,170,235", "sposa_say", 1.5) }
    actors.lisandra.name = "La sposa"
    local how = ""
    local function wrong(name: string): any
        return { name, { { who = "lisandra", look = "angry", say = "No. Quella ha già la sua pietra. Me la ricordo: l'ho mietuta io.", run = function() how = "no" end } } }
    end
    local steps: { any } = {
        { who = "lisandra", look = "sad", say = "Nove. Le ho sentite andare via, una per una. È la prima volta che qualcuno me le toglie." },
        { who = "lisandra", say = "La falce dorme. Ma si sveglia, si sveglia sempre. Io non so più dire basta: non so più chi lo dice." },
        { who = "lisandra", look = "scared", say = "Tu conti le anime e rimetti i nomi a posto. Allora dimmelo. Io chi ero?" },
        { ask = {
            wrong("Caterina."),
            wrong("Norina."),
            { "Lisandra.", {
                { who = "lisandra", look = "scared", say = "...", run = function()
                    how = "si"
                    does(b, "ascolta", "ascolta", true)
                    sound("nome", COURT.x, COURT.y, COURT.z)
                    say("quiete")
                end },
                { who = "lisandra", look = "sad", say = "Lisandra. Sì. Lo diceva piano, per non sciuparlo.", run = function() actors.lisandra.name = "Lisandra" end },
                { wait = 96, run = function()
                    does(b, "calma", "calma", true)
                    V.feel(b.id, "plain")
                    -- Beside her, seen from whoever has named her: the three of them in one picture.
                    local px, _, pz = core.player_pos(p)
                    local bx, _, bz = core.mob_pos(b.id)
                    local x, z = COURT.x, COURT.z + 3
                    if px and pz and bx and bz then
                        x, z = oscuro.beside(bx, COURT.y, bz, px, pz)
                    end
                    death = oscuro.comes("cimitero:morte", "cimitero:clessidra", x, COURT.y, z, bx or COURT.x, bz or COURT.z)
                    if death ~= 0 then
                        K.stile.spared[death] = true
                        V.new(death, "morte", "plain")
                        actors.morte = actor(death, "La Morte", "235,235,235", "morte_say", 1.7)
                        sound("morte", x, COURT.y, z)
                    end
                end },
                { who = "morte", to = "lisandra", say = "Nove anime in una notte. E nessuno che me le abbia chieste per favore." },
                { who = "lisandra", to = "morte", look = "scared", say = "Le ho fermate io. Cioè... è stato chi è venuto. Il patto l'ho rispettato!" },
                { who = "morte", to = "lisandra", say = "Il patto, Lisandra, l'hai firmato tu e lo pagate in due. A lui non l'hai detto." },
                { who = "morte", say = "E tu. L'hai fermata, non liberata. Ogni patto ha un prezzo, e questo si paga in anime rimesse al loro posto.",
                  run = function() if death ~= 0 then core.mob_act(death, "gira", "cimitero:clessidra") end end },
                { who = "morte", say = "Una campana suonerà. Suona sempre. Per che cosa, chiedilo alla sabbia.",
                  run = function() if death ~= 0 then core.mob_act(death, "clessidra", "cimitero:clessidra") end end },
                { wait = 84, run = function()
                    actors.morte = nil :: any
                    death_goes()
                end },
                { who = "lisandra", look = "plain", say = "Da qualche parte c'è il mio sposo. Se lo trovi, chiedigli dell'anello." },
                { who = "lisandra", look = "happy", say = "Io resto qui, sotto l'arco. Questa volta aspetto senza fare male a nessuno." },
            } },
            { "Non lo so.", {
                { who = "lisandra", look = "sad", say = "Allora cercalo. Un nome non sparisce: qualcuno l'avrà cucito da qualche parte.", run = function() how = "poi" end },
            } },
        } },
    }
    Talk.start(p, actors, steps, function(s: Talk.Scene, whole: boolean)
        death_goes()
        if how == "si" then
            core.storage_set("lisandra", "calma")
            for _, q in Talk.with(s) do K.stile.pay(q, 40) end
            does(b, "calma", "calma", true)
            V.feel(b.id, "plain")
            goes("calma")
            for _, q in Talk.with(s) do core.notice(q, "Lisandra ha di nuovo un nome. La falce dorme.  (+40 lumini)") end
        elseif how == "no" then
            -- It has heard a name, and none that holds it.
            goes("lotta")
            core.mob_become(b.id, "cimitero:lisandra")
            core.mob_undying(b.id, true)
            K.stile.spared[b.id] = nil
            V.new(b.id, "lisandra", "scared")
            shuts(true)
            souls, wound = 1, 0
            third(b)
        else
            -- Asked again, by whoever comes back to her.
            goes("nome")
            stage_t = if how == "poi" or whole then -6 else -2
        end
    end, lens(b.id))
end

-- ------------------------------------------------------------ from the first step in there to the last
local function clears()
    if bride then
        K.stile.spared[bride.id] = nil
        K.gone(T, bride)
    end
    if death ~= 0 then core.mob_remove(death) end
    bride, death = nil, 0
    falce_goes()
    clears_up(nil)
    plays(nil)
    shuts(false)
    say("anime", 0, 0)
    say("camera", 0)
    goes("vuota")
end

-- Where she waits, calm: before the arch; and out of the way of it once it is open.
local function waits_x(): number return COURT.x - (if core.storage_get("atto2") ~= "" then 4 else 0) end

local function appears()
    local how = core.storage_get("lisandra")
    local b = K.spawn(T, "sposa", "lisandra", if how == "calma" then waits_x() else COURT.x, COURT.y, COURT.z + (if how == "nome" then 0 elseif how == "calma" then 12 else 6), 1)
    if b == nil then return end
    bride = b
    b.weight = 0
    b.spent = true
    souls, wound, poise, guard, first, last = resume, 0, 0, 0, "", ""
    if how == "nome" or how == "calma" then
        local f = falce_at(COURT.x + 1.6, COURT.y + 0.12, COURT.z + 13.2, "terra")
        f.yaw = 1.2
        does(b, "ferma", if how == "nome" then "piange" else "calma", true)
        quiet(b)
        V.new(b.id, "lisandra", if how == "nome" then "sad" else "plain")
        goes(how)
    else
        does(b, "ferma", "attesa")
        V.new(b.id, "lisandra", "sad")
        goes("aspetta")
    end
    core.mob_face(b.id, COURT.x, COURT.z + (if how == "" then 30 else 0))
end

local function begins(b: Body, p: number)
    goes("arriva")
    target = p
    shuts(true)
    plays("sposa_tema")
    core.mob_face(b.id, (core.player_pos(p)) or COURT.x, COURT.z)
    say("camera", b.id)
    say("titolo", "Lisandra", "La sposa")
    told()
    local function on()
        if stage ~= "arriva" then return end
        goes("lotta")
        b.spent = false
        V.feel(b.id, "angry")
        if time_() == 3 then third(b) elseif time_() == 2 then
            plays("sposa_tema_2")
            comes(b, 0.6)
        else
            comes(b, 0.8)
        end
        told()
    end
    if met[p] then
        b.g = "sposa"
        soon = on
    else
        met[p] = true
        local steps: { any } = {}
        for _, line in LINES[1] do table.insert(steps, { who = "lisandra", say = line }) end
        Talk.start(p, { lisandra = actor(b.id, "La sposa", "190,170,235", "sposa_say", 1.5) }, steps, function(s: Talk.Scene)
            for _, q in Talk.with(s) do met[q] = true end
            on()
        end)
    end
end

local ring_talk: (number, Body) -> ()
local shown: { [number]: boolean } = {}      -- who has been spoken to about the ring, since they came near
T.step = function(dt: number)
    stage_t += dt
    rung -= dt
    local b, f = bride, falce
    if b then b.t += dt end
    if f then f.t += dt end
    if stage == "vuota" then return end
    if b == nil or core.mob_pos(b.id) == nil then
        bride = nil
        return clears()
    end
    local here = guests()
    if #here == 0 then
        away += dt
        if away > (if stage == "lotta" or stage == "falce" then 3 else 6) then
            local near = false
            for _, p in core.players() do
                local x, y, z = core.player_pos(p)
                if x and y and z and inside(x, y, z, 34) and core.health(p) > 0 then near = true end
            end
            if not near or stage == "lotta" or stage == "falce" or stage == "arriva" then return clears() end
        end
    else
        away = 0
    end
    if #here > 0 and not table.find(here, target) then target = here[1] end
    if stage == "aspetta" then
        for _, p in here do
            local x, y, z = core.player_pos(p)
            if x and y and z and inside(x, y, z, COURT.wall) and (x - COURT.x) ^ 2 + (z - COURT.z - 6) ^ 2 < 6.8 ^ 2 and Talk.of(p) == nil then return begins(b, p) end
        end
    elseif stage == "arriva" then
        if soon and stage_t > 1.6 then
            local on = soon
            soon = nil
            on()
        elseif soon == nil and stage_t > 30 then
            goes("lotta")
            b.spent = false
            comes(b, 0.5)
        end
    elseif stage == "lotta" then
        if #here > 0 then
            if math.random() < 0.004 and #here > 1 then target = here[math.random(#here)] end
            fights(b, dt)
            if falce and falce.body == nil then thrown(b, falce, dt) end
        end
        ground_step(dt)
        rings_step(dt)
    elseif stage == "falce" then
        local k = math.min(1, b.t / 1.2)
        core.mob_place(b.id, COURT.x, COURT.y + 1.3 * k + math.sin(b.t * 1.3) * 0.06, COURT.z)
        for i = 1, chains do
            local a = i * 1.571 + 0.5
            C.line("nozze_c" .. i, "cimitero:catena_sposa", C.on(b.id, 1.25), C.at(COURT.x + math.cos(a) * 20.5, COURT.y + 5.5, COURT.z + math.sin(a) * 20.5), 0.34, 0.9)
        end
        if f and #here > 0 then
            alone(f, dt)
            if f.does ~= "sale" then sows(dt, if souls <= 1 then 3.2 else 4.2, 0) end
        end
        ground_step(dt)
    elseif stage == "cade" then
        if f then falling(b, f, dt) end
    elseif stage == "nome" then
        if stage_t > 0.8 then
            for _, p in here do
                local x, _, z = core.player_pos(p)
                local bx, _, bz = core.mob_pos(b.id)
                if x and bx and (x - bx) ^ 2 + (z - bz) ^ 2 < 4 ^ 2 and Talk.of(p) == nil and K.F.count(p, 12) <= 1 then return names(b, p) end
            end
        end
    end
    if stage == "calma" then
        -- Back under the arch, where she said she would wait.
        local x, _, z = core.mob_pos(b.id)
        local there = x and z and (x - waits_x()) ^ 2 + (z - COURT.z - 12) ^ 2 < 2.5
        if there then
            if b.g ~= "arco" then
                b.g = "arco"
                K.act(b, "calma")
                core.mob_face(b.id, COURT.x, COURT.z)
            end
            -- With the ring on them there is no need to ask: she sees it.
            for _, p in here do
                local px, _, pz = core.player_pos(p)
                if px == nil or pz == nil or x == nil or z == nil then continue end
                local d2 = (px - x) ^ 2 + (pz - z) ^ 2
                if d2 > 9 ^ 2 then shown[p] = nil end
                -- Several who heard Tobia have each brought it, and one of them has given it to her already.
                if d2 < 9 ^ 2 and Talk.of(p) == nil and core.storage_get("fede") == "1" and core.bag_count(p, "wasteland:fede") > 0 then core.take_item(p, "wasteland:fede", 1) end
                if d2 < 4 ^ 2 and not shown[p] and Talk.of(p) == nil and K.F.count(p, 10) == 0 and core.storage_get("atto2") == ""
                    and (core.storage_get("fede") == "1" or core.bag_count(p, "wasteland:fede") > 0) then
                    shown[p] = true
                    ring_talk(p, b)
                end
            end
        elseif stage_t > 1.5 and stage_t // 0.6 ~= (stage_t - dt) // 0.6 then
            K.act(b, "incede")
            core.mob_goto(b.id, waits_x() // 1, COURT.y, (COURT.z + 12) // 1)
        end
    end
    if falce then falce_draw(falce) end
end

-- What she says once she has her name back.
local AFTER = {
    { "Ho provato a contare le stelle, ma qui non ce ne sono. Allora conto le pietre dritte. Aumentano, sai?", "plain" },
    { "La falce ogni tanto trema nel sonno. Le dico il mio nome, e smette.", "sad" },
    { "Gli invitati che sono rimasti sono ancora tutti seduti. Che pazienza.", "happy" },
    { "La sarta mi tiene da parte l'abito vero, quello bianco. Per le nozze devo passare a ritirarlo.", "happy" },
    { "Lui ride quando è contento. Se senti ridere, in un posto pieno di polvere, è il mio sposo.", "plain" },
}

-- After the Celebrante has gone out.
local SINCE = {
    { "Ho provato a dirlo piano, dritto, tutto in fila. «Sì, lo voglio.» Funziona ancora.", "happy" },
    { "La falce come sta? Dalle qualcosa da fare, ogni tanto. Si annoia, e quando si annoia taglia le tende.", "plain" },
    { "Se vedi Tobia, digli che ho detto sì. Quando potrò dirglielo io, lo sa solo chi tiene la clessidra.", "sad" },
    { "Le ho chiesto quale porta. Ha detto che le porte non si chiedono, si sentono.", "scared" },
    { "Dormo con le scarpe ai piedi. Lei me le guardava, l'altra notte, e non ha detto niente.", "plain" },
}
-- Until somebody has brought it.
-- What she asks for: the ring, and her veil for him.
local ASKS = {
    { "Gli anelli erano rimasti indietro, e lui è andato a prenderli. È finito in un mondo a parte, dove c'è polvere. Se lo trovi, l'anello riportalo a me.", "sad" },
    { "Il mio velo è caduto nella cripta allagata. Io a cercarlo ci sono andata, ma piangevo. Tu guarda in fondo, dove l'acqua fa luce.", "sad" },
    { "Se trovi il velo, tienilo per lui. Quando ride non sente più nessuno, ma quello lo conosce: ci ha riso sopra tutta la primavera.", "happy" },
}

-- The ring she asked for: she takes it, and remembers whose hand was holding the book.
local go: ({ number }, Body) -> ()
function ring_talk(p: number, b: Body)
    local brought = core.storage_get("fede") ~= "1"
    local yes = false
    local ask = { ask = {
        { "Andiamo a spegnerlo.", {
            { who = "lisandra", look = "sad", say = "Ci ho provato. Le candele che ha in testa non si consumano mai: per loro è ancora quel minuto." },
            { who = "lisandra", look = "plain", say = "Al mio borgo l'orologio si è fermato alle undici e sette, con la prima crepa. Quando ho risposto era già fermo. Finché non riparte, lui non si spegne." },
            { who = "lisandra", look = "scared", say = "Passa sotto l'arco: di là c'è quel giorno. Io non ci posso entrare, ci sono già.", run = function() yes = true end },
        } },
        { "Non ancora.", { { who = "lisandra", look = "plain", say = "Quando vuoi. Lui non ha fretta: aspetta da più tempo di me." } } },
    } }
    local steps: { any } = if brought then {
        { who = "lisandra", look = "scared", say = "Quello dove l'hai trovato?" },
        { who = "lisandra", look = "sad", say = "Aspetta. C'è scritto dentro, è così piccolo. «Tobia e Lisandra».", run = function(s: Talk.Scene)
            for _, q in Talk.with(s) do if core.take_item(q, "wasteland:fede", 1) > 0 then core.storage_set("fede", "1") end end
            does(b, "ascolta", "ascolta", true)
            sound("nome", COURT.x, COURT.y, COURT.z + 8)
        end },
        { who = "lisandra", look = "happy", say = "Tobia. Si chiama Tobia. Ride quando è contento, e quella mattina rideva tantissimo." },
        { who = "lisandra", look = "sad", say = "Io ero già all'altare. Il prete leggeva, e io pensavo: che voce strana. Non capivo una parola.", run = function() does(b, "calma", "calma", true) end },
        { who = "lisandra", look = "scared", say = "Le diceva al contrario. Le promesse, dalla fine al principio. E io ho risposto." },
        { who = "lisandra", look = "angry", say = "Non era il prete. Il prete aveva le mani calde. Quello era cera, e sotto la cera non c'era nessuno." },
        { who = "lisandra", look = "scared", say = "È uscito dalla crepa, quando il cielo si è aperto. Da allora le anime perse se le prende lui, prima che arrivino a riposare." },
        { who = "lisandra", look = "angry", say = "È ancora di là, vestito a messa, con dodici candele in testa. La messa non l'ha mai finita." },
        ask,
    } else { { who = "lisandra", look = "plain", say = "Eccoti. È ancora là dentro: di notte lo sento leggere." }, ask }
    Talk.start(p, { lisandra = actor(b.id, "Lisandra", "190,170,235", "sposa_say", 1.5) }, steps, function(s: Talk.Scene)
        V.feel(b.id, "plain")
        does(b, "calma", "calma", true)
        if yes and core.storage_get("fede") == "1" then go(Talk.with(s), b) end
    end, lens(b.id))
end
-- To the village first (borgo.luau). She goes on ahead to the cathedral when the clock there has struck.
function go(all: { number }, b: Body)
    core.storage_set("atto2", "borgo")
    local x, y, z = core.mob_pos(b.id)
    if x and y and z then core.play_sound("cimitero:borgo_strappo", x, y + 2, z) end
    for _, q in all do core.notice(q, "Sotto l'arco delle nozze si è aperto un portale. Dall'altra parte c'è il borgo di Lisandra.") end
end
-- While somebody is there on her behalf; and what she is told when they come back.
local WAITS = {
    { "L'orologio è sulla torre, in fondo alla piazza. Mio padre lo regolava ogni domenica. Male.", "plain" },
    { "Se vedi una ragazza vestita da sposa che ride, non dirle niente. Lasciala finire.", "sad" },
    { "Il borgo è lì, sotto l'arco. Io da questa parte ti aspetto, è una cosa che so fare.", "happy" },
}
local function letter_talk(p: number, b: Body)
    Talk.start(p, { lisandra = actor(b.id, "Lisandra", "190,170,235", "sposa_say", 1.5) }, {
        { who = "lisandra", look = "scared", say = "Una lettera sua? Leggimela tu. Io le mani le ho che tremano." },
        { who = "lisandra", look = "sad", say = "Due ore, scrive. Le contava lui, con l'orologio fermo." },
        { who = "lisandra", look = "sad", say = "Tutto questo tempo mi sono chiesta che cosa l'avesse fermato. Lui no di certo: di sposarsi non vedeva l'ora, ancora più di me." },
        { who = "lisandra", look = "happy", say = "«Sto già ridendo.» Sì. Questo è proprio lui." },
    }, function(s: Talk.Scene, whole: boolean)
        V.feel(b.id, "plain")
        if whole then
            core.storage_set("borgo:lettera", "1")
            for _, q in Talk.with(s) do K.stile.pay(q, 15) end
        end
    end, lens(b.id))
end

local asked = 0
function M.start(nodes: { [string]: number })
    B = nodes
    Z.reaches = K.duello.reaches
    signs.over(function() return if bride then bride.id else 0 end, 2.05, function(p: number): signs.Sign
        if stage == "nome" then return "next" elseif stage ~= "calma" then return nil end
        local act, fede = core.storage_get("atto2"), core.storage_get("fede")
        if act == "" and (fede == "1" or core.bag_count(p, "wasteland:fede") > 0) then return "next" end
        if core.storage_get("borgo:posta") == "4" and core.storage_get("borgo:lettera") ~= "1" then return "next" end
        return if act == "" and asked == 0 then "new" else nil
    end)
    core.event.on("core:used_mob", function(ev)
        local p, b = ev.player :: number, bride
        if b == nil or ev.target ~= b.id or stage ~= "calma" or Talk.of(p) or K.F.count(p, 10) > 1 then return end
        local act, fede = core.storage_get("atto2"), core.storage_get("fede")
        if act == "" and (fede == "1" or core.bag_count(p, "wasteland:fede") > 0) then return ring_talk(p, b) end
        if core.storage_get("borgo:posta") == "4" and core.storage_get("borgo:lettera") ~= "1" then return letter_talk(p, b) end
        local line = if act == "borgo" then WAITS[math.random(#WAITS)] elseif act == "fine" then SINCE[math.random(#SINCE)] elseif fede ~= "1" and (asked < #ASKS or math.random() < 0.6) then ASKS[asked % #ASKS + 1] else AFTER[math.random(#AFTER)]
        asked += 1
        Talk.start(p, { lisandra = actor(b.id, "Lisandra", "190,170,235", "sposa_say", 1.5) }, { { who = "lisandra", look = line[2], say = line[1] } :: any }, function() V.feel(b.id, "plain") end)
    end)
    core.event.on("core:used", function(ev)
        if ev.id == B.bronzo and (ev.x - L.CAMPANA.x) ^ 2 + (ev.z - L.CAMPANA.z) ^ 2 < 16 then
            ev.cancel = true
            return ring(ev.player :: number)
        end
        for _, w in L.SCRITTE do
            if ev.id == B.stele and ev.x == w.x and ev.z == w.z then
                ev.cancel = true
                core.notice(ev.player :: number, w.says)
            end
        end
    end)
    -- From elsewhere, and for trying it: her, from so many souls on (9, 6, 3; 0 to be told her name; -2 quiet and with her ring; -1, all forgotten).
    core.event.define("cimitero:lisandra", { fields = { souls = "number" } })
    core.event.on("cimitero:lisandra", function(ev)
        local n = ev.souls :: number
        clears()
        core.storage_set("campana", if n == -1 then "" else "1")
        core.storage_set("atto2", "")
        core.storage_set("fede", if n == -2 then "1" else "")
        core.storage_set("lisandra", if n == 0 then "nome" elseif n == -2 then "calma" else "")
        resume = if n > 0 then math.min(n, SOULS) else SOULS
        if n == -1 then
            table.clear(met)
            for _, c in L.GRATA do core.set_block(c[1], c[2], c[3], B.catene) end
        end
    end)
    local ticks = 0
    core.event.on("core:tick", function()
        V.tick()
        ticks += 1
        if ticks % 10 ~= 0 then return end
        if stage == "calma" and bride and core.storage_get("atto2") == "1" and Talk.of(target) == nil then clears() end      -- she has gone on ahead
        if stage == "vuota" and core.storage_get("atto2") ~= "1" then
            for _, p in core.players() do
                local x, y, z = core.player_pos(p)
                if x and y and z and core.health(p) > 0 and inside(x, y, z, 27) and z > 214 then
                    appears()
                    break
                end
            end
        end
        -- Struck, the bell opens the door; and it stays so when the place is made anew.
        if ticks % 40 == 0 and open_() then
            local first_ = true
            for _, c in L.GRATA do
                if core.get_block(c[1], c[2], c[3]) == B.catene then
                    core.set_block(c[1], c[2], c[3], 0)
                    if first_ then sound("catene", c[1], c[2], c[3]) end
                    first_ = false
                end
            end
        end
        if ticks % 60 == 0 and bride then told() end            -- for whoever has come in since
    end)
end

return M
