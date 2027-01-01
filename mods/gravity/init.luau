--!strict
-- gravity: floors that are walls (core.body_gravity). Two things to play with.
--
-- The PANEL is a block that lights up a little, for floors, walls and ceilings
-- alike. Walk into one on a wall and you go on up it; from there into one on
-- the ceiling, and so on round a room. What holds you is the panel under your
-- feet: a jump comes down on it again, a step off its edge and you fall as
-- everybody does. A jump under one in a ceiling takes hold of it. And at the
-- foot of a wall, walking down onto any floor, you are back upright. Its face
-- that is up -- for you, as you stand -- is gold.
--
-- The BOOTS, worn on the feet, need no panel. An empty hand's right click on a
-- wall or a ceiling, as far as REACH, and that is your floor, wherever you go
-- on it; another click, anywhere, and it is the world's again. A fall they
-- turned is theirs and costs nothing. In the air too long with nothing under
-- the soles -- off the end of a wall, over the sea -- they let go by themselves.
--
-- Everything is decided here, on the server, from where a body is and which
-- way it looks; its own machine turns it and its picture (player_turn).

local side    = core.side()
local serving = side ~= "client"
local drawing = side ~= "server"

local HAND  = 6     -- how far a right click reaches a block (the engine's)
local REACH = 32    -- and how far the boots do

type Way = { number }   -- one of the six ways along the axes
local WAYS: { Way } = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }

local function dot(a: Way, b: Way): number
    return a[1] * b[1] + a[2] * b[2] + a[3] * b[3]
end

-- The way out of the face of cell c that a ray from o along d meets.
local function face(c: Way, o: Way, d: Way): Way
    local best, late = WAYS[3], -math.huge
    for k = 1, 3 do
        if math.abs(d[k]) > 1e-6 then
            local t = (c[k] + (if d[k] > 0 then 0 else 1) - o[k]) / d[k]
            if t > late then
                late = t
                best = { 0, 0, 0 }
                best[k] = if d[k] > 0 then -1 else 1
            end
        end
    end
    return best
end

local clicked: (number) -> () = function(_) end   -- the boots' click, on the server

