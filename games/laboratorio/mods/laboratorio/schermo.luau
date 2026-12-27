--!strict
-- A player's machine: what is written on the screen, the hands (guns, portals,
-- rope, torch, frost, a held right button), Dado in pieces, and how light each
-- room is. l'Ospite is drawn by mostro.luau, which puts its own words in C.on.
local C = {}
C.on = {} :: { [string]: (w: { string }, n: { number }) -> () }
C.clock = 0.0
C.dark = 0.0                     -- 0..1: the lamps are out (mostro.luau)
C.shake = 0.0
C.flutter = 0.0                  -- 0..1: how much the lamps are failing (visita.luau)
C.alarm = 0.0                    -- seconds of it left
local L = require("./layout")
local tr = core.hud.tr or function(t: string): string return t end

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local fn = C.on[w[1]]
    if fn == nil then return end
    local n: { number } = {}
    for i, v in w do n[i] = tonumber(v) or 0 end
    fn(w, n)
end)

-- Pictures a file wants once, by name: after the world's table is in.
local ids: { [string]: number } = {}
function C.model(name: string): number
    local id = ids[name]
    if id == nil or id == 0 then
        id = core.model_id(name) or 0
        ids[name] = id
    end
    return id
end

local note, note_left, said, said_left = "", 0.0, "", 0.0
local hurt, shells, bullets, empty, bar, mending, pieces, wait_frost = 0.0, -1, 0, 0.0, -1.0, false, 0, 0.0
local got, got_left = "", 0.0
C.on.avviso = function(w) note, note_left = tr(w[2]), math.max(4.5, 2 + #w[2] * 0.06) end
C.on.dado = function(w) said, said_left = tr(w[2]), 3 + #w[2] * 0.03 end
-- The place Dado means: a mark on it, and which way to turn when it is not in sight.
local mark: { number }? = nil
C.on.segna = function(w, n)
    if w[4] == nil then
        mark = nil
        return
    end
    local m = mark
    -- One that moves is followed; another place altogether is gone to at once.
    if m and (m[4] - n[2]) ^ 2 + (m[5] - n[3]) ^ 2 + (m[6] - n[4]) ^ 2 < 9 then m[4], m[5], m[6], m[7] = n[2], n[3], n[4], 0
    else mark = { n[2], n[3], n[4], n[2], n[3], n[4], 0 } end
end
C.on.colpito = function() hurt = 1; C.shake = math.max(C.shake, 0.5) end
C.on.allarme = function(_, n) C.alarm = n[2] end
C.on.scossa = function(_, n) C.shake = math.max(C.shake, n[2]) end
C.on.colpi = function(_, n) shells, bullets = n[2], n[3] end
C.on.vuoto = function() empty = 1 end
C.on.sparo = function(w: { string })
    core.arms_clip(`fire_{w[2]}`)
    local x, y, z = core.player_pos(1)
    if x then core.play_sound(if w[2] == "shotgun" then "laboratorio:sparo_f" elseif w[2] == "chaingun" then "laboratorio:sparo_m" else "laboratorio:sparo_p", x, y + 1, z) end
end
C.on.barra = function(_, n) bar = n[2] end
local fitting = false                    -- not mended: his arm put on
C.on.ripara = function(_, n) mending, fitting = n[2] > 0, n[2] > 1 end
C.on.pezzo = function(_, n) pieces = n[2] end
C.on.attesa = function(_, n) wait_frost = n[2] end
C.on.fizzle = function() note, note_left = tr("Un portale sta solo sul bianco."), 1.6 end
local GOT: { [string]: string } = { shells = "Cartucce", bullets = "Proiettili", medkit = "Kit medico", chaingun = "Mitragliatrice" }
C.on.preso = function(w) got, got_left = tr(GOT[w[2]] or w[2]), 1.6 end

-- ------------------------------------------------------------------ the hands
-- What each tool does with which button: written while it is new in the hand,
-- and all the while in the workshop.
local HOW: { [string]: string } = {
    ["lab:portal_gun"] = "Sinistro: portale blu. Destro: portale arancione.",
    ["lab:pistol"] = "Sinistro: spara.", ["lab:shotgun"] = "Sinistro: spara.", ["lab:chaingun"] = "Sinistro: spara.",
    ["lab:rope_gun"] = "Destro: aggancia. Maiusc: sali. Ctrl: scendi. Spazio: lascia con un salto.",
    ["lab:torch"] = "Puntala: fa luce. Destro: un lampo.", ["lab:frost"] = "Destro: gela quello che hai attorno.",
}
local hand, hand_left = "", 0.0
-- A tool's right button is also the button that presses things: what is there
-- to be pressed, under the crosshair and within reach, comes first.
local PRESSED = { "banco_", "tasto", "pulsante", "valve_", "nastro", "leva_", "lavagna", "serratura_", "presa", "generator" }
local function pressing(): boolean
    local x, y, z = core.player_pos(1)
    local dx, dy, dz = core.player_look(1)
    if x == nil or dx == nil then return false end
    local a, b, c = core.raycast(x, y + 1.5, z, dx, dy, dz, 5)
    if a == nil then return false end
    local name = string.match(core.node_name(core.get_block(a, b, c)), "^[%w_]+:(.*)$")
    if name == nil then return false end
    for _, w in PRESSED do if string.sub(name, 1, #w) == w then return true end end
    return false
end
-- Dado, when there is time to talk: he is asked with the same button.
local dado_id = 0
C.on.dado_qui = function(_, n) dado_id = math.floor(n[2]) end
local function at_dado(): boolean
    if dado_id == 0 then return false end
    local x, y, z = core.player_pos(1)
    local dx, dy, dz = core.player_look(1)
    local mx, my, mz = core.mob_pos(dado_id)
    if x == nil or dx == nil or mx == nil then return false end
    local vx, vy, vz = mx - x, my + 0.8 - y - 1.5, mz - z
    local l = math.max(math.sqrt(vx * vx + vy * vy + vz * vz), 0.1)
    return l < 4.5 and (vx * dx + vy * dy + vz * dz) / l > 0.95
end
local mine = false                       -- the right button, held on Dado
C.free = function(_: string): boolean return false end :: (action: string) -> boolean   -- somebody else's click (the kart, the grab)
core.event.on("core:input", function(ev)
    local a = ev.action :: string
    -- Mending Dado comes before the rope: it may be in hand just then.
    if not (mending and a == "mouse_right") and C.free(a) then
        ev.cancel = true
        return
    end
    if a == "mouse_right_up" and mine then
        mine = false
        core.net.send(0, "tiene 0")
    elseif a == "mouse_right" and mending then
        ev.cancel = true
        mine = true
        core.net.send(0, "tiene 1")
        return
    end
    if a == "mouse_right" and pressing() then return end
    if a == "mouse_right" and at_dado() then
        ev.cancel = true
        core.net.send(0, "parla")
        return
    end
    local held = core.held_item(1)
    if held == "lab:portal_gun" and (a == "mouse_left" or a == "mouse_right") then
        ev.cancel = true
        core.net.send(0, if a == "mouse_left" then "sinistro" else "destro")
    elseif held == "lab:shotgun" or held == "lab:pistol" or held == "lab:chaingun" then
        if a == "mouse_left" then
            ev.cancel = true
            core.net.send(0, "fuoco 1")
        elseif a == "mouse_left_up" then core.net.send(0, "fuoco 0") end
    elseif held == "lab:rope_gun" and (a == "mouse_left" or a == "mouse_right") then
        ev.cancel = true
        core.rope(a == "mouse_right")
    elseif held == "lab:torch" and a == "mouse_right" then
        ev.cancel = true
        core.net.send(0, "torcia")
    elseif held == "lab:frost" and a == "mouse_right" then
        ev.cancel = true
        core.net.send(0, "gelo")
    end
end)

-- ------------------------------------------------------------------ the light
-- A room's least light, reached little by little.
local glow = { 0.3, 0.3, 0.34 }
local function wanted(): (number, number, number)
    local x, y, z = core.player_pos(1)
    if x == nil then return 0.4, 0.4, 0.44 end
    local r, g, b = 0.54, 0.53, 0.56
    if z > 47 and z < 74 then r, g, b = 0.56, 0.54, 0.54
    elseif z >= 74 and z < 90 then r, g, b = 0.47, 0.43, 0.42
    elseif z >= 90 and z < 138 then
        r, g, b = 0.47, 0.47, 0.55
        if y < 18 then r, g, b = 0.46, 0.33, 0.33 end
    elseif z >= 138 then r, g, b = 0.60, 0.54, 0.70 end
    if x > 16 and z > 65 and z < 72 then 
        r, g, b = 0.05, 0.05, 0.07
        if hand == "lab:torch" then r, g, b = 0.10, 0.10, 0.11 end
    end
    if C.alarm > 0 and z >= 88 and z < 138 then
        local beat = math.max(0, math.sin(C.clock * 4.2))
        return 0.16 + 0.62 * beat, 0.07 + 0.05 * beat, 0.08 + 0.05 * beat
    end
    local k = (1 - 0.75 * C.flutter) * if z >= 138 then 1 else 1 - 0.86 * C.dark      -- outside there are other lamps
    return r * k, g * k, b * k
end

local rims: { [string]: { any } } = {}
C.on.bordo = function(w, n) rims[`{w[2]} {w[3]}`] = (if w[4] then { n[4], n[5], n[6], n[7], n[8], w[3] } else nil) :: any end
local BEAM = 0.3                         -- the torch's, from its middle to its edge
local beaming = false
local cones: { { number } } = {}
C.on.torcia = function(_, n) table.insert(cones, { n[2], n[3], n[4], n[5], n[6], n[7], 0 }) end
local cold: { { number } } = {}
C.on.gelo = function(_, n) table.insert(cold, { n[2], n[3], n[4], 0 }) end
local sparks: { { number } } = {}
function C.spark(x: number, y: number, z: number, size: number?) table.insert(sparks, { x, y, z, 0, size or 0.8 }) end
-- A shot of Dado's, and what the frost holds.
local bolts: { { number } } = {}
C.on.saetta = function(_, n)
    table.insert(bolts, { n[2], n[3], n[4], n[5], n[6], n[7], 0 })
    C.spark(n[5], n[6], n[7], 0.9)
end
local ice: { { number } } = {}
C.on.ghiaccio = function(_, n) table.insert(ice, { n[2], n[3], n[4], 0, n[5] }) end
C.on.scintille = function(_, n) C.spark(n[2], n[3], n[4]) end
-- Dado in two places.
local parts: { number }? = nil
C.on.giu = function(_, n)
    local p = parts
    local x, y, z = n[6], n[7], n[8]
    -- body and its turn, head, who carries it, how far mended; then the head as it is seen, and how much it has rolled
    parts = { n[2], n[3], n[4], n[5], x, y, z, n[9], n[10], if p then p[10] else x, if p then p[11] else y, if p then p[12] else z, if p then p[13] else 0, n[11] or 0 }
end
C.on.su = function() parts = nil end

local function ages(list: { { number } }, at: number, dt: number, most: number)
    for i = #list, 1, -1 do
        list[i][at] += dt
        if list[i][at] > most then table.remove(list, i) end
    end
end
core.event.on("core:tick", function(ev)
    local dt = ev.dt :: number
    C.clock += dt
    C.alarm -= dt
    note_left -= dt; said_left -= dt; got_left -= dt; empty -= dt; wait_frost -= dt
    hurt = math.max(0, hurt - dt * 1.8)
    C.shake = math.max(0, C.shake - dt * 1.3)
    local m = mark
    if m then
        local k = math.min(1, dt * 7)
        for i = 1, 3 do m[i] += (m[i + 3] - m[i]) * k end
        m[7] += dt
        if m[7] > 1.2 then mark = nil end
    end
    local h = core.held_item(1)
    if h ~= hand then hand, hand_left = h, 7 end
    hand_left -= dt
    ages(cones, 7, dt, 0.8)
    ages(cold, 4, dt, 0.8)
    ages(sparks, 4, dt, 0.6)
    ages(bolts, 7, dt, 0.22)
    ages(ice, 4, dt, 5)
    local r, g, b = wanted()
    local k = math.min(1, dt * 3)
    glow[1] += (r - glow[1]) * k; glow[2] += (g - glow[2]) * k; glow[3] += (b - glow[3]) * k
    core.world_glow(glow[1], glow[2], glow[3])
    local p = parts
    if p then
        local q = math.min(1, dt * 12)
        local dx, dz = p[5] - p[10], p[7] - p[12]
        p[13] += math.sqrt(dx * dx + dz * dz) * q * 3
        p[10] += dx * q; p[11] += (p[6] - p[11]) * q; p[12] += dz * q
    end
end)

core.render.pass("laboratorio:mani", 100, function()
    for _, v in rims do
        local x, y, z, axis, sign = v[1] :: number, v[2] :: number, v[3] :: number, v[4] :: number, v[5] :: number
        local r, g, b = 255, 140, 20
        if v[6] == "blue" then r, g, b = 40, 130, 255 end
        local t, hw, hh = 0.08, 0.5, 1.0
        local ax, az = if axis == 0 then 1 else 0, if axis == 0 then 0 else 1
        local px, pz = x + az * sign * 0.42, z + ax * sign * 0.42
        for _, s in { -1, 1 } do
            core.render.box(px + ax * hw * s, y, pz + az * hw * s, t, 2 * hh + t, t, r, g, b, 255)
            core.render.box(px, y + hh * s, pz, t + ax, t, t + az, r, g, b, 255)
        end
    end
    if C.alarm > 0 then
        -- Four red lamps going round on the wall.
        for i = 0, 3 do
            local a = i * math.pi / 2 + math.pi / 4
            local x, z = L.CX + 0.5 + math.cos(a) * 20.5, L.CZ + 0.5 + math.sin(a) * 20.5
            local s = C.clock * 4.2 + i
            core.render.fx("glow", x, 32, z, 2.2, 255, 50, 30, 255, 0.5)
            core.render.fx("streak", x, 32, z, 0.9, 255, 60, 36, 150, 0.5, x + math.cos(s) * 13, 29, z + math.sin(s) * 13)
        end
    end
    for _, c in cones do
        local a = 1 - c[7] / 0.8
        core.render.fx("cone", c[1] + c[4] * 0.6, c[2] + c[5] * 0.6 - 0.2, c[3] + c[6] * 0.6, 22 * math.tan(BEAM), 255, 240, 200, math.floor(230 * a), 0,
            c[1] + c[4] * 22, c[2] + c[5] * 22, c[3] + c[6] * 22)
    end
    for _, f in cold do
        local k = f[4] / 0.8
        core.render.fx("ring", f[1], f[2] + 0.3, f[3], 1 + 13 * k, 150, 215, 255, 255, k)
        core.render.fx("glow", f[1], f[2] + 0.8, f[3], 3 + 5 * k, 150, 215, 255, math.floor(120 * (1 - k)), k)
    end
    for _, b in bolts do
        local k = b[7] / 0.22
        local q = math.max(0, k * 1.4 - 0.4)          -- its tail leaves the arm after its head has landed
        local ax, ay, az = b[1] + (b[4] - b[1]) * q, b[2] + (b[5] - b[2]) * q, b[3] + (b[6] - b[3]) * q
        core.render.fx("streak", ax, ay, az, 0.16 * (1 - k * 0.6), 127, 233, 255, math.floor(255 * (1 - k * 0.7)), 0.5, b[4], b[5], b[6])
        core.render.fx("glow", b[1], b[2], b[3], 0.9 * (1 - k), 160, 240, 255, 230, 0.5)
        core.render.fx("glow", b[4], b[5], b[6], 1.1 * (1 - k), 160, 240, 255, 230, 0.5)
    end
    for _, i in ice do core.render.fx("frost", i[1], i[2], i[3], 1.1, 160, 220, 255, 255, 0.4) end
    for _, s in sparks do
        core.render.fx("sparks", s[1], s[2], s[3], s[5], 255, 220, 140, 255, s[4] / 0.6)
        core.render.fx("glow", s[1], s[2], s[3], s[5] * 0.7, 255, 220, 140, math.floor(200 * (1 - s[4] / 0.6)), s[4] / 0.6)
    end
    local m = mark
    if m then
        local x, y, z = core.player_pos(1)
        local far = if x then math.sqrt((m[1] - x) ^ 2 + (m[2] - y) ^ 2 + (m[3] - z) ^ 2) else 10
        local s = 0.55 + far * 0.035
        local k = C.clock * 0.9 % 1
        core.render.fx("ring", m[1], m[2], m[3], s * (2.4 - 1.5 * k), 127, 233, 255, math.floor(255 * k), 0.5)
        core.render.fx("glow", m[1], m[2], m[3], s * 0.8, 127, 233, 255, 120, 0.5)
        -- An arrow over it, pointing down.
        local up = m[2] + s * 1.5 + 0.25 * math.abs(math.sin(C.clock * 3))
        for i = 0, 3 do core.render.box(m[1], up + i * s * 0.2, m[3], s * 0.22 * (i + 0.6), s * 0.18, s * 0.22 * (i + 0.6), 127, 233, 255, 255) end
    end
    if hand == "lab:torch" then
        -- Its light on what is there, in the air from the hand to it, and the
        -- spot where it lands.
        local x, y, z = core.player_pos(1)
        local dx, dy, dz = core.player_look(1)
        if x and dx then
            local ey = y + 1.6
            local a, _, _, d = core.raycast(x, ey, z, dx, dy, dz, 24)
            local far = if a then d else 24
            local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.05)
            -- The lamp's end of the thing in the hand: right, below and ahead of the eye.
            local hx, hy, hz = x + dx * 0.75 - dz / flat * 0.3, ey + dy * 0.75 - 0.24, z + dz * 0.75 + dx / flat * 0.3
            local tx, ty, tz = x + dx * far, ey + dy * far, z + dz * far
            core.light_beam(x, ey, z, dx, dy, dz, 30, BEAM, 255, 236, 190)
            beaming = true
            core.render.fx("cone", hx, hy, hz, far * math.tan(BEAM), 255, 236, 190, 120, 0, tx, ty, tz)
            core.render.fx("glow", hx, hy, hz, 0.16, 255, 244, 214, 150, 0)
            if a then
                core.render.fx("glow", x + dx * (d - 0.15), ey + dy * (d - 0.15), z + dz * (d - 0.15), 0.3 + d * 0.16, 255, 236, 190, math.floor(90 / (1 + d * 0.06)), 0.5)
            end
        end
    elseif beaming then
        beaming = false
        core.light_beam(0, 0, 0, 0, 0, 1, 0, BEAM, 0, 0, 0)
    end
    if hand == "lab:rope_gun" then
        local x, _, z = core.player_pos(1)
        if x and x > 11 and x < 23 and z > 47 and z < 56 then
            local k = C.clock * 0.7 % 1
            core.render.fx("ring", L.BEAM[1] + 0.5, L.BEAM[2] - 0.1, L.BEAM[3] + 0.5, 0.6 + 2 * (1 - k), 255, 206, 96, math.floor(255 * k), 0.5)
            core.render.fx("glow", L.BEAM[1] + 0.5, L.BEAM[2] - 0.1, L.BEAM[3] + 0.5, 1.8, 255, 206, 96, 120, 0.5)
        elseif x and z > 75 and z < 89 then
            local k = C.clock * 0.7 % 1
            core.render.fx("ring", L.HOOK[1] + 0.5, L.HOOK[2] - 0.1, L.HOOK[3] + 0.5, 0.6 + 2 * (1 - k), 255, 206, 96, math.floor(255 * k), 0.5)
            core.render.fx("glow", L.HOOK[1] + 0.5, L.HOOK[2] - 0.1, L.HOOK[3] + 0.5, 1.8, 255, 206, 96, 120, 0.5)
        end
    end
    local p = parts
    if p then
        core.render.model(C.model(if p[14] > 0 then "laboratorio:dado_corpo_armato" else "laboratorio:dado_corpo"), p[1], p[2], p[3], p[4], 1)
        if p[8] == 0 then
            core.render.model(C.model("laboratorio:dado_testa"), p[10], p[11] + 0.05, p[12], p[13] * 0.4, 1, 0, p[13])
            core.render.fx("glow", p[10], p[11] + 0.4, p[12], 0.9 + 0.2 * math.sin(C.clock * 4), 127, 233, 255, 120, 0.5)
        else
            local x, y, z, yaw = core.body_spot(p[8], 0, 1.05, -0.55)
            if x then core.render.model(C.model("laboratorio:dado_testa"), x, y - 0.2, z, (yaw or 0) + math.pi, 0.9) end
        end
        -- Where it wants to go back to.
        for k = 0, 3 do core.render.fx("glow", p[1], p[2] + 0.5 + k * 0.6 + (C.clock % 1) * 0.6, p[3], 0.22, 127, 233, 255, 130, 0.5) end
    end
end)

-- Text with its shadow, middle at x.
function C.text(x: number, y: number, t: string, size: number, r: number, g: number, b: number, a: number)
    core.hud.text(x + 0.0012, y + 0.002, t, size, 1, 0, 0, 0, math.floor(a * 0.7))
    core.hud.text(x, y, t, size, 1, r, g, b, math.floor(a))
end
core.hud.pass("laboratorio:schermo", 100, function()
    if hurt > 0 then
        for _, e in { { 0.5, 0.0, 4, 0.16 }, { 0.5, 1.0, 4, 0.16 } } do core.hud.rect(e[1], e[2], e[3], e[4], 200, 30, 24, math.floor(130 * hurt)) end
    end
    if not core.engine_hud_on() then return end
    core.hud.zoom(0.5, 0.15, core.hud.scale())
    if note_left > 0 then C.text(0.5, 0.15, note, 0.03, 245, 238, 214, 255 * math.min(1, note_left * 2)) end
    core.hud.zoom(0.5, 0.62, core.hud.scale())
    if got_left > 0 then C.text(0.5, 0.58, got, 0.026, 200, 235, 200, 255 * math.min(1, got_left * 2)) end
    if empty > 0 then C.text(0.5, 0.61, tr("Vuoto"), 0.03, 255, 120, 90, 255 * math.min(1, empty * 2)) end
    if wait_frost > 0 then C.text(0.5, 0.61, tr("Il gelo si ricarica"), 0.024, 150, 210, 255, 220) end
    if mending then
        C.text(0.5, 0.56, tr(if fitting then "Tieni premuto il destro: monta il braccio di Dado" else "Tieni premuto il destro: ripara Dado"), 0.025, 127, 233, 255, 255)
        if bar >= 0 then
            core.hud.rect(0.5, 0.595, 0.3, 0.018, 12, 16, 22, 210)
            core.hud.rect(0.5 - 0.145 * (1 - bar) / core.hud.aspect(), 0.595, 0.29 * bar, 0.012, 127, 233, 255, 255)
        end
    end
    local m = mark
    if m then
        local x, _, z = core.player_pos(1)
        local dx, _, dz = core.player_look(1)
        if x and dx then
            local ax, az = m[1] - x, m[3] - z
            local turn = math.atan2(dx * az - dz * ax, dx * ax + dz * az)
            if math.abs(turn) > 0.75 and ax * ax + az * az > 4 then
                core.hud.zoom(0.5, 0.5, core.hud.scale())
                C.text(if turn > 0 then 0.64 else 0.36, 0.47, if turn > 0 then ">>" else "<<", 0.05, 127, 233, 255, 170 + 80 * math.sin(C.clock * 6))
            end
        end
    end
    local k = core.hud.scale()
    local over = 1.0                           -- the top of the tool's hint, when it is up
    local held = core.held_item(1)
    local how = HOW[held]
    if how then
        local _, _, z = core.player_pos(1)
        local a = if z and z > 47 and z < 74 then 1 else math.min(1, hand_left)
        core.hud.zoom(0.5, 0.8, k)
        if a > 0 and not mending then
            local y = core.hud.above(0.814) - 0.014
            C.text(0.5, y, tr(how), 0.024, 255, 226, 150, 235 * a)
            over = 0.8 + (y - 0.018 - 0.8) * k
        end
    end
    core.hud.zoom(0.5, 0.62, k)
    if said_left > 0 then
        C.text(0.5, math.min(core.hud.above(0.727), 0.62 + (over - 0.62) / k) - 0.017, `Dado: {said}`, 0.03, 170, 238, 255, 255 * math.min(1, said_left * 2))
    end
    if shells >= 0 and (held == "lab:shotgun" or held == "lab:chaingun") then
        core.hud.zoom(0.9, 0.86, core.hud.scale())
        C.text(0.9, 0.86, if held == "lab:shotgun" then `{math.floor(shells)}` else `{math.floor(bullets)}`, 0.045, 255, 226, 150, 255)
    end
end)
return C
