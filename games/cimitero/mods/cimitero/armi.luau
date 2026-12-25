--!strict
-- What was won here stays won. A bag goes with whoever carries it from world
-- to world: left in here with the game closed, and come back to by way of the
-- square, one would find it as empty as it was out there. So this world
-- remembers which of its arms each player has, and gives back what is missing
-- when they come in. The veil and the ring are not among them: those are meant
-- to go.
local ARMS = { "pala", "pala_affilata", "promessa", "guanto", "falce", "chiave" }
local M = {}
local function key(p: number): string
    local k = string.gsub(core.player_key(p), ":", "")
    return "armi:" .. string.sub(if k ~= "" then k else core.player_name(p), 1, 48)
end
local owed: { [number]: { [string]: boolean } } = {}
local since: { [number]: number } = {}

function M.start()
    local again = 0.0
    core.event.on("core:tick", function(ev)
        again += ev.dt
        if again < 1 then return end
        again = 0
        local here: { [number]: number } = {}
        for _, p in core.players() do
            if core.player_pos(p) == nil then continue end
            here[p] = (since[p] or 0) + 1
            if here[p] < 2 then continue end                     -- let the bag they come with be there first
            local had = core.storage_get(key(p))
            if here[p] == 2 then
                local list: { [string]: boolean } = {}
                if had == "" and core.storage_get("atto2") == "fine" then had = "pala guanto falce chiave" end       -- won before this was kept
                for name in string.gmatch(had, "%S+") do
                    if core.bag_count(p, "cimitero:" .. name) == 0 then list[name] = true end
                end
                if list.pala and core.bag_count(p, "cimitero:promessa") + core.bag_count(p, "cimitero:pala_affilata") > 0 then list.pala = nil end
                owed[p] = list
            end
            for _, name in ARMS do
                if not owed[p][name] then continue end
                core.give_item(p, "cimitero:" .. name, 1)
                if core.bag_count(p, "cimitero:" .. name) > 0 then owed[p][name] = nil end        -- or there was no room: again in a moment
            end
            local now = {}
            for _, name in ARMS do
                if core.bag_count(p, "cimitero:" .. name) > 0 or owed[p][name] then table.insert(now, name) end
            end
            local text = table.concat(now, " ")
            if text ~= core.storage_get(key(p)) then core.storage_set(key(p), text) end
        end
        since = here
        for p in owed do if here[p] == nil then owed[p] = nil end end
    end)
end
return M
