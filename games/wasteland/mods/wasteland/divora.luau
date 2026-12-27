--!strict
-- The player's half of the Road Eater (divoratore.luau): all of it drawn along
-- the line the server lays (verme.luau), the red that says where it strikes,
-- the fire and the sand, Tobia behind the wheel, on its back and in its mouth,
-- his copies, and a mirror to see it by when it comes after.
local corsa = require("./corsa")
local L = require("./layout")
local V = require("./verme")
local Y = L.G + 1
local ids: { [string]: number } = {}
local function model(name: string): number
    local m = ids[name] or 0
    if m == 0 then
        m = core.model_id("wasteland:" .. name)
        ids[name] = m
    end
    return m
end
local clock, last = 0.0, 0.0
type Worm = { head: number, to: number, v: number, does: string, part: number, inside: number, pulls: number, heard: number, open: number, spin: number, on: boolean }
local w: Worm? = nil
local places: { V.Place } = {}
local swing: V.Swing? = nil
local torn: { [number]: boolean } = {}
type Fire = { at: number, side: number, t: number, wait: number }
local fires: { Fire } = {}
type Tank = { x: number, y: number, z: number, vx: number, vy: number, vz: number, t: number, yaw: number }
local tanks: { Tank } = {}
type Copy = { id: string, from: number, to: number, t: number, long: number, arm: string, arm_at: number, arm_t: number, wait: number, low: number }
local copies: { Copy } = {}
type Puff = { kind: string, x: number, y: number, z: number, vx: number, vy: number, vz: number, t: number, long: number, s: number }
local puffs: { Puff } = {}
local breach = { x = 0.0, z = 0.0, t = -1.0, wait = 1.0, r = 7.0 }
local fan = { odd = 0, t = -1.0, wait = 1.0, long = 1.0 }
local rope = { what = "no", i = 0, long = 0.0, t = 0.0, by = 0 }        -- by: whose it is, as corsa.luau has it
local where, laugh, struck = "", 0.0, -1.0
local rider, oil, pulse, dead, shake = 0.0, false, 0.0, -1.0, 0.0
local me = { x = 0.0, z = 0.0, yaw = math.pi, seen = false }
-- Him on the back of the buggy: what he is doing, since when, and what he was doing before; and how the buggy goes.
local aboard = { on = false, clip = "", t = 0.0, was = "", was_t = 0.0, tie = 9.0, jolt = false, y = 0.0, yaw = 0.0, rise = 0.0, slow = 0.0, bend = 0.0, v = 0.0, last = 0.0 }
-- In the air between the buggy and what he fights: which way, since when, and from where.
local leap = { way = "", t = 0.0, long = 0.0, waits = 0.0, x = 0.0, y = 0.0, z = 0.0, yaw = 0.0 }

local function puff(kind: string, x: number, y: number, z: number, s: number, long: number, vx: number?, vy: number?, vz: number?)
    if #puffs > 260 then table.remove(puffs, 1) end
    table.insert(puffs, { kind = kind, x = x, y = y, z = z, vx = vx or 0, vy = vy or 1, vz = vz or 0, t = 0, long = long, s = s })
end
local function at(behind: number): (number, number, number)
    local s = w
    return V.point(places, if s then s.head else 0, behind, swing)
end

core.event.on("core:net_message", function(ev)
    local m = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(m[i]) or 0 end
    if m[1] == "verme" then
        if m[2] == "via" then
            w, where = nil, ""
            places, fires, copies, swing = {}, {}, {}, nil
            torn, dead = {}, -1
            return
        end
        local s: Worm = w or { head = n(2), to = n(2), v = 0, does = "", part = 1, inside = 0, pulls = 0, heard = 0, open = 0.95, spin = 0, on = false }
        w = s
        s.to, s.v, s.does, s.part, s.inside, s.pulls, s.heard = n(2), n(3), m[4], n(5), n(6), n(7), clock
        if math.abs(s.to - s.head) > 14 then s.head = s.to end
    elseif m[1] == "linea" then
        local new: { V.Place } = {}
        for i = 2, #m do
            local q = string.split(m[i], ",")
            table.insert(new, { z = tonumber(q[1]) or 0, side = tonumber(q[2]) or 0, y = tonumber(q[3]) or 0 })
        end
        places = new
    elseif m[1] == "calma" then fires, swing, copies, fan.t = {}, nil, {}, -1
    elseif m[1] == "parte" then if n(2) ~= 2 then where = "" end
    elseif m[1] == "sfonda" then breach = { x = n(2), z = n(3), t = 0, wait = n(4), r = n(5) }
    elseif m[1] == "vampa" then table.insert(fires, { at = n(2), side = n(3), t = 0, wait = n(4) })
    elseif m[1] == "frusta" then swing = { at = n(2), dir = n(3), t = 0, wait = n(4) }
    elseif m[1] == "strappa" then
        local k = n(2)
        torn[k] = true
        rope.what = "no"
        if n(3) ~= 0 then
            local x, y, z = at(V.behind(V.CISTERNS[k]))
            table.insert(tanks, { x = x, y = y + 1, z = z, vx = n(3) * 7, vy = 8, vz = (if w then w.v else 0) * 0.5, t = 0, yaw = math.pi })
            for _ = 1, 10 do puff("olio", x, y + 1, z, 1.2, 1.4, math.random() * 8 - 4 + n(3) * 3, math.random() * 6, math.random() * 6) end
        end
    elseif m[1] == "fune" then rope = { what = m[2], i = n(3), long = n(4), t = 0, by = n(5) }
    elseif m[1] == "tobia" then
        if where ~= "" and where ~= "dietro" and m[2] == "dietro" and w then leap.way, leap.t, leap.long = "torna", 0, 0 end
        where = m[2]
    elseif m[1] == "botta" then aboard.jolt = true
    elseif m[1] == "copia_v" then
        struck, laugh = 0, 2.2
        table.insert(copies, { id = m[2], from = n(3), to = n(4), t = -n(6), long = n(5), arm = "", arm_at = 0, arm_t = 0, wait = 1, low = 0 })
    elseif m[1] == "braccio" then
        for _, c in copies do
            if c.id ~= m[2] then continue end
            c.arm, c.arm_t = m[3], 0
            if m[3] == "alza" then c.arm_at, c.wait = n(4), n(5) end
        end
    elseif m[1] == "dentro" then
        for i, c in copies do
            if c.id == m[2] then
                local x, y, z = at(c.to)
                for _ = 1, 9 do puff("fuoco", x, y + 2, z, 1.1, 0.8, math.random() * 6 - 3, 3 + math.random() * 5, math.random() * 6 - 3) end
                table.remove(copies, i)
                break
            end
        end
    elseif m[1] == "ventaglio" then fan = { odd = n(2), t = 0, wait = n(3), long = n(4) }
    elseif m[1] == "incastra" then
        shake = 1
        local x, _, z = at(0)
        for i = 1, 26 do puff("sabbia", x + math.cos(i) * 8, Y + 1, z + math.sin(i) * 3, 2.6, 1.8, math.cos(i) * 5, 2 + i % 4, 3) end
    elseif m[1] == "aperta" then if w then w.on = m[2] == "1" end
    elseif m[1] == "cuore" then
        pulse, shake = 1, 1
        local x, y, z = at(-2)
        for _ = 1, 22 do puff("fuoco", x, y, z, 1.6, 1.1, math.random() * 14 - 7, math.random() * 9 - 1, math.random() * 14) end
    elseif m[1] == "morde" then shake = 1
    elseif m[1] == "muore" then dead = 0
    elseif m[1] == "passeggero" then rider = 3
    elseif m[1] == "petrolio" then oil = true
    end
end)
core.event.on("core:tick", function(ev)
    clock += ev.dt
    rider -= ev.dt
    laugh -= ev.dt
    shake = math.max(0, shake - ev.dt * 1.2)
    pulse = math.max(0, pulse - ev.dt * 0.6)
    if rope.what ~= "no" then rope.t += ev.dt end
    if dead >= 0 then dead += ev.dt end
    if w and clock - w.heard > 1.5 then w = nil end
end)

