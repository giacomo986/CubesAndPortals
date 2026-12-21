--!strict
-- Villages and towns, and the paths between them.
--
-- The world is cut into regions of 256 blocks. One region in three has a
-- settlement near its middle: a village of two to four streets, or now and then
-- a town of four long streets with cross streets, paved in cobblestone, with a
-- tower. Every settlement starts at a square with a well; along its streets
-- stand houses, farms and a smithy, each with its door to the street, and
-- lamps in the gaps between them. A house has a bed, a crafting table and a
-- chest for whoever lives in it (mods/villagers). Streets and paths follow
-- the land smoothed over five cells, raised on their own block where the
-- land dips, and climb every step by a stair (or a slab) of what they are
-- paved with -- gravel, cobblestone, smooth stone, coarse dirt, planks. A path of coarse dirt leaves every settlement
-- for the nearest one in the regions around it. It goes round the sea and the
-- ocean, and crosses a river or a lake on a bridge: planks arched up over the
-- water by stairs, a fence along each side, logs down to the bed under it.
--
-- A settlement is wider than a column (32), so it is shaped like mods/ruins and
-- not like mods/trees: the whole plan of a region -- streets, plots, lamps --
-- is worked out once from the seed, core.terrain_height and core.biome, kept,
-- and every column of the region builds only its own cells of it. Nothing here
-- reads a block of another column, which may not have been made yet. The plan
-- of a region stays inside it (its centre is at least 80 from the edge and
-- nothing reaches further than 64 from the centre); a path does not, so a
-- column looks at the settlements of the 5 by 5 regions around its own.
--
-- A new world (storage "path version" 3) has three sizes. CITIES, one to a cell
-- of 2048 where the land is flat enough, up to 500 across: a grid of streets
-- every 32 blocks, avenues along the two axes, tall blocks of flats near the
-- middle. TOWNS, thick around the cities. VILLAGES, few and far in the
-- wilderness. A highway joins each city to its neighbours. A city is too big
-- for the street heights of mods/villages' usual plan (a script may only take
-- so many steps), so they are worked out from the crossings, a column at a time.

local REGION = 256    -- a multiple of 32, so a column is in one region only
local KEPT = 0        -- entries in the caches of plans and paths (see the stage)
local CITY_CELL = 8   -- regions to a side of the cell that has one city at most
local BLOCK = 32      -- from one street of a city to the next
local SEA    = 18     -- mods/lakes fills the ground below this with water

-- Where the water stands over a column: the sea's level, or a lake's up in the
-- hills (core.water_level); a column whose ground is under it is wet.
local function water_top(x: number, z: number): number
    local w = core.water_level(x, z)
    return if w == 0 then SEA else math.max(w, SEA)
end
local function wet(x: number, z: number): boolean
    return core.terrain_height(x, z) < water_top(x, z)
end
-- A gorge (core:gorge) is crossed at the height of its rims: the highest
-- ground six out either way.
local function rim(x: number, z: number): number
    local r = core.terrain_height(x, z)
    for _, d in { { 6, 0 }, { -6, 0 }, { 0, 6 }, { 0, -6 }, { 4, 4 }, { -4, -4 }, { 4, -4 }, { -4, 4 } } do
        r = math.max(r, core.terrain_height(x + d[1], z + d[2]))
    end
    return r
end
local PLAZA_LO: number, PLAZA_HI: number = math.huge, -math.huge
do   -- core.plaza(): nil in a world without one (survival), with nothing to keep clear
    local lo, hi = core.plaza()
    if lo and hi then
        PLAZA_LO, PLAZA_HI = lo, hi
    end
end
local SEED: number? = nil   -- the world's, as the first column was handed it; /town needs it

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

-- Block ids, looked up at the first column: every mod this one depends on has
-- registered its blocks by then.
local N: { [string]: number } = {}
local function id(name: string): number
    local v = N[name]
    if v == nil then
        v = core.node_id(name)
        N[name] = v
    end
    return v
end

-- A village hall's bell (below): which beds are the hall's.
local BELL = core.register_node("villages:bell", 214, 172, 52, true, 0, "", 0, 1.5, "metal")
core.node_box(BELL, 0.25, 0.0, 0.25, 0.75, 0.6, 0.75)
-- And whose the beds of the other keepers' buildings are (mods/villagers):
-- the barracks' banner (the watch), the merchant's scales, the builder's
-- plans; a smithy's anvil is the crafter's.
local BANNER = core.register_node("villages:banner", 168, 36, 36, true, 0, "", 0, 1.0, "wood")
core.node_box(BANNER, 0.4, 0.0, 0.4, 0.6, 1.0, 0.6)
local SCALES = core.register_node("villages:scales", 190, 160, 70, true, 0, "", 0, 1.0, "metal")
core.node_box(SCALES, 0.2, 0.0, 0.2, 0.8, 0.4, 0.8)
local PLANS = core.register_node("villages:plans", 70, 110, 170, true, 0, "", 0, 0.5, "wood")
core.node_box(PLANS, 0.1, 0.0, 0.1, 0.9, 0.15, 0.9)

-- ------------------------------------------------------------ settlements

type Village = { x: number, z: number, y: number, town: boolean, desert: boolean, cold: boolean, h: number, rx: number,
                 rz: number, city: boolean?, r: number? }

local VILLAGE: { [string]: Village | false } = {}
local CITY: { [string]: Village | false } = {}
local PATHS_V = 3   -- the kept "path version" of this world, read at core:world_ready

-- The city of a cell, or nil: on the flattest ground the cell has, near water
-- if it can, far enough in that the whole city stays inside the cell.
local function city_of(cx: number, cz: number, seed: number): Village?
    if PATHS_V < 3 then
        return nil
    end
    local key = `{cx},{cz}`
    local cached = CITY[key]
    if cached ~= nil then
        return if cached then cached else nil
    end
    local h = hash(cx, cz, seed + 0xC17E5)
    local r = 192 + h % 65
    local size = CITY_CELL * REGION
    local x0, z0 = cx * size, cz * size
    local edge = r + 64
    local best: { number }? = nil
    local best_score = 18   -- none rougher than this
    local WAYS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 0.7, 0.7 }, { -0.7, 0.7 }, { 0.7, -0.7 }, { -0.7, -0.7 } }
    for x = x0 + edge + h % 64, x0 + size - edge, 192 do
        for z = z0 + edge + bit32.rshift(h, 8) % 64, z0 + size - edge, 192 do
            local biome = core.biome(x, z)
            local y = core.terrain_height(x, z)
            local far = x + r + 32 < PLAZA_LO or x - r - 32 > PLAZA_HI or z + r + 32 < PLAZA_LO or z - r - 32 > PLAZA_HI
            if far and y > SEA and biome ~= "core:peaks" and biome ~= "core:gorge" and not wet(x, z) then
                local rough, bad, shore = 0, 0, false
                for _, d in WAYS do
                    for _, reach in { r * 0.45, r * 0.9 } do
                        local sx, sz = math.floor(x + d[1] * reach), math.floor(z + d[2] * reach)
                        if wet(sx, sz) or core.biome(sx, sz) == "core:peaks" then
                            bad += 1
                        else
                            rough = math.max(rough, math.abs(core.terrain_height(sx, sz) - y))
                        end
                    end
                    shore = shore or wet(math.floor(x + d[1] * r * 1.6), math.floor(z + d[2] * r * 1.6))
                end
                local score = rough + bad * 3 - (if shore then 3 else 0)
                if score < best_score then
                    best, best_score = { x, z, y }, score
                end
            end
        end
    end
    local v: Village? = nil
    if best then
        local b = best :: { number }
        local biome = core.biome(b[1], b[2])
        v = { x = b[1], z = b[2], y = b[3], town = true, city = true, r = r, h = h,
              desert = biome == "core:desert", cold = biome == "core:tundra",
              rx = math.floor(b[1] / REGION), rz = math.floor(b[2] / REGION) } :: Village
    end
    CITY[key] = v or false
    return v
end

-- The city whose ground takes in this box, if any.
local function city_over(x0: number, z0: number, x1: number, z1: number, seed: number): Village?
    local size = CITY_CELL * REGION
    local c = city_of(math.floor(x0 / size), math.floor(z0 / size), seed)
    if c then
        local r = (c.r :: number) + 16
        if x0 <= c.x + r and x1 >= c.x - r and z0 <= c.z + r and z1 >= c.z - r then
            return c
        end
    end
    return nil
end

-- How far the nearest city is from a point.
local function to_city(x: number, z: number, seed: number): number
    local size = CITY_CELL * REGION
    local cx, cz = math.floor(x / size), math.floor(z / size)
    local best = math.huge
    for dz = -1, 1 do
        for dx = -1, 1 do
            local c = city_of(cx + dx, cz + dz, seed)
            if c then
                best = math.min(best, (c.x - x) ^ 2 + (c.z - z) ^ 2)
            end
        end
    end
    return math.sqrt(best)
end

