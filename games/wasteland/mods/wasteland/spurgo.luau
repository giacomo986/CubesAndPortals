--!strict
-- Lo Spurgo: a traveller swollen with oil. He bends forward, his eyes fill with
-- black, and it comes: a pool where whoever he looked at was standing. One
-- slips on it -- he does too, on one that has had time to spread, and that is
-- when he can be hurt in earnest. A spark (the wrench, struck on the ground by
-- it) lights it, and the ones beside it, and whoever stands there.
--
-- Put an end to without fire he leaves a full can, to pour a pool of one's own.
local W = require("./banda")
local C = require("./cose")
local HP, OLD = 44, 4.0
W.kind("spurgo", 2.9)
W.kind("spurgo_rotto", 3.2)
W.model("pozza")
core.register_model("wasteland:tanica_held", "tanica_held.gltf")
core.register_item("wasteland:tanica", 4)

local T = {}
type Pool = { x: number, y: number, z: number, t: number, burns: number, key: string, big: number }
local pools: { Pool } = {}
local made = 0
function T.pool(x: number, y: number, z: number, t: number, big: number)
    local h = W.floor(x, y, z)
    if h == nil then return end
    for _, o in pools do if o.burns <= 0 and (o.x - x) ^ 2 + (o.z - z) ^ 2 < 1 then o.t = math.min(o.t, 6); return end end
    made += 1
    table.insert(pools, { x = x, y = h, z = z, t = t, burns = 0, key = "pozza" .. made, big = big })
    if #pools > 16 then
        C.drop(pools[1].key)
        table.remove(pools, 1)
    end
end
local function light(o: Pool)
    if o.burns > 0 then return end
    o.burns = 6
    W.sound("spurgo_fuoco", o.x, o.y, o.z)
end
-- A spark there: whether anything took.
function T.spark(x: number, y: number, z: number, r: number): boolean
    local any = false
    for _, o in pools do
        if (o.x - x) ^ 2 + (o.z - z) ^ 2 < (r + o.big) ^ 2 and math.abs(o.y - y) < 2 then
            light(o)
            any = true
        end
    end
    return any
end
function T.under(x: number, y: number, z: number): Pool?
    for _, o in pools do if (o.x - x) ^ 2 + (o.z - z) ^ 2 < o.big * o.big and math.abs(o.y - y) < 0.7 then return o end end
    return nil
end

type Swollen = { b: W.Body, tx: number, ty: number, tz: number, spat: boolean, slid: number, fx: number, fz: number, burnt: boolean, says: number }
local all: { Swollen } = {}
function T.add(x: number, y: number, z: number): boolean
    local h = W.floor(x, y, z)
    if h == nil then return false end
    local b = W.spawn("spurgo", x, h, z, HP)
    if b == nil then return false end
    W.does(b, "comes", "")
    b.rests = 1.5
    table.insert(all, { b = b, tx = x, ty = h, tz = z, spat = false, slid = 0, fx = 0, fz = 1, burnt = false, says = 0 })
    return true
end

