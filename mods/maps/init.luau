--!strict
-- Maps: a COMPASS (four iron round a cinnabar) and a MAP (eight paper round a
-- compass). Held, the compass shows a dial at the top of the screen whose
-- needle points home -- the bed a player last slept in (mods/bed's bed:home),
-- or the world's spawn -- with how far it is. Held, the map shows the land
-- round its holder, north up, 512 nodes across: every pixel eight nodes, and
-- only where that player has been (48 nodes round wherever they went); the
-- rest is blank parchment. It carries the compass's dial too.
--
-- The server keeps what each player has seen -- a TILE of 16 x 16 pixels, a
-- character a pixel: 0 unseen, else its colour on the palette below, worked out
-- from the world's own generator (core.biome, core.terrain_height,
-- core.water_level) as it is seen, so the map shows the land as it was made and
-- not what was built on it since. A core.storage key a tile, and pages of the
-- tiles' names per player; their machine is sent a tile a message.
--
-- A ROUTE marked for a player (maps:route, from a mod: mods/villagers'
-- caravans tell the way to their village) is drawn on the map as a dotted
-- red line to a flag, the land along it shown as seen; three at most, kept
-- per player ("routes:<name>"), each gone once its end is reached -- within
-- 40 nodes, or within R for points that start "~R;" (an errand's place, which
-- counts only when stood on) -- or sent again with no points. A PIN
-- (maps:pin: mods/gates' portals, once seen) is a dot of its own colour, kept
-- per player ("pins:<name>"), 64 at most, the oldest dropped first.
--
-- A MINIMAP (a map, a compass and gold) in the bag, anywhere in it, keeps a
-- small square of the land in the top right corner of the screen, north up,
-- about a hundred nodes across: drawn by the player's machine from the blocks
-- it has (core.map_cell), so it shows what is built, and with the pins on it.
-- Two upgrades, each made of the one before: a SEEKING MINIMAP (four lapis)
-- also pins the hidden portals out on the land within 128 nodes (mods/trophies,
-- colour 5), and a DEEP MINIMAP (a diamond and two rubies) shows the rare ores
-- -- diamond, ruby and gold -- in the ground under and round it.
-- The server says which of the three a player carries ("l N").

local side    = core.side()
local serving = side ~= "client"
local drawing = side ~= "server"

core.register_item("maps:compass", 1)
core.register_item("maps:map", 1)
core.register_model("maps:compass_held", "compass_held.gltf")   -- tools/make_held_models.py
core.register_model("maps:map_held", "map_held.gltf")
for _, n in { "minimap", "seeking_minimap", "deep_minimap" } do
    core.register_model(`maps:{n}_held`, `{n}_held.gltf`)
end
core.recipe_shaped("maps:compass", 1,
    "-                   furnace:iron_ingot  -",
    "furnace:iron_ingot  ore:cinnabar        furnace:iron_ingot",
    "-                   furnace:iron_ingot  -")
core.recipe_shaped("maps:map", 1,
    "cane:paper  cane:paper     cane:paper",
    "cane:paper  maps:compass   cane:paper",
    "cane:paper  cane:paper     cane:paper")
-- The minimap and its two upgrades, best last: what the corner shows is the
-- best one in the bag.
local MINIMAPS = { "maps:minimap", "maps:seeking_minimap", "maps:deep_minimap" }
core.register_item("maps:minimap", 1)
core.register_item("maps:seeking_minimap", 1)
core.register_item("maps:deep_minimap", 1)
core.recipe_shapeless("maps:minimap", 1, "maps:map maps:compass furnace:gold_ingot")
core.recipe_shapeless("maps:seeking_minimap", 1, "maps:minimap ore:lapis ore:lapis ore:lapis ore:lapis")
core.recipe_shapeless("maps:deep_minimap", 1, "maps:seeking_minimap ore:diamond ore:ruby ore:ruby")

local PIXEL = 8      -- nodes a pixel of the map
local SEEN = 6       -- pixels round a player that they have seen
local TILE = 16      -- pixels a tile's side
local PAGE = 300     -- tile names a page of the index, under a value's 4096 bytes
local ALPHA = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

-- The palette: 0 unseen; 1..3 water, deep to shallow; then three heights of
-- each climate, low to high.
local CLIMATES = { "core:plains", "core:desert", "core:tundra", "core:peaks", "core:gorge", "core:beach" }
local PALETTE: { { number } } = { { 40, 70, 160 }, { 60, 100, 190 }, { 90, 140, 210 } }
for _, rgb in { { 98, 156, 66 }, { 214, 196, 130 }, { 220, 228, 230 }, { 150, 150, 156 }, { 150, 110, 80 },
                { 226, 210, 150 }, { 110, 150, 80 } } do
    for band = 0, 2 do
        local k = 0.82 + band * 0.14
        table.insert(PALETTE, { math.min(255, rgb[1] * k), math.min(255, rgb[2] * k), math.min(255, rgb[3] * k) })
    end
end
-- Then what the land is AS BUILT, where its column is loaded: the top block's
-- colour, to the nearest of these -- grass, leaves, sand, snow, stone, dirt,
-- wood, roofs, roads, glass, lamps and the like.
local BUILT_FROM = #PALETTE + 1
for _, rgb in { { 70, 120, 50 }, { 45, 95, 40 }, { 120, 170, 80 }, { 30, 70, 35 }, { 160, 190, 90 },
                { 210, 190, 120 }, { 235, 220, 170 }, { 240, 245, 250 }, { 190, 200, 210 }, { 120, 120, 125 },
                { 90, 90, 95 }, { 160, 160, 160 }, { 60, 60, 65 }, { 120, 85, 55 }, { 90, 60, 40 },
                { 170, 130, 80 }, { 200, 160, 100 }, { 140, 100, 60 }, { 160, 60, 45 }, { 120, 40, 35 },
                { 200, 90, 60 }, { 110, 100, 85 }, { 150, 140, 120 }, { 180, 210, 220 }, { 240, 220, 120 },
                { 230, 150, 50 }, { 200, 60, 160 }, { 70, 90, 200 }, { 40, 150, 150 }, { 220, 40, 40 },
                { 30, 30, 30 }, { 250, 250, 250 } } do
    table.insert(PALETTE, rgb)
end

-- ------------------------------------------------------------ the machine

local seen: { [number]: number } = {}   -- this player's pixels, by pk: their colour
local home_x, home_z = 0, 0
local routes: { [string]: { { number } } } = {}   -- this player's, by label: points x, z
local pins: { [string]: { number } } = {}          -- this player's, by label: x, z, colour
local mini = 0                                     -- the best minimap this player carries, 0 none
local function pk(px: number, pz: number): number
    return (px + 32768) * 65536 + (pz + 32768)
end

local function heard(text: string)
    local kind, rest = string.match(text, "^(%a) ?(.*)$")
    if kind == "t" then   -- a tile: "tx,tz:" and a character a pixel
        local tx, tz, code = string.match(rest or "", "^(-?%d+),(-?%d+):(%S+)$")
        if tx then
            local x0, z0 = (tonumber(tx) :: number) * TILE, (tonumber(tz) :: number) * TILE
            for i = 0, math.min(#(code :: string), TILE * TILE) - 1 do
                local c = (string.find(ALPHA, string.sub(code :: string, i + 1, i + 1), 1, true) or 1) - 1
                if c > 0 then
                    seen[pk(x0 + i % TILE, z0 + i // TILE)] = c
                end
            end
        end
    elseif kind == "r" then   -- a route: "label|x,z;x,z;..." ("label|" drops it)
        local label, pts = string.match(rest or "", "^([^|]*)|(.*)$")
        if label then
            local list = {}
            for x, z in string.gmatch(pts :: string, "(-?%d+),(-?%d+)") do
                table.insert(list, { tonumber(x) :: number, tonumber(z) :: number })
            end
            routes[label] = if #list > 0 then list else nil
        end
    elseif kind == "p" then   -- a pin: "label|x,z,c"
        local label, x, z, c = string.match(rest or "", "^([^|]*)|(-?%d+),(-?%d+),(%d+)$")
        if label then
            pins[label] = { tonumber(x) :: number, tonumber(z) :: number, tonumber(c) :: number }
        end
    elseif kind == "l" then
        mini = tonumber(rest) or 0
    elseif kind == "h" then
        local x, z = string.match(rest or "", "^(-?[%d.]+) (-?[%d.]+)$")
        home_x, home_z = tonumber(x) or 0, tonumber(z) or 0
    end
end

-- ------------------------------------------------------------ the server

core.event.define("maps:route", { fields = { player = "number", label = "string", points = "string" },
                                  cancellable = false })
-- A pin's colour: 1 violet (a portal), 2 green (a portal done), 3 gold (a
-- relic, mods/relics), 4 orange (a village, mods/villages), 5 cyan (a hidden
-- portal, mods/trophies, for a seeking minimap).
core.event.define("maps:pin", { fields = { player = "number", label = "string", x = "number", z = "number",
                                           colour = "number" },
                                cancellable = false })

if serving then
    core.net.open()

    local function send(p: number, text: string)
        if drawing then
            heard(text)
        else
            core.net.send(p, text)
        end
    end

    type Seen = { tiles: { [string]: { number } }, names: { string }, dirty: { [string]: boolean },
                  name: string, mini: number? }

    -- A pixel as built: the top block over its middle, if that column is in
    -- memory, as the nearest colour of the palette's built part; water as
    -- water. Nil where the column is not loaded.
    local function built(x: number, z: number, h: number, w: number): number?
        local top = math.max(h, w) + 24
        if not core.loaded(x, top, z) then
            return nil
        end
        for y = top, math.max(h, w) - 12, -1 do
            local b = core.get_block(x, y, z)
            if b == nil then
                return nil
            elseif b ~= 0 then
                if string.find(core.node_name(b), "water", 1, true) then
                    local deep = 0
                    while deep < 8 and string.find(core.node_name(core.get_block(x, y - deep - 1, z)), "water", 1, true) do
                        deep += 1
                    end
                    return if deep >= 8 then 1 elseif deep >= 3 then 2 else 3
                end
                local c = core.node_colour(b)
                if c ~= 0 then
                    local r, g, bl = c // 65536, (c // 256) % 256, c % 256
                    local best, at = math.huge, BUILT_FROM
                    for i = BUILT_FROM, #PALETTE do
                        local q = PALETTE[i]
                        local d = (q[1] - r) ^ 2 + (q[2] - g) ^ 2 + (q[3] - bl) ^ 2
                        if d < best then
                            best, at = d, i
                        end
                    end
                    return at
                end
            end
        end
        return nil
    end

    -- A pixel's colour on the palette: as built where it can be seen, else
    -- from the generator.
    local function paint(px: number, pz: number): number
        local x, z = px * PIXEL + PIXEL // 2, pz * PIXEL + PIXEL // 2
        local h, w = core.terrain_height(x, z), core.water_level(x, z)
        local b = built(x, z, h, w)
        if b then
            return b
        end
        if w > h then
            return if w - h >= 8 then 1 elseif w - h >= 3 then 2 else 3
        end
        local climate = table.find(CLIMATES, core.biome(x, z)) or #CLIMATES + 1
        local band = if h < 24 then 0 elseif h < 40 then 1 else 2
        return 4 + (climate - 1) * 3 + band
    end
    local function encode(codes: { number }): string
        local out = table.create(TILE * TILE)
        for i = 1, TILE * TILE do
            local c = codes[i] or 0
            out[i] = string.sub(ALPHA, c + 1, c + 1)
        end
        return table.concat(out)
    end
    local function decode(text: string): { number }
        local codes = table.create(TILE * TILE, 0)
        for i = 1, math.min(#text, TILE * TILE) do
            codes[i] = (string.find(ALPHA, string.sub(text, i, i), 1, true) or 1) - 1
        end
        return codes
    end
    local players: { [number]: Seen } = {}
    local homes: { [number]: { number } } = {}

    local function home_of(p: number): string
        local h = homes[p]
        local sx, _, sz = core.world_spawn()
        return `h {if h then h[1] else sx} {if h then h[2] else sz}`
    end

    core.event.on("bed:home", function(ev)
        homes[ev.player] = if ev.on then { ev.x + 0.5, ev.z + 0.5 } else nil
        send(ev.player, home_of(ev.player))
    end)

    local function save(s: Seen)
        local index = false
        for t in s.dirty do
            core.storage_set(`t:{s.name}:{t}`, encode(s.tiles[t]))
            index = true
        end
        s.dirty = {}
        if index then
            for page = 1, math.max(1, math.ceil(#s.names / PAGE)) do
                core.storage_set(`tiles:{s.name}:{page}`,
                    table.concat(s.names, ";", (page - 1) * PAGE + 1, math.min(#s.names, page * PAGE)))
            end
        end
    end

    local function tell(p: number, s: Seen, names: { string })
        for _, t in names do
            send(p, `t {t}:{encode(s.tiles[t])}`)
        end
    end

    -- Routes: per player name, label -> "x,z;x,z;...".
    local marked: { [string]: { [string]: string } } = {}
    local function keep_routes(name: string)
        local parts = {}
        for label, pts in marked[name] or {} do
            table.insert(parts, `{label}|{pts}`)
        end
        core.storage_set(`routes:{name}`, table.concat(parts, "#"))
    end
    local function routes_of(name: string): { [string]: string }
        local m = marked[name]
        if m == nil then
            m = {}
            for part in string.gmatch(core.storage_get(`routes:{name}`), "[^#]+") do
                local label, pts = string.match(part, "^([^|]*)|(.*)$")
                if label then
                    m[label] = pts
                end
            end
            marked[name] = m
        end
        return m
    end
    -- A route's end and how near it counts as reached.
    local function ends_of(pts: string): (number?, number?, number)
        local x, z = string.match(pts, "(-?%d+),(-?%d+)$")
        return tonumber(x), tonumber(z), tonumber(string.match(pts, "^~(%d+);")) or 40
    end
    local reveal: (number, number, number) -> () = function(_, _, _) end

    local function join(p: number): Seen
        local s: Seen = { tiles = {}, names = {}, dirty = {}, name = core.player_name(p) }
        local page = 1
        while true do
            local list = core.storage_get(`tiles:{s.name}:{page}`) or ""
            if list == "" then
                break
            end
            for t in string.gmatch(list, "[^;]+") do
                if not s.tiles[t] then
                    s.tiles[t] = decode(core.storage_get(`t:{s.name}:{t}`) or "")
                    table.insert(s.names, t)
                end
            end
            page += 1
        end
        tell(p, s, s.names)
        send(p, home_of(p))
        for label, pts in routes_of(s.name) do
            send(p, `r {label}|{pts}`)
        end
        for part in string.gmatch(core.storage_get(`pins:{s.name}`), "[^#]+") do
            send(p, `p {part}`)
        end
        return s
    end

    core.event.on("maps:pin", function(ev)
        local name = core.player_name(ev.player)
        local entry = `{ev.label}|{math.floor(ev.x)},{math.floor(ev.z)},{ev.colour}`
        local kept = {}
        for part in string.gmatch(core.storage_get(`pins:{name}`), "[^#]+") do
            if part == entry then return end   -- had it already
            if string.sub(part, 1, #ev.label + 1) ~= ev.label .. "|" then table.insert(kept, part) end
        end
        table.insert(kept, entry)
        while #kept > 64 do table.remove(kept, 1) end
        core.storage_set(`pins:{name}`, table.concat(kept, "#"))
        send(ev.player, `p {entry}`)
        reveal(ev.player :: number, math.floor(ev.x / PIXEL), math.floor(ev.z / PIXEL))
    end)

    -- A route that fits one message (512 bytes): every other point between
    -- its ends dropped until it does -- a long way drawn with its dots wider
    -- apart, rather than not sent at all.
    local function fit(label: string, pts: string): string
        while #pts + #label + 3 > 512 do
            local kept, k = {}, 0
            local all = string.split(pts, ";")
            for i, t in all do
                if not string.match(t, "^%-?%d+,%-?%d+$") or i == #all then
                    table.insert(kept, t)
                else
                    k += 1
                    if k % 2 == 1 then table.insert(kept, t) end
                end
            end
            if #kept == #all then break end
            pts = table.concat(kept, ";")
        end
        return pts
    end

    core.event.on("maps:route", function(ev)
        local name = core.player_name(ev.player)
        local m = routes_of(name)
        local points = fit(ev.label, ev.points)
        if m[ev.label] == nil and points ~= "" then
            local n = 0
            for _ in m do
                n += 1
            end
            if n >= 3 then
                local first = next(m)
                m[first :: string] = nil
                send(ev.player, `r {first}|`)
            end
        end
        m[ev.label] = if points ~= "" then points else nil
        keep_routes(name)
        send(ev.player, `r {ev.label}|{points}`)
        -- The land along it shown, 2 pixels either side: all of it, the
        -- points dropped above too.
        local lx, lz = nil, nil
        for x, z in string.gmatch(ev.points, "(-?%d+),(-?%d+)") do
            local px, pz = math.floor((tonumber(x) :: number) / PIXEL), math.floor((tonumber(z) :: number) / PIXEL)
            if px ~= lx or pz ~= lz then
                reveal(ev.player :: number, px, pz)
                lx, lz = px, pz
            end
        end
    end)

    -- Every pixel within r of (cx, cz) seen by p, and the tiles it changed sent.
    local function see(p: number, s: Seen, cx: number, cz: number, r: number)
        local changed: { [string]: boolean } = {}
        for dz = -r, r do
            for dx = -r, r do
                if dx * dx + dz * dz <= r * r then
                    local px, pz = cx + dx, cz + dz
                    local tx, tz = px // TILE, pz // TILE
                    local t = `{tx},{tz}`
                    local codes = s.tiles[t]
                    if codes == nil then
                        codes = table.create(TILE * TILE, 0)
                        s.tiles[t] = codes
                        table.insert(s.names, t)
                    end
                    local i = (pz - tz * TILE) * TILE + (px - tx * TILE) + 1
                    -- Unseen, or close by and seen before: painted again, so a
                    -- house built since shows once its builder walks past it.
                    if codes[i] == 0 or dx * dx + dz * dz <= 9 then
                        local c = paint(px, pz)
                        if c ~= codes[i] then
                            codes[i] = c
                            changed[t] = true
                            s.dirty[t] = true
                        end
                    end
                end
            end
        end
        local names = {}
        for t in changed do
            table.insert(names, t)
        end
        tell(p, s, names)
    end
    reveal = function(p: number, cx: number, cz: number)
        local s = players[p] or join(p)
        players[p] = s
        see(p, s, cx, cz, 2)
    end

    local since, saved = 0, 0
    core.event.on("core:tick", function(ev)
        since += ev.dt
        saved += ev.dt
        if since < 1 then
            return
        end
        since = 0
        local here: { [number]: boolean } = {}
        for _, p in core.players() do
            here[p] = true
            local s = players[p] or join(p)
            players[p] = s
            local level = 0
            for k, m in MINIMAPS do
                if core.bag_count(p, m) > 0 then level = k end
            end
            if level ~= s.mini then
                s.mini = level
                send(p, `l {level}`)
            end
            local x, _, z = core.player_pos(p)
            if x and z then
                see(p, s, math.floor(x / PIXEL), math.floor(z / PIXEL), SEEN)
                -- A route's end reached: off the map.
                local m = routes_of(s.name)
                for label, pts in m do
                    local ex, ez, near = ends_of(pts)
                    if ex and ez and (ex - x) ^ 2 + (ez - z) ^ 2 < near * near then
                        m[label] = nil
                        keep_routes(s.name)
                        send(p, `r {label}|`)
                    end
                end
            end
        end
        for p, s in players do
            if not here[p] then   -- left: kept, and let go
                save(s)
                players[p] = nil
                homes[p] = nil
                marked[s.name] = nil
            end
        end
        if saved >= 10 then
            saved = 0
            for _, s in players do
                save(s)
            end
        end
    end)
end

-- ------------------------------------------------------------ the machine draws

if drawing then
    core.event.on("core:net_message", function(ev)
        heard(ev.text)
    end)

    local SIDE = 64      -- pixels across the map
    local SIZE = 0.62    -- of the screen's height
    local PAPER = { 222, 205, 160 }

    -- Home's way on a dial at (cx, cy), radius rad (in screen heights): a ring,
    -- N at the top of the ring turning with the view, the needle home, and how far.
    local function dial(cx: number, cy: number, rad: number, aspect: number, x: number, z: number)
        local lx, _, lz = core.player_look(1)
        local look = math.atan2(lx or 0, -(lz or -1))
        local function at(angle: number, r: number): (number, number)
            return cx + math.sin(angle) * r / aspect, cy - math.cos(angle) * r
        end
        core.hud.rect(cx, cy, rad * 2.3, rad * 2.3, 30, 26, 20, 170)
        for i = 0, 23 do
            local ax, ay = at(i / 24 * math.pi * 2, rad)
            core.hud.rect(ax, ay, rad * 0.12, rad * 0.12, 200, 190, 160, 230)
        end
        local nx, ny = at(-look, rad * 0.78)
        core.hud.text(nx, ny, "N", rad * 0.5, 1, 240, 230, 200, 255)
        local dx, dz = home_x - x, home_z - z
        local away = math.sqrt(dx * dx + dz * dz)
        local rel = math.atan2(dx, -dz) - look
        for i = 1, 6 do
            local sx, sy = at(rel, rad * 0.11 * i)
            core.hud.rect(sx, sy, rad * 0.14, rad * 0.14, 220, 40, 30, 255)
        end
        for i = 1, 3 do
            local sx, sy = at(rel + math.pi, rad * 0.11 * i)
            core.hud.rect(sx, sy, rad * 0.12, rad * 0.12, 230, 230, 235, 255)
        end
        core.hud.text(cx, cy + rad * 1.45, if away < 3 then "home" else `home {math.floor(away)}`,
            rad * 0.45, 1, 240, 230, 200, 255)
    end

    -- The minimap: CELLS x CELLS squares of STEP nodes round the player, a
    -- row of them read again each frame (core.map_cell), shaded by how far
    -- above or below the player's feet the top is.
    local CELLS, STEP = 48, 2
    local MINI = 0.26   -- of the screen's height
    local grid: { [number]: { number } } = {}   -- row * CELLS + col -> r, g, b, top
    local next_row = 0
    -- The rare ores (a deep minimap): found a slice of the box round the
    -- player at a time, kept while the box holds them.
    local RARE: { [number]: { number } } = {}
    local RARE_NAMES: { [string]: { number } } = { ["ore:diamond_ore"] = { 120, 230, 240 },
                                                   ["ore:ruby_ore"] = { 230, 60, 120 }, ["ore:gold"] = { 240, 200, 60 } }
    for name, rgb in RARE_NAMES do
        local id = core.node_id(name)
        if id ~= 0 then RARE[id] = rgb end
    end
    local ORE_R, ORE_DOWN, ORE_UP = 24, 20, 4
    local ores: { [number]: { number } } = {}   -- pk-like key -> x, z, r, g, b, y
    local ore_slice = -ORE_R
    local function scan_ores(px: number, py: number, pz: number)
        local x = px + ore_slice
        for k, o in ores do   -- this slice is found again; what left the box goes
            if o[1] == x or math.abs(o[1] - px) > ORE_R or math.abs(o[2] - pz) > ORE_R then ores[k] = nil end
        end
        for z = pz - ORE_R, pz + ORE_R do
            for y = py - ORE_DOWN, py + ORE_UP do
                local rgb = RARE[core.get_block(x, y, z) or 0]

                if rgb then
                    ores[pk(x, z)] = { x, z, rgb[1], rgb[2], rgb[3], y }
                    break
                end
            end
        end
        ore_slice = if ore_slice >= ORE_R then -ORE_R else ore_slice + 1
    end

    core.hud.pass("maps:mini", 89, function()
        local held = core.held_item(1)
        if mini <= 0 or held == "maps:map" then
            return
        end
        local x, y, z = core.player_pos(1)
        local aspect = core.hud.aspect()
        if x == nil or aspect <= 0 then
            return
        end
        local fx, fy, fz = math.floor(x), math.floor(y :: number), math.floor(z :: number)
        local ox, oz = fx - CELLS * STEP // 2, fz - CELLS * STEP // 2
        for _ = 1, 2 do
            for col = 0, CELLS - 1 do
                local top, r, g, b = core.map_cell(ox + col * STEP, oz + next_row * STEP)
                grid[next_row * CELLS + col] = if top then { r :: number, g :: number, b :: number, top } else nil :: any
            end
            next_row = (next_row + 1) % CELLS
        end
        if mini >= 3 then scan_ores(fx, fy, fz) end

        local cell = MINI / CELLS
        local cx, cy = 1 - (MINI / 2 + 0.02) / aspect, 0.02 + MINI / 2
        local left, top = cx - MINI / 2 / aspect, cy - MINI / 2
        -- (a rect's width is in screen heights, as its height; only where it
        -- stands across is a fraction of the width)
        core.hud.rect(cx, cy, MINI + 0.012, MINI + 0.012, 40, 32, 24, 220)
        core.hud.rect(cx, cy, MINI, MINI, 20, 20, 24, 200)
        for row = 0, CELLS - 1 do
            for col = 0, CELLS - 1 do
                local c = grid[row * CELLS + col]
                if c then
                    local k = math.clamp(1 + (c[4] - fy) * 0.03, 0.55, 1.35)
                    core.hud.rect(left + (col + 0.5) * cell / aspect, top + (row + 0.5) * cell,
                        cell + 0.0006, cell + 0.0006,
                        math.min(255, c[1] * k), math.min(255, c[2] * k), math.min(255, c[3] * k), 255)
                end
            end
        end
        local function dot(wx: number, wz: number, r: number, g: number, b: number, size: number)
            local u, v = (wx - ox) / STEP, (wz - oz) / STEP
            if u >= 0 and u <= CELLS and v >= 0 and v <= CELLS then
                core.hud.rect(left + u * cell / aspect, top + v * cell, size, size, r, g, b, 255)
            end
        end
        for _, o in ores do
            dot(o[1] + 0.5, o[2] + 0.5, 0, 0, 0, cell * 1.3)
            dot(o[1] + 0.5, o[2] + 0.5, o[3], o[4], o[5], cell * 0.8)
        end
        for _, pin in pins do
            dot(pin[1], pin[2], 20, 10, 30, cell * 2.6)
            if pin[3] == 2 then dot(pin[1], pin[2], 80, 200, 90, cell * 1.7)
            elseif pin[3] == 3 then dot(pin[1], pin[2], 235, 195, 60, cell * 1.7)
            elseif pin[3] == 4 then dot(pin[1], pin[2], 205, 125, 60, cell * 1.7)
            elseif pin[3] == 5 then dot(pin[1], pin[2], 90, 230, 230, cell * 1.7)    -- a hidden portal
            else dot(pin[1], pin[2], 170, 80, 230, cell * 1.7) end
        end
        dot(home_x, home_z, 200, 30, 30, cell * 2.2)
        dot(x, z :: number, 20, 20, 20, cell * 2.4)
        dot(x, z :: number, 255, 255, 255, cell * 1.4)
        local lx, _, lz = core.player_look(1)
        local len = math.sqrt((lx or 0) ^ 2 + (lz or 0) ^ 2)
        if len > 0.01 then
            for i = 1, 3 do
                dot(x + (lx :: number) / len * STEP * i, z :: number + (lz :: number) / len * STEP * i,
                    255, 255, 255, cell * 0.9)
            end
        end
        if core.hud.zoom then core.hud.zoom(cx, top + MINI + 0.022, core.hud.scale()) end
        core.hud.text(cx, top + MINI + 0.022, `{fx}, {fz}`, 0.022, 1, 240, 230, 200, 255)
    end)

    core.hud.pass("maps:map", 90, function()
        local held = core.held_item(1)
        if held ~= "maps:map" and held ~= "maps:compass" then
            return
        end
        local x, _, z = core.player_pos(1)
        if x == nil then
            return
        end
        local aspect = core.hud.aspect()
        if aspect <= 0 then
            return
        end
        if held == "maps:compass" then
            dial(0.5, 0.12, 0.06, aspect, x, z)
            return
        end

        -- The parchment, then the pixels seen, a row at a time and a run of
        -- one colour at a time; the holder in the middle, home where it is.
        local cell = SIZE / SIDE
        local left, top = 0.5 - SIZE / 2 / aspect, 0.5 - SIZE / 2
        core.hud.rect(0.5, 0.5, SIZE + 0.03, SIZE + 0.03, 120, 90, 50, 235)
        core.hud.rect(0.5, 0.5, SIZE, SIZE, PAPER[1], PAPER[2], PAPER[3], 240)
        local ox, oz = math.floor(x / PIXEL) - SIDE // 2, math.floor(z / PIXEL) - SIDE // 2
        for row = 0, SIDE - 1 do
            local pz = oz + row
            local run, from = -1, 0
            local function flush(to: number)
                if run > 0 then
                    local rgb = PALETTE[run] or PAPER
                    local r, g, b = rgb[1], rgb[2], rgb[3]
                    local n = to - from
                    core.hud.rect(left + (from + n / 2) * cell / aspect, top + (row + 0.5) * cell,
                        n * cell + 0.0005, cell + 0.0005, r, g, b, 255)
                end
            end
            for col = 0, SIDE - 1 do
                local px = ox + col
                local c = seen[pk(px, pz)] or -1
                if c ~= run then
                    flush(col)
                    run, from = c, col
                end
            end
            flush(SIDE)
        end
        local function mark(wx: number, wz: number, r: number, g: number, b: number, s: number)
            local cx = (wx / PIXEL - ox) * cell
            local cz = (wz / PIXEL - oz) * cell
            if cx >= 0 and cx <= SIZE and cz >= 0 and cz <= SIZE then
                core.hud.rect(left + cx / aspect, top + cz, s, s, r, g, b, 255)
            end
        end
        -- Routes: a dotted red line, and a flag at the end.
        for _, pts in routes do
            for k = 1, #pts, 2 do
                mark(pts[k][1], pts[k][2], 170, 40, 30, cell * 0.8)
            end
            local e = pts[#pts]
            mark(e[1], e[2], 60, 30, 20, cell * 2.6)
            mark(e[1], e[2], 240, 200, 60, cell * 1.6)
        end
        for _, pin in pins do
            mark(pin[1], pin[2], 20, 10, 30, cell * 2.4)
            if pin[3] == 2 then mark(pin[1], pin[2], 80, 200, 90, cell * 1.5)
            elseif pin[3] == 3 then mark(pin[1], pin[2], 235, 195, 60, cell * 1.5)    -- a relic
            elseif pin[3] == 4 then mark(pin[1], pin[2], 205, 125, 60, cell * 1.5)    -- a village
            elseif pin[3] == 5 then mark(pin[1], pin[2], 90, 230, 230, cell * 1.5)    -- a hidden portal
            else mark(pin[1], pin[2], 170, 80, 230, cell * 1.5) end
        end
        mark(home_x, home_z, 200, 30, 30, cell * 2.4)
        mark(x, z, 20, 20, 20, cell * 2.2)
        mark(x, z, 255, 255, 255, cell * 1.2)
        local lx, _, lz = core.player_look(1)
        local len = math.sqrt((lx or 0) ^ 2 + (lz or 0) ^ 2)
        if len > 0.01 then
            mark(x + (lx :: number) / len * PIXEL * 2, z + (lz :: number) / len * PIXEL * 2, 255, 255, 255, cell * 0.9)
        end
        core.hud.text(0.5, top - 0.03, `{math.floor(x)}, {math.floor(z)}`, 0.03, 1, 240, 230, 200, 255)
        dial(0.5 + (SIZE / 2 + 0.09) / aspect, 0.5 - SIZE / 2 + 0.09, 0.06, aspect, x, z)
    end)
end
