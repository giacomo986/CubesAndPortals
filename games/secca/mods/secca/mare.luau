--!strict
-- All that is seen of the Secca: the mist and the lighthouse's beam in it
-- (core.mist and its kin), the wrecks, the ships, the Lantern in its pieces
-- (forma.luau), the red and the teeth, Vela's scream.
local L = require("./layout")
local P = require("./pezzi")
local F = require("./forma")
local N = require("./nave")
local arrivo = require("./arrivo")
local SEA = L.SEA
local ids: { [string]: number } = {}
local function model(name: string): number
    local m = ids[name] or 0
    if m == 0 then
        m = core.model_id(if string.find(name, ":") then name else "secca:" .. name)
        ids[name] = m
    end
    return m
end
local draw_model, fx = core.render.model, core.render.fx

type Fish = { x: number, y: number, z: number, yaw: number, pitch: number, swing: number, mouth: number, heart: number, beam: number, down: number, shown: number }
local now: Fish = { x = 0, y = 0, z = 0, yaw = 0, pitch = 0, swing = 0, mouth = 0, heart = 0, beam = 0, down = 0.3, shown = 0 }
local to = table.clone(now)
local on, does, fresh = false, "", true
local out = false                            -- the lamp has been put out
local guide = false                          -- and lit again
local broken: { [number]: number } = {}      -- chains, and since when
local hits = { 0, 0, 0 }
type Other = { x: number, z: number, yaw: number, v: number, tx: number, tz: number, tyaw: number, heard: number }
local others: { [number]: Other } = {}
type Bite = { x: number, z: number, r: number, wait: number, t: number, tail: boolean }
local bites: { Bite } = {}
type Shot = { x: number, y: number, z: number, tx: number, ty: number, tz: number, what: string, t: number, long: number }
local shots: { Shot } = {}
type Scream = { x: number, z: number, t: number }
local screams: { Scream } = {}
type Puff = { x: number, y: number, z: number, vx: number, vy: number, vz: number, t: number, long: number, s: number, kind: string }
local puffs: { Puff } = {}
type Heard = { x: number, z: number, t: number }
local heard: { Heard } = {}                  -- what it has just heard, and where: a ring goes out from there
type Dash = { x: number, z: number, yaw: number, side: number, t: number }
local dashes: { Dash } = {}
local shadows: { number } = {}               -- the false ones: how far round the ship from the true one
local faint, prey = 0.0, 0                   -- how much is seen of them; round whose ship
local burst, dead, whisper, flash = 0.0, -1.0, -1.0, 0.0
local wake = 0.0
local fired = -9.0                           -- when a ship last did: the guns spring back
local vela = { a = -38.0, l = 1.5, yaw = 0.0, moves = 0.0 }

local function puff(kind: string, x: number, y: number, z: number, s: number, long: number, vx: number?, vy: number?, vz: number?)
    if #puffs > 220 then table.remove(puffs, 1) end
    table.insert(puffs, { kind = kind, x = x, y = y, z = z, s = s, long = long, vx = vx or 0, vy = vy or 1, vz = vz or 0, t = 0 })
end

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "pesce" then
        does = w[2]
        to = { x = n(3), y = n(4), z = n(5), yaw = n(6), pitch = n(7), swing = n(8), mouth = n(9), heart = n(10), beam = n(11), down = n(12), shown = n(13) }
        if fresh or not on or (to.x - now.x) ^ 2 + (to.z - now.z) ^ 2 > 60 * 60 then now, fresh = table.clone(to), false end
        on = true
    elseif w[1] == "nave" then
        local p = n(2)
        local o = others[p]
        if o == nil then
            o = { x = n(3), z = n(4), yaw = n(5), v = 0, tx = 0, tz = 0, tyaw = 0, heard = 0 }
            others[p] = o
        end
        o.tx, o.tz, o.tyaw, o.v, o.heard = n(3), n(4), n(5), n(6), N.clock
    elseif w[1] == "parte" then
        fresh, bites, shots, screams, dead, broken = true, {}, {}, {}, -1, {}
        shadows, heard, dashes = {}, {}, {}
        out = n(2) == 3
        vela.a = -38
    elseif w[1] == "conto" then hits = { n(3), n(4), n(5) }
    elseif w[1] == "fine" then on, bites, shots, screams = false, {}, {}, {}
    elseif w[1] == "zanne" or w[1] == "coda" then table.insert(bites, { x = n(2), z = n(3), r = n(4), wait = n(5), t = 0, tail = w[1] == "coda" })
    elseif w[1] == "sentito" then table.insert(heard, { x = n(3), z = n(4), t = 0 })
    elseif w[1] == "scatto" then
        table.insert(dashes, { x = n(3), z = n(4), yaw = n(5), side = n(6), t = 0 })
        for _ = 1, 14 do puff("nebbia", n(3) + math.random() * 16 - 8, SEA + math.random() * 2, n(4) + math.random() * 16 - 8, 2.4, 1.1, math.random() * 6 - 3, 2.2, math.random() * 6 - 3) end
    elseif w[1] == "finti" then
        shadows, prey, faint = {}, n(2), 0
        for i = 3, #w do table.insert(shadows, n(i)) end
        N.shadows = #shadows > 0
    elseif w[1] == "sparo" then
        local d = math.sqrt((n(6) - n(3)) ^ 2 + (n(7) - n(4)) ^ 2 + (n(8) - n(5)) ^ 2)
        for k = -1, 1 do
            table.insert(shots, { x = n(3), y = n(4), z = n(5), tx = n(6) + k * 1.4, ty = n(7) + math.abs(k), tz = n(8) - k * 1.4, what = w[9], t = -math.abs(k) * 0.09, long = if w[9] == "cuore" then 0.6 elseif w[9] == "catena" then 0.75 else math.clamp(d / 120, 0.4, 0.9) })
        end
        flash = 1
        fired = N.clock
        for _ = 1, 7 do puff("fumo", n(3) + math.random() * 5 - 2.5, n(4) + math.random(), n(5) + math.random() * 5 - 2.5, 1.7, 1.6, math.random() * 4 - 2, 1.2, math.random() * 4 - 2) end
    elseif w[1] == "rompe" then
        broken[n(2)] = N.clock
        local x, y, z = F.tip(now, now.swing)
        for _ = 1, 16 do puff("scintille", x, y - 5, z, 1.7, 0.8, math.random() * 22 - 11, math.random() * 12, math.random() * 22 - 11) end
    elseif w[1] == "cuore" then
        burst = 1
        N.shake = 0.9
        local x, y, z = F.spot(now, 14, 0, -4)
        for _ = 1, 26 do puff("fuoco", x, y, z, 2.6, 1.2, math.random() * 26 - 13, math.random() * 14 - 3, math.random() * 26 - 13) end
    elseif w[1] == "urlo" then
        table.insert(screams, { x = n(3), z = n(4), t = 0 })
        N.shadows = false
    elseif w[1] == "spento" then out = true
    elseif w[1] == "muore" then dead = 0
    elseif w[1] == "voci" then whisper = 0
    elseif w[1] == "arrivo" then arrivo.begin()
    elseif w[1] == "dopo" then
        on, out, guide = false, true, false
    elseif w[1] == "guida" then
        guide = w[2] == "1"
        if guide then out = true end
    end
end)
core.event.on("core:tick", function(ev)
    burst = math.max(0, burst - ev.dt * 0.7)
    flash = math.max(0, flash - ev.dt * 5)
    if dead >= 0 then dead += ev.dt end
    if whisper >= 0 then
        whisper += ev.dt
        if whisper > 16 then whisper = -1 end
    end
end)

