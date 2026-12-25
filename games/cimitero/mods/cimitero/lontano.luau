--!strict
-- What is seen from far off is there before it is seen. The village and the
-- cathedral hang in a void with nothing to hide behind: a piece at a time, as
-- one came near, they were seen being made. So each is made and sent while one
-- is still on the way to it (core.stream_ahead) -- the village from the church
-- on, once the ring is hers; the way to the Celebrante and his cathedral from
-- there too, once he can be reached; and the vaults while one is in the nave.
local L = require("./layout")
local M = {}
type Place = { x: number, y: number, z: number, r: number }
local BORGO: Place = { x = L.AX, y = L.BORGO.y, z = 1086, r = 3 }
local CORTE: Place = { x = L.AX, y = L.G + 4, z = 220, r = 2 }
local VIA: Place = { x = L.AX, y = L.DUOMO.y, z = 1470, r = 3 }
local DUOMO: Place = { x = L.AX, y = L.DUOMO.y, z = 1640, r = 3 }
local VOLTA: Place = { x = L.AX, y = L.VOLTA.y, z = 1756, r = 2 }

function M.start(village: () -> boolean, cathedral: () -> boolean)
    local has: { [number]: { Place? } } = {}
    local again = 0.0
    core.event.on("core:tick", function(ev)
        again -= ev.dt
        if again > 0 then return end
        again = 0.5
        local now: { [number]: { Place? } } = {}
        for _, p in core.players() do
            local _, _, z = core.player_pos(p)
            if z == nil then continue end
            local want: { Place? } = {}
            if L.in_duomo(z) then want[1], want[2], want[3] = VIA, DUOMO, VOLTA
            elseif L.in_borgo(z) then want[1], want[2] = BORGO, CORTE
            elseif z > 120 then
                if village() then want[1] = BORGO end
                if cathedral() then want[2], want[3] = VIA, DUOMO end
            end
            local had = has[p] or {}
            for i = 1, 3 do
                local w = want[i]
                if w == had[i] then continue end
                if w then core.stream_ahead(p, i, w.x, w.y, w.z, w.r) else core.stream_ahead(p, i, 0, 0, 0, 0) end
            end
            now[p] = want
        end
        has = now
    end)
end
return M
