--!strict
-- track_core: the world of a timed track (DESIGN.md M13). Its blocks, a walled
-- loop of road as a mapgen stage, where the world's two openings stand, and how
-- fast a body runs here. Which lines count, in what order and how fast is
-- track_game's.
--
-- The loop is a square 88 nodes a side around the middle of a 128 world, seven
-- nodes wide, between walls two high: a jump here clears 1.3, so the only way
-- round is the road.

local ROAD  = core.register_node("track_core:road", 52, 54, 60)
local BASE  = core.register_node("track_core:base", 40, 40, 44)
local WALL  = core.register_node("track_core:wall", 200, 60, 50)
local LIGHT = core.register_node("track_core:light", 250, 240, 210, true, 14)
core.register_node("track_core:start", 235, 235, 235)
core.register_node("track_core:mark", 240, 200, 40)
-- The paddock and the ways from it to each track: packed ground and not road,
-- but somewhere a kart may drive on a lap as on a track (track_game).
local PADDOCK = core.register_node("track_core:paddock", 128, 110, 82)
-- The podium by each start line (track_game builds it): white steps, the
-- winner's topped with gold, the second's silver, the third's bronze.
core.register_node("track_core:podium", 240, 240, 236)
core.register_node("track_core:podium_gold", 245, 190, 40)
core.register_node("track_core:podium_silver", 200, 205, 212)
core.register_node("track_core:podium_bronze", 190, 115, 55)

-- You arrive here ON FOOT: a walk, a sprint and a jump, and flying only with
-- the jetpack on the back (mods/jetpack lets a body fly or not by that). The
-- kart's numbers are track_game's, which is what puts a player in one
-- (core.body_drive) and takes them out again.
core.movement(4.8, 8, 14, 8, -25)

-- This project's own kart, made in Blender (games/track/CREDITS.md): 1.70 by
-- 2.36 m -- scaled with the robot, which sits in it -- nose to -z, painted by its materials alone -- no textures. Its bones
-- (steer_FL/FR, wheel_FL/FR/RL/RR, steering_wheel) are what the client turns on
-- a body that drives (docs/MODDING.md); a parked one stands still.
--
-- What a player drives. track_game puts it on a body that gets in a kart and
-- takes it off again when it gets out; the client sits the player's own model
-- in it, which is how a kart has a driver.
local KART_MODEL = core.register_model("track_core:kart", "track_core_kart.gltf")
-- The same with one clip, its wheels along a way it goes by itself (tools/make_kart_via.py, mods/miccia).
core.register_model("track_core:kart_via", "kart_via.gltf")
-- And the parts a driver may put on it instead of its own (track_game's
-- /garage; tools/make_kart_parts.py): the client draws one worn by a driver on
-- the kart's bones, in place of the kart's bones of the same part.
for _, part in {"wheel_slick", "wheel_offroad", "wheel_retro", "nose_wedge", "nose_ram", "nose_shark",
                "pods_rocket", "pods_slab", "pipes_twin", "pipes_stack", "pipes_jet",
                "wing_spoiler", "wing_twin", "wing_fin",
                -- the dragon set, from Meshy (tools/make_kart_meshy.py)
                "wheel_dragon", "nose_dragon", "pods_dragon", "pipes_dragon", "wing_dragon"} do
    core.register_model("track_core:kart_" .. part, "kart_" .. part .. ".gltf")
end

-- And what a player IS here, on foot and at the wheel: the sandbox's robot
-- (mods/robot, the same two files linked here, since a world's model is only
-- ever a file beside its own mod).
core.player_model(core.register_model("track_core:robot", "robot.gltf"))
-- The extras a player may pick to wear (tools/make_robot_extras.py): the
-- client draws "<player model>_<extra>" on their skeleton in their colours.
for _, extra in {"cap", "tophat", "headphones", "scarf", "bowtie", "medal",
                  -- and who a player may be instead (tools/make_species.py): the
                  -- client draws "<player model>_<species>", its arms and styles.
                  "human", "human_arms", "human_short", "human_long", "human_beard",
                  "woman", "woman_arms", "woman_ponytail", "woman_long", "woman_bob",
                  "mole", "mole_arms", "mole_lamp", "mole_goggles", "mole_glasses",
                  "frog", "frog_arms", "frog_hat", "frog_crown", "frog_lily",
                  -- the knight from Meshy (tools/make_knight_meshy.py), with no styles
                  "knight", "knight_arms",
                  -- the extras refitted to each species, worn instead of the robot's
                  "human_cap", "human_tophat", "human_headphones", "human_scarf", "human_bowtie", "human_medal",
                  "woman_cap", "woman_tophat", "woman_headphones", "woman_scarf", "woman_bowtie", "woman_medal",
                  "mole_cap", "mole_tophat", "mole_headphones", "mole_scarf", "mole_bowtie", "mole_medal",
                  "frog_cap", "frog_tophat", "frog_headphones", "frog_scarf", "frog_bowtie", "frog_medal"} do
    core.register_model("track_core:robot_" .. extra, "robot_" .. extra .. ".gltf")
end
-- The gold cup a podium's winner holds up (track_game; tools/make_robot_trophy.py),
-- made on the robot's rig. Not "track_core:robot_trophy": a client takes a
-- piece named "<model>_<part>" for a part of that model as a vehicle and
-- leaves it out of what is worn.
core.register_model("track_core:winner_cup", "robot_trophy.gltf")
-- The power-ups on the road (track_game; tools/make_track_items.py): the box a
-- kart drives through for one, and what is dropped and thrown.
for _, m in {"item_box", "banana", "shell_green", "shell_red", "shell_blue", "bullet"} do
    core.register_model("track_core:" .. m, m .. ".gltf")
end
-- And their icons, and the ink's blot, as items nobody is given: a picture
-- reaches a player's machine as a block's or an item's (tools/make_track_icons.py),
-- and the HUD draws these by file name.
for _, i in {"item_boost", "item_banana", "item_shell", "item_homing", "item_star", "item_bolt",
             "item_ink", "item_blue", "item_bullet", "ink_blot"} do
    core.register_item("track_core:" .. i, 1)
end
core.eye_height(1.5)   -- the robot's visor, as in mods/robot
core.register_model("track_core:robot_arms", "robot_arms.gltf")   -- first person

-- A kart nobody is in, parked. A block, because a right click on a block is
-- what the engine already carries to the server (core:used) -- there is no
-- clicking an entity yet -- and the model makes it the same kart you then
-- drive. The mesh is 1.7 by 2.4 and is drawn about the CORNER of its cell,
-- which is how a cell draws a model authored about its own middle, so the kart
-- you see straddles four cells around the block that is it.
--
-- Its box is the kart's own footprint about that corner, 1.7 wide, as high
-- as the bodywork and 2 long: a body is stopped by a box that reaches into the
-- cell it is in from the ring of cells round it (physics/aabb.cpp), on the
-- server and on every client alike, and a kart's driving finds every box near
-- it -- so another kart bumps into a parked one rather than through its nose
-- and tail. Two and not the mesh's 2.36, because one cell out is as far as
-- that ring looks: the nose's last 0.3 would be a box a body in that cell
-- never meets. What the crosshair finds is the same footprint, a little higher
-- (node_selection_box): the aim asks the ring round the cells it crosses too,
-- so the whole kart is a right click away and not only the quarter in the
-- block's own cell (on a phone it was its back: 2026-12-09).
--
-- dig_level 2: a bare hand cannot take the track's karts apart.
local KART = core.register_node("track_core:kart", 40, 45, 55, true, 0, "upright", 2)
core.node_model(KART, KART_MODEL)
core.node_box(KART, -0.85, 0.0, -1.0, 0.85, 0.75, 1.0)
core.node_selection_box(KART, -0.85, 0.0, -1.0, 0.85, 0.8, 1.0)

local GROUND = 20   -- the engine's plaza height: cells from here up are air
local LO, HI = 20, 108   -- the road's middle line, on x and on z
local HALF   = 3         -- seven wide
local WALL_H = 2
local CLEAR  = 16        -- air over the road; the hills beside it reach about 14

-- The bay with the way out, south of the start straight: opening 0 at its back
-- facing the road, so a player who joins spawns four nodes out, on the road.
-- Opening 1 is in the bay too, against its west wall facing in: on a server
-- with no --portal-to the two are a pair, and in the walled infield, where it
-- stood first, a player who walked into the bay would come out with nothing
-- leading back to the road.
--
-- Thirteen wide and open to the road along all of it. A kart comes out of
-- opening 0 facing across the road, and in a bay five wide it had no room to
-- turn: a scripted driver ended nose to the inner wall and then inched back
-- and forth in the bay. At a crawl the wheel turns a kart round in 1.5 nodes,
-- so here it turns inside the bay and leaves along the straight.
local BAY_X, BAY_Z = 30, 13
local BAY_HALF     = 7   -- the side walls, either side of BAY_X

-- The paddock: where a player arrives and the karts wait, south of the loop
-- and outside all three tracks, each of which it leads to by a way of its
-- own and none across another: north through the loop's outer wall, north
-- east to the grand circuit's start straight, south to the ring. The karts
-- stand in a row in its middle, about forty nodes from each way out.
local PAD_X0, PAD_X1, PAD_Z0, PAD_Z1 = 80, 167, -44, 9
local PAD_KZ = -14   -- the row the karts stand in
local SLOTS  = { 110, 116, 122, 128, 134, 140 }

-- The world's two openings: opening 0 in the paddock facing +z towards the
-- karts, so a player who joins comes out four nodes in front of it; opening 1
-- facing +x in frame A of the Inferno track (below), the mouth onto the Inferno
-- and made the frame's size once the server runs; opening 2 likewise in D.
core.set_portal(0, 92.5, GROUND + 1, -38.5)
core.set_portal(1, -23.5, GROUND + 4, -4)
core.set_portal(2, -23.5, GROUND + 4, -28)
-- And opening 3, the way out (mods/keys: a way out is not the way in): at the
-- paddock's east end, facing +x, in a gate put up at world_ready (below).
core.set_portal(3, 160.6, GROUND + 1, -37.5)

core.register_mapgen("track_core:loop", function(ctx)
    local A, B = LO - HALF - 1, HI + HALF + 1   -- the outer wall
    local a, b = LO + HALF + 1, HI - HALF - 1   -- the inner wall

    -- One column at a time, and most columns of a world with no edge are
    -- nowhere near the track: they are left to the terrain.
    local x0, x1 = math.max(A, ctx.min_x), math.min(B, ctx.max_x)
    local z0, z1 = math.max(BAY_Z - 3, ctx.min_z), math.min(B, ctx.max_z)
    if x0 > x1 or z0 > z1 then
        return
    end

    local function bed(x: number, z: number)
        for y = GROUND - 6, GROUND - 2 do
            core.set_block(x, y, z, BASE)
        end
        core.set_block(x, GROUND - 1, z, ROAD)
        for y = GROUND, GROUND + CLEAR do
            core.set_block(x, y, z, 0)
        end
    end

    local function wall(x: number, z: number, height: number)
        bed(x, z)
        for dy = 0, height - 2 do
            core.set_block(x, GROUND + dy, z, WALL)
        end
        -- A light every eight cells along the top.
        core.set_block(x, GROUND + height - 1, z, if (x + z) % 8 == 0 then LIGHT else WALL)
    end

    for x = x0, x1 do
        for z = math.max(A, z0), z1 do
            local outer = x == A or x == B or z == A or z == B
            local inner = ((x == a or x == b) and z >= a and z <= b) or
                          ((z == a or z == b) and x >= a and x <= b)
            local infield = x > a and x < b and z > a and z < b
            if outer or inner then
                wall(x, z, WALL_H)
            elseif not infield then
                bed(x, z)
            end
        end
    end

    -- The bay, after the loop: its mouth is a gap in the outer wall.
    for x = math.max(BAY_X - BAY_HALF, ctx.min_x), math.min(BAY_X + BAY_HALF, ctx.max_x) do
        for z = z0, math.min(A, z1) do
            if (x == BAY_X - BAY_HALF or x == BAY_X + BAY_HALF or z == BAY_Z - 3) then
                wall(x, z, 3)
            else
                bed(x, z)
            end
        end
    end

end)

