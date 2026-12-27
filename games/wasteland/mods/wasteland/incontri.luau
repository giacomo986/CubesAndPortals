--!strict
-- Which of the companies is met where, along the road. Each place has its own
-- two: first one alone, to learn it; then the other; then both, which is
-- harder. And that is all of them: beaten, they do not come again (conta.luau).
--
--   the buried stretch, from the bus to the last of the wrecks: Lo Spurgo, La Fila (fire takes its seats)
--   the fort: Il Palo, Il Tamburino (whose raiders strike on the beat)
--   the open road, beyond the pump: I Trainati, Il Casellante (whose legs catch their chain)
local L = require("./layout")
local W = require("./banda")
local A = require("./conta")
local M = {}
M.companies = {} :: { [string]: (number, number, number) -> boolean }
A.meets("sepolta", { { 0, "spurgo" }, { 0, "fila" }, { 0, "spurgo", "fila" } })
A.meets("forte", { { 0, "palo" }, { 0, "tamburino", "moltiplicato", "moltiplicato", "moltiplicato" }, { 0, "palo", "tamburino", "moltiplicato", "moltiplicato" } })
A.meets("aperta", { { 0, "trainati" }, { 0, "casellante" }, { 0, "trainati", "casellante" } })
local function place_of(x: number, z: number): string?
    local F = L.PLACES.fort
    if (x - F.x) ^ 2 + (z - F.z) ^ 2 < 46 * 46 then return "forte" end
    if z > L.PLACES.bus.z - 14 and z < 300 then return "sepolta" end
    if z > 100 and z < L.PLACES.church.z - 40 then return "aperta" end
    return nil
end
-- In front of them if there is room, and never on top of anybody.
function M.calls(name: string, p: number): boolean
    local x, y, z = core.player_pos(p)
    if x == nil then return false end
    local a, _, c = core.player_look(p)
    local look = math.atan2(c or 1, a or 0)
    for i = 0, 11 do
        local o = look + (if i % 2 == 0 then 1 else -1) * (i // 2 + i % 2) * 0.5
        for _, r in { 15, 11, 8 } do
            local ax, az = x + math.cos(o) * r, z + math.sin(o) * r
            local h = W.floor(ax, y, az)
            if h == nil or math.abs(h - y) > 4 then continue end
            if name ~= "trainati" and not W.open(x, y + 1.5, z, ax, h + 1.5, az) then continue end
            if M.companies[name](ax, h, az) then return true end
        end
    end
    return false
end
local due: { [number]: number } = {}
local owed = 0.0
local last: { [number]: { m: A.Meeting, x: number, z: number } } = {}
table.insert(W.steps, function(dt: number)
    owed += dt
    if owed < 1 then return end
    owed -= 1
    for _, p in core.players() do
        local x, _, z = core.player_pos(p)
        if x == nil then continue end
        local place = place_of(x, z)
        due[p] = (due[p] or 6) - 1
        if place == nil or due[p] > 0 or W.quiet(x, z) then continue end
        due[p] = 6
        if W.count(x, z, 60) > 0 then continue end
        local m = A.next(place, 0)
        local was = last[p]
        if m == nil or was and was.m ~= m and (was.x - x) ^ 2 + (was.z - z) ^ 2 < 20 * 20 then continue end
        if A.brings(m, function(what) return M.calls(what, p) end) then
            last[p] = { m = m, x = x, z = z }
            due[p] = 45 + math.random() * 25
        end
    end
end)
return M
