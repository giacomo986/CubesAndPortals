--!strict
-- All of them together, on a player's machine (alto.luau says who is at it and since when; tutti_pianta.luau where the rifts are and
-- how long it takes): the seven rifts, whoever is behind each, and what each of them does again, small, at him who stands in the middle.
local L = require("./layout")
local M = require("./mondi")
local Q = require("./tutti_pianta")
local V = require("./mostra")
local D = {}
local G = L.G + 1
local N = #M.LIST
local fx, box = core.render.fx, core.render.box
local LENS = 48
type Gives = {
    person: (who: string, x: number, y: number, z: number, yaw: number, clip: string, look: string, mouth: string?, at: number?) -> (),
    put: (name: string, x: number, y: number, z: number, yaw: number, clip: string?, at: number?, scale: number?, alpha: number?) -> (),
    model: (name: string) -> number,
}
local A: Gives
function D.gives(o: Gives) A = o end
local k, at, since = 0, 0.0, -99.0
local done: { [number]: boolean } = {}
local aimed = 0                             -- the rift that is looked at
local close = false
local gone: { [number]: number } = {}       -- since when each has done theirs
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    if w[1] == "alto" and w[2] ~= "tutti" then since = -99
    elseif w[1] == "atutti" then
        if since < 0 then since, gone = V.t, {} end
        k, at = tonumber(w[2]) or 0, tonumber(w[3]) or 0
        for n = 1, N do
            local now = string.sub(w[4] or "", n, n) == "1"
            if now and not done[n] then gone[n] = V.clock end
            done[n] = now
        end
    end
end)
local NAME = { "Vela", "Pepe e Bruno", "Lisandra", "Tobia", "Dado", "I rossi e i blu", "La Manta" }
function D.hint(): string
    if k == 8 then return "Tutti insieme!" end
    if k > 0 then return "Schiva le torri, e scegli il prossimo squarcio" end
    if aimed > 0 then return "Tasto destro: chiamalo" end
    return "Guarda uno squarcio e chiama chi c'è dietro: tasto destro"
end
function D.calls() if aimed > 0 and k == 0 then core.net.send(0, `chiama\t{aimed}`) end end
local function soft(u: number): number
    u = math.clamp(u, 0, 1)
    return u * u * (3 - 2 * u)
end
-- Which way a model stands to look from there to here.
local function to(ax: number, az: number, bx: number, bz: number): number return math.atan2(ax - bx, az - bz) end
local TINT = { { 90, 226, 236 }, { 255, 130, 60 }, { 150, 190, 255 }, { 255, 170, 80 }, { 127, 233, 255 }, { 196, 160, 110 }, { 180, 220, 255 } }
local function rift(n: number, open: number)
    local x, z, a = Q.rift(n)
    local c = TINT[n]
    local rx, rz = math.cos(a), math.sin(a)
    local on = n == aimed and k == 0
    local big = open * (if on then 1.12 else 1)
    local dim = done[n] and k ~= n and k ~= 8
    fx("rift", x, G + 1.7, z, 2.6 * big, c[1], c[2], c[3], if dim then 110 else 235, 0.5)
    fx("vortex", x, G + 1.7, z, 1.9 * big, c[1], c[2], c[3], if dim then 60 else 170, 0.5)
    for i = 0, 27 do
        local q = i / 28 * 2 * math.pi
        local s = if on then 0.26 else 0.18
        box(x + rx * math.cos(q) * 1.75 * big, G + 1.75 + math.sin(q) * 1.85 * big, z + rz * math.cos(q) * 1.75 * big, s, s, s, if on then 255 else c[1], if on then 240 else c[2], if on then 190 else c[3], if dim then 120 else 255)
    end
end
-- Straight from a rift to him.
local function between(n: number, u: number, hx: number, hz: number): (number, number)
    local x, z = Q.rift(n)
    return x + (hx - x) * u, z + (hz - z) * u
