--!strict
-- The player's half of the buggy and of the chase (buggy.luau,
-- inseguimento.luau): the camera behind the wheel, Tobia's machine drawn about
-- Tobia himself wherever this machine draws him, the ropes, what falls on the
-- road and the red that says where, and the bar that says how the rope holds.
-- The harpoon's gun on the buggy's roof too, turned to whatever it would take
-- (arpione.luau), whoever is dragged behind, and the race's trikes (gara.luau).
local P = require("./passo")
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

type Machine = { goes: P.Passo, id: number, yaw: number, tyaw: number, tx: number, tf: number, ax: number, af: number, v: number, ring: number, held: number, bikes: { number }, roll: number, heard: number, x: number, z: number }
local m: Machine? = nil
type Falling = { id: string, kind: string, x0: number, z0: number, x: number, z: number, wait: number, life: number, fx: number, fz: number, t: number }
local falling: { Falling } = {}
type Shot = { x: number, y: number, z: number, tx: number, ty: number, tz: number, hit: string, t: number, by: number }
local shots: { Shot } = {}
type Copy = { x: number, z: number, v: number, t: number, yaw: number }
local copies: { Copy } = {}
type Flying = { x: number, z: number, vx: number, vz: number, side: number, t: number, yaw: number }
local flying: { Flying } = {}
type Puff = { x: number, y: number, z: number, t: number, s: number, fire: boolean }
local puffs: { Puff } = {}
-- Whose rope it is: 0, this player's; otherwise the body of who drives, as core.body_spot has it. So with every rope and shot.
local rope, holds, held, ropes = 0, 0.0, 0.0, 0
local swipe = { side = 0, t = 0.0, wait = 1.0 }
local points: { [number]: number } = {}
local black, hit, title, title_t, cry, cry_t, harpoons = -1.0, 0.0, "", 0.0, "", 0.0, 0
local puffed, flashed, travelled = 0.0, 6.0, 0.0
-- The gun: whom it would take, whom it has, and where it points.
local mark = { id = 0, up = 0.0, t = 0.0 }
local towed: { [number]: number } = {}
local dragged: { [number]: { by: number, at: number } } = {}        -- and whom the others drag
local gun = { yaw = 0.0, pitch = 0.0, fired = -9.0, x = 0.0, y = 0.0, z = 0.0, on = false, works = false, winch = 0.0, crank = 0.0 }
local TAU = 2 * math.pi
-- The guns on the others' buggies.
type Gun = { yaw: number, pitch: number, fired: number, winch: number, x: number, y: number, z: number, on: boolean, heard: number }
local others: { [number]: Gun } = {}
type Trike = { id: number, yaw: number, now: number, v: number, spin: number, turn: number, gone: number?, steer: number? }
local race = { on = false, lap = 1, laps = 2, place = 1, of = 4, time = 0.0, goes = false }
local trikes: { Trike } = {}
local count, count_t = 0, 0.0
local behind = 5.0                -- how far behind the wheel the camera is
-- Where the mouse aims, while it does: from the camera, and which way. Left alone, the gun chooses by itself.
local aim = { on = false, x = 0.0, y = 0.0, z = 0.0, dx = 0.0, dy = 0.0, dz = 0.0, next = 0.0 }
local LIFT = 1.1
local function aims(): boolean
    local round, idle = core.view_free(true, LIFT)
    local x, y, z, dx, dy, dz = core.cursor_ray()
    if x == nil then return false end
    aim.x, aim.y, aim.z, aim.dx, aim.dy, aim.dz = x, y, z, dx, dy, dz
    return round ~= nil and (idle < 2.5 or math.abs(round) > 8)
end
local function tells_aim()
    core.net.send(0, if aim.on then string.format("punto\t%.2f\t%.2f\t%.2f\t%.4f\t%.4f\t%.4f", aim.x, aim.y, aim.z, aim.dx, aim.dy, aim.dz) else "punto")
end

