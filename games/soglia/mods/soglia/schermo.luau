--!strict
-- The battle on a player's machine: the shots, the marks where the enemy's blows
-- will land and what lands there, the names over the portals, the notches
-- and the words. mostra.luau keeps what is known of the battle, and draws the body.
local C = require("./corpo")
local L = require("./layout")
local M = require("./mondi")
local V = require("./mostra")
local A = require("./secca_schermo")
local K = require("./cripta_schermo")
local Q = require("./labo_schermo")
local W = require("./valle_schermo")
local S = require("./isole_schermo")
local Y = require("./cimi_schermo")
local Z = require("./strada_schermo")
local D = require("./ventre_schermo")
local H = require("./alto_schermo")
local F = require("./schegge_schermo")
local NUMBER = require("./numero")
local N = #M.LIST
local G = L.G + 1
type Mark = { kind: string, x: number, z: number, r: number, t: number, born: number, dx: number, dz: number }
type Shot = { x: number, y: number, z: number, fx: number, fy: number, fz: number, t: number, got: number }
local marks: { Mark } = {}
local shots: { Shot } = {}
type Lying = { x: number, z: number, seen: number }
type Thrown = { x: number, y: number, z: number, fx: number, fy: number, fz: number, t: number, secs: number, got: number }
type Broken = { x: number, z: number, t: number }
local lying: { [number]: Lying } = {}       -- the splinters on the ground
local thrown: { Thrown } = {}
local broken: { Broken } = {}
local splinters = 0                         -- and those in hand
local held, cool = false, 0.0
local hit, black, flash = 0.0, 0.0, 0.0
local title, title_t, blow, blow_t = "", 0.0, "", 0.0
local says, says_t = "", 0.0
local volley, turned = -9.0, 0.0
local where = -1
local fell, fell_i = -9.0, 0                -- the last notch taken: when, and in which world
local AFTER = { torre = 3.0, lava = 5.0, scheggia = 0.7, serpente = 0.9, scarica = 0.6, pugno = 1.1, raffica = 0.7 } :: { [string]: number }

core.event.on("core:input", function(ev)
    local a = ev.action :: string
    local hand = core.held_item(1)
    if A.aboard() or Y.third() or Z.drives() then
        held = false
        return
    end
    -- With the gun the left button shoots; with anything else it strikes, as everywhere.
    if a == "mouse_left" and (hand == "soglia:raggio" or W.at_gun()) then
        held = true
        ev.cancel = true
    elseif a == "mouse_left_up" then held = false
    -- Next to the core itself, which is no creature: the blow is told to the server.
    elseif a == "mouse_left" and V.i > 0 and (V.worlds[V.i].bare > 0 or W.near()) then core.net.send(0, "mena")
    -- A bow is drawn with the right one.
    elseif a == "mouse_right" and splinters > 0 and V.i > 0 and hand ~= "archery:bow" then
        core.net.send(0, "lancia")
        ev.cancel = true
    end
end)
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "segno" then
        table.insert(marks, { kind = w[2], x = n(3), z = n(4), r = n(5), t = n(6), born = V.t, dx = n(7), dz = n(8) })
    elseif w[1] == "sparo" then
        table.insert(shots, { x = n(5), y = n(6), z = n(7), fx = n(2), fy = n(3), fz = n(4), t = V.clock, got = n(8) })
    elseif w[1] == "echi" then
        local ids = {}
        for k = 2, #w do table.insert(ids, n(k)) end
        V.echo(ids)
    elseif w[1] == "ecocolpo" then
        local e = V.echoes[n(2)]
        if e then
            e.kind = if w[3] == "-" then "" else w[3]
            e.born, e.at, e.over, e.a, e.way, e.high = V.t, n(4), n(5), n(6), n(7), n(8) == 1
        end
    elseif w[1] == "ecoaperta" then
        local e = V.echoes[n(2)]
        if e then e.open = n(3) end
    elseif w[1] == "ecochiusa" then
        local e = V.echoes[n(2)]
        if e then e.clang = V.clock end
    elseif w[1] == "ecosu" then
        local e = V.echoes[n(2)]
        if e then e.up = n(3) == 1 end
    elseif w[1] == "ecoferita" then
        local e = V.echoes[n(2)]
        if e then e.hurt = V.clock end
    elseif w[1] == "ecorotta" then
        table.insert(broken, { x = n(3), z = n(4), t = V.clock })
        local ids = {}
        for id in V.echoes do if id ~= n(2) then table.insert(ids, id) end end
        V.echo(ids)
    elseif w[1] == "scheggia" then lying[n(2)] = { x = n(3), z = n(4), seen = V.clock }
    elseif w[1] == "raccolta" then lying[n(2)] = nil
    elseif w[1] == "mie" then splinters = n(2)
    elseif w[1] == "lancio" then
        table.insert(thrown, { x = n(5), y = n(6), z = n(7), fx = n(2), fy = n(3), fz = n(4), t = V.clock, secs = n(8), got = n(9) })
    elseif w[1] == "colpo" then blow, blow_t = w[2], 2.4
    elseif w[1] == "scoperto" then blow, blow_t = "Il nocciolo è scoperto!", 2.4
    elseif w[1] == "bordata" then volley = V.clock
    elseif w[1] == "botta" then hit = 1
    elseif w[1] == "nero" then
        black, marks = 1, {}
    elseif w[1] == "dice" then says, says_t = NUMBER.line(w[2], core.hud.tr), 6
    elseif w[1] == "tacca" then
        flash, title, title_t = 1, "Una tacca di meno", 4
        fell, fell_i = V.clock, n(2)
        if n(3) == 0 then title = "L'ultima tacca" end
        marks = {}
    end
