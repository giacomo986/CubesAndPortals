--!strict
-- oil: what the jetpack burns (mods/jetpack), and somewhere for copper to go.
--
-- The chain, from the ground up:
--
--   * A WELL is a pocket of crude oil in the rock, 40 to 130 cells at y 3-12,
--     one in about every 512 by 512 of plains or desert (the "oil:wells"
--     stage below). Straight above it the ground SEEPS: a little black puddle
--     of crude and a few lumps of tar round it, so a player crossing the
--     plains sees it from a distance.
--   * A PUMP stands on the seep, and a column of DRILL PIPES goes down from it
--     to the pocket: right click the pump (or the lowest pipe's column) with
--     a drill pipe in hand and the column grows a cell down, through the rock,
--     until it meets a liquid. The pump draws, from the end of the column, the
--     nearest liquid it can reach through the hollow it has already emptied:
--     water, lava or crude, a bucket every PUMP_EVERY seconds, burning fuel
--     (a coal is four buckets).
--   * What it draws goes into a TANK beside it, or along LIQUID DUCTS to the
--     first tank (or refinery, for crude) with room; with none, into empty
--     buckets put in the pump.
--   * A REFINERY takes crude -- from the pump, from a tank beside it or from
--     buckets put in -- and, burning fuel, makes each bucket into two FUEL
--     CANISTERS and a BITUMEN in REFINE seconds. A canister is 240 s of
--     jetpack; bitumen and gravel are ASPHALT, a road that is walked faster.
--
-- The machines are mods/furnace's pattern: a chest with a rule on it, the rule
-- a modifier (core.register_abm) and not a timer, so a machine nobody is near
-- stops with its column and picks up where it left off when somebody comes
-- back; the time an operation ends kept in the cell's meta on a clock that
-- starts from the real time (os.time), shown as the furnace's bar
-- (core.container_progress).

-- ------------------------------------------------------------ the blocks

-- Crude oil: still, as lava is -- it does not flow, so a pocket stays a
-- pocket, a seep a puddle, and a pump empties the cells it takes. Black, and
-- hides nearly all of what is behind it.
local CRUDE = core.register_node("oil:crude", 24, 20, 18, false, 0, "", 0, 0.0, "")
core.node_liquid(CRUDE, 235)

-- Tar, round a seep: dug by hand, it gives a lump of bitumen.
local TAR = core.register_node("oil:tar", 38, 34, 32, true, 0, "", 0, 1.2, "soil")
core.register_item("oil:bitumen", 64, "", 0, 1.0, "")
core.node_drop_item(TAR, "oil:bitumen")

-- Asphalt: a road. Walked on a third faster (below, by core.player_factors).
local ASPHALT = core.register_node("oil:asphalt", 46, 46, 50, true, 0, "", 0, 1.5, "stone")

-- The machines: dug with a pick, as the furnace is. Cubes, each with its own
-- faces (tools/make_oil_textures.py): the pump greenish iron with a valve
-- wheel, the tank pale steel with a gauge, the refinery brick under a copper
-- band -- its firebox lit while it refines, as the furnace is.
local PUMP     = core.register_node("oil:pump", 78, 104, 88, true, 0, "", 1, 3.0, "stone")
local TANK     = core.register_node("oil:tank", 160, 166, 172, true, 0, "", 1, 3.0, "stone")
local REFINERY = core.register_node("oil:refinery", 150, 96, 70, true, 0, "", 1, 3.0, "stone")
local REF_LIT  = core.register_node("oil:refinery_lit", 196, 118, 64, true, 10, "", 1, 3.0, "stone")
core.node_drop(REF_LIT, REFINERY)

-- The drill pipe, upright through the middle of its cell, and the duct, a
-- cross of three arms that joins whatever is beside it. Not solid: light goes
-- by them, and their boxes are what stops a body.
local PIPE = core.register_node("oil:drill_pipe", 120, 120, 126, false, 0, "", 0, 0.6, "stone")
core.node_box(PIPE, 0.3125, 0, 0.3125, 0.6875, 1, 0.6875)
local DUCT = core.register_node("oil:duct", 186, 112, 70, false, 0, "", 0, 0.6, "stone")
core.node_box(DUCT, 0, 0.375, 0.375, 1, 0.625, 0.625)
core.node_box(DUCT, 0.375, 0, 0.375, 0.625, 1, 0.625)
core.node_box(DUCT, 0.375, 0.375, 0, 0.625, 0.625, 1)

-- The items: a bucket of crude, as mods/fire's bucket of lava, and the
-- canister, which a refinery fills and the jetpack burns. The canister comes
-- out of the refinery full -- there is no empty canister to make first.
local BUCKET_CRUDE = "oil:bucket_crude"
local CANISTER     = "oil:fuel_canister"
core.register_item(BUCKET_CRUDE, 1, "", 0, 1.0, "")
core.register_item(CANISTER, 16, "", 0, 1.0, "")
-- In a hand, each its own model (tools/make_held_models.py).
for _, n in { "bitumen", "bucket_crude", "fuel_canister", "drill_pipe", "duct" } do
    core.register_model(`oil:{n}_held`, `{n}_held.gltf`)
end

local EMPTY = "lakes:bucket"

-- ------------------------------------------------------------ recipes

-- Iron and copper tier, and copper for once in every machine.
local I, C = "furnace:iron_ingot", "furnace:copper_ingot"
core.recipe_shaped("oil:pump", 1,
    `{I} {C} {I}`,
    `{I} lakes:bucket {I}`,
    `{C} ore:cinnabar {C}`)
core.recipe_shaped("oil:drill_pipe", 8, I, I, I)
core.recipe_shaped("oil:duct", 6, `{C} {C} {C}`)
core.recipe_shaped("oil:tank", 1,
    `{I} {I} {I}`,
    "core:glass - core:glass",
    `{I} {I} {I}`)
core.recipe_shaped("oil:refinery", 1,
    `{C} {C} {C}`,
    "craft:brick furnace:furnace craft:brick",
    `{I} {I} {I}`)
core.recipe_shaped("oil:asphalt", 4,
    "gravel:gravel oil:bitumen gravel:gravel",
    "gravel:gravel oil:bitumen gravel:gravel")
core.recipe_shapeless("oil:asphalt", 2, "oil:bitumen rocks:cobblestone rocks:cobblestone")

-- ------------------------------------------------------------ the liquids

-- What a pump draws and a tank holds, by kind: the blocks that are a SOURCE
-- of it (a flow of water is not: it is gone the moment its source is), the
-- bucket that carries one, and the block a bucket of it pours.
type Kind = { name: string, label: string, sources: { string }, full: string, pours: string }
local KINDS: { Kind } = {
    { name = "water", label = "water", sources = { "lakes:water" }, full = "lakes:bucket_water", pours = "lakes:water" },
    { name = "lava", label = "lava", full = "fire:bucket_lava", pours = "rocks:lava",
      sources = { "rocks:lava", "inferno:lava", "track_core:lava", "assault_core:lava" } },
    { name = "crude", label = "crude oil", sources = { "oil:crude" }, full = BUCKET_CRUDE, pours = "oil:crude" },
}
local KIND_BY_NAME: { [string]: Kind } = {}
for _, k in KINDS do KIND_BY_NAME[k.name] = k end

-- By block id, found once every mod has registered its blocks: a name of a
-- mod not loaded here is 0 and is left out.
local KIND_OF: { [number]: Kind } = {}
local WATER = 0
local function find_kinds()
    for _, k in KINDS do
        for _, n in k.sources do
            local id = core.node_id(n)
            if id ~= 0 then KIND_OF[id] = k end
        end
    end
    WATER = core.node_id("lakes:water")
end
find_kinds()
core.event.on("core:world_ready", find_kinds)

local function kind_of_bucket(item: string): Kind?
    for _, k in KINDS do
        if k.full == item then return k end
    end
    return nil
end

local SIDES = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 0, 1 }, { 0, 0, -1 }, { 0, 1, 0 }, { 0, -1, 0 } }

