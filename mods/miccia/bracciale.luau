--!strict
-- Bruno's gadget, which was never meant for him: whoever has seen the end (cento.luau) has it, and it opens one door only,
-- the house's (games/casa). Held and used, the door stands before them, in the sandbox or in a room of their own; used
-- near it, the door goes. There is one of it in the house, so the last one opened is the one that leads there.
-- It is a door like any other: it comes shut, a body is stopped by it, and its leaf turns on its hinges only when the
-- house is all there to be seen (core.portal_ready). The opening is flat, on the door's front: a frame, and no passage.
local ITEM = "miccia:bracciale"
local HOUSE = "casa"
local NAME = "miccia-casa"
local KEEP = 70             -- nodes: with nobody nearer than this it closes, unless whoever opened it is in there
local REACH = 6.0
local ROOM = core.room()

core.register_item(ITEM, 1)
core.register_model("miccia:bracciale_held", "bracciale_held.gltf")
core.register_model("miccia:casa_porta", "casa_porta.gltf")         -- the frame behind the opening's face, and its back
core.register_model("miccia:casa_cornice", "casa_cornice.gltf")     -- what of it stands before the face
core.register_model("miccia:casa_anta", "casa_anta.gltf")           -- the leaf, about its hinge

if core.side() == "client" then
    -- A block within reach: that click is the block's first (a lever, a chest), and the server's core:used, below, has it.
    local function facing(p: number): boolean
        local x, y, z = core.player_pos(p)
        local dx, dy, dz = core.player_look(p)
        if not (x and y and z and dx and dy and dz) then return true end
        return core.raycast(x, y + 1.62, z, dx, dy, dz, REACH) ~= nil
    end
    core.event.on("core:input", -20, function(ev)
        if ev.action == "mouse_right" and core.held_item(1) == ITEM and not facing(1) then
            core.net.send(0, "casa")
            ev.cancel = true
        end
    end)
    local DRAWN, SWING, SLAM = 0.7, 1.5, 0.35          -- seconds: to come and to go; for the leaf to open; to shut
    local WIDE = math.rad(160)                          -- well back beside the frame: at a right angle it hid the world out here
                                                        -- from half the room, and from the mirror in it
    local HINGE = { -0.501, 0.541 }                     -- the leaf's in the door's own measures: x, z
    local at: { number }? = nil                         -- x, y, z of the middle of its foot, and which way it is turned
    local there, unlocked = false, false
    local shown, open = 0.0, 0.0                        -- how much of it has come, how far the leaf has turned
    local asked = 0.0
    core.event.on("core:net_message", function(ev)
        local w = string.split(ev.text :: string, "\t")
        if w[1] ~= "casa_porta" then return end
        local n = { tonumber(w[2]) or 0, tonumber(w[3]) or 0, tonumber(w[4]) or 0, tonumber(w[5]) or 0 }
        there, unlocked = w[6] ~= "via", w[6] == "aperta"
        if there then
            if at and (at[1] ~= n[1] or at[2] ~= n[2] or at[3] ~= n[3]) then shown, open = 0, 0 end
            at = n
        end
    end)
    core.event.on("core:tick", function(ev)
        local a = at
        if not a then return end
        -- The house may be here for one and not yet for another: each sees the leaf open when it is there for them.
        local ready = there and core.portal_ready(a[1], a[2] + 1, a[3])
        asked -= ev.dt
        if ready and not unlocked and shown >= 1 and asked <= 0 then
            asked = 1
            core.net.send(0, "casa_pronta")
        end
        if ready and unlocked then
            open = math.min(open + ev.dt / SWING, 1)
        elseif there then
            open = 0                                    -- too far off to be looked into: shut before the green shows
        else
            open = math.max(open - ev.dt / SLAM, 0)
        end
        if there then shown = math.min(shown + ev.dt / DRAWN, 1)
        elseif open <= 0 then shown = math.max(shown - ev.dt / DRAWN, 0) end
    end)
    core.render.pass("miccia:casa", 41, function()
        local a = at
        if not a then return end
        if shown <= 0 then
            if not there then at = nil end
            return
        end
        local x, y, z, yaw = a[1], a[2], a[3], a[4]
        core.render.model(core.model_id("miccia:casa_porta"), x, y, z, yaw, 1, 0, 0, 1 - shown)
        core.render.model(core.model_id("miccia:casa_cornice"), x, y, z, yaw, 1, 0, 0, 1 - shown)
        local s, c = math.sin(yaw), math.cos(yaw)
        local turned = WIDE * open * open * (3 - 2 * open)
        core.render.model(core.model_id("miccia:casa_anta"), x + HINGE[1] * c + HINGE[2] * s, y, z - HINGE[1] * s + HINGE[2] * c,
            yaw - turned, 1, 0, 0, 1 - shown)
        if shown < 1 then
            local t = math.sin(shown * math.pi)
            core.render.fx("glow", x, y + 1, z, 1.6 * t, 255, 206, 120, 200 * t)
        end
    end)
    return (nil :: any)
