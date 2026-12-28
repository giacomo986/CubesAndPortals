--!strict
-- The laboratory's ground, for its battle (labo.luau): a room as high as it is
-- wide, open towards the cage, which turns a quarter at a time about the line
-- that goes to the core. Each of its four sides is a floor in its turn, with
-- things of its own standing on it and one brake. The shell does not change
-- when it turns: only what stands on the sides is moved.
--
-- A side's own places: u across it (-16..16), h over it (1 is stood in), z as in
-- the arena. What stands there stays within 8 of its middle and 8 high, so that
-- no side is in the way of the next.
local P = {}
P.I = 5                                     -- its place in mondi.luau's list
P.HALF, P.MID = 16, 17                      -- cells from the axis to a wall; the axis, over G
P.WARN, P.TURN = 2.2, 1.3                   -- seconds from the alarm to the turn, and of the turn
P.PAD = { 0.5, -24.5 }                      -- what throws one into the cage, x and z
P.SHELF = { -4, 4, 13, -44, -37 }           -- what one lands on there: x from and to, y, z from and to
P.DADO = { 7.5, -21.5 }
P.IN_CAGE = -36                             -- from here on it is inside
-- Dado thrown as a die (labo.luau, labo_tiro.luau): how near one takes him up; seconds he takes to fold, to fly to the core, to
-- fall on it once the room has gone over, and from it to a wall; how long he keeps to a wall; how many walls.
P.FOLDS, P.FLIES, P.ROLLS, P.DROPS, P.HOPS, P.STAYS, P.WALLS = 0.55, 0.9, 0.55, 0.45, 0.6, 1.6, 5
P.WIDE, P.GROWS = 1.15, 1.33                -- his side, and by how much he grows each time the room is turned under him
P.CORE_AT = { 0.5, 17.5, -52 }
P.CORE_R, P.CAGE_R = 6.4, 14.2
function P.wide(good: number): number return P.WIDE * P.GROWS ^ good end
-- At the end, from when he leaves the core: a one; a six; and in.
P.ONE, P.SIX, P.SLAMS, P.HOME = 1.5, 2.5, 3.3, 1.5
P.BLOWS = { 3.5, 4.1 }
local FRONT, BACK = -28, 28

type Box = { number | string }
type Side = { brake: { number }, boxes: { { any } } }
P.SIDES = {
    -- Steps.
    { brake = { 0, 6, -10 }, boxes = {
        { -4, 4, 1, 1, -13, 3, "pannello" }, { -4, 4, 2, 2, -13, 0, "pannello" }, { -4, 4, 3, 3, -13, -3, "pannello" }, { -4, 4, 4, 4, -13, -5, "pannello" }, { -4, 4, 5, 5, -13, -7, "camera" },
        { -8, -7, 1, 3, 8, 13, "ruggine" }, { 7, 8, 1, 3, 8, 13, "ruggine" }, { -8, -7, 4, 4, 9, 10, "riga" }, { 7, 8, 4, 4, 9, 10, "riga" }, { -1, 1, 0, 0, -16, 18, "riga" } } },
    -- Pillars, each a jump higher than the last.
    { brake = { -5, 8, -8 }, boxes = {
        { -7, -5, 1, 1, 12, 14, "camera" }, { -3, -1, 1, 2, 11, 13, "camera" }, { 1, 3, 1, 3, 9, 11, "camera" }, { 5, 7, 1, 4, 6, 8, "camera" },
        { 5, 7, 1, 5, 1, 3, "camera" }, { 1, 3, 1, 6, -3, -1, "camera" }, { -3, -1, 1, 7, -6, -4, "camera" }, { -6, -4, 1, 7, -10, -7, "pannello" }, { -8, -7, 0, 0, -16, 18, "riga" }, { 7, 8, 0, 0, -16, 18, "riga" } } },
    -- Ducts: a way in, and back and forth to the end.
    { brake = { 4, 1, -12 }, boxes = {
        { -8, -8, 1, 3, -15, 6, "cemento" }, { 8, 8, 1, 3, -15, 6, "cemento" }, { -8, 8, 1, 3, -15, -15, "cemento" }, { -7, 4, 1, 3, 6, 6, "cemento" },
        { -4, 7, 1, 3, 1, 1, "cemento" }, { -7, 4, 1, 3, -4, -4, "cemento" }, { -4, 7, 1, 3, -9, -9, "cemento" }, { -8, 8, 4, 4, -15, -15, "riga" }, { -8, -8, 4, 4, -14, 6, "ruggine" }, { 8, 8, 4, 4, -14, 6, "ruggine" }, { 5, 7, 0, 0, 7, 18, "riga" } } },
    -- The lamps: the floor between them bites.
    { brake = { 0, 3, -13 }, boxes = {
        { -7, -5, 1, 1, 13, 15, "riga" }, { -2, 0, 1, 1, 10, 12, "riga" }, { 3, 5, 1, 1, 7, 9, "riga" }, { -1, 1, 1, 1, 3, 5, "riga" }, { -6, -4, 1, 1, -1, 1, "riga" },
        { -2, 0, 1, 1, -5, -3, "riga" }, { 3, 5, 1, 1, -8, -6, "riga" }, { -2, 2, 1, 2, -15, -11, "pannello" }, { -8, 8, 0, 0, 16, 16, "vena" }, { -8, 8, 0, 0, -18, -18, "vena" } } },
} :: { Side }
P.LIVE = 4                                  -- the side that bites, from and to these z
P.LIVE_Z = { -18, 16 }
-- Which brakes it takes, by round.
P.WANTS = { { 1, 2 }, { 2, 3, 4 }, { 1, 2, 3, 4 } }