-- The karts waiting in the paddock (SLOTS, above): a player arrives on foot in
-- front of them and gets into whichever they click. Facing 2 points them north,
-- between the loop's way and the grand circuit's.

-- Put down once the world file has been read, and not by the mapgen stage
-- above: a stage runs when a column is MADE, and the bay of a world saved
-- before there were karts in it is read back from the file for ever -- a track
-- with nothing to get into (reported from play). This asks what is there
-- instead, so an empty slot gets a kart whenever the server starts: one driven
-- away and left somewhere stays where it was left, and one whose driver was in
-- it when the server stopped comes back here.
-- A stretch of road laid over whatever is there: every cell, because a column
-- nobody is near is not made yet and reads as air -- the writes wait for it
-- and go in over its hills.
-- Up to 40 over the road, past the hills: cut at CLEAR, a hill's top was left
-- hanging over the paddock.
-- `top` false only lays the ground, over a paddock laid before as road.
-- `ground` is what is laid: the paddock's earth unless said, road for a track.
local function pave(x0: number, x1: number, z0: number, z1: number, top: boolean?, ground: number?)
    for x = x0, x1 do
        for z = z0, z1 do
            core.set_block(x, GROUND - 1, z, ground or PADDOCK)
            if top ~= false then
                core.set_block(x, GROUND - 2, z, BASE)
                for y = GROUND, GROUND + 40 do
                    core.set_block(x, y, z, 0)
                end
            end
        end
    end
end

core.event.on("core:world_ready", function()
    -- Once per world, by the store: the paddock's corner read here may not be
    -- loaded yet, and read as air it paved again at every start -- clearing
    -- whatever players had built on it (seen with the off-road tool's posts).
    -- "1" is a paddock laid as road, before it was ground: only its top
    -- is laid again, so what was built on it stays.
    local was = core.storage_get("paved")
    local fresh = was == ""
    core.storage_set("paved", "2")
    if was ~= "2" then
        local top = fresh
        pave(PAD_X0, PAD_X1, PAD_Z0, PAD_Z1, top)
        -- North: across to the loop's outer wall, and through it onto the
        -- south straight.
        pave(88, 103, PAD_Z1 + 1, LO - HALF - 2, top)
        if fresh then
            for x = 88, 103 do
                for y = GROUND, GROUND + WALL_H - 1 do
                    core.set_block(x, y, LO - HALF - 1, 0)
                end
            end
        end
        -- North east: up to the grand circuit's start straight (its south
        -- edge, z 24), west of its start line.
        pave(144, 151, PAD_Z1 + 1, 23, top)
        -- South: down to the ring's north side, over its two flat squares
        -- (x 112..127; track_game's start line is at 113).
        pave(116, 123, -56, PAD_Z0 - 1, top)
    end
    -- Into a paddock laid just now whatever the cell says: its hill may still
    -- be there, the writes that clear it waiting for the column (see pave).
    for _, x in SLOTS do
        if fresh or core.get_block(x, GROUND, PAD_KZ) == 0 then
            core.set_block(x, GROUND, PAD_KZ, KART)
            core.set_facing(x, GROUND, PAD_KZ, 2)
        end
    end
end)

-- The world's way in (opening 0) and way out (opening 3), each in a gate:
-- red and white kerbs either side of the hole, a chequered banner over it
-- with a lamp at each end, a dark wall behind (a recessed opening: its node
-- clear, a block behind it) and a chequered pad in front, a start grid. Bare,
-- they were a hole hanging over the paddock.
--
-- Put up at every start and after the paving above, in this order: the
-- writes wait for a column not made yet and go in as they were asked, and the
-- way out's chequered frame, put up before the paving, was cleared by it --
-- the paving clears forty nodes over the paddock -- and never seen.
--
-- (hx, hz) the hole's column, (fx, fz) the way its front faces. The hole is
-- two high from the ground, the opening's size (core.set_portal's).
local function gate(hx: number, hz: number, fx: number, fz: number)
    local CHECK, LAMP = core.node_id("track_core:start"), LIGHT
    local KERB, TILE = core.node_id("track_core:kerb"), core.node_id("track_core:checkered_floor")
    local sx, sz = fz, fx   -- across the front
    local function at(f: number, side: number, y: number, id: number)
        core.set_block(hx + fx * f + sx * side, y, hz + fz * f + sz * side, id)
    end
    for side = -2, 2 do
        local edge = side == -2 or side == 2
        for y = GROUND, GROUND + 4 do
            -- The wall behind, up to the banner.
            if y <= GROUND + 3 then at(-1, side, y, BASE) end
            -- The front: the hole, the kerbs round it, the posts outside them.
            local id = 0
            if y == GROUND + 4 then
                id = if edge then LAMP else 0
            elseif y == GROUND + 3 then
                id = CHECK
            elseif edge then
                id = WALL
            elseif side ~= 0 then
                id = KERB
            elseif y == GROUND + 2 then
                id = CHECK
            end
            at(0, side, y, id)
        end
        -- Under it, and the grid in front of it.
        at(-1, side, GROUND - 1, BASE)
        for f = 0, 3 do
            if not edge then at(f, side, GROUND - 1, TILE) end
        end
    end
end

core.event.on("core:world_ready", function()
    gate(92, -39, 0, 1)    -- the way in, opening 0: facing the karts (+z)
    gate(160, -38, 1, 0)   -- the way out, opening 3: facing the east wall (+x)
end)

-- ------------------------------------------------------------ track pieces
--
-- Pieces of road as stunt racers build them (core.node_piece): a smooth road on
-- a grid of 8 nodes, snapped as it is put down, joined where the ends meet. A
-- slope down is a slope up put down the other way round, a left bank a right
-- one driven the other way. `/pieces` puts a stack of each in the bag.
--
-- The shapes, as core.node_piece reads them: plan (1 straight, 2 a quarter
-- turn right), size in squares, then climb, the grade at each end (nodes per
-- square: 2 is 14 degrees, 4 is 27) and the bank at each end (nodes the left
-- edge stands above the right), and whether it has curbs.
local FILL = core.register_node("track_core:piece_fill", 60, 62, 70, true, 0, "", 0, 0.2)

local PIECES: { { any } } = {
    -- name              plan size climb g0 g1 b0 b1 curbs
    { "straight",          1, 1, 0, 0, 0, 0, 0, true },
    { "straight2",         1, 2, 0, 0, 0, 0, 0, true },
    { "turn1",             2, 1, 0, 0, 0, 0, 0, true },
    { "turn2",             2, 2, 0, 0, 0, 0, 0, true },
    { "turn3",             2, 3, 0, 0, 0, 0, 0, true },
    { "chicane_right",     3, 2, 0, 0, 0, 0, 0, true },   -- one square across in two
    { "chicane_left",      4, 2, 0, 0, 0, 0, 0, true },
    { "slope_start",       1, 1, 1, 0, 2, 0, 0, true },
    { "slope",             1, 1, 2, 2, 2, 0, 0, true },
    { "slope_end",         1, 1, 1, 2, 0, 0, 0, true },
    -- The bends into and out of 27 degrees, and a hill, over two squares:
    -- over one a crest threw a kart at speed into the air (a crest holds a
    -- kart while it bends less than gravity does at 24 m/s).
    { "steep_start",       1, 2, 4, 0, 4, 0, 0, true },
    { "steep",             1, 1, 4, 4, 4, 0, 0, true },
    { "steep_end",         1, 2, 4, 4, 0, 0, 0, true },
    { "rise",              1, 2, 2, 0, 0, 0, 0, true },   -- up 2, flat at both ends: half a hill
    -- Three squares, for the same reason: the edges rise and sink two nodes,
    -- and on a bank gravity holds a kart to the road by its cosine. Over two
    -- a kart on the outer lane at 24 m/s left the road for a third of a second.
    { "tilt_in",           1, 3, 0, 0, 0, 0, 4, true },
    { "tilt",              1, 1, 0, 0, 0, 4, 4, true },
    { "tilt_out",          1, 3, 0, 0, 0, 4, 0, true },
    { "bank_turn2",        2, 2, 0, 0, 0, 4, 4, true },
    { "bank_turn3",        2, 3, 0, 0, 0, 4, 4, true },
    { "kicker",            1, 1, 2, 0, 4, 0, 0, true },
    { "kicker_big",        1, 1, 3, 0, 6, 0, 0, true },
    -- Down two in one square, put down the other way round after a kicker:
    -- where a jump lands. Driven slowly over, it is a crest a kart leaves.
    { "landing",           1, 1, 2, 0, 0, 0, 0, true },
    { "platform",          1, 1, 0, 0, 0, 0, 0, false },
    { "platform_slope",    1, 1, 2, 2, 2, 0, 0, false },
    { "platform_tilt",     1, 1, 0, 0, 0, 4, 4, false },
    -- Wall rides: the road rolled about its middle up into a wall and back,
    -- the bank in degrees. Left stands its left edge up; a kart stays on it
    -- while it is fast (from 10 m/s, fully from 16), and falls off it slow.
    { "wall_in_left",      1, 2, 0, 0, 0, 0, 90, false, true },
    { "wall_left",         1, 1, 0, 0, 0, 90, 90, false, true },
    { "wall_out_left",     1, 2, 0, 0, 0, 90, 0, false, true },
    { "wall_in_right",     1, 2, 0, 0, 0, 0, -90, false, true },
    { "wall_right",        1, 1, 0, 0, 0, -90, -90, false, true },
    { "wall_out_right",    1, 2, 0, 0, 0, -90, 0, false, true },
    -- Turns to the left: the right ones' mirrors (plan 5). A left turn banked
    -- has its right edge up, the outside of it.
    { "turn2_left",        5, 2, 0, 0, 0, 0, 0, true },
    { "turn3_left",        5, 3, 0, 0, 0, 0, 0, true },
    { "bank_turn2_left",   5, 2, 0, 0, 0, -4, -4, true },
    -- Wide: a road two squares across (the last number), the same shapes.
    -- A wide piece is put down by the square of its right lane; its banks
    -- are eight nodes across sixteen, the same 27 degrees.
    { "wide_straight",     1, 1, 0, 0, 0, 0, 0, true, false, 2 },
    { "wide_straight2",    1, 2, 0, 0, 0, 0, 0, true, false, 2 },
    { "wide_straight3",    1, 3, 0, 0, 0, 0, 0, true, false, 2 },
    { "wide_turn2",        2, 2, 0, 0, 0, 0, 0, true, false, 2 },
    { "wide_turn3",        2, 3, 0, 0, 0, 0, 0, true, false, 2 },
    { "wide_turn2_left",   5, 2, 0, 0, 0, 0, 0, true, false, 2 },
    { "wide_turn3_left",   5, 3, 0, 0, 0, 0, 0, true, false, 2 },
    { "wide_rise",         1, 2, 2, 0, 0, 0, 0, true, false, 2 },
    { "wide_slope_start",  1, 1, 1, 0, 2, 0, 0, true, false, 2 },
    { "wide_slope",        1, 1, 2, 2, 2, 0, 0, true, false, 2 },
    { "wide_slope_end",    1, 1, 1, 2, 0, 0, 0, true, false, 2 },
    { "wide_tilt_in",      1, 3, 0, 0, 0, 0, 8, true, false, 2 },
    { "wide_tilt",         1, 1, 0, 0, 0, 8, 8, true, false, 2 },
    { "wide_tilt_out",     1, 3, 0, 0, 0, 8, 0, true, false, 2 },
    { "wide_bank_turn3",   2, 3, 0, 0, 0, 8, 8, true, false, 2 },
    { "wide_bank_turn3_left", 5, 3, 0, 0, 0, -8, -8, true, false, 2 },
    { "wide_kicker",       1, 1, 2, 0, 4, 0, 0, true, false, 2 },
    { "wide_landing",      1, 1, 2, 0, 0, 0, 0, true, false, 2 },
    { "wide_platform",     1, 1, 0, 0, 0, 0, 0, false, false, 2 },
    -- Loops (plan 6 out to the left of the way in, 7 to the right): the road
    -- goes up, over the top upside down and back down a lane beside where it
    -- went up, two squares long. A kart goes round while it is fast, held as
    -- on a wall ride; slow, it falls off the top. Up 8.5 on one lane and 11.1
    -- on two, so wide is put down where there are 12 nodes of sky. Three
    -- squares long on one lane is the tall loop, twice as high: 16.9 up.
    { "loop_left",         6, 2, 0, 0, 0, 0, 0, false },
    { "loop_right",        7, 2, 0, 0, 0, 0, 0, false },
    { "tall_loop_left",    6, 3, 0, 0, 0, 0, 0, false },
    { "tall_loop_right",   7, 3, 0, 0, 0, 0, 0, false },
    { "wide_loop_left",    6, 2, 0, 0, 0, 0, 0, false, false, 2 },
    { "wide_loop_right",   7, 2, 0, 0, 0, 0, 0, false, false, 2 },
    -- Adapters: a wide road down to one lane over two squares, keeping its
    -- right lane (plan 8) or its left (9); put down the other way round, one
    -- lane opens out into two.
    { "wide_to_right",     8, 2, 0, 0, 0, 0, 0, true, false, 2 },
    { "wide_to_left",      9, 2, 0, 0, 0, 0, 0, true, false, 2 },
}

