--!strict
-- Of all the barrels one breaks, one has two people in it: Pepe and Bruno
-- (mods/miccia, landa.luau). The one nearest to a corner of the moor away
-- from the road, by some graves. This says it is there while it is whole, and
-- who broke it; what comes of it is theirs.
local B = { yaw = nil :: number?, turned = false }      -- on a player's machine: the camera comes down while they talk
local AT = { 1155, 965 }
type Prop = { x: number, z: number, area: number, kind: string }
local which: number? = nil
local where: { number }? = nil
local stands: number? = nil                              -- while it is whole
B.breaks = nil :: ((number, number) -> ())?             -- init.luau: that player breaks that thing
B.ready = nil :: ((number) -> boolean)?                 -- and whether they have picked who they are, which covers the screen until they do

local function pick(props: { Prop }): number?
    local best: number?, least = nil, 40 * 40
    for k, pr in props do
        local far = (pr.x - AT[1]) ^ 2 + (pr.z - AT[2]) ^ 2
        if pr.kind == "arpg_core:barrel" and far < least then best, least = k, far end
    end
    return best
end

-- Twice a second (init.luau): whoever breaks it as soon as they are there finds them too.
function B.step(props: { Prop }, state: { [number]: any }, ground: number)
    if which == nil then which = pick(props) or 0 end
    local k = which :: number
    local st = state[k]
    local pr = props[k]
    if pr == nil then return end
    where = { pr.x + 0.5, ground, pr.z + 0.5 }
    stands = if st and not st.broken then st.id else nil
    if st == nil or st.broken or st.id == nil then return end
    for _, p in core.players() do
        local x, _, z = core.player_pos(p)
        if x and z and (x - pr.x) ^ 2 + (z - pr.z) ^ 2 < 24 * 24 then
            pcall(function() core.event.emit("miccia:stage", { player = p, x = pr.x + 0.5, y = ground, z = pr.z + 0.5, dx = 0, dz = 1, far = false }) end)
        end
    end
end
-- The way the camera looks, in degrees, for nobody to stand before anybody: the player, and the
-- two of them 0.8 either side of the barrel, which is dx dz from the player.
local function seen(dx: number, dz: number): number
    local straight, best, most = math.deg(math.atan2(dx, -dz)), 0, -1
    for off = -75, 75, 15 do
        local c, n = math.cos(math.rad(straight + off)), math.sin(math.rad(straight + off))
        local pepe, bruno = (dx - 0.8) * c + dz * n, (dx + 0.8) * c + dz * n      -- how far to the right of the player
        local gap = math.min(math.abs(pepe), math.abs(bruno), math.abs(pepe - bruno), 1.1) - math.abs(off) / 1000
        if gap > most then best, most = straight + off, gap end
    end
    return best
end
function B.broken(p: number, k: number)
    if k ~= which then return end
    pcall(function() core.event.emit("miccia:go", { player = p }) end)
end
if core.side() ~= "client" then core.event.on("core:world_ready", function()
    pcall(function()
        core.event.on("miccia:talk", function(ev)
            local x, _, z = core.player_pos(ev.player)
            local w = where
            if not ev.on or x == nil or z == nil or w == nil then core.net.send(ev.player, "botte off")
            else core.net.send(ev.player, string.format("botte %.0f", seen(w[1] - x, w[3] - z))) end
        end)
        core.event.on("miccia:where", function(ev)
            local w = where
            if B.ready and not B.ready(ev.player) then core.notice(ev.player, "Prima scegli la tua classe.")
            elseif w then core.player_place(ev.player, w[1], w[2], w[3] + 4, 0, 0, -1) end
        end)
        core.event.on("miccia:opens", function(ev)
            if B.breaks and stands then B.breaks(ev.player, stands) end
        end)
    end)
end) else core.event.on("core:net_message", function(ev)
    local to = string.match(ev.text, "^botte (%S+)$")
    if to then B.yaw, B.turned = tonumber(to), true end
end) end
return B