-- Side s (1 to 4) with the room turned q quarters: 0 it is the floor, 1 the wall on
-- the right looking at the cage, 2 the ceiling, 3 the wall on the left.
function P.slot(s: number, q: number): number return (s - 1 - q) % 4 end
-- A side's place, from the axis: across and up.
function P.at(slot: number, u: number, h: number): (number, number)
    local dx, dy = u, h - P.MID
    for _ = 1, slot do dx, dy = -dy, dx end
    return dx, dy
end
-- A place from the axis after a quarter: the wall on the right (dir 1) or on the left (-1) comes under one's feet.
function P.turned(dx: number, dy: number, dir: number): (number, number)
    if dir > 0 then return dy, -dx end
    return -dy, dx
end
type Sets = (x: number, y: number, z: number, name: string) -> ()
-- What stands on the four sides, turned q quarters; x from the arena's middle, y from G.
function P.stands(q: number, sets: Sets)
    for s, side in P.SIDES do
        local slot = P.slot(s, q)
        for _, b in side.boxes do
            for u = b[1], b[2] do for h = b[3], b[4] do
                local dx, dy = P.at(slot, u, h)
                for z = b[5], b[6] do sets(dx, dy + P.MID, z, b[7]) end
            end end
        end
    end
end
-- The brake of a side: its foot, and a point over it, x from the arena's middle and y from G.
function P.brake(s: number, q: number, over: number): (number, number, number)
    local b = P.SIDES[s].brake
    local dx, dy = P.at(P.slot(s, q), b[1], b[2] - 0.5 + over)
    return dx + 0.5, dy + P.MID + 0.5, b[3] + 0.5
end
function P.ground(x: number, z: number, _d: number, _n: number): (string?, string?, string?, number?)
    if math.abs(x) > P.HALF + 1 or z < FRONT or z > BACK then return nil, nil, nil, nil end
    return if z < -19 and math.abs(x) < 5 and (x + z) % 2 == 0 then "riga" else "pavimento", "pannello", nil, nil
end
-- The walls, the ceiling and the back; then what stands on them.
function P.builds(sets: Sets)
    local W, top = P.HALF + 1, 2 * P.MID
    for z = FRONT, BACK do
        local rib = z % 14 == 0
        for i = -W, W do
            sets(i, top, z, if rib then "pannello" else "pavimento")
            sets(-W, i + P.MID, z, if rib then "pannello" else "pavimento")
            sets(W, i + P.MID, z, if rib then "pannello" else "pavimento")
        end
    end
    for x = -W, W do for y = 1, top do
        local edge = math.max(math.abs(x), math.abs(y - P.MID))
        sets(x, y, BACK, if edge % 6 == 0 then "riga" else "pannello")
    end end
    P.stands(0, sets)
end
return P
