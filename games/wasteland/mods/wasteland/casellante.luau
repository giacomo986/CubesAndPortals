--!strict
-- Il Casellante: a toll booth that walks on four legs of guard rail, with its
-- man still inside. It plants them across the road and the road is closed.
--
-- The bell and the yellow light say the bar is coming, low (to be jumped) or
-- high (to be ducked); only while its light is green does the bar let anybody
-- by. Metal takes no harm. Paid (a scrap, right click) it opens the window, and
-- there is the man, inside: he is what drives it, and once he is dead it comes down.
local W = require("./banda")
local C = require("./cose")
local chain = require("./trainati")
local HP = 26
local INSIDE = 0.62              -- how high he stands in there, for his chest to be over the counter
W.kind("casellante", 2.6)
W.kind("esattore", 1)
W.kind("esattore_rotto", 1)
W.model("sbarra")
-- What the two of them are held by while he is in there. Creatures that stand in each
-- other are pushed apart, and he came out through the wall: put on a seat (core.mob_ride)
-- they are set back after that push, every tick.
local SEAT = "wasteland:posto"
core.ecs.component(SEAT, { "kind" })

local T = {}
type Booth = { b: W.Body, man: W.Body?, seat: number, key: string, fx: number, fz: number, high: boolean, sweeps: number, a: number, hit: { [number]: boolean }, lamp: string, puffs: number, trip: number, told: boolean, warned: boolean, away: number, x: number, y: number, z: number }
local all: { Booth } = {}
local made = 0
function T.add(x: number, y: number, z: number): boolean
    local h = W.floor(x, y, z)
    if h == nil then return false end
    local b = W.spawn("casellante", x, h, z, HP)
    if b == nil then return false end
    made += 1
    W.does(b, "walks", "cammina")
    local k: Booth = { b = b, man = nil, seat = 0, key = "casello" .. made, fx = 0, fz = 1, high = false, sweeps = 0, a = 1.5, hit = {}, lamp = "red", puffs = 0, trip = 0, told = false, warned = false, away = 0, x = x, y = h, z = z }
    table.insert(all, k)
    W.sound("casellante_say", x, y, z)
    return true
end
local function shuts(k: Booth)
    if k.man then
        W.gone(k.man)
        k.man = nil
    end
    if k.seat ~= 0 then
        core.mob_ride(k.b.id, 0)
        core.ecs.kill(k.seat)
        k.seat = 0
    end
end
local function opens(k: Booth)
    W.does(k.b, "opens", "apre")
    local x, y, z = core.mob_pos(k.b.id)
    if x then W.sound("casellante_paga", x, y, z) end
end