-- ------------------------------------------------------------ fuel

-- What burns, as the furnace counts it: in smelts, a coal being eight. Asked
-- of mods/furnace (furnace:ask, answered at once), so whatever it burns these
-- burn, and two of this mod's own first: a canister is two coals, and a
-- bucket of lava three, leaving its bucket. A pump gets a bucket out of two
-- smelts (a coal, four buckets); a refinery refines one out of four (a coal,
-- two).
local FUELS: { { any } } = {
    { CANISTER, 16 },
    { "fire:bucket_lava", 24 },
}
do
    local seen: { [string]: boolean } = {}
    for _, f in FUELS do seen[f[1] :: string] = true end
    core.event.on("furnace:fuel", function(ev)
        if not seen[ev.item] then
            seen[ev.item] = true
            table.insert(FUELS, { ev.item, ev.smelts })
        end
    end)
    core.event.emit("furnace:ask", { who = "oil" })
end
local PUMP_PER_SMELT   = 0.5    -- buckets
local REFINE_PER_SMELT = 0.25   -- refines

-- ------------------------------------------------------------ containers

-- A row each, as the furnace's: what it works on, what it burns, what it made.
-- The pump's first row takes empty buckets to fill when it has nowhere else to
-- put what it draws; the refinery's, buckets of crude.
local SLOTS = 9
local ROLES = "raw raw raw fuel fuel fuel product product product"
do
    local burn = {}
    for _, f in FUELS do table.insert(burn, f[1] :: string) end
    local fuel = table.concat(burn, " ")
    core.container_roles(PUMP, ROLES)
    core.container_accepts(PUMP, "raw", EMPTY)
    core.container_accepts(PUMP, "fuel", fuel)
    for _, id in { REFINERY, REF_LIT } do
        core.container_roles(id, ROLES)
        core.container_accepts(id, "raw", BUCKET_CRUDE)
        core.container_accepts(id, "fuel", fuel)
    end
end

local function is_refinery(id: number?): boolean
    return id == REFINERY or id == REF_LIT
end

