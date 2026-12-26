--!strict
-- Turned earth, with something under it: a heap as long as a grave, a shovel
-- left standing in it and a lantern on that (tools/make_tumulo.py, mucchi.luau).
-- Only a shovel turns it over (duello.luau, D.digs), and what was buried there
-- is found once in that world; the hole stays.
-- They are laid while the world runs and not by layout.luau, so a world
-- already begun has them too.
local L = require("./layout")
local G, AX = L.G, L.AX

-- Where, from the avenue's middle, and how many lumini lie there.
local MOUNDS = {
    { u = -20, z = 44, holds = 6 }, { u = 21, z = 74, holds = 8 }, { u = -17, z = 82, holds = 8 }, { u = 24, z = 98, holds = 10 },
    { u = -23, z = 122, holds = 10 }, { u = 18, z = 136, holds = 12 },
}
local NEAR = 3.2                                 -- metres: who comes this close is told what it takes

return function(B: { [string]: number }, stile: any, duello: any)
    local places: { { x: number, z: number }? } = {}
    local told: { [string]: boolean } = {}
    local function dug(i: number): boolean return core.storage_get("scavo:" .. i) == "1" end
    local function empty(x: number, z: number): boolean
        local here = core.get_block(x, G + 1, z)
        return (here == 0 or here == B.tumulo or here == B.tumulo_aperto) and core.get_block(x, G + 2, z) == 0 and core.node_solid(core.get_block(x, G, z))
    end
    -- The heap is three cells long, and its lantern hangs out of the middle one; with one more all round it is seen better.
    local function room(x: number, z: number, wide: number): boolean
        for a = -wide, wide do
            for b = -wide, wide do if not empty(x + a, z + b) then return false end end
        end
        return true
    end
    -- The nearest bare ground to where it is meant to be, with room round it if there is any.
    local function find(i: number): { x: number, z: number }?
        local m = MOUNDS[i]
        for wide = 2, 0, -1 do
            for r = 0, 6 do
                for a = -r, r do
                    for b = -r, r do
                        if math.max(math.abs(a), math.abs(b)) ~= r then continue end
                        local x, z = AX + m.u + a, m.z + b
                        if room(x, z, wide) then return { x = x, z = z } end
                    end
                end
            end
        end
        return nil
    end
    local function lay(i: number, at: { x: number, z: number })
        local m = MOUNDS[i]
        -- A world begun before they were this long may have one laid in a tighter place.
        for x = AX + m.u - 6, AX + m.u + 6 do
            for z = m.z - 6, m.z + 6 do
                local here = core.get_block(x, G + 1, z)
                if (here == B.tumulo or here == B.tumulo_aperto) and (x ~= at.x or z ~= at.z) then core.set_block(x, G + 1, z, 0) end
            end
        end
        core.set_block(at.x, G + 1, at.z, B.tumulo)
        places[i] = at
    end
    local function tells()
        local text = "mucchi"
        for i in MOUNDS do
            local at = places[i]
            if at then text ..= string.format("\t%.1f\t%d\t%.1f", at.x + 0.5, G + 1, at.z + 0.5) end
        end
        core.net.send(0, text)
    end

    local again = 0.0
    core.event.on("core:tick", function(ev)
        again -= ev.dt
        if again > 0 then return end
        again = 1
        for i, m in MOUNDS do
            if dug(i) then continue end
            for _, p in core.players() do
                local x, y, z = core.player_pos(p)
                if x == nil or y == nil or z == nil then continue end
                local at = places[i]
                if at == nil then
                    if (x - AX - m.u) ^ 2 + (z - m.z) ^ 2 < 60 * 60 then
                        at = find(i)
                        if at then lay(i, at) end
                    end
                    continue
                end
                local key = p .. ":" .. i
                local far = (x - at.x - 0.5) ^ 2 + (z - at.z - 0.5) ^ 2
                if far > 12 * 12 then told[key] = nil
                elseif far < NEAR * NEAR and math.abs(y - G - 1) < 3 and not told[key] then
                    told[key] = true
                    core.notice(p, "Terra smossa di fresco. Pala in mano e un colpo: clic sinistro.")
                end
            end
        end
        tells()
    end)

    duello.digs = function(p: number, x: number, y: number, z: number): boolean
        for i, m in MOUNDS do
            local at = places[i]
            if at == nil or dug(i) or math.abs(y - G - 1) > 2 then continue end
            -- Anywhere along it.
            local dz = math.max(0, math.abs(at.z + 0.5 - z) - 0.8)
            if (at.x + 0.5 - x) ^ 2 + dz * dz > 2.2 ^ 2 then continue end
            core.storage_set("scavo:" .. i, "1")
            core.set_block(at.x, G + 1, at.z, B.tumulo_aperto)
            places[i] = nil
            stile.pay(p, m.holds)
            core.heal(p, 4)
            core.play_sound("cimitero:scavo", at.x, G + 1, at.z)
            core.net.send(0, string.format("scavato\t%.2f\t%.2f\t%.2f\t%d", at.x + 0.5, G + 1, at.z + 0.5, m.holds))
            tells()
            core.notice(p, `Sotto la terra smossa qualcuno aveva nascosto {m.holds} lumini.`)
            return true
        end
        return false
    end

    return function()                          -- all of them filled in again (/cimitero capo)
        for i in MOUNDS do core.storage_set("scavo:" .. i, "") end
        table.clear(told)
    end
end
