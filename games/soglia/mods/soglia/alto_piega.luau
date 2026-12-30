--!strict
-- The fold, on a player's machine (alto.luau says when he is stunned, and how far each side has got; piega.luau where each piece of
-- the ring goes): the gaze that lifts a side of the ring, the ring itself as it folds and as it stays while he is fought in
-- it, what is left of him, and how it all comes down to a point.
local L = require("./layout")
local M = require("./mondi")
local Q = require("./piega")
local V = require("./mostra")
local D = {}
local G = L.G + 1
local CX, CZ = Q.AT[1], Q.AT[2]
local fx, box = core.render.fx, core.render.box
local on, began = false, 0.0                -- he has nothing left in his hands, and since when
local stun, since, till = false, 0.0, 0.0   -- he is on his knees: now a side can be folded; since when, and till when
local said, done, shown = { 0, 0, 0, 0 }, { false, false, false, false }, { 0, 0, 0, 0 }
local count = 0                             -- how many are done
local sealed, crash = 0.0, 0.0              -- when the third was, and the last; 0 not yet
local grip, from_e, from_a, sent = 0, 0.0, 0.0, 0.0
local aim = 0                               -- the side that is looked at
local elev = 0.0
local back = -99.0                          -- since when it is opening again
local shook, rolled = 0.0, false
local last, last_n = -9.0, 0                -- when a fold was finished, and which one it was
local folded_now = false                    -- one has been, since he was stunned
local moved = false                         -- the ring is not as it was made
local cubes = false

local function soft(u: number): number
    u = math.clamp(u, 0, 1)
    return u * u * (3 - 2 * u)
end
local function lets_go()
    if grip > 0 then core.net.send(0, "piega\t0\t0") end
    grip = 0
end
local GLOW = { 0.30, 0.26, 0.42 }           -- the ring's own (init.luau)
-- The light there is with no lamp, k from the ring's own to `to`: lamps have halos, and this has none.
local function glows(k: number, r: number, g: number, b: number)
    core.world_glow(GLOW[1] + (r - GLOW[1]) * k, GLOW[2] + (g - GLOW[2]) * k, GLOW[3] + (b - GLOW[3]) * k)
end
local function clears()
    glows(0, 0, 0, 0)
    if moved then
        core.render.world_pieces()
        core.sky_cosmos(0, 0, 1, 0)
        moved = false
    end
    if cubes then
        for i = 1, #M.LIST do core.render.blocks(900 + i) end
        cubes = false
    end
    if rolled then
        core.view_roll(0, true)
        rolled = false
    end
end
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    if w[1] == "alto" then
        local now = w[2] == "ultimo" or w[2] == "stordito"
        if now and not on then
            on, began, count, sealed, crash, grip, aim, back = true, V.t, 0, 0, 0, 0, 0, -99
            for s = 1, 4 do said[s], done[s], shown[s] = 0, false, 0 end
        end
        local is = w[2] == "stordito"
        if is ~= stun then
            grip = 0
            if is then shook = 1.2 end
            folded_now = false
        end
        stun = is
        since, till = tonumber(w[3]) or 0, tonumber(w[9]) or 0
        if on and not now then
            on, grip = false, 0
            if crash > 0 and w[2] == "buio" then back = V.clock else clears() end
        end
    elseif w[1] == "apiega" then
        local n = 0
        for s = 1, 4 do if string.sub(w[6] or "", s, s) == "1" then n += 1 end end
        for s = 1, 4 do
            said[s] = tonumber(w[1 + s]) or 0
            local is = string.sub(w[6] or "", s, s) == "1"
            if is and not done[s] then
                shook = 1.6
                last, last_n = V.clock, n
                if grip == s then grip = 0 end
            end
            done[s] = is
        end
        count, sealed, crash, folded_now = n, tonumber(w[7]) or 0, tonumber(w[8]) or 0, w[9] == "1"
    elseif w[1] == "amolla" then grip = 0 end
end)

-- What is left of him, 4 to 0.
local function left(): number return 4 - shown[1] - shown[2] - shown[3] - shown[4] end
-- How much of what comes out of him from elsewhere there still is: it goes with the first.
function D.whole(): number return if on then math.clamp(left() - 3, 0, 1) else 1 end
-- How he is drawn: taller, how wide and how thick. He grows as he lets go of being one.
function D.body(): (number, number, number)
    if not on then return 1.35, 1, 1 end
    local n = left()
    local thick, wide = math.clamp(n - 2, 0.025, 1), math.clamp(n - 1, 0.03, 1)
    return 1 + 0.35 * math.clamp((V.t - began) / 2, 0, 1) + 0.4 * (1 - wide), wide, if n < 2 then math.max(0.025, 0.03 * wide) else thick
