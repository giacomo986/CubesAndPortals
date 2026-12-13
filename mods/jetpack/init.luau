--!strict
-- jetpack: the flight pack, taken off the robot (mods/robot/robot.gltf no
-- longer has it) and worn on its own in the back square of the bag.
--
-- jetpack.gltf is two tanks, a motor between them, two nozzles and two flames,
-- in cubes (tools/make_wear_cubes.py), on the robot's own skeleton, so it is
-- posed bone by bone with its wearer: the flames hang on "jet_flame", which
-- the robot's fly and fly_hover clips grow and every other clip keeps at
-- nothing. And it is what flies: without it on the back, F does nothing and a
-- player in the air falls (core.player_fly).
--
-- And it BURNS something (asked 2026-12-09, with the oil of mods/oil): a tank
-- measured in seconds of flight, at most TANK_MAX, kept per player by name
-- across a restart and across the rooms of a server (the mod's shared
-- storage, as mods/hunger keeps the belly -- the pack goes where its wearer
-- goes). A second is burned for every second the wearer is up in the air
-- under it: not standing on the ground, not swimming, and not plainly
-- falling (see airborne below). When the tank runs low in the air, or is
-- empty, the pack takes ONE thing that burns out of the bag by itself (FUELS):
-- a fuel canister of mods/oil, or a bucket of lava of mods/fire, which leaves
-- the empty bucket where it was. Nothing left: a notice at 15 and at 5
-- seconds, and at nothing the flight goes off and down the wearer comes. A
-- canister held in the hand and right clicked loads it at once, up to the top.
--
-- Free for whoever another mod says (jetpack:free, creative mode), and free
-- in a world where nothing it burns exists at all (the kart track: neither
-- mods/fire nor mods/oil is loaded there), as it was before it had a tank.
--
-- `side = both`, for the gauge: the server keeps the tank and tells the
-- wearer's machine the seconds left, which draws a small bar beside the
-- hotbar (core.hud), only while the pack is worn and burning.

local side    = core.side()
local serving = side ~= "client"
local drawing = side ~= "server"

local TANK_MAX = 600   -- seconds of flight a full tank holds
local LOW      = 30    -- under this, in the air, one more thing is loaded
-- What it burns, first in the list taken first, and how many seconds each is
-- worth; `back` is what is left of it in the bag. Coal is NOT here, on
-- purpose: a pack that ate the coal meant for the furnace without being asked
-- would empty a bag of its commonest fuel unseen. Coal goes into mods/oil's
-- refinery instead.
local FUELS: { { any } } = {
    { "oil:fuel_canister", 240, "oil:empty_canister" },
    { "oil:biofuel_canister", 240, "oil:empty_canister" },   -- from crops, as good
    { "fire:bucket_lava", 90, "lakes:bucket" },
}
-- What a right click loads by hand.
local CANISTERS: { [string]: boolean } = { ["oil:fuel_canister"] = true, ["oil:biofuel_canister"] = true }