core.register_key("wasteland:buggy", "G", "Sali sul buggy o scendi")
core.event.on("core:input", function(ev)
    if ev.action == "key_wasteland:buggy" then core.net.send(0, "buggy")
    elseif driving and ev.action == "mouse_left" then
        aim.on = aims()
        tells_aim()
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
        core.view_free(now, LIFT)
        aim.on = false
        mark.id, gun.on, behind = 0, false, 5
        table.clear(towed)
        core.body_model(0, if now then model("buggy") else 0)
    elseif w[1] == "buggy_qui" then near = w[2] == "1"
    elseif w[1] == "camion" then
        if w[2] == "via" then
            m, rope = nil, 0
            return
        end
        local s: Machine = if m and m.id == n(2) then m else
            { goes = P.new(), id = n(2), yaw = n(3), tyaw = n(3), tx = n(4), tf = n(5), ax = n(4), af = n(5), v = 0, ring = 1, held = 0, bikes = {}, roll = 0, heard = 0, x = 0, z = 0 }
        m = s
        -- 5: it stands there, and he is about it: what comes is where it is, and not where he is on it.
        local stood = s.ring == 5
        s.tyaw, s.ax, s.af, s.v, s.ring, s.held, s.heard = n(3), n(4), n(5), n(6), n(7), n(8), clock
        local at = { s.tyaw, s.ax, s.af }
        if stood and s.ring ~= 5 then P.put(s.goes, clock, at) else P.says(s.goes, clock, at, { true }) end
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
    elseif w[1] == "tiro" then table.insert(shots, { x = n(2), y = n(3), z = n(4), tx = n(5), ty = n(6), tz = n(7), hit = w[8], t = 0, by = n(9) })
        if n(9) == 0 then gun.fired = clock elseif others[n(9)] then others[n(9)].fired = clock end
    elseif w[1] == "mira" then mark = { id = n(2), up = n(3), t = 0 }
    elseif w[1] == "traina" then
        if n(4) == 0 then towed[n(2)] = if w[3] == "1" then clock else nil else dragged[n(2)] = if w[3] == "1" then { by = n(4), at = clock } else nil end
    elseif w[1] == "guidano" then
        for i = 2, #w do
            local o = others[n(i)] or { yaw = 0, pitch = 0.03, fired = -9, winch = 0, x = 0, y = 0, z = 0, on = false, heard = 0 }
            o.heard = clock
            others[n(i)] = o
        end
    elseif w[1] == "conto" then count, count_t = n(2), 1
    elseif w[1] == "gara" then
        race.on = w[2] == "1"
        if not race.on then
            trikes = {}
            return
        end
        race.lap, race.laps, race.place, race.of, race.time, race.goes = n(3), n(4), n(5), n(6), n(7), w[8] == "1"
        for k = 0, (#w - 8) // 4 - 1 do
            local id, yaw = n(9 + k * 4), n(10 + k * 4)
            local o = trikes[k + 1]
            if o == nil or o.id ~= id then
                local new: Trike = { id = id, yaw = yaw, now = yaw, v = 0, spin = 0, turn = 0 }
                o = new
                trikes[k + 1] = new
            end
            o.yaw, o.v, o.spin = yaw, n(11 + k * 4), n(12 + k * 4)
        end
    elseif w[1] == "corda" then rope, holds, held, ropes = n(2), n(3), 0, n(4)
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
    count_t -= ev.dt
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

-- The gun in its pieces (tools/make_veicoli.py), every one of them on the buggy as it is drawn in this very picture
-- (core.body_spot), and so never off its roof: the ring and the fork turn about its foot, the cradle tips in the fork,
-- the winch turns, the two arms are bent and let go. By their places on the buggy, in metres: up, and ahead.
local FOOT, ALONG, TRUNNION, DRUM, BED = 1.58, -0.18, 0.26, 0.16, 0.08
local PIVOT, TIP = { 0.1, 0.44, 0.06 }, { 0.34, -0.22 }        -- of an arm, on the cradle: aside, ahead, up; its end from there: aside, ahead
local CRANK = { 0.37, 1.28, -0.66 }                            -- the crank behind, for whoever rides there
local RELOADS = 0.95
local function fixed(id: number, name: string, right: number, up: number, ahead: number, yaw: number, pitch: number, roll: number?)
    local x, y, z, a, b, c = core.body_spot(id, right, up, ahead, yaw, pitch, roll or 0)
    if x then core.render.model(model(name), x, y, z, a, 1, b, c) end
end
local function soft(t: number): number
    t = math.clamp(t, 0, 1)
    return t * t * (3 - 2 * t)
end
-- That gun, turned so on that body, so long after its shot. Answers where the rope leaves it.
local function cannon(id: number, yaw: number, pitch: number, since: number, winch: number): (number?, number, number)
    -- It jumps back and up as it fires, and the arms whip; then the winch bends them again, and the next harpoon is slid in.
    local kick = if since < 1 then math.exp(-since * 9) else 0
    pitch += kick * 0.22 * math.cos(since * 26)
    local bent = if since < 0.34 then 0 else soft((since - 0.34) / 0.5)
    local whip = if since < 0.5 then math.exp(-since * 10) * math.cos(since * 70) * 0.22 else 0
    local cp, sp, cy, sy = math.cos(pitch), math.sin(pitch), math.cos(yaw), math.sin(yaw)
    -- From the cradle's own right, up and ahead to the buggy's.
    local function on(r: number, u: number, a: number): (number, number, number)
        a -= kick * 0.09
        local far = a * cp - u * sp
        return r * cy - far * sy, FOOT + TRUNNION + a * sp + u * cp, ALONG + r * sy + far * cy
    end
    fixed(id, "torretta", 0, FOOT, ALONG, yaw, 0)
    fixed(id, "torretta_argano", 0, FOOT + DRUM, ALONG, yaw, winch)
    local r0, u0, a0 = on(0, 0, 0)
    fixed(id, "torretta_culla", r0, u0, a0, yaw, pitch)
    local nx, ny, nz = core.body_spot(id, on(0, BED, 0.26 - 0.5 * bent))
    for _, s in { -1, 1 } do
        local q = s * (0.28 - 0.62 * bent + whip)
        local r, u, a = on(s * PIVOT[1], PIVOT[3], PIVOT[2])
        -- Turned about what is up on the cradle: yaw, pitch and this one more, as one yaw, pitch and roll.
        local cq, sq = math.cos(q), math.sin(q)
        fixed(id, if s > 0 then "torretta_braccio_d" else "torretta_braccio_s", r, u, a,
            math.atan2(cy * sq + sy * cp * cq, cy * cp * cq - sy * sq), math.asin(math.clamp(sp * cq, -1, 1)), math.atan2(sp * sq, cp))
        local tx, ty, tz = core.body_spot(id, on(s * PIVOT[1] + s * TIP[1] * cq - TIP[2] * sq, PIVOT[3] + 0.02, PIVOT[2] + s * TIP[1] * sq + TIP[2] * cq))
        if tx and nx then line("fune_w", tx, ty, tz, nx, ny, nz, 0, 0.6) end
    end
    if since > 0.55 then
        local left = 1 - soft((since - 0.55) / (RELOADS - 0.55))
        local r, u, a = on(0, BED + 0.1 * left, -0.45 * left)
        fixed(id, "arpione", r, u, a, yaw, pitch)
    end
    local x, y, z = core.body_spot(id, on(0, BED, 0.1))
    return x, y, z
end
-- Where a rope of theirs starts from; nothing, when their buggy is not in this picture.
local function mouth(by: number): (number?, number, number)
    if by == 0 then
        if gun.on then return gun.x, gun.y, gun.z end
        return nil, 0, 0
    end
    local o = others[by]
    if o and o.on then return o.x, o.y, o.z end
    local x, y, z = core.body_spot(by, 0, FOOT + TRUNNION, ALONG)
    return x, y, z
end
-- How a gun on that buggy is turned to point there: yaw and pitch.
local function points_at(id: number, ox: number, oy: number, oz: number, tx: number, ty: number, tz: number): (number, number)
    -- That place from the gun's own, along the buggy's right, up and ahead.
    local dx, dy, dz = tx - ox, ty - oy, tz - oz
    local along = { 0.0, 0.0, 0.0 }
    for i, w in { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } } do
        local ax, ay, az = core.body_spot(id, w[1], FOOT + TRUNNION + w[2], ALONG + w[3])
        if ax then along[i] = dx * (ax - ox) + dy * (ay - oy) + dz * (az - oz) end
    end
    return math.atan2(-along[1], along[3]), math.clamp(math.atan2(along[2], math.sqrt(along[1] ^ 2 + along[3] ^ 2)), -0.35, 0.8)
end
-- What another file has a rope of theirs tied to (divora.luau), for their gun to look at.
local tied: { [number]: { x: number, y: number, z: number, at: number } } = {}
-- The others' guns: they look at what they have just been fired at, at what they hold, or ahead.
local function theirs(dt: number)
    for id, o in others do
        local ox, oy, oz = core.body_spot(id, 0, FOOT + TRUNNION, ALONG)
        o.on = ox ~= nil
        if clock - o.heard > 1.2 then
            others[id] = nil
            continue
        end
        if ox == nil then continue end
        local tx: number?, ty, tz = nil, 0.0, 0.0
        for _, s in shots do if s.by == id then tx, ty, tz = s.tx, s.ty, s.tz end end
        local truck = m
        if tx == nil and rope > 0 and ropes == id and truck then tx, ty, tz = truck.x, Y + 1.5, truck.z end
        local held_by = tied[id]
        if tx == nil and held_by and clock - held_by.at < 0.3 then tx, ty, tz = held_by.x, held_by.y, held_by.z end
        if tx == nil then
            for who, d in dragged do
                local ax, ay, az = core.mob_pos(who)
                if d.by == id and ax and ay and az then tx, ty, tz = ax, ay + 0.4, az end
            end
        end
        local yaw, pitch = 0.0, 0.03
        if tx then yaw, pitch = points_at(id, ox, oy, oz, tx, ty, tz) end
        local q = 1 - math.exp(-dt * 12)
        o.yaw = turned(o.yaw, yaw, q)
        o.pitch += (pitch - o.pitch) * q
        local since = clock - o.fired
        o.winch += dt * (if since < 0.2 then -70 elseif since < RELOADS then 24 elseif tx then 5 else 0)
        local gx, gy, gz = cannon(id, o.yaw, o.pitch, since, o.winch)
        if gx then o.x, o.y, o.z = gx, gy, gz end
        fixed(id, "manovella", CRANK[1], CRANK[2], CRANK[3], 0, 0)
    end
end
-- Somebody dragged, on their rope: it holds them by the hands, which are out ahead of them (the clip "trascinato").
local REACH, HIGH = 1.05, 0.42
local function hauled(id: number, by: number): boolean
    local ax, ay, az = core.mob_pos(id)
    if ax == nil or ay == nil or az == nil then return false end
    local gx, gy, gz = mouth(by)
    if gx then
        local dx, dz = gx - ax, gz - az
        local far = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
        local hx, hy, hz = ax + dx / far * REACH, ay + HIGH, az + dz / far * REACH
        line("fune_w", gx, gy, gz, hx, hy, hz, 0.08, 1.4)
        core.render.model(model("arpione"), hx, hy, hz, math.atan2(dx, dz), 1.4, -0.3, 0)
    end
    if math.random() < 0.4 then table.insert(puffs, { x = ax, y = ay + 0.1, z = az, t = 0, s = 0.7, fire = false }) end
    return true
end
local function drags()
    for id, at in towed do if not hauled(id, 0) and clock - at > 1 then towed[id] = nil end end
    for id, d in dragged do if not hauled(id, d.by) and clock - d.at > 1 then dragged[id] = nil end end
end
local function shoots(dt: number)
    local ox, oy, oz = core.body_spot(0, 0, FOOT + TRUNNION, ALONG)
    if not driving or ox == nil then
        gun.on = false
        return
    end
    local fx = core.render.fx
    local was = aim.on
    aim.on = aims()
    aim.next -= dt
    if aim.on and aim.next <= 0 or was ~= aim.on then
        aim.next = 0.1
        tells_aim()
    end
    -- Where it points: after what it has just been fired at, at whom it has, at whom it would take; or ahead.
    local tx: number?, ty, tz = nil, 0.0, 0.0
    for _, o in shots do if o.by == 0 then tx, ty, tz = o.tx, o.ty, o.tz end end
    if tx == nil and rope > 0 and ropes == 0 and m then tx, ty, tz = m.x, Y + 1.5, m.z end
    if tx == nil and mark.id ~= 0 then
        local ax, ay, az = core.mob_pos(mark.id)
        if ax and ay and az then tx, ty, tz = ax, ay + mark.up, az end
    end
    if tx == nil and aim.on then tx, ty, tz = aim.x + aim.dx * 30, aim.y + aim.dy * 30, aim.z + aim.dz * 30 end
    if tx == nil then
        for id in towed do
            local ax, ay, az = core.mob_pos(id)
            if ax and ay and az then tx, ty, tz = ax, ay + 0.4, az end
        end
    end
    -- At rest it looks about a little by itself.
    local yaw: number, pitch: number = math.sin(clock * 0.7) * 0.05, 0.03
    if tx then yaw, pitch = points_at(0, ox, oy, oz, tx, ty, tz) end
    if not gun.on then gun.yaw, gun.pitch, gun.on = yaw, pitch, true end
    local q = 1 - math.exp(-dt * 12)
    gun.yaw = turned(gun.yaw, yaw, q)
    gun.pitch += (pitch - gun.pitch) * q
    local since = clock - gun.fired
    -- The winch: out it runs with the harpoon, then winds; and pulls for as long as there is somebody at the end of the rope.
    gun.works = since > 0.3 and since < RELOADS + 0.1 or rope > 0 and ropes == 0 or next(towed) ~= nil
    gun.winch += dt * (if since < 0.2 then -70 elseif since < RELOADS then 24 elseif gun.works then 5 else 0)
    if gun.works or gun.crank % TAU > 0.3 then gun.crank = (gun.crank + dt * TAU / 0.6) % TAU else gun.crank = 0 end
    local gx, gy, gz = cannon(0, gun.yaw, gun.pitch, since, gun.winch)
    if gx then gun.x, gun.y, gun.z = gx, gy, gz end
    fixed(0, "manovella", CRANK[1], CRANK[2], CRANK[3], 0, gun.crank)
    -- From further back while somebody is, or they would be behind who looks.
    local want = if next(towed) then 11.5 else 5
    if math.abs(want - behind) > 0.01 then
        behind += (want - behind) * (1 - math.exp(-dt * 3))
        core.view(behind)
    end
    -- And the mark on whom it would take.
    if mark.id == 0 or since < 0.4 then return end
    mark.t += dt
    local ax, ay, az = core.mob_pos(mark.id)
    if ax == nil or ay == nil or az == nil then return end
    local r = 0.95 + 0.5 * math.max(0, 1 - mark.t * 5) + 0.06 * math.sin(clock * 7)
    local dx, dz = ax - gun.x, az - gun.z
    local far = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
    local sx, sz = -dz / far, dx / far
    for _, s in { -1, 1 } do
        for _, u in { -1, 1 } do
            for j = 0, 2 do
                local e = j * 0.13
                fx("glow", ax + sx * s * (r - e), ay + mark.up + u * r, az + sz * s * (r - e), 0.17, 255, 206, 96, 255, 0.3)
                if j > 0 then fx("glow", ax + sx * s * r, ay + mark.up + u * (r - e), az + sz * s * r, 0.17, 255, 206, 96, 255, 0.3) end
            end
        end
    end
end
-- A trike, standing on the ground, and its three wheels: `gone` is how far it has rolled, `steer` where the one in front points.
local function trike(x: number, y: number, z: number, yaw: number, gone: number, steer: number, who: number?)
    core.render.model(model(if who then "biga_telaio_" .. who else "biga_telaio"), x, y, z, yaw, 1)
    local s, c = math.sin(yaw), math.cos(yaw)
    core.render.model(model("biga_avanti"), x - s * 1.6, y + 0.4, z - c * 1.6, yaw + steer, 1, -gone / 0.42 % (2 * math.pi), 0)
    for _, side in { -0.6, 0.6 } do
        core.render.model(model("biga_dietro"), x + s * 0.72 + c * side, y + 0.44, z + c * 0.72 - s * side, yaw, 1, -gone / 0.46 % (2 * math.pi), 0)
    end
end
-- The trikes of the race, under those who ride them.
local function races(dt: number)
    for i, o in trikes do
        local x, y, z = core.mob_pos(o.id)
        if x == nil or y == nil or z == nil then continue end
        local was = o.now
        o.now = turned(o.now, o.yaw, 1 - math.exp(-dt * 10))
        -- Its front wheel into the bend, more than it would have to, so that it is seen.
        local bend = ((o.now - was + math.pi) % (2 * math.pi) - math.pi) / math.max(dt, 0.001)
        local steer = (o.steer or 0) + (math.clamp(bend * 1.3, -0.5, 0.5) - (o.steer or 0)) * (1 - math.exp(-dt * 6))
        local gone = (o.gone or 0) + o.v * dt
        o.steer, o.gone = steer, gone
        o.turn = if o.spin > 0 then o.turn + dt * 11 * math.min(1, o.spin) else o.turn + ((-o.turn + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-dt * 8))
        trike(x, Y + math.abs(math.sin(clock * 15 + i)) * 0.03 * math.min(1, o.v / 5), z, o.now + o.turn, gone, steer, math.min(i, 3))
        if o.v > 4 and math.random() < 0.4 then table.insert(puffs, { x = x + math.sin(o.now) * 1.3, y = Y + 0.2, z = z + math.cos(o.now) * 1.3, t = 0, s = 0.7, fire = false }) end
        if o.spin > 0 then core.render.fx("sparks", x, Y + 0.2, z, 0.9, 255, 200, 120, 220, (clock * 3) % 1) end
    end
end

local function machine(s: Machine, dt: number)
    local fx = core.render.fx
    local x, y, z = core.mob_pos(s.id)
    if x == nil or y == nil or z == nil then return end
    local k = 1 - math.exp(-dt * 14)
    local was = s.yaw
    local at = P.at(s.goes, clock)
    s.yaw, s.tx, s.tf = at[1], at[2], at[3]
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
    -- The rope, from the buggy of who fired it.
    local gx, gy, gz = mouth(ropes)
    if rope > 0 and gx then
        if rope < 4 then
            local q = RINGS[rope]
            local ax, az = spot(q[1], q[2])
            local t = 0.02 * math.sin(clock * 50)
            line("fune_w", gx, gy, gz, ax, Y + 1.45 + t, az, 0.12, 1.6)
        else
            local ax, az = spot(0, 8.4)
            line("fune_w", gx, gy, gz, ax, Y + 1.3, az, 0.1, 2)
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
        trike(ax, Y + math.abs(math.sin(clock * 15 + i)) * 0.03, az, s.yaw, travelled, 0)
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
    shoots(dt)
    theirs(dt)
    if s then machine(s, dt) end
    drags()
    races(dt)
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
        if o.t > (if o.hit == "no" then 0.66 elseif o.hit == "anello" or o.hit == "preso" then 0.18 else 0.45) then
            table.remove(shots, i)
            continue
        end
        local gx, gy, gz = mouth(o.by)
        if gx then o.x, o.y, o.z = gx, gy, gz end
        local x, y, z = o.x + (o.tx - o.x) * q, o.y + (o.ty - o.y) * q, o.z + (o.tz - o.z) * q
        local dx, dy, dz = o.tx - o.x, o.ty - o.y, o.tz - o.z
        core.render.model(model("arpione"), x, y, z, math.atan2(-dx, -dz), 1.7, math.atan2(dy, math.sqrt(dx * dx + dz * dz)))
        line("fune_w", o.x, o.y, o.z, x, y, z, 0.3 * q, 1.2)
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
        if rope > 0 and rope < 4 and ropes == 0 and holds > 0 then
            local q = held / holds
            core.hud.rect(0.5, 0.651, 0.34, 0.022, 20, 14, 10, 200)
            core.hud.rect(0.5 - 0.166 * (1 - q) * wide, 0.651, 0.332 * q, 0.014, 255 - 150 * q // 1, 150 + 100 * q // 1, 70, 250)
            shadow(0.5, 0.605, "Tieni la corda tesa", 0.024, 255, 236, 200, 240)
        end
    end
    if driving and gun.on then
        -- What the mouse points: bright while it aims, and gold on somebody it would take.
        local a = if aim.on then 245 else 150
        local g, b = if mark.id ~= 0 then 206 else 244, if mark.id ~= 0 then 96 else 232
        for _, dark in { true, false } do
            local e = if dark then 0.0035 else 0
            local r0, g0, b0, a0 = if dark then 20 else 255, if dark then 12 else g, if dark then 8 else b, if dark then a * 0.7 // 1 else a
            for _, s in { -1, 1 } do
                core.hud.rect(0.5 + s * 0.018 * wide, 0.5, (0.015 + e) * wide, 0.0045 + e, r0, g0, b0, a0)
                core.hud.rect(0.5, 0.5 + s * 0.018, (0.0045 + e) * wide, 0.015 + e, r0, g0, b0, a0)
            end
            core.hud.rect(0.5, 0.5, (0.004 + e) * wide, 0.004 + e, r0, g0, b0, a0)
        end
    end
    if race.on and driving then
        local place = `{race.place}°`
        shadow(0.5 - 0.17 * wide, 0.05, place, 0.052, 255, if race.place == 1 then 214 else 236, if race.place == 1 then 110 else 220, 250)
        shadow(0.5, 0.05, `Giro {race.lap} di {race.laps}`, 0.03, 255, 236, 200, 245)
        shadow(0.5 + 0.17 * wide, 0.05, string.format("%d:%04.1f", race.time // 60, race.time % 60), 0.03, 255, 236, 200, 245)
    end
    if count_t > 0 then
        local a = math.clamp(count_t * 1.6, 0, 1)
        shadow(0.5, 0.36, if count > 0 then tostring(count) else "Via!", 0.12 + 0.05 * (1 - a), 255, 206, 110, 255 * a // 1)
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
-- For divora.luau: where a rope starts from; the crank, whether it is being turned and how far round it is.
return {
    -- Of whoever's buggy (0, this player's), and what it is tied to; nothing, when it is not in this picture.
    mouth = function(by: number, x: number, y: number, z: number): (number?, number, number)
        tied[by] = { x = x, y = y, z = z, at = clock }
        return mouth(by)
    end,
    crank = function(): (boolean, number) return gun.works, gun.crank / TAU end,
    works = function() gun.works = true end,
    -- For pubblico.luau.
    line = line, model = model,
    trikes = function(): { Trike } return trikes end,
    racing = function(): boolean return race.on and race.goes and driving end,
    racing_for = function(): number return race.time end,
}