end

type Door = { x: number, y: number, z: number, axis: number, sign: number, by: number, alone: number, open: boolean }
local door: Door? = nil
local MINE = ROOM == "sandbox" or string.sub(ROOM, 1, 5) == "home-"

-- What stops a body: two cells nobody sees, turned as the door is. Its sides and its back always, its leaf while it is shut.
-- What grew there is put down again when the door goes, and at the next start if the world stopped with the door in it.
local WAYS = { { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 } }
local STOPS: { { [number]: number } } = {}              -- by the way: the block of a shut door, and of an open one
for k, way in WAYS do
    STOPS[k] = {}
    for n, what in { "chiusa", "aperta" } do
        local id = core.register_node(`miccia:porta_{what}_{k}`, 200, 196, 188, true)
        core.node_model(id, core.register_model("miccia:niente", "niente.gltf"))
        core.node_selection_box(id, 0, 0, 0, 0.001, 0.001, 0.001)
        local function box(a0: number, d0: number, a1: number, d1: number)      -- across, and in depth from the back to the front
            if way[2] < 0 then d0, d1 = 1 - d1, 1 - d0 end
            if way[1] == 0 then core.node_box(id, a0, 0, d0, a1, 1, d1) else core.node_box(id, d0, 0, a0, d1, 1, a1) end
        end
        box(0, 0.59, 0.02, 1)
        box(0.98, 0.59, 1, 1)
        box(0, 0.59, 1, 0.66)                           -- a body goes through with its front a third of a node behind the face
        if n == 1 then box(0, 0.95, 1, 1) end
        STOPS[k][n] = id
    end
end
local KEPT = "porta"                                    -- in the storage: where it stands, and what was there
local function clears()
    local x, y, z, a, b = string.match(core.storage_get(KEPT), "^(%-?%d+) (%-?%d+) (%-?%d+) (%S*) (%S*)$")
    if not x then return end
    core.storage_set(KEPT, "")
    for up, was in { a, b } do core.set_block(tonumber(x) :: number, tonumber(y) :: number + up - 1, tonumber(z) :: number, core.node_id(was)) end
end
local function stops(d: Door)
    local x, z = math.floor(d.x), math.floor(d.z)
    for k, way in WAYS do
        if way[1] == d.axis and way[2] == d.sign then
            for up = 0, 1 do core.set_block(x, d.y + up, z, STOPS[k][if d.open then 2 else 1]) end
        end
    end
end

local function tells(d: Door, on: boolean)
    local yaw = if d.axis == 0 then (if d.sign > 0 then 0 else math.pi) else d.sign * math.pi / 2
    local how = if not on then "via" elseif d.open then "aperta" else "chiusa"
    core.net.send(0, string.format("casa_porta\t%.2f\t%.2f\t%.2f\t%.4f\t%s", d.x, d.y, d.z, yaw, how))
end
local function shut()
    local d = door
    if not d then return end
    door = nil
    core.room_portal_close(NAME)
    clears()
    tells(d, false)
    core.play_sound("miccia:porta_chiude", d.x, d.y + 1, d.z)
end
local function free(x: number, y: number, z: number): boolean
    local b = core.get_block(x, y, z)
    return b ~= nil and not core.node_solid(b) and not core.is_liquid(b)
end
local function solid(x: number, y: number, z: number): boolean
    local b = core.get_block(x, y, z)
    return b ~= nil and core.node_solid(b)
