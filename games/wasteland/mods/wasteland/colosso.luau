--!strict
-- On a player's machine: the giant made of Tobias (pesa.luau). The two it
-- stands on are creatures, to be struck; everybody else is drawn here, each
-- standing on the shoulders of the one below or hung by the hands from the one
-- above, and the real one sat on top of them all. A piece it loses is thrown
-- about, and goes up in smoke. And the notches of his laugh; and the fire of the
-- raider's flamethrower, with whoever comes out of it alight.
local L = require("./layout")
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
local P = require("./passo")
type Say = { goes: P.Passo, a: number, b: number, x: number, z: number, yaw: number, does: string, t: number, stage: number, hp: number, tx: number, tz: number, ph: number, heard: number, sx: number, sz: number, syaw: number }
local g: Say? = nil
local clock, last = 0.0, 0.0
local laugh, laugh_at, laugh_phase, laugh_shown = 0.0, -9.0, "", 0.0
type Spot = { x: number, y: number, z: number }
type Loose = { x: number, y: number, z: number, vx: number, vy: number, vz: number, t: number, spin: number, yaw: number }
local loose: { Loose } = {}
type Smoke = { x: number, y: number, z: number, t: number, s: number }
local smoke: { Smoke } = {}
local feet = { { x = 0.0, y = 0.0, z = 0.0 }, { x = 0.0, y = 0.0, z = 0.0 } }

-- Who holds a flame, 1 about to and 2 at it, and which way; who is on fire, until when; and the fire in the air.
type Jet = { on: boolean, way: number, heard: number }
local jets: { [number]: Jet } = {}
local alight: { [number]: number } = {}
type Fire = { x: number, y: number, z: number, vx: number, vy: number, vz: number, t: number, long: number, s: number }
local fire: { Fire } = {}
core.event.on("core:net_message", function(ev)
    local m = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(m[i]) or 0 end
    if m[1] == "accesa" then alight[n(2)] = clock + n(3)
    elseif m[1] == "fiamma" then
        if n(3) == 0 then jets[n(2)] = nil else jets[n(2)] = { on = n(3) == 2, way = n(4), heard = clock } end
    elseif m[1] == "risata" then laugh, laugh_phase, laugh_at = n(2), m[3], clock
    elseif m[1] == "colosso" then
        if m[2] == "via" then
            g = nil
            return
        end
        local s: Say = g or { goes = P.new(), a = 0, b = 0, x = 0, z = 0, yaw = 0, does = "", t = 0, stage = n(9), hp = 1, tx = 0, tz = 0, ph = 0, heard = clock, sx = n(4), sz = n(5), syaw = n(6) }
        g = s
        s.a, s.b, s.x, s.z, s.yaw = n(2), n(3), n(4), n(5), n(6)
        P.says(s.goes, clock, { s.x, s.z, s.yaw }, { [3] = true })
        -- Its own clock runs here: only what is wrong by much is put right.
        if s.does ~= m[7] or math.abs(s.t - n(8)) > 0.15 then s.does, s.t = m[7], n(8) end
        s.stage, s.hp, s.tx, s.tz, s.ph, s.heard = n(9), n(10), n(11), n(12), n(13), clock
    end
end)
core.event.on("core:tick", function(ev)
    clock += ev.dt
    if g and clock - g.heard > 1.5 then g = nil end
end)

local function face(body: number, laughs: boolean, x: number, y: number, z: number, yaw: number, pitch: number, roll: number, clip: string, t: number)
    core.render.model(model(if laughs then "tobia_eyes_mad" else "tobia_eyes_plain"), x, y, z, yaw, 1, pitch, roll, 0, 1, 0, clip, t, nil, nil, nil, body)
    core.render.model(model(if laughs then "tobia_mouth_mad" else "tobia_mouth_plain"), x, y, z, yaw, 1, pitch, roll, 0, 1, 0, clip, t, nil, nil, nil, body)
