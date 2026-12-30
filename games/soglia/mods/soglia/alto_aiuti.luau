--!strict
-- Those the players helped, come in against the tallest (alto_ondate.luau says who is there, whom each goes for and when; piega.luau
-- where they stand), on a player's machine: how each arrives, what each does again, small, and how they wait; and round
-- the pieces of him that he sends, a line of light.
local L = require("./layout")
local Q = require("./piega")
local V = require("./mostra")
local D = {}
local G = L.G + 1
local fx, box = core.render.fx, core.render.box
type Gives = {
    person: (who: string, x: number, y: number, z: number, yaw: number, clip: string, look: string, mouth: string?, at: number?) -> (),
    put: (name: string, x: number, y: number, z: number, yaw: number, clip: string?, at: number?, scale: number?, alpha: number?) -> (),
    model: (name: string) -> number,
}
local A: Gives
function D.gives(o: Gives) A = o end
local COMES = 1.3                           -- how long the way in stays open
type Blow = { t: number, foe: number, x: number, z: number }
local here: { [number]: number } = {}       -- by who it is, since when
local blows: { [number]: Blow } = {}
local foes: { [number]: boolean } = {}
function D.leaves()
    here, blows, foes = {}, {}, {}
end
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    if w[1] == "aalleati" then
        local now: { [number]: number } = {}
        for k = 2, #w do
            local n = tonumber(w[k])
            if n and Q.POSTS[n] then now[n] = here[n] or V.t + k * 0.25 end
        end
        here = now
    elseif w[1] == "aaiuto" then
        local n = tonumber(w[2]) or 0
        if Q.POSTS[n] then blows[n] = { t = tonumber(w[3]) or 0, foe = tonumber(w[4]) or 0, x = tonumber(w[5]) or 0, z = tonumber(w[6]) or 0 } end
    elseif w[1] == "aondata" then
        local now: { [number]: boolean } = {}
        for k = 2, #w do
            local id = tonumber(w[k])
            if id then now[id] = true end
        end
        foes = now
    end
end)
local function soft(u: number): number
    u = math.clamp(u, 0, 1)
    return u * u * (3 - 2 * u)
end
-- Which way a model stands to look from there to here.
local function to(ax: number, az: number, bx: number, bz: number): number return math.atan2(ax - bx, az - bz) end
local TINT = { { 90, 226, 236 }, { 255, 130, 60 }, { 150, 190, 255 }, { 255, 170, 80 }, { 127, 233, 255 }, { 196, 160, 110 }, { 180, 220, 255 } }
local function rift(n: number, x: number, z: number, a: number, open: number)
    local c = TINT[n]
    local rx, rz = math.cos(a), -math.sin(a)
    fx("rift", x, G + 1.7, z, 2.6 * open, c[1], c[2], c[3], 235, 0.5)
    fx("vortex", x, G + 1.7, z, 1.9 * open, c[1], c[2], c[3], 170, 0.5)
    for i = 0, 27 do
        local q = i / 28 * 2 * math.pi
        box(x + rx * math.cos(q) * 1.75 * open, G + 1.75 + math.sin(q) * 1.85 * open, z + rz * math.cos(q) * 1.75 * open, 0.18, 0.18, 0.18, c[1], c[2], c[3], 255)
    end
end
-- How big a big thing is drawn there: less, next to whoever looks, who has to see what they are shooting at.
local function clear(x: number, y: number, z: number): number
    local ex, ey, ez = core.render.eye()
    if ex == nil or ey == nil or ez == nil then return 1 end
    return math.clamp((math.sqrt((x - ex) ^ 2 + (y - ey) ^ 2 + (z - ez) ^ 2) - 1.5) / 6.5, 0.2, 1)
