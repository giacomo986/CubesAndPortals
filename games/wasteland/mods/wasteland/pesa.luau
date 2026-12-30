--!strict
-- The weighbridge: where Tobia is first met, before the chase
-- (inseguimento.luau), and where what happens to him is seen whole. He says
-- no name, and looks for a spare wheel. Then:
--
--   1 a raider clubs him from behind: he laughs, and there is one more of him
--   2 six raiders and more want more of him, and strike him, not the player. Every
--     blow, the player's too, is one more, who goes for whoever is there, the
--     player or a raider; and one notch more of his laugh. The notches go down by themselves
--     Among them one with a flamethrower: as long as it burns there is one
--     more of him every fifth of a second, and it goes up with whoever has it
--   3 at five the copies climb on each other's shoulders, with him sat on top
--     laughing: more than six metres of him (colosso.luau draws it). It is brought down
--     by its feet, three times, and each time it loses a piece
--
-- He himself cannot be hurt. Then he gets up, does his tie, says he is sorry
-- and goes, seeing his wheel along the road. Whoever falls begins again from
-- where they had got.
--
-- `pesa` is what is kept: "1" the raiders, "2" the giant, "fine".
local L = require("./layout")
local W = require("./banda")
local C = require("./cose")
local T = require("./talk")
local F = require("./faces")
local V = require("./volti")
local B = require("./buggy")
local signs = require("./segni")
local M = {}

local P, Y = L.PLACES.pesa, L.G + 1
local X, Z = P.x + 0.5, P.z + 0.5
local ROOM = 13                          -- how far from the plate its people go
local WHOLE = 1000
local function kind(name: string, file: string, speed: number)
    core.register_mob("wasteland:" .. name, core.register_model("wasteland:" .. name, file), WHOLE, speed, "worker", 0, 1, 1, "", 1, nil, false, nil, false, "mod:never")
end
kind("devoto", "moltiplicato.gltf", 3.4)
core.register_item("wasteland:lanciafiamme", 1)
core.register_model("wasteland:lanciafiamme_held", "lanciafiamme_held.gltf")
kind("copia_t", "tobia.gltf", 2.2)

type Raider = { b: W.Body, a: number, next: number, dead: boolean, fx: number, fz: number, safe: number, fire: boolean, way: number, key: string }
type Copy = { b: W.Body, life: number, tx: number, tz: number, fx: number, fz: number, key: string, foot: boolean, wants: boolean, one: boolean, out: number }
type Giant = { x: number, z: number, a: number, does: string, t: number, ph: number, hp: number, whole: number, stage: number, feet: { Copy }, lift: { number }, which: number, tx: number, tz: number, wave: number, last: string, hits: { [number]: boolean } }
type Scene = {
    phase: string, t: number, p: number, tobia: number, look: string, yaw: number, blows: number, struck: number, laugh: number, given: number,
    raiders: { Raider }, copies: { Copy }, left: number, giant: Giant?, wheel: number, x: number, z: number, cried: { [string]: boolean }, alone: number, more: number,
}
local S: Scene? = nil
local made, again = 0, 0.0

local function over(): boolean
    return core.storage_get("pesa") == "fine" or core.storage_get("tobia_parlato") == "1" or core.storage_get("tobia_preso") == "1"
end
M.over = over
-- And at the station, while Pepe and Bruno are there (mods/miccia).
local function visited(x: number, z: number): boolean
    if (x - L.PLACES.pump.x) ^ 2 + (z - L.PLACES.pump.z) ^ 2 > 40 * 40 then return false end
    for _, id in core.mob_ids(L.PLACES.pump.x, L.G + 1, L.PLACES.pump.z, 24, true) do if core.mob_kind(id) == "miccia:pepe" then return true end end
    return false
end
W.visited = visited
W.quiet = function(x: number, z: number): boolean
    return (S ~= nil or not over()) and (x - P.x) ^ 2 + (z - P.z) ^ 2 < 46 * 46 or visited(x, z)
end

local function sound(name: string, x: number, z: number, up: number?) core.play_sound("wasteland:" .. name, x, Y + (up or 1.3), z) end
local function near(s: Scene): { number }
    local out = {}
    for _, p in core.players() do
        local x, _, z = core.player_pos(p)
        if x and z and (x - X) ^ 2 + (z - Z) ^ 2 < 48 * 48 then table.insert(out, p) end
    end
    return out
end
local function cries(s: Scene, text: string) for _, p in near(s) do core.net.send(p, "grida\t" .. text) end end
local function once(s: Scene, what: string, text: string)
    if s.cried[what] then return end
    s.cried[what] = true
    cries(s, text)
end
local function phase(s: Scene, what: string) s.phase, s.t = what, 0 end
local function does(s: Scene, clip: string, look: string)
    if s.tobia == 0 or s.look == clip .. look then return end
    s.look = clip .. look
    core.mob_act(s.tobia, clip, "")
    V.feel(s.tobia, look)
end
local function lamps(n: number)
    for i = 1, 5 do
        if i <= n then C.light("pesa_lume" .. i, C.at(P.x + 12.7, L.G + 8.5, P.z - 5.5 + i * 2), if n >= 5 then 1.5 else 1.05, 255, if n >= 5 then 70 else 170, 60) else C.drop("pesa_lume" .. i) end
    end
end

-- ------------------------------------------------ those who come out of him
local function comes(s: Scene, x: number, z: number, fx: number, fz: number, foot: boolean?): Copy?
    local b = W.spawn("copia_t", x, Y, z, if foot then 999 else 6)
    if b == nil then return nil end
    made += 1
    V.new(b.id, "tobia", "mad")
    local c: Copy = { b = b, life = 16, tx = x, tz = z, fx = fx, fz = fz, key = "pesa_c" .. made, foot = foot == true, wants = made % 2 == 0, one = false, out = 2.4 }
    if not foot then
        W.does(b, "esce", "copia_esce")
        table.insert(s.copies, c)
    end
    return c
end
local function goes(c: Copy, quiet: boolean?)
    local x, y, z = core.mob_pos(c.b.id)
    if x and y and z then
        C.burst("polvere", x, y, z)
        -- Of a crowd that goes all at once, one in three.
        if quiet ~= true or c.b.id % 3 == 0 then C.burst("anima", x, y, z) end
    end
    C.drop(c.key)
    W.gone(c.b)
