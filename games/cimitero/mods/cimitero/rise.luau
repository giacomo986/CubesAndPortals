--!strict
-- How a soul at peace goes up: the same on the server, which moves it
-- (anime.luau), and on a player's machine, which lights it (cielo.luau).
local R = {}
R.RISES, R.GONE, R.OVER = 1.9, 7.8, 11.0       -- seconds: off the ground, turned to light, the sky shut again
R.HIGH = 6.6                                   -- how far up it goes

-- How high it is at that second.
function R.up(t: number): number
    local u = math.clamp((t - R.RISES) / (R.GONE - R.RISES), 0, 1)
    return R.HIGH * u * u * (2 - u)
end

return R
