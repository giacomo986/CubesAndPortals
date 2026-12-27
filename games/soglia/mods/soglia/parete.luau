--!strict
-- The one wall two worlds are fought at: the graveyard is on this side of it
-- (cimi.luau), the wasteland on the other (strada.luau). What is done to it from
-- one side leaves it weak on the other for a while, and the next blow there is worth
-- more; and there is a way through it, where the one side is seen from the other.
local R = {}
R.CIM, R.WAS = 3, 4                         -- their places in mondi.luau's list
R.HOLDS = 25                                -- seconds it stays weak
R.TIMES = 1.6
local till: { [number]: number } = {}
-- Something got to it in world i.
function R.opens(i: number, t: number) till[7 - i] = t + R.HOLDS end
function R.weak(i: number, t: number): boolean return t < (till[i] or 0) end
-- What a blow in world i is worth: more once, while it is weak there.
function R.takes(i: number, t: number): number
    if not R.weak(i, t) then return 1 end
    till[i] = 0
    return R.TIMES
end
function R.till(i: number): number return till[i] or 0 end
return R
