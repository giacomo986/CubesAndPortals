--!strict
-- On a player's machine: the turned earth (scavi.luau) seen from afar -- the
-- lantern left on the shovel, the small lights the ground lets out -- and the
-- earth that flies when it is dug. `pass` is this world's own name for it.
local ZOLLA = core.model_id("cimitero:zolla")
-- Where the lantern hangs from the middle of the heap (tools/make_tumulo.py).
local LX, LY, LZ = -0.54, 1.22, -0.62
local WARM = { 255, 186, 92 }

type Heap = { x: number, y: number, z: number }
local heaps: { Heap } = {}
type Dug = { x: number, y: number, z: number, t: number, pays: number }
local dug: { Dug } = {}
local clock, last = 0.0, 0.0

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    if w[1] == "mucchi" then
        table.clear(heaps)
        for i = 2, #w - 2, 3 do
            table.insert(heaps, { x = tonumber(w[i]) or 0, y = tonumber(w[i + 1]) or 0, z = tonumber(w[i + 2]) or 0 })
        end
    elseif w[1] == "scavato" then
        table.insert(dug, { x = tonumber(w[2]) or 0, y = tonumber(w[3]) or 0, z = tonumber(w[4]) or 0, t = 0, pays = tonumber(w[5]) or 6 })
    end
end)
core.event.on("core:tick", function(ev) clock += ev.dt end)

local function draw()
    local dt = math.clamp(clock - last, 0, 0.1)
    last = clock
    local fx = core.render.fx
    local ex, _, ez = core.render.eye()
    if ex == nil or ez == nil then return end
    for i, h in heaps do
        local far = math.sqrt((h.x - ex) ^ 2 + (h.z - ez) ^ 2)
        if far > 60 then continue end
        local x, y, z = h.x + LX, h.y + LY, h.z + LZ
        local s = 1 + 0.10 * math.sin(clock * 11 + i) + 0.06 * math.sin(clock * 27 + i * 2)
        -- The halo grows with the distance: near, it must not hide the heap.
        fx("glow", x, y, z, (0.9 + math.min(far, 60) * 0.06) * s, WARM[1], WARM[2], WARM[3], 150, 0.3)
        fx("glow", x, y, z, 0.42 * s, 255, 226, 160, 220, 0.3)
        if far < 40 then
            for k = 0, 8 do
                local q = (clock * 0.22 + k / 9 + i * 0.13) % 1
                local a = k * 2.4 + clock * 0.5
                local r = 0.25 + 0.5 * ((k * 7) % 5) / 5
                fx("glow", h.x + math.cos(a) * r, h.y + 0.35 + q * 2.3, h.z + math.sin(a) * r * 1.5, 0.13 * (1 - q * 0.5), 255, 214, 130, 235 * math.sin(q * math.pi) // 1, 0.3)
            end
        end
    end
    for i = #dug, 1, -1 do
        local d = dug[i]
        d.t += dt
        local t = d.t
        if t > 2.2 then
            table.remove(dug, i)
            continue
        end
        if t < 1.1 then
            for k = 0, 15 do
                local a = k * 2.4
                local out, up = 1.6 + (k * 5 % 7) * 0.34, 3.6 + (k * 3 % 5) * 0.7
                local y = d.y + 0.4 + up * t - 6.5 * t * t
                if y > d.y then
                    core.render.model(ZOLLA, d.x + math.cos(a) * out * t, y, d.z + math.sin(a) * out * t, a + t * 5, 0.7 + (k % 4) * 0.28, t * 7 + k, t * 5)
                end
            end
            for k = 0, 7 do
                local a = k * 0.79
                fx("smoke", d.x + math.cos(a) * (0.4 + t * 1.3), d.y + 0.3 + t * 0.7, d.z + math.sin(a) * (0.4 + t * 1.3), 0.7 + t, 112, 80, 56, 190 * (1 - t / 1.1) // 1, t / 1.1)
            end
        end
        -- What was under it, coming up: as many as it pays.
        for k = 1, d.pays do
            local q = (t - 0.15 - k * 0.05) / 1.4
            if q <= 0 or q >= 1 then continue end
            local a = k * 2.4 + q * 5
            local r = 0.2 + 0.9 * math.sin(q * math.pi)
            local x, y, z = d.x + math.cos(a) * r, d.y + 0.3 + q * 2.8, d.z + math.sin(a) * r
            local f = 255 * (1 - q * q) // 1
            fx("glow", x, y, z, 0.42, 205, 170, 255, f, 0.3)
            fx("glow", x, y, z, 0.18, 255, 246, 225, f, 0.3)
        end
        fx("ring", d.x, d.y + 0.25, d.z, 0.4 + t * 2.4, 255, 200, 120, math.max(0, 220 * (1 - t / 0.9)) // 1, math.min(t / 0.9, 1))
    end
end

return function(pass: string) core.render.pass(pass, 71, draw) end
