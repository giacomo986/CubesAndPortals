--!strict
-- All of them together, against the tallest (alto.luau, alto_tutti.luau): where the seven rifts are round it, and how long
-- each thing takes. By world, as mondi.luau has them.
local Q = {}
Q.WHEN = 0.55                               -- how much of its last guard is left when they open
Q.AT = { 0.5, -50 }
Q.FAR = 10.5
-- From its left to its right, for whoever faces it: the bride first and the groom last, with all the others between them.
Q.ORDER = { 3, 1, 2, 7, 5, 6, 4 }
Q.LONG, Q.HITS = 2.5, 1.6                   -- one of them: all of it, and when the blow falls
Q.ALL, Q.ALL_HITS = 4.2, 2.2                -- and all of them at once
function Q.rift(k: number): (number, number, number)
    local at = table.find(Q.ORDER, k) or 4
    local a = (at - 4) * 0.42
    return Q.AT[1] + math.sin(a) * Q.FAR, Q.AT[2] - math.cos(a) * Q.FAR, a
end
return Q
