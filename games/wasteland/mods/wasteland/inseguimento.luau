--!strict
-- The chase after Tobia (docs/SPOSI_E_ORCO.it.md, as docs/SPOSI_REGOLE.it.md
-- corrects it): past the church, where the road gets wide and has no end any
-- more, stands a machine of scrap sixteen metres long with him beside it.
-- Spoken to, he finds out who sends whoever speaks, wants none of it, climbs up
-- and goes: he is late for an appointment he is happy about, but the memory of
-- it went down the Road Eater with the caravan, and whoever rides with him
-- gets eaten. He is not running from the wedding: he was happy about it. Whoever follows in a buggy comes up with him
-- further on, out of the storm. The machine has three rings, and each takes a
-- harpoon with a ballast on its rope:
--
--   1 behind: the machine throws what it carries onto the road
--   2 its left side: two raiders on trikes stand in the way, and charge
--   3 its right side: Tobia himself walks up and down in front of it. Whoever
--     hits him hears him laugh, sees another of him die on the road, and gets
--     the machine's side
--
-- Each has to be kept taut a while. The third is tied to the buggy: he is
-- dragged back to the little church, and that is him beaten (tobia.luau has
-- the rest). Whoever falls here is only thrown out of the chase for a moment:
-- it goes on from the harpoons already in.
--
-- He is a creature; everything else of the machine is drawn about him by
-- corsa.luau, so the two never part.
local L = require("./layout")
local C = require("./cose")
local W = require("./banda")
local B = require("./buggy")
local H = require("./arpione")
local V = require("./volti")
local T = require("./talk")
local signs = require("./segni")
local F = require("./faces")
local M = {}
for _, m in { "biga", "biga_telaio", "biga_avanti", "biga_dietro", "biga_telaio_1", "biga_telaio_2", "biga_telaio_3", "coppa_1", "coppa_2", "coppa_3", "camion", "ruota", "arpione", "torretta", "torretta_culla", "torretta_argano", "torretta_braccio_d", "torretta_braccio_s", "manovella", "rottame", "bidone", "zavorra", "zona_tonda", "zona_piena", "zona_riga", "zona_riga_piena" } do core.register_model("wasteland:" .. m, m .. ".gltf") end

local Y = L.G + 1
local DECK = 1.92                        -- its deck over the road
local LONG, HALF = 8.2, 2.3              -- half its length, half its width
type Ring = { side: number, ahead: number, far: number, holds: number }
local RINGS: { Ring } = {
    { side = 0, ahead = -8, far = 24, holds = 3 }, { side = -2.3, ahead = -0.6, far = 13, holds = 3 }, { side = 2.3, ahead = 0.6, far = 13, holds = 3.5 },
}
type Thing = { id: number, kind: string, x: number, z: number, t: number, wait: number, life: number, fx: number, fz: number, v: number }
type Bike = { id: number, side: number, ahead: number, does: string, t: number, down: boolean, to: number, was: number }
type Rope = { p: number, t: number, ring: number }
type Chase = {
    p: number, x: number, z: number, hx: number, hz: number, d: number, v: number, lat: number, want: number, t: number, ring: number, does: string, dt: number,
    tobia: number, tx: number, tf: number, walk: number, laughs: number, looks: string, blows: number,
    rope: Rope?, next: number, things: { Thing }, bikes: { Bike }, sway: number, sways: number, swing: number, engine: number, drums: number, far: number, tug: number, dark: boolean,
}
local S: Chase? = nil
local made, again = 0, 0.0
local safe: { [number]: number } = {}
local sent: { [number]: boolean } = {}

local function caught(): boolean return core.storage_get("tobia_preso") == "1" end
-- Spoken to once already: he is on his way.
local function gone(): boolean return core.storage_get("tobia_parlato") == "1" end
local function harpoons(): number return math.clamp(tonumber(core.storage_get("arpioni")) or 0, 0, 2) end
M.caught = caught

local function heading(z: number, d: number): (number, number)
    local dx, dz = (L.road(z + 3 * d) - L.road(z - 3 * d)), 6 * d
    local l = math.sqrt(dx * dx + dz * dz)
    return dx / l, dz / l
end
-- To the right of its middle and ahead of it, in the world; and back.
local function at(s: Chase, right: number, ahead: number): (number, number)
    return s.x - s.hz * right + s.hx * ahead, s.z + s.hx * right + s.hz * ahead
end
local function about(s: Chase, x: number, z: number): (number, number)
    local dx, dz = x - s.x, z - s.z
    return -dx * s.hz + dz * s.hx, dx * s.hx + dz * s.hz
end
local function sound(name: string, x: number, z: number) core.play_sound("wasteland:" .. name, x, Y + 1, z) end
local function says(p: number, text: string) core.net.send(p, "grida\t" .. text) end

-- As the engine takes it: no more than 16 metres a second along an axis.
local function throw(p: number, vx: number, vz: number)
    core.player_launch(p, math.clamp(vx, -15.5, 15.5), 0, math.clamp(vz, -15.5, 15.5), 0.5)
end

local function clears(s: Chase)
    for _, b in s.bikes do if b.id ~= 0 then core.mob_remove(b.id) end end
    s.bikes, s.things = {}, {}
    core.net.send(0, "strada")
end
local function hush(s: Chase)
    if s.drums ~= 0 then core.sound_loop_stop(s.drums) end
    s.drums = 0
