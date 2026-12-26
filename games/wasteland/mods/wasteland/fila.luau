--!strict
-- La Fila: a row of bus seats that goes on its legs like a millipede, a
-- passenger grown into each. The word is passed from the last to the first, seat by
-- seat; when it gets there the head rears, and bites.
--
-- It comes apart from the tail. Any other seat that is struck lets go, leaps
-- to the front and hooks on again, and the whole thing goes faster. The button
-- on the last one still works: pressed, they all stop and turn to the door.
-- Fire takes whichever it touches.
local W = require("./banda")
local C = require("./cose")
local oil = require("./spurgo")
local HP, LONG, GAP = 14, 7, 1.12
W.kind("fila_testa", 3)
W.kind("fila_corpo", 3)
W.kind("fila_coda", 3)

local T = {}
type Row = { all: { W.Body }, trail: { { x: number, y: number, z: number } }, x: number, y: number, z: number, a: number, does: string, t: number, rests: number, fast: number, word: number, p: number, hit: boolean, next: number, steps: number, lash: number, stops: number, fx: number, fz: number, loose: number, paid: boolean }
local all: { Row } = {}
function T.add(x: number, y: number, z: number): boolean
    local h = W.floor(x, y, z)
    if h == nil then return false end
    local p = W.nearest(x, y, z)
    local px, _, pz = core.player_pos(p)
    if px == nil then return false end
    local a = math.atan2(pz - z, px - x)
    local g: Row = { all = {}, trail = {}, x = x, y = h, z = z, a = a, does = "comes", t = 0, rests = 2, fast = 0, word = 0, p = p, hit = false, next = 0, steps = 0, lash = 3, stops = 0, fx = 0, fz = 0, loose = 0, paid = false }
    for i = 1, LONG do
        local b = W.spawn(if i == 1 then "fila_testa" elseif i == LONG then "fila_coda" else "fila_corpo", x, h, z, HP)
        if b == nil then break end
        table.insert(g.all, b)
    end
    if #g.all < LONG then
        for _, b in g.all do W.gone(b) end
        return false
    end
    -- Behind it, where it has come from.
    for i = 0, 90 do table.insert(g.trail, { x = x - math.cos(a) * i * 0.12, y = h, z = z - math.sin(a) * i * 0.12 }) end
    for _, b in g.all do W.act(b, "striscia") end
    table.insert(all, g)
    return true
end

local function now(g: Row, what: string)
    g.does, g.t = what, 0
end
local function kinds(g: Row)
    for i, b in g.all do
        local want = if i == 1 then "fila_testa" elseif i == #g.all then "fila_coda" else "fila_corpo"
        if core.mob_kind(b.id) ~= "wasteland:" .. want then W.becomes(b, want) end
    end
end
-- How far along what the head has gone over.
local function along(g: Row, far: number): (number, number, number, number, number)
    local left = far
    local a = g.trail[1]
    for i = 2, #g.trail do
        local b = g.trail[i]
        local d = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
        if d >= left and d > 0 then
            local q = left / d
            return a.x + (b.x - a.x) * q, a.y + (b.y - a.y) * q, a.z + (b.z - a.z) * q, (a.x - b.x) / d, (a.z - b.z) / d
        end
        left -= d
        a = b
    end
    return a.x, a.y, a.z, math.cos(g.a), math.sin(g.a)
end

