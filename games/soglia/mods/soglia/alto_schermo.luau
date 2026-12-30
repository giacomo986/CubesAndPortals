--!strict
-- What a player's machine draws of the ninth notch (alto.luau): the core in his chest
-- and the pieces of the enemy that come out of him, where each of his blows will land, whoever has hold of
-- him in a closed world, the veil with the bride and the groom on its two sides,
-- the lever, and how it ends. And what to do now.
local L = require("./layout")
local M = require("./mondi")
local V = require("./mostra")
local D = require("./alto_piega")
local Q = require("./piega")
local A = require("./alto_aiuti")
local S = { passed = false }
local G = L.G + 1
local BEAT = 2.1
local LEVER = { 5.5, -53.5 }
local BEATS, TAKES = 4, 5
local CHEST, AHEAD = 1.05, 0.30             -- where his chest is, on his knee: how high, and how far ahead of his feet
local WAS = 0.45                            -- how much taller he was, before
local fx = core.render.fx
local phase, since, id, lost, where, guard, whole, open, took, beats = "", 0.0, 0, 0, 0, 0.0, 1.0, 0.0, 0, 0
local move, move_t = "", -9.0
local high = false
type Line = { kind: string, t: number, x: number, z: number, dx: number, dz: number, over: number, y: number }
type Puff = { x: number, z: number, t: number }
type Door = { k: number, t: number, x: number, z: number, y: number }
type Bomb = { x: number, z: number, t: number, born: number, fx: number, fz: number }
local aims: { Line } = {}
local puffs: { Puff } = {}
local doors: { Door } = {}
local bombs: { Bomb } = {}
local scythe: { number }? = nil             -- when it lands, x, z
local hook: { number }? = nil               -- when, x, z, dx, dz, how far
local arm: { number }? = nil                -- lands, over, x, z, a, way, high
local fakes: { number } = {}
local hurt, hurt_k = -9.0, 0
local beat, hit_beat, good = 0.0, -9.0, false
local gone_t, gone_name = -9.0, ""
local fell = -9.0
local hx, hy, hz = 0.0, 0.0, 0.0           -- where he is, as this machine draws him
local lit = false
local ids: { [string]: number } = {}
local function model(name: string): number
    local m = ids[name]
    if m == nil or m == 0 then
        m = core.model_id(name) or 0
        ids[name] = m
    end
    return m
end
function S.on(): boolean return phase ~= "" end
local NAME: { [string]: string } = { arpione = "Ha perso l'arpione", bombe = "Ha perso le bombe", falce = "Ha perso la falce", copie = "Ha perso le copie", portali = "Ha perso i portali", raggio = "Ha perso il raggio", salto = "Ha perso il salto" }

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    local c = V.clock
    if w[1] == "alto" then
        if w[2] ~= phase then
            aims, doors, bombs, scythe, arm, fakes, move = {}, {}, {}, nil, nil, {}, ""
            if w[2] == "cade" then fell = c end
            if w[2] ~= "ultimo" and w[2] ~= "stordito" then A.leaves() end
        end
        phase, since, id, lost, where, guard, whole, open, took, beats = w[2], n(3), n(4), n(5), n(6), n(7), n(8), n(9), n(10), n(11)
    elseif w[1] == "amossa" then move, move_t = w[2], c
    elseif w[1] == "aaperto" then open, move = n(2), ""
    elseif w[1] == "alinea" then table.insert(aims, { kind = w[2], t = n(3), x = n(4), z = n(5), dx = n(6), dz = n(7), over = n(8), y = n(9) })
    elseif w[1] == "afalce" then scythe = { n(2), n(3), n(4) }
    elseif w[1] == "aarpione" then hook = { c, n(3), n(4), n(5), n(6), n(7) }
    elseif w[1] == "abraccio" then
        arm = { n(2), n(3), n(4), n(5), n(6), n(7), n(8) }
        high = n(8) == 1
    elseif w[1] == "aporta" then table.insert(doors, { k = n(2), t = c, x = n(4), z = n(5), y = n(6) })
    elseif w[1] == "asvanisce" then table.insert(puffs, { x = n(2), z = n(3), t = c })
    elseif w[1] == "afinti" then
        fakes = {}
        for k = 2, #w do table.insert(fakes, n(k)) end
    elseif w[1] == "aferito" then hurt, hurt_k = c, n(2)
    elseif w[1] == "apersa" then gone_t, gone_name = c, w[2]
    elseif w[1] == "atempo" then beat = n(2)
    elseif w[1] == "abattito" then hit_beat, good = c, n(2) > 0
    elseif w[1] == "segno" and w[2] == "bomba" then table.insert(bombs, { x = n(3), z = n(4), t = n(6), born = V.t, fx = n(7), fz = n(8) })
    elseif w[1] == "tacca" and n(2) == 0 and n(3) == 0 then S.passed = true
    elseif w[1] == "altofatto" then S.passed = n(2) == 1
    end
end)
core.event.on("core:input", function(ev)
    if phase == "leva" and ev.action == "mouse_right" then
        core.net.send(0, "leva")
        ev.cancel = true
    elseif phase == "stordito" and ev.action == "mouse_right" then
        D.takes()
        ev.cancel = true
    elseif phase == "stordito" and ev.action == "mouse_right_up" then D.drops()
    end
end)

local PLATE = { { 58, 42, 84 }, { 30, 22, 44 }, { 150, 78, 230 } }
local function flesh(x: number, y: number, z: number, s: number, k: number, a: number?)
    local ex, ey, ez = core.render.eye()
    if ex and ey and ez and math.abs(ex - x) < s / 2 + 0.3 and math.abs(ey - y) < s / 2 + 0.3 and math.abs(ez - z) < s / 2 + 0.3 then return end
    local c = PLATE[if k % 5 == 0 then 3 else k % 2 + 1]
    core.render.box(x, y, z, s, s, s, c[1], c[2], c[3], a or 255)
