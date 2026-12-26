--!strict
-- Whoever carries a chain (predoni.luau's arms: one raider in three, and
-- Mirella). It hangs from the fist and drags along the ground, and it is no club: they stop
-- three metres off, whirl it over their head while the ground ahead of them turns
-- red, and bring it down along that lane. Beside the lane it touches nobody, and
-- while they gather it up again they are open. catene.luau draws it.
local C = require("./cose")
local W = require("./banda")
local B = require("./buggy")
local M = {}
W.model("lucchetto")
local STOPS, GOES, LONG, WIDE = 3.0, 3.9, 3.7, 0.95
local LOCKED, LANDS, OVER = 0.55, 0.8, 1.5     -- seconds: aimed until, down at, done
local ITEM = "wasteland:catena_arma"

-- who(): whom they are after, if anybody, and whether they still have it in their hand.
type Bearer = { id: number, who: () -> (number?, boolean), hurts: number, does: string, t: number, cool: number, way: number, says: number, down: boolean }
local all: { [number]: Bearer } = {}
function M.bears(id: number, hurts: number, who: () -> (number?, boolean))
    if id ~= 0 then all[id] = { id = id, who = who, hurts = hurts, does = "caccia", t = 0, cool = 0.4, way = 0, says = 0, down = false } end
end

table.insert(W.steps, function(dt: number)
    for id, b in all do
        local x, y, z = core.mob_pos(id)
        local key = "sferza" .. id
        if x == nil or y == nil or z == nil or core.mob_life(id) == nil then
            all[id] = nil
            C.drop(key)
            core.net.send(0, `catena\t{id}\t0`)
            continue
        end
        local p: number?, holds: boolean = b.who()
        b.says -= dt
        if b.says <= 0 then
            b.says = 0.7
            core.net.send(0, `catena\t{id}\t{if holds then 1 else 0}`)
        end
        local px: number, py: number, pz: number = 0, 0, 0
        local here = false
        if p and holds then
            local a, c, d = core.player_pos(p)
            if a and c and d then px, py, pz, here = a, c, d, true end
        end
        if p == nil or not here then
            if b.does == "sferza" then
                C.drop(key)
                if holds then core.mob_act(id, "", ITEM) end
            end
            if not holds then b.says = math.min(b.says, 0) end
            b.does = "caccia"
            continue
        end
        b.t += dt
        b.cool -= dt
        local dx, dz = px - x, pz - z
        local d = math.max(math.sqrt(dx * dx + dz * dz), 0.05)
        if b.does == "caccia" then
            if d < STOPS and math.abs(py - y) < 2 then
                b.does, b.t = "ferma", 0
                core.mob_hunt(id, 0)
            end
        elseif b.does == "ferma" then
            core.mob_face(id, px, pz)
            if d > GOES or math.abs(py - y) > 2.5 then
                b.does = "caccia"
                core.mob_hunt(id, p)
            elseif b.cool <= 0 and W.may(p, x, z) then
                W.takes(p, OVER)
                b.does, b.t, b.down = "sferza", 0, false
                b.way = math.atan2(-dx, -dz)
                core.mob_act(id, "frusta", ITEM)
                core.net.send(0, string.format("sferza\t%d\t%.3f", id, b.way))
                C.burst("lampo", 0, 0, 0, id, 2.1)
                W.sound("trainati_catena", x, y, z)
            end
        else
            if b.t < LOCKED then
                b.way = math.atan2(-dx, -dz)
                core.mob_face(id, px, pz)
            else
                core.mob_face(id, x - math.sin(b.way) * 5, z - math.cos(b.way) * 5)
            end
            if not b.down then C.lane(key, id, id, -math.pi / 2 - b.way, LONG, WIDE) end
            if b.t >= LANDS and not b.down then
                b.down = true
                C.drop(key)
                local fx, fz = -math.sin(b.way), -math.cos(b.way)
                C.burst("polvere", x + fx * 2.9, y, z + fz * 2.9)
                W.sound("lamiera_urto", x + fx * 2, y, z + fz * 2)
                local ahead, side = dx * fx + dz * fz, math.abs(dx * fz - dz * fx)
                if ahead > -0.3 and ahead < LONG and side < WIDE and math.abs(py - y) < 1.4 then W.reaches(p, b.hurts, fx, fz, if B.driving[p] then 0 else 5) end
            end
            if b.t >= OVER then
                b.does, b.t, b.cool = "ferma", 0, 1.3 + math.random() * 1.2
                core.mob_act(id, "", ITEM)
            end
        end
    end
end)
return M