local PIECE: { [string]: number } = {}
for _, p in PIECES do
    local id = core.register_node(`track_core:{p[1]}`, 64, 66, 76, true, 0, "upright", 0, 0.2)
    if core.node_piece(id, FILL, p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9], p[10] == true,
                       p[11] or 1) then
        PIECE[p[1]] = id
    end
end

-- And the two tools a track of pieces is timed with (track_game reads them):
-- a right click with one on a road puts a start line, or a checkpoint, across
-- it where it was clicked, crossed away from whoever clicked.
for _, n in { "start_line", "checkpoint", "offroad", "box_tool", "editor", "portal_tool", "kart",
              "sandwich", "burger", "fries", "soda" } do
    core.register_model(`track_core:{n}_held`, `{n}_held.gltf`)   -- tools/make_held_models.py
end
core.register_item("track_core:start_line", 1)
core.register_item("track_core:checkpoint", 1)
-- And one for where a lap may leave the road: two clicks, two opposite corners
-- of an area a kart may drive anywhere in (track_game).
core.register_item("track_core:offroad", 1)
-- And one for item boxes: a right click on a road puts one there, another on
-- the same cell takes it away (track_game).
core.register_item("track_core:box_tool", 1)
-- And the track editor (below): a right click on a piece opens the pieces that
-- can follow the track it belongs to, and carried, every piece put down by hand.
core.register_item("track_core:editor", 1)
-- And portals for a shortcut (track_game): a right click on a road puts the
-- mouth a kart drives into, the next one the mouth it comes out of, each
-- across the road; the same tool on one takes the pair away.
core.register_item("track_core:portal_tool", 1)

-- Food (mods/hunger, linked here with its bar): a fast food in the paddock by
-- the way in, with a drive-through. Hunger went on here and nothing here could
-- be eaten (Giacomo, 2026-11-30); a stand handed out sandwiches, and then it
-- was to be a fast food with a drive-through (2026-12-01).
--
-- On foot, a right click on the counter (the snack stand blocks) opens the
-- menu and hands over what is clicked. In a kart, the lane east of it: at the
-- menu board the menu opens and what is clicked is ordered, and at the window
-- under the canopy the order is handed over (track_game, which knows who is
-- driving and how fast, says where a driver stopped: "track_core:drive").
core.register_item("track_core:sandwich", 16)
core.register_item("track_core:burger", 16)
core.register_item("track_core:fries", 16)
core.register_item("track_core:soda", 16)
local STAND = core.register_node("track_core:snack_stand", 210, 150, 70)
local FF = {
    RED    = core.register_node("track_core:red_panel", 200, 40, 36),
    WHITE  = core.register_node("track_core:white_panel", 240, 236, 228),
    YELLOW = core.register_node("track_core:yellow_panel", 250, 196, 30),
    TILE   = core.register_node("track_core:checkered_floor", 230, 226, 220),
    GLASS  = core.register_node("track_core:shop_window", 170, 210, 230),
    LOGO   = core.register_node("track_core:burger_sign", 250, 196, 30, true, 10),
    MENU   = core.register_node("track_core:menu_board", 30, 30, 34, true, 8),
    DRIVE  = { core.register_node("track_core:drive_thru_left", 200, 40, 36, true, 8),
               core.register_node("track_core:drive_thru_middle", 200, 40, 36, true, 8),
               core.register_node("track_core:drive_thru_right", 200, 40, 36, true, 8) },
    LANE   = core.register_node("track_core:drive_thru_lane", 60, 62, 68),
    KERB   = core.register_node("track_core:kerb", 220, 60, 50),
    GRILL  = core.register_node("track_core:grill", 60, 60, 64),
    FRYER  = core.register_node("track_core:fryer", 190, 195, 200),
    FOUNTAIN = core.register_node("track_core:drinks_fountain", 60, 120, 200),
    TABLE  = core.register_node("track_core:diner_table", 200, 40, 36),
    -- The building, x 81..88 by z -24..-16, its door south towards the way
    -- in (opening 0 lets a player out at 92.5 -34.5); the lane x 90..92 from
    -- z -31 north to -12, east of it, under an arch at its mouth; the board
    -- at z -27, the window in the east wall at z -20 under a canopy.
    X0 = 81, X1 = 88, Z0 = -24, Z1 = -16,
    LANE_X0 = 90, LANE_X1 = 92, LANE_Z0 = -31, LANE_Z1 = -12,
    -- the counter's row, the window's z, the board's z
    COUNTER_Z = -20, BOARD_Z = -27,
    -- what is on the menu: item, its name on the menu
    -- (their names as the bag says them, which the languages have)
    ITEMS = { { "track_core:burger", "Burger" }, { "track_core:sandwich", "Sandwich" },
              { "track_core:fries", "Fries" }, { "track_core:soda", "Soda" } },
    -- a driver's order, by player: items, from the board to the window
    orders = {} :: { [number]: { string } },
}
core.node_glass(FF.GLASS, 0.35, true)
-- Named ff_* for a day (2026-12-01): a world built then keeps its fast food.
core.node_alias("track_core:ff_red", "track_core:red_panel")
core.node_alias("track_core:ff_white", "track_core:white_panel")
core.node_alias("track_core:ff_yellow", "track_core:yellow_panel")
core.node_alias("track_core:ff_tile", "track_core:checkered_floor")
core.node_alias("track_core:ff_glass", "track_core:shop_window")
core.node_alias("track_core:ff_logo", "track_core:burger_sign")
core.node_alias("track_core:ff_menu", "track_core:menu_board")
core.node_alias("track_core:ff_drive1", "track_core:drive_thru_left")
core.node_alias("track_core:ff_drive2", "track_core:drive_thru_middle")
core.node_alias("track_core:ff_drive3", "track_core:drive_thru_right")
core.node_alias("track_core:ff_lane", "track_core:drive_thru_lane")
core.node_alias("track_core:ff_kerb", "track_core:kerb")
core.node_alias("track_core:ff_grill", "track_core:grill")
core.node_alias("track_core:ff_fryer", "track_core:fryer")
core.node_alias("track_core:ff_fountain", "track_core:drinks_fountain")
core.node_alias("track_core:ff_table", "track_core:diner_table")

core.event.on("core:world_ready", function()
    if core.storage_get("fastfood") == "1" then return end
    core.storage_set("fastfood", "1")
    local G = GROUND
    -- The old stand, before there was a fast food (written whether or not
    -- its cell is loaded: the write waits for it).
    core.set_block(88, G, -30, 0)
    -- Clear, and the ground: tiles in the building, the lane and its kerbs.
    for x = FF.X0 - 1, 94 do
        for z = FF.LANE_Z0 - 1, FF.LANE_Z1 do
            for y = G, G + 12 do core.set_block(x, y, z, 0) end
            local inside = x >= FF.X0 and x <= FF.X1 and z >= FF.Z0 and z <= FF.Z1
            local lane = x >= FF.LANE_X0 and x <= FF.LANE_X1 and z >= FF.LANE_Z0
            local kerb = (x == FF.LANE_X0 - 1 or x == FF.LANE_X1 + 1) and z >= FF.LANE_Z0
            core.set_block(x, G - 1, z, if inside then FF.TILE elseif lane then FF.LANE elseif kerb then FF.KERB else PADDOCK)
        end
    end
    -- The walls: a red foot and top, white between, windows south and the
    -- door; the window onto the lane in the east wall.
    for x = FF.X0, FF.X1 do
        for z = FF.Z0, FF.Z1 do
            if x == FF.X0 or x == FF.X1 or z == FF.Z0 or z == FF.Z1 then
                for y = G, G + 3 do
                    local b = if y == G or y == G + 3 then FF.RED else FF.WHITE
                    local south = z == FF.Z0
                    if south and (x == 84 or x == 85) and y <= G + 1 then b = 0 end            -- the door
                    if south and (x == 82 or x == 83 or x == 86 or x == 87) and (y == G + 1 or y == G + 2) then b = FF.GLASS end
                    if x == FF.X1 and z == FF.COUNTER_Z and y == G + 1 then b = 0 end          -- the window
                    if x == FF.X1 and (z == FF.COUNTER_Z - 1 or z == FF.COUNTER_Z + 1) and y == G + 1 then b = FF.GLASS end
                    if x == FF.X0 and (z == -22 or z == -18) and (y == G + 1 or y == G + 2) then b = FF.GLASS end
                    core.set_block(x, y, z, b)
                end
            end
        end
    end
    -- The roof, a yellow edge round a red top, lights in it over the room and
    -- the kitchen; the sign on it over the door.
    for x = FF.X0 - 1, FF.X1 + 1 do
        for z = FF.Z0 - 1, FF.Z1 + 1 do
            local edge = x == FF.X0 - 1 or x == FF.X1 + 1 or z == FF.Z0 - 1 or z == FF.Z1 + 1
            core.set_block(x, G + 4, z, if edge then FF.YELLOW else FF.RED)
        end
    end
    for _, c in { { 83, -22 }, { 86, -22 }, { 84, -18 } } do core.set_block(c[1], G + 4, c[2], LIGHT) end
    for x = 83, 86 do
        core.set_block(x, G + 5, FF.Z0, FF.RED)
        core.set_block(x, G + 8, FF.Z0, FF.RED)
    end
    for y = G + 6, G + 7 do
        core.set_block(83, y, FF.Z0, FF.RED)
        core.set_block(84, y, FF.Z0, FF.LOGO)
        core.set_block(85, y, FF.Z0, FF.LOGO)
        core.set_block(86, y, FF.Z0, FF.RED)
    end
    -- Inside: the counter across the room up to the window, the kitchen
    -- behind it, two tables in front.
    for x = FF.X0 + 1, FF.X1 - 1 do core.set_block(x, G, FF.COUNTER_Z, STAND) end
    core.set_block(82, G, -17, FF.GRILL)
    core.set_block(83, G, -17, FF.GRILL)
    core.set_block(85, G, -17, FF.FRYER)
    core.set_block(87, G, -17, FF.FOUNTAIN)
    core.set_block(82, G, -22, FF.TABLE)
    core.set_block(87, G, -22, FF.TABLE)
    -- The canopy over the window, on two posts across the lane.
    for x = FF.X1 + 1, FF.LANE_X1 + 1 do
        for z = FF.COUNTER_Z - 2, FF.COUNTER_Z + 2 do
            core.set_block(x, G + 4, z, if z == FF.COUNTER_Z - 2 or z == FF.COUNTER_Z + 2 or x == FF.LANE_X1 + 1 then FF.YELLOW else FF.RED)
        end
    end
    for _, z in { FF.COUNTER_Z - 2, FF.COUNTER_Z + 2 } do
        for y = G, G + 3 do core.set_block(FF.LANE_X1 + 1, y, z, FF.WHITE) end
    end
    -- The arch at the lane's mouth, DRIVE THRU on it.
    for _, x in { FF.LANE_X0 - 1, FF.LANE_X1 + 1 } do
        for y = G, G + 4 do core.set_block(x, y, FF.LANE_Z0, FF.WHITE) end
    end
    -- (seen from the south, coming in, x runs right to left)
    for x = FF.LANE_X0, FF.LANE_X1 do
        core.set_block(x, G + 4, FF.LANE_Z0, FF.DRIVE[FF.LANE_X1 - x + 1])
        core.set_block(x, G + 5, FF.LANE_Z0, FF.YELLOW)
    end
    core.set_block(FF.LANE_X0 - 1, G + 5, FF.LANE_Z0, FF.YELLOW)
    core.set_block(FF.LANE_X1 + 1, G + 5, FF.LANE_Z0, FF.YELLOW)
    -- The menu board beside the lane, at a driver's eye.
    core.set_block(FF.LANE_X1 + 2, G, FF.BOARD_Z, FF.RED)
    core.set_block(FF.LANE_X1 + 2, G, FF.BOARD_Z + 1, FF.RED)
    for y = G + 1, G + 2 do
        core.set_block(FF.LANE_X1 + 2, y, FF.BOARD_Z, FF.MENU)
        core.set_block(FF.LANE_X1 + 2, y, FF.BOARD_Z + 1, FF.MENU)
    end
end)