end
local function to(ax: number, az: number, bx: number, bz: number): number return math.atan2(ax - bx, az - bz) end
local function put(name: string, x: number, y: number, z: number, yaw: number, clip: string?, at: number?, scale: number?, alpha: number?)
    core.render.model(model("soglia:" .. name), x, y, z, yaw, scale or 1, 0, 0, 0, alpha or 1, nil, clip or "idle", at or V.clock)
end
-- Somebody with a face.
local function person(who: string, x: number, y: number, z: number, yaw: number, clip: string, look: string, mouth: string?, at: number?)
    put(who, x, y, z, yaw, clip, at)
    -- Worn, so that it goes where the head does.
    for _, piece in { `eyes_{if V.clock % 4.3 < 0.13 then "shut" else look}`, `mouth_{mouth or look}` } do
        core.render.model(model(`soglia:{who}_{piece}`), x, y, z, yaw, 1, 0, 0, 0, 1, nil, clip, at or V.clock, nil, 0, 0, model("soglia:" .. who))
    end
end
local function chain(ax: number, ay: number, az: number, bx: number, by: number, bz: number, sag: number, r: number, g: number, b: number)
    local dx, dy, dz = bx - ax, by - ay, bz - az
    local n = math.clamp(math.ceil(math.sqrt(dx * dx + dy * dy + dz * dz) / 0.5), 1, 70)
    for i = 0, n do
        local q = i / n
        core.render.box(ax + dx * q, ay + dy * q - math.sin(q * math.pi) * sag, az + dz * q, 0.13, 0.13, 0.13, r, g, b, 255)
    end
end
A.gives({ person = person, put = put, model = model })
-- The ground there, for what is drawn on it.
local floors: { [string]: number } = {}
local function floor(x: number, z: number): number
    local key = math.floor(x) .. "," .. math.floor(z)
    local y = floors[key]
    if y == nil then
        local _, _, _, d = core.raycast(x, G + 2.6, z, 0, -1, 0, 6)
        y = if d then G + 2.6 - d else G
        floors[key] = y
    end
    return y
end

-- Who was in it, and as what. (Looked up by core.hud.tr: assets/lang.)
local tr = core.hud.tr or function(text: string): string return text end
local PEOPLE = {
    { "L'ingegnere", "Tu" }, { "Quello più alto", "Anche" }, { "Capitan Vela", "Sé stessa, finalmente a riva" },
    { "Nina, Ferro e la ciurma", "La Morsalto" }, { "Pepe", "Miccia" }, { "Bruno", "L'unico preoccupato" },
    { "Lisandra", "La sposa" }, { "Tobia", "Lo sposo" }, { "Tobia", "Anche questo" }, { "Tobia", "Anche questo" },
    { "Dado", "Sette pezzi, contati" }, { "I rossi e i blu", "Stesso bersaglio" }, { "Basoalth", "Una mano" },
    { "La Manta", "Il vento" }, { "La Morte", "Sé stessa" },
}
local ENDS, CAST = 60, 34
-- He is whoever looks at him, drawn out: in what they wear, in their colours. A little at first, as
-- he was; and more the more of the enemy is in him.
local mine: { [number]: boolean } = {}
local function looks()
    local now: { [number]: number } = {}
    if phase ~= "" and id > 0 then
        local u = V.t - since
        now[id] = if phase == "intro" then WAS + (1 - WAS) * math.clamp((u - 4.5) / 3.5, 0, 1) elseif phase == "buio" or phase == "tiene" or phase == "leva" then WAS else 1
        for _, f in fakes do now[f] = 1 end
    end
    for m, k in now do
        if phase == "ultimo" or phase == "stordito" then
            -- As much of him as is left; and of the copies of it.
            local tall, wide, thick = D.body()
            core.render.as_player(m, true, tall, wide, thick)
        else core.render.as_player(m, true, k) end
        mine[m] = true
    end
    for m in mine do
        if not now[m] then
            core.render.as_player(m, false)
            mine[m] = nil
        end
    end
end
core.event.on("core:tick", function(ev)
    looks()
    local c = V.clock
    for k = #aims, 1, -1 do if V.t > aims[k].over + 0.25 then table.remove(aims, k) end end
    for k = #puffs, 1, -1 do if c > puffs[k].t + 0.7 then table.remove(puffs, k) end end
    for k = #doors, 1, -1 do if c > doors[k].t + 1.5 then table.remove(doors, k) end end
    for k = #bombs, 1, -1 do if V.t > bombs[k].t + 0.7 then table.remove(bombs, k) end end
    if scythe and V.t > scythe[1] + 0.6 then scythe = nil end
    if arm and V.t > arm[2] + 0.4 then arm = nil end
    if hook and c > hook[1] + 0.9 then hook = nil end
    local x, y, z = core.mob_pos(id)
    if id > 0 and x then hx, hy, hz = x, y, z end
    D.tick(ev.dt :: number)
    local now = phase ~= ""
    if now ~= lit then
        lit = now
        floors = {}
        if not now then for k = 5, 8 do core.mist_light(k, 0, 0, 0, 0, 0, 0, 0) end end
    end
    if not now then return end
    -- His core; what is over the fight; whoever holds him; the end's own light.
    local bare = V.t < open or phase == "preso" or phase == "tiene"
    local b = (if bare or phase == "buio" then 1.5 else 0.5) * (1 + 0.15 * math.sin(c * 5))
    if phase == "fine" then b = 0 elseif phase == "stordito" then b *= 2.4 end
    core.mist_light(5, hx, hy + 1.6, hz, 9, 0.42 * b, 0.27 * b, 0.09 * b)
    if where == 0 then
        local dark = if phase == "buio" or phase == "tiene" then 0.5 else 1
        core.mist_light(6, 0.5, G + 62, -52, 105, 1.10 * dark, 1.02 * dark, 1.45 * dark)
        -- The ring's own lamps, which one would look into from this side of it.
        core.mist_light(3, 0, G + 170, -50, 240, 0.80 * dark, 0.76 * dark, 1.10 * dark)
        core.mist_light(4, 0, 0, 0, 0, 0, 0, 0)
    else core.mist_light(6, M.LIST[where].x, G + 22, 24, 50, 0.7, 0.7, 0.8) end
    local e = if phase == "fine" then math.clamp((V.t - since) / 3, 0, 1) else 0
    if phase == "tiene" or phase == "leva" or phase == "fine" or phase == "titoli" then
        core.mist_light(7, 0.5, G + 16, -62, 40, 0.55 + 0.35 * e, 0.5 + 0.25 * e, 0.62)
        core.mist_light(8, LEVER[1], G + 3, LEVER[2] - 1, 9, 0.5, 0.9, 1.2)
    elseif phase == "ultimo" or phase == "stordito" then D.lamps()
    else
        core.mist_light(7, 0, 0, 0, 0, 0, 0, 0)
        core.mist_light(8, 0, 0, 0, 0, 0, 0, 0)
    end
end)

