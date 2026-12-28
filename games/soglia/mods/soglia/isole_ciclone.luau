--!strict
-- The eye of the cyclone, on a player's machine (isole.luau says how far it is; isole_pianta.luau where the clouds are, and when each
-- thing happens): the clouds to go through, the wind, the Manta's pack, the islands it throws, and the dive.
local L = require("./layout")
local M = require("./mondi")
local P = require("./isole_pianta")
local V = require("./mostra")
local D = {}
local I = P.I
local X, G = M.LIST[I].x, L.G
local fx, box = core.render.fx, core.render.box
local LENS = 47
local TURN = -0.55                          -- how fast it goes round: the way the clouds go
local k, at, dived = 1, 0.0, -99.0
local strong = 0.0                          -- how strong it blows, 0 to 1
local around = 0.0                          -- how far round it has gone
local passed = -9.0
local chunks: { { number } } = {}
local past = -1.0
local close = false
local monte = 0
type Draws = (x: number, y: number, z: number, face: number, up: number, roll: number, size: number, on: boolean) -> ()
local manta: Draws
function D.gives(o: Draws) manta = o end
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    if w[1] ~= "isole_occhio" then return end
    local n = tonumber(w[2]) or 1
    if n > k then passed = V.clock end
    k, at = n, tonumber(w[3]) or 0
    if w[4] == "1" then dived = at elseif n == 1 then dived, past = -99, -1 end
end)
local function soft(u: number): number
    u = math.clamp(u, 0, 1)
    return u * u * (3 - 2 * u)
end
local function middle(): (number, number, number)
    local x, y, z = M.body(I, V.worlds[I], V.t)
    return x, y + P.CORE_UP, z
end
local function after(): number return V.t - dived end
function D.on(): boolean return after() < 5 end
function D.pack(): boolean return strong > 0.15 end
function D.hint(rides: boolean): string?
    if after() < 5 then return "In pieno!" end
    if k > #P.EYE then return if V.t < at + P.DIVES then "Il ciclone scaglia le isole: resta in alto" else "Adesso giù, a picco, sul nocciolo!" end
    if not rides then return if k == 1 then "Colpisci il nocciolo, o sali sulla Manta oltre il bordo" else "Torna sulla Manta: il ciclone si sta fermando" end
    return "Passa nelle nubi cariche, una dopo l'altra: il ciclone cresce"
