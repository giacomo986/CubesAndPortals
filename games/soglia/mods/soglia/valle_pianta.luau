--!strict
-- The valley's ground, for its battle (valle.luau): a battlefield, the blues'
-- side on the left of whoever faces the enemy and the reds' on the right, and
-- the shape of the fist that comes down on it.
local P = {}
P.I = 6                                     -- its place in mondi.luau's list
P.CHARGES = { { 0.5, -9.5 }, { -11.5, -4.5 }, { 12.5, -4.5 } }
P.NEAR = 5.2                                -- how close to a charge the fist has to land
P.TANK = { -13.5, 15.5 }
P.DUMP = { 16.5, 9.5 }                      -- the reds' shells
P.GUN = { 0.5, 15.5 }                       -- the mounted one, for whoever has none
P.MEN = { { -12.5, 5.5, "blu" }, { -5.5, 14.5, "blu" }, { 13.5, 5.5, "rosso" }, { 6.5, 14.5, "rosso" } } :: { { any } }
P.WARN, P.STAYS, P.HELD = 1.9, 5.0, 10.0    -- the fist: seconds of its shadow, on the ground, and there with Basoalth on it
P.REACH = 19                                -- it comes down no further from the middle
-- The truce (valle.luau, valle_tregua.luau). Three places on the open hand to keep one's look on, one after another: where from the
-- core's middle, how far each wanders; how wide a miss is let be, seconds for each.
P.CORE_UP = 20.8                            -- the core's middle over the body's base
P.MARKS = { { -11, 0, 0 }, { 11, 1, 4 }, { 0, 5, 6 } }
P.AIM, P.LOCKS = 2.4, 1.5
function P.mark(k: number, t: number): (number, number, number)
    local m = P.MARKS[k]
    return 0.5 + m[1] + math.sin(t * 0.9) * m[3], 1 - 4 + P.CORE_UP + m[2] + math.sin(t * 1.3 + 1) * m[3] * 0.4, -24