-- A strip along the ground from there, as long and as wide, filling as its time comes.
local LONG: { [string]: { number } } = { spada = { 5, 1.4 }, arpione = { 24, 1.1 }, copie = { 13, 1.3 }, raggio = { 34, 0.8 } }
local function strip(l: Line)
    local s = LONG[l.kind] or LONG.spada
    local k = math.clamp((V.t - l.t) / math.max(0.1, l.over - l.t), 0, 1)
    if V.t > l.over then return end
    local n = math.floor(s[1] / 0.55)
    for i = 1, n do
        local r = i * 0.55
        local x, z = l.x + l.dx * r, l.z + l.dz * r
        local a = if i / n <= k then 230 else 110
        for q = -1, 1 do
            core.render.box(x - l.dz * q * s[2] * 0.62, floor(x, z) + 0.05, z + l.dx * q * s[2] * 0.62, 0.36, 0.03, 0.36, 255, 50, 36, a)
        end
    end
end
local function around(x: number, y: number, z: number, r: number, k: number, up: number, red: number, g: number, b: number)
    local n = math.floor(r * 5)
    for i = 0, n - 1 do
        local a = i / n * 2 * math.pi
        core.render.box(x + math.cos(a) * r, y + up, z + math.sin(a) * r, 0.36, 0.04, 0.36, red, g, b, if i / n <= k then 225 else 95)
    end
end
-- The arm of the enemy, out of him and round.
local function sweeps(q: { number })
    local before = V.t < q[1]
    local k = math.clamp(1 - (q[1] - V.t) / 0.95, 0, 1)
    local y = floor(q[3], q[4])
    local h = if q[7] == 1 then 1.7 else 0.4
    local a = q[5] + math.clamp((V.t - q[1]) / (q[2] - q[1]), 0, 1) * 2 * math.pi * q[6]
    if before then
        for r = 2.6, 7.6, 1.6 do around(q[3], y, q[4], r, k, if q[7] == 1 then h else 0.06, 255, 50, 36) end
        a -= 0.5 * k * q[6]
    end
    local out = if before then 0.3 + 0.7 * k elseif V.t > q[2] then math.max(0, 1 - (V.t - q[2]) / 0.35) else 1
    for i = 2, math.floor(18 * out) do
        local r = i * 0.43
        local p = a - (if before then 0 else q[6] * i * 0.012)
        flesh(q[3] + math.cos(p) * r, y + h + (1.6 - h) * math.max(0, 1 - i / 7) + math.sin(i * 0.8 + V.clock * 9) * 0.07, q[4] + math.sin(p) * r, 0.75 - 0.022 * i, i)
    end
end
-- Whoever fought in that world, and has hold of him once he has missed.
local function allies(world: number)
    local X = M.LIST[world].x + 0.5
    local held = phase == "preso"
    local u = V.t - since
    local up = held and u % 1.1 < 0.6
    local t = V.clock
    if world == 1 then
        local x, z = X - 8.5, 24
        local y = floor(x, z)
        person("vela", x, y, z, to(x, z, hx, hz), if held then "chop" else "idle", "angry", if up then "open" else "angry")
        if held then chain(x, y + 1.2, z, hx, hy + 1.2, hz, 0.4, 214, 178, 120) end
    elseif world == 2 then
        local x, z = X + 6.5, 17
        local y = floor(x, z)
        person("pepe", x, y, z, to(x, z, hx, hz), if held then "chop" else "idle", if held then "happy" else "scared", if up then "open" else nil)
        y = floor(x + 1.4, z + 1.2)
        person("bruno", x + 1.4, y, z + 1.2, to(x + 1.4, z + 1.2, hx, hz), "idle", "plain")
        if held then
            for k = 0, 2 do
                local a = t * 5 + k * 2.1
                put("bomba_held", hx + math.cos(a) * 0.8, hy + 1.2, hz + math.sin(a) * 0.8, a, nil, nil, 1)
                fx("sparks", hx + math.cos(a) * 0.8, hy + 1.8, hz + math.sin(a) * 0.8, 0.5, 255, 200, 90, 255, (t * 2 + k * 0.3) % 1)
            end
        end
    elseif world == 3 then
        local k = if held then math.clamp(u / 0.5, 0, 1) else 0
        local x, z = X - 7 + (hx - X + 7 - 1.9) * k, 12 + (hz - 12) * k
        local y = floor(x, z)
        person("lisandra", x, y, z, to(x, z, hx, hz), if held then "piantata" else "attesa", "angry", "plain", t % 2)
    elseif world == 4 then
        local n = if held then 5 else 1
        for i = 1, n do
            local a = i * 2 * math.pi / 5 + 0.4
            local k = if held then math.clamp(u / 0.6 - i * 0.08, 0, 1) else 0
            local x, z = X + 7, 10
            if held then x, z = x + (hx + math.cos(a) * 1.25 - x) * k, z + (hz + math.sin(a) * 1.25 - z) * k end
            local y = floor(x, z) + math.sin(k * math.pi) * 2
            person("tobia", x, y, z, to(x, z, hx, hz), if held then (if k < 1 then "copia_cammina" else "bocca_regge") else "idle", "plain", "plain", t % 1.5)
        end
    elseif world == 5 then
        local x, z = X + 7, 11
        if held then
            x, z = hx + 1.7, hz + 0.6
            for k = 0, 19 do
                local a = k / 20 * 2 * math.pi
                core.render.box(hx + math.cos(a) * 0.95, hy + 1.1 + math.sin(a) * 1.25, hz, 0.24, 0.24, 0.3, if k % 2 == 0 then 70 else 255, if k % 2 == 0 then 150 else 150, if k % 2 == 0 then 255 else 50, 255)
            end
        end
        put("dado", x, floor(x, z), z, to(x, z, hx, hz), if held then "regge" else "idle", t % 2)
    elseif world == 6 then
        for i = -2, 2 do
            if i == 0 then continue end
            local x, z = X + i * 4.2, 6.5 + math.abs(i) * 1.5
            put(if i < 0 then "soldier_blue" else "soldier_red", x, floor(x, z), z, to(x, z, hx, hz), if held then "fire" else "idle", t % 1)
            if held and (t * 6 + i) % 2 < 0.5 then
                fx("beam", x, floor(x, z) + 1.4, z, 0.05, 255, 214, 120, 255, 0.3, hx, hy + 0.8, hz)
                fx("sparks", hx, hy + 0.6, hz, 0.8, 255, 214, 120, 255, t * 3 % 1)
            end
        end
    elseif world == 7 then
        if held then
            local k = math.clamp(u / 0.7, 0, 1)
            put("manta", hx + 16 * (1 - k), hy + 2.3 + 12 * (1 - k), hz + 6 * (1 - k), to(hx + 16, hz + 6, hx, hz), "idle", t % 2, 0.7)
            fx("ring", hx, hy + 0.1, hz, 4, 200, 230, 255, 220, t % 1)
        else put("manta", X + math.cos(t * 0.5) * 18, G + 13 + math.sin(t) * 1.5, 12 + math.sin(t * 0.5) * 18, -t * 0.5, "idle", t % 2) end
    end