-- Him, or another of him: with a face, which the body has not of its own.
type Pose = { clip: string, t: number, over: string?, over_t: number?, mix: number?, roll: number? }
local function tobia(x: number, y: number, z: number, yaw: number, laughs: boolean, clip: string | Pose, gone: number?, pitch: number?, tint: number?)
    local p: Pose = if type(clip) == "table" then clip else { clip = if laughs then "laugh" else clip, t = clock % 60 }
    local body = model("tobia")
    core.render.model(body, x, y, z, yaw, 1, pitch or 0, p.roll or 0, gone or 0, 1, tint, p.clip, p.t, p.over, p.over_t, p.mix)
    if (gone or 0) > 0.6 then return end
    for _, face in { if laughs then "tobia_eyes_mad" elseif clock % 4 < 0.12 then "tobia_eyes_shut" else "tobia_eyes_plain", if laughs then "tobia_mouth_mad" else "tobia_mouth_plain" } do
        core.render.model(model(face), x, y, z, yaw, 1, pitch or 0, p.roll or 0, 0, 1, 0, p.clip, p.t, p.over, p.over_t, p.mix, body)
    end
end
local function line(ax: number, ay: number, az: number, bx: number, by: number, bz: number, sag: number, thick: number)
    local dx, dy, dz = bx - ax, by - ay, bz - az
    local n = math.clamp(math.ceil(math.sqrt(dx * dx + dy * dy + dz * dz) / 0.6), 1, 60)
    local ox, oy, oz = ax, ay, az
    for i = 1, n do
        local q = i / n
        local x, y, z = ax + dx * q, ay + dy * q - math.sin(q * math.pi) * sag, az + dz * q
        local vx, vy, vz = x - ox, y - oy, z - oz
        core.render.model(model("fune_w"), (x + ox) / 2, (y + oy) / 2, (z + oz) / 2, math.atan2(-vx, -vz), thick, math.atan2(vy, math.sqrt(vx * vx + vz * vz)), 0)
        ox, oy, oz = x, y, z
    end
end

local stand: (Worm) -> (number, number, number)
-- One thing after another of what he does: the new clip comes in over the old, a fifth of a second.
type Track = { clip: string, t: number, was: string, was_t: number, since: number }
local function then_does(o: Track, clip: string, t: number, dt: number): Pose
    if o.clip ~= clip then o.was, o.was_t, o.clip, o.since = o.clip, o.t, clip, 0 end
    o.t = t
    o.since += dt
    if o.was == "" or o.since >= 0.2 then return { clip = clip, t = t } end
    return { clip = o.was, t = o.was_t, over = clip, over_t = t, mix = o.since / 0.2 }
end
-- A place of the head's own (right, up, ahead) in the world, and which way it looks: as it was last drawn.
local lip: ((number, number, number) -> (number, number, number))? = nil
local lip_y, lip_yaw = 0.0, 0.0
-- How hard it bites on whoever holds it open, 0 to 1.
local function bites(): number return math.max(0, math.sin(clock * 4.4)) ^ 3 end

