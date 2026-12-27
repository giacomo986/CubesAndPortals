--!strict
-- shipyard: the levels of the Morsalto's six parts, the same in every world of
-- the server. What a mod keeps is its own, and what flies her in the sandbox
-- (the add-on morsalto) is not what fights with her in the Shoal
-- (games/secca): this mod is in both worlds, and what it keeps is shared.
--
--   shipyard:levels  what they are, "1 1 1 1 1 1", in the order of PARTS; said
--                    at the start, whenever it changes and now and then
--   shipyard:set     what they are from now on, the same way
local PARTS = { "scafo", "cabina", "prua", "cannoni", "motori", "vele" }
local TOP = 3
core.event.define("shipyard:levels", { fields = { levels = "string" }, cancellable = false })
core.event.define("shipyard:set", { fields = { levels = "string" }, cancellable = false })

local function clean(text: string): string
    local list, i = {}, 0
    for w in string.gmatch(text, "%d+") do
        i += 1
        if i <= #PARTS then list[i] = tostring(math.clamp(tonumber(w) or 1, 1, TOP)) end
    end
    for k = i + 1, #PARTS do list[k] = "1" end
    return table.concat(list, " ")
end

core.event.on("shipyard:set", function(ev)
    local now = clean(ev.levels)
    core.shared_storage_set("morsalto", now)
    core.event.emit("shipyard:levels", { levels = now })
end)
-- Another world may have changed it: read again, not remembered.
local wait = 0.0
core.event.on("core:tick", function(ev)
    wait -= ev.dt
    if wait > 0 then return end
    wait = 1
    core.event.emit("shipyard:levels", { levels = clean(core.shared_storage_get("morsalto")) })
end)
