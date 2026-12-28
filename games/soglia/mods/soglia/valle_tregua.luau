--!strict
-- The truce, on a player's machine (valle.luau says what and since when; valle_pianta.luau where, and how long each thing takes):
-- the place to keep one's look on, what is fired at it, and Basoalth with a piece of his mountain, and the men of both sides on it.
local L = require("./layout")
local M = require("./mondi")
local P = require("./valle_pianta")
local V = require("./mostra")
local D = {}
local I = P.I
local X, G = M.LIST[I].x, L.G
local fx, box = core.render.fx, core.render.box
local LENS = 46
local k, full, on, heard = 0, 0.0, false, -9.0
local began = -99.0
local past = -1.0                           -- how far into it was last drawn
local salvos: { { number } } = {}           -- which, when, where to
local smokes: { { number } } = {}           -- the marks that were made: which, since when
local chunks: { { number } } = {}
local close = false
local ids: { [string]: number } = {}
local function model(name: string): number
    local id = ids[name]
    if id == nil or id == 0 then
        id = core.model_id("soglia:" .. name) or 0
        ids[name] = id
    end
    return id
end
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "valle_segno" then k, full, on, heard = n(2), n(3), n(4) == 1, V.clock
    elseif w[1] == "valle_salva" then
        table.insert(salvos, { n(2), n(3), n(4), n(5), n(6) })
        table.insert(smokes, { n(2), V.t })
    elseif w[1] == "valle_tregua" then
        began, past, k, heard = n(2), -1, 4, -9
        table.insert(smokes, { 3, V.t })
    end
end)
local function soft(u: number): number
    u = math.clamp(u, 0, 1)
    return u * u * (3 - 2 * u)
end
local function since(): number return V.t - began end
local LAST = P.BLOWS[2]
function D.on(): boolean return since() >= 0 and since() < LAST + 7 end
function D.hint(): string?
    if D.on() then return if since() < P.THROWS then "Tregua: rossi e blu salgono sulla montagna di Basoalth" else "Lanciata!" end
    if V.clock - heard > 1 then return nil end
    return if on then "Fermo così: li stai guidando" else (if k == 1 then "Tieni lo sguardo sul segno: sparano i blu" elseif k == 2 then "Il segno si muove, seguilo: sparano i rossi" else "L'ultimo segno: insieme")
end