-- Eight petals about the mouth: how far each is folded ahead of it, in radians.
local function head(s: Worm, dt: number, gone: number)
    local fx = core.render.fx
    local ax, ay, az = at(0)
    if ay < Y - 6 then return end
    local bx, by, bz = at(6)
    local dx, dy, dz = ax - bx, ay - by, az - bz
    local flat = math.sqrt(dx * dx + dz * dz)
    local yaw, pitch = math.atan2(-dx, -dz), math.atan2(dy, flat)
    local cy, sy, cp, sp = math.cos(yaw), math.sin(yaw), math.cos(pitch), math.sin(pitch)
    -- A place of the head's own: right, up, ahead, as the engine turns a model (pitch, then yaw).
    local function spot(r: number, u: number, a: number): (number, number, number)
        local y2, z2 = u * cp + a * sp, u * sp - a * cp
        return ax + r * cy + z2 * sy, ay + y2, az - r * sy + z2 * cy
    end
    lip, lip_y, lip_yaw = spot, ay, yaw
    local hard = shake * 0.12
    ax += math.sin(clock * 47) * hard
    ay += math.sin(clock * 39) * hard
    local want = if s.on then 0.05 + 0.12 * bites() elseif s.does == "sputa" or s.does == "fuoco" then 0.45 elseif s.does == "incastra" then 0.2 elseif s.part == 3 then 0.8 + math.sin(clock * 9) * 0.12 else 0.75
    if s.does == "muore" then want = 0.1 end
    s.open += (want - s.open) * (1 - math.exp(-dt * 6))
    s.spin += dt * (if s.on or dead >= 0 then 0.25 else 3.5)
    core.render.model(model("verme_collo"), ax, ay, az, yaw, 1, pitch, 0, gone)
    core.render.model(model("verme_gola"), ax, ay, az, yaw, 1, pitch, 0, gone)
    local x1, y1, z1 = spot(0, 0, 0.2)
    core.render.model(model("verme_denti"), x1, y1, z1, yaw, 1, pitch, s.spin, gone)
    local x2, y2, z2 = spot(0, 0, -1.4)
    core.render.model(model("verme_denti"), x2, y2, z2, yaw, 0.82, pitch, -s.spin * 1.3, gone)
    -- The heart: it comes up when the mouth is held open, and out with the third pull.
    local beat = 1 + 0.08 * math.max(0, math.sin(clock * (5 + s.pulls * 3)))
    if dead < 0 then
        local x3, y3, z3 = spot(0, 0, if s.on then -0.4 else -3)
        core.render.model(model("verme_cuore"), x3, y3, z3, yaw, 0.9 * beat, pitch, clock * 0.7)
        fx("glow", x3, y3, z3, (if s.on then 5 else 3.4) * beat, 255, 120, 40, 190, 0.3)
        if s.on and rope.what == "no" then
            for j = 0, 13 do
                local o = j / 14 * 2 * math.pi + clock * 2
                local gx, gy, gz = spot(math.cos(o) * 2, math.sin(o) * 2, 0.8)
                fx("glow", gx, gy, gz, 0.35, 90, 255, 120, 255, 0.3)
            end
            for j = 0, 5 do fx("glow", x3, y3 + 7.5 + j * 0.6, z3, 0.5 - j * 0.04, 90, 255, 120, 220 - j * 30, 0.3) end
        end
    end
    -- The engine turns a model by its roll, then its pitch, then its yaw: a petal is the head's turn after its own.
    for k = 0, 7 do
        local r = k * math.pi / 4
        local o = s.open + math.sin(clock * 5 + k * 1.7) * 0.035
        local cr, sr, co, so = math.cos(r), math.sin(r), math.cos(o), math.sin(o)
        -- Its own axes in the head's: right, up, back (the model's x, y, z).
        local ux, uy, uz = -sr * co, cr * co, -so
        local vx, vy, vz = -sr * so, cr * so, co
        local rx, ry = cr, sr
        local function turned(a: number, b: number, c: number): (number, number, number)
            local b2, c2 = b * cp - c * sp, b * sp + c * cp
            return a * cy + c2 * sy, b2, -a * sy + c2 * cy
        end
        local _, wry, _ = turned(rx, ry, 0)
        local _, wuy, _ = turned(ux, uy, uz)
        local wvx, wvy, wvz = turned(vx, vy, vz)
        local px, py, pz = spot(-sr * 4.5, cr * 4.5, 0.4)
        core.render.model(model("verme_benna"), px + (ax - x1) * 0, py, pz, math.atan2(wvx, wvz), 1.12, math.asin(math.clamp(-wvy, -1, 1)), math.atan2(wry, wuy), gone)
        if dead < 0 then
            for _, e in { -1.2, 1.2 } do
                fx("glow", px + (cr * e - sr * 1.4) * cy + dx / math.max(flat, 0.1) * 1.1, py + sr * e + cr * 1.4, pz - (cr * e - sr * 1.4) * sy + dz / math.max(flat, 0.1) * 1.1, 0.9, 255, 226, 150, 150, 0.3)
            end
        end
    end
    -- It breathes fire, and ploughs the road.
    if dead < 0 and ay > Y then
        for j = 0, 2 do
            local gx, gy, gz = spot(math.random() * 4 - 2, math.random() * 4 - 2, 1)
            fx("glow", gx, gy, gz, 1 + math.random(), 255, 130 + j * 30, 40, 130, 0.3)
        end
        if s.v > 5 and ay < Y + 5 then
            for _ = 1, 2 do puff("sabbia", ax + math.random() * 9 - 4.5, Y + 0.3, az + math.random() * 2, 1.8, 1.2, math.random() * 6 - 3, 2.5, s.v * 0.4) end
        end
    end
end

-- Its axles: how far ahead on a piece, how low, how big. They turn by the road that goes under them; stuck in the
-- gorge they spin where they are, by fits, and throw the sand up behind.
local AXLES = { { -3.07, -2.12, 1.06 }, { -1.38, -2.05, 1.06 }, { 2.65, -2.12, 1.19 } }
local rolled = { by = 0.0, slip = 0.0, head = 0.0, on = false }
local function rolls(s: Worm, dt: number)
    local r = rolled
    if r.on and math.abs(s.head - r.head) < 5 then r.by += s.head - r.head end
    r.head, r.on = s.head, true
    local stuck = s.does == "aperta" or s.does == "strazio" or s.does == "fuoco" or s.does == "sputa" or s.does == "incastra"
    local want = if dead >= 0 or not stuck then 0 else math.max(0, math.sin(clock * 1.7) + 0.35) * 13
    r.slip += (want - r.slip) * (1 - math.exp(-dt * 4))
    r.by += r.slip * dt
end
local function axles(i: number, v: number, x: number, y: number, z: number, yaw: number, pitch: number, gone: number)
    local sy, cy, sp, cp = math.sin(yaw), math.cos(yaw), math.sin(pitch), math.cos(pitch)
    for k, a in AXLES do
        -- On springs: each finds its own stones.
        local low = a[2] + math.sin(rolled.by * 1.9 + i * 2.1 + k * 1.7) * 0.05 * math.min(1, v / 6)
        local flat = a[1] * cp - low * sp
        core.render.model(model("verme_ruote"), x - sy * flat, y + a[1] * sp + low * cp, z - cy * flat, yaw, a[3], pitch - (rolled.by + i * 0.7) / (0.8 * a[3]), 0, gone)
    end
    if rolled.slip > 5 and math.random() < 0.12 then
        local side = if math.random() < 0.5 then -1.7 else 1.7
        puff("sabbia", x + sy * 3.6 + cy * side, y - 2.7, z + cy * 3.6 - sy * side, 1, 0.8, sy * 5, 2.4, cy * 5)
    end
end

