--!strict
-- fire: fire, the flint and steel that lights it, and lava carried in a
-- bucket -- asked for by a player from Brazil in a comment, 2026-12.
--
-- FIRE is a block that is walked through and gives light. It stands on a
-- floor or beside something that burns, and goes out a few seconds after it
-- has nothing left to burn, at once in water's reach. It rests on a face: on
-- the floor (fire:fire) or up a wall (fire:fire_wall, wallmounted, its front
-- out of the wall), the face it was lit on or, caught by itself, its floor
-- and else what burns beside it; and its flames leap and sway (the models'
-- clip "flicker"). Once a second each fire:
--   * eats a block that burns beside it now and then -- wood, leaves, wool,
--     plants, what is made of them -- and that block is fire then, so a tree
--     burns down from where it was lit and a house with it. Slowly, and never
--     twice alike: a fire first burns for a while of its own (RIPE) and then
--     eats a plank in under a minute or so, a leaf in twenty seconds;
--   * catches an air cell near it beside something that burns: how it runs
--     along a wall, up a trunk and across a forest floor.
-- The world's rule fire_spread (mods/rules, /rule fire_spread off) keeps it to
-- the cell it was lit in, for a server whose players would rather keep their
-- houses; and a guard or a territory that refuses a block there refuses a
-- fire lit by hand.
--
-- A body in fire or lava BURNS for a few seconds after, a point a second, with
-- flames on it everybody sees: a player, an animal, a zombie. Water puts it
-- out. Right click a creature with the flint and steel to set it alight.
--
-- The lighter (mods/infernoportal's: the flint and steel, one item): an iron
-- ingot and a flint, or coal. Right click a block: fire on the face of it
-- that was aimed at. Sixty-four uses.
-- A fire lit by hand spreads twelve generations from it and no further
-- (MAX_GEN): a house burns, and the forest round it does not all go.
--
-- The bucket of lava: an empty bucket (mods/lakes) dipped in lava, and poured
-- wherever a bucket of water would be. Lava lights what burns beside it.
--
-- Models, icons and sounds from tools/make_fire_assets.py.
if core.side() == "client" then
    return
end

local FIRE = core.register_node("fire:fire", 255, 150, 40, false, 14, "", 0, 0.0, "")
core.node_model(FIRE, core.register_model("fire:fire", "fire.gltf"))
-- A low box to aim at: a punch puts it out, as it does there.
core.node_box(FIRE, 0, 0, 0, 1, 0.25, 1)
core.node_drop(FIRE, 0)
-- Up a wall: the model and its box against the cell's -Z face, which the
-- wallmounted byte turns to the wall (the front, +Z, points out of it).
local FIRE_WALL = core.register_node("fire:fire_wall", 255, 150, 40, false, 14, "wallmounted", 0, 0.0, "")
core.node_model(FIRE_WALL, core.register_model("fire:fire_wall", "fire_wall.gltf"))
core.node_box(FIRE_WALL, 0, 0, 0, 1, 1, 0.25)
core.node_drop(FIRE_WALL, 0)
local FIRES: { [number]: boolean } = { [FIRE] = true, [FIRE_WALL] = true }

-- The flint and steel is mods/infernoportal's lighter: one item, which
-- lights a frame of obsidian, TNT, and fire. It was two for a day (2026-12):
-- a stack saved as fire:flint_and_steel loads as the lighter.
local FLINT = "infernoportal:lighter"
local LAVA_BUCKET = "fire:bucket_lava"
local EMPTY = "lakes:bucket"
core.item_alias("fire:flint_and_steel", FLINT)
core.register_item(LAVA_BUCKET, 1, "", 0, 1.0, "")
core.register_model("fire:bucket_lava_held", "bucket_lava_held.gltf")
core.recipe_shapeless(FLINT, 1, "furnace:iron_ingot gravel:flint")

local BODY_FLAME = core.register_model("fire:fire_body", "fire_body.gltf")
core.ecs.component("fire:flame", { "t" })   -- no fields is refused; t is unused

-- ------------------------------------------------------------ what burns

-- By name, worked out once a block is first asked about: every mod's woods,
-- leaves and wool burn without this mod knowing them.
local BURNS = {
    "^timber:", "^trees:", "^woods:", "_log$", "_planks$", "_leaves$", "_wool$", "_carpet$",
    "_fence$", "_fence_gate", "_chair$", "_table$", "_sign", "^plants:", "^farm:wheat", "_stem_",
    "bookshelf", "^bed:", "^craft:table", "^chest:", "^doors:", "hay", "^garden:", "^villages:banner",
    "tall_grass", "^core:grass_tall", "^core:fern",
}
local NEVER = { ["plants:cactus"] = true, ["plants:lily_pad"] = true }
-- How often in a second fire beside one eats it: leaves and plants go fast.
local burns_cache: { [number]: number } = {}
local function burns(id: number?): number
    if id == nil or id == 0 or FIRES[id] then   -- nil: a column not in memory
        return 0
    end
    local c = burns_cache[id]
    if c ~= nil then
        return c
    end
    local name = core.node_name(id)
    c = 0
    if not NEVER[name] then
        for _, p in BURNS do
            if string.find(name, p) then
                c = if string.find(name, "leaves") or string.find(name, "^plants:") or string.find(name, "wool")
                    then 0.5 else 0.2
                break
            end
        end
    end
    burns_cache[id] = c
    return c
end

local LAVAS: { [number]: boolean } = {}
local WET: { [number]: boolean } = {}
local function find_liquids()
    for _, n in { "rocks:lava", "inferno:lava", "track_core:lava", "assault_core:lava" } do
        local id = core.node_id(n)
        if id ~= 0 then
            LAVAS[id] = true
        end
    end
    local w = core.node_id("lakes:water")
    if w ~= 0 then
        WET[w] = true
    end
    for level = 1, 6 do
        local f = core.node_id(`lakes:flow{level}`)
        if f ~= 0 then
            WET[f] = true
        end
    end
end
find_liquids()
core.event.on("core:world_ready", find_liquids)

local SIDES = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }

