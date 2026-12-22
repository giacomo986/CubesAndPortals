--!strict
-- The wasteland on a player's screen: the scrap they carry, sand driven past on
-- the wind, dust and oil where something happens, and a light over the church
-- once it has been found.
local L = require("./layout")
local scrap, church = 0, false
type Puff = { kind: string, x: number, y: number, z: number, t: number }
local puffs: { Puff } = {}
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    if w[1] == "rottami" then scrap = tonumber(w[2]) or 0
    elseif w[1] == "chiesa" then church = w[2] == "1"
    elseif w[1] == "ferro" or w[1] == "olio" then
        table.insert(puffs, { kind = w[1], x = tonumber(w[2]) or 0, y = tonumber(w[3]) or 0, z = tonumber(w[4]) or 0, t = 0 })
    end
end)
local clock = 0.0
core.event.on("core:tick", function(ev)
    clock += ev.dt
    for i = #puffs, 1, -1 do
        puffs[i].t += ev.dt
        if puffs[i].t > 2 then table.remove(puffs, i) end
    end
end)

core.render.pass("wasteland:aria", 70, function()
    for _, p in puffs do
        local oil = p.kind == "olio"
        for k = 0, 8 do
            local a = k * 0.7
            local r = p.t * 1.6
            core.render.fx("smoke", p.x + math.cos(a) * r, p.y + 0.4 + p.t * (if oil then 0.4 else 1), p.z + math.sin(a) * r, 0.9 + p.t,
                           if oil then 34 else 200, if oil then 28 else 160, if oil then 40 else 110, 220, p.t / 2)
        end
        if oil then core.render.fx("ring", p.x, p.y + 0.2, p.z, 0.5 + p.t * 4, 138, 92, 255, 230, p.t / 2) end
    end
    local ex, ey, ez = core.render.eye()
    if ex == nil or ey == nil or ez == nil then return end
    -- Sand on the wind, always from the same side: streaks close by, clouds of it further.
    for k = 0, 21 do
        local s = math.sin(k * 127.1) * 43758.5
        s -= math.floor(s)
        local v = math.sin(k * 311.7) * 12543.1
        v -= math.floor(v)
        local along = (clock * (14 + s * 9) + s * 60) % 44 - 22
        local x, z = ex + along, ez + (v - 0.5) * 34 + along * 0.25
        local y = ey - 1.2 + s * 4 + math.sin(clock * 2 + k) * 0.4
        core.render.fx("streak", x - 1.6, y, z - 0.4, 0.05, 236, 196, 134, 120, 0.4, x, y, z)
    end
    for k = 0, 8 do
        local s = math.sin(k * 77.3) * 9871.3
        s -= math.floor(s)
        local along = (clock * 7 + s * 90) % 80 - 40
        core.render.fx("smoke", ex + along, ey - 1 + s * 5, ez + (k - 4) * 9 + along * 0.25, 9, 210, 158, 98, 46, 0.4)
    end
    if church then
        local c = L.PLACES.church
        for k = 0, 11 do core.render.fx("glow", c.x + 0.5, L.G + 30 + k * 2.4, c.z - 5.5, 3 - k * 0.15, 255, 226, 160, 170 - k * 12, 0.5) end
    end
end)

core.hud.pass("wasteland:rottami", 60, function()
    core.hud.text(1 - 0.04 / math.max(core.hud.aspect(), 0.1), 0.93, `{scrap} rottami`, 0.03, 2, 255, 206, 130, 255)
end)
return nil
