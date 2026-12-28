--!strict
-- The crypt's ground, for its battle (cripta.luau): a cross of stone between
-- four pools of lava, tombs to climb on when the lava rises, the platform where
-- Pepe has his cauldron, and four pieces of a test chamber hanging over it all,
-- reached through a portal. Places are from the arena's middle, heights from
-- its ground (G: what is walked on is G + 1).
local P = {}
P.I = 2                                     -- its place in mondi.luau's list
P.PEPE, P.BRUNO = { 12.5, 15.5 }, { 16.5, 14.5 }
P.UNDER = { 15.5, 10.5 }                    -- on the ground before them: where the echo gets at Bruno from
P.HIGH = 3                                  -- the feet of the two, over G
P.RIFT = { 13.5, 4.4, 12.6 }                -- where Bruno opens his way
P.SHELL = { 0.5, 15, -33 }                  -- the middle of the shell's face, towards us
P.IN = { -8, 22 }                           -- the portal up to the hanging pieces, and where it comes out
P.OUT = { -17, 4 }
P.UP = 13                                   -- their floor
-- Where the powder lands on them.
P.PIECES = { { -5.5, 14, 7.5 }, { 2.5, 14, 6.5 }, { 11.5, 13, 3.5 } }

-- The big bomb, with the core bare (cripta.luau): where it is made, how wide it is by the powder in it, and the shaft it falls
-- down, out of a door above into one below, faster every time.
P.BOMB = { 13.5, 10.0 }
P.BIG = { 0.45, 0.8, 1.2, 1.7 }             -- half as wide as it is: with none, one, two, three
P.SHAFT = { 0.5, -8 }
P.TOP, P.LOW = 19.5, 1.1                    -- its two doors, over G
P.SLOW = 14.0                               -- what pulls it down there
-- Seconds from when it is ready: the door under it, the fall, how long, when it lights itself, and when it is in the core.
P.DOOR, P.FALL, P.FALLS, P.LIT = 1.2, 1.8, 7.0, 6.4
P.BOOMS = { 9.2, 10.2, 11.1, 12.4 }         -- what it takes off the core; with the last it goes off
P.SIDE = { 12.0, 16.5, -50 }                -- the last door, at the core's side
P.HEART = { 0.5, 16.5, -52 }                -- and the core
local TOMBS = { { -2, -3, 4, 5 }, { -10, -9, 3, 5 }, { 8, -9, 3, 5 }, { -20, -5, 5, 3 }, { 16, -5, 5, 3 }, { -10, 4, 3, 5 }, { 8, 3, 3, 5 }, { -20, 11, 3, 5 }, { -2, 11, 4, 3 } }
local COLUMNS = { { -15, -21, 12 }, { 14, -21, 12 }, { -25, -8, 10 }, { 24, -8, 10 }, { -25, 3, 10 }, { 24, 3, 10 }, { -20, 18, 6 } }
local LAMPS = { { -6, -14 }, { 6, -14 }, { -6, 18 }, { 5, 18 } }
local function within(x: number, z: number, q: { number }): boolean return x >= q[1] and x < q[1] + q[3] and z >= q[2] and z < q[2] + q[4] end
function P.pool(x: number, z: number): boolean
    local d = math.sqrt(x * x + z * z)
    if d < 12 or d > 19 or math.abs(x) < 5 or math.abs(z) < 6 or (x > 6 and z > 9) then return false end
    for _, q in TOMBS do if within(x, z, q) then return false end end
    return true
end
-- As layout.luau asks of every arena: the ground, under it, what stands on it and how high.
function P.ground(x: number, z: number, d: number, n: number): (string?, string?, string?, number?)
    if d > 29.5 - n * 3 then return nil, nil, nil, nil end
    if x >= 10 and x <= 18 and z >= 12 and z <= 19 then return "mattone", "mattone", "pietra", 2 end
    if x >= 8 and x < 10 and z >= 14 and z <= 17 then return "mattone", "mattone", "pietra", 1 end
    for _, c in COLUMNS do if x >= c[1] and x < c[1] + 2 and z >= c[2] and z < c[2] + 2 then return "pietra", "mattone", "pietra_b", c[3] end end
    for _, q in TOMBS do if within(x, z, q) then return "pietra", "mattone", "lapide", 1 end end
    for _, l in LAMPS do if x == l[1] and z == l[2] then return "pietra", "mattone", "pietra_b", 2 end end
    if d > 26.2 and z > -13 and n < 0.62 and not (x < -4 and x > -12 and z > 18) then return "mattone", "mattone", "mattone", 2 + n * 11 // 1 end
    if P.pool(x, z) then return "lava", "mattone", nil, nil end
    return if math.abs(x) < 3 or math.abs(z) < 3 then "pietra" elseif (x * 7 + z * 3) % 11 == 0 then "pietra_b" else "mattone", "mattone", nil, nil
end
-- What the columns of the ground cannot say: x, y and z from and to, and of what.
local BUILT = {
    { -15, -5, 13, 14, -21, -20, "mattone" }, { 7, 15, 13, 14, -21, -20, "mattone" }, { -7, -6, 12, 12, -21, -20, "mattone" },
    { -25, -24, 11, 12, -8, 4, "mattone" }, { 24, 25, 11, 12, -8, -2, "mattone" }, { 24, 25, 11, 12, 2, 4, "mattone" },
    -- Pepe's cauldron and crates.
    { 13, 15, 3, 3, 16, 18, "pietra_b" }, { 14, 14, 3, 3, 17, 17, "lava" }, { 18, 18, 3, 4, 12, 13, "assi" }, { 17, 17, 3, 3, 12, 12, "assi" }, { 18, 18, 3, 3, 18, 19, "assi" },
    -- The pieces of the test chamber.
    { -22, -12, 12, 13, 4, 12, "pannello" }, { -21, -13, 13, 13, 5, 11, "camera" }, { -22, -22, 14, 18, 4, 12, "camera" }, { -22, -20, 14, 19, 4, 4, "camera" },
    { -9, -4, 13, 14, 5, 10, "pannello" }, { -1, 5, 13, 14, 4, 9, "pannello" }, { 8, 14, 12, 13, 1, 6, "pannello" }, { 14, 14, 14, 17, 1, 6, "camera" },
} :: { { any } }
type Sets = (x: number, y: number, z: number, name: string) -> ()
function P.builds(sets: Sets)
    for _, b in BUILT do
        for x = b[1], b[2] do for y = b[3], b[4] do for z = b[5], b[6] do sets(x, y, z, b[7]) end end end
    end
    for _, l in LAMPS do sets(l[1], 3, l[2], "lava") end
end

-- The lava, that long after it was announced: how far over the ground, or nothing yet or any more.
P.WARN, P.STAYS = 2.6, 6.0
function P.tide(t: number): number
    if t < P.WARN or t > P.WARN + P.STAYS + 1 then return 0 end
    return 0.85 * math.min(1, (t - P.WARN) / 0.8, P.WARN + P.STAYS + 1 - t)
end
return P