end
local function opens(p: number)
    local x, y, z = core.player_pos(p)
    local lx, _, lz = core.player_look(p)
    if not (x and y and z and lx and lz) then return end
    if not MINE then
        core.notice(p, if ROOM == HOUSE then "Sei già a casa." else "Da qui il congegno non sente la strada di casa.")
        return
    end
    local d = door
    if d and (d.x - x) ^ 2 + (d.y - y) ^ 2 + (d.z - z) ^ 2 < 5 * 5 then
        shut()
        return
    end
    local axis = if math.abs(lx) > math.abs(lz) then 1 else 0
    local sx = if axis == 1 then (if lx > 0 then 1 else -1) else 0
    local sz = if axis == 0 then (if lz > 0 then 1 else -1) else 0
    for _, far in { 3, 2, 4, 5 } do
        local cx, cz = math.floor(x) + sx * far, math.floor(z) + sz * far
        for _, up in { 0, 1, -1, 2, -2 } do
            local cy = math.floor(y + 0.01) + up
            -- Room for it, a floor under it, and a step to stand on before it.
            if solid(cx, cy - 1, cz) and free(cx, cy, cz) and free(cx, cy + 1, cz) and free(cx - sx, cy, cz - sz) and free(cx - sx, cy + 1, cz - sz) then
                shut()
                local new: Door = { x = cx + 0.5, y = cy, z = cz + 0.5, axis = axis, sign = -(sx + sz), by = p, alone = 0, open = false }
                local why = "no such portal"
                if core.room_portal_set(NAME, new.x, cy + 1, new.z, axis, new.sign, 0.5, 1.0, true) then why = core.room_portal_link(NAME, HOUSE, "door") end
                if why ~= "" then
                    core.room_portal_close(NAME)
                    core.log("miccia: no door to the house: " .. why)
                    core.notice(p, "Il congegno si scalda, ma la porta non si apre.")
                    return
                end
                door = new
                core.storage_set(KEPT, `{cx} {cy} {cz} {core.node_name(core.get_block(cx, cy, cz) or 0)} {core.node_name(core.get_block(cx, cy + 1, cz) or 0)}`)
                stops(new)
                tells(new, true)
                core.play_sound("miccia:tonfo", new.x, new.y + 1, new.z)
                return
            end
        end
    end
    core.notice(p, "Qui la porta non ci sta.")
end

-- After whatever the block itself does with the click, which would have claimed it.
core.event.on("core:used", 90, function(ev)
    if ev.held ~= ITEM then return end
    ev.cancel = true
    opens(ev.player :: number)
end)
core.event.on("core:net_message", function(ev)
    if ev.text == "casa" and core.held_item(ev.player) == ITEM then opens(ev.player) end
    -- Whoever is by it has the house before their eyes: it opens.
    local d = door
    if ev.text ~= "casa_pronta" or not d or d.open then return end
    local x, _, z = core.player_pos(ev.player)
    if not (x and z) or (x - d.x) ^ 2 + (z - d.z) ^ 2 > KEEP * KEEP then return end
    d.open = true
    stops(d)
    tells(d, true)
    core.play_sound("miccia:porta_apre", d.x, d.y + 1, d.z)
end)
local due, begun = 0, false
core.event.on("core:tick", function()
    if not begun then
        begun = true
        if not door then clears() end
    end
    due -= 1
    if due > 0 then return end
    due = 40
    local d = door
    if not d then return end
    tells(d, true)                                      -- for whoever has just come
    local near, inside = false, true
    for _, p in core.players() do
        if p == d.by then inside = false end
        local x, _, z = core.player_pos(p)
        if x and z and (x - d.x) ^ 2 + (z - d.z) ^ 2 < KEEP * KEEP then near = true end
    end
    d.alone = if near or inside then 0 else d.alone + 2
    if d.alone >= 20 then shut() end
end)

local B = { ITEM = ITEM, opens = opens }
function B.has(p: number): boolean return core.bag_count(p, ITEM) > 0 end
function B.gives(p: number)
    if B.has(p) then return end
    if core.give_item(p, ITEM, 1) < 1 then              -- a full bag: at their feet
        local x, y, z = core.player_pos(p)
        if x and y and z then core.drop_item(math.floor(x), math.floor(y) + 1, math.floor(z), core.item_id(ITEM), 1) end
    end
    core.notice(p, "Hai il congegno di Bruno. Tienilo in mano e premi il tasto destro: apre la porta di casa.")
end
return B