local function body(s: Worm, dt: number)
    local fx = core.render.fx
    rolls(s, dt)
    for i = 1, V.N do
        local b = V.behind(i)
        local x, y, z = at(b)
        if y < Y - 5 then
            if i % 3 == 0 and y > V.DOWN - 1 and s.v > 8 and math.random() < 0.3 then puff("sabbia", x + math.random() * 5 - 2.5, Y + 0.2, z, 1.3, 1.1, 0, 1.6, 0) end
            continue
        end
        local gone = if dead > 1 then math.clamp((dead - 1 - (V.N - i) * 0.12) / 1.6, 0, 1) else 0
        if gone >= 1 then continue end
        local ax, ay, az = at(b - V.EACH / 2)
        local bx, by, bz = at(b + V.EACH / 2)
        local dx, dy, dz = ax - bx, ay - by, az - bz
        local yaw, pitch = math.atan2(-dx, -dz), math.atan2(dy, math.sqrt(dx * dx + dz * dz))
        local kind = V.kind(i)
        local k = table.find(V.CISTERNS, i)
        if k and torn[k] then kind = "telaio" end
        local bob = math.sin(clock * 9 - i * 0.9) * 0.1 * math.min(1, s.v / 10) + (if s.does == "incastra" or shake > 0 then math.sin(clock * 31 + i) * 0.1 else 0)
        core.render.model(model("verme_" .. kind), x, y + bob, z, yaw, 1.06, pitch, math.sin(clock * 2.3 - i * 0.7) * 0.06, gone)
        axles(i, s.v, x, y, z, yaw, pitch, gone)
        if gone > 0 and math.random() < 0.3 then puff("fuoco", x, y + 1, z, 1.6, 0.9, math.random() * 6 - 3, 4, math.random() * 6 - 3) end
        if y < Y + 1.5 and s.v > 5 then puff("sabbia", x + math.random() * 4 - 2, Y + 0.4, z, 2, 1.3, math.random() * 6 - 3, 3, 0) end
        -- What the stacks breathe.
        if dead < 0 and y > Y and math.random() < 0.22 then puff(if kind == "telaio" then "fuoco" else "fumo", x + math.random() * 2 - 1, y + 3, z, if kind == "telaio" then 0.7 else 0.9, 1.1, 0, 2.4, s.v * 0.3) end
        -- A tanker still whole, in the hunt: its ring says from how far.
        if k and not torn[k] and s.part == 1 and y > Y + 1 and me.seen then
            local near = (me.x - x) ^ 2 + (me.z - z) ^ 2 < 17 * 17
            local side = if me.x > x then 1 else -1
            local cx, cz = math.cos(yaw), -math.sin(yaw)
            local r, g, bl = 255, 70, 50
            if near then r, g, bl = 90, 255, 120 end
            for _, e in { -1, 1 } do
                if e ~= side then continue end
                for j = 0, 9 do
                    local o = j / 10 * 2 * math.pi + clock * 2
                    local along = math.cos(o) * 0.95 + 1.35
                    fx("glow", x + cx * 2.15 * (if cx > 0 then e else -e) - dx / V.EACH * along, y + 0.45 + math.sin(o) * 0.95, z + cz * 2.15 * (if cx > 0 then e else -e) - dz / V.EACH * along, 0.3, r, g, bl, 255, 0.3)
                end
            end
            for j = 0, 5 do fx("glow", x, y + 4.4 + j * 0.5, z, 0.5 - j * 0.04, r, g, bl, 210 - j * 28, 0.3) end
        end
        -- The engines that want a copy of him.
        if s.part == 2 and dead < 0 then
            for _, c in copies do
                if math.abs(c.to - b) < V.EACH / 2 then fx("glow", x, y + 2.4, z, 1.6 + 0.4 * math.sin(clock * 9), 255, 150, 50, 220, 0.3) end
            end
        end
    end
end

-- On its back: where to stand, and which way is ahead.
local function back(behind: number): (number, number, number, number)
    local x, y, z = at(behind)
    local ax, _, az = at(behind - 2)
    return x, y + 1.95, z, math.atan2(-(ax - x), -(az - z))
end
-- How much lower one stands there: on what is left of a tanker, behind its cab, on the bare frame.
local function lower(behind: number): number
    for k, i in V.CISTERNS do
        local off = behind - V.behind(i)
        if torn[k] and off > -1.6 and off < V.EACH / 2 then return 3.3 end
    end
    return 0
end
local function arm(x: number, y: number, z: number, yaw: number, bend: number, side: number, gone: number)
    core.render.model(model("verme_braccio"), x + math.cos(yaw) * 1.6 * side, y - 0.6, z - math.sin(yaw) * 1.6 * side, yaw + math.pi / 2 * side, 0.95, bend, 0, gone)
end
-- His clips there (tools/make_buggy_clips.py): how long the ones that are done once last.
local ONCE = { bug_sale = 0.95, bug_sbalza = 0.7, bug_papillon = 2.6 }
local function does(clip: string, now: boolean?)
    local a = aboard
    if a.clip == clip and not now then return end
    a.was, a.was_t, a.clip, a.t = a.clip, a.t, clip, 0
end
-- Sat behind the driver, on the buggy as it is drawn, whatever it drives over.
local function rides(dt: number)
    local a = aboard
    local x, y, z, yaw, pitch, roll = core.body_spot(0)
    local out = where == "sopra" or where == "bocca"
    if x == nil or rider <= 0 or out then
        if a.on and x and out then leap = { way = "via", t = 0, long = 0, waits = 0, x = x, y = y, z = z, yaw = yaw } end
        a.on = false
        return
    end
    if not a.on then
        a.on, a.tie, a.y, a.yaw, a.rise, a.slow, a.bend, a.was, a.last = true, 6, y, yaw, 0, 0, 0, "", clock
        a.clip, a.t = "bug_sale", if leap.way == "torna" then 0.45 else 0
        a.jolt = false
    end
    if leap.way ~= "" and w == nil then leap.way = "" end
    if leap.way == "torna" then return end
    -- How it goes: up and down, round, and how fast.
    if dt > 0 then
        local up, round = (y - a.y) / dt, ((yaw - a.yaw + math.pi) % (2 * math.pi) - math.pi) / dt
        a.rise += (up - a.rise) * (1 - math.exp(-dt * 22))
        a.slow += (up - a.slow) * (1 - math.exp(-dt * 4))
        a.bend += (round - a.bend) * (1 - math.exp(-dt * 7))
    end
    a.y, a.yaw = y, yaw
    a.t += dt
    a.was_t += dt
    a.tie -= dt
    local turns, crank = corsa.crank()
    local once = (ONCE :: any)[a.clip]
    if a.clip ~= "bug_sale" and (a.jolt or math.abs(a.rise - a.slow) > 3.2) and clock - a.last > 1.6 then
        a.last = clock
        does("bug_sbalza", true)
    elseif once and a.t < once then
        -- Until it is done; but not his tie, with work to do.
        if a.clip == "bug_papillon" and turns then does("bug_argano") end
    elseif laugh > 0 then does("bug_ride")
    elseif turns then does("bug_argano")
    elseif math.abs(a.bend) > (if a.clip == "bug_sinistra" or a.clip == "bug_destra" then 0.35 else 0.75) and a.v > 5 then does(if a.bend > 0 then "bug_sinistra" else "bug_destra")
    elseif a.tie <= 0 and a.v < 16 then
        a.tie = 14 + math.random() * 14
        does("bug_papillon")
    else does(if a.v > (if a.clip == "bug_corre" then 14 else 17) then "bug_corre" else "bug_siede") end
    a.jolt = false
    local function when(clip: string, t: number): number
        if clip == "bug_argano" then return crank * 0.6 end
        local long = (ONCE :: any)[clip]
        return if long then math.min(t, long - 0.001) else t
    end
    local mix = math.clamp(a.t / 0.22, 0, 1)
    tobia(x, y, z, yaw, laugh > 0, if a.was == "" or mix >= 1 then { clip = a.clip, t = when(a.clip, a.t), roll = roll }
        else { clip = a.was, t = when(a.was, a.was_t), over = a.clip, over_t = when(a.clip, a.t), mix = mix * mix * (3 - 2 * mix), roll = roll }, 0, pitch)
end
local riding: { t: number, track: Track } = { t = 0, track = { clip = "", t = 0, was = "", was_t = 0, since = 0 } }