local function fuel_beside(x: number, y: number, z: number): boolean
    for _, d in SIDES do
        if burns(core.get_block(x + d[1], y + d[2], z + d[3])) > 0 then
            return true
        end
    end
    return false
end

local function wet_beside(x: number, y: number, z: number): boolean
    for _, d in SIDES do
        if WET[core.get_block(x + d[1], y + d[2], z + d[3]) or 0] then
            return true
        end
    end
    return false
end

-- A cell a fire can be in: air, on a floor or beside fuel, out of water's reach.
local function can_burn_in(x: number, y: number, z: number): boolean
    if core.get_block(x, y, z) ~= 0 or wet_beside(x, y, z) then
        return false
    end
    return core.node_solid(core.get_block(x, y - 1, z)) or fuel_beside(x, y, z)
end

local function spreads(): boolean
    return core.rule("fire_spread") ~= "off"
end

core.event.on("core:world_ready", function()
    pcall(core.event.emit, "rules:declare", { name = "fire_spread", default = "on",
        what = "Fire spreads and burns wood, leaves and wool", survival = false })
end)

-- Refused where a block would be (mods/guard, mods/territory): a fire lit by
-- hand is a block put there by that hand. A world without either says yes.
local function may_put(player: number, x: number, y: number, z: number, id: number): boolean
    local ok, cancelled = pcall(core.event.emit, "core:pre_place", { x = x, y = y, z = z, id = id, player = player })
    return not (ok and cancelled)
end

-- ------------------------------------------------------------ fires

-- Each fire is a GENERATION from the one lit by hand: one caught from it is
-- one more, and past MAX_GEN a fire burns what it stands by but catches
-- nothing new. So a fire runs as far as a house, a tree and the trees beside
-- it, and then dies down, wherever it was lit: never across a whole forest
-- (asked from play, 2026-12). Lava lights fires already near the end of that
-- line. A fire the server has forgotten (a restart) is the last generation.
local age: { [string]: number } = {}
local gen: { [string]: number } = {}
local ripe: { [string]: number } = {}
local burning_cells = 0
local MAX_FIRES = 600   -- past this many a fire eats and catches nothing new
local MAX_GEN = 12
-- Seconds a fire burns before it eats anything, drawn for each: so a row of
-- planks lit together does not go all at once (asked from play, 2026-12).
local RIPE_MIN, RIPE_MAX = 6, 20
-- How much of burns() a second, once ripe: a plank (0.2) at 0.02 a second
-- is fifty seconds on average beside one fire, and some last two minutes; a
-- leaf (0.5) twenty seconds.
local EAT = 0.1