end)
core.event.on("core:tick", function(ev)
    local dt = ev.dt
    cool -= dt
    if held and cool <= 0 then
        cool = 0.3
        core.net.send(0, "spara")
    end
    hit, black, flash = math.max(0, hit - dt * 2.5), math.max(0, black - dt * 1.2), math.max(0, flash - dt * 0.7)
    title_t -= dt
    blow_t -= dt
    says_t -= dt
    for k = #marks, 1, -1 do
        local m = marks[k]
        if m.kind == "giro" and V.t >= m.t and turned < m.t then turned, black = m.t, 0.55 end
        if V.t > m.t + (AFTER[m.kind] or 0) then table.remove(marks, k) end
    end
    for k = #shots, 1, -1 do if V.clock - shots[k].t > 0.4 then table.remove(shots, k) end end
    for k = #thrown, 1, -1 do if V.clock - thrown[k].t > thrown[k].secs + 0.5 then table.remove(thrown, k) end end
    for k = #broken, 1, -1 do if V.clock - broken[k].t > 0.9 then table.remove(broken, k) end end
    if held and core.held_item(1) ~= "soglia:raggio" and not W.at_gun() then held = false end
    if V.i ~= where then
        if where >= 0 or V.i > 0 then
            title, title_t = if V.i > 0 then M.LIST[V.i].name elseif V.i < 0 then (if V.apart then F.name() else "Il ventre") else "La soglia", 3
        end
        where, marks, lying = V.i, {}, {}
        V.echo({})
    end
end)

-- ------------------------------------------------ in the world
-- A disc on the ground, of strips: nothing else here lies flat and see-through.
local function disc(x: number, z: number, r: number, red: number, g: number, b: number, a: number, up: number?)
    local rows = math.max(5, math.floor(r * 2.4))
    for k = 0, rows - 1 do
        local dz = ((k + 0.5) / rows * 2 - 1) * r
        core.render.box(x, G + 0.05 + (up or 0), z + dz, 2 * math.sqrt(r * r - dz * dz), 0.02, 2 * r / rows, red, g, b, a)
    end
end
local PLATE = { { 58, 42, 84 }, { 30, 22, 44 }, { 150, 78, 230 } }
local function block(x: number, y: number, z: number, w: number, h: number, d: number, k: number)
    -- What has come down on somebody is not drawn round their eyes.
    local ex, ey, ez = core.render.eye()
    if ex and ey and ez and math.abs(ex - x) < w / 2 + 0.2 and math.abs(ey - y) < h / 2 + 0.2 and math.abs(ez - z) < d / 2 + 0.2 then return end
    -- Nor between somebody and the camera that follows them.
    local far = if Y.third() then 9.5 elseif Z.drives() then 7.5 else 0
    if far > 0 and ex and ez and (ex - x) ^ 2 + (ez - z) ^ 2 < far * far then return end
    local c = PLATE[k]
    core.render.box(x, y, z, w, h, d, c[1], c[2], c[3], 255)
