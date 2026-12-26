--!strict
-- The player's half of the buggy and of the chase (buggy.luau,
-- inseguimento.luau): the camera behind the wheel, Tobia's machine drawn about
-- Tobia himself wherever this machine draws him, the ropes, what falls on the
-- road and the red that says where, and the bar that says how the rope holds.
local L = require("./layout")
local Y = L.G + 1
local DECK = 1.92
local ids: { [string]: number } = {}
local function model(name: string): number
    local m = ids[name] or 0
    if m == 0 then
        m = core.model_id("wasteland:" .. name)
        ids[name] = m
    end
    return m
end
local RINGS = { { 0, -8 }, { -2.3, -0.6 }, { 2.3, 0.6 } }          -- to the right, ahead
local FAR = { 24, 13, 13 }
local driving, near = false, false
local clock, last = 0.0, 0.0

type Machine = { id: number, yaw: number, tyaw: number, tx: number, tf: number, ax: number, af: number, v: number, ring: number, held: number, bikes: { number }, roll: number, heard: number, x: number, z: number }
local m: Machine? = nil
type Falling = { id: string, kind: string, x0: number, z0: number, x: number, z: number, wait: number, life: number, fx: number, fz: number, t: number }
local falling: { Falling } = {}
type Shot = { x: number, y: number, z: number, tx: number, ty: number, tz: number, hit: string, t: number }
local shots: { Shot } = {}
type Copy = { x: number, z: number, v: number, t: number, yaw: number }
local copies: { Copy } = {}
type Flying = { x: number, z: number, vx: number, vz: number, side: number, t: number, yaw: number }
local flying: { Flying } = {}
type Puff = { x: number, y: number, z: number, t: number, s: number, fire: boolean }
local puffs: { Puff } = {}
local rope, holds, held = 0, 0.0, 0.0
local swipe = { side = 0, t = 0.0, wait = 1.0 }
local points: { [number]: number } = {}
local black, hit, title, title_t, cry, cry_t, harpoons = -1.0, 0.0, "", 0.0, "", 0.0, 0
local puffed, flashed, travelled = 0.0, 6.0, 0.0

core.register_key("wasteland:buggy", "G", "Sali sul buggy o scendi")
core.event.on("core:input", function(ev)
    if ev.action == "key_wasteland:buggy" then core.net.send(0, "buggy")
    elseif driving and ev.action == "mouse_left" then
        core.net.send(0, "arpione")
        ev.cancel = true
    end
end)
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "buggy" then
        local now = w[2] == "1"
        if now == driving then return end
        driving = now
        core.view(if now then 5 else 0)
        core.body_model(0, if now then model("buggy") else 0)
    elseif w[1] == "buggy_qui" then near = w[2] == "1"
    elseif w[1] == "camion" then
        if w[2] == "via" then
            m, rope = nil, 0
            return
        end
        local s: Machine = if m and m.id == n(2) then m else
            { id = n(2), yaw = n(3), tyaw = n(3), tx = n(4), tf = n(5), ax = n(4), af = n(5), v = 0, ring = 1, held = 0, bikes = {}, roll = 0, heard = 0, x = 0, z = 0 }
        m = s
        -- 5: it stands there, and he is about it: what comes is where it is, and not where he is on it.
        local stood = s.ring == 5
        s.tyaw, s.ax, s.af, s.v, s.ring, s.held, s.heard = n(3), n(4), n(5), n(6), n(7), n(8), clock
        if stood and s.ring ~= 5 then s.tx, s.tf = s.ax, s.af end
        s.bikes = {}
        for i = 9, #w do table.insert(s.bikes, n(i)) end
    elseif w[1] == "cade" then
        table.insert(falling, { id = w[2], kind = w[3], x0 = n(4), z0 = n(5), x = n(6), z = n(7), wait = n(8), life = n(9), fx = n(10), fz = n(11), t = 0 })
    elseif w[1] == "tolto" then
        for i, o in falling do
            if o.id == w[2] then
                table.remove(falling, i)
                break
            end
        end
    elseif w[1] == "strada" then falling = {}
    elseif w[1] == "tiro" then table.insert(shots, { x = n(2), y = n(3), z = n(4), tx = n(5), ty = n(6), tz = n(7), hit = w[8], t = 0 })
    elseif w[1] == "corda" then rope, holds, held = n(2), n(3), 0
    elseif w[1] == "copia" then table.insert(copies, { x = n(2), z = n(4), v = n(5), t = 0, yaw = if m then m.yaw else 0 })
    elseif w[1] == "vola" then table.insert(flying, { x = n(2), z = n(3), vx = n(4), vz = n(5), side = n(6), t = 0, yaw = if m then m.yaw else 0 })
    elseif w[1] == "fianco" then swipe = { side = n(2), t = 0, wait = n(3) }
    elseif w[1] == "punta" then points[n(2)] = n(3)
    elseif w[1] == "nero" then black = 0
    elseif w[1] == "botta" then hit = 1
    elseif w[1] == "titolo" then title, title_t = w[2], 4
    elseif w[1] == "grida" then cry, cry_t = w[2], 6.5
    elseif w[1] == "arpioni" then harpoons = n(2)
    end