end
local function ends(s: Chase, wait: number)
    clears(s)
    if s.tobia ~= 0 then core.mob_remove(s.tobia) end
    if s.engine ~= 0 then core.sound_loop_stop(s.engine) end
    hush(s)
    core.net.send(0, "camion\tvia")
    if s.p ~= 0 then B.pulls(s.p) end
    S, again = nil, wait
end
-- On the road, as far up it as it has got.
local function stands(s: Chase)
    s.hx, s.hz = heading(s.z, 1)
    s.x = L.road(s.z) - s.hz * s.lat
end

-- What each harpoon wants, as it begins.
local WANTS = {
    "Un anello rosso, dietro. Avvicinati, clic sinistro per l'arpione.",
    "Il secondo anello è sul fianco sinistro. I due sui tricicli non vogliono: arpione anche per loro, o una spallata.",
    "L'ultimo è a destra, e davanti ci passeggia lui. Aspetta che si sposti: se lo colpisci, ride.",
}
local function bike(s: Chase, side: number, ahead: number)
    local x, z = at(s, side, ahead)
    local id = core.spawn_mob("wasteland:moltiplicato", x, Y + 0.32, z)
    if id == 0 then return end
    core.mob_undying(id, true)
    core.mob_act(id, "idle")
    table.insert(s.bikes, { id = id, side = side, ahead = ahead, does = "guarda", t = math.random() * 2, down = false, to = side, was = core.mob_blows(id) })
end
local function begins(s: Chase, ring: number)
    clears(s)
    s.ring, s.does, s.dt, s.rope, s.next, s.sway, s.want, s.sways = ring, "corre", 0, nil, 2.5, 0, 0, 4
    if ring == 2 then
        bike(s, -5, 3)
        bike(s, -5, -4)
    end
    core.net.send(0, `arpioni\t{ring - 1}`)
    says(s.p, WANTS[ring])
end
-- The machine, there on the road: with him beside it, or on it and going.
local WAITS = L.OPEN + 45                -- where on the road it stands
local ASIDE, ALONG = 5.6, -5.0           -- where he stands by it: to its right, and ahead of its middle
local function comes(at_: number, does: string): Chase?
    if S then ends(S, 0) end
    local s: Chase = {
        p = 0, x = 0, z = at_, hx = 0, hz = 1, d = 1, v = if does == "gira" then 12 else 0, lat = if does == "gira" then 0 else -5, want = 0, t = 0, ring = 4, does = does, dt = 0,
        tobia = 0, tx = if does == "gira" then 0 else ASIDE, tf = if does == "gira" then -1.2 else ALONG, walk = 1, laughs = 0, looks = "", blows = 0,
        rope = nil, next = 3, things = {}, bikes = {}, sway = 0, sways = 4, swing = 1, engine = 0, drums = 0, far = 46, tug = 0, dark = false,
    }
    stands(s)
    S = s
    return s
end
-- He and the noise it makes are there while somebody is near enough.
local function shown(s: Chase, far: number): boolean
    if s.tobia ~= 0 and core.mob_pos(s.tobia) == nil then s.tobia = 0 end
    if s.tobia == 0 and far < 235 then
        local x, z = at(s, s.tx, s.tf)
        s.tobia = core.spawn_mob("wasteland:tobia", x, Y + (if s.does == "aspetta" then 0 else DECK), z)
        if s.tobia == 0 then return false end
        core.mob_undying(s.tobia, true)
        V.new(s.tobia, "tobia", "plain")
        s.looks, s.blows = "", 0
    elseif s.tobia ~= 0 and far > 260 then
        core.mob_remove(s.tobia)
        s.tobia = 0
        core.net.send(0, "camion\tvia")
    end
    local runs = s.tobia ~= 0 and s.does ~= "aspetta"
    if runs and s.engine == 0 then s.engine = core.sound_loop("wasteland:camion_motore", s.x, Y, s.z, 90, 0.8)
    elseif not runs and s.engine ~= 0 then
        core.sound_loop_stop(s.engine)
        s.engine = 0
    end
    return s.tobia ~= 0
end
-- Somebody in a buggy is behind it.
local function pursued(s: Chase, p: number, ring: number)
    table.clear(safe)
    s.p, s.t, s.laughs, s.far = p, 0, 0, 46
    if s.drums == 0 then s.drums = core.sound_loop("wasteland:inseguimento", s.x, Y, s.z, 160, 0.55) end
    sound("camion_clacson", s.x, s.z)
    core.net.send(p, "titolo\tIl carrozzone di Tobia")
    begins(s, ring)
end
-- And is no more.
local function lost(s: Chase)
    if s.rope then B.tells(s.rope.p, "corda\t0\t0") end
    says(s.p, "Il carrozzone è sparito nella tempesta. Più avanti, sulla strada, si sente ancora ridere.")
    ends(s, 6)
end

