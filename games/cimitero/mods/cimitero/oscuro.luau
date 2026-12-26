--!strict
-- Death's way in and out of a world: a dark door torn in the air. It opens, she walks out of it, it shuts behind her;
-- and when she has done it opens again at her back, she turns and walks in, and it takes her with it. She is no creature
-- that falls dead: past the door she is out of everybody's sight, and only then is she taken away.
-- The same file in both worlds. `M.shows(pass)` on a player's machine, `M.start(world)` on the server.
local M = {}
local OPENS, SHUTS = 1.5, 1.0                -- seconds
local WALK = 1.35                            -- m/s
local INSIDE = 1.1                           -- how far past the door she is all in it
local HIGH = 1.45                            -- the door's middle, over the floor

-- The server's half ----------------------------------------------------------------------------------------------------
-- x, z: the door's; fx, fz: where it looks; d: how far before it she stands (less than 0: past it).
type Walker = { id: number, x: number, y: number, z: number, fx: number, fz: number, d: number, to: number, what: string, t: number,
                r: number, held: string, clip: string, gone: (() -> ())? }
local walkers: { [number]: Walker } = {}
local world = ""

local function tells(w: Walker, what: string)
    core.net.send(0, string.format("oscuro\t%d\t%s\t%.2f\t%.2f\t%.2f\t%.3f\t%.3f\t%.2f", w.id, what, w.x, w.y, w.z, w.fx, w.fz, w.r))
    core.play_sound(`{world}:oscuro_{what}`, w.x, w.y + HIGH, w.z)
end
local function stands(w: Walker)
    core.mob_place(w.id, w.x + w.fx * w.d, w.y, w.z + w.fz * w.d)
end
local function looks(w: Walker, way: number)
    core.mob_face(w.id, w.x + w.fx * (w.d + way * 4), w.z + w.fz * (w.d + way * 4))
end
local function acts(w: Walker, clip: string)
    if w.clip ~= clip then
        w.clip = clip
        core.mob_act(w.id, clip, w.held)
    end
end

-- She is to stand at x, z and look at lx, lz; `back` is how far behind her the door opens, `r` how wide it is. The
-- creature is there from now on, for whoever talks with her, and seen only as she comes out. 0 where there is none.
function M.comes(kind: string, held: string, x: number, y: number, z: number, lx: number, lz: number, back: number?, r: number?): number
    local far = math.max(math.sqrt((lx - x) ^ 2 + (lz - z) ^ 2), 0.01)
    local fx, fz = (lx - x) / far, (lz - z) / far
    local to = back or 1.7
    local id = core.spawn_mob(kind, x, y, z)
    if id == 0 then return 0 end
    core.mob_undying(id, true)
    for _, p in core.players() do core.mob_unseen(id, p) end
    local w: Walker = { id = id, x = x - fx * to, y = y, z = z - fz * to, fx = fx, fz = fz, d = -INSIDE, to = to, what = "apre", t = 0,
                        r = r or 1.4, held = held, clip = "", gone = nil }
    walkers[id] = w
    stands(w)
    looks(w, 1)
    tells(w, "apre")
    return id
end

