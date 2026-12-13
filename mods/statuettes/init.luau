--!strict
-- statuettes: an item named "<mod>:statuette_<kind>" puts the creature
-- "<mod>:<kind>" on the block it is right clicked on, and is spent.
--
-- The item is registered by the mod whose creature it is, beside it, with its
-- "_held" model (mods/mobs, deep, villagers, games/inferno's inferno; an
-- add-on's too): a world has the statuettes of the creatures it has, and this
-- file knows none of them by name. There is no recipe: they come from the
-- creative catalogue and /give. Made by tools/make_statuettes.py.

local function free(x: number, y: number, z: number): boolean
    local b = core.get_block(x, y, z)
    return not core.node_solid(b) and core.node_name(b) ~= "rocks:lava"
end

core.event.on("core:used", function(ev)
    if ev.cancel then return end   -- a chest opened, a door
    local mod, kind = string.match(ev.held, "^([%w_]+):statuette_([%w_]+)$")
    if mod == nil then return end
    ev.cancel = true
    -- Where there is room: on the block, or on the first free one over it.
    local y = ev.y
    while y < ev.y + 4 and not (free(ev.x, y, ev.z) and free(ev.x, y + 1, ev.z)) do
        y += 1
    end
    if y == ev.y + 4 then
        core.notice(ev.player, "There is no room here.")
        return
    end
    if core.take_item(ev.player, ev.held, 1) ~= 1 then return end
    local id = core.spawn_mob(`{mod}:{kind}`, ev.x + 0.5, y, ev.z + 0.5)
    if id == 0 then   -- a peaceful world takes no enemy
        core.give_item(ev.player, ev.held, 1)
        core.notice(ev.player, if core.peaceful() then "It cannot appear in a peaceful world." else "Nobody appears.")
        return
    end
    local px, _, pz = core.player_pos(ev.player)
    if px ~= nil then core.mob_face(id, px, pz) end
end)
