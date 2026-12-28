--!strict
-- The valley's battle, on the server (valle_pianta.luau: its ground and the
-- fist; valle_schermo.luau: what is seen of it). An open war: reds and blues, who
-- were one garrison before the fracture, on the same side of the bags; the
-- legion coming on; and over it the hand, which comes down as a fist on whoever
-- it likes and stays on the ground a while before it goes up again. Cracked
-- enough, it opens, and the core is bare for four hits. Three times, each its
-- own way:
--
--   1  the soldiers have laid three charges: have it come down on them;
--   2  the blues' tank has no shells, and the reds have shells: carried across
--      the field, and fired when the fist is down;
--   3  Basoalth, swallowed with what was his, takes hold of it from inside: up on
--      the knuckles, and at the crack on top.
--
-- What is done to the seams, or to the echo, makes it angry: it strikes at once.
--
-- And with the core bare there is the truce: whoever is there shows them where, by keeping their look on a place of the hand till it
-- is marked. The blues fire at the first and the reds at the second; at the third, both, and Basoalth pulls up a piece of his own
-- mountain, they climb on it, and he throws it.
local L = require("./layout")
local M = require("./mondi")
local P = require("./valle_pianta")
local W = {}
local I, G = P.I, L.G
local X = M.LIST[I].x
W.I = I
W.PER = 4                                   -- hits on the core each time it is open
W.late = 0.0
local NEED = 100                            -- how cracked it has to be
local ANGRY = 16                            -- what it stands on the seams before it strikes
local EVERY = 6.0                           -- seconds in the air between two blows
local AGAIN = 16.0                          -- till a charge is laid anew

local MEN = { blu = "Un blu", rosso = "Un rosso", basoalth = "Basoalth" } :: { [string]: string }
core.register_mob("soglia:blu", core.register_model("soglia:soldier_blue", "soldier_blue.gltf"), 1000, 3.6, "worker", 0, 1.6, 1, "", 1, 0, true, 0, false, "soglia:never")
core.register_mob("soglia:rosso", core.register_model("soglia:soldier_red", "soldier_red.gltf"), 1000, 3.6, "worker", 0, 1.6, 1, "", 1, 0, true, 0, false, "soglia:never")
core.register_mob("soglia:zombie", core.register_model("soglia:zombie", "zombie.gltf"), 24, 3.0, "worker", 0, 1.6, 1, "", 1, 0, true, 0, false, "soglia:never")
core.register_item("soglia:fucile", 1)
core.register_model("soglia:fucile_held", "rifle_held.gltf")
for _, n in { "tank_hull", "tank_turret", "tank_gun", "heli", "mg", "mg_tripod", "shell", "basoalth_giant", "jeep_wreck", "tank_wreck", "monte" } do core.register_model("soglia:" .. n, n .. ".gltf") end

type Battle = {
    there: (i: number) -> { number }, tells: (i: number, text: string) -> (), sound: (i: number, name: string) -> (),
    hurts: (p: number, n: number) -> (), bares: (i: number) -> (), points: (i: number) -> number, count: () -> number, open: (i: number) -> boolean,
    core: (i: number, n: number) -> (), holds: (i: number, secs: number) -> (), waits: (i: number, secs: number) -> (), alone: (i: number, secs: number) -> (),
}
type Fist = { x: number, z: number, at: number, up: number, landed: boolean, solid: boolean, held: boolean }
type Man = { id: number, who: string, cool: number }
type Dead = { id: number, t: number, hits: number, x: number, y: number, z: number, swings: boolean }
local B: Battle
local T = 0.0
local phase = ""                            -- "", "lotta", "aperto", "fine"
local cracks, anger, empty, was = 0.0, 0.0, 0.0, 1
local fist: Fist? = nil
local next_fist, next_dead = 0.0, 0.0
local cells: { { number } } = {}
local charges = { 0.0, 0.0, 0.0 }           -- when each is there (again)
local loaded, fires = 0, 0.0
local carries: { [number]: boolean } = {}
local men: { Man } = {}
local legion: { Dead } = {}
local said: { { t: number, who: string, text: string } } = {}
local spoken = 0.0
local after: { { t: number, run: () -> () } } = {}
-- The truce. k: the place being marked, 4 once all are; full: how well; at: since when all are, or the last was; since: when it opened.
local truce = { k = 1, full = 0.0, at = 0.0, since = 0.0, told = 0.0, blows = 0 }
local prize = false                         -- the act after this one is half done

