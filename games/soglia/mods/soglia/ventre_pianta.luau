--!strict
-- The belly (ventre.luau): five pieces of eaten worlds inside the last enemy,
-- one after the other along z, none of them joined to the next: every mouth of a room
-- goes a few steps into the dark and folds back onto the beginning of a room, the
-- next one or the same. Places are from the belly's middle, heights from the
-- ground (what is walked on is 1).
local P = {}
P.X = 6400
P.DEEP = 8                                  -- a mouth, from the room to its end
P.FOLD = 5.4                                -- how far into it space folds
export type Room = { z: number, half: number, high: number, floor: string, wall: string, roof: string, boxes: { { any } } }
-- boxes: x, y and z from and to, from the room's middle, and of what.
P.ROOMS = {
    -- The backrooms.
    { z = 0, half = 10, high = 5, floor = "moquette", wall = "parati", roof = "pannello", boxes = {
        { -6, -5, 1, 5, -6, -5, "parati" }, { 5, 6, 1, 5, -6, -5, "parati" }, { -6, -5, 1, 5, 5, 6, "parati" }, { 5, 6, 1, 5, 5, 6, "parati" },
        { -10, -7, 1, 5, 4, 4, "parati" }, { 7, 10, 1, 5, -4, -4, "parati" },
    } },
    -- The deck of a ship that burned.
    { z = -44, half = 10, high = 9, floor = "assi", wall = "pelle", roof = "pelle_b", boxes = {
        { 4, 5, 1, 9, 4, 5, "albero" }, { -7, 5, 6, 6, 4, 4, "albero" }, { -10, -10, 1, 2, -10, -3, "assi" }, { -10, -10, 1, 2, 3, 10, "assi" }, { 10, 10, 1, 2, -10, -3, "assi" }, { 10, 10, 1, 2, 3, 10, "assi" },
        { -8, -7, 1, 2, 6, 7, "assi" }, { -7, -6, 1, 1, 7, 8, "assi" }, { 6, 8, 1, 1, -8, -7, "albero" }, { 8, 8, 1, 1, -6, -6, "brace" }, { -8, -8, 1, 1, -8, -8, "brace" }, { -8, -6, 1, 1, -6, -6, "albero" },
    } },
    -- A test chamber.
    { z = -88, half = 10, high = 9, floor = "pavimento", wall = "camera", roof = "camera", boxes = {
        { -7, -5, 1, 2, 4, 6, "pannello" }, { 5, 7, 1, 2, -6, -4, "pannello" }, { 5, 6, 1, 1, 6, 7, "camera" }, { -6, -5, 1, 1, -6, -5, "camera" },
        { -10, -9, 5, 5, -10, 10, "camera" }, { 9, 10, 5, 5, -10, 10, "camera" },
    } },
    -- Somebody's cellar, full of crates.
    { z = -132, half = 10, high = 6, floor = "mattone", wall = "mattone", roof = "pietra", boxes = {
        { -7, -6, 1, 6, -7, -6, "pietra" }, { 6, 7, 1, 6, -7, -6, "pietra" }, { -7, -6, 1, 6, 6, 7, "pietra" }, { 6, 7, 1, 6, 6, 7, "pietra" },
        { 8, 10, 1, 2, 4, 6, "assi" }, { 9, 10, 3, 3, 4, 5, "assi" }, { -10, -9, 1, 1, -5, -3, "assi" }, { -10, -9, 1, 2, 8, 10, "assi" }, { 4, 4, 1, 1, 8, 9, "assi" },
    } },
    -- Home: the square of the sandbox, and nobody in it.
    { z = -196, half = 21, high = 15, floor = "prato", wall = "pelle", roof = "pelle_b", boxes = {
        { -1, 1, 0, 0, -21, 21, "ghiaia" }, { -21, 21, 0, 0, -1, 1, "ghiaia" }, { -4, 4, 0, 0, -4, 4, "ghiaia" },
        { -2, 2, 1, 1, -2, -2, "pietra" }, { -2, 2, 1, 1, 2, 2, "pietra" }, { -2, -2, 1, 1, -1, 1, "pietra" }, { 2, 2, 1, 1, -1, 1, "pietra" }, { 0, 0, 1, 3, 0, 0, "pietra" },
        { -13, -13, 1, 5, 9, 9, "albero" }, { -15, -11, 5, 6, 7, 11, "erba" }, { -14, -12, 7, 7, 8, 10, "erba" },
        { 13, 13, 1, 4, -11, -11, "albero" }, { 11, 15, 4, 5, -13, -9, "erba" }, { 12, 14, 6, 6, -12, -10, "erba" },
        { 10, 16, 1, 4, 14, 14, "assi" }, { 10, 16, 1, 4, 8, 8, "assi" }, { 16, 16, 1, 4, 9, 13, "assi" }, { 10, 10, 3, 4, 9, 13, "assi" }, { 10, 10, 1, 2, 9, 10, "assi" }, { 10, 10, 1, 2, 12, 13, "assi" },
        { 9, 17, 5, 5, 7, 15, "mattone" }, { 11, 15, 6, 6, 8, 14, "mattone" },
        { -2, -2, 1, 5, -14, -14, "pietra_b" }, { 2, 2, 1, 5, -14, -14, "pietra_b" }, { -2, 2, 5, 5, -14, -14, "riga" },
        { -13, -10, 1, 1, -12, -12, "assi" }, { -13, -10, 1, 1, 0, 0, "assi" },
    } },
} :: { Room }
P.LAST = #P.ROOMS
P.DOOR = { 0.5, 1, -13.5 }                   -- the frame in the square: where the way out opens, from its middle
P.BOX = { -24, 24, -222, 21 }
-- Where whoever comes into a room is put, from its middle.
function P.start(k: number): number return P.ROOMS[k].half + 6.5 end