-- In front of its mouth. While it spits he hangs from the lip; while it breathes fire he squats on a blade, out of it;
-- and to hold it open he stands on his own shoulders, six of him on either side of the heart: twelve, as last time.
local SIDE, TALL, UP, OUT = 3.05, 6, 1.36, 1.6
local hold = { on = false, does = "", t = 0.0, r = 0.0, u = 0.0, a = 0.0, fr = 0.0, fu = 0.0, fa = 0.0, track = { clip = "", t = 0.0, was = "", was_t = 0.0, since = 0.0 } :: Track }
type Thrown = { r: number, u: number, a: number, vr: number, vu: number, va: number, t: number, spin: number }
local thrown: { Thrown } = {}
-- Where his feet are, for what it does: right, up and ahead of the head's middle.
function stand(s: Worm): (number, number, number)
    local ground = Y - lip_y
    local co, so = math.cos(s.open), math.sin(s.open)
    if dead >= 0 then return 2.4, ground, 9 + math.max(0, dead - 3.9) * 2.1
    elseif s.does == "sputa" then
        -- By the bumper of the petal up at the right.
        local d, n = 4.2 * 0.707 - 1.15 * 0.707 * so, 1.15 * co
        return d, d - 1.86, 0.4 + n
    elseif s.does == "fuoco" then return 4.5 + 3 * co - 0.7 * so, 1.92, 0.4 + 3 * so + 0.7 * co
    elseif s.does == "strazio" then return 4.6, ground, 6.5 end
    return SIDE, ground, OUT
end
-- Turned head over heels about his middle.
local function tumbles(to: (number, number, number) -> (number, number, number), r: number, u: number, a: number, turn: number, laughs: boolean, gone: number)
    local x, y, z = to(r, u + 0.6 - 0.6 * math.cos(turn), a + 0.6 * math.sin(turn))
    tobia(x, y, z, lip_yaw, laughs, { clip = "bocca_vola", t = (clock + r) % 60 }, gone, turn)
end
local function mouth(s: Worm, dt: number)
    local to = lip
    if to == nil then return end
    local h = hold
    local does = if dead >= 0 then "muore" else s.does
    if not h.on then
        h.on, h.does, h.t = true, does, 9
        h.r, h.u, h.a = stand(s)
        h.track.clip = "dorso_sfida"
    end
    local ground = Y - lip_y
    if h.does ~= does then
        if h.does == "aperta" and h.t > 0.6 then
            -- They all come down at once.
            for side = -1, 1, 2 do for k = 0, TALL - 1 do
                if side == 1 and k == 0 then continue end
                table.insert(thrown, { r = side * SIDE, u = ground + k * 0.9, a = OUT, vr = side * (0.5 + math.random() * 3), vu = 2 + math.random() * 4, va = 4 + math.random() * 6, t = 0, spin = 5 + math.random() * 5 })
            end end
        end
        h.does, h.t, h.fr, h.fu, h.fa = does, 0, h.r, h.u, h.a
    end
    h.t += dt
    local tr, tu, ta = stand(s)
    local far = math.sqrt((tr - h.fr) ^ 2 + (tu - h.fu) ^ 2 + (ta - h.fa) ^ 2)
    local long = if does == "muore" then 1 elseif far < 0.3 then 0 else 0.4 + far * 0.05
    if h.t < long then
        local q = h.t / long
        h.r, h.u, h.a = h.fr + (tr - h.fr) * q, h.fu + (tu - h.fu) * q + math.sin(q * math.pi) * (0.8 + far * 0.16), h.fa + (ta - h.fa) * q
        h.track.clip, h.track.t = "bocca_vola", clock % 60
        tumbles(to, h.r, h.u, h.a, if does == "muore" or does == "strazio" then -q * 2 * math.pi else 0, does == "strazio" or does == "muore", 0)
    else
        h.r, h.u, h.a = tr, tu, ta
        local x, y, z = to(tr, tu, ta)
        local since = h.t - long
        -- What he does there, and how far into it he is.
        local clip, t = "dorso_sfida", since % 2.4
        if does == "strazio" then clip, t = "bocca_alza", math.min(0.4 + since * 1.6, 1.7)
        elseif does == "muore" and since < 2.9 then clip, t = "bocca_alza", since * 3.59 / 2.9
        elseif does ~= "incastra" then
            clip = if does == "aperta" then "bocca_regge" elseif does == "sputa" then "bocca_appeso" elseif does == "fuoco" then "bocca_ripara" else "walk"
            t = clock % 60
        end
        tobia(x, y, z, lip_yaw, does == "aperta" and rope.what == "cuore", then_does(h.track, clip, t :: number, dt))
        if (does == "strazio" or does == "muore") and since - dt <= 0 then for i = 1, 8 do puff("sabbia", x + math.cos(i) * 0.5, y + 0.2, z + math.sin(i) * 0.5, 0.9, 0.9, math.cos(i) * 2, 1.4, math.sin(i) * 2) end end
        if does == "fuoco" and math.random() < 0.25 then puff("fumo", x, y + 0.7, z, 0.35, 0.8, 0, 1.6, 0) end
    end
    if does == "aperta" then
        local bite = bites()
        local pulled = if rope.what == "cuore" then 1 else 0
        local each = math.clamp((math.sqrt(4.2 ^ 2 - SIDE ^ 2) - ground - UP) / (TALL - 1), 0.85, 0.93) * (1 - 0.035 * bite)
        for side = -1, 1, 2 do for k = 0, TALL - 1 do
            if side == 1 and k == 0 then continue end
            -- One climbs out of the other.
            local q = math.clamp((h.t - 0.5 - k * 0.13 - (if side == 1 then 0 else 0.06)) / 0.22, 0, 1)
            if q <= 0 then continue end
            local sway = math.sin(clock * 1.3 + side) * 0.03 * k + math.sin(clock * 41 + k * 2) * 0.012 * (bite + pulled) * k / 3
            local x, y, z = to(side * SIDE + sway, ground + (k - 1 + q) * each + math.sin(q * math.pi) * 0.3, OUT + math.sin(clock * 1.7 + side * 2) * 0.02 * k)
            local top = k == TALL - 1 or h.t < 0.5 + (k + 1) * 0.13
            tobia(x, y, z, lip_yaw + math.sin(k * 2.4 + side) * 0.14, math.sin(clock * 1.1 + k * 1.9 + side * 2) + bite * 0.8 > 0.5, { clip = if top then "bocca_spinge" else "bocca_regge", t = (clock + k * 0.37 + side) % 60 }, 0.08)
        end end
    end
    for i = #thrown, 1, -1 do
        local o = thrown[i]
        o.t += dt
        o.vu -= 13 * dt
        o.r, o.u, o.a = o.r + o.vr * dt, o.u + o.vu * dt, o.a + o.va * dt
        if o.u < ground then o.u, o.vu, o.va, o.vr = ground, math.abs(o.vu) * 0.4, o.va * 0.6, o.vr * 0.6 end
        if o.t > 1.7 then
            local x, y, z = to(o.r, o.u + 0.6, o.a)
            for j = 1, 3 do puff("nero", x, y, z, 0.6, 0.7, math.cos(j * 2) * 1.5, 1, math.sin(j * 2) * 1.5) end
            table.remove(thrown, i)
            continue
        end
        tumbles(to, o.r, o.u, o.a, -o.t * o.spin * math.max(0.3, 1 - o.t * 0.4), true, math.clamp((o.t - 1.2) * 1.2, 0.08, 0.58))
    end