end
local DEAD = { "scheletro", "scudiero", "spettro", "scheletro", "scudiero", "scheletro", "spettro" }
local function dead(who: string, x: number, y: number, z: number, yaw: number, clip: string, t: number)
    core.render.model(A.model("soglia:" .. who), x, y, z, yaw, 1, 0, 0, 0, 1, nil, clip, t, nil, 0, 0, A.model("soglia:risorti"))
end
local function blast(hx: number, hy: number, hz: number, s: number, c: { number }, size: number)
    local u = (s - Q.HITS) / 0.7
    if u < 0 or u > 1 then return end
    fx("glow", hx, hy + 1.4, hz, size * (1 - u), c[1], c[2], c[3], 255 * (1 - u) // 1, u)
    fx("sparks", hx, hy + 1.4, hz, size, 255, 214, 140, 255, u)
    fx("ring", hx, hy + 0.6, hz, size * 1.5, c[1], c[2], c[3], 255, u)
end
-- What each of them does: s, from when they were called; the blow falls at Q.HITS.
type Does = (s: number, x: number, z: number, hx: number, hy: number, hz: number, yaw: number) -> ()
local DOES: { Does } = {
    -- Vela: the scream, and one of the sunk ships out of the rift behind her.
    function(s, x, z, hx, hy, hz, yaw)
        local breath = s < 0.55
        A.person("vela", x, G, z, yaw, if breath then "url_fiato" else "url_urlo", "angry", if breath then "plain" else "open", if breath then s / 0.55 * 2.98 else math.min(1.79, s - 0.55))
        if s > 0.6 then
            for i = 0, 3 do
                local u = ((s - 0.6) * 1.5 - i * 0.16)
                if u > 0 and u < 1 then
                    local px, pz = between(1, u, hx, hz)
                    fx("ring", px, G + 1.3, pz, 1.5 + 2.5 * u, 150, 240, 255, 255 * (1 - u * 0.5) // 1, 0.3)
                    fx("streak", px, G + 1.3, pz, 0.5, 190, 246, 255, 230, 0.4, px + (hx - px) * 0.3, G + 1.3, pz + (hz - pz) * 0.3)
                end
            end
        end
        local u = math.clamp((s - 0.75) / (Q.HITS - 0.75), 0, 1.25)
        if u > 0 and s < 2.3 then
            local px, pz = between(1, -0.35 + 1.1 * math.min(1, u * u), hx, hz)
            local y = G - 0.9 + math.sin(math.min(1, u) * math.pi) * 1.4 - 3 * math.max(0, s - 1.9)
            for _, part in { "relitto", "relitto_vele" } do core.render.model(A.model("soglia:" .. part), px, y, pz, yaw, 0.26, 0.12 * math.sin(u * 3)) end
            for i = -1, 1, 2 do fx("smoke", px + i * 1.2, G + 0.4, pz, 1.8, 190, 232, 240, 210, 0.2) end
        end
    end,
    -- Pepe lights it, Bruno would rather he had not; it comes rolling.
    function(s, x, z, hx, hy, hz, yaw)
        local rx, rz = math.cos(yaw), -math.sin(yaw)
        A.person("pepe", x + rx * 0.9, G, z + rz * 0.9, yaw, if s < 0.7 then "bom_martella" elseif s < Q.HITS then "bom_guarda" else "bom_esulta", "happy", "happy", s % 1)
        A.person("bruno", x - rx * 0.9, G, z - rz * 0.9, yaw, if s < Q.HITS then "bom_riparo" else "bom_guarda", "scared", "scared", math.min(0.9, s))
        if s < Q.HITS then
            local u = math.clamp((s - 0.45) / (Q.HITS - 0.45), 0, 1)
            local px, pz = between(2, 0.12 + 0.82 * u * u, hx, hz)
            local big = 3.4 + 1.6 * u
            core.render.model(A.model("soglia:bomba_held"), px, G + 1.1 + math.abs(math.sin(u * 7)) * 0.7, pz, yaw, big, -u * 13)
            fx("sparks", px, G + 2.4, pz, 1.2, 255, 200, 90, 255, s * 5 % 1)
        else
            local u = (s - Q.HITS) / 0.9
            if u < 1 then for i = 0, 6 do fx("smoke", hx + math.cos(i) * 2.2 * u, G + 0.8 + i * 0.5 * u, hz + math.sin(i) * 2.2 * u, 3, 74, 66, 76, 230, 0.1 + 0.7 * u) end end
        end
    end,
    -- Lisandra does not leave hers: she points, and they get up out of the floor.
    function(s, x, z, hx, hy, hz, yaw)
        A.person("lisandra", x, G, z, yaw, if s < 1.0 then "evoca_chiama" else "evoca_guida", "angry", "plain", if s < 1.0 then s * 1.55 else (s - 1) % 1.1)
        for i, who in DEAD do
            local a = i * 0.9 + 0.3
            local r = 5.2 + i % 3
            local px, pz = hx + math.cos(a) * r, hz + math.sin(a) * r
            local face = to(px, pz, hx, hz)
            if s < 0.75 then
                dead(who, px, G, pz, face, "ris_esce", math.min(1.79, s * 2.4))
                fx("smoke", px, G + 0.3, pz, 1.3, 90, 84, 110, 180, 0.2 + s * 0.5)
            else
                local u = math.min(1, (s - 0.75) / (Q.HITS - 0.8))
                local d = r - (r - 0.8) * u
                local up = if u > 0.7 then math.sin((u - 0.7) / 0.3 * math.pi * 0.6) * 1.1 else 0
                if s < 2.2 then dead(who, hx + math.cos(a) * d, G + up, hz + math.sin(a) * d, face, if u < 0.7 then "ris_corre" elseif u < 1 then "ris_salto" else "ris_graffia", if u < 0.7 then s % 0.5 elseif u < 1 then u - 0.05 else s % 0.7)
                else fx("glow", hx + math.cos(a) * d, G + 1 + (s - 2.2) * 6, hz + math.sin(a) * d, 0.9, 160, 210, 255, 230, 0.2) end
            end
        end
    end,
    -- Tobia sets his tie straight; seven more of him go. He stays where he is.
    function(s, x, z, hx, hy, hz, yaw)
        A.person("tobia", x, G, z, yaw, "bug_papillon", "plain", if s > Q.HITS then "happy" else "plain", s % 1.5)
        for i = 0, 6 do
            local late = i * 0.09
            local u = (s - 0.3 - late) / (Q.HITS - 0.3 - 0.5)
            if u < 0 then continue end
            local a = i * 0.9
            if u < 1 then
                local px, pz = between(4, u, hx + math.cos(a) * 0.9, hz + math.sin(a) * 0.9)
                A.person("tobia", px, G + math.sin(u * math.pi) * (2 + i % 3), pz, yaw, if i % 2 == 0 then "bocca_vola" else "bug_salta", "mad", "mad", s % 0.8)
            elseif s < 2.2 then
                local px, pz = hx + math.cos(a) * 1.2, hz + math.sin(a) * 1.2
                A.person("tobia", px, G + (if i % 3 == 0 then 0.9 else 0), pz, to(px, pz, hx, hz), "gig_catena", "angry", "open", (s + i * 0.2) % 1)
                fx("sparks", px, G + 1.2, pz, 0.8, 255, 210, 120, 255, (s * 4 + i * 0.3) % 1)
            else
                -- And back into the one that counts.
                local b = math.clamp((s - 2.2) / 0.3, 0, 1)
                local px, pz = between(4, 1 - b, hx, hz)
                fx("glow", px, G + 1.2, pz, 0.8, 255, 190, 110, 230, 0.2)
            end
        end
    end,
    -- Dado, off the ceiling there is not; and it is a six.
    function(s, x, z, hx, hy, hz, yaw)
        if s < 0.5 then A.put("dado", x, G, z, yaw, "dad_piega", s * 1.09)
        elseif s > 2.15 then A.put("dado", x, G, z, yaw, "dad_apre", s - 2.15)
        else
            local u = math.clamp((s - 0.5) / (Q.HITS - 0.5), 0, 1)
            local px, pz = between(5, math.min(1, u * 1.25), hx, hz)
            local big = 0.9 + 2.5 * u
            local y = G + 0.8 + (if u < 0.8 then 9 * math.sin(u / 0.8 * math.pi * 0.62) else 8.4 * (1 - ((u - 0.8) / 0.2) ^ 2) + 1.6)
            if s > Q.HITS then y = G + 2.3 + big / 2 + math.abs(math.sin((s - Q.HITS) * 9)) * 0.5 end
            -- What it shows is what everybody sees.
            core.render.model(A.model("soglia:dado_tiro"), px, y, pz, if u < 1 then s * 7 else 0, big, if u < 1 then s * 9 else 0)
            fx("glow", px, y, pz, big * 1.4, 110, 226, 255, 90, 0.3)
        end
    end,
    -- Reds and blues out of one rift, shoulder to shoulder; and a stone from whoever is behind them.
    function(s, x, z, hx, hy, hz, yaw)
        local rx, rz = math.cos(yaw), -math.sin(yaw)
        for i = 0, 3 do
            local o = (i - 1.5) * 0.85
            local px, pz = x + rx * o, z + rz * o
            A.put(if i % 2 == 0 then "soldier_blue" else "soldier_red", px, G, pz, yaw, if s > 0.3 then "fire" else "idle", (s + i * 0.1) % 0.4)
            if s > 0.3 and (s * 9 + i * 0.4) % 1 < 0.45 then fx("beam", px, G + 1.35, pz, 0.05, if i % 2 == 0 then 130 else 255, 190, if i % 2 == 0 then 255 else 120, 255, 0.3, hx, hy + 1.2, hz) end
        end
        local u = math.clamp((s - 0.4) / (Q.HITS - 0.4), 0, 1)
        if s > 0.4 and s < Q.HITS + 0.25 then
            local px, pz = between(6, -0.3 + 1.25 * u, hx, hz)
            core.render.model(A.model("soglia:monte"), px, G + 1.8 + math.sin(u * math.pi) * 6, pz, s * 3, 0.36, s * 4)
        elseif s >= Q.HITS + 0.25 and s < 2.4 then
            for i = 0, 13 do
                local b = s - Q.HITS - 0.25
                box(hx + math.cos(i * 2.4) * (0.6 + b * (4 + i % 3)), G + 1.6 + b * (5 - i % 4) - 9 * b * b, hz + math.sin(i * 2.4) * (0.6 + b * (4 + i % 3)), 0.4, 0.4, 0.4, 110, 110, 120, 255)
            end
        end
    end,
    -- The Manta: down, with what she carries.
    function(s, x, z, hx, hy, hz, yaw)
        local u = math.clamp(s / Q.HITS, 0, 1)
        local out = math.max(0, s - Q.HITS)
        local px, pz = between(7, -0.6 + 1.6 * u + out * 1.3, hx, hz)
        local y = G + 13 * (1 - u) ^ 1.4 + 2.2 + 9 * out
        core.render.model(A.model("soglia:manta"), px, y, pz, yaw, 0.6, if out > 0 then 0.7 else -0.9 * (1 - u) - 0.1, 0.2 * math.sin(s * 4), 0, 1, nil, "run", s * 1.4 % 1.12)
        for i = 0, 2 do
            local a = V.clock * 9 + i * 2.1
            fx("bolt", px + math.cos(a) * 3, y + 0.5, pz + math.sin(a) * 3, 0.16, 190, 220, 255, 255, V.clock * 5 % 1, px - math.cos(a) * 3, y + 1, pz - math.sin(a) * 3)
        end
        if s > Q.HITS - 0.1 and s < Q.HITS + 0.5 then fx("bolt", hx, G + 24, hz, 0.9, 226, 238, 255, 255, (s - Q.HITS + 0.1) / 0.6, hx, hy + 1.2, hz) end
    end,
}
local IDLE: { { any } } = {
    { "vela", "idle", "angry" }, { "pepe", "idle", "happy" }, { "lisandra", "attesa", "angry" }, { "tobia", "idle", "plain" }, { "dado", "idle" }, { "soldier_blue", "idle" }, { "manta", "idle" },
}
local function waits(n: number, x: number, z: number, yaw: number)
    local t = V.clock % 2
    local rx, rz = math.cos(yaw), -math.sin(yaw)
    if n == 7 then
        core.render.model(A.model("soglia:manta"), x, G + 2.6 + math.sin(V.clock) * 0.2, z, yaw, 0.3, 0, 0, 0, 1, nil, "idle", t)
    elseif n == 5 then A.put("dado", x, G, z, yaw, if done[n] then "saluta" else "idle", t % 1.5)
    elseif n == 6 then
        for i = -1, 1, 2 do A.put(if i < 0 then "soldier_blue" else "soldier_red", x + rx * i * 0.6, G, z + rz * i * 0.6, yaw, "idle", t) end
    elseif n == 2 then
        A.person("pepe", x + rx * 0.6, G, z + rz * 0.6, yaw, "idle", "happy", nil, t)
        A.person("bruno", x - rx * 0.6, G, z - rz * 0.6, yaw, "idle", "plain", nil, t)
    else
        local q = IDLE[n]
        A.person(q[1], x, G, z, yaw, q[2], if done[n] then "happy" else q[3], "plain", t)
    end
end
local function looks(x: number, y: number, z: number, tx: number, ty: number, tz: number, fov: number)
    local dx, dy, dz = tx - x, ty - y, tz - z
    core.render.camera(LENS, x, y, z, math.atan2(dx, -dz), math.atan2(dy, math.sqrt(dx * dx + dz * dz)), fov)
    close = true
end
local function everyone(s: number, hx: number, hy: number, hz: number)
    -- One line of light from each, all at once; and what is in the middle of them.
    for n = 1, N do
        local x, z = Q.rift(n)
        local yaw = to(x, z, hx, hz)
        if n == 1 then A.person("vela", x, G, z, yaw, "url_urlo", "angry", "open", math.min(1.75, s * 0.8))
        elseif n == 2 then
            A.person("pepe", x + 0.6, G, z, yaw, "bom_esulta", "happy", "open", s % 1)
            A.person("bruno", x - 0.6, G, z, yaw, "bom_esulta", "happy", "open", (s + 0.4) % 1)
        elseif n == 3 then A.person("lisandra", x, G, z, yaw, "evoca_guida", "angry", "open", s % 1.1)
        elseif n == 4 then A.person("tobia", x, G, z, yaw, "gig_catena", "angry", "open", s % 1)
        elseif n == 5 then A.put("dado", x, G, z, yaw, "lancia", s % 1)
        elseif n == 6 then for i = -1, 1, 2 do A.put(if i < 0 then "soldier_blue" else "soldier_red", x + i * 0.6, G, z, yaw, "fire", s % 0.4) end
        else core.render.model(A.model("soglia:manta"), x, G + 2.6, z, yaw, 0.4, 0, 0, 0, 1, nil, "attack", s % 0.96) end
        local c = TINT[n]
        local u = math.clamp((s - 0.3 - n * 0.12) / 0.7, 0, 1)
        if u > 0 and s < Q.ALL_HITS + 0.8 then
            local px, pz = between(n, u, hx, hz)
            local w = 0.5 + 0.9 * math.clamp(s / Q.ALL_HITS, 0, 1)
            for i = 0, 2 do
                local wob = math.sin(V.clock * 13 + i * 2 + n) * 0.25
                fx("streak", x, G + 1.6, z, w, c[1], c[2], c[3], 255, 0.2, px, hy + 1.4 + wob, pz)
            end
            fx("glow", px, hy + 1.4, pz, 1.4, c[1], c[2], c[3], 230, 0.2)
        end
    end
    if s < Q.ALL_HITS then
        fx("glow", hx, hy + 1.4, hz, 1 + 5 * soft(s / Q.ALL_HITS), 255, 236, 190, 220, 0.2)
    else
        local u = (s - Q.ALL_HITS) / 1.4
        if u < 1 then
            fx("glow", hx, hy + 1.4, hz, 22 * (1 - u), 255, 240, 206, 255 * (1 - u) // 1, u)
            for n = 1, N do
                local c = TINT[n]
                fx("ring", hx, hy + 0.3 + n * 0.35, hz, 6 + n * 2.2, c[1], c[2], c[3], 255, u)
            end
            fx("sparks", hx, hy + 1.4, hz, 13, 255, 226, 160, 255, u)
        end
    end
end
function D.draw(hx: number, hy: number, hz: number)
    close = false
    aimed = 0
    local u = V.t - since
    -- Which one is looked at.
    local ex, ey, ez = core.render.eye()
    local lx, _, lz = core.player_look(1)
    if ex and ez and lx and k == 0 and u > 1.5 then
        local best = 0.97
        local l = math.max(0.05, math.sqrt(lx * lx + lz * lz))
        for n = 1, N do
            if done[n] then continue end
            local x, z = Q.rift(n)
            local d = math.max(0.1, math.sqrt((x - ex) ^ 2 + (z - ez) ^ 2))
            local c = ((x - ex) * lx + (z - ez) * lz) / d / l
            if c > best then best, aimed = c, n end
        end
    end
    local s = V.t - at
    for n = 1, N do
        local at_n = table.find(Q.ORDER, n) or 1
        local open = soft((u - 0.3 - at_n * 0.18) / 0.5)
        if open <= 0 then continue end
        rift(n, open)
        local x, z = Q.rift(n)
        local yaw = to(x, z, hx, hz)
        if k == 8 then continue
        elseif k == n then
            DOES[n](s, x, z, hx, hy, hz, yaw)
            blast(hx, hy, hz, s, TINT[n], 7)
            -- Close to whoever it is; and to what it does.
            local ox, oz = math.cos(yaw), -math.sin(yaw)
            local fx0, fz0 = -math.sin(yaw), -math.cos(yaw)
            if s < 1.0 and n ~= 7 then looks(x + fx0 * 3.6 + ox * 1.3, G + 1.9, z + fz0 * 3.6 + oz * 1.3, x, G + 1.35, z, 52)
            else looks(hx + ox * 7 - fx0 * 2.4, G + 3.4, hz + oz * 7 - fz0 * 2.4, hx, G + 1.7, hz, 58) end
        elseif open >= 1 then waits(n, x, z, yaw) end
    end
    if k == 8 then
        everyone(s, hx, hy, hz)
        looks(hx + 3, G + 6.5, hz + 8.5, hx, G + 1.6, hz - 3, 74)
    end
end
function D.hud()
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    for i, n in Q.ORDER do
        local c = TINT[n]
        local lit = done[n] or k == n or k == 8
        core.hud.rect(0.5 + (i - 4) * 0.04 * wide, 0.083, 0.034, if n == aimed then 0.018 else 0.012, if lit then c[1] else 50, if lit then c[2] else 44, if lit then c[3] else 66, 245)
    end
    if aimed > 0 and k == 0 then core.hud.text(0.5, 0.40, (core.hud.tr or function(t: string): string return t end)(NAME[aimed]), 0.034, 1, 255, 240, 200, 240) end
    if not close then return end
    local w, h = 0.60, 0.38
    local x = 1 - (w / 2 + 0.03) * wide
    core.hud.rect(x, 0.50, w + 0.022, h + 0.022, 10, 14, 20, 255)
    core.hud.rect(x, 0.50, w + 0.010, h + 0.010, 255, 214, 120, 255)
    core.hud.camera(LENS, x, 0.50, w, h)
end
return D