-- Where she had better stand to speak with whoever is at hx, hz, told to somebody at px, pz: beside them and a little past, so
-- that neither she nor her door is behind their back in the picture. The side with more room to it.
function M.beside(hx: number, y: number, hz: number, px: number, pz: number): (number, number)
    local l = math.max(math.sqrt((hx - px) ^ 2 + (hz - pz) ^ 2), 0.1)
    local ax, az = (hx - px) / l, (hz - pz) / l
    local bx, bz, most = hx, hz, -1
    for _, side in { 1, -1 } do
        local dx, dz = -az * side * 0.88 + ax * 0.47, ax * side * 0.88 + az * 0.47
        local free = 0
        for i = 2, 12 do
            local x, z = hx + dx * i * 0.5, hz + dz * i * 0.5
            if core.get_block(x // 1, (y + 0.5) // 1, z // 1) ~= 0 or core.get_block(x // 1, (y + 1.5) // 1, z // 1) ~= 0 then break end
            free = i
        end
        if free > most then bx, bz, most = hx + dx * 2.6, hz + dz * 2.6, free end
    end
    return bx, bz
end

-- And away, from wherever she has got to. `gone` once she is no more.
function M.goes(id: number, gone: (() -> ())?)
    local w = walkers[id]
    if w == nil then
        if id ~= 0 then core.mob_remove(id) end
        if gone then gone() end
        return
    end
    if w.what == "riapre" or w.what == "entra" or w.what == "via" then return end
    w.gone = gone
    local open = w.what == "apre" or w.what == "esce"
    w.what, w.t = "riapre", if open then OPENS else 0
    if not open then tells(w, "apre") end
end

local function step(dt: number)
    for id, w in walkers do
        w.t += dt
        if core.mob_pos(id) == nil then
            walkers[id] = nil
            tells(w, "chiude")
            if w.gone then w.gone() end
        elseif w.what == "apre" then
            stands(w)
            if w.t >= OPENS then
                w.what = "esce"
                core.mob_unseen(id, 0)
                acts(w, "walk")
            end
        elseif w.what == "esce" then
            w.d = math.min(w.to, w.d + WALK * dt)
            stands(w)
            looks(w, 1)
            if w.d >= w.to then
                w.what, w.t = "sta", 0
                acts(w, "clessidra")
                tells(w, "chiude")
            end
        elseif w.what == "riapre" then
            if w.t >= OPENS then
                w.what = "entra"
                w.clip = ""
                acts(w, "walk")
            elseif w.t > OPENS - 0.5 then looks(w, -1) end
        elseif w.what == "entra" then
            w.d -= WALK * dt
            stands(w)
            looks(w, -1)
            if w.d <= -INSIDE then
                w.what, w.t = "via", 0
                for _, p in core.players() do core.mob_unseen(id, p) end
                tells(w, "chiude")
            end
        elseif w.what == "via" then
            -- Out of sight, and out of the way: only there is it no more, so nobody sees it end.
            core.mob_place(id, w.x, w.y - 8, w.z)
            if w.t > 0.8 then
                walkers[id] = nil
                core.mob_remove(id)
                if w.gone then w.gone() end
            end
        end
    end
end

function M.start(of: string)
    world = of
    core.event.on("core:tick", function(ev) step(ev.dt) end)
end

-- A player's machine --------------------------------------------------------------------------------------------------
type Door = { x: number, y: number, z: number, fx: number, fz: number, r: number, t: number, shut: number?, cut: boolean }
local doors: { [number]: Door } = {}
local AT = 0.0
local seen: { id: number, x: number, y: number, z: number, t: number, leaves: boolean }? = nil
-- Where the lens is to look while she is about, from the door's opening to the last of it (regia.luau).
function M.where(): (number?, number, number)
    if seen then return seen.x, seen.y, seen.z end
    return nil, 0, 0
end
local function lot(i: number): number
    local s = math.sin(i * 127.1) * 43758.5453
    return s - math.floor(s)
end

local function draws(d: Door)
    local fx, box = core.render.fx, core.render.box
    local open = math.min(1, d.t / OPENS)
    local shut = if d.shut then math.min(1, d.shut / SHUTS) else 0
    if shut >= 1 then return end
    local how = open * open * (3 - 2 * open) * (1 - shut * shut)       -- how much of it there is
    local cx, cy, cz = d.x, d.y + HIGH, d.z
    local rx, rz = -d.fz, d.fx                                         -- along the door
    -- What it is torn in: the dark behind it, thicker than the light of its rim.
    for i = 0, 17 do
        local a = i * 0.349 + AT * 0.5
        local out = d.r * (0.72 + 0.42 * lot(i)) * how
        fx("smoke", cx + rx * math.cos(a) * out - d.fx * 0.12, cy + math.sin(a) * out, cz + rz * math.cos(a) * out - d.fz * 0.12,
           d.r * 0.62 * how + 0.05, 10, 6, 16, 235 * how // 1, 0.25)
    end
    fx("breach", cx, cy, cz, d.r, 118, 40, 190, 255, if d.shut then 0.62 + 0.31 * shut else (if open < 0.6 then 0.7 * open else 0.54 + 0.2 * (open - 0.6)), cx + d.fx, cy, cz + d.fz)   -- past its white flash
    -- No light at the end of it: its heart is put out.
    for i = 0, 2 do fx("smoke", cx + d.fx * 0.06, cy, cz + d.fz * 0.06, d.r * (0.34 + 0.12 * i + 0.3 * shut), 7, 3, 12, 255 * math.min(1, open * 3) // 1, 0.12) end
    -- Lightning off the rim, that looks for the ground.
    for i = 0, 4 do
        local beat = math.floor(AT * 9 + i * 1.7)
        if lot(beat * 3 + i) < 0.55 * how then
            local a = lot(beat + i * 7) * math.pi * 2
            local ex, ez = (lot(beat + i) - 0.5) * 4, 0.4 + lot(beat + i * 5) * 2.2
            fx("bolt", cx + rx * math.cos(a) * d.r, cy + math.sin(a) * d.r, cz + rz * math.cos(a) * d.r, 0.16, 176, 110, 255, 230, 0.2,
               cx + rx * ex + d.fx * ez, d.y + 0.05, cz + rz * ex + d.fz * ez)
        end
    end
    -- Shards of the world, drawn in as it opens, thrown off as it shuts.
    for i = 0, 25 do
        local a = i * 2.4 + AT * (0.5 + lot(i) * 0.9)
        local pull = (AT * (0.35 + lot(i + 40) * 0.3) + lot(i + 9)) % 1
        local far = d.r * (if d.shut then 1 + shut * 2.4 * (0.4 + lot(i)) else 2.3 - 1.4 * pull)
        local s = (0.05 + 0.1 * lot(i + 3)) * how * (if d.shut then 1 else math.min(1, pull * 5))
        if s > 0.01 then
            box(cx + rx * math.cos(a) * far + d.fx * 0.25, cy + math.sin(a) * far * 0.9, cz + rz * math.cos(a) * far + d.fz * 0.25, s, s, s,
                if i % 4 == 0 then 140 else 24, if i % 4 == 0 then 70 else 14, if i % 4 == 0 then 220 else 34, 255)
        end
    end
    -- And it runs out over the floor, before it.
    for i = 0, 15 do
        local go = (AT * 0.45 + lot(i + 60)) % 1
        local side = (lot(i + 21) - 0.5) * 2 * (0.8 + go * 1.4)
        fx("smoke", cx + rx * side + d.fx * go * 3, d.y + 0.16, cz + rz * side + d.fz * go * 3, 0.5 + go * 0.7, 16, 9, 26, 190 * how * (1 - go) // 1, 0.3)
    end
    if d.t < 0.9 then fx("ring", cx, d.y + 0.07, cz, 5, 150, 80, 240, 235, d.t / 0.9) end
    if d.shut then fx("ring", cx, d.y + 0.07, cz, 6, 150, 80, 240, 235, shut) end
end

function M.shows(pass: string)
    core.event.on("core:net_message", function(ev)
        local w = string.split(ev.text :: string, "\t")
        if w[1] ~= "oscuro" then return end
        local function n(i: number): number return tonumber(w[i]) or 0 end
        local id = n(2)
        if w[3] == "apre" then
            local d: Door = { x = n(4), y = n(5), z = n(6), fx = n(7), fz = n(8), r = n(9), t = 0, shut = nil, cut = true }
            doors[id] = d
            local again = seen
            seen = { id = id, x = d.x + d.fx, y = d.y, z = d.z + d.fz, t = 0, leaves = again ~= nil and again.id == id }
            -- She is drawn only as far as she is out of it.
            core.render.slice(7000 + id % 1000, d.x, d.y + HIGH, d.z, -d.fx, 0, -d.fz, d.r, 150, 80, 255, 4)
        elseif w[3] == "chiude" then
            local d = doors[id]
            if d and d.shut == nil then d.shut = 0 end
        end
    end)
    core.event.on("core:tick", function(ev)
        AT += ev.dt
        local s = seen
        if s then
            s.t += ev.dt
            local d = doors[s.id]
            if s.leaves and (d == nil or (d.shut or 0) > SHUTS * 0.7) or d == nil and core.mob_pos(s.id) == nil then seen = nil end
        end
        for id, d in doors do
            d.t += ev.dt
            if d.shut then
                d.shut += ev.dt
                if d.shut > SHUTS + 1 then
                    doors[id] = nil
                    core.render.slice(7000 + id % 1000)
                end
            end
        end
    end)
    core.render.pass(pass, 76, function() for _, d in doors do draws(d) end end)
    -- The light goes out of the world for as long as it stands open.
    core.hud.pass(pass .. "_buio", 8, function()
        local dark = 0.0
        for _, d in doors do
            local how = math.min(1, d.t / OPENS) * (1 - math.min(1, (d.shut or 0) / SHUTS))
            dark = math.max(dark, how)
        end
        if dark > 0.01 then core.hud.rect(0.5, 0.5, 4, 1.2, 5, 0, 12, 92 * dark // 1) end
    end)
end
return M