-- Hurt in the chase: never to death. With nothing left they come to in the same place, and it begins again from the last harpoon.
local function hurts(s: Chase, p: number, n: number, fx: number, fz: number, push: number)
    if s.t < (safe[p] or 0) or s.does == "traina" then return end
    safe[p] = s.t + 1.1
    sound("lamiera_urto", s.x, s.z)
    core.net.send(p, "botta")
    if s.rope and s.rope.p == p then
        s.rope = nil
        B.tells(p, "corda\t0\t0")
        sound("corda_strappa", s.x, s.z)
        says(p, "La corda è saltata.")
    end
    if core.health(p) - n < 1 then
        core.heal(p, 100)
        core.net.send(p, "nero")
        says(p, "Il buggy si è ribaltato. Si rimette dritto, e lui è ancora lì davanti.")
        local x, _, z = core.player_pos(p)
        if x and z then
            local dx, dz = heading(z, 1)
            core.player_place(p, L.road(z), Y + 0.2, z, dx, 0, dz)
            if p == s.p then
                s.z, s.lat, s.v = z + 46, 0, 18
                stands(s)
                begins(s, s.ring)
            end
        end
        return
    end
    core.damage(p, n)
    throw(p, fx * push + s.hx * s.v * 0.7, fz * push + s.hz * s.v * 0.7)
end

local function laughs(s: Chase)
    s.laughs = 2.6
    local x, z = at(s, s.tx, s.tf)
    core.play_sound("wasteland:tobia_ride", x, Y + 3.5, z)
end
local function sway(s: Chase, side: number)
    if s.sway ~= 0 then return end
    s.sway, s.sways, s.swing = 1.05, 6, side
    core.net.send(0, `fianco\t{side}\t1.05`)
    sound("camion_clacson", s.x, s.z)
end

-- The harpoon, of that player: at the nearest of what it can hold here. False: nothing of his is in reach.
local function fires(p: number): boolean
    local s = S
    if s == nil or s.does ~= "corre" then return false end
    if s.rope then return true end
    local x, y, z = core.player_pos(p)
    local lx, _, lz = core.player_look(p)
    if x == nil or y == nil or z == nil or lx == nil or lz == nil then return false end
    local side, ahead = about(s, x, z)
    local ring = RINGS[s.ring]
    local tx, ty, tz, hit = x + lx * 20, Y + 1.5, z + lz * 20, "no"
    local rx, rz = at(s, ring.side, ring.ahead)
    local far = math.sqrt((rx - x) ^ 2 + (rz - z) ^ 2)
    local reach = far < ring.far and (if ring.side == 0 then ahead < ring.ahead + 1 else side * ring.side > 0 and math.abs(side) > HALF and math.abs(ahead - ring.ahead) < 8)
    local victim: Bike? = nil
    for _, b in s.bikes do
        if b.down then continue end
        local bx, bz = at(s, b.side, b.ahead)
        local d = math.sqrt((bx - x) ^ 2 + (bz - z) ^ 2)
        if d < 17 and (victim == nil or d < far) and H.on(p, bx, Y + 1.3, bz, 1.5) then victim, tx, ty, tz, far, hit = b, bx, Y + 1.3, bz, d, "triciclo" end
    end
    if victim == nil and reach and H.on(p, rx, Y + 1.5, rz, 2) then
        if s.ring == 3 and math.abs(s.tf - ring.ahead) < 1.7 then
            tx, tz = at(s, s.tx, s.tf)
            ty, hit = Y + DECK + 1.2, "tobia"
        else
            tx, ty, tz, hit = rx, Y + 1.5, rz, "anello"
        end
    end
    if hit == "no" then return false end
    B.shot(p, tx, ty, tz, hit)
    if hit == "triciclo" and victim then
        victim.does, victim.t = "preso", 0
    elseif hit == "tobia" then
        laughs(s)
        core.net.send(0, string.format("copia\t%.2f\t%.2f\t%.2f\t%.2f", tx, Y, tz, s.v))
        s.sway = 0
        sway(s, 1)
        says(p, "Lui ride, e un altro lui resta sulla strada. Non lui: l'anello.")
    elseif hit == "anello" then
        s.rope = { p = p, t = 0, ring = s.ring }
        sound("arpione_prende", rx, rz)
        B.tells(p, `corda\t{s.ring}\t{ring.holds}`)
        says(p, "Preso. Resta vicino e tieni la corda tesa!")
    end
    return true
end

-- One down: he flies off alive, hands in the air, and his trike goes on without him.
local function falls(s: Chase, b: Bike)
    b.down, b.t, b.does = true, 0, "vola"
    local x, z = at(s, b.side, b.ahead)
    core.net.send(0, string.format("vola\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f", x, z, s.hx * s.v, s.hz * s.v, if b.side < 0 then -1 else 1))
    core.mob_act(b.id, "jump_loop")
    core.mob_place(b.id, x, Y + 1, z)
    core.mob_velocity(b.id, s.hx * s.v * 0.4 - s.hz * -5, 8, s.hz * s.v * 0.4 + s.hx * -5)
    sound("lamiera_urto", x, z)
    core.play_sound("wasteland:resa", x, Y + 1.5, z)
end