end
-- What comes of each: seconds to the shot, and to the blow. Then Basoalth, from when all three are marked: he is up; the clip
-- begins; the men are on the rock, from this one on, so far from each other; he lets go; it gets there; what they left on it goes off.
P.SALVO, P.HITS = 0.5, 1.1
P.UP, P.CLIP, P.BOARD, P.EACH, P.THROWS, P.FLY, P.CHARGE = 1.5, 1.3, 4.7, 0.18, 9.15, 1.15, 0.85
P.BLOWS = { P.THROWS + P.FLY, P.THROWS + P.FLY + P.CHARGE }
P.GIANT = { -27, -19, 0.62, 9 }             -- where he stands, his scale, how far under the field his feet are
-- Between his fists, every fifth of a second of the clip: up, ahead (tools/make_tregua_clips.py prints it).
P.MONTE = { { 13.6, 1.9 }, { 13.1, 2.7 }, { 12.1, 4.4 }, { 10.7, 6.4 }, { 9.2, 8.1 }, { 8.2, 9.1 }, { 8.0, 9.3 }, { 7.6, 9.3 }, { 7.2, 9.3 }, { 7.7, 9.4 }, { 7.8, 9.4 }, { 8.1, 9.4 }, { 9.1, 9.4 }, { 11.5, 9.6 }, { 14.3, 9.9 }, { 16.4, 10.2 }, { 16.9, 10.5 }, { 16.9, 10.4 }, { 16.8, 10.4 }, { 16.8, 10.3 }, { 16.7, 10.3 }, { 16.6, 10.2 }, { 16.6, 10.2 }, { 16.6, 10.1 }, { 16.6, 10.2 }, { 16.6, 10.2 }, { 16.7, 10.3 }, { 16.8, 10.4 }, { 16.8, 10.4 }, { 16.9, 10.5 }, { 16.9, 10.5 }, { 16.7, 10.3 }, { 15.4, 10.4 }, { 15.9, 10.5 }, { 24.8, 7.4 }, { 35.7, 3.8 }, { 40.9, 2.0 }, { 40.3, -2.5 }, { 39.2, -6.8 }, { 37.8, 5.2 }, { 26.0, 13.4 }, { 19.5, 14.3 }, { 16.5, 10.5 }, { 13.6, 6.6 }, { 13.4, 5.7 }, { 13.4, 4.8 }, { 13.5, 3.6 }, { 13.6, 2.4 }, { 13.6, 1.9 } }
local BAGS = { { -15, -12, 6, 1 }, { 10, -12, 6, 1 }, { -4, -3, 9, 1 }, { -16, 3, 7, 1 }, { 11, 3, 7, 1 }, { -8, 12, 5, 1 }, { 4, 12, 5, 1 }, { -2, 13, 5, 1 }, { -21, -2, 1, 5 }, { 21, -2, 1, 5 } }
local TEETH = { { -20, -14 }, { -17, -17 }, { -13, -20 }, { -8, -22 }, { -3, -21 }, { 3, -21 }, { 8, -22 }, { 13, -20 }, { 17, -17 }, { 20, -14 } }
local BUNKERS = { { -25, 6, 5, 8 }, { 21, 14, 6, 5 } }
local HOLES = { { -6, -16, 3 }, { 7, -15, 3 }, { -18, -8, 3 }, { 19, -7, 3 }, { -5, 4, 2 }, { 5, 5, 3 } }
local function within(x: number, z: number, q: { number }): boolean return x >= q[1] and x < q[1] + q[3] and z >= q[2] and z < q[2] + q[4] end
function P.ground(x: number, z: number, d: number, n: number): (string?, string?, string?, number?)
    if d > 30 - n * 3 then return nil, nil, nil, nil end
    for _, b in BUNKERS do
        if within(x, z, b) then
            local rim = x == b[1] or x == b[1] + b[3] - 1 or z == b[2] or z == b[2] + b[4] - 1
            return "cemento", "terra", if rim and (x + z) % 5 ~= 0 then "cemento" else nil, 2 + (x * 3 + z) % 3
        end
    end
    for _, t in TEETH do if x >= t[1] and x < t[1] + 2 and z >= t[2] and z < t[2] + 2 then return "terra", "terra", "cemento", 1 + (x + z) % 2 end end
    for _, b in BAGS do if within(x, z, b) then return "terra", "terra", "sabbia", if (x + z) % 4 == 0 then 1 else 2 end end
    if math.abs(x - 16) <= 2 and math.abs(z - 9) <= 1 then return "assi", "terra", nil, nil end
    if math.abs(x + 14) <= 3 and math.abs(z - 15) <= 4 then return "cemento", "terra", nil, nil end
    for _, h in HOLES do if (x - h[1]) ^ 2 + (z - h[2]) ^ 2 < h[3] * h[3] then return "ghiaia", "terra", nil, nil end end
    return if math.abs(x) < 2 or n < 0.4 then "terra" else "erba", "terra", nil, nil
end
-- The fist on the ground, from where it lands: knuckles to climb on the side of
-- the field, and the crack on top. h: 1 is stood in.
P.WIDE, P.DEEP, P.FRONT = 4, -4, 6
function P.fist(sets: (x: number, h: number, z: number, name: string) -> ())
    for x = -P.WIDE, P.WIDE do for z = P.DEEP, P.FRONT do
        local top = if z <= 2 then 5 elseif z == 3 then 4 else 7 - z
        for h = 1, top do
            local crack = h == top and top == 5 and math.abs(x) <= 1 and z >= -2 and z <= 1
            local gap = z >= 3 and (x == -2 or x == 1)
            sets(x, h, z, if crack then "vena" elseif gap or (h % 3 == 0 and z < 3) then "pelle_b" else "pelle")
        end
    end end
end
return P