-- The menu: one panel a player, the counter's (what is clicked is handed
-- over) or the board's (what is clicked goes on the order).
local function food_panel(p: number): string
    return `track_core:food{p}`
end
local function show_food(p: number, board: boolean)
    local panel = food_panel(p)
    if not core.ui_define(panel, 8.4, 4.6) then return end
    core.ui_box(panel, 0.2, 0.2, 8.0, 0.7, 200, 40, 36)
    core.ui_label(panel, 0.4, 0.33, if board then "DRIVE THRU -- what will it be?" else "Welcome! What will it be?")
    core.ui_button(panel, "close", 6.2, 0.25, 1.9, 0.6, if board then "done" else "close")
    for k, it in FF.ITEMS do
        local x = 0.4 + (k - 1) * 2.0
        core.ui_item(panel, it[1], x, 1.2, 1.6, 1.6, it[1])
        core.ui_label(panel, x + 0.1, 2.9, it[2])
    end
    local order = FF.orders[p]
    if board then
        local names = {}
        for _, item in order or {} do
            for _, it in FF.ITEMS do
                if it[1] == item then table.insert(names, it[2]) end
            end
        end
        core.ui_label(panel, 0.4, 3.7, if #names == 0 then "Click to order, then drive on to the window"
                                       else `Your order: {table.concat(names, ", ")}`)
    else
        core.ui_label(panel, 0.4, 3.7, "Click what you want: it is on the house")
    end
    core.ui_show(panel, true, p)
end
local food_board: { [number]: boolean } = {}   -- whose menu is the board's

-- Before mods/hunger (-5): food in hand, the counter still opens the menu.
core.event.on("core:used", -10, function(ev)
    if ev.id ~= STAND then
        return
    end
    ev.cancel = true
    food_board[ev.player] = false
    show_food(ev.player, false)
end)

-- Where a driver stopped (track_game): "board", "window", or "away" from both.
core.event.define("track_core:drive", { fields = { player = "number", at = "string" }, cancellable = false })
core.event.on("track_core:drive", function(ev)
    local p = ev.player :: number
    if ev.at == "board" then
        food_board[p] = true
        show_food(p, true)
    elseif ev.at == "window" then
        local order = FF.orders[p]
        if order == nil or #order == 0 then
            core.notice(p, "Order at the menu board first")
            return
        end
        for _, item in order do core.give_item(p, item, 1) end
        FF.orders[p] = nil
        core.notice(p, "Here you go -- enjoy, and come again!")
    elseif food_board[p] then
        food_board[p] = nil
        core.ui_show(food_panel(p), false, p)
    end
end)

core.event.on("core:ui_click", function(ev)
    local p = ev.player
    if ev.panel ~= food_panel(p) then return end
    if ev.id == "close" or ev.id == "core:esc" then
        core.ui_show(ev.panel, false, p)
        if food_board[p] and FF.orders[p] ~= nil then core.notice(p, "Drive on to the window") end
        food_board[p] = nil
        return
    end
    for _, it in FF.ITEMS do
        if it[1] == ev.id then
            if food_board[p] then
                local order = FF.orders[p] or {}
                if #order < 6 then table.insert(order, it[1]) end
                FF.orders[p] = order
                show_food(p, true)
            else
                core.give_item(p, it[1], 1)
                core.notice(p, "Enjoy your meal!")
            end
        end
    end
end)

core.command("pieces", "-- a stack of every track piece, the track editor (B with it in hand picks the next piece from afar), and the start line, checkpoint, off-road, item box and portal tools")
core.event.on("core:command", function(ev)
    if ev.name ~= "pieces" then
        return
    end
    -- The tools first: there are more pieces than the bag has squares.
    core.give_item(ev.player, "track_core:start_line", 1)
    core.give_item(ev.player, "track_core:checkpoint", 1)
    core.give_item(ev.player, "track_core:offroad", 1)
    core.give_item(ev.player, "track_core:box_tool", 1)
    core.give_item(ev.player, "track_core:editor", 1)
    core.give_item(ev.player, "track_core:portal_tool", 1)
    for _, p in PIECES do
        core.give_item(ev.player, `track_core:{p[1]}`, 16)
    end
end)

-- What is still to be put down: near where the world first loads, the hills
-- are there and not yet lit, a mod's writes to them wait until they are, and a
-- piece asked for meanwhile finds the hill it cleared still in its way. It is
-- asked again every two seconds, for a minute.
local pieces_left: { { number } } = {}
local pieces_tries = 0
local function place_pieces(say: boolean)
    local still = {}
    for _, q in pieces_left do
        if not core.place_piece(q[1], q[2], q[3], q[4], q[5]) then
            table.insert(still, q)
        end
    end
    pieces_left = still
    if say and #still > 0 then
        for _, q in still do
            print(`track_core: track piece {core.node_name(q[4])} not down at {q[1]} {q[2]} {q[3]}`)
        end
    end
end
core.event.on("core:tick", function(_)
    if #pieces_left == 0 then
        return
    end
    pieces_tries += 1
    if pieces_tries % 40 == 0 then
        place_pieces(pieces_tries >= 40 * 30)
        if pieces_tries >= 40 * 30 then
            pieces_left = {}
        end
    end
end)

-- The demonstration: a ring of pieces south of the paddock, entered from it
-- over the two flat squares of its north side. Its east side is banked end to end, the
-- turns at both of its corners too, as an oval is; a kicker and a landing lead
-- into it, and on the other side the road rolls up into a wall along the
-- ring's outer edge and back down: a wall ride, taken fast. Put down once the world is read, like
-- the karts, and only when it is not there yet.
--
-- Squares of 8 from (RING_X, RING_Z): nine a side, the ring their outer row.
-- Driven clockwise from above (+z, -x, -z, +x), every corner a right turn. A
-- piece longer than a square is put down by its first. It stood in the loop's
-- infield first, which only the loop led to.
local RING_X, RING_Z = 96, -128   -- on the grid of 8: a piece snaps to it
local function square(gx: number, gz: number): (number, number)
    return RING_X + 8 * gx, RING_Z + 8 * gz
end
-- The byte for a heading: a piece is entered from the player's side.
local HEAD: { [string]: number } = { pz = 2, px = 3, mz = 0, mx = 1 }

local RING: { { any } } = {
    -- piece, square, heading, height above GROUND
    { "kicker", 2, 0, "px", 0 }, { "landing", 3, 0, "mx", 0 }, { "tilt_in", 4, 0, "px", 0 },
    { "bank_turn2", 7, 0, "px", 0 },
    { "tilt", 8, 2, "pz", 0 }, { "tilt", 8, 3, "pz", 0 }, { "tilt", 8, 4, "pz", 0 },
    { "tilt", 8, 5, "pz", 0 }, { "tilt", 8, 6, "pz", 0 }, { "bank_turn2", 8, 7, "pz", 0 },
    { "tilt_out", 6, 8, "mx", 0 }, { "straight", 3, 8, "mx", 0 }, { "straight", 2, 8, "mx", 0 },
    { "turn2", 1, 8, "mx", 0 },
    { "wall_in_left", 0, 6, "mz", 0 }, { "wall_left", 0, 4, "mz", 0 },
    { "wall_out_left", 0, 3, "mz", 0 },
    { "turn2", 0, 1, "mz", 0 },
}

core.event.on("core:world_ready", function()
    -- Once, by the store: its corner read here may not be loaded yet, and read
    -- as air the ring was cleared and laid again at every start -- with the
    -- podium by its start line, inside its squares (2026-12-01). A world laid
    -- before the store knew it says so by its corner when that is loaded.
    local fx, fz = square(8, 2)
    if core.storage_get("ring") == "1" then
        return
    end
    core.storage_set("ring", "1")
    if core.loaded(fx, GROUND, fz) and core.get_block(fx, GROUND, fz) == PIECE.tilt then
        return
    end

    -- All of it cleared of the hills, the ring and what it goes
    -- round, on a floor of base five under the road: a bank is tipped about
    -- the middle of the road, and its low edge goes under it -- inside the
    -- ring the ground would stand beside that edge like a wall -- and a wall
    -- ride's foot four under it.
    -- Inside the ring, two under the road is enough for a bank's low edge.
    for gz = 0, 8 do
        for gx = 0, 8 do
            local x0, z0 = square(gx, gz)
            local ring = gx == 0 or gx == 8 or gz == 0 or gz == 8
            -- And level with the road behind the way in, where the north
            -- side is flat: a kart that comes in from the paddock too far
            -- runs onto ground, not into a pit.
            local behind = gz == 7 and (gx == 2 or gx == 3)
            local floor = if ring then GROUND - 6 elseif behind then GROUND - 1 else GROUND - 3
            for x = x0, x0 + 7 do
                for z = z0, z0 + 7 do
                    core.set_block(x, floor, z, BASE)
                    for y = GROUND - 5, floor - 1 do
                        core.set_block(x, y, z, BASE)
                    end
                    for y = floor + 1, GROUND + CLEAR do   -- every cell: see pave
                        core.set_block(x, y, z, 0)
                    end
                end
            end
        end
    end

    for _, r in RING do
        local x, z = square(r[2], r[3])
        table.insert(pieces_left, { x, GROUND + r[5], z, PIECE[r[1]], HEAD[r[4]] })
    end
    place_pieces(false)
end)

-- ---------------------------------------------------------- the grand circuit
--
-- A wide circuit outside the loop, east of it, reached from the paddock by a
-- road to its start straight. Laid by a turtle: each piece is put
-- down by the square of its right lane, and where the next one goes follows
-- from its shape -- so the list below is the whole circuit, and it closes on
-- itself (checked by hand in squares before it was written down). Driven
-- clockwise from above; on the way a hill, a jump, two banked turns with the
-- tilts into and out of them, and an S of turns on two sides.
local FWD = { { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 } }   -- +z, +x, -z, -x
local function right_of(t: number) return FWD[(t + 3) % 4 + 1] end   -- turned a quarter right

