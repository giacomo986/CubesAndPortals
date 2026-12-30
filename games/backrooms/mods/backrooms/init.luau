--!strict
-- backrooms: an endless maze of rooms nobody built, three levels of it stacked
-- in the world's 64 cells of height:
--
--   Level 0      (floor 20)  yellow wallpaper, damp carpet, a hum of tube
--                            lights, some of them dead, some flickering
--   The poolrooms (floor 36) white tiles, pools of every size, lit from
--                            under the water, slides down into them
--   Level 1      (floor 4)   a concrete warehouse, puddles, few lamps
--   The suburb   (ground 65) streets and houses all alike, without end,
--                            empty, under a sky that is not there; only in a
--                            world 96 high (--world-top 96), over the
--                            poolrooms' tallest halls
--
-- Every level is a grid of rooms eight cells across; a wall between two rooms
-- is there or not by a hash of where it is, and a wall that is there always
-- has a doorway in it, so every room can be reached from every other. Runs of
-- four rooms in a row become a corridor three wide, walled along its sides
-- with a door where the grid's walls have theirs (in the poolrooms a flooded
-- channel). Now and then a block of two rooms by two is one tall hall up into
-- the gap over its level: galleries round its walls, one floor over another,
-- parapets along their edges and a flight of stairs up to each. Some rooms go
-- up or down: a stairwell of two flights a turn climbs the sixteen cells to
-- the level above and comes out through its floor; a hole in a floor drops to
-- the level below, into a pool (water ends a fall).
--
-- Rarely -- one chunk column in three, on two of the three levels -- a room
-- holds a lit doorway with a portal in it, and the same room on another level
-- holds the other end: the two share x and z, so where it comes out is where
-- it went in, one level up or down. Its frame is dressed as the level it leads
-- to. Only the pairs near somebody are open (core.portal_open has 16
-- openings, two of them the world's own way back to the sandbox).
--
-- The layout is a function of x and z alone, not of the seed: the backrooms
-- are the same for everybody, and the tick can find a portal without having
-- seen a mapgen stage run (a world loaded from its file runs none).

local AIR = 0
local C = 8          -- a room's side, wall to wall
local REGION = 32    -- one chunk column; at most one portal pair in each
-- The deep backrooms: the same maze in a room of its own (backrooms_deep),
-- more of it the newer levels, and its portals lead somewhere else each time
-- the links shift.
local DEEP = core.room() == "backrooms_deep"
local PORTAL_CHANCE = if DEEP then 500 else 330   -- of 1000 regions
-- The suburb over the poolrooms wants a world 96 high (--world-top 96). A
-- world made 64 high keeps its three levels and the layout it had: no
-- fourth level, no stairs up to it, no portals to it.
local HIGH = core.world_height() >= 96

local function node(name: string, rgb: { number }, light: number?, solid: boolean?): number
    local s = if solid == nil then true else solid
    return core.register_node(`backrooms:{name}`, rgb[1], rgb[2], rgb[3], s, light or 0, "", 0, 0, "stone")
end
local function model(name: string): number
    return core.register_model(`backrooms:{name}`, `{name}.gltf`)
end

-- Level 0.
local WALLPAPER = node("wallpaper", { 196, 178, 96 })
local CARPET    = node("carpet", { 150, 128, 70 })
local CEILING   = node("ceiling", { 206, 198, 160 })
local TUBE      = node("tube", { 250, 248, 220 }, 14)
local TUBE_OFF  = node("tube_off", { 150, 150, 140 })   -- a dead one, and a flicker's dark half
-- The poolrooms.
local TILE      = node("tile", { 232, 236, 238 })
local POOL_TILE = node("pool_tile", { 150, 206, 222 })
local POOL_EDGE = node("pool_edge", { 210, 226, 232 })  -- the coping round a pool
local POOL_LAMP = node("pool_lamp", { 236, 246, 255 }, 15)
local WATER     = node("water", { 90, 170, 210 }, 0, false)
core.node_liquid(WATER, 90)
-- A slide: a chute down a cell, in high at +z and out low at -z (facing 0
-- heads -z), its bed a quarter over the cell where it comes in and where the
-- next one meets it. A fast belt running down (core.node_conveyor 5, 1.25, -1)
-- is a chute the engine rides a body down, sat inside it on the bed's middle
-- line (chute_at, src/core/physics): not solid, or its stepped boxes would
-- have the body walk down stairs over it. Drawn as a chute (slide.gltf,
-- tools/make_backrooms_props.py).
local SLIDE = core.register_node("backrooms:slide", 70, 160, 220, false, 0, "upright", 0, 0, "stone")
core.node_conveyor(SLIDE, 5, 1.25, -1)
core.node_model(SLIDE, model("slide"))
-- A quarter turn of a slide, down a cell like the straight: in through the
-- cell's +x side heading -x (a) or its -x side heading +x (b), out through its
-- front heading -z, at facing 0 (turned like the straight). The engine tells
-- a turn by the slide a cell up that runs into its side, and rides it round a
-- quarter circle about the corner the two sides share.
local function slide_turn(name: string): number
    local id = core.register_node(`backrooms:{name}`, 70, 160, 220, false, 0, "upright", 0, 0, "stone")
    core.node_conveyor(id, 5, 1.25, -1)
    core.node_model(id, model(name))
    return id
end
local TURN_A = slide_turn("slide_turn_a")
local TURN_B = slide_turn("slide_turn_b")
-- A ladder of steel rails, against the +z side of its cell before it is
-- turned (facing 1 puts it against +x, 3 against -x): up a slide's tower,
-- and out of every pool. Drawn as ladder.gltf.
local LADDER = core.register_node("backrooms:ladder", 190, 196, 200, true, 0, "upright", 0, 0, "metal")
core.node_box(LADDER, 0.1, 0, 0.8, 0.9, 1, 1)
core.node_climbable(LADDER)
core.node_model(LADDER, model("ladder"))
-- The same ladder standing in a pool's water: a liquid too, so the cell is
-- water round its rails (the mesher draws a cell's model and its liquid
-- both) and not a hole of air down the pool's side. Its surface is the
-- water's own picture (backrooms_ladder_wet.png, a copy of the water's).
local LADDER_WET = core.register_node("backrooms:ladder_wet", 90, 170, 210, false, 0, "upright", 0, 0, "metal")
core.node_box(LADDER_WET, 0.1, 0, 0.8, 0.9, 1, 1)
core.node_climbable(LADDER_WET)
core.node_model(LADDER_WET, model("ladder"))
core.node_liquid(LADDER_WET, 90)
-- A chest, rare, in a room with nothing else in it: mods/chest's model, and
-- what is in it decided the first time somebody opens it (the compasses').
local CHEST = core.register_node("backrooms:chest", 150, 110, 60, true, 0, "upright")
core.node_model(CHEST, model("chest"))
core.node_box(CHEST, 0.0625, 0.000, 0.0625, 0.9375, 0.625, 0.9375)
core.node_box(CHEST, 0.0625, 0.625, 0.0625, 0.9375, 0.875, 0.9375, "lid")
local CHEST_CHANCE = 25   -- of 1000 rooms with nothing in them
-- Level 1.
local CONCRETE  = node("concrete", { 128, 128, 124 })
local SLAB      = node("slab", { 96, 96, 94 })
local LAMP      = node("lamp", { 255, 214, 150 }, 14)
local LAMP_OFF  = node("lamp_off", { 110, 100, 86 })
local PUDDLE    = node("puddle", { 70, 80, 84 }, 0, false)
core.node_liquid(PUDDLE, 120, 1)
-- The suburb: asphalt, a sidewalk, lawns, the same house over and over.
local ASPHALT   = node("asphalt", { 46, 46, 50 })
local SIDEWALK  = node("sidewalk", { 150, 148, 140 })
local LAWN      = node("lawn", { 70, 96, 52 })
local SOIL      = node("soil", { 92, 70, 50 })
local SIDING    = node("siding", { 206, 200, 178 })
local ROOF      = node("roof", { 96, 52, 44 })
local WINDOW    = node("window", { 22, 26, 34 })
local WOOD      = node("wood_floor", { 140, 104, 64 })
local PATH      = node("path", { 170, 162, 150 })
local STREET_LAMP     = node("street_lamp", { 255, 176, 90 }, 14)
local STREET_LAMP_OFF = node("street_lamp_off", { 90, 80, 70 })
local HOUSE_LAMP      = node("house_lamp", { 255, 214, 150 }, 14)
local WINDOW_LIT      = node("window_lit", { 255, 204, 122 }, 13)   -- of a house with its light on: seen from the street
local function thin(name: string, rgb: { number }, boxes: { { number } }, turn: string?): number
    local id = core.register_node(`backrooms:{name}`, rgb[1], rgb[2], rgb[3], true, 0, turn or "", 0, 0, "wood")
    for _, b in boxes do
        core.node_box(id, b[1], b[2], b[3], b[4], b[5], b[6])
    end
    return id
end
-- Upright: the sides of a lot turn it a quarter (make_suburb). With no turn
-- kind every such set_facing was refused, every fence stood along z, and the
-- server said so some 7500 times a start (2026-12-03).
local FENCE     = thin("fence", { 236, 236, 230 }, { { 0.42, 0, 0, 0.58, 0.9, 1 }, { 0, 0.55, 0.45, 1, 0.7, 0.55 } }, "upright")
local LAMP_POST = thin("lamp_post", { 60, 62, 66 }, { { 0.4, 0, 0.4, 0.6, 1, 0.6 } })
local MAILBOX   = thin("mailbox", { 70, 70, 80 }, { { 0.45, 0, 0.45, 0.55, 0.8, 0.55 }, { 0.3, 0.8, 0.25, 0.7, 1, 0.75 } })

-- A portal's doorway: dark, its lintel lit.
local FRAME     = node("frame", { 44, 40, 36 })
local GLOW      = node("glow", { 255, 250, 230 }, 9)
-- The hotel (Level 0's place, in some districts): red carpet, cream damask,
-- one warm lamp a room, and corridors lined with doors that do not open.
local HOTEL_CARPET = node("hotel_carpet", { 132, 34, 44 })
local HOTEL_WALL   = node("hotel_wall", { 214, 196, 158 })
local HOTEL_CEIL   = node("hotel_ceiling", { 232, 224, 204 })
local SCONCE       = node("sconce", { 255, 206, 140 }, 13)
local SCONCE_OFF   = node("sconce_off", { 120, 100, 80 })
local HOTEL_DOOR   = node("hotel_door", { 92, 58, 34 })
-- The party (Level 1's place, in some districts): pink walls, a floor of
-- confetti, pink lights, balloons under the ceiling and cakes nobody ate.
local PARTY_WALL   = node("party_wall", { 232, 150, 190 })
local PARTY_FLOOR  = node("party_floor", { 96, 74, 150 })
local PARTY_CEIL   = node("party_ceiling", { 244, 232, 248 })
local PARTY_LAMP   = node("party_lamp", { 255, 190, 240 }, 14)
local PARTY_LAMP_OFF = node("party_lamp_off", { 120, 90, 110 })   -- a Smiler's (below)
local BALLOONS = { node("balloon_red", { 220, 40, 50 }, 0, false), node("balloon_yellow", { 240, 210, 40 }, 0, false),
                   node("balloon_blue", { 50, 110, 230 }, 0, false) }
-- Drawn as balloons with their strings hanging (tools/make_backrooms_props.py).
for i, colour in { "red", "yellow", "blue" } do
    core.node_model(BALLOONS[i], model(`balloon_{colour}`))
end
local CAKE = node("cake", { 245, 225, 230 })

-- A stair: half a cell, and the back half of the cell over it; it climbs
-- towards +z (facing 0), +x (1), -z (2) or -x (3). A body walks up it half a
-- cell at a time. One for each level, in its floor: carpeted, tiled, bare.
local function stair(name: string, rgb: { number }): number
    local id = core.register_node(`backrooms:{name}`, rgb[1], rgb[2], rgb[3], true, 0, "upright", 0, 0, "stone")
    core.node_box(id, 0, 0, 0, 1, 0.5, 1)
    core.node_box(id, 0, 0.5, 0.5, 1, 1, 1)
    return id
end
local STAIR_CARPET   = stair("stair_carpet", { 150, 128, 70 })
local STAIR_TILE     = stair("stair_tile", { 232, 236, 238 })
local STAIR_CONCRETE = stair("stair_concrete", { 120, 120, 116 })
local STAIR_HOTEL    = stair("stair_hotel", { 132, 34, 44 })
local STAIR_PARTY    = stair("stair_party", { 96, 74, 150 })

-- Loaded in a player's workshop too (mods/workshop, games/workshop/mods), for
-- its blocks alone: the maze, its creatures and the rest of the world are
-- left out there.
if string.sub(core.room(), 1, 9) == "workshop-" then
    return
end

-- What each level is made of. F is the first cell of air over its floor, h how
-- many cells of air up to its ceiling, `tall` the ceiling of its halls (up
-- into the gap over it); `wall`, `corr` and `hall` are how many in a thousand
-- walls are there, rows are corridors and blocks are halls.
type Level = {
    name: string, F: number, h: number, tall: number, floor: number, wall_block: number, ceil: number,
    wall: number, corr: number, hall: number, lamp: number, lamp_off: number?, lamps: { { number } },
    dark: number, stair: number,
}
local LEVELS: { Level } = {
    { name = "Level 0", F = 21, h = 5, tall = 33, floor = CARPET, wall_block = WALLPAPER, ceil = CEILING,
      wall = 760, corr = 220, hall = 90, lamp = TUBE, lamp_off = TUBE_OFF,
      lamps = { { 2, 3 }, { 2, 4 }, { 6, 3 }, { 6, 4 } }, dark = 160, stair = STAIR_CARPET },
    { name = "The poolrooms", F = 37, h = 9, tall = 62, floor = TILE, wall_block = TILE, ceil = TILE,
      wall = 360, corr = 110, hall = 120, lamp = POOL_LAMP,
      lamps = { { 2, 2 }, { 6, 2 }, { 2, 6 }, { 6, 6 }, { 4, 4 } }, dark = 0, stair = STAIR_TILE },
    { name = "Level 1", F = 5, h = 6, tall = 19, floor = SLAB, wall_block = CONCRETE, ceil = CONCRETE,
      wall = 420, corr = 300, hall = 90, lamp = LAMP, lamp_off = LAMP_OFF,
      lamps = { { 4, 4 }, { 4, 5 } }, dark = 250, stair = STAIR_CONCRETE },
}
local PAIRS = if HIGH then { { 1, 2 }, { 1, 3 }, { 2, 3 }, { 2, 4 }, { 1, 4 } } else { { 1, 2 }, { 1, 3 }, { 2, 3 } }

-- The newer levels, each in the place of one of the three, district by
-- district: a district is 128 cells a side and is either. Their floors are
-- the level's they stand for, so stairs, holes and portals meet them the same.
local HOTEL: Level = { name = "The hotel", F = 21, h = 5, tall = 33, floor = HOTEL_CARPET, wall_block = HOTEL_WALL,
    ceil = HOTEL_CEIL, wall = 900, corr = 520, hall = 40, lamp = SCONCE, lamp_off = SCONCE_OFF,
    lamps = { { 4, 4 } }, dark = 80, stair = STAIR_HOTEL }
local PARTY: Level = { name = "The party", F = 5, h = 6, tall = 19, floor = PARTY_FLOOR, wall_block = PARTY_WALL,
    ceil = PARTY_CEIL, wall = 380, corr = 150, hall = 140, lamp = PARTY_LAMP, lamp_off = PARTY_LAMP_OFF,
    lamps = { { 2, 2 }, { 6, 6 }, { 2, 6 }, { 6, 2 } }, dark = 0, stair = STAIR_PARTY }
local ALT: { [number]: Level } = { [1] = HOTEL, [3] = PARTY }
-- The fourth level, over the poolrooms: not rooms but streets (make_suburb
-- below). Its rooms' grid is still there for what goes up and down, and for
-- the portals: a stairwell from the poolrooms comes up through the ground, a
-- hole drops into a pool under it.
local SUBURB: Level = { name = "The endless suburb", F = 66, h = 10, tall = 95, floor = LAWN, wall_block = SIDING,
    ceil = AIR, wall = 0, corr = 0, hall = 0, lamp = STREET_LAMP, lamp_off = nil, lamps = {}, dark = 0,
    stair = STAIR_CONCRETE }
if HIGH then
    table.insert(LEVELS, SUBURB)
end
local DISTRICT = 128

-- The level a body's feet are in, by height.
local function level_at(y: number): number
    return if HIGH and y >= 63 then 4 elseif y >= 33 then 2 elseif y >= 17 then 1 else 3
end

-- mods/ore's hash: exact in a double, a function of its arguments alone.
local function mul32(a: number, b: number): number
    local hi = math.floor(a / 65536)
    local lo = a % 65536
    return ((hi * b) % 65536 * 65536 + lo * b) % 4294967296
end
local function hash(x: number, z: number, salt: number): number
    local h = mul32(x + 0x9E3779B9, 374761393)
    h = bit32.bxor(h, mul32(z + 0x85EBCA6B, 668265263))
    h = bit32.bxor(h, mul32(salt % 4294967296, 2246822519))
    h = bit32.bxor(h, bit32.rshift(h, 13))
    return mul32(h, 1274126177)
end

-- What level L is made of at (x, z). The districts round the way in and the
-- exit (and the survival sites, far out at x 8192) are always the old ones;
-- elsewhere three in ten are the newer level, in the deep backrooms two in
-- three.
local function theme(L: number, x: number, z: number): Level
    local alt = ALT[L]
    if alt == nil then
        return LEVELS[L]
    end
    local dx, dz = x // DISTRICT, z // DISTRICT
    if (dx >= -1 and dx <= 0 and dz >= -1 and dz <= 0) or (not DEEP and x >= 8000) then
        return LEVELS[L]
    end
    return if hash(dx, dz, L * 977 + 3) % 1000 < (if DEEP then 650 else 300) then alt else LEVELS[L]
end

-- Rooms that stay plain rooms: the way in, and (not in the deep backrooms
-- themselves) the room with the door to them, room (-6, 5) of Level 0.
local DEEP_DOOR = { cx = -6, cz = 5 }
local function special(cx: number, cz: number): boolean
    return (cx == 0 and cz == 0) or (not DEEP and cx == DEEP_DOOR.cx and cz == DEEP_DOOR.cz)
end

-- The portal pair of a region, or nil: the room it is in and its two levels.
-- Never in the room at the origin, where the way back to the sandbox is.
type Site = { cx: number, cz: number, a: number, b: number, x: number, z: number }
local function site(rx: number, rz: number): Site?
    local h = hash(rx, rz, 4099)
    if h % 1000 >= PORTAL_CHANCE then
        return nil
    end
    local per = REGION // C
    local cx = rx * per + bit32.rshift(h, 10) % per
    local cz = rz * per + bit32.rshift(h, 14) % per
    if special(cx, cz) then
        return nil
    end
    local pair = PAIRS[bit32.rshift(h, 18) % #PAIRS + 1]
    -- The hole is the room's cell (4, 3), facing +z; the portal's plane four
    -- tenths into it from its front.
    return { cx = cx, cz = cz, a = pair[1], b = pair[2], x = cx * C + 4.5, z = cz * C + 3.6 }
end

-- A room of the portal pair's, on every level.
local function site_room(cx: number, cz: number): boolean
    local s = site((cx * C) // REGION, (cz * C) // REGION)
    return s ~= nil and s.cx == cx and s.cz == cz
end

-- What joins a room to the level above or below it, the same room on every
-- level: "" for nothing, or one of VERTICAL's.
type Vertical = { stairs: boolean, lo: number, hi: number }
local VERTICAL: { [string]: Vertical } = {
    stairs_1 = { stairs = true, lo = 3, hi = 1 },    -- Level 1 up to Level 0
    stairs_0 = { stairs = true, lo = 1, hi = 2 },    -- Level 0 up to the poolrooms
    hole_0   = { stairs = false, lo = 3, hi = 1 },   -- Level 0 down to Level 1
    hole_p   = { stairs = false, lo = 1, hi = 2 },   -- the poolrooms down to Level 0
    stairs_p = { stairs = true, lo = 2, hi = 4 },    -- the poolrooms up to the suburb
    hole_s   = { stairs = false, lo = 2, hi = 4 },   -- the suburb down to the poolrooms
}
local function vertical(cx: number, cz: number): string
    if special(cx, cz) or site_room(cx, cz) then
        return ""
    end
    local r = hash(cx, cz, 7717) % 1000
    return if r < 22 then "stairs_1" elseif r < 44 then "stairs_0" elseif r < 64 then "hole_0"
        elseif r < 84 then "hole_p" elseif HIGH and r < 100 then "stairs_p" elseif HIGH and r < 114 then "hole_s"
        else ""
end

-- Whether a room is one of a hall's four: blocks of two by two from an even
-- room, none of them the origin's, a portal's or one going up or down (their
-- shafts are in the gap the hall takes).
local function hall(L: number, cx: number, cz: number): boolean
    local bx, bz = cx - cx % 2, cz - cz % 2
    if hash(bx, bz, L * 211 + 9) % 1000 >= theme(L, bx * C, bz * C).hall then
        return false
    end
    for dz = 0, 1 do
        for dx = 0, 1 do
            local x, z = bx + dx, bz + dz
            if special(x, z) or site_room(x, z) or vertical(x, z) ~= "" then
                return false
            end
        end
    end
    return true
end

-- A room in a corridor: "x" runs along x, in runs of four rooms; "z" along z;
-- "" a room. Never a room that goes up or down, a hall's, a portal's or the
-- origin's.
local function kind(L: number, cx: number, cz: number): string
    if special(cx, cz) or vertical(cx, cz) ~= "" or site_room(cx, cz) or hall(L, cx, cz) then
        return ""
    end
    local corr = theme(L, cx * C, cz * C).corr
    if hash(cx // 4, cz, L * 13 + 1) % 1000 < corr then
        return "x"
    elseif hash(cx, cz // 4, L * 17 + 3) % 1000 < corr then
        return "z"
    end
    return ""
end

-- A wall between two rooms: there or not, and its doorway, cells g0..g1 along
-- it. `across` 0 is a wall along z at x = cx * C, between rooms cx - 1 and
-- cx; 1 one along x at z = cz * C, between cz - 1 and cz. Where a corridor
-- runs through it, it is there, and the corridor is its doorway; inside a
-- hall it is not there.
local function wall(L: number, cx: number, cz: number, across: number): (boolean, number, number)
    if (if across == 0 then cx else cz) % 2 == 1 and hall(L, cx, cz) then
        return false, 0, 0
    end
    local along = if across == 0 then "x" else "z"
    local before = if across == 0 then kind(L, cx - 1, cz) else kind(L, cx, cz - 1)
    if before == along or kind(L, cx, cz) == along then
        return true, 3, 5
    end
    local h = hash(cx * 2 + across, cz, L * 7919)
    local d = 1 + bit32.rshift(h, 10) % 5
    return h % 1000 < theme(L, cx * C, cz * C).wall, d, d + 1
end

-- What stands in a room, by a hash of it: "pool", "lap", "big", "slide",
-- "pillar", "puddle", "balloons", "cake", or "".
local function feature(L: number, cx: number, cz: number): string
    local r = hash(cx, cz, L * 104729 + 17) % 1000
    local t = theme(L, cx * C, cz * C)
    if t == PARTY then
        return if r < 450 then "balloons" elseif r < 560 then "cake" else ""
    elseif t == HOTEL then
        return if r < 60 then "pillar" else ""
    end
    if L == 2 then
        return if r < 120 then "slide" elseif r < 300 then "pool" elseif r < 380 then "lap"
            elseif r < 440 then "big" else ""
    elseif L == 1 then
        return if r < 90 then "pillar" else ""
    end
    return if r < 260 then "puddle" elseif r < 360 then "pillar" else ""
end

-- A doorway with a portal in it, standing in a room: the hole one cell wide
-- and two tall at (hx, F, hz), a back behind it and a frame round it, dressed
-- as level `to` there (or as `dress`). along_x: the opening runs along x and
-- faces +z; otherwise it runs along z and faces +x.
local function doorway(F: number, hx: number, hz: number, along_x: boolean, to: number, dress: number?)
    local dress = dress or theme(to, hx, hz).wall_block
    local function put(u: number, v: number, w: number, b: number)
        if along_x then
            core.set_block(hx + u, F + v, hz + w, b)
        else
            core.set_block(hx + w, F + v, hz + u, b)
        end
    end
    for v = 0, 3 do
        for u = -1, 1 do
            put(u, v, -1, FRAME)
            put(u, v, 0, if v == 3 then GLOW elseif u == 0 and v < 2 then AIR else dress)
        end
        put(-2, v, 0, FRAME)
        put(2, v, 0, FRAME)
    end
    for w = 1, 4 do
        for u = -1, 1 do
            for v = 0, 2 do
                put(u, v, w, AIR)
            end
        end
    end
end

local function turned(x: number, y: number, z: number, b: number, facing: number)
    core.set_block(x, y, z, b)
    core.set_facing(x, y, z, facing)
end

-- Which way each facing of an upright block heads (core.node_conveyor's):
-- 0 -z, 1 -x, 2 +z, 3 +x. A turn of k quarters adds k to the facing.
local HEAD: { [number]: { number } } = { [0] = { 0, -1 }, [1] = { -1, 0 }, [2] = { 0, 1 }, [3] = { 1, 0 } }

-- A slide laid from (x, y, z) down one cell for every heading in `heads`: a
-- straight piece where the heading is the one before, a quarter turn where it
-- changes (turn a comes in heading one more than it leaves, b one less).
-- Returns the cell after the last, where a body is thrown: its pool's.
local function lay(x: number, y: number, z: number, heads: { number }): (number, number, number)
    local prev = heads[1]
    for _, f in heads do
        local b = if f == prev then SLIDE elseif prev == (f + 1) % 4 then TURN_A else TURN_B
        turned(x, y, z, b, f)
        x += HEAD[f][1]
        z += HEAD[f][2]
        y -= 1
        prev = f
    end
    return x, y, z
end

-- A pool `depth` deep in level L's floor, x1..x2 by z1..z2: shelled round and
-- under, a ladder out of its -x end. In the poolrooms its shell is blue tile
-- with lights in it under the water, and coping round its edge.
local function pool(L: number, x1: number, z1: number, x2: number, z2: number, depth: number)
    local lv = theme(L, x1, z1)
    local F = lv.F
    local shell = if L == 2 then POOL_TILE else lv.wall_block
    core.replace_nodes(x1 - 1, F - 1 - depth, z1 - 1, x2 + 1, F - 2, z2 + 1, AIR, shell)
    core.replace_nodes(x1, F - depth, z1, x2, F - 2, z2, shell, WATER)
    core.replace_nodes(x1, F - 1, z1, x2, F - 1, z2, lv.floor, WATER)
    if L == 2 then
        for _, s in { { x1 - 1, z1 - 1, x2 + 1, z1 - 1 }, { x1 - 1, z2 + 1, x2 + 1, z2 + 1 },
                      { x1 - 1, z1, x1 - 1, z2 }, { x2 + 1, z1, x2 + 1, z2 } } do
            core.replace_nodes(s[1], F - 1, s[2], s[3], F - 1, s[4], lv.floor, POOL_EDGE)
        end
        for x = x1 + 1, x2 - 1, 3 do
            for _, z in { z1 - 1, z2 + 1 } do
                if core.get_block(x, F - 2, z) == POOL_TILE then
                    core.set_block(x, F - 2, z, POOL_LAMP)
                end
            end
        end
    end
    local zl = (z1 + z2) // 2
    for y = F - depth, F do
        turned(x1, y, zl, if y < F then LADDER_WET else LADDER, 3)
    end
end

-- The pools laid before the wet ladder (2026-11-28) have dry ones in their
-- water, a hole down the side: one with water beside it is put right as its
-- chunk loads, turned as it was.
core.register_lbm("backrooms:wet_ladders", { "backrooms:ladder" }, function(cell)
    local x, y, z = cell.x, cell.y, cell.z
    if core.get_block(x + 1, y, z) == WATER or core.get_block(x - 1, y, z) == WATER
        or core.get_block(x, y, z + 1) == WATER or core.get_block(x, y, z - 1) == WATER then
        turned(x, y, z, LADDER_WET, core.get_facing(x, y, z))
    end
end)

-- And stairwells up to the suburb made before their way out was cut through
-- the soil (2026-11-28): the soil over a stair taken away as its chunk loads.
core.register_lbm("backrooms:open_suburb_stairs", { "backrooms:stair_tile" }, function(cell)
    for dy = 1, 2 do
        if core.get_block(cell.x, cell.y + dy, cell.z) == SOIL then
            core.set_block(cell.x, cell.y + dy, cell.z, AIR)
        end
    end
end)

-- A flight of the level's stairs along +x, from the floor a body stands on at
-- y over (x, z) up `rise` cells: the first step at x + 1.
local function flight(L: number, x: number, y: number, z: number, rise: number)
    for k = 1, rise do
        turned(x + k, y + k - 1, z, theme(L, x, z).stair, 1)
    end
end

-- One level over one column.
local function make(L: number, ctx: any, here: Site?)
    local lv = theme(L, ctx.min_x, ctx.min_z)
    local F, h = lv.F, lv.h
    core.replace_nodes(ctx.min_x, F - 1, ctx.min_z, ctx.max_x, F - 1, ctx.max_z, AIR, lv.floor)
    core.replace_nodes(ctx.min_x, F + h, ctx.min_z, ctx.max_x, F + h, ctx.max_z, AIR, lv.ceil)
    local top = F + h - 1
    for cz = ctx.min_z // C, ctx.max_z // C do
        for cx = ctx.min_x // C, ctx.max_x // C do
            local x0, z0 = cx * C, cz * C
            local in_hall = hall(L, cx, cz)
            -- The corner post and the two walls on this room's low sides.
            if not (in_hall and cx % 2 == 1 and cz % 2 == 1) then
                core.replace_nodes(x0, F, z0, x0, top, z0, AIR, lv.wall_block)
            end
            local on, g0, g1 = wall(L, cx, cz, 0)
            if on then
                for k = 1, C - 1 do
                    if k < g0 or k > g1 then
                        core.replace_nodes(x0, F, z0 + k, x0, top, z0 + k, AIR, lv.wall_block)
                    end
                end
            end
            on, g0, g1 = wall(L, cx, cz, 1)
            if on then
                for k = 1, C - 1 do
                    if k < g0 or k > g1 then
                        core.replace_nodes(x0 + k, F, z0, x0 + k, top, z0, AIR, lv.wall_block)
                    end
                end
            end
            -- A hall's walls on its high sides are on this room's low lines,
            -- and may be in this column and not in the hall's: up to its
            -- ceiling from here (a stage writes only its own column).
            if not in_hall then
                if hall(L, cx - 1, cz) then
                    core.replace_nodes(x0, F + h, z0, x0, lv.tall, z0 + C, AIR, lv.wall_block)
                    core.replace_nodes(x0, F + h, z0, x0, F + h, z0 + C, lv.ceil, lv.wall_block)
                end
                if hall(L, cx, cz - 1) then
                    core.replace_nodes(x0, F + h, z0, x0 + C, lv.tall, z0, AIR, lv.wall_block)
                    core.replace_nodes(x0, F + h, z0, x0 + C, F + h, z0, lv.ceil, lv.wall_block)
                end
            end
            -- A corridor: its two sides filled, a door through each where
            -- the grid's wall on that side has its doorway, a light in the
            -- middle; in the poolrooms the floor between is water.
            local k = kind(L, cx, cz)
            if k ~= "" then
                local function box(a0: number, a1: number, b0: number, b1: number, from: number, to: number)
                    if k == "x" then
                        core.replace_nodes(x0 + a0, F, z0 + b0, x0 + a1, top, z0 + b1, from, to)
                    else
                        core.replace_nodes(x0 + b0, F, z0 + a0, x0 + b1, top, z0 + a1, from, to)
                    end
                end
                box(1, 7, 1, 2, AIR, lv.wall_block)
                box(1, 7, 6, 7, AIR, lv.wall_block)
                local across = if k == "x" then 1 else 0
                local _, a0, a1 = wall(L, cx, cz, across)
                box(a0, a1, 1, 2, lv.wall_block, AIR)
                _, a0, a1 = wall(L, if k == "x" then cx else cx + 1, if k == "x" then cz + 1 else cz, across)
                box(a0, a1, 6, 7, lv.wall_block, AIR)
                core.set_block(x0 + 4, F + h, z0 + 4, lv.lamp)
                -- The hotel's: a door on each side, twice, shut for good.
                if lv == HOTEL then
                    for _, a in { 2, 5 } do
                        for _, b in { 2, 6 } do
                            local x = if k == "x" then x0 + a else x0 + b
                            local z = if k == "x" then z0 + b else z0 + a
                            core.replace_nodes(x, F, z, x, F + 1, z, lv.wall_block, HOTEL_DOOR)
                        end
                    end
                end
                if L == 2 then
                    if k == "x" then
                        pool(L, x0 + 1, z0 + 3, x0 + 7, z0 + 5, 2)
                    else
                        pool(L, x0 + 3, z0 + 1, x0 + 5, z0 + 7, 2)
                    end
                end
            end
            -- The lights; a dead room's tubes are there and dark.
            if not in_hall then
                local lit = hash(cx, cz, L * 31 + 5) % 1000 >= lv.dark
                local b = if lit then lv.lamp else lv.lamp_off
                if b then
                    for _, at in lv.lamps do
                        core.set_block(x0 + at[1], F + h, z0 + at[2], b)
                    end
                end
            end
            local portal = here ~= nil and here.cx == cx and here.cz == cz and (here.a == L or here.b == L)
            local what = if portal or k ~= "" or in_hall or vertical(cx, cz) ~= "" or special(cx, cz)
                then "" else feature(L, cx, cz)
            if what == "pillar" then
                core.replace_nodes(x0 + 3, F, z0 + 3, x0 + 4, top, z0 + 4, AIR, lv.wall_block)
            elseif what == "balloons" then
                local r = hash(cx, cz, 67)
                for n = 0, 2 + r % 4 do
                    local q = hash(cx * 7 + n, cz, 71)
                    local bx, bz = x0 + 1 + q % 7, z0 + 1 + bit32.rshift(q, 4) % 7
                    core.set_block(bx, top - bit32.rshift(q, 8) % 2, bz, BALLOONS[bit32.rshift(q, 12) % 3 + 1])
                end
            elseif what == "cake" then
                core.replace_nodes(x0 + 3, F, z0 + 4, x0 + 5, F, z0 + 4, AIR, lv.wall_block)
                core.set_block(x0 + 4, F + 1, z0 + 4, CAKE)
            elseif what == "puddle" then
                local r = hash(cx, cz, 61)
                local px, pz = x0 + 2 + r % 3, z0 + 2 + bit32.rshift(r, 4) % 3
                core.replace_nodes(px, F, pz, px + 2, F, pz + 1, AIR, PUDDLE)
            elseif what == "pool" then
                pool(L, x0 + 2, z0 + 2, x0 + 6, z0 + 6, 2)
            elseif what == "big" then
                pool(L, x0 + 1, z0 + 1, x0 + 7, z0 + 7, 3)
            elseif what == "lap" then
                -- A lane the length of the room, deep at one end.
                if hash(cx, cz, 97) % 2 == 0 then
                    pool(L, x0 + 1, z0 + 3, x0 + 7, z0 + 5, 3)
                else
                    pool(L, x0 + 3, z0 + 1, x0 + 5, z0 + 7, 3)
                end
            elseif what == "slide" then
                -- A tower with a ladder up its side and a slide off it into a
                -- pool: straight down the room to a pool across its low end,
                -- or turning a corner to one along its west side.
                if hash(cx, cz, 389) % 2 == 0 then
                    pool(L, x0 + 1, z0 + 1, x0 + 7, z0 + 2, 3)
                    core.replace_nodes(x0 + 4, F, z0 + 7, x0 + 4, F + 3, z0 + 7, AIR, POOL_TILE)
                    for y = F, F + 4 do
                        turned(x0 + 3, y, z0 + 7, LADDER, 1)
                    end
                    lay(x0 + 4, F + 3, z0 + 6, { 0, 0, 0, 0 })
                else
                    pool(L, x0 + 1, z0 + 2, x0 + 3, z0 + 7, 3)
                    core.replace_nodes(x0 + 6, F, z0 + 7, x0 + 6, F + 3, z0 + 7, AIR, POOL_TILE)
                    for y = F, F + 4 do
                        turned(x0 + 7, y, z0 + 7, LADDER, 3)
                    end
                    lay(x0 + 6, F + 3, z0 + 6, { 0, 1, 1, 1 })
                end
            end
            if what == "" and not portal and k == "" and not in_hall and vertical(cx, cz) == ""
                and not special(cx, cz) and hash(cx, cz, L * 613 + 29) % 1000 < CHEST_CHANCE then
                turned(x0 + 6, F, z0 + 6, CHEST, hash(cx, cz, L * 613 + 31) % 4)
            end
            if portal and here then
                doorway(F, x0 + 4, z0 + 3, true, if here.a == L then here.b else here.a)
            end
        end
    end
end

-- A hall: the block of two rooms by two from (bx, bz), up to the level's
-- `tall` ceiling. Galleries three wide round its walls, one floor over
-- another, a parapet along their inner edge; a flight of stairs up to each
-- from the one below (along +x, by the south gallery for the first, by the
-- north for the next); lamps in the ceiling and in the galleries' floors,
-- which light both ways. In the poolrooms, a pool in the middle.
local function build_hall(L: number, bx: number, bz: number)
    local lv = theme(L, bx * C, bz * C)
    local F, h, top = lv.F, lv.h, lv.tall
    local x0, z0 = bx * C, bz * C
    local X1, Z1 = x0 + 2 * C, z0 + 2 * C
    -- The rooms' ceiling and lamps out; the outer walls up to the new one.
    for x = x0 + 1, X1 - 1 do
        for z = z0 + 1, Z1 - 1 do
            core.set_block(x, F + h, z, AIR)
        end
    end
    for _, ln in { { x0, z0, X1, z0 }, { x0, Z1, X1, Z1 }, { x0, z0, x0, Z1 }, { X1, z0, X1, Z1 } } do
        core.replace_nodes(ln[1], F + h, ln[2], ln[3], F + h, ln[4], lv.ceil, lv.wall_block)
        core.replace_nodes(ln[1], F + h, ln[2], ln[3], top - 1, ln[4], AIR, lv.wall_block)
    end
    core.replace_nodes(x0, top, z0, X1, top, Z1, AIR, lv.ceil)
    for _, a in { 4, 8, 12 } do
        for _, b in { 4, 8, 12 } do
            core.set_block(x0 + a, top, z0 + b, lv.lamp)
        end
    end
    -- The galleries, and what leaves a gap in their parapets.
    local floors: { number } = {}
    local y = F + h
    while y + 4 <= top do
        table.insert(floors, y)
        y += h + 1
    end
    local function gallery(u: number, v: number): boolean
        return u <= 3 or u >= 13 or v <= 3 or v >= 13
    end
    for j, fy in floors do
        local gap: { [number]: boolean } = {}
        local function open(u: number, v: number)
            gap[u * 32 + v] = true
        end
        -- Where this floor's flight comes up, and where the next one leaves.
        local last = 3 + h + 1
        local lane = if j % 2 == 1 then 4 else 12
        for u = last - 1, math.min(last, 13) do
            open(u, if lane == 4 then 3 else 13)
            open(u, lane)
        end
        open(3, if lane == 4 then 12 else 4)
        if L == 2 and j == 1 then
            open(13, 11)   -- onto the slide's platform
        end
        for u = 1, 15 do
            for v = 1, 15 do
                if gallery(u, v) then
                    core.set_block(x0 + u, fy, z0 + v, lv.floor)
                    local edge = (u == 3 or u == 13) and v >= 3 and v <= 13
                        or (v == 3 or v == 13) and u >= 3 and u <= 13
                    if edge and not gap[u * 32 + v] then
                        core.set_block(x0 + u, fy + 1, z0 + v, lv.wall_block)
                    end
                end
            end
        end
        for _, at in { { 2, 2 }, { 2, 8 }, { 2, 14 }, { 14, 2 }, { 14, 8 }, { 14, 14 }, { 8, 2 }, { 8, 14 } } do
            core.set_block(x0 + at[1], fy, z0 + at[2], lv.lamp)
        end
        -- The flight up to it: from the ground for the first, from the
        -- gallery under it for the rest, starting at the west one.
        local from = if j == 1 then F else floors[j - 1] + 1
        flight(L, x0 + 3, from, z0 + lane, fy + 1 - from)
    end
    if L == 2 then
        -- A pool in the middle, and a slide into it off the first gallery:
        -- from a platform by the east one, down the east side, round the
        -- south-east corner, along the south side and round into the pool,
        -- ten cells for the gallery's ten.
        pool(L, x0 + 6, z0 + 6, x0 + 10, z0 + 10, 2)
        local fy = floors[1]
        core.set_block(x0 + 12, fy, z0 + 11, lv.floor)
        lay(x0 + 12, fy, z0 + 10, { 0, 0, 0, 0, 0, 1, 1, 1, 1, 2 })
    end
end

-- The houses with a light on: Pepe and Bruno are in one (mods/miccia).
local function light_on(bx: number, bz: number, lu: number, lv: number): boolean
    return hash(bx * 2 + lu, bz * 2 + lv, 4447) % 15 == 0
end
-- Where Pepe and Bruno (mods/miccia) are in the Backrooms: in a house of the
-- endless suburb with its light on, one in fifteen (make_suburb), for whoever
-- comes near it. This only says which house; whether they are there, and what
-- they say, is mods/miccia's, and without it nothing happens.
-- Here and not in a file of its own: a mod's second file takes Luau's shortcuts for math and bit32
-- away from all of it, and the ground went over the interrupt budget.
if HIGH then
    local ABOUT = 44          -- nodes from the house
    -- The cell of a lot's house `f` back from its street and `b` across it, and which way the street is.
    local function cell(bx: number, bz: number, lu: number, lv: number, f: number, b: number): (number, number, number)
        local u, v = if lu == 0 then 6 + f else 31 - f, (if lv == 0 then 6 else 19) + b
        return bx * 32 + u, bz * 32 + v, if lu == 0 then -1 else 1
    end
    local function each(px: number, pz: number, far: number, fn: (number, number, number, number) -> ())
        local bx, bz = math.floor(px / 32), math.floor(pz / 32)
        for x = bx - far, bx + far do
            for z = bz - far, bz + far do
                for lu = 0, 1 do
                    for lv = 0, 1 do if light_on(x, z, lu, lv) then fn(x, z, lu, lv) end end
                end
            end
        end
    end
    -- Its light on, a way in, and nothing come up through it (a stairwell, a portal).
    local function whole(bx: number, bz: number, lu: number, lv: number): boolean
        local lx, lz = cell(bx, bz, lu, lv, 6, 6)
        if core.get_block(lx, SUBURB.F + 3, lz) ~= HOUSE_LAMP then return false end
        for f = 2, 8 do
            local x, z = cell(bx, bz, lu, lv, f, 6)
            if f ~= 7 and core.get_block(x, SUBURB.F, z) ~= 0 or not core.node_solid(core.get_block(x, SUBURB.F - 1, z)) then return false end
        end
        return true
    end

    local wait = 1.0
    core.event.on("core:tick", function(ev)
        wait -= ev.dt
        if wait > 0 then return end
        wait = 1
        for _, p in core.players() do
            local px, py, pz = core.player_pos(p)
            if px == nil or py < SUBURB.F - 2 then continue end
            local best, hx, hz, hd = ABOUT, 0, 0, 0
            each(px, pz, 2, function(bx, bz, lu, lv)
                local x, z, d = cell(bx, bz, lu, lv, 7, 6)
                local far = math.sqrt((x + 0.5 - px) ^ 2 + (z + 0.5 - pz) ^ 2)
                if far < best and whole(bx, bz, lu, lv) then best, hx, hz, hd = far, x, z, d end
            end)
            if best < ABOUT then
                pcall(core.event.emit, "miccia:stage", { player = p, x = hx + 0.5, y = SUBURB.F, z = hz + 0.5, dx = hd, dz = 0, far = false })
            end
        end
    end)
    -- An admin asks for one (/miccia here): in the street in front of the nearest.
    core.event.on("core:world_ready", function()
        pcall(function()
            core.event.on("miccia:where", function(ev)
                local px, _, pz = core.player_pos(ev.player)
                if px == nil then return end
                local best, bx, bz, bd = math.huge, 0, 0, 0
                each(px, pz, 5, function(x, z, lu, lv)
                    local cx, cz, d = cell(x, z, lu, lv, -5, 6)
                    local far = math.sqrt((cx - px) ^ 2 + (cz - pz) ^ 2)
                    if far < best then best, bx, bz, bd = far, cx, cz, d end
                end)
                if best < math.huge then
                    core.player_place(ev.player, bx + 0.5, SUBURB.F, bz + 0.5, -bd, 0, 0)
                else
                    core.chat(ev.player, "No house with its light on near here.")
                end
            end)
        end)
    end)
end

-- The suburb over one column: a block of 32 by 32, streets four wide round
-- it with a sidewalk either side, and four lots in it, each the same house
-- facing its street (the two west lots west, the two east ones east): a lawn,
-- a path to the door, a mailbox, a picket fence round the back and sides,
-- one storey of pale siding with dark windows and a doorway with no door, a
-- stepped roof. Lamp posts along the sidewalks, one in five dead; a light on
-- in one house in fifteen, the rest dark and empty.
local function make_suburb(ctx: any, here: Site?)
    local F = SUBURB.F
    core.replace_nodes(ctx.min_x, F - 2, ctx.min_z, ctx.max_x, F - 2, ctx.max_z, AIR, SOIL)
    for x = ctx.min_x, ctx.max_x do
        for z = ctx.min_z, ctx.max_z do
            local u, v = x % 32, z % 32
            local road_u, road_v = u >= 1 and u <= 4, v >= 1 and v <= 4
            local walk_u, walk_v = u == 0 or u == 5, v == 0 or v == 5
            if road_u or road_v then
                core.set_block(x, F - 1, z, ASPHALT)
            elseif walk_u or walk_v then
                core.set_block(x, F - 1, z, SIDEWALK)
                if (u == 5 and v % 10 == 8) or (v == 5 and u % 10 == 8) then
                    core.replace_nodes(x, F, z, x, F + 3, z, AIR, LAMP_POST)
                    core.set_block(x, F + 4, z,
                        if hash(x, z, 4441) % 5 == 0 then STREET_LAMP_OFF else STREET_LAMP)
                end
            else
                -- A lot: f from its street (0) back, b across it.
                local lu, lv2 = if u < 19 then 0 else 1, if v < 19 then 0 else 1
                local a, b = u - (if lu == 0 then 6 else 19), v - (if lv2 == 0 then 6 else 19)
                local f = if lu == 0 then a else 12 - a
                local ground = if b == 6 and f <= 2 then PATH else LAWN
                core.set_block(x, F - 1, z, ground)
                if f == 0 and b == 8 then
                    core.set_block(x, F, z, MAILBOX)
                elseif f >= 1 and (f == 12 or b == 0 or b == 12) then
                    -- f runs along x: the back (f 12) is a line along z, the
                    -- fence as drawn; the sides along x, a quarter turn.
                    turned(x, F, z, FENCE, if f == 12 then 0 else 1)
                end
                local in_house = f >= 3 and f <= 9 and b >= 3 and b <= 9
                if in_house then
                    core.set_block(x, F - 1, z, WOOD)
                    if f == 3 or f == 9 or b == 3 or b == 9 then
                        core.replace_nodes(x, F, z, x, F + 3, z, AIR, SIDING)
                        local window = ((f == 3 or f == 9) and (b == 4 or b == 5 or b == 7 or b == 8))
                            or ((b == 3 or b == 9) and (f == 5 or f == 7))
                        if window then
                            core.set_block(x, F + 1, z, if light_on(x // 32, z // 32, lu, lv2) then WINDOW_LIT else WINDOW)
                        end
                        if f == 3 and b == 6 then
                            core.set_block(x, F, z, AIR)
                            core.set_block(x, F + 1, z, AIR)
                        end
                    elseif f == 6 and b == 6 then
                        if light_on(x // 32, z // 32, lu, lv2) then
                            core.set_block(x, F + 3, z, HOUSE_LAMP)
                        end
                    end
                end
                -- The roof, stepped up to a ridge from the street back.
                if f >= 2 and f <= 10 then
                    for k = 0, 4 do
                        if b >= 2 + k and b <= 10 - k and (k > 0 or b >= 2) then
                            core.set_block(x, F + 4 + k, z, ROOF)
                        end
                    end
                end
            end
        end
    end
    -- A portal's doorway, in its room as on the other levels.
    if here and (here.a == 4 or here.b == 4) then
        local x0, z0 = here.cx * C, here.cz * C
        if x0 + 4 >= ctx.min_x and x0 + 4 <= ctx.max_x and z0 + 3 >= ctx.min_z and z0 + 3 <= ctx.max_z then
            doorway(F, x0 + 4, z0 + 3, true, if here.a == 4 then here.b else here.a)
        end
    end
end

-- A stairwell from a room of level `lo` up to the same room of `hi`, sixteen
-- cells over it: two flights a turn along z, side by side (x 1..2 climbing
-- +z, x 5..6 climbing -z), a landing across each end, the lower level's
-- ceiling open over the room and the shaft walled and lit up to the floor
-- above; the last flight comes up through a hole in that floor. Under the
-- flights the room is still a room: a body walks under them. Its stairs and
-- landings are the lower level's.
local function stairwell(x0: number, z0: number, lo: number, hi: number)
    local L, U = theme(lo, x0, z0), theme(hi, x0, z0)
    local F, rise = L.F, U.F - L.F
    local roof = F + L.h
    for x = x0 + 1, x0 + 7 do
        for z = z0 + 1, z0 + 7 do
            core.set_block(x, roof, z, AIR)
        end
    end
    for _, ln in { { 0, 0, 8, 0 }, { 0, 8, 8, 8 }, { 0, 0, 0, 8 }, { 8, 0, 8, 8 } } do
        core.replace_nodes(x0 + ln[1], roof, z0 + ln[2], x0 + ln[3], U.F - 2, z0 + ln[4], AIR, L.wall_block)
    end
    for y = roof + 2, U.F - 2, 4 do
        core.set_block(x0, y, z0 + 4, L.lamp)
        core.set_block(x0 + 8, y, z0 + 4, L.lamp)
    end
    for z = z0 + 2, z0 + 5 do
        for x = x0 + 1, x0 + 2 do
            core.set_block(x, U.F - 1, z, AIR)
        end
    end
    -- Out into the suburb: whatever stands over the way out -- a house's
    -- wall, its roof -- cleared, a body's height and a step round it.
    if U == SUBURB then
        -- The soil under the suburb's ground too: the other levels have one
        -- layer of floor, this one two, and the last flight climbed into the
        -- lower one head first -- stairs going up into nothing (2026-11-28).
        core.replace_nodes(x0 + 1, U.F - 2, z0 + 2, x0 + 2, U.F - 2, z0 + 5, SOIL, AIR)
        core.replace_nodes(x0 + 1, U.F, z0 + 1, x0 + 2, U.F + 2, z0 + 6, SIDING, AIR)
        core.replace_nodes(x0 + 1, U.F, z0 + 1, x0 + 2, U.F + 2, z0 + 6, WINDOW, AIR)
        core.replace_nodes(x0 + 1, U.F, z0 + 1, x0 + 2, U.F + 2, z0 + 6, WINDOW_LIT, AIR)
        core.replace_nodes(x0 + 1, U.F, z0 + 1, x0 + 2, U.F + 2, z0 + 6, FENCE, AIR)
        core.replace_nodes(x0 + 1, U.F, z0 + 1, x0 + 2, U.F + 2, z0 + 6, MAILBOX, AIR)
    end
    local t = 0
    local function step(lane: number, lz: number, facing: number): boolean
        if t >= rise then
            return false
        end
        t += 1
        for x = x0 + lane, x0 + lane + 1 do
            turned(x, F + t - 1, z0 + lz, L.stair, facing)
        end
        return true
    end
    local function landing(a: number, b: number, lz: number)
        for x = x0 + a, x0 + b do
            core.set_block(x, F + t - 1, z0 + lz, L.floor)
        end
    end
    while t < rise do
        for lz = 2, 6 do
            step(1, lz, 0)
        end
        if step(1, 7, 0) then
            landing(3, 6, 7)
        end
        for lz = 6, 2, -1 do
            step(5, lz, 2)
        end
        if step(5, 1, 2) then
            landing(1, 4, 1)
        end
    end
end

-- A hole two by two in the floor of a room of level `hi`, walled down
-- through the gap with a lamp halfway, into a pool in the same room of `lo`.
local function hole(x0: number, z0: number, lo: number, hi: number)
    local L, U = theme(lo, x0, z0), theme(hi, x0, z0)
    core.replace_nodes(x0 + 2, L.F + L.h + 1, z0 + 2, x0 + 5, U.F - 2, z0 + 5, AIR, U.wall_block)
    core.replace_nodes(x0 + 3, L.F + L.h + 1, z0 + 3, x0 + 4, U.F - 2, z0 + 4, U.wall_block, AIR)
    core.set_block(x0 + 2, (L.F + L.h + U.F) // 2, z0 + 3, U.lamp)
    for x = x0 + 3, x0 + 4 do
        for z = z0 + 3, z0 + 4 do
            core.set_block(x, U.F - 1, z, AIR)
            core.set_block(x, L.F + L.h, z, AIR)
        end
    end
    pool(lo, x0 + 2, z0 + 2, x0 + 5, z0 + 5, 2)
end

-- The world's own two openings back to the sandbox: the first in the room at
-- the origin on Level 0 (a player comes in there and stands four in front of
-- it), the second in the same room of the poolrooms, facing +x -- found only
-- by somebody who has found a way up.
local P0 = { x = 4, z = 2 }
local P1 = { x = 2, z = 4 }

-- Nothing of the engine's terrain, and no sky: light is the lamps'.
core.mapgen_core(false)
core.world_sky(18, 16, 10)

core.register_mapgen("backrooms:rooms", function(ctx)
    local here = site(ctx.min_x // REGION, ctx.min_z // REGION)
    for L = 1, #LEVELS do
        if L == 4 then
            make_suburb(ctx, here)
            continue
        end
        make(L, ctx, here)
        for cz = ctx.min_z // C, ctx.max_z // C, 2 do
            for cx = ctx.min_x // C, ctx.max_x // C, 2 do
                if hall(L, cx, cz) then
                    build_hall(L, cx, cz)
                end
            end
        end
    end
    -- After every level, or a level made later would floor a hole over.
    for cz = ctx.min_z // C, ctx.max_z // C do
        for cx = ctx.min_x // C, ctx.max_x // C do
            local v = VERTICAL[vertical(cx, cz)]
            if v then
                (if v.stairs then stairwell else hole)(cx * C, cz * C, v.lo, v.hi)
            end
            -- A stairwell's shaft walls on its high sides, from the room
            -- whose low lines they are (the column may not be the shaft's).
            for _, n in { { cx - 1, cz, 0 }, { cx, cz - 1, 1 } } do
                local w = VERTICAL[vertical(n[1], n[2])]
                if w and w.stairs then
                    local Lw, Uw = theme(w.lo, n[1] * C, n[2] * C), theme(w.hi, n[1] * C, n[2] * C)
                    local x0, z0 = cx * C, cz * C
                    local x1, z1 = if n[3] == 0 then x0 else x0 + C, if n[3] == 0 then z0 + C else z0
                    core.replace_nodes(x0, Lw.F + Lw.h, z0, x1, Uw.F - 2, z1, AIR, Lw.wall_block)
                end
            end
        end
    end
    if ctx.min_x <= 0 and ctx.max_x >= 0 and ctx.min_z <= 0 and ctx.max_z >= 0 then
        doorway(LEVELS[1].F, P0.x, P0.z, true, 1)
        doorway(LEVELS[2].F, P1.x, P1.z, false, 2)
    end
    local dx, dz = DEEP_DOOR.cx * C + 4, DEEP_DOOR.cz * C + 3
    if not DEEP and ctx.min_x <= dx and ctx.max_x >= dx and ctx.min_z <= dz and ctx.max_z >= dz then
        doorway(LEVELS[1].F, dx, dz, true, 1, PARTY_WALL)
    end
end)

core.set_portal(0, P0.x + 0.5, LEVELS[1].F + 1, P0.z + 0.6)
core.set_portal(1, P1.x + 0.6, LEVELS[2].F + 1, P1.z + 0.5)
-- The door to the deep backrooms (a room of their own: --portal-to
-- @backrooms_deep/0 as this world's third opening).
if not DEEP then
    core.set_portal(2, DEEP_DOOR.cx * C + 4.5, LEVELS[1].F + 1, DEEP_DOOR.cz * C + 3.6)
end

-- A player is the sandbox's robot (mods/robot, linked here as games/arpg's).
core.player_model(core.register_model("backrooms:robot", "robot.gltf"))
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
    core.register_model("backrooms:robot_" .. extra, "robot_" .. extra .. ".gltf")
end
core.register_model("backrooms:robot_arms", "robot_arms.gltf")
core.eye_height(1.5)
core.movement(4.8, 8, 0, 8, -25)

-- What lives there (tools/make_backrooms_creatures.py, Blender): a Bacteria
-- comes out of Level 0's dead rooms, on its carpet, and a Smiler out of
-- Level 1's dark, on its slab; nothing in the poolrooms. They come out where
-- the light is 7 or less (core.register_mob), so a lit room is safe. Their
-- sounds are ElevenLabs' (bacteria_say.ogg, smiler_hurt.ogg, ...).
--                                                        life speed fight   dmg reach every
core.register_mob("backrooms:bacteria", core.register_model("backrooms:bacteria", "bacteria.gltf"),
                  30, 3.4, "melee", 4, 1.8, 0.9, "", 1, 0, false, 0, false, "backrooms:carpet")
core.register_mob("backrooms:smiler", core.register_model("backrooms:smiler", "smiler.gltf"),
                  20, 2.6, "melee", 3, 1.6, 1.2, "", 1, 0, false, 0, false, "backrooms:slab")
-- What they leave, now and then (0 or 1 each, core.mob_drop): a Bacteria a
-- filament, a Smiler a tooth of its grin. Two of each, in the bag's grid, are
-- the compass to the way out.
local FILAMENT, TOOTH = "backrooms:filament", "backrooms:smiler_tooth"
core.register_item(FILAMENT, 16, "", 0, 1.0, "")
core.register_item(TOOTH, 16, "", 0, 1.0, "")
core.register_model(`{FILAMENT}_held`, "filament_held.gltf")   -- tools/make_held_models.py
core.register_model(`{TOOTH}_held`, "smiler_tooth_held.gltf")
core.mob_drop("backrooms:bacteria", FILAMENT, 1)
core.mob_drop("backrooms:smiler", TOOTH, 1)

-- The party's clowns (tools/make_backrooms_creatures.py): they come only while
-- nobody looks. Workers, so where they go is this mod's: out of sight they
-- go for the nearest player and strike; looked at -- within LOOK of where a
-- player looks, nothing in between -- they stop dead in their "frozen" pose.
-- They are let out by this mod, never by the dark (the party is lit): behind
-- a player in a party district, a few rooms away.
core.register_mob("backrooms:clown", core.register_model("backrooms:clown", "clown.gltf"),
                  40, 5.0, "worker", 5, 1.7, 1.0, "", 1, 0, false, 0, false, "")
local CLOWN_NEAR, CLOWN_MAX, CLOWN_GONE = 48, 3, 90   -- seen from, at once round a player, let go past
local LOOK = math.cos(math.rad(45))
type Clown = { frozen: boolean, prey: number }
local clowns: { [number]: Clown } = {}
local clown_wait = 0.0

-- Whether player p sees the point (x, y, z): ahead within LOOK, no block between.
local function sees(p: number, x: number, y: number, z: number): boolean
    local px, py, pz = core.player_pos(p)
    local lx, ly, lz = core.player_look(p)
    if px == nil or lx == nil then
        return false
    end
    local ey = (py :: number) + 1.5
    local dx, dy, dz = x - px, y - ey, z - (pz :: number)
    local d = math.sqrt(dx * dx + dy * dy + dz * dz)
    if d > CLOWN_NEAR then
        return false
    end
    if d < 0.5 or (dx * lx + dy * (ly :: number) + dz * (lz :: number)) / d < LOOK then
        return d < 0.5
    end
    local _, _, _, hit = core.raycast(px, ey, pz :: number, dx, dy, dz, d)
    return hit == nil or (hit :: number) >= d - 0.6
end

local function step_clowns(dt: number)
    local players = core.players()
    -- Each clown: held while anybody sees it, after the nearest player when not.
    for id, c in clowns do
        local x, y, z = core.mob_pos(id)
        if x == nil then
            clowns[id] = nil
            continue
        end
        -- A clown never leaves the party's level: one that has (down a hole,
        -- up a stair after somebody) is gone, and it goes only for whoever is
        -- on that level (2026-11-28: they followed a player up to the pools).
        if level_at(y :: number) ~= 3 then
            core.mob_remove(id)
            clowns[id] = nil
            continue
        end
        local seen, prey, best = false, 0, math.huge
        for _, p in players do
            local px, py, pz = core.player_pos(p)
            if px ~= nil and level_at(py :: number) == 3 then
                if sees(p, x, (y :: number) + 1.6, z :: number) or sees(p, x, (y :: number) + 0.6, z :: number) then
                    seen = true
                end
                local d = (px - x) ^ 2 + ((py :: number) - (y :: number)) ^ 2 + ((pz :: number) - (z :: number)) ^ 2
                if d < best then prey, best = p, d end
            end
        end
        if best > CLOWN_GONE * CLOWN_GONE then
            core.mob_remove(id)
            clowns[id] = nil
        elseif seen then
            if not c.frozen then
                c.frozen, c.prey = true, 0
                core.mob_hunt(id, 0)
                core.mob_place(id, x, y :: number, z :: number)
                core.mob_act(id, "frozen")
            end
        elseif c.frozen or c.prey ~= prey then
            c.frozen, c.prey = false, prey
            core.mob_act(id, "")
            core.mob_hunt(id, prey)
        end
    end
    -- More of them, now and then, behind whoever is in the party.
    clown_wait -= dt
    if clown_wait > 0 then
        return
    end
    clown_wait = 4.0
    for _, p in players do
        local x, y, z = core.player_pos(p)
        local lx, _, lz = core.player_look(p)
        if x == nil or lx == nil or level_at(y :: number) ~= 3 or theme(3, x, z :: number) ~= PARTY then
            continue
        end
        local near = 0
        for id in clowns do
            local cx, _, cz = core.mob_pos(id)
            if cx ~= nil and (cx - x) ^ 2 + ((cz :: number) - (z :: number)) ^ 2 < CLOWN_NEAR * CLOWN_NEAR then
                near += 1
            end
        end
        if near >= CLOWN_MAX or math.random(100) > 40 then
            continue
        end
        -- Three to five rooms behind them, in a party room with a clear floor.
        local fl = math.max(math.sqrt(lx * lx + (lz :: number) ^ 2), 0.01)
        local back = 3 + math.random(0, 2)
        local side = math.random(-2, 2)
        local rx = (x - lx / fl * back * C - (lz :: number) / fl * side * C) // C
        local rz = ((z :: number) - (lz :: number) / fl * back * C + lx / fl * side * C) // C
        local F = PARTY.F
        local sx, sz = rx * C + 4, rz * C + 4
        if theme(3, sx, sz) == PARTY and core.get_block(sx, F - 1, sz) == PARTY_FLOOR
            and core.get_block(sx, F, sz) == AIR and core.get_block(sx, F + 1, sz) == AIR
            and not sees(p, sx + 0.5, F + 1, sz + 0.5) then
            local id = core.spawn_mob("backrooms:clown", sx + 0.5, F, sz + 0.5)
            if id ~= 0 then
                clowns[id] = { frozen = false, prey = 0 }
            end
        end
    end
end

-- A Smiler puts out the lights of the room it is in: its level's lamps in
-- that room's ceiling go dark while it is there, and come back a second after
-- it has gone (or died). Only rooms near a player are looked at.
type Dark = { lamps: { { number } }, on: number, left: number }
local darkened: { [string]: Dark } = {}
local dark_wait = 0.0
local function step_smilers(dt: number)
    dark_wait -= dt
    if dark_wait > 0 then
        return
    end
    dark_wait = 0.5
    local now: { [string]: boolean } = {}
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x == nil then
            continue
        end
        for _, id in core.mob_ids(x, y :: number, z :: number, 40) do
            if core.mob_kind(id) ~= "backrooms:smiler" then
                continue
            end
            local mx, my, mz = core.mob_pos(id)
            if mx == nil then
                continue
            end
            local L = level_at(my :: number)
            local lv = theme(L, mx, mz :: number)
            local cx, cz = mx // C, (mz :: number) // C
            local key = `{L},{cx},{cz}`
            now[key] = true
            local d = darkened[key]
            if d then
                d.left = 1.0
            else
                local off = lv.lamp_off or LAMP_OFF
                local lamps = {}
                local y = lv.F + lv.h
                for lx2 = cx * C + 1, cx * C + C - 1 do
                    for lz2 = cz * C + 1, cz * C + C - 1 do
                        if core.get_block(lx2, y, lz2) == lv.lamp then
                            core.set_block(lx2, y, lz2, off)
                            table.insert(lamps, { lx2, y, lz2, off })
                        end
                    end
                end
                darkened[key] = { lamps = lamps, on = lv.lamp, left = 1.0 }
            end
        end
    end
    for key, d in darkened do
        if now[key] then
            continue
        end
        d.left -= 0.5
        if d.left <= 0 then
            for _, l in d.lamps do
                if core.get_block(l[1], l[2], l[3]) == l[4] then
                    core.set_block(l[1], l[2], l[3], d.on)
                end
            end
            darkened[key] = nil
        end
    end
end

-- Nobody digs or builds their way out.
core.event.on("core:pre_break", function(ev)
    ev.cancel = true
end)
core.event.on("core:pre_place", function(ev)
    ev.cancel = true
end)

-- ------------------------------------------------------------- the portals

local NEAR = 40      -- a pair is open while somebody is this close, across
local MAX_ENDS = 28  -- portal ends open at once, of the 40 openings
-- An open end: its id and the key of the end it is linked to.
type End = { x: number, y: number, z: number, id: number, to: string }
local ends: { [string]: End } = {}
local where: { [number]: string } = {}   -- the name of the level each player was last in

-- The deep backrooms' links: every SHIFT seconds the sites of each block of
-- BLOCK regions a side are shuffled and paired, and each site's two doorways
-- lead to the other's two, crossed (its upper to the other's lower).
local SHIFT = 600
local shift_offset = 0.0
local BLOCK = 8
local function partner(s: Site, epoch: number): Site?
    local rx, rz = (s.cx * C) // REGION, (s.cz * C) // REGION
    local bx, bz = rx // BLOCK, rz // BLOCK
    local list: { { k: number, s: Site } } = {}
    for z = bz * BLOCK, bz * BLOCK + BLOCK - 1 do
        for x = bx * BLOCK, bx * BLOCK + BLOCK - 1 do
            local t = site(x, z)
            if t then
                table.insert(list, { k = hash(x, z, epoch * 31 + 7), s = t })
            end
        end
    end
    table.sort(list, function(a: { k: number, s: Site }, b: { k: number, s: Site }): boolean return a.k < b.k end)
    for i, e in list do
        if e.s.cx == s.cx and e.s.cz == s.cz then
            local j = if i % 2 == 1 then i + 1 else i - 1
            return if list[j] then list[j].s else nil
        end
    end
    return nil
end
local wait = 0.0

-- Whether a body is on the last piece of a slide -- the next cell down is
-- water -- and about to land in its pool: the splash.
local function slide_end(x: number, y: number, z: number): boolean
    local bx, by, bz = math.floor(x), math.floor(y - 0.1), math.floor(z)
    for sy = by - 1, by do
        local b = core.get_block(bx, sy, bz)
        if b == SLIDE or b == TURN_A or b == TURN_B then
            local out = HEAD[core.get_facing(bx, sy, bz)]
            return core.get_block(bx + out[1], sy - 1, bz + out[2]) == WATER
        end
    end
    return false
end

-- ------------------------------------------------------------ the compasses

-- Two compasses, neither given: the one to the way in is found, now and then,
-- in a chest; the one to the way out is made of what the creatures leave. A
-- right click with one in
-- hand (on any block: core:used) says which way, how far and, from another
-- level, by what to go up or down -- the nearest stairwell or hole, since a
-- level is crossed only there. The way in is the room at the origin of Level
-- 0, in front of its portal; the way out is backrooms_exit's room on Level 1
-- (room 12, -9).
local COMPASS_IN, COMPASS_OUT = "backrooms:compass_in", "backrooms:compass_out"
core.register_item(COMPASS_IN, 1, "", 0, 1.0, "")
core.register_item(COMPASS_OUT, 1, "", 0, 1.0, "")
core.register_model(`{COMPASS_IN}_held`, "compass_in_held.gltf")    -- tools/make_held_models.py
core.register_model(`{COMPASS_OUT}_held`, "compass_out_held.gltf")
core.recipe_shapeless(COMPASS_OUT, 1, `{FILAMENT} {FILAMENT} {TOOTH} {TOOTH}`)
-- And the torch, rarer still in the chests: lit with a right click anywhere,
-- it stuns the creatures in its beam a moment (mods/backrooms_hand).
local TORCH = "backrooms:torch"
core.register_item(TORCH, 1, "", 0, 1.0, "")
core.register_model(`{TORCH}_held`, "torch_held.gltf")   -- tools/make_held_models.py
type Goal = { what: string, x: number, z: number, L: number }
local GOALS: { [string]: Goal } = {
    [COMPASS_IN]  = { what = "L'entrata", x = P0.x + 0.5, z = P0.z + 3.5, L = 1 },
    [COMPASS_OUT] = { what = "L'uscita", x = 12 * C + 4.5, z = -9 * C + 4.5, L = 3 },
}
local RANK = { [3] = 1, [1] = 2, [2] = 3, [4] = 4 }   -- the levels from the bottom up
local SEARCH = 16                             -- rooms each way a stair or a hole is looked for

-- Which way (x, z) is from a player, by where they look, and how far.
local function bearing(p: number, x: number, z: number): string
    local px, _, pz = core.player_pos(p)
    local lx, _, lz = core.player_look(p)
    if px == nil or pz == nil or lx == nil or lz == nil then
        return ""
    end
    local dx, dz = x - px, z - pz
    local d = math.sqrt(dx * dx + dz * dz)
    if d < 3 then
        return "qui"
    end
    local fl = math.max(math.sqrt(lx * lx + lz * lz), 0.001)
    local fx, fz = lx / fl, lz / fl
    -- The look's right is (-fz, fx).
    local a = math.deg(math.atan2(dx * -fz + dz * fx, dx * fx + dz * fz))
    local SIDES = { "davanti", "davanti a destra", "a destra", "dietro a destra", "dietro",
                    "dietro a sinistra", "a sinistra", "davanti a sinistra" }
    return `{math.floor(d + 0.5)} m, {SIDES[math.floor((a + 22.5) / 45) % 8 + 1]}`
end

-- The nearest room from (x, z) with a way from level L up (or down) a level:
-- its middle, and "scale" or "buco". Down is a hole in L's floor or a
-- stairwell that comes up through it.
local function way(L: number, up: boolean, x: number, z: number): (number?, number, string)
    local rx, rz = x // C, z // C
    local best, bx, bz, by = math.huge, 0, 0, ""
    for cz = rz - SEARCH, rz + SEARCH do
        for cx = rx - SEARCH, rx + SEARCH do
            local v = VERTICAL[vertical(cx, cz)]
            if v and (if up then v.stairs and v.lo == L else v.hi == L) then
                local mx, mz = cx * C + 4.5, cz * C + 4.5
                local d = (mx - x) ^ 2 + (mz - z) ^ 2
                if d < best then
                    best, bx, bz, by = d, mx, mz, if v.stairs then "scale" else "buco"
                end
            end
        end
    end
    if best == math.huge then
        return nil, 0, ""
    end
    return bx, bz, by
end

local function read_compass(p: number, g: Goal)
    local x, y, z = core.player_pos(p)
    if x == nil or y == nil or z == nil then
        return
    end
    local L = level_at(y)
    if L == g.L then
        local b = bearing(p, g.x, g.z)
        core.notice(p, if b == "qui" then `{g.what} e' qui.` else `{g.what}: {b}.`)
        return
    end
    local steps = RANK[g.L] - RANK[L]
    local up = steps > 0
    local levels = if math.abs(steps) == 1 then "un livello" elseif math.abs(steps) == 2 then "due livelli"
        else "tre livelli"
    local wx, wz, by = way(L, up, x, z)
    local head = `{g.what} e' {levels} {if up then "sopra" else "sotto"}`
    if wx == nil then
        core.notice(p, `{head}. Nessuna via per {if up then "salire" else "scendere"} qui vicino.`)
    elseif by == "scale" then
        core.notice(p, `{head}. Scale per {if up then "salire" else "scendere"}: {bearing(p, wx, wz)}.`)
    else
        core.notice(p, `{head}. Un buco nel pavimento: {bearing(p, wx, wz)}.`)
    end
end

-- A chest's first opening fills it, by a hash of where it is: the compass to
-- the way in in two chests out of five, the torch in one in eight, and a
-- filament or a tooth or two.
local CHEST_SLOTS = 9
local function fill_chest(x: number, y: number, z: number)
    if core.meta_get(x, y, z, "filled") ~= "" then
        return
    end
    core.meta_set(x, y, z, "filled", "1")
    core.container_make(x, y, z, CHEST_SLOTS)
    local h = hash(x, z, y * 7 + 5051)
    if h % 100 < 40 then
        core.container_add(x, y, z, core.item_id(COMPASS_IN), 1)
    end
    if bit32.rshift(h, 16) % 8 == 0 then
        core.container_add(x, y, z, core.item_id(TORCH), 1)
    end
    local bit = if level_at(y + 1) == 3 then TOOTH elseif level_at(y + 1) == 1 then FILAMENT
        elseif bit32.rshift(h, 8) % 2 == 0 then TOOTH else FILAMENT
    core.container_add(x, y, z, core.item_id(bit), 1 + bit32.rshift(h, 12) % 2)
end

core.event.on("core:used", function(ev)
    if ev.id == CHEST then
        ev.cancel = true
        fill_chest(ev.x, ev.y, ev.z)
        core.container_show(ev.x, ev.y, ev.z, CHEST_SLOTS, ev.player)
        return
    end
    local g = GOALS[ev.held]
    if g then
        ev.cancel = true
        read_compass(ev.player, g)
    end
end)

-- Level 0's hum: the tube lights over whoever is there, an 8 s drone played
-- again as it ends.
local HUM = 8
local clock = 0.0
local hum_at = 0.0
-- The poolrooms' air (tools/make_pool_sounds.py): 8 s, faded 0.6 s at each
-- end, played again 0.6 s before it ends so the fades cross.
local POOL_AIR = 7.4
local pool_at = 0.0
local splashed: { [number]: number } = {}   -- not again before this clock

-- Tubes that flicker: now and then a lit lamp of a room by somebody on Level
-- 0 or Level 1 goes dark for a tenth of a second to half a second, once or
-- twice. Written while the world runs, so each costs a relight of its cell
-- (core.set_block): a few a second at most.
type Flick = { x: number, y: number, z: number, on: number, at: number, left: number }
local flicks: { [string]: Flick } = {}
local flick_wait = 0.0
local seed = 1
local function rand(n: number): number
    seed = (seed * 16807) % 2147483647   -- Park-Miller: exact in a double
    return seed % n
end

local function flicker(dt: number)
    for key, f in flicks do
        if clock >= f.at then
            if core.get_block(f.x, f.y, f.z) == f.on then
                core.set_block(f.x, f.y, f.z, theme(level_at(f.y - 1), f.x, f.z).lamp_off or f.on)
                f.at = clock + 0.08 + rand(30) / 100
            else
                core.set_block(f.x, f.y, f.z, f.on)
                f.left -= 1
                f.at = clock + 0.05 + rand(20) / 100
                if f.left <= 0 then
                    flicks[key] = nil
                end
            end
        end
    end
    flick_wait -= dt
    if flick_wait > 0 then
        return
    end
    flick_wait = 0.3
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x == nil or y == nil or z == nil or rand(100) >= 35 then
            continue
        end
        local L = level_at(y)
        local lv = theme(L, x, z)
        if lv.lamp_off == nil then
            continue
        end
        local cx, cz = (x // C) + rand(5) - 2, (z // C) + rand(5) - 2
        local at = lv.lamps[rand(#lv.lamps) + 1]
        local lx, ly, lz = cx * C + at[1], lv.F + lv.h, cz * C + at[2]
        local key = `{lx},{ly},{lz}`
        if flicks[key] == nil and core.get_block(lx, ly, lz) == lv.lamp then
            flicks[key] = { x = lx, y = ly, z = lz, on = lv.lamp, at = clock, left = 1 + rand(2) }
        end
    end
end

core.event.on("core:tick", function(ev)
    step_clowns(ev.dt)
    step_smilers(ev.dt)
    clock += ev.dt
    if clock >= hum_at then
        hum_at = clock + HUM
        for _, p in core.players() do
            local x, y, z = core.player_pos(p)
            if x and y and z and level_at(y) == 1 and theme(1, x, z) == LEVELS[1] then
                core.play_sound("backrooms:hum", x, LEVELS[1].F + LEVELS[1].h - 1, z)
            end
        end
    end
    if clock >= pool_at then
        pool_at = clock + POOL_AIR
        for _, p in core.players() do
            local x, y, z = core.player_pos(p)
            if x and y and z and level_at(y) == 2 and theme(2, x, z) == LEVELS[2] then
                core.play_sound("backrooms:pool_air", x, y + 2, z)
            end
        end
    end
    flicker(ev.dt)
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x and y and z and slide_end(x, y, z) then
            if (splashed[p] or 0) < clock then
                core.play_sound("backrooms:splash", x, y - 1, z)
            end
            splashed[p] = clock + 1
        end
    end
    wait -= ev.dt
    if wait > 0 then
        return
    end
    wait = 0.5
    local wanted: { [string]: Site } = {}
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x == nil or y == nil or z == nil then
            continue
        end
        local name = theme(level_at(y), x, z).name
        if where[p] ~= name then
            if where[p] ~= nil then
                core.notice(p, name)
            else
                core.notice(p, "Si dice che qualcuno abbia lasciato delle casse, qui. E che le creature tengano i pezzi di una bussola.")
            end
            where[p] = name
        end
        local rx, rz = x // REGION, z // REGION
        for drz = -2, 2 do
            for drx = -2, 2 do
                local s = site(rx + drx, rz + drz)
                if s and (s.x - x) ^ 2 + (s.z - z) ^ 2 < NEAR * NEAR then
                    wanted[`{s.cx},{s.cz}`] = s
                end
            end
        end
    end
    -- The ends wanted and what each leads to: a site's two levels to each
    -- other, or in the deep backrooms to its partner's two.
    local want: { [string]: { x: number, y: number, z: number, to: string } } = {}
    local n = 0
    local epoch = (clock + shift_offset) // SHIFT
    local function put(a: Site, la: number, b: Site, lb: number)
        local ya, yb = LEVELS[la].F + 1, LEVELS[lb].F + 1
        local ka, kb = `{a.x},{ya},{a.z}`, `{b.x},{yb},{b.z}`
        if want[ka] == nil then n += 1 end
        if want[kb] == nil then n += 1 end
        want[ka] = { x = a.x, y = ya, z = a.z, to = kb }
        want[kb] = { x = b.x, y = yb, z = b.z, to = ka }
    end
    for _, s in wanted do
        if n + 4 > MAX_ENDS then
            break
        end
        local t = if DEEP then partner(s, epoch) else nil
        if t then
            put(s, s.a, t, t.b)
            put(s, s.b, t, t.a)
        else
            put(s, s.a, s, s.b)
        end
    end
    for key, e in ends do
        if want[key] == nil then
            core.portal_close(e.x, e.y, e.z)
            ends[key] = nil
        end
    end
    for key, w in want do
        if ends[key] == nil then
            local id = core.portal_open(w.x, w.y, w.z, 0, 1, 0, 0.5, 1.0)
            if id >= 0 then
                ends[key] = { x = w.x, y = w.y, z = w.z, id = id, to = "" }
            end
        end
    end
    for key, w in want do
        local e, o = ends[key], ends[w.to]
        if e and o and e.to ~= w.to then
            core.portal_link(e.id, o.id)
            e.to, o.to = w.to, key
        end
    end
end)

core.command("backrooms", "<pink|hotel|party|pool|slide|portal|exit|suburb|shift|kit> -- jump to a backrooms place", "admin")
core.event.on("core:command", function(ev)
    if ev.name ~= "backrooms" then return end
    local verb = string.lower(string.match(ev.args, "^%s*(%S*)") or "")
    local function open_cell(cx: number, cz: number, L: number): (number, number, number)
        local lv = theme(L, cx * C, cz * C)
        return cx * C + 4.5, lv.F, cz * C + 4.5
    end
    if verb == "pink" then
        if DEEP then
            core.chat(ev.player, "You are in the deep backrooms already.")
        else
            core.player_place(ev.player, DEEP_DOOR.cx * C + 4.5, LEVELS[1].F, DEEP_DOOR.cz * C + 1.5, 0, 0, 1)
        end
    elseif verb == "hotel" or verb == "party" then
        local L = if verb == "hotel" then 1 else 3
        local want_lv = if verb == "hotel" then HOTEL else PARTY
        for r = 1, 16 do
            for dz = -r, r do
                for dx = -r, r do
                    local x, z = dx * DISTRICT + 64, dz * DISTRICT + 64
                    if theme(L, x, z) == want_lv then
                        local bx, bz = x // C, z // C
                        for cz = bz - 4, bz + 4 do
                            for cx = bx - 4, bx + 4 do
                                local f = feature(L, cx, cz)
                                if not special(cx, cz) and vertical(cx, cz) == ""
                                    and (verb == "hotel" or f == "balloons" or f == "cake") then
                                    local px, py, pz = open_cell(cx, cz, L)
                                    core.player_place(ev.player, px, py, pz, 0, 0, 1)
                                    return
                                end
                            end
                        end
                        local px, py, pz = open_cell(bx, bz, L)
                        core.player_place(ev.player, px, py, pz, 0, 0, 1)
                        return
                    end
                end
            end
        end
        core.chat(ev.player, `No {verb} district found.`)
    elseif verb == "pool" then
        local px, _, pz = core.player_pos(ev.player)
        local cx, cz = (px or 0) // C, (pz or 0) // C
        core.player_place(ev.player, cx * C + 4.5, LEVELS[2].F, cz * C + 4.5, 0, 0, 1)
    elseif verb == "slide" then
        local px, _, pz = core.player_pos(ev.player)
        local bx, bz = (px or 0) // C, (pz or 0) // C
        for r = 0, 16 do
            for cz = bz - r, bz + r do
                for cx = bx - r, bx + r do
                    if not special(cx, cz) and not site_room(cx, cz) and vertical(cx, cz) == ""
                        and kind(2, cx, cz) == "" and not hall(2, cx, cz) and feature(2, cx, cz) == "slide" then
                        core.player_place(ev.player, cx * C + 4.5, LEVELS[2].F, cz * C + 4.5, 0, 0, -1)
                        return
                    end
                end
            end
        end
        core.chat(ev.player, "No slide found near here.")
    elseif verb == "portal" then
        local px, _, pz = core.player_pos(ev.player)
        local rx0, rz0 = (px or 0) // REGION, (pz or 0) // REGION
        for r = 0, 12 do
            for drz = -r, r do
                for drx = -r, r do
                    local s = site(rx0 + drx, rz0 + drz)
                    if s then
                        core.player_place(ev.player, s.x, LEVELS[s.a].F, s.z + 2.5, 0, 0, -1)
                        return
                    end
                end
            end
        end
        core.chat(ev.player, "No portal site found near here.")
    elseif verb == "exit" then
        if DEEP then
            core.chat(ev.player, "No exit in the deep backrooms.")
        else
            core.player_place(ev.player, 12 * C + 4.5, LEVELS[3].F, -9 * C + 6.5, 0, 0, -1)
        end
    elseif verb == "suburb" then
        if not HIGH then
            core.chat(ev.player, "No suburb in a world 64 high: it wants --world-top 96.")
        else
            local px, _, pz = core.player_pos(ev.player)
            local bx, bz = ((px or 0) // 32) * 32, ((pz or 0) // 32) * 32
            core.player_place(ev.player, bx + 3, SUBURB.F, bz + 12.5, 0, 0, 1)
        end
    elseif verb == "shift" then
        shift_offset += SHIFT
        wait = 0
        core.notice(ev.player, `Portal links shifted (epoch {math.floor((clock + shift_offset) // SHIFT)}).`)
    elseif verb == "kit" then
        core.give_item(ev.player, COMPASS_IN, 1)
        core.give_item(ev.player, COMPASS_OUT, 1)
        core.give_item(ev.player, TORCH, 1)
        core.give_item(ev.player, FILAMENT, 8)
        core.give_item(ev.player, TOOTH, 8)
        core.notice(ev.player, "Compasses, torch and crafting drops given.")
    else
        core.chat(ev.player, "/backrooms <pink|hotel|party|pool|slide|portal|exit|suburb|shift|kit>")
    end
end)