-- ------------------------------------------------ Basoalth, and the mountain between his hands
local GX, GZ, SIZE = X + P.GIANT[1], P.GIANT[2], P.GIANT[3]
local CX, CY, CZ = X + 0.5, G - 4 + P.CORE_UP, M.LIST[I].z
local FACE = math.atan2(CX - GX, -(CZ - GZ))
local AX, AZ = math.sin(FACE), -math.cos(FACE)          -- ahead of him
local function feet(s: number): number return G - P.GIANT[4] - 34 * (1 - soft(s / P.UP)) - 40 * soft((s - LAST - 1.5) / 3) end
-- The middle of its ledge, and how it is tipped.
local function held(s: number): (number, number, number)
    local at = math.clamp((s - P.CLIP) * 5, 0, #P.MONTE - 1.001)
    local i = math.floor(at)
    local a, b, u = P.MONTE[i + 1], P.MONTE[i + 2], at - i
    local up, ahead = a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u
    -- Over his head it is on his fists, not between them.
    local y = feet(s) + up * SIZE + 2.2 + 4.2 * soft((up - 20) / 16)
    return GX + AX * ahead * SIZE, y, GZ + AZ * ahead * SIZE
end
local RX, RY, RZ = held(P.THROWS)
local function rock(s: number): (number, number, number, number)
    if s < P.THROWS then
        local x, y, z = held(s)
        -- Out of the deep only when he has hold of it.
        local out = soft((s - P.CLIP - 1.4) / 1.4)
        return x, y - 9 * (1 - out) * (if s < P.CLIP + 2.8 then 1 else 0), z, 0
    end
    local u = math.clamp((s - P.THROWS) / P.FLY, 0, 1)
    return RX + (CX - RX) * u, RY + (CY + 1 - RY) * u + math.sin(u * math.pi) * 8, RZ + (CZ + 9 - RZ) * u, 0.35 * math.sin(u * math.pi * 1.2)
end
-- A place on it: to the right, up, ahead.
local function on_it(s: number, right: number, up: number, ahead: number): (number, number, number)
    local x, y, z, tip = rock(s)
    local along, high = ahead * math.cos(tip) - up * math.sin(tip), up * math.cos(tip) + ahead * math.sin(tip)
    return x + math.cos(FACE) * right + AX * along, y + high, z + math.sin(FACE) * right + AZ * along
end
-- The men: whose, from where, their place on it. The last of the reds comes short, and the last of the blues has him.
local MEN = {
    { "blue", -22, 11, -3.2, 2.6 }, { "red", 21, 16, 2.6, 3.4 }, { "blue", -20, 9, -2.2, 4.0 }, { "red", 24, 13, 3.6, 0.8 },
    { "blue", -23, 8, -0.8, 1.8 }, { "red", 20, 13, 1.6, 1.4 }, { "blue", -21, 13, 0.6, 4.7 }, { "red", 23, 17, 0.6, 5.75 },
}
local N = #MEN
local rims: { { number } } = {}
local grounds: { [number]: number } = {}
local function ground(m: number, x: number, z: number): number
    local bx, bz, h = math.floor(x), math.floor(z), 0
    for y = 3, -1, -1 do
        local b = core.get_block(bx, G + y, bz)
        if b and b ~= 0 then
            h = y + 1
            break
        end
    end
    local was = grounds[m] or G + h
    was += (G + h - was) * 0.25
    grounds[m] = was
    return was
end
local function man(m: number, x: number, y: number, z: number, face: number, clip: string, at: number, tip: number)
    local id = model("soldier_" .. (MEN[m][1] :: any))
    if id > 0 then core.render.model(id, x, y, z, -face, 1, tip, 0, 0, 1, nil, clip, at) end
end
local PULL = P.BOARD + (N - 1) * P.EACH + 0.45          -- when he is caught by the hand
local function canopy(x: number, y: number, z: number, open: number, red: boolean)
    -- Lent to him by the other side: a red's is blue.
    local r, g, b = 60, 104, 196
    if not red then r, g, b = 196, 58, 48 end
    local w = 1.5 * open
    box(x, y + 3.3, z, 1.5 * open + 0.2, 0.28, 2.2 * open + 0.2, r, g, b, 255)
    box(x - w * 0.86, y + 3.05, z, 1.0 * open, 0.26, 2.1 * open + 0.1, 236, 232, 220, 255)
    box(x + w * 0.86, y + 3.05, z, 1.0 * open, 0.26, 2.1 * open + 0.1, 236, 232, 220, 255)
    box(x - w * 1.35, y + 2.7, z, 0.6 * open, 0.26, 1.9 * open + 0.1, r, g, b, 255)
    box(x + w * 1.35, y + 2.7, z, 0.6 * open, 0.26, 1.9 * open + 0.1, r, g, b, 255)
    for _, o in { -1, 1 } do
        for n = 0, 3 do box(x + o * (0.25 + n * 0.25 * open), y + 1.9 + n * 0.26, z, 0.05, 0.28, 0.05, 40, 38, 36, 255) end
    end
end
local spots: { { number } } = {}            -- where each is now, for the camera
local function men(s: number)
    for m, q in MEN do
        local side, right, ahead = q[1] :: any, q[4] :: any, q[5] :: any
        local sx, sz = X + (q[2] :: any), q[3] :: any
        local get = P.BOARD + (m - 1) * P.EACH
        local rx, _, rz = on_it(P.CLIP + 3.4, right * 0.6 + 1, 0, ahead - 3)
        -- The edge of the field, the nearest to it.
        local d = math.sqrt((rx - X) ^ 2 + rz ^ 2)
        rx, rz = X + (rx - X) / d * 27, rz / d * 27
        rims[m] = rims[m] or { rx, rz }
        local long = math.sqrt((rx - sx) ^ 2 + (rz - sz) ^ 2)
        local run = long / (if side == "blue" then 9 else 11)
        local jump = 0.6
        local x, y, z, face, tip = 0.0, 0.0, 0.0, FACE, 0.0
        local clip: string, at: number = "idle", V.clock
        if s < get - run - jump then continue
        elseif s < get - jump then
            local u = (s - get + run + jump) / run
            x, z = sx + (rx - sx) * u, sz + (rz - sz) * u
            y = ground(m, x, z)
            face, clip, at = math.atan2(rx - sx, -(rz - sz)), "run", V.clock * 1.25 + m * 0.1
        elseif s < get then
            local u = (s - get + jump) / jump
            local tx, ty, tz = on_it(get, right, if m == N then -1.75 else 0, ahead)
            x, z = rx + (tx - rx) * u, rz + (tz - rz) * u
            y = (grounds[m] or G + 1) * (1 - u) + ty * u + math.sin(u * math.pi) * 2.4
            face, clip, at = math.atan2(tx - rx, -(tz - rz)), "tre_salta", u * 0.69
        elseif s < P.THROWS + 0.62 then
            x, y, z = on_it(s, right, 0, ahead)
            local _, _, _, t = rock(s)
            tip = t
            clip, at = "tre_basso", (s + m * 0.13) % 0.8
            if m == N then
                -- Short of it by a hand.
                face = FACE + math.pi
                if s < PULL + 1.45 then
                    local u = soft((s - PULL - 0.63) / 0.65)
                    x, y, z = on_it(s, right, -1.75 * (1 - u), ahead - 0.9 * u)
                    clip, at = "tre_appeso", math.clamp(s - PULL, 0, 1.49)
                end
            elseif m == N - 1 and s > PULL - 0.3 and s < PULL + 1.45 then
                clip, at = "tre_tende", math.clamp(s - PULL, 0, 1.49)
            elseif s < P.CLIP + 5.2 and s > get + 0.3 then clip, at = "idle", V.clock + m end
        else
            -- Off it, a moment before; and down, slowly, all over the field.
            local u = s - P.THROWS - 0.62
            local ax, ay, az = on_it(P.THROWS + 0.62, right, 0, ahead)
            local tx, tz = X + (m - 4.5) * 4.2, -9 + (m * 5 % 7) * 1.7
            local v = 1 - (1 - math.min(1, u / 6.5)) ^ 2
            local open = soft((u - 0.35) / 0.4)
            x, z = ax + (tx - ax) * v + math.sin(u * 1.7 + m) * 0.5 * open, az + (tz - az) * v
            y = ay + 4.5 * u * math.max(0, 1 - u * 0.8) - (ay - G - 1.4) * soft((u - 0.3) / 6.2)
            face, clip, at = math.atan2(CX - x, -(CZ - z)), "tre_cala", (V.clock + m * 0.3) % 1.6
            if open > 0 then canopy(x, y, z, open, side == "red") end
            -- And they fire as they come down.
            if u > 0.6 and (V.clock * 3 + m * 0.37) % 1 < 0.3 then
                local px, py = x + math.sin(face) * 0.6, y + 1.2
                fx("beam", px, py, z - 0.5, 0.05, 255, 220, 130, 230, 0.3, CX + math.sin(m * 9 + V.clock) * 5, CY + math.cos(m * 5) * 5, CZ + 8)
                fx("glow", px, py, z - 0.6, 0.6, 255, 210, 120, 255, 0.3)
            end
        end
        spots[m] = { x, y, z }
        man(m, x, y, z, face, clip, at :: number, tip)
    end
end
local function looks(x: number, y: number, z: number, tx: number, ty: number, tz: number, fov: number)
    local dx, dy, dz = tx - x, ty - y, tz - z
    core.render.camera(LENS, x, y, z, math.atan2(dx, -dz), math.atan2(dy, math.sqrt(dx * dx + dz * dz)), fov)
    close = true
end
-- Around him: to his right, up from the field, ahead of him.
local function round(right: number, up: number, ahead: number): (number, number, number)
    return GX + math.cos(FACE) * right + AX * ahead, G + up, GZ + math.sin(FACE) * right + AZ * ahead
end
local function lens(s: number)
    if s < P.CLIP + 1.0 then
        local x, y, z = round(5, 10, 15)
        local tx, ty, tz = round(0, 11.5 - 5 * soft((s - P.CLIP) / 1), 1)
        looks(x, y, z, tx, ty, tz, 52)
    elseif s < P.BOARD - 0.5 then
        local x, y, z = round(17, 5, 17)
        local tx, ty, tz = round(0, 1, 5)
        looks(x, y, z, tx, ty, tz, 56)
    elseif s < PULL + 1.6 then
        -- On the ledge, from a little over it.
        local u = soft((s - PULL + 0.6) / 0.6)
        local a, b, c = on_it(s, 5.5 - 1.3 * u, 4.6 - 3.6 * u, 8.5 - 0.5 * u)
        local d, e, f = on_it(s, 0.6, 0.6 - 0.5 * u, 2.4 + 2.8 * u)
        looks(a, b, c, d, e, f, 60 - 10 * u)
    elseif s < P.THROWS then
        local x, y, z = round(20, 9, 20)
        local tx, ty, tz = round(0, 11, 1)
        looks(x, y, z, tx, ty, tz, 62)
    elseif s < P.THROWS + 0.62 then
        local a, b, c = on_it(s, 5.5, 4.4, -5)
        looks(a, b, c, CX, CY, CZ, 70)
    elseif s < LAST + 4.5 then
        local p, q = spots[N - 1], spots[N]
        if p and q then
            local x, y, z = (p[1] + q[1]) / 2, (p[2] + q[2]) / 2 + 1.6, (p[3] + q[3]) / 2
            looks(x + 1.5, y + 0.4, z + 7.5, x, y, z, 58)
        end
    end
end
local EARTH = { { 118, 118, 128 }, { 90, 90, 102 }, { 102, 72, 48 }, { 92, 128, 64 } }
local function breaks(n: number, fast: number)
    for _ = 1, n do
        local a, b = math.random() * 2 * math.pi, math.random() * 2 - 0.6
        local v = fast * (0.4 + math.random())
        table.insert(chunks, { CX + (math.random() - 0.5) * 8, CY + (math.random() - 0.5) * 7, CZ + 8, math.cos(a) * v, b * v, math.abs(math.sin(a)) * v * 0.8, 0.6 + math.random() * 1.5, V.clock, math.random(#EARTH) })
    end
end
core.event.on("core:tick", function(ev)
    local dt = ev.dt
    for n = #chunks, 1, -1 do
        local c = chunks[n]
        c[5] -= 15 * dt
        c[1] += c[4] * dt; c[2] += c[5] * dt; c[3] += c[6] * dt
        if V.clock - c[8] > 3.5 then table.remove(chunks, n) end
    end
end)
local function tregua(s: number)
    local function now(at: number): boolean return past < at and s >= at end
    local giant = model("basoalth_giant")
    if giant > 0 and s < LAST + 4.5 then
        core.render.model(giant, GX, feet(s), GZ, -FACE, SIZE, 0, 0, 0, 1, nil, "tre_monte", math.clamp(s - P.CLIP, 0, 9.59))
    end
    -- What comes off the edge as he comes up, and as it comes loose.
    local dust = if s < P.UP + 0.8 then 1 elseif s > P.CLIP + 1.4 and s < P.CLIP + 3.6 then 1.4 else 0
    if dust > 0 then
        for n = 0, 11 do
            local u = (V.clock * 0.8 + n * 0.083) % 1
            local x, y, z = round((n * 7 % 11 - 5) * 1.3, 0.5 + u * 5, 2 + n % 4 * 2.6)
            fx("smoke", x, y, z, (1.6 + 2.4 * u) * dust, 126, 104, 84, 210, 0.1 + 0.5 * u)
        end
    end
    if s > P.CLIP + 1.4 and s < P.THROWS + P.FLY + P.CHARGE then
        local x, y, z, tip = rock(s)
        local stuck = s > P.THROWS + P.FLY
        if stuck then x += math.sin(V.clock * 60) * 0.12 end
        local id = model("monte")
        if id > 0 then core.render.model(id, x, y, z, -FACE, 1, tip) end
        if s < P.CLIP + 5 then
            -- Earth falling from under it.
            for n = 0, 9 do
                local u = (V.clock * 0.9 + n * 0.1) % 1
                local a, b, c = on_it(s, math.sin(n * 2.4) * 3.6, -4 - 12 * u * u, math.cos(n * 2.4) * 3.6)
                box(a, b, c, 0.5, 0.5, 0.5, 102, 72, 48, 255)
            end
        elseif s > P.THROWS then
            for n = 0, 7 do
                local a, b, c = on_it(s - 0.05 - n * 0.02, math.sin(n * 2.4) * 4, -2 + math.cos(n * 2.4) * 3, -5)
                fx("streak", a, b, c, 0.7, 255, 226, 180, 220, 0.4, a - AX * 7, b, c - AZ * 7)
            end
        end
        -- The reds' charge, with the blues' fuse.
        if s > P.BOARD + 0.6 then
            local a, b, c = on_it(s, 1.0, 0.45, -0.2)
            box(a, b, c, 1.1, 0.9, 1.1, 196, 52, 42, 255)
            box(a, b + 0.52, c, 0.5, 0.16, 0.5, 60, 104, 196, 255)
            fx("glow", a, b + 0.9, c, if V.clock * (if stuck then 12 else 4) % 1 < 0.5 then 1.6 else 0.6, 120, 170, 255, 255, 0.2)
        end
    end
    if now(P.THROWS + P.FLY) then breaks(26, 11) end
    if now(LAST) then breaks(60, 17) end
    for n, at in P.BLOWS do
        local u = (s - at) / (if n == 1 then 0.9 else 1.4)
        if u < 0 or u > 1 then continue end
        local big = if n == 1 then 15 else 27
        fx("glow", CX, CY, CZ + 9, big * (1 - u), 255, 214, 140, 255 * (1 - u) // 1, u)
        fx("sparks", CX, CY, CZ + 9, big, 255, 186, 90, 255, u)
        fx("ring", CX, CY, CZ + 9, big * 1.3, 255, 206, 130, 255, u)
        for q = 0, 13 do
            local a = q / 14 * 2 * math.pi
            fx("smoke", CX + math.cos(a) * big * 0.5 * (0.4 + u), CY + math.sin(a) * big * 0.4 * (0.4 + u), CZ + 10, big * 0.3, 120, 106, 94, 220, 0.1 + 0.6 * u)
        end
        if n == 2 then
            -- One of each side's.
            for q = 0, 11 do
                local a = q / 12 * 2 * math.pi
                local r, g, b = 255, 90, 70
                if q % 2 == 0 then r, g, b = 90, 150, 255 end
                fx("streak", CX + math.cos(a) * 6, CY + math.sin(a) * 6, CZ + 10, 1.2, r, g, b, 255 * (1 - u) // 1, 0.4, CX + math.cos(a) * (8 + 20 * u), CY + math.sin(a) * (8 + 20 * u), CZ + 12)
            end
        end
    end
    men(s)
    lens(s)
    past = s
end
-- A shot on its way: how far along, and how high over the straight line.
local function shot(x: number, y: number, z: number, u: number, o: { number }, high: number, r: number, g: number, b: number, w: number)
    if u <= 0 or u >= 1 then return end
    local function at(q: number): (number, number, number) return x + (o[3] - x) * q, y + (o[4] - y) * q + math.sin(q * math.pi) * high, z + (o[5] - z) * q end
    local a, c, d = at(u)
    local e, f, h = at(math.max(0, u - 0.12))
    fx("jet", a, c, d, w, r, g, b, 255, 0.5, e, f, h)
    fx("smoke", e, f, h, w * 2.4, 150, 144, 138, 200, 0.3)
end
function D.draw()
    close = false
    -- What was marked stays marked: a column of smoke in the colour of whoever saw it first.
    for n = #smokes, 1, -1 do
        local q = smokes[n]
        local s = V.t - q[2]
        if s > (if q[1] == 3 then P.THROWS else 9) then
            table.remove(smokes, n)
            continue
        end
        local x, y, z = P.mark(q[1], q[2])
        for c = 0, 6 do
            local u = (V.clock * 0.5 + c / 7) % 1
            local red = q[1] == 2 or (q[1] == 3 and c % 2 == 0)
            fx("smoke", X + x + math.sin(u * 5 + c) * u * 1.6, G + y + u * 10, z, 1.4 + 2.6 * u, if red then 230 else 70, if red then 70 else 120, if red then 56 else 230, 240, 0.08 + 0.35 * u)
        end
    end
    for n = #salvos, 1, -1 do
        local o = salvos[n]
        local s = V.t - o[2] - P.SALVO
        if s > 1.2 then
            table.remove(salvos, n)
            continue
        end
        local long = P.HITS - P.SALVO
        if o[1] == 1 then
            shot(X + P.TANK[1], G + 3.2, P.TANK[2] - 5, s / long, o, 3, 150, 196, 255, 1.0)
            for q = 0, 5 do shot(X - 22 + q * 1.6, G + 2.4, 6 + q % 3, (s - q * 0.05) / (long - 0.25), o, 1.5, 120, 180, 255, 0.35) end
        else
            for q = 0, 6 do shot(X + P.DUMP[1] - 3 + q, G + 2, P.DUMP[2] + q % 2, (s - q * 0.04) / (long - 0.24), o, 13 + q, 255, 130, 80, 0.55) end
        end
    end
    for _, c in chunks do
        local q = EARTH[c[9]]
        box(c[1], c[2], c[3], c[7], c[7], c[7], q[1], q[2], q[3], 255)
    end
    local s = since()
    if s >= 0 and s < LAST + 7.5 then
        tregua(s)
        return
    end
    if V.clock - heard > 1 or k > 3 then return end
    -- The place to look at.
    local x, y, z = P.mark(k, V.t)
    x, y = X + x, G + y
    local r, g, b = 90, 160, 255
    if k == 2 or (k == 3 and V.clock * 3 % 1 < 0.5) then r, g, b = 255, 96, 76 end
    local beat = 1 + 0.08 * math.sin(V.clock * 8)
    fx("glow", x, y, z, 2.6 + 3 * full, r, g, b, 200, 0.2)
    fx("ring", x, y, z, P.AIM * 1.2 * beat, r, g, b, 200, 0.3)
    local far = P.AIM * (2.7 - 1.6 * full)
    for q = 0, 3 do
        local a = q * math.pi / 2 + (if on then V.clock * 1.6 else 0.785)
        local cx, cy = math.cos(a), math.sin(a)
        for c = 0, 3 do box(x + cx * (far + c * 0.8), y + cy * (far + c * 0.8), z, 0.8, 0.8, 0.3, if on then 255 else r, if on then 236 else g, if on then 150 else b, 255) end
    end
end
function D.hud()
    local wider = 1 / math.max(core.hud.aspect(), 0.1)
    if V.clock - heard < 1 and k <= 3 and since() > LAST + 7 then
        core.hud.rect(0.5, 0.15, 0.306, 0.016, 10, 6, 18, 200)
        for q = 1, 3 do
            local v = if q < k then 1 elseif q == k then full else 0
            local r, g, b = 90, 160, 255
            if q == 2 then r, g, b = 255, 96, 76 elseif q == 3 then r, g, b = 255, 220, 130 end
            local left = 0.5 + ((q - 2) * 0.1 - 0.048) * wider
            if v > 0 then core.hud.rect(left + 0.048 * v * wider, 0.15, 0.096 * v, 0.010, r, g, b, 250) end
        end
    end
    if not close then return end
    local w, h = 0.60, 0.38
    local x = 1 - (w / 2 + 0.03) * wider
    core.hud.rect(x, 0.50, w + 0.022, h + 0.022, 10, 14, 20, 255)
    core.hud.rect(x, 0.50, w + 0.010, h + 0.010, 224, 206, 150, 255)
    core.hud.camera(LENS, x, 0.50, w, h)
end
return D
