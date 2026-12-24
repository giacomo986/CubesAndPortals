--!strict
-- Fresh earth, with something under it: only a shovel turns it over
-- (duello.luau, D.digs), and what was buried there is found once in that world.
-- The mounds are laid while the world runs and not by layout.luau, so a world
-- already begun has them too.
local L = require("./layout")
local G, AX = L.G, L.AX

-- Where, from the avenue's middle, and how many lumini lie there.
local MOUNDS = {
    { u = -20, z = 44, holds = 6 }, { u = 21, z = 74, holds = 8 }, { u = -17, z = 82, holds = 8 }, { u = 24, z = 98, holds = 10 },
    { u = -23, z = 122, holds = 10 }, { u = 18, z = 136, holds = 12 },
}

return function(B: { [string]: number }, stile: any, duello: any)
    local places: { { x: number, z: number }? } = {}
    local function dug(i: number): boolean return core.storage_get("scavo:" .. i) == "1" end
    -- The nearest bare ground to where it is meant to be.
    local function find(i: number): { x: number, z: number }?
        local m = MOUNDS[i]
        for r = 0, 4 do
            for a = -r, r do
                for b = -r, r do
                    if math.max(math.abs(a), math.abs(b)) ~= r then continue end
                    local x, z = AX + m.u + a, m.z + b
                    local here = core.get_block(x, G + 1, z)
                    if here == B.tumulo then return { x = x, z = z } end
                    if here ~= 0 or core.get_block(x, G + 2, z) ~= 0 or not core.node_solid(core.get_block(x, G, z)) then continue end
                    return { x = x, z = z }
                end
            end
        end
        return nil
    end

    local again = 0.0
    core.event.on("core:tick", function(ev)
        again -= ev.dt
        if again > 0 then return end
        again = 1
        for i, m in MOUNDS do
            if places[i] or dug(i) then continue end
            for _, p in core.players() do
                local x, _, z = core.player_pos(p)
                if x and (x - AX - m.u) ^ 2 + (z - m.z) ^ 2 < 40 * 40 then
                    local at = find(i)
                    if at then
                        core.set_block(at.x, G + 1, at.z, B.tumulo)
                        places[i] = at
                    end
                    break
                end
            end
        end
    end)

    duello.digs = function(p: number, x: number, y: number, z: number): boolean
        for i, m in MOUNDS do
            local at = places[i]
            if at == nil or dug(i) or (at.x + 0.5 - x) ^ 2 + (at.z + 0.5 - z) ^ 2 > 2.2 ^ 2 or math.abs(y - G - 1) > 2 then continue end
            core.storage_set("scavo:" .. i, "1")
            core.set_block(at.x, G + 1, at.z, 0)
            places[i] = nil
            stile.pay(p, m.holds)
            core.heal(p, 4)
            core.play_sound("cimitero:scavo", at.x, G + 1, at.z)
            core.net.send(0, string.format("terra\t%.2f\t%.2f\t%.2f", at.x + 0.5, G + 1, at.z + 0.5))
            core.notice(p, `Sotto la terra smossa qualcuno aveva nascosto {m.holds} lumini.`)
            return true
        end
        return false
    end

    return function()                          -- all of them filled in again (/cimitero capo)
        for i in MOUNDS do core.storage_set("scavo:" .. i, "") end
    end
end