-- The wallmounted byte of a fire whose wall is that way: its front points the
-- other way (+X -X +Y -Y +Z -Z, as the torches' are).
local FRONT_AWAY: { [string]: number } = { ["1,0,0"] = 1, ["-1,0,0"] = 0, ["0,0,1"] = 5, ["0,0,-1"] = 4 }
local WALL_OF = { [0] = { -1, 0, 0 }, { 1, 0, 0 }, { 0, -1, 0 }, { 0, 1, 0 }, { 0, 0, -1 }, { 0, 0, 1 } }
local AROUND = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }

-- What a fire in that cell rests on: the face it was lit on, when that was a
-- wall; else its floor; else a wall beside that burns, then any wall; and
-- with none of those, the floor's flames anyway (a fire under a burning
-- ceiling). Returns the block and its byte.
local function rest_of(x: number, y: number, z: number, wall: { number }?): (number, number)
    if wall and wall[2] == 0 and core.node_solid(core.get_block(x + wall[1], y, z + wall[3])) then
        return FIRE_WALL, FRONT_AWAY[`{wall[1]},0,{wall[3]}`]
    end
    local floor = core.get_block(x, y - 1, z)
    if core.node_solid(floor) or LAVAS[floor or 0] then
        return FIRE, 0
    end
    local solid: { number }? = nil
    for _, d in AROUND do
        local id = core.get_block(x + d[1], y, z + d[3])
        if burns(id) > 0 then
            return FIRE_WALL, FRONT_AWAY[`{d[1]},0,{d[3]}`]
        elseif solid == nil and core.node_solid(id) then
            solid = d
        end
    end
    if solid then
        return FIRE_WALL, FRONT_AWAY[`{solid[1]},0,{solid[3]}`]
    end
    return FIRE, 0
end

local function light(x: number, y: number, z: number, g: number, wall: { number }?)
    local id, byte = rest_of(x, y, z, wall)
    core.set_block(x, y, z, id)
    if id == FIRE_WALL then
        core.set_facing(x, y, z, byte)
    end
    age[`{x},{y},{z}`] = 0
    gen[`{x},{y},{z}`] = g
    ripe[`{x},{y},{z}`] = math.random(RIPE_MIN, RIPE_MAX)
end

local function out(x: number, y: number, z: number)
    core.set_block(x, y, z, 0)
    age[`{x},{y},{z}`] = nil
    gen[`{x},{y},{z}`] = nil
    ripe[`{x},{y},{z}`] = nil
end

-- A fire on a wall that has burnt away rests on what is left: its floor, or
-- another wall. One on a floor stays where it is.
local function settle(x: number, y: number, z: number)
    local id = core.get_block(x, y, z)
    if id ~= FIRE_WALL then
        return
    end
    local w = WALL_OF[core.get_facing(x, y, z) % 6]
    if core.node_solid(core.get_block(x + w[1], y + w[2], z + w[3])) then
        return
    end
    local nid, byte = rest_of(x, y, z, nil)
    core.set_block(x, y, z, nid)
    if nid == FIRE_WALL then
        core.set_facing(x, y, z, byte)
    end
end