local function step(s: Swollen, dt: number): boolean
    local b = s.b
    local x, y, z = core.mob_pos(b.id)
    if x == nil or W.bodies[b.id] == nil then return false end
    local p, far = W.nearest(x, y, z)
    if p == 0 or far > 70 then
        W.gone(b)
        return false
    end
    local px, py, pz = core.player_pos(p)
    if px == nil then return true end
    local took = W.blows(b)
    -- On his back in his own oil there is nothing between him and a blow; standing, he only wobbles.
    if took > 0 then b.hp -= if b.does == "slides" then took * 2 else math.max(1, took * 0.6) end
    local pool = T.under(x, y, z)
    if pool and pool.burns > 0 then
        b.hp -= 7 * dt
        if b.does ~= "burns" and not b.towed then
            W.does(b, "burns", "brucia")
            W.sound("spurgo_conato", x, y, z)
        end
        s.burnt = true
    end
    if not b.broken and b.hp < HP / 2 then
        b.broken = true
        W.becomes(b, "spurgo_rotto")
        C.burst("polvere", x, y + 0.6, z)
    end
    if b.hp <= 0 then
        W.sound("spurgo_sgonfia", x, y, z)
        T.pool(x, y, z, OLD, 1.6)
        if s.burnt then T.spark(x, y, z, 0.5) else
            core.give_item(p, "wasteland:tanica", 1)
            core.notice(p, "Una tanica piena. Versala per terra (tasto destro): si scivola, e con una scintilla brucia.")
        end
        W.falls(b)
        W.beaten(p, x, y, z)
        return false
    end
    if b.towed then return true end
    s.slid -= dt
    local dx, dz = px - x, pz - z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    if b.does == "burns" then
        if b.t > 1.6 and (pool == nil or pool.burns <= 0) then W.does(b, "comes", "") elseif b.t % 0.6 < dt then
            core.mob_goto(b.id, (x + math.random(-5, 5)) // 1, y // 1, (z + math.random(-5, 5)) // 1)
        end
    elseif b.does == "slides" then
        local v = math.max(0, 5 - b.t * 6) * dt
        if W.clear(x + s.fx * v, y, z + s.fz * v) then core.mob_place(b.id, x + s.fx * v, W.settle(x, y, z, dt), z + s.fz * v) end
        if b.t > 3 then W.does(b, "comes", "") end
    elseif b.does == "retches" then
        core.mob_face(b.id, px, pz)
        if b.t < 0.7 then s.tx, s.ty, s.tz = px, py, pz end
        if b.t > 0.95 then
            W.does(b, "spits", "getto")
            s.spat = false
            W.sound("spurgo_getto", x, y, z)
            C.burst("zampillo", x + dx / flat * 0.5, y + 1.4, z + dz / flat * 0.5, s.tx, s.tz, 1)
        end
    elseif b.does == "spits" then
        if b.t > 0.4 and not s.spat then
            s.spat = true
            T.pool(s.tx, s.ty, s.tz, 0, 1.5)
            T.pool((s.tx + x) / 2 + dz / flat * 0.8, y, (s.tz + z) / 2 - dx / flat * 0.8, 0, 1.2)
            if (px - s.tx) ^ 2 + (pz - s.tz) ^ 2 < 1.3 and py - s.ty < 1.2 then W.reaches(p, 3, dx / flat, dz / flat, 3) end
        end
        if b.t > 1.2 then
            W.does(b, "comes", "")
            b.rests = 2.2 + math.random() * 1.4
        end
    else
        b.rests -= dt
        s.says -= dt
        if pool and pool.t > OLD and s.slid <= 0 then
            s.slid = 7
            s.fx, s.fz = dx / flat, dz / flat
            core.mob_place(b.id, x, y, z)
            W.does(b, "slides", "scivola")
            W.sound("spurgo_scivola", x, y, z)
        elseif b.rests <= 0 and flat < 9 and W.open(x, y + 1.4, z, px, py + 1, pz) and W.may(p, x, z) then
            W.takes(p, 2)
            core.mob_place(b.id, x, y, z)
            W.does(b, "retches", "conato")
            W.glint(b)
            W.sound("spurgo_conato", x, y, z)
        elseif b.t > 0.4 then
            b.t = 0
            if s.says <= 0 then
                s.says = 0.9
                W.sound("spurgo_passo", x, y, z)
            end
            W.act(b, if flat > 4.5 then "passo" else "tiene")
            -- No nearer than he can spit from: but round them, over what he has already spilt.
            if flat > 4.5 then core.mob_goto(b.id, px // 1, (py + 0.01) // 1, pz // 1) else
                local a = math.atan2(-dz, -dx) + 0.7
                core.mob_goto(b.id, (px + math.cos(a) * 3.4) // 1, y // 1, (pz + math.sin(a) * 3.4) // 1)
            end
        end
    end
    return true
end

table.insert(W.prey, function(offer)
    for _, s in all do
        offer(s.b.id, 1, function() return W.caught(s.b, HP, "down", function()
            W.does(s.b, "comes", "")
            s.b.rests = 1.5
        end) end)
    end
end)

local was: { [number]: { number } } = {}
local slips: { [number]: number } = {}
table.insert(W.steps, function(dt: number)
    for i = #all, 1, -1 do if not step(all[i], dt) then table.remove(all, i) end end
    for i = #pools, 1, -1 do
        local o = pools[i]
        o.t += dt
        if o.burns > 0 then
            local before = o.burns
            o.burns -= dt
            if before // 0.45 ~= o.burns // 0.45 then C.burst("fiammata", o.x, o.y, o.z, o.big) end
            -- It runs along to the ones it touches.
            if before > 5.6 and o.burns <= 5.6 then T.spark(o.x, o.y, o.z, o.big + 0.6) end
        end
        if o.t > 45 or o.burns < 0 then
            C.drop(o.key)
            table.remove(pools, i)
            continue
        end
        local grown = o.big / 0.6 * math.min(1, 0.35 + o.t * 0.5) * (if o.burns > 0 then 0.4 + 0.6 * o.burns / 6 else 1)
        C.thing(o.key, "wasteland:pozza", o.x, o.y + 0.02, o.z, 0, 0, 0, grown)
    end
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x == nil then continue end
        local o = was[p] or { x, z }
        local vx, vz = (x - o[1]) / dt, (z - o[2]) / dt
        was[p] = { x, z }
        local pool = T.under(x, y, z)
        if pool == nil then continue end
        if pool.burns > 0 then
            W.reaches(p, 2, 0, 0, 0)
        elseif W.clock > (slips[p] or 0) and vx * vx + vz * vz > 6 and vx * vx + vz * vz < 150 then
            -- Off it goes, the way it was going and a bit aside.
            slips[p] = W.clock + 0.9
            local side = (math.random() - 0.5) * 5
            local v = math.sqrt(vx * vx + vz * vz)
            core.player_launch(p, vx * 1.5 - vz / v * side, 1.5, vz * 1.5 + vx / v * side, 0.6)
            W.sound("spurgo_scivola", x, y, z)
        end
    end
end)

-- The wrench on the ground strikes a spark; a can is poured.
core.event.on("core:used", function(ev)
    local p = ev.player :: number
    local x, y, z = (ev.x :: number) + 0.5, (ev.y :: number) + 1, (ev.z :: number) + 0.5
    if ev.held == "wasteland:chiave" then
        C.burst("scoppio", x, y + 0.1, z)
        if T.spark(x, y, z, 0.7) then ev.cancel = true end
    elseif ev.held == "wasteland:tanica" and core.take_item(p, "wasteland:tanica", 1) == 1 then
        T.pool(x, y, z, OLD, 1.7)
        W.sound("spurgo_getto", x, y, z)
        ev.cancel = true
    end
end)
return T