-- Item ids, asked for when first needed: an item's id is not known while the
-- mods load (a block's item form is minted after all of them).
local fuel_ids: { { number } } = {}
local back_of: { [number]: number } = {}   -- what is left of a fuel once burned
local empty_id = 0
local function resolve(): boolean
    if #fuel_ids > 0 then
        return true
    end
    empty_id = core.item_id(EMPTY)
    for _, f in FUELS do
        local id = core.item_id(f[1] :: string)
        if id ~= 0 then
            table.insert(fuel_ids, { id, f[2] :: number })
        end
    end
    local lava = core.item_id("fire:bucket_lava")
    if lava ~= 0 and empty_id ~= 0 then back_of[lava] = empty_id end
    return #fuel_ids > 0 and empty_id ~= 0
end

-- Burns from the fuel row until `heat` (in the machine's own units, `per`
-- of them a smelt) is at least one. What a bucket of lava leaves goes in
-- the `back` row, or on top of the machine.
local function stoke(x: number, y: number, z: number, per: number, back: string): number
    local heat = tonumber(core.meta_get(x, y, z, "heat")) or 0
    while heat < 1 do
        local burned = false
        for _, f in fuel_ids do
            if core.container_count(x, y, z, f[1], "fuel") > 0 then
                core.container_take(x, y, z, f[1], 1, "fuel")
                heat += f[2] * per
                local left = back_of[f[1]]
                if left and core.container_add(x, y, z, left, 1, back) > 0 then
                    core.drop_item(x, y + 1, z, left, 1)
                end
                burned = true
                break
            end
        end
        if not burned then break end
    end
    core.meta_set(x, y, z, "heat", tostring(heat))
    return heat
end

-- The clock, as the furnace's: from the real time, so what was going when
-- the server stopped finishes when it is up again.
local clock: number = os.time()
core.event.on("core:tick", function(ev)
    clock += ev.dt
end)

-- ------------------------------------------------------------ the tank

-- Up to TANK_MAX buckets of ONE liquid, in the cell's meta: "liquid" its kind,
-- "amount" how many. Broken, what was in it is LOST: a tank is a cistern and
-- not a bucket, and carrying sixteen buckets in a pocket would be a better
-- bucket than the bucket. Empty it first.
local TANK_MAX = 16
local REFINERY_MAX = 8   -- the crude a refinery holds inside, in buckets

local function tank_get(x: number, y: number, z: number): (string, number)
    local amount = tonumber(core.meta_get(x, y, z, "amount")) or 0
    local liquid = if amount > 0 then core.meta_get(x, y, z, "liquid") else ""
    return liquid, amount
end

local function tank_set(x: number, y: number, z: number, liquid: string, amount: number)
    core.meta_set(x, y, z, "liquid", if amount > 0 then liquid else "")
    core.meta_set(x, y, z, "amount", tostring(amount))
end

local function tank_room(x: number, y: number, z: number, kind: string): boolean
    local liquid, amount = tank_get(x, y, z)
    return amount < TANK_MAX and (amount == 0 or liquid == kind)
end

local function tank_says(x: number, y: number, z: number): string
    local liquid, amount = tank_get(x, y, z)
    -- One literal each, so the translations find them (tools/lang_check.py).
    if amount == 0 then
        return "Tank: empty. It holds 16 buckets of water, lava or crude oil"
    elseif liquid == "water" then
        return `Tank: water, {amount} of 16 buckets`
    elseif liquid == "lava" then
        return `Tank: lava, {amount} of 16 buckets`
    end
    return `Tank: crude oil, {amount} of 16 buckets`
end

-- ------------------------------------------------------------ where it goes

-- Where a liquid drawn by the pump at x y z goes: a tank beside it with room
-- for that liquid, or for crude a refinery with room; failing that, the same
-- at the end of a run of ducts beside it, walked breadth first up to
-- DUCT_MAX ducts. The first found, in a fixed order, every time.
local DUCT_MAX = 64
local function target(x: number, y: number, z: number, kind: string): (number?, number, number)
    local function takes(id: number?, cx: number, cy: number, cz: number): boolean
        if id == TANK then
            return tank_room(cx, cy, cz, kind)
        elseif is_refinery(id) then
            return kind == "crude" and (tonumber(core.meta_get(cx, cy, cz, "crude")) or 0) < REFINERY_MAX
        end
        return false
    end
    local queue: { { number } } = {}
    local seen: { [string]: boolean } = { [`{x},{y},{z}`] = true }
    local function look_round(cx: number, cy: number, cz: number): (number?, number, number)
        for _, s in SIDES do
            local nx, ny, nz = cx + s[1], cy + s[2], cz + s[3]
            local key = `{nx},{ny},{nz}`
            if not seen[key] then
                seen[key] = true
                local id = core.get_block(nx, ny, nz)
                if takes(id, nx, ny, nz) then
                    return nx, ny, nz
                elseif id == DUCT and #queue < DUCT_MAX then
                    table.insert(queue, { nx, ny, nz })
                end
            end
        end
        return nil, 0, 0
    end
    local tx, ty, tz = look_round(x, y, z)
    if tx then return tx, ty, tz end
    local i = 1
    while i <= #queue do
        local d = queue[i]
        i += 1
        tx, ty, tz = look_round(d[1], d[2], d[3])
        if tx then return tx, ty, tz end
    end
    return nil, 0, 0
end

-- Puts one bucket of a liquid into the tank or refinery at that cell.
local function deliver(x: number, y: number, z: number, kind: string)
    local id = core.get_block(x, y, z)
    if id == TANK then
        local _, amount = tank_get(x, y, z)
        tank_set(x, y, z, kind, amount + 1)
    elseif is_refinery(id) then
        core.meta_set(x, y, z, "crude", tostring((tonumber(core.meta_get(x, y, z, "crude")) or 0) + 1))
    end
end

-- ------------------------------------------------------------ the pump

-- Where the pump draws from: down its column of drill pipes to the first cell
-- that is not one. A liquid there is drawn. A HOLLOW there -- the pocket the
-- pump has already partly emptied, or a cave -- is searched, breadth first
-- through air and never above the end of the pipe, for the nearest liquid
-- within PUMP_REACH across and PUMP_DEPTH down: so a pocket is drained to the
-- last cell, and a pipe let into the top of a cave finds the lava at its
-- bottom.
local PIPE_MAX   = 96
local PUMP_REACH = 8
local PUMP_DEPTH = 12
local PUMP_LOOK  = 600   -- cells looked at, at most
local PUMP_EVERY = 3.0   -- seconds a bucket

local function pipe_end(x: number, y: number, z: number): number
    local cy = y - 1
    local n = 0
    while core.get_block(x, cy, z) == PIPE and n < PIPE_MAX do
        cy -= 1
        n += 1
    end
    return cy
end

local function source(x: number, y: number, z: number): (Kind?, number, number, number)
    local by = pipe_end(x, y, z)
    local id = core.get_block(x, by, z)
    if id == nil then
        return nil, 0, 0, 0
    end
    local k = KIND_OF[id]
    if k then
        return k, x, by, z
    end
    if id ~= 0 then
        return nil, 0, 0, 0
    end
    local queue: { { number } } = { { x, by, z } }
    local seen: { [string]: boolean } = { [`{x},{by},{z}`] = true }
    local i = 1
    while i <= #queue and #queue < PUMP_LOOK do
        local c = queue[i]
        i += 1
        for _, s in SIDES do
            local nx, ny, nz = c[1] + s[1], c[2] + s[2], c[3] + s[3]
            local key = `{nx},{ny},{nz}`
            if not seen[key] and ny <= by and ny > by - PUMP_DEPTH
                and math.abs(nx - x) <= PUMP_REACH and math.abs(nz - z) <= PUMP_REACH then
                seen[key] = true
                local nid = core.get_block(nx, ny, nz)
                if nid ~= nil then
                    local nk = KIND_OF[nid]
                    if nk then
                        return nk, nx, ny, nz
                    elseif nid == 0 then
                        table.insert(queue, { nx, ny, nz })
                    end
                end
            end
        end
    end
    return nil, 0, 0, 0
end

-- A lake does not run dry: a cell of water with two or more sources of water
-- beside it on its level is drawn and stays (the classic block game's
-- endless water). Lava and crude are taken, cell by cell.
local function endless(x: number, y: number, z: number): boolean
    local n = 0
    for i = 1, 4 do
        local s = SIDES[i]
        if core.get_block(x + s[1], y, z + s[3]) == WATER then n += 1 end
    end
    return n >= 2
end

-- Where this pump's drawing would go now: a tank or refinery (its cell), or
-- a bucket in its own first row filled into its last ("bucket"), or nowhere.
local function outlet(x: number, y: number, z: number, k: Kind): (string?, number, number, number)
    local tx, ty, tz = target(x, y, z, k.name)
    if tx then
        return "pipe", tx, ty, tz
    end
    local full = core.item_id(k.full)
    if full ~= 0 and core.container_count(x, y, z, empty_id, "raw") > 0 then
        for slot = 7, 9 do
            if core.container_item(x, y, z, slot) == 0 then
                return "bucket", 0, 0, 0
            end
        end
    end
    return nil, 0, 0, 0
end

local function pump_start(x: number, y: number, z: number): boolean
    local k = source(x, y, z)
    if not k or not outlet(x, y, z, k) then
        return false
    end
    if stoke(x, y, z, PUMP_PER_SMELT, "raw") < 1 then
        return false
    end
    core.meta_set(x, y, z, "due", tostring(clock + PUMP_EVERY))
    core.container_progress(x, y, z, PUMP_EVERY)
    return true
end

local function pump_stop(x: number, y: number, z: number)
    core.meta_set(x, y, z, "due", "")
    core.container_progress(x, y, z, 0)
end

-- One bucket: from the source as it is now, to the outlet as it is now.
local function pump_once(x: number, y: number, z: number)
    local k, sx, sy, sz = source(x, y, z)
    if not k then return end
    local how, tx, ty, tz = outlet(x, y, z, k)
    if not how then return end
    if not (k.name == "water" and endless(sx, sy, sz)) then
        core.set_block(sx, sy, sz, 0)
    end
    if how == "pipe" then
        deliver(tx, ty, tz, k.name)
    else
        core.container_take(x, y, z, empty_id, 1, "raw")
        core.container_add(x, y, z, core.item_id(k.full), 1, "product")
    end
    core.meta_set(x, y, z, "heat", tostring((tonumber(core.meta_get(x, y, z, "heat")) or 1) - 1))
end

core.register_abm("oil:pump", { "oil:pump" }, 0.5, 1, function(cell)
    if not resolve() then return end
    local x, y, z = cell.x, cell.y, cell.z
    local ends = tonumber(core.meta_get(x, y, z, "due"))
    if ends and ends > clock + PUMP_EVERY then
        ends = clock + PUMP_EVERY   -- the real time set back: start the bucket again
        core.meta_set(x, y, z, "due", tostring(ends))
    end
    if ends == nil then
        pump_start(x, y, z)
    elseif clock >= ends then
        pump_once(x, y, z)
        pump_stop(x, y, z)
        pump_start(x, y, z)
    end
end)

-- ------------------------------------------------------------ the refinery

-- A bucket of crude in REFINE seconds: two canisters and a bitumen. The crude
-- is kept inside ("crude", up to REFINERY_MAX buckets): poured from the
-- buckets put in its first row (their empty buckets go to its last), pumped
-- in, or drawn from a tank beside it when it has none left.
local REFINE = 8.0
local CANISTERS_PER_BUCKET = 2

local function crude_in(x: number, y: number, z: number): number
    return tonumber(core.meta_get(x, y, z, "crude")) or 0
end

local function take_in(x: number, y: number, z: number)
    local bucket = core.item_id(BUCKET_CRUDE)
    local crude = crude_in(x, y, z)
    while crude < REFINERY_MAX and core.container_count(x, y, z, bucket, "raw") > 0 do
        core.container_take(x, y, z, bucket, 1, "raw")
        crude += 1
        if core.container_add(x, y, z, empty_id, 1, "product") > 0 then
            core.drop_item(x, y + 1, z, empty_id, 1)
        end
    end
    if crude < 1 then
        for _, s in SIDES do
            local tx, ty, tz = x + s[1], y + s[2], z + s[3]
            if core.get_block(tx, ty, tz) == TANK then
                local liquid, amount = tank_get(tx, ty, tz)
                if liquid == "crude" and amount > 0 then
                    tank_set(tx, ty, tz, liquid, amount - 1)
                    crude += 1
                    break
                end
            end
        end
    end
    core.meta_set(x, y, z, "crude", tostring(crude))
end

-- Room in the last row for both of what it makes: a square empty or holding
-- the same, as the furnace asks. A full stack is found out at the end, and
-- what does not fit then goes on top of the refinery.
local function refinery_room(x: number, y: number, z: number): boolean
    local can, bit = core.item_id(CANISTER), core.item_id("oil:bitumen")
    local free, has_can, has_bit = 0, false, false
    for slot = 7, 9 do
        local it = core.container_item(x, y, z, slot)
        if it == 0 then free += 1
        elseif it == can then has_can = true
        elseif it == bit then has_bit = true end
    end
    return free >= (if has_can then 0 else 1) + (if has_bit then 0 else 1)
end

local function refine_start(x: number, y: number, z: number): boolean
    if crude_in(x, y, z) < 1 or not refinery_room(x, y, z) then
        return false
    end
    if stoke(x, y, z, REFINE_PER_SMELT, "product") < 1 then
        return false
    end
    core.meta_set(x, y, z, "due", tostring(clock + REFINE))
    core.container_progress(x, y, z, REFINE)
    return true
end

local function refine_once(x: number, y: number, z: number)
    local crude = crude_in(x, y, z)
    if crude < 1 then return end
    core.meta_set(x, y, z, "crude", tostring(crude - 1))
    core.meta_set(x, y, z, "heat", tostring((tonumber(core.meta_get(x, y, z, "heat")) or 1) - 1))
    for _, out in { { CANISTER, CANISTERS_PER_BUCKET }, { "oil:bitumen", 1 } } do
        local id = core.item_id(out[1] :: string)
        local left = core.container_add(x, y, z, id, out[2] :: number, "product")
        if left > 0 then
            core.drop_item(x, y + 1, z, id, left)
        end
    end
end

local function become(x: number, y: number, z: number, id: number, want: number)
    if id ~= want then
        core.set_block(x, y, z, want)
    end
end

core.register_abm("oil:refinery", { "oil:refinery", "oil:refinery_lit" }, 0.5, 1, function(cell)
    if not resolve() then return end
    local x, y, z = cell.x, cell.y, cell.z
    take_in(x, y, z)
    local ends = tonumber(core.meta_get(x, y, z, "due"))
    if ends and ends > clock + REFINE then
        ends = clock + REFINE
        core.meta_set(x, y, z, "due", tostring(ends))
    end
    local busy = ends ~= nil
    if ends == nil then
        busy = refine_start(x, y, z)
    elseif clock >= ends then
        refine_once(x, y, z)
        core.meta_set(x, y, z, "due", "")
        core.container_progress(x, y, z, 0)
        busy = refine_start(x, y, z)
    end
    become(x, y, z, cell.id, if busy then REF_LIT else REFINERY)
end)

-- ------------------------------------------------------------ the drill

-- A drill pipe in hand, right clicked on a pump or on a drill pipe: the
-- column under it grows one cell down. Through air, and through ground and
-- rock -- what was there is drilled to nothing -- but not through the bedrock
-- or below y 1, not through a chest or another machine, not where a block may
-- not be put (mods/guard, mods/territory), and never into a liquid: there the
-- pipe has arrived. With Shift held a drill pipe is placed as any block.
local BEDROCK = core.node_id("core:bedrock")

-- Refused where a block would be, as mods/fire asks before it pours lava.
local function may_put(player: number, x: number, y: number, z: number, id: number): boolean
    local ok, cancelled = pcall(core.event.emit, "core:pre_place", { x = x, y = y, z = z, id = id, player = player })
    return not (ok and cancelled)
end

local function drill(player: number, x: number, y: number, z: number)
    local by = pipe_end(x, y, z)
    if y - by > PIPE_MAX then
        core.notice(player, "The drill pipe goes no deeper")
        return
    end
    local id = core.get_block(x, by, z)
    if id == nil then
        return
    end
    if KIND_OF[id] then
        core.notice(player, "The pipe has reached a liquid: the pump draws it from here")
        return
    end
    local name = core.node_name(id)
    if by < 1 or id == BEDROCK or string.find(name, "^oil:") ~= nil or core.container_fill(x, by, z) >= 0 then
        core.notice(player, "The drill cannot go through what is under the pipe")
        return
    end
    if not may_put(player, x, by, z, PIPE) or core.take_item(player, "oil:drill_pipe", 1) == 0 then
        return
    end
    core.set_block(x, by, z, PIPE)
end

-- ------------------------------------------------------------ clicks

-- The look, as mods/fire walks it for its bucket of lava: the first cell that
-- is not air, and the last air before it.
local LOOK_REACH, LOOK_STEP = 6.0, 0.1
local function look_cells(player: number): ({ number }?, { number }?)
    local px, py, pz = core.player_pos(player)
    local lx, ly, lz = core.player_look(player)
    if px == nil or py == nil or pz == nil or lx == nil or ly == nil or lz == nil then
        return nil, nil
    end
    local ex, ey, ez = px, py + 1.62, pz
    local air: { number }? = nil
    local lastx, lasty, lastz = math.huge, math.huge, math.huge
    local t = 0.0
    while t <= LOOK_REACH do
        local cx, cy, cz = math.floor(ex + lx * t), math.floor(ey + ly * t), math.floor(ez + lz * t)
        t += LOOK_STEP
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

-- A bucket that comes out of a bag square: given back, or put down where
-- the player stands when the bag is full.
local function hand_over(player: number, item: string)
    if core.give_item(player, item, 1) == 0 then
        local x, y, z = core.player_pos(player)
        if x ~= nil then
            core.drop_item(math.floor(x), math.floor(y), math.floor(z), core.item_id(item), 1)
        end
    end
end

-- The machines and the tank, first of anybody (a bucket on a tank is the
-- tank's, not mods/lakes' to pour), and claimed: a right click on them is a
-- use before it is a placing.
core.event.on("core:used", -30, function(ev)
    local id, x, y, z, player, held = ev.id, ev.x, ev.y, ev.z, ev.player :: number, ev.held :: string
    if id == PIPE then
        if held == "oil:drill_pipe" then
            ev.cancel = true
            drill(player, x, y + 1, z)
        end
        return
    end
    if id == PUMP then
        ev.cancel = true
        if held == "oil:drill_pipe" then
            drill(player, x, y, z)
            return
        end
        if not source(x, y, z) then
            core.notice(player, "Nothing to pump under it: right click the pump with drill pipes to drill down")
        end
        core.container_show(x, y, z, SLOTS, player)
        return
    end
    if is_refinery(id) then
        ev.cancel = true
        -- A bucket of crude in hand pours straight in.
        if held == BUCKET_CRUDE and crude_in(x, y, z) < REFINERY_MAX then
            if core.take_item(player, BUCKET_CRUDE, 1) == 1 then
                core.meta_set(x, y, z, "crude", tostring(crude_in(x, y, z) + 1))
                hand_over(player, EMPTY)
            end
        else
            core.container_show(x, y, z, SLOTS, player)
        end
        core.notice(player, `Refinery: {crude_in(x, y, z)} of 8 buckets of crude oil inside`)
        return
    end
    if id ~= TANK then
        return
    end
    ev.cancel = true
    local liquid, amount = tank_get(x, y, z)
    if held == EMPTY then
        local k = KIND_BY_NAME[liquid]
        if amount > 0 and k and core.item_id(k.full) ~= 0 and core.take_item(player, EMPTY, 1) == 1 then
            tank_set(x, y, z, liquid, amount - 1)
            hand_over(player, k.full)
        end
    else
        local k = kind_of_bucket(held)
        if k then
            if amount > 0 and liquid ~= k.name then
                core.notice(player, "The tank holds another liquid: empty it first")
                return
            elseif amount >= TANK_MAX then
                core.notice(player, "The tank is full")
                return
            elseif core.take_item(player, held, 1) == 1 then
                tank_set(x, y, z, k.name, amount + 1)
                hand_over(player, EMPTY)
            end
        end
    end
    core.notice(player, tank_says(x, y, z))
end)

-- A bucket of crude: an empty bucket dipped in crude oil, and poured back
-- where a bucket of lava would be. Before mods/fire (-20) and mods/lakes (0),
-- which do nothing with crude and would claim the click for nothing.
core.event.on("core:used", -21, function(ev)
    if ev.held ~= EMPTY and ev.held ~= BUCKET_CRUDE then
        return
    end
    if string.find(core.node_name(ev.id), "^building:cauldron") then
        return
    end
    local player = ev.player :: number
    local hit, air = look_cells(player)
    if ev.held == EMPTY then
        if hit == nil or core.get_block(hit[1], hit[2], hit[3]) ~= CRUDE then
            return   -- water or lava: the other mods' buckets
        end
        ev.cancel = true
        if not may_put(player, hit[1], hit[2], hit[3], 0) or core.take_item(player, EMPTY, 1) == 0 then
            return
        end
        core.set_block(hit[1], hit[2], hit[3], 0)
        if core.give_item(player, BUCKET_CRUDE, 1) == 0 then
            core.set_block(hit[1], hit[2], hit[3], CRUDE)
            core.give_item(player, EMPTY, 1)
        end
        return
    end
    ev.cancel = true
    if air == nil or not may_put(player, air[1], air[2], air[3], CRUDE) then
        return
    end
    if core.take_item(player, BUCKET_CRUDE, 1) == 0 then
        return
    end
    core.set_block(air[1], air[2], air[3], CRUDE)
    core.give_item(player, EMPTY, 1)
end)

-- Broken: a machine spills what is in its squares. What its meta kept -- the
-- liquid in a tank, the crude in a refinery, the heat -- is lost with it, and
-- wiped so a block put there next does not find it.
local KEYS = { "heat", "due", "crude", "liquid", "amount" }
core.event.on("core:pre_break", function(ev)
    local id = ev.id
    if id ~= PUMP and id ~= TANK and not is_refinery(id) then
        return
    end
    if id ~= TANK then
        core.container_spill(ev.x, ev.y, ev.z)
        core.container_clear(ev.x, ev.y, ev.z)
    end
    for _, k in KEYS do core.meta_set(ev.x, ev.y, ev.z, k, "") end
end)
core.event.on("core:placed", function(ev)
    if ev.id == PUMP or ev.id == TANK or is_refinery(ev.id) then
        for _, k in KEYS do core.meta_set(ev.x, ev.y, ev.z, k, "") end
    end
end)

-- ------------------------------------------------------------ asphalt

-- A road: a third faster on foot, while the feet are on it (core.player_factors
-- with a source of its own, so it does not undo creative mode's). Looked at
-- four times a second, and said only when it changes.
local ROAD = 1.3
local on_road: { [number]: boolean } = {}
local road_look = 0.0
core.event.on("core:tick", function(ev)
    road_look += ev.dt
    if road_look < 0.25 then return end
    road_look = 0
    local here: { [number]: boolean } = {}
    for _, p in core.players() do
        here[p] = true
        local x, y, z = core.player_pos(p)
        local on = x ~= nil and core.get_block(math.floor(x), math.floor(y - 0.1), math.floor(z)) == ASPHALT
        if (on_road[p] == true) ~= on then
            on_road[p] = on
            core.player_factors(p, if on then ROAD else 1, 1, 1, 1, "oil")
        end
    end
    for p in on_road do
        if not here[p] then on_road[p] = nil end
    end
end)

-- ------------------------------------------------------------ the wells

-- One well in a REGION by REGION square at most: the square's hash picks a
-- spot, and up to TRIES spots are tried until one stands on dry plains or
-- desert -- so most squares on land have one and a square of sea has none.
-- Not on or near the plaza (20..100 on both axes, and its slopes). Under the
-- spot, a pocket: an ellipsoid of A across (3 to 4.5) and B up, its middle at
-- y 6 to 10, its outer shell ragged; crude replaces only the rock there (a
-- cave crossing it stays a cave). Above, the seep.
--
-- Everything from the seed and the square, as mods/ore's veins: and the
-- pocket and the seep, being a few cells across, may cross into the next
-- column of chunks, so each column writes its own part of every well near
-- enough to reach it.
local REGION = 512
local TRIES  = 4
local B      = 1.6
local REACH  = 7   -- how far a well's cells go from its middle, the seep's tar included

-- mods/ore's hash, and the reason for it: a 32-bit product exact in a double.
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

type Well = { x: number, z: number, ground: number, y: number, a: number, salt: number }

local function near_plaza(x: number, z: number): boolean
    return x >= -20 and x <= 140 and z >= -20 and z <= 140
end

local function find_well(rx: number, rz: number, seed: number): Well?
    for try = 0, TRIES - 1 do
        local salt = seed + 0x0117 + try * 0x2F1B
        local h1, h2 = hash(rx, rz, salt), hash(rz * 3 + 1, rx * 5 - 7, salt + 1)
        local x = rx * REGION + 16 + h1 % (REGION - 32)
        local z = rz * REGION + 16 + h2 % (REGION - 32)
        local biome = core.biome(x, z)
        if (biome == "core:plains" or biome == "core:desert") and not near_plaza(x, z) then
            local ground = core.terrain_height(x, z)
            local water = core.water_level(x, z)
            local y = 6 + bit32.rshift(h1, 16) % 5
            if (water == 0 or water <= ground) and ground - (y + 2) >= 6 then
                return { x = x, z = z, ground = ground, y = y, a = 3 + bit32.rshift(h2, 16) % 4 * 0.5, salt = h1 }
            end
        end
    end
    return nil
end

-- Asked by every column of chunks near a square's spot, worked out once.
local wells: { [string]: Well | false } = {}

local function well_in(rx: number, rz: number, seed: number): Well?
    local key = `{rx},{rz},{seed}`
    local known = wells[key]
    if known ~= nil then
        return if known then known else nil
    end
    local w = find_well(rx, rz, seed)
    wells[key] = w or false
    return w
end

-- What crude may take the place of underground, and tar on the surface: the
-- ground, the rock and the ores, by name, found at the first stage run.
local ROCKS: { [number]: boolean }? = nil
local function rocks(): { [number]: boolean }
    if ROCKS == nil then
        local r: { [number]: boolean } = {}
        for _, n in { "core:stone", "core:dirt", "core:sand", "core:grass", "core:snow", "gravel:gravel",
                      "rocks:andesite", "rocks:diorite", "rocks:granite", "rocks:deepslate", "rocks:tuff",
                      "rocks:calcite", "rocks:sandstone", "rocks:red_sand", "rocks:coarse_dirt",
                      "rocks:clay", "rocks:podzol", "rocks:dripstone_block" } do
            local id = core.node_id(n)
            if id ~= 0 then r[id] = true end
        end
        -- And every ore of mods/ore, whose blocks end in "_ore" but for
        -- the two that kept their old names.
        for id = 1, 4096 do
            local n = core.node_name(id)
            if string.find(n, "^ore:.*_ore$") ~= nil or n == "ore:iron" or n == "ore:gold" then
                r[id] = true
            end
        end
        ROCKS = r
    end
    return ROCKS :: { [number]: boolean }
end

local function write_well(ctx: MapgenStage, w: Well)
    local R = rocks()
    local function inside(x: number, z: number): boolean
        return x >= ctx.min_x and x <= ctx.max_x and z >= ctx.min_z and z <= ctx.max_z
    end
    -- The pocket.
    local span = math.ceil(w.a)
    for x = math.max(ctx.min_x, w.x - span), math.min(ctx.max_x, w.x + span) do
        for z = math.max(ctx.min_z, w.z - span), math.min(ctx.max_z, w.z + span) do
            for y = w.y - 2, w.y + 2 do
                local dx, dy, dz = x - w.x, y - w.y, z - w.z
                local d = (dx * dx + dz * dz) / (w.a * w.a) + (dy * dy) / (B * B)
                if d <= 1 and not (d > 0.6 and hash(x * 7 + y, z, w.salt) % 3 == 0) and y >= 1 then
                    local id = core.get_block(x, y, z)
                    if id ~= nil and R[id] then
                        core.set_block(x, y, z, CRUDE)
                    end
                end
            end
        end
    end
    -- The seep: a puddle of crude on a bed of tar in the middle and on each
    -- side as high as the middle; lumps of tar round it, some standing up.
    for _, c in { { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
        local x, z = w.x + c[1], w.z + c[2]
        if inside(x, z) and core.terrain_height(x, z) == w.ground then
            local top = core.get_block(x, w.ground - 1, z)
            if top ~= nil and R[top] then
                core.set_block(x, w.ground - 1, z, CRUDE)
                local under = core.get_block(x, w.ground - 2, z)
                if under ~= nil and R[under] then
                    core.set_block(x, w.ground - 2, z, TAR)
                end
            end
        end
    end
    for i = 1, 7 do
        local h = hash(w.x + i * 13, w.z - i * 7, w.salt + i)
        local ox, oz = h % 7 - 3, bit32.rshift(h, 3) % 7 - 3
        local x, z = w.x + ox, w.z + oz
        if math.abs(ox) + math.abs(oz) > 1 and inside(x, z) then
            local t = core.terrain_height(x, z)
            local top = core.get_block(x, t - 1, z)
            if top ~= nil and R[top] then
                core.set_block(x, t - 1, z, TAR)
                if bit32.rshift(h, 6) % 3 == 0 and core.get_block(x, t, z) == 0 then
                    core.set_block(x, t, z, TAR)
                end
            end
        end
    end
    if inside(w.x, w.z) then
        core.log(`oil: a well at {w.x} {w.ground} {w.z}, its pocket at y {w.y}`)
    end
end

core.register_mapgen("oil:wells", function(ctx)
    local r0x, r1x = math.floor((ctx.min_x - REACH) / REGION), math.floor((ctx.max_x + REACH) / REGION)
    local r0z, r1z = math.floor((ctx.min_z - REACH) / REGION), math.floor((ctx.max_z + REACH) / REGION)
    for rx = r0x, r1x do
        for rz = r0z, r1z do
            -- Only a square whose spot could be near this column is worked
            -- out: the biome and the height asked for at most four spots.
            local w = well_in(rx, rz, ctx.seed)
            if w and w.x + REACH >= ctx.min_x and w.x - REACH <= ctx.max_x
                and w.z + REACH >= ctx.min_z and w.z - REACH <= ctx.max_z then
                write_well(ctx, w)
            end
        end
    end
end)

-- ------------------------------------------------------------ /oilwell

-- The nearest well, worked out from the seed as the stage does -- so a square
-- nobody has been to yet has its well too. For an admin: it gives away what
-- the plains are there to be crossed for. `tp` puts them beside its seep.
local SEARCH = 4   -- squares out on each side: 4 x 512 is about two thousand nodes

-- Which way, a whole line each so that a translation has it whole (lines of
-- assets/lang; tools/lang_check.py does not see them in this table). +x is
-- east and +z south, as the minimap draws them.
local WAY = { "It is to the east.", "It is to the south-east.", "It is to the south.",
              "It is to the south-west.", "It is to the west.", "It is to the north-west.",
              "It is to the north.", "It is to the north-east." }
local function compass(dx: number, dz: number): string
    local i = math.floor(math.atan2(dz, dx) / (math.pi / 4) + 0.5) % 8
    return WAY[i + 1]
end

core.command("oilwell", "[tp] -- where the nearest oil well is; tp takes you beside it", "admin")
core.event.on("core:command", function(ev)
    if ev.name ~= "oilwell" then
        return
    end
    local p = ev.player
    local px, _, pz = core.player_pos(p)
    if px == nil then
        return
    end
    local seed = core.seed()
    local crx, crz = math.floor(px / REGION), math.floor(pz / REGION)
    local best: Well? = nil
    local best_d = math.huge
    for rx = crx - SEARCH, crx + SEARCH do
        for rz = crz - SEARCH, crz + SEARCH do
            local w = well_in(rx, rz, seed)
            if w then
                local d = math.sqrt((w.x - px) ^ 2 + (w.z - pz) ^ 2)
                if d < best_d then
                    best, best_d = w, d
                end
            end
        end
    end
    if best == nil then
        core.chat(p, `No oil well within {SEARCH * REGION} nodes: no plains or desert near enough.`)
        return
    end
    local w = best :: Well
    if string.lower(string.match(ev.args or "", "^%s*(%S*)") or "") == "tp" then
        -- Beside the seep, not in it: three cells east, on that column's ground.
        local x, z = w.x + 3, w.z
        core.player_place(p, x + 0.5, core.terrain_height(x, z) + 0.1, z + 0.5)
        core.chat(p, `Oil well at {w.x} {w.ground} {w.z}, its pocket at y {w.y}: you are beside it.`)
        return
    end
    core.chat(p, `Oil well at {w.x} {w.ground} {w.z}, {math.floor(best_d)} nodes away, its pocket at y {w.y}. /oilwell tp takes you there.`)
    core.chat(p, compass(w.x - px, w.z - pz))
end)

core.log(`oil: wells one in {REGION}x{REGION}, a pump {PUMP_EVERY} s a bucket, a refinery {REFINE} s a bucket`)