end

-- Between the buggy and there, and back. True while he is in the air: he is drawn here, then, and nowhere else.
local function leaps(dt: number, x: number, y: number, z: number, yaw: number): boolean
    local l = leap
    if l.way == "" then return false end
    l.t += dt
    if l.long > 0 and l.t >= l.long then
        l.way = ""
        return false
    end
    local bx, by, bz, byaw = core.body_spot(0)
    local far = if bx then math.sqrt((bx - x) ^ 2 + (bz - z) ^ 2) else 1000
    -- The further it is, the longer he is in the air, and the higher.
    if l.long == 0 then l.long = 0.45 + math.clamp(far / 40, 0.7, 1.7) end
    local high = 2.4 + far * 0.07
    if bx == nil or far > 80 then
        -- Too far to be jumped, or nobody to see it from.
        l.way = ""
        return false
    end
    if bx then l.x, l.y, l.z, l.yaw = bx, by, bz, byaw end
    if l.way == "via" then
        -- Crouched, he waits for the place to come by: he does not jump out of the picture.
        if l.t > 0.4 and l.t - dt <= 0.4 and l.waits < 1.9 and (x - l.x) * -math.sin(l.yaw) + (z - l.z) * -math.cos(l.yaw) < 7 then
            l.waits += dt
            l.t = 0.4
            l.long = 0.45 + math.clamp(far / 40, 0.7, 1.7)
        end
        local q = math.clamp((l.t - 0.45) / (l.long - 0.45), 0, 1)
        local ends = math.clamp((l.t - l.long + 0.3) / 0.3, 0, 1)
        tobia(l.x + (x - l.x) * q, l.y + (y - l.y) * q + math.sin(q * math.pi) * high, l.z + (z - l.z) * q, l.yaw + ((yaw - l.yaw + math.pi) % (2 * math.pi) - math.pi) * q, false,
            { clip = "bug_salta", t = math.min(l.t, 1.09), over = if where == "bocca" then "dorso_sfida" else "dorso_surf", over_t = 0, mix = ends })
    else
        -- Down onto the cushion, as from the ground.
        local q = math.clamp(l.t / (l.long - 0.3), 0, 1)
        q = q * q * (3 - 2 * q)
        tobia(x + (l.x - x) * q, y + (l.y - y) * q + math.sin(q * math.pi) * high, z + (l.z - z) * q, yaw + ((l.yaw - yaw + math.pi) % (2 * math.pi) - math.pi) * q, true,
            { clip = "bug_salta", t = 1.05, over = "bug_sale", over_t = 0.6 + 0.349 * math.clamp((l.t - l.long + 0.55) / 0.55, 0, 1), mix = math.clamp((l.t - l.long + 0.6) / 0.35, 0, 1) })
        if l.t + dt >= l.long then aboard.clip, aboard.t = "bug_sale", 0.94 end
    end
    return true
end
local function boarded(s: Worm, dt: number)
    local fx = core.render.fx
    do
        local x: number, y: number, z: number, yaw: number = back(V.behind(V.TOBIA))
        local to = lip
        if where == "bocca" and to then
            x, y, z = to(stand(s))
            yaw = lip_yaw
        end
        if leaps(dt, x, y, z, yaw) and leap.way == "via" then return end
    end
    if where == "sopra" then
        local x, y, z, yaw = back(V.behind(V.TOBIA))
        if struck >= 0 then
            -- An arm of the worm's comes down on him.
            struck += dt
            if struck < 1.5 then arm(x, y, z, yaw, -1.7 + 1.5 * math.min(1, (struck / 0.7) ^ 3) - math.max(0, struck - 0.9) * 2, 1, 0) end
            if struck > 0.68 and struck - dt <= 0.68 then for _ = 1, 8 do puff("scintille", x, y + 1.2, z, 1.2, 0.5, math.random() * 8 - 4, 3, math.random() * 8 - 4) end end
            if struck > 2 then struck = -1 end
        end
        local knocked = if struck > 0.68 and struck < 1.3 then math.sin((struck - 0.68) / 0.62 * math.pi) else 0
        -- Between one blow and the next he asks for another.
        riding.t += dt
        if struck >= 0 and struck < 0.68 or riding.t > 8.4 then riding.t = 0 end
        local how = if knocked > 0 then "bocca_vola" elseif riding.t > 6 then "dorso_sfida" else "dorso_surf"
        tobia(x, y + knocked * 0.8, z, yaw + knocked * 1.6, laugh > 0 and struck ~= -1, then_does(riding.track, how, if how == "dorso_sfida" then riding.t - 6 else clock % 60, dt), 0, knocked * 0.9)
    end
    for i = #copies, 1, -1 do
        local c = copies[i]
        c.t += dt
        c.arm_t += dt
        if c.t < 0 then continue end
        local q = math.clamp(c.t / c.long, 0, 1)
        local x, y, z, yaw = back(c.from + (c.to - c.from) * q)
        c.low += math.clamp(lower(c.from + (c.to - c.from) * q) - c.low, -9 * dt, 9 * dt)
        y -= c.low
        if c.to > c.from then yaw += math.pi end
        local taken = c.arm == "prende"
        if taken then
            -- Up it goes, waving, over the side.
            local u = math.min(1, c.arm_t / 1.3)
            x += 5 * u
            y += math.sin(u * math.pi * 0.9) * 4
            if u >= 1 then
                table.remove(copies, i)
                continue
            end
            tobia(x, y, z, yaw + u * 6, true, { clip = "bocca_vola", t = clock % 60 }, u, u * 5)
        else
            tobia(x, y + (if c.t < 0.4 then (0.4 - c.t) * 3 else 0), z, yaw, false, "walk", 0.12)
            if math.random() < 0.4 then puff("nero", x, y + 0.6, z, 0.5, 0.7, 0, 0.6, 0) end
        end
        if c.arm ~= "" then
            local ax, ay, az, ayaw = back(c.arm_at)
            ay -= lower(c.arm_at)
            local side = if me.x > ax then 1 else -1
            if c.arm == "alza" then
                local up = math.min(1, c.arm_t / 0.5)
                arm(ax, ay - 3 * (1 - up), az, ayaw, -0.35 + math.sin(clock * 5) * 0.12, side, 0)
                fx("glow", ax, ay + 5.6, az, 0.7 + 0.5 * math.sin(clock * (12 + c.arm_t * 6)), 255, 60, 50, 255, 0.3)
                for j = 0, 9 do
                    local o = j / 10 * 2 * math.pi + clock * 3
                    fx("glow", ax + math.cos(o) * 1.6, ay + 0.15, az + math.sin(o) * 1.6, 0.28, 255, 60, 50, 240, 0.3)
                end
            elseif c.arm == "rotto" and c.arm_t < 1.2 then
                arm(ax + side * c.arm_t * 5, ay + 2 * c.arm_t - 5 * c.arm_t ^ 2, az, ayaw, -0.35 - c.arm_t * 3, side, 0)
                if math.random() < 0.6 then puff("scintille", ax, ay + 2, az, 1, 0.5, math.random() * 8 - 4, 3, math.random() * 8 - 4) end
            elseif c.arm == "prende" then arm(ax, ay, az, ayaw, -0.35 - math.min(1, c.arm_t) * 1.2, side, 0) end
        end
    end
    if where == "bocca" then mouth(s, dt) else
        hold.on = false
        table.clear(thrown)
    end