end
-- Straight from where they stand to him.
local function between(x: number, z: number, u: number, hx: number, hz: number): (number, number) return x + (hx - x) * u, z + (hz - z) * u end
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
-- What each of them does, small, at whoever they go for: s, from when they begin; the blow falls at Q.HITS.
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
                    local px, pz = between(x, z, u, hx, hz)
                    fx("ring", px, G + 1.3, pz, 1.5 + 2.5 * u, 150, 240, 255, 255 * (1 - u * 0.5) // 1, 0.3)
                    fx("streak", px, G + 1.3, pz, 0.5, 190, 246, 255, 230, 0.4, px + (hx - px) * 0.3, G + 1.3, pz + (hz - pz) * 0.3)
                end
            end
        end
        local u = math.clamp((s - 0.75) / (Q.HITS - 0.75), 0, 1.25)
        if u > 0 and s < 2.3 then
            local px, pz = between(x, z, -0.35 + 1.1 * math.min(1, u * u), hx, hz)
            local y = G - 0.9 + math.sin(math.min(1, u) * math.pi) * 1.4 - 3 * math.max(0, s - 1.9)
            for _, part in { "relitto", "relitto_vele" } do core.render.model(A.model("soglia:" .. part), px, y, pz, yaw, 0.22 * clear(px, y + 1.5, pz), 0.12 * math.sin(u * 3)) end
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
            local px, pz = between(x, z, 0.12 + 0.82 * u * u, hx, hz)
            local big = (3.0 + 1.0 * u) * clear(px, G + 1.5, pz)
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
                local px, pz = between(x, z, u, hx + math.cos(a) * 0.9, hz + math.sin(a) * 0.9)
                A.person("tobia", px, G + math.sin(u * math.pi) * (2 + i % 3), pz, yaw, if i % 2 == 0 then "bocca_vola" else "bug_salta", "mad", "mad", s % 0.8)
            elseif s < 2.2 then
                local px, pz = hx + math.cos(a) * 1.2, hz + math.sin(a) * 1.2
                A.person("tobia", px, G + (if i % 3 == 0 then 0.9 else 0), pz, to(px, pz, hx, hz), "gig_catena", "angry", "open", (s + i * 0.2) % 1)
                fx("sparks", px, G + 1.2, pz, 0.8, 255, 210, 120, 255, (s * 4 + i * 0.3) % 1)
            else
                -- And back into the one that counts.
                local b = math.clamp((s - 2.2) / 0.3, 0, 1)
                local px, pz = between(x, z, 1 - b, hx, hz)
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
            local px, pz = between(x, z, math.min(1, u * 1.25), hx, hz)
            local big = 0.9 + 1.7 * u
            local y = G + 0.8 + (if u < 0.8 then 9 * math.sin(u / 0.8 * math.pi * 0.62) else 8.4 * (1 - ((u - 0.8) / 0.2) ^ 2) + 1.6)
            if s > Q.HITS then y = G + 2.3 + big / 2 + math.abs(math.sin((s - Q.HITS) * 9)) * 0.5 end
            big *= clear(px, y, pz)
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
            local px, pz = between(x, z, -0.3 + 1.25 * u, hx, hz)
            local y = G + 1.8 + math.sin(u * math.pi) * 6
            core.render.model(A.model("soglia:monte"), px, y, pz, s * 3, 0.27 * clear(px, y, pz), s * 4)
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
        local px, pz = between(x, z, -0.6 + 1.6 * u + out * 1.3, hx, hz)
        local y = G + 13 * (1 - u) ^ 1.4 + 2.2 + 9 * out
        core.render.model(A.model("soglia:manta"), px, y, pz, yaw, 0.6, if out > 0 then 0.7 else -0.9 * (1 - u) - 0.1, 0.2 * math.sin(s * 4), 0, 1, nil, "run", s * 1.4 % 1.12)
        for i = 0, 2 do
            local a = V.clock * 9 + i * 2.1
            fx("bolt", px + math.cos(a) * 3, y + 0.5, pz + math.sin(a) * 3, 0.16, 190, 220, 255, 255, V.clock * 5 % 1, px - math.cos(a) * 3, y + 1, pz - math.sin(a) * 3)
        end
        if s > Q.HITS - 0.1 and s < Q.HITS + 0.5 then fx("bolt", hx, G + 24, hz, 0.9, 226, 238, 255, 255, (s - Q.HITS + 0.1) / 0.6, hx, hy + 1.2, hz) end
    end,
}
-- Between one blow and the next; or, with him on his knees, at the players: go on. up: with their hands to the ceiling.
local function waits(n: number, x: number, z: number, yaw: number, glad: boolean, up: boolean)
    local t = V.clock % 2
    local rx, rz = math.cos(yaw), -math.sin(yaw)
    if n == 5 then A.put("dado", x, G, z, yaw, if glad then "saluta" else "idle", if glad then t % 0.9 else t)
    elseif n == 6 then
        for i = 0, 3 do
            local o = (i - 1.5) * 0.85
            A.put(if i % 2 == 0 then "soldier_blue" else "soldier_red", x + rx * o, G, z + rz * o, yaw, if glad and not up then "throw" else "idle", (t + i * 0.3) % 0.9)
        end
    elseif n == 2 then
        A.person("pepe", x + rx * 0.9, G, z + rz * 0.9, yaw, if glad then "bom_esulta" else "idle", "happy", if glad then "open" else nil, t % 1)
        A.person("bruno", x - rx * 0.9, G, z - rz * 0.9, yaw, if up then "bom_esulta" else "idle", if glad then "happy" else "scared", nil, (t + 0.4) % 1)
    elseif n == 1 then A.person("vela", x, G, z, yaw, if up then "url_esulta" elseif glad then "url_ordina" else "idle", "angry", if glad then "open" else "plain", if glad then t % 1.2 else t)
    elseif n == 3 then A.person("lisandra", x, G, z, yaw, if up then "evoca_prega" else "attesa", "angry", "plain", t)
    elseif n == 4 then A.person("tobia", x, G, z, yaw, if up then "gig_catena" elseif glad then "laugh" else "idle", if glad then "happy" else "plain", if glad then "happy" else "plain", t % 1.6) end