end)
core.event.on("core:tick", function(ev)
    clock += ev.dt
    title_t -= ev.dt
    cry_t -= ev.dt
    hit = math.max(0, hit - ev.dt * 2)
    if rope > 0 then held = math.min(holds, held + ev.dt) end
    if black >= 0 then
        black += ev.dt
        if black > 2.6 then black = -1 end
    end
    if m and clock - m.heard > 1.5 then m, rope = nil, 0 end
    for id, t in points do points[id] = if t > ev.dt then t - ev.dt else nil end
end)

local function line(name: string, ax: number, ay: number, az: number, bx: number, by: number, bz: number, sag: number, thick: number)
    local dx, dy, dz = bx - ax, by - ay, bz - az
    local long = math.sqrt(dx * dx + dy * dy + dz * dz)
    local n = math.clamp(math.ceil(long / 0.6), 1, 60)
    local ox, oy, oz = ax, ay, az
    for i = 1, n do
        local q = i / n
        local x, y, z = ax + dx * q, ay + dy * q - math.sin(q * math.pi) * sag, az + dz * q
        local vx, vy, vz = x - ox, y - oy, z - oz
        core.render.model(model(name), (x + ox) / 2, (y + oy) / 2, (z + oz) / 2, math.atan2(-vx, -vz), thick, math.atan2(vy, math.sqrt(vx * vx + vz * vz)), 0)
        ox, oy, oz = x, y, z
    end
end
local function turned(from: number, to: number, k: number): number
    return from + ((to - from + math.pi) % (2 * math.pi) - math.pi) * k
end

