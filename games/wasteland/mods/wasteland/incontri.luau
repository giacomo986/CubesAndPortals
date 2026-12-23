--!strict
-- Which of the companies is met where, along the road. Each place has its own
-- two: the first time the first one alone, to learn it; then with the other,
-- which makes it harder; then as it comes.
--
--   the buried stretch, from the bus to the last of the wrecks: Lo Spurgo, La Fila (fire takes its seats)
--   the fort: Il Palo, Il Tamburino (whose raiders strike on the beat)
--   the open road, beyond the pump: I Trainati, Il Casellante (whose legs catch their chain)
local L = require("./layout")
local W = require("./banda")
local M = {}
M.companies = {} :: { [string]: (number, number, number) -> boolean }
type Place = { name: string, first: string, second: string }
local PLACES: { Place } = {
    { name = "sepolta", first = "spurgo", second = "fila" },
    { name = "forte", first = "palo", second = "tamburino" },
    { name = "aperta", first = "trainati", second = "casellante" },
}
local function place_of(x: number, z: number): Place?
    local F = L.PLACES.fort
    if (x - F.x) ^ 2 + (z - F.z) ^ 2 < 46 * 46 then return PLACES[2] end
    if z > L.PLACES.bus.z - 14 and z < 300 then return PLACES[1] end
    if z > 100 and z < L.PLACES.church.z - 40 then return PLACES[3] end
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
local met: { [number]: { [string]: number } } = {}
local due: { [number]: number } = {}
local owed = 0.0
table.insert(W.steps, function(dt: number)
    owed += dt
    if owed < 1 then return end
    owed -= 1
    for _, p in core.players() do
        local x, _, z = core.player_pos(p)
        if x == nil then continue end
        local place = place_of(x, z)
        due[p] = (due[p] or 6) - 1
        if place == nil or due[p] > 0 then continue end
        due[p] = 6
        if W.count(x, z, 60) > 0 then continue end
        local seen = met[p] or {}
        met[p] = seen
        local n = seen[place.name] or 0
        local first = n ~= 1 and (n == 0 or math.random() < 0.7) or n == 1
        local second = n == 1 or n > 1 and (not first or math.random() < 0.4)
        local came = first and M.calls(place.first, p)
        came = second and M.calls(place.second, p) or came
        if came then
            seen[place.name] = n + 1
            due[p] = 45 + math.random() * 25
        end
    end
end)
return M