local REACH = 6   -- how far a right click reaches a block (the engine's)

local shown = -1   -- what the gauge on this machine shows: seconds left, -1 none
local fill_by_hand: (number) -> () = function(_) end

-- Whether a block is within a right click's reach where that player looks:
-- then core:used was the click, and the air click below is not.
local function facing_block(p: number): boolean
    local x, y, z = core.player_pos(p)
    local dx, dy, dz = core.player_look(p)
    if x == nil or y == nil or z == nil or dx == nil or dy == nil or dz == nil then
        return true
    end
    return core.raycast(x, y + 1.62, z, dx, dy, dz, REACH) ~= nil
end

if serving then
    core.net.open()

    core.register_item("jetpack:jetpack", 1, "", 0, 1.0, "", 0, "back")
    core.register_model("jetpack:jetpack", "jetpack.gltf")
    for _, who in { "human", "woman", "mole", "frog" } do   -- the same against their backs (fitted_piece, the client)
        core.register_model(`jetpack:jetpack_{who}`, `jetpack_{who}.gltf`)
    end
    core.register_model("jetpack:jetpack_held", "jetpack_held.gltf")   -- in the hand (tools/make_held_models.py)

    -- Where the furnace's ingots are, once every mod has loaded (no `depends`:
    -- the track world has no furnace and takes the pack from the creative panel).
    core.event.on("core:world_ready", function()
        if core.item_id("furnace:iron_ingot") == 0 then
            return
        end
        -- Of mods/parts' plates and valves where it is (two valves, one a
        -- nozzle, for what it burns); of ingots where it is not.
        if core.item_id("parts:valve") ~= 0 then
            core.recipe_shaped("jetpack:jetpack", 1,
                "parts:iron_plate furnace:gold_ingot parts:iron_plate",
                "parts:valve      -                  parts:valve",
                "parts:iron_plate -                  parts:iron_plate")
        else
            core.recipe_shaped("jetpack:jetpack", 1,
                "furnace:iron_ingot furnace:gold_ingot furnace:iron_ingot",
                "furnace:iron_ingot -                  furnace:iron_ingot",
                "furnace:iron_ingot -                  furnace:iron_ingot")
        end
    end)

    -- Flight without the pack, for whoever another mod says: mods/creative's
    -- creative mode emits "jetpack:free" with { player = id, on = bool }.
    local free: { [number]: boolean } = {}
    core.event.define("jetpack:free", { fields = { player = "number", on = "boolean" }, cancellable = false })
    core.event.on("jetpack:free", function(ev)
        free[ev.player] = ev.on or nil
    end)

    -- Whether this world has anything the pack burns. Asked once every mod has
    -- registered its items: before that an item nobody has yet is 0.
    local burns: boolean? = nil
    local function fuelled(): boolean
        if burns == nil then
            burns = false
            for _, f in FUELS do
                if core.item_id(f[1] :: string) ~= 0 then
                    burns = true
                end
            end
        end
        return burns :: boolean
    end

    -- The liquids, by name: a body in one swims and is held up, and is not
    -- flying. Found when first needed (a block of a mod loaded after this one
    -- is 0 at load).
    local LIQUID_NAMES = { "lakes:water", "rocks:lava", "inferno:lava", "track_core:lava",
                           "assault_core:lava", "oil:crude" }
    local liquid: { [number]: boolean }? = nil
    local function is_liquid(id: number): boolean
        if liquid == nil then
            local l: { [number]: boolean } = {}
            for _, n in LIQUID_NAMES do
                local i = core.node_id(n)
                if i ~= 0 then l[i] = true end
            end
            for level = 1, 6 do
                local i = core.node_id(`lakes:flow{level}`)
                if i ~= 0 then l[i] = true end
            end
            liquid = l
        end
        return (liquid :: { [number]: boolean })[id] == true
    end

    -- Up in the air under the pack: nothing solid and no liquid under any of
    -- the four corners of the feet for CLEAR nodes down. A jump reaches 1.28
    -- (the engine's 8 m/s against 25 of gravity), so hopping about on foot
    -- with the pack on burns nothing; hovering a hand over the ground is free
    -- too, and that is the price of not asking the client what it pressed.
    local CLEAR = 1.5
    local HALF  = 0.3   -- the body's half width, near enough
    local function airborne(p: number): boolean
        local x, y, z = core.player_pos(p)
        if x == nil then
            return false
        end
        local feet = core.get_block(math.floor(x), math.floor(y), math.floor(z))
        if feet == nil or is_liquid(feet) then
            return false
        end
        for _, c in { { -HALF, -HALF }, { HALF, -HALF }, { -HALF, HALF }, { HALF, HALF } } do
            local cx, cz = math.floor(x + c[1]), math.floor(z + c[2])
            local top, bottom = math.floor(y - 0.05), math.floor(y - CLEAR)
            for cy = top, bottom, -1 do
                local id = core.get_block(cx, cy, cz)
                if id == nil or id ~= 0 and (core.node_solid(id) or is_liquid(id)) then
                    return false
                end
            end
        end
        return true
    end

    -- Faster down than flying goes without sprint (14 m/s): that body has
    -- stepped off something and is falling, not flying, and gravity is free.
    local FALLING = -20

    type Pack = { name: string, fuel: number, said: number, last_y: number?, warned: number, shown: number }
    local packs: { [number]: Pack } = {}

    local function pack(p: number): Pack
        local k = packs[p]
        if k == nil then
            local name = core.player_name(p)
            local saved = tonumber(core.shared_storage_get("f:" .. name))
            k = { name = name, fuel = saved or 0, said = math.floor(saved or 0), last_y = nil,
                  warned = math.huge, shown = -2 } :: Pack
            packs[p] = k
        end
        return k :: Pack
    end

    -- Kept in whole seconds, so the store is written once a second of flight
    -- and not sixty times.
    local function keep(k: Pack)
        local whole = math.floor(k.fuel)
        if whole ~= k.said then
            k.said = whole
            core.shared_storage_set("f:" .. k.name, tostring(whole))
        end
    end

    -- The gauge: -1 hides it.
    local function show(p: number, value: number)
        local k = pack(p)
        if k.shown == value then
            return
        end
        k.shown = value
        if drawing then
            shown = value   -- this process draws it too
        else
            core.net.send(p, tostring(value))
        end
    end

    -- One thing out of the bag into the tank, if it fits whole. Returns the
    -- seconds it was worth, 0 for nothing taken.
    local function load(p: number, k: Pack, only: string?): number
        for _, f in FUELS do
            local item, secs, back = f[1] :: string, f[2] :: number, f[3] :: string
            if (only == nil or only == item) and k.fuel + secs <= TANK_MAX
                and core.item_id(item) ~= 0 and core.bag_count(p, item) > 0 then
                if back ~= "" then
                    -- The empty bucket in the lava's own square; one that
                    -- does not fit goes on the ground at the wearer's feet.
                    local fit = core.swap_item(p, item, back, 1)
                    if fit < 0 then
                        continue
                    end
                    if fit == 0 then
                        local x, y, z = core.player_pos(p)
                        if x ~= nil then
                            core.drop_item(math.floor(x), math.floor(y), math.floor(z), core.item_id(back), 1)
                        end
                    end
                elseif core.take_item(p, item, 1) == 0 then
                    continue
                end
                k.fuel += secs
                k.warned = math.huge
                keep(k)
                return secs
            end
        end
        return 0
    end

    local function has_fuel(p: number): boolean
        for _, f in FUELS do
            if core.item_id(f[1] :: string) ~= 0 and core.bag_count(p, f[1] :: string) > 0 then
                return true
            end
        end
        return false
    end

    -- A canister right clicked while wearing the pack: loaded now, on a
    -- block (core:used) or at the air (the client's half asks, below).
    fill_by_hand = function(p: number)
        if core.worn_item(p, "back") ~= "jetpack:jetpack" or not fuelled() then
            return
        end
        local k = pack(p)
        if load(p, k, core.held_item(p)) > 0 then
            core.notice(p, `Jetpack: a fuel canister loaded, {math.floor(k.fuel)} s of flight`)
        else
            core.notice(p, `The jetpack's tank is full: {math.floor(k.fuel)} s of flight`)
        end
    end

    core.event.on("core:used", function(ev)
        if not CANISTERS[ev.held] or core.worn_item(ev.player, "back") ~= "jetpack:jetpack" then
            return
        end
        -- A machine of mods/oil takes a canister into its fuel row itself.
        if string.find(core.node_name(ev.id), "^oil:") then
            return
        end
        ev.cancel = true
        fill_by_hand(ev.player :: number)
    end)
    core.event.on("core:net_message", function(ev)
        if ev.text == "fill" and not facing_block(ev.player) and CANISTERS[core.held_item(ev.player)] then
            fill_by_hand(ev.player :: number)
        end
    end)

    -- Looked at every tick, and said only when it changes: take it off in the
    -- air and down you come; run the tank dry and the same.
    local flies: { [number]: boolean } = {}
    core.event.on("core:tick", function(ev)
        local here: { [number]: boolean } = {}
        local dt = ev.dt :: number
        for _, p in core.players() do
            here[p] = true
            local worn = core.worn_item(p, "back") == "jetpack:jetpack"
            local on = free[p] == true
            if not on and worn then
                if not fuelled() then
                    on = true
                    show(p, -1)
                else
                    local k = pack(p)
                    local _, y, _ = core.player_pos(p)
                    local up = airborne(p)
                    local falling = y ~= nil and k.last_y ~= nil and dt > 0
                        and (y - (k.last_y :: number)) / dt < FALLING
                    k.last_y = y
                    if up and not falling and k.fuel > 0 then
                        local before = k.fuel
                        k.fuel = math.max(0, k.fuel - dt)
                        -- Fifteen seconds and five, said once each as the
                        -- tank goes past them with nothing left to load.
                        for _, mark in { 15, 5 } do
                            if before > mark and k.fuel <= mark and k.warned > mark and not has_fuel(p) then
                                k.warned = mark
                                core.notice(p, `Jetpack fuel low: {mark} s left, and nothing in the bag it burns`)
                            end
                        end
                        if k.fuel <= 0 then
                            core.notice(p, "The jetpack is out of fuel")
                        end
                        keep(k)
                    end
                    if (up and k.fuel < LOW) or k.fuel <= 0 then
                        local got = load(p, k)
                        if got > 0 then
                            core.notice(p, `Jetpack: {got} s of fuel loaded from the bag, {math.floor(k.fuel)} s of flight`)
                        end
                    end
                    on = k.fuel > 0
                    show(p, math.floor(k.fuel))
                end
            else
                show(p, -1)
            end
            if flies[p] ~= on and core.player_fly(p, on) then
                flies[p] = on
            end
        end
        for p in flies do
            if not here[p] then
                flies[p] = nil
                free[p] = nil
            end
        end
        for p in packs do
            if not here[p] then
                packs[p] = nil
            end
        end
    end)
end

if drawing then
    if not serving then
        core.event.on("core:net_message", function(ev)
            shown = tonumber(ev.text) or shown
        end)
    end

    -- A canister right clicked at the air: core:used is only a click on a
    -- block, so the player's machine asks the server.
    core.event.on("core:input", function(ev)
        if ev.action ~= "mouse_right" or not CANISTERS[core.held_item(ev.player)] or facing_block(ev.player) then
            return
        end
        if serving then
            fill_by_hand(ev.player :: number)
        else
            core.net.send(0, "fill")
        end
    end)

    -- A thin upright bar just right of the hotbar, the engine's measures
    -- (client/ui/hud.cpp: a slot is 0.075 of the height, nine slots and eight
    -- gaps of a tenth of one), grown with the interface as they are. Orange,
    -- red under fifteen seconds.
    core.hud.pass("jetpack:gauge", 50, function()
        local aspect = core.hud.aspect()
        if shown < 0 or aspect <= 0 or not core.engine_hud_on() then
            return
        end
        local k = core.hud.scale()
        local SLOT, PAD = 0.075 * k, 0.0075 * k
        local WIDE = 9 * SLOT + 8 * PAD
        local W = SLOT * 0.22
        local bottom = 1 - 0.02
        local cy = bottom - SLOT / 2
        local cx = 0.5 + (WIDE / 2 + PAD * 3 + W / 2) / aspect
        core.hud.rect(cx, cy, W + PAD, SLOT + PAD, 20, 20, 24, 150)
        local frac = math.clamp(shown / TANK_MAX, 0, 1)
        local h = SLOT * frac
        if h > 0 then
            if shown < 15 then
                core.hud.rect(cx, bottom - h / 2, W, h, 220, 60, 40, 255)
            else
                core.hud.rect(cx, bottom - h / 2, W, h, 240, 150, 40, 255)
            end
        end
        core.hud.text(cx, bottom - SLOT - PAD * 2 - 0.012, `{shown}`, 0.018, 1, 240, 220, 180, 230)
    end)
end
