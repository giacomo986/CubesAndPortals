--!strict
-- On a player's machine: a split in the air, standing, with the other side's
-- light coming through. The same wherever one leads (vuoto.luau, gloria.luau).
local TAU = 2 * math.pi
local function lot(i: number): number
    local v = math.sin(i * 127.1 + 11.7) * 43758.5453
    return v - math.floor(v)
end
return function(x: number, y: number, z: number, at: number)
    local fx = core.render.fx
    fx("rift", x, y, z, 2.1, 255, 176, 96, 255, 0.5 + 0.03 * math.sin(at * 1.7))
    fx("glow", x, y - 1.7, z, 2.6, 255, 190, 110, 80, 0.3)
    for i = 0, 15 do
        local u = (at * (0.25 + lot(i) * 0.3) + lot(i + 40)) % 1
        local o = lot(i + 80) * TAU + u * 3
        local r = 2.2 * (1 - u)
        fx("glow", x + math.cos(o) * r, y - 1.4 + lot(i + 9) * 3, z + math.sin(o) * r, 0.12, 255, 214, 150, 230 * math.sin(u * math.pi) // 1, 0.3)
    end
    fx("ring", x, y - 2.0, z, 2.2, 255, 190, 110, 150, at * 0.5 % 1)
end