-- The settlement of a region, or nil. A function of the seed and the region.
local function village_of(rx: number, rz: number, seed: number): Village?
    local key = `{rx},{rz}`
    local cached = VILLAGE[key]
    if cached ~= nil then
        return if cached then cached else nil
    end

    local v: Village? = nil
    local h = hash(rx, rz, seed + 0x71A6E)
    local every, town_every = 3, 4
    local taken = false
    if PATHS_V >= 3 then
        local c = city_over(rx * REGION, rz * REGION, rx * REGION + REGION - 1, rz * REGION + REGION - 1, seed)
        if c and c.rx == rx and c.rz == rz then
            VILLAGE[key] = c
            return c
        end
        taken = c ~= nil
        -- Thick around the cities, few and far in the wilderness.
        local d = to_city(rx * REGION + REGION // 2, rz * REGION + REGION // 2, seed)
        every = if d < 640 then 2 elseif d < 1280 then 3 else 6
        town_every = if d < 768 then 2 else 8
    end
    -- One region in three, and never the one the plaza is in (when there is one).
    if not taken and h % every == 0 and not (rx == 0 and rz == 0 and PLAZA_LO <= PLAZA_HI) then
        local x = rx * REGION + 80 + bit32.rshift(h, 4) % 97
        local z = rz * REGION + 80 + bit32.rshift(h, 12) % 97
        local biome = core.biome(x, z)
        local y = core.terrain_height(x, z)
        local far = x + 64 < PLAZA_LO - 16 or x - 64 > PLAZA_HI + 16 or z + 64 < PLAZA_LO - 16
            or z - 64 > PLAZA_HI + 16
        -- A town wants room: ground within 6 of the square 40 out every way.
        local town = bit32.rshift(h, 20) % town_every == 0
        for _, d in { { 40, 0 }, { -40, 0 }, { 0, 40 }, { 0, -40 } } do
            if math.abs(core.terrain_height(x + d[1], z + d[2]) - y) > 6 then
                town = false
            end
        end
        if far and biome ~= "core:peaks" and y > SEA and not wet(x, z) then
            v = { x = x, z = z, y = y, town = town,
                  desert = biome == "core:desert", cold = biome == "core:tundra", h = h, rx = rx, rz = rz } :: Village
        end
    end

    VILLAGE[key] = v or false
    return v
end

-- ------------------------------------------------------------ Borgo Campana

-- One village a world is Borgo Campana, in ruins: the village l'Orco Tarantolone danced flat
-- (docs/SPOSI_E_ORCO.it.md; mods/ogre). It is the village -- not a town, not a city -- nearest
-- where players arrive whose region nobody has seen built yet, chosen once and kept: in a world
-- made before it, a village already standing is never knocked down. Its houses stand roofless with
-- burnt walls and no beds (nobody lives there until the mayor rebuilds it, mods/villagers), the
-- well broken, the lamps out, the hall's bell gone. Its square is told to mods/ogre (villages:borgo).
core.event.define("villages:borgo", {
    fields = { x = "number", y = "number", z = "number", rx = "number", rz = "number" },
    cancellable = false,
})
local BORGO: { rx: number, rz: number }? = nil
local VILLAGE_NONE: Village = { x = 0, z = 0, y = 0, town = true, desert = false, cold = false, h = 0, rx = 0, rz = 0 }
local borgo_told = false
local tell_sites: () -> () = function() end   -- below, once plans and buildings are known
local function tell_borgo(seed: number)
    if BORGO == nil or borgo_told then
        return
    end
    local v = village_of(BORGO.rx, BORGO.rz, seed)
    if v then
        borgo_told = true
        core.event.emit("villages:borgo", { x = v.x, y = v.y, z = v.z, rx = v.rx, rz = v.rz })
        tell_sites()
    end
end
local function is_borgo(v: Village, seed: number, ready_now: boolean): boolean
    if BORGO == nil then
        local kept = core.storage_get("borgo")
        local rx, rz = string.match(kept, "^(-?%d+),(-?%d+)$")
        if rx then
            BORGO = { rx = tonumber(rx) :: number, rz = tonumber(rz) :: number }
        elseif ready_now then
            -- Chosen once the storage is read: the regions already planned are known then.
            local sx, _, sz = core.world_spawn()
            local cx, cz = math.floor((sx or 0) / REGION), math.floor((sz or 0) / REGION)
            local seen = `;{core.storage_get("extents")};`
            local best, bd = nil, math.huge
            for dz = -8, 8 do
                for dx = -8, 8 do
                    local c = village_of(cx + dx, cz + dz, seed)
                    if c and not c.town and not c.city and not string.find(seen, `;{c.rx},{c.rz};`, 1, true) then
                        local d = (c.x - (sx or 0)) ^ 2 + (c.z - (sz or 0)) ^ 2
                        if d < bd then
                            best, bd = c, d
                        end
                    end
                end
            end
            if best then
                BORGO = { rx = best.rx, rz = best.rz }
                core.storage_set("borgo", `{best.rx},{best.rz}`)
                core.log(`villages: Borgo Campana at {best.x} {best.y} {best.z}`)
            end
        end
        tell_borgo(seed)
    end
    return BORGO ~= nil and v.rx == BORGO.rx and v.rz == BORGO.rz and not v.town and not v.city
end

-- ------------------------------------------------------------ plans

type Rect = { x0: number, z0: number, x1: number, z1: number, h0: number?, h1: number?, along_x: boolean? }

-- A building: its kind, the lowest corner of its footprint, its size in its
-- own frame (w along the street, d away from it), the turn t that takes that
-- frame into the world -- the door is on the side a stair's back or a door's
-- panel is at that turn: -Z, -X, +Z, +X for 0..3 -- and the floor it stands on.
type Building = { kind: string, x0: number, z0: number, w: number, d: number, t: number, floor: number, h: number,
                  ver: number?, mark: string? }

-- tips: the cell just past the end of each street leaving the square, where a
-- path comes in.
type Plan = { v: Village, streets: { Rect }, buildings: { Building }, lamps: { { number } }, tips: { { number } },
              paved: { [string]: { number } }, square: number?, houses: { [number]: { Rect } }? }

-- Rects by the columns of 32 they touch, to find the few near a point.
local function col_key(x: number, z: number): number
    return math.floor(x / 32) * 1048576 + math.floor(z / 32)
end
local function file_rect(grid: { [number]: { Rect } }, r: Rect)
    for z = math.floor(r.z0 / 32), math.floor(r.z1 / 32) do
        for x = math.floor(r.x0 / 32), math.floor(r.x1 / 32) do
            local k = x * 1048576 + z
            grid[k] = grid[k] or {}
            table.insert(grid[k], r)
        end
    end
end

-- The ground about a cell, smoothed: the mean of the ground (or the water's
-- surface) over the 5 by 5 cells round it, so a street or a path rises and
-- falls with the land and not with every bump of it.
local GROUND: { [string]: number } = {}
local function ground_at(x: number, z: number): number
    local key = `{x},{z}`
    local g = GROUND[key]
    if g == nil then
        g = math.max(core.terrain_height(x, z), water_top(x, z))
        GROUND[key] = g
        KEPT += 0.4
    end
    return g
end
local function smooth_ground(x: number, z: number): number
    local sum = 0
    for dz = -2, 2 do
        for dx = -2, 2 do
            sum += ground_at(x + dx, z + dz)
        end
    end
    return math.max(math.floor(sum / 25 + 0.5), SEA)
end

-- Heights for a set of cells, each the smoothed ground cut down wherever it
-- stands more than 1 above a neighbour in the set, so that whoever walks it
-- never meets a step they cannot climb -- and every step of 1 is a stair
-- (pave). Lowest first, so a cell is final when its level is reached.
local function carve(cells: { [string]: { number } })
    local buckets: { [number]: { string } } = {}
    local lo, hi = math.huge, -math.huge
    for key, c in cells do
        local g = smooth_ground(c[1], c[2])
        if wet(c[1], c[2]) then
            g = math.max(g, water_top(c[1], c[2]) + 4)   -- a bridge's deck, cut down to its banks by stairs below
        end
        if core.biome(c[1], c[2]) == "core:gorge" then
            g = math.max(g, rim(c[1], c[2]))   -- over a gorge, at its rims
        end
        c[3] = g
        buckets[g] = buckets[g] or {}
        table.insert(buckets[g], key)
        lo, hi = math.min(lo, g), math.max(hi, g)
    end
    for level = lo, hi do
        local bucket = buckets[level]
        if bucket then
            for _, key in bucket do
                local c = cells[key]
                if c[3] == level then
                    for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
                        local n = cells[`{c[1] + d[1]},{c[2] + d[2]}`]
                        if n and n[3] > level + 1 then
                            n[3] = level + 1
                            buckets[level + 1] = buckets[level + 1] or {}
                            table.insert(buckets[level + 1], `{n[1]},{n[2]}`)
                        end
                    end
                end
            end
        end
    end
end

local PLAN: { [string]: Plan } = {}

-- A settlement's ground, for mods/villagers to make its territory of: the box
-- round all its streets and buildings, told when it is planned and again for
-- every one kept at core:world_ready (a village whose columns are all made is
-- not planned again).
core.event.define("villages:extent", {
    fields = { rx = "number", rz = "number", x1 = "number", z1 = "number", x2 = "number", z2 = "number" },
    cancellable = false,
})
local told_extent: { [string]: boolean } = {}
local function tell_extent(rx: number, rz: number, x1: number, z1: number, x2: number, z2: number)
    core.event.emit("villages:extent", { rx = rx, rz = rz, x1 = x1, z1 = z1, x2 = x2, z2 = z2 })
end

-- Which plan a village is laid out by, kept per village from the first time
-- it is planned after the storage is read: a village half made by one plan
-- gets its other columns from the same one when the plan changes. 1 had no
-- hall and no family or two-storey houses; 2 has them, every keeper's bed in
-- the hall; 3 sleeps them by their work -- the mayor in the hall, the watch
-- in barracks at a street's end, the crafter over the smithy, the merchant
-- and the builder in a house each by the square. Before the storage is
-- read (columns made before core:world_ready) the plan is today's. A village planned before keys were kept (2026-10-04) has none and
-- gets today's.
local PLAN_NOW = 3
local ready = false   -- the mod's storage has been read (core:world_ready)
local function plan_version(v: Village): number
    if not ready then
        return PLAN_NOW
    end
    local key = `plan {v.rx},{v.rz}`
    local kept = tonumber(core.storage_get(key))
    if kept == nil then
        kept = PLAN_NOW
        core.storage_set(key, tostring(kept))
    end
    return kept :: number
end

local function overlaps(a: Rect, b: Rect): boolean
    return a.x0 <= b.x1 and b.x0 <= a.x1 and a.z0 <= b.z1 and b.z0 <= a.z1
end

local DIRS = { { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 } }

-- The turn whose door side is the way (dx, dz) points.
local function turn_of(dx: number, dz: number): number
    if dz < 0 then return 0 elseif dx < 0 then return 1 elseif dz > 0 then return 2 else return 3 end
end

local function kind_for(v: Village, r: number, smithy: boolean, tower: boolean, ver: number, out: number): (string, number, number)
    local roll = r % 20
    if v.city then
        -- Flats near the middle, houses further out, fields at the edge; a
        -- smithy and a watchtower here and there, a city has many.
        local deep = r % 100
        if deep < 3 then
            return "tower", 5, 5
        elseif deep < 7 then
            return "smithy", 7, 7
        elseif out > 0.8 and deep < 30 then
            return "farm", 9, 7
        elseif out < 0.4 and deep < 75 or out < 0.7 and deep < 25 then
            return "flats", 9, 9
        end
        roll = 19   -- no field inside the city, only houses
    end
    if v.town and not tower and roll < 2 then
        return "tower", 5, 5
    elseif not smithy and roll < 4 then
        return "smithy", 7, 7
    elseif roll < (if v.town then 6 else 8) then
        return "farm", 9, 7
    end
    -- A house for a family, three beds round one table; a house of two
    -- storeys, a ladder up, a bed and a table on each; or one bed.
    local sort = if ver >= 2 then bit32.rshift(r, 7) % 5 else 4
    if sort == 0 then
        return "family", 7, 7
    elseif sort == 1 then
        return "tall", 7, 7
    end
    return "house", if bit32.rshift(r, 5) % 2 == 0 then 5 else 7, if bit32.rshift(r, 6) % 3 == 0 then 7 else 5
end

local function plan_of(v: Village, seed: number): Plan
    local key = `{v.rx},{v.rz}`
    local cached = PLAN[key]
    if cached then
        return cached
    end
    local ver = plan_version(v)

    local plan: Plan = { v = v, streets = {}, buildings = {}, lamps = {}, tips = {}, paved = {} }
    local taken: { [number]: { Rect } } = {}

    -- The square, nine across (a city's is 25), and the streets leaving it.
    local half = if v.city then 12 else 4
    local square: Rect = { x0 = v.x - half, z0 = v.z - half, x1 = v.x + half, z1 = v.z + half }
    table.insert(plan.streets, square)
    file_rect(taken, square)

    type Arm = { sx: number, sz: number, ux: number, uz: number, len: number, hw: number?, h0: number?, h1: number? }

    -- A street ends where the ground climbs or falls more than 6 from the
    -- square, or the mountains start.
    local function trimmed(sx: number, sz: number, ux: number, uz: number, len: number): number
        for k = 0, len - 1 do
            local x, z = sx + ux * k, sz + uz * k
            if math.abs(core.terrain_height(x, z) - v.y) > 6 or core.biome(x, z) == "core:peaks" then
                return k
            end
        end
        return len
    end

    local arms: { Arm } = {}

    -- A city's streets: a grid of crossings BLOCK apart, each a little square,
    -- those that are dry and joined to the middle; a street between two
    -- crossings climbs at most 12 blocks, one step at a time.
    if v.city then
        local n = (v.r :: number) // BLOCK
        local nodes: { [string]: { number } } = {}
        for j = -n, n do
            for i = -n, n do
                local jag = hash(v.x + i, v.z + j, seed + 0x6A6) % 24
                if (i * BLOCK) ^ 2 + (j * BLOCK) ^ 2 <= ((v.r :: number) - jag) ^ 2 then
                    local x, z = v.x + i * BLOCK, v.z + j * BLOCK
                    local b = core.biome(x, z)
                    if not wet(x, z) and b ~= "core:peaks" and b ~= "core:gorge"
                        and math.abs(core.terrain_height(x, z) - v.y) <= 16 then
                        nodes[`{i},{j}`] = { x, z, smooth_ground(x, z), i, j }
                    end
                end
            end
        end
        local function can_join(a: { number }, b: { number }): boolean
            for t = 1, 7 do
                local x = math.floor(a[1] + (b[1] - a[1]) * t / 8)
                local z = math.floor(a[2] + (b[2] - a[2]) * t / 8)
                if wet(x, z) or core.biome(x, z) == "core:peaks" then
                    return false
                end
            end
            return true
        end
        -- Those reached from the middle along streets that can be laid.
        type Edge = { a: { number }, b: { number } }
        local edges: { Edge } = {}
        local seen: { [string]: boolean } = { ["0,0"] = true }
        local queue = { nodes["0,0"] }
        local head = 1
        while head <= #queue do
            local a = queue[head]
            head += 1
            for _, d in DIRS do
                local key2 = `{a[4] + d[1]},{a[5] + d[2]}`
                local b = nodes[key2]
                if b and can_join(a, b) then
                    if d[1] + d[2] > 0 then
                        table.insert(edges, { a = a, b = b })
                    end
                    if not seen[key2] then
                        seen[key2] = true
                        table.insert(queue, b)
                    end
                end
            end
        end
        -- Steps cut down until no street between two crossings is too steep.
        local changed = true
        while changed do
            changed = false
            for _, e in edges do
                if e.a[3] > e.b[3] + 12 then
                    e.a[3], changed = e.b[3] + 12, true
                elseif e.b[3] > e.a[3] + 12 then
                    e.b[3], changed = e.a[3] + 12, true
                end
            end
        end
        plan.square = queue[1][3]
        square.h0 = queue[1][3]
        for _, a in queue do
            if a[4] ~= 0 or a[5] ~= 0 then
                local r: Rect = { x0 = a[1] - 3, z0 = a[2] - 3, x1 = a[1] + 3, z1 = a[2] + 3, h0 = a[3] }
                table.insert(plan.streets, r)
                file_rect(taken, r)
            end
        end
        -- Where each avenue ends is where a road comes in.
        for _, d in DIRS do
            local i = 0
            while seen[`{(i + 1) * d[1]},{(i + 1) * d[2]}`] do
                i += 1
            end
            if i > 0 then
                local e = nodes[`{i * d[1]},{i * d[2]}`]
                table.insert(plan.tips, { e[1] + d[1] * 4, e[2] + d[2] * 4 })
            end
        end
        for _, e in edges do
            local along_x = e.b[1] ~= e.a[1]
            local hw = if (along_x and e.a[5] == 0) or (not along_x and e.a[4] == 0) then 3 else 1
            local from = (if e.a[4] == 0 and e.a[5] == 0 then half else 3) + 1
            local to = (if e.b[4] == 0 and e.b[5] == 0 then half else 3) + 1
            local sx, sz = if along_x then e.a[1] + from else e.a[1], if along_x then e.a[2] else e.a[2] + from
            local ex, ez = if along_x then e.b[1] - to else e.b[1], if along_x then e.b[2] else e.b[2] - to
            local r: Rect = { x0 = if along_x then sx else sx - hw, z0 = if along_x then sz - hw else sz,
                        x1 = if along_x then ex else ex + hw, z1 = if along_x then ez + hw else ez,
                        h0 = e.a[3], h1 = e.b[3], along_x = along_x }
            table.insert(plan.streets, r)
            file_rect(taken, r)
            table.insert(arms, { sx = sx, sz = sz, ux = if along_x then 1 else 0, uz = if along_x then 0 else 1,
                                 len = (if along_x then ex - sx else ez - sz) + 1, hw = hw, h0 = e.a[3], h1 = e.b[3] })
        end
    end

    local mask = bit32.band(bit32.rshift(v.h, 22), 15)
    if v.city then
        mask = 0
    elseif v.town then
        mask = 15
    elseif mask == 0 or mask == 1 or mask == 2 or mask == 4 or mask == 8 then
        mask = bit32.bor(mask, 5)   -- at least two
    end
    for i, d in DIRS do
        if bit32.band(mask, bit32.lshift(1, i - 1)) ~= 0 then
            local len = if v.town then 40 + hash(v.x, i, seed) % 17 else 24 + hash(v.x, i, seed) % 17
            local sx, sz = v.x + d[1] * 5, v.z + d[2] * 5
            len = trimmed(sx, sz, d[1], d[2], len)
            if len >= 8 then
                table.insert(arms, { sx = sx, sz = sz, ux = d[1], uz = d[2], len = len })
                table.insert(plan.tips, { sx + d[1] * len, sz + d[2] * len })
            end
        end
    end
    if v.town and not v.city then
        -- Cross streets, 12 each way, 18 and 36 along every arm.
        for i = 1, #arms do
            local a = arms[i]
            for _, at in { 18, 36 } do
                if at < a.len - 6 then
                    local cx, cz = a.sx + a.ux * at, a.sz + a.uz * at
                    for _, s in { 1, -1 } do
                        local px, pz = -a.uz * s, a.ux * s
                        local len = trimmed(cx + px * 2, cz + pz * 2, px, pz, 12)
                        if len >= 8 then
                            table.insert(arms, { sx = cx + px * 2, sz = cz + pz * 2, ux = px, uz = pz, len = len })
                        end
                    end
                end
            end
        end
    end
    for _, a in arms do
        if not v.city then
            local ex, ez = a.sx + a.ux * (a.len - 1), a.sz + a.uz * (a.len - 1)
            local r: Rect = { x0 = math.min(a.sx, ex) - 1, z0 = math.min(a.sz, ez) - 1, x1 = math.max(a.sx, ex) + 1,
                        z1 = math.max(a.sz, ez) + 1 }
            table.insert(plan.streets, r)
            file_rect(taken, r)
        end
    end

    -- Plots along both sides of every street, doors to the street.
    local smithy, tower, mine, hall, barracks = false, false, false, false, ver < 3
    local homes: { string } = if ver >= 3 then { "villages:scales", "villages:plans" } else {}
    for ai, a in arms do
        for _, s in { 1, -1 } do
            local px, pz = -a.uz * s, a.ux * s
            local along = 1
            while along < a.len do
                local r = hash(v.x + ai * 31 + s, v.z + along, seed + 0x9107)
                local ox, oz = a.sx + a.ux * along - v.x, a.sz + a.uz * along - v.z
                local kind, w, d = kind_for(v, r, smithy or v.city == true, tower or v.city == true, ver,
                                            if v.city then math.max(math.abs(ox), math.abs(oz)) / (v.r :: number) else 0)
                local mark: string? = nil
                -- Every village has its hall, on the first plot it fits, and its
                -- mine, on the first plot clear of the square.
                -- Then the merchant's and the builder's houses by it, and the
                -- watch's barracks at a street's far end, where the village
                -- is come into.
                if not hall and ver >= 2 then
                    kind, w, d = "hall", 9, 7
                elseif #homes > 0 then
                    kind, w, d, mark = "house", 5, 5, homes[1]
                elseif not smithy and ver >= 3 then
                    kind, w, d = "smithy", 7, 7   -- the crafter's
                elseif not barracks and along >= a.len - 20 then
                    kind, w, d = "barracks", 9, 7
                elseif not mine and along >= 10 then
                    kind, w, d = "mine", 7, 7
                end
                if along + w > a.len then
                    break
                end
                -- Corners of the footprint: `along` to along+w-1, 3 to 3+d-1 out.
                local off = (a.hw or 1) + 2
                local ax, az = a.sx + a.ux * along, a.sz + a.uz * along
                local bx, bz = ax + a.ux * (w - 1) + px * (off + d - 1), az + a.uz * (w - 1) + pz * (off + d - 1)
                ax, az = ax + px * off, az + pz * off
                local rect: Rect = { x0 = math.min(ax, bx), z0 = math.min(az, bz), x1 = math.max(ax, bx), z1 = math.max(az, bz) }
                local wide: Rect = { x0 = rect.x0 - 1, z0 = rect.z0 - 1, x1 = rect.x1 + 1, z1 = rect.z1 + 1 }

                local ok = true
                for tz = math.floor(wide.z0 / 32), math.floor(wide.z1 / 32) do
                    for tx = math.floor(wide.x0 / 32), math.floor(wide.x1 / 32) do
                        for _, o in taken[tx * 1048576 + tz] or {} do
                            ok = ok and not overlaps(wide, o)
                        end
                    end
                end

                -- The floor is the ground before the door, so the door opens onto
                -- the street; no corner more than 3 above or below it, none in water.
                local mid = along + (w - 1) // 2
                local floor = core.terrain_height(a.sx + a.ux * mid + px * 2, a.sz + a.uz * mid + pz * 2)
                if a.h0 then   -- a city's street: the door level with it
                    floor = math.floor(a.h0 + ((a.h1 :: number) - a.h0) * mid / math.max(1, a.len - 1) + 0.5)
                end
                if ok then
                    for _, c in { { rect.x0, rect.z0 }, { rect.x1, rect.z0 }, { rect.x0, rect.z1 }, { rect.x1, rect.z1 } } do
                        local g = core.terrain_height(c[1], c[2])
                        if g < SEA or wet(c[1], c[2]) or math.abs(g - floor) > (if v.city then 6 else 3) then
                            ok = false
                        end
                    end
                end

                if ok and floor > SEA then
                    table.insert(plan.buildings, { kind = kind, x0 = rect.x0, z0 = rect.z0, w = w, d = d,
                                                   t = turn_of(-px, -pz), floor = floor, h = r, ver = ver,
                                                   mark = mark } :: Building)
                    if mark ~= nil then
                        table.remove(homes, 1)
                    end
                    barracks = barracks or kind == "barracks"
                    file_rect(taken, wide)
                    smithy = smithy or kind == "smithy"
                    tower = tower or kind == "tower"
                    mine = mine or kind == "mine"
                    hall = hall or kind == "hall"
                    along += w
                    -- A lamp in the gap, on the doorstep row.
                    local lx, lz = a.sx + a.ux * along + px * (off - 1), a.sz + a.uz * along + pz * (off - 1)
                    local free = true
                    if not v.city then   -- a city's doorstep row is never another street
                        for _, st in plan.streets do
                            if lx >= st.x0 and lx <= st.x1 and lz >= st.z0 and lz <= st.z1 then
                                free = false
                            end
                        end
                    end
                    if free and along % 2 == 0 then
                        table.insert(plan.lamps, { lx, lz })
                    end
                    along += 2
                else
                    along += 2
                end
            end
        end
    end

    -- Every cell of the streets and the square, at heights carved to walk.
    if not v.city then   -- a city's are worked out a column at a time (city_cells)
        for _, st in plan.streets do
            for z = st.z0, st.z1 do
                for x = st.x0, st.x1 do
                    plan.paved[`{x},{z}`] = { x, z }
                KEPT += 1
                end
            end
        end
        carve(plan.paved)
    end

    local grid: { [number]: { Rect } } = {}
    for _, b in plan.buildings do
        local wide = b.t % 2 == 0
        file_rect(grid, { x0 = b.x0, z0 = b.z0, x1 = b.x0 + (if wide then b.w else b.d) - 1,
                          z1 = b.z0 + (if wide then b.d else b.w) - 1 })
    end
    plan.houses = grid
    KEPT += #plan.buildings + #plan.streets + #plan.lamps

    core.log(`villages: {if v.city then "city" elseif v.town then "town" else "village"} at {v.x} {v.y} {v.z}, `
        .. `{#plan.buildings} buildings, {#arms} streets, {#plan.lamps} lamps`)
    PLAN[key] = plan

    local x1, z1, x2, z2 = v.x, v.z, v.x, v.z
    for _, st in plan.streets do
        x1, z1, x2, z2 = math.min(x1, st.x0), math.min(z1, st.z0), math.max(x2, st.x1), math.max(z2, st.z1)
    end
    for _, b in plan.buildings do
        local wide = b.t % 2 == 0
        x1, z1 = math.min(x1, b.x0), math.min(z1, b.z0)
        x2 = math.max(x2, b.x0 + (if wide then b.w else b.d) - 1)
        z2 = math.max(z2 :: number, b.z0 + (if wide then b.d else b.w) - 1)
    end
    if not told_extent[key] then
        told_extent[key] = true
        tell_extent(v.rx, v.rz, x1 :: number, z1 :: number, x2 :: number, z2 :: number)
        if ready then
            core.storage_set(`extent {key}`, `{x1},{z1},{x2},{z2}`)
            local all = core.storage_get("extents")
            if not string.find(`;{all};`, `;{key};`, 1, true) then
                core.storage_set("extents", if all == "" then key else `{all};{key}`)
            end
        end
    end
    return plan
end

-- ------------------------------------------------------------ paths

-- Paths join the settlements into a NETWORK (2026-10-29): two are joined
-- when no third is nearer to both than they are to each other -- so each has
-- two or three neighbours and from any one the others can be walked to -- and
-- one with none such is joined to its nearest. A path is found on a coarse
-- grid (path_between), then pulled straight where the land lets it and
-- rounded at its bends, and paved by the land it crosses: sandstone in the
-- desert, cobblestone near a town, gravel in the cold and up high, beaten
-- earth elsewhere, its edges ragged. A signpost stands where it leaves each
-- end, saying where it goes and how far; a milestone with a lantern every
-- 100 nodes, and lanterns on posts near the villages.
--
-- A world whose paths were laid before keeps the old ones (storage "path
-- version" 1): each settlement to its nearest, the grid's points as found,
-- beaten earth -- or its new paths would end at the edge of what was made.

-- A path: the points it turns at, first and last where it leaves the two
-- settlements, every cell it paves as { x, z, height }, the way along it a
-- point every 4 nodes (for caravans, mods/villagers), and what stands beside
-- it: { x, z, kind, text, facing, height }.
-- A highway (city to city, wide and long) keeps no cells: `knots` is the height
-- at each point of `line`, and each column lays its own stretch (highway_cells).
type Path = { points: { { number } }, cells: { [string]: { number } }, line: { { number } },
              deco: { { any } }, a: Village, b: Village, len: number, knots: { number }?,
              near: { [number]: { number } }?, by_col: { [number]: { { number } } }? }

local function said_of(v: Village): string
    return `the {if v.city then "city" elseif v.town then "town" else "village"} at {v.x} {v.z}`
end


local PATH: { [string]: Path | false } = {}

-- Where a path comes into a settlement: past the end of its street that is
-- nearest the other one, so it joins a street rather than a back wall. The
-- square if no street left it.
local function door_of(v: Village, other: Village, seed: number): (number, number)
    local best_x, best_z, best_d = v.x, v.z, math.huge
    for _, t in plan_of(v, seed).tips do
        local d = (t[1] - other.x) ^ 2 + (t[2] - other.z) ^ 2
        if d < best_d then
            best_x, best_z, best_d = t[1], t[2], d
        end
    end
    return best_x, best_z
end

-- The path between two settlements, found on a grid of 8 by 8 cells over the
-- box round the two ends (96 more every way, which keeps it within a region
-- of the squares): the cheapest way by A*, where a step costs its length, more
-- for climbing, and more again over water (a bridge), and a cell of the peaks,
-- the sea or the ocean cannot be crossed. nil if they wall one square off from
-- the other.
local CELL_ROAD = 8
local MARGIN_ROAD = 96
local MARGIN_HIGHWAY = 256
-- Paths that may still be worked out now: a route asked for in a tick (not
-- a column being made) works out two at most, and leaves the rest for later.
local ALLOW = math.huge

local function path_between(a: Village, b: Village, seed: number): Path?
    if a.rx > b.rx or (a.rx == b.rx and a.rz > b.rz) then
        a, b = b, a
    end
    local key = `{a.rx},{a.rz}:{b.rx},{b.rz}`
    local cached = PATH[key]
    if cached ~= nil then
        return if cached then cached else nil
    end
    if ALLOW <= 0 then
        return nil
    end
    ALLOW -= 1

    local highway = a.city == true and b.city == true
    local CELL = if highway then 64 else CELL_ROAD
    local MARGIN = if highway then MARGIN_HIGHWAY else MARGIN_ROAD
    local ax, az = door_of(a, b, seed)
    local bx, bz = door_of(b, a, seed)
    local x0 = math.min(ax, bx) - MARGIN
    local z0 = math.min(az, bz) - MARGIN
    local nx = (math.max(ax, bx) + MARGIN - x0) // CELL + 1
    local nz = (math.max(az, bz) + MARGIN - z0) // CELL + 1

    local start, goal = -1, -1      -- the two ends' cells: always crossable
    local height: { [number]: number } = {}   -- false for the peaks, by cell index
    local damp: { [number]: boolean } = {}     -- under water: a bridge
    local function ground(i: number): number
        local g = height[i]
        if g == nil then
            local x, z = x0 + (i % nx) * CELL + CELL // 2, z0 + (i // nx) * CELL + CELL // 2
            damp[i] = wet(x, z)
            local land = core.biome(x, z)
            -- A highway goes over the mountains (cut down into a pass, see the
            -- knots) and bridges the water; only a road goes round.
            if highway and (land == "core:ocean" or land == "core:sea") then
                damp[i] = true
            end
            g = if (land == "core:peaks" or land == "core:ocean" or land == "core:sea") and not highway
                    and i ~= start and i ~= goal then -1
                else core.terrain_height(x, z)
            if PATHS_V >= 3 then   -- not through a city that is neither end
                local c = city_over(x, z, x, z, seed)
                if c and c ~= a and c ~= b then
                    g = -1
                end
            end
            if land == "core:gorge" then
                g, damp[i] = rim(x, z), true   -- a bridge across it
            end
            height[i] = g
        end
        return g
    end
    local function cell(x: number, z: number): number
        return ((z - z0) // CELL) * nx + (x - x0) // CELL
    end

    local from, to = cell(ax, az), cell(bx, bz)
    start, goal = from, to
    local tx, tz = to % nx, to // nx
    -- A highway's cells are coarse; it need not be the very cheapest.
    local greed = if highway then 1.6 else 1.0
    local function guess(i: number): number
        return math.sqrt((i % nx - tx) ^ 2 + (i // nx - tz) ^ 2) * greed
    end

    -- A binary heap, as two arrays: a table for every entry would leave
    -- megabytes of garbage behind a long search, and a mod's memory is capped.
    local hf: { number } = {}
    local hi: { number } = {}
    local hn = 0
    local function push(f: number, i: number)
        hn += 1
        local k = hn
        hf[k], hi[k] = f, i
        while k > 1 and hf[k // 2] > hf[k] do
            local p = k // 2
            hf[k], hf[p], hi[k], hi[p] = hf[p], hf[k], hi[p], hi[k]
            k = p
        end
    end
    local function pop(): number
        local top = hi[1]
        hf[1], hi[1] = hf[hn], hi[hn]
        hf[hn], hi[hn] = nil, nil
        hn -= 1
        local k = 1
        while true do
            local l, r, m = 2 * k, 2 * k + 1, k
            if l <= hn and hf[l] < hf[m] then m = l end
            if r <= hn and hf[r] < hf[m] then m = r end
            if m == k then break end
            hf[k], hf[m], hi[k], hi[m] = hf[m], hf[k], hi[m], hi[k]
            k = m
        end
        return top
    end

    local cost: { [number]: number } = { [from] = 0 }
    local came: { [number]: number } = {}
    push(guess(from), from)
    while hn > 0 do
        local i = pop()
        if i == to then
            break
        end
        local ix, iz = i % nx, i // nx
        local gi = ground(i)
        for dz = -1, 1 do
            for dx = -1, 1 do
                local jx, jz = ix + dx, iz + dz
                if (dx ~= 0 or dz ~= 0) and jx >= 0 and jz >= 0 and jx < nx and jz < nz then
                    local j = jz * nx + jx
                    local gj = ground(j)
                    if gj >= 0 then
                        local step = if dx ~= 0 and dz ~= 0 then 1.414 else 1.0
                        local c = cost[i] + step + math.abs(gj - gi) ^ 2 * 0.25 + (if damp[j] then 3 else 0)
                        if c < (cost[j] or math.huge) then
                            cost[j] = c
                            came[j] = i
                            push(c + guess(j), j)
                        end
                    end
                end
            end
        end
    end

    local found: Path | false = false
    if cost[to] then
        local pts = { { bx, bz } }
        local i = came[to]
        while i ~= nil and i ~= from do
            table.insert(pts, 1, { x0 + (i % nx) * CELL + CELL // 2, z0 + (i // nx) * CELL + CELL // 2 })
            i = came[i]
        end
        table.insert(pts, 1, { ax, az })

        if PATHS_V >= 2 then
            -- Pulled straight across the grid's cells where the land lets it
            -- (nothing it cannot cross, no water the found way did not cross, a
            -- climb of 2 at most in 4 nodes), 48 nodes at most at a time, so it
            -- still winds with the land; then its bends rounded off twice.
            local function clear(p: { number }, q: { number }): boolean
                local n = math.max(1, math.ceil(math.sqrt((q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2) / 4))
                local last = nil
                for t = 0, n do
                    local x = math.floor(p[1] + (q[1] - p[1]) * t / n)
                    local z = math.floor(p[2] + (q[2] - p[2]) * t / n)
                    local i = cell(x, z)
                    local g = ground(i)
                    if g < 0 or (damp[i] and t > 0 and t < n) or (last and math.abs(g - last) > 2) then
                        return false
                    end
                    last = g
                end
                return true
            end
            local pulled = { pts[1] }
            local at = 1
            while at < #pts do
                local j = math.min(#pts, at + 6)
                while j > at + 1 and not clear(pts[at], pts[j]) do
                    j -= 1
                end
                table.insert(pulled, pts[j])
                at = j
            end
            for _ = 1, 2 do
                local round = { pulled[1] }
                for k = 1, #pulled - 1 do
                    local p, q = pulled[k], pulled[k + 1]
                    table.insert(round, { p[1] * 0.75 + q[1] * 0.25, p[2] * 0.75 + q[2] * 0.25 })
                    table.insert(round, { p[1] * 0.25 + q[1] * 0.75, p[2] * 0.25 + q[2] * 0.75 })
                end
                table.insert(round, pulled[#pulled])
                pulled = round
            end
            pts = pulled
        end

        -- Two wide along the points, except inside a house of either end.
        local plans = { plan_of(a, seed).houses, plan_of(b, seed).houses }
        local cells: { [string]: { number } } = {}
        local function put(cx: number, cz: number)
            local k = col_key(cx, cz)
            for _, grid in plans do
                for _, r in (grid :: { [number]: { Rect } })[k] or {} do
                    if cx >= r.x0 and cx <= r.x1 and cz >= r.z0 and cz <= r.z1 then
                        return
                    end
                end
            end
            cells[`{cx},{cz}`] = { cx, cz }
        end
        -- The way along it, a point every 4 nodes, and how long it is.
        local line: { { number } } = {}
        local len, next_at = 0, 0
        for k = 1, #pts - 1 do
            local px, pz, qx, qz = pts[k][1], pts[k][2], pts[k + 1][1], pts[k + 1][2]
            local seg = math.sqrt((qx - px) ^ 2 + (qz - pz) ^ 2)
            local steps = math.max(1, math.ceil(seg * 2))
            for t = 0, steps do
                local x, z = px + (qx - px) * t / steps, pz + (qz - pz) * t / steps
                if highway then
                    -- Its cells are laid a column at a time.
                elseif PATHS_V >= 2 then
                    -- About 2.3 wide, to 3.5 here and there: a ragged edge.
                    for dz = -2, 2 do
                        for dx = -2, 2 do
                            local cx, cz = math.floor(x) + dx, math.floor(z) + dz
                            local d = math.sqrt((cx + 0.5 - x) ^ 2 + (cz + 0.5 - z) ^ 2)
                            if d <= 1.15 or (d <= 1.75 and hash(cx, cz, 0x5EED) % 3 ~= 0) then
                                put(cx, cz)
                            end
                        end
                    end
                else
                    local cx, cz = math.floor(x), math.floor(z)
                    put(cx, cz)
                    put(cx + 1, cz)
                    put(cx, cz + 1)
                end
                local here = len + seg * t / steps
                if here >= next_at then
                    table.insert(line, { math.floor(x) + 0.5, math.floor(z) + 0.5, here })
                    next_at += 4
                end
            end
            len += seg
        end
        table.insert(line, { bx + 0.5, bz + 0.5, len })
        carve(cells)
        local by_col: { [number]: { { number } } } = {}
        for _, c in cells do
            local k = col_key(c[1], c[2])
            by_col[k] = by_col[k] or {}
            table.insert(by_col[k], c)
            KEPT += 1
        end
        found = { points = pts, cells = cells, line = line, deco = {}, a = a, b = b, len = len, by_col = by_col } :: Path
        local knots: { number }? = nil
        if highway then
            -- The height at each point: the land smoothed, a bridge's deck over
            -- water, over a gorge at its rims; then no steeper than 2 in 4.
            local h: { number } = {}
            for k, l in line do
                local x, z = math.floor(l[1]), math.floor(l[2])
                h[k] = smooth_ground(x, z)
                if wet(x, z) then
                    h[k] = math.max(h[k], water_top(x, z) + 4)
                elseif core.biome(x, z) == "core:gorge" then
                    h[k] = math.max(h[k], rim(x, z))
                end
            end
            for k = 2, #h do
                h[k] = math.min(h[k], h[k - 1] + 2)
            end
            for k = #h - 1, 1, -1 do
                h[k] = math.min(h[k], h[k + 1] + 2)
            end
            local near: { [number]: { number } } = {}
            for k, l in line do
                local key2 = col_key(l[1], l[2])
                near[key2] = near[key2] or {}
                table.insert(near[key2], k)
            end
            found.knots, found.near = h, near
            KEPT += #h
            knots = h
        end
        if PATHS_V >= 2 then
            -- What stands beside it, to its right going from a to b, 2.6 out.
            local deco = found.deco
            local function beside(k: number, kind: string, text: string, back: boolean): boolean
                local p, q = line[math.max(1, k - 1)], line[math.min(#line, k + 1)]
                local ux, uz = q[1] - p[1], q[2] - p[2]
                local l = math.sqrt(ux * ux + uz * uz)
                if l < 0.01 then
                    return false
                end
                local nx, nz = -uz / l, ux / l
                if back then
                    nx, nz = -nx, -nz
                end
                local out = if knots then 4.6 else 2.6
                local sx, sz = math.floor(line[k][1] + nx * out), math.floor(line[k][2] + nz * out)
                local on = if knots then { 0, 0, (knots :: { number })[k] }
                           else cells[`{math.floor(line[k][1])},{math.floor(line[k][2])}`]
                if cells[`{sx},{sz}`] or on == nil then
                    return false
                end
                -- A signpost where it can stand (the test the placing below
                -- makes): not over water, not over a drop, so that a path
                -- ending on a bridge has its sign where the bridge lands.
                if kind == "sign" and (wet(sx, sz) or math.abs(core.terrain_height(sx, sz) - on[3]) > 4) then
                    return false
                end
                -- Facing the way, as a sign is turned to whoever put it up.
                local facing = if math.abs(nx) > math.abs(nz) then (if nx > 0 then 3 else 1)
                               else (if nz > 0 then 2 else 0)
                table.insert(deco, { sx, sz, kind, text, facing, on[3] })
                return true
            end
            local n = #line
            if n >= 6 then
                -- Nearest the end that can hold one, no further in than a
                -- third of the way.
                local reach = math.max(3, math.floor(n / 3))
                for k = 3, reach do
                    if beside(k, "sign", `To {said_of(b)}: {math.floor(len)} nodes`, false) then
                        break
                    end
                end
                for k = n - 2, n + 1 - reach, -1 do
                    if beside(k, "sign", `To {said_of(a)}: {math.floor(len)} nodes`, true) then
                        break
                    end
                end
            end
            for k = 2, n - 1 do
                local at = line[k][3]
                local mile = math.floor(at / 100) ~= math.floor(line[k - 1][3] / 100)
                if mile and at > 30 and len - at > 30 then
                    beside(k, "mile", "", k % 2 == 0)
                elseif (at < 40 or len - at < 40) and k % 4 == 0 and k > 4 and k < n - 4 then
                    beside(k, "lamp", "", k % 8 == 0)
                end
            end
        end
        core.log(`villages: path {a.x} {a.z} to {b.x} {b.z}, {#pts} points`)
    end
    PATH[key] = found
    return if found then found else nil
end

local LINK: { [string]: Path | false } = {}
local LINKS: { [string]: { Path } } = {}

-- Whether two settlements are neighbours in the network: no third nearer to
-- both than they are to each other, among those within two regions of
-- either -- the same answer whichever of the two asks.
local LINKED: { [string]: boolean } = {}
local function linked(a: Village, b: Village, seed: number): boolean
    local key = if a.x < b.x or (a.x == b.x and a.z < b.z) then `{a.x},{a.z},{b.x},{b.z}` else `{b.x},{b.z},{a.x},{a.z}`
    local known = LINKED[key]
    if known ~= nil then
        return known
    end
    local d = (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2
    if d > 720 * 720 then
        LINKED[key] = false
        return false
    end
    local looked: { [Village]: boolean } = {}
    for _, e in { a, b } do
        for dz = -2, 2 do
            for dx = -2, 2 do
                local w = village_of(e.rx + dx, e.rz + dz, seed)
                if w and w ~= a and w ~= b and not looked[w] then
                    looked[w] = true
                    if (a.x - w.x) ^ 2 + (a.z - w.z) ^ 2 < d and (b.x - w.x) ^ 2 + (b.z - w.z) ^ 2 < d then
                        LINKED[key] = false
                        return false
                    end
                end
            end
        end
    end
    LINKED[key] = true
    return true
end

-- Two cities are neighbours when no third is nearer to both.
local function city_linked(a: Village, b: Village, seed: number): boolean
    local key = if a.x < b.x or (a.x == b.x and a.z < b.z) then `c{a.x},{a.z},{b.x},{b.z}` else `c{b.x},{b.z},{a.x},{a.z}`
    local known = LINKED[key]
    if known ~= nil then
        return known
    end
    local d = (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2
    local size = CITY_CELL * REGION
    for _, e in { a, b } do
        local cx, cz = math.floor(e.x / size), math.floor(e.z / size)
        for dz = -2, 2 do
            for dx = -2, 2 do
                local w = city_of(cx + dx, cz + dz, seed)
                if w and w ~= a and w ~= b
                    and (a.x - w.x) ^ 2 + (a.z - w.z) ^ 2 < d and (b.x - w.x) ^ 2 + (b.z - w.z) ^ 2 < d then
                    LINKED[key] = false
                    return false
                end
            end
        end
    end
    LINKED[key] = true
    return true
end

-- Where two paths meet away from a settlement: a signpost beside the first
-- cell they share (the same one whichever column asks), its lines the ways on.
local CROSS: { [string]: { any } | false } = {}
local function crossing(p: Path, q: Path): { any }?
    local function name(r: Path): string
        return `{r.a.x},{r.a.z},{r.b.x},{r.b.z}`
    end
    if name(p) > name(q) then
        p, q = q, p
    end
    local key = `{name(p)};{name(q)}`
    local cached = CROSS[key]
    if cached ~= nil then
        return if cached then cached else nil
    end
    local ends = { p.a, p.b, q.a, q.b }
    local best: { number }? = nil
    local road: Path? = if p.knots and not q.knots then q elseif q.knots and not p.knots then p else nil
    local way: Path? = if road == p then q elseif road == q then p else nil
    if road then
        -- A road across a highway: walk the highway, a node at a time.
        local line, cells = (way :: Path).line, (road :: Path).cells
        for k = 1, #line - 1 do
            for t = 0, 3 do
                local c = cells[`{math.floor(line[k][1] + (line[k + 1][1] - line[k][1]) * t / 4)},{
                                  math.floor(line[k][2] + (line[k + 1][2] - line[k][2]) * t / 4)}`]
                if c and not best then
                    local clear = true
                    for _, e in ends do
                        clear = clear and (e.x - c[1]) ^ 2 + (e.z - c[2]) ^ 2 >= 48 * 48
                    end
                    if clear then
                        best = c
                    end
                end
            end
        end
    end
    for k, c in (if road or p.knots or q.knots then {} else p.cells) do
        if q.cells[k] and (best == nil or c[1] < best[1] or (c[1] == best[1] and c[2] < best[2])) then
            local clear = true
            for _, e in ends do
                clear = clear and (e.x - c[1]) ^ 2 + (e.z - c[2]) ^ 2 >= 48 * 48
            end
            if clear then
                best = c
            end
        end
    end
    local found: { any } | false = false
    if best then
        local b = best :: { number }
        local lines, said = { "Crossroads" }, {}
        for _, r in { p, q } do
            local along, nearest = 0, math.huge
            for _, l in r.line do
                local d = (l[1] - b[1]) ^ 2 + (l[2] - b[2]) ^ 2
                if d < nearest then
                    nearest, along = d, l[3]
                end
            end
            for _, dest in { { r.a, along }, { r.b, r.len - along } } do
                local v, n = dest[1] :: Village, dest[2] :: number
                if not said[v] then
                    said[v] = true
                    -- A path stops at the edge of the streets; the place is further on.
                    n = math.max(n, math.sqrt((v.x - b[1]) ^ 2 + (v.z - b[2]) ^ 2))
                    table.insert(lines, `To {said_of(v)}: {math.floor(n)} nodes`)
                end
            end
        end
        for r = (if road then 6 else 3), (if road then 9 else 6) do
            for _, d in { { r, 0 }, { -r, 0 }, { 0, r }, { 0, -r }, { r, r }, { -r, r }, { r, -r }, { -r, -r } } do
                local sx, sz = b[1] + d[1], b[2] + d[2]
                if not found and not p.cells[`{sx},{sz}`] and not q.cells[`{sx},{sz}`] then
                    local facing = if math.abs(d[1]) > math.abs(d[2]) then (if d[1] > 0 then 3 else 1)
                                   else (if d[2] > 0 then 2 else 0)
                    found = { sx, sz, "sign", table.concat(lines, "\n"), facing, b[3] }
                end
            end
        end
    end
    CROSS[key] = found
    return if found then found else nil
end

-- A settlement's path: to the nearest one in the eight regions round it that a
-- path can reach without crossing the peaks.
local function link(v: Village, seed: number): Path?
    local key = `{v.rx},{v.rz}`
    local cached = LINK[key]
    if cached ~= nil then
        return if cached then cached else nil
    end
    local near: { Village } = {}
    for dz = -1, 1 do
        for dx = -1, 1 do
            local o = village_of(v.rx + dx, v.rz + dz, seed)
            if o and o ~= v then
                table.insert(near, o)
            end
        end
    end
    table.sort(near, function(a: Village, b: Village): boolean
        return (a.x - v.x) ^ 2 + (a.z - v.z) ^ 2 < (b.x - v.x) ^ 2 + (b.z - v.z) ^ 2
    end)
    local found: Path | false = false
    for _, o in near do
        local p = path_between(v, o, seed)
        if p then
            found = p
            break
        end
    end
    if found or ALLOW > 0 then
        LINK[key] = found
    end
    return if found then found else nil
end

-- A settlement's paths in the network (link, for a world that keeps the old
-- ones): to each neighbour in the eight regions round it that is linked and
-- that a path reaches; its nearest when there is none.
-- With `ctx` (a column being made), only the paths that may cross it are
-- worked out -- each is worked out once and kept, but a column has a budget.
local function links(v: Village, seed: number, ctx: any?): { Path }
    local key = `{v.rx},{v.rz}`
    local cached = LINKS[key]
    if cached then
        return cached
    end
    local out: { Path } = {}
    local whole, any = true, false
    if v.city then
        -- A highway to each neighbouring city no third is nearer to both of.
        local size = CITY_CELL * REGION
        local cx, cz = math.floor(v.x / size), math.floor(v.z / size)
        for dz = -2, 2 do
            for dx = -2, 2 do
                local o = city_of(cx + dx, cz + dz, seed)
                if o and o ~= v and city_linked(v, o, seed) then
                    local near = ctx == nil or (
                        math.min(v.x, o.x) - MARGIN_HIGHWAY - 272 <= ctx.max_x
                        and math.max(v.x, o.x) + MARGIN_HIGHWAY + 272 >= ctx.min_x
                        and math.min(v.z, o.z) - MARGIN_HIGHWAY - 272 <= ctx.max_z
                        and math.max(v.z, o.z) + MARGIN_HIGHWAY + 272 >= ctx.min_z)
                    local p = if near then path_between(v, o, seed) else nil
                    if p then
                        table.insert(out, p)
                    else
                        whole = whole and near and ALLOW > 0
                    end
                end
            end
        end
    end
    if PATHS_V >= 2 then
        local reach = if PATHS_V >= 3 then 3 else 1
        for dz = -reach, reach do
            for dx = -reach, reach do
                local o = village_of(v.rx + dx, v.rz + dz, seed)
                if o and o ~= v and not (v.city and o.city) and linked(v, o, seed) then
                    any = true
                    local pad = MARGIN_ROAD + math.max(v.r or 64, o.r or 64) + 16
                    local near = ctx == nil or (
                        math.min(v.x, o.x) - pad <= ctx.max_x and math.max(v.x, o.x) + pad >= ctx.min_x
                        and math.min(v.z, o.z) - pad <= ctx.max_z and math.max(v.z, o.z) + pad >= ctx.min_z)
                    if near then
                        local p = path_between(v, o, seed)
                        if p then
                            table.insert(out, p)
                        elseif ALLOW <= 0 then
                            whole = false   -- not worked out yet
                        end
                    else
                        whole = false
                    end
                end
            end
        end
    end
    -- None such (or the old paths): to its nearest.
    if not any then
        local p = link(v, seed)
        if p then
            table.insert(out, p)
        end
    end
    if whole then
        LINKS[key] = out
    end
    return out
end

-- The way between two settlements along the network, as the points of the
-- paths walked one after another; the fewest paths, then the shortest, three
-- at most. nil when the network does not join them.
local function route(a: Village, b: Village, seed: number): { { number } }?
    local best: { Path }? = nil
    local best_len = math.huge
    local function walk(v: Village, via: { Path }, len: number)
        if v == b then
            if len < best_len then
                best, best_len = table.clone(via), len
            end
            return
        end
        if #via >= 3 or len >= best_len then
            return
        end
        for _, p in links(v, seed) do
            local o = if p.a == v then p.b else p.a
            if table.find(via, p) == nil then
                table.insert(via, p)
                walk(o, via, len + p.len)
                table.remove(via)
            end
        end
    end
    walk(a, {}, 0)
    if best == nil then
        return nil
    end
    local out: { { number } } = {}
    local at = a
    for _, p in best do
        local from, to, step = 1, #p.line, 1
        if p.b == at then
            from, to, step = #p.line, 1, -1
        end
        for k = from, to, step do
            table.insert(out, { p.line[k][1], p.line[k][2] })
        end
        at = if p.a == at then p.b else p.a
    end
    return out
end

-- Asked for by mods/villagers' caravans: the way from one region's
-- settlement to another's, told back at once as "x,z;x,z;..." ("" for none).
core.event.define("villages:route_ask", { fields = { rx1 = "number", rz1 = "number", rx2 = "number", rz2 = "number" },
                                         cancellable = false })
core.event.define("villages:route", { fields = { rx1 = "number", rz1 = "number", rx2 = "number", rz2 = "number",
                                               points = "string" }, cancellable = false })
core.event.on("villages:route_ask", function(ev)
    local seed = SEED
    local a = seed and village_of(ev.rx1, ev.rz1, seed :: number)
    local b = seed and village_of(ev.rx2, ev.rz2, seed :: number)
    ALLOW = 2
    local pts = if a and b then route(a, b, seed :: number) else nil
    ALLOW = math.huge
    local parts = {}
    for _, q in pts or {} do
        table.insert(parts, `{math.floor(q[1])},{math.floor(q[2])}`)
    end
    core.event.emit("villages:route", { rx1 = ev.rx1, rz1 = ev.rz1, rx2 = ev.rx2, rz2 = ev.rz2,
                                        points = table.concat(parts, ";") })
end)

-- A signpost's words, written into the sign once its cell is there to write
-- in: kept until then ("x,y,z" -> text), in storage once it is read.
local SIGNS_DUE: { [string]: string } = {}
local function keep_signs()
    if not ready then
        return
    end
    local parts = {}
    for k, t in SIGNS_DUE do
        table.insert(parts, `{k}|{t}`)
    end
    core.storage_set("signs due", table.concat(parts, ";"))
end
-- Every settlement within 96 of a player, on their map (maps:pin, orange).
local pinned: { [string]: { [string]: boolean } } = {}
local pins_at = 0.0
core.event.on("core:tick", function(ev)
    pins_at += ev.dt
    if pins_at < 3 or SEED == nil then
        return
    end
    pins_at = 0
    for _, p in core.players() do
        local x, _, z = core.player_pos(p)
        if x and z then
            local who = core.player_name(p)
            pinned[who] = pinned[who] or {}
            local rx, rz = math.floor(x / REGION), math.floor(z / REGION)
            for dz = -1, 1 do
                for dx = -1, 1 do
                    local v = village_of(rx + dx, rz + dz, SEED :: number)
                    local key = `{rx + dx},{rz + dz}`
                    if v and not pinned[who][key] and (v.x - x) ^ 2 + (v.z - z) ^ 2 < 96 * 96 then
                        pinned[who][key] = true
                        core.event.emit("maps:pin", { player = p, label = `village {key}`, x = v.x, z = v.z, colour = 4 })
                    end
                end
            end
        end
    end
end)

local signs_at = 0.0
core.event.on("core:tick", function(ev)
    signs_at += ev.dt
    if signs_at < 2 or next(SIGNS_DUE) == nil then
        return
    end
    signs_at = 0
    local sign = id("building:oak_standing_sign")
    local done = false
    for k, t in SIGNS_DUE do
        local x, y, z = string.match(k, "^(-?%d+),(-?%d+),(-?%d+)$")
        local cx, cy, cz = tonumber(x) :: number, tonumber(y) :: number, tonumber(z) :: number
        if core.loaded(cx, cy, cz) then
            if core.get_block(cx, cy, cz) == sign and core.meta_get(cx, cy, cz, "text") == "" then
                core.meta_set(cx, cy, cz, "text", t)
            end
            SIGNS_DUE[k] = nil
            done = true
        end
    end
    if done then
        keep_signs()
    end
end)

-- ------------------------------------------------------------ building blocks

local function owns(ctx, x: number, z: number): boolean
    return x >= ctx.min_x and x <= ctx.max_x and z >= ctx.min_z and z <= ctx.max_z
end

-- What a way paved with a block climbs by: a stair and a slab of the same.
local STEPS_OF = {
    ["gravel:gravel"] = "gravel", ["rocks:cobblestone"] = "cobblestone",
    ["rocks:smooth_stone"] = "smooth_stone", ["rocks:coarse_dirt"] = "coarse_dirt", ["timber:planks"] = "oak",
    ["rocks:sandstone"] = "sandstone",
}

-- A cell of a street or a path with its surface at h (see carve): its top
-- block paved, or planks on the water, the ground made up under it where
-- the way runs higher than the land, and the air above it cleared of grass,
-- trees and whatever ground was cut away. Where a neighbour in `set` is a
-- step higher, a stair of the way's own block climbs to it -- its high half
-- towards that neighbour -- or a slab where more than one way is higher.
local function fence(mask: number): number
    return id(if mask == 0 then "building:oak_fence" else `building:oak_fence_{mask}`)
end

-- Over water, or four and more over the ground (a gorge), a cell is a
-- bridge's: its deck of planks, the water or the air left under it but for a
-- log down to the ground now and then, and on each side of it that is no part
-- of the way and as low, a fence on a plank of its own.
local function low(x: number, z: number, h: number): boolean
    return wet(x, z) or h - core.terrain_height(x, z) >= 4
end
local function rail(set: { [string]: { number } }, x: number, z: number, h: number): boolean
    if set[`{x},{z}`] or not low(x, z, h) then
        return false
    end
    for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
        local n = set[`{x + d[1]},{z + d[2]}`]
        if n and low(n[1], n[2], n[3]) then
            return true
        end
    end
    return false
end

local function pave(ctx, x: number, z: number, block: number, h: number, set: { [string]: { number } })
    local g = core.terrain_height(x, z)
    local bridge = low(x, z, h)
    if bridge then
        block = id("timber:planks")   -- a bridge
        for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
            local rx, rz = x + d[1], z + d[2]
            if owns(ctx, rx, rz) and rail(set, rx, rz, h) then
                local mask = 0
                for bitv, o in { [1] = { 1, 0 }, [2] = { -1, 0 }, [4] = { 0, 1 }, [8] = { 0, -1 } } do
                    if rail(set, rx + o[1], rz + o[2], h) then
                        mask += bitv
                    end
                end
                core.set_block(rx, h - 1, rz, block)
                core.set_block(rx, h, rz, fence(mask))
                for y = h + 1, h + 4 do
                    core.set_block(rx, y, rz, 0)
                end
            end
        end
    end
    if not owns(ctx, x, z) then
        return
    end
    if not bridge then
        for y = g, h - 2 do
            core.set_block(x, y, z, block)
        end
    elseif hash(x, z, 0xB41D6E) % 5 == 0 then
        for y = g, h - 2 do
            core.set_block(x, y, z, id("timber:log"))   -- a pier
        end
    end
    core.set_block(x, h - 1, z, block)
    for y = h, math.max(g, h) + 8 do
        core.set_block(x, y, z, 0)
    end

    local up: { { number } } = {}
    for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
        local n = set[`{x + d[1]},{z + d[2]}`]
        if n and n[3] == h + 1 then
            table.insert(up, d)
        end
    end
    local kind = STEPS_OF[core.node_name(block)]
    if #up == 0 or kind == nil then
        return
    end
    if #up == 1 and id(`steps:{kind}_stair`) ~= 0 then
        core.set_block(x, h, z, id(`steps:{kind}_stair`))
        core.set_facing(x, h, z, turn_of(up[1][1], up[1][2]))
    elseif id(`steps:{kind}_slab`) ~= 0 then
        core.set_block(x, h, z, id(`steps:{kind}_slab`))
    end
end

-- A cell of a building's own frame in the world.
local function at(b: Building, lx: number, lz: number): (number, number)
    if b.t == 0 then
        return b.x0 + lx, b.z0 + lz
    elseif b.t == 1 then
        return b.x0 + lz, b.z0 + b.w - 1 - lx
    elseif b.t == 2 then
        return b.x0 + b.w - 1 - lx, b.z0 + b.d - 1 - lz
    end
    return b.x0 + b.d - 1 - lz, b.z0 + lx
end

type Put = (lx: number, y: number, lz: number, block: number, facing: number?) -> ()

local function putter(ctx, b: Building): Put
    return function(lx: number, y: number, lz: number, block: number, facing: number?)
        local x, z = at(b, lx, lz)
        if owns(ctx, x, z) then
            core.set_block(x, y, z, block)
            if facing then
                -- A wallmounted block's byte is the face it looks out of
                -- (timber:rungs), not a turn: the front, +Z unturned, goes to
                -- +Z, +X, -Z, -X.
                local t = (facing + b.t) % 4
                core.set_facing(x, y, z, if core.node_turns(block) == 6 then ({ [0] = 4, 0, 5, 1 })[t] else t)
            end
        end
    end
end

-- The ground under a footprint levelled to the floor: a foundation where the
-- ground is lower, the hill taken away where it is higher, and air up to `top`.
local function level(ctx, b: Building, ring: number, inside: number, top: number)
    for lz = 0, b.d - 1 do
        for lx = 0, b.w - 1 do
            local x, z = at(b, lx, lz)
            if owns(ctx, x, z) then
                local g = core.terrain_height(x, z)
                for y = g - 1, b.floor - 2 do
                    core.set_block(x, y, z, ring)
                end
                local edge = lx == 0 or lz == 0 or lx == b.w - 1 or lz == b.d - 1
                core.set_block(x, b.floor - 1, z, if edge then ring else inside)
                for y = b.floor, top do
                    core.set_block(x, y, z, 0)
                end
            end
        end
    end
end

-- What a building is made of, by where it stands: walls, corners, floor,
-- foundation, and the stairs and the ridge of its roof.
type Stuff = { wall: number, corner: number, floor: number, base: number, roof: number, ridge: number }

local function stuff_of(v: Village, b: Building): Stuff
    if v.desert then
        return { wall = id("rocks:sandstone"), corner = id("rocks:smooth_stone"), floor = id("rocks:sandstone"),
                 base = id("rocks:sandstone"), roof = id("steps:sandstone_stair"), ridge = id("rocks:smooth_stone") }
    elseif b.kind == "smithy" or b.kind == "tower" or (v.town and b.h % 3 == 0)
        or (b.kind == "flats" and b.h % 3 == 2) then
        return { wall = id("rocks:stone_bricks"), corner = id("rocks:cobblestone"), floor = id("timber:planks"),
                 base = id("rocks:cobblestone"), roof = id("steps:stair"), ridge = id("rocks:stone_bricks") }
    elseif v.town and b.h % 3 == 1 then
        return { wall = id("craft:brick"), corner = id("timber:log"), floor = id("timber:planks"),
                 base = id("rocks:cobblestone"), roof = id("steps:dark_oak_stair"), ridge = id("woods:dark_oak_planks") }
    elseif v.cold then
        return { wall = id("woods:spruce_planks"), corner = id("woods:spruce_log"), floor = id("woods:spruce_planks"),
                 base = id("rocks:cobblestone"), roof = id("steps:dark_oak_stair"), ridge = id("woods:dark_oak_planks") }
    end
    return { wall = id("timber:planks"), corner = id("timber:log"), floor = id("timber:planks"),
             base = id("rocks:cobblestone"), roof = id("steps:spruce_stair"), ridge = id("woods:spruce_planks") }
end

-- Four walls `tall` high with the door in the middle of the front and a window
-- on every side, every fourth row.
local function walls(b: Building, put: Put, s: Stuff, tall: number)
    local pane_front = id(if b.t % 2 == 0 then "building:glass_pane_3" else "building:glass_pane_12")
    local pane_side = id(if b.t % 2 == 0 then "building:glass_pane_12" else "building:glass_pane_3")
    local door_x = b.w // 2
    for lz = 0, b.d - 1 do
        for lx = 0, b.w - 1 do
            local front = lz == 0 or lz == b.d - 1
            local side = lx == 0 or lx == b.w - 1
            if front or side then
                for y = b.floor, b.floor + tall - 1 do
                    local row = (y - b.floor) % 4
                    local block = if front and side then s.corner else s.wall
                    if not (front and side) and row == 1 and y < b.floor + tall - 1 then
                        if front and (lx == 1 or lx == b.w - 2) and lx ~= door_x then
                            block = pane_front
                        elseif side and lz == b.d // 2 then
                            block = pane_side
                        end
                    end
                    put(lx, y, lz, block)
                end
            end
        end
    end
    put(door_x, b.floor, 0, id("doors:door"), 0)
    put(door_x, b.floor + 1, 0, id("doors:door_top"), 0)
end

-- A pitched roof of stairs, ridge along the street, gables filled with wall.
local function roof(b: Building, put: Put, s: Stuff, eave: number)
    local stair = s.roof
    local k = 0
    while true do
        local f, bk = -1 + k, b.d - k
        local y = eave + k
        if f > bk then
            break
        end
        for lx = 0, b.w - 1 do
            if f == bk then
                put(lx, y, f, s.ridge)
            else
                put(lx, y, f, stair, 2)
                put(lx, y, bk, stair, 0)
            end
        end
        if f < bk then
            for lz = f + 1, bk - 1 do
                if lz >= 0 and lz < b.d and y >= eave + 1 then
                    put(0, y, lz, s.wall)
                    put(b.w - 1, y, lz, s.wall)
                end
            end
        end
        k += 1
    end
end

-- What is in a smithy's chest: a smith's things. Nothing is put in a chest
-- that already holds some of it, as in mods/ruins.
local LOOT: { { any } } = { { "furnace:iron_ingot", 5 }, { "ore:coal", 8 }, { "farm:bread", 3 }, { "furnace:iron_pick", 1 },
               { "timber:stick", 6 }, { "furnace:gold_ingot", 2 } }

local function stock(x: number, y: number, z: number, h: number)
    core.container_make(x, y, z, 27)
    for i = 0, 2 + h % 3 do
        local pick = LOOT[1 + bit32.rshift(h, i * 3) % #LOOT]
        local item = core.item_id(pick[1])
        if item ~= 0 and core.container_count(x, y, z, item) == 0 then
            core.container_add(x, y, z, item, 1 + bit32.rshift(h, i * 2 + 1) % pick[2])
        end
    end
end

-- A chest is stocked once. The world file is read after the region round the
-- spawn is generated, so a chest made there cannot yet tell whether it was
-- stocked in an earlier run: it waits for core:world_ready, when the mod's
-- storage has been read, and every chest after that is decided at once.
-- One storage key a chest, some 25 bytes of the 4 MiB a mod may keep.
local waiting: { { number } } = {}

local function stock_once(x: number, y: number, z: number, h: number)
    local key = `chest {x} {y} {z}`
    if core.storage_get(key) ~= "" then
        return
    end
    stock(x, y, z, h)
    core.storage_set(key, "1")
    core.log(`villages: chest at {x} {y} {z} stocked`)
end

core.event.on("core:world_ready", function()
    ready = true
    local pv = tonumber(core.storage_get("path version"))
    if pv == nil then
        -- A world with settlements already laid out has the old paths.
        pv = if core.storage_get("extents") ~= "" then 1 else 3
        core.storage_set("path version", tostring(pv))
    end
    if pv ~= PATHS_V then
        PATHS_V = pv :: number
        table.clear(VILLAGE)
        table.clear(CITY)
        table.clear(LINKED)
        table.clear(PATH)
        table.clear(LINK)
        table.clear(LINKS)
    end
    for part in string.gmatch(core.storage_get("signs due"), "[^;]+") do
        local k, t = string.match(part, "^([^|]+)|(.*)$")
        if k and t then
            SIGNS_DUE[k] = t
        end
    end
    keep_signs()
    local early: { Village } = {}
    for _, plan in PLAN do
        table.insert(early, plan.v)
    end
    table.clear(PLAN)   -- planned again, each by the plan it keeps
    table.clear(told_extent)
    for _, key in string.split(core.storage_get("extents"), ";") do
        local rx, rz = string.match(key, "^(-?%d+),(-?%d+)$")
        local a, b, c, d = string.match(core.storage_get(`extent {key}`), "^(-?%d+),(-?%d+),(-?%d+),(-?%d+)$")
        if rx and a then
            tell_extent(tonumber(rx) :: number, tonumber(rz) :: number, tonumber(a) :: number, tonumber(b) :: number,
                tonumber(c) :: number, tonumber(d) :: number)
        end
    end
    -- Those planned before the storage was read, kept now.
    for _, v in early do
        if SEED ~= nil then
            plan_of(v, SEED :: number)
        end
    end
    for _, c in waiting do
        stock_once(c[1], c[2], c[3], c[4])
    end
    waiting = {}
    -- Borgo Campana: chosen now if it was not, and told (mods/ogre, mods/borgo) in every session.
    is_borgo(VILLAGE_NONE, core.seed(), true)
    tell_borgo(core.seed())
end)

-- Borgo Campana's buildings as the ogre left them (is_borgo): what is put goes through this. Nothing to live
-- in -- no bed, no table, no lamp, no door, no glass -- and the walls fall away as they rise: whole at the floor,
-- a third left by the third row, the roof all but gone; what stands is often burnt black.
local function ruined(b: Building, put: Put, s: Stuff, top: number): Put
    local gone = { [id("bed:bed")] = true, [id("bed:bed_head")] = true, [id("craft:table")] = true,
                   [id("torches:torch")] = true, [id("doors:door")] = true, [id("doors:door_top")] = true,
                   [id("building:glass_pane_3")] = true, [id("building:glass_pane_12")] = true,
                   [BELL] = true, [BANNER] = true, [SCALES] = true, [PLANS] = true, [id("timber:rungs")] = true,
                   [id("farm:wheat_3")] = true }
    local burnt, mossy = id("rocks:deepslate"), id("timber:mossy_log")
    return function(lx: number, y: number, lz: number, block: number, facing: number?)
        if gone[block] then
            return
        end
        local x, z = at(b, lx, lz)
        local k = y - b.floor
        -- Each column of wall broken off at a height of its own, so that nothing hangs in the air: one in ten
        -- down to the floor, most at one to three rows, a few up to the eaves; an upper floor fallen in.
        local cut = ({ 0, 1, 1, 1, 2, 2, 2, 3, 3, 5 })[hash(x, z, 0xB0461) % 10 + 1]
        if b.kind == "tower" or b.kind == "tall" then cut *= 2 end
        if y > top or (k >= 0 and k >= cut) or (k > 0 and block == s.floor) then
            return
        end
        local roll = hash(x * 7 + y, z * 13 - y, 0xB0460) % 100
        if block == s.wall or block == s.floor or block == s.ridge then
            if roll % 3 == 0 then block = burnt end
        elseif block == s.corner and roll % 4 == 0 then
            block = mossy
        end
        put(lx, y, lz, block, facing)
    end
end

local function build(ctx, v: Village, b: Building, ruin: boolean?)
    local put = putter(ctx, b)
    if ruin then
        put = ruined(b, put, stuff_of(v, b), b.floor + (if b.kind == "tower" then 12 elseif b.kind == "tall" then 8 else 4))
    end
    local s = stuff_of(v, b)
    local F = b.floor

    if b.kind == "farm" then
        -- A fenced field of ripe wheat round a ditch of water, a gate to the street.
        level(ctx, b, s.base, id("farm:soil"), F + 3)
        local ring: { [string]: boolean } = {}
        for lz = 0, b.d - 1 do
            for lx = 0, b.w - 1 do
                if lx == 0 or lz == 0 or lx == b.w - 1 or lz == b.d - 1 then
                    local x, z = at(b, lx, lz)
                    ring[`{x},{z}`] = true
                end
            end
        end
        for lz = 0, b.d - 1 do
            for lx = 0, b.w - 1 do
                local x, z = at(b, lx, lz)
                if lx == 0 or lz == 0 or lx == b.w - 1 or lz == b.d - 1 then
                    put(lx, F - 1, lz, id("core:dirt"))
                    if lz == 0 and lx == b.w // 2 then
                        put(lx, F, lz, id("building:oak_fence_gate"), 0)
                    else
                        local mask = 0
                        for bitv, o in { [1] = { 1, 0 }, [2] = { -1, 0 }, [4] = { 0, 1 }, [8] = { 0, -1 } } do
                            if ring[`{x + o[1]},{z + o[2]}`] then
                                mask += bitv
                            end
                        end
                        put(lx, F, lz, fence(mask))
                    end
                elseif lz == b.d // 2 then
                    put(lx, F - 1, lz, id("lakes:water"))
                else
                    put(lx, F, lz, id("farm:wheat_3"))
                end
            end
        end
        return
    end

    if b.kind == "mine" then
        -- The village's mine: a headframe of logs and planks over a shaft of
        -- rungs going 14 down to a gallery cut in the rock, where its miners
        -- dig (mods/villagers finds it by the column of rungs), and a chest
        -- for what they bring up.
        local B = F - 14
        level(ctx, b, s.base, s.floor, F + 6)
        walls(b, put, s, 3)
        for lz = 0, b.d - 1 do
            for lx = 0, b.w - 1 do
                put(lx, F + 3, lz, s.floor)
            end
        end
        put(b.w - 2, F, 1, id("torches:torch"))
        put(1, F, 1, id("torches:torch"))
        -- The mine's chest, where its miners leave what they dig.
        local cx, cz = at(b, b.w - 2, b.d - 2)
        if owns(ctx, cx, cz) then
            core.set_block(cx, F, cz, id("chest:box"))
            core.set_facing(cx, F, cz, (2 + b.t) % 4)
            core.container_make(cx, F, cz, 27)
        end
        local sx, sz = b.w // 2, 4
        -- The gallery: 5 wide, 4 deep, 3 high, floored, lit, its back wall whole.
        for lz = 1, 4 do
            for lx = 1, b.w - 2 do
                put(lx, B - 1, lz, id("rocks:cobblestone"))
                for y = B, B + 2 do
                    put(lx, y, lz, 0)
                end
            end
        end
        for lx = 1, b.w - 2 do
            for y = B - 1, F - 1 do
                put(lx, y, 5, id("rocks:cobblestone"))
            end
        end
        put(1, B + 1, 2, id("torches:torch"))
        put(b.w - 2, B + 1, 2, id("torches:torch"))
        -- The shaft, a log behind its top rungs in the hut, rungs all the way.
        put(sx, F, 5, s.corner)
        put(sx, F + 1, 5, s.corner)
        for y = B, F + 1 do
            if y >= B + 3 and y < F then
                for _, o in { { -1, 0 }, { 1, 0 }, { 0, -1 } } do
                    put(sx + o[1], y, sz + o[2], id("rocks:cobblestone"))
                end
            end
            put(sx, y, sz, id("timber:rungs"), 2)
        end
        return
    end

    if b.kind == "hall" and (b.ver or 2) >= 3 then
        -- The village's hall: the mayor's. Two storeys, a ladder up the back
        -- corner; below, its bell by the door, a table and the chest; above,
        -- the mayor's bed and table.
        level(ctx, b, s.base, s.floor, F + 8 + b.d)
        walls(b, put, s, 8)
        roof(b, put, s, F + 7)
        local rx, rz = b.w - 2, b.d - 2
        for lz = 1, b.d - 2 do
            for lx = 1, b.w - 2 do
                if not (lx == rx and lz == rz) then
                    put(lx, F + 3, lz, s.floor)
                end
            end
        end
        for y = F, F + 4 do
            put(rx, y, rz, id("timber:rungs"), 2)
        end
        put(1, F, 1, id("villages:bell"))
        put(b.w // 2, F, b.d - 2, id("craft:table"))
        put(b.w // 2, F, b.d // 2, id("torches:torch"))
        put(1, F + 4, b.d - 3, id("bed:bed"), 2)
        put(1, F + 4, b.d - 2, id("bed:bed_head"), 2)
        put(3, F + 4, b.d - 2, id("craft:table"))
        put(b.w // 2, F + 4, 2, id("torches:torch"))
        local cx, cz = at(b, b.w - 2, 1)
        if owns(ctx, cx, cz) then
            core.set_block(cx, F, cz, id("chest:box"))
            core.set_facing(cx, F, cz, (3 + b.t) % 4)
            core.container_make(cx, F, cz, 27)
        end
        return
    end

    if b.kind == "hall" or b.kind == "barracks" then
        -- A village's hall of plan 2, every keeper's bed in it: three storeys,
        -- a ladder up the back corner, three beds on the ground and six on
        -- each floor above, no table, so none of them is a home; its bell by
        -- the door says whose they are. The barracks are its first two
        -- storeys, the watch's, with a banner for the bell.
        local S = if b.kind == "hall" then 3 else 2
        level(ctx, b, s.base, s.floor, F + 4 * S + b.d)
        walls(b, put, s, 4 * S)
        roof(b, put, s, F + 4 * S - 1)
        local rx, rz = b.w - 2, b.d - 2
        for k = 1, S - 1 do
            for lz = 1, b.d - 2 do
                for lx = 1, b.w - 2 do
                    if not (lx == rx and lz == rz) then
                        put(lx, F + 4 * k - 1, lz, s.floor)
                    end
                end
            end
        end
        for y = F, F + 4 * (S - 1) do
            put(rx, y, rz, id("timber:rungs"), 2)
        end
        for k = 0, S - 1 do
            local y = F + 4 * k
            for _, lx in { 1, 3, 5 } do
                put(lx, y, b.d - 3, id("bed:bed"), 2)
                put(lx, y, b.d - 2, id("bed:bed_head"), 2)
                if k > 0 then
                    put(lx, y, 2, id("bed:bed"), 0)
                    put(lx, y, 1, id("bed:bed_head"), 0)
                end
            end
            put(b.w // 2, y, b.d - 2, id("torches:torch"))
        end
        put(1, F, 1, id(if b.kind == "hall" then "villages:bell" else "villages:banner"))
        local cx, cz = at(b, b.w - 2, 1)
        if owns(ctx, cx, cz) then
            core.set_block(cx, F, cz, id("chest:box"))
            core.set_facing(cx, F, cz, (3 + b.t) % 4)
            core.container_make(cx, F, cz, 27)
        end
        return
    end

    if b.kind == "flats" then
        -- Flats: three to six storeys, a ladder up the back corner, on each
        -- floor a bed and a table (a home for mods/villagers) and a chest.
        local S = 3 + b.h % 4
        level(ctx, b, s.base, s.floor, F + 4 * S + b.d)
        walls(b, put, s, 4 * S)
        roof(b, put, s, F + 4 * S - 1)
        local rx, rz = b.w - 2, b.d - 2
        for k = 0, S - 1 do
            local y = F + 4 * k
            if k > 0 then
                for lz = 1, b.d - 2 do
                    for lx = 1, b.w - 2 do
                        if not (lx == rx and lz == rz) then
                            put(lx, y - 1, lz, s.floor)
                        end
                    end
                end
            end
            put(1, y, b.d - 3, id("bed:bed"), 2)
            put(1, y, b.d - 2, id("bed:bed_head"), 2)
            put(3, y, b.d - 2, id("craft:table"))
            put(b.w // 2, y, b.d // 2, id("torches:torch"))
            local cx, cz = at(b, b.w - 2, 1)
            if owns(ctx, cx, cz) then
                core.set_block(cx, y, cz, id("chest:box"))
                core.set_facing(cx, y, cz, (3 + b.t) % 4)
                core.container_make(cx, y, cz, 27)
            end
        end
        for y = F, F + 4 * (S - 1) + 1 do
            put(rx, y, rz, id("timber:rungs"), 2)
        end
        return
    end

    -- Plan 3's smithy has the crafter's room over it.
    local room = b.kind == "smithy" and (b.ver or 2) >= 3
    local storeys = if b.kind == "tall" or room then 2 else 1
    local tall = if b.kind == "tower" then 12 else 4 * storeys
    level(ctx, b, s.base, s.floor, F + tall + b.d)
    walls(b, put, s, tall)

    if b.kind == "tower" then
        -- A flat top with battlements and a light that can be seen from afar.
        for lz = 0, b.d - 1 do
            for lx = 0, b.w - 1 do
                put(lx, F + tall, lz, s.wall)
                local edge = lx == 0 or lz == 0 or lx == b.w - 1 or lz == b.d - 1
                if edge and (lx + lz) % 2 == 0 then
                    put(lx, F + tall + 1, lz, s.wall)
                end
            end
        end
        put(b.w // 2, F + tall + 1, b.d // 2, id("torches:torch"))
        put(1, F, b.d - 2, id("torches:torch"))
        return
    end

    roof(b, put, s, F + tall - 1)

    -- Inside: a torch, and by kind a bed and a table, or a smith's corner.
    put(if b.kind == "house" then b.w - 2 else b.w // 2, F, if b.kind == "house" then b.d - 2 else b.d // 2,
        id("torches:torch"))
    if b.kind == "smithy" then
        put(1, F, b.d - 2, id("furnace:furnace"), 2)
        put(b.w - 2, F, 1, id("building:anvil"))
        if room then
            -- Up the ladder in the back corner, the crafter's bed, no table:
            -- the anvil under it says whose it is.
            local rx, rz = b.w - 2, b.d - 2
            for lz = 1, b.d - 2 do
                for lx = 1, b.w - 2 do
                    if not (lx == rx and lz == rz) then
                        put(lx, F + 3, lz, s.floor)
                    end
                end
            end
            for y = F, F + 4 do
                put(rx, y, rz, id("timber:rungs"), 2)
            end
            put(3, F + 4, b.d - 3, id("bed:bed"), 2)
            put(3, F + 4, b.d - 2, id("bed:bed_head"), 2)
            put(1, F + 4, 1, id("torches:torch"))
        end
        local x, z = at(b, 1, 1)
        if owns(ctx, x, z) then
            core.set_block(x, F, z, id("chest:box"))
            core.set_facing(x, F, z, (1 + b.t) % 4)
            core.container_make(x, F, z, 27)
            if ready then
                stock_once(x, F, z, b.h)
            else
                table.insert(waiting, { x, F, z, b.h })
            end
        end
    else
        -- The bed along the side wall, its head (its back, turned 2) at the
        -- back; a family's three side by side. Two storeys: a floor, a
        -- ladder up to it in the back corner, and up there two beds and a
        -- table of their own.
        put(1, F, b.d - 3, id("bed:bed"), 2)
        put(1, F, b.d - 2, id("bed:bed_head"), 2)
        if b.kind == "family" then
            for _, lx in { 3, 5 } do
                put(lx, F, b.d - 3, id("bed:bed"), 2)
                put(lx, F, b.d - 2, id("bed:bed_head"), 2)
            end
        elseif b.kind == "tall" then
            local rx, rz = b.w - 2, b.d - 2
            for lz = 1, b.d - 2 do
                for lx = 1, b.w - 2 do
                    if not (lx == rx and lz == rz) then
                        put(lx, F + 3, lz, s.floor)
                    end
                end
            end
            for y = F, F + 4 do
                put(rx, y, rz, id("timber:rungs"), 2)
            end
            for _, lx in { 1, 3 } do
                put(lx, F + 4, b.d - 3, id("bed:bed"), 2)
                put(lx, F + 4, b.d - 2, id("bed:bed_head"), 2)
            end
            put(1, F + 4, 1, id("craft:table"))
            put(b.w // 2, F + 4, b.d // 2, id("torches:torch"))
        end
        put(1, F, 1, id("craft:table"))
        -- A keeper's house: its sign of whose it is (mods/villagers).
        if b.mark ~= nil then
            put(b.w - 2, F, b.d - 3, id(b.mark))
        end
        -- And the chest of whoever lives here (mods/villagers keeps what it
        -- does not need in it), in the front corner across from the table,
        -- clear of the way in from the door.
        local cx, cz = at(b, b.w - 2, 1)
        if owns(ctx, cx, cz) then
            core.set_block(cx, F, cz, id("chest:box"))
            core.set_facing(cx, F, cz, (3 + b.t) % 4)
            core.container_make(cx, F, cz, 27)
        end
    end
end

-- The well in the middle of a square, its floor at wy: whole, or as Borgo Campana's is until it is rebuilt.
local function well(ctx, v: Village, wy: number, ruin: boolean)
for dz = -1, 1 do
    for dx = -1, 1 do
        local x, z = v.x + dx, v.z + dz
        if owns(ctx, x, z) then
            local centre = dx == 0 and dz == 0
            if ruin then
                -- Broken: dry, its stones scattered, one post standing.
                for y = wy - 5, wy - 2 do
                    core.set_block(x, y, z, id("rocks:cobblestone"))
                end
                core.set_block(x, wy - 1, z, if centre then id("gravel:gravel") else id("rocks:mossy_cobblestone"))
                core.set_block(x, wy, z, if (dx + 2 * dz) % 3 == 0 and not centre then id("rocks:cobblestone") else 0)
                core.set_block(x, wy + 1, z, if dx == 1 and dz == -1 then fence(0) else 0)
                core.set_block(x, wy + 2, z, 0)
                core.set_block(x, wy + 3, z, 0)
                continue
            end
            for y = wy - 5, wy - 1 do
                core.set_block(x, y, z, if centre and y > wy - 5 then id("lakes:water") else id("rocks:cobblestone"))
            end
            core.set_block(x, wy, z, if centre then 0 else id("rocks:cobblestone"))
            local post = dx ~= 0 and dz ~= 0
            core.set_block(x, wy + 1, z, if post then fence(0) else 0)
            core.set_block(x, wy + 2, z, if post then fence(0) else 0)
            core.set_block(x, wy + 3, z, id("steps:slab"))
        end
    end
end
end

-- The lamps along the streets: posts with a torch, or Borgo Campana's stumps.
local function lamps(ctx, plan: Plan, ruin: boolean)
for _, l in plan.lamps do
    if owns(ctx, l[1], l[2]) then
        local g = core.terrain_height(l[1], l[2])
        if g > SEA and not wet(l[1], l[2]) then
            core.set_block(l[1], g, l[2], fence(0))
            if not ruin then   -- Borgo Campana's lamps: a stump each
                core.set_block(l[1], g + 1, l[2], fence(0))
                core.set_block(l[1], g + 2, l[2], id("torches:torch"))
            end
        end
    end
end
end

-- ------------------------------------------------------------ rebuilding Borgo Campana

-- mods/borgo rebuilds the borgo a building at a time, as its mayor orders: villages:borgo_site tells it every
-- one (index 0 the well, -1 the lamps) once the borgo is known, villages:rebuild asks for one to be built whole
-- again where it stands -- its columns loaded -- and villages:rebuilt says it is done (or not, `done` false, when
-- a column of it is not in memory: ask again later).
core.event.define("villages:borgo_site", {
    fields = { index = "number", kind = "string", x = "number", y = "number", z = "number", w = "number", d = "number" },
    cancellable = false,
})
core.event.define("villages:rebuild", { fields = { index = "number" }, cancellable = false })
core.event.define("villages:rebuilt", { fields = { index = "number", kind = "string", done = "boolean" }, cancellable = false })

local EVERYWHERE = { min_x = -math.huge, max_x = math.huge, min_z = -math.huge, max_z = math.huge }

local function borgo_plan(): Plan?
    if BORGO == nil then
        return nil
    end
    local seed = SEED or core.seed()
    local v = village_of(BORGO.rx, BORGO.rz, seed)
    return if v then plan_of(v, seed) else nil
end

tell_sites = function()
    local plan = borgo_plan()
    if plan == nil then
        return
    end
    local v = plan.v
    core.event.emit("villages:borgo_site", { index = 0, kind = "well", x = v.x - 1, y = plan.square or v.y, z = v.z - 1,
                                              w = 3, d = 3 })
    core.event.emit("villages:borgo_site", { index = -1, kind = "lamps", x = v.x, y = v.y, z = v.z, w = 0, d = 0 })
    for i, b in plan.buildings do
        local wide = b.t % 2 == 0
        core.event.emit("villages:borgo_site", { index = i, kind = b.kind, x = b.x0, y = b.floor, z = b.z0,
                                                  w = if wide then b.w else b.d, d = if wide then b.d else b.w })
    end
end

core.event.on("villages:rebuild", function(ev)
    local plan = borgo_plan()
    local i = ev.index :: number
    if plan == nil then
        return
    end
    local v = plan.v
    local function loaded(x0: number, z0: number, x1: number, z1: number): boolean
        for _, c in { { x0, z0 }, { x1, z0 }, { x0, z1 }, { x1, z1 } } do
            if not core.loaded(c[1], v.y, c[2]) then
                return false
            end
        end
        return true
    end
    if i == 0 then
        local ok = loaded(v.x - 1, v.z - 1, v.x + 1, v.z + 1)
        if ok then well(EVERYWHERE, v, plan.square or core.terrain_height(v.x, v.z), false) end
        core.event.emit("villages:rebuilt", { index = 0, kind = "well", done = ok })
    elseif i == -1 then
        lamps(EVERYWHERE, plan, false)
        core.event.emit("villages:rebuilt", { index = -1, kind = "lamps", done = true })
    elseif plan.buildings[i] then
        local b = plan.buildings[i]
        local wide = b.t % 2 == 0
        local ok = loaded(b.x0, b.z0, b.x0 + (if wide then b.w else b.d) - 1, b.z0 + (if wide then b.d else b.w) - 1)
        if ok then build(EVERYWHERE, v, b, false) end
        core.event.emit("villages:rebuilt", { index = i, kind = b.kind, done = ok })
    end
end)

-- ------------------------------------------------------------ the stage

-- What a tree is made of, which the village clears from round its streets and
-- houses. Its own column's cells only: they are there, the trees' stage ran.
local TREE: { [number]: boolean } = {}
local function trees_known()
    if next(TREE) then
        return
    end
    for _, name in { "trees:trunk", "trees:leaves" } do
        TREE[id(name)] = true
    end
    for _, w in { "birch", "spruce", "jungle", "acacia", "dark_oak" } do
        TREE[id(`woods:{w}_log`)] = true
        TREE[id(`woods:{w}_leaves`)] = true
    end
    TREE[0] = nil
end

-- The trees of one cell of this column taken away, trunk and crown.
local function fell(ctx, x: number, z: number)
    if not owns(ctx, x, z) then
        return
    end
    local g = core.terrain_height(x, z)
    for y = g, g + 16 do
        if TREE[core.get_block(x, y, z) or 0] then

            core.set_block(x, y, z, 0)
        end
    end
end


-- A highway's cells for this column and two either side: stamped along its
-- points in order, the first stamp of a cell staying, so that every column
-- that sees a cell gives it the same height.
local function highway_cells(p: Path, ctx: MapgenStage): { [string]: { number } }
    local set: { [string]: { number } } = {}
    local line, knots, near = p.line, p.knots :: { number }, p.near :: { [number]: { number } }
    local ks: { number } = {}
    for cz = math.floor((ctx.min_z - 9) / 32), math.floor((ctx.max_z + 9) / 32) do
        for cx = math.floor((ctx.min_x - 9) / 32), math.floor((ctx.max_x + 9) / 32) do
            for _, k in near[cx * 1048576 + cz] or {} do
                table.insert(ks, k)
            end
        end
    end
    table.sort(ks)
    local block = id("rocks:smooth_stone")
    for _, k in ks do
        if k < #line then
            local a, b = line[k], line[k + 1]
            for t = 0, 3 do
                local x = a[1] + (b[1] - a[1]) * t / 4
                local z = a[2] + (b[2] - a[2]) * t / 4
                local h = math.floor(knots[k] + (knots[k + 1] - knots[k]) * t / 4 + 0.5)
                for dz = -3, 3 do
                    for dx = -3, 3 do
                        local cx, cz = math.floor(x) + dx, math.floor(z) + dz
                        if cx >= ctx.min_x - 2 and cx <= ctx.max_x + 2 and cz >= ctx.min_z - 2 and cz <= ctx.max_z + 2
                            and (cx + 0.5 - x) ^ 2 + (cz + 0.5 - z) ^ 2 <= 2.6 * 2.6 then
                            local key = `{cx},{cz}`
                            if set[key] == nil then
                                set[key] = { cx, cz, h, block }
                            end
                        end
                    end
                end
            end
        end
    end
    return set
end

-- A city's street cells for this column and two either side.
local function city_cells(plan: Plan, ctx: MapgenStage): { [string]: { number } }
    local set: { [string]: { number } } = {}
    for _, r in plan.streets do
        for z = math.max(r.z0, ctx.min_z - 2), math.min(r.z1, ctx.max_z + 2) do
            for x = math.max(r.x0, ctx.min_x - 2), math.min(r.x1, ctx.max_x + 2) do
                local h = r.h0 :: number
                if r.h1 then
                    local t = if r.along_x then (x - r.x0) / math.max(1, r.x1 - r.x0)
                              else (z - r.z0) / math.max(1, r.z1 - r.z0)
                    h = math.floor(h + ((r.h1 :: number) - h) * t + 0.5)
                end
                set[`{x},{z}`] = { x, z, h }
            end
        end
    end
    return set
end

core.register_mapgen("villages:build", function(ctx)
    if id("timber:planks") == 0 then
        return
    end
    trees_known()
    -- Everything below is worked out again on demand: past some 55 of the 128 MB (mod.conf)
    -- it may hold (460 bytes an entry), what has been worked out is let go.
    if KEPT > 120000 then
        KEPT = 0
        table.clear(PLAN)
        table.clear(PATH)
        table.clear(LINK)
        table.clear(LINKS)
        table.clear(CROSS)
        table.clear(GROUND)
    end
    local seed = ctx.seed
    SEED = seed
    if ready and not borgo_told then
        is_borgo(VILLAGE_NONE, seed, true)
        tell_borgo(seed)
    end
    local rx, rz = math.floor(ctx.min_x / REGION), math.floor(ctx.min_z / REGION)

    -- Paths first, then the streets over them, then the buildings over both.
    local drawn: { [Path]: boolean } = {}
    local cells: { { number } } = {}
    local path_of_cell: { [{ number }]: { [string]: { number } } } = {}
    local close: { Path } = {}   -- those passing within reach of a crossing's post here
    local from_near: { Village } = {}
    local reach = if PATHS_V >= 3 then 3 else 2
    for dz = -reach, reach do
        for dx = -reach, reach do
            local v = village_of(rx + dx, rz + dz, seed)
            if v then
                table.insert(from_near, v)
            end
        end
    end
    if PATHS_V >= 3 then
        local size = CITY_CELL * REGION
        local cx, cz = math.floor(ctx.min_x / size), math.floor(ctx.min_z / size)
        for dz = -2, 2 do
            for dx = -2, 2 do
                local c = city_of(cx + dx, cz + dz, seed)
                if c then
                    table.insert(from_near, c)
                end
            end
        end
    end
    for _, v in from_near do
        do
            for _, p in links(v, seed, ctx) do
                if not drawn[p] then
                    drawn[p] = true
                    local is_close = false
                    if p.knots then
                        local set = highway_cells(p, ctx)
                        for _, c in set do
                            is_close = true
                            table.insert(cells, c)
                            path_of_cell[c] = set
                        end
                    end
                    for bz = math.floor((ctx.min_z - 6) / 32), math.floor((ctx.max_z + 6) / 32) do
                        for bx = math.floor((ctx.min_x - 6) / 32), math.floor((ctx.max_x + 6) / 32) do
                            for _, c in (p.by_col :: { [number]: { { number } } })[bx * 1048576 + bz] or {} do
                                is_close = is_close or (c[1] >= ctx.min_x - 6 and c[1] <= ctx.max_x + 6
                                    and c[2] >= ctx.min_z - 6 and c[2] <= ctx.max_z + 6)
                                if c[1] >= ctx.min_x - 1 and c[1] <= ctx.max_x + 1 and c[2] >= ctx.min_z - 1
                                    and c[2] <= ctx.max_z + 1 then
                                    table.insert(cells, c)
                                    path_of_cell[c] = p.cells
                                end
                            end
                        end
                    end
                    if is_close then
                        table.insert(close, p)
                    end
                end
            end
        end
    end

    -- A path is cleared of trees a block either side, as a street is further out.
    local felled: { [string]: boolean } = {}
    for _, c in cells do
        for dz = -1, 1 do
            for dx = -1, 1 do
                local key = `{c[1] + dx},{c[2] + dz}`
                if not felled[key] then
                    felled[key] = true
                    fell(ctx, c[1] + dx, c[2] + dz)
                end
            end
        end
    end
    local dirt = id("rocks:coarse_dirt")
    local towns: { Village } = {}
    if PATHS_V >= 2 then
        for dz = -1, 1 do
            for dx = -1, 1 do
                local t = village_of(rx + dx, rz + dz, seed)
                if t and t.town then
                    table.insert(towns, t)
                end
            end
        end
    end
    -- The surface by the land: sandstone in the desert, cobblestone within 80
    -- of a town, gravel in the cold, on the beach and up high, beaten earth.
    local function surface(x: number, z: number, h: number): number
        if PATHS_V < 2 then
            return dirt
        end
        for _, t in towns do
            if (t.x - x) ^ 2 + (t.z - z) ^ 2 < 80 * 80 then
                return id("rocks:cobblestone")
            end
        end
        local b = core.biome(x, z)
        if b == "core:desert" then
            return id("rocks:sandstone")
        elseif b == "core:tundra" or b == "core:beach" or h > 48 then
            return id("gravel:gravel")
        end
        return dirt
    end
    for _, c in cells do
        local p = path_of_cell[c] or {}
        pave(ctx, c[1], c[2], if c[4] then c[4] else surface(c[1], c[2], c[3]), c[3], p)
    end

    -- What stands beside the paths: signposts, milestones, lanterns.
    local standing: { { any } } = {}
    for p in drawn do
        for _, d in p.deco do
            table.insert(standing, d)
        end
    end
    if PATHS_V >= 2 then
        for i = 1, #close do
            for j = i + 1, #close do
                local d = crossing(close[i], close[j])
                if d then
                    table.insert(standing, d)
                end
            end
        end
    end
    do
        for _, d in standing do
            local x, z, kind = d[1], d[2], d[3]
            if owns(ctx, x, z) then
                -- At the path's own level: on a footing of cobblestone where the
                -- land falls away, cut into the bank where it rises.
                local g, y = core.terrain_height(x, z), d[6]
                if math.abs(g - y) <= 4 and not wet(x, z) then
                    local function at(dy: number, name: string)
                        core.set_block(x, y + dy, z, id(name))
                    end
                    for fy = g, y - 1 do
                        core.set_block(x, fy, z, id("rocks:cobblestone"))
                    end
                    for dy = 0, 3 do
                        core.set_block(x, y + dy, z, 0)
                    end
                    if kind == "sign" then
                        at(0, "building:oak_fence")
                        at(1, "building:oak_standing_sign")
                        core.set_facing(x, y + 1, z, d[5])
                        SIGNS_DUE[`{x},{y + 1},{z}`] = d[4]
                        keep_signs()
                    elseif kind == "mile" then
                        at(0, "rocks:smooth_stone")
                        at(1, "building:cobblestone_wall")
                        at(2, "building:lantern")
                    else
                        at(0, "building:oak_fence")
                        at(1, "building:oak_fence")
                        at(2, "building:lantern")
                    end
                end
            end
        end
    end

    local v = city_over(ctx.min_x, ctx.min_z, ctx.max_x, ctx.max_z, seed) or village_of(rx, rz, seed)
    if v == nil then
        return
    end
    local plan = plan_of(v, seed)
    local road = if v.town then id("rocks:cobblestone") elseif v.desert then id("rocks:smooth_stone") else id("gravel:gravel")

    -- Trees out of the way first: 3 round every street and building, so no
    -- spruce hangs its crown into the square or over a roof.
    local around: { Rect } = {}
    for _, st in plan.streets do
        if st.x0 - 3 <= ctx.max_x and st.x1 + 3 >= ctx.min_x and st.z0 - 3 <= ctx.max_z and st.z1 + 3 >= ctx.min_z then
            table.insert(around, { x0 = st.x0 - 3, z0 = st.z0 - 3, x1 = st.x1 + 3, z1 = st.z1 + 3 })
        end
    end
    for _, b in plan.buildings do
        local wide = b.t % 2 == 0
        if b.x0 - 3 <= ctx.max_x and b.x0 + 12 >= ctx.min_x and b.z0 - 3 <= ctx.max_z and b.z0 + 12 >= ctx.min_z then
            table.insert(around, { x0 = b.x0 - 3, z0 = b.z0 - 3, x1 = b.x0 + (if wide then b.w else b.d) + 2,
                                   z1 = b.z0 + (if wide then b.d else b.w) + 2 })
        end
    end
    for _, r in around do
        for z = math.max(r.z0, ctx.min_z), math.min(r.z1, ctx.max_z) do
            for x = math.max(r.x0, ctx.min_x), math.min(r.x1, ctx.max_x) do
                fell(ctx, x, z)
            end
        end
    end

    local ruin = ready and is_borgo(v, seed, true)
    local paved = if v.city then city_cells(plan, ctx) else plan.paved
    for _, c in paved do
        pave(ctx, c[1], c[2], road, c[3], paved)
    end

    -- The well in the middle of the square.
    well(ctx, v, plan.square or core.terrain_height(v.x, v.z), ruin)
    -- And a waystone (mods/travel) beside it, on the square's east side.
    -- (Where a lamp would stand: on the ground, over the sea and dry.)
    if owns(ctx, v.x + 3, v.z) then
        local g = plan.square or core.terrain_height(v.x + 3, v.z)
        if g > SEA and not wet(v.x + 3, v.z) then
            core.set_block(v.x + 3, g, v.z, id("travel:waystone"))
        end
    end
    -- And the notice board of its errands (mods/villagers) on the west side.
    if not ruin and owns(ctx, v.x - 3, v.z) and id("villagers:board") ~= 0 then
        local g = plan.square or core.terrain_height(v.x - 3, v.z)
        if g > SEA and not wet(v.x - 3, v.z) then
            core.set_block(v.x - 3, g, v.z, id("villagers:board"))
        end
    end

    lamps(ctx, plan, ruin)

    for _, b in plan.buildings do
        local wide = b.t % 2 == 0
        local x1 = b.x0 + (if wide then b.w else b.d) - 1
        local z1 = b.z0 + (if wide then b.d else b.w) - 1
        if x1 + 1 >= ctx.min_x and b.x0 - 1 <= ctx.max_x and z1 + 1 >= ctx.min_z and b.z0 - 1 <= ctx.max_z then
            build(ctx, v, b, ruin)
        end
    end
end)

-- ------------------------------------------------------------ /town

core.command("town", "[town|city] -- takes you to the square of the nearest village or town, of the nearest town, or of the nearest city")

core.event.on("core:command", function(ev)
    if ev.name ~= "town" then
        return
    end
    local px, _, pz = core.player_pos(ev.player)
    if px == nil then
        return
    end
    local seed = SEED
    if seed == nil then
        return
    end
    local rx, rz = math.floor(px / REGION), math.floor(pz / REGION)
    local town = ev.args ~= ""
    local want_city = string.find(ev.args, "city", 1, true) ~= nil
    local reach = if town then 8 else 4
    local best: Village? = nil
    local best_d = math.huge
    if want_city then
        local size = CITY_CELL * REGION
        local cx, cz = math.floor(px / size), math.floor(pz / size)
        for dz = -3, 3 do
            for dx = -3, 3 do
                local c = city_of(cx + dx, cz + dz, seed)
                if c then
                    local d = (c.x - px) ^ 2 + (c.z - pz) ^ 2
                    if d < best_d then
                        best, best_d = c, d
                    end
                end
            end
        end
        if best == nil then
            core.chat(ev.player, "No city near.")
            return
        end
    end
    for dz = -reach, reach do
        for dx = -reach, reach do
            local v = village_of(rx + dx, rz + dz, seed)
            if v and (v.town or not town) and not want_city then
                local d = (v.x - px) ^ 2 + (v.z - pz) ^ 2
                if d < best_d then
                    best, best_d = v, d
                end
            end
        end
    end
    if best == nil then
        core.chat(ev.player, `No {if town then "town" else "village"} within {reach} regions.`)
        return
    end
    core.player_place(ev.player, best.x + 3.5, core.terrain_height(best.x + 3, best.z + 3) + (if best.city then 8.5 else 0.5), best.z + 3.5)
    core.chat(ev.player, `{if best.city then "City" elseif best.town then "Town" else "Village"} at {best.x} {best.z}.`)
end)
