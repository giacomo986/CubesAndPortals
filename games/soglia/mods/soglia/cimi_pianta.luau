--!strict
-- The graveyard's ground, for its battle (cimi.luau): a yard with the ruins of
-- a nave down its middle, graves on either side, a chapel, a crypt, a bell tower and
-- the tombs of whoever could pay for one round it, and the wall across the end of it, over a drop. From the arena's middle; heights from L.G.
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
P.BOX = { -48, 48, -40, 44 }
-- What stands in the yard that is no block (cimi_schermo.luau): model, x, height, z, which way, how big.
P.STANDS = {
    { "sposa_pietra", -20.5, 2, -8.5, -1.2, 1.7 }, { "sposa_pietra", 22.5, 2, 16.5, 2.2, 1.7 },
    { "gargoyle", -23.5, 12.6, -3.5, -math.pi / 2, 1.5 }, { "gargoyle", -23.5, 12.6, 5.5, -math.pi / 2, 1.5 },
    { "gargoyle", 21.5, 7, -10.5, math.pi / 2, 1.3 }, { "gargoyle", 21.5, 7, -2.5, math.pi / 2, 1.3 },
    { "campana", -15.5, 14.2, 25.5, 0, 3.2 }, { "bara", -30.5, 2, 1.0, math.pi / 2, 1.3 },
    { "bara", 27.0, 2.0, -6.5, math.pi / 2, 1.3 }, { "bara", 14.5, 1, 22.0, 0.7, 1.2 },
}
local COLUMNS = { { -9, -15, 7 }, { 8, -15, 4 }, { -9, -6, 3 }, { 8, -6, 7 }, { -9, 4, 6 }, { 8, 4, 2 }, { -9, 13, 4 }, { 8, 13, 6 } }
local GRAVES = { { -14, -9 }, { -13, -1 }, { -17, 2 }, { -14, 7 }, { -19, 11 }, { -13, 15 }, { 13, -10 }, { 14, -2 }, { 17, 3 }, { 13, 8 }, { 18, 11 }, { 14, 17 } }
function P.ground(x: number, z: number, d: number, n: number): (string?, string?, string?, number?)
    if d > 40 - n * 3 or z < P.EDGE then return nil, nil, nil, nil end
    for _, c in COLUMNS do
        if x >= c[1] and x < c[1] + 2 and z >= c[2] and z < c[2] + 2 then return "pietra_b", "terra", "pietra", c[3] - (x + z) % 2 end
    end
    for _, g in GRAVES do
        if (x == g[1] or x == g[1] + 1) and z == g[2] then return "erba", "terra", if (g[1] + g[2]) % 3 == 0 then "croce" else "stele", if (g[1] + g[2]) % 3 == 0 then 1 else 2 end
        if (x == g[1] or x == g[1] + 1) and z > g[2] and z < g[2] + 4 then return "terra", "terra", nil, nil end
    end
    -- What is left of the nave's floor.
    if math.abs(x + 0.5) < 7 and z > -22 and z < 18 and n < 0.78 then return if (x // 2 + z // 2) % 2 == 0 then "pietra" else "pietra_b", "terra", nil, nil end
    return if math.abs(x) < 2 then "ghiaia" else "erba", "terra", nil, nil
end
-- The buildings. Each has its door towards the yard, and is walked into.
type Sets = (x: number, h: number, z: number, name: string) -> ()
local function gable(sets: Sets, x0: number, x1: number, z0: number, z1: number, h: number)
    -- A slate roof along x, a step in for every step up, closed at both ends.
    local n = 0
    while z0 - 1 + n <= z1 + 1 - n do
        for x = x0 - 1, x1 + 1 do
            sets(x, h + n, z0 - 1 + n, "ardesia")
            sets(x, h + n, z1 + 1 - n, "ardesia")
        end
        for _, x in { x0, x1 } do for z = z0 + n, z1 - n do sets(x, h + n, z, "mattoni") end end
        n += 1
    end
end
local function chapel(sets: Sets)
    local x0, x1, z0, z1 = -34, -24, -4, 5
    for x = x0, x1 do for z = z0, z1 do
        sets(x, 0, z, if math.abs(z * 2 - 1) <= 3 then "tappeto" elseif (x + z) % 2 == 0 then "marmo_scuro" else "lapide")
        local rim = x == x0 or x == x1 or z == z0 or z == z1
        if not rim then continue end
        for h = 1, 6 do
            local skin = if h == 1 or (x == x0 or x == x1) and (z == z0 or z == z1) then "marmo_scuro" else "mattoni"
            if (z == z0 or z == z1) and (x - x0) % 4 == 2 and h >= 3 and h <= 5 then skin = "vetro_viola" end
            if x == x1 and math.abs(z * 2 - 1) <= 3 and h <= 4 then continue end      -- the door
            if x == x0 and math.abs(z * 2 - 1) <= 3 and h >= 2 then skin = "vetro_oro" end
            sets(x, h, z, skin)
        end
    end end
    gable(sets, x0, x1, z0, z1, 7)
    -- The rose over the door, the cross over all, buttresses, benches and an altar.
    for _, q in { { 0, 8 }, { 1, 8 }, { 0, 9 }, { 1, 9 }, { -1, 8 }, { 2, 8 } } do sets(x1, q[2], q[1], "vetro_oro") end
    sets(x1, 13, 0, "marmo_scuro")
    sets(x1, 14, 0, "croce")
    for x = x0 + 1, x1, 4 do for _, z in { z0 - 1, z1 + 1 } do for h = 1, 5 do sets(x, h, z, "marmo_scuro") end end end
    for x = -30, -26, 2 do for _, z in { -2, 3 } do sets(x, 1, z, "assi") end end
    for z = -1, 2 do sets(-32, 1, z, "lapide") end
end
local function crypt(sets: Sets)
    local x0, x1, z0, z1 = 22, 31, -11, -3
    for x = x0 - 2, x1 do for z = z0, z1 do
        sets(x, 0, z, if (x + z) % 2 == 0 then "marmo_scuro" else "lapide")
        if x < x0 then
            -- The porch: four columns with a slab over them.
            if x == x0 - 2 and (z - z0) % 8 % 3 == 0 and math.abs(z + 7) > 1 then for h = 1, 4 do sets(x, h, z, "lapide") end end
        elseif x == x0 or x == x1 or z == z0 or z == z1 then
            if not (x == x0 and math.abs(z + 7) <= 1) then
                for h = 1, 4 do sets(x, h, z, if h == 2 and (x + z) % 2 == 0 then "teschio" elseif h == 4 then "marmo_scuro" else "lapide") end
            else sets(x, 4, z, "marmo_scuro") end
        end
        sets(x, 5, z, "marmo_scuro")
        if x > x0 - 2 and x < x1 and z > z0 and z < z1 then sets(x, 6, z, "ardesia") end
        if math.abs(z + 7) <= 1 and x >= x0 - 1 and x < x1 then sets(x, 7, z, "ardesia") end
    end end
    for _, z in { -8, -7, -6 } do sets(29, 1, z, "marmo_scuro") end
    sets(30, 2, -7, "vetro_viola")
    sets(20, 6, -7, "teschio")
    sets(20, 7, -7, "croce")
end
local function tomb(sets: Sets, x: number, z: number, tall: number)
    -- A small one, shut: three by three, a pointed roof and its cross.
    for i = -2, 2 do for j = -2, 2 do
        if math.abs(i) < 2 and math.abs(j) < 2 then
            for h = 1, tall do sets(x + i, h, z + j, if i == 0 or j == 0 then (if h == 2 then "teschio" else "lapide") else "marmo_scuro") end
            sets(x + i, tall + 2, z + j, "ardesia")
        end
        sets(x + i, tall + 1, z + j, "ardesia")
        if math.abs(i) == 2 and math.abs(j) == 2 then for h = 1, tall do sets(x + i, h, z + j, "marmo_scuro") end end
    end end
    sets(x, tall + 3, z, "marmo_scuro")
    sets(x, tall + 4, z, "croce")
end
local function tower(sets: Sets)
    for x = -18, -14 do for z = 23, 27 do
        local rim, corner = x == -18 or x == -14 or z == 23 or z == 27, (x == -18 or x == -14) and (z == 23 or z == 27)
        for h = 1, 17 do
            if h == 12 or h == 18 then sets(x, h, z, "marmo_scuro")
            elseif corner or (rim and h < 12 and not (h > 7 and h < 11 and (x == -16 or z == 25))) then sets(x, h, z, if corner then "marmo_scuro" else "mattoni") end
        end
    end end
    for n = 0, 3 do for x = -19 + n, -13 - n do for z = 22 + n, 28 - n do sets(x, 18 + n, z, "ardesia") end end end
    sets(-16, 22, 25, "marmo_scuro")
    sets(-16, 23, 25, "croce")
end
function P.builds(sets: Sets)
    chapel(sets)
    crypt(sets)
    tower(sets)
    tomb(sets, -26, 14, 4)
    tomb(sets, 25, 5, 3)
    tomb(sets, 28, 21, 4)
    tomb(sets, -29, -14, 3)
    tomb(sets, 17, 29, 3)
    -- Stone boxes with their lids, among the graves.
    for _, q in { { -20, 6 }, { -21, 20 }, { 20, 15 }, { 9, 24 }, { -8, 27 }, { 17, -17 } } do
        for dx = 0, 1 do for dz = 0, 2 do sets(q[1] + dx, 1, q[2] + dz, if dz == 1 then "lapide" else "marmo_scuro") end end
        sets(q[1], 2, q[2] - 1, "stele")
        sets(q[1], 1, q[2] - 1, "marmo_scuro")
    end
    for _, q in { { -21, -9 }, { 22, 16 } } do sets(q[1], 1, q[2], "marmo_scuro") end   -- the brides of stone stand on these
    for _, q in { { -24, 22 }, { -33, 10 }, { 33, 2 }, { 34, 12 }, { 22, 25 }, { -33, -10 }, { 27, -16 }, { 8, 32 }, { -9, 33 } } do
        for h = 1, 9 do
            local r = if h == 1 or h == 9 then 0 elseif h > 6 then 0 else 1
            for dx = -r, r do for dz = -r, r do if math.abs(dx) + math.abs(dz) < 2 then sets(q[1] + dx, h, q[2] + dz, if h == 1 then "tronco" else "cipresso") end end end
        end
    end
    -- A railing along the drop, with the way through left open.
    for x = -28, 28 do
        if math.abs(x) <= 13 or (x >= -20 and x <= -14) then continue end
        sets(x, 1, P.EDGE + 1, if x % 6 == 0 then "marmo_scuro" else "ringhiera_x")
        if x % 6 == 0 then sets(x, 2, P.EDGE + 1, "teschio") end
    end
end
return P