end
local function splinter(x: number, y: number, z: number)
    core.render.box(x, y, z, 0.26, 0.62, 0.26, 150, 78, 230, 255)
    core.render.box(x + 0.12, y - 0.16, z + 0.08, 0.2, 0.34, 0.2, 58, 42, 84, 255)
    core.render.box(x, y + 0.36, z, 0.13, 0.16, 0.13, 240, 200, 255, 255)
end
-- An echo's tentacle: in red where it will pass, then link by link.
local function lash(e: V.Echo)
    local before = V.t < e.at
    local k = math.clamp((V.t - e.born) / math.max(0.1, e.at - e.born), 0, 1)
    local out = if V.t > e.over then math.max(0, 1 - (V.t - e.over) / 0.35) else 1
    local a, reach, h = e.a, 7.0, if e.high then 1.7 else 0.4
    if e.kind == "giro" then
        a += math.clamp((V.t - e.at) / (e.over - e.at), 0, 1) * 2 * math.pi * e.way
        if before then
            -- High, the red hangs at the head: that is what says crouch.
            for r = 2.4, 6.8, 1.45 do
                for i = 0, 23 do
                    local u = (i + 0.5) / 24
                    local q = e.a + u * 2 * math.pi * e.way
                    core.render.box(e.x + math.cos(q) * r, if e.high then G + h else G + 0.06, e.z + math.sin(q) * r, 0.42, 0.03, 0.42, 255, 50, 36, if u <= k then 215 else 85)
                end
            end
            a -= 0.5 * k * e.way
            out = 0.35 + 0.65 * k
        end
    else
        reach, h = 10.0, 0.9
        if before then
            for i = 0, 19 do
                local r = 1.4 + i * 0.45
                for s = -1, 1 do
                    core.render.box(e.x + math.cos(a) * r - math.sin(a) * s * 0.7, G + 0.06, e.z + math.sin(a) * r + math.cos(a) * s * 0.7, 0.38, 0.03, 0.38, 255, 50, 36, if i / 20 <= k then 220 else 95)
                end
            end
            out = 0.2 * k
        else out *= math.clamp((V.t - e.at) / 0.1, 0.2, 1) end
    end
    local links = math.floor(reach / 0.42 * out)
    for i = 3, links do
        local r = i * 0.42
        local q = a - (if before then 0 else e.way * i * 0.012)
        local up = h + (1.5 - h) * math.max(0, 1 - i / 8) + (if before then (1 - k) * 1.4 else 0) + math.sin(i * 0.8 + V.clock * 9) * 0.07
        local w = 0.72 - 0.4 * i / (reach / 0.42)
        block(e.x + math.cos(q) * r, G + up, e.z + math.sin(q) * r, w, w, w, if i == links or i % 5 == 0 then 3 elseif i % 2 == 0 then 1 else 2)
    end
    if e.kind == "affondo" and not before then
        local u = math.clamp((V.t - e.at) / 0.6, 0, 1)
        core.render.fx("ring", e.x + math.cos(a) * 9.6, G + 0.2, e.z + math.sin(a) * 9.6, 2.2, 214, 130, 255, 255, u)
    end