end
local function alive(s: Scene): number return #s.copies end

-- How many of him there may be, besides him.
local CROWD = 20
local function bursts(s: Scene, n: number, out: number, lit: boolean)
    for _ = 1, n do
        if alive(s) >= CROWD then return end
        local a = made * 2.4 + math.random()
        local c = comes(s, s.x + math.cos(a) * 0.9, s.z + math.sin(a) * 0.9, math.cos(a), math.sin(a))
        if c == nil then continue end
        c.out = out * (0.7 + math.random() * 0.6)
        if lit then core.net.send(0, `accesa\t{c.b.id}\t7`) end
    end
end
-- Burnt: he laughs all through it, and they come out alight.
local function burns(s: Scene, n: number)
    s.given += 0.25 * n
    s.laugh = math.min(4.9, s.laugh + 0.16 * n)
    if s.struck <= 0.2 then
        s.struck, s.look = 1.0, ""
        core.mob_act(s.tobia, "", "")
        does(s, "pesa_colpito", "mad")
        sound("tobia_ride", s.x, s.z, 1.6)
    end
    bursts(s, n, 4.5, true)
end
-- He is struck: thrown, he laughs, and there are more of him; the harder he laughs, the more.
local function strikes(s: Scene, fx: number, fz: number)
    s.struck, s.given = 1.0, s.given + 1
    s.laugh = math.min(5, s.laugh + 1)
    s.look = ""
    core.mob_act(s.tobia, "", "")
    does(s, "pesa_colpito", "mad")
    sound("tobia_ride", s.x, s.z, 1.6)
    sound("lamiera_urto", s.x, s.z)
    C.burst("lampo", 0, 0, 0, s.tobia, 1.4)
    bursts(s, if s.laugh > 2.5 then 3 else 2, 3, false)
end

local function to_player(x: number, z: number): (number, number, number, number, number)
    local p, _ = W.nearest(x, Y, z)
    local px, py, pz = core.player_pos(p)
    if px == nil or py == nil or pz == nil then return 0, 0, 1, 99, 0 end
    local d = math.max(math.sqrt((px - x) ^ 2 + (pz - z) ^ 2), 0.05)
    return p, (px - x) / d, (pz - z) / d, d, py
end
local function kept(x: number, z: number): (number, number)
    local d = math.sqrt((x - X) ^ 2 + (z - Z) ^ 2)
    if d > ROOM then return X + (x - X) / d * ROOM, Z + (z - Z) / d * ROOM end
    return x, z
end
-- Whoever stands that near a place takes it: a raider too, thrown back and forgetting for a while who he was after. `theirs`:
-- meant for a raider, and only they do; so the red on the ground is always for the player, with twenty of them about.
local function lands(x: number, z: number, r: number, damage: number, push: number, theirs: boolean?): boolean
    local any = false
    local s = S
    local raiders: { Raider } = if s then s.raiders else {}
    for _, o in raiders do
        local ox, oy, oz = core.mob_pos(o.b.id)
        if ox == nil or oy == nil or oz == nil or o.dead or W.clock < o.safe then continue end
        local d = math.sqrt((ox - x) ^ 2 + (oz - z) ^ 2)
        if d > r + 0.2 then continue end
        o.b.hp -= damage * 1.3
        o.safe = W.clock + 1.4
        o.fx, o.fz = (ox - x) / math.max(d, 0.1), (oz - z) / math.max(d, 0.1)
        -- The one with the tank on him is heavier: he does not leave off.
        if not o.fire then W.does(o.b, "barcolla", "jump_loop") end
        sound("moltiplicato_hurt", ox, oz)
        C.burst("scoppio", ox, oy + 1, oz, 0.7)
        any = true
    end
    if theirs then return any end
    for _, p in core.players() do
        local px, py, pz = core.player_pos(p)
        if px == nil or py == nil or pz == nil then continue end
        local d = math.sqrt((px - x) ^ 2 + (pz - z) ^ 2)
        if d < r + 0.25 and math.abs(py - Y) < 2.2 then any = W.reaches(p, damage, (px - x) / math.max(d, 0.1), (pz - z) / math.max(d, 0.1), push) or any end
    end
    return any
end

-- Who a copy goes for: every other one a raider, as long as there are any; and anybody, a raider he bumps into.
-- The player, or 0 and there is a raider; which way, and how far.
local function prey(s: Scene, c: Copy, x: number, z: number): (number, number, number, number, boolean)
    local best, fx, fz = math.huge, 0, 0
    for _, o in s.raiders do
        local ox, _, oz = core.mob_pos(o.b.id)
        if ox == nil or oz == nil or o.dead then continue end
        local d = math.max(math.sqrt((ox - x) ^ 2 + (oz - z) ^ 2), 0.05)
        if d < best then best, fx, fz = d, (ox - x) / d, (oz - z) / d end
    end
    if best < (if c.wants then 14 else 1.2) then return 0, fx, fz, best, true end
    local p, ax, az, far = to_player(x, z)
    return p, ax, az, far, false
end
-- How many are about to strike a raider: they take turns, too.
local function busy(s: Scene): number
    local n = 0
    for _, c in s.copies do if c.one and (c.b.does == "abbraccia" or c.b.does == "salta") then n += 1 end end
    return n
