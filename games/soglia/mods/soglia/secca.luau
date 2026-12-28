--!strict
-- The Secca's battle, on the server (secca_pianta.luau: where things are;
-- secca_schermo.luau: the ship under a player's hands, and what is seen). It is
-- fought from the Morsalto, mended and bettered, with Vela at the bow. The first
-- aboard has the wheel; everybody aboard has the guns and the harpoon. Three
-- times the core is bared, each its own way, and it is shot with a broadside:
--
--   1  broadsides: four towers of wrecks round the enemy come down like axes on
--      the ship; while one is down it is worth twice to hit it;
--   2  they are too thick for the guns: the harpoon in two of them, both ropes
--      tight, and all sail, till they fall on each other;
--   3  the fingers are shut round the core, with one gap that goes round: Vela's
--      scream holds it still, the lighthouse shows it, and the bow goes through it.
--
-- Who is aboard is kept in the quay's hold; the ship is told by whoever steers.
local L = require("./layout")
local M = require("./mondi")
local P = require("./secca_pianta")
local Y = require("./patto")
local W = {}
local I, G = P.I, L.G
local X = M.LIST[I].x
W.I = I
W.PER = 4                                   -- hits on the core each time it is open: two broadsides
W.title = "torri"
W.busy = true
W.still = true                              -- no echo: there is nowhere to walk
W.longer = 6                                -- the core stays bare more, for a ship to come round
W.spares = { cimitero = true, laboratorio = true } :: { [string]: boolean }   -- what means nothing to a ship
local NEED = 100
-- How good that part of her is, 1 to 3 (mods/shipyard).
local PARTS = { "scafo", "cabina", "prua", "cannoni", "motori", "vele" }
local function part(name: string): number
    return tonumber(string.split(Y.ship, " ")[table.find(PARTS, name) or 1]) or 1
end

for _, name in { "scafo", "cabina", "prua", "cannoni", "motori", "vele" } do for n = 1, 3 do core.register_model(`soglia:morsalto_{name}_{n}`, `morsalto_{name}_{n}.gltf`) end end
for _, name in { "relitto", "relitto_vele", "vela", "vela_eyes_angry", "vela_eyes_shut", "vela_eyes_happy", "vela_mouth_angry", "vela_mouth_open", "vela_mouth_happy", "cannoniere" } do core.register_model("soglia:" .. name, name .. ".gltf") end
for _, name in { "faro", "lume" } do core.register_model("soglia:" .. name, `lanterna_{name}.gltf`) end

type Battle = {
    there: (i: number) -> { number }, tells: (i: number, text: string) -> (), hurts: (p: number, n: number) -> (), bares: (i: number) -> (), bare: (i: number) -> boolean,
    core: (i: number, n: number) -> (), waits: (i: number, secs: number) -> (), points: (i: number) -> number, count: () -> number, open: (i: number) -> boolean,
}
-- fall: a blow of its: when it lands, when it is up again, and which way (as a yaw).
type Tower = { life: number, at: number, up: number, yaw: number, struck: boolean, gone: number, hook: number }
type Shot = { t: number, tower: number }
local B: Battle
local T = 0.0
local phase = ""                            -- "", "lotta", "aperto", "fine"
local cracks, was, empty = 0.0, 1, 0.0
local crew: { number } = {}                 -- the first steers
local again: { [number]: number } = {}      -- when one may board, after coming off
local ship = { x = 0.0, z = 0.0, yaw = 0.0, v = 0.0, vx = 0.0, vz = 0.0 }
local towers: { Tower } = {}
local ready = { 0.0, 0.0 }                  -- the guns to port, to starboard
local breath, throw = 0.0, 0.0
local shots: { Shot } = {}
local strain = 0.0
local gap = { a = 0.0, t = 0.0, rate = 0.0, still = 0.0 }
local waves: { { t: number, hit: boolean } } = {}
local whirls: { { x: number, z: number, t: number, over: number } } = {}
local rammed = 0.0
local turn = 0
local said: { { t: number, who: string, text: string } } = {}
local spoken = 0.0
local loops = { sea = 0, drums = 0 }