local function step(g: Row, dt: number): boolean
    g.t += dt
    for i = #g.all, 1, -1 do
        local b = g.all[i]
        if W.bodies[b.id] == nil or core.mob_pos(b.id) == nil then table.remove(g.all, i) end
    end
    if #g.all == 0 then return false end
    local p, far = W.nearest(g.x, g.y, g.z)
    if p == 0 or far > 75 then
        for _, b in g.all do W.gone(b) end
        return false
    end
    g.p = p
    local px, py, pz = core.player_pos(p)
    if px == nil then return true end
    local stopped = g.does == "stopped"
    -- The blows. The last one takes them; the others change place.
    for i = #g.all, 1, -1 do
        local b = g.all[i]
        local took = W.blows(b)
        local x, y, z = core.mob_pos(b.id)
        if x == nil then continue end
        local pool = oil.under(x, y, z)
        local burnt = pool ~= nil and pool.burns > 0
        if burnt then b.hp -= 9 * dt end
        if took > 0 then
            if i == #g.all or stopped then
                b.hp -= took
                W.act(b, "stagger")
                b.t = 0
            elseif i > 1 and W.clock > g.next then
                g.next = W.clock + 0.7
                table.remove(g.all, i)
                table.insert(g.all, 1, b)
                kinds(g)
                W.act(b, "balza")
                b.t = 0
                g.fast = math.min(3, g.fast + 0.45)
                W.sound("fila_attacca", x, y, z)
                C.burst("scoppio", x, y + 0.8, z)
                break
            end
        end
        if b.hp <= 0 then
            table.remove(g.all, i)
            W.falls(b)
            W.sound("fila_stacca", x, y, z)
            C.burst("polvere", x, y + 0.5, z)
            g.fast = math.max(0, g.fast - 0.3)
            if #g.all == 0 then
                if g.loose == 0 then for _ = 1, 3 do W.beaten(p, x, y, z) end end
                return false
            end
            kinds(g)
            for _, o in g.all do o.clip = "" end
        end
    end
    local head = g.all[1]
    local dx, dz = px - g.x, pz - g.z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    local v = 0.0
    if g.does == "comes" then
        g.rests -= dt
        v = 3.1 + g.fast
        -- Not straight: it winds; and right up against them it goes by, and round again.
        if flat > 1.8 then g.a = W.turn(g.a, math.atan2(dz, dx) + math.sin(W.clock * 1.7) * 0.55, dt * 2.4) end
        if g.rests <= 0 and flat < 6 and W.may(p, g.x, g.z) then
            W.takes(p, 2.5)
            now(g, "word")
            g.word = #g.all + 1
        end
    elseif g.does == "word" then
        v = if flat > 1.6 then 1.6 else 0
        g.a = W.turn(g.a, math.atan2(dz, dx), dt * 3)
        local at = #g.all - math.floor(g.t / 0.14)
        if at < g.word and at >= 1 then
            g.word = at
            local b = g.all[at]
            local x, y, z = core.mob_pos(b.id)
            if x then W.sound("fila_parola", x, y, z) end
            W.act(b, "parola")
            b.t = 0
        end
        if at < 1 then
            now(g, "rears")
            W.act(head, "impenna")
            head.t = 0
            W.glint(head)
        end
    elseif g.does == "rears" then
        g.a = W.turn(g.a, math.atan2(dz, dx), dt * 5)
        if g.t > 0.6 then
            now(g, "bites")
            g.hit = false
            W.act(head, "morde")
            head.t = 0
            W.sound("fila_morde", g.x, g.y, g.z)
        end
    elseif g.does == "bites" then
        v = if g.t < 0.35 then 10 else 0
        if not g.hit and g.t < 0.5 and flat < 1.5 and math.abs(py - g.y) < 1.4 then
            g.hit = true
            W.reaches(p, 5, dx / flat, dz / flat, 6)
        end
        if g.t > 0.9 then
            now(g, "comes")
            g.rests = 2.4 + math.random() - g.fast * 0.4
            -- Past them and round again.
            g.a += (if math.random() < 0.5 then 1 else -1) * 1.1
        end
    elseif stopped then
        if g.t > 4 then
            now(g, "comes")
            g.rests = 1
            for _, b in g.all do W.act(b, "striscia") end
        end
    end
    if v > 0 then
        local ax, az = g.x + math.cos(g.a) * v * dt, g.z + math.sin(g.a) * v * dt
        if W.clear(ax, g.y, az) then
            g.x, g.z = ax, az
            g.y = W.settle(ax, g.y, az, dt)
            local t = g.trail[1]
            if (t.x - ax) ^ 2 + (t.z - az) ^ 2 > 0.014 then
                table.insert(g.trail, 1, { x = ax, y = g.y, z = az })
                if #g.trail > 130 then table.remove(g.trail) end
            end
        else g.a += dt * 5 end
        g.steps -= dt
        if g.steps <= 0 then
            g.steps = 0.55
            W.sound("fila_passo", g.x, g.y, g.z)
        end
    end
    -- The tail, for whoever comes from behind.
    g.lash -= dt
    local tail = g.all[#g.all]
    local tx, ty, tz = core.mob_pos(tail.id)
    if tx and #g.all > 1 and not stopped then
        local d = math.sqrt((px - tx) ^ 2 + (pz - tz) ^ 2)
        if tail.clip == "frusta" then
            if tail.t > 0.42 and tail.t - dt <= 0.42 and d < 2.1 and math.abs(py - ty) < 1.3 then W.reaches(p, 2, (px - tx) / math.max(d, 0.1), (pz - tz) / math.max(d, 0.1), 5) end
        elseif d < 1.9 and g.lash <= 0 and W.may(p, tx, tz) then
            W.takes(p, 1)
            g.lash = 3.6
            W.act(tail, "frusta")
            tail.t = 0
            W.glint(tail)
        end
    end
    for i, b in g.all do
        local x, y, z, fx, fz
        if i == 1 then x, y, z, fx, fz = g.x, g.y, g.z, math.cos(g.a), math.sin(g.a) else x, y, z, fx, fz = along(g, (i - 1) * GAP) end
        core.mob_place(b.id, x, y, z)
        if stopped then core.mob_face(b.id, x - g.fz * 30, z + g.fx * 30) else core.mob_face(b.id, x + fx * 30, z + fz * 30) end
        if b.t > 0.85 or b.clip == "" then W.act(b, if stopped then "fermata" else "striscia") end
    end
    return true
end
table.insert(W.steps, function(dt: number) for i = #all, 1, -1 do if not step(all[i], dt) then table.remove(all, i) end end end)
-- A harpoon tears a seat off, whichever it is; the rest closes up and goes on.
table.insert(W.prey, function(offer)
    for _, g in all do
        for _, b in g.all do
            offer(b.id, 0.9, function(p: number)
                local i = table.find(g.all, b)
                if i then table.remove(g.all, i) end
                g.loose += 1
                g.fast = math.min(3, g.fast + 0.2)
                kinds(g)
                for _, o in g.all do o.clip = "" end
                local x, y, z = core.mob_pos(b.id)
                if x and y and z then W.sound("fila_stacca", x, y, z) end
                local gone = false
                local function dies()
                    if gone then return end
                    gone = true
                    g.loose -= 1
                    local ax, ay, az = core.mob_pos(b.id)
                    W.falls(b)
                    if #g.all == 0 and g.loose == 0 and not g.paid then
                        g.paid = true
                        for _ = 1, 3 do W.beaten(p, ax or x or 0, ay or y or 0, az or z or 0) end
                    end
                end
                local c = W.caught(b, HP, "stagger", dies)
                c.hurts = function(n: number)
                    b.hp -= n
                    if b.hp <= 0 then dies() end
                end
                return c
            end)
        end
    end
end)
table.insert(W.used, function(p: number, id: number): boolean
    for _, g in all do
        for i, b in g.all do
            if b.id ~= id then continue end
            if i == #g.all and g.does ~= "stopped" and W.clock > g.stops then
                g.stops = W.clock + 12
                now(g, "stopped")
                g.fx, g.fz = math.cos(g.a), math.sin(g.a)
                g.lash = 5
                for _, o in g.all do W.act(o, "fermata") end
                W.sound("fila_fermata", g.x, g.y, g.z)
                core.notice(p, "Prossima fermata. Si voltano tutti verso l'uscita.")
            end
            return true
        end
    end
    return false
end)
return T
