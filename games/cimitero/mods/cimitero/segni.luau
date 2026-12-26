--!strict
-- Who has a sign over their head, and which (mods/marks): "new" over whoever
-- has a mission to give, "next" over whoever the one under way is waiting
-- for. Each character's own file says so here, with a function asked a couple
-- of times a second for every player near enough to see it. The same file in
-- both worlds.
local T = require("./talk")
export type Sign = "new" | "next" | nil
type Who = { id: () -> number, up: number, says: (number) -> Sign }
local all: { Who } = {}
local M = {}
-- `id`: the creature, 0 while there is none.
function M.over(id: () -> number, up: number, says: (number) -> Sign) table.insert(all, { id = id, up = up, says = says }) end
local again = 0.0
core.event.on("core:tick", function(ev)
    again -= ev.dt
    if again > 0 then return end
    again = 0.5
    for _, w in all do
        local id = w.id()
        if id == 0 then continue end
        local x, _, z = core.mob_pos(id)
        if x == nil or z == nil then continue end
        for _, p in core.players() do
            local px, _, pz = core.player_pos(p)
            if px == nil or pz == nil or (px - x) ^ 2 + (pz - z) ^ 2 > 70 * 70 or T.of(p) then continue end
            local sign = w.says(p)
            if sign then core.event.emit("marks:mark", { player = p, mob = id, sign = sign :: string, up = w.up }) end
        end
    end
end)
return M