local GRAND = {
    -- piece, how: "up" climbs as it goes, "down" is an up piece (or an
    -- adapter) driven the other way round, "r"/"l" a turn
    { "wide_straight3" }, { "wide_rise", "up" }, { "wide_straight2" }, { "wide_rise", "down" },
    { "wide_tilt_in" }, { "wide_bank_turn3", "r" },
    { "wide_tilt_out" }, { "wide_turn3_left", "l" }, { "wide_straight2" }, { "wide_turn3", "r" },
    { "wide_straight2" }, { "wide_straight2" }, { "wide_turn3", "r" },
    { "wide_straight3" }, { "wide_kicker", "up" }, { "wide_landing", "down" }, { "wide_straight2" },
    { "wide_straight2" }, { "wide_tilt_in" }, { "wide_bank_turn3", "r" },
    { "wide_tilt_out" }, { "wide_straight2" }, { "wide_turn3_left", "l" }, { "wide_straight2" },
    { "wide_turn3", "r" }, { "wide_straight2" }, { "wide_turn3", "r" },
}
local GRAND_X, GRAND_Z = 18, 4   -- the first piece's right lane, in squares; heading +x

-- The loops track, west of the loop: two lanes up a wide loop, down to one
-- lane, a tall loop out to the left, then a tall one out to the right and two
-- of the low ones, left and right, and back out to two.
-- Driven from (LOOPS_X, LOOPS_Z) heading +z; reached from the Inferno track's
-- road, north over the flat side of its last straight.
local LOOPS = {
    { "wide_straight3" }, { "wide_loop_right" }, { "wide_straight" }, { "wide_turn3", "r" },
    { "wide_to_right" }, { "straight" }, { "tall_loop_left" }, { "straight" }, { "turn2", "r" },
    { "tall_loop_right" }, { "loop_left" }, { "loop_right" }, { "turn2", "r" },
    { "straight2" }, { "straight2" }, { "wide_to_left", "down" }, { "wide_straight2" },
    { "wide_turn3", "r" },
}
local LOOPS_X, LOOPS_Z = -1, 4

-- A ramp up from the ground to a piece's curb (0.4 over its cell's floor) in
-- steps of a tenth, which a wheel rolls up: a piece's edge is a step it stops
-- against.
local RAMP = {}
for i = 1, 4 do
    RAMP[i] = core.register_node(`track_core:ramp{i}`, 128, 110, 82)
    core.node_box(RAMP[i], 0.0, 0.0, 0.0, 1.0, 0.1 * i, 1.0)
end

local SIZE: { [string]: number } = {}
local PLAN: { [string]: number } = {}
local WIDTH: { [string]: number } = {}
local CLIMB: { [string]: number } = {}
for _, p in PIECES do
    SIZE[p[1]], PLAN[p[1]], WIDTH[p[1]], CLIMB[p[1]] = p[3], p[2], p[11] or 1, p[4]
end

-- A turtle on the grid of squares: the right lane's square it stands on, the
-- way it heads (an index of FWD) and its height.
type Turtle = { gx: number, gz: number, t: number, y: number }