function W.mine(id: number): boolean
    local kind = core.mob_kind(id)
    return kind == "soglia:blu" or kind == "soglia:rosso" or kind == "soglia:zombie"
end
local function round(): number return math.clamp(B.points(I) // W.PER + 1, 1, 3) end
function W.need(): number return NEED end
function W.cracked(): number return cracks end
local function sends()
    for _, p in B.there(I) do
        core.net.send(p, string.format("valle\t%s\t%d\t%.1f\t%.1f\t%.1f\t%d\t%d", phase, round(), charges[1], charges[2], charges[3], loaded, if carries[p] then 1 else 0))
    end
end
local function goes(to: string)
    phase = to
    sends()
end
local function says(wait: number, who: string, text: string)
    spoken = math.max(T, spoken) + wait
    table.insert(said, { t = spoken, who = MEN[who], text = text })
    spoken += 2.8
end
local function hush() said, spoken = {}, 0 end
local function later(secs: number, run: () -> ()) table.insert(after, { t = T + secs, run = run }) end
local function sound(name: string, x: number, y: number, z: number) core.play_sound("soglia:" .. name, X + x, G + y, z) end

-- ------------------------------------------------ the fist
local function soft()
    for _, c in cells do core.set_block(c[1], c[2], c[3], 0) end
    cells = {}
end
local function lifts()
    soft()
    if fist then
        fist = nil
        B.tells(I, `valle_su\t{T}`)
    end
    next_fist, anger = T + EVERY, 0
end
local function falls_on(p: number)
    if fist or phase ~= "lotta" then return end
    local x, _, z = core.player_pos(p)
    if x == nil then return end
    local dx = x - X
    local d = math.max(1, math.sqrt(dx * dx + z * z) / P.REACH)
    local held = round() == 3
    -- Clear of the way back, of the tank and of the shells.
    local fz = math.clamp(z / d, -16, 12)
    local fx = if fz > 4 then math.clamp(dx / d, -5, 7) else dx / d
    local f: Fist = { x = math.floor(fx) + 0.5, z = math.floor(fz) + 0.5, at = T + P.WARN, up = T + P.WARN + (if held then P.HELD else P.STAYS), landed = false, solid = false, held = held }
    fist, anger = f, 0
    B.tells(I, string.format("valle_pugno\t%.1f\t%.1f\t%.2f\t%.2f\t%d", X + f.x, f.z, f.at, f.up, if held then 1 else 0))
    B.sound(I, "avviso")
end
local function opens()
    if phase ~= "lotta" then return end
    cracks = NEED
    sends()
    B.bares(I)
end
local function cracked(n: number)
    if phase ~= "lotta" then return end
    cracks = math.min(NEED, cracks + n)
    if cracks >= NEED then later(0.3, opens) end
end
local function booms(x: number, y: number, z: number, size: number)
    B.tells(I, string.format("valle_botto\t%.1f\t%.1f\t%.1f\t%.1f", X + x, G + y, z, size))
    sound("boom", x, y, z)
end
local function lands(f: Fist)
    f.landed = true
    B.sound(I, "botto")
    sound("giant_step", f.x, 2, f.z)
    for _, p in B.there(I) do
        local x, y, z = core.player_pos(p)
        if x == nil or y > G + 8 then continue end
        local dx, dz = x - X - f.x, z - f.z
        if math.abs(dx) > P.WIDE + 1.4 or dz < P.DEEP - 1.4 or dz > P.FRONT + 1.4 then continue end
        local d = math.max(0.5, math.sqrt(dx * dx + dz * dz))
        -- Out from under it, whichever side is nearest.
        core.player_place(p, X + f.x + (if dx >= 0 then 1 else -1) * (P.WIDE + 1.6), G + 1.1, math.clamp(z, -20, 20))
        core.player_launch(p, dx / d * 8, 6, dz / d * 8, 0.9)
        B.hurts(p, 7)
    end
    for k = #legion, 1, -1 do
        local s = legion[k]
        if math.abs(s.x - X - f.x) < 6 and math.abs(s.z - f.z) < 7 then core.mob_hurt(s.id, 99, X + f.x, f.z) end
    end
    if round() == 1 then
        for k, c in P.CHARGES do
            if T > charges[k] and (c[1] - f.x) ^ 2 + (c[2] - f.z) ^ 2 < P.NEAR * P.NEAR then
                charges[k] = T + AGAIN
                later(0.35, function()
                    booms(c[1], 2, c[2], 9)
                    hush()
                    says(0, if math.random() < 0.5 then "blu" else "rosso", if cracks < 50 then "In pieno! Ancora una e si apre!" else "Si spacca! Si spacca!")
                    cracked(50)
                    sends()
                end)
                break
            end
        end
    elseif round() == 2 then fires = T + 0.7
    else
        B.sound(I, "giant_roar")
        hush()
        says(0.2, "basoalth", if math.random() < 0.5 then "ADESSO. LA TENGO." else "NON LO FACCIO PER VOI. COLPITE.")
    end
end
local function solid(f: Fist)
    f.solid = true
    local skin = { pelle = core.node_id("soglia:pelle"), pelle_b = core.node_id("soglia:pelle_b"), vena = core.node_id("soglia:vena") } :: { [string]: number }
    local fx, fz = math.floor(X + f.x), math.floor(f.z)
    P.fist(function(x, h, z, name)
        local bx, by, bz = fx + x, G + h, fz + z
        if core.get_block(bx, by, bz) ~= 0 then return end
        core.set_block(bx, by, bz, skin[name])
        table.insert(cells, { bx, by, bz })
    end)
end
-- A blow that got there: what it met, and whether it was given by hand.
function W.struck(x: number, y: number, z: number, near: boolean): boolean
    local f = fist
    if f == nil or not f.solid or phase ~= "lotta" then return false end
    local dx, dz = x - X - f.x, z - f.z
    if math.abs(dx) > P.WIDE + 0.8 or dz < P.DEEP - 0.8 or dz > P.FRONT + 0.8 or y > G + 6.4 then return false end
    if round() == 3 then
        -- Only the crack: from on top of it.
        if y < G + 5.6 or math.abs(dx) > 1.9 or math.abs(dz) > 2.6 then return true end
        cracked(if near then 12.5 else 6)
    else cracked(if near then 4 else 1.2) end
    B.tells(I, string.format("valle_scheggia\t%.1f\t%.1f\t%.1f", x, y, z))
    return true
end
function W.armed(p: number): boolean
    local x, y, z = core.player_pos(p)
    return x ~= nil and (x - X - P.GUN[1]) ^ 2 + (z - P.GUN[2] - 1) ^ 2 < 3.4 and y < G + 3
end
function W.cracks(n: number)
    if phase ~= "lotta" or fist then return end
    anger += n
    if anger < ANGRY then return end
    local list = B.there(I)
    if #list > 0 then falls_on(list[math.random(#list)]) end
end

-- ------------------------------------------------ how it goes
local function clears()
    for _, m in men do core.mob_remove(m.id) end
    for _, s in legion do core.mob_remove(s.id) end
    men, legion, after, carries = {}, {}, {}, {}
    soft()
    fist = nil
    hush()
end
local function comes(): boolean
    for _, m in P.MEN do
        local id = core.spawn_mob("soglia:" .. m[3], X + m[1], G + 1.05, m[2])
        if id == 0 then
            clears()
            return false
        end
        core.mob_undying(id, true)
        core.mob_act(id, "", "soglia:fucile")
        table.insert(men, { id = id, who = m[3], cool = T + math.random() * 2 })
    end
    return true
end
local function begins(first: boolean)
    cracks, anger, loaded, fires, carries, charges = 0, 0, 0, 0, {}, { 0, 0, 0 }
    next_fist = T + 5
    W.late = 0
    local ahead = prize and round() > 1
    prize = false
    if ahead and round() == 2 then loaded = 1 elseif ahead then cracks = 50 end
    goes("lotta")
    if not first then return end
    local r = round()
    if r == 1 then
        says(0.5, "blu", "Quella mano ci schiaccia! Abbiamo messo tre cariche: fatela picchiare lì sopra!")
        says(0, "rosso", "State sulla carica e spostatevi all'ultimo. All'ultimo, non dopo.")
    elseif r == 2 then
        next_fist = T + 9
        says(0.4, "rosso", "Cariche finite. E il carro dei blu è senza colpi.")
        says(0, "blu", "I colpi li hanno i rossi. Qualcuno ce li porti!")
        says(0, "rosso", "Prendeteli. Eravamo la stessa guarnigione, una volta.")
        if ahead then says(0, "blu", "Uno lo hanno già caricato loro. Tornando.") end
    else
        says(0.4, "blu", "Si muove qualcosa, là dentro. È grosso.")
        says(0, "basoalth", "QUESTA MANO MI HA INGHIOTTITO. ADESSO LA TENGO IO.")
        says(0, "rosso", if ahead then "La montagna l'ha già crepata a metà. Finiamola." else "Basoalth! Sparate... no, fermi. Sta con noi?")
    end
end
function W.opened()
    if fist then lifts() end
    goes("aperto")
    hush()
    says(0.4, if math.random() < 0.5 then "rosso" else "blu", "È aperta! Fuoco, tutti insieme!")
    says(0, "blu", "Fateci vedere dove: tenete lo sguardo sul segno!")
    truce = { k = 1, full = 0, at = T + 1.5, since = T, told = 0, blows = 0 }
end
function W.hidden()
    local r = round()
    if r == was then says(0, "blu", "Si è richiusa! Da capo!") end
    begins(r ~= was)
    was = r
end
function W.closed()
    if fist then lifts() end
    goes("fine")
    after = {}
    hush()
    carries = {}
    for _, s in legion do core.mob_hurt(s.id, 99, s.x, s.z) end
    local long = if truce.k == 4 then 2.6 else 0
    says(1.0 + long, "basoalth", "ERA MIA. LA SCHEGGIA, E LA FINE.")
    prize = false
    later(4.6 + long, clears)
end
function W.resets()
    if B == nil then return end
    clears()
    phase, was, empty = "", 1, 0
    prize, truce.k, truce.at, W.late = false, 1, 0, 0
end
function W.lure(): (number?, number?) return nil, nil end
function W.caught() end
-- Its other blow: splinters of itself, that stay to be thrown back.
function W.blow(list: { number }, hard: number, mark: (kind: string, delay: number, x: number, z: number, r: number, hurt: number, high: number) -> ())
    for _, p in list do
        local x, _, z = core.player_pos(p)
        if x == nil then continue end
        for n = 0, 1 + hard // 2 do
            local a = math.random() * 2 * math.pi
            mark("scheggia", 1.5 + n * 0.4, x + math.cos(a) * n * 6, z + math.sin(a) * n * 6, 3, 4, 0)
        end
    end
end
-- The legion can be shot as well.
function W.along(x: number, y: number, z: number, dx: number, dy: number, dz: number, far: number): (number?, number)
    local best, at = nil, far
    for _, s in legion do
        local d = (s.x - x) * dx + (s.y + 1.1 - y) * dy + (s.z - z) * dz
        if d > 0 and d < at and (x + dx * d - s.x) ^ 2 + (z + dz * d - s.z) ^ 2 < 0.4 and math.abs(y + dy * d - s.y - 1.1) < 1.1 then best, at = s.id, d end
    end
    return best, at
end

local function marches(list: { number }, dt: number)
    if phase == "lotta" and T > next_dead and #legion < math.min(8, 2 + round() + #list) then
        next_dead = T + 2.6
        local a = (math.random() - 0.5) * 2.4
        local x, z = math.sin(a) * 23, -math.cos(a) * 23
        if core.get_block(math.floor(X + x), G, math.floor(z)) ~= 0 and core.get_block(math.floor(X + x), G + 1, math.floor(z)) == 0 then
            local id = core.spawn_mob("soglia:zombie", X + x, G + 1.05, z)
            if id > 0 then
                table.insert(legion, { id = id, t = 0, hits = 0, x = X + x, y = G + 1, z = z, swings = false })
                B.tells(I, string.format("labo_varco\t%.1f\t%.1f\t%.1f", X + x, G + 1.6, z))
            end
        end
    end
    for k = #legion, 1, -1 do
        local s = legion[k]
        local x, y, z = core.mob_pos(s.id)
        if x == nil or y < G - 4 then
            if x then core.mob_remove(s.id) end
            table.remove(legion, k)
            sound("zombie_death", s.x - X, 1, s.z)
            continue
        end
        s.x, s.y, s.z = x, y, z
        s.t -= dt
        if s.t > 0 then continue end
        -- The nearest of the players, or a soldier if he is nearer still.
        local tx, ty, tz, best, who = 0.0, 0.0, 0.0, 1e9, 0
        for _, p in list do
            local px, py, pz = core.player_pos(p)
            if px and (px - x) ^ 2 + (pz - z) ^ 2 < best then tx, ty, tz, best, who = px, py, pz, (px - x) ^ 2 + (pz - z) ^ 2, p end
        end
        if s.swings then
            s.swings, s.t = false, 0.9
            core.mob_act(s.id, "")
            if who > 0 and best < 5 and math.abs(ty - y) < 1.8 then B.hurts(who, 2) end
            continue
        end
        for _, m in men do
            local mx, my, mz = core.mob_pos(m.id)
            if mx and (mx - x) ^ 2 + (mz - z) ^ 2 < best * 0.5 then tx, ty, tz, best, who = mx, my, mz, (mx - x) ^ 2 + (mz - z) ^ 2, 0 end
        end
        if best < 3.2 then
            s.swings, s.t = true, 0.45
            core.mob_face(s.id, tx, tz)
            core.mob_act(s.id, "throw")
        else
            s.t = 0.5
            core.mob_goto(s.id, math.floor(tx), math.floor(y + 0.1), math.floor(tz))
        end
    end
end
-- The men behind the bags: at the nearest of the legion, or at the hand.
local function shoots()
    for _, m in men do
        if T < m.cool then continue end
        local x, y, z = core.mob_pos(m.id)
        if x == nil then continue end
        local prey, best = nil :: Dead?, 26 * 26
        for _, s in legion do
            local d = (s.x - x) ^ 2 + (s.z - z) ^ 2
            if d < best then prey, best = s, d end
        end
        local tx, ty, tz = X + (math.random() - 0.5) * 16, G + 18 + math.random() * 10, -36
        local f = fist
        if prey then tx, ty, tz = prey.x, prey.y + 1.2, prey.z
        elseif f and f.landed then tx, ty, tz = X + f.x, G + 3, f.z
        elseif phase == "aperto" then
            -- At the same thing, all of them.
            local a, b, c = P.mark(if truce.k == 4 then 1 else truce.k, T)
            tx, ty, tz = X + (if truce.k == 4 then 0.5 else a) + math.random() * 2 - 1, G + (if truce.k == 4 then 17 else b) + math.random() * 2 - 1, c
        end
        m.cool = T + (if prey then 1.1 else 0.7) + math.random() * 0.8
        core.mob_face(m.id, tx, tz)
        core.mob_act(m.id, "fire", "soglia:fucile")
        core.play_sound("soglia:rifle", x, y + 1.3, z)
        B.tells(I, string.format("valle_sparo\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f", x, y + 1.35, z, tx, ty, tz))
        if prey then core.mob_hurt(prey.id, 5, x, z) end
    end
end
-- ------------------------------------------------ the truce
local function salvo(k: number)
    local mx, my, mz = P.mark(k, T + P.HITS)
    B.tells(I, string.format("valle_salva\t%d\t%.2f\t%.1f\t%.1f\t%.1f", k, T, X + mx, G + my, mz))
    later(P.SALVO, function()
        if k == 1 then sound("cannone", P.TANK[1], 2, P.TANK[2]) else for n = 0, 3 do later(n * 0.12, function() sound("lancio", P.DUMP[1], 2, P.DUMP[2]) end) end end
    end)
    later(P.HITS, function()
        if phase ~= "aperto" then return end
        booms(mx, my, mz, 11)
        B.core(I, 1)
    end)
end
local function truces()
    truce.k, truce.at, truce.blows = 4, T, 0
    B.holds(I, P.BLOWS[2] + 6)
    B.waits(I, P.BLOWS[2] + 8)
    B.alone(I, P.BLOWS[2] + 4)
    W.late = 5.5
    B.tells(I, string.format("valle_tregua\t%.2f", T))
    hush()
    says(0.1, "blu", "Tregua?")
    spoken = T + 1.5
    says(0, "rosso", "Tregua. Tutti su!")
    later(0.4, function() B.sound(I, "giant_roar") end)
    later(P.CLIP + 1.4, function() sound("boom", -22, -4, -26) end)
    spoken = math.max(spoken, T + P.BOARD - 0.4)
    says(0, "basoalth", "ERA LA MIA MONTAGNA. RENDETELA UTILE.")
    later(P.THROWS - 0.1, function() B.sound(I, "giant_roar") end)
end
local function marks(list: { number }, dt: number)
    if phase ~= "aperto" then return end
    if truce.k == 4 then
        while truce.blows < 2 and T >= truce.at + P.BLOWS[truce.blows + 1] do
            truce.blows += 1
            local left = W.PER - B.points(I) % W.PER
            -- All but one with the rock, and that one with what is in it.
            B.sound(I, "botto")
            sound("cannonata", 0, 16, -40)
            if truce.blows == 1 then prize = true end
            local n = if truce.blows == 1 then left - 1 else 1
            if n > 0 then B.core(I, n) end
            if phase ~= "aperto" then break end
        end
        return
    end
    if T < truce.at then return end
    if T - truce.since < 30 then B.holds(I, 3) end
    local x, y, z = P.mark(truce.k, T)
    local on = false
    for _, p in list do
        local px, py, pz = core.player_pos(p)
        local lx, ly, lz = core.player_look(p)
        if px == nil or lx == nil then continue end
        local dx, dy, dz = X + x - px, G + y - py - 1.6, z - pz
        local far = math.sqrt(dx * dx + dy * dy + dz * dz)
        local along = (dx * lx + dy * ly + dz * lz) / far
        if along > 0.9 and far * math.sqrt(math.max(0, 1 - along * along)) < P.AIM and core.raycast(px, py + 1.6, pz, lx, ly, lz, 24) == nil then on = true end
    end
    truce.full = math.clamp(truce.full + (if on then dt / P.LOCKS else -dt * 0.35), 0, 1)
    if truce.full >= 1 then
        local k = truce.k
        truce.full, truce.k = 0, k + 1
        B.sound(I, "avviso")
        hush()
        if k == 3 then
            truces()
            return
        end
        says(0, if k == 1 then "blu" else "rosso", if k == 1 then "Segnato! Carro, fuoco!" else "Sul segno dei blu: fuoco! Mai detto prima.")
        salvo(k)
        truce.at = T + 1.0
    end
    truce.told -= dt
    if truce.told <= 0 then
        truce.told = 0.1
        B.tells(I, string.format("valle_segno\t%d\t%.2f\t%d", truce.k, truce.full, if on then 1 else 0))
    end
end
-- Nobody else's shots get through the men on their way.
function W.reaches(_x: number, _y: number, _z: number): boolean return truce.k < 4 end

local function shells(list: { number })
    if round() ~= 2 then return end
    for _, p in list do
        local x, y, z = core.player_pos(p)
        if x == nil or y > G + 3 then continue end
        if not carries[p] then
            if loaded < 2 and (x - X - P.DUMP[1]) ^ 2 + (z - P.DUMP[2]) ^ 2 < 5 then
                carries[p] = true
                sound("buy", P.DUMP[1], 1, P.DUMP[2])
                sends()
            end
        elseif (x - X - P.TANK[1]) ^ 2 + (z - P.TANK[2]) ^ 2 < 20 then
            carries[p] = nil :: any
            loaded = math.min(2, loaded + 1)
            sound("leva", P.TANK[1], 1, P.TANK[2])
            hush()
            says(0, if loaded == 1 then "blu" else "rosso", if loaded == 1 then "Colpo in canna! Adesso fatela picchiare." else "I nostri colpi nel loro carro. Non l'avrei mai detto.")
            sends()
        end
    end
    local f = fist
    if f and f.landed and loaded > 0 and fires > 0 and T > fires then
        loaded -= 1
        fires = T + 1.5
        B.tells(I, string.format("valle_carro\t%.1f\t%.1f\t%.1f", X + f.x, G + 3.5, f.z))
        sound("cannone", P.TANK[1], 2, P.TANK[2])
        later(0.25, function()
            booms(f.x, 3.5, f.z, 8)
            cracked(50)
        end)
        sends()
    end
end

local sweep = 0.0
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
    local s = said[1]
    if s and T >= s.t then
        table.remove(said, 1)
        if s.who == "Basoalth" then B.sound(I, "giant_roar") end
        B.tells(I, `dice\t{s.who}: «{s.text}»`)
    end
    if phase == "fine" then return end
    if #list == 0 or not B.open(I) then
        empty += dt
        if empty > 5 and phase ~= "" then
            clears()
            phase = ""
        end
        return
    end
    empty = 0
    if #men == 0 or core.mob_pos(men[1].id) == nil then
        clears()
        if not comes() then return end
        was = round()
        if phase ~= "aperto" then begins(true) end
    end
    local f = fist
    if f then
        if not f.landed and T >= f.at then lands(f)
        elseif f.landed and not f.solid and T >= f.at + 0.15 then solid(f)
        elseif T >= f.up then lifts() end
    elseif phase == "lotta" and T > next_fist then falls_on(list[math.random(#list)]) end
    marches(list, dt)
    shoots()
    if phase == "lotta" then shells(list) end
    marks(list, dt)
    sweep -= dt
    if sweep > 0 then return end
    sweep = 0.5
    sends()
end
return W