end
-- A side can be folded now.
local function folds(): boolean return stun and crash == 0 and not folded_now end
function D.hint(): string
    if crash > 0 or not stun then return "" end
    if not folds() then return "" end
    if grip == 4 then return "Tira giù!" end
    if grip > 0 then return "Su, fino in fondo!" end
    if count == 3 then return if aim == 4 then "Tieni il tasto destro e tira giù lo sguardo" else "Guarda in alto" end
    if aim > 0 then return "È stordito! Tieni il tasto destro e alza lo sguardo: l'anello si piega" end
    return "È stordito! Voltati: c'è un lato dell'anello da piegare"
end
-- How far the ring is open again, 0 to 1, once it was a point.
function D.open(): number return if back > 0 then math.clamp((V.clock - back) / Q.OPENS, 0, 1) else 1 end
function D.takes()
    if aim == 0 or not folds() then return end
    grip, from_e, from_a, sent = aim, elev, shown[aim], 0
end
function D.drops() lets_go() end
-- How far the last side has been pulled, once it is the only one.
function D.pull(): number? return if crash > 0 then 1 elseif stun and count == 3 and not folded_now then shown[4] else nil end
-- It is all coming down, and there is room for nobody else.
function D.done(): boolean return crash > 0 and V.t > crash + 0.45 end

-- ------------------------------------------------ the seven worlds, each a cube
local N = 9
-- What each is made of: its top, its body, and what there is here and there.
local MADE: { { string } } = {
    { "sabbia", "sabbia", "assi" }, { "mattoni", "marmo_scuro", "lava" }, { "erba", "terra", "lapide" }, { "asfalto", "sabbia", "ruggine" },
    { "pavimento", "pannello", "cemento" }, { "prato", "ardesia", "pietra_b" }, { "nuvola", "nuvola", "prato" },
}
local BRIGHT: { { number } } = { { 90, 226, 236 }, { 255, 130, 60 }, { 150, 190, 255 }, { 255, 170, 80 }, { 127, 233, 255 }, { 196, 160, 110 }, { 180, 220, 255 } }
local function makes(i: number): { number }
    local q = MADE[i]
    local top, under, odd, line = core.node_id("soglia:" .. q[1]), core.node_id("soglia:" .. q[2]), core.node_id("soglia:" .. q[3]), core.node_id("soglia:riga")
    local list = table.create(N * N * N, 0)
    for y = 0, N - 1 do
        for z = 0, N - 1 do
            for x = 0, N - 1 do
                local rims = (if x % (N - 1) == 0 then 1 else 0) + (if y % (N - 1) == 0 then 1 else 0) + (if z % (N - 1) == 0 then 1 else 0)
                if rims == 0 then continue end
                local h = math.noise(x * 0.37 + i * 7.3, y * 0.41, z * 0.39)
                list[1 + x + z * N + y * N * N] = if rims > 1 then line elseif h > 0.24 then odd elseif y >= N - 2 then top else under
            end
        end
    end
    return list
end
local SIDE = 3.2                            -- of the ring's cube, and of each of them
-- Where each hangs on the ring's: its six sides, and one more under it. A four-dimensional cube, opened out.
local HANGS: { { number } } = { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 }, { -1, 0, 0 }, { 0, 0, -1 }, { 0, -1, 0 }, { 0, -2, 0 } }
local function turned(u: number): number return 0.5 * u + 0.28 * math.max(0, u - Q.SEVEN) ^ 3 end
-- How far they have gone into one another, 0 to 1, from when the seven are there; and how big it all is.
local function folded(u: number): (number, number)
    local k = math.clamp((u - Q.SEVEN) / (Q.POINT - Q.SEVEN), 0, 1)
    return soft(k * 1.7), 1 - k * k