-- One piece through a turtle: where it goes down (the square of its right lane,
-- the height and the facing core.place_piece takes), the turtle after it, and
-- its footprint as `rows` squares on, `a`..`b` across (left of the entry's
-- right lane positive) from where the turtle stood. A turn is "r" or "l" by its
-- plan; `back` puts a piece down the other way round -- a slope driven down,
-- a lane opening out into two -- by its own right lane at the far end.
local function step(st: Turtle, name: string, back: boolean?): ({ number }, Turtle, { number })
    local gx, gz, t, y = st.gx, st.gz, st.t, st.y
    local n, w, plan = SIZE[name], WIDTH[name], PLAN[name]
    local f, r = FWD[t + 1], right_of(t)
    local climb = CLIMB[name]
    if plan == 2 then
        -- A turn's footprint: n squares on, n across from the right lane (to
        -- the left of it for a right turn's inner lane start, see piece_origin).
        return { gx, y, gz, t + 2 },
               { gx = gx + f[1] * (n - w) + r[1] * (n - w + 1), gz = gz + f[2] * (n - w) + r[2] * (n - w + 1),
                 t = (t + 3) % 4, y = y },
               { n, -(n - w), w - 1 }
    elseif plan == 5 then
        return { gx, y, gz, t + 2 },
               { gx = gx + f[1] * (n - 1) - r[1] * n, gz = gz + f[2] * (n - 1) - r[2] * n, t = (t + 1) % 4, y = y },
               { n, 0, n - 1 }
    elseif plan == 6 or plan == 7 then
        -- A loop: the lane(s) in and the lane(s) beside them it comes out on.
        local by = if plan == 6 then w else -w
        return { gx, y, gz, t + 2 }, { gx = gx + f[1] * n - r[1] * by, gz = gz + f[2] * n - r[2] * by, t = t, y = y },
               if plan == 6 then { n, 0, 2 * w - 1 } else { n, -w, w - 1 }
    elseif (plan == 8 or plan == 9) and back then
        -- One lane opening out into two: the turtle is on that lane, the piece
        -- put down by its own right lane (this side's left) at the far end.
        -- 8 keeps its right lane, so here the new lane is on the right.
        local lx, lz = if plan == 8 then gx else gx - r[1], if plan == 8 then gz else gz - r[2]
        local nx, nz = gx, gz
        if plan == 8 then
            nx, nz = gx + r[1], gz + r[2]
        end
        return { lx + f[1] * (n - 1), y, lz + f[2] * (n - 1), t },
               { gx = nx + f[1] * n, gz = nz + f[2] * n, t = t, y = y },
               if plan == 8 then { n, -1, 0 } else { n, 0, 1 }
    end
    -- Straight on: a chicane one square across (3 right, 4 left), an adapter
    -- down to its right (8) or left (9) lane.
    local across = if plan == 3 then 1 elseif plan == 4 then -1 elseif plan == 9 then -1 else 0
    local rows = if plan == 3 then { n, -1, 0 } elseif plan == 4 or plan == 8 or plan == 9 then { n, 0, 1 }
                 else { n, 0, w - 1 }
    local put
    if back then
        -- By its own right lane: the far end of this one's left.
        put = { gx + f[1] * (n - 1) - r[1] * (w - 1), y - climb, gz + f[2] * (n - 1) - r[2] * (w - 1), t + 4 }
        y -= climb
    else
        put = { gx, y, gz, t + 2 }
        y += climb
    end
    return put, { gx = gx + f[1] * n + r[1] * across, gz = gz + f[2] * n + r[2] * across, t = t, y = y }, rows
end

-- The squares a piece's rows cover, from where the turtle stood.
local function squares(st: Turtle, rows: { number }): { { number } }
    local f, r = FWD[st.t + 1], right_of(st.t)
    local out = {}
    for k = 0, rows[1] - 1 do
        for j = rows[2], rows[3] do
            table.insert(out, { st.gx + f[1] * k - r[1] * j, st.gz + f[2] * k - r[2] * j })
        end
    end
    return out
end

-- A circuit laid by a turtle from the right lane of its first piece, in
-- squares, heading t (an index of FWD): `steps` is the whole circuit, and it
-- closes on itself (said when not). "down" in a step puts that piece down the
-- other way round.
local function lay(steps: { { string } }, x0: number, z0: number, t0: number, what: string)
    local st: Turtle = { gx = x0, gz = z0, t = t0, y = GROUND }

    -- A square cleared of the hills, deep enough for a bank's low edge under
    -- a tilted piece and on the ground under the rest.
    local function clear(sx: number, sz: number, deep: boolean)
        local floor = if deep then GROUND - 6 else GROUND - 1
        for x = sx * 8, sx * 8 + 7 do
            for z = sz * 8, sz * 8 + 7 do
                core.set_block(x, floor, z, BASE)
                -- Every cell and not only what is there now: a column far
                -- from anybody is not made yet, reads as air, and its hills
                -- come afterwards -- the writes wait for it and go in over
                -- them.
                -- Up to a tall loop's top, over CLEAR.
                for yy = floor + 1, GROUND + 18 do
                    core.set_block(x, yy, z, 0)
                end
            end
        end
    end

    for _, s in steps do
        local name = s[1]
        local deep = string.find(name, "tilt") ~= nil or string.find(name, "bank") ~= nil
        local put, after, rows = step(st, name, s[2] == "down")
        for _, q in squares(st, rows) do
            clear(q[1], q[2], deep)
        end
        table.insert(pieces_left, { put[1] * 8, put[2], put[3] * 8, PIECE[name], put[4] % 4 })
        st = after
    end
    if st.gx ~= x0 or st.gz ~= z0 or st.t ~= t0 or st.y ~= GROUND then
        print(`track_core: the {what} does not close ({st.gx} {st.gz} {st.t} {st.y})`)
    end
    place_pieces(false)
end

-- A survival site's circuit (track_game asks, track_core:level): a ring in
-- its slot's square, built by rule so it closes -- four sides, two by two the
-- same length, four right turns -- with, by d, a chicane on each long side
-- (from 3: one right on each, which cancel, the sides running opposite ways),
-- a hill up one long side and down the other (from 5), a kicker and its
-- landing (from 7), and tighter corners (from 9). Laid like the others, and
-- answered with its lines (track_core:laid): the start on the first long
-- side, a checkpoint on each of the others.
core.event.define("track_core:level", { fields = { slot = "number", d = "number", seed = "number" },
                                        cancellable = false })
core.event.define("track_core:laid", { fields = { slot = "number", gates = "string", length = "number",
                                                  x = "number", z = "number" },
                                       cancellable = false })
core.event.on("track_core:level", function(ev)
    local d = ev.d
    local rnd = ev.seed + ev.slot * 7919
    local function roll(n: number): number
        rnd = (rnd * 48271) % 2147483647
        return rnd % n
    end
    local long, short = 6 + d // 2 + roll(3), 3 + roll(3)
    local turn = if d >= 9 then "turn1" elseif d >= 4 then "turn2" else "turn3"
    local function side(n: number, extra: { { string } }): { { string } }
        local out = {}
        local used = 0
        for _, e in extra do used += SIZE[e[1]] end
        local before = math.max(1, (n - used) // 2)
        for _ = 1, before do table.insert(out, { "straight" }) end
        for _, e in extra do table.insert(out, e) end
        for _ = 1, math.max(0, n - used - before) do table.insert(out, { "straight" }) end
        return out
    end
    local a, c = {}, {}
    if d >= 3 then
        table.insert(a, { "chicane_right" })
        table.insert(c, { "chicane_right" })
    end
    if d >= 5 then
        table.insert(a, { "rise", "up" })
        table.insert(c, { "rise", "down" })
    end
    if d >= 7 then
        table.insert(c, { "kicker", "up" })
        table.insert(c, { "landing", "down" })
        table.insert(a, { "straight2" })
    end
    local steps: { { string } } = {}
    local marks: { [number]: boolean } = {}   -- a line before these steps
    for k, sd in { side(long, a), side(short, {}), side(long, c), side(short, {}) } do
        marks[#steps + 1] = true
        if k == 1 then table.insert(sd, 1, { "straight" }) end
        for _, st in sd do table.insert(steps, st) end
        table.insert(steps, { turn, "r" })
        if k == 3 then table.insert(steps, (#steps), { "straight" }) end
    end
    -- k == 1 and k == 3 each got one straight more, so the long sides match.
    local ox, oz = 8192 + (ev.slot % 16) * 2048 + 1024, (ev.slot // 16) * 2048 + 1024
    local x0, z0 = ox // 8, oz // 8
    -- The lines, from the turtle as lay will walk it.
    local st: Turtle = { gx = x0, gz = z0, t = 1, y = GROUND }
    local lines, length = {}, 0
    for k, s0 in steps do
        if marks[k] then
            local f = FWD[st.t + 1]
            if f[1] ~= 0 then
                table.insert(lines, `x {if f[1] > 0 then st.gx * 8 else st.gx * 8 + 8} {f[1]} {st.gz * 8} {st.gz * 8 + 7}`)
            else
                table.insert(lines, `z {if f[2] > 0 then st.gz * 8 else st.gz * 8 + 8} {f[2]} {st.gx * 8} {st.gx * 8 + 7}`)
            end
        end
        local _, after = step(st, s0[1], s0[2] == "down")
        length += SIZE[s0[1]] * 8
        st = after
    end
    lay(steps, x0, z0, 1, `circuit of slot {ev.slot}`)
    core.event.emit("track_core:laid", { slot = ev.slot, gates = table.concat(lines, ";"), length = length,
                                         x = x0 * 8, z = z0 * 8 })
end)

core.event.on("core:world_ready", function()
    -- Once, by the store, as the ring (its first piece read here may not be
    -- loaded yet: laid again at every start).
    if core.storage_get("grand") ~= "1" then
        core.storage_set("grand", "1")
        local gx, gz = GRAND_X * 8, GRAND_Z * 8
        if not (core.loaded(gx, GROUND, gz) and core.get_block(gx, GROUND, gz) == PIECE.wide_straight3) then
            lay(GRAND, GRAND_X, GRAND_Z, 1, "grand circuit")
        end
    end
    -- The loops track, once, by the store (its corner read here may not be
    -- loaded yet, as the paddock's).
    -- Laid again over a world that has the one before the tall loops ("2").
    local loops = core.storage_get("loops")
    if loops ~= "3" then
        lay(LOOPS, LOOPS_X, LOOPS_Z, 0, "loops track")
    end
    -- And the way to it: north from the Inferno track's road along the east
    -- side of the track (x 8..15, between it and the loop's wall), then west
    -- up a ramp onto the start straight's side, before its line. It went
    -- north beside frame A first, and a kart turning there drove into the
    -- Inferno.
    core.storage_set("loops", "3")
    if loops == "" then
        pave(8, 15, 0, 39, true)
        for i, x in { 11, 10, 9, 8 } do
            for z = 32, 39 do
                core.set_block(x, GROUND, z, RAMP[i])
            end
        end
    end
end)

-- ---------------------------------------------------------- the portal track
--
-- South west of the paddock (x -64..71, z -240..-57), on two lanes: a
-- rectangle driven clockwise whose south side runs out south into a long
-- finger -- a hill down, a hairpin, a jump back up. Across the left lane at
-- the foot of the finger stands a portal (track_game, PORTAL_TRACK) whose
-- other mouth is across the left lane of the way back: a kart that keeps left
-- skips the whole finger, one on the right lane drives it. The lines are all
-- outside the finger, so either way is a lap.
-- Reached from the paddock's west end: west along z -44..-37, south along
-- x 32..39 and up a ramp onto the side of the north straight, east of its
-- start line. Checked by a turtle in Python before it was written down: it
-- closes, and no square of it is the ring's.
local PORTAL_LAP = {
    { "wide_straight3" }, { "wide_straight3" }, { "wide_straight3" }, { "wide_straight2" },
    { "wide_turn3", "r" }, { "wide_straight3" }, { "wide_straight" }, { "wide_turn3", "r" },
    { "wide_straight2" }, { "wide_turn3_left", "l" },
    -- the finger: the entry portal over the first piece, down a hill
    { "wide_straight2" }, { "wide_rise", "up" }, { "wide_straight2" }, { "wide_rise", "down" },
    { "wide_straight" }, { "wide_turn3", "r" }, { "wide_turn3", "r" },
    -- back: a jump, then the exit portal over the last piece
    { "wide_straight" }, { "wide_kicker", "up" }, { "wide_landing", "down" }, { "wide_straight3" },
    { "wide_straight2" }, { "wide_straight2" }, { "wide_turn3_left", "l" },
    { "wide_straight" }, { "wide_turn3", "r" }, { "wide_straight3" }, { "wide_turn3", "r" },
}
local PORTAL_X, PORTAL_Z = 5, -9   -- the first piece's right lane, in squares; heading -x

core.event.on("core:world_ready", function()
    if core.storage_get("portal_track") == "1" then
        return
    end
    core.storage_set("portal_track", "1")
    lay(PORTAL_LAP, PORTAL_X, PORTAL_Z, 3, "portal track")
    pave(32, PAD_X0 - 1, -44, -37, true)
    pave(32, 39, -56, -45, true)
    for i, z in { -53, -54, -55, -56 } do
        for x = 32, 39 do
            core.set_block(x, GROUND, z, RAMP[i])
        end
    end
end)

-- ---------------------------------------------------------- the inferno track
--
-- A track half in the world and half in the Inferno -- games/inferno's room, a
-- world of its own on this server: west out of the paddock, through an 8x8
-- frame of obsidian (A) into the Inferno, round a road through its caverns
-- (games/inferno/mods/inferno_track), out of a second frame there (C) back into
-- the world by D, east and north to the start line again.
--
-- A is the world's second opening, a mouth onto the Inferno's third (B,
-- --portal-to @inferno/2), and D its third, a mouth onto the Inferno's second
-- (C, --portal-to @inferno/1): each way there and back, and drawn from both
-- sides. The kart goes with its driver, as the server takes a body that
-- drives into a room that knows its model, and track_game there times the
-- Inferno's side.
core.register_node("track_core:inferno_road", 60, 26, 30)
local OBSIDIAN    = core.register_node("track_core:obsidian", 22, 16, 34, true, 0, "", 2)
-- The cavern the Inferno was before it was the Inferno's room: a world made
-- then still has these in it.
core.register_node("track_core:scoria", 110, 36, 34)
core.register_node("track_core:glowrock", 240, 200, 110, true, 15)
core.node_liquid(core.register_node("track_core:lava", 230, 100, 20, false, 15), 130)

-- The two frames on this side: the column the opening stands in, the first z
-- of its hole (8 across, 8 up from the road); both face east, +x.
local FRAME_A = { -24, -8 }
local FRAME_D = { -24, -32 }

-- A frame, and behind it a closed tunnel eight long: a kart runs a few nodes
-- past the plane before the crossing is answered, and against a back to the
-- frame it stopped short.
local function frame(fx: number, z0: number)
    for k = 0, 9 do
        local x = fx - k
        for z = z0 - 1, z0 + 8 do
            for y = GROUND - 1, GROUND + 8 do
                local hole = z >= z0 and z <= z0 + 7 and y >= GROUND and y <= GROUND + 7
                if hole and k < 9 then
                    core.set_block(x, y, z, 0)
                elseif y == GROUND - 1 then
                    core.set_block(x, y, z, if z >= z0 and z <= z0 + 7 then ROAD else OBSIDIAN)
                else
                    core.set_block(x, y, z, OBSIDIAN)
                end
            end
        end
    end
end

-- The world's side: west from the paddock to A, back from D east, and north
-- between them to the start straight. Road: it is a track, not the paddock.
local function inferno_world_side(top: boolean)
    pave(-24, PAD_X0 - 1, -8, -1, top, ROAD)
    pave(-24, 70, -32, -25, top, ROAD)
    pave(63, 70, -32, -9, top, ROAD)
end

core.event.on("core:world_ready", function()
    -- A world made while the paddock's earth was laid here too: road again,
    -- the top only, once.
    local fixed = core.storage_get("inferno_road") == "1"
    core.storage_set("inferno_road", "1")
    -- Built once, by the store: frame A's cell read here may not be loaded
    -- yet, and read as air the frames were built again (as the paddock).
    local built = core.storage_get("inferno_built") == "1"
        or core.get_block(FRAME_A[1], GROUND + 8, FRAME_A[2]) == OBSIDIAN
    core.storage_set("inferno_built", "1")
    if built then
        if not fixed then
            inferno_world_side(false)
        end
        return
    end
    inferno_world_side(true)
    frame(FRAME_A[1], FRAME_A[2])
    frame(FRAME_D[1], FRAME_D[2])
end)

-- A and D the frames' size: not kept in the world file, so every time the
-- server starts, once it has somewhere to put them (not on the first ticks of
-- a room whose socket is not up yet). Without the Inferno's room beside it
-- (no third --portal-to) D is not a mouth and stays shut.
local frames_open = false
core.event.on("core:tick", function(_)
    if frames_open then
        return
    end
    if not core.portal_place(1, FRAME_A[1] + 0.5, GROUND + 4, FRAME_A[2] + 4, 1, 1, 4, 4) then
        return
    end
    frames_open = true
    core.portal_place(2, FRAME_D[1] + 0.5, GROUND + 4, FRAME_D[2] + 4, 1, 1, 4, 4)
end)

-- ------------------------------------------------------------ the track editor
--
-- As track editors of stunt racers and coaster builders have it: a track is
-- carried on from its open end with the pieces that fit there, picked from a
-- panel, and closed into a circuit with one button. A right click with the
-- editor on any piece follows its track both ways -- back to where it starts,
-- on to where it is open -- and lists what fits the open end: a piece whose
-- entry has the width, grade and bank the end leaves (a slope's other half, a
-- bank's tilt out, a lane opening out after an adapter...). A click puts it
-- down there with core.place_piece, and the list is made again from the new
-- end. Undo takes the last piece put down back; Close circuit searches for the
-- pieces that lead from the open end back into the start (A*, below).
--
-- Each piece is followed with step(), the turtle the circuits above are laid
-- with, from where core.piece_entry says it is entered.

local EDITOR = "track_core:editor"
local NAME_OF: { [number]: string } = {}
for name, id in PIECE do
    NAME_OF[id] = name
end

-- What a road is like where a piece is entered or left: lanes, grade (nodes
-- per square, up positive) and bank (nodes, or degrees on a wall ride, the
-- left edge up positive). Driven the other way round, a piece's grades and
-- banks change sign and swap ends. A kicker's far end is a jump: anything
-- lands after it.
type Profile = { w: number, g: number?, b: number }
local SHAPE: { [string]: { any } } = {}
for _, p in PIECES do
    SHAPE[p[1]] = p
end
local function ends(name: string, back: boolean): (Profile, Profile)
    local p = SHAPE[name]
    local w, plan = p[11] or 1, p[2]
    local w_in, w_out = w, w
    if plan == 8 or plan == 9 then
        w_in, w_out = 2, 1
    end
    local free = string.find(name, "kicker") ~= nil
    if back then
        return { w = w_out, g = -p[6], b = -p[8] }, { w = w_in, g = -p[5], b = -p[7] }
    end
    return { w = w_in, g = p[5], b = p[7] }, { w = w_out, g = if free then nil else p[6], b = p[8] }
end
local function fits(out: Profile, entry: Profile): boolean
    return out.w == entry.w and out.b == entry.b and (out.g == nil or out.g == entry.g)
end

-- Every way a piece may be put down: forward, and the other way round where
-- that is another road (a slope down, a bank the other side up, one lane into
-- two). Turns, loops and chicanes are the same piece either way.
local WAYS: { { name: string, back: boolean } } = {}
for _, p in PIECES do
    table.insert(WAYS, { name = p[1], back = false })
    local a, b = ends(p[1], false)
    local plan = p[2]
    if (plan == 1 or plan == 8 or plan == 9) and (p[4] ~= 0 or a.g ~= b.g or a.b ~= b.b or plan ~= 1) then
        table.insert(WAYS, { name = p[1], back = true })
    end
end

local function same(a: Turtle, b: Turtle): boolean
    return a.gx == b.gx and a.gz == b.gz and a.t == b.t and a.y == b.y
end

-- The turtles a piece put down may be driven from: its own entry heading its
-- own way, and -- put down the other way round, by its own entry at the far
-- end -- the turtle that step() takes there (found by trying the few squares
-- around, since the far end is not where it is entered).
local BACKWARDS: { [string]: boolean } = {}
for _, way in WAYS do
    if way.back then
        BACKWARDS[way.name] = true
    end
end
local function travels(name: string, ex: number, ey: number, ez: number, facing: number): { { any } }
    local out = { { { gx = ex // 8, gz = ez // 8, t = (facing + 2) % 4, y = ey }, false } }
    if BACKWARDS[name] then
        local gx, gz = ex // 8, ez // 8
        for dx = -3, 3 do
            for dz = -3, 3 do
                for dy = -6, 6 do
                    local from: Turtle = { gx = gx + dx, gz = gz + dz, t = facing % 4, y = ey + dy }
                    local put = step(from, name, true)
                    if put[1] == gx and put[3] == gz and put[2] == ey and put[4] % 4 == facing % 4 then
                        table.insert(out, { from, true })
                    end
                end
            end
        end
    end
    return out
end

-- The piece with a cell in square (sx, sz) about height y, as core.piece_entry
-- says it, and the turtles it may be driven from. A few columns and heights:
-- a wall ride's road stands up across its square, and its cells with it.
local function piece_in(sx: number, sz: number, y: number): (string?, { { any } })
    for _, dy in { 0, -1, 1, -2, 2, -3, 3, -4, 4 } do
        for _, c in { { 4, 4 }, { 3, 3 }, { 3, 4 }, { 4, 3 }, { 0, 4 }, { 7, 4 }, { 4, 0 }, { 4, 7 } } do
            local ex, ey, ez, id, facing = core.piece_entry(sx * 8 + c[1], y + dy, sz * 8 + c[2])
            local name = ex and NAME_OF[id]
            if name ~= nil then
                return name, travels(name, ex :: number, ey, ez, facing)
            end
        end
    end
    return nil, {}
end

-- The piece entered at a turtle, if one is there.
local function piece_at(st: Turtle): (string?, boolean)
    local name, ways = piece_in(st.gx, st.gz, st.y)
    for _, w in ways do
        if same(w[1], st) then
            return name, w[2]
        end
    end
    return nil, false
end

-- The piece that ends where a turtle stands, and the turtle that entered it:
-- its last square is the one behind.
local function piece_before(st: Turtle): (string?, boolean, Turtle?)
    local f = FWD[st.t + 1]
    local name, ways = piece_in(st.gx - f[1], st.gz - f[2], st.y)
    for _, w in ways do
        local _, after = step(w[1], name :: string, w[2])
        if same(after, st) then
            return name, w[2], w[1]
        end
    end
    return nil, false, nil
end

-- What a player is building: the track's first turtle (where Close circuit
-- leads back to), its open end, the road's profile there, and the pieces this
-- panel put down, last first off with Undo.
type Edit = { start: Turtle, start_in: Profile, at: Turtle, out: Profile, put: { { any } } }
local editing: { [number]: Edit } = {}

-- A whole track from one of its pieces: back to its start and on to its open
-- end, 200 pieces each way at most. A circuit already closed says so.
local function follow(st: Turtle, name: string, back: boolean): (Edit?, string?)
    local first, first_name, first_back = st, name, back
    for _ = 1, 200 do
        local n, rev, from = piece_before(first)
        if n == nil or from == nil then
            break
        end
        if same(from, st) then
            return nil, "This track is a circuit already."
        end
        first, first_name, first_back = from, n, rev
    end
    local at, last_name, last_back = st, name, back
    local _, after = step(at, name, back)
    for _i = 1, 200 do
        local n, rev = piece_at(after)
        if n == nil then
            break
        end
        if same(after, first) then
            return nil, "This track is a circuit already."
        end
        at, last_name, last_back = after, n, rev
        _, after = step(at, n, rev)
    end
    local start_in = ends(first_name, first_back)
    local _, out = ends(last_name, last_back)
    return { start = first, start_in = start_in, at = after, out = out, put = {} }, nil
end

local PANEL_W, COLS, STEP_UI, SIDE_UI = 14.4, 10, 1.4, 1.2

local function panel_of(p: number): string
    return `track_core:editor{p}`
end

-- The ways that fit the open end, in the order PIECES lists them.
local function fitting(e: Edit): { { name: string, back: boolean } }
    local out = {}
    for _, way in WAYS do
        local entry = ends(way.name, way.back)
        if fits(e.out, entry) then
            table.insert(out, way)
        end
    end
    return out
end

local function show(p: number)
    local e = editing[p]
    if e == nil then
        return
    end
    local list = fitting(e)
    local rows = math.max(1, (#list + COLS - 1) // COLS)
    local panel = panel_of(p)
    if not core.ui_define(panel, PANEL_W, 3.2 + rows * STEP_UI) then
        return
    end
    core.ui_box(panel, 0.2, 0.2, PANEL_W - 0.4, 0.9, 40, 44, 56)
    core.ui_label(panel, 0.5, 0.45, `next piece -- {#list} fit, {#e.put} put down here`)
    for i, way in list do
        local col, row = (i - 1) % COLS, (i - 1) // COLS
        local x, y = 0.4 + col * STEP_UI, 1.35 + row * STEP_UI
        core.ui_item(panel, `w{i}`, x, y, SIDE_UI, SIDE_UI, `track_core:{way.name}`)
        if way.back then
            core.ui_label(panel, x + 0.05, y + 0.05, "rev")
        end
    end
    local by = 1.6 + rows * STEP_UI
    core.ui_button(panel, "undo", 0.4, by, 3.1, 0.9, "undo")
    core.ui_button(panel, "close_circuit", 3.7, by, 3.4, 0.9, "close circuit")
    core.ui_button(panel, "pick", 7.3, by, 3.4, 0.9, "pick from afar")
    core.ui_button(panel, "close", 10.9, by, 3.1, 0.9, "close panel")
    core.ui_show(panel, true, p)
end

local function start_from(p: number, x: number, y: number, z: number): boolean
    local ex, ey, ez, id, facing = core.piece_entry(x, y, z)
    local name = ex and NAME_OF[id]
    if name == nil then
        return false
    end
    -- Followed the way it runs, as put down.
    local e, why = follow({ gx = (ex :: number) // 8, gz = ez // 8, t = (facing + 2) % 4, y = ey }, name, false)
    if e == nil then
        core.chat(p, why or "No track here")
        return true
    end
    editing[p] = e
    show(p)
    return true
end

core.event.on("core:used", function(ev)
    if ev.held ~= EDITOR then
        return
    end
    ev.cancel = true
    if not start_from(ev.player, ev.x, ev.y, ev.z) then
        core.chat(ev.player, "The track editor goes on a track piece: right click one")
    end
end)

-- Carried, every piece put down by hand opens the panel from it.
core.event.on("core:placed", function(ev)
    if NAME_OF[ev.id] ~= nil and core.bag_count(ev.player, EDITOR) > 0 then
        start_from(ev.player, ev.x, ev.y, ev.z)
    end
end)

-- Put down at the open end, and the end moved on.
-- What a piece will write over -- the ground and blocks in its squares, from
-- a little under its road to over a tall loop's top -- kept with it, so a
-- piece taken back (tried from afar and passed over, undone) puts them back.
local function ground_of(st: Turtle, rows: { number }, y: number): { number }
    local kept = {}
    for _, q in squares(st, rows) do
        for x = q[1] * 8, q[1] * 8 + 7 do
            for z = q[2] * 8, q[2] * 8 + 7 do
                for yy = y - 2, y + 21 do
                    local b = core.get_block(x, yy, z)
                    if b ~= nil and b ~= 0 then   -- nil: not in memory, nothing to keep
                        table.insert(kept, x)

                        table.insert(kept, yy)
                        table.insert(kept, z)
                        table.insert(kept, b)
                    end
                end
            end
        end
    end
    return kept
end

local function extend(p: number, e: Edit, name: string, back: boolean): boolean
    local put, after, rows = step(e.at, name, back)
    local kept = ground_of(e.at, rows, put[2])
    if not core.place_piece(put[1] * 8, put[2], put[3] * 8, PIECE[name], put[4] % 4) then
        return false
    end
    table.insert(e.put, { put[1] * 8, put[2], put[3] * 8, e.at, e.out, kept })
    local _, out = ends(name, back)
    e.at, e.out = after, out
    return true
end

-- And the ground it had taken the place of, where it is empty now.
local function give_back(kept: { number }?)
    if kept == nil then
        return
    end
    for i = 1, #kept, 4 do
        if core.get_block(kept[i], kept[i + 1], kept[i + 2]) == 0 then
            core.set_block(kept[i], kept[i + 1], kept[i + 2], kept[i + 3])
        end
    end
end

-- The last piece put down with the editor taken back, and the end with it.
local function take_back(e: Edit): boolean
    local last = table.remove(e.put)
    if last == nil then
        return false
    end
    -- By a cell of it: the middle of its entry square at its height is not one
    -- for every piece (a turn's, a chicane's), and a piece left there walled
    -- off the open end -- A and D then found nothing that fits. So the cell
    -- whose piece is entered where this one was, searched for in that square.
    local x, y, z = last[1], last[2], last[3]
    if not (core.piece_entry(x + 4, y, z + 4) == x and core.take_piece(x + 4, y, z + 4) ~= 0) then
        for dy = -8, 8 do
            for dx = 0, 7 do
                for dz = 0, 7 do
                    local ex, ey, ez = core.piece_entry(x + dx, y + dy, z + dz)
                    if ex == x and ey == y and ez == z then
                        core.take_piece(x + dx, y + dy, z + dz)
                        give_back(last[6])
                        e.at, e.out = last[4], last[5]
                        return true
                    end
                end
            end
        end
        print(`track_core: no piece entered at {x} {y} {z} to take back`)
    end
    give_back(last[6])
    e.at, e.out = last[4], last[5]
    return true
end


-- ------------------------------------------------- closing the circuit
--
-- A* over turtles {gx, gz, t, y} from the open end to the start, with the
-- flat pieces of the end's width and a rise either way to make up a height
-- (two squares for two nodes); a piece is refused where its squares are taken
-- -- by the path so far, or by anything solid at road height. Run a few
-- hundred turtles a tick in a coroutine, and given up past MAX_TURTLES or
-- MAX_PIECES. The width is part of where a turtle is: an adapter takes two
-- lanes down to one and, the other way round, one out to two. Flat first: the
-- rises only when no way round at the end's height closes it.
local MAX_TURTLES, MAX_PIECES, PER_TICK = 20000, 30, 300
local MOVES: { [number]: { { any } } } = {
    [1] = { { "straight", false }, { "straight2", false }, { "turn1", false }, { "turn2", false },
            { "turn3", false }, { "turn2_left", false }, { "turn3_left", false },
            { "chicane_right", false }, { "chicane_left", false }, { "rise", false }, { "rise", true },
            { "wide_to_right", true, 2 }, { "wide_to_left", true, 2 } },
    [2] = { { "wide_straight", false }, { "wide_straight2", false }, { "wide_straight3", false },
            { "wide_turn2", false }, { "wide_turn3", false }, { "wide_turn2_left", false },
            { "wide_turn3_left", false }, { "wide_rise", false }, { "wide_rise", true },
            { "wide_to_right", false, 1 }, { "wide_to_left", false, 1 } },
}

-- Whether a square at road height y has anything in it: every column, the
-- road's cell and the two over it -- a parked kart is one cell, whose box
-- reaches a node round it.
local function taken(sx: number, sz: number, y: number): boolean
    for x = sx * 8, sx * 8 + 7 do
        for z = sz * 8, sz * 8 + 7 do
            for dy = 0, 2 do
                if core.get_block(x, y + dy, z) ~= 0 then
                    return true
                end
            end
        end
    end
    return false
end

-- A heap of { f, node } by f.
type SearchNode = { st: Turtle, w: number, g: number, n: number, parent: SearchNode?, move: { any }?,
                    sq: { [string]: boolean } }
local function push(h: { { any } }, f: number, node: SearchNode)
    table.insert(h, { f, node })
    local i = #h
    while i > 1 do
        local up = i // 2
        if h[up][1] <= h[i][1] then break end
        h[up], h[i] = h[i], h[up]
        i = up
    end
end
local function pop(h: { { any } }): SearchNode
    local top = h[1]
    local last = table.remove(h)
    if #h > 0 then
        h[1] = last
        local i = 1
        while true do
            local l, r, m = 2 * i, 2 * i + 1, i
            if l <= #h and h[l][1] < h[m][1] then m = l end
            if r <= #h and h[r][1] < h[m][1] then m = r end
            if m == i then break end
            h[i], h[m] = h[m], h[i]
            i = m
        end
    end
    return top[2]
end

local function key(st: Turtle, w: number?): string
    return `{st.gx} {st.gz} {st.t} {st.y} {w or ""}`
end

-- The pieces from `from` to `goal`, or nil. A coroutine: yields every PER_TICK.
-- From width w to the goal's width wg; `climb` lets the rises in.
local function search(from: Turtle, goal: Turtle, w: number, wg: number, climb: boolean): { { any } }?
    if MOVES[w] == nil or MOVES[wg] == nil then
        return nil
    end
    local function h(st: Turtle, sw: number): number
        local d = math.abs(st.gx - goal.gx) + math.abs(st.gz - goal.gz)
        return math.max(d, math.abs(st.y - goal.y)) + (if st.t == goal.t then 0 else 2)
            + (if sw == wg then 0 else 2)
    end
    local open: { { any } } = {}
    local best: { [string]: number } = { [key(from, w)] = 0 }
    push(open, h(from, w), { st = from, w = w, g = 0, n = 0, parent = nil, move = nil, sq = {} })
    local seen = 0
    local full: { [string]: boolean } = {}   -- taken(), once a square and height
    local function blocked(sx: number, sz: number, y: number): boolean
        local k = `{sx} {sz} {y}`
        if full[k] == nil then
            full[k] = taken(sx, sz, y)
        end
        return full[k]
    end
    while #open > 0 do
        local node = pop(open)
        if same(node.st, goal) and node.w == wg then
            local path: { { any } } = {}
            while node.parent ~= nil do
                table.insert(path, 1, node.move :: { any })
                node = node.parent
            end
            return path
        end
        seen += 1
        if seen > MAX_TURTLES then
            return nil
        end
        if seen % PER_TICK == 0 then
            coroutine.yield()
        end
        if node.n < MAX_PIECES then
            for _, m in MOVES[node.w] do
                if not climb and CLIMB[m[1]] ~= 0 then
                    continue
                end
                local _, after, rows = step(node.st, m[1], m[2])
                -- The squares it covers: not on the path so far, nothing in
                -- them at the height the road goes in at, and not the goal's.
                local ok = true
                local mine: { [string]: boolean } = {}
                for _, q in squares(node.st, rows) do
                    local k = `{q[1]} {q[2]}`
                    local n: SearchNode? = node
                    while ok and n ~= nil do
                        if n.sq[k] then ok = false end
                        n = n.parent
                    end
                    ok = ok and not (q[1] == goal.gx and q[2] == goal.gz)
                         and not blocked(q[1], q[2], math.min(node.st.y, after.y))
                    if not ok then break end
                    mine[k] = true
                end
                if ok then
                    -- Squares of road, a square more for a turn, and four
                    -- for a rise: over the hills is the last way round.
                    local cost = node.g + SIZE[m[1]]
                        + (if CLIMB[m[1]] ~= 0 then 4 elseif PLAN[m[1]] == 1 then 0 else 1)
                    local aw = m[3] or node.w
                    local k = key(after, aw)
                    if best[k] == nil or cost < best[k] then
                        best[k] = cost
                        push(open, cost + 1.5 * h(after, aw),
                             { st = after, w = aw, g = cost, n = node.n + 1, parent = node, move = m, sq = mine })
                    end
                end
            end
        end
    end
    return nil
end

local closing: { [number]: thread } = {}

local function close_circuit(p: number, e: Edit)
    if e.out.g ~= 0 or e.out.b ~= 0 or e.start_in.g ~= 0 or e.start_in.b ~= 0 then
        core.chat(p, "Close circuit needs flat, unbanked road at both ends")
        return
    end
    core.chat(p, "Looking for a way back to the start...")
    closing[p] = coroutine.create(function()
        local path = if e.at.y == e.start.y then search(e.at, e.start, e.out.w, e.start_in.w, false) else nil
        if path == nil then
            path = search(e.at, e.start, e.out.w, e.start_in.w, true)
        end
        if path == nil then
            core.chat(p, `No way back to the start within {MAX_PIECES} pieces`)
            return
        end
        for i, m in path do
            if not extend(p, e, m[1], m[2]) then
                core.chat(p, `Closed up to piece {i - 1} of {#path}: something is in the way`)
                show(p)
                return
            end
        end
        local names = {}
        for _, m in path do
            table.insert(names, if m[2] then `{m[1]} (other way round)` else m[1])
        end
        core.chat(p, `Circuit closed with {#path} pieces`)
        core.log(`track_core: circuit closed with {#path} pieces: {table.concat(names, ", ")}`)
        core.ui_show(panel_of(p), false, p)
        editing[p] = nil
    end)
end

core.event.on("core:tick", function(_)
    for p, co in closing do
        local ok, err = coroutine.resume(co)
        if not ok then
            core.log(`track_core: closing the circuit failed: {err}`)
        end
        if coroutine.status(co) == "dead" then
            closing[p] = nil
        end
    end
end)

core.event.on("core:ui_click", function(ev)
    local p = ev.player
    if ev.panel ~= panel_of(p) then
        return
    end
    local e = editing[p]
    if ev.id == "close" or ev.id == "core:esc" or e == nil then
        core.ui_show(panel_of(p), false, p)
        return
    end
    if ev.id == "undo" then
        if not take_back(e) then
            core.chat(p, "Nothing put down with the editor to take back")
            return
        end
        show(p)
    elseif ev.id == "close_circuit" then
        if closing[p] == nil then
            close_circuit(p, e)
        end
    elseif ev.id == "pick" then
        -- B, from the panel: an open panel frees the cursor, and with it free
        -- the client tells the mods no key.
        core.event.emit("track_core:pick", { player = p, what = "toggle" })
    else
        local i = tonumber(string.match(ev.id, "^w(%d+)$") or "")
        local way = i and fitting(e)[i]
        if way ~= nil then
            if not extend(p, e, way.name, way.back) then
                core.chat(p, "Another piece of track is in the way of that one")
            end
            show(p)
        end
    end
end)


-- ------------------------------------------------- picking from afar
--
-- B with the editor in hand (track_game's half on the player's machine sends
-- it here as track_core:pick): the body stands where it is, the camera is held
-- from there on the open end, however far, and the piece on trial is put down
-- there for real. A and D take it back and try the next one that fits (and
-- goes down: one in the way is passed over), a click on the grid of every
-- piece that track_game draws instead of the hotbar puts that one on trial
-- ("sel n"), W keeps it and tries
-- the first at the new end, S takes the last kept one back, F closes the
-- circuit, B again leaves -- the piece on trial taken back. Both events are
-- declared here and track_game listens to pick_view: mods load by name when
-- `depends` says nothing, and track_core comes first.
core.event.define("track_core:pick", { fields = { player = "number", what = "string" }, cancellable = false })
core.event.define("track_core:pick_view", { fields = { player = "number", text = "string" }, cancellable = false })

-- Which of the fitting ways is on trial at the open end (0: none could go down).
local picking: { [number]: number } = {}

-- Every piece by its place in PIECES, which is how the grid on the player's
-- machine names them: "list <first> name,name,..." in messages under 512 bytes,
-- sent when picking starts.
local PIECE_NO: { [string]: number } = {}
for i, p in PIECES do
    PIECE_NO[p[1]] = i
end
local function send_list(p: number)
    local first, names, len = 1, {}, 0
    for i, piece in PIECES do
        if len + #piece[1] > 400 then
            core.event.emit("track_core:pick_view", { player = p, text = `list {first} {table.concat(names, ",")}` })
            first, names, len = i, {}, 0
        end
        table.insert(names, piece[1])
        len += #piece[1] + 1
    end
    core.event.emit("track_core:pick_view", { player = p, text = `list {first} {table.concat(names, ",")}` })
end

-- The camera from where the player's eyes are on the start of the piece on
-- trial (the open end when there is none), and what the HUD says.
local function aim(p: number, e: Edit)
    local i = picking[p]
    local at = e.at
    local label = "nothing fits the open end here: S takes the last piece back"
    local list, sel = fitting(e), 0
    if i > 0 then
        local last = e.put[#e.put]
        at = last[4]
        list = fitting({ out = last[5] } :: any)
        local way = list[i]
        sel = PIECE_NO[way.name]
        label = `{i} / {#list}  {way.name}{if way.back then " (other way round)" else ""}`
    end
    -- And which pieces fit there, for the grid to light.
    local fits, seen = {}, {}
    for _, way in list do
        if not seen[way.name] then
            seen[way.name] = true
            table.insert(fits, PIECE_NO[way.name])
        end
    end
    local tx, ty, tz = at.gx * 8 + 4, at.y + 1, at.gz * 8 + 4
    local x, y, z = core.player_pos(p)
    if x == nil then
        return
    end
    y += 1.62
    local dx, dy, dz = tx - x, ty - y, tz - z
    local len = math.max(math.sqrt(dx * dx + dy * dy + dz * dz), 1)
    local yaw, pitch = math.deg(math.atan2(dx, -dz)), math.deg(math.asin(-dy / len))
    core.event.emit("track_core:pick_view", {
        player = p,
        text = string.format("%.2f %.2f %.2f %.2f %.1f %.1f|%s|%d|%s", tx, ty, tz, math.min(len, 40), yaw, pitch,
                             label, sel, table.concat(fits, ",")),
    })
end

-- The first way from i on, stepping by dir, that goes down at the open end.
local function trial(p: number, e: Edit, i: number, dir: number)
    local list = fitting(e)
    for k = 0, #list - 1 do
        local j = (i - 1 + k * dir) % #list + 1
        if extend(p, e, list[j].name, list[j].back) then
            picking[p] = j
            return
        end
    end
    picking[p] = 0
end

-- A piece picked on the grid, by its place in PIECES: put on trial the way it
-- fits, or its other way when it is on trial already and fits both ways.
local function choose(p: number, e: Edit, n: number)
    local piece = PIECES[n]
    if piece == nil then
        return
    end
    local i = picking[p]
    if i > 0 then
        take_back(e)
    end
    local list = fitting(e)
    local now = list[i]
    local start = if now ~= nil and now.name == piece[1] then i else 0
    for k = 1, #list do
        local j = (start + k - 1) % #list + 1
        if list[j].name == piece[1] and extend(p, e, list[j].name, list[j].back) then
            picking[p] = j
            return
        end
    end
    core.chat(p, `{piece[1]} does not fit the open end`)
    if i > 0 then
        trial(p, e, i, 1)
    end
end

local function stop_picking(p: number, e: Edit?)
    if e ~= nil and (picking[p] or 0) > 0 then
        take_back(e)
    end
    picking[p] = nil
    core.event.emit("track_core:pick_view", { player = p, text = "off" })
end

core.event.on("track_core:pick", function(ev)
    local p, what = ev.player, ev.what
    local e = editing[p]
    if picking[p] == nil then
        if what ~= "toggle" then
            return
        end
        if e == nil then
            core.chat(p, "Put a piece down with the editor carried, or right click one with it, first")
            return
        end
        core.ui_show(panel_of(p), false, p)
        send_list(p)
        trial(p, e, 1, 1)
        aim(p, e)
        return
    end
    if e == nil or what == "toggle" then
        stop_picking(p, e)
        return
    end
    local i = picking[p]
    if what == "next" or what == "prev" then
        if i > 0 then
            take_back(e)
        end
        trial(p, e, if what == "next" then i + 1 else i - 1, if what == "next" then 1 else -1)
    elseif what == "put" and i > 0 then
        trial(p, e, 1, 1)
    elseif string.sub(what, 1, 4) == "sel " then
        choose(p, e, tonumber(string.sub(what, 5)) or 0)
    elseif what == "undo" then
        if i > 0 then
            take_back(e)
        end
        if not take_back(e) then
            core.chat(p, "Nothing put down with the editor to take back")
        end
        trial(p, e, 1, 1)
    elseif what == "close" then
        stop_picking(p, e)
        if closing[p] == nil then
            close_circuit(p, e)
        end
        return
    end
    aim(p, e)
end)