end

-- The red, and what comes after it.
local function strikes(s: Worm, dt: number)
    local fx = core.render.fx
    if breach.t >= 0 then
        breach.t += dt
        local q = breach.t / breach.wait
        if q < 1 then
            local a = 0.6 + 0.4 * math.sin(breach.t * (10 + q * 16))
            core.render.model(model("zona_tonda"), breach.x, Y + 0.05, breach.z, 0, breach.r, 0, 0, 0, a)
            core.render.model(model("zona_piena"), breach.x, Y + 0.065, breach.z, 0, breach.r * q, 0, 0, 0, a * 0.9)
            for _ = 1, 2 do puff("sabbia", breach.x + (math.random() * 2 - 1) * breach.r * q, Y + 0.2, breach.z + (math.random() * 2 - 1) * breach.r * q, 1 + q, 0.9, 0, 2 + q * 4, 0) end
        else
            for i = 1, 34 do puff("sabbia", breach.x + math.cos(i) * 5, Y + 0.6, breach.z + math.sin(i) * 5, 3, 1.9, math.cos(i) * (4 + i % 5 * 2), 5 + i % 7, math.sin(i) * 6) end
            shake = 0.6
            breach.t = -1
        end
    end
    for i = #fires, 1, -1 do
        local f = fires[i]
        f.t += dt
        if f.t > f.wait + 0.75 then
            table.remove(fires, i)
            continue
        end
        for j = 0, 3 do
            local x, _, z = at(f.at)
            local out = f.side * (V.HALF + 1.2 + j * 2.9)
            if f.t < f.wait then
                core.render.model(model("zona_piena"), x + out, Y + 0.06, z, 0, 2.1, 0, 0, 0, (0.45 + 0.4 * math.sin(f.t * (12 + f.t * 12))) * math.min(1, f.t * 5 - j * 0.15))
                core.render.model(model("zona_tonda"), x + out, Y + 0.075, z, 0, 2.4, 0, 0, 0, 0.8)
            else
                for _ = 1, 3 do fx("glow", x + out + math.random() * 2 - 1, Y + 0.4 + math.random() * 1.6, z + math.random() * 5 - 2.5, 0.7 + math.random() * 0.7, 255, 90 + math.random(80), 30, 195, 0.3) end
                if math.random() < 0.3 then puff("fumo", x + out, Y + 2, z, 1.2, 0.9, 0, 3, 0) end
            end
        end
    end
    local g = swing
    if g then
        g.t += dt
        if g.t > g.wait + 1 then swing = nil elseif g.t < g.wait then
            for j = -5, 5 do
                local x, _, z = V.point(places, s.head, g.at + j * 4)
                local out = V.HALF + V.OUT * math.cos(math.abs(j * 4) / 30 * math.pi / 2) ^ 2
                for e = 1, 3 do
                    core.render.model(model("zona_piena"), x + g.dir * (V.HALF + (out - V.HALF) * e / 3), Y + 0.06, z, 0, 2, 0, 0, 0, (0.4 + 0.4 * math.sin(g.t * (12 + g.t * 12))) * math.min(1, g.t * 5))
                end
            end
        end
    end
    if fan.t >= 0 then
        fan.t += dt
        if fan.t > fan.wait + fan.long then fan.t = -1 else
            local ax, _, az = at(0)
            local hx, hz = V.heading(places, s.head)
            for k = 1, V.LANES do
                if k % 2 ~= fan.odd then continue end
                local a = V.lane(k)
                local ca, sa = math.cos(a), math.sin(a)
                local lx, lz = hx * ca - hz * sa, hz * ca + hx * sa
                for j = 2, 11 do
                    local far = j * 3
                    local x, z = ax + lx * far, az + lz * far
                    if fan.t < fan.wait then
                        core.render.model(model("zona_piena"), x, Y + 0.06, z, 0, math.min(far * 0.15, 3), 0, 0, 0, (0.5 + 0.35 * math.sin(fan.t * (11 + fan.t * 12))) * math.clamp(fan.t * 6 - j * 0.15, 0, 1))
                    else
                        for _ = 1, 2 do
                            local wide = far * 0.24
                            fx("glow", x + math.random() * wide - wide / 2, Y + 0.4 + math.random() * 1.6, z + math.random() * wide - wide / 2, 0.7 + far * 0.03, 255, 90 + math.random(80), 30, 195, 0.3)
                        end
                    end
                end
            end
        end
    end
end