end
local function hangs(u: number)
    local into, size = folded(u)
    local yaw = turned(u)
    local c, s = math.cos(yaw), math.sin(yaw)
    for i, h in HANGS do
        local k = soft((u - Q.THROUGH - 0.15 - i * 0.26) / 0.75)
        -- From far off, coming round.
        local far = (1 + 9 * (1 - k)) * (1 - into) * (SIDE + 0.12) * size
        local a = (1 - k) * 2.2
        local x, z = h[1] * math.cos(a) + h[3] * math.sin(a), h[3] * math.cos(a) - h[1] * math.sin(a)
        local big = if u > Q.POINT then 0.01 else SIDE / N * (1 - (0.08 + 0.05 * i) * into) * size * math.max(0.02, k)
        big = math.max(0.01, big)
        local px, py, pz = CX + (x * c + z * s) * far, G + Q.UP + h[2] * far - big * N / 2, CZ + (z * c - x * s) * far
        if cubes then core.render.blocks(900 + i, px, py, pz, yaw, big) else core.render.blocks(900 + i, px, py, pz, yaw, big, N, N, N, makes(i)) end
    end
    cubes = true
end

-- ------------------------------------------------ how it goes
local function gaze(dt: number)
    local lx, ly, lz = core.player_look(1)
    if lx == nil then return end
    elev = math.deg(math.asin(math.clamp(ly, -1, 1)))
    if grip > 0 and done[grip] then grip = 0 end
    if grip == 0 then
        aim = 0
        if not folds() then aim = 0
        elseif count == 3 then
            if V.t > sealed + Q.LEAVES and elev > 26 then aim = 4 end
        elseif V.t > since + 0.5 and elev < 72 then
            local l = math.max(0.05, math.sqrt(lx * lx + lz * lz))
            local best = 0.62
            for s, much in { lz / l, -lx / l, lx / l } do
                if not done[s] and much > best then best, aim = much, s end
            end
        end
    end
    for s = 1, 4 do
        if done[s] then
            shown[s] += (1 - shown[s]) * (1 - math.exp(-dt * 8))
            if shown[s] > 0.998 then shown[s] = 1 end
        elseif grip == s then
            local want = math.clamp(from_a + (if s == 4 then from_e - elev else elev - from_e) / Q.SPAN[s], 0, 1)
            local go = math.clamp(want - shown[s], -Q.BACK * dt, Q.RATE[s] * dt)
            shown[s] = math.clamp(shown[s] + go, 0, 1)
            if go > 0 then shook = math.max(shook, 0.22) end
            if V.clock > sent + 0.1 then
                sent = V.clock
                core.net.send(0, string.format("piega\t%d\t%.3f", s, want))
            end
        else shown[s] += (said[s] - shown[s]) * (1 - math.exp(-dt * 10)) end
    end
end
-- All of it so big, about where he stands.
local function room(k: number, up: number): Q.Move
    local m = Q.sized(k, CX, G, CZ)
    m[8] += up
    return m
end
local function ring(k: number, up: number, leaves: number)
    core.render.world_pieces(Q.pieces(shown[1], shown[2], shown[3], leaves, room(k, up)))
    moved = true
end
function D.tick(dt: number)
    if back > 0 then
        -- Out of the point again, and flat.
        local u = (V.clock - back) / Q.OPENS
        if u >= 1 then
            back = -99
            clears()
        else
            local a = 1 - soft((u - 0.2) / 0.8)
            shown[1], shown[2], shown[3] = a, a, a
            if cubes then
                for i = 1, #M.LIST do core.render.blocks(900 + i) end
                cubes = false
            end
            ring(math.max(0.02, soft(u / 0.25)), 0, math.clamp(1 - (u - 0.2) * 3, 0, 1))
            core.sky_cosmos(1 - soft(u * 2), 0.3, 0.1, -1)
        end
        return
    end
    if not on then return end
    if crash == 0 then gaze(dt) else grip, aim = 0, 0 end
    shook = math.max(0, shook - dt * 2.4)
    if shook > 0 or rolled then
        core.view_roll(math.sin(V.clock * 47) * shook * 0.55, true)
        rolled = shook > 0
    end
    if crash == 0 then
        if shown[1] + shown[2] + shown[3] < 0.002 then
            if moved then core.render.world_pieces() end
            moved = false
            return
        end
        ring(1 - (1 - Q.SMALL) * soft(shown[4]), 0, if sealed > 0 then math.clamp((V.t - sealed) / Q.LEAVES, 0, 1) else 0)
        return
    end
    local u = V.t - crash
    if u < Q.THROUGH then
        local k = math.clamp(u / Q.THROUGH, 0, 1)
        for s = 1, 4 do shown[s] = 1 end
        ring(math.max(0.02, Q.SMALL * (1 - k ^ 1.6)), Q.UP * soft(k), 1)
        core.sky_cosmos(soft(k), 0.3, 0.1, -1)
        return
    end
    core.sky_cosmos(1, 0.3, 0.1, -1)
    local _, size = folded(u)
    local half = if u > Q.POINT then 0.001 else SIDE / 2 * size * soft((u - Q.THROUGH) / 0.4)
    core.render.world_pieces(Q.planet(math.max(0.001, half), CX, G + Q.UP, CZ, turned(u), 0))
    moved = true
    hangs(u)