end
-- He, and how he is: down: on his knees; pull: how far the last side has come, for as long as it is that one.
function D.draw(hx: number, hy: number, hz: number, down: boolean, pull: number?)
    local k = Q.room(pull or 0)
    for id in foes do core.outline(id, 255, 96, 120, 1.5) end
    local ex, _, ez = core.render.eye()
    for n, since in here do
        local u = V.t - since
        if u < 0 then continue end
        local post = Q.POSTS[n]
        local x, z = Q.AT[1] + post[1] * k, Q.AT[2] + post[2] * k
        if ex and ez and n ~= 7 then
            -- Out of the way of whoever walks through there.
            local off, room = math.max(0.05, math.sqrt((x - ex) ^ 2 + (z - ez) ^ 2)), if n == 6 or n == 2 then 3.2 else 2.2
            if off < room then x, z = ex + (x - ex) / off * room, ez + (z - ez) / off * room end
        end
        local b = blows[n]
        local s = if b then V.t - b.t else 99
        local tx, ty, tz = hx, hy, hz
        if b and s < Q.BLOW then
            tx, ty, tz = b.x, G, b.z
            if b.foe == 0 then tx, ty, tz = hx, hy, hz
            else
                local mx, my, mz = core.mob_pos(b.foe)
                if mx then
                    -- Where it was, once it is gone.
                    b.x, b.z = mx, mz
                    tx, ty, tz = mx, my, mz
                end
            end
        else
            local best = 1e9
            for id in foes do
                local mx, my, mz = core.mob_pos(id)
                if mx and (mx - x) ^ 2 + (mz - z) ^ 2 < best then best, tx, ty, tz = (mx - x) ^ 2 + (mz - z) ^ 2, mx, my, mz end
            end
        end
        if n == 7 then
            -- The Manta does not stand: round and round, under the ceiling.
            if b and s < Q.BLOW and not down then
                DOES[7](s, x + math.cos(b.t) * 9, z + math.sin(b.t) * 9, tx, ty, tz, to(x + math.cos(b.t) * 9, z + math.sin(b.t) * 9, tx, tz))
                blast(tx, ty, tz, s, TINT[7], 5)
            else
                local a = V.clock * 0.7
                core.render.model(A.model("soglia:manta"), x + math.cos(a) * 9 * k, G + (13 + 5 * (1 - math.clamp(u / 2, 0, 1))) * k, z + math.sin(a) * 9 * k, -a + math.pi, 0.45, 0, 0.25, 0, 1, nil, "walk", V.clock % 2.5)
            end
            continue
        end
        local yaw = to(x, z, tx, tz)
        if u < COMES then
            -- Out of a way in that shuts behind them.
            local open = soft(u / 0.35) * soft((COMES - u) / 0.3)
            local a = to(x, z, Q.AT[1], Q.AT[2])
            rift(n, x + math.sin(a) * 0.6, z + math.cos(a) * 0.6, a, math.max(0.05, open))
            if u < 0.5 then continue end
        end
        if b and s < Q.BLOW and not down then
            DOES[n](s, x, z, tx, ty, tz, yaw)
            blast(tx, ty, tz, s, TINT[n], 5)
        else
            waits(n, x, z, yaw, down, pull ~= nil)
            if pull and pull > 0.02 then
                -- And they pull with whoever pulls.
                local c = TINT[n]
                fx("beam", x, G + 1.9, z, 0.05, c[1], c[2], c[3], 200, 0.3, x * 0.6 + Q.AT[1] * 0.4, G + 2 * Q.HALF * k, z * 0.6 + Q.AT[2] * 0.4)
            end
        end
    end
end
return D