end
-- One of him, feet there, his head that way, looking about as `yaw`.
local function one(at: Spot, ux: number, uy: number, uz: number, yaw: number, k: number, clip: string)
    local l = math.max(math.sqrt(ux * ux + uy * uy + uz * uz), 0.001)
    ux, uy, uz = ux / l, uy / l, uz / l
    local sy, cy = math.sin(yaw), math.cos(yaw)
    local right, ahead = ux * cy - uz * sy, -ux * sy - uz * cy
    local roll, pitch = math.asin(math.clamp(-right, -1, 1)), math.atan2(-ahead, uy)
    local body, t = model("tobia"), (clock + k * 0.37) % 60
    core.render.model(body, at.x, at.y, at.z, yaw, 1, pitch, roll, 0.06, 1, nil, clip, t)
    face(body, math.sin(clock * 1.3 + k * 1.9) > -0.3, at.x, at.y, at.z, yaw, pitch, roll, clip, t)
end

local function puffs(x: number, y: number, z: number, s: number)
    if #smoke < 160 then table.insert(smoke, { x = x, y = y, z = z, t = 0, s = s }) end
end
-- Where everybody is, this moment: feet and which way up. Kept, so that who comes off comes off from there.
type Who = { at: Spot, u: Spot, part: string, yaw: number }
local all: { Who } = {}
local top: Spot = { x = 0, y = 0, z = 0 }
local lean = { pitch = 0.0, low = 0.0, roll = 0.0 }
local hands: { [string]: Spot } = {}

