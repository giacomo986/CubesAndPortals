--!strict
-- Where the house is, and what in it stops a body: blocks nobody sees, cut to the measure of what is drawn (tools/casa).
local Y0 = 20                                   -- the floor; x 0..9 and z -6..0 inside
local DOOR = { 7.5, -6.5 }                      -- the middle of the doorway: the node behind the north wall's face
local NOTHING = core.register_model("casa:niente", "niente.gltf")

-- ------------------------------------------------ what stops a body: { x0, y0, z0, x1, y1, z1 }, the floor at 0
local SOLID = {
    { -1, -1, -7, 10, 0, 1 }, { -1, 2.75, -7, 10, 4, 1 },                                      -- floor and ceiling
    { -1, 0, -7, 0, 2.75, 1 }, { 9, 0, -7, 10, 2.75, 1 }, { 0, 0, 0.02, 9, 2.75, 1 },           -- west, east, south
    { 0, 0, -7, 7, 2.75, -6 }, { 8, 0, -7, 9, 2.75, -6 }, { 7, 2, -7, 8, 2.75, -6 },            -- north, round the door
    { 1.68, 0, -5.88, 3.62, 0.45, -5.02 }, { 1.68, 0.45, -5.88, 3.62, 0.78, -5.55 },            -- the sofa
    { 0.8, 0, -2.95, 1.4, 0.45, -2.45 }, { 2.1, 0, -4.16, 3.3, 0.41, -3.54 },                    -- the armchair, the low table
    { 0, 0, -4.92, 0.58, 0.68, -2.48 }, { 0.02, 0.68, -4.0, 0.55, 1.17, -3.4 },                 -- the cabinet, the television
    { 0.4, 0, -5.95, 1.1, 2.05, -5.05 }, { 3.6, 0, -6, 5.9, 2.31, -5.3 },                       -- the stove, the shelves
    { 1.15, 0, -1.03, 3.01, 0.75, -0.17 }, { 1.8, 0, -1.65, 2.45, 0.42, -1.05 },                -- the desk and its chair (between the two chairs one gets to the mirror)
    { 5.5, 0, -3.1, 6.6, 0.76, -2.0 },                                                          -- the table
    { 4.93, 0, -2.97, 5.37, 0.47, -2.53 }, { 6.13, 0, -3.77, 6.57, 0.47, -3.33 }, { 6.33, 0, -1.72, 6.77, 0.47, -1.28 },
    { 8.42, 0, -3.1, 9, 0.92, 0 }, { 8.34, 0, -4.08, 9, 1.72, -3.42 }, { 8.76, 1.42, -3.2, 9, 2.2, -1.0 },    -- the kitchen
    { 0.38, 0, -0.8, 0.86, 1.2, -0.3 }, { 6.16, 0, -0.74, 6.68, 0.7, -0.22 },                   -- the plants
    { 8.0, 0, -5.97, 8.34, 2.0, -5.03 },                                                        -- the door, open
    { 1.1, 0, -5.97, 1.64, 0.4, -5.63 }, { 1.2, 0, -5.72, 1.4, 0.45, -5.1 },                    -- the firewood, the chainsaw on it
    { 8.46, 0, -4.69, 8.94, 0.55, -4.21 }, { 3.28, 0, -0.26, 3.44, 1.1, 0 },                    -- the barrel, the spade
}
local LEVER = { 6, 1, -7 }                      -- its cell: it is on the wall's face
local solids: { [string]: number } = {}         -- a block for each shape of cell, by the shape
local cells: { { number } } = {}                -- x, y, z, block
local function carve()
    local shapes: { [string]: { any } } = {}
    for _, b in SOLID do
        for x = math.floor(b[1]), math.ceil(b[4]) - 1 do
            for y = math.floor(b[2]), math.ceil(b[5]) - 1 do
                for z = math.floor(b[3]), math.ceil(b[6]) - 1 do
                    local key = `{x} {y} {z}`
                    local s = shapes[key] or { x, y, z, {} }
                    shapes[key] = s
                    table.insert(s[4], string.format("%.2f %.2f %.2f %.2f %.2f %.2f", math.max(b[1] - x, 0), math.max(b[2] - y, 0),
                        math.max(b[3] - z, 0), math.min(b[4] - x, 1), math.min(b[5] - y, 1), math.min(b[6] - z, 1)))
                end
            end
        end
    end
    local keys = {}
    for key in shapes do table.insert(keys, key) end
    table.sort(keys)
    for _, key in keys do
        local s = shapes[key]
        table.sort(s[4])
        local lever = s[1] == LEVER[1] and s[2] == LEVER[2] and s[3] == LEVER[3]
        local shape = (if lever then "leva " else "") .. table.concat(s[4], "|")
        local id = solids[shape]
        if id == nil then
            local n = 0
            for _ in solids do n += 1 end
            id = core.register_node(if lever then "casa:leva" else `casa:solido_{n}`, 200, 196, 188, true)
            for _, box in s[4] do
                local v = string.split(box, " ")
                core.node_box(id, tonumber(v[1]) :: number, tonumber(v[2]) :: number, tonumber(v[3]) :: number, tonumber(v[4]) :: number, tonumber(v[5]) :: number, tonumber(v[6]) :: number)
            end
            core.node_model(id, NOTHING)
            -- What the crosshair finds: the lever's plate; of the others nothing, or a sofa would have a frame of a cube round it.
            if lever then core.node_selection_box(id, 0.64, 0.0, 0.98, 0.86, 0.32, 1.04)
            else core.node_selection_box(id, 0, 0, 0, 0.001, 0.001, 0.001) end
            solids[shape] = id
        end
        table.insert(cells, { s[1], s[2] + Y0, s[3], id })
    end
end
carve()
-- The outer door, shut when there is nowhere it leads to: the two cells of the doorway.
local SHUT = core.register_node("casa:uscio", 130, 160, 140, true)
core.node_box(SHUT, 0, 0, 0.5, 1, 1, 0.8)
core.node_model(SHUT, NOTHING)
return { SHUT = SHUT, Y0 = Y0, DOOR = DOOR, LEVER = LEVER, cells = cells }