if serving then
    core.net.open()

    local PANEL = core.register_node("gravity:panel", 70, 200, 230, true, 13, "", 0, 1.0, "metal")
    core.register_item("gravity:boots", 1, "", 0, 1.0, "", 0, "feet", 2, 195)
    core.register_model("gravity:boots", "boots.gltf")
    for _, who in { "human", "woman", "mole", "frog" } do
        core.register_model(`gravity:boots_{who}`, `boots_{who}.gltf`)
    end
    core.register_model("gravity:boots_held", "boots_held.gltf")

    core.event.on("core:world_ready", function()
        if core.item_id("deep:shard") == 0 or core.item_id("furnace:iron_ingot") == 0 then
            return
        end
        core.recipe_shaped("gravity:panel", 8,
            "furnace:iron_ingot core:glass furnace:iron_ingot",
            "core:glass         deep:shard core:glass",
            "furnace:iron_ingot core:glass furnace:iron_ingot")
        if core.item_id("armor:iron_boots") ~= 0 then
            core.recipe_shaped("gravity:boots", 1,
                "gravity:panel armor:iron_boots gravity:panel",
                "-             deep:shard       -")
        end
    end)

    -- What holds a body the way it falls: nothing (the world's own way, or
    -- another mod's), the panel under it, or its boots.
    type Body = {
        by: string,                    -- "", "panel" or "boots"
        air: number,                   -- seconds with nothing under the soles
        soft: boolean,                 -- in the fall the boots turned, which costs nothing
        quiet: number,                 -- until when it is left alone: turned just now, and not there yet
        beside: { [number]: boolean }, -- the ways it touched a wall at the last look, by WAYS
        x: number, y: number, z: number,
        click: number,                 -- when to act on a click, once it is sure no creature took it
    }
    local function body(x: number, y: number, z: number): Body
        return { by = "", air = 0, soft = false, quiet = 0, beside = {}, x = x, y = y, z = z, click = math.huge }
    end
    local bodies: { [number]: Body } = {}
    local now = 0.0

    local function at(x: number, y: number, z: number): number
        return core.get_block(math.floor(x), math.floor(y), math.floor(z)) or 0
    end

    -- The first solid block under a body at x, y, z falling along d, within
    -- `far`, looked for under its middle and its four corners: whether one of
    -- them is `want` (0 for anything).
    local function under(x: number, y: number, z: number, d: Way, far: number, want: number): boolean
        for i = 0, 4 do
            local a, b = if i == 0 then 0 elseif i <= 2 then 0.27 else -0.27, if i == 0 then 0 elseif i % 2 == 0 then 0.27 else -0.27
            local px = x + (if d[1] ~= 0 then 0 else a)
            local py = y + (if d[2] ~= 0 then 0 elseif d[1] ~= 0 then a else b)
            local pz = z + (if d[3] ~= 0 then 0 else b)
            for s = 0.05, far, 0.5 do
                local id = at(px + d[1] * s, py + d[2] * s, pz + d[3] * s)
                if id ~= 0 and core.node_solid(id) then
                    if want == 0 or id == want then
                        return true
                    end
                    break
                end
            end
        end
        return false
    end

    -- Whatever a body is by when it gets somewhere is not walked into.
    local function arrives(b: Body)
        for k = 1, #WAYS do
            b.beside[k] = true
        end
    end

    local function turn(p: number, b: Body, d: Way, by: string): boolean
        if not core.body_gravity(p, d[1], d[2], d[3]) then
            return false
        end
        b.by, b.air, b.quiet = by, 0, now + 0.4
        arrives(b)
        core.play_sound(if by == "" then "gravity:let_go" else "gravity:hold", b.x, b.y, b.z)
        return true
    end

    local DOWN = WAYS[4]

    -- Into a wall, or under a ceiling: the way it is by now and was not at the
    -- last look, when that is a panel's -- or the world's floor, from a wall.
    local function walked_into(b: Body, d: Way, look: Way, moved: Way): Way?
        local found: Way? = nil
        for k, w in WAYS do
            local side_on = dot(w, d) == 0
            if not side_on and dot(w, d) > 0 then
                continue   -- its own floor
            end
            -- Its side is 0.3 from its middle, which is 0.9 up; its head 1.8 up.
            local up, out = if side_on then 0.9 else 0, if side_on then 0.36 else 1.95
            local x, y, z = b.x - d[1] * up + w[1] * out, b.y - d[2] * up + w[2] * out, b.z - d[3] * up + w[3] * out
            local id = at(x, y, z)
            local by = id == PANEL
            if by and side_on then   -- a wall two high at least: one high is a step
                local high = at(x - d[1] * 0.8, y - d[2] * 0.8, z - d[3] * 0.8)
                by = high ~= 0 and core.node_solid(high)
            elseif not by and w == DOWN and id ~= 0 then
                by = core.node_solid(id)
            end
            if by and not b.beside[k] and (dot(moved, w) > 0.02 or side_on and dot(look, w) > 0.3) then
                found = w
            end
            b.beside[k] = by
        end
        return found
    end

    -- The boots: what is before the eye is the floor from here on, or, if they
    -- hold already, the world's floor is.
    local function step_click(p: number, b: Body)
        if b.by == "boots" then
            turn(p, b, DOWN, "")
            return
        end
        local ex, ey, ez = core.player_eye(p)
        local lx, ly, lz = core.player_look(p)
        local dx, dy, dz = core.body_down(p)
        if ex == nil or lx == nil or dx == nil then
            return
        end
        local cx, cy, cz = core.raycast(ex, ey, ez, lx, ly, lz, REACH)
        if cx == nil then
            return
        end
        local n = face({ cx, cy, cz }, { ex, ey, ez }, { lx, ly, lz })
        local d = { -n[1], -n[2], -n[3] }
        if dot(d, { dx, dy, dz }) > 0 then
            return   -- its own floor
        end
        if turn(p, b, d, if d[2] < 0 then "" else "boots") then
            b.soft = true
        else
            core.notice(p, "No room to turn over here")
        end
    end

    clicked = function(p: number)
        local b = bodies[p]
        if b ~= nil and core.worn_item(p, "feet") == "gravity:boots" then
            b.click = now + 0.1
        end
    end
    -- Last of all: a door, a chest, a machine take the click first and cancel it.
    core.event.on("core:used", 1000, function(ev)
        if ev.held == "" then
            clicked(ev.player :: number)
        end
    end)
    core.event.on("core:used_mob", function(ev)
        local b = bodies[ev.player :: number]
        if b ~= nil then
            b.click = math.huge
        end
    end)
    core.event.on("core:net_message", function(ev)
        if ev.text == "click" and core.held_item(ev.player) == "" then
            clicked(ev.player :: number)
        end
    end)

    core.event.on("core:tick", function(ev)
        now += ev.dt :: number
        local here: { [number]: boolean } = {}
        for _, p in core.players() do
            here[p] = true
            local x, y, z = core.player_pos(p)
            local dx, dy, dz = core.body_down(p)
            local lx, ly, lz = core.player_look(p)
            if x == nil or dx == nil or lx == nil then
                continue
            end
            local b = bodies[p] or body(x, y, z)
            bodies[p] = b
            local d: Way, moved: Way = { dx, dy, dz }, { x - b.x, y - b.y, z - b.z }
            b.x, b.y, b.z = x, y, z
            if dot(moved, moved) > 9 then
                arrives(b)   -- through a portal, or put there
            end
            if dy < 0 then
                b.by = ""   -- upright: put so by a death, a seat, another world
            end

            if b.soft then
                core.no_fall(p, 1)
            end
            if now < b.quiet then
                continue
            end
            local stands = under(x, y, z, d, 0.1, 0)
            if stands then
                b.soft = false
            end
            if now >= b.click then
                b.click = math.huge
                step_click(p, b)
            elseif b.by == "boots" then
                b.air = if stands or under(x, y, z, d, 2.5, 0) then 0 else b.air + ev.dt
                if core.worn_item(p, "feet") ~= "gravity:boots" then
                    turn(p, b, DOWN, "")
                elseif b.air > 4 then
                    turn(p, b, DOWN, "")
                    core.notice(p, "The gravity boots lost their grip")
                end
            elseif b.by == "panel" and not under(x, y, z, d, 2.2, PANEL) then
                turn(p, b, DOWN, "")
            elseif b.by == "panel" or dy < 0 then
                local w = walked_into(b, d, { lx, ly, lz }, moved)
                if w ~= nil then
                    turn(p, b, w, if w == DOWN then "" else "panel")
                end
            end
        end
        for p in bodies do
            if not here[p] then
                bodies[p] = nil
            end
        end
    end)
end

if drawing then
    -- The face of a panel that is up is gold: each machine's own up, so two
    -- players on two walls see it on two faces of the same one.
    local panel = core.node_id("gravity:panel")
    if panel > 0 then
        core.node_up_face(panel, 255, 190, 60)
    end

    -- core:used is a click on a block a hand reaches: past that, the player's
    -- machine says there was one.
    core.event.on("core:input", function(ev)
        if ev.action ~= "mouse_right" or core.held_item(ev.player) ~= "" then
            return
        end
        local ex, ey, ez = core.player_eye(ev.player)
        local lx, ly, lz = core.player_look(ev.player)
        if ex == nil or lx == nil or core.raycast(ex, ey, ez, lx, ly, lz, HAND) ~= nil then
            return
        end
        if serving then
            clicked(ev.player :: number)
        else
            core.net.send(0, "click")
        end
    end)
end
