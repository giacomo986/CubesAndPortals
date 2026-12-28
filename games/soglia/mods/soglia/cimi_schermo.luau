--!strict
-- The graveyard's battle on a player's machine (cimi.luau): the camera out of
-- their eyes and behind them, turned by the mouse, and what the buttons do there; the
-- pieces of the wall, the beams, the scythe's cut, the glove's hand. And
-- Tobia, seen through the wall, on the other side.
local L = require("./layout")
local M = require("./mondi")
local P = require("./cimi_pianta")
local R = require("./parete")
local V = require("./mostra")
local D = require("./cimi_morti")
local S = { I = P.I }
local X, G = M.LIST[P.I].x, L.G
local fx = core.render.fx
local phase, round, weak = "", 1, 0.0
local down: { [string]: boolean } = {}
local on, again = false, 0.0
local yaw, pitch, dist = 0.0, 16.0, 3.0
local shake = 0.0
type Piece = { does: string, x: number, y: number, z: number, tx: number, ty: number, tz: number, yaw: number, seen: number, since: number }
local pieces: { [number]: Piece } = {}
local beam: { x: number, tip: number, at: number, over: number, up: number }? = nil
type Spark = { kind: string, x: number, y: number, z: number, dx: number, dz: number, n: number, t: number, long: number }
local sparks: { Spark } = {}
local falls: { { number } } = {}
local she = { x = 0.0, y = 0.0, z = 0.0, does = "", t = -9.0 }  -- Lisandra, and the light she goes about in
local trail: { { x: number, y: number, z: number, t: number } } = {}
local scythe: { number }? = nil               -- hers, thrown: from x, z; which way; when; how far
local souls: { { x: number, z: number, t: number } } = {}
local holding = false
local ids: { [string]: number } = {}
local function model(name: string): number
    local m = ids[name] or 0
    if m == 0 then
        m = core.model_id("soglia:" .. name) or 0
        ids[name] = m
    end
    return m
end
core.register_key("soglia:scatto", "CTRL", "Soglia: scatto nel cimitero")

function S.third(): boolean return on end
local function set(want: boolean)
    if want == on then return end
    on = want
    if on then
        local vx, _, vz = core.player_look(1)
        yaw, pitch, dist = if vx then math.deg(math.atan2(vx, -vz)) else 0, 14, 2.6
        core.view_mouse(true)
    else
        core.view_cut()
        core.iso_view(0, yaw, 14, 60, 0)
        core.view_mouse(false)
        core.view(0)
        again = 0.4
    end
end
-- Which way the stick is held, as the picture has it; ahead when it is let go.
local function way(): (number, number)
    local f = (if down.key_w then 1 else 0) - (if down.key_s then 1 else 0)
    local r = (if down.key_d then 1 else 0) - (if down.key_a then 1 else 0)
    if f == 0 and r == 0 then f = 1 end
    local a = math.rad(yaw)
    local ax, az = math.sin(a), -math.cos(a)
    return ax * f - az * r, az * f + ax * r
end
local function add(kind: string, long: number, x: number, y: number, z: number, dx: number?, dz: number?, n: number?)
    if #sparks > 60 then table.remove(sparks, 1) end
    table.insert(sparks, { kind = kind, x = x, y = y, z = z, dx = dx or 0, dz = dz or 0, n = n or 0, t = V.clock, long = long })
