--!strict
-- The rim of an arch that is open (archi.luau): beads of light running up both
-- sides and over, three wide and four high, about the middle of the opening.
-- `along_z`: it stands in a wall that faces along x.
return function(x: number, y: number, z: number, along_z: boolean, t: number)
    local fx = core.render.fx
    for k = 0, 43 do
        local d = (k / 44 * 11 + t * 0.5) % 11
        local u, v = if d < 4 then -1.5 elseif d < 7 then d - 5.5 else 1.5, if d < 4 then d - 2 elseif d < 7 then 2 else 9 - d
        local px, pz = if along_z then x else x + u, if along_z then z + u else z
        fx("glow", px, y + v, pz, 0.2 + 0.08 * math.sin(t * 3 + k), 255, 206, 130, 210, 0.2)
        if k % 4 == 0 then fx("glow", px, y + v, pz, 0.6, 186, 120, 255, 90, 0.3) end
    end
end