end
local function copy_moves(s: Scene, c: Copy, dt: number): boolean
    local b = c.b
    local x, y, z = core.mob_pos(b.id)
    if x == nil or y == nil or z == nil or W.bodies[b.id] == nil then
        C.drop(c.key)
        return false
    end
    c.life -= dt
    b.hp -= W.blows(b)
    if b.hp <= 0 then
        sound("tobia_ride", x, z)
        goes(c)
        return false
    end
    if b.towed then return true end
    if c.life <= 0 and b.does ~= "salta" then
        goes(c)
        return false
    end
    local p, fx, fz, far, one = prey(s, c, x, z)
    if s.phase == "raduno" and b.does == "cammina" then
        -- All to him, at a run.
        local dx, dz = s.x - x, s.z - z
        far = math.max(math.sqrt(dx * dx + dz * dz), 0.05)
        fx, fz = dx / far, dz / far
        if far > 1.3 then x, z = x + fx * 3.4 * dt, z + fz * 3.4 * dt end
    end
    if b.does == "esce" then
        if b.t < 0.6 then x, z = x + c.fx * dt * c.out, z + c.fz * dt * c.out end
        if b.t > 1.08 then W.does(b, "cammina", "copia_cammina") end
    elseif b.does == "cammina" then
        c.fx, c.fz = fx, fz
        if far > 1.3 then x, z = x + fx * 2.3 * dt, z + fz * 2.3 * dt end
        if (p ~= 0 or one) and s.phase ~= "raduno" and b.t > 0.7 and (if one then far < 9 and busy(s) < 4 else W.may(p, x, z)) then
            c.one = one
            if far < 2.3 then
                if not one then W.takes(p, 1) end
                W.does(b, "abbraccia", "copia_abbraccia")
                W.glint(b, 1.7)
                sound("moltiplicato_say", x, z)
                c.tx, c.tz = x + fx * 1.1, z + fz * 1.1
            elseif far > 4.5 and far < 9 and b.hits == 0 and math.random() < 0.4 then
                if not one then W.takes(p, 1.4) end
                W.does(b, "salta", "bug_salta")
                W.glint(b, 1.7)
                c.tx, c.tz = kept(x + fx * far, z + fz * far)
                c.fx, c.fz = x, z                       -- from where
            else b.t = 0.3 end
        end
    elseif b.does == "abbraccia" then
        if not c.one then C.ring(c.key, c.tx, Y, c.tz, 1.7, b.t > 0.75) end
        if b.t > 0.8 and b.t - dt <= 0.8 then
            if lands(c.tx, c.tz, 1.7, if c.one then 2 else 1, 4, c.one) then sound("tobia_ride", x, z) end
            C.drop(c.key)
        end
        if b.t > 1.22 then W.does(b, "resta", "idle") end
    elseif b.does == "salta" then
        if not c.one then C.ring(c.key, c.tx, Y, c.tz, 1.9, b.t > 1) end
        local q = math.clamp((b.t - 0.42) / 0.66, 0, 1)
        x, z, y = c.fx + (c.tx - c.fx) * q, c.fz + (c.tz - c.fz) * q, Y + math.sin(q * math.pi) * 2.6
        if q >= 1 then
            C.drop(c.key)
            C.burst("onda", c.tx, Y, c.tz, 6, 2.2)
            C.burst("polvere", c.tx, Y, c.tz)
            sound("lamiera_urto", c.tx, c.tz)
            lands(c.tx, c.tz, 1.9, if c.one then 3 else 2, 6, c.one)
            c.fx, c.fz = fx, fz
            W.does(b, "resta", "idle")
        end
    elseif b.t > 1.3 then W.does(b, "cammina", "copia_cammina") end
    if b.does ~= "salta" then
        y = W.settle(x, y, z, dt)
        -- Not one in the other.
        for _, o in s.copies do
            local ox, _, oz = core.mob_pos(o.b.id)
            if o == c or ox == nil or oz == nil then continue end
            local d = (ox - x) ^ 2 + (oz - z) ^ 2
            if d < 0.7 and d > 0.001 then x, z = x + (x - ox) * dt * 3, z + (z - oz) * dt * 3 end
        end
        x, z = kept(x, z)
    end
    core.mob_place(b.id, x, y, z)
    if b.does == "salta" then core.mob_face(b.id, c.tx, c.tz) elseif b.does ~= "abbraccia" then core.mob_face(b.id, x + c.fx * 5, z + c.fz * 5) end
    return true
end
table.insert(W.prey, function(offer)
    local s = S
    if s == nil then return end
    for _, c in s.copies do
        if c.b.towed then continue end
        offer(c.b.id, 0.9, function()
            C.drop(c.key)
            return W.caught(c.b, 7, function() W.does(c.b, "resta", "idle") end)
        end)
    end
end)