end
core.event.on("core:input", function(ev)
    local a = ev.action :: string
    if string.sub(a, -3) == "_up" then
        down[string.sub(a, 1, -4)] = nil
        return
    end
    down[a] = true
    if not on then return end
    local what = if a == "mouse_left" then "cimi_colpo" elseif a == "mouse_right" then "cimi_guanto" elseif a == "key_soglia:scatto" then "cimi_scatto" else nil
    if what == nil then return end
    if a ~= "key_soglia:scatto" then ev.cancel = true end
    local dx, dz = way()
    -- What is held is thrown where the camera looks.
    if what == "cimi_guanto" then dx, dz = math.sin(math.rad(yaw)), -math.cos(math.rad(yaw)) end
    core.net.send(0, string.format("%s\t%.3f\t%.3f", what, dx, dz))
end)
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "cimi" then phase, round, weak = w[2], n(3), n(4)
    elseif w[1] == "conci" then
        for k = 1, (#w - 1) // 5 do
            local id, does = n(k * 5 - 3), w[k * 5 - 2]
            local x, y, z = X + n(k * 5 - 1), G + n(k * 5), n(k * 5 + 1)
            local o = pieces[id]
            if o == nil then
                local new: Piece = { does = does, x = x, y = y, z = z, tx = x, ty = y, tz = z, yaw = 0, seen = V.clock, since = V.clock }
                o = new
                pieces[id] = new
            end
            if o.does ~= does then o.does, o.since = does, V.clock end
            o.tx, o.ty, o.tz, o.seen = x, y, z, V.clock
        end
    elseif w[1] == "cimi_rotto" then
        pieces[n(2)] = nil
        add("rotto", 0.7, n(3), n(4), n(5))
    elseif w[1] == "cimi_cade" then table.insert(falls, { n(2), n(3), n(4), n(5) })
    elseif w[1] == "cimi_urto" then
        add("urto", 0.35, n(2), n(3), n(4))
        shake = math.max(shake, 0.6)
    elseif w[1] == "cimi_scia" then add("scia", 0.32, n(2), n(3), n(4), n(5), n(6), n(7))
    elseif w[1] == "cimi_falce" then
        add("falce", 0.6, n(2), n(3), n(4))
        shake = math.max(shake, 1.2)
    elseif w[1] == "cimi_lancio" then scythe = { n(2), n(3), n(4), n(5), n(6), n(7) }
    elseif w[1] == "cimi_lei" then she = { x = n(2), y = n(3), z = n(4), does = w[5], t = V.clock }
    elseif w[1] == "cimi_mieti" then add("mieti", 0.45, n(2), n(3), n(4))
    elseif w[1] == "cimi_anime" then
        souls = {}
        for k = 1, (#w - 1) // 2 do table.insert(souls, { x = n(k * 2), z = n(k * 2 + 1), t = V.clock }) end
        shake = math.max(shake, 0.5)
    elseif w[1] == "cimi_botto" then
        add("botto", 0.8, n(2), n(3), n(4), 0, 0, n(5))
        shake = math.max(shake, 1)
    elseif w[1] == "cimi_mano" then
        add("mano", 0.45, n(2), n(3), n(4), n(6), n(7), n(5))
    elseif w[1] == "cimi_trave" then beam = { x = n(2), tip = n(3), at = n(4), over = n(5), up = 0 }
    elseif w[1] == "cimi_alza" then if beam then beam.up = n(2) end
    elseif w[1] == "cimi_tagliata" then
        local b = beam
        if b then for k = 0, 5 do add("rotto", 0.9, b.x, G + 4 + k % 2 * 2, b.tip - k * 3) end end
        beam = nil
    end
end)
core.event.on("core:tick", function(ev)
    local dt = ev.dt
    if again > 0 then
        again -= dt
        if again <= 0 and not on and V.i ~= 4 and V.i ~= 1 then core.view(0) end
    end
    shake = math.max(0, shake - dt * 4)
    set(V.i == P.I and not V.worlds[P.I].closed)
    holding = false
    local x, y, z = core.player_pos(1)
    for id, o in pieces do
        if V.clock - o.seen > 0.6 then pieces[id] = nil continue end
        local k = 1 - math.exp(-dt * 16)
        local dx, dz = o.tx - o.x, o.tz - o.z
        if (dx * dx + dz * dz) > 60 then k = 1 end
        o.x, o.y, o.z = o.x + dx * k, o.y + (o.ty - o.y) * k, o.z + dz * k
        if o.does == "pr" and x and (o.x - x) ^ 2 + (o.z - z) ^ 2 < 3 then holding = true end
    end
    for k = #sparks, 1, -1 do if V.clock - sparks[k].t > sparks[k].long then table.remove(sparks, k) end end
    for k = #falls, 1, -1 do if V.t > falls[k][4] + 0.3 then table.remove(falls, k) end end
    local b = beam
    if b and V.t > b.over + 0.5 then beam = nil end
end)

local last = 0.0
local function camera()
    if not on then return end
    local dt = math.clamp(V.clock - last, 0, 0.1)
    last = V.clock
    local mx, my = core.view_mouse(true)
    if mx and my then
        yaw = (yaw + mx) % 360
        pitch = math.clamp(pitch + my, -22, 60)
    end
    local x, y, z = core.player_pos(1)
    if x == nil then return end
    local r, q = math.rad(yaw), math.rad(pitch)
    local far = 8.5
    local bx, by, bz = -math.sin(r) * math.cos(q), math.sin(q), math.cos(r) * math.cos(q)
    local _, _, _, wall = core.raycast(x, y + 1.6, z, bx, by, bz, far + 0.6)
    local room = math.clamp((wall or 99) - 0.6, 2.2, far)
    dist += (room - dist) * (1 - math.exp(-dt * (if room < dist then 14 else 3)))
    core.iso_view(dist, yaw + math.sin(V.clock * 71) * shake * 0.5, pitch + math.sin(V.clock * 93) * shake * 0.5, 62, 0)
end
-- What to do now, under the enemy's notches.
function S.hint(bare: boolean): string
    if D.up() then return "I morti sono sul nocciolo: lasciali fare" end
    if D.calls() then return if holding then "Guarda il nocciolo e lancia: tasto destro" else "Lisandra chiama i morti: tienile lontani i pezzi, il terzo colpo li spezza" end
    if holding then return if bare then "Guarda il nocciolo e lancia: tasto destro" elseif round == 3 then "Guarda Lisandra e lancia: tasto destro" else "Tasto destro: lancia il pezzo contro la parete" end
    if bare then return "Lancia i pezzi contro il nocciolo: in aria a Lisandra, o col guanto" end
    if round == 1 then return "Sinistro tre volte: il terzo colpo lancia il pezzo a Lisandra" end
    if round == 2 then return "Scansa la trave, poi colpiscine la punta" end
    return "Destro: prendi un pezzo col guanto e lancialo a Lisandra"
end

-- ------------------------------------------------ in the world
local SKIN = { { 58, 42, 84 }, { 38, 28, 58 }, { 150, 78, 230 } }
local function block(x: number, y: number, z: number, w: number, h: number, d: number, k: number)
    local c = SKIN[k]
    core.render.box(x, y, z, w, h, d, c[1], c[2], c[3], 255)
end
local function lump(o: Piece, id: number)
    local t = V.clock - o.since
    local w, h, y = 1.9, 1.9, o.y
    local red = 0.0
    if o.does == "va" then
        local hop = math.abs(math.sin(V.clock * 7 + id))
        y += hop * 0.5
        h, w = 1.75 + hop * 0.25, 2.0 - hop * 0.15
    elseif o.does == "ca" and t < 0.8 and o.y < G + 3 then
        red = math.clamp(t / 0.7, 0, 1)
        h, w = 1.9 - red * 0.6, 1.9 + red * 0.35
        y -= red * 0.3
    elseif o.does == "ba" then h, w = 1.5, 2.1
    elseif o.does == "st" then w += math.sin(V.clock * 50) * 0.08 end
    block(o.x, y, o.z, w, h, w, if id % 2 == 0 then 1 else 2)
    block(o.x, y, o.z, w * 1.02, 0.26, w * 1.02, 3)
    block(o.x + w * 0.3, y + h * 0.5, o.z - w * 0.2, w * 0.5, 0.5, w * 0.5, 2)
    block(o.x - w * 0.52, y - h * 0.2, o.z + w * 0.2, 0.4, h * 0.45, w * 0.5, 1)
    -- Its eye, that reddens before it leaps.
    local ex, _, ez = core.player_pos(1)
    local dx, dz = (ex or 0) - o.x, (ez or 0) - o.z
    local l = math.max(0.1, math.sqrt(dx * dx + dz * dz))
    local r, g, b = 214, 130, 255
    if red > 0 then r, g, b = 255, 60, 40 end
    fx("glow", o.x + dx / l * (w * 0.62), y + 0.35, o.z + dz / l * (w * 0.62), 0.5 + red * 0.9, r, g, b, 255, 0.2)
    if o.does == "ar" or o.does == "so" then
        for k = 0, 5 do
            local a = V.clock * 6 + k * 1.05
            fx("glow", o.x + math.cos(a) * 1.7, y + math.sin(a * 1.3) * 0.7, o.z + math.sin(a) * 1.7, 0.3, 214, 130, 255, 220, 0.3)
        end
    elseif o.does == "la" then fx("glow", o.x, y, o.z, 2.6, 230, 190, 255, 160, 0.2) end
end
local function hand(s: Spark, u: number)
    local dx, dz = s.dx, s.dz
    local tx, ty, tz = s.x + dx * 4, s.y + 1.4, s.z + dz * 4
    local o = pieces[s.n]
    if o then tx, ty, tz = o.x, o.y, o.z end
    local ax, ay, az = s.x + dz * 0.4, s.y + 1.3, s.z - dx * 0.4
    local k = math.clamp(u * 3, 0, 1)
    local bx, by, bz = ax + (tx - ax) * k, ay + (ty - ay) * k, az + (tz - az) * k
    local fade = 1 - math.clamp((u - 0.6) / 0.4, 0, 1)
    core.render.model(model(if o and k >= 1 then "mano_chiusa" else "mano_aperta"), bx, by, bz, math.atan2(-(bx - ax), -(bz - az)), 1.7, 0, 0, 0, fade)
    for j = 0, 14 do
        local q = j / 14
        fx("glow", ax + (bx - ax) * q, ay + (by - ay) * q + math.sin(q * 9 + V.clock * 30) * 0.1, az + (bz - az) * q, 0.3, 180, 90, 255, 200 * fade // 1, 0.25)
    end
end
core.render.pass("soglia:cimi", 104, function()
    -- From the wasteland she is seen through the wall, waiting.
    if V.i == R.WAS and not V.worlds[P.I].closed then
        local x, z = X + P.THROUGH[1] + 1.4, P.THROUGH[2] + 4.6
        local a = 0.25
        core.render.model(model("lisandra"), x, G + 1, z, a, 1, 0, 0, 0, 1, nil, "attesa", V.clock % 2)
        core.render.model(model("lisandra_eyes_sad"), x, G + 1, z, a, 1, 0, 0, 0, 1, nil, "attesa", V.clock % 2, nil, nil, nil, model("lisandra"))
        core.render.model(model("lisandra_mouth_plain"), x, G + 1, z, a, 1, 0, 0, 0, 1, nil, "attesa", V.clock % 2, nil, nil, nil, model("lisandra"))
        return
    end
    if V.i ~= P.I then return end
    camera()
    -- Candles on the graves, and what light is in them.
    for k = 0, 15 do
        local cx = X + (if k % 2 == 0 then -12.2 else 12.2) + (k * 5 % 7 - 3) * 0.7
        local cz = -14 + k * 2.1
        core.render.model(model("cero"), cx, G + 1, cz, 0, 1.6)
        fx("glow", cx, G + 2.0 + math.sin(V.clock * 9 + k) * 0.02, cz, 0.55 + 0.08 * math.sin(V.clock * 13 + k * 2), 255, 190, 100, 210, 0.2)
    end
    for _, q in P.STANDS do
        local kind = q[1] :: string
        if D.away() and (kind == "sposa_pietra" or kind == "gargoyle") then continue end
        local swings = if kind == "campana" then math.sin(V.clock * 1.6) * 0.35 else 0
        core.render.model(model(kind), X + (q[2] :: number), G + (q[3] :: number), q[4] :: number, q[5] :: number, q[6] :: number, swings)
    end
    -- What light there is in the chapel, and in the crypt.
    fx("glow", X - 31, G + 3.4, 0.5, 5.5 + math.sin(V.clock * 7) * 0.3, 255, 190, 100, 120, 0.3)
    fx("glow", X + 28, G + 3, -7, 4 + math.sin(V.clock * 5) * 0.3, 190, 110, 255, 130, 0.3)
    D.draw()
    for id, o in pieces do lump(o, id) end
    if V.clock - she.t < 0.5 then
        if she.does ~= "voce" then fx("glow", she.x, she.y + 1.1, she.z, 2.4, 176, 130, 255, 45, 0.3) end
        fx("ring", she.x, she.y + 0.12, she.z, 1.5, 190, 150, 255, 150, 0.3)
        local busy = she.does ~= "" and she.does ~= "torna" and she.does ~= "voce"
        if busy and (#trail == 0 or V.clock - trail[#trail].t > 0.03) then table.insert(trail, { x = she.x, y = she.y + 1.1, z = she.z, t = V.clock }) end
    end
    for k = #trail, 1, -1 do
        local s = trail[k]
        local u = (V.clock - s.t) / 0.5
        if u > 1 then table.remove(trail, k) else fx("glow", s.x, s.y, s.z, 1.8 * (1 - u * 0.6), 200, 150, 255, 120 * (1 - u) // 1, 0.3) end
    end
    local sc = scythe
    if sc and V.t > sc[5] then
        local u = (V.t - sc[5]) / 1.5
        if u >= 1 then scythe = nil else
            local far = math.sin(u * math.pi) * sc[6]
            local x, z = sc[1] + sc[3] * far, sc[2] + sc[4] * far
            -- Turning flat, with the ring it leaves.
            core.render.model(model("falce_held"), x, G + 2.1, z, V.clock * 22, 1.9, 0, math.pi / 2)
            for j = 0, 23 do
                local c = V.clock * 22 - j * 0.2
                core.render.box(x + math.cos(c) * 2.1, G + 2.1, z - math.sin(c) * 2.1, 0.3 - j * 0.01, 0.12, 0.3 - j * 0.01, 255, 226, 250, 230 - j * 9)
            end
            fx("glow", x, G + 2.1, z, 3.2, 214, 150, 255, 120, 0.25)
        end
    end
    for k = #souls, 1, -1 do
        local s = souls[k]
        local u = (V.clock - s.t) / 3.6
        if u > 1 then table.remove(souls, k) continue end
        local up = math.min(1, u * 5) * math.min(1, (1 - u) * 5)
        for j = 0, 3 do
            local a = j * math.pi / 2 + k
            local x, z = s.x + math.sin(a) * 1.9, s.z + math.cos(a) * 1.9
            core.render.model(model("scheletro"), x, G - 0.7 + 1.7 * up, z, a, 1, 0, 0, 0, 0.6, nil, "idle", V.clock % 2)
            fx("glow", x, G + 1.6 * up + 0.4, z, 1.6, 150, 220, 255, 130 * up // 1, 0.3)
        end
    end
    for _, f in falls do
        local k = math.clamp((V.t - f[3]) / math.max(0.1, f[4] - f[3]), 0, 1)
        for q = 0, 27 do
            local a = q / 28 * 2 * math.pi
            local r = 2.2
            core.render.box(f[1] + math.cos(a) * r, G + 1.06, f[2] + math.sin(a) * r, 0.42, 0.05, 0.42, 255, 60, 40, 230)
            core.render.box(f[1] + math.cos(a) * r * k, G + 1.05, f[2] + math.sin(a) * r * k, 0.3, 0.04, 0.3, 255, 130, 70, 230)
        end
    end
    -- The beam: its lane, the length of it over the drop, and struck up.
    local b = beam
    if b then
        if V.t < b.at then
            local beat = 0.55 + 0.45 * math.sin(V.clock * 12)
            local long = b.tip - P.EDGE
            core.render.box(b.x, G + 1.05, P.EDGE + long / 2, P.HALF * 2 + 1.4, 0.03, long, 255, 40, 24, 80 + 110 * beat // 1)
            local k = math.clamp(1 - (b.at - V.t) / P.WARN, 0, 1)
            block(b.x, G + 2.5, P.WALL + 2 + k * 3, P.HALF * 2 + 1, P.HIGH, 6, 1)
            fx("glow", b.x, G + 2.5, P.WALL + 6 + k * 3, 3 + k * 2, 214, 130, 255, 230, 0.2)
        elseif b.up == 0 then
            block(b.x, G + 2.5, (P.WALL + P.EDGE) / 2, P.HALF * 2 + 1, P.HIGH, P.EDGE - P.WALL, 1)
            block(b.x, G + 4.02, (P.WALL + P.EDGE) / 2, 0.6, 0.1, P.EDGE - P.WALL, 3)
            fx("glow", b.x, G + 2.6, b.tip + 1.4, 1.6 + 0.4 * math.sin(V.clock * 8), 214, 130, 255, 230, 0.2)
        else
            -- Swung up about its root, in lengths.
            local u = math.clamp((V.t - b.up) / 0.4, 0, 1)
            local a = 0.42 * math.sin(u * math.pi / 2)
            local long = b.tip - P.WALL
            for k = 0, 13 do
                local d = (k + 0.5) / 14 * long
                block(b.x, G + 2.5 + math.sin(a) * d, P.WALL + math.cos(a) * d, P.HALF * 2 + 1, P.HIGH, long / 14 + 0.5, if k % 3 == 2 then 2 else 1)
            end
        end
    end
    -- The crack in the wall, wider the further in the scythe is.
    if round == 3 and phase == "lotta" then
        local q = V.worlds[P.I]
        local k = math.clamp(q.cracks / math.max(1, q.need), 0, 1)
        for n = 0, 13 do
            local y = G + P.SEAM[2] + 3 - n * (0.5 + k * 0.9)
            core.render.box(X + P.SEAM[1] + math.sin(n * 2.4) * 0.7, y, P.WALL + 0.35, 0.5 + k * 0.8, 1.1, 0.3, 230, 170, 255, 255)
        end
        fx("glow", X + P.SEAM[1], G + P.SEAM[2] + 2, P.WALL + 1, 3 + k * 4, 214, 130, 255, 200, 0.2)
    end
    if V.t < weak then
        -- Struck from the other side: the wall is lit through.
        for n = 0, 8 do
            local a = n * 2.4
            fx("glow", X + math.cos(a) * n * 1.9, G + 16 + math.sin(a) * n * 1.6, P.WALL + 1.2, 3.2 + math.sin(V.clock * 5 + n), 255, 190, 90, 210, 0.2)
        end
    end
    for _, s in sparks do
        local u = math.clamp((V.clock - s.t) / s.long, 0, 1)
        local gone = 255 * (1 - u) // 1
        if s.kind == "urto" then
            fx("sparks", s.x, s.y, s.z, 1.9, 235, 200, 255, 255, u)
            fx("glow", s.x, s.y, s.z, 1.8 * (1 - u), 255, 190, 255, gone, u)
        elseif s.kind == "scia" then
            local a = math.atan2(s.dz, s.dx)
            for j = 0, 22 do
                local q = j / 22
                if q > u * 2.4 then break end
                local x, y, z
                if s.n == 3 then
                    local c = math.rad(-50 + q * 160)
                    x, y, z = s.x + s.dx * math.cos(c) * 2.2, s.y + 1.1 + math.sin(c) * 2.1, s.z + s.dz * math.cos(c) * 2.2
                elseif s.n == 4 then
                    local c = q * 6.28
                    x, y, z = s.x + s.dx * math.cos(c) * 2, s.y + 1 + math.sin(c) * 2, s.z + s.dz * math.cos(c) * 2
                else
                    local c = a + (q - 0.5) * 2.8 * (if s.n == 1 then -1 else 1)
                    x, y, z = s.x + math.cos(c) * 2.3, s.y + 1.05 + (q - 0.5) * 0.6, s.z + math.sin(c) * 2.3
                end
                fx("glow", x, y, z, 0.2 + 0.3 * q, 214, 160, 255, 170 * (1 - u) // 1, 0.25)
            end
        elseif s.kind == "falce" then
            -- The scythe: a crescent as wide as a door.
            for j = 0, 40 do
                local c = -0.4 + j / 40 * 3.9
                local q = math.sin(j / 40 * math.pi)
                core.render.box(s.x + math.cos(c) * (3.4 + u * 3), s.y + math.sin(c * 0.8) * 0.8, s.z - math.sin(c) * (3.4 + u * 3), 0.15 + q * 0.42, 0.15 + q * 0.2, 0.15 + q * 0.42, 255, 226, 250, gone)
            end
            fx("ring", s.x, s.y, s.z, 7, 255, 210, 250, 255, u)
            fx("sparks", s.x, s.y, s.z, 5, 255, 220, 255, 255, u)
        elseif s.kind == "mieti" then
            for j = 0, 26 do
                local c = j / 26 * 5.2 - u * 3
                local q = math.sin(j / 26 * math.pi)
                core.render.box(s.x + math.cos(c) * (2.4 + u), s.y + j * 0.05, s.z - math.sin(c) * (2.4 + u), 0.12 + q * 0.3, 0.14, 0.12 + q * 0.3, 255, 226, 250, gone)
            end
        elseif s.kind == "botto" then
            local r, g, b2 = 214, 130, 255
            if s.n == 2 then r, g, b2 = 255, 210, 90 end
            fx("sparks", s.x, s.y, s.z, 8, r, g, b2, 255, u)
            fx("ring", s.x, s.y, s.z, 9, r, g, b2, 255, u)
            fx("glow", s.x, s.y, s.z, 7 * (1 - u), r, g, b2, gone, u)
        elseif s.kind == "rotto" then
            for j = 0, 8 do
                local c = j * 2.4
                local d = 0.6 + u * (2 + j % 3)
                block(s.x + math.cos(c) * d, s.y + (j % 3 - 0.6) * u * 2.4 - u * u * 4, s.z + math.sin(c) * d, 0.6 * (1 - u), 0.6 * (1 - u), 0.6 * (1 - u), j % 3 + 1)
            end
        elseif s.kind == "mano" then hand(s, u) end
    end
end)
core.hud.pass("soglia:cimi", 93, function()
    if not on then return end
    D.hud()
    if V.t < weak then core.hud.text(0.5, 0.13, "Punto debole: colpisci adesso", 0.024, 1, 255, 200, 110, 200 + 50 * math.sin(V.clock * 8) // 1) end
    if phase == "" then return end
    core.hud.text(0.5, core.hud.above(0.87), "Sinistro: combo   Destro: guanto   Ctrl: scatto", 0.017, 1, 226, 218, 240, 170)
end)
return S