local MIRROR = 7101
local mirror = false
local function draw()
    local dt = math.clamp(clock - last, 0, 0.1)
    last = clock
    local fx = core.render.fx
    local px, py, pz = core.player_pos(1)
    if px and py and pz then
        -- Which way the buggy goes: he stands behind the seat, looking ahead.
        local dx, dz = px - me.x, pz - me.z
        if me.seen and dx * dx + dz * dz > 0.0009 and dx * dx + dz * dz < 9 then
            local to = math.atan2(-dx, -dz)
            me.yaw += ((to - me.yaw + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-dt * 9))
        end
        if dt > 0 then aboard.v += (math.min(math.sqrt(dx * dx + dz * dz) / dt, 40) - aboard.v) * (1 - math.exp(-dt * 6)) end
        me.x, me.z, me.seen = px, pz, true
        if rope.what ~= "no" and rope.by == 0 then corsa.works() end
        rides(dt)
    end
    local s = w
    mirror = false
    if s and #places > 1 then
        s.head += s.v * dt
        s.head += (s.to - s.head) * (1 - math.exp(-dt * 8))
        local gone = if dead > 3.4 then math.clamp((dead - 3.4) / 1.6, 0, 1) else 0
        if gone < 1 then head(s, dt, gone) end
        body(s, dt)
        boarded(s, dt)
        strikes(s, dt)
        if s.does == "sotto" and s.v > 4 then
            -- Under the sand: a furrow that comes on, and fire down in it.
            local x, _, z = at(0)
            for _ = 1, 3 do puff("sabbia", x + math.random() * 5 - 2.5, Y + 0.2, z + math.random() * 6, 1.7, 1.3, math.random() * 6 - 3, 3, s.v * 0.3) end
            for j = 0, 5 do fx("glow", x + math.sin(j * 2 + clock) * 1.4, Y + 0.15, z - j * 2, 0.8, 255, 120, 40, 120, 0.3) end
        end
        if rope.what ~= "no" then
            local x, y, z
            if rope.what == "cuore" then x, y, z = at(0.4) else
                x, y, z = at(V.behind(V.CISTERNS[math.clamp(rope.i, 1, 4)]))
            end
            local gx, gy, gz = corsa.mouth(rope.by, x, y, z)
            if gx then line(gx, gy, gz, x, y + math.sin(clock * 50) * 0.03, z, 0.12, 1.7) end
            fx("sparks", x, y, z, 1.6, 255, 210, 130, 230, clock * 3 % 1)
        end
        -- What comes after shows in a mirror.
        if (s.does == "insegue" or s.does == "arriva") and px and py and pz then
            mirror = true
            core.render.camera(MIRROR, px - math.sin(me.yaw) * 1.5, py + 3.2, pz - math.cos(me.yaw) * 1.5, me.yaw + math.pi, -0.03, 62)
        end
    end
    for i = #tanks, 1, -1 do
        local o = tanks[i]
        o.t += dt
        o.vy -= 20 * dt
        o.x, o.y, o.z = o.x + o.vx * dt, o.y + o.vy * dt, o.z + o.vz * dt
        if o.y < Y + 1.8 then o.y, o.vy = Y + 1.8, math.abs(o.vy) * 0.35 end
        if o.t > 2.2 then
            for j = 1, 16 do puff(if j % 2 == 0 then "fuoco" else "fumo", o.x, o.y, o.z, 2.6, 1.3, math.cos(j) * 7, 4 + j % 4, math.sin(j) * 7) end
            table.remove(tanks, i)
            continue
        end
        core.render.model(model("verme_tanica"), o.x, o.y, o.z, o.yaw + o.t * 0.5, 1.06, 0, -o.t * 4 * (if o.vx > 0 then 1 else -1))
        puff("olio", o.x, o.y, o.z, 0.8, 0.9, math.random() * 4 - 2, 1, math.random() * 4 - 2)
    end
    for i = #puffs, 1, -1 do
        local o = puffs[i]
        o.t += dt
        local t = o.t / o.long
        if t >= 1 then
            table.remove(puffs, i)
            continue
        end
        local k = (1 - math.exp(-o.t * 2)) / 2
        local x, y, z = o.x + o.vx * k, o.y + o.vy * k, o.z + o.vz * k
        if o.kind == "sabbia" then fx("smoke", x, y, z, o.s * (0.7 + t * 1.5), 212, 164, 106, 190 * (1 - t) // 1, t)
        elseif o.kind == "fumo" then fx("smoke", x, y, z, o.s * (0.7 + t * 1.8), 44, 38, 38, 170 * (1 - t) // 1, t)
        elseif o.kind == "nero" then fx("smoke", x, y, z, o.s * (0.7 + t), 26, 22, 34, 190 * (1 - t) // 1, t)
        elseif o.kind == "olio" then fx("smoke", x, y - 5 * o.t * o.t, z, o.s * (0.5 + t * 0.5), 20, 16, 24, 240 * (1 - t) // 1, 0.15)
        elseif o.kind == "scintille" then fx("sparks", x, y, z, o.s, 255, 210, 130, 255, t)
        else fx("glow", x, y, z, o.s * (1 - t * 0.6), 255, 190 - 110 * t // 1, 60, 230 * (1 - t) // 1, 0.3) end
    end
    -- What it had drunk, given back.
    if oil and px and pz then
        local c = L.PLACES.pump
        if (px - c.x) ^ 2 + (pz - c.z) ^ 2 < 110 * 110 then
            for j = 0, 15 do
                local q = (clock * 0.55 + j / 16) % 1
                local a = j * 2.4
                fx("smoke", c.x + 14 + math.cos(a) * q * q * 4, Y + math.sin(q * math.pi) * 11, c.z + math.sin(a) * q * q * 4, 0.9 + q * 0.7, 22, 17, 26, 235, 0.12)
            end
        end
    end
end
core.render.pass("wasteland:divora", 73, draw)

core.hud.pass("wasteland:divora", 89, function()
    local s = w
    if s == nil then return end
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    local function shadow(x: number, y: number, text: string, size: number, r: number, g: number, b: number)
        core.hud.text(x + 0.0015 * wide, y + 0.002, text, size, 1, 0, 0, 0, 180)
        core.hud.text(x, y, text, size, 1, r, g, b, 250)
    end
    -- How far each part is: lights, never a bar of its life.
    local n, on = 4, 0
    if s.part == 1 then for k in torn do if torn[k] then on += 1 end end elseif s.part == 2 then n, on = 5, s.inside else n, on = 3, s.pulls end
    for i = 1, n do
        local x, lit = 0.5 + (i - (n + 1) / 2) * 0.045 * wide, i <= on
        core.hud.rect(x, 0.051, 0.034, 0.034, 20, 14, 10, 200)
        core.hud.rect(x, 0.051, 0.024, 0.024, if lit then 255 else 80, if lit then 170 else 56, if lit then 60 else 46, 250)
    end
    if rope.what ~= "no" and rope.by == 0 and rope.long > 0 then
        local q = math.min(1, rope.t / rope.long)
        core.hud.rect(0.5, 0.651, 0.34, 0.022, 20, 14, 10, 200)
        core.hud.rect(0.5 - 0.166 * (1 - q) * wide, 0.651, 0.332 * q, 0.014, 255 - 150 * q // 1, 150 + 100 * q // 1, 70, 250)
        shadow(0.5, 0.605, if rope.what == "cuore" then "Tira! Vai via dalla bocca" else "Tieni la corda tesa", 0.024, 255, 236, 200)
    end
    if mirror then
        core.hud.rect(0.5, 0.235, 0.53, 0.175, 40, 34, 32, 255)
        core.hud.camera(MIRROR, 0.5, 0.235, 0.51, 0.155)
        local far = math.max(0, me.z - s.head)
        shadow(0.5, 0.325, `Dietro: {far // 1} m`, 0.024, 255, if far < 12 then 90 else 226, if far < 12 then 60 else 180)
    end
end)
return nil
