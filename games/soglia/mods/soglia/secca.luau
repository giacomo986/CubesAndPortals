--!strict
-- The Secca's battle, on the server (secca_pianta.luau: where things are;
-- secca_schermo.luau: the ship under a player's hands, and what is seen). It is
-- fought from the Morsalto, mended and bettered, with Vela at the bow. The first
-- aboard has the wheel; everybody aboard has the guns and the harpoon. Three
-- times the core is bared, each its own way, and it is shot with a broadside:
--
--   1  four lighthouses the enemy has lit round itself: each throws a ray that runs out over the sea along
--      a marked lane. Broadsides bring them down, and are worth twice while the ray is out; the
--      second one down, a ship of theirs comes to fight;
--   2  three ships, which circle and fire: sunk with broadsides, run through with the bow, or taken with
--      the harpoon and towed into each other, into a lighthouse, into the enemy itself;
--   3  the fingers are shut round the core, with one gap that goes round: Vela's
--      scream holds it still, our lighthouse shows it, and the bow goes through it.
--
-- And there is the long scream: with the core bare, the bow kept on it, Vela fills her lungs; and then the sea opens, and what
-- it has sunk comes up, all round it, with the crews at the guns. One broadside all together, and then the bows. A whole act.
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
W.late = 0.0
W.title = "raggio"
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
    there: (i: number) -> { number }, tells: (i: number, text: string) -> (), hurts: (p: number, n: number) -> (), bares: (i: number) -> (), bare: (i: number) -> boolean, holds: (i: number, secs: number) -> (),
    core: (i: number, n: number) -> (), waits: (i: number, secs: number) -> (), points: (i: number) -> number, count: () -> number, open: (i: number) -> boolean,
}
-- A lighthouse: when its ray starts, when the lane is out, and which way (as a yaw).
type Tower = { life: number, at: number, up: number, yaw: number, struck: boolean, gone: number }
-- One of their ships. hook: when the rope lets go; load: when it may fire; knock: when it may be struck by a hull again.
type Hull = { x: number, z: number, yaw: number, v: number, life: number, gone: number, hook: number, load: number, knock: number, spin: number }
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
local navi: { Hull } = {}
local balls: { { t: number, x: number, z: number } } = {}
local warned = 0.0                          -- when Vela says it again
local salvo, reborn = 0.0, 0.0               -- when any of them may fire; when another comes
local gap = { a = 0.0, t = 0.0, rate = 0.0, still = 0.0 }
local waves: { { t: number, hit: boolean } } = {}
local whirls: { { x: number, z: number, t: number, over: number } } = {}
local rammed = 0.0
local turn = 0
local said: { { t: number, who: string, text: string } } = {}
local spoken = 0.0
local loops = { sea = 0, drums = 0 }
-- The long scream. stage: "" | "fiato" | "flotta"; full: how much breath she has in, 0 to 1; done: what has happened of the rest.
local long = { stage = "", full = 0.0, since = 0.0, at = 0.0, done = 0, told = 0.0 }
local prize = false                         -- the next act is half done already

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
    local text = string.format("secca\t%s\t%d\t%d\t%.3f\t%.2f\t%.3f\t%.2f\t%.2f", phase, round(), cracks, gap.a, gap.t, gap.rate, gap.still, breath)
    local list = "secca_torri"
    for _, o in towers do list ..= string.format("\t%d\t%.2f\t%.2f\t%.3f\t%.1f", o.life, o.at, o.up, o.yaw, o.gone) end
    for _, p in B.there(I) do
        core.net.send(p, text)
        core.net.send(p, list)
        core.net.send(p, string.format("secca_bordo\t%d\t%d\t%.2f\t%.2f", if not aboard(p) then 0 elseif p == crew[1] then 1 else 2, #crew, ready[1], ready[2]))
    end
end
local function tells_navi()
    local text = "secca_navi"
    for _, o in navi do text ..= string.format("\t%.1f\t%.1f\t%.2f\t%d\t%.1f\t%.1f", o.x, o.z, o.yaw, o.life, o.gone, o.hook) end
    B.tells(I, text)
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
    crew, shots, waves, whirls, navi, balls = {}, {}, {}, {}, {}, {}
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
-- Whoever comes to fight: k is from which side.
local function comes(k: number)
    if #navi >= 4 then table.remove(navi, 1) end
    local a = math.atan2(ship.x, ship.z - P.Z) + (k - 2) * 1.1 + math.pi * 0.75
    local x, z = math.sin(a) * (P.FAR - 6), P.Z + math.cos(a) * (P.FAR - 6)
    if z > -12 then z = -12 end
    table.insert(navi, { x = x, z = z, yaw = math.atan2(x, z - P.Z), v = 9, life = P.SHIP, gone = 0, hook = 0, load = T + 5 + k * 1.6, knock = 0, spin = if k % 2 == 0 then 1 else -1 })
end
local function afloat(): number
    local n = 0
    for _, o in navi do if o.gone == 0 then n += 1 end end
    return n
end
local function falls(k: number)
    local o = towers[k]
    o.gone, o.life, o.struck = T, 0, true
    B.tells(I, string.format("secca_rotta\t%d", k))
    sound("boom", P.TOWERS[k][1], 4, P.TOWERS[k][2])
    sound("crollo", ship.x, 4, ship.z)
    -- Good timber: the hull is patched with it.
    for _, p in crew do core.heal(p, 6) end
    local left = 0
    for _, t in towers do if t.gone == 0 then left += 1 end end
    hush()
    if round() == 1 then
        if left == 2 then
            comes(2)
            says(0.3, "Due! Arriva una nave delle loro: affondala, non ha più nessuno a bordo!")
        else says(0.3, if left == 3 then "Spento il primo! Col suo legno tappo la falla!" else "Ne resta uno!") end
        cracked(25)
    else
        says(0.3, "Un faro in meno a guardarci!")
        cracked(16)
    end
end
local function sinks(o: Hull)
    if o.gone > 0 then return end
    o.gone, o.life, o.hook = T, 0, 0
    B.tells(I, string.format("secca_affonda\t%.1f\t%.1f", o.x, o.z))
    sound("boom", o.x, 4, o.z)
    sound("crollo", ship.x, 4, ship.z)
    for _, p in crew do core.heal(p, 6) end
    reborn = T + 14
    hush()
    local n = afloat()
    says(0.3, if round() == 3 then "Affondata! Adesso al varco, prima che ne salga un'altra!" elseif n == 0 then "Era l'ultima! Riposate, ragazzi: stavolta per davvero." elseif n == 1 then "Ne resta una!" else "Affondata! Le altre virano!")
    if round() < 3 then cracked(if round() == 1 then 25 else 34) end
    tells_navi()
end
-- What the look or the guns find that way: a lighthouse (1 to 4), one of their ships (10 and more), or nothing.
local function nearest(ax: number, az: number, reach: number, arc: number, ships: boolean): number
    local best, at = 0, reach
    local function sees(k: number, x: number, z: number)
        local dx, dz = x - ship.x, z - ship.z
        local d = math.sqrt(dx * dx + dz * dz)
        if d < at and (dx * ax + dz * az) / math.max(d, 0.1) > math.cos(arc) then best, at = k, d end
    end
    for k, q in P.TOWERS do if not ships and towers[k] and towers[k].gone == 0 then sees(k, q[1], q[2]) end end
    for k, o in navi do if o.gone == 0 then sees(10 + k, o.x, o.z) end end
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
        local k = nearest(ax, az, P.RANGE, P.ARC, false)
        if k > 10 then
            local o = navi[k - 10]
            tx, ty, tz, what = o.x - math.sin(o.yaw) * o.v * 0.7, P.SEA + 3.5, o.z - math.cos(o.yaw) * o.v * 0.7, 1
        elseif k > 0 then tx, ty, tz, what = P.TOWERS[k][1], P.SEA + 17, P.TOWERS[k][2], 1 end
        if k > 0 then table.insert(shots, { t = T + 0.7, tower = k }) end
    end
    sound("cannonata", ship.x, 6, ship.z)
    B.tells(I, string.format("secca_sparo\t%.1f\t%.1f\t%.2f\t%d\t%.1f\t%.1f\t%.1f\t%d", ship.x, ship.z, ship.yaw, side, tx, ty, tz, what))
    sends()
end
local function hits(o: Hull, n: number)
    if o.gone > 0 then return end
    o.life -= n
    sound("botto", o.x, 4, o.z)
    if o.life <= 0 then sinks(o) else tells_navi() end
end
local function lands(o: Shot)
    if o.tower == 0 then
        if phase == "aperto" then
            B.tells(I, "secca_nocciolo")
            if long.stage ~= "flotta" then B.core(I, 2) end
        end
        return
    end
    if phase ~= "lotta" then return end
    if o.tower > 10 then
        if navi[o.tower - 10] then hits(navi[o.tower - 10], 2) end
        return
    end
    local k = o.tower
    local w = towers[k]
    if w == nil or w.gone > 0 then return end
    -- Its eye is open while the ray is out.
    local bare = T > w.at - 0.3 and T < w.up + 0.4
    w.life -= if bare then 4 else 2
    sound("botto", P.TOWERS[k][1], 6, P.TOWERS[k][2])
    if w.life <= 0 then falls(k) elseif bare and #said == 0 then says(0, "Nell'occhio! Mentre spara fa il doppio!") end
    sends()
end
-- The harpoon: the ship of theirs one looks at, if near enough; one at a time.
local function hooks(look: number)
    if phase ~= "lotta" or T < throw then return end
    throw = T + 1.0
    local held: Hull? = nil
    for _, o in navi do if o.hook > 0 then held = o end end
    if held then
        -- Again, and it is let go: with the way it had.
        held.hook = 0
        tells_navi()
        return
    end
    local ax, az = -math.sin(look), -math.cos(look)
    local k = nearest(ax, az, P.HOOK, math.rad(26), true)
    local o = navi[k - 10]
    local tx, tz = ship.x + ax * P.HOOK, ship.z + az * P.HOOK
    if o then tx, tz = o.x, o.z end
    B.tells(I, string.format("secca_arpione\t%.1f\t%.1f\t%.1f\t%.1f\t%d", ship.x, ship.z, tx, tz, if o then k - 10 else 0))
    sound("scotta", ship.x, 5, ship.z)
    if o then
        o.hook = T + P.HOLDS
        sound("catena_colpo", tx, 6, tz)
        hush()
        says(0.1, "Presa! Trascinala: contro un'altra nave, un faro, o addosso a lui!")
        tells_navi()
    elseif #said == 0 then says(0, if #navi > 0 then "Troppo lontano. Fatti sotto." else "Non c'è niente da arpionare. Bordate!") end
end
-- Their ships: they go round ours at the guns' distance, and one at a time they fire where she is going.
local function sails(dt: number)
    if #crew == 0 then return end
    if round() == 3 and afloat() == 0 and T > reborn then comes(2) end
    for k, o in navi do
        if o.gone > 0 then continue end
        local rx, rz = o.x - ship.x, o.z - ship.z
        local d = math.max(1, math.sqrt(rx * rx + rz * rz))
        rx, rz = rx / d, rz / d
        local cx, cz = o.x, o.z - P.Z
        local cd = math.max(1, math.sqrt(cx * cx + cz * cz))
        if o.hook > 0 then
            if T > o.hook then
                o.hook = 0
                sound("catena_rompe", ship.x, 5, ship.z)
                hush()
                says(0, "La corda ha ceduto! Riagganciala!")
            end
            -- Astern of her, as the rope pulls it.
            local pull = math.clamp((d - P.TOW) * 2.2, 0, 24)
            o.x -= rx * pull * dt
            o.z -= rz * pull * dt
            o.yaw += P.off(o.yaw, math.atan2(rx, rz)) * math.min(1, dt * 1.8)
            o.v = pull
            local with = 0
            for j, q in navi do if j ~= k and q.gone == 0 and (q.x - o.x) ^ 2 + (q.z - o.z) ^ 2 < 14 * 14 then with = 10 + j end end
            for j, q in P.TOWERS do if towers[j].gone == 0 and (q[1] - o.x) ^ 2 + (q[2] - o.z) ^ 2 < 16 * 16 then with = j end end
            if cd < P.BODY + 5 then with = 9 end
            if with > 0 and pull > 3 then
                sinks(o)
                if with > 10 then sinks(navi[with - 10]) elseif with < 9 then falls(with) end
                hush()
                says(0.3, if with > 10 then "Una addosso all'altra! Due con una corda!" elseif with < 9 then "Dritta sul faro! Giù tutti e due!" else "Gliel'hai tirata in faccia!")
                return
            end
            continue
        end
        -- Round her, and clear of the enemy, the edge, the lighthouses, the quay and each other.
        local far = 36 + k * 5
        local wx, wz = rz * o.spin + rx * (far - d) / 14, -rx * o.spin + rz * (far - d) / 14
        if cd < P.BODY + 16 then wx, wz = wx + cx / cd * 3, wz + cz / cd * 3 end
        if cd > P.FAR - 10 then wx, wz = wx - cx / cd * 3, wz - cz / cd * 3 end
        if o.z > -14 then wz -= 3 end
        for j, q in P.TOWERS do
            if towers[j].gone > 0 then continue end
            local tx, tz = o.x - q[1], o.z - q[2]
            local td = math.max(1, math.sqrt(tx * tx + tz * tz))
            if td < 22 then wx, wz = wx + tx / td * 3, wz + tz / td * 3 end
        end
        for j, q in navi do
            if j == k or q.gone > 0 then continue end
            local tx, tz = o.x - q.x, o.z - q.z
            local td = math.max(1, math.sqrt(tx * tx + tz * tz))
            if td < 24 then wx, wz = wx + tx / td * 2.5, wz + tz / td * 2.5 end
        end
        o.yaw += math.clamp(P.off(o.yaw, math.atan2(-wx, -wz)), -0.6 * dt, 0.6 * dt)
        o.v += math.clamp((if d > 62 then 14 else 9) - o.v, -4 * dt, 4 * dt)
        o.x -= math.sin(o.yaw) * o.v * dt
        o.z -= math.cos(o.yaw) * o.v * dt
        -- Hull on hull.
        if T > o.knock and P.meets(ship.x, ship.z, ship.yaw, function(x, z) return P.meets(o.x, o.z, o.yaw, function(ox, oz) return (ox - x) ^ 2 + (oz - z) ^ 2 < 6.5 * 6.5 end) end) then
            o.knock = T + 1.6
            local on = ship.v > P.RAM - 1.5 and (-math.sin(ship.yaw) * rx - math.cos(ship.yaw) * rz) > 0.55
            if crew[1] then core.net.send(crew[1], string.format("secca_spinta\t%.1f\t%.1f\t1", -rx * 13, -rz * 13)) end
            o.x += rx * 4
            o.z += rz * 4
            if on then
                B.tells(I, string.format("secca_sperone\t%.1f\t%.1f", o.x - rx * 6, o.z - rz * 6))
                hits(o, 4)
                if o.gone == 0 and #said == 0 then says(0, "Dentro, di prua! Così si fa!") end
            else hurts(2) end
            continue
        end
        local side = math.abs(-math.sin(o.yaw) * rx - math.cos(o.yaw) * rz)
        if T > o.load and T > salvo and d < 60 and side < 0.5 and phase == "lotta" then
            o.load, salvo = T + 6.5 - 0.3 * B.count(), T + 1.9
            sound("cannonata", o.x, 5, o.z)
            for n = -1, 1 do
                local x, z = ship.x + ship.vx * 1.35 - math.sin(ship.yaw) * n * 9, ship.z + ship.vz * 1.35 - math.cos(ship.yaw) * n * 9
                table.insert(balls, { t = T + 1.8 + math.abs(n) * 0.12, x = x, z = z })
                B.tells(I, string.format("secca_palla\t%.1f\t%.1f\t%.1f\t%.1f\t%.2f", o.x, o.z, x, z, T + 1.8 + math.abs(n) * 0.12))
            end
        end
    end
    local struck = false
    for k = #balls, 1, -1 do
        local o = balls[k]
        if T < o.t then continue end
        table.remove(balls, k)
        sound("botto", o.x, 1, o.z)
        if not struck and P.meets(ship.x, ship.z, ship.yaw, function(x, z) return (x - o.x) ^ 2 + (z - o.z) ^ 2 < (P.BALL + 2) ^ 2 end) then
            struck = true
            hurts(3)
        end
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
local function ray(delay: number, not_this: number): number
    -- The nearest free one, down the lane where she will be.
    local px, pz = ship.x + ship.vx * delay * 0.75, ship.z + ship.vz * delay * 0.75
    local best, at = 0, P.LONG
    for k, q in P.TOWERS do
        local o = towers[k]
        if o.gone > 0 or k == not_this or T < o.up + 0.5 then continue end
        local d = math.sqrt((px - q[1]) ^ 2 + (pz - q[2]) ^ 2)
        if d < at then best, at = k, d end
    end
    if best == 0 then return 0 end
    local o, q = towers[best], P.TOWERS[best]
    o.at, o.up, o.struck = T + delay, T + delay + P.BURNS, false
    o.yaw = math.atan2(-(px - q[1]), -(pz - q[2]))
    sends()
    return best
end
local function whirl()
    local a = math.random() * 2 * math.pi
    local x, z = ship.x + ship.vx * 1.5 + math.cos(a) * 15, ship.z + ship.vz * 1.5 + math.sin(a) * 15
    table.insert(whirls, { x = x, z = z, t = T + 1.5, over = T + 7.5 })
    B.tells(I, string.format("secca_gorgo\t%.1f\t%.1f\t%.2f\t%.2f", x, z, T + 1.5, T + 7.5))
end
local NAMES = { "raggio", "gorgo", "onda" }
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
    else
        local k = ray(math.max(1.5, 2.1 - 0.1 * hard), 0)
        if k == 0 then
            if r == 2 then whirl() end
        elseif hard >= 2 then ray(2.6, k) end
    end
end
local function strikes(dt: number)
    for k, o in towers do
        if o.at == 0 or T < o.at or T > o.up or o.gone > 0 then continue end
        if not o.struck and T - dt <= o.at then sound("scarica", P.TOWERS[k][1], 20, P.TOWERS[k][2]) end
        if o.struck or #crew == 0 then continue end
        local q = P.TOWERS[k]
        local ax, az = -math.sin(o.yaw), -math.cos(o.yaw)
        local out = P.runs(T - o.at)
        if P.meets(ship.x, ship.z, ship.yaw, function(x, z)
            local dx, dz = x - q[1], z - q[2]
            local along = dx * ax + dz * az
            return along > 6 and along < out and math.abs(dx * az - dz * ax) < P.HALF + 2
        end) then
            o.struck = true
            local side = if (ship.x - q[1]) * az - (ship.z - q[2]) * ax > 0 then 1 else -1
            W.pushed(crew[1], az * side * 14, 0, -ax * side * 14)
            hurts(5)
            if #said == 0 and T > warned then
                warned = T + 20
                says(0.2, "Fuori dalla striscia rossa! Il raggio passa di lì!")
            end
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

-- ------------------------------------------------ the long scream
type Turn = { t: number, what: string, k: number }
local EVENTS: { Turn } = {}
for k = 1, #P.FLEET do
    local late = P.pair(k) * 0.22
    table.insert(EVENTS, { t = P.RISES + late + 1.0, what = "su", k = k })
    table.insert(EVENTS, { t = P.FIRES + P.pair(k) * 0.35, what = "fuoco", k = k })
    table.insert(EVENTS, { t = P.RAMS + late, what = "prua", k = k })
end
for _, at in P.BLOWS do table.insert(EVENTS, { t = at, what = "colpo", k = 0 }) end
table.sort(EVENTS, function(a: Turn, b: Turn): boolean return a.t < b.t end)
local function calls_all()
    long.stage, long.at, long.done = "flotta", T, 0
    W.late = 5.4                            -- they go down before the cut slips
    B.holds(I, 13)
    B.waits(I, 18)
    local a = math.atan2(ship.x, ship.z - P.Z)
    B.tells(I, string.format("secca_flotta\t%.2f\t%.3f", T, a))
    sound("vela_urlo", ship.x, 8, ship.z)
    sound("ruggito", ship.x, 2, ship.z)
    hush()
    says(1.9, "Su! Tutti quanti! Vi ricordate come si fa?")
    says(0, "FUOCO!")
    spoken = T + 7.4
    says(0, "E adesso di prua!")
end
local function breathes(dt: number)
    if long.stage == "fiato" then
        local dx, dz = -ship.x, P.Z - ship.z
        local d = math.max(1, math.sqrt(dx * dx + dz * dz))
        local on = #crew > 0 and (-math.sin(ship.yaw) * dx - math.cos(ship.yaw) * dz) / d > math.cos(P.AIM)
        long.full = math.clamp(long.full + (if on then dt / P.lungs(part("prua")) else -dt * 0.1), 0, 1)
        -- The core waits for her, but not for ever.
        if on and T - long.since < 28 then B.holds(I, 3) end
        long.told -= dt
        if long.told <= 0 then
            long.told = 0.1
            B.tells(I, string.format("secca_fiato\t%.3f\t%d", long.full, if on then 1 else 0))
        end
        if long.full >= 1 then calls_all() end
    elseif long.stage == "flotta" then
        while true do
            local o = EVENTS[long.done + 1]
            if o == nil or T < long.at + o.t then break end
            long.done += 1
            if o.what == "colpo" then
                if phase == "aperto" then
                    prize = true
                    B.core(I, 1)
                end
                continue
            end
            local a = math.atan2(ship.x, ship.z - P.Z)
            local at = a + P.FLEET[o.k]
            local x, z = math.sin(at) * P.RING, P.Z + math.cos(at) * P.RING
            if o.what == "su" then sound(if o.k % 2 == 1 then "crollo" else "campana", x, 3, z)
            elseif o.what == "fuoco" then sound("cannonata", x, 6, z)
            else sound("boom", x * 0.6, 5, P.Z + (z - P.Z) * 0.6) end
        end
        if long.done >= #EVENTS then long.stage = "" end
    end
end

-- ------------------------------------------------ how it goes
local function begins(first: boolean)
    cracks, shots, waves, whirls, navi, balls = 0, {}, {}, {}, {}, {}
    local r = round()
    towers = {}
    for k = 1, 4 do towers[k] = { life = P.LIFE, at = 0, up = 0, yaw = 0, struck = true, gone = if r == 3 or (r == 2 and k % 2 == 0) then 1 else 0 } end
    local ahead = prize and r > 1
    W.late = 0
    prize = false
    -- (One of the three went down with the fleet's bows; one finger is broken already.)
    if ahead then cracks = if r == 2 then 34 else 50 end
    if r == 2 then for k = 1, if ahead then 2 else 3 do comes(k) end end
    reborn = T + 6
    gap = { a = math.atan2(ship.x, ship.z - P.Z) + 0.7, t = T, rate = 0.065, still = 0 }
    W.title = NAMES[r]
    phase = "lotta"
    sends()
    if not first then return end
    B.waits(I, if ahead then 14 else 9)     -- time to cast off
    hush()
    if ahead then says(1.2, "Riposate, ragazzi. Stavolta l'avete affondato voi.") end
    if r == 1 then
        says(0.6, "Quattro fari, e nessuno è dei nostri. Ha imparato da quello che ho seguito io.")
        says(0, "Fuori dalle strisce rosse. Mettigli il fianco e spara: nell'occhio, mentre brucia!")
    elseif r == 2 then
        says(0.4, "Navi. Le conosco: sono quelle che non sono mai tornate.")
        says(0, "Bordate, o di prua. O un arpione, e le tiri addosso a qualcosa!")
    else
        says(0.4, "Ha chiuso le dita. Allora si passa in mezzo.")
        says(0, "Io urlo e le fermo. Il faro ti fa vedere il varco. Tu tienila dritta.")
        says(0, "L'altra volta la rotta l'ho detta io. Questa è tua.")
    end
end
function W.opened()
    phase = "aperto"
    B.waits(I, 16)                          -- nothing in the way of the broadside
    waves, whirls, navi, balls = {}, {}, {}, {}
    tells_navi()
    hush()
    says(0.4, "È aperto! Tienimi la prua sul nocciolo: questa la urlo tutta!")
    says(0, "O il fianco, e fuoco! Decidi tu!")
    long.stage, long.since, long.told = "fiato", T, 0
    sends()
end
function W.hidden()
    local r = round()
    if long.stage == "fiato" then long.stage, long.full = "", if r == was then long.full * 0.5 else 0 end
    if r ~= was then long.full = 0 end
    if r == was then says(0, "Si è richiuso! Da capo, si vira!") end
    begins(r ~= was)
    was = r
end
function W.closed()
    phase = "fine"
    if long.stage == "fiato" then long.stage = "" end
    long.full, prize = 0, false
    waves, whirls, shots, navi, balls = {}, {}, {}, {}, {}
    tells_navi()
    hush()
    says(1.2, "È andata giù. Stavolta nessuno è rimasto indietro.")
    sends()
end
function W.resets()
    if B == nil then return end
    clears(true)
    long.stage, long.full, prize = "", 0, false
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
    breathes(dt)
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
        strikes(dt)
        if phase == "lotta" then sails(dt) end
    end
    sweep -= dt
    if sweep > 0 then return end
    sweep = 0.1
    if #list > 1 or #crew == 0 then tells_ship() end
    if #navi > 0 then tells_navi() end
    beats += 1
    if beats % 3 == 0 then sends() end
    if loops.sea == 0 then loops.sea = core.sound_loop("soglia:mare", X + ship.x, G + 3, ship.z, 90, 0.5) end
    if loops.drums == 0 then loops.drums = core.sound_loop("soglia:tamburi", X + ship.x, G + 3, ship.z, 90, 0) end
    core.sound_loop_move(loops.sea, X + ship.x, G + 3, ship.z)
    core.sound_loop_move(loops.drums, X + ship.x, G + 3, ship.z)
    core.sound_loop_gain(loops.drums, if #crew == 0 or phase == "fine" then 0 elseif phase == "aperto" then 0.6 else 0.4)
end
return W