-- The mouths of a room: 1 on the left, 2 ahead, 3 on the right; which way each goes.
P.WAYS = { { -1, 0 }, { 0, -1 }, { 1, 0 } }
-- Which mouth a place in a room is in, how far in, and how far to the side.
function P.mouth(k: number, x: number, z: number): (number, number, number)
    local h = P.ROOMS[k].half + 1
    if x < 0.5 - h then return 1, 0.5 - h - x + 0.5, 0.5 - z end
    if z < 0.5 - h then return 2, 0.5 - h - z + 0.5, x - 0.5 end
    if x > h + 0.5 then return 3, x - h - 0.5 + 0.5, z - 0.5 end
    return 0, 0, 0
end
-- In which room that is, or 0.
function P.room(z: number): number
    for k, r in P.ROOMS do if z < r.z + r.half + P.DEEP + 3 and z > r.z - r.half - P.DEEP - 3 then return k end end
    return 0
end

local function hash(x: number, y: number, z: number): number
    local h = (x * 73856093 + y * 19349663 + z * 83492791) % 1048576
    return h * (h * 15731 % 1048576 + 789221) % 1048576 / 1048576
end
-- What is in one of its cells: nothing (nil) where it is hollow, or outside.
local function hollow(r: Room, last: boolean, x: number, y: number, z: number, grow: number): boolean
    local h = r.half + grow
    if y < 1 - grow then return false end
    if x >= -h and x <= h and z >= -h and z <= h and y <= r.high + grow then return true end
    if y > 4 + grow then return false end
    local far = r.half + P.DEEP + grow
    if math.abs(x) <= 1 + grow and z > 0 and z <= far then return true end
    if last then return false end
    return (math.abs(x) <= 1 + grow and z < 0 and z >= -far) or (math.abs(z) <= 1 + grow and math.abs(x) <= far)
end
function P.cell(x: number, y: number, wz: number): string?
    local k = P.room(wz)
    if k == 0 then return nil end
    local r, last = P.ROOMS[k], k == P.LAST
    local z = wz - r.z
    for _, b in r.boxes do
        if x >= b[1] and x <= b[2] and y >= b[3] and y <= b[4] and z >= b[5] and z <= b[6] then return b[7] end
    end
    if hollow(r, last, x, y, z, 0) or not hollow(r, last, x, y, z, 1) then return nil end
    local inside = math.abs(x) <= r.half + 1 and math.abs(z) <= r.half + 1
    -- In patches, what ate it shows through; and it is all that the mouths are made of.
    if not inside or (hash(x // 3, y // 3, wz // 3) < 0.2 and not (last and y == 0)) then return if hash(x, y, wz) < 0.3 then "pelle_b" else "pelle" end
    if y == 0 then return r.floor end
    if y > r.high then return if r.roof == "pannello" and (x % 6 ~= 0 or wz % 6 ~= 0) then "camera" else r.roof end
    return r.wall
end
return P
