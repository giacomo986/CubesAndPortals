--!strict
-- mirrors: a MIRROR, hung on a wall like a screen (mods/cameras) -- asked for
-- by a player from Brazil in a comment, 2026-12.
--
-- Put against a wall it hangs on it, its glass facing whoever put it there.
-- It shows what is in front of it as the eye would see it there: the room,
-- the creatures, the player before it, in first person too (core.render.mirror;
-- the engine draws each from the eye reflected in its plane). Mirrors side by
-- side and one over another on one wall are one glass: a wall of them is one
-- mirror, not a mosaic.
--
-- Made of a pane of glass and an iron ingot, two of them.
local side    = core.side()
local serving = side ~= "client"
local drawing = side ~= "server"

local NAME = "mirrors:mirror"
local FRONT = { { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 } }   -- an upright block's front: +Z, +X, -Z, -X
local THICK = 1 / 16                                          -- the glass and its back, off the wall

if serving then
    local MIRROR = core.register_node(NAME, 200, 205, 212, true, 0, "upright", 0, 0.4, "glass")
    core.node_box(MIRROR, 0.0, 0.0, 0.0, 1.0, 1.0, THICK)
    core.register_model("mirrors:mirror_held", "mirror_held.gltf")   -- tools/make_held_models.py
    core.recipe_shapeless(NAME, 2, "core:glass furnace:iron_ingot")
end

if drawing then
    -- The glasses near, merged: looked for twice a second, drawn every frame.
    type Glass = { x: number, y: number, z: number, yaw: number, w: number, h: number }
    local glasses: { Glass } = {}
    local NEAR = 24
    local looked = 1.0

    local function find(px: number, py: number, pz: number)
        local fx, fy, fz = math.floor(px), math.floor(py), math.floor(pz)
        local cells = core.find_nodes(fx - NEAR, fy - NEAR, fz - NEAR, fx + NEAR, fy + NEAR, fz + NEAR, NAME)
        -- By the plane each hangs in: its facing and the cell's place across it.
        local planes: { [string]: { [string]: boolean } } = {}
        local plane_of: { [string]: { f: number, along: number } } = {}
        for i = 1, #cells - 2, 3 do
            local x, y, z = cells[i], cells[i + 1], cells[i + 2]
            local f = core.get_facing(x, y, z) % 4
            local fr = FRONT[f + 1]
            local across = if fr[1] ~= 0 then x else z
            local key = `{f},{across}`
            local along = if fr[1] ~= 0 then z else x
            planes[key] = planes[key] or {}
            planes[key][`{along},{y}`] = true
            plane_of[key] = { f = f, along = across }
        end
        local out: { Glass } = {}
        for key, set in planes do
            local p = plane_of[key]
            local fr = FRONT[p.f + 1]
            -- Greedy: from each cell not taken, as far along as it goes, then
            -- up as far as every cell of that row goes.
            local taken: { [string]: boolean } = {}
            local list: { { number } } = {}
            for k in set do
                local a, y = string.match(k, "^(-?%d+),(-?%d+)$")
                table.insert(list, { tonumber(a) :: number, tonumber(y) :: number })
            end
            table.sort(list, function(u: { number }, v: { number }): boolean
                return if u[2] ~= v[2] then u[2] < v[2] else u[1] < v[1]
            end)
            for _, c in list do
                local a0, y0 = c[1], c[2]
                if not taken[`{a0},{y0}`] then
                    local a1 = a0
                    while set[`{a1 + 1},{y0}`] and not taken[`{a1 + 1},{y0}`] do
                        a1 += 1
                    end
                    local y1 = y0
                    local function row_free(y: number): boolean
                        for a = a0, a1 do
                            if not set[`{a},{y}`] or taken[`{a},{y}`] then
                                return false
                            end
                        end
                        return true
                    end
                    while row_free(y1 + 1) do
                        y1 += 1
                    end
                    for a = a0, a1 do
                        for y = y0, y1 do
                            taken[`{a},{y}`] = true
                        end
                    end
                    -- On the glass: the back of the cell and THICK out, a hair more.
                    local out_by = THICK + 0.003 - 0.5
                    local mid = (a0 + a1) / 2 + 0.5
                    local cx = if fr[1] ~= 0 then p.along + 0.5 + fr[1] * out_by else mid
                    local cz = if fr[1] ~= 0 then mid else p.along + 0.5 + fr[2] * out_by
                    table.insert(out, { x = cx, y = (y0 + y1) / 2 + 0.5, z = cz, yaw = math.atan2(-fr[1], fr[2]),
                                        w = a1 - a0 + 1, h = y1 - y0 + 1 })
                end
            end
        end
        glasses = out
    end

    core.event.on("core:tick", function(ev)
        looked += ev.dt
        if looked < 0.5 then
            return
        end
        looked = 0
        local me = core.players()[1]
        if me == nil then
            return
        end
        local px, py, pz = core.player_pos(me)
        if px == nil or py == nil or pz == nil then
            return
        end
        find(px, py, pz)
    end)

    core.render.pass("mirrors:glass", 40, function()
        for _, g in glasses do
            core.render.mirror(g.x, g.y, g.z, g.yaw, math.min(g.w, 16), math.min(g.h, 16))
        end
    end)
end