core.register_abm("fire:burn", { "fire:fire", "fire:fire_wall" }, 1.0, 1, function(cell)
    local x, y, z = cell.x, cell.y, cell.z
    local key = `{x},{y},{z}`
    local a = (age[key] or 0) + 1
    age[key] = a
    burning_cells += 1
    local r = ripe[key]
    if r == nil then
        r = math.random(RIPE_MIN, RIPE_MAX)
        ripe[key] = r
    end

    local floor = core.get_block(x, y - 1, z)
    local fuel = fuel_beside(x, y, z)
    if wet_beside(x, y, z) or (not fuel and not core.node_solid(floor) and not LAVAS[floor or 0]) then
        out(x, y, z)
        return
    end
    -- Nothing to burn: out within a few seconds. Something: out in the end
    -- anyway, when what it stands by has not caught yet.
    if (not fuel and a > 2 and math.random() < 0.4) or (a > 120 and math.random() < 0.05) then
        out(x, y, z)
        return
    end
    settle(x, y, z)
    local g = gen[key] or MAX_GEN
    if not spreads() or burning_cells > MAX_FIRES or g >= MAX_GEN then
        -- The last of its line: it burns what it stands by away (below, the
        -- block goes and the fire with it), catching nothing.
        if fuel and a > r and math.random() < 0.03 then
            for _, d in SIDES do
                local bx, by, bz = x + d[1], y + d[2], z + d[3]
                if burns(core.get_block(bx, by, bz)) > 0 then
                    core.set_block(bx, by, bz, 0)
                    break
                end
            end
        end
        return
    end
    -- What it stands by burns away into it, once it has burnt a while.
    if a > r then
        for _, d in SIDES do
            local bx, by, bz = x + d[1], y + d[2], z + d[3]
            local chance = burns(core.get_block(bx, by, bz))
            if chance > 0 and math.random() < chance * EAT then
                core.set_block(bx, by, bz, 0)
                light(bx, by, bz, g + 1)
            end
        end
    end
    -- And it catches near it: up more than down, as flames go.
    for _ = 1, 2 do
        local cx, cy, cz = x + math.random(-1, 1), y + math.random(-1, 2), z + math.random(-1, 1)
        if core.get_block(cx, cy, cz) == 0 and fuel_beside(cx, cy, cz) and not wet_beside(cx, cy, cz)
            and math.random() < 0.35 then
            light(cx, cy, cz, g + 1)
        end
    end
end)

-- Lava lights what burns beside it, now and then.
core.register_abm("fire:lava", { "rocks:lava" }, 3.0, 4, function(cell)
    if not spreads() then
        return
    end
    local cx, cy, cz = cell.x + math.random(-1, 1), cell.y + math.random(0, 2), cell.z + math.random(-1, 1)
    if core.get_block(cx, cy, cz) == 0 and fuel_beside(cx, cy, cz) and not wet_beside(cx, cy, cz) then
        light(cx, cy, cz, MAX_GEN - 4)
    end
end)

-- The fire's crackle round each player near one, as the lava's is (mods/rocks).
local NEAR = 10
local heard: { [number]: number } = {}

-- ------------------------------------------------------------ bodies that burn

local BURN_FOR = 5          -- seconds after the last touch of fire or lava
local player_burn: { [number]: { left: number, flame: number? } } = {}
local mob_burn: { [number]: { left: number, flame: number? } } = {}

local function flame_on(x: number, y: number, z: number): number?
    local e = core.ecs.spawn("fire:flame", x, y, z)
    if e then
        core.ecs.visible(e, true)
        core.ecs.model(e, BODY_FLAME)
        core.ecs.clip(e, "flicker")   -- its flames leap as a fire's do
    end
    return e
end

local function set_alight(list: { [number]: { left: number, flame: number? } }, id: number,
                          x: number, y: number, z: number, secs: number)
    local b = list[id]
    if b == nil then
        list[id] = { left = secs, flame = flame_on(x, y, z) }
    else
        b.left = math.max(b.left, secs)
    end
end

local function put_out(list: { [number]: { left: number, flame: number? } }, id: number)
    local b = list[id]
    if b then
        if b.flame then
            core.ecs.kill(b.flame)
        end
        list[id] = nil
    end
end

local function hot(id: number?): boolean
    return id ~= nil and (FIRES[id] == true or LAVAS[id] == true)
end

