--!strict
-- soglia: the threshold, a black empty world for the last enemy. For now only
-- its body, to be looked at and measured: `/entita 1` to `6` are six cuts of
-- the one body (corpo.luau), `/entita giro` goes through them and
-- `/entita misura` says what they cost (docs/SOGLIA.it.md).
--
-- corpo.luau: the body, four-dimensional, and how it is cut. mostra.luau, on a
-- player's machine: draws the cut, and the light round it.
if core.side() == "client" then
    core.world_glow(0.30, 0.26, 0.42)
    require("@self/mostra")
    return
end

core.net.open()
core.world_sky(5, 3, 11)
core.mapgen_core(false)
core.mapgen_only("soglia")

local L = require("@self/layout")
local C = require("@self/corpo")
for i, name in C.BLOCKS do
    core.register_node("soglia:" .. name, 40, 28, 60, true, C.LIGHT[name] or 0, "", 0, 999, "stone")
end
L.build()
core.event.on("core:pre_break", function(ev) ev.cancel = true end)
core.event.on("core:pre_place", function(ev) ev.cancel = true end)

local form, tour = 1, 0.0
local function tell(p: number) core.net.send(p, `forma\t{form}`) end
core.command("entita", "[1 dita | 2 mano | 3 guscio | 4 gabbia | 5 girata | 6 parete | 0 niente | giro | misura] -- the last enemy's body, cut in that way; giro: one after the other; misura: how much each costs this machine", "admin")
core.event.on("core:command", function(ev)
    if ev.name ~= "entita" then return end
    local n = tonumber(ev.args)
    if n and n >= 0 and n <= #C.CUTS and n % 1 == 0 then
        form, tour = n, 0
        tell(0)
    elseif ev.args == "giro" then
        form, tour = 1, 9
        tell(0)
    elseif ev.args == "misura" then
        tour = 0
        core.net.send(ev.player, "misura")
    else
        core.notice(ev.player, "/entita 1-6 | 0 | giro | misura")
    end
end)
core.event.on("core:net_message", function(ev)
    -- What a player's machine measured, said back to them.
    local said = string.match(ev.text :: string, "^detto\t(.+)$")
    if said then
        core.chat(ev.player, string.sub(said, 1, 200))
        core.log(`soglia: {string.sub(said, 1, 200)}`)
    end
end)

local calm, sweep = false, 0.0
local seen: { [number]: boolean } = {}   -- who has been put on the ring, facing it
local function puts(p: number) core.player_place(p, L.SPAWN.x, L.SPAWN.y, L.SPAWN.z, 0, 0.2, -1) end
core.event.on("core:tick", function(ev)
    if not calm then
        calm = true
        core.set_day_cycle(false)
        core.set_time(0.5)
        core.set_peaceful(true)
    end
    if tour > 0 then
        tour -= ev.dt
        if tour <= 0 then
            form = form % #C.CUTS + 1
            tour = if form == 1 then 0 else 9
            tell(0)
        end
    end
    sweep -= ev.dt
    if sweep > 0 then return end
    sweep = 0.5
    tell(0)   -- for whoever has just come in
    local now: { [number]: boolean } = {}
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x == nil or y == nil or z == nil then continue end
        if not seen[p] or y < L.G - 24 then puts(p) end
        now[p] = true
        for _, id in core.mob_ids(x, y, z, 64, true) do core.mob_remove(id) end
    end
    seen = now
end)