end
core.event.on("core:tick", function(ev)
    local dt = ev.dt
    for n = #chunks, 1, -1 do
        local c = chunks[n]
        c[5] -= 14 * dt
        c[1] += c[4] * dt; c[2] += c[5] * dt; c[3] += c[6] * dt
        if V.clock - c[8] > 4 then table.remove(chunks, n) end
    end
    around += dt * TURN * (0.5 + strong)
end)
local EARTH = { { 118, 118, 128 }, { 90, 90, 102 }, { 102, 72, 48 }, { 92, 128, 64 } }
local function breaks(x: number, y: number, z: number, n: number)
    for _ = 1, n do
        local a, b = math.random() * 2 * math.pi, math.random() * 2 - 0.7
        local v = 9 + math.random() * 15
        table.insert(chunks, { x, y, z, math.cos(a) * v, b * v, math.sin(a) * v, 1 + math.random() * 2.2, V.clock, math.random(#EARTH) })
    end
end
-- The wind: a wall of cloud round the hand, and what it carries.
local function wind(cx: number, cz: number)
    for n = 0, 63 do
        local h = (n * 0.6180 + V.clock * 0.03) % 1
        local a = n * 2.399 + around * (1.5 - 0.5 * h)
        local r = 60 + 16 * h + 6 * math.sin(n * 1.7)
        local grey = 120 + 60 * h
        fx("smoke", cx + math.cos(a) * r, G - 12 + h * 128, cz + math.sin(a) * r, 11 + 6 * h, grey * 0.8, grey * 0.9, grey * 1.1, 215 * strong // 1, 0.12)
    end
    for n = 0, 25 do
        local h = (n * 0.618) % 1
        local a = n * 2.399 + around * 2.6
        local r = 50 + 20 * h
        local b = a + 0.16
        fx("streak", cx + math.cos(a) * r, G + h * 112, cz + math.sin(a) * r, 0.5, 206, 232, 255, 210 * strong // 1, 0.3, cx + math.cos(b) * r, G + h * 112, cz + math.sin(b) * r)
    end
    if strong > 0.4 and V.clock * 1.7 % 1 < 0.35 then
        local n = V.clock * 1.7 // 1
        local a, b = n * 2.4, n * 2.4 + 0.7
        local h = G + 20 + n * 37 % 80
        fx("bolt", cx + math.cos(a) * 62, h, cz + math.sin(a) * 62, 0.8, 214, 226, 255, 255, V.clock * 1.7 % 1 * 2.5, cx + math.cos(b) * 58, h + 16, cz + math.sin(b) * 58)
    end
end
-- The pack: one more for every cloud, round and round.
local function pack(cx: number, cy: number, cz: number)
    for j = 1, math.min(6, k - 1) do
        local a = around * 1.25 + j * 1.05
        local come = if j == k - 1 then soft((V.clock - passed) / 2.5) else 1
        local r = 47 + j % 3 * 5 + 60 * (1 - come)
        local y = cy - 14 + j * 7 + math.sin(V.clock * 0.8 + j) * 3
        local x, z = cx + math.cos(a) * r, cz + math.sin(a) * r
        -- Down after whoever dives.
        local s = after()
        if s < 1.2 then
            local u = soft(s / 0.7)
            x, y, z = x + (cx + math.cos(a) * 9 - x) * u, y + (cy + 26 - y) * u, z + (cz + math.sin(a) * 9 - z) * u
            fx("bolt", x, y, z, 0.8, 200, 226, 255, 255, s / 1.2, cx, cy, cz)
        end
        manta(x, y, z, math.atan2(math.sin(a), math.cos(a)), 0.1, 0.45, 0.7 + j % 3 * 0.14, k > 4)
    end
end
-- The four islands: up out of the clouds, round, and in.
local function islands(cx: number, cy: number, cz: number, s: number)
    if monte == 0 then monte = core.model_id("soglia:monte") or 0 end
    for j, hit in P.HURLS do
        if past < hit and s >= hit then
            breaks(cx + math.cos(j * 2) * 5, cy + 4, cz + 9, 26)
        end
        local o = (s - hit) / 0.9
        if o >= 0 then
            if o < 1 then
                fx("glow", cx, cy, cz, 26 * (1 - o), 255, 224, 160, 255 * (1 - o) // 1, o)
                fx("sparks", cx, cy, cz, 26, 255, 200, 110, 255, o)
                fx("ring", cx, cy, cz, 36, 220, 236, 255, 255, o)
            end
            continue
        end
        local from = hit - P.HURL
        local g = math.min(s, from)
        local a = P.EYE[6][1] + j * 1.57 + around * 0.2 - g * 1.5
        local up = soft(g / 1.6)
        local r = 66 - 8 * up
        local x, y, z = cx + math.cos(a) * r, G - 44 + (cy - G + 40 + j * 5) * up, cz + math.sin(a) * r
        if s > from then
            local u = ((s - from) / P.HURL) ^ 1.7
            x, y, z = x + (cx - x) * u, y + (cy - y) * u, z + (cz - z) * u
            for n = 1, 4 do
                local q = math.max(0, u - n * 0.05)
                fx("smoke", cx + math.cos(a) * r * (1 - q), y + n, cz + math.sin(a) * r * (1 - q), 9, 160, 170, 186, 200, 0.2 + n * 0.1)
            end
        end
        if monte > 0 then core.render.model(monte, x, y, z, V.clock * 0.9 + j, 1.9, math.sin(V.clock * 1.3 + j) * 0.4, math.cos(V.clock + j) * 0.4) end
        for n = 0, 4 do
            local q = (V.clock + n * 0.2) % 1
            box(x + math.sin(n * 2.4 + j) * 8, y - 8 - 14 * q * q, z + math.cos(n * 2.4) * 8, 1, 1, 1, 102, 72, 48, 255)
        end
    end
    past = s
end
local function looks(x: number, y: number, z: number, tx: number, ty: number, tz: number, fov: number)
    local dx, dy, dz = tx - x, ty - y, tz - z
    core.render.camera(LENS, x, y, z, math.atan2(dx, -dz), math.atan2(dy, math.sqrt(dx * dx + dz * dz)), fov)
    close = true
end
function D.draw(bare: boolean)
    close = false
    for _, c in chunks do
        local q = EARTH[c[9]]
        box(c[1], c[2], c[3], c[7], c[7], c[7], q[1], q[2], q[3], 255)
    end
    local s = after()
    local want = if (bare or s < 3) and k > 1 then math.min(1, (k - 1) / 6) else 0
    strong += (want - strong) * 0.02
    local cx, cy, cz = middle()
    if strong > 0.02 then wind(cx, cz) end
    if (bare or s < 3) and k > 1 then pack(cx, cy, cz) end
    if s < 2.4 then
        local u = s / 2.4
        for n = 0, 5 do
            local a = n * 1.05 + s
            fx("bolt", cx + math.cos(a) * 14, cy + 70, cz + math.sin(a) * 14, 1.8, 230, 238, 255, 255, math.min(1, u * 1.6), cx + math.cos(a) * 3, cy, cz + math.sin(a) * 3)
            fx("streak", cx, cy, cz, 1.6, 200, 226, 255, 255 * (1 - u) // 1, 0.3, cx + math.cos(a) * (10 + 50 * u), cy + math.sin(n * 2) * 18, cz + math.sin(a) * (10 + 50 * u))
        end
        fx("glow", cx, cy, cz, 42 * (1 - u), 226, 238, 255, 255 * (1 - u) // 1, u)
        fx("ring", cx, cy, cz, 70, 200, 226, 255, 255, u)
        looks(cx + 58, cy - 18, cz + 66, cx, cy + 6, cz, 58)
    end
    if not bare then return end
    if k > #P.EYE then
        local q = V.t - at
        if s > 3 then islands(cx, cy, cz, q) end
        if q < P.DIVES + 0.6 then looks(cx + 52, cy + 24, cz + 64, cx, cy + 2, cz, 74)   -- a body of blocks is not drawn much further than this
        elseif s > 3 then
            -- Down this way.
            for n = 0, 5 do
                local u = (V.clock * 0.7 + n / 6) % 1
                fx("ring", cx, cy + 74 - 50 * u, cz, P.MOUTH * (1.5 - 0.6 * u), 190, 224, 255, 240 * u // 1, 0.3)
            end
            fx("streak", cx, cy + 20, cz, 1.4, 226, 238, 255, 230, 0.5, cx, cy + 90, cz)
        end
        return
    end
    -- The cloud that is next, and the one after it.
    for n = k, math.min(k + 1, #P.EYE) do
        local x, y, z = P.eye(n)
        x, y = X + x, G + y
        local first = n == k
        for c = 0, 7 do
            local a = c * 0.785 + V.clock * 0.25
            local r = 4.4 + math.sin(c * 2.3) * 1.4
            fx("smoke", x + math.cos(a) * r, y + math.sin(c * 1.9 + V.clock * 0.6) * 2.2, z + math.sin(a) * r, 4.4, if first then 96 else 74, if first then 116 else 82, if first then 176 else 108, 220, 0.25)
        end
        if first then
            for c = 0, 2 do
                local a, b = V.clock * 6 + c * 3, V.clock * 4.3 + c * 2 + 2
                fx("bolt", x + math.cos(a) * 5, y + math.sin(b) * 3, z + math.sin(a) * 5, 0.35, 200, 225, 255, 255, V.clock * 4 % 1, x + math.cos(b) * 5, y - math.sin(a) * 3, z + math.sin(b) * 5)
            end
            fx("glow", x, y, z, 8 + math.sin(V.clock * 9), 150, 200, 255, 190, 0.3)
            fx("ring", x, y, z, P.EYE_R, 190, 226, 255, 255, 0.3)
            fx("streak", x, y + 6, z, 0.7, 190, 226, 255, 210, 0.5, x, y + 40, z)
        end
        -- The way from the one before it.
        if n > 1 then
            local ox, oy, oz = P.eye(n - 1)
            for c = 1, 9 do
                local u = (c + V.clock * 2 % 1) / 10
                local a = P.EYE[n - 1][1] + (P.EYE[n][1] - P.EYE[n - 1][1]) * u
                local r = P.EYE[n - 1][2] + (P.EYE[n][2] - P.EYE[n - 1][2]) * u
                box(X + 0.5 + math.cos(a) * r, G + oy + (y - G - oy) * u, -12 + math.sin(a) * r, 0.8, 0.8, 0.8, 190, 226, 255, if first then 230 else 110)
            end
        end
    end
end
function D.hud()
    local wider = 1 / math.max(core.hud.aspect(), 0.1)
    if k > 1 and k <= #P.EYE and strong > 0.02 then
        core.hud.rect(0.5, 0.15, 0.306, 0.016, 10, 6, 18, 200)
        for q = 1, #P.EYE do
            if q < k then core.hud.rect(0.5 + (q - 3.5) * 0.05 * wider, 0.15, 0.044, 0.010, 170, 214, 255, 250) end
        end
    end
    if not close then return end
    local w, h = 0.60, 0.38
    local x = 1 - (w / 2 + 0.03) * wider
    core.hud.rect(x, 0.50, w + 0.022, h + 0.022, 10, 14, 20, 255)
    core.hud.rect(x, 0.50, w + 0.010, h + 0.010, 190, 226, 255, 255)
    core.hud.camera(LENS, x, 0.50, w, h)
end
return D