local function bikes_move(s: Chase, dt: number)
    local px, _, pz = core.player_pos(s.p)
    if px == nil or pz == nil then return end
    local side, ahead = about(s, px, pz)
    local left = 0
    for i, b in s.bikes do
        b.t += dt
        if b.down then
            if b.t > 3 and b.id ~= 0 then
                core.mob_remove(b.id)
                b.id = 0
            end
            continue
        end
        left += 1
        if core.mob_pos(b.id) == nil then
            b.down = true
            continue
        end
        -- Between whoever chases and the ring; and, one at a time, out at them.
        local home = if i == 1 then 2.6 else -3.6
        if b.does == "guarda" then
            b.to = -4.6 - math.sin(s.t * 1.3 + i * 2) * 0.7
            b.ahead += math.clamp(math.clamp(ahead + (if i == 1 then 2 else -2), home - 3, home + 3) - b.ahead, -4 * dt, 4 * dt)
            local other = s.bikes[3 - i]
            if b.t > 2.4 and side < -3 and side > -16 and math.abs(ahead - b.ahead) < 7 and not (other and (other.does == "punta" or other.does == "carica")) then
                b.does, b.t = "punta", 0
                core.net.send(0, `punta\t{b.id}\t0.9`)
                sound("trainati_accelera", s.x, s.z)
            end
        elseif b.does == "punta" then
            b.to = -3.6
            b.ahead += math.clamp(ahead - b.ahead, -7 * dt, 7 * dt)
            if b.t > 0.9 then b.does, b.t = "carica", 0 end
        elseif b.does == "carica" then
            b.to = -15
            if b.t > 0.75 then b.does, b.t = "guarda", 0 end
        elseif b.does == "preso" and b.t > 0.2 then
            falls(s, b)
            continue
        end
        b.side += math.clamp(b.to - b.side, -(if b.does == "carica" then 17 else 7) * dt, (if b.does == "carica" then 17 else 7) * dt)
        local x, z = at(s, b.side, b.ahead)
        core.mob_place(b.id, x, Y + 0.32, z)
        core.mob_face(b.id, x + s.hx * 10, z + s.hz * 10)
        local n = core.mob_blows(b.id)
        if n > b.was then
            falls(s, b)
            continue
        end
        for p, d in B.driving do
            local ax, _, az = core.player_pos(p)
            if ax == nil or az == nil or (ax - x) ^ 2 + (az - z) ^ 2 > 2.1 * 2.1 then continue end
            if b.does == "carica" then
                hurts(s, p, 2, s.hz, -s.hx, 9)
                b.does, b.t = "guarda", 0
            elseif d.v > s.v + 1.5 or s.t > (safe[p] or 0) and d.v > 10 then
                -- Shouldered: the heavier wins.
                falls(s, b)
                throw(p, s.hz * 3 + s.hx * s.v, -s.hx * 3 + s.hz * s.v)
                break
            end
        end
    end
    if left == 0 and #s.bikes > 0 and not s.dark then
        s.dark = true                     -- said once
        says(s.p, "Fianco libero. L'anello!")
    end
end

local function throws(s: Chase)
    local px, _, pz = core.player_pos(s.p)
    if px == nil or pz == nil then return end
    local side = about(s, px, pz)
    local x0, z0 = at(s, 0, -LONG)
    -- One where they are, one to a side of it: there is always a way through.
    local lane = math.clamp(side, -11, 11)
    local other = lane + (if math.random() < 0.5 then -1 else 1) * (5.5 + math.random() * 2)
    for i, l in { lane, other } do
        made += 1
        local x, z = at(s, l, -LONG - 5 - i * 2)
        local kind = if math.random() < 0.45 then "bidone" else "rottame"
        local v = if kind == "bidone" then 3 else 0
        table.insert(s.things, { id = made, kind = kind, x = x, z = z, t = 0, wait = 0.95, life = 7, fx = s.hx, fz = s.hz, v = v })
        core.net.send(0, string.format("cade\t%d\t%s\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f", made, kind, x0, z0, x, z, 0.95, 7, s.hx * v, s.hz * v))
    end
    sound("camion_getta", x0, z0)
end
local function things_move(s: Chase, dt: number)
    for i = #s.things, 1, -1 do
        local o = s.things[i]
        o.t += dt
        if o.t < o.wait then continue end
        o.x += o.fx * o.v * dt
        o.z += o.fz * o.v * dt
        if o.t > o.life then
            table.remove(s.things, i)
            continue
        end
        for p in B.driving do
            local x, _, z = core.player_pos(p)
            if x == nil or z == nil or (x - o.x) ^ 2 + (z - o.z) ^ 2 > 1.9 * 1.9 then continue end
            table.remove(s.things, i)
            core.net.send(0, "tolto\t" .. o.id)
            C.burst(if o.kind == "bidone" then "fiammata" else "scoppio", o.x, Y + 0.6, o.z, 2)
            if o.kind == "bidone" then core.play_sound("wasteland:spurgo_fuoco", o.x, Y, o.z) end
            hurts(s, p, 3, -s.hx, -s.hz, 5)
            break
        end
    end
end

-- Dragged: from out of the storm down to the church.
local DRAG = 760
local function drags(s: Chase)
    s.does, s.dt = "nero", 0
    clears(s)
    core.net.send(0, "nero")
    sound("camion_frena", s.x, s.z)
end
local function dragged(s: Chase)
    s.does, s.dt, s.d, s.v, s.lat, s.want, s.tug = "traina", 0, -1, 0, 0, 0, 5
    local hx, hz = heading(DRAG, -1)
    s.x, s.z, s.hx, s.hz = L.road(DRAG + 15), DRAG + 15, hx, hz
    local i = 0
    for p in B.driving do
        core.player_place(p, L.road(DRAG) + i * 4, Y + 0.2, DRAG - i * 2, hx, 0, hz)
        i += 1
    end
    B.pulls(s.p, 14, 1.9)
    B.tells(s.p, "corda\t4\t0")
    core.net.send(0, "arpioni\t3")
    says(s.p, "Tre su tre. Il carrozzone è legato al tuo buggy: trascinalo alla chiesetta, in fondo alla strada.")
end
local function arrives(s: Chase)
    s.does, s.dt = "arriva", 0
    core.net.send(0, "nero")
    sound("camion_frena", s.x, s.z)
