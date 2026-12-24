--!strict
-- The Road Eater's own shape, the same on the server and on every player's
-- machine: a line laid through the ground and out of it, which all of it
-- follows as a snake does. divoratore.luau lays the line and says how far along
-- it the head is; divora.luau draws the pieces on it.
--
-- The line is said by its places: how far up the road, how far aside of it, how
-- high the worm's middle is there.
local L = require("./layout")
local V = {}
export type Place = { z: number, side: number, y: number }
-- A piece of it thrown aside for a moment: `at` metres behind the head.
export type Swing = { at: number, dir: number, t: number, wait: number }

V.Y = L.G + 1
V.UP = V.Y + 3.1                 -- its middle when it runs on the road
V.DOWN = V.Y - 9                 -- and under the sand
V.EACH, V.NECK, V.N = 8.7, 7.6, 20
V.LONG = V.NECK + V.EACH * V.N
V.HALF = 2.4                     -- half as wide as it is
V.CISTERNS = { 4, 8, 12, 16 }
V.TOBIA = 9                      -- the piece he stands on

function V.kind(i: number): string
    return if i == V.N then "coda" elseif table.find(V.CISTERNS, i) then "cisterna" else "cassone"
end
-- How far behind the head a piece's middle is.
function V.behind(i: number): number return V.NECK + (i - 0.5) * V.EACH end

function V.road(z: number): number
    local a = math.floor(z)
    local q = z - a
    return L.road(a) * (1 - q) + L.road(a + 1) * q
end
-- Aside of the road, and how high, at that z.
function V.line(places: { Place }, z: number): (number, number)
    local n = #places
    if n == 0 then return 0, V.DOWN end
    if z <= places[1].z then return places[1].side, places[1].y end
    if z >= places[n].z then return places[n].side, places[n].y end
    for i = n - 1, 1, -1 do
        local a = places[i]
        if z < a.z then continue end
        local b = places[i + 1]
        local q = (z - a.z) / math.max(b.z - a.z, 0.01)
        q = q * q * (3 - 2 * q)
        return a.side + (b.side - a.side) * q, a.y + (b.y - a.y) * q
    end
    return 0, V.DOWN
end
-- Which way it goes there: its nose.
function V.heading(places: { Place }, head: number, w: Swing?): (number, number)
    local ax, _, az = V.point(places, head, 0, w)
    local bx, _, bz = V.point(places, head, 5, w)
    local l = math.max(math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2), 0.01)
    return (ax - bx) / l, (az - bz) / l
end
V.OUT = 6.2
function V.swung(w: Swing?, behind: number): number
    if w == nil or w.t < w.wait then return 0 end
    local q = (w.t - w.wait) / 0.95
    if q > 1 then return 0 end
    local far = math.abs(behind - w.at) / 30
    if far > 1 then return 0 end
    return w.dir * V.OUT * math.sin(q * math.pi) * math.cos(far * math.pi / 2) ^ 2
end
-- Where its middle line is, that far behind a head at `head`.
function V.point(places: { Place }, head: number, behind: number, w: Swing?): (number, number, number)
    local z = head - behind
    local side, y = V.line(places, z)
    return V.road(z) + side + V.swung(w, behind), y, z
end
-- The fan of fire out of its mouth: seven lanes, about straight ahead.
V.LANES = 7
function V.lane(k: number): number return (k - 4) * 0.31 end
V.REACH = 34
return V