-- Along a bent line from a to b, `n` of them; `off`: how many are left out at the a end (the creature is there).
local function chain(a: Spot, m: Spot, b: Spot, n: number, off: number, down: boolean, part: string, yaw: number)
    local function q(t: number): Spot
        local i = 1 - t
        return { x = a.x * i * i + 2 * m.x * i * t + b.x * t * t, y = a.y * i * i + 2 * m.y * i * t + b.y * t * t, z = a.z * i * i + 2 * m.z * i * t + b.z * t * t }
    end
    for k = off, n - 1 do
        local p0, p1 = q(k / n), q((k + 1) / n)
        if down then p0, p1 = p1, p0 end
        table.insert(all, { at = p0, u = { x = p1.x - p0.x, y = p1.y - p0.y, z = p1.z - p0.z }, part = part, yaw = yaw + math.sin(k * 2.1 + #part) * 0.12 })
    end
end
local function soft(t: number): number
    t = math.clamp(t, 0, 1)
    return t * t * (3 - 2 * t)
end

-- The columns of its body: to a side, and ahead; and which of them go the second time.
local COLUMNS = { { -0.68, 0.02 }, { 0, 0.24 }, { 0.68, 0.02 }, { -0.36, -0.36 }, { 0.36, -0.36 } }
local function opens(i: number, j: number): boolean return i == 4 or i == 1 and j == 0 or i == 3 and j == 1 end
local function builds(s: Say, dt: number)
    table.clear(all)
    local sy, cy = math.sin(s.syaw), math.cos(s.syaw)
    local does, t = s.does, s.t
    -- The two below.
    local real = 0
    for i, id in { s.a, s.b } do
        local x, y, z = core.mob_pos(id)
        if x and y and z then
            feet[i].x, feet[i].y, feet[i].z = x, y, z
            real += 1
        end
    end
    -- How it holds itself: bent ahead, lower, to a side.
    local pitch, low, roll = 0.08 + 0.03 * math.sin(clock * 1.7), 0.06 * math.sin(clock * 1.7), 0.05 * math.sin(s.ph)
    if does == "manata" then
        local q = soft(t / 0.8) * (1 - soft((t - 1.7) / 0.6))
        pitch, low = pitch + 0.75 * q, low + 1.2 * q
    elseif does == "pestone" then
        local up = soft(t / 0.7) * (1 - soft((t - 1.1) / 0.2))
        pitch, roll = pitch - 0.22 * up + 0.35 * soft((t - 1.15) / 0.2) * (1 - soft((t - 1.8) / 0.5)), roll + 0.2 * up * (if (s.tx - s.sx) * cy - (s.tz - s.sz) * sy > 0 then 1 else -1)
    elseif does == "lancio" then
        pitch += -0.3 * soft(t / 0.7) * (1 - soft((t - 0.95) / 0.12)) + 0.5 * soft((t - 0.95) / 0.12) * (1 - soft((t - 1.4) / 0.6))
    elseif does == "risata" then
        local q = soft(t / 0.5) * (1 - soft((t - 2.4) / 0.5))
        pitch += -0.3 * q + 0.06 * math.sin(clock * 26) * q
    elseif does == "cede" then
        local q = soft(t / 0.5) * (1 - soft((t - 2.1) / 0.8))
        pitch, low, roll = pitch + 0.5 * q, low + 1.6 * q, roll + 0.2 * q
    end
    local k = 1 - math.exp(-dt * 16)
    lean.pitch += (pitch - lean.pitch) * k
    lean.low += (low - lean.low) * k
    lean.roll += (roll - lean.roll) * k
    local HIP = 3.6 - lean.low
    local cp, sp, cr, sr = math.cos(lean.pitch), math.sin(lean.pitch), math.cos(lean.roll), math.sin(lean.roll)
    -- In its body's own: right, up from the hips, ahead; to the world.
    local function own(r: number, u: number, a: number): Spot
        local r2, u2 = r * cr + u * sr, u * cr - r * sr
        local u3, a3 = u2 * cp - a * sp, u2 * sp + a * cp
        return { x = s.sx + r2 * cy - a3 * sy, y = Y + HIP + u3, z = s.sz - r2 * sy - a3 * cy }
    end
    local wide = if s.stage >= 2 then 0.7 else 0.55
    for i, f in feet do
        local o = if i == 1 then -1 else 1
        local h = own(o * wide, 0, 0)
        -- A knee, ahead, as far as what is left over of a leg asks.
        local d = math.sqrt((h.x - f.x) ^ 2 + (h.y - f.y) ^ 2 + (h.z - f.z) ^ 2)
        local bend = math.sqrt(math.max(0, 1.85 * 1.85 - (d / 2) ^ 2)) * 1.4
        local m = { x = (f.x + h.x) / 2 - sy * bend + cy * o * bend * 0.3, y = (f.y + h.y) / 2 + bend * 0.2, z = (f.z + h.z) / 2 - cy * bend - sy * o * bend * 0.3 }
        chain(f, m, h, 4, if real == 2 then 1 else 0, false, "gamba" .. i, s.syaw)
    end
    -- What it has of a body: ten, and six at the last.
    for i, c in COLUMNS do
        local o, ah = c[1], c[2]
        for j = 0, 1 do
            if s.stage >= 2 and opens(i, j) then continue end
            local a, b = own(o * (1 + j * 0.25), j * 0.86 - 0.12, ah), own(o * (1.15 + j * 0.25), j * 0.86 + 0.78, ah)
            table.insert(all, { at = a, u = { x = b.x - a.x, y = b.y - a.y, z = b.z - a.z }, part = if opens(i, j) then "aperto" else "corpo", yaw = s.syaw + (if i > 3 then math.pi - o * 0.6 else -o * 0.7) })
        end
    end
    -- Shoulders: one lying across, held by the rest.
    local sl, srr = own(-0.7, 1.72, 0.05), own(0.7, 1.72, 0.05)
    table.insert(all, { at = sl, u = { x = srr.x - sl.x, y = srr.y - sl.y, z = srr.z - sl.z }, part = "spalle", yaw = s.syaw })
    top = own(0, 1.98, 0)
    -- The arms: hung from the shoulders, four each.
    for _, o in { -1, 1 } do
        if o == -1 and s.stage >= 1 then continue end
        local sh = own(o * 1.12, 1.66, 0)
        local swing = math.sin(s.ph + (if o == 1 then 0 else math.pi)) * 0.5
        local r, u, a = o * 1.9, -1.75, 0.35 + swing
        if does == "manata" then
            local main = o == 1
            local back, sweep = soft(t / 0.8), soft((t - 1.12) / 0.32)
            if main then
                local w = -0.9 + 0.2 * back + (math.pi * 0.95) * sweep          -- round, from its right to its left
                local far = 3.3
                r, u, a = math.cos(w) * far * (if sweep > 0 then 1 else 1), -0.35 - 1.7 * sweep * (1 - soft((t - 1.8) / 0.5)), math.sin(w) * far
                if sweep <= 0 then u = 0.9 * back end
            end
        elseif does == "lancio" and o == 1 then
            local up, thrown = soft(t / 0.6), soft((t - 0.92) / 0.16)
            r, u, a = 1.4, -1.75 + 6.6 * up - 4.2 * thrown, 0.35 - 1.5 * up + 3.6 * thrown * (1 - soft((t - 1.5) / 0.6))
        elseif does == "pestone" then
            local up = soft(t / 0.6) * (1 - soft((t - 1.1) / 0.15))
            r, u, a = o * (1.9 + 1.2 * up), -1.75 + 3.3 * up, 0.2
        elseif does == "risata" then
            local up = soft(t / 0.5) * (1 - soft((t - 2.4) / 0.5))
            r, u, a = o * (1.9 + 0.6 * up), -1.75 + 6 * up + 0.15 * math.sin(clock * 22) * up, 0.35
        elseif does == "cede" then
            local down = soft(t / 0.5) * (1 - soft((t - 2.1) / 0.8))
            r, u, a = o * 1.6, -1.75 - 0.2 * down, 0.35 + 1.2 * down
        end
        local name = if o == 1 then "braccio_d" else "braccio_s"
        local want = own(r, u, a)
        local had = hands[name] or want
        local q = 1 - math.exp(-dt * 18)
        had = { x = had.x + (want.x - had.x) * q, y = math.max(Y + 0.15, had.y + (want.y - had.y) * q), z = had.z + (want.z - had.z) * q }
        hands[name] = had
        local d = math.sqrt((had.x - sh.x) ^ 2 + (had.y - sh.y) ^ 2 + (had.z - sh.z) ^ 2)
        -- No longer than four of him.
        if d > 3.8 then had = { x = sh.x + (had.x - sh.x) / d * 3.8, y = sh.y + (had.y - sh.y) / d * 3.8, z = sh.z + (had.z - sh.z) / d * 3.8 } end
        local bend = math.sqrt(math.max(0, 1.85 * 1.85 - (math.min(d, 3.7) / 2) ^ 2)) * 1.2
        local m = { x = (sh.x + had.x) / 2 + (cy * o * 0.7 + sy * 0.7) * bend, y = (sh.y + had.y) / 2 + bend * 0.1, z = (sh.z + had.z) / 2 + (-sy * o * 0.7 + cy * 0.7) * bend }
        chain(sh, m, had, 4, 0, had.y < sh.y + 0.3, name, s.syaw)
    end
end

local function comes_off(w: Who, s: Say, hard: number)
    local ox, oz = w.at.x - s.sx, w.at.z - s.sz
    local d = math.max(math.sqrt(ox * ox + oz * oz), 0.3)
    table.insert(loose, { x = w.at.x, y = w.at.y, z = w.at.z, vx = ox / d * (2 + math.random() * 3) * hard + math.random() * 2 - 1, vy = 2 + math.random() * 4 * hard, vz = oz / d * (2 + math.random() * 3) * hard + math.random() * 2 - 1,
                          t = 0, spin = 4 + math.random() * 5, yaw = w.yaw })
end
local was = { stage = 0, down = false, thrown = false }
local missile: { x: number, y: number, z: number, tx: number, tz: number, t: number }? = nil

local function draw()
    local dt = math.clamp(clock - last, 0, 0.1)
    last = clock
    local fx = core.render.fx
    local s = g
    if s then
        s.t += dt
        local v = P.at(s.goes, clock)
        s.sx, s.sz, s.syaw = v[1], v[2], v[3]
        if s.does == "nasce" then was.stage, was.down = 0, false end
        if s.stage ~= was.stage and s.stage < 3 then
            for _, w in all do if s.stage == 1 and w.part == "braccio_s" or s.stage == 2 and w.part == "aperto" then comes_off(w, s, 1) end end
        end
        was.stage = s.stage
        if s.does == "crolla" then
            if not was.down then
                was.down = true
                for _, w in all do comes_off(w, s, 0.8) end
                table.insert(loose, { x = top.x, y = top.y, z = top.z, vx = 0, vy = 3, vz = 0, t = 0.2, spin = 5, yaw = s.syaw })
                table.clear(all)
            end
        else
            builds(s, dt)
            local rising = if s.does == "nasce" then s.t else 9
            for i, w in all do
                -- They come one after the other, from all round, and climb.
                local q = math.clamp((rising - 0.2 - i * 0.055) / 0.5, 0, 1)
                if q <= 0 then continue end
                if q < 1 then
                    local a = i * 2.4
                    local ox, oz = s.sx + math.cos(a) * 5, s.sz + math.sin(a) * 5
                    local e = soft(q)
                    one({ x = ox + (w.at.x - ox) * e, y = Y + (w.at.y - Y) * e + math.sin(q * math.pi) * 1.4, z = oz + (w.at.z - oz) * e }, 0, 1, 0, w.yaw, i, "bocca_vola")
                else
                    local shiver = 0.02 * math.sin(clock * 31 + i * 1.7)
                    one({ x = w.at.x + shiver, y = w.at.y, z = w.at.z }, w.u.x, w.u.y, w.u.z, w.yaw, i, "gig_catena")
                end
                if math.random() < 0.03 then puffs(w.at.x, w.at.y + 0.5, w.at.z, 0.5) end
            end
            -- Him, on top.
            local q = math.clamp((rising - 1.9) / 0.6, 0, 1)
            if q > 0 then
                local y = Y + (top.y - Y) * soft(q) + math.sin(q * math.pi) * 1.5
                local body, t = model("tobia"), clock % 60
                local clip = if q < 1 then "bocca_vola" else "gig_ride"
                core.render.model(body, top.x, y, top.z, s.syaw, 1, 0, lean.roll * 0.5, 0, 1, nil, clip, t)
                face(body, true, top.x, y, top.z, s.syaw, 0, lean.roll * 0.5, clip, t)
                if q >= 1 then fx("glow", top.x, y + 0.7, top.z, 2.6 + 0.4 * math.sin(clock * 9), 255, 190, 90, 60, 0.3) end
            end
            -- One of them thrown.
            if s.does == "lancio" and s.t > 1.0 and not was.thrown then
                was.thrown = true
                local h = hands.braccio_d
                if h then missile = { x = h.x, y = h.y, z = h.z, tx = s.tx, tz = s.tz, t = 0 } end
            elseif s.does ~= "lancio" then was.thrown = false end
            if s.does == "lancio" and s.t < 1 and hands.braccio_d then
                local h = hands.braccio_d
                one(h, math.sin(clock * 9) * 0.3, 1, 0, s.syaw, 3, "bocca_vola")
            end
        end
    elseif #all > 0 then table.clear(all) end
    local o = missile
    if o then
        o.t += dt
        local q = o.t / 0.9
        if q >= 1 then missile = nil else
            local x, y, z = o.x + (o.tx - o.x) * q, o.y + (Y - o.y) * q + math.sin(q * math.pi) * 1.6, o.z + (o.tz - o.z) * q
            local a = q * 9
            one({ x = x, y = y, z = z }, math.sin(a) * 0.9, math.cos(a), math.sin(a) * 0.4, clock * 3, 1, "bocca_vola")
            puffs(x, y, z, 0.35)
        end
    end
    for i = #loose, 1, -1 do
        local b = loose[i]
        b.t += dt
        b.vy -= 14 * dt
        b.x, b.y, b.z = b.x + b.vx * dt, b.y + b.vy * dt, b.z + b.vz * dt
        if b.y < Y + 0.1 then b.y, b.vy, b.vx, b.vz = Y + 0.1, math.abs(b.vy) * 0.35, b.vx * 0.6, b.vz * 0.6 end
        if b.t > 1.5 + (i % 5) * 0.13 then
            for _ = 1, 3 do puffs(b.x + math.random() - 0.5, b.y + 0.4, b.z + math.random() - 0.5, 0.8) end
            table.remove(loose, i)
            continue
        end
        local a = b.t * b.spin * math.max(0.25, 1 - b.t * 0.5)
        one({ x = b.x, y = b.y + 0.4, z = b.z }, math.sin(a), math.cos(a), math.sin(a * 0.6) * 0.5, b.yaw, i, "bocca_vola")
    end
    for i = #smoke, 1, -1 do
        local p = smoke[i]
        p.t += dt * 1.3
        if p.t >= 1 then
            table.remove(smoke, i)
            continue
        end
        fx("smoke", p.x, p.y + p.t * 0.7, p.z, p.s * (0.7 + p.t), 30, 25, 38, 170 * (1 - p.t) // 1, p.t)
    end
end
local owed, flamed = 0.0, 0.0
local function fires()
    local dt = math.clamp(clock - flamed, 0, 0.1)
    flamed = clock
    local fx = core.render.fx
    owed += dt * 60
    local n = owed // 1
    owed -= n
    for id, j in jets do
        local hx, hy, hz = core.mob_hand(id)
        if clock - j.heard > 0.5 then jets[id] = nil end
        if hx == nil or hy == nil or hz == nil then continue end
        local c, s = math.cos(j.way), math.sin(j.way)
        local x, y, z = hx + c * 0.72, hy + 0.05, hz + s * 0.72
        fx("glow", x, y + 0.08, z, if j.on then 1.3 else 0.35 + 0.12 * math.sin(clock * 40), 255, 190, 90, 230, 0.3)
        if not j.on then continue end
        for _ = 1, n do
            if #fire > 260 then break end
            local v, a = 11 + math.random() * 4, (math.random() - 0.5) * 0.24
            local cc, ss = math.cos(j.way + a), math.sin(j.way + a)
            table.insert(fire, { x = x, y = y, z = z, vx = cc * v, vy = math.random() * 0.8 - 0.5, vz = ss * v, t = 0, long = 0.62 + math.random() * 0.16, s = 0.5 + math.random() * 0.4 })
        end
    end
    for id, till in alight do
        local x, y, z = core.mob_pos(id)
        if clock > till or x == nil or y == nil or z == nil then
            alight[id] = nil
            continue
        end
        local k = math.min(1, till - clock)
        for i = 0, 5 do
            local q = (clock * 1.7 + i / 6 + id * 0.13) % 1
            local a = i * 1.9 + id + clock * 2
            fx("glow", x + math.cos(a) * 0.27, y + 0.2 + q * 1.35, z + math.sin(a) * 0.27, (0.85 - q * 0.45) * k, 255, 150 - 90 * q // 1, 40, 235 * (1 - q * 0.8) * k // 1, 0.3)
        end
    end
    for i = #fire, 1, -1 do
        local o = fire[i]
        o.t += dt
        local q = o.t / o.long
        if q >= 1 then
            table.remove(fire, i)
            continue
        end
        local slow = math.exp(-dt * 1.3)
        o.vx, o.vy, o.vz = o.vx * slow, o.vy + 3 * dt, o.vz * slow
        o.x, o.y, o.z = o.x + o.vx * dt, math.max(Y + 0.15, o.y + o.vy * dt), o.z + o.vz * dt
        fx("glow", o.x, o.y, o.z, o.s * (0.6 + q * 2.1), 255, 170 - 110 * q // 1, 60 - 40 * q // 1, 130 * (1 - q * q) // 1, 0.3)
        if q > 0.6 and i % 4 == 0 then fx("smoke", o.x, o.y + 0.5, o.z, 0.9 + q, 40, 32, 30, 120 * (1 - q) // 1, q) end
    end
end
core.render.pass("wasteland:colosso", 74, function()
    draw()
    fires()
end)

core.hud.pass("wasteland:colosso", 88, function()
    if clock - laugh_at > 1 then
        laugh_shown = 0
        return
    end
    laugh_shown += (laugh - laugh_shown) * 0.12
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    local function text(x: number, y: number, what: string, size: number, r: number, b: number, c: number)
        core.hud.text(x + 0.0015 * wide, y + 0.002, what, size, 1, 0, 0, 0, 180)
        core.hud.text(x, y, what, size, 1, r, b, c, 250)
    end
    local s = g
    if s and s.does ~= "crolla" then
        -- Three lengths, one for each time it has to be brought down.
        text(0.5, 0.036, "Un signore elegante, tutti quanti", 0.028, 255, 226, 180)
        for i = 1, 3 do
            local x, w = 0.5 + (i - 2) * 0.2 * wide, 0.19
            local full = if i < 3 - s.stage then 1 elseif i == 3 - s.stage then math.clamp(s.hp, 0, 1) else 0
            core.hud.rect(x, 0.072, w, 0.02, 20, 14, 10, 210)
            core.hud.rect(x - (w - 0.008) * (1 - full) / 2 * wide, 0.072, (w - 0.008) * full, 0.012, 235, 150, 60, 250)
        end
        return
    end
    if laugh_phase == "gigante" then return end
    text(0.5, 0.036, "La sua risata", 0.024, 255, 226, 180)
    for i = 1, 5 do
        local q = math.clamp(laugh_shown - i + 1, 0, 1)
        local hot = laugh_shown > 3.9
        core.hud.rect(0.5 + (i - 3) * 0.045 * wide, 0.071, 0.036, 0.026, 20, 14, 10, 210)
        if q > 0.02 then core.hud.rect(0.5 + (i - 3) * 0.045 * wide, 0.071, 0.027 * q, 0.017, 255, if hot then 80 else 170, 60, if hot then 190 + 60 * math.sin(clock * 12) // 1 else 250) end
    end
end)
return nil