end
local function rests(s: Chase)
    core.storage_set("tobia_preso", "1")
    core.storage_set("arpioni", "3")
    local c, p = L.PLACES.church, s.p
    ends(s, 5)
    local who = B.to_church(p, false)
    core.play_sound("wasteland:campana", c.x, L.G + 17, c.z)
    core.net.send(0, "chiesa\t1")
    for _, q in who do core.notice(q, "L'hai trascinato fino alla chiesetta. È dentro, legato, e ride ancora.") end
end

local function moves(s: Chase, dt: number): ()
    s.t += dt
    s.dt += dt
    local px, _, pz = core.player_pos(s.p)
    if px == nil or pz == nil or B.driving[s.p] == nil then
        if s.does == "corre" or s.does == "nero" then lost(s) else ends(s, 4) end
        return
    end
    local side, ahead = about(s, px, pz)
    s.far = math.sqrt((px - s.x) ^ 2 + (pz - s.z) ^ 2)
    if s.does == "nero" then
        s.v = math.max(6, s.v - 9 * dt)
        if s.dt > 1.1 then return dragged(s) end
    elseif s.does == "arriva" then
        if s.dt > 1.1 then return rests(s) end
    end
    if s.does == "traina" or s.does == "arriva" then
        -- On its rope: it comes round behind them as a trailer does.
        local nx, nz = at(s, 0, LONG + 1)
        local dx, dz = px - nx, pz - nz
        local l = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
        local pull = math.max(0, l - 9)
        s.v = pull / dt
        s.x += dx / l * pull
        s.z += dz / l * pull
        local k = math.min(1, pull * 0.09)
        local hx, hz = s.hx + (dx / l - s.hx) * k, s.hz + (dz / l - s.hz) * k
        local m = math.max(math.sqrt(hx * hx + hz * hz), 0.01)
        s.hx, s.hz = hx / m, hz / m
        -- Said again now and then: for whoever comes to look when it is already on its way.
        if s.dt % 1 < dt then B.tells(s.p, "corda\t4\t0") end
        s.tug -= dt
        if s.tug <= 0 then
            -- It digs its wheels in, and lets go.
            local slow = s.tug > -1.3
            B.pulls(s.p, if slow then 7 else 14, 1.9)
            if s.tug + dt > 0 then
                sound("camion_frena", s.x, s.z)
                core.net.send(s.p, "botta")
                laughs(s)
            end
            if not slow then s.tug = 5 + math.random() * 3 end
        end
        if s.does == "traina" and pz < L.PLACES.church.z + 26 then arrives(s) end
        if s.far > 70 then return ends(s, 3) end
    else
        if s.far > 170 or pz < L.OPEN - 20 then return lost(s) end
        local base = 16.5 - 0.7 * (s.ring - 1)
        local gap = -ahead - LONG
        -- It waits for who is behind and does not let itself be passed for long.
        local want = if s.does == "nero" then s.v elseif s.dt < 2 and s.t < 3 then 21 elseif gap > 40 then 8 elseif gap > 22 then base - 3 elseif s.ring == 1 and gap < 9 then base + 3.2 elseif ahead > 14 then 20 else base
        if s.rope then want = base - 2 end
        s.v += math.clamp(want - s.v, -8 * dt, 6 * dt)
        s.sways -= dt
        if s.sway > 0 then
            s.sway -= dt
            if s.sway <= 0 then
                s.sway = 0
                s.want = s.lat + 5.5 * s.swing
                sound("camion_frena", s.x, s.z)
            end
        elseif s.sways < 4.2 then
            s.want = math.sin(s.t * 0.4) * 2
        end
        if s.sways <= 0 and s.does == "corre" and s.ring > 1 and math.abs(ahead) < LONG + 3 and math.abs(side) < 10 then sway(s, if side > 0 then 1 else -1) end
        s.lat += math.clamp(s.want - s.lat, -9 * dt, 9 * dt)
        s.z += s.v * s.hz * dt
        stands(s)
        for p in B.driving do
            local x, _, z = core.player_pos(p)
            if x == nil or z == nil then continue end
            local a, f = about(s, x, z)
            if math.abs(f) < LONG + 1.2 and math.abs(a) < HALF + 0.9 then
                local o = if a > 0 then 1 else -1
                hurts(s, p, if f > LONG - 1 then 4 else 2, -s.hz * o, s.hx * o, 8)
            end
        end
    end
    if s.does == "corre" then
        if s.ring == 1 then
            s.next -= dt
            if s.next <= 0 and s.far < 60 then
                s.next = if s.rope then 1.9 else 1.6
                throws(s)
            end
        elseif s.ring == 2 then bikes_move(s, dt) end
        local r = s.rope
        if r then
            r.t += dt
            local ring = RINGS[r.ring]
            local x, _, z = core.player_pos(r.p)
            local rx, rz = at(s, ring.side, ring.ahead)
            if x == nil or z == nil or (x - rx) ^ 2 + (z - rz) ^ 2 > (ring.far + 9) ^ 2 then
                s.rope = nil
                B.tells(r.p, "corda\t0\t0")
                sound("corda_strappa", rx, rz)
                says(s.p, "Troppo lontano: la corda è saltata.")
            elseif r.t >= ring.holds then
                s.rope = nil
                B.tells(r.p, "corda\t0\t0")
                sound("arpione_prende", rx, rz)
                if s.ring < 3 then
                    core.storage_set("arpioni", tostring(s.ring))
                    core.heal(r.p, 6)
                    s.dark = false
                    laughs(s)
                    begins(s, s.ring + 1)
                else return drags(s) end
            end
        end
    end
    things_move(s, dt)

    -- Him, on his deck: by his seat, or in front of the ring he guards.
    s.laughs -= dt
    if s.does == "corre" and s.ring == 3 and s.dt > 1 then
        s.tx += math.clamp(1.7 - s.tx, -2 * dt, 2 * dt)
        s.tf += s.walk * 2.3 * dt
        if s.tf > 3.6 then s.walk = -1 elseif s.tf < -4.2 then s.walk = 1 end
    end
    local look = if s.laughs > 0 then "ride" elseif s.ring == 3 and s.does == "corre" then "va" else "sta"
    if look ~= s.looks then
        s.looks = look
        core.mob_act(s.tobia, if look == "ride" then "laugh" elseif look == "va" then "walk" else "")
        V.feel(s.tobia, if look == "ride" then "mad" else "plain")
    end
    if core.mob_pos(s.tobia) == nil then return ends(s, 1) end
    local n = core.mob_blows(s.tobia)
    if n > s.blows then
        s.blows = n
        laughs(s)
    end
    local x, z = at(s, s.tx, s.tf)
    core.mob_place(s.tobia, x, Y + DECK, z)
    if look == "va" then core.mob_face(s.tobia, x + s.hx * s.walk * 9, z + s.hz * s.walk * 9) else core.mob_face(s.tobia, px, pz) end
    core.sound_loop_move(s.engine, s.x, Y + 2, s.z)
    core.sound_loop_pitch(s.engine, 0.75 + s.v / 50)
    core.sound_loop_move(s.drums, px, Y + 2, pz)
    core.net.send(0, string.format("camion\t%d\t%.4f\t%.3f\t%.3f\t%.1f\t%d\t%d", s.tobia, math.atan2(-s.hx, -s.hz), s.tx, s.tf, s.v, if s.does == "corre" then s.ring else 4,
                                   if s.does ~= "corre" then 3 else s.ring - 1) .. (function()
        local out = ""
        for _, b in s.bikes do if not b.down then out ..= "\t" .. b.id end end
        return out
    end)())
