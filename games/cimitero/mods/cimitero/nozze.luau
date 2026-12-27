--!strict
-- On a player's machine: what lisandra.luau says of the fight in the court of
-- the wedding. The souls that go round her, which are all there is to show how
-- she is; the wake of her scythe; petals, and where the roses come down; her
-- name as she turns, and what she says as she fights.
local cielo = require("./cielo")
local tr = core.hud.tr or function(text: string): string return text end   -- none in an older client
local AT = 0.0
type Bit = { kind: string, x: number, y: number, z: number, a: number, b: number, c: number, t: number, long: number }
local bits: { Bit } = {}
local LONG: { [string]: number } = { petali = 1.1, libera = 2.4, segno = 1.05, arco = 0.34, lancio = 1.0, morte = 2.2, rintocco = 2.0, quiete = 3.0, cera = 1.15, spegne = 1.0, rompe = 1.1, colata = 0.5 }
local whom, souls, shown = 0, 0, 0.0
local title, under, title_t = "", "", 9.0
local who, line, line_t = "", "", 9.0
local last = 0.0
-- The Celebrante's (celebrante.luau): how many of the twelve still burn, how whole the vow is that covers him, which vow.
local cele = { id = 0, lit = 0, vow = 0.0, up = 5.2, ax = 0.0, az = 0.0, shown = 12.0, seen = 0.0, high = 5.2, fx = 0.0, fz = 0.0 }
local CERO = 0
-- And what the bar over the fight says of it: whether there is a fight; how much of the candle that is going is gone; what
-- covers him, how whole that is, and how many are left of it.
local bar = { on = false, worn = 0.0, guard = "", share = 0.0, left = 0, shown = 12.0, late = 12.0, seen = 0.0, hit = 9.0, a = 0.0 }
local GUARD: { [string]: { string } } = {
    leggio = { "Il voto lo copre: spezza i leggii", "Il voto lo copre: spezza l'ultimo leggio" },
    ancora = { "La campana lo protegge: spezza le ancore", "La campana lo protegge: spezza l'ultima ancora" },
    cuore = { "Il sole lo copre: spacca i cuori di cera", "Il sole lo copre: spacca l'ultimo cuore" },
}
local rovescio = require("./rovescio")
local letters: { string } = {}
local dark, dark_to = 0.0, 0.0

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    if w[1] ~= "nozze" then return end
    local function n(i: number): number return tonumber(w[i]) or 0 end
    local k = w[2]
    if k == "anime" then whom, souls = n(3), n(4)
    elseif k == "titolo" then title, under, title_t = tr(w[3]), tr(w[4]), 0
    elseif k == "dice" then who, line, line_t = tr(w[3]), tr(w[4]), 0
    elseif k == "ceri" then
        cele.id, cele.lit, cele.vow, cele.up, cele.ax, cele.az = n(3), n(4), n(5), n(6), n(7), n(8)
        local was = bar.on
        bar.on, bar.worn, bar.guard, bar.share, bar.left = n(9) == 1, n(10), w[11] or "", n(12), n(13)
        if bar.on and not was then bar.shown, bar.late, bar.a = cele.lit - bar.worn, cele.lit - bar.worn, 0 end
    elseif k == "voto" then
        letters = {}
        for _, c in utf8.codes(tr(w[3] or "")) do table.insert(letters, utf8.char(c)) end
    elseif k == "buio" then dark_to = n(3)
    elseif k == "arco" then table.insert(bits, { kind = k, x = 0, y = 0, z = 0, a = n(3), b = math.atan2(n(5), n(4)), c = n(6), t = 0, long = LONG.arco })
    elseif LONG[k] then
        if k == "libera" then cielo.opens(0, n(3), n(4) - 1.1, n(5), true) end
        table.insert(bits, { kind = k, x = n(3), y = n(4), z = n(5), a = n(6), b = 0, c = 0, t = 0, long = LONG[k] })
    end
end)
core.event.on("core:tick", function(ev)
    AT += ev.dt
    title_t += ev.dt
    line_t += ev.dt
end)