-- ------------------------------------------------ mist, eased from one place's to the next
local mist = { r = 0.055, g = 0.115, b = 0.13, t = 0.008, top = 17.0, bank = 0.05 }
local function fog(dt: number, r: number, g: number, b: number, t: number, top: number, bank: number)
    local k = 1 - math.exp(-dt * 1.6)
    mist.r, mist.g, mist.b, mist.t, mist.bank = mist.r + (r - mist.r) * k, mist.g + (g - mist.g) * k, mist.b + (b - mist.b) * k, mist.t + (t - mist.t) * k, mist.bank + (bank - mist.bank) * k
    if math.abs(mist.top - top) > 12 then mist.top = top else mist.top += (top - mist.top) * k end
    core.mist(mist.r, mist.g, mist.b, mist.t, mist.top, mist.bank, 7)
end
local function lamp(x: number, y: number, z: number, yaw: number, down: number, reach: number, k: number)
    local dx, dy, dz = F.beam(yaw, down)
    core.mist_beam(x, y, z, dx, dy, dz, F.HALF, reach, 1.9 * k, 1.45 * k, 0.85 * k)
end
local function glow(slot: number, x: number, y: number, z: number, reach: number, r: number, g: number, b: number)
    core.mist_light(slot, x, y, z, reach, r, g, b)
end

local function line(ax: number, ay: number, az: number, bx: number, by: number, bz: number, wide: number)
    -- A length of chain, whose model stands 14.6 high.
    local dx, dy, dz = bx - ax, by - ay, bz - az
    local flat = math.sqrt(dx * dx + dz * dz)
    draw_model(model("catena"), ax, ay, az, math.atan2(dx, dz), math.sqrt(flat * flat + dy * dy) / 14.6 * wide, math.atan2(flat, dy))
end

-- ------------------------------------------------ a ship
type Hull = { x: number, y: number, z: number, yaw: number, roll: number, pitch: number, s: number }
local function aboard(h: Hull, r: number, u: number, a: number): (number, number, number)
    local s, c = math.sin(h.yaw), math.cos(h.yaw)
    local sr, cr = math.sin(h.roll), math.cos(h.roll)
    r, u, a = r * h.s, u * h.s, a * h.s
    local right, high = r * cr - u * sr, u * cr + r * sr
    return h.x + c * right - s * a, h.y + high + a * math.sin(h.pitch), h.z - s * right - c * a
end
local function person(name: string, h: Hull, r: number, u: number, a: number, turned: number, clip: string, at: number?)
    local x, y, z = aboard(h, r, u, a)
    local t = at or (N.clock + r * 3) % 60
    draw_model(model(name), x, y, z, h.yaw + turned, 1, h.pitch, h.roll, 0, 1, nil, clip, t)
    if name == "vela" then
        local eyes = if clip == "point" then "scared" elseif N.clock % 4.3 < 0.13 then "shut" else "angry"
        -- Worn: a face has no clips of its own, it goes where her head goes.
        draw_model(model("vela_eyes_" .. eyes), x, y, z, h.yaw + turned, 1, h.pitch, h.roll, 0, 1, nil, clip, t, nil, nil, nil, model(name))
        draw_model(model("vela_mouth_" .. (if clip == "point" then "open" else "angry")), x, y, z, h.yaw + turned, 1, h.pitch, h.roll, 0, 1, nil, clip, t, nil, nil, nil, model(name))
    end
end
local screws = 0.0                           -- how far round her propellers are, in seconds of their clip
-- `gone`: she who is at the wheel and Vela are on their way up its side.
local function ship(h: Hull, crew: boolean, screaming: boolean, gone: boolean?)
    for _, name in P.PARTS do
        local clip, at = "idle", N.clock % 6
        if name == "motori" then at = screws
        elseif name == "cannoni" and N.clock - fired < 1.1 then clip, at = "fire", N.clock - fired end
        draw_model(model(`morsalto_{name}_{P.at[name]}`), h.x, h.y, h.z, h.yaw, h.s, h.pitch, h.roll, 0, 1, nil, clip, at)
    end
    if not crew then return end
    if not gone then
        -- At the wheel, on the cabin's roof: whoever is playing, as they are.
        local hx, hy, hz = aboard(h, 0, L.POOP, L.HELM)
        core.render.player(hx, hy, hz, h.yaw, 1, h.pitch, h.roll, 1, "timone", N.clock % 60)
        person("vela", h, 0, L.HIGH + 0.02, 10.6, 0, if screaming then "point" else "idle")
    end
    person("cannoniere", h, 2.0, L.HIGH, 2.6, -math.pi / 2, if flash > 0.1 then "chop" else "idle")
    person("mozzo", h, -1.9, L.HIGH, 0.4, 1.9, "swab")
end
-- What burns.
local function fire(x: number, y: number, z: number, s: number, seed: number)
    for j = 0, 2 do
        local o = seed + j * 2.1
        fx("flame", x + math.cos(o) * s * 0.5, y, z + math.sin(o) * s * 0.5, s * (0.8 + 0.25 * math.sin(N.clock * 9 + o * 5)), 255, 150, 50, 235, (N.clock * 0.9 + o) % 1)
    end
    fx("glow", x, y + s * 0.6, z, s * 2.1, 255, 130, 40, 70, 0.3)
    if math.random() < 0.12 then puff("brace", x + math.random() * s - s / 2, y + s, z + math.random() * s - s / 2, 0.18, 2.2, math.random() * 2 - 1, 3, math.random() * 2 - 1) end
    if math.random() < 0.07 then puff("nero", x, y + s * 1.6, z, s * 0.9, 3, 0.6, 2.6, 0) end
end

-- ------------------------------------------------ the Lantern
local MADE: { [string]: { string } } = require("./corpo")
local FROM: { [string]: { number } } = { corpo = { 0, 0, 0 }, mandibola = { -2, 0, -2 }, coda = { -46, 0, 0 }, pinna_l = { 0, 15, -7 }, pinna_r = { 0, -15, -7 },
                                         braccio = { 12, 0, 20 }, nocciolo = { -8, 0, -3 } }
local function piece(p: Fish, name: string, yaw: number?, pitch: number?, roll: number?, s: number?, alpha: number?)
    local o = FROM[name]
    local x, y, z = F.spot(p, o[1], o[2], o[3])
    for _, one in MADE[name] do draw_model(model(one), x, y, z, p.yaw + (yaw or 0), s or 1, p.pitch + (pitch or 0), roll or 0, 0, alpha or 1) end