local LAMPS = { red = { 255, 60, 50 }, yellow = { 255, 200, 60 }, green = { 80, 255, 120 } }
local function step(k: Booth, dt: number): boolean
    local b = k.b
    local x, y, z = core.mob_pos(b.id)
    if x == nil or W.bodies[b.id] == nil then
        C.clear(k.key)
        shuts(k)
        return false
    end
    local p, far = W.nearest(x, y, z)
    if p == 0 or far > 70 then
        C.clear(k.key)
        shuts(k)
        W.gone(b)
        return false
    end
    local px, py, pz = core.player_pos(p)
    if px == nil then return true end
    -- Planted, nothing moves it.
    if b.does == "walks" then k.x, k.y, k.z = x, y, z else x, y, z = k.x, k.y, k.z end
    local dx, dz = px - x, pz - z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    local took = W.blows(b)
    local man = k.man
    if man then
        took += W.blows(man)
        if b.does == "open" then
            b.hp -= took
            if took > 0 then
                W.act(man, "stagger")
                man.t = 0
            elseif man.t > 0.5 then W.act(man, "sporge") end
            if not b.broken and b.hp < HP / 2 then
                b.broken = true
                W.becomes(man, "esattore_rotto")
            end
        end
    elseif took > 0 then
        C.burst("scoppio", x - dx / flat * -0.7, y + 1.2, z + dz / flat * 0.7)
        if not k.told and k.b.hits > 3 then
            k.told = true
            core.notice(p, "La lamiera non sente niente. Sopra la vaschetta c'è scritto: PAGARE QUI.")
        end
    end
    if b.hp <= 0 and b.does ~= "ends" then
        W.does(b, "ends", "vacilla")
        C.burst("scoppio", x, y + 2, z)
        if man then
            W.sound("esattore_death", x, y, z)
            W.act(man, "death")                      -- over his counter, and there he stays
        end
    end
    -- A chain round the legs: as good as paid.
    if b.does ~= "opens" and b.does ~= "open" and b.does ~= "ends" and chain.catches(x, z, 1.4) then
        k.trip = 1.2
        W.does(b, "trips", "vacilla")
        W.sound("casellante_sbarra", x, y, z)
    end
    local up = 0.0
    k.lamp = "red"
    if b.does == "walks" then
        if flat < 4.6 then
            core.mob_place(b.id, x, y, z)
            W.does(b, "plants", "pianta")
            k.fx, k.fz = dx / flat, dz / flat
            W.sound("casellante_cade", x, y, z)
            C.burst("polvere", x, y, z)
        elseif b.rests <= W.clock then
            b.rests = W.clock + 0.5
            W.act(b, "cammina")
            W.sound("casellante_passo", x, y, z)
            core.mob_goto(b.id, px // 1, (py + 0.01) // 1, pz // 1)
        end
        up = 1.35
    elseif b.does == "plants" then
        if b.t > 0.8 then W.does(b, "shut", "fermo") end
        up = 1.35 * math.max(0, 1 - b.t)
    elseif b.does == "shut" then
        k.away = if flat > 9 then k.away + dt else 0
        if k.away > 2.5 then
            k.away = 0
            W.does(b, "walks", "cammina")
        elseif flat < 5 and b.t > 0.7 and W.may(p, x, z) then
            W.takes(p, 2)
            k.high = math.random() < 0.5
            k.fx, k.fz = dx / flat, dz / flat
            W.does(b, "rings", "trema")
            W.glint(b, 3.4)
            W.sound("casellante_campana", x, y, z)
        end
    elseif b.does == "rings" then
        k.lamp = "yellow"
        -- Where the bar is held says which it will be.
        if b.t > 1.05 then
            W.does(b, "sweeps", "spazza")
            k.hit = {}
            W.sound("casellante_sbarra", x, y, z)
        end
    elseif b.does == "sweeps" then
        if b.t > 1.05 then
            k.sweeps += 1
            if k.sweeps % 2 == 0 then W.does(b, "green", "fermo") else W.does(b, "shut", "fermo") end
        end
    elseif b.does == "green" then
        k.lamp = "green"
        up = 1.35 * math.min(1, b.t * 3)
        if b.t > 3.2 then
            -- Nobody pays: it leans out by itself to see why, now and then.
            if k.sweeps % 6 == 0 then opens(k) else W.does(b, "shut", "fermo") end
        end
    elseif b.does == "trips" then
        up = 1.35
        if b.t > 1.2 then opens(k) end
    elseif b.does == "opens" then
        k.lamp = "green"
        up = 1.35
        if b.t > 0.35 then
            W.does(b, "open", "aperto")
            local m = W.spawn(if b.broken then "esattore_rotto" else "esattore", x, y + INSIDE, z, HP)
            if m then
                W.does(m, "leans", "sporge")
                k.seat = core.ecs.spawn(SEAT, x, y, z) or 0
                core.mob_ride(b.id, k.seat, 0, 0, 0)
                core.mob_ride(m.id, k.seat, 0, INSIDE, 0)
            end
            k.man = m
        end
    elseif b.does == "open" then
        k.lamp = "green"
        up = 1.35
        if man and b.t > 6.6 and b.t - dt <= 6.6 then
            W.act(man, "rientra")
            if b.hp < HP and not k.warned then
                k.warned = true
                core.notice(p, "Si è chiuso dentro, ma è ferito. La prossima volta che si apre, finiscilo.")
            end
        end
        if b.t > 7 then
            shuts(k)
            W.does(b, "receipt", "scontrino")
            W.sound("casellante_scontrino", x, y, z)
        end
    elseif b.does == "receipt" then
        if b.t > 1.2 then W.does(b, "shut", "fermo") end
    elseif b.does == "ends" then
        if b.t > 1.4 then
            W.sound("casellante_cade", x, y, z)
            C.burst("polvere", x, y, z)
            C.clear(k.key)
            C.burst("vapore", x, y + 1.5, z, 3)
            C.burst("fiammata", x, y + 0.5, z, 1.4)
            if man then W.falls(man) end
            k.man = nil
            shuts(k)
            W.falls(b)
            for _ = 1, 2 do W.beaten(p, x, y, z) end
            return false
        end
        up = 0.4
    end
    man = k.man
    if man then
        core.mob_face(man.id, x + k.fx * 30, z + k.fz * 30)
    end
    -- Its flue, over the back: quicker the more it works.
    k.puffs -= dt
    if k.puffs <= 0 then
        local works = b.does == "rings" or b.does == "sweeps" or b.does == "ends"
        k.puffs = if works then 0.22 else 0.7
        local fx, fz = if b.does == "walks" then dx / flat else k.fx, if b.does == "walks" then dz / flat else k.fz
        C.burst("vapore", x - fx * 0.68, y + 3.5, z - fz * 0.68, if works then 1.2 else 0.7)
    end
    if b.does ~= "walks" then
        core.mob_place(b.id, x, y, z)
        core.mob_face(b.id, x + k.fx * 30, z + k.fz * 30)
    end
    -- The bar, from its right side; at rest across the front, swept from one side to the other.
    local aim = math.atan2(k.fz, k.fx)
    local at, h = 0.0, 1.0
    if b.does == "rings" then
        at, h = -1.5, if k.high then 1.55 else 0.45
    elseif b.does == "sweeps" then
        h = if k.high then 1.55 else 0.45
        local before = k.a
        at = -1.5 + 3 * math.clamp((b.t - 0.12) / 0.5, 0, 1)
        k.a = at
        for _, q in core.players() do
            local ax, ay, az = core.player_pos(q)
            if ax == nil or k.hit[q] then continue end
            local r = math.sqrt((ax - x) ^ 2 + (az - z) ^ 2)
            local o = (math.atan2(az - z, ax - x) - aim + math.pi) % (2 * math.pi) - math.pi
            if r < 4.7 and o >= before - 0.12 and o <= at + 0.12 and at > before then
                k.hit[q] = true
                local by = if k.high then core.player_crouching(q) or ay - y > 1.7 else ay - y > 0.45
                if not by then W.reaches(q, 5, -math.sin(aim + o), math.cos(aim + o), 7) end
            end
        end
    end
    if b.does == "rings" then k.a = -1.5 end
    local o = aim + at
    if b.does ~= "ends" then
        C.thing(k.key .. "_s", "wasteland:sbarra", x + math.cos(o) * 0.6, y + h, z + math.sin(o) * 0.6, math.atan2(math.cos(o), math.sin(o)), -up, 0, 1.35)
    else C.drop(k.key .. "_s") end
    local c = LAMPS[k.lamp]
    C.light(k.key .. "_l", C.on(b.id, 3.35), if k.lamp == "yellow" and b.t % 0.28 > 0.14 then 0.1 else 0.3, c[1], c[2], c[3])
    return true
end
table.insert(W.steps, function(dt: number) for i = #all, 1, -1 do if not step(all[i], dt) then table.remove(all, i) end end end)
-- By a harpoon: his legs go, and it opens; and with it open, out he comes through the window.
table.insert(W.prey, function(offer)
    for _, k in all do
        local b, man = k.b, k.man
        if b.does == "open" and man then
            offer(man.id, 0.9, function()
                core.mob_ride(man.id, 0)
                k.man = nil
                b.hp = 0
                local x, y, z = core.mob_pos(man.id)
                if x and y and z then W.sound("esattore_hurt", x, y, z) end
                local gone = false
                local function dies()
                    if gone then return end
                    gone = true
                    W.falls(man)
                end
                man.hp = HP
                local c = W.caught(man, HP, "stagger", dies)
                c.hurts = function(n: number)
                    man.hp -= n
                    if man.hp <= 0 then dies() end
                end
                return c
            end)
        elseif b.does ~= "opens" and b.does ~= "open" and b.does ~= "trips" and b.does ~= "ends" then
            offer(b.id, 0.7, function(p: number)
                local px, _, pz = core.player_pos(p)
                if px and pz then
                    local dx, dz = px - k.x, pz - k.z
                    local d = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
                    k.fx, k.fz = dx / d, dz / d
                end
                core.mob_place(b.id, k.x, k.y, k.z)
                W.does(b, "trips", "vacilla")
                W.sound("casellante_sbarra", k.x, k.y, k.z)
                core.net.send(p, "grida\tGli hai preso le gambe: si apre. Il prossimo arpione è per l'uomo alla finestra.")
                return nil
            end)
        end
    end
end)
table.insert(W.used, function(p: number, id: number): boolean
    for _, k in all do
        if k.b.id ~= id then continue end
        local d = k.b.does
        if d == "walks" or d == "open" or d == "opens" or d == "ends" then return true end
        if W.scrap(p, -1) then
            core.notice(p, "Un rottame nella vaschetta. La finestra si apre.")
            opens(k)
        else core.notice(p, "Non hai neanche un rottame. Aspetta il verde, o qualcosa che gli prenda le gambe.") end
        return true
    end
    return false
end)
return T
