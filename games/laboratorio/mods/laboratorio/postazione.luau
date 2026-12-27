--!strict
-- The engineer's station, in the study: the desk, the cabinets of the computer,
-- the recorder with its reels turning, and the big screen with what the machine
-- was looking at last: a solid of four dimensions, one slice at a time. All of
-- it drawn on each player's machine; what is walked into is in layout.luau.
local C = require("./schermo")
local L = require("./layout")
local tr = core.hud.tr or function(t: string): string return t end

local FACE = math.pi / 2                 -- the models look at the chair, towards -x
local S, T, G = L.STATION, L.TAPE, L.G + 1
local GLASS = S.wall - 0.16              -- where the picture is
local clock, turned, fast = 0.0, 0.0, 0.0
local playing = 0
C.on.gira = function(_, n) playing = n[2] end

-- A picture's point: across the screen, to the right of who looks at it, and up.
local function dot(u: number, v: number, w: number, h: number, r: number, g: number, b: number, a: number?, out: number?)
    core.render.box(GLASS - (out or 0), S.up + v, S.z + u, 0.03, h, w, r, g, b, a or 255)
end

-- The slice: a cube of four dimensions turned about in them, cut where the
-- screen is. A cell is lit where the cut goes through it.
local N, CELL = 19, 0.19
local rows: { { number } } = {}
local worked = -1.0
local function slices()
    rows = {}
    local t = clock * 0.35
    local c1, s1, c2, s2, c3, s3 = math.cos(t), math.sin(t), math.cos(t * 0.71), math.sin(t * 0.71), math.cos(t * 0.43), math.sin(t * 0.43)
    local w = 0.85 * math.sin(clock * 0.5)       -- how far along the fourth way the cut is
    for depth = 1, 2 do
        local z = if depth == 1 then 0.55 else 0
        for j = 0, N - 1 do
            local y = (j / (N - 1) - 0.5) * 3.2
            local from = -1
            for i = 0, N do
                local x = (i / (N - 1) - 0.5) * 3.2
                -- turned in xw, then yz, then zw
                local x1, w1 = x * c1 - w * s1, x * s1 + w * c1
                local y1, z1 = y * c2 - z * s2, y * s2 + z * c2
                local z2, w2 = z1 * c3 - w1 * s3, z1 * s3 + w1 * c3
                local on = i < N and math.max(math.abs(x1), math.abs(y1), math.abs(z2), math.abs(w2)) < 0.92
                if on and from < 0 then from = i
                elseif not on and from >= 0 then
                    table.insert(rows, { (from + i - 1) / 2 - (N - 1) / 2, j - (N - 1) / 2, i - from, depth })
                    from = -1
                end
            end
        end
    end
end

core.event.on("core:tick", function(ev)
    local dt = ev.dt :: number
    clock += dt
    fast += ((if playing > 0 then 3.4 else 0.5) - fast) * math.min(1, dt * 2)
    turned += dt * fast
end)

core.render.pass("laboratorio:postazione", 90, function()
    local px, _, pz = core.player_pos(1)
    if px == nil or pz < 60 or pz > 93 then return end
    core.render.model(C.model("laboratorio:consolle"), S.x, G, S.z, FACE, 1)
    for k = 0, 3 do core.render.model(C.model("laboratorio:armadio"), 9.5, G, S.z - 3 + k * 2, FACE, 1) end
    core.render.model(C.model("laboratorio:megaschermo"), S.wall, S.up, S.z, FACE, 1)
    local tx, tz = T[1] + 0.5, T[3] + 0.5
    core.render.model(C.model("laboratorio:registratore"), tx, G, tz, FACE, 1)
    for s = -1, 1, 2 do core.render.model(C.model("laboratorio:rullo"), tx - 0.53, G + 1.62, tz + s * 0.245, FACE, 0.92, 0, turned) end
    if pz < 73 then return end

    -- The computer thinks: lamps in rows, some of them changing.
    for k = 0, 47 do
        local on = math.sin(k * 12.9 + math.floor(clock * (1.5 + k % 5)) * 78.2) * 43758 % 1
        if on > 0.45 then
            local z = S.z - 3.8 + (k % 16) * 0.5
            core.render.box(8.93, G + 1.2 + (k // 16) * 0.25, z, 0.04, 0.07, 0.07, if k % 7 == 0 then 255 else 120, if k % 7 == 0 then 120 else 235, if k % 7 == 0 then 80 else 200, 255)
        end
    end
    -- The two small screens: a line that writes itself, a needle.
    for i = 0, 5 do
        local long = 0.25 + (i * 37 % 11) * 0.05
        if i == 5 then long *= clock * 0.4 % 1 end
        core.render.box(S.x - 0.22, G + 2.32 - i * 0.12, S.z - 2.3 - 0.45 + long / 2, 0.03, 0.05, long, 110, 240, 170, 255)
    end
    for i = 0, 13 do
        local h = 0.06 + 0.5 * math.abs(math.sin(clock * 1.3 + i * 0.7)) * (if playing > 0 then 1 else 0.35)
        core.render.box(S.x - 0.22, G + 1.68 + h / 2, S.z + 2.3 - 0.45 + i * 0.07, 0.03, h, 0.045, 255, 200, 110, 255)
    end

    -- The big one. On the left the slice, in its square.
    if clock - worked > 0.08 then
        worked = clock
        slices()
    end
    for _, r in rows do
        local near = r[4] == 1
        dot(-2.35 + r[1] * CELL, 0.15 + r[2] * CELL, r[3] * CELL, CELL * 0.9, if near then 50 else 130, if near then 130 else 240, if near then 160 else 255, 255, if near then 0.02 else 0.06)
    end
    for q = -1, 1, 2 do
        dot(-2.35 + q * 1.95, 0.15, 0.03, 3.9, 46, 122, 128)
        dot(-2.35, 0.15 + q * 1.95, 3.9, 0.03, 46, 122, 128)
    end
    -- On the right the voice of the tape, and what is known.
    for i = 0, 39 do
        local wide = if playing > 0 then 0.75 else 0.1
        local h = 0.04 + wide * math.abs(math.sin(i * 0.9 + clock * 9) * math.sin(i * 0.23 - clock * 3.1))
        dot(0.25 + i * 0.1, 1.25, 0.06, h * 2, 255, 200, 110)
    end
    dot(2.2, 0.2, 4, 0.03, 46, 122, 128)
    local function line(v: number, t: string, r: number, g: number, b: number)
        core.render.text(t, GLASS - 0.06, S.up + v, S.z + 2.2, FACE, 0.36, r, g, b, 255)
    end
    line(-0.25, tr("ASSE MANCANTE: 1"), 127, 233, 255)
    line(-0.8, tr("FETTE VISTE: 3 SU ?"), 127, 233, 255)
    line(-1.35, tr("OPERATORE: ASSENTE"), 255, 150, 110)
    if clock % 1.2 < 0.7 then line(-1.9, tr(if playing > 0 then "NASTRO IN ASCOLTO" else "NASTRO PRONTO"), 160, 240, 180) end
    core.render.fx("glow", GLASS - 0.6, S.up, S.z, 5, 90, 190, 220, 46, 0.5)
    core.render.fx("glow", S.x - 0.6, G + 2.05, S.z + 2.95, 0.7, 255, 214, 140, 120, 0.5)
end)
return {}
