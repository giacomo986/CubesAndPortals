--!strict
-- The bride's veil, in the flooded crypt: over the water at its far end, beside
-- the stone that says she came looking for it and did not see it. It is to be
-- shown to the groom, dragged back to his church at the end of the chase
-- (docs/SPOSI_E_ORCO.it.md): that is still to be made, and until then it is kept.
local L = require("./layout")
local C = require("./cose")
local VELO = "cimitero:velo_sposa"
core.register_item(VELO, 1)
core.register_model(VELO .. "_held", "velo_sposa_held.gltf")
local X, Y, Z = L.VELO.x, L.VELO.y, L.VELO.z

local clock, again, there = 0.0, 0.0, false
core.event.on("core:tick", function(ev)
    clock += ev.dt
    again -= ev.dt
    if again > 0 then return end
    again = 0.1
    local now = false
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x == nil or y == nil or z == nil then continue end
        local d = (x - X) ^ 2 + (z - Z) ^ 2
        if d > 50 * 50 or y > L.G then continue end
        local has = core.bag_count(p, VELO) > 0
        if has then continue end                   -- lost, it is again where the water put it
        now = true
        if d < 2.4 ^ 2 and math.abs(y - Y) < 3 and core.give_item(p, VELO, 1) > 0 then
            core.play_sound("cimitero:sposa_nome", X, Y + 1, Z)
            C.burst("anima", X, Y, Z)
            core.notice(p, "Il velo di Lisandra. È stato nell'acqua tutto questo tempo, ed è asciutto. Tienilo per Tobia.")
            now = false
            break
        end
    end
    if now then
        local up = Y + 0.95 + math.sin(clock * 1.3) * 0.12
        C.thing("velo_sposa", VELO .. "_held", X, up, Z, clock * 0.7 % 6.283, math.rad(-90), 0, 1.8)
        for i = 1, 3 do C.light("velo_sposa_" .. i, C.at(X, Y + 1.7 + i * 0.8, Z), 0.62 - i * 0.12, 190, 180, 255) end
    elseif there then
        C.clear("velo_sposa")
    end
    there = now
end)
return nil
