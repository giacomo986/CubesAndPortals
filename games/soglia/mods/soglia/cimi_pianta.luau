--!strict
-- The graveyard's ground, for its battle (cimi.luau): a yard with the ruins of
-- a nave down its middle, graves on either side, and the wall across the end of it,
-- over a drop. From the arena's middle; heights from L.G.
local P = {}
P.I = 3                                     -- its place in mondi.luau's list
P.WALL = -46                                -- the wall's face
P.EDGE = -27                                -- where the ground ends before it
P.SEAM = { 0.5, 13, -45.2 }                 -- where Lisandra's scythe is planted
P.LISA = { 5.5, -9.5 }                      -- and where she waits
P.THROUGH = { -17, -16 }                    -- the way through the wall
P.R = 0.95                                  -- half a piece of the wall
P.HALF, P.HIGH = 2, 3                       -- a beam: half as wide, and how high
P.WARN = 1.6                                -- seconds before it comes
P.STAYS = 8.0
local COLUMNS = { { -9, -15, 7 }, { 8, -15, 4 }, { -9, -6, 3 }, { 8, -6, 7 }, { -9, 4, 6 }, { 8, 4, 2 }, { -9, 13, 4 }, { 8, 13, 6 } }
local GRAVES = { { -14, -9 }, { -18, -5 }, { -13, -1 }, { -20, 2 }, { -15, 7 }, { -20, 11 }, { -14, 15 }, { 13, -10 }, { 18, -8 }, { 14, -2 }, { 20, 1 }, { 13, 8 }, { 18, 12 }, { 14, 17 }, { 21, -14 } }
function P.ground(x: number, z: number, d: number, n: number): (string?, string?, string?, number?)
    if d > 30 - n * 3 or z < P.EDGE then return nil, nil, nil, nil end
    for _, c in COLUMNS do
        if x >= c[1] and x < c[1] + 2 and z >= c[2] and z < c[2] + 2 then return "pietra_b", "terra", "pietra", c[3] - (x + z) % 2 end
    end
    for _, g in GRAVES do
        if (x == g[1] or x == g[1] + 1) and z == g[2] then return "erba", "terra", "lapide", 2 end
        if (x == g[1] or x == g[1] + 1) and z > g[2] and z < g[2] + 4 then return "terra", "terra", nil, nil end
    end
    -- What is left of the nave's floor.
    if math.abs(x + 0.5) < 7 and z > -22 and z < 18 and n < 0.78 then return if (x // 2 + z // 2) % 2 == 0 then "pietra" else "pietra_b", "terra", nil, nil end
    return if math.abs(x) < 2 then "ghiaia" else "erba", "terra", nil, nil
end
return P
