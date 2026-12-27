--!strict
-- The seven worlds the last enemy is fought in, all in this one, 800 nodes
-- apart: what each is made of, which cut of the body stands in it, and how that
-- cut moves. The same on the server and on a player's machine, by the same
-- clock: a shot is judged where the cube is seen.
local C = require("./corpo")
local L = require("./layout")
local P = require("./strada_pianta")
local Y = require("./cimi_pianta")
local M = {}
M.R = 30                                    -- an arena, from its middle
M.CHANGE = 2.4                              -- seconds from one cut to the next
M.CORE = 12                                 -- hits on the core for its notch
M.NOTCHES = 9                               -- the seven here, the belly, the tallest

export type World = {
    id: string, name: string, x: number, shut: number, open: number, scale: number, y: number, z: number,
    mist: { number }, lamp: { number },
}
-- shut and open: the cut with the core hidden, and with it bare. y, z: the
-- middle of the body's base, from the arena's.
M.LIST = {
    { id = "secca", name = "La Secca", x = 0, shut = 1, open = 4, scale = 2.3, y = -20, z = -92, mist = { 0.055, 0.115, 0.130, 0.0058 }, lamp = { 0.55, 1.0, 1.0 } },
    { id = "cripta", name = "La cripta", x = 0, shut = 3, open = 4, scale = 1.5, y = -4, z = -52, mist = { 0.060, 0.018, 0.010, 0.0035 }, lamp = { 1.6, 0.75, 0.35 } },
    { id = "cimitero", name = "Il cimitero", x = 0, shut = 6, open = 4, scale = 1.5, y = -4, z = -52, mist = { 0.026, 0.034, 0.052, 0.0045 }, lamp = { 0.7, 0.8, 1.25 } },
    { id = "wasteland", name = "La wasteland", x = 0, shut = 6, open = 5, scale = 1.5, y = -4, z = P.Z, mist = { 0.110, 0.058, 0.026, 0.0045 }, lamp = { 1.5, 1.0, 0.6 } },
    { id = "laboratorio", name = "Il laboratorio", x = 0, shut = 3, open = 4, scale = 1.5, y = -3, z = -52, mist = { 0.022, 0.030, 0.040, 0.0030 }, lamp = { 0.95, 1.1, 1.25 } },
    { id = "basoalth", name = "La valle di Basoalth", x = 0, shut = 2, open = 4, scale = 1.6, y = -4, z = -54, mist = { 0.062, 0.052, 0.034, 0.0040 }, lamp = { 1.25, 1.05, 0.75 } },
    { id = "isole", name = "Le isole delle nuvole", x = 0, shut = 2, open = 4, scale = 2.4, y = 31, z = -12, mist = { 0.105, 0.150, 0.215, 0.0026 }, lamp = { 1.0, 1.2, 1.5 } },
} :: { World }
for i, w in M.LIST do w.x = 800 * i end

-- What a portal goes from, on the ring, and to: middle, and which way it faces.
function M.gate(i: number): (number, number, number)
    local x = (i - 4) * 9
    return x + 0.5, L.G + 3, math.floor(math.sqrt(46 * 46 - x * x)) + 0.5
end
function M.back(i: number): (number, number, number) return M.LIST[i].x + 0.5, L.G + 3, 26.5 end
-- Bruno's doors, on an arena's two sides (side 1 and -1).
function M.door(i: number, side: number): (number, number, number)
    -- Against the walls, in the laboratory's room; at the quay's ends, in the Secca.
    if M.LIST[i].id == "secca" then return M.LIST[i].x + side * 11 + 0.5, L.G + 2.5, 21.5 end
    return M.LIST[i].x + side * (if M.LIST[i].id == "laboratorio" then 16 else 21) + 0.5, L.G + 2.5, 8.5
end

-- The way through the wall between the graveyard and the wasteland, from either side, and which way it looks.
function M.wall(i: number): (number, number, number, number)
    if i == Y.I then return M.LIST[i].x + Y.THROUGH[1] + 0.5, L.G + 3, Y.THROUGH[2] + 0.5, 1 end
    return M.LIST[P.I].x + P.THROUGH[1] + 0.5, L.G + 3, P.THROUGH[2] + 0.5, -1
end

-- Which arena that place is in, or 0 for the ring.
-- (or for the belly, which is past them all: ventre.luau).
function M.where(x: number): number
    local i = math.max(0, math.floor(x / 800 + 0.5))
    return if i > #M.LIST then -1 else i
end

-- How a world's fight stands: from which cut to which, since when, and how
-- much of the core is gone; the wasteland's wall turns, and how.
export type State = { from: number, form: number, at: number, core: number, turn: P.Turn? }

-- The middle of the body's base at t, how wide a cube of it is, and how far it is turned.
function M.body(i: number, s: State, t: number): (number, number, number, number, number)
    local w = M.LIST[i]
    local x, y, z = w.x + 0.5, L.G + 1 + w.y, w.z
    if w.id == "isole" then y -= 9 * s.core / M.CORE + math.sin(t * 0.3) * 1.2   -- it comes down
    elseif w.id == "secca" then y += math.sin(t * 0.5) * 0.8 end
    return x, y, z, w.scale, P.turn(s.turn, t)
end
-- How it is cut at t.
function M.cut(i: number, s: State, t: number): { number }
    local k = math.clamp((t - s.at) / M.CHANGE, 0, 1)
    k = k * k * (3 - 2 * k)
    local a, b, c = C.CUTS[s.from], C.CUTS[s.form], {}
    for n = 1, 7 do c[n] = a[n] + (b[n] - a[n]) * k end
    c[4] += math.sin(t * 0.55) * 0.3
    c[5] += math.sin(t * 0.31) * 0.018
    c[7] += math.cos(t * 0.23) * 0.018
    if M.LIST[i].id == "laboratorio" then
        -- The cage of the laboratory never stops turning, but while it is held (labo.luau).
        local free = if s.form == M.LIST[i].open then 1 - k else 1
        c[5] += math.sin(t * 0.5) * 0.24 * free
        c[6] += math.sin(t * 0.37) * 0.16 * free
    end
    return c
end
return M