local function machine(s: Machine, dt: number)
    local fx = core.render.fx
    local x, y, z = core.mob_pos(s.id)
    if x == nil or y == nil or z == nil then return end
    local k = 1 - math.exp(-dt * 14)
    local was = s.yaw
    s.yaw, s.tx, s.tf = turned(s.yaw, s.tyaw, k), s.tx + (s.ax - s.tx) * k, s.tf + (s.af - s.tf) * k
    local hx, hz = -math.sin(s.yaw), -math.cos(s.yaw)
    local bx, bz = x + hz * s.tx - hx * s.tf, z - hx * s.tx - hz * s.tf
    local stood = s.ring == 5
    if stood then bx, bz = s.ax, s.af end
    local moved = math.sqrt((bx - s.x) ^ 2 + (bz - s.z) ^ 2)
    s.x, s.z = bx, bz
    s.roll = s.roll + (math.clamp((s.yaw - was) / math.max(dt, 0.004) * 0.25, -0.08, 0.08) - s.roll) * k
    local bob = math.sin(clock * 17) * 0.025 * math.min(1, s.v / 8)
    local function spot(right: number, ahead: number): (number, number) return bx - hz * right + hx * ahead, bz + hx * right + hz * ahead end
    core.render.model(model("camion"), bx, Y + bob, bz, s.yaw, 1, math.sin(clock * 11) * 0.004, s.roll)
    s.heard = math.max(s.heard, clock - 1.4)
    travelled += moved
    for _, at in { 5.6, -2.4, -4.48, -6.56 } do
        for _, side in { -2.0, 2.0 } do
            local ax, az = spot(side, at)
            core.render.model(model("ruota"), ax, Y + 0.98, az, s.yaw, 1, if s.ring == 4 and rope == 4 then 0 else -travelled / 0.98, 0)
        end
    end
    -- What its stacks and its aeroplane's engine breathe.
    local lit = not stood or s.held > 0
    for _, side in if lit then { -1, 1 } else {} do
        for i = 0, 2 do
            local ax, az = spot(side * (0.96 + i * 0.32), 4.1)
            local up = Y + 5.35 - i * 0.32
            local s2 = 0.75 + 0.25 * math.sin(clock * 31 + i * 2 + side)
            for j = 0, 3 do fx("glow", ax - hx * j * 0.35, up + j * 0.22, az - hz * j * 0.35, (0.55 - j * 0.1) * s2, 255, 170 - j * 35, 60, 230 - j * 45, 0.3) end
        end
    end
    for j = 0, if lit then 7 else -1 do
        local ax, az = spot(math.sin(clock * 40 + j) * 0.08, -7.6 - j * 0.55)
        fx("glow", ax, Y + 3.2 + math.sin(clock * 33 + j * 2) * 0.05, az, 1.25 - j * 0.12, 255, 200 - j * 18, 110 - j * 12, 235 - j * 25, 0.3)
    end
    for _, side in { -1.2, 1.2 } do
        local ax, az = spot(side, 7.6)
        fx("glow", ax, Y + 2, az, 1.3, 255, 226, 160, 190, 0.3)
    end
    puffed -= dt
    if puffed <= 0 and s.v > 3 then
        puffed = 0.045
        for _, side in { -2.1, 2.1 } do
            local ax, az = spot(side + math.random() * 0.8 - 0.4, -8 - math.random())
            table.insert(puffs, { x = ax, y = Y + 0.4, z = az, t = 0, s = 1.1 + math.random() * 0.7, fire = false })
        end
        local ax, az = spot(0, -12)
        table.insert(puffs, { x = ax, y = Y + 3.4, z = az, t = 0, s = 0.8, fire = true })
    end
    -- The harpoons already in, each with its ballast ploughing the road.
    for i = 1, if stood then 0 else math.min(s.held, 3) do
        if i == 3 then break end
        local q = RINGS[i]
        local ax, az = spot(q[1] * 1.05, q[2])
        local cx, cz = spot(if i == 1 then math.sin(clock * 1.7) * 1.6 else -5.2 + math.sin(clock * 2.1), if i == 1 then -17 else -10)
        local cy = Y + math.abs(math.sin(clock * 6 + i * 2)) * 0.35
        line("fune_w", ax, Y + 1.45, az, cx, cy + 0.65, cz, 0.15, 1.3)
        core.render.model(model("arpione"), ax, Y + 1.45, az, math.atan2(-(ax - cx), -(az - cz)), 1.8)
        core.render.model(model("zavorra"), cx, cy, cz, s.yaw + clock, 1, -travelled / 0.7, 0)
        if math.random() < 0.5 then table.insert(puffs, { x = cx, y = Y + 0.2, z = cz, t = 0, s = 0.9, fire = false }) end
    end
    -- The ring to be taken: red from afar, green when a harpoon reaches it.
    local px, py, pz = core.player_pos(1)
    if s.ring <= 3 and rope == 0 and px and py and pz then
        local q = RINGS[s.ring]
        local ax, az = spot(q[1] * 1.08, q[2])
        local dx, dz = px - bx, pz - bz
        local side, ahead = -dx * hz + dz * hx, dx * hx + dz * hz
        local ok = (ax - px) ^ 2 + (az - pz) ^ 2 < FAR[s.ring] ^ 2 and (if s.ring == 1 then ahead < -7 else side * q[1] > 0 and math.abs(ahead - q[2]) < 8)
        local free = not (s.ring == 3 and math.abs(s.tf - q[2]) < 1.7) and not (s.ring == 2 and #s.bikes > 0)
        local r, g, b = 255, 70, 50
        if ok and free then r, g, b = 90, 255, 120 elseif ok then r, g, b = 255, 190, 60 end
        local beat = 0.8 + 0.2 * math.sin(clock * 8)
        for j = 0, 11 do
            local o = j / 12 * 2 * math.pi + clock * 2
            local up, out = math.sin(o) * 0.95, math.cos(o) * 0.95
            local cx, cz = if s.ring == 1 then ax - hz * out else ax + hx * out, if s.ring == 1 then az + hx * out else az + hz * out
            fx("glow", cx, Y + 1.45 + up, cz, 0.24 * beat, r, g, b, 255, 0.3)
        end
        fx("glow", ax, Y + 1.45, az, 1.5 * beat, r, g, b, 110, 0.3)
        for j = 0, 5 do fx("glow", ax, Y + 7.5 + j * 0.5, az, 0.4 - j * 0.03, r, g, b, 200 - j * 28, 0.3) end
    end
    -- The rope, from the buggy.
    if rope > 0 and px and py and pz then
        if rope < 4 then
            local q = RINGS[rope]
            local ax, az = spot(q[1], q[2])
            local t = 0.02 * math.sin(clock * 50)
            line("fune_w", px, py + 0.9, pz, ax, Y + 1.45 + t, az, 0.12, 1.6)
        else
            local ax, az = spot(0, 8.4)
            line("fune_w", px, py + 0.7, pz, ax, Y + 1.3, az, 0.1, 2)
            for j = 0, 3 do
                local cx, cz = spot((j - 1.5) * 1.2, 8.2)
                fx("sparks", cx, Y + 0.1, cz, 0.8, 255, 200, 120, 200, (clock * 3 + j * 0.3) % 1)
            end
        end
    end
    -- Its side is about to come that way.
    if swipe.side ~= 0 then
        swipe.t += dt
        if swipe.t > swipe.wait + 0.35 then swipe.side = 0 else
            local a = (0.5 + 0.35 * math.sin(swipe.t * (10 + swipe.t * 14))) * math.min(1, swipe.t * 6)
            for j = -2, 2 do
                local ax, az = spot(swipe.side * 4.8, j * 4)
                core.render.model(model("zona_riga_piena"), ax, Y + 0.06, az, s.yaw, 4.4, 0, 0, 0, a)
            end
        end
    end
    -- The raiders' trikes, under them.
    for i, id in s.bikes do
        local ax, ay, az = core.mob_pos(id)
        if ax == nil or ay == nil or az == nil then continue end
        core.render.model(model("biga"), ax, Y + math.abs(math.sin(clock * 15 + i)) * 0.03, az, s.yaw, 1)
        if math.random() < 0.35 then table.insert(puffs, { x = ax - hx * 1.3, y = Y + 0.2, z = az - hz * 1.3, t = 0, s = 0.6, fire = false }) end
        local wait = points[id]
        if wait then
            fx("glow", ax, ay + 2.2, az, 0.4 + 0.3 * math.sin(clock * 30), 255, 60, 50, 255, 0.3)
            for j = 1, 5 do core.render.model(model("zona_piena"), ax + hz * j * 2.1, Y + 0.06, az - hx * j * 2.1, 0, 1.15, 0, 0, 0, math.min(1, (0.95 - wait) * 3 - j * 0.12)) end
        end
    end
end

local function draw()
    local dt = math.clamp(clock - last, 0, 0.1)
    last = clock
    local fx = core.render.fx
    local s = m
    if s then machine(s, dt) end
    for i = #falling, 1, -1 do
        local o = falling[i]
        o.t += dt
        if o.t > o.life + 0.3 then
            table.remove(falling, i)
            continue
        end
        local x, y, z, turn = o.x, Y, o.z, 0.0
        if o.t < o.wait then
            local q = o.t / o.wait
            x, z = o.x0 + (o.x - o.x0) * q, o.z0 + (o.z - o.z0) * q
            y = Y + 2.4 * (1 - q) + math.sin(q * math.pi) * 2.2
            turn = q * 9
        else
            local after = o.t - o.wait
            x, z = o.x + o.fx * after, o.z + o.fz * after
            if after < 0.25 then fx("smoke", x, Y + 0.3, z, 1.4 + after * 4, 200, 160, 110, 200, after * 4) end
        end
        local yaw = math.atan2(-o.fx, -o.fz)
        if o.kind == "bidone" and o.t >= o.wait then turn = -(o.t - o.wait) * 6 end
        local lift = if o.kind == "bidone" then 0.43 else 0
        core.render.model(model(o.kind), x + (if o.kind == "bidone" then math.sin(yaw) * math.sin(turn) * 0.43 else 0), y + lift * (1 - math.cos(turn)), z + (if o.kind == "bidone" then math.cos(yaw) * math.sin(turn) * 0.43 else 0), if o.kind == "bidone" then yaw else tonumber(o.id) or 0, 1, turn, 0)
        local a = if o.t < o.wait then 0.6 + 0.4 * math.sin(o.t * 24) else 0.55
        local gx, gz = if o.t < o.wait then o.x else x, if o.t < o.wait then o.z else z
        core.render.model(model("zona_tonda"), gx, Y + 0.05, gz, 0, 1.9, 0, 0, 0, a)
        core.render.model(model("zona_piena"), gx, Y + 0.065, gz, 0, 1.9 * math.min(1, o.t / o.wait), 0, 0, 0, a)
    end
    for i = #shots, 1, -1 do
        local o = shots[i]
        o.t += dt
        local q = math.min(1, o.t / 0.16)
        if o.hit == "no" and o.t > 0.16 then q = 1 - (o.t - 0.16) / 0.5 end
        if o.t > (if o.hit == "no" then 0.66 elseif o.hit == "anello" then 0.18 else 0.45) then
            table.remove(shots, i)
            continue
        end
        local x, y, z = o.x + (o.tx - o.x) * q, o.y + (o.ty - o.y) * q, o.z + (o.tz - o.z) * q
        local dx, dy, dz = o.tx - o.x, o.ty - o.y, o.tz - o.z
        core.render.model(model("arpione"), x, y, z, math.atan2(-dx, -dz), 1.7, math.atan2(dy, math.sqrt(dx * dx + dz * dz)))
        local px, py, pz = core.player_pos(1)
        if px and py and pz then line("fune_w", px, py + 0.9, pz, x, y, z, 0.3 * q, 1.2) end
        if o.t < 0.08 then fx("glow", o.x, o.y, o.z, 1.6, 255, 220, 150, 255, 0.3) end
        if q > 0.95 and o.hit ~= "no" then fx("sparks", x, y, z, 1.8, 255, 210, 130, 255, math.min(1, o.t * 2)) end
    end
    for i = #copies, 1, -1 do
        -- Another of him: off the deck, down on the road, and gone into black dust.
        local o = copies[i]
        o.t += dt
        if o.t > 3 then
            table.remove(copies, i)
            continue
        end
        local fall = math.min(1, o.t / 0.7)
        local slide = o.v * 0.35 * (1 - math.exp(-o.t * 2))
        local x, z = o.x - math.sin(o.yaw) * slide, o.z - math.cos(o.yaw) * slide
        local gone = math.clamp((o.t - 1.3) / 1.5, 0, 1)
        core.render.model(model("tobia"), x, Y + DECK * (1 - fall * fall) + 0.18 * fall, z, o.yaw + 1.2, 1, -fall * math.pi / 2, 0, 0, 1 - gone, nil, "idle", 0)
        for j = 0, 5 do fx("smoke", x + math.cos(j * 1.1) * gone * 1.4, Y + 0.3 + gone * 1.6 * (j % 3 + 1) / 3, z + math.sin(j * 1.1) * gone * 1.4, 0.6 + gone, 26, 22, 34, 220 * math.sin(gone * math.pi) // 1, 0.4) end
    end
    for i = #flying, 1, -1 do
        local o = flying[i]
        o.t += dt
        if o.t > 2.6 then
            table.remove(flying, i)
            continue
        end
        o.x += o.vx * dt * math.exp(-o.t) + math.cos(o.yaw) * o.side * 5 * dt
        o.z += o.vz * dt * math.exp(-o.t) - math.sin(o.yaw) * o.side * 5 * dt
        core.render.model(model("biga"), o.x, Y + math.max(0.3, 5 * o.t - 6 * o.t * o.t), o.z, o.yaw + o.t * 3, 1, o.t * 4 * math.max(0, 1 - o.t / 2.2), o.side * o.t * 6 * math.max(0, 1 - o.t / 2.4), 0, math.min(1, (2.6 - o.t) * 2))
        fx("smoke", o.x, Y + 0.8, o.z, 1.2, 60, 48, 44, 180, 0.5)
    end
    for i = #puffs, 1, -1 do
        local o = puffs[i]
        o.t += dt
        local t = o.t / (if o.fire then 0.9 else 1.3)
        if t >= 1 or #puffs > 140 and i == 1 then
            table.remove(puffs, i)
            continue
        end
        if o.fire then fx("smoke", o.x, o.y + t * 2, o.z, o.s + t * 2.2, 44, 36, 36, 170 * (1 - t) // 1, t)
        else fx("smoke", o.x, o.y + t * 1.3, o.z, o.s + t * 2.4, 206, 160, 106, 165 * (1 - t) // 1, t) end
    end
    -- On the wide road the storm stands on both sides, and lightens.
    local ex, ey, ez = core.render.eye()
    if ex and ey and ez and ez > L.OPEN then
        local thick = math.min(1, (ez - L.OPEN) / 60)
        -- On the race track, outside it all along.
        local round = (L.beside(ex, ez)) < 24 and ex > 100
        local from = if round then (L.near(ex, ez)) else 0
        for k = 0, 23 do
            local z = ez - ez % 14 + (k // 2 - 4) * 14
            local side = if k % 2 == 0 then -1 else 1
            local swell = math.sin(clock * 0.5 + k * 1.9)
            local x = 0.0
            if round then
                local ax, az, hx, hz = L.track(from - from % 14 + (k - 11) * 14)
                x, z = ax - hz * (40 + swell * 4), az + hx * (40 + swell * 4)
            else x = L.road(z // 1) + side * (34 + swell * 4) end
            fx("smoke", x, Y + 7 + swell * 3 + k % 3 * 5, z, 15, 176, 122, 70, 95 * thick // 1, 0.4)
        end
        flashed -= dt
        if flashed <= 0 then
            flashed = 5 + math.random() * 8
            core.sky_flash(0.6)
        end
    end
end
core.render.pass("wasteland:corsa", 72, draw)

core.hud.pass("wasteland:corsa", 90, function()
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    local function shadow(x: number, y: number, text: string, size: number, r: number, g: number, b: number, a: number)
        core.hud.text(x + 0.0015 * wide, y + 0.002, text, size, 1, 0, 0, 0, a * 0.7 // 1)
        core.hud.text(x, y, text, size, 1, r, g, b, a)
    end
    if near and not driving then shadow(0.5, 0.7, "{key:wasteland:buggy}: sali sul buggy", 0.028, 255, 236, 200, 240) end
    local s = m
    if s and driving and s.ring ~= 5 then
        -- Three harpoons, those in are lit.
        for i = 1, 3 do
            local x, on = 0.5 + (i - 2) * 0.05 * wide, i <= harpoons
            core.hud.rect(x, 0.051, 0.036, 0.012, if on then 255 else 60, if on then 196 else 50, if on then 90 else 46, if on then 250 else 190)
            core.hud.rect(x, 0.051, 0.008, 0.04, if on then 255 else 60, if on then 196 else 50, if on then 90 else 46, if on then 250 else 190)
        end
        if rope > 0 and rope < 4 and holds > 0 then
            local q = held / holds
            core.hud.rect(0.5, 0.651, 0.34, 0.022, 20, 14, 10, 200)
            core.hud.rect(0.5 - 0.166 * (1 - q) * wide, 0.651, 0.332 * q, 0.014, 255 - 150 * q // 1, 150 + 100 * q // 1, 70, 250)
            shadow(0.5, 0.605, "Tieni la corda tesa", 0.024, 255, 236, 200, 240)
        end
    end
    if title_t > 0 and title ~= "" then
        local a = math.clamp(math.min((4 - title_t) * 2, title_t), 0, 1)
        shadow(0.5, 0.3, title, 0.062, 255, 206, 130, 255 * a // 1)
    end
    if cry_t > 0 and cry ~= "" then shadow(0.5, 0.105, cry, 0.027, 255, 240, 214, 250 * math.min(1, cry_t) // 1) end
    if hit > 0 then core.hud.rect(0.5, 0.5, 4, 1.2, 200, 40, 20, 90 * hit // 1) end
    if black >= 0 then
        local a = if black < 1 then black elseif black < 1.6 then 1 else 2.6 - black
        core.hud.rect(0.5, 0.5, 4, 1.2, 24, 14, 8, 255 * math.clamp(a, 0, 1) // 1)
    end
end)
return nil
