--!strict
-- On a player's machine: the red ground of zone.luau. The whole of it is red
-- from the first moment; a brighter red fills it, and when it is full what was
-- announced comes up.
type Zone = { kind: string, style: string, x: number, y: number, z: number, a: number, b: number, fx: number, fz: number, wait: number, t: number }
local all: { Zone } = {}
local clock, last = 0.0, 0.0
local AFTER = 0.55
local M: { [string]: number } = {}
local function model(name: string): number
    local m = M[name] or 0
    if m == 0 then
        m = core.model_id("cimitero:" .. name)
        M[name] = m
    end
    return m
end

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    if w[1] ~= "zona" then return end
    if w[2] == "via" then
        all = {}
        return
    end
    local function n(i: number): number return tonumber(w[i]) or 0 end
    table.insert(all, { kind = w[2], style = w[3], x = n(4), y = n(5), z = n(6), a = n(7), b = n(8), fx = n(9), fz = n(10), wait = math.max(n(11), 0.1), t = 0 })
end)
core.event.on("core:tick", function(ev) clock += ev.dt end)

local COLOURS: { [string]: { number } } = {
    rovi = { 220, 50, 120 }, taglio = { 190, 225, 255 }, petalo = { 200, 120, 255 }, schianto = { 255, 190, 140 }, cera = { 255, 226, 170 }, fiamma = { 255, 130, 40 },
}
-- Up out of the ground at one place of it; q 0 to 1, `s` a number of its own.
local function comes_up(g: Zone, x: number, z: number, q: number, s: number)
    local fx, c, out = core.render.fx, COLOURS[g.style] or COLOURS.petalo, 1 - q
    if g.style == "rovi" then
        core.render.model(model("rovo"), x, g.y - 1.4 * (1 - math.min(1, q * 5)) - math.max(0, q - 0.7) * 4, z, s * 1.7, 0.95)
        fx("smoke", x, g.y + 0.3 + q, z, 0.7 + q, 70, 30, 60, 170 * out // 1, q)
        return
    end
    if g.style == "" then return end                     -- a body does it, not the ground
    if g.style == "fiamma" then
        -- A tongue of fire, taller than a house, and what flies off it.
        local high = math.sin(math.min(1, q * 1.15) * math.pi) * (4.5 + s % 4)
        for k = 0, 4 do
            local v = k / 4
            fx("glow", x + math.sin(q * 9 + k + s) * 0.3 * v, g.y + 0.3 + high * v, z + math.cos(q * 8 + k * 2 + s) * 0.3 * v, 1.15 * (1 - v * 0.7) * out + 0.08, 255, 190 - 130 * v // 1, 80 - 66 * v // 1, 215 * out // 1, 0.3)
        end
        if s % 3 == 0 then fx("smoke", x, g.y + high, z, 1.4 + q, 40, 26, 34, 150 * out // 1, q) end
        return
    end
    local up = (1 - (1 - q) ^ 3) * (1.7 + s % 3 * 0.4)
    for k = 0, 2 do fx("glow", x, g.y + 0.15 + up * k / 2, z, (0.85 - k * 0.2) * out + 0.08, c[1], c[2], c[3], (235 - k * 50) * out // 1, 0.3) end
end

local function draw()
    local dt = math.clamp(clock - last, 0, 0.1)
    last = clock
    for i = #all, 1, -1 do
        local g = all[i]
        g.t += dt
        if g.t > g.wait + AFTER then
            table.remove(all, i)
            continue
        end
        local k = math.min(1, g.t / g.wait)
        local due = g.t >= g.wait
        local q = if due then (g.t - g.wait) / AFTER else 0
        -- In quickly, a beat that hurries as it comes due, and gone soon after.
        local shown = if due then math.max(0, 1 - q * 3) else math.min(1, g.t * 8) * (0.86 + 0.14 * math.sin(g.t * (9 + 16 * k)))
        local y = g.y + 0.035 + i % 5 * 0.004
        local function lay(name: string, x: number, up: number, z: number, yaw: number, size: number, alpha: number)
            if alpha > 0.02 and size > 0.02 then core.render.model(model(name), x, y + up, z, yaw, size, 0, 0, 0, alpha) end
        end
        if g.kind == "tonda" then
            lay("zona_tonda", g.x, 0, g.z, 0, g.a, shown)
            lay("zona_piena", g.x, 0.012, g.z, 0, g.a * k, shown)
            if g.style == "cera" and not due then
                -- The drop itself, on its way.
                local high = 15 * (1 - k * k)
                for j = 0, 3 do core.render.fx("glow", g.x, g.y + high + j * 0.4, g.z, (0.62 - j * 0.11) * math.min(1, g.a / 1.7), 255, 222, 160, 255, 0.3) end
            end
            if due then
                local n = math.clamp(math.floor(g.a * 4), 5, 12)
                for j = 1, n do
                    local o, r = j * 2.4, g.a * 0.85 * math.sqrt(j / n)
                    comes_up(g, g.x + math.cos(o) * r, g.z + math.sin(o) * r, q, j)
                end
                core.render.fx("ring", g.x, g.y + 0.1, g.z, g.a * 1.5, 255, 120, 110, 230 * (1 - q) // 1, q)
            end
        elseif g.kind == "salvo" then
            lay("zona_fuori", g.x, 0, g.z, 0, g.a, shown)
            lay("zona_fuori_piena", g.x, 0.012, g.z, 0, g.a, shown * k * k)
            if due then
                for j = 1, 70 do
                    local o, r = j * 2.4, g.a + 1 + (g.b - g.a - 1) * math.sqrt(j / 70)
                    if r < 26 then comes_up(g, g.x + math.cos(o) * math.min(r, 12), g.z + math.sin(o) * r, q, j) end
                end
            end
        elseif g.kind == "spicchi" then
            for j = 0, 3 do
                local o = (g.b + j * 2) * math.pi / 4
                lay("zona_spicchio", g.x, 0, g.z, -o, g.a, shown)
                lay("zona_spicchio_pieno", g.x, 0.012, g.z, -o, g.a * k, shown)
                if due then
                    for h = 1, 11 do
                        local r = g.a * math.sqrt((h - 0.4) / 11)
                        local w = o + (h * 0.618 % 1 - 0.5) * 0.62
                        comes_up(g, g.x + math.cos(w) * r, g.z + math.sin(w) * r, q, h)
                    end
                end
            end
        else
            local n = math.max(1, math.round(g.a / g.b))
            local each = g.a / n
            local yaw = math.atan2(-g.fx, -g.fz)
            for j = 1, n do
                local d = (j - 0.5) * each
                local x, z = g.x + g.fx * d, g.z + g.fz * d
                lay("zona_riga", x, 0, z, yaw, each, shown)
                if k * n >= j - 0.5 then lay("zona_riga_piena", x, 0.012, z, yaw, each, shown) end
            end
            if due then
                -- It runs along it, from its beginning.
                local m = math.clamp(math.floor(g.a * 1.4), 6, 26)
                for j = 1, m do
                    local d = (j - 0.5) / m
                    local own = (q - d * 0.35) / 0.65
                    if own > 0 then
                        local s = (j % 2 - 0.5) * g.b * 0.35
                        comes_up(g, g.x + g.fx * d * g.a + g.fz * s, g.z + g.fz * d * g.a - g.fx * s, own, j)
                    end
                end
            end
        end
    end
end
return function(pass: string) core.render.pass(pass, 69, draw) end
