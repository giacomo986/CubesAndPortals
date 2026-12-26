--!strict
-- The doors one sees through. The way home from the crypt, sunk in its end
-- wall; the arch the bride was to stand under, at the end of the court, which
-- opens onto her village once the ring is hers again; and one in the
-- cathedral's side aisle, under a window, which opens onto the Celebrante's
-- once the clock has struck, wherever on the way to it one had come: openings
-- of this same world (core.portal_open), so one walks across with no dark in
-- between, and sees the other side from this one. vuoto.luau and gloria.luau
-- light their rim.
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

-- The one in the aisle: across the wall, which faces along x. And the four it may lead to.
local SIDE, OUTS = L.DUOMO.arch, L.DUOMO.outs
do
    local x, y, z = SIDE.x // 1 - AX, G + 1, SIDE.z // 1
    for dz = -2, 2 do
        for h = 0, 4 do
            table.insert(cells, { AX + x - 1, y + h, z + dz, "marmo_scuro" })
            table.insert(cells, { AX + x, y + h, z + dz, if math.abs(dz) == 2 or h == 4 then "marmo" else "" })
        end
    end
    for _, o in OUTS do
        local u, oz, oy = o.x // 1 - AX, o.z // 1, L.DUOMO.y
        for _, k in { -1, 0, 1 } do for dz = 0, 2 do for h = 0, 3 do table.insert(cells, { AX + u + k, oy + h, oz + dz, "" }) end end end
        box(u - 2, u + 2, oy, oy + 4, oz - 1, "marmo_scuro")
        box(u - 2, u + 2, oy - 1, oy - 1, oz - 1, "pietra_scura")
        for _, s in { -2, 2 } do box(u + s, u + s, oy, oy + 4, oz, "marmo") end
        box(u - 1, u + 1, oy + 4, oy + 4, oz, "marmo")
    end
end

type Place = { x: number, y: number, z: number }
-- Two openings that lead to each other for as long as they are wanted: called each second, with where the second one is now.
local function pair(here: Place, axis: number, sign: number): (Place?) -> ()
    local a, b, linked = -1, -1, false
    local there: Place? = nil
    return function(want: Place?)
        if there and want ~= there then
            core.portal_close(there.x, there.y, there.z)
            b, linked = -1, false
            if want == nil then
                core.portal_close(here.x, here.y, here.z)
                a = -1
            end
        end
        there = want
        if want == nil then return end
        if a < 0 then a = core.portal_open(here.x, here.y, here.z, axis, sign, 0, 1.5, 2) end
        if b < 0 then b = core.portal_open(want.x, want.y, want.z, 0, 1, 0, 1.5, 2) end
        if a >= 0 and b >= 0 and not linked then
            core.portal_flat(a)
            core.portal_flat(b)
            linked = core.portal_link(a, b)
        end
    end
end

local M = {}
-- `come`: how far one has come on the way to the Celebrante, 1 to 4; 0: there is none yet.
function M.start(B: { [string]: number }, open: () -> boolean, come: () -> number)
    local village, church = pair(HERE, 0, -1), pair(SIDE, 1, 1)
    -- One cell given twice: the last word is the one that counts.
    local last: { [string]: { any } } = {}
    for _, c in cells do last[`{c[1]} {c[2]} {c[3]}`] = c end
    local left = true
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
        village(if open() then THERE else nil)
        church(OUTS[come()])
    end)
end
return M