end
-- The way it came into him, down his chest. It pulls itself open, now and then, and what is behind it reaches out; he presses
-- it shut again. Every blow on the beat closes a quarter of it, and one off the beat lets it open for a moment.
local size, sized = 1.0, 0.0
local function crack(cx: number, cy: number, cz: number, yaw: number, u: number)
    local t = V.clock
    size += ((if phase == "leva" then 0 else 1 - beats / BEATS) - size) * (1 - math.exp(-3.7 * (t - sized)))
    sized = t
    local shut = phase == "leva"
    if shut and u > 1.6 then return end
    -- Pushed open, held so against his hands, and pressed back.
    local function pulled(v: number): number
        return if v < 0 or v > Q.PULL then 0 else math.min(v / 0.2, 1, math.max(0, (0.95 - v) / 0.3))
    end
    local open = 0.10 + 0.06 * math.sin(t * 5)
    if phase == "buio" then for _, when in Q.PULLS do open = math.max(open, pulled(u - when)) end end
    if not good then open = math.max(open, pulled(t - hit_beat)) end
    -- Ahead of him, and to his right.
    local ax, az, rx, rz = -math.sin(yaw), -math.cos(yaw), math.cos(yaw), -math.sin(yaw)
    local tall = 0.42 * size * (1 + 0.25 * open)
    for i = -6, 6 do
        local v = i / 6
        local side = (if i % 2 == 0 then 0.045 else -0.045) + 0.05 * math.sin(i * 2.3)
        local w = (0.05 + 0.10 * (1 - math.abs(v))) * size * (0.7 + 1.1 * open)
        local px, py, pz = cx + rx * side, cy + v * tall, cz + rz * side
        core.render.box(px, py, pz, w + 0.06, tall / 5.5, w + 0.06, 120, 50, 200, 255)
        core.render.box(px + ax * 0.05, py, pz + az * 0.05, w, tall / 6, w, 255, 214 + 30 * open, 130 + 90 * open, 255)
    end
    fx("glow", cx + ax * 0.2, cy, cz + az * 0.2, (0.5 + 0.9 * open) * size + 0.1, 255, 190, 120, 200, 0.2)
    -- What is behind it: arms of it, that get as far as they can and are drawn back.
    for n = 0, if size > 0.05 then 6 else -1 do
        local a = n * 0.9 + 0.3 * math.sin(t * 1.3 + n)
        local long = 1.15 * open * size * (0.7 + 0.3 * math.sin(n * 5))
        for i = 1, 5 do
            local q = i / 5 * long
            if q < 0.08 then continue end
            local out = q * 0.75
            local up, over = math.sin(a) * q * 0.8 + math.sin(t * 7 + i + n) * 0.03, math.cos(a) * q * 0.8
            flesh(cx + ax * out + rx * over, cy + up, cz + az * out + rz * over, 0.15 - 0.018 * i, i + n)
        end
    end
    if shut then
        -- Shut for good.
        local v = u / 1.6
        fx("ring", cx, cy, cz, 6, 255, 220, 160, 255 * (1 - v) // 1, v)
        fx("sparks", cx, cy, cz, 3, 255, 220, 160, 255, v)
        for n = 0, 17 do
            local a = n * 2.4
            flesh(cx + math.cos(a) * v * 3, cy + v * 2 + math.sin(n) * 0.4, cz + math.sin(a) * v * 3, 0.16 * (1 - v), n)
        end
    end
end
-- What stays between the bride and the groom: a sheet of light, straight through where he kneels.
local function veil(k: number)
    for i = 0, 17 do
        for j = 0, 8 do
            local h = (i * 7 + j * 13) % 17 / 17
            local a = 1 - math.clamp(k * 2 - h, 0, 1)
            if a <= 0 then continue end
            local wave = math.sin(V.clock * 1.6 + i * 0.6 + j * 0.4) * 0.12
            core.render.box(0.5 + wave, G + 0.45 + j * 0.95 + k * h * 7, -47 + i * 0.95, 0.06, 0.9, 0.9, 190 + 40 * h, 176 + 50 * h, 255, 82 * a // 1)
        end
    end
end
local function lever(down: number)
    local x, z = LEVER[1], LEVER[2]
    core.render.box(x, G + 0.35, z, 1.5, 0.7, 1.1, 58, 62, 74, 255)
    core.render.box(x, G + 0.75, z, 1.1, 0.14, 0.8, 214, 160, 60, 255)
    local a = -0.7 + 1.4 * down
    for k = 0, 5 do
        local r = 0.8 + k * 0.24
        core.render.box(x + math.sin(a) * (r - 0.8), G + 0.7 + math.cos(a) * (r - 0.6), z, 0.16, 0.26, 0.16, 176, 182, 196, 255)
    end
    core.render.box(x + math.sin(a) * 1.35, G + 0.7 + math.cos(a) * 1.55, z, 0.42, 0.42, 0.42, 220, 60, 50, 255)
end
local function ending()
    S.passed = true
    local u = V.t - since
    local t = V.clock
    -- He looks at one, and is not there any more.
    if u < 11 then
        local a = math.clamp((11 - u) / 4, 0, 1)
        -- Up from his knees, and he nods.
        local up = math.clamp((u - 2.2) / 1.2, 0, 1)
        local nod = math.clamp((u - 8.0) / 0.4, 0, 1) * math.clamp((9.2 - u) / 0.4, 0, 1)
        core.render.player(hx, hy, hz, 0, 1, -0.10 * nod, 0, a, "crepa_chiusa", t % 2.8, "idle", t, up, WAS)
        for k = 0, 23 do
            local r = (t * 0.35 + k * 0.137) % 1
            local q = k * 2.4
            if u > 3 then core.render.box(hx + math.cos(q) * (0.3 + r), hy + 0.3 + r * 5, hz + math.sin(q) * (0.3 + r), 0.13, 0.13, 0.13, 255, 214, 120, 255 * (1 - r) * a // 1) end
        end
    end
    lever(math.clamp(u / 0.5, 0, 1))
    local k = math.clamp((u - 11) / 5, 0, 1)
    if k < 1 then veil(k) end
    -- The two of them, a step at a time, with nothing in the way.
    local s = math.clamp((u - 14) / 4, 0, 1)
    s = s * s * (3 - 2 * s)
    local d = 5 - 4.45 * s
    local walks = s > 0 and s < 1
    local lx, tx, z = 0.5 - d, 0.5 + d, -47
    person("lisandra", lx, G, z, -math.pi / 2, if walks then "walk" elseif s == 1 then "calma" else "attesa", if s == 1 then "happy" else "sad", if s == 1 then "happy" else "plain", t % 2)
    person("tobia", tx, G, z, math.pi / 2, if walks then "walk" else "idle", if s == 1 then "happy" else "plain", if s == 1 then "happy" else "plain", t % 2)
    if s == 1 then
        for n = 0, 29 do
            local r = (t * 0.22 + n * 0.071) % 1
            local q = n * 2.4 + t * 0.5
            local e = 0.6 + r * 2.4
            core.render.box(0.5 + math.cos(q) * e, G + 0.2 + r * 4.5, z + math.sin(q) * e, 0.12, 0.04, 0.12, 255, 224 + n % 3 * 10, 236, 235 * (1 - r) // 1)
        end
        fx("glow", 0.5, G + 1.4, z, 3.2, 255, 226, 190, 120, 0.2)
    end
    -- Death, who has come on foot.
    if u > 21 then
        local w = math.clamp((u - 21) / 4, 0, 1)
        local x, mz = -7 + 3.2 * w, -36 - 9 * w
        put("morte", x, G, mz, if w < 1 then to(x, mz, -3.8, -45) else to(x, mz, 0, -52), if w < 1 then "walk" else "clessidra", t % 2)
        fx("smoke", x, G + 0.4, mz, 1.6, 40, 36, 60, 120, t % 1)
    end
    if u > 25 and u < 47 then
        -- The souls put right, as many as there are, round the hourglass; and the sand, which goes up or has nearly run out.
        local out = math.clamp((47 - u) / 3, 0, 1)
        for n = 1, V.souls do
            local k = math.clamp((u - 25 - n * 0.16) / 2.2, 0, 1)
            if k <= 0 then continue end
            local q = n * 2.39996 + t * 0.35
            local r = (9 - 7.4 * k) + n % 4 * 0.5
            local sx, sy, sz = -3.8 + math.cos(q) * r, G + 0.5 + k * (1.1 + n % 5 * 0.55) + math.sin(t * 1.4 + n) * 0.15, -45 + math.sin(q) * r
            core.render.box(sx, sy, sz, 0.13, 0.13, 0.13, 200, 236, 255, 255 * out // 1)
            fx("glow", sx, sy, sz, 0.55, 150, 215, 255, 200 * out // 1, 0.2)
        end
        for n = 0, 15 do
            local r = (t * 0.6 + n / 16) % 1
            if V.fate ~= "stay" and n > 2 then break end
            core.render.box(-3.8 + math.sin(n * 2.4) * 0.12, G + 1.2 + (if V.fate == "stay" then r else 1 - r) * 1.1, -45.45 + math.cos(n * 2.4) * 0.12, 0.05, 0.05, 0.05, 255, 220, 140, 255 * out // 1)
        end
    end
    if u > 45 then
        -- The Morsalto comes up from under the ring, all her sails set, as good as she can be.
        local w = math.clamp((u - 45) / 8, 0, 1)
        w = w * (2 - w)
        for _, part in { "scafo", "cabina", "prua", "cannoni", "motori", "vele" } do put(`morsalto_{part}_3`, 34 - 46 * w, G - 26 + 40 * w, -18, math.pi / 2, "idle", if part == "motori" then t * 2 % (4 / 3) else t % 6) end
    end
end

core.render.pass("soglia:alto", 104, function()
    if phase == "" then return end
    local t = V.clock
    if phase == "fine" then ending() return end
    if phase == "titoli" then return end
    local u = V.t - since
    local bx, by, bz, turned = core.body_spot(id, 0, 1.44, 0.2)
    local cx, cy, cz, yaw = bx or hx, by or hy + 1.44, bz or hz, turned or 0
    local bare = V.t < open or phase == "preso" or phase == "tiene" or phase == "leva"
    local seen = hy > G - 8
    if phase == "buio" or phase == "tiene" or phase == "leva" then
        -- Nothing of the enemy is left on him: only the way it came in.
        seen = false
        cx, cy, cz = hx - math.sin(yaw) * AHEAD, hy + CHEST, hz - math.cos(yaw) * AHEAD
        crack(cx, cy, cz, yaw, u)
    end
    if phase == "intro" then
        -- The whole of it folds into him.
        local k = math.clamp(u / 4.5, 0, 1)
        if k < 1 then
            for n = 0, 119 do
                local q = n * 2.39996 + t * (0.5 + 3 * k)
                local h = (n % 12 - 5.5) * 3.2 * (1 - k)
                local r = (5 + n % 7 * 3.4) * (1 - k) + 0.4
                flesh(hx + math.cos(q) * r, hy + 1.4 + h + 8 * (1 - k), hz + 12 * (1 - k) + math.sin(q) * r, 0.4 + 2.4 * (1 - k), n)
            end
        end
        if u > 4 and u < 5.2 then fx("ring", hx, hy + 1, hz, 14, 214, 130, 255, 255, (u - 4) / 1.2) end
    end
    if seen then
        local pulse = 0.5 + 0.5 * math.sin(t * (if bare then 9 else 3))
        fx("glow", cx, cy, cz, if bare then 0.9 + 0.25 * pulse else 0.4, 255, 200, 90, if bare then 230 else 150, 0.2)
        core.render.box(cx, cy, cz, 0.2, 0.2, 0.2, 255, 214, 110, 255)
        -- Slices of him that are somewhere else, and more of the enemy the less he has left.
        local rest = D.whole()              -- the fold leaves them out
        for n = 0, if rest > 0 then 5 + lost * 2 else -1 do
            local q = n * 2.4 + yaw
            local slip = math.sin(t * 1.3 + n * 1.9)
            local h = 0.4 + (n * 0.37) % 1.7
            local r = 0.32 + 0.12 * slip
            local s = (if phase == "ultimo" or phase == "stordito" then 0.22 else 0.11 + 0.010 * lost) * rest
            if slip > -0.4 then flesh(hx + math.cos(q) * r + math.sin(yaw) * 0.12, hy + h, hz + math.sin(q) * r, s * (0.7 + 0.3 * slip), n) end
        end
        if (phase == "ultimo" or phase == "stordito") and rest > 0 then
            -- Four of the fingers, out of his back.
            for f = 0, 3 do
                for i = 1, 8 do
                    local r = i * 0.34
                    local bend = math.sin(t * 2 + f + i * 0.4) * 0.12
                    flesh(hx + math.sin(yaw) * r * 0.55 + (f - 1.5) * r * 0.42 * math.cos(yaw), hy + 1.5 + r * 0.95 + bend - (if i > 5 then (i - 5) * 0.5 else 0), hz + math.cos(yaw) * r * 0.55 - (f - 1.5) * r * 0.42 * math.sin(yaw), (0.32 - 0.022 * i) * rest, i + f)
                end
            end
        end
    end
    local ache = t - hurt
    if ache < 0.35 then
        if hurt_k > 0 then
            fx("sparks", cx, cy, cz, 2.4, 255, 206, 100, 255, ache / 0.35)
            fx("glow", cx, cy, cz, 2.2, 255, 206, 100, 255 * (1 - ache / 0.35) // 1, ache / 0.35)
        else
            fx("sparks", cx, cy, cz, 1.1, 200, 214, 240, 255, ache / 0.35)
            fx("ring", cx, cy, cz, 1.2, 190, 170, 240, 255, ache / 0.35)
        end
    end
    for _, l in aims do strip(l) end
    for _, f in fakes do
        -- The false ones have no core: a hole where it would be.
        local x, y, z = core.body_spot(f, 0, 1.44, 0.2)
        if x then core.render.box(x, y, z, 0.24, 0.24, 0.24, 14, 8, 24, 255) end
    end
    for _, p in puffs do
        local k = (t - p.t) / 0.7
        for n = 0, 13 do
            local q = n * 2.4
            flesh(p.x + math.cos(q) * k * 1.8, G + 0.3 + n % 5 * 0.4 + k, p.z + math.sin(q) * k * 1.8, 0.34 * (1 - k), n)
        end
        fx("ring", p.x, G + 1, p.z, 2, 190, 120, 255, 255, k)
    end
    for _, d in doors do
        local k = math.clamp((t - d.t) / 0.2, 0, 1) * math.clamp((1.5 - (t - d.t)) / 0.3, 0, 1)
        local r, g, b = 255, 150, 40
        if d.k == 2 then r, g, b = 70, 160, 255 end
        local ex, _, ez = core.render.eye()
        local face = if ex and ez then math.atan2(ez - d.z, ex - d.x) + math.pi / 2 else 0
        for n = 0, 25 do
            local a = n / 26 * 2 * math.pi
            core.render.box(d.x + math.cos(face) * math.cos(a) * 0.95 * k, d.y + 1.2 + math.sin(a) * 1.3 * k, d.z + math.sin(face) * math.cos(a) * 0.95 * k, 0.2, 0.2, 0.2, r, g, b, 255)
        end
        fx("vortex", d.x, d.y + 1.2, d.z, 1.0 * k, r, g, b, 220, 0.5)
        fx("ring", d.x, d.y + 0.08, d.z, 2.6, r, g, b, 255, (t - d.t) % 0.7 / 0.7)
    end
    for _, b in bombs do
        local k = (V.t - b.born) / math.max(0.1, b.t - b.born)
        if k < 1 then
            local f = math.min(1, k * 1.35)
            local x, z = b.fx + (b.x - b.fx) * f, b.fz + (b.z - b.fz) * f
            local y = G + 0.3 + math.sin(f * math.pi) * 5 + (1 - f) * 1.4
            put("bomba_held", x, y, z, t * 6, nil, nil, 1.5)
            fx("sparks", x, y + 0.6, z, 0.5, 255, 190, 80, 255, t * 3 % 1)
        else
            local v = math.clamp((V.t - b.t) / 0.7, 0, 1)
            fx("flame", b.x, G + 0.8, b.z, 3, 255, 160, 60, 255 * (1 - v) // 1, v)
            fx("smoke", b.x, G + 1 + v * 2, b.z, 3, 70, 64, 76, 200 * (1 - v) // 1, v)
            fx("sparks", b.x, G + 1, b.z, 4, 255, 190, 90, 255, v)
        end
    end
    local q = scythe
    if q then
        local y = floor(q[2], q[3])
        if V.t < q[1] then
            local k = math.clamp(1 - (q[1] - V.t) / 1.15, 0, 1)
            for r = 1.6, 7.0, 1.3 do around(q[2], y, q[3], r, k, 0.06, 255, 50, 36) end
        else
            local v = (V.t - q[1]) / 0.6
            for n = 0, 30 do
                local a = n * 0.12 + v * 9
                core.render.box(q[2] + math.cos(a) * 6.4, y + 0.35, q[3] + math.sin(a) * 6.4, 0.5, 0.08, 0.5, 200, 226, 255, 255 * (1 - v) * n / 30 // 1)
            end
            fx("ring", q[2], y + 0.3, q[3], 7.4, 200, 226, 255, 255, v)
        end
    end
    local k = hook
    if k then
        local v = t - k[1]
        local far = k[6] * (if v < 0.18 then v / 0.18 else math.clamp(1 - (v - 0.3) / 0.5, 0, 1))
        local ax, ay, az = core.mob_hand(id)
        chain(ax or k[2], if ax then ay else G + 1.4, if ax then az else k[3], k[2] + k[4] * far, G + 1.1, k[3] + k[5] * far, 0.1, 190, 196, 214)
        core.render.box(k[2] + k[4] * far, G + 1.1, k[3] + k[5] * far, 0.4, 0.4, 0.4, 230, 90, 70, 255)
    end
    if arm then sweeps(arm) end
    if where > 0 and (phase == "mondo" or phase == "preso") then allies(where) end
    if phase == "preso" then fx("ring", hx, hy + 0.1, hz, 2.4, 255, 206, 100, 255, t % 0.8 / 0.8) end
    if phase == "torna" or phase == "cade" then
        -- The world it was fought in comes apart round one.
        local ex, ey, ez = core.render.eye()
        local w = math.clamp(u / (if phase == "cade" then 1.5 else 3.2), 0, 1)
        if ex and ey and ez then
            for n = 0, 69 do
                local a = n * 0.7
                local r = 26 - 18 * w - n % 5 * 1.5
                flesh(ex + math.cos(a) * r, ey - 9 + (n % 10) * 2.6 * w + 4 * w, ez + math.sin(a) * r, 1 + 2.2 * w, n)
            end
        end
    end
    if phase == "ultimo" or phase == "stordito" or phase == "buio" then D.draw(id, hx, hy, hz) end
    if (phase == "ultimo" or phase == "stordito") and not D.done() then A.draw(hx, hy, hz, phase == "stordito", D.pull()) end
    if phase == "tiene" or phase == "leva" then
        -- It rises between them; and they come up to it, each from their own side.
        local come = if phase == "tiene" then math.clamp((u - 0.4) / 3.6, 0, 1) else 1
        veil(if phase == "tiene" then 1 - math.clamp(u / 2.5, 0, 1) else 0)
        local ago = t - hit_beat
        local cut = good and ago < 0.8
        local far = 2.3 + 6 * (1 - come)
        if come < 1 then
            person("lisandra", hx - far, G, hz + 0.6, -math.pi / 2, "walk", "angry", "plain", t % 1.1)
            person("tobia", hx + far, G, hz + 0.6, math.pi / 2, "walk", "plain", "plain", t % 1.1)
        else
            person("lisandra", hx - far, G, hz + 0.6, -math.pi / 2, if cut then "miete" else "miete_carica", "angry", "plain", if cut then ago else t % 0.8)
            person("tobia", hx + far, G, hz + 0.6, math.pi / 2, if cut then "bocca_regge" else "idle", if cut then "angry" else "plain", if cut then "open" else "plain", t % 2)
        end
        if phase == "tiene" and V.t > beat - 2.2 then
            local left = (beat - V.t) % BEAT
            local r = 0.35 + left * 1.1
            local near = left < 0.5 or left > BEAT - 0.5
            for n = 0, 27 do
                local a = n / 28 * 2 * math.pi
                core.render.box(cx + math.cos(a) * r, cy + math.sin(a) * r, cz - 0.3, 0.09, 0.09, 0.09, 255, if near then 230 else 150, if near then 120 else 220, 255)
            end
        end
        if cut then
            fx("ring", cx, cy, cz, 5, 255, 214, 120, 255, ago / 0.8)
            fx("sparks", cx, cy, cz, 5, 255, 214, 120, 255, ago / 0.8)
        end
        if phase == "leva" then
            lever(0)
            fx("ring", LEVER[1], G + 0.1, LEVER[2], 2.6, 110, 200, 255, 220, t % 1)
            fx("glow", LEVER[1] - 0.8, G + 2, LEVER[2], 0.9, 255, 110, 90, 200, 0.2)
        end
    end
end)

local DO: { [string]: string } = {
    spada = "Tre colpi in fila: togliti dalla linea rossa",
    falce = "La falce gira rasoterra: SALTA",
    arpione = "L'arpione: esci dalla linea rossa",
    bombe = "Bombe: corri via dai cerchi",
    copie = "Tre di lui: non restare nel mezzo",
    portali = "È sparito: guarda dove si apre il portale blu, e allontanati",
    raggio = "Spara dove sei: spostati di lato",
    salto = "È in aria: via dal cerchio",
    torri = "Torri dal pavimento: corri via dai cerchi",
}
function S.hint(): string
    if phase == "duello" or phase == "ultimo" or phase == "mondo" then
        if V.t < open and phase ~= "mondo" then return "Il petto è scoperto: colpisci!" end
        if move == "braccio" then return if high then "Il braccio passa alto: ACCOVACCIATI" else "Il braccio passa basso: SALTA" end
        if move ~= "" then return DO[move] or "" end
        if phase == "mondo" then return "Fallo sbagliare: chi ti aiuta lo afferra" end
        return "Si para. Aspetta un suo colpo: dopo, il petto resta scoperto"
    elseif phase == "stordito" then return D.hint()
    elseif phase == "preso" then return "È bloccato: colpiscilo!"
    elseif phase == "tiene" then return if V.t < beat - BEAT then "Tiene chiusa la crepa con le mani: aspetta il tamburo" else "Colpisci a tempo, quando l'anello si chiude sul petto"
    elseif phase == "leva" then return "Tasto destro vicino alla leva: abbassala"
    elseif phase == "fine" and V.t - since > 1.5 then
        -- The lever is behind everything there is to see.
        local px, _, pz = core.player_pos(1)
        local lx, _, lz = core.player_look(1)
        if px and lx then
            local dx, dz = 0.5 - px, -47 - pz
            if lx * dx + lz * dz < 0.5 * math.sqrt(dx * dx + dz * dz) then return "Voltati: guarda il velo" end
        end
    end
    return ""
end
-- Its last notch, in pieces: what is left of its guard, and the tools it still has.
core.hud.pass("soglia:alto", 93, function()
    if phase == "" then return end
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    local u = V.t - since
    if phase == "titoli" then
        core.hud.rect(0.5, 0.5, 4, 1.2, 6, 3, 12, 255)
        for n = 1, 60 do
            local k = (n * 0.618) % 1
            core.hud.rect((n * 0.377) % 1, k, 0.0016, 0.0024, 220, 210, 255, (70 + 60 * math.sin(V.clock * 1.5 + n)) // 1)
        end
        local top = 1.05 - u / (CAST - 3) * 2.35
        local function row(a: string, b: string, gap: number, size: number)
            top += gap
            if top < -0.05 or top > 1.05 then return end
            local lit = 255 * math.clamp(math.min(top, 1 - top) * 9, 0, 1) // 1
            if b == "" then core.hud.text(0.5, top, tr(a), size, 1, 255, 214, 120, lit)
            else
                core.hud.text(0.49, top, tr(a), size, 2, 186, 176, 214, lit)
                core.hud.text(0.51, top, tr(b), size, 0, 244, 240, 252, lit)
            end
        end
        row("CUBES & PORTALS", "", 0, 0.06)
        for k, q in PEOPLE do row(q[1], q[2], if k == 1 then 0.16 else 0.075, 0.027) end
        row(string.gsub(tr("E {} anime tornate a posto"), "{}", tostring(V.souls)), "", 0.18, 0.03)
        row("La storia finisce qui. Quasi.", "", 0.09, 0.03)
        row("Grazie per aver giocato", "", 0.16, 0.042)
        if u > CAST - 1.2 then core.hud.rect(0.5, 0.5, 4, 1.2, 6, 3, 12, 255 * math.clamp(u - CAST + 1.2, 0, 1) // 1) end
        return
    end
    if phase == "fine" then
        if u < 0.6 then core.hud.rect(0.5, 0.5, 4, 1.2, 255, 250, 236, 255 * (1 - u / 0.6) // 1) end
        if u > ENDS - 1.6 then core.hud.rect(0.5, 0.5, 4, 1.2, 6, 3, 12, 255 * math.clamp((u - ENDS + 1.6) / 1.2, 0, 1) // 1) end
        return
    end
    if phase == "cade" then core.hud.rect(0.5, 0.5, 4, 1.2, 10, 4, 22, 255 * math.clamp((u - 0.7) / 0.7, 0, 1) // 1) end
    if phase == "torna" then core.hud.rect(0.5, 0.5, 4, 1.2, 10, 4, 22, 255 * math.clamp((u - 2.4) / 0.7, 0, 1) // 1) end
    if phase == "ultimo" or phase == "stordito" or phase == "buio" then D.hud() end
    if phase == "tiene" or phase == "leva" then
        for k = 1, BEATS do
            local on = k <= beats
            core.hud.rect(0.5 + (k - (BEATS + 1) / 2) * 0.04 * wide, 0.135, 0.034, 0.012, if on then 60 else 255, if on then 40 else 206, if on then 80 else 100, 245)
        end
    elseif phase == "preso" then
        for k = 1, TAKES do if k > took then core.hud.rect(0.5 + (k - (TAKES + 1) / 2) * 0.05 * wide, 0.083, 0.044, 0.010, 255, 214, 110, 250) end end
    elseif phase == "duello" or phase == "ultimo" then
        local f = math.clamp(guard / math.max(whole, 1), 0, 1)
        core.hud.rect(0.5, 0.083, 0.364, 0.012, 10, 6, 18, 190)
        core.hud.rect(0.5 - 0.18 * (1 - f) * wide, 0.083, 0.36 * f, 0.007, if V.t < open then 255 else 170, if V.t < open then 206 else 96, if V.t < open then 100 else 250, 245)
        for k = 1, if phase == "duello" then 7 else 0 do core.hud.rect(0.5 + (k - 4) * 0.022 * wide, 0.130, 0.013, 0.013, if k > lost then 220 else 60, if k > lost then 90 else 50, if k > lost then 80 else 70, 235) end
    end
    local ago = V.clock - gone_t
    if ago < 3 and NAME[gone_name] then
        local a = 255 * math.clamp(3 - ago, 0, 1) // 1
        core.hud.text(0.5, 0.26, NAME[gone_name], 0.05, 1, 255, 226, 160, a)
    end
end)
return S
