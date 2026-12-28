--!strict
-- pact: the souls put right, the same count in every world of the server
-- (docs/SPOSI_E_ORCO.it.md, "I due finali"). The graveyard and the wasteland
-- each keep their own; the last battle (games/soglia) and the wedding
-- (mods/wedding) are elsewhere, and ask here. As mods/shipyard, this mod is in
-- all of those worlds, and what it keeps is shared.
--
--   pact:paid    a world says how many it has put right so far
--   pact:count   how many in all, how many are enough and how many there are;
--                and how the story stands (`state`: "", "won" the last enemy
--                beaten, "wed" the feast over) with what became of the two
--                (`fate`: "", "stay", "go"); said now and then
--   pact:sets    how the story stands from now on, and that fate
local THERE: { [string]: number } = {
    cimitero = 4 + 3 + 10,      -- the shuffled stones, the three of the stopped village, the Celebrante's
    wasteland = 4 + 10,         -- the passengers, the Divoratore's
}
-- Forty of sixty, once every side mission is in the game: until then, two thirds of the souls there are.
local SHARE = 40 / 60

core.event.define("pact:paid", { fields = { world = "string", souls = "number" }, cancellable = false })
core.event.define("pact:count", { fields = { souls = "number", need = "number", of = "number", state = "string", fate = "string" }, cancellable = false })
core.event.define("pact:sets", { fields = { state = "string", fate = "string" }, cancellable = false })

local function says()
    local souls, of = 0, 0
    for world, n in THERE do
        of += n
        souls += math.clamp(tonumber(core.shared_storage_get("souls:" .. world)) or 0, 0, n)
    end
    core.event.emit("pact:count", { souls = souls, need = math.ceil(of * SHARE), of = of, state = core.shared_storage_get("state"), fate = core.shared_storage_get("fate") })
end
core.event.on("pact:paid", function(ev)
    local world, now = ev.world :: string, tostring(ev.souls)
    if THERE[world] == nil or core.shared_storage_get("souls:" .. world) == now then return end
    core.shared_storage_set("souls:" .. world, now)
end)
core.event.on("pact:sets", function(ev)
    core.shared_storage_set("state", ev.state)
    core.shared_storage_set("fate", ev.fate)
    says()
end)
-- Another world may have changed it: read again, not remembered.
local wait = 0.0
core.event.on("core:tick", function(ev)
    wait -= ev.dt
    if wait > 0 then return end
    wait = 1
    says()
end)
