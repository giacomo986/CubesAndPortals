--!strict
-- The hand held out. From over the shoulder one's look goes level and far, and
-- what is lower than the eyes is never under it: a letter box, a lever. So the
-- right button, wherever it fell, is for what stands in front within reach; the
-- others hear of it as the `core:used` it was meant to be.
local REACH = 3
local THINGS = { "leva", "buca", "buca_sarta", "buca_fabbro", "buca_campanaro", "buca_forno", "buca_sposa", "bronzo", "stele" }

local M = {}
function M.start(B: { [string]: number }, looks: (number) -> (number, number), busy: (number) -> boolean, holds: (number) -> ())
    local ours: { [number]: string } = {}
    for _, name in THINGS do ours[B[name]] = name end
    local waits: { [number]: number } = {}       -- by player: until when a click may still come by itself
    local done: { [number]: number } = {}        -- and when one last found something
    local clock = 0

    -- What is nearest in front: of the body, or of the lens.
    local function before(p: number): (number?, number, number, number)
        local px, py, pz = core.player_pos(p)
        if px == nil or py == nil or pz == nil then return nil, 0, 0, 0 end
        local bx, _, bz = core.player_look(p)
        local lx, lz = looks(p)
        local best, id, x, y, z = math.huge, nil :: number?, 0, 0, 0
        for rank, name in THINGS do
            local got = core.find_nodes(px // 1 - 3, py // 1 - 1, pz // 1 - 3, px // 1 + 3, py // 1 + 2, pz // 1 + 3, "cimitero:" .. name)
            for i = 1, #got - 2, 3 do
                local dx, dz = got[i] + 0.5 - px, got[i + 2] + 0.5 - pz
                local d = math.sqrt(dx * dx + dz * dz)
                if d > REACH then continue end
                local front = math.max(dx * (bx or 0) + dz * (bz or 0), dx * lx + dz * lz) / math.max(d, 0.01)
                if d > 0.9 and front < 0.35 then continue end
                local cost = d - front + (if name == "stele" then 1 else 0)
                if cost < best then best, id, x, y, z = cost, B[name], got[i], got[i + 1], got[i + 2] end
            end
        end
        return id, x, y, z
    end
    local function takes(p: number): boolean
        if busy(p) then return false end
        local id, x, y, z = before(p)
        if id == nil then return false end
        if ours[id] ~= "stele" then holds(p) end
        waits[p], done[p] = nil, clock
        core.event.emit("core:used", { x = x, y = y, z = z, id = id, player = p, held = "" })
        return true
    end

    core.event.on("core:used", function(ev)
        local p = ev.player :: number
        if ours[ev.id :: number] then
            waits[p], done[p] = nil, clock
        elseif clock - (done[p] or -1) < 0.6 then
            ev.cancel = true                    -- the same click, come late: it has had its answer
        elseif takes(p) then
            ev.cancel = true
        end
    end)
    core.event.on("core:used_mob", function(ev) waits[ev.player :: number], done[ev.player :: number] = nil, clock end)      -- it was for them
    core.event.on("core:tick", function(ev)
        clock += ev.dt
        for p, at in waits do
            if clock < at then continue end
            waits[p] = nil
            takes(p)
        end
    end)
    -- From the screen (regia.luau): the button went down, with nobody to fight. The click itself may come a moment later, or never, if it fell on the sky.
    core.event.on("core:net_message", function(ev)
        local p = ev.player :: number
        if ev.text == "tocca" and clock - (done[p] or -1) > 0.3 then waits[p] = clock + 0.2 end
    end)
end
return M
