--!strict
-- Bruno's gadget, which was never meant for him: whoever has seen the end (cento.luau) has it, and it opens one door only,
-- the house's (games/casa). Held and used, the door stands before them, in the sandbox or in a room of their own; used
-- near it, the door goes. There is one of it in the house, so the last one opened is the one that leads there.
local ITEM = "miccia:bracciale"
local HOUSE = "casa"
local NAME = "miccia-casa"
local KEEP = 70             -- nodes: with nobody nearer than this it closes, unless whoever opened it is in there
local REACH = 6.0
local ROOM = core.room()

core.register_item(ITEM, 1)
core.register_model("miccia:bracciale_held", "bracciale_held.gltf")
core.register_model("miccia:casa_porta", "casa_porta.gltf")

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
    local DRAWN = 0.7                                   -- seconds to come and to go
    local at: { number }? = nil                         -- x, y, z of the middle of its foot, and which way it is turned
    local there, shown = false, 0.0
    core.event.on("core:net_message", function(ev)
        local w = string.split(ev.text :: string, "\t")
        if w[1] ~= "casa_porta" then return end
        local n = { tonumber(w[2]) or 0, tonumber(w[3]) or 0, tonumber(w[4]) or 0, tonumber(w[5]) or 0 }
        there = w[6] == "1.00"
        if there then
            if at and (at[1] ~= n[1] or at[2] ~= n[2] or at[3] ~= n[3]) then shown = 0 end
            at = n
        end
    end)
    core.event.on("core:tick", function(ev)
        if at then shown = math.clamp(shown + (if there then 1 else -1) * ev.dt / DRAWN, 0, 1) end
    end)
    core.render.pass("miccia:casa", 41, function()
        local a = at
        if not a then return end
        if shown <= 0 then
            if not there then at = nil end
            return
        end
        core.render.model(core.model_id("miccia:casa_porta"), a[1], a[2], a[3], a[4], 1, 0, 0, 1 - shown)
        if shown < 1 then
            local t = math.sin(shown * math.pi)
            core.render.fx("glow", a[1], a[2] + 1, a[3], 1.6 * t, 255, 206, 120, 200 * t)
        end
    end)
    return (nil :: any)
end

type Door = { x: number, y: number, z: number, axis: number, sign: number, by: number, alone: number }
local door: Door? = nil
local MINE = ROOM == "sandbox" or string.sub(ROOM, 1, 5) == "home-"

local function tells(d: Door, on: boolean)
    local yaw = if d.axis == 0 then (if d.sign > 0 then 0 else math.pi) else d.sign * math.pi / 2
    core.net.send(0, string.format("casa_porta\t%.2f\t%.2f\t%.2f\t%.4f\t%.2f", d.x, d.y, d.z, yaw, if on then 1 else 0))
end
local function shut()
    local d = door
    if not d then return end
    door = nil
    core.room_portal_close(NAME)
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
                local new: Door = { x = cx + 0.5, y = cy, z = cz + 0.5, axis = axis, sign = -(sx + sz), by = p, alone = 0 }
                local why = "no such portal"
                if core.room_portal_set(NAME, new.x, cy + 1, new.z, axis, new.sign, 0.5, 1.0) then why = core.room_portal_link(NAME, HOUSE, "door") end
                if why ~= "" then
                    core.room_portal_close(NAME)
                    core.log("miccia: no door to the house: " .. why)
                    core.notice(p, "Il congegno si scalda, ma la porta non si apre.")
                    return
                end
                door = new
                tells(new, true)
                core.play_sound("miccia:porta_apre", new.x, new.y + 1, new.z)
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
end)
local due = 0
core.event.on("core:tick", function()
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
