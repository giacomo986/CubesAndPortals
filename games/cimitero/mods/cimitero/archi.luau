--!strict
-- The two doors one sees through. The way home from the crypt, sunk in its end
-- wall; and the arch the bride was to stand under, at the end of the court,
-- which opens onto her village once the ring is hers again: two openings of
-- this same world (core.portal_open), so one walks across with no dark in
-- between, and sees the other side from this one. vuoto.luau lights their rim.
--
-- Laid while the world runs and not by layout.luau, as scavi.luau does, so a
-- world already begun has them too.
local L = require("./layout")
local C, G, AX = L.CRIPTA_Y, L.G, L.AX
local HERE, THERE = L.BORGO.tear, L.BORGO.back

local cells: { { any } } = {}                    -- x, y, z, what
local function box(u0: number, u1: number, y0: number, y1: number, z: number, what: string)
    for u = u0, u1 do for y = y0, y1 do table.insert(cells, { AX + u, y, z, what }) end end
end
-- An arch in `z`, open three wide and four high, with stone behind it at `back`.
local function arch(y: number, z: number, back: number)
    box(-2, 2, y, y + 4, back, "marmo_scuro")
    box(-1, 1, y, y + 3, z, "")
    for _, s in { -2, 2 } do box(s, s, y, y + 4, z, "marmo") end
    box(-1, 1, y + 4, y + 4, z, "marmo")
end
box(-1, 1, C + 1, C + 3, L.DOOR_Z, "marmo")
box(0, 0, C + 1, C + 2, L.DOOR_Z, "")
box(-1, 1, G + 1, G + 1, 255, "")                -- the step before it: one walks in level
arch(G + 1, HERE.z // 1, HERE.z // 1 + 1)
box(-2, 2, L.BORGO.y - 1, L.BORGO.y - 1, THERE.z // 1 - 1, "pietra_scura")
arch(L.BORGO.y, THERE.z // 1, THERE.z // 1 - 1)

local M = {}
function M.start(B: { [string]: number }, open: () -> boolean)
    -- One cell given twice: the last word is the one that counts.
    local last: { [string]: { any } } = {}
    for _, c in cells do last[`{c[1]} {c[2]} {c[3]}`] = c end
    local left = true
    local a, b, linked = -1, -1, false
    local again = 0.0
    core.event.on("core:tick", function(ev)
        again -= ev.dt
        if again > 0 then return end
        again = 1
        if left then
            left = false
            for _, c in last do
                local id = if c[4] == "" then 0 else B[c[4]]
                local now = core.get_block(c[1], c[2], c[3])
                if now == nil then left = true elseif now ~= id then core.set_block(c[1], c[2], c[3], id) end
            end
        end
        if open() then
            if a < 0 then a = core.portal_open(HERE.x, HERE.y, HERE.z, 0, -1, 0, 1.5, 2) end
            if b < 0 then b = core.portal_open(THERE.x, THERE.y, THERE.z, 0, 1, 0, 1.5, 2) end
            if a >= 0 and b >= 0 and not linked then
                core.portal_flat(a)
                core.portal_flat(b)
                linked = core.portal_link(a, b)
            end
        elseif a >= 0 or b >= 0 then
            core.portal_close(HERE.x, HERE.y, HERE.z)
            core.portal_close(THERE.x, THERE.y, THERE.z)
            a, b, linked = -1, -1, false
        end
    end)
end
return M