end
-- What it is seen by: the room's own light, and one that goes with the side that is held. Slots 7 and 8.
function D.lamps()
    if crash > 0 and V.t > crash + Q.THROUGH then
        -- From behind whoever looks; and nothing from the ring, which is not there.
        local b = if V.t > crash + Q.POINT then 0.1 else 1
        core.mist_light(7, CX + 9, G + Q.UP + 9, CZ - 22, 50, 1.1 * b, 1.0 * b, 0.9 * b)
        core.mist_light(8, CX - 14, G - 3, CZ - 20, 50, 0.4 * b, 0.5 * b, 1.0 * b)
        for k = 2, 6 do core.mist_light(k, 0, 0, 0, 0, 0, 0, 0) end
        glows(b, 0.74, 0.66, 0.86)
        return
    end
    local up = math.max(shown[1], shown[2], shown[3])
    local k = 1 - (1 - Q.SMALL) * soft(shown[4])
    glows(up, 0.50, 0.43, 0.66)
    core.mist_light(7, CX, G + 13 * k, CZ, 46, 0.26 * up, 0.21 * up, 0.32 * up)
    local s = if grip > 0 then grip else aim
    if s == 0 or s == 4 then
        core.mist_light(8, 0, 0, 0, 0, 0, 0, 0)
        return
    end
    local a = shown[s]
    local x, y, z
    if s == 1 then x, y, z = Q.point(Q.over(math.pi * a, G + Q.HALF, 0), 0, G + 11, 46)
    else
        local way = if s == 2 then -1 else 1
        x, y, z = Q.point(Q.side(-way * math.pi / 2 * a, way * 14, G), way * 30, G + 10, CZ)
    end
    local b = (if grip > 0 then 0.55 else 0.35) * (1 + 0.12 * math.sin(V.clock * 6))
    core.mist_light(8, x, y, z, if s == 1 then 44 else 30, 1.0 * b, 0.72 * b, 0.35 * b)
end

