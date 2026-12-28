--!strict
-- The Secca's place, for its battle (secca.luau): a quay of old planks with the
-- portal back, the Morsalto alongside, and the open sea of mist with the
-- enemy's fingers in the middle and four lighthouses of its own round it. From the
-- arena's middle; heights from L.G.
local P = {}
P.I = 1                                     -- its place in mondi.luau's list
P.SEA = -1.0                                -- the mist's top: a keel is a little under
P.Z = -92                                   -- the middle of the sea, and of the enemy: x is 0
P.FAR = 101                                 -- how far from it a ship goes
P.BODY = 33                                 -- and how near
P.HIGH = 4                                  -- the Morsalto's deck over her keel
P.HELM = { 7.7, -10.84 }                   -- whoever steers: how high, and how far along, on the cabin's roof
P.MOOR = { 0, 6.2, math.pi / 2 }            -- x, z, which way her bow is (0 is -z, a quarter is -x)
P.HOLD = { 0.5, -5.95, 21.5 }               -- where the body of whoever is aboard is kept: under the quay
P.TOWERS = { { -44, -48 }, { 44, -48 }, { 44, -136 }, { -44, -136 } }
P.TOWER_R = 9
P.LONG, P.HALF = 96, 4.5                    -- a lighthouse's ray: how far its lane goes, and half as wide
P.BURNS = 3.2                               -- seconds the lane burns, from when the ray starts out
P.LAMP = 32                                 -- how high the lamp is, over the sea
P.LIFE, P.SHIP = 8, 6                       -- what a lighthouse and a ship of theirs stand: a broadside is 2
P.BALL = 4                                  -- how wide one of their cannonballs falls
P.RANGE, P.ARC = 84, math.rad(42)           -- the guns': how far, and how wide from straight abeam
P.LOAD = 2.2                                -- seconds, each side its own
P.HOOK, P.TOW = 52, 20                      -- how far the harpoon goes, and how far astern what it took follows
P.HOLDS = 16                                -- seconds a rope holds
-- What the better guns, and the skull at her bow, are worth: at the first level a little less than those two.
function P.load(level: number): number return P.LOAD * (1.24 - 0.12 * (level - 1)) end
function P.breath(level: number): number return P.BREATH + 1 - (level - 1) * 0.5 end
P.FAST, P.RAM = 16.0, 11.5                  -- how fast she goes; and how fast she must, to break through
P.OPEN = math.rad(24)                       -- the gap in the fingers, from its middle to its side
P.STILL, P.BREATH = 6.0, 9.0                -- seconds Vela's scream holds it, and till she has breath again
P.WAVE = 27                                 -- a wave's speed
P.LIGHT = { -58, 30 }                       -- the lighthouse
-- Vela's long scream, with the core bare (secca.luau): how near the bow must point at it, and the seconds she takes to fill
-- her lungs; then, from the scream, the sunk fleet: where each comes up round the enemy (from the side the Morsalto is on), when
-- it is up, when it fires, when its bow is in; and what of all that takes a point off the core.
P.AIM = math.rad(26)
function P.lungs(level: number): number return 9.5 - level end
P.FLEET = { -0.5, 0.5, -1.14, 1.14, -1.78, 1.78, -2.42, 2.42 }
P.RING, P.IN = 47, 23                       -- how far from the middle they fire, and how far in they get
P.RISES, P.FIRES, P.TURNS, P.CHARGES, P.RAMS = 1.2, 5.0, 6.9, 7.7, 9.4
function P.pair(k: number): number return (k - 1) // 2 end
P.BLOWS = { 5.8, 6.8, 9.4, 10.1 }

function P.ground(x: number, z: number, _: number, n: number): (string?, string?, string?, number?)
    if math.abs(x) <= 1 and z >= 10 and z < 13 then return "assi", "albero", nil, nil end   -- the gangplank
    if math.abs(x) > 13 or z < 13 or z > 30 then return nil, nil, nil, nil end
    local rim = math.abs(x) == 13 or z == 13
    if rim and (x + z) % 6 == 0 then return "albero", "albero", "albero", 1 end
    if (x == -10 or x == 10) and z == 28 then return "albero", "albero", "albero", 6 end
    if (x >= 7 and x <= 8 and z >= 15 and z <= 16) or (x == -8 and z == 25) or (x == -9 and z == 15) then return "albero", "albero", "assi", 1 end
    return if x % 4 == 0 or n < 0.08 then "albero" else "assi", "albero", nil, nil
end
-- How far down its lane a ray has got.
function P.runs(t: number): number return 8 + (P.LONG - 8) * math.clamp(t / 1.3, 0, 1) end
-- The hold: a closed box under the planks.
function P.builds(sets: (x: number, h: number, z: number, name: string) -> ())
    for x = -2, 2 do for z = 19, 23 do for h = -7, -3 do
        if math.abs(x) == 2 or z == 19 or z == 23 or h == -7 or h == -3 then sets(x, h, z, "albero") end
    end end end
    for _, q in { { -12, 14 }, { 12, 14 }, { -12, 29 }, { 12, 29 } } do for h = -14, -3 do sets(q[1], h, q[2], "albero") end end
end
-- The difference between two angles, the short way round.
function P.off(from: number, to: number): number return (to - from + math.pi) % (2 * math.pi) - math.pi end
-- Whether something r wide at that place meets the ship: her length, not her middle alone.
function P.meets(x: number, z: number, yaw: number, is: (x: number, z: number) -> boolean): boolean
    for k = -1, 1 do if is(x - math.sin(yaw) * 8 * k, z - math.cos(yaw) * 8 * k) then return true end end
    return false
end
-- Where the gap in the fingers is, going round from +z towards +x, but while it is held still.
function P.gap(g: { a: number, t: number, rate: number, still: number }, t: number): number
    return if t < g.still then g.a else g.a + g.rate * (t - math.max(g.t, g.still))
end
return P