end

-- ------------------------------------------------ before it: him, by his machine
local function told(s: Chase, clip: string, look: string)
    if s.looks == clip .. look then return end
    s.looks = clip .. look
    core.mob_act(s.tobia, clip)
    V.feel(s.tobia, look)
end
-- The machine where it is, not about him: he is off it, or on his way up. `hums`: its engine.
local function parked(s: Chase, hums: boolean)
    core.net.send(0, string.format("camion\t%d\t%.4f\t%.3f\t%.3f\t0\t5\t%d", s.tobia, math.atan2(-s.hx, -s.hz), s.x, s.z, if hums then 1 else 0))
end
local function speaks(s: Chase, p: number)
    local actors: { [string]: T.Actor } = { tobia = { id = s.tobia, name = "Un signore elegante", colour = "255,214,170", voice = "wasteland:mormorio_man", beat = 34, up = 1.6, face = F.new(s.tobia) } }
    local function named() actors.tobia.name = "Tobia" end
    T.start(p, actors, {
        if core.storage_get("pesa") == "fine" then { who = "tobia", look = "plain", say = "Ah. Ci siamo visti alla pesa. La ruota va benissimo, grazie. Sto per ripartire. Sto sempre per ripartire." }
            else { who = "tobia", look = "plain", say = "Buongiorno. Se è per il parcheggio, sto per ripartire. Sto sempre per ripartire." },
        { ask = {
            { "Sei Tobia?", {
                { who = "tobia", look = "plain", say = "Dipende. Chi me lo chiede, poi, di solito vuole qualcosa.", run = named },
                { ask = { { "Mi manda Lisandra.", {} } } },
            } },
            { "Mi manda Lisandra.", {} },
        } },
        { who = "tobia", look = "scared", say = "...", run = named },
        { who = "tobia", look = "sad", say = "Lisandra. È un nome che mi fa contento, e non so più perché. Se l'è mangiato la strada, con tutto il resto." },
        { ask = {
            { "Ti sta aspettando.", { { who = "tobia", look = "happy", say = "Allora è lì che vado! Ho un appuntamento, il più bello che abbia mai avuto. È tanto che corro per arrivarci." } } },
            { "Dove porta questa strada?", { { who = "tobia", look = "plain", say = "Dove mi aspettano, spero. Una volta finiva. Poi è passato uno che le strade le mangia, e questa non finisce più." } } },
        } },
        { who = "tobia", look = "scared", say = "Eravamo una carovana. È uscito da sotto l'asfalto e ci ha inghiottiti tutti. Sono tornato fuori io, e da allora non mi fermo: chi si ferma, quello se lo mangia." },
        { ask = {
            { "Vieni con me. Ti porto io.", { { who = "tobia", look = "scared", say = "No. Grazie. Sei molto gentile, ma chi è partito con me se l'è mangiato la strada. Con altri passeggeri non voglio averci niente a che fare." } } },
            { "Stai scappando.", { { who = "tobia", look = "scared", say = "Da quello che sta sotto, sì. Dall'appuntamento mai: a quello ci vado di corsa." } } },
        } },
        { who = "tobia", look = "plain", say = "Facciamo che non ci siamo visti. Io salgo, tu resti, e nessuno si fa mangiare. Ho già fatto abbastanza tardi." },
    } :: { any }, function(_: any, whole: boolean)
        if S ~= s or s.does ~= "aspetta" or not whole then return end
        core.storage_set("tobia_parlato", "1")
        s.does, s.dt = "sale", 0
    end)