local clock, looked, struck = 0.0, 0.0, 0.0
core.event.on("core:tick", function(ev)
    clock += ev.dt
    -- The flames go with whoever burns, every tick.
    for p, b in player_burn do
        local x, y, z = core.player_pos(p)
        if x == nil or y == nil or z == nil then
            put_out(player_burn, p)
        elseif b.flame then
            core.ecs.set(b.flame, "x", x)
            core.ecs.set(b.flame, "y", y)
            core.ecs.set(b.flame, "z", z)
        end
    end
    for id, b in mob_burn do
        local x, y, z = core.mob_pos(id)
        if x == nil then
            put_out(mob_burn, id)
        elseif b.flame then
            core.ecs.set(b.flame, "x", x)
            core.ecs.set(b.flame, "y", y)
            core.ecs.set(b.flame, "z", z)
        end
    end

    looked += ev.dt
    if looked >= 0.25 then
        looked = 0
        local listen = struck + 0.25 >= 1   -- the crackle looked for once a second
        for _, p in core.players() do
            local x, y, z = core.player_pos(p)
            if x and y and z then
                local fx, fy, fz = math.floor(x), math.floor(y), math.floor(z)
                local feet, head = core.get_block(fx, fy, fz) or 0, core.get_block(fx, fy + 1, fz) or 0
                if WET[feet] or WET[head] then
                    put_out(player_burn, p)
                elseif hot(feet) or hot(head) then
                    set_alight(player_burn, p, x, y, z, BURN_FOR)
                end
                for _, id in core.mob_ids(x, y, z, 32, true) do   -- animals too, not only what fights
                    local mx, my, mz = core.mob_pos(id)
                    if mx then
                        local mfx, mfy, mfz = math.floor(mx), math.floor(my), math.floor(mz)
                        local mf, mh = core.get_block(mfx, mfy, mfz) or 0, core.get_block(mfx, mfy + 1, mfz) or 0
                        if WET[mf] or WET[mh] then
                            put_out(mob_burn, id)
                        elseif hot(mf) or hot(mh) then
                            set_alight(mob_burn, id, mx, my, mz, BURN_FOR)
                        end
                    end
                end
                -- The crackle, at the nearest fire.
                local near = if not listen then nil else core.find_nodes(fx - NEAR, fy - NEAR, fz - NEAR, fx + NEAR, fy + NEAR, fz + NEAR, "fire:fire*")
                if near == nil then
                    continue
                end
                local bx, by, bz, best = nil, nil, nil, math.huge
                for i = 1, #near - 2, 3 do
                    local d = (near[i] - x) ^ 2 + (near[i + 1] - y) ^ 2 + (near[i + 2] - z) ^ 2
                    if d < best then
                        bx, by, bz, best = near[i], near[i + 1], near[i + 2], d
                    end
                end
                local l = heard[p]
                if bx and by and bz then
                    if l == nil then
                        local id = core.sound_loop("fire:fire", bx + 0.5, by + 0.5, bz + 0.5, 14, 0.6)
                        if id ~= 0 then
                            heard[p] = id
                        end
                    else
                        core.sound_loop_move(l, bx + 0.5, by + 0.5, bz + 0.5)
                    end
                elseif l then
                    core.sound_loop_stop(l)
                    heard[p] = nil
                end
            end
        end
        local here: { [number]: boolean } = {}
        for _, p in core.players() do
            here[p] = true
        end
        for p, l in heard do
            if not here[p] then
                core.sound_loop_stop(l)
                heard[p] = nil
            end
        end
    end

    -- A point a second, for as long as it burns.
    struck += ev.dt
    if struck >= 1 then
        struck = 0
        burning_cells = 0   -- counted again by the next second's fires
        for p, b in player_burn do
            core.damage(p, 1)
            b.left -= 1
            if b.left <= 0 then
                put_out(player_burn, p)
            end
        end
        for id, b in mob_burn do
            local x, _, z = core.mob_pos(id)
            -- From where it stands: hurt, not knocked anywhere.
            if x == nil or core.mob_hurt(id, 1, x, z) ~= 1 then
                put_out(mob_burn, id)
            else
                b.left -= 1
                if b.left <= 0 then
                    put_out(mob_burn, id)
                end
            end
        end
    end
end)

core.event.on("core:died", function(ev)
    put_out(player_burn, ev.player)
end)

-- ------------------------------------------------------------ the look