-- ------------------------------------------------ the raiders, who want more of him
local function raider(s: Scene, a: number, far: number, fire: boolean?): Raider?
    local x, z = X + math.cos(a) * far, Z + math.sin(a) * far
    local b = W.spawn("devoto", x, Y, z, if fire then 36 else 24)
    if b == nil then return nil end
    b.held = "wasteland:" .. (if fire then "lanciafiamme" else ({ "giratubi", "piede" })[#s.raiders % 2 + 1])
    W.does(b, "corre", "run")
    local r: Raider = { b = b, a = a, next = 0, dead = false, fx = 0, fz = 0, safe = 0, fire = fire == true, way = 0, key = "pesa_f" .. b.id }
    table.insert(s.raiders, r)
    sound("moltiplicato_say", x, z)
    return r
end
-- The one with the flamethrower: he keeps off, takes aim, and burns all there is that way. Brought down, his tank goes up.
local BURNS, REACH = 2.6, 8.5
local function flamer_moves(s: Scene, r: Raider, x: number, y: number, z: number, dt: number): boolean
    local b = r.b
    local dx, dz = s.x - x, s.z - z
    local d = math.max(math.sqrt(dx * dx + dz * dz), 0.05)
    local to = math.atan2(dz, dx)
    local function flame(on: number) core.net.send(0, string.format("fiamma\t%d\t%d\t%.3f", b.id, on, r.way)) end
    if b.hp <= 0 and not r.dead then
        r.dead = true
        C.drop(r.key)
        flame(0)
        W.does(b, "scoppia", "brucia")
        core.net.send(0, `accesa\t{b.id}\t1.2`)
        sound("spurgo_conato", x, z)
        W.beaten(W.nearest(x, y, z), x, y, z)
    end
    if b.does == "scoppia" then
        C.ring(r.key, x, Y, z, 3.1, b.t > 0.95)
        if b.t < 1.1 then return true end
        C.drop(r.key)
        for i = 1, 4 do C.burst("fiammata", x + math.cos(i * 1.6) * 1.3, y, z + math.sin(i * 1.6) * 1.3, 1.6) end
        C.burst("scoppio", x, y + 1, z, 2)
        C.burst("onda", x, y, z, 10, 5)
        sound("spurgo_fuoco", x, z)
        sound("lamiera_urto", x, z)
        r.b.does = "scoppiato"
        lands(x, z, 3.1, 4, 10)
        if d < 7 and (s.phase == "coro" or s.phase == "primo") then
            burns(s, 5)
            if s.left == 0 and #s.raiders == 1 then s.laugh = 5 end
        end
        W.falls(b)
        return false
    end
    if s.phase == "raduno" then return true end
    if b.does == "corre" then
        if d > 4.8 then x, z = x + dx / d * 4 * dt, z + dz / d * 4 * dt else
            r.way = to
            W.does(b, "mira", "fiamma")
            W.glint(b)
            sound("tamburo_clic", x, z)
        end
    elseif b.does == "mira" then
        r.way = to
        flame(1)
        C.lane(r.key, b.id, b.id, r.way, REACH, 2.6)
        if b.t > 1.1 then
            b.does, b.t, r.next = "brucia", 0, 0
            sound("verme_fiamma", x, z)
        end
    elseif b.does == "brucia" then
        r.way = to + math.sin(b.t * 2.6) * 0.16
        flame(2)
        C.lane(r.key, b.id, b.id, r.way, REACH, 2.6)
        if b.t % 0.85 < dt then sound("spurgo_fuoco", x, z) end
        if b.t > 0.35 and r.next <= 0 then
            r.next = 0.2
            burns(s, 1)
        end
        for _, p in core.players() do
            local px, py, pz = core.player_pos(p)
            if px == nil or py == nil or pz == nil or b.t < 0.3 then continue end
            local ox, oz = px - x, pz - z
            local ahead, side = ox * math.cos(r.way) + oz * math.sin(r.way), math.abs(oz * math.cos(r.way) - ox * math.sin(r.way))
            if ahead > 0.2 and ahead < math.min(REACH, 1 + b.t * 14) and side < 0.55 + ahead * 0.11 and math.abs(py - Y) < 2 then W.reaches(p, 2, math.cos(r.way), math.sin(r.way), 3) end
        end
        if b.t > BURNS then
            C.drop(r.key)
            flame(0)
            W.does(b, "riprende", "idle")
        end
    elseif b.t > 2.6 then W.does(b, "corre", "run") end
    y = W.settle(x, y, z, dt)
    core.mob_place(b.id, x, y, z)
    core.mob_face(b.id, x + math.cos(if b.does == "brucia" then r.way else to) * 9, z + math.sin(if b.does == "brucia" then r.way else to) * 9)
    return true
end
local function raider_moves(s: Scene, r: Raider, dt: number): boolean
    local b = r.b
    local x, y, z = core.mob_pos(b.id)
    if x == nil or y == nil or z == nil or W.bodies[b.id] == nil then return false end
    b.hp -= W.blows(b)
    r.next -= dt
    if r.fire then return flamer_moves(s, r, x, y, z, dt) end
    local dx, dz = s.x - x, s.z - z
    local d = math.max(math.sqrt(dx * dx + dz * dz), 0.05)
    local last = s.phase == "coro" and s.left == 0 and #s.raiders == 1
    if b.hp <= 0 and not r.dead then
        r.dead = true
        local p = W.nearest(x, y, z)
        W.beaten(p, x, y, z)
        if not last then
            W.falls(b)
            return false
        end
        -- The last of them, with what is left of him, throws what he had in his hand.
        W.does(b, "getta", "attack")
        cries(s, "L'ultimo predone: «E allora tienitela, la risata!»")
    end
    if b.does == "getta" then
        if b.t > 0.4 and b.t - dt <= 0.4 then
            b.held = ""
            core.mob_act(b.id, "idle", "")
            sound("camion_getta", x, z)
        end
        if b.t > 0.4 then
            local q = math.min(1, (b.t - 0.4) / 0.5)
            C.thing("pesa_tubo", "wasteland:giratubi_held", x + dx * q, Y + 1.3 + math.sin(q * math.pi) * 1.2, z + dz * q, b.t * 3, b.t * 19, 0, 1)
            if q >= 1 then
                C.drop("pesa_tubo")
                strikes(s, dx / d, dz / d)
                s.laugh = 5
                W.falls(b)
                return false
            end
        end
        return true
    end
    if b.does == "barcolla" then
        if b.t < 0.3 then x, z = kept(x + r.fx * 5 * dt, z + r.fz * 5 * dt) end
        if b.t > 0.75 then
            r.next = math.max(r.next, 0.6)
            W.does(b, "corre", "run")
        end
    elseif b.does == "corre" then
        if d > 1.35 then x, z = x + dx / d * 5.2 * dt, z + dz / d * 5.2 * dt else W.does(b, "sta", "idle") end
    elseif b.does == "sta" then
        if d > 2 then W.does(b, "corre", "run") elseif r.next <= 0 and s.struck <= 0 and s.phase ~= "raduno" then
            W.does(b, "colpisce", "attack")
            W.glint(b)
        end
    elseif b.does == "colpisce" then
        if b.t > 0.42 and b.t - dt <= 0.42 then strikes(s, dx / d, dz / d) end
        if b.t > 0.8 then
            r.next = 4.2
            W.does(b, "sta", "idle")
        end
    end
    y = W.settle(x, y, z, dt)
    core.mob_place(b.id, x, y, z)
    core.mob_face(b.id, s.x, s.z)
    return true
end

-- ------------------------------------------------ all of them, one on the other
local WIDE = 1.05
local function giant(s: Scene)
    local p, fx, fz = to_player(X, Z)
    if s.tobia ~= 0 then core.mob_remove(s.tobia) end
    s.tobia, s.look = 0, ""
    for _, c in s.copies do goes(c, true) end
    s.copies = {}
    -- The more he was struck, the more of him there is.
    local whole = math.clamp(22 + s.given, 26, 36)
    local g: Giant = { x = X, z = Z, a = math.atan2(-fx, -fz), does = "nasce", t = 0, ph = 0, hp = whole, whole = whole, stage = 0, feet = {}, lift = { 0, 0 }, which = 1, tx = 0, tz = 0, wave = 0, last = "", hits = {} }
    for i = 1, 2 do
        local c = comes(s, X, Z, 0, 1, true)
        if c then
            W.act(c.b, "gig_catena")
            table.insert(g.feet, c)
        end
    end
    s.giant = g
    phase(s, "gigante")
    core.storage_set("pesa", "2")
    lamps(5)
    sound("tobia_ride", X, Z, 5)
    sound("verme_ruggito", X, Z, 3)
    for _, q in near(s) do core.net.send(q, "titolo\tUn signore elegante, tutti quanti") end
    cries(s, "Lui è in cima, e ride. Non è lui che va colpito: sono i piedi.")
    if p ~= 0 then W.takes(p, 2.5) end
end
local function now(g: Giant, what: string) g.does, g.t = what, 0 end
local function falls_down(s: Scene, g: Giant)
    for _, c in g.feet do goes(c) end
    g.feet = {}
    C.drop("pesa_gig")
    now(g, "crolla")
    sound("tobia_ride", g.x, g.z, 3)
    sound("lamiera_urto", g.x, g.z)
end
local function giant_moves(s: Scene, g: Giant, dt: number)
    g.t += dt
    local p, fx, fz, far = to_player(g.x, g.z)
    local want = math.atan2(-fx, -fz)
    local took = 0
    for _, c in g.feet do took += W.blows(c.b) end
    if g.does ~= "nasce" and g.does ~= "cede" and g.does ~= "crolla" and took > 0 then
        g.hp -= took
        if g.hp <= 0 then
            g.stage += 1
            g.hp = g.whole
            C.drop("pesa_gig")
            sound("tobia_ride", g.x, g.z, 5)
            sound("resa", g.x, g.z, 3)
            if g.stage >= 3 then falls_down(s, g) else
                now(g, "cede")
                -- What comes off it is on its feet again soon.
                for i = 1, 4 do
                    local x, z = kept(g.x + math.cos(i * 1.57) * 2.6, g.z + math.sin(i * 1.57) * 2.6)
                    local c = comes(s, x, z, math.cos(i * 1.57), math.sin(i * 1.57))
                    if c then c.out = 3.5 end
                end
                for _, q in near(s) do core.heal(q, 4) end
                cries(s, if g.stage == 1 then "Ha perso un braccio! E adesso ride più forte: salta l'onda." else "Ne mancano ancora, e si sta aprendo. Un'altra volta!")
            end
        end
    end
    local ax, az = -math.sin(g.a), -math.cos(g.a)
    if g.does == "nasce" then
        if g.t > 3 then now(g, "cammina") end
    elseif g.does == "cede" then
        if g.t > 3 then now(g, "cammina") end
    elseif g.does == "cammina" then
        g.a = W.turn(g.a, want, dt * 1.1)
        local goes_on = far > 2.6 and math.cos(g.a - want) > 0.4
        if goes_on then
            g.x, g.z = g.x + ax * 1.25 * dt, g.z + az * 1.25 * dt
            local was = g.ph
            g.ph += dt * 2.6
            if was // math.pi ~= g.ph // math.pi then sound("lamiera_urto", g.x, g.z, 0.2) end
        end
        if g.t > (if g.stage == 2 then 1.1 else 1.6) and p ~= 0 and far < 16 and math.cos(g.a - want) > 0.6 then
            -- Never the same one twice.
            local can = {}
            if far < 4.6 then can = { "pestone", "manata" } else can = { "lancio", "pestone" } end
            if g.stage > 0 then table.insert(can, "risata") end
            if alive(s) >= 6 then
                local i = table.find(can, "lancio")
                if i then table.remove(can, i) end
            end
            local i = table.find(can, g.last)
            if i and #can > 1 then table.remove(can, i) end
            local what = can[math.random(#can)]
            g.last = what
            now(g, what)
            table.clear(g.hits)
            local rx, rz = math.cos(g.a), -math.sin(g.a)
            local side = fx * rx + fz * rz
            g.which = if side > 0 then 2 else 1
            local d = if what == "pestone" then math.clamp(far, 1.5, 4.2) elseif what == "manata" then 2.7 else far
            g.tx, g.tz = g.x + fx * d, g.z + fz * d
            W.takes(p, 1.8)
            sound(if what == "risata" then "tobia_ride" else "moltiplicato_say", g.x, g.z, 5)
        end
    elseif g.does == "pestone" then
        C.ring("pesa_gig", g.tx, Y, g.tz, 2.7, g.t > 1.15)
        if g.t > 1.25 and g.t - dt <= 1.25 then
            C.burst("onda", g.tx, Y, g.tz, 9, 4)
            C.burst("polvere", g.tx, Y, g.tz)
            C.burst("scoppio", g.tx, Y + 0.3, g.tz, 2)
            sound("lamiera_urto", g.tx, g.tz, 0.2)
            lands(g.tx, g.tz, 2.7, 4, 8)
        end
        if g.t > 1.45 then C.drop("pesa_gig") end
        if g.t > 2.5 then now(g, "cammina") end          -- stood there a while: the time to strike
    elseif g.does == "manata" then
        C.ring("pesa_gig", g.tx, Y, g.tz, 3.1, g.t > 1.15)
        if g.t > 1.3 and g.t - dt <= 1.3 then
            lands(g.tx, g.tz, 3.1, 3, 11)
            C.burst("polvere", g.tx, Y, g.tz)
            sound("camion_getta", g.tx, g.tz)
        end
        if g.t > 1.6 then C.drop("pesa_gig") end
        if g.t > 2.5 then now(g, "cammina") end
    elseif g.does == "lancio" then
        C.ring("pesa_gig", g.tx, Y, g.tz, 2, g.t > 1.7)
        if g.t > 1.9 and g.t - dt <= 1.9 then
            C.drop("pesa_gig")
            C.burst("onda", g.tx, Y, g.tz, 7, 2.6)
            C.burst("polvere", g.tx, Y, g.tz)
            sound("lamiera_urto", g.tx, g.tz)
            lands(g.tx, g.tz, 2, 3, 6)
            -- And that one gets up.
            local x, z = kept(g.tx, g.tz)
            comes(s, x, z, 0, 0)
        end
        if g.t > 2.3 then now(g, "cammina") end
    elseif g.does == "risata" then
        if g.t > 1.1 then
            if g.t - dt <= 1.1 then
                g.wave = 0
                C.burst("onda", g.x, Y, g.z, 7.5, 13)
                sound("tobia_ride", g.x, g.z, 5)
            end
            local was = g.wave
            g.wave += 7.5 * dt
            for _, q in core.players() do
                local x, y, z = core.player_pos(q)
                if x == nil or y == nil or z == nil or g.hits[q] then continue end
                local d = math.sqrt((x - g.x) ^ 2 + (z - g.z) ^ 2)
                if d >= was - 0.3 and d < g.wave + 0.1 and g.wave < 13 and y < Y + 0.45 then
                    g.hits[q] = true
                    W.reaches(q, 2, (x - g.x) / math.max(d, 0.1), (z - g.z) / math.max(d, 0.1), 7)
                end
            end
        end
        if g.t > 3 then now(g, "cammina") end
    elseif g.does == "crolla" then
        if g.t > 0.5 and g.t - dt <= 0.5 then
            for i = 1, 6 do C.burst("polvere", g.x + math.cos(i) * 2.5, Y, g.z + math.sin(i) * 2.5) end
            C.burst("onda", g.x, Y, g.z, 9, 8)
            sound("camion_getta", g.x, g.z)
        end
    end
    g.x, g.z = kept(g.x, g.z)
    -- The two at the bottom are its feet.
    local rx, rz = math.cos(g.a), -math.sin(g.a)
    ax, az = -math.sin(g.a), -math.cos(g.a)
    for i, c in g.feet do
        local o = if i == 1 then -1 else 1
        local ph = g.ph + (if i == 1 then 0 else math.pi)
        local ahead, lift, side = math.cos(ph) * 0.8, math.max(0, -math.sin(ph)) * 0.4, WIDE * o
        if g.does ~= "cammina" then lift, ahead = 0, ahead * 0.4 end
        if g.stage == 2 then side *= 1.15 end
        local x, z = g.x + rx * side + ax * ahead, g.z + rz * side + az * ahead
        if g.does == "pestone" and i == g.which then
            local up = math.clamp(g.t / 0.6, 0, 1) * (1 - math.clamp((g.t - 1.12) / 0.13, 0, 1))
            local to = math.clamp((g.t - 0.35) / 0.8, 0, 1) * (1 - math.clamp((g.t - 1.8) / 0.5, 0, 1))
            -- As far as a leg goes.
            local d = math.sqrt((g.tx - g.x) ^ 2 + (g.tz - g.z) ^ 2)
            local reach = math.min(1, 2.7 / math.max(d, 0.1))
            local tx, tz = g.x + (g.tx - g.x) * reach, g.z + (g.tz - g.z) * reach
            x, z, lift = x + (tx - x) * to, z + (tz - z) * to, up * 1.7
        end
        core.mob_place(c.b.id, x, Y + lift, z)
        core.mob_face(c.b.id, x + ax * 9, z + az * 9)
        W.act(c.b, "gig_catena")
    end
    core.net.send(0, string.format("colosso\t%d\t%d\t%.3f\t%.3f\t%.3f\t%s\t%.2f\t%d\t%.3f\t%.2f\t%.2f\t%.2f", if g.feet[1] then g.feet[1].b.id else 0, if g.feet[2] then g.feet[2].b.id else 0, g.x, g.z, g.a, g.does, g.t, g.stage,
                                   g.hp / g.whole, g.tx, g.tz, g.ph))
end

-- ------------------------------------------------ what is said
local function actor(s: Scene): { [string]: T.Actor }
    return { tobia = { id = s.tobia, name = "Un signore elegante", colour = "255,214,170", voice = "wasteland:mormorio_man", beat = 34, up = 1.6, face = F.new(s.tobia) } }
end
local function meets(s: Scene, p: number)
    phase(s, "parla")
    s.p = p
    local actors = actor(s)
    T.start(p, actors, {
        { who = "tobia", look = "plain", say = "Buonasera. Un passo indietro, se non ti dispiace: la bilancia è permalosa." },
        { who = "tobia", look = "plain", say = "Segna settanta chili. Poi mi distraggo, e ne segna centoquaranta. Dev'essere il vento." },
        { ask = {
            { "Chi sei?", { { who = "tobia", look = "plain", say = "Uno che sta per ripartire. Vado e torno, due ore al massimo. Mi manca solo una ruota." } } },
            { "Che ci fai qui?", { { who = "tobia", look = "plain", say = "Cerco una ruota di scorta. Ne avevo quattro, adesso ne ho tre, e il camion si è fatto una sua opinione." } } },
        } },
        { who = "tobia", look = "scared", say = "Se arriva gente con dei tubi, ti chiedo una cortesia: non lasciare che mi colpiscano." },
        { ask = {
            { "Perché, ti fanno male?", { { who = "tobia", look = "sad", say = "No. Quello è il meno. È che poi non so più dove mettermi." } } },
            { "Quale gente?", { { who = "tobia", look = "sad", say = "Quella che sta correndo qui dietro di me. Non girarti: è maleducazione." } } },
        } },
        { who = "tobia", look = "scared", say = "Ecco. Tieniti le mani in...", run = function()
            if #s.raiders == 0 then
                local x, _, z = core.player_pos(p)
                raider(s, math.atan2(Z - (z or Z + 1), X - (x or X)), 11)
            end
        end },
    } :: { any }, function(_: any, whole: boolean)
        if S ~= s or s.phase ~= "parla" then return end
        if not whole and #s.raiders == 0 then
            phase(s, "aspetta")
            s.alone = 4
            return
        end
        phase(s, "primo")
    end)
end
local function parts(s: Scene, p: number)
    phase(s, "saluta")
    s.p = p
    core.storage_set("pesa", "fine")
    lamps(0)
    for _, q in near(s) do for _ = 1, 3 do W.beaten(q, X, Y, Z) end end
    local actors = actor(s)
    local function leaves()
        if S == s and s.phase == "saluta" then phase(s, "via") end
    end
    if p == 0 or core.player_pos(p) == nil then return leaves() end
    T.start(p, actors, {
        { who = "tobia", look = "sad", say = "È passata. Grazie. Di solito, quando smetto, non è rimasto nessuno a cui chiedere scusa." },
        { ask = {
            { "Che cos'era?", { { who = "tobia", look = "plain", say = "Mi colpiscono, rido, e ne resta uno in più. Loro muoiono, io no. Non ho ancora capito chi ci guadagna." } } },
            { "Eri tu, in cima?", { { who = "tobia", look = "plain", say = "Temo di essere stato io anche in fondo. E in mezzo. Una serata molto affollata." } } },
        } },
        { who = "tobia", look = "sad", say = "I predoni lo sanno. Mi aspettano ai distributori, con i tubi, per diventare di più. Mi hanno corteggiato in modi migliori." },
        { ask = {
            { "Non si può fermare?", { { who = "tobia", look = "sad", say = "Quando rido non sento niente. Chi mi parla, che ora è, chi mi aspetta. Per fermarla bisognerebbe che la sentissi, una voce." } } },
            { "Dove vai, adesso?", { { who = "tobia", look = "plain", say = "Avanti. È la direzione in cui il camion va meglio, con tre ruote. Con quattro, chissà." } } },
        } },
        { who = "tobia", look = "happy", say = "La ruota l'ho trovata: era sotto di me. Ti devo un favore. Spero di non rivederti: chi mi rivede, di solito, ha un tubo in mano." },
    } :: { any }, function(heard: T.Scene)
        leaves()
        for _, q in T.with(heard) do core.notice(q, "Un signore elegante, e tutti gli altri lui. Se n'è andato verso la strada larga, oltre la chiesetta.") end
    end)
end

-- ------------------------------------------------ the whole of it
local function ends(s: Scene, wait: number)
    for _, c in s.copies do
        C.drop(c.key)
        W.gone(c.b)
    end
    for _, r in s.raiders do if W.bodies[r.b.id] then W.gone(r.b) end end
    local g = s.giant
    if g then for _, c in g.feet do W.gone(c.b) end end
    if s.tobia ~= 0 then core.mob_remove(s.tobia) end
    C.clear("pesa_")
    core.net.send(0, "colosso\tvia")
    S, again = nil, wait
end
local function stands(s: Scene): boolean
    if s.tobia ~= 0 and core.mob_pos(s.tobia) == nil then s.tobia = 0 end
    if s.tobia ~= 0 then return true end
    s.tobia = core.spawn_mob("wasteland:tobia", s.x, Y, s.z)
    if s.tobia == 0 then return false end
    core.mob_undying(s.tobia, true)
    V.new(s.tobia, "tobia", "plain")
    s.look, s.blows = "", 0
    return true
end

local function step(s: Scene, dt: number): ()
    s.t += dt
    local here = near(s)
    if #here == 0 then return ends(s, 2) end
    if s.phase ~= "gigante" and not stands(s) then return end
    -- Fallen, or gone: nobody left near the plate.
    local p, far = W.nearest(s.x, Y, s.z)
    s.struck = math.max(0, s.struck - dt)
    if s.phase == "coro" then s.laugh = math.max(0, s.laugh - dt / 7) end
    if s.tobia ~= 0 then
        local n = core.mob_blows(s.tobia)
        if n > s.blows then
            s.blows = n
            if s.struck <= 0.3 and (s.phase == "coro" or s.phase == "aspetta" or s.phase == "primo") then
                local _, fx, fz = to_player(s.x, s.z)
                strikes(s, -fx, -fz)
                once(s, "tu", "Lui: «Anche tu! Ah ah! E ne resta uno in più, ecco!»")
                if s.phase == "aspetta" then s.laugh = 0 end
            end
        end
    end
    for i = #s.copies, 1, -1 do if not copy_moves(s, s.copies[i], dt) then table.remove(s.copies, i) end end
    for i = #s.raiders, 1, -1 do if not raider_moves(s, s.raiders[i], dt) then table.remove(s.raiders, i) end end

    local ph = s.phase
    if ph == "aspetta" then
        s.alone -= dt
        local kept_ = core.storage_get("pesa")
        if s.struck <= 0 then does(s, "", "plain") end
        core.mob_place(s.tobia, s.x, Y, s.z)
        local px, _, pz = core.player_pos(p)
        if px and pz and far < 16 then core.mob_face(s.tobia, px, pz) else core.mob_face(s.tobia, X + 9, Z) end
        if s.alone > 0 or T.of(p) then return end
        if B.driving[p] then
            if far < 22 then
                s.alone = 12
                cries(s, "C'è qualcuno sulla pesa dei camion. Scendi dal buggy.")
            end
        elseif kept_ == "1" and far < 12 then phase(s, "primo")
        elseif kept_ == "2" and far < 12 then
            s.laugh, s.given = 5, math.max(s.given, 6)
            phase(s, "raduno")
        elseif far < 4.6 and s.struck <= 0 then meets(s, p) end
        return
    elseif ph == "parla" then
        does(s, "", "plain")
        core.mob_place(s.tobia, s.x, Y, s.z)
        local px, _, pz = core.player_pos(s.p)
        if px and pz then core.mob_face(s.tobia, px, pz) end
        return
    elseif ph == "primo" then
        -- The first of them, and the first blow.
        if #s.raiders == 0 and s.given == 0 then raider(s, math.random() * 6, 11) end
        if s.given > 0 and s.t > 0.5 then
            core.storage_set("pesa", "1")
            s.left = 5
            phase(s, "coro")
            for _, q in here do
                core.net.send(q, "titolo\tUn signore elegante")
                core.notice(q, "I predoni colpiscono lui per diventare di più. Ferma loro, e non colpire lui: ogni colpo ne fa uno in più.")
            end
            cries(s, "Un predone: «Ancora uno! Dai, ancora uno!»")
        end
    elseif ph == "coro" then
        if s.struck <= 0 then does(s, if s.laugh > 0.4 then "laugh" else "", if s.laugh > 0.4 then "mad" else "scared") end
        if s.left > 0 and (#s.raiders == 0 or #s.raiders < 2 and s.t > 1.5) then
            s.left -= 1
            s.t = 0
            -- As far from who defends him as can be.
            local _, fx, fz = to_player(s.x, s.z)
            local fire = s.left == 3
            raider(s, math.atan2(-fz, -fx) + math.random() * 2 - 1, if fire then 12 else 10, fire)
            if fire then
                cries(s, "Un predone: «Fate largo! Con questo ne facciamo un esercito!»")
                for _, q in here do core.notice(q, "Il lanciafiamme lo moltiplica finché brucia: ferma chi lo porta. Poi allontanati, il serbatoio scoppia.") end
            end
            -- However quick they are to stop them, he is struck a few times.
            if s.left == 0 and s.given < 4 and s.more < 4 then s.left, s.more = 1, s.more + 1 end
            if s.left == 1 then once(s, "due", "Lui: «Scusate. Scusate tutti. Ah ah! Non lo faccio apposta!»") end
        end
        lamps(math.ceil(s.laugh - 0.05))
        if s.laugh >= 3 then once(s, "tre", "La risata sale: cinque luci accese, e succede qualcosa.") end
        if s.laugh >= 5 or #s.raiders == 0 and s.left == 0 then
            s.laugh = 5
            phase(s, "raduno")
            lamps(5)
            for _, r in s.raiders do
                C.drop(r.key)
                core.net.send(0, `fiamma\t{r.b.id}\t0\t0`)
                if W.bodies[r.b.id] then W.falls(r.b) end
            end
            s.raiders = {}
            cries(s, "Lui: «Non... ah ah ah... non ci sto più! Non ci stiamo più!»")
        end
    elseif ph == "raduno" then
        -- All to him.
        lamps(5)
        does(s, "laugh", "mad")
        if s.t // 0.35 ~= (s.t - dt) // 0.35 then
            local a = math.random() * 6.28
            C.burst("anima", X + math.cos(a) * 2, Y, Z + math.sin(a) * 2)
            C.burst("polvere", X + math.cos(a) * 2.4, Y, Z + math.sin(a) * 2.4)
        end
        if s.t // 0.9 ~= (s.t - dt) // 0.9 then sound("tobia_ride", X, Z, 1.6) end
        if s.t > 2 then return giant(s) end
    elseif ph == "gigante" then
        local g = s.giant
        if g == nil then return end
        giant_moves(s, g, dt)
        if g.does == "crolla" and g.t > 2.2 then
            for _, c in s.copies do goes(c, true) end
            s.copies, s.giant, s.laugh = {}, nil, 0
            s.x, s.z = g.x, g.z
            core.net.send(0, "colosso\tvia")
            phase(s, "alza")
            stands(s)
            does(s, "bocca_alza", "sad")
            lamps(0)
        end
        return
    elseif ph == "alza" then
        core.mob_place(s.tobia, s.x, Y, s.z)
        if s.t > 3.5 then
            does(s, "", "sad")
            if s.t > 3.9 then parts(s, p) end
        end
        return
    elseif ph == "saluta" then
        does(s, "", "plain")
        core.mob_place(s.tobia, s.x, Y, s.z)
        local px, _, pz = core.player_pos(s.p)
        if px and pz then core.mob_face(s.tobia, px, pz) end
        if not T.about(s.tobia) and s.t > 1 then phase(s, "via") end
        return
    elseif ph == "via" then
        -- Off, with his wheel: to the road, and up it.
        does(s, "pesa_ruota", "happy")
        local tx, tz = L.road(P.z - 24), P.z - 24
        if s.wheel == 0 then s.wheel = 1 end
        if s.wheel == 1 and math.abs(s.x - L.road(s.z // 1)) < 4 then s.wheel = 2 end
        if s.wheel >= 2 then tx, tz = L.road((s.z + 8) // 1), s.z + 8 else tx, tz = L.road(P.z - 20), P.z - 20 end
        local dx, dz = tx - s.x, tz - s.z
        local d = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
        s.yaw = W.turn(s.yaw, math.atan2(-dx, -dz), dt * 2)
        local ax, az = -math.sin(s.yaw), -math.cos(s.yaw)
        s.x, s.z = s.x + ax * 1.9 * dt, s.z + az * 1.9 * dt
        local y = W.settle(s.x, Y, s.z, 1)
        core.mob_place(s.tobia, s.x, y, s.z)
        core.mob_face(s.tobia, s.x + ax * 9, s.z + az * 9)
        C.thing("pesa_ruota", "wasteland:ruota", s.x + ax * 0.78, y + 0.46, s.z + az * 0.78, s.yaw, -s.t * 1.9 / 0.46, 0, 0.44)
        if s.t > 45 or far > 42 and s.t > 6 then return ends(s, 9) end
        return
    end
    core.mob_place(s.tobia, s.x, Y, s.z)
end

signs.over(function() return if S and S.phase == "aspetta" then S.tobia else 0 end, 1.95, function(): signs.Sign return if core.storage_get("pesa") == "2" then "next" else "new" end)
table.insert(W.used, function(p: number, id: number): boolean
    local s = S
    if s == nil or id == 0 or id ~= s.tobia then return false end
    if s.phase == "aspetta" and T.of(p) == nil and B.driving[p] == nil and (core.storage_get("pesa") or "") == "" then meets(s, p) end
    return true
end)
table.insert(W.steps, function(dt: number)
    local s = S
    if s then return step(s, dt) end
    again -= dt
    if again > 0 then return end
    again = 0.5
    if over() then return end
    local p, far = W.nearest(X, Y, Z)
    if p == 0 or far > 44 then return end
    local new: Scene = {
        phase = "aspetta", t = 0, p = 0, tobia = 0, look = "", yaw = 0, blows = 0, struck = 0, laugh = 0, given = 0,
        raiders = {}, copies = {}, left = 0, giant = nil, wheel = 0, x = X, z = Z, cried = {}, alone = 0, more = 0,
    }
    S = new
end)
-- The laugh's five notches, for whoever is there.
local tell = 0.0
table.insert(W.steps, function(dt: number)
    tell -= dt
    if tell > 0 then return end
    tell = 0.2
    local s = S
    if s and (s.phase == "coro" or s.phase == "raduno" or s.phase == "gigante") then
        for _, p in near(s) do core.net.send(p, string.format("risata\t%.2f\t%s", s.laugh, s.phase)) end
    end
end)
-- For trying it: before him; 2 with the raiders; 3 with the giant.
function M.tries(p: number, i: number)
    if S then ends(S, 0) end
    for _, k in { "tobia_preso", "tobia", "tobia_visto", "tobia_parlato", "arpioni" } do core.storage_set(k, "") end
    core.storage_set("pesa", ({ "", "1", "2" })[math.min(i, 3)])
    if B.driving[p] then B.gets_out(p) end
    core.player_place(p, X - 9, Y, Z, 1, 0, 0)
    again = 0
end
M.state = function(): Scene? return S end
return M
