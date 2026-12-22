--!strict
-- What a player sees of the toll (stile.luau) -- the degree's letter, its name
-- and how far the next one is, the scythe's hunger, the lumini -- and the
-- lights and the dust of what happens round them.
local NAMES = { "Dolente", "Crudele", "Barbaro", "Atroce", "Spietato", "Sacrilego", "Santo Macabro" }
local MARKS = { "D", "C", "B", "A", "S", "SS", "SSS" }
local COLOURS = {
    { 150, 150, 170 }, { 140, 190, 255 }, { 120, 230, 190 }, { 255, 220, 110 }, { 255, 150, 70 }, { 255, 80, 110 }, { 210, 120, 255 },
}
local rank, part, hunger, lumi, pulse = 0, 0.0, 0.0, 0, 0.0

type Puff = { kind: string, x: number, y: number, z: number, t: number }
local puffs: { Puff } = {}

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    if w[1] == "stile" then
        local r = tonumber(w[2]) or 0
        if r > rank then pulse = 1 end
        rank, part, hunger, lumi = r, (tonumber(w[3]) or 0) / 20, (tonumber(w[4]) or 0) / 100, tonumber(w[5]) or 0
    elseif w[1] == "fiamma" or w[1] == "terra" or w[1] == "falce" then
        table.insert(puffs, { kind = w[1], x = tonumber(w[2]) or 0, y = tonumber(w[3]) or 0, z = tonumber(w[4]) or 0, t = 0 })
    end
end)

local clock = 0.0
core.event.on("core:tick", function(ev)
    clock += ev.dt
    pulse = math.max(0, pulse - ev.dt * 3)
    for i = #puffs, 1, -1 do
        puffs[i].t += ev.dt
        if puffs[i].t > 3 then table.remove(puffs, i) end
    end
end)

core.render.pass("cimitero:luci", 70, function()
    for _, p in puffs do
        local t = p.t
        if p.kind == "terra" and t < 1 then
            for k = 0, 6 do
                local a = k * 0.9
                core.render.fx("smoke", p.x + math.cos(a) * t, p.y + 0.3 + t * 0.6, p.z + math.sin(a) * t, 0.8 + t, 90, 76, 92, 200, t)
            end
        elseif p.kind == "falce" and t < 0.7 then
            core.render.fx("ring", p.x, p.y, p.z, 1 + t * 9, 200, 120, 255, 255, t / 0.7)
            core.render.fx("ring", p.x, p.y - 0.4, p.z, 0.5 + t * 7, 255, 200, 255, 220, t / 0.7)
        elseif p.kind == "fiamma" then
            for k = 0, 9 do
                local h = (t * 2 + k * 0.6) % 6
                core.render.fx("glow", p.x + math.cos(k * 2.1 + t * 2) * 0.5, p.y + h, p.z + math.sin(k * 2.1 + t * 2) * 0.5, 0.5,
                               150, 210, 255, 230 * (1 - t / 3) // 1, h / 6)
            end
            core.render.fx("ring", p.x, p.y - 0.8, p.z, 1 + t * 2, 150, 210, 255, 200, t / 3)
        end
    end
    -- The low mist over the graves, round whoever looks.
    local ex, _, ez = core.render.eye()
    if ex == nil or ez == nil then return end
    for i = -2, 2 do
        for k = -2, 2 do
            local x, z = (ex // 9 + i) * 9 + 4, (ez // 9 + k) * 9 + 4
            local s = math.sin(x * 12.9 + z * 78.2) * 43758.5
            s -= math.floor(s)
            if s < 0.6 then
                core.render.fx("smoke", x + math.sin(clock * 0.2 + s * 9) * 3, 17.4 + s, z + math.cos(clock * 0.17 + s * 7) * 3, 5 + s * 3,
                               96, 78, 140, 46, 0.4)
            end
        end
    end
end)

core.hud.pass("cimitero:stile", 60, function()
    local a = math.max(core.hud.aspect(), 0.1)
    local function x(from_right: number): number return 1 - from_right / a end
    core.hud.text(x(0.04), 0.93, `{lumi} lumini`, 0.03, 2, 205, 180, 255, 255)
    -- The hunger, a thin line under them.
    core.hud.rect(x(0.15), 0.96, 0.22, 0.012, 0, 0, 0, 150)
    if hunger > 0 then
        local full = hunger >= 1
        core.hud.rect(x(0.26 - 0.11 * hunger), 0.96, 0.22 * hunger, 0.008, if full then 255 else 170, if full then 210 else 90, 255, 255)
    end
    if rank == 0 then return end
    local c = COLOURS[rank]
    core.hud.text(x(0.05), 0.30, MARKS[rank], 0.15 * (1 + pulse * 0.35), 2, c[1], c[2], c[3], 255)
    core.hud.text(x(0.05), 0.40, NAMES[rank], 0.034, 2, 240, 236, 250, 255)
    core.hud.rect(x(0.15), 0.435, 0.20, 0.012, 0, 0, 0, 150)
    core.hud.rect(x(0.25 - 0.10 * part), 0.435, 0.20 * part, 0.008, c[1], c[2], c[3], 255)
end)

return nil
