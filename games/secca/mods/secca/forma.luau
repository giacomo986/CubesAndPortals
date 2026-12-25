--!strict
-- The Lantern's shape, the same for the server, which strikes with it, and for
-- the players' machines, which draw it. Its own measures: ahead of its middle,
-- to its left, up, in nodes (tools/make_lanterna.py's PIVOTS).
local F = {}
export type Pose = { x: number, y: number, z: number, yaw: number, pitch: number }
F.ARM = { 12, 0, 20 }                        -- where the lure's arm comes out of its head
F.LIGHT = 13.5                               -- how far under the arm's tip the lamp is
F.HALF = 9                                   -- the beam, in degrees from its middle to its rim
F.HEART = { -8, 0, -3 }

function F.spot(p: Pose, a: number, l: number, u: number): (number, number, number)
    local cy, sy, cp, sp = math.cos(p.yaw), math.sin(p.yaw), math.cos(p.pitch), math.sin(p.pitch)
    local y2, z2 = u * cp + a * sp, u * sp - a * cp
    return p.x - l * cy + z2 * sy, p.y + y2, p.z + l * sy + z2 * cy
end
-- The end of the arm, swung to its left by that angle: the lighthouse hangs from it.
function F.tip(p: Pose, swing: number): (number, number, number)
    return F.spot(p, F.ARM[1] + 48 * math.cos(swing), 48 * math.sin(swing), 45)
end
function F.beam(yaw: number, down: number): (number, number, number)
    local c = math.cos(down)
    return -math.sin(yaw) * c, -math.sin(down), -math.cos(yaw) * c
end
type Ball = { x: number, y: number, z: number, r: number }
-- Whether something stands between two places.
function F.shaded(ax: number, ay: number, az: number, bx: number, by: number, bz: number, balls: { Ball }): boolean
    local dx, dy, dz = bx - ax, by - ay, bz - az
    local long = dx * dx + dy * dy + dz * dz
    for _, b in balls do
        local t = ((b.x - ax) * dx + (b.y - ay) * dy + (b.z - az) * dz) / long
        if t > 0 and t < 1 and (ax + dx * t - b.x) ^ 2 + (ay + dy * t - b.y) ^ 2 + (az + dz * t - b.z) ^ 2 < b.r * b.r then return true end
    end
    return false
end
-- Whether the beam from there, that way, falls on that place.
function F.lit(ax: number, ay: number, az: number, dx: number, dy: number, dz: number, x: number, y: number, z: number, balls: { Ball }): boolean
    local vx, vy, vz = x - ax, y - ay, z - az
    local far = math.sqrt(vx * vx + vy * vy + vz * vz)
    if far < 0.1 or (vx * dx + vy * dy + vz * dz) / far < math.cos(math.rad(F.HALF)) then return false end
    return not F.shaded(ax, ay, az, x, y, z, balls)
end
function F.turned(from: number, to: number, most: number): number
    return from + math.clamp((to - from + math.pi) % (2 * math.pi) - math.pi, -most, most)
end
function F.off(from: number, to: number): number return (to - from + math.pi) % (2 * math.pi) - math.pi end
return F