function W.mine(_: number): boolean return false end
local function round(): number return math.clamp(B.points(I) // W.PER + 1, 1, 3) end
function W.need(): number return NEED end
function W.cracked(): number return cracks end
function W.cracks(_: number) end
local function aboard(p: number): boolean return table.find(crew, p) ~= nil end
-- Where the enemy's blows look for whoever is aboard, and where what throws them goes.
function W.at(p: number): (number?, number?, number?)
    if aboard(p) then return X + ship.x, G + 1, ship.z end
    return nil, nil, nil
end
function W.pushed(p: number, dx: number, _: number, dz: number): boolean
    if not aboard(p) then return false end
    if p == crew[1] then core.net.send(p, string.format("secca_spinta\t%.1f\t%.1f", dx, dz)) end
    return true
end
local function sound(name: string, x: number, y: number, z: number) core.play_sound("soglia:" .. name, X + x, G + y, z) end
local function says(wait: number, text: string)
    spoken = math.max(T, spoken) + wait
    table.insert(said, { t = spoken, who = "Vela", text = text })
    spoken += 3.2
end
local function hush() said, spoken = {}, 0 end
local function hurts(n: number)
    -- The hull takes its share of every blow: never all of it.
    for _, p in table.clone(crew) do B.hurts(p, math.max(1, n + 1 - part("scafo"))) end
end

-- ------------------------------------------------ what the players' machines are told
local function sends()
    local text = string.format("secca\t%s\t%d\t%.2f\t%.3f\t%.2f\t%.3f\t%.2f\t%.2f", phase, round(), strain, gap.a, gap.t, gap.rate, gap.still, breath)
    local list = "secca_torri"
    for _, o in towers do list ..= string.format("\t%d\t%.1f\t%.1f\t%.2f\t%.1f\t%.1f", o.life, o.at, o.up, o.yaw, o.gone, o.hook) end
    for _, p in B.there(I) do
        core.net.send(p, text)
        core.net.send(p, list)
        core.net.send(p, string.format("secca_bordo\t%d\t%d\t%.2f\t%.2f", if not aboard(p) then 0 elseif p == crew[1] then 1 else 2, #crew, ready[1], ready[2]))
    end
end
local function moors()
    ship = { x = P.MOOR[1], z = P.MOOR[2], yaw = P.MOOR[3], v = 0, vx = 0, vz = 0 }
end
local function tells_ship()
    local text = string.format("secca_nave\t%.2f\t%.2f\t%.3f\t%.2f", ship.x, ship.z, ship.yaw, ship.v)
    for _, p in B.there(I) do if p ~= crew[1] then core.net.send(p, text) end end
end
local function wheel()
    local p = crew[1]
    if p then core.net.send(p, string.format("secca_timone\t%.2f\t%.2f\t%.3f\t%.2f", ship.x, ship.z, ship.yaw, ship.v)) end
end
local function boards(p: number)
    table.insert(crew, p)
    core.player_place(p, X + P.HOLD[1], G + P.HOLD[2], P.HOLD[3], 0, 0, -1)
    if #crew == 1 then wheel() end
    sound("scafo", ship.x, 2, ship.z)
    sends()
end
local function leaves(p: number, lands: boolean)
    local k = table.find(crew, p)
    if k == nil then return end
    table.remove(crew, k)
    again[p] = T + 2.5
    if lands then core.player_place(p, X + 0.5, G + 1.1, 16.5, 0, 0, -1) end
    if #crew == 0 then moors() elseif k == 1 then wheel() end
    sends()
end
local function clears(lands: boolean)
    for _, p in table.clone(crew) do leaves(p, lands) end
    crew, shots, waves, whirls = {}, {}, {}, {}
    if loops.sea ~= 0 then core.sound_loop_stop(loops.sea) end
    if loops.drums ~= 0 then core.sound_loop_stop(loops.drums) end
    loops = { sea = 0, drums = 0 }
    moors()
    hush()
end

-- ------------------------------------------------ what cracks it
local function cracked(n: number)
    if phase ~= "lotta" then return end
    cracks = math.min(NEED, cracks + n)
    sends()
    if cracks >= NEED then B.bares(I) end
end
local function falls(k: number)
    local o = towers[k]
    o.gone, o.hook, o.life = T, 0, 0
    B.tells(I, string.format("secca_rotta\t%d", k))
    sound("boom", P.TOWERS[k][1], 4, P.TOWERS[k][2])
    sound("crollo", ship.x, 4, ship.z)
    -- Good timber: the hull is patched with it.
    for _, p in crew do core.heal(p, 6) end
end
local function near_tower(ax: number, az: number, reach: number, arc: number): number
    -- The nearest standing one that way: ax, az is where the look goes, level.
    local best, at = 0, reach
    for k, q in P.TOWERS do
        local o = towers[k]
        if o == nil or o.gone > 0 then continue end
        local dx, dz = q[1] - ship.x, q[2] - ship.z
        local d = math.sqrt(dx * dx + dz * dz)
        if d < at and (dx * ax + dz * az) / math.max(d, 0.1) > math.cos(arc) then best, at = k, d end
    end
    return best
end
-- The guns are at her sides: which side fires is where one looks.
local function fires(look: number)
    if phase == "" or phase == "fine" then return end
    local side = if P.off(ship.yaw, look) > 0 then 1 else 2
    if T < ready[side] then return end
    ready[side] = T + P.load(part("cannoni")) / (1 + 0.3 * (#crew - 1))
    local yaw = ship.yaw + (if side == 1 then math.pi / 2 else -math.pi / 2)
    local ax, az = -math.sin(yaw), -math.cos(yaw)
    local tx, ty, tz, what = ship.x + ax * 70, P.SEA + 1, ship.z + az * 70, 0
    if phase == "aperto" then
        local dx, dz = -ship.x, P.Z - ship.z
        local d = math.sqrt(dx * dx + dz * dz)
        if d < P.RANGE + 12 and (dx * ax + dz * az) / math.max(d, 0.1) > math.cos(P.ARC + 0.1) then
            local bx, by, bz, s = M.body(I, { from = 1, form = 4, at = 0, core = 0 }, T)
            tx, ty, tz, what = bx - X, by - G + 13 * s, bz + 6, 2
            table.insert(shots, { t = T + 0.75, tower = 0 })
        end
    else
        local k = near_tower(ax, az, P.RANGE, P.ARC)
        if k > 0 then
            local o, q = towers[k], P.TOWERS[k]
            local down = T > o.at and T < o.up
            tx, ty, tz, what = q[1], P.SEA + 13, q[2], 1
            if down then tx, ty, tz = tx - math.sin(o.yaw) * 14, P.SEA + 3, tz - math.cos(o.yaw) * 14 end
            if round() == 1 then table.insert(shots, { t = T + 0.7, tower = k }) else what = 3 end
        end
    end
    sound("cannonata", ship.x, 6, ship.z)
    B.tells(I, string.format("secca_sparo\t%.1f\t%.1f\t%.2f\t%d\t%.1f\t%.1f\t%.1f\t%d", ship.x, ship.z, ship.yaw, side, tx, ty, tz, what))
    if what == 3 and #said == 0 then says(0, "Rimbalzano! Ci vuole l'arpione!") end
    sends()
end
local function lands(o: Shot)
    if o.tower == 0 then
        if phase == "aperto" then
            B.tells(I, "secca_nocciolo")
            B.core(I, 2)
        end
        return
    end
    local k = o.tower
    local w = towers[k]
    if w == nil or w.gone > 0 or phase ~= "lotta" then return end
    local down = T > w.at and T < w.up + 0.4
    w.life -= if down then 4 else 2
    sound("botto", P.TOWERS[k][1], 6, P.TOWERS[k][2])
    if w.life <= 0 then
        falls(k)
        local left = 0
        for _, t in towers do if t.gone == 0 then left += 1 end end
        hush()
        if left > 0 then says(0.3, if left == 3 then "Giù la prima! Col suo legno tappo la falla!" elseif left == 2 then "Due! Quando si abbattono, colpitele a terra!" else "Ne resta una!") end
        cracked(25)
    elseif down and #said == 0 then says(0, "Così! A terra fa il doppio!") end
    sends()
end
-- The harpoon: the tower one looks at, if near enough. Two at once, and never the same.
local function hooks(look: number)
    if phase ~= "lotta" or round() ~= 2 or T < throw then return end
    throw = T + 1.0
    local held = 0
    for _, o in towers do if o.hook > 0 then held += 1 end end
    local ax, az = -math.sin(look), -math.cos(look)
    local k = near_tower(ax, az, P.HOOK, math.rad(24))
    local got = k > 0 and towers[k].hook == 0 and held < 2
    local tx, tz = ship.x + ax * P.HOOK, ship.z + az * P.HOOK
    if k > 0 then tx, tz = P.TOWERS[k][1], P.TOWERS[k][2] end
    B.tells(I, string.format("secca_arpione\t%.1f\t%.1f\t%.1f\t%.1f\t%d", ship.x, ship.z, tx, tz, if got then k else 0))
    sound("scotta", ship.x, 5, ship.z)
    if got then
        towers[k].hook = T + P.HOLDS
        sound("catena_colpo", tx, 8, tz)
        hush()
        says(0.1, if held == 0 then "Presa! Adesso un'altra, prima che si sleghi!" else "Due! Tutte le vele, tirale via!")
    elseif #said == 0 then
        says(0, if held == 2 then "Ne abbiamo già due! Tira!" else "Troppo lontano. Fatti sotto.")
    end
    sends()
end
local function pulls(dt: number)
    local two, tight = {}, 0
    for k, o in towers do
        if o.hook == 0 then continue end
        if T > o.hook then
            o.hook, strain = 0, 0
            sound("catena_rompe", ship.x, 5, ship.z)
            hush()
            says(0, "La corda ha ceduto! Riagganciala!")
            sends()
            continue
        end
        table.insert(two, k)
        local dx, dz = ship.x - P.TOWERS[k][1], ship.z - P.TOWERS[k][2]
        local d = math.sqrt(dx * dx + dz * dz)
        -- Tight, and she pulls away from it.
        if d > P.ROPE - 3 and (-math.sin(ship.yaw) * dx - math.cos(ship.yaw) * dz) / math.max(d, 0.1) > 0.25 then tight += 1 end
    end
    if #two == 2 and tight == 2 then
        strain = math.min(1, strain + dt / P.PULL)
        for _, k in two do towers[k].hook = math.max(towers[k].hook, T + 4) end
    else strain = math.max(0, strain - dt * 0.25) end
    if strain >= 1 then
        strain = 0
        for _, k in two do falls(k) end
        hush()
        says(0.3, if cracks < 50 then "Una addosso all'altra! Ancora due!" else "Giù tutte! È scoperto!")
        cracked(50)
    end
end
-- Her scream: the fingers stop, and stay apart a while.
local function screams()
    if phase ~= "lotta" or round() ~= 3 or T < breath then return end
    breath = T + P.breath(part("prua"))
    gap.a = P.gap(gap, T)
    gap.t, gap.still = T, T + P.STILL
    gap.rate = -gap.rate
    sound("vela_urlo", ship.x, 8, ship.z)
    B.tells(I, string.format("secca_urlo\t%.1f\t%.1f", ship.x, ship.z))
    sends()
end
-- The bow against the enemy: told by whoever steers, judged here.
local function rams(v: number)
    if T < rammed or phase ~= "lotta" then return end
    local d = math.sqrt(ship.x ^ 2 + (ship.z - P.Z) ^ 2)
    if d > P.BODY + 12 then return end
    rammed = T + 1.5
    local a = math.atan2(ship.x, ship.z - P.Z)
    local on = round() == 3 and T < gap.still + 0.6 and math.abs(P.off(P.gap(gap, T), a)) < P.OPEN + 0.1
    local fast = v > P.RAM
    local ox, oz = math.sin(a), math.cos(a)
    local out = if on and fast then 34 else 20
    if crew[1] then core.net.send(crew[1], string.format("secca_spinta\t%.1f\t%.1f\t1", ox * out, oz * out)) end
    if on and fast then
        B.tells(I, string.format("secca_sperone\t%.1f\t%.1f", ox * (P.BODY - 6), P.Z + oz * (P.BODY - 6)))
        sound("boom", ship.x, 4, ship.z)
        sound("ruggito", ship.x, 6, ship.z)
        gap.still, gap.t, gap.a = T, T, gap.a + 1.3
        hush()
        says(0.3, if cracks < 50 then "Dentro! Gli abbiamo rotto un dito! Allarghiamoci, ancora una volta!" else "Spezzate! Il nocciolo, il nocciolo!")
        cracked(50)
        return
    end
    sound("scafo", ship.x, 3, ship.z)
    if round() == 3 then
        hurts(2)
        if #said == 0 then says(0, if on then "Troppo piano! Ci vuole la rincorsa!" else "Lì è chiuso! Cerca il varco, dove punta il faro!") end
    end
    sends()
end

-- ------------------------------------------------ its blows
local function axe(delay: number): boolean
    -- The nearest free one, on where she will be.
    local px, pz = ship.x + ship.vx * delay * 0.75, ship.z + ship.vz * delay * 0.75
    local best, at = 0, P.LONG + 16
    for k, q in P.TOWERS do
        local o = towers[k]
        if o.gone > 0 or o.hook > 0 or T < o.up + 1 then continue end
        local d = math.sqrt((px - q[1]) ^ 2 + (pz - q[2]) ^ 2)
        if d < at then best, at = k, d end
    end
    if best == 0 then return false end
    local o, q = towers[best], P.TOWERS[best]
    o.at, o.up, o.struck = T + delay, T + delay + 3.0, false
    o.yaw = math.atan2(-(px - q[1]), -(pz - q[2]))
    sends()
    return true
end
local function whirl()
    local a = math.random() * 2 * math.pi
    local x, z = ship.x + ship.vx * 1.5 + math.cos(a) * 15, ship.z + ship.vz * 1.5 + math.sin(a) * 15
    table.insert(whirls, { x = x, z = z, t = T + 1.5, over = T + 7.5 })
    B.tells(I, string.format("secca_gorgo\t%.1f\t%.1f\t%.2f\t%.2f", x, z, T + 1.5, T + 7.5))
end
local NAMES = { "torri", "gorgo", "onda" }
function W.blow(_: { number }, hard: number, _: any)
    if #crew == 0 or phase ~= "lotta" then return end
    turn += 1
    local r = round()
    if r == 3 then
        table.insert(waves, { t = T + 1.6, hit = false })
        B.tells(I, string.format("secca_onda\t%.2f", T + 1.6))
        if hard >= 3 then
            table.insert(waves, { t = T + 3.4, hit = false })
            B.tells(I, string.format("secca_onda\t%.2f", T + 3.4))
        end
    elseif r == 2 and turn % 2 == 0 then whirl()
    elseif not axe(math.max(1.5, 2.1 - 0.1 * hard)) and r == 2 then whirl() end
end
local function strikes(dt: number)
    for k, o in towers do
        if o.at == 0 or o.struck or T < o.at then continue end
        o.struck = true
        local q = P.TOWERS[k]
        local ax, az = -math.sin(o.yaw), -math.cos(o.yaw)
        sound("zanne_sotto", q[1] + ax * 20, 1, q[2] + az * 20)
        sound("botto", q[1] + ax * 20, 1, q[2] + az * 20)
        if o.gone > 0 or #crew == 0 then continue end
        if P.meets(ship.x, ship.z, ship.yaw, function(x, z)
            local dx, dz = x - q[1], z - q[2]
            local along = dx * ax + dz * az
            return along > 0 and along < P.LONG and math.abs(dx * az - dz * ax) < P.HALF + 2.5
        end) then
            local side = if (ship.x - q[1]) * az - (ship.z - q[2]) * ax > 0 then 1 else -1
            W.pushed(crew[1], az * side * 15, 0, -ax * side * 15)
            hurts(5)
        end
    end
    for k = #waves, 1, -1 do
        local o = waves[k]
        local r = P.BODY - 4 + (T - o.t) * P.WAVE
        if r > P.FAR + 14 then
            table.remove(waves, k)
            continue
        end
        if o.hit or T < o.t or #crew == 0 then continue end
        local dx, dz = ship.x, ship.z - P.Z
        local d = math.sqrt(dx * dx + dz * dz)
        if r < d - 5 then continue end
        o.hit = true
        -- Bow on, she climbs it.
        if (math.sin(ship.yaw) * dx + math.cos(ship.yaw) * dz) / math.max(d, 0.1) > 0.7 then
            B.tells(I, "secca_sale")
            continue
        end
        W.pushed(crew[1], dx / d * 16, 0, dz / d * 16)
        hurts(5)
        if #said == 0 then says(0.2, "Di prua! Le onde si prendono di prua!") end
    end
    for k = #whirls, 1, -1 do
        local o = whirls[k]
        if T > o.over then
            table.remove(whirls, k)
            if #crew > 0 and (ship.x - o.x) ^ 2 + (ship.z - o.z) ^ 2 < 100 then hurts(5) end
        end
    end
end

-- ------------------------------------------------ how it goes
local function begins(first: boolean)
    cracks, strain, shots, waves, whirls = 0, 0, {}, {}, {}
    local r = round()
    towers = {}
    for k = 1, 4 do towers[k] = { life = P.LIFE, at = 0, up = 0, yaw = 0, struck = true, gone = if r == 3 then 1 else 0, hook = 0 } end
    gap = { a = math.atan2(ship.x, ship.z - P.Z) + 0.7, t = T, rate = 0.065, still = 0 }
    W.title = NAMES[r]
    phase = "lotta"
    sends()
    if not first then return end
    hush()
    if r == 1 then
        says(0.6, "Quella mano ha tirato su i relitti. Quattro torri, tutte per noi.")
        says(0, "I cannoni sono sui fianchi: mettigli il fianco e spara!")
    elseif r == 2 then
        says(0.4, "Le ha rifatte più grosse. Le palle ci rimbalzano sopra.")
        says(0, "Un arpione in una, un arpione nell'altra. Poi tutte le vele.")
    else
        says(0.4, "Ha chiuso le dita. Allora si passa in mezzo.")
        says(0, "Io urlo e le fermo. Il faro ti fa vedere il varco. Tu tienila dritta.")
        says(0, "L'altra volta la rotta l'ho detta io. Questa è tua.")
    end
end
function W.opened()
    phase, strain = "aperto", 0
    B.waits(I, 16)                          -- nothing in the way of the broadside
    waves, whirls = {}, {}
    hush()
    says(0.4, "È aperto! Fianco al nocciolo, e fuoco!")
    sends()
end
function W.hidden()
    local r = round()
    if r == was then says(0, "Si è richiuso! Da capo, si vira!") end
    begins(r ~= was)
    was = r
end
function W.closed()
    phase = "fine"
    waves, whirls, shots = {}, {}, {}
    hush()
    says(1.2, "È andata giù. Stavolta nessuno è rimasto indietro.")
    sends()
end
function W.resets()
    if B == nil then return end
    clears(true)
    phase, was, empty, towers = "", 1, 0, {}
end
function W.lure(): (number?, number?) return nil, nil end
function W.caught() end
-- Off the quay, into the mist.
function W.falls(p: number): boolean
    if phase == "" or phase == "fine" then return false end
    core.player_place(p, X + 0.5, G + 1.2, 18.5, 0, 0, -1)
    B.hurts(p, 2)
    core.net.send(p, "dice\tVela: «L'uomo in mare lo ripesco io. Non prenderci gusto.»")
    return true
end

core.event.on("core:net_message", function(ev)
    local p = ev.player :: number
    local w = string.split(ev.text :: string, "\t")
    if string.sub(w[1], 1, 6) ~= "secca_" or not aboard(p) then return end
    local a, b, c, d = tonumber(w[2]), tonumber(w[3]), tonumber(w[4]), tonumber(w[5])
    if a == nil or a ~= a or math.abs(a) > 1000 then return end
    if w[1] == "secca_fuoco" then fires(a)
    elseif w[1] == "secca_destro" then
        if round() == 3 then screams() else hooks(a) end
    elseif p ~= crew[1] then return
    elseif w[1] == "secca_urto" then rams(math.clamp(a, 0, P.FAST + 1))
    elseif w[1] == "secca_qui" and b and c and d and b == b and c == c and d == d and math.abs(b) < 300 and math.abs(c) < 1000 and math.abs(a) < 200 then
        ship.x, ship.z, ship.yaw, ship.v = a, b, c, math.clamp(d, -5, P.FAST + 1)
        ship.vx, ship.vz = -math.sin(c) * ship.v, -math.cos(c) * ship.v
    end
end)

local sweep, beats = 0.0, 0
function W.tick(t: number, dt: number, battle: Battle)
    T, B = t, battle
    local list = B.there(I)
    local here: { [number]: boolean } = {}
    for _, p in list do here[p] = true end
    for _, p in table.clone(crew) do if not here[p] then leaves(p, false) end end
    local s = said[1]
    if s and T >= s.t then
        table.remove(said, 1)
        B.tells(I, `dice\t{s.who}: «{s.text}»`)
    end
    if #list == 0 or not B.open(I) then
        empty += dt
        if empty > 5 and phase ~= "" then
            clears(false)
            phase, towers = "", {}
        end
        if #list == 0 then return end
    else
        empty = 0
        if #towers == 0 then
            moors()
            was = round()
            begins(true)
        end
    end
    if B.open(I) then
        for _, p in list do
            local x, y, z = core.player_pos(p)
            if x == nil then continue end
            if aboard(p) then
                core.no_fall(p, 1)
                if (ship.x - P.MOOR[1]) ^ 2 + (ship.z - P.MOOR[2]) ^ 2 < 200 and math.abs(ship.v) < 6 and core.player_crouching(p) then leaves(p, true) end
            elseif T > (again[p] or 0) and #crew < 8 and math.abs(x - X - 0.5) < 2.5 and z < 12.6 and y > G - 1 then
                -- From the quay, if she is there; and whoever is left behind is fetched all the same.
                boards(p)
            end
        end
        for k = #shots, 1, -1 do
            local o = shots[k]
            if T >= o.t then
                table.remove(shots, k)
                lands(o)
            end
        end
        if phase == "lotta" and round() == 2 then pulls(dt) end
        strikes(dt)
    end
    sweep -= dt
    if sweep > 0 then return end
    sweep = 0.1
    if #list > 1 or #crew == 0 then tells_ship() end
    beats += 1
    if beats % 3 == 0 then sends() end
    if loops.sea == 0 then loops.sea = core.sound_loop("soglia:mare", X + ship.x, G + 3, ship.z, 90, 0.5) end
    if loops.drums == 0 then loops.drums = core.sound_loop("soglia:tamburi", X + ship.x, G + 3, ship.z, 90, 0) end
    core.sound_loop_move(loops.sea, X + ship.x, G + 3, ship.z)
    core.sound_loop_move(loops.drums, X + ship.x, G + 3, ship.z)
    core.sound_loop_gain(loops.drums, if #crew == 0 or phase == "fine" then 0 elseif phase == "aperto" then 0.6 else 0.4)
end
return W