-- ------------------------------------------------ what is drawn
-- The corners of a four-dimensional cube, turned in two of the ways only it can turn, seen from here.
local function wires(size: number, a: number, alpha: number)
    local at = table.create(16) :: { { number } }
    local c1, s1, c2, s2 = math.cos(a), math.sin(a), math.cos(a * 0.63), math.sin(a * 0.63)
    for n = 0, 15 do
        local x, y = (if n % 2 == 0 then -1 else 1), (if n // 2 % 2 == 0 then -1 else 1)
        local z, w = (if n // 4 % 2 == 0 then -1 else 1), (if n // 8 == 0 then -1 else 1)
        local x2, w2 = x * c1 - w * s1, x * s1 + w * c1
        local z2, w3 = z * c2 - w2 * s2, z * s2 + w2 * c2
        local k = 2.6 / (3.6 - w3) * size
        at[n + 1] = { x2 * k, y * k, z2 * k }
    end
    for n = 0, 15 do
        for bit = 0, 3 do
            if n // 2 ^ bit % 2 == 1 then continue end
            local p, q = at[n + 1], at[n + 2 ^ bit + 1]
            for i = 0, 11 do
                local u = i / 12
                local s = 0.10 + 0.05 * math.sin(V.clock * 9 + i + n)
                box(CX + p[1] + (q[1] - p[1]) * u, G + Q.UP + p[2] + (q[2] - p[2]) * u, CZ + p[3] + (q[3] - p[3]) * u, s, s, s, 255, if bit == 3 then 150 else 226, if bit == 3 then 250 else 150, alpha)
            end
        end
    end
end
local function comes_down(u: number)
    local y = G + Q.UP
    if u < Q.THROUGH then return end
    -- What everybody stands on: there is nothing else.
    for _, p in core.players() do
        local px, _, pz = core.player_pos(p)
        if px then
            box(px, G - 0.1, pz, 1.7, 0.16, 1.7, 40, 30, 62, 255)
            box(px, G - 0.03, pz, 1.4, 0.06, 1.4, 190, 130, 255, 220)
        end
    end
    local into, size = folded(u)
    if u < Q.POINT then
        for i = 1, #M.LIST do
            local t = (u - Q.THROUGH - 0.15 - i * 0.26 - 0.70) / 0.5
            local c = BRIGHT[i]
            if t > 0 and t < 1 then fx("glow", CX, y, CZ, 9 * (1 - t), c[1], c[2], c[3], 210 * (1 - t) // 1, t) end
        end
        if u > Q.SEVEN - 1.1 then wires(SIDE * 1.7 * size, u * 1.1 + into * 3, 255 * soft((u - Q.SEVEN + 1.1) / 0.8) // 1) end
        -- And everything there is comes in.
        for n = 0, 89 do
            local k = (u * 0.55 + n * 0.0713) % 1
            local a, b = n * 2.39996, math.asin((n * 0.618 % 1) * 2 - 1)
            local r = 30 * (1 - k) ^ 1.6 + 1
            local s = 0.05 + 0.16 * (1 - k)
            box(CX + math.cos(a + k * 2) * math.cos(b) * r, y + math.sin(b) * r, CZ + math.sin(a + k * 2) * math.cos(b) * r, s, s, s, 214, 180, 255, 255 * k // 1)
        end
        fx("glow", CX, y, CZ, 3 + 7 * into, 255, 214, 150, 150 * into // 1, 0.2)
    else
        local k = math.clamp((u - Q.POINT) / (Q.LONG - Q.POINT), 0, 1)
        fx("glow", CX, y, CZ, 0.35 + 0.2 * math.sin(u * 30) * k, 255, 244, 220, 255, 0.2)
        box(CX, y, CZ, 0.07, 0.07, 0.07, 255, 255, 255, 255)
        if k < 0.6 then fx("ring", CX, y, CZ, 16, 255, 220, 160, 255, k / 0.6) end
    end
end
local COLOUR = { { 255, 206, 110 }, { 120, 226, 255 }, { 214, 140, 255 } }
function D.draw(id: number, hx: number, hy: number, hz: number)
    if back > 0 then
        local u = (V.clock - back) / Q.OPENS
        if u < 0.7 then
            fx("ring", CX, G + 1, CZ, 40, 255, 226, 170, 255, u / 0.7)
            fx("sparks", CX, G + 2, CZ, 16, 255, 220, 150, 255, u / 0.7)
        end
        return
    end
    if not on then return end
    if crash > 0 then
        comes_down(V.t - crash)
        return
    end
    -- The lines it folds along: as far as one can go, while he fights; and lit up when he cannot.
    local now = folds() and count < 3
    for s = 1, 3 do
        if done[s] then continue end
        local c = COLOUR[s]
        local held = grip == s or (grip == 0 and aim == s)
        local b = if held then 255 elseif now then (190 + 60 * math.sin(V.clock * 7 + s)) // 1 else 90
        local w = if held then 0.30 elseif now then 0.20 else 0.08
        if s == 1 then box(0, G + 0.04, -36, 28, 0.05, w, c[1], c[2], c[3], b) else box(if s == 2 then -14 else 14, G + 0.04, CZ, w, 0.05, 28, c[1], c[2], c[3], b) end
        if now or shown[s] > 0.01 then
            local a = (if held then 200 elseif now then 130 + 40 * math.sin(V.clock * 5 + s) else 90 + 130 * math.sin(shown[s] * math.pi)) // 1
            if s == 1 then fx("aurora", -14, G, -36, 3.5, c[1], c[2], c[3], a, 0.5, 14, G, -36)
            else
                local x = if s == 2 then -14 else 14
                fx("aurora", x, G, -64, 3.5, c[1], c[2], c[3], a, 0.5, x, G, -36)
            end
        end
    end
    -- Two threads of light, from whoever is at it to what they hold.
    local ex, ey, ez = core.render.eye()
    local lx, _, lz = core.player_look(1)
    if grip > 0 and ex and ey and ez and lx then
        local l = math.max(0.05, math.sqrt(lx * lx + lz * lz))
        local c = COLOUR[grip] or { 255, 236, 200 }
        for i = -1, 1, 2 do
            -- To their right, and to their left.
            local rx, rz = -lz / l * i, lx / l * i
            local x, y, z
            if grip == 1 then x, y, z = Q.point(Q.over(math.pi * shown[1], G + Q.HALF, 0), rx * 14, G, 56)
            elseif grip == 4 then x, y, z = CX + lx / l * 3 + rx * 5, G + 28 * (1 - (1 - Q.SMALL) * soft(shown[4])), CZ + lz / l * 3 + rz * 5
            else
                local way = if grip == 2 then -1 else 1
                x, y, z = Q.point(Q.side(-way * math.pi / 2 * shown[grip], way * 14, G), way * 40, G, CZ + rz * 9)
            end
            fx("beam", ex + rx * 0.6, ey - 0.5, ez + rz * 0.6, 0.05, c[1], c[2], c[3], 170, 0.3, x, y, z)
            fx("glow", x, y, z, 2.2, c[1], c[2], c[3], 220, 0.2)
        end
    end
    if stun or count > 0 then core.outline(id, if stun then 255 else 236, if stun then 214 else 120, if stun then 110 else 255, 2) end
    if stun and not folded_now then
        -- Stunned: pieces of him going round where his head is.
        local up = if count == 3 then 2.6 else 2.2
        for k = 0, 6 do
            local a = V.clock * 4 + k * 2 * math.pi / 7
            box(hx + math.cos(a) * 0.8, hy + up + 0.12 * math.sin(a * 2), hz + math.sin(a) * 0.8, 0.16, 0.16, 0.16, 255, 214, 110, 255)
        end
        fx("beam", hx, hy + 2.6, hz, 0.35, 255, 214, 130, 70, 0.3, hx, hy + 26, hz)
        fx("ring", hx, hy + 0.1, hz, 3, 255, 206, 100, 230, V.clock % 0.9 / 0.9)
    end
    local ago = V.clock - last
    if ago < 0.8 then
        fx("ring", hx, hy + 0.2, hz, 15, 255, 220, 160, 255, ago / 0.8)
        fx("glow", hx, hy + 1.5, hz, 6 * (1 - ago / 0.8), 255, 220, 160, 255 * (1 - ago / 0.8) // 1, ago)
    end
    -- A line of him, and then hardly that.
    local n = left()
    if n < 1.5 then
        local b = math.clamp((1.5 - n) * 2, 0, 1)
        local tall = 3.4 * (1 - 0.8 * soft(shown[4]))
        box(hx, hy + tall / 2, hz, 0.05, tall, 0.05, 255, 226, 180, 255 * b // 1)
        fx("glow", hx, hy + tall / 2, hz, 1.3, 255, 190, 110, 170 * b // 1, 0.2)
    end
end
function D.hud()
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    if back > 0 then
        local u = V.clock - back
        if u < 0.9 then core.hud.rect(0.5, 0.5, 4, 1.2, 255, 250, 240, 255 * (1 - u / 0.9) // 1) end
        return
    end
    if not on then return end
    if crash > 0 then
        local u = V.t - crash
        local a = if u < Q.THROUGH then soft((u - 0.35) / 0.4) else 1 - soft((u - Q.THROUGH) / 0.55)
        if a > 0 then core.hud.rect(0.5, 0.5, 4, 1.2, 255, 246, 230, 255 * a // 1) end
    end
    if stun and crash == 0 and not folded_now then
        -- How long he stays down.
        local f = math.clamp((till - V.t) / math.max(0.1, till - since), 0, 1)
        core.hud.rect(0.5, 0.083, 0.364, 0.014, 10, 6, 18, 190)
        core.hud.rect(0.5, 0.083, 0.36 * f, 0.009, 255, 206, 100, 245)
    end
    -- How many dimensions he still has.
    local n = if crash > 0 then 0 else left()
    for k = 1, 4 do
        local f = math.clamp(n - k + 1, 0, 1)
        local x = 0.5 + (k - 2.5) * 0.075 * wide
        core.hud.rect(x, 0.152, 0.068, 0.012, 10, 6, 18, 190)
        if f > 0 then core.hud.rect(x - 0.032 * (1 - f) * wide, 0.152, 0.064 * f, 0.008, 214, 140, 255, 245) end
    end
    local ago = V.clock - last
    local fresh = V.t - since
    if stun and fresh < 1.4 and not folded_now then
        core.hud.text(0.5, 0.27, "Stordito!", 0.09 + 0.08 * math.max(0, 0.2 - fresh), 1, 255, 214, 110, 255 * math.clamp((1.4 - fresh) / 0.5, 0, 1) // 1)
    end
    if ago < 1.5 and crash == 0 and (folded_now or not stun) then
        local a = 255 * math.clamp((1.5 - ago) / 0.6, 0, 1) // 1
        core.hud.text(0.5, 0.30, `{4 - last_n}D`, 0.12 + 0.10 * math.max(0, 0.25 - ago), 1, 255, 230, 180, a)
    end
end
return D