end
local asked: { [number]: number } = {}
local function waits(s: Chase, near: number, far: number)
    s.laughs -= 0.05
    local n = core.mob_blows(s.tobia)
    if n > s.blows then
        s.blows = n
        laughs(s)
    end
    local x, z = at(s, ASIDE, ALONG)
    core.mob_place(s.tobia, x, Y, z)
    parked(s, false)
    if s.laughs > 0 then told(s, "laugh", "mad") elseif s.looks ~= "" then
        s.looks = ""
        core.mob_act(s.tobia, "")
        V.feel(s.tobia, "plain")
    end
    if T.of(near) then return end
    local px, _, pz = core.player_pos(near)
    if px == nil or pz == nil then return end
    local d = math.sqrt((px - x) ^ 2 + (pz - z) ^ 2)
    if d < 16 then core.mob_face(s.tobia, px, pz) else core.mob_face(s.tobia, s.x, s.z) end
    if s.t < (asked[near] or 0) then return end
    if B.driving[near] then
        if d < 22 then
            asked[near] = s.t + 12
            says(near, "C'è qualcuno accanto al camion. Scendi dal buggy e parlagli.")
        end
    elseif d < 5.5 and far < 40 and s.laughs <= 0 then
        asked[near] = s.t + 4
        speaks(s, near)
    end
