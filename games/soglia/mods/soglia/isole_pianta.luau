--!strict
-- The islands' ground, for their battle (isole.luau): the owl men's island in
-- the middle, four more with a lightning rod each, higher up and out of a
-- jump's reach, the currents that carry one there, and the clouds round the
-- hand that hold its lightning. From the arena's middle; heights from L.G.
local P = {}
P.I = 7                                     -- its place in mondi.luau's list
P.HALF = 56                                 -- how far its ground goes, either way
P.HOME = { 0, 12, 17 }                      -- the middle island: x, z, how wide
P.RODS = { { -42, 8, 8, 8 }, { 42, 8, 8, 8 }, { -25, -39, 13, 8 }, { 25, -39, 13, 8 } }   -- x, z, up, how wide
P.WINDS = { { -25.5, 9.5 }, { 25.5, 9.5 }, { -13.5, -20.5 }, { 13.5, -20.5 } }
P.WIND_R, P.WIND_TOP = 4.0, 23
P.WAIT = { 0.5, 1.5, -10.5 }                -- where the Manta waits to be mounted
P.CLOUDS = { { 0.5, 40, 36 }, { 41, 58, 12 }, { 41, 42, -36 }, { 0.5, 60, -58 }, { -41, 44, -36 }, { -41, 60, 12 } }
P.CLOUD_R = 6.5
P.CROWN = 27.6                              -- the palm, over the body's base: the crack is in it
P.CROWN_R = 8.5
P.FAR, P.HIGH = 92, 150                     -- how far the Manta goes, from the middle and up
P.WARN = 1.5                                -- seconds a bolt gathers before it strikes
P.BOLT_R = 5
P.STANDS = 1.2                              -- seconds by a rod for it to catch
P.HOLDS = 5.0                               -- and those its island holds after
P.FALLS = 3.0                               -- and those it takes to come down

-- The eye of the cyclone (isole.luau, isole_ciclone.luau): six charged clouds round the open hand, each nearer and higher than the
-- one before: which way from its middle, how far, how high. How near one has to go; seconds till the storm loses heart.
P.EYE = { { 1.57, 60, 26 }, { 0.62, 58, 40 }, { -0.33, 56, 54 }, { -1.28, 53, 68 }, { -2.23, 50, 82 }, { -3.18, 46, 96 } }
P.EYE_R, P.PATIENCE = 9.5, 16
P.CORE_UP = 31.2                            -- the core's middle over the body's base
-- From the last of them: when each of the four islands hits, how long it flies; when one may dive, and how deep, over the core.
P.HURLS, P.HURL, P.DIVES, P.DEPTH, P.MOUTH = { 2.6, 3.4, 4.2, 5.0 }, 0.8, 5.0, 24, 17
function P.eye(k: number): (number, number, number)
    local e = P.EYE[k]
    return 0.5 + math.cos(e[1]) * e[2], e[3], -12 + math.sin(e[1]) * e[2]
end

local function rough(x: number, z: number): number
    return math.sin(x * 0.9 + z * 0.35) * 0.8 + math.sin(z * 0.8 - x * 0.5) * 0.8
end
local PILLARS = { { -9, 4 }, { 8, 4 }, { -10, 17 }, { 9, 17 } }
local HUTS = { { -12, 9 }, { 10, 10 } }
function P.ground(x: number, z: number, _: number, n: number): (string?, string?, string?, number?)
    local dx, dz = x - P.HOME[1], z - P.HOME[2]
    local d = math.sqrt(dx * dx + dz * dz) + rough(x, z)
    if d > P.HOME[3] + 1.6 then return nil, nil, nil, nil end
    if d > P.HOME[3] then return "nuvola", "nuvola", nil, nil end
    for _, q in PILLARS do if x >= q[1] and x < q[1] + 2 and z >= q[2] and z < q[2] + 2 then return "pietra", "terra", "pietra", 3 end end
    for _, h in HUTS do
        local hx, hz = math.abs(x - h[1]), math.abs(z - h[2])
        if hx <= 2 and hz <= 2 then
            local wall = (hx == 2 or hz == 2) and not (hz == 0 and x * h[1] < h[1] * h[1])
            return "assi", "terra", if wall then "albero" else nil, 3
        end
    end
    return if n < 0.12 then "ghiaia" else "prato", "terra", nil, nil
end
-- One of the four, a cell at a time: from its rod's foot, out, and down.
function P.isle(k: number, sets: (x: number, h: number, z: number, name: string) -> ())
    local q = P.RODS[k]
    for dx = -q[4] - 1, q[4] + 1 do for dz = -q[4] - 1, q[4] + 1 do
        local d = math.sqrt(dx * dx + dz * dz) + rough(q[1] + dx, q[2] + dz) * 0.7
        if d > q[4] then continue end
        sets(q[1] + dx, q[3], q[2] + dz, if d < 1.6 then "riga" elseif d > q[4] - 1 then "nuvola" else "prato")
        for h = 1, math.floor((q[4] - d) * 0.8 + 1) do sets(q[1] + dx, q[3] - h, q[2] + dz, if h > 3 then "pietra" else "terra") end
    end end
    for h = 1, 7 do sets(q[1], q[3] + h, q[2], if h == 7 then "vena" else "ruggine") end
end
function P.builds(sets: (x: number, h: number, z: number, name: string) -> ())
    for k = 1, #P.RODS do P.isle(k, sets) end
end
return P