-- Along the player's look, as mods/lakes walks it: the first cell that is not
-- air (what it hits, liquids too) and the last air before it.
local REACH, STEP = 6.0, 0.1
local function look_cells(player: number): ({ number }?, { number }?)
    local px, py, pz = core.player_pos(player)
    local lx, ly, lz = core.player_look(player)
    if px == nil or py == nil or pz == nil or lx == nil then
        return nil, nil
    end
    local ex, ey, ez = px, py + 1.62, pz
    local air: { number }? = nil
    local lastx, lasty, lastz = math.huge, math.huge, math.huge
    local t = 0.0
    while t <= REACH do
        local cx, cy, cz = math.floor(ex + lx * t), math.floor(ey + ly * t), math.floor(ez + lz * t)
        t += STEP
        if cx ~= lastx or cy ~= lasty or cz ~= lastz then
            lastx, lasty, lastz = cx, cy, cz
            if core.get_block(cx, cy, cz) == 0 then
                air = { cx, cy, cz }
            else
                return { cx, cy, cz }, air
            end
        end
    end
    return nil, air
end

-- ------------------------------------------------------------ flint and steel

-- The lighter (the flint and steel): after everybody else (priority 50), so a lighter on an obsidian frame
-- opens the way, on TNT lights it (mods/building) and on a chest opens it.
local LIGHTERS = { [FLINT] = true }
core.event.on("core:used", 50, function(ev)
    if not LIGHTERS[ev.held] then
        return
    end
    ev.cancel = true
    local hit, air = look_cells(ev.player)
    if hit == nil or air == nil then
        return
    end
    -- Only the face aimed at: the air cell has to be beside what was hit.
    local d = math.abs(hit[1] - air[1]) + math.abs(hit[2] - air[2]) + math.abs(hit[3] - air[3])
    if d ~= 1 then
        return
    end
    core.play_sound("fire:ignite", air[1] + 0.5, air[2] + 0.5, air[3] + 0.5)
    core.wear_held(ev.player, 1)
    if can_burn_in(air[1], air[2], air[3]) and may_put(ev.player, air[1], air[2], air[3], FIRE) then
        light(air[1], air[2], air[3], 0, { hit[1] - air[1], hit[2] - air[2], hit[3] - air[3] })
        core.log(`fire: player {ev.player} lit a fire at {air[1]} {air[2]} {air[3]}`)
    end
end)

core.event.on("core:used_mob", function(ev)
    if not LIGHTERS[ev.held] then
        return
    end
    local x, y, z = core.mob_pos(ev.target)
    if x == nil then
        return
    end
    core.play_sound("fire:ignite", x, y + 1, z)
    core.wear_held(ev.player, 1)
    set_alight(mob_burn, ev.target, x, y, z, BURN_FOR + 2)
end)

-- ------------------------------------------------------------ the bucket of lava

core.event.on("core:used", -20, function(ev)
    if ev.held ~= EMPTY and ev.held ~= LAVA_BUCKET then
        return
    end
    if string.find(core.node_name(ev.id), "^building:cauldron") then
        return
    end
    local hit, air = look_cells(ev.player)
    if ev.held == EMPTY then
        if hit == nil or not LAVAS[core.get_block(hit[1], hit[2], hit[3]) or 0] then
            return   -- mods/lakes's: water, or nothing
        end
        ev.cancel = true
        if not may_put(ev.player, hit[1], hit[2], hit[3], 0) or core.take_item(ev.player, EMPTY, 1) == 0 then
            return
        end
        local was = core.get_block(hit[1], hit[2], hit[3]) or 0
        core.set_block(hit[1], hit[2], hit[3], 0)

        if core.give_item(ev.player, LAVA_BUCKET, 1) == 0 then
            core.set_block(hit[1], hit[2], hit[3], was)
            core.give_item(ev.player, EMPTY, 1)
        end
        return
    end
    ev.cancel = true
    local lava = core.node_id("rocks:lava")
    if air == nil or lava == 0 or not may_put(ev.player, air[1], air[2], air[3], lava) then
        return
    end
    if core.take_item(ev.player, LAVA_BUCKET, 1) == 0 then
        return
    end
    core.set_block(air[1], air[2], air[3], lava)
    core.give_item(ev.player, EMPTY, 1)
    core.log(`fire: player {ev.player} poured lava at {air[1]} {air[2]} {air[3]}`)
    -- Beside water it sets at once (mods/lakes: water and lava).
    core.event.emit("lakes:lava_poured", { x = air[1], y = air[2], z = air[3] })
end)