local function draw()
    local dt = math.clamp(AT - last, 0, 0.1)
    last = AT
    local fx = core.render.fx
    shown += (souls - shown) * math.min(1, dt * 5)
    local x, y, z = core.mob_pos(whom)
    if whom ~= 0 and x and y and z and souls > 0 then
        for i = 1, souls do
            local o = AT * 1.5 + i / souls * 2 * math.pi
            local up = 1.15 + math.sin(AT * 2 + i * 1.7) * 0.35
            local r = 1.05 + math.sin(AT * 0.9 + i) * 0.12
            local sx, sy, sz = x + math.cos(o) * r, y + up, z + math.sin(o) * r
            fx("glow", sx, sy, sz, 0.26, 150, 200, 255, 230, 0.3)
            fx("glow", sx, sy, sz, 0.11, 240, 250, 255, 255, 0.3)
            for j = 1, 4 do
                local q = o - j * 0.13
                fx("glow", x + math.cos(q) * r, sy - j * 0.02, z + math.sin(q) * r, 0.17 - j * 0.03, 120, 140, 255, 120 - j * 24, 0.3)
            end
        end
    end
    local cx, cy, cz = core.mob_pos(cele.id)
    if cele.id ~= 0 and cx and cy and cz then
        if CERO == 0 then CERO = core.model_id("cimitero:cero") end
        local e = 1 - math.exp(-dt * 6)
        cele.shown += (cele.lit - cele.shown) * e
        cele.seen += (cele.vow - cele.seen) * e
        cele.high += (cele.up - cele.high) * e
        cele.fx += (cele.ax - cele.fx) * e
        cele.fz += (cele.az - cele.fz) * e
        local hx, hy, hz = cx + cele.fx, cy + cele.high, cz + cele.fz
        for i = 1, 12 do
            local o = i / 12 * 2 * math.pi + AT * 0.35
            local x0, y0, z0 = hx + math.cos(o) * 1.55, hy + math.sin(AT * 1.3 + i) * 0.06, hz + math.sin(o) * 1.55
            core.render.model(CERO, x0, y0, z0, o, 1.35)
            if i <= cele.lit then
                local s = 1 + 0.15 * math.sin(AT * 21 + i * 2)
                fx("glow", x0, y0 + 0.68, z0, 0.42 * s, 255, 150, 60, 200, 0.3)
                fx("glow", x0, y0 + 0.64, z0, 0.18, 255, 244, 214, 255, 0.3)
            elseif i <= cele.lit + 1 then
                fx("smoke", x0, y0 + 0.8 + (AT * 0.6 + i) % 0.9, z0, 0.22, 120, 112, 130, 110, 0.4)
            end
        end
        if cele.seen > 0.02 then
            -- The vow, going round him from its end to its beginning; the less of it there is, the more of its letters are gone.
            local count = math.max(#letters, 1)
            for i = 1, 40 do
                local o = -i / 40 * 2 * math.pi - AT * 0.5
                if (i * 17) % 40 / 40 > cele.seen then continue end
                local lx, ly, lz = cx + math.cos(o) * 2.3, cy + 1.7 + math.sin(o * 2 + AT) * 0.25, cz + math.sin(o) * 2.3
                local c = letters[(i - 1) % count + 1]
                if c and c ~= " " then core.render.text(c, lx, ly, lz, math.atan2(math.cos(o), math.sin(o)), 0.62, 255, 190, 110, 255) end
                fx("glow", lx, ly, lz, 0.2, 255, 120, 50, 60, 0.3)
            end
            for m = 0, 1 do fx("ring", cx, cy + 0.6 + m * 2.4, cz, 2.5, 255, 140, 70, 150 * cele.seen // 1, 0.8) end
        end
    end
    for i = #bits, 1, -1 do
        local s = bits[i]
        s.t += dt
        local t = s.t / s.long
        if t >= 1 then
            table.remove(bits, i)
            continue
        end
        local out = 1 - t
        if s.kind == "petali" then
            for j = 0, 25 do
                local o = j * 2.4 + t * 5
                local r = 0.25 + t * (0.7 + (j % 5) * 0.3)
                local up = 0.2 + (j % 9) * 0.22 + math.sin(t * 3 + j) * 0.2
                fx("smoke", s.x + math.cos(o) * r, s.y + up, s.z + math.sin(o) * r, 0.13, 120, 34, 74, 240 * out // 1, 0.1)
                if j % 3 == 0 then fx("glow", s.x + math.cos(o) * r, s.y + up, s.z + math.sin(o) * r, 0.16, 180, 90, 255, 150 * out // 1, 0.3) end
            end
        elseif s.kind == "libera" then
            -- Up, and out over the wall.
            for j = 0, 14 do
                local q = math.max(0, t - j * 0.018)
                local r = 0.7 * math.sin(q * 9)
                fx("glow", s.x + math.cos(q * 11) * r, s.y + q * q * 22, s.z + math.sin(q * 11) * r, 0.42 - j * 0.02, 190, 225, 255, (240 - j * 14) * out // 1, 0.3)
            end
            if t < 0.3 then fx("ring", s.x, s.y - 0.9, s.z, 3, 170, 210, 255, 240, t / 0.3) end
        elseif s.kind == "segno" then
            local k = math.min(1, t * 1.15)
            fx("ring", s.x, s.y + 0.06, s.z, 1.35, 230, 60, 120, 230, 0.55)
            fx("glow", s.x, s.y + 0.1, s.z, 0.3 + 0.7 * k, 210, 40, 110, 150, 0.3)
            for j = 0, 4 do
                local o = j * 1.257 + AT * 2
                fx("smoke", s.x + math.cos(o) * 0.35, s.y + 7 * (1 - k) + j * 0.1, s.z + math.sin(o) * 0.35, 0.2, 120, 30, 70, 255, 0.1)
            end
        elseif s.kind == "cera" then
            -- Wax, from the vault: where it will be, and how soon.
            local k = math.min(1, t * 1.1)
            fx("ring", s.x, s.y + 0.06, s.z, 1.3, 255, 190, 90, 230, 0.55)
            fx("ring", s.x, s.y + 0.07, s.z, 1.3 * k, 255, 236, 190, 200, 0.8)
            for j = 0, 3 do fx("glow", s.x, s.y + 13 * (1 - k * k) + j * 0.35, s.z, 0.5 - j * 0.09, 255, 222, 160, 255, 0.3) end
        elseif s.kind == "colata" then
            fx("ring", s.x, s.y + 0.08, s.z, 1.7, 255, 230, 180, 220 * out // 1, t)
            for j = 0, 8 do
                local o = j * 0.7
                fx("glow", s.x + math.cos(o) * t * 1.5, s.y + 0.2 + math.sin(t * 3.1) * 0.8, s.z + math.sin(o) * t * 1.5, 0.24 * out + 0.04, 255, 226, 170, 230, 0.3)
            end
        elseif s.kind == "spegne" then
            for j = 0, 11 do
                local o = j * 0.524
                fx("smoke", s.x + math.cos(o) * (0.3 + t), s.y + t * 1.8 + j % 3 * 0.2, s.z + math.sin(o) * (0.3 + t), 0.5 + t, 150, 140, 160, 170 * out // 1, t)
            end
            fx("sparks", s.x, s.y, s.z, 2.4, 255, 200, 120, 255, t)
        elseif s.kind == "rompe" then
            -- The letters fly off.
            for j = 0, 29 do
                local o = j * 0.21
                local c = letters[j % math.max(#letters, 1) + 1]
                local r = 2.3 + t * (4 + j % 4)
                if c and c ~= " " then core.render.text(c, s.x + math.cos(o) * r, s.y + 1.7 + t * (j % 5) - t * t * 2, s.z + math.sin(o) * r, o * 3 + t * 6, 0.62, 255, 220, 170, 255 * out // 1) end
            end
            fx("ring", s.x, s.y + 1, s.z, 8, 255, 200, 130, 240 * out // 1, t)
            fx("glow", s.x, s.y + 2, s.z, 5 * out, 255, 230, 180, 160 * out // 1, 0.3)
        elseif s.kind == "lancio" then
            for j = 0, 17 do
                local o = j * 2.4
                fx("smoke", s.x + math.cos(o) * t * 1.6, s.y + t * 7 - t * t * 2 + j % 4 * 0.2, s.z + math.sin(o) * t * 1.6, 0.16, 130, 34, 78, 255 * out // 1, 0.1)
            end
        elseif s.kind == "arco" then
            -- c: 1 from her right, -1 back, 2 the whole of it.
            local ax, ay, az = core.mob_pos(s.a)
            if ax and ay and az then
                local wide = if s.c == 2 then 6.28 else 3.4
                for j = 0, 33 do
                    local q = j / 33
                    if q > t * 2.4 then break end
                    local o = s.b + (if s.c == 2 then q * wide else (0.5 - q) * wide * s.c * -1)
                    for m = 0, 1 do
                        local r = 2.5 + m * 0.65
                        fx("glow", ax + math.cos(o) * r, ay + 0.85, az + math.sin(o) * r, 0.18 + 0.2 * q, 170, 220, 255, 150 * out // 1, 0.25)
                    end
                end
            end
        elseif s.kind == "morte" then
            for j = 0, 15 do
                local o = j * 0.4 - t * 2
                fx("smoke", s.x + math.cos(o) * (1.2 - t * 0.4), s.y + 0.3 + (j % 6) * 0.45, s.z + math.sin(o) * (1.2 - t * 0.4), 1.1, 16, 14, 22, 220 * out // 1, 0.4)
            end
            fx("ring", s.x, s.y + 0.08, s.z, 3.4, 235, 235, 245, 220, t)
        elseif s.kind == "rintocco" then
            for j = 0, 2 do if t > j * 0.15 then fx("ring", s.x, s.y + 0.5, s.z, 7, 255, 210, 150, 200 * out // 1, math.min(1, t - j * 0.15)) end end
        end
    end
end

-- How much of him there is: the twelve candles, in the three parts of the fight, the one that is going worn down as it goes.
-- Golden and dim while something covers him, with under it what it is and how much of it is left.
local bar_at = 0.0
local function life()
    local dt = math.clamp(AT - bar_at, 0, 0.1)
    bar_at = AT
    if not bar.on or rovescio.on then
        bar.a = 0
        return
    end
    bar.a = math.min(1, bar.a + dt * 2)
    bar.hit += dt
    local now = cele.lit - bar.worn
    if now < bar.shown - 0.01 then bar.hit = 0 end
    bar.shown += (now - bar.shown) * (1 - math.exp(-dt * 16))
    if bar.hit > 0.5 or bar.late < bar.shown then bar.late += (bar.shown - bar.late) * (1 - math.exp(-dt * 5)) end
    bar.seen += ((if bar.guard ~= "" then 1 else 0) - bar.seen) * (1 - math.exp(-dt * 7))
    local rect, text = core.hud.rect, core.hud.text
    local a, wide = bar.a, math.max(core.hud.aspect(), 0.1)
    local W, H, GAP, PART = 0.058, 0.017, 0.004, 0.010       -- a candle's piece of it, between two, and between two parts
    local long = 12 * W + 9 * GAP + 2 * PART
    local y = 0.078
    local function alpha(v: number): number return v * a // 1 end
    -- Across, from its left end, in heights of the screen.
    local function piece(from: number, to: number, h: number, r: number, g: number, b: number, o: number)
        if to > from then rect(0.5 + ((from + to) / 2 - long / 2) / wide, y, to - from, h, r, g, b, alpha(o)) end
    end
    text(0.5, 0.030, "Il Celebrante", 0.032, 1, 246, 226, 196, alpha(255))
    rect(0.5, y, long + 0.022, H + 0.018, 10, 6, 14, alpha(190))
    local k = bar.seen
    for i = 1, 12 do
        local x = (i - 1) * (W + GAP) + ((i - 1) // 4) * (PART - GAP)
        piece(x, x + W, H, 46, 32, 44, 235)
        piece(x, x + W * math.clamp(bar.late - (i - 1), 0, 1), H, 255, 240, 220, 210)
        local full = math.clamp(bar.shown - (i - 1), 0, 1)
        piece(x, x + W * full, H, 214 - 44 * k // 1, 52 + 74 * k // 1, 38 + 28 * k // 1, 255)
        if full > 0 then rect(0.5 + (x + W * full / 2 - long / 2) / wide, y - H * 0.3, W * full, H * 0.28, 255, 170 + 40 * k // 1, 120, alpha(120)) end
    end
    if k > 0.05 and bar.guard ~= "" then
        local of = GUARD[bar.guard]
        rect(0.5, y + 0.022, long, 0.006, 40, 30, 20, alpha(200 * k))
        rect(0.5, y + 0.022, long * math.clamp(bar.share, 0, 1), 0.006, 255, 206, 96, alpha(255 * k))
        if of then text(0.5, y + 0.044, if bar.left == 1 then of[2] else of[1], 0.024, 1, 255, 214, 130, alpha(255 * k)) end
    end
end

return function(pass: string)
    core.render.pass(pass, 73, draw)
    core.hud.pass(pass .. "_testi", 62, function()
        dark += math.clamp(dark_to - dark, -0.03, 0.05)
        if dark > 0.01 then core.hud.rect(0.5, 0.5, 4, 1.2, 4, 2, 8, 255 * math.min(1, dark) // 1) end
        life()
        if title_t < 4.2 then
            local a = 255 * math.clamp(math.min(title_t * 1.4, (4.2 - title_t) * 1.2), 0, 1) // 1
            core.hud.rect(0.5, 0.215, 0.9, 0.004, 214, 180, 255, a)
            core.hud.text(0.5, 0.15, title, 0.10, 1, 240, 232, 250, a)
            core.hud.text(0.5, 0.25, under, 0.036, 1, 200, 170, 235, a)
        end
        if line_t < 3.8 then
            local a = 255 * math.clamp(math.min(line_t * 4, (3.8 - line_t) * 2), 0, 1) // 1
            -- A long one goes on two rows, broken near its middle.
            local cut: number? = nil
            if #line > 62 then
                for at = 1, #line do
                    if string.sub(line, at, at) == " " and (cut == nil or math.abs(at - #line / 2) < math.abs(cut - #line / 2)) then cut = at end
                end
            end
            -- Over however many bars there are.
            local foot = if cut then 0.83 else 0.787
            local up = if core.hud.above then foot - core.hud.above(foot) else 0
            core.hud.text(0.5, 0.72 - up, who, 0.030, 1, 190, 170, 235, a)
            core.hud.text(0.5, 0.765 - up, if cut then string.sub(line, 1, cut - 1) else line, 0.038, 1, 244, 240, 250, a)
            if cut then core.hud.text(0.5, 0.808 - up, string.sub(line, cut + 1), 0.038, 1, 244, 240, 250, a) end
        end
    end)
end