end
-- A shadow of it, that is only mist: no light in its throat, and eyes that go out and come back.
local function shadow(p: Fish, a: number)
    local t = N.clock
    piece(p, "corpo", 0, 0, 0, 1, a)
    piece(p, "mandibola", 0, 0.16 - p.mouth * 0.32, 0, 1, a)
    piece(p, "coda", math.sin(t * 0.9 + p.yaw) * 0.2, 0, 0, 1, a)
    piece(p, "braccio", p.swing, 0, 0, 1, a)
    for _, l in { 21.6, -21.6 } do
        local x, y, z = F.spot(p, 25, l, 13)
        fx("glow", x, y, z, 5, 90, 170, 150, 150 * a * (0.55 + 0.45 * math.sin(t * 3 + p.yaw * 5)) // 1, 0.3)
    end
    for j = 0, 3 do
        local x, y, z = F.spot(p, 30 - j * 22, math.sin(t + j * 2) * 12, -2)
        fx("smoke", x, y, z, 20, 60, 96, 104, 60 * a // 1, 0.4)
    end
end
-- `lit`: how bright the lamp is; `stands`: the lighthouse is on its head, where one climbs it.
local function lantern(p: Fish, lit: number, stands: boolean, lives: boolean)
    local t = N.clock
    local move = if lives then 1 else 0.15
    local breath = math.sin(t * 0.8) * 0.012 * move
    piece(p, "corpo", 0, 0)
    piece(p, "mandibola", 0, 0.16 - p.mouth * 0.32 + breath)
    -- Up over a ship, its tail bends; and down it comes.
    local rears = if does == "affonda" and p == now then math.clamp(-p.pitch * 0.9, 0, 0.5) else 0
    piece(p, "coda", math.sin(t * 0.9) * 0.2 * move, -rears)
    piece(p, "pinna_l", 0, math.sin(t * 1.1) * 0.08 * move, math.sin(t * 1.1) * 0.16 * move)
    piece(p, "pinna_r", 0, math.sin(t * 1.1) * 0.08 * move, -math.sin(t * 1.1) * 0.16 * move)
    -- The eyes, two lit portholes, and what burns in its throat.
    if lives then
        for _, l in { 21.6, -21.6 } do
            local x, y, z = F.spot(p, 25, l, 13)
            fx("glow", x, y, z, 5.4, 120, 220, 240, 100, 0.3)
        end
    end
    local ex, ey, ez = F.spot(p, 4, 0, -4)
    local warm = if lives then 0.35 + p.mouth * 0.5 + p.heart * 1.6 + burst * 2 else 0
    glow(2, ex, ey, ez, if warm > 0 then 46 else 0, 1.5 * warm, 0.62 * warm, 0.18 * warm)
    if lives and p.mouth > 0.3 then
        for j = 0, 4 do
            local bx, by, bz = F.spot(p, -2 + j * 5, math.sin(t * 2 + j * 2) * 6, -4 + math.sin(t * 3 + j) * 3)
            fx("glow", bx, by, bz, 5 + j, 255, 120, 40, (34 + 30 * p.heart) * p.mouth // 1, 0.3)
        end
    end
    if p.heart > 0.03 then
        local x, y, z = F.spot(p, -8 + p.heart * 18, 0, -3)
        local beat = 1 + 0.12 * math.max(0, math.sin(t * 7))
        draw_model(model("nocciolo"), x, y, z, p.yaw + t * 0.4, 1.25 * beat * p.heart, p.pitch)
        fx("glow", x, y, z, 15 * beat * p.heart, 255, 190, 70, 190, 0.3)
        fx("glow", x, y, z, 6 * beat * p.heart, 255, 240, 190, 235, 0.3)
    end
    -- The lure.
    local tx, ty, tz
    local tower = p.yaw + p.swing
    local roll = 0.0
    if stands then
        piece(p, "braccio", 0, 0.647, 0, 0.78)
        tx, ty, tz = F.spot(p, L.TOWER.a, 0, L.TOWER.base + 39)
    else
        piece(p, "braccio", p.swing, 0)
        tx, ty, tz = F.tip(p, p.swing)
        roll = math.sin(t * 0.9) * 0.03 + (if does == "pende" or does == "aggancia" then math.sin(t * 2.3) * 0.38 else 0)
    end
    draw_model(model("faro"), tx, ty, tz, tower, 1, 0, roll)
    if lit > 0.02 then
        draw_model(model("lume"), tx, ty, tz, tower, 1, 0, roll)
        local y = ty - F.LIGHT
        fx("glow", tx, y, tz, 13, 255, 214, 130, 120 * math.min(lit, 1) // 1, 0.3)
        fx("glow", tx, y, tz, 4.5, 255, 246, 214, 230 * math.min(lit, 1) // 1, 0.3)
        glow(1, tx, y, tz, 40, 1.5 * lit, 1.05 * lit, 0.5 * lit)
    else glow(1, tx, ty, tz, 0, 0, 0, 0) end
    if not stands then
        -- Three chains from its collar up to the arm.
        for i = 1, 3 do
            local o = (i - 2) * 2.1
            local ax, ay, az = tx + math.cos(tower + o) * 3.4, ty - 15.5, tz - math.sin(tower + o) * 3.4
            local bx, by, bz = F.spot(p, F.ARM[1] + (48 - (i - 1) * 9) * math.cos(p.swing), (48 - (i - 1) * 9) * math.sin(p.swing), 45 + (i - 1) * 2)
            local gone = broken[i]
            if gone or hits[i] >= 4 then
                -- What is left of it swings from the arm.
                local s = math.sin(t * 2.2 + i) * 2.5
                line(bx, by, bz, bx + s, by - 8, bz + s * 0.4, 1)
            else
                line(ax, ay, az, bx, by, bz, 1)
                if N.part == 1 and on then
                    -- The one the guns are on shines; the more it is hit, the more.
                    local first = (i == 1 or hits[1] >= 4) and (i < 3 or hits[2] >= 4)
                    if first then
                        local q = 0.6 + 0.4 * math.sin(t * 6)
                        for j = 1, 4 do fx("glow", ax + (bx - ax) * j / 5, ay + (by - ay) * j / 5, az + (bz - az) * j / 5, 1.7, 120, 214, 255, 170 * q // 1, 0.3) end
                    end
                end
            end
        end
    end
    return tx, ty - F.LIGHT, tz
end

local function wrecks()
    for i, w in L.WRECKS do
        local bob = math.sin(N.clock * 0.4 + i) * 0.35
        draw_model(model(if i % 2 == 0 then "relitto_vele" else "relitto"), w.x, SEA - 3.4 + bob, w.z, w.yaw, w.s, (i % 3 - 1) * 0.12, w.roll)
        draw_model(model(if i % 2 == 0 then "relitto" else "relitto_vele"), w.x, SEA - 3.4 + bob, w.z, w.yaw, w.s, (i % 3 - 1) * 0.12, w.roll)
        if i <= 2 then
            local y = SEA + 3.5
            fire(w.x + 2, y, w.z, 2.4, i)
            glow(2 + i, w.x + 2, y + 2, w.z, 24, 1.1, 0.5, 0.16)
        end
    end
end

-- ------------------------------------------------ what happens
local function strikes(dt: number)
    for i = #bites, 1, -1 do
        local o = bites[i]
        o.t += dt
        if o.t > o.wait + 1.7 then
            table.remove(bites, i)
            continue
        end
        if o.t < o.wait then
            local q = o.t / o.wait
            local a = 0.6 + 0.4 * math.sin(o.t * (9 + q * 16))
            draw_model(model("zona_tonda"), o.x, SEA + 0.9, o.z, 0, o.r, 0, 0, 0, a)
            draw_model(model("zona_piena"), o.x, SEA + 0.95, o.z, 0, o.r * q, 0, 0, 0, a * 0.9)
            for j = 0, 17 do
                local u, v = j / 18 * 2 * math.pi, (j + 1) / 18 * 2 * math.pi
                fx("streak", o.x + math.cos(u) * o.r, SEA + 1.2, o.z + math.sin(u) * o.r, 0.4, 255, 60, 40, 235 * a // 1, 0.3, o.x + math.cos(v) * o.r, SEA + 1.2, o.z + math.sin(v) * o.r)
            end
            fx("glow", o.x, SEA + 1, o.z, o.r * 1.2, 255, 50, 30, 60 * a // 1, 0.3)
        else
            local s = o.t - o.wait
            local up = if s < 0.14 then s / 0.14 elseif s < 0.9 then 1 else math.max(0, 1 - (s - 0.9) / 0.7)
            if s - dt < 0 then
                for j = 1, 14 do puff("nebbia", o.x + math.cos(j) * o.r * 0.7, SEA + 1, o.z + math.sin(j) * o.r * 0.7, 3, 1.4, math.cos(j) * 7, 6, math.sin(j) * 7) end
                if (o.x - N.x) ^ 2 + (o.z - N.z) ^ 2 < 40 * 40 then N.shake = math.max(N.shake, 0.6) end
            end
            if o.tail then
                -- Its tail came down here: the mist is thrown up in a crown.
                if s - dt < 0 then
                    for j = 1, 26 do
                        local a = j / 26 * 2 * math.pi
                        puff("nebbia", o.x + math.cos(a) * o.r * 0.5, SEA + 1, o.z + math.sin(a) * o.r * 0.5, 4, 1.8, math.cos(a) * 20, 14, math.sin(a) * 20)
                    end
                    for _ = 1, 18 do puff("scintille", o.x, SEA + 2, o.z, 1.6, 0.9, math.random() * 30 - 15, 14, math.random() * 30 - 15) end
                    if (o.x - N.x) ^ 2 + (o.z - N.z) ^ 2 < 60 * 60 then N.shake = math.max(N.shake, 1.1) end
                end
                if s < 0.6 then fx("ring", o.x, SEA + 1.4, o.z, o.r * (1 + s * 2.4), 200, 236, 240, 200 * (1 - s / 0.6) // 1, s / 0.6) end
                continue
            end
            for j = 0, 6 do
                local a = j / 7 * 2 * math.pi + o.x
                local r = if j == 0 then 0 else o.r * 0.72
                -- They close towards the middle.
                draw_model(model("dente"), o.x + math.cos(a) * r, SEA - 13 + 13 * up, o.z + math.sin(a) * r, math.atan2(math.cos(a), math.sin(a)), 1.1 + (j % 3) * 0.15, -0.24 * up, 0)
            end
        end
    end
    for i = #shots, 1, -1 do
        local o = shots[i]
        o.t += dt
        if o.t < 0 then continue end
        local q = o.t / o.long
        if q >= 1 then
            for _ = 1, 3 do puff(if o.what == "acqua" then "nebbia" else "scintille", o.tx, o.ty, o.tz, 1.6, 0.7, math.random() * 12 - 6, 5, math.random() * 12 - 6) end
            fx("glow", o.tx, o.ty, o.tz, 7, 150, 220, 255, 230, 0.3)
            table.remove(shots, i)
            continue
        end
        local function at(k: number): (number, number, number)
            k = math.max(k, 0)
            return o.x + (o.tx - o.x) * k, o.y + (o.ty - o.y) * k + math.sin(k * math.pi) * 3, o.z + (o.tz - o.z) * k
        end
        local x, y, z = at(q)
        local bx, by, bz = at(q - 0.22)
        fx("streak", x, y, z, 0.75, 120, 206, 255, 235, 0.3, bx, by, bz)
        fx("glow", x, y, z, 2.6, 130, 210, 255, 210, 0.3)
        fx("glow", x, y, z, 1.1, 236, 250, 255, 255, 0.3)
    end
    -- What it has heard: a ring from the ship out to it, gold, as sound goes.
    for i = #heard, 1, -1 do
        local o = heard[i]
        o.t += dt
        if o.t > 1.5 then
            table.remove(heard, i)
            continue
        end
        for k = 0, 2 do
            local q = o.t / 1.5 - k * 0.13
            if q <= 0 then continue end
            local r, a = 4 + q * 46, 200 * (1 - q) * (1 - k * 0.25) // 1
            for j = 0, 27 do
                local u, v = j / 28 * 2 * math.pi, (j + 1) / 28 * 2 * math.pi
                fx("streak", o.x + math.cos(u) * r, SEA + 1.5, o.z + math.sin(u) * r, 0.4 + q * 0.5, 255, 206, 110, a, 0.3, o.x + math.cos(v) * r, SEA + 1.5, o.z + math.sin(v) * r)
            end
        end
    end
    -- A dash: the mist cut in lines, the way she went.
    for i = #dashes, 1, -1 do
        local o = dashes[i]
        o.t += dt
        if o.t > 0.7 then
            table.remove(dashes, i)
            continue
        end
        local s, c = math.sin(o.yaw), math.cos(o.yaw)
        local wx, wz = -s, -c
        if o.side ~= 0 then wx, wz = -c * o.side, s * o.side end
        local a = 200 * (1 - o.t / 0.7) // 1
        for j = 0, 12 do
            local across, up = (j % 5 - 2) * (if o.side ~= 0 then 5.2 else 1.9), 1 + (j * 7 % 5) * 2.2
            local x, z = o.x - wz * across, o.z + wx * across
            local far = 17 * math.min(1, o.t * 3.2) - (j * 5 % 7)
            fx("streak", x + wx * far, SEA + up, z + wz * far, 0.32, 200, 236, 240, a, 0.3, x + wx * (far - 9), SEA + up, z + wz * (far - 9))
        end
    end
    if N.mode == "nave" then
        glow(6, N.x, SEA + 5, N.z, if flash > 0 then 34 else 0, 0.7 * flash, 1.3 * flash, 1.9 * flash)
    end
    -- The scream: rings that go out from the bow towards it, one inside the next.
    local lit = 0.0
    for i = #screams, 1, -1 do
        local o = screams[i]
        o.t += dt
        if o.t > 3.4 then
            table.remove(screams, i)
            continue
        end
        local dx, dz = now.x - o.x, now.z - o.z
        local d = math.max(math.sqrt(dx * dx + dz * dz), 1)
        dx, dz = dx / d, dz / d
        lit = math.max(lit, math.min(1, o.t * 3) * math.min(1, (3.4 - o.t) * 1.2))
        for k = 0, 6 do
            local far = (o.t - k * 0.24) * 46
            if far < 1 or far > 120 then continue end
            local r = 1.5 + far * 0.2
            local a = 215 * (1 - far / 120) // 1
            local cx, cy, cz = o.x + dx * (9 + far), SEA + 7 + far * 0.02, o.z + dz * (9 + far)
            for j = 0, 21 do
                local u, v = j / 22 * 2 * math.pi, (j + 1) / 22 * 2 * math.pi
                fx("streak", cx - dz * math.cos(u) * r, cy + math.sin(u) * r, cz + dx * math.cos(u) * r, 0.3 + far * 0.006, 186, 236, 250, a, 0.3,
                    cx - dz * math.cos(v) * r, cy + math.sin(v) * r, cz + dx * math.cos(v) * r)
            end
        end
    end
    if N.part == 3 then
        -- And for as long, it is seen: pale, out of the dark.
        local x, y, z = F.spot(now, 58, 0, 44)
        local k = math.max(lit, math.min(1, now.shown))
        glow(5, x, y, z, if k > 0 then 80 else 0, 0.34 * k, 0.6 * k, 0.72 * k)
    else glow(5, 0, 0, 0, 0, 0, 0, 0) end
end

local function dust(dt: number)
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
        if o.kind == "nebbia" then fx("smoke", x, y, z, o.s * (0.8 + t * 1.6), 86, 122, 130, 130 * (1 - t) // 1, t)
        elseif o.kind == "fumo" then fx("smoke", x, y, z, o.s * (0.7 + t * 1.9), 120, 150, 168, 140 * (1 - t) // 1, t)
        elseif o.kind == "nero" then fx("smoke", x, o.y + o.vy * o.t, z, o.s * (0.8 + t * 1.7), 18, 20, 24, 130 * (1 - t) // 1, t)
        elseif o.kind == "scintille" then fx("sparks", x, y - 4 * o.t * o.t, z, o.s, 190, 232, 255, 255, t)
        elseif o.kind == "brace" then fx("glow", o.x + o.vx * o.t, o.y + o.vy * o.t, o.z + o.vz * o.t, o.s, 255, 170, 70, 255 * (1 - t) // 1, 0.3)
        else fx("glow", x, y, z, o.s * (1 - t * 0.6), 255, 190 - 110 * t // 1, 60, 230 * (1 - t) // 1, 0.3) end
    end
end

-- Rags of mist that go by, near: what tells the eye it is moving. `wind`: how fast they go, by themselves.
local function rags(x: number, y: number, z: number, wide: number, wind: number)
    for i = 0, 13 do
        local gx = (i * 37.7 + N.clock * wind) % (wide * 2) - wide
        local gz = (i * 61.3 + i * i * 7) % (wide * 2) - wide
        local px, pz = x + (gx - x) % (wide * 2) - wide, z + (gz - z) % (wide * 2) - wide
        local d = math.sqrt((px - x) ^ 2 + (pz - z) ^ 2)
        local a = 34 * math.clamp((wide - d) / 20, 0, 1) * math.clamp((d - 9) / 12, 0, 1)
        if a > 1 then fx("smoke", px, y + math.sin(i * 2.3 + N.clock * 0.2) * 1.5, pz, 9 + i % 4 * 2, 74, 108, 116, a // 1, 0.4) end
    end
end

-- ------------------------------------------------ the places
local COVERS: { { x: number, y: number, z: number, r: number } } = {}   -- as lotta.luau has them
for _, c in L.COVER do
    local x, y, z = L.on(c.a, c.l, (L.back(c.a, c.l) or 15) + c.r * 0.6)
    table.insert(COVERS, { x = x, y = y, z = z, r = c.r })
end
local function ring(x: number, y: number, z: number, r: number, wide: number, a: number)
    for j = 0, 17 do
        local u, v = j / 18 * 2 * math.pi, (j + 1) / 18 * 2 * math.pi
        fx("streak", x + math.cos(u) * r, y, z + math.sin(u) * r, wide, 90, 200, 255, a, 0, x + math.cos(v) * r, y, z + math.sin(v) * r)
    end
end
local moored: () -> ()
local HOME: Fish = { x = L.BACK.x, y = L.BACK.y, z = L.BACK.z, yaw = 0, pitch = 0, swing = 0, mouth = 0.3, heart = 0, beam = 0, down = 0.4, shown = 0 }
local function on_back(dt: number, fight: boolean)
    local p = if fight then now else HOME
    for i = 1, 8 do
        local c = L.COVER[i]
        if c and fight then
            local x, y, z = L.on(c.a, c.l, (L.back(c.a, c.l) or 15) + c.r * 0.6)
            core.mist_shade(i, x, y, z, c.r)
        else core.mist_shade(i, 0, 0, 0, 0) end
    end
    fog(dt, if guide then 0.10 else 0.055, if guide then 0.135 else 0.115, if guide then 0.135 else 0.13, if guide then 0.005 else 0.009, L.BACK.y - 5, 0.05)
    local lit = if guide or not out then 1 else 0
    local x, y, z = lantern(p, lit, true, fight and not out)
    if lit > 0 then lamp(x, y, z, if guide then 0.35 else p.beam, if guide then 0.06 else p.down, 200, if guide then 0.8 else 1)
    else core.mist_beam(0, 0, 0, 0, 0, -1, 9, 0) end
    -- The old ship, and the pieces of others one hides behind.
    local ox, oy, oz = L.on(L.OLD.a, L.OLD.l, L.old_deck() - L.HIGH * L.OLD.s)
    draw_model(model("relitto"), ox, oy, oz, 0, L.OLD.s)
    draw_model(model("relitto_vele"), ox, oy, oz, 0, L.OLD.s)
    for i = 5, 7 do
        local c = L.COVER[i]
        local cx, cy, cz = L.on(c.a, c.l, (L.back(c.a, c.l) or 20) - 0.8)
        draw_model(model("relitto"), cx, cy, cz, i * 1.3, 0.3, 0.3, (i % 2 - 0.5) * 1.5)
    end
    if fight then
        moored()
        for k, q in { { -14, -2 }, { -2, 2 }, { 5, -1 } } do
            local fx_, fy, fz = L.on(q[1], q[2], L.old_deck() + 0.1)
            fire(fx_, fy, fz, 2.2, k * 3)
        end
        glow(3, ox, oy + 9, oz, 26, 1.1, 0.54, 0.18)
        -- And here and there along it, off the way.
        for k, q in { { -33, -6.5 }, { -20, 7.5 }, { 12, -8 } } do
            local fx_, fy, fz = L.on(q[1], q[2], (L.back(q[1], q[2]) or 15) + 0.2)
            fire(fx_, fy, fz, 1.9, k * 5)
            glow(3 + k, fx_, fy + 2.5, fz, 16, 0.75, 0.36, 0.12)
        end
        -- Vela, ahead, from one shade to the next: where she stops one is safe.
        local px, py, pz = core.player_pos(1)
        if px and py and pz and N.part == 2 then
            local a = L.BACK.z - pz
            local goal, side = 25.0, 5.0
            for _, c in L.COVER do
                if c.a - 3.5 > a + 1.5 then
                    goal, side = c.a - 3.4, c.l
                    break
                end
            end
            if a > 22 then goal, side = 24, 6 end
            if goal == L.OLD.a - 3.4 then
                -- Round the old ship's stern, and in the shade of her side.
                goal, side = -13, 5.3
                if vela.a < -20 and vela.l < 4.5 then goal, side = -23.5, 5.3 end
            end
            -- The same blue ring as at sea: there the light does not come, or there the climb begins.
            local up = pz and py > L.BACK.y + L.TOWER.base + 2.5 and (px - L.BACK.x) ^ 2 + (a - L.TOWER.a) ^ 2 < 64
            local ra, rl = if a > 22 then L.TOWER.a + math.cos(L.turn(0)) * 4.6 else goal, if a > 22 then math.sin(L.turn(0)) * 4.6 else side
            if not up and not out then
                local rx, ry, rz = L.on(ra, rl, (L.back(ra, rl) or 20) + 0.25)
                local q = 200 + 45 * math.sin(N.clock * 3) // 1
                ring(rx, ry, rz, 1.5, 0.28, q)
                -- And a thread of light over it, to be found by from the shelter before.
                fx("glow", rx, ry + 0.4, rz, 2.6, 80, 190, 255, q // 2, 0)
                for j = 0, 4 do fx("streak", rx, ry + 0.2 + j * 2.6, rz, 0.34 - j * 0.05, 90, 200, 255, q * (5 - j) // 7, 0, rx, ry + 2.8 + j * 2.6, rz) end
            end
            -- In whose shade they stand, and when the light is a second away.
            local flat = math.sqrt((px - x) ^ 2 + (pz - z) ^ 2)
            N.safe = not out and not up and flat > 9 and F.shaded(x, y, z, px, py + 1, pz, COVERS)
            local off = F.off(p.beam, math.atan2(-(px - x), -(pz - z)))
            N.comes = not out and not up and flat > 9 and not N.safe and off > -0.16 and off < 1.3
            local da, dl = goal - vela.a, side - vela.l
            local d = math.sqrt(da * da + dl * dl)
            local runs = d > 0.3
            if runs then
                local v = math.min(6.2 * dt, d)
                vela.a, vela.l = vela.a + da / d * v, vela.l + dl / d * v
                vela.yaw = F.turned(vela.yaw, math.atan2(dl, da), 9 * dt)
            else vela.yaw = F.turned(vela.yaw, math.atan2(-(px - (L.BACK.x - vela.l)), -(pz - (L.BACK.z - vela.a))), 5 * dt) end
            local vx, vy, vz = L.on(vela.a, vela.l, L.back(vela.a, vela.l) or 20)
            glow(8, vx, vy + 1.8, vz, 15, 0.8, 0.56, 0.28)                        -- she carries a light
            local clip = if runs then "run" else "idle"
            draw_model(model("vela"), vx, vy, vz, vela.yaw, 1, 0, 0, 0, 1, nil, clip, N.clock % 60)
            draw_model(model("vela_eyes_" .. (if N.clock % 4 < 0.12 then "shut" else "angry")), vx, vy, vz, vela.yaw, 1, 0, 0, 0, 1, nil, clip, N.clock % 60, nil, nil, nil, model("vela"))
            draw_model(model("vela_mouth_angry"), vx, vy, vz, vela.yaw, 1, 0, 0, 0, 1, nil, clip, N.clock % 60, nil, nil, nil, model("vela"))
        end
    else
        glow(3, ox, oy + 8, oz, 26, 0.55, 0.42, 0.25)
        local jx, jy, jz = L.on(L.OLD.a + 3.4, -1.7, L.old_deck())
        -- Under the mast, as it fell; then on whoever tried it (core.player_wear, scene.luau).
        if not N.coat then draw_model(model("camice"), jx, jy + 0.16, jz, 0.7, 1, -math.pi / 2) end
        if whisper >= 0 then
            -- They go up, one by one.
            for i = 0, 8 do
                local s = whisper * 0.8 - i * 0.55
                if s < 0 then continue end
                local o = i * 0.9
                local vx, vy, vz = L.on(L.OLD.a + 5 + math.cos(o) * 5, math.sin(o) * 4, L.old_deck() + 0.8 + s * 1.6)
                local a = 190 * math.clamp(s * 2, 0, 1) * math.clamp((7 - s) / 3, 0, 1) // 1
                fx("glow", vx, vy, vz, 1.1, 190, 232, 246, a, 0.3)
                fx("glow", vx, vy, vz, 0.35, 245, 252, 255, a, 0.3)
            end
        end
    end
    local ex, _, ez = core.render.eye()
    rags(ex or 0, L.BACK.y - 3, ez or 0, 60, 1.1)
end
-- ------------------------------------------------ alongside its tail
local function rope(ax: number, ay: number, az: number, bx: number, by: number, bz: number, sag: number)
    local dx, dy, dz = bx - ax, by - ay, bz - az
    local n = math.clamp(math.sqrt(dx * dx + dy * dy + dz * dz) // 0.2, 1, 110)
    for i = 0, n do
        local k = i / n
        core.render.box(ax + dx * k, ay + dy * k - sag * 4 * k * (1 - k), az + dz * k, 0.13, 0.19, 0.13, 184, 150, 98, 255)
    end
end
-- The rope k of the grapples: from her rail to its back.
local function grapple(h: Hull, p: Fish, k: number): (number, number, number, number, number, number)
    local ax, ay, az = aboard(h, 3.1 * N.flank, L.HIGH + 1.2, -7.5 + k * 4.2)
    local a = F.BOARD.a - 8.5 + k * 4.4
    local bx, by, bz = F.spot(p, a, 2.4 * N.flank, (L.back(a, 2 * N.flank) or 9) + 0.3)
    return ax, ay, az, bx, by, bz
end
-- They are thrown one after the other, bite, are drawn tight; then Vela goes up one and whoever plays up the next.
local function boarding(h: Hull)
    local t = N.film_t
    for k = 0, 3 do
        local s = math.clamp((t - 0.35 - k * 0.13) / 0.55, 0, 1)
        if s <= 0 then continue end
        local ax, ay, az, bx, by, bz = grapple(h, now, k)
        local x, y, z = ax + (bx - ax) * s, ay + (by - ay) * s + math.sin(s * math.pi) * 4.5, az + (bz - az) * s
        rope(ax, ay, az, x, y, z, if s < 1 then 0.8 else 1.3 * math.exp(-math.max(0, t - 1.35) * 4) + 0.12)
        core.render.box(x, y, z, 0.7, 0.2, 0.2, 96, 102, 114, 255)
        core.render.box(x, y, z, 0.2, 0.2, 0.7, 96, 102, 114, 255)
        core.render.box(x, y + 0.2, z, 0.24, 0.5, 0.24, 122, 128, 140, 255)
        if s >= 1 and t - 0.9 - k * 0.13 < 0.07 then
            puff("scintille", x, y, z, 1.2, 0.5, 0, 3, 0)
            N.shake = math.max(N.shake, 0.35)
        end
    end
    local faces = now.yaw - N.flank * math.pi / 2
    for i = 0, 1 do
        local s = (t - 1.75 - i * 0.55) / 2.3
        if s <= 0 then continue end
        local ax, ay, az, bx, by, bz = grapple(h, now, 2 - i)
        local u = math.min(s, 1)
        local x, y, z = ax + (bx - ax) * u, ay + (by - ay) * u - 1.1 * (1 - u) ^ 0.5, az + (bz - az) * u
        local clip = "climb"
        if s > 1 then
            -- Up: two steps on, and a look ahead.
            local on = math.min((s - 1) * 6, 2.2)
            x, z = x - math.sin(faces) * on, z - math.cos(faces) * on
            clip = if on < 2.2 then "run" else "idle"
        end
        if i == 0 then
            draw_model(model("vela"), x, y, z, faces, 1, 0, 0, 0, 1, nil, clip, N.clock % 60)
            draw_model(model("vela_eyes_angry"), x, y, z, faces, 1, 0, 0, 0, 1, nil, clip, N.clock % 60, nil, nil, nil, model("vela"))
            draw_model(model("vela_mouth_angry"), x, y, z, faces, 1, 0, 0, 0, 1, nil, clip, N.clock % 60, nil, nil, nil, model("vela"))
        else core.render.player(x, y, z, faces, 1, 0, 0, 1, clip, N.clock % 60) end
    end
end
-- And there she stays, while one is up on it.
local MOORED: Hull = { x = 0, y = 0, z = 0, yaw = 0, roll = 0, pitch = 0, s = 1 }
moored = function()
    local x, z, yaw = F.board(HOME, N.flank)
    local h = MOORED
    h.x, h.y, h.z, h.yaw = x, L.BACK.y + F.BOARD.up + math.sin(N.clock * 0.8) * 0.12, z, yaw
    h.roll = math.sin(N.clock * 0.7) * 0.02
    ship(h, false, false)
    person("cannoniere", h, 1.5 * N.flank, L.HIGH, -1, -math.pi / 2 * N.flank, "idle")
    person("mozzo", h, 2.0 * N.flank, L.HIGH, 3.4, -math.pi / 2 * N.flank, "idle")
    for k = 0, 3 do
        local ax, ay, az, bx, by, bz = grapple(h, HOME, k)
        rope(ax, ay, az, bx, by, bz, 0.12)
    end
    local lx, ly, lz = aboard(h, 0, 7.2, -8.8)
    glow(7, lx, ly, lz, 20, 0.95, 0.66, 0.34)
end
-- Where one is to come to, at sea: a wide blue ring by its tail, on the side one is nearer to, and light standing over it.
local function shore()
    local best, bx, bz = math.huge, 0.0, 0.0
    for _, side in { 1, -1 } do
        local x, z = F.board(now, side)
        local d = (x - N.x) ^ 2 + (z - N.z) ^ 2
        if d < best then best, bx, bz = d, x, z end
    end
    N.shore = math.sqrt(best)
    local near = N.shore < F.NEAR
    local a = 210 + 45 * math.sin(N.clock * (if near then 9 else 3)) // 1
    ring(bx, SEA + 1.4, bz, F.NEAR, 1.4, a)
    ring(bx, SEA + 1.4, bz, F.NEAR * (1 - N.clock * 0.5 % 1), 0.7, a // 2)
    if near then return end
    fx("glow", bx, SEA + 2, bz, 18, 80, 190, 255, a // 2, 0)
    for j = 0, 7 do fx("streak", bx, SEA + 1 + j * 9, bz, 2.6 - j * 0.2, 90, 200, 255, a * (8 - j) // 9, 0, bx, SEA + 10 + j * 9, bz) end
end
-- She rides at anchor. One stands on blocks, which do not move: so it is the sea, and all that is on it, that goes
-- up and down and leans, and of herself only as much as feet on her deck can bear.
local function waiting(dt: number)
    local D = L.DECK
    local t = N.clock
    local heave = math.sin(t * 0.62) * 0.75 + math.sin(t * 1.03 + 1) * 0.3
    local leans, dips = math.sin(t * 0.47) * 0.016, math.sin(t * 0.62 + 1.2) * 0.012
    local function rides(x: number, z: number): number return -heave + x * leans + z * dips end
    local h: Hull = { x = D.x, y = D.y, z = D.z, yaw = 0, roll = leans * 0.45, pitch = dips * 0.3, s = 1 }
    fog(dt, if guide then 0.10 else 0.055, if guide then 0.135 else 0.115, if guide then 0.135 else 0.13, if guide then 0.0045 else 0.0075, D.y - 4 - heave, 0.05)
    for i = 1, 8 do core.mist_shade(i, 0, 0, 0, 0) end
    ship(h, false, false)
    person("cannoniere", h, 2.2, L.HIGH, -2.5, -1.2, "idle")
    person("mozzo", h, -1.9, L.HIGH, 5.2, 2.2, "swab")
    for i = 0, 1 do
        local x, y, z = D.x + (if i == 0 then -2.9 else 2.9), D.y + L.HIGH + 3.4, D.z + 9.2
        local k = 0.93 + 0.07 * math.sin(t * 7 + i * 2) * math.sin(t * 3.1)
        glow(3 + i, x, y, z, 15, 0.85 * k, 0.6 * k, 0.3 * k)
    end
    -- And one before Vela, for her face: the light in the mist is all behind her.
    glow(6, D.x + 0.2, D.y + L.HIGH + 2.5, D.z - 4.9, 7, 0.8, 0.6, 0.36)
    -- Far ahead of the bow, turning in the mist.
    local f: Fish = { x = D.x + 26, y = D.y + 6 + rides(26, -150), z = D.z - 150, yaw = -2.2, pitch = 0, swing = math.sin(N.clock * 0.2) * 0.3, mouth = 0.4, heart = 0, beam = 0, down = 0, shown = 0 }
    local x, y, z = lantern(f, 1, false, not guide)
    if guide then lamp(x, y, z, 1.9, 0.02, 260, 0.9) else lamp(x, y, z, N.clock * 0.35, 0.2, 230, 1) end
    for i, w in { { -44, -52, 1.1, 0.5 }, { 52, -70, 2.6, -0.6 }, { -70, 30, 0.3, 0.4 }, { 48, 34, 4, -0.5 } } do
        draw_model(model("relitto"), D.x + w[1], D.y - 3 + rides(w[1], w[2]), D.z + w[2], w[3], 1.1, 0.1 + math.sin(t * 0.5 + i) * 0.03, w[4] + math.sin(t * 0.4 + i * 2) * 0.05)
        if i == 1 then fire(D.x + w[1], D.y + 4 + rides(w[1], w[2]), D.z + w[2], 2.4, 1) end
    end
    rags(D.x, D.y + 0.5, D.z, 60, 4.5)
end
-- Where the nearest wreck keeps the light off: a pale blue ring on the mist, and a thread of light over it to be found by.
local WALLS: { { x: number, y: number, z: number, r: number } } = {}
for _, w in L.WRECKS do table.insert(WALLS, { x = w.x, y = SEA + 4, z = w.z, r = L.SHADE }) end
local function shelter(lx: number, ly: number, lz: number)
    local x, z, best = 0.0, 0.0, math.huge
    for _, w in L.WRECKS do
        local dx, dz = w.x - lx, w.z - lz
        local d = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
        local px, pz = w.x + dx / d * 16, w.z + dz / d * 16
        local far = (px - N.x) ^ 2 + (pz - N.z) ^ 2
        if far < best and F.shaded(lx, ly, lz, px, SEA + 4, pz, WALLS) then x, z, best = px, pz, far end
    end
    if best == math.huge then return end
    local a = (if N.safe then 70 else 210 + 45 * math.sin(N.clock * 3)) // 1
    ring(x, SEA + 1.4, z, 6, 1.1, a)
    if N.safe then return end
    fx("glow", x, SEA + 2, z, 13, 80, 190, 255, a // 2, 0)
    for j = 0, 4 do fx("streak", x, SEA + 1 + j * 8, z, 1.5 - j * 0.2, 90, 200, 255, a * (5 - j) // 7, 0, x, SEA + 9 + j * 8, z) end
end
local function sailing(dt: number)
    local dark = N.part == 3
    if dark then fog(dt, 0.036, 0.090, 0.108, 0.0082, SEA - 4, 0.05) else fog(dt, 0.055, 0.115, 0.13, 0.0072, SEA - 4, 0.05) end
    for i = 1, 8 do
        local w = L.WRECKS[i]
        if w and not dark then core.mist_shade(i, w.x, SEA + 4, w.z, L.SHADE) else core.mist_shade(i, 0, 0, 0, 0) end
    end
    if dark then
        glow(3, 0, 0, 0, 0, 0, 0, 0)
        glow(4, 0, 0, 0, 0, 0, 0, 0)
        -- The wrecks have sunk to their masts: nothing to hide behind now.
        for i, w in L.WRECKS do
            draw_model(model("relitto_vele"), w.x, SEA - 13 + math.sin(N.clock * 0.4 + i) * 0.35, w.z, w.yaw, w.s, (i % 3 - 1) * 0.16, w.roll * 1.4)
        end
    end
    local lit = if out or dark then 0 else 1
    if on then
        local x, y, z = lantern(now, lit, false, dead < 4)
        N.near = (x - N.x) ^ 2 + (z - N.z) ^ 2 < 120 * 120
        local hangs = does == "pende" or does == "aggancia"
        N.safe = not dark and not hangs and dead < 0 and F.shaded(x, y, z, N.x, SEA + 4, N.z, WALLS)
        if does == "pende" then shore()
            if math.random() < 0.3 then
                -- The lamp spits.
                puff("scintille", x + math.random() * 6 - 3, y + 6, z + math.random() * 6 - 3, 1.4, 0.7, math.random() * 14 - 7, 2, math.random() * 14 - 7)
            end
        elseif not dark and not hangs and dead < 0 then shelter(x, y, z) end
        -- The false ones go as the true one goes, each on its own side of the ship; a scream, or coming near, and there is only mist.
        if #shadows > 0 then
            local o = others[prey]
            local px, pz = if o then o.x else N.x, if o then o.z else N.z
            local vx, vz = now.x - px, now.z - pz
            local d = math.sqrt(vx * vx + vz * vz)
            local stays = N.shadows and (does == "gira" or does == "carica" and d > 52)
            faint += ((if stays then 0.62 else 0) - faint) * (1 - math.exp(-dt * (if stays then 0.9 else 5)))
            for i, u in shadows do
                local s, c = math.sin(u), math.cos(u)
                local p = table.clone(now)
                p.x, p.z, p.yaw, p.heart = px + vx * c - vz * s, pz + vx * s + vz * c, now.yaw - u, 0
                if faint > 0.02 then shadow(p, faint) end
                if not stays and faint > 0.2 then for _ = 1, 2 do puff("nebbia", p.x + math.random() * 60 - 30, SEA + math.random() * 16, p.z + math.random() * 60 - 30, 9, 1.6, 0, 3, 0) end end
            end
            if not stays then N.shadows = false end
            if not stays and faint < 0.02 then shadows = {} end
        end
        if lit > 0 then lamp(x, y, z, now.beam, now.down, 210, 1) else core.mist_beam(0, 0, 0, 0, 0, -1, 9, 0) end
    end
    local screaming = false
    for _, o in screams do if o.t < 1.6 then screaming = true end end
    local bob = math.sin(N.clock * 0.8) * 0.3
    ship({ x = N.x, y = SEA - 1.5 + bob, z = N.z, yaw = N.yaw, roll = N.roll, pitch = N.pitch, s = 1 }, true, screaming, N.film == "aggancia" and N.film_t > 1.7)
    local h: Hull = { x = N.x, y = SEA - 1.5 + bob, z = N.z, yaw = N.yaw, roll = N.roll, pitch = N.pitch, s = 1 }
    if N.film == "aggancia" then boarding(h) end
    local lx, ly, lz = aboard(h, 0, 7.2, -8.8)
    glow(7, lx, ly, lz, 17, 0.75, 0.52, 0.26)
    -- What holds her up, blue under the keel.
    for a = -2, 2 do
        local x, y, z = aboard(h, 0, -1.2, a * 4.2)
        fx("glow", x, y, z, 4.6 + math.sin(N.clock * 2 + a) * 0.4, 120, 205, 255, 80, 0.3)
    end
    glow(8, N.x, SEA - 3.5, N.z, 17, 0.28, 0.6, 0.95)
    -- The others', a third her size; hers is known by being here.
    for p, o in others do
        if N.clock - o.heard > 2 then
            others[p] = nil
            continue
        end
        local k = 1 - math.exp(-dt * 10)
        o.x, o.z, o.yaw = o.x + (o.tx - o.x) * k, o.z + (o.tz - o.z) * k, o.yaw + F.off(o.yaw, o.tyaw) * k
        if (o.tx - N.x) ^ 2 + (o.tz - N.z) ^ 2 < 9 and math.abs(F.off(o.tyaw, N.yaw)) < 0.6 then continue end
        ship({ x = o.x, y = SEA - 0.4, z = o.z, yaw = o.yaw, roll = 0, pitch = 0, s = 0.45 }, false, false)
    end
    -- Her wake in the mist.
    wake -= dt
    if wake <= 0 and math.abs(N.v) > 2 then
        wake = 0.09
        for _, side in { -3.2, 3.2 } do
            local x, _, z = aboard(h, side, 0, 6 - math.random() * 14)
            puff("nebbia", x, SEA - 0.2, z, 1.6, 2.2, math.cos(N.yaw) * side * 1.3, 1.1, -math.sin(N.yaw) * side * 1.3)
        end
    end
    rags(N.x, SEA + 1, N.z, 70, 1.1)
end

-- The way here borrows the ship and the mist (arrivo.luau).
local kit: arrivo.Kit = {
    ship = function(h, screaming) ship(h, true, screaming) end,
    fog = function(r, g, b, t, top, bank)
        mist.r, mist.g, mist.b, mist.t, mist.top, mist.bank = r, g, b, t, top, bank
        core.mist(r, g, b, t, top, bank, 7)
    end,
    far = function(x, y, z)
        local x1, y1, z1 = lantern({ x = x + 104, y = y + 8, z = z - 128, yaw = -2.4, pitch = 0, swing = math.sin(N.clock * 0.2) * 0.3, mouth = 0.4, heart = 0, beam = 0, down = 0, shown = 0 }, 1, false, not guide)
        if guide then lamp(x1, y1, z1, 1.9, 0.02, 260, 0.9) else lamp(x1, y1, z1, N.clock * 0.35, 0.2, 230, 1) end
        for i, w in { { 34, -66, 1.1, 0.5 }, { -40, -52, 2.6, -0.6 }, { 66, 6, 0.3, 0.4 } } do
            draw_model(model("relitto"), x + w[1], y - 3, z + w[2], w[3], 1.1, 0.1 + math.sin(N.clock * 0.5 + i) * 0.03, w[4])
            if i == 1 then fire(x + w[1], y + 4, z + w[2], 2.4, 1) end
        end
    end,
    rags = function(x, y, z) rags(x, y, z, 60, 4.5) end,
}
local coming = true
core.render.pass("secca:mare", 72, function()
    local dt = N.frame()
    screws = (screws + dt * (0.35 + (if N.mode == "nave" then math.abs(N.v) / 6 else 0))) % (4 / 3)
    local k = 1 - math.exp(-dt * 11)
    now.x, now.y, now.z = now.x + (to.x - now.x) * k, now.y + (to.y - now.y) * k, now.z + (to.z - now.z) * k
    now.yaw, now.beam = now.yaw + F.off(now.yaw, to.yaw) * k, now.beam + F.off(now.beam, to.beam) * k
    now.pitch, now.swing, now.mouth, now.heart = now.pitch + (to.pitch - now.pitch) * k, now.swing + (to.swing - now.swing) * k, now.mouth + (to.mouth - now.mouth) * k, now.heart + (to.heart - now.heart) * k
    now.down, now.shown = now.down + (to.down - now.down) * k, now.shown + (to.shown - now.shown) * k
    N.fish = { x = now.x, y = now.y, z = now.z, yaw = now.yaw, on = on, does = does, heart = now.heart }
    if N.mode == "viaggio" then
        if N.skip then arrivo.skip() end
        arrivo.draw(dt, kit)
        return dust(dt)
    elseif coming then
        coming = false
        arrivo.ends()
    end
    if N.mode ~= "nave" then for i = 5, 8 do glow(i, 0, 0, 0, 0, 0, 0, 0) end end
    if N.mode ~= "ponte" then glow(4, 0, 0, 0, 0, 0, 0, 0) end
    if N.mode == "nave" then sailing(dt) elseif N.mode == "piedi" then on_back(dt, N.part == 2) else waiting(dt) end
    strikes(dt)
    dust(dt)
end)
return nil