end
core.render.pass("soglia:battaglia", 100, function()
    local fx = core.render.fx
    local thin = if Y.third() then 2.2 elseif Z.drives() then 2.8 else 4       -- a splinter that falls, less of it before a camera
    if V.i == 0 then
        for i, w in M.LIST do
            local x, y, z = M.gate(i)
            local q = V.worlds[i]
            core.render.text(w.name, x, y + 3.2, z + 0.55, 0, 0.55, 232, 222, 255, if q.closed then 90 else 255, 8, 2)
            if q.closed then core.render.text("chiuso", x, y, z + 0.1, 0, 0.7, 150, 120, 200, 200)
            elseif q.core > 0 then core.render.text(`{q.core} / {M.CORE}`, x, y + 2.5, z + 0.55, 0, 0.4, 255, 200, 90, 255) end
        end
    end
    for _, m in marks do
        local k = math.clamp((V.t - m.born) / math.max(0.1, m.t - m.born), 0, 1)
        local late = V.t - m.t
        local before = late < 0
        local beat = if before then 0.55 + 0.45 * math.sin(V.clock * (8 + k * 14)) else 0
        if m.kind == "serpente" then
            local ax, az = m.dx, m.dz
            local X = M.LIST[math.max(V.i, 1)].x
            -- From one side of the ground to the other; at sea, about where it was meant.
            local along = if ax > 0.5 and V.i ~= A.I then X else m.x
            local across = if V.i == A.I then m.z else 0
            if before then
                core.render.box(if ax > 0.5 then along else m.x, G + 0.05, if ax > 0.5 then m.z else across, if ax > 0.5 then 62 else m.r * 2, 0.02, if ax > 0.5 then m.r * 2 else 62, 255, 40, 24, 70 + 90 * beat // 1)
            end
            -- The body runs in as the red goes, and out the other side.
            local head = (V.t - m.t) * 60
            if head > -60 then
                for s = 0, 13 do
                    local d = head - s * 3.2
                    if math.abs(d) > 42 then continue end
                    local up = 1.8 + math.sin(V.clock * 9 + s * 0.9) * 0.7
                    local px, pz = if ax > 0.5 then along + d else m.x, if ax > 0.5 then m.z else across + d
                    local wide = if s == 0 then 4.6 else 3.9 - s * 0.12
                    block(px, G + up, pz, wide, wide, wide, if s % 3 == 0 then 2 else 1)
                    block(px, G + up + wide / 2, pz, wide * 0.5, 0.3, wide * 0.5, 3)
                end
            end
        elseif m.kind == "raffica" then
            local X, mid = M.LIST[math.max(V.i, 1)].x, 0.0
            if V.i == A.I then
                local ex, _, ez = core.render.eye()
                X, mid = ex or X, ez or 0
            end
            for s = 0, 21 do
                local u = (s * 7.37 + V.clock * (if before then 9 else 46)) % 60 - 30
                local v = (s * 13.1) % 52 - 26
                local x, z = X + m.dx * u - m.dz * v, mid + m.dz * u + m.dx * v
                local y = G + 0.6 + s % 5 * 0.7
                fx("streak", x, y, z, 0.25, 210, 232, 255, if before then 150 else 255, 0.5, x + m.dx * 5, y, z + m.dz * 5)
            end
        elseif m.kind == "giro" then
            fx("vortex", m.x, G + 1.2, m.z, 2.4 * k + 0.4, 160, 90, 255, 255, 0.5)
        elseif before then
            local up = if m.kind == "scarica" then m.dx else 0
            disc(m.x, m.z, m.r, 255, 40, 24, 60 + 80 * beat // 1, up)
            disc(m.x, m.z, m.r * k, 255, 90, 40, 90, up)
            if m.kind == "lava" then
                local h = 26 * (1 - k)
                fx("flame", m.x, G + h, m.z, 1.4, 255, 150, 40, 255, 0.4)
            elseif m.kind == "pugno" then
                -- The palm, coming down.
                local h = 46 * (1 - k) ^ 1.6 + 3
                block(m.x, G + h + 3, m.z, 11, 6, 9, 1)
                for f = -2, 1 do block(m.x + f * 2.8 + 1.4, G + h + 0.4, m.z + 3.4, 2.3, 5, 4, 2) end
                block(m.x, G + h + 6.1, m.z, 7, 0.4, 5, 3)
            elseif m.kind == "scheggia" then
                block(m.x, G + 34 * (1 - k) + 3, m.z, thin, 9, thin, 1)
            end
        elseif m.kind == "torre" then
            -- Up in a blow, and down slowly.
            local h = if late < 0.18 then late / 0.18 else math.clamp((3.0 - late) / 1.2, 0, 1)
            local tall = 7.2 * h
            local x, y, z = core.player_pos(1)
            -- Never round the eyes of whoever it has thrown up: they ride it.
            if x and y and z and math.abs(x - m.x) < 2.4 and math.abs(z - m.z) < 2.4 then tall = math.clamp(y - G - 1, 0, tall) end
            block(m.x, G + tall / 2, m.z, 2.8, tall, 2.8, 1)
            block(m.x, G + tall, m.z, 3.4, 0.9, 3.4, 2)
            if tall > 6 then block(m.x, G + tall + 0.9, m.z, 1.6, 0.9, 1.6, 3) end
            if late < 0.5 then fx("ring", m.x, G + 0.1, m.z, 4, 200, 140, 255, 255, late / 0.5) end
        elseif m.kind == "lava" then
            local a = math.clamp((5 - late) * 2, 0, 1)
            disc(m.x, m.z, m.r, 255, 110, 20, 190 * a // 1)
            for f = 0, 2 do fx("flame", m.x + math.cos(f * 2.1 + m.x) * m.r * 0.5, G + 0.5, m.z + math.sin(f * 2.1 + m.x) * m.r * 0.5, 0.8, 255, 140, 30, 255 * a // 1, (V.clock * 0.8 + f * 0.3) % 1) end
        else
            local far = (AFTER[m.kind] or 0.6)
            local u = math.clamp(late / far, 0, 1)
            fx("ring", m.x, G + 0.1, m.z, m.r * 1.6, 255, 190, 120, 255, u)
            if m.kind == "scarica" then
                for f = 0, 3 do
                    local a = f * 1.57 + V.clock * 7
                    fx("bolt", m.x + math.cos(a) * m.r, G + 9 + m.dx, m.z + math.sin(a) * m.r, 0.3, 150, 210, 255, 255, u, m.x, G + m.dx, m.z)
                end
            elseif m.kind == "pugno" then
                block(m.x, G + 6, m.z, 11, 6, 9, 1)
                for f = -2, 1 do block(m.x + f * 2.8 + 1.4, G + 3, m.z + 3.4, 2.3, 5, 4, 2) end
                fx("sparks", m.x, G + 1, m.z, 7, 255, 200, 130, 255, u)
            elseif m.kind == "scheggia" then
                block(m.x, G + 3.4, m.z, thin, 9, thin, 1)
                fx("sparks", m.x, G + 1, m.z, 5, 190, 150, 255, 255, u)
            end
        end
    end
    for _, e in V.echoes do
        if e.kind ~= "" and V.t < e.over + 0.35 then lash(e) end
        local ache = V.clock - e.hurt
        if ache < 0.3 then fx("sparks", e.x, e.y + 1.5, e.z, 1.8, 214, 130, 255, 255, ache / 0.3) end
        local q = V.worlds[V.i]
        if q and q.bare > 0 and V.t > e.open then
            local clang = V.clock - e.clang
            if clang < 0.35 then
                fx("ring", e.x, e.y + 1.5, e.z, 2.4, 190, 200, 230, 255, clang / 0.35)
                fx("sparks", e.x, e.y + 1.7, e.z, 1.2, 230, 235, 255, 255, clang / 0.35)
            end
        elseif q and q.bare > 0 then fx("glow", e.x, e.y + 1.5, e.z, 2.6, 255, 200, 90, 255, 0.3) end
    end
    for _, b in broken do
        local u = (V.clock - b.t) / 0.9
        fx("sparks", b.x, G + 1.5, b.z, 5, 214, 130, 255, 255, u)
        fx("vortex", b.x, G + 1.5, b.z, 2.6 * (1 - u) + 0.2, 214, 130, 255, 255, 0.5)
    end
    for n, s in lying do
        local up = G + 0.75 + math.sin(V.clock * 2.4 + n) * 0.12
        splinter(s.x, up, s.z)
        fx("glow", s.x, up, s.z, 0.75, 170, 110, 255, 170, 0.3)
        fx("streak", s.x, G + 0.1, s.z, 0.12, 190, 140, 255, 120, 0.5, s.x, G + 3.4, s.z)
    end
    for _, s in thrown do
        local u = (V.clock - s.t) / s.secs
        if u < 1 then
            local x, y, z = s.fx + (s.x - s.fx) * u, s.fy + (s.y - s.fy) * u + math.sin(u * math.pi) * s.secs * 1.2, s.fz + (s.z - s.fz) * u
            splinter(x, y, z)
            local v = math.max(0, u - 0.09 / s.secs)
            fx("jet", x, y, z, 0.3, 190, 120, 255, 255, 0.5, s.fx + (s.x - s.fx) * v, s.fy + (s.y - s.fy) * v + math.sin(v * math.pi) * s.secs * 1.2, s.fz + (s.z - s.fz) * v)
        else
            local v = math.clamp((V.clock - s.t - s.secs) / 0.5, 0, 1)
            local g = if s.got == 2 then 210 else 130
            fx("sparks", s.x, s.y, s.z, if s.got > 0 then 4.5 else 1.5, 255, g, if s.got == 2 then 90 else 255, 255, v)
            if s.got > 0 then fx("glow", s.x, s.y, s.z, 3.5, 230, g, 200, 255 * (1 - v) // 1, v) end
        end
    end
    for _, s in shots do
        local u = (V.clock - s.t) / 0.4
        local r, g, b = 150, 214, 255
        if s.got == 2 then r, g, b = 255, 210, 90 elseif s.got == 3 then r, g, b = 214, 130, 255 end
        fx("beam", s.fx, s.fy, s.fz, 0.09, r, g, b, 255, u, s.x, s.y, s.z)
        if s.got > 0 then
            fx("sparks", s.x, s.y, s.z, if s.got == 1 then 1.2 else 2.6, r, g, b, 255, u)
            if s.got > 1 then fx("glow", s.x, s.y, s.z, 2.4, r, g, b, 255 * (1 - u) // 1, u) end
        end
    end
    -- The body going, where a notch has just been taken.
    local gone = (V.clock - fell) / 2.6
    if gone < 1 and fell_i > 0 then
        local x, y, z, k = M.body(fell_i, V.worlds[fell_i], V.t)
        y += C.N * k / 2
        fx("vortex", x, y, z, 30 * (1 - gone) + 1, 214, 130, 255, 255, 0.5)
        fx("sparks", x, y, z, 26, 255, 200, 110, 255, gone)
        fx("glow", x, y, z, 18 * (1 - gone), 255, 190, 80, 255, gone)
        fx("ring", x, G + 0.2, z + 24, 46, 200, 140, 255, 255, gone)
    end
    -- The Morsalto's broadside: five shells from over the player's back.
    local since = V.clock - volley
    if V.i > 0 and since < 1.6 then
        local x, y, z, k = M.body(V.i, V.worlds[V.i], V.t)
        y += C.N * k / 2
        for s = 0, 4 do
            local u = (since - s * 0.12) / 0.7
            local tx, ty = x + (s - 2) * 6, y + (s * 7 % 5 - 2) * 4
            if u > 0 and u < 1 then
                local px, py, pz = tx + (s - 2) * 4 * (1 - u), G + 26 + (ty - G - 26) * u, 46 + (z + 15 - 46) * u
                fx("jet", px, py, pz, 0.8, 255, 190, 90, 255, 0.5, px, py - (ty - G - 26) * 0.06, pz + 4)
            elseif u >= 1 and u < 1.7 then
                fx("sparks", tx, ty, z + 16, 6, 255, 180, 80, 255, (u - 1) / 0.7)
                fx("glow", tx, ty, z + 16, 6, 255, 170, 80, 255, (u - 1) / 0.7)
            end
        end
    end
end)

-- ------------------------------------------------ on the screen
core.hud.pass("soglia:battaglia", 90, function()
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    local function word(x: number, y: number, text: string, size: number, r: number, g: number, b: number, a: number)
        core.hud.text(x + 0.0015 * wide, y + 0.002, text, size, 1, 0, 0, 0, a * 0.75 // 1)
        core.hud.text(x, y, text, size, 1, r, g, b, a)
    end
    if black > 0 then core.hud.rect(0.5, 0.5, 4, 1.2, 6, 3, 12, 255 * math.min(1, black * 1.4) // 1) end
    if flash > 0 then core.hud.rect(0.5, 0.5, 4, 1.2, 255, 226, 160, 150 * flash * flash // 1) end
    if hit > 0 then core.hud.rect(0.5, 0.5, 4, 1.2, 190, 30, 40, 90 * hit // 1) end
    -- The crosshair, the notches, and nobody's name.
    if not A.aboard() and not Y.third() then core.hud.rect(0.5, 0.5, 0.004, 0.004, 255, 255, 255, 220) end
    local gone = 0
    for _, q in V.worlds do if q.closed then gone += 1 end end
    if D.passed then gone += 1 end
    if H.passed then gone += 1 end
    word(0.5, 0.022, "???", 0.026, 214, 190, 255, 235)
    for k = 1, M.NOTCHES do
        local x = 0.5 + (k - (M.NOTCHES + 1) / 2) * 0.052 * wide
        core.hud.rect(x, 0.058, 0.046, 0.014, 10, 6, 18, 200)
        if k <= M.NOTCHES - gone then core.hud.rect(x, 0.058, 0.042, 0.009, 255, 196, 78, 245) end
    end
    local q = V.worlds[V.i]
    if H.on() then word(0.5, 0.100, H.hint(), 0.021, 226, 218, 240, 235)
    elseif q and not q.closed then
        local bare = q.bare > 0
        core.hud.rect(0.5, 0.083, 0.364, 0.012, 10, 6, 18, 190)
        if bare then
            for k = 1, M.CORE do
                if k > q.core then core.hud.rect(0.5 + (k - (M.CORE + 1) / 2) * 0.03 * wide, 0.083, 0.026, 0.007, 255, 214, 110, 250) end
            end
        else
            local f = math.clamp(q.cracks / q.need, 0, 1)
            core.hud.rect(0.5 - 0.18 * (1 - f) * wide, 0.083, 0.36 * f, 0.007, 170, 96, 250, 245)
        end
        word(0.5, 0.100, if V.i == A.I then A.hint(bare) elseif V.i == Y.I then Y.hint(bare) elseif V.i == Z.I then Z.hint(bare) elseif V.i == K.I then K.hint(bare) elseif V.i == Q.I then Q.hint(bare) elseif V.i == W.I then W.hint(bare) elseif V.i == S.I then S.hint(bare) elseif bare then "Colpisci il nocciolo. Quello dell'eco si apre dopo un suo colpo" else "Colpisci i solchi viola, o la sua eco: aprono il nocciolo", 0.019, 226, 218, 240, 225)
    elseif F.on() then word(0.5, 0.100, F.hint(), 0.021, 226, 218, 240, 235)
    elseif D.here() then word(0.5, 0.084, D.hint(), 0.021, 226, 218, 240, 235)
    elseif q == nil then
        word(0.5, 0.082, if H.passed then "È finita. Il silenzio, per una volta, non ascolta nessuno" elseif D.passed then "Resta una tacca. Sta uscendo" elseif gone == N then "I sette mondi sono chiusi. Ne restano due, e non hanno una porta" else "Scegli un mondo: ogni portale è una tacca", 0.019, 226, 218, 240, 225)
    end
    if V.i > 0 and splinters > 0 and not (A.aboard() or Y.third() or Z.drives()) then
        local y = core.hud.above(0.86)
        local text = if core.held_item(1) == "archery:bow" then "Frammenti: con l'arco in mano non si lanciano" else "Tasto destro: lancia un frammento"
        word(0.5, y, text, 0.019, 226, 200, 255, 235)
        for k = 1, splinters do core.hud.rect(0.5 + (k - (splinters + 1) / 2) * 0.022 * wide, y - 0.016, 0.012, 0.02, 176, 100, 255, 245) end
    end
    if title_t > 0 then word(0.5, 0.26, title, 0.062, 255, 236, 200, 255 * math.clamp(title_t, 0, 1) // 1) end
    if blow_t > 0 then
        local gold = blow == "Il nocciolo è scoperto!"
        word(0.5, 0.17, blow, 0.036, 255, if gold then 210 else 96, if gold then 100 else 80, 255 * math.clamp(blow_t, 0, 1) // 1)
    end
    if says_t > 0 then
        local y = core.hud.above(0.80)
        local a = math.clamp(says_t, 0, 1)
        core.hud.rect(0.5, y + 0.012, ((utf8.len(core.hud.tr(says)) or 80) * 0.0142 + 0.06), 0.046, 8, 5, 14, 170 * a // 1)
        word(0.5, y, says, 0.024, 244, 238, 255, 255 * a // 1)
    end
end)
return true