end
signs.over(function() return if S and S.does == "aspetta" then S.tobia else 0 end, 1.95, function(): signs.Sign return if gone() then nil else "next" end)
-- Round its side, a hop up to the deck, his seat; the horn; and off.
type Leg = { t: number, x: number, z: number, up: number }
local CLIMB: { Leg } = {
    { t = 0, x = ASIDE, z = ALONG, up = 0 }, { t = 1.7, x = 3.5, z = -2, up = 0 }, { t = 1.95, x = 3.4, z = -2, up = 0 }, { t = 2.55, x = 1.7, z = -2, up = DECK }, { t = 2.75, x = 1.7, z = -2, up = DECK }, { t = 3.7, x = 0, z = -1.2, up = DECK },
}
local function climbs(s: Chase, dt: number, near: number)
    local was = s.dt - dt
    local function now(t: number): boolean return was < t and s.dt >= t end
    local a, b = CLIMB[#CLIMB], CLIMB[#CLIMB]
    for i = 2, #CLIMB do
        if s.dt < CLIMB[i].t then
            a, b = CLIMB[i - 1], CLIMB[i]
            break
        end
    end
    local q = if b.t > a.t then math.clamp((s.dt - a.t) / (b.t - a.t), 0, 1) else 1
    s.tx, s.tf = a.x + (b.x - a.x) * q, a.z + (b.z - a.z) * q
    local up = a.up + (b.up - a.up) * q + (if a.up ~= b.up then math.sin(q * math.pi) * 0.9 else 0)
    local x, z = at(s, s.tx, s.tf)
    core.mob_place(s.tobia, x, Y + up, z)
    local fx, fz = b.x - a.x, b.z - a.z
    if fx * fx + fz * fz > 0.02 then
        local ax, az = at(s, s.tx + fx * 9, s.tf + fz * 9)
        core.mob_face(s.tobia, ax, az)
        told(s, "walk", "plain")
    else
        core.mob_face(s.tobia, x + s.hx * 9, z + s.hz * 9)
        told(s, "", "plain")
    end
    parked(s, s.dt > 3.7)
    if now(3.7) then
        sound("camion_clacson", s.x, s.z)
        for i = -1, 1 do
            local ax, az = at(s, i * 2, -LONG)
            C.burst("polvere", ax, Y, az)
        end
    end
    if s.dt > 4.7 then
        says(near, "Tobia: «Non seguirmi! Chi mi segue finisce mangiato, ed è spiacevole!»")
        s.does, s.dt, s.t, s.v, s.looks, s.tx, s.tf = "gira", 0, 0, 0, "", 0, -1.2
        for i = -1, 1 do
            local ax, az = at(s, i * 2, -LONG)
            C.burst("polvere", ax, Y, az)
        end
    end
end
-- Up the road by himself. He takes it easy as long as somebody is after him and has not come up yet.
local function rounds(s: Chase, dt: number, far: number): ()
    local top = if next(B.driving) then 12 else 17
    s.v += math.clamp(top - s.v, -6 * dt, 4.5 * dt)
    s.lat += math.clamp(-s.lat, -2 * dt, 2 * dt)
    s.z += s.v * s.hz * dt
    stands(s)
    if not shown(s, far) then return end
    for p in B.driving do
        local x, _, z = core.player_pos(p)
        if x and z and s.t > 2.5 and (x - s.x) ^ 2 + (z - s.z) ^ 2 < 60 * 60 then return pursued(s, p, harpoons() + 1) end
    end
    for _, p in core.players() do
        local x, _, z = core.player_pos(p)
        if x == nil or z == nil or B.driving[p] or s.t < (safe[p] or 0) then continue end
        local a, f = about(s, x, z)
        if math.abs(f) < LONG + 0.8 and math.abs(a) < HALF + 0.6 and s.v > 4 then
            safe[p] = s.t + 1.5
            local o = if a > 0 then 1 else -1
            throw(p, -s.hz * o * 11, s.hx * o * 11)
            core.damage(p, 2)
            sound("lamiera_urto", x, z)
        end
    end
    s.laughs -= dt
    local n = core.mob_blows(s.tobia)
    if n > s.blows then
        s.blows = n
        laughs(s)
    end
    if s.laughs > 0 then told(s, "laugh", "mad") else told(s, "", "plain") end
    local x, z = at(s, s.tx, s.tf)
    core.mob_place(s.tobia, x, Y + DECK, z)
    core.mob_face(s.tobia, x + s.hx * 9, z + s.hz * 9)
    core.sound_loop_move(s.engine, s.x, Y + 2, s.z)
    core.sound_loop_pitch(s.engine, 0.75 + s.v / 50)
    core.net.send(0, string.format("camion\t%d\t%.4f\t%.3f\t%.3f\t%.1f\t4\t%d", s.tobia, math.atan2(-s.hx, -s.hz), s.tx, s.tf, s.v, harpoons()))
end
-- With nobody after him.
local function idles(s: Chase, dt: number): ()
    s.t += dt
    s.dt += dt
    local near, far = 0, math.huge
    for _, p in core.players() do
        local x, _, z = core.player_pos(p)
        if x == nil or z == nil then continue end
        local d = math.sqrt((x - s.x) ^ 2 + (z - s.z) ^ 2)
        if d < far then near, far = p, d end
    end
    if far > (if s.does == "gira" then 290 else 430) then return ends(s, 1) end
    if s.does == "gira" then return rounds(s, dt, far) end
    if not shown(s, far) then return end
    if s.does == "aspetta" then waits(s, near, far) else climbs(s, dt, near) end
end
table.insert(W.used, function(p: number, id: number): boolean
    local s = S
    if s == nil or id == 0 or id ~= s.tobia or s.does ~= "aspetta" then return false end
    if not T.of(p) and B.driving[p] == nil then speaks(s, p) end
    return true
end)

B.held = function(p: number): boolean return S ~= nil and S.does == "traina" and S.p == p end
table.insert(H.first, fires)
table.insert(W.steps, function(dt: number)
    local s = S
    if s then
        if s.p == 0 then idles(s, dt) else moves(s, dt) end
        return
    end
    again -= dt
    if again > 0 then return end
    again = 0.5
    if caught() then
        C.thing("relitto", "wasteland:camion", L.RELITTO.x, Y - 0.35, L.RELITTO.z, 0.12, 0, 0.09)
        return
    end
    C.drop("relitto")
    for _, p in core.players() do
        local x, _, z = core.player_pos(p)
        if x == nil or z == nil or math.abs(x - L.road(z // 1)) > 60 then continue end
        if not gone() then
            -- First he is met at the weighbridge (pesa.luau): he still has to find himself a wheel.
            if core.storage_get("pesa") ~= "fine" then
                if B.driving[p] and z > L.OPEN + 20 and not sent[p] then
                    sent[p] = true
                    core.notice(p, "La strada larga è vuota. Prima della chiesetta, alla pesa dei camion, c'è qualcuno che cerca una ruota.")
                end
                continue
            end
            if math.abs(z - WAITS) < 330 then
                comes(WAITS, "aspetta")
                return
            end
        elseif B.driving[p] and z > L.OPEN + 25 then
            -- On ahead, in the storm, past where the lane of the race track goes off.
            comes(math.max(z + 150, L.RING.z + 110), "gira")
            return
        end
    end
end)
-- For trying it: in the buggy, on the wide road, at that harpoon; 4, with him already on the rope.
function M.tries(p: number, ring: number)
    if S then ends(S, 0) end
    core.storage_set("tobia_preso", "")
    core.storage_set("tobia", "")
    core.storage_set("tobia_parlato", "1")
    core.storage_set("arpioni", tostring(math.min(ring, 3) - 1))
    B.gives()
    local z = L.OPEN + 60
    if B.driving[p] == nil then B.gets_in(p, { x = L.road(z), y = Y, z = z, yaw = math.pi }) else core.player_place(p, L.road(z), Y + 0.2, z, 0, 0, 1) end
    again = 0
    M.pending = { p = p, ring = ring, t = 0.4 }
end
-- And from before he has gone: a little before him, with the buggy beside.
function M.again(p: number)
    if S then ends(S, 0) end
    for _, k in { "tobia_preso", "tobia", "tobia_visto", "tobia_parlato", "arpioni" } do core.storage_set(k, "") end
    core.storage_set("pesa", "fine")
    B.gives()
    if B.driving[p] then B.gets_out(p) end
    local z = WAITS - 26
    B.leaves(p, L.road(z) - 4, Y, z - 2, math.pi)
    core.player_place(p, L.road(z), Y, z, 0, 0, 1)
    again = 0
end
M.pending = nil :: { p: number, ring: number, t: number }?
table.insert(W.steps, function(dt: number)
    local w = M.pending
    if w == nil then return end
    w.t -= dt
    if w.t > 0 then
        again = 1
        return
    end
    M.pending = nil
    local s = comes(L.OPEN + 60 + 46, "gira")
    if s == nil or not shown(s, 46) then return end
    pursued(s, w.p, math.min(w.ring, 3))
    if w.ring > 3 then drags(s) end
end)
return M
