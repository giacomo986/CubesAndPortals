--!strict
-- The splinters, on the server (schegge_pianta.luau: the ground; schegge_schermo.luau:
-- what is seen). Every so often the cut slips, and whoever is in a world of the
-- battle finds themselves for half a minute in a piece of another one of the
-- game's, with its rules: two for every world, between an act and the next, never the
-- same again until all have been. The corridor is the odd one: it is on the way in, behind a portal
-- badly sewn.
--
--   1 parkour       the floor falls, then two walls and a rope
--   2 kart          a lap against one's own best
--   3 shooter       from above, in waves
--   4 platforms     from the side, where the enemy is as thin as a line: on its edge, three times
--   5 arena         ten Scarti indoors, and fourteen shots
--   6 towers        the core walks to the crystal
--   7 wasteland     from above, a horde and one potion
--   8 backrooms     a dark corridor, and steps behind
--
-- Won, the enemy is slow for a while; lost, nothing is lost. The battle waits.
local L = require("./layout")
local M = require("./mondi")
local P = require("./schegge_pianta")
local F = { I = 0 }                         -- I: the world that waits
local G = L.G + 1
local SMALL = "soglia:scarto_piccolo"
core.register_mob(SMALL, core.register_model("soglia:scarto", "scarto.gltf"), 6, 5.0, "worker", 0, 1, 1, "", 1, nil, false, nil, false, "soglia:never")
local READY = 3.4                           -- the title and the rule, before it starts
local SHOTS = 14
local CORE, WALKS = 190, 2.1                -- the core among the towers: how much it takes, how fast it goes
F.SHOTS = SHOTS

local T = 0.0
local k, phase, since = 0, "", 0.0          -- which splinter; taglio, via, gioco, fine
local X = 0.0
local won = false
local list: { number } = {}
local due, due_k = 0.0, 0                   -- when the cut slips, and onto what
local deck: { number } = {}
local entries, hall_at = 0, 2 + math.random(2)
local slow: { [number]: number } = {}       -- by world: until when the enemy is slow there
local said = false
-- Each splinter's own.
type Foe = { id: number, x: number, z: number, does: string, t: number, tx: number, tz: number, struck: boolean }
type Plane = { x: number, amp: number, phase: number, t: number, hp: number }
type Bullet = { x: number, z: number, vx: number, vz: number, t: number }
local foes: { Foe } = {}
local left, next_foe, ammo = 0, 0.0, 0
local row, post = 0, 1
local planes: { Plane } = {}
local bullets: { Bullet } = {}
local down = 0
local hits, turn_t, edge, way = 0, 0.0, 0.0, 1
local laps: { [number]: { gate: number, path: { number }, t: number } } = {}
local ghost: { number } = {}
local ghost_t, ghost_mine = 0.0, false
local gone, core_hp, coins, coin_t = 0.0, 0.0, 3, 0.0
local towers: { [number]: number } = {}     -- by pad: when it fires next
local potion = true
local steps = 0.0
local safe: { [number]: number } = {}
local high: { [number]: number } = {}
F.back = function(_: number, _: { number }, _: boolean, _: number) end

function F.on(): boolean return phase ~= "" end
function F.inside(x: number): boolean return P.where(x) > 0 end
function F.mine(id: number): boolean
    for _, f in foes do if f.id == id then return true end end
    return false
end
function F.slow(i: number): boolean return T < (slow[i] or 0) end
local function tells(text: string) for _, p in list do core.net.send(p, text) end end
local function sound(name: string, x: number, y: number, z: number) core.play_sound("soglia:" .. name, X + x, G + y, z) end
local function all(name: string)
    for _, p in list do
        local x, y, z = core.player_pos(p)
        if x then core.play_sound("soglia:" .. name, x, y + 1.5, z) end
    end
end
local function state(): string return string.format("sscheggia\t%s\t%d\t%.2f\t%d\t%d\t%.1f\t%d\t%d", phase, k, since, if won then 1 else 0, left, if k == P.BUIO then steps else core_hp, coins, if k == P.LANDA then (if potion then 1 else 0) else ammo) end
local function phases(name: string)
    phase, since = name, T
    tells(state())
end
local function at(p: number): (number?, number, number)
    local x, y, z = core.player_pos(p)
    if x == nil or P.where(x) ~= k then return nil, 0, 0 end
    return x - X, y - G, z
end

-- ------------------------------------------------ on one's feet again
local FOOT = core.model_id("robot:robot")
local function frees(p: number)
    core.body_drive(p, 0, 0, 0, 0, 0.6, 0)
    core.body_parkour(p, false)
    core.body_movement(p)
    if FOOT == 0 then FOOT = core.model_id("robot:robot") end
    core.body_model(p, FOOT)
end
local function ends(win: boolean)
    if phase ~= "gioco" then return end
    won = win
    core.log(`soglia: scheggia {k} {if win then "vinta" else "persa"}`)
    all(if win then "campana" else "ruggito")
    for _, f in foes do core.mob_remove(f.id) end
    foes = {}
    phases("fine")
end
-- Nobody dies here either: at the last of one's health the splinter is lost.
local function hurts(p: number, n: number)
    if T < (safe[p] or 0) or phase ~= "gioco" then return end
    safe[p] = T + 0.9
    core.net.send(p, "botta")
    all("ferita")
    if core.health(p) - n >= 1 then core.damage(p, n) else ends(false) end
end
local function floors(from: number, to: number, on: boolean)
    for z = from, to, -1 do
        for x = -2, 2 do
            local name = P.cell(P.PARKOUR, x, 0, z)
            core.set_block(X + x, L.G, z, if on and name then core.node_id("soglia:" .. name) else 0)
        end
    end
end
local function starts(p: number, z: number?)
    local s = P.LIST[k].start
    local n = table.find(list, p) or 1
    local off = (n - 1) * 1.6 * (if n % 2 == 0 then 1 else -1)
    core.player_place(p, X + s[1] + s[4] * off, G + 0.1, (z or s[2]) + s[3] * off, s[3], 0, s[4])
end
-- Sunk where one comes in: the ground came late, and closed over the feet.
local function at_start(p: number): boolean
    local x, y, z = at(p)
    if x == nil or y > -0.04 then return false end
    local s = P.LIST[k].start
    return phase == "via" or math.abs(x - s[1]) + math.abs(z - s[2]) < 2
end
-- A lap of nobody's, for whoever has none.
local PACE = 13.5
local function ghosts()
    local text = core.storage_get("giro") or ""
    ghost, ghost_mine = {}, false
    for _, w in string.split(text, ",") do
        local n = tonumber(w)
        if n then table.insert(ghost, n) end
    end
    ghost_t = ghost[1] or 0
    if ghost_t > 5 and #ghost > 8 then
        ghost_mine = true
        table.remove(ghost, 1)
    else
        ghost, ghost_t = {}, P.LAP / PACE + 1.5
    end
    for _, p in list do
        core.net.send(p, string.format("sfantasma\t%.2f\t%d", ghost_t, if ghost_mine then 1 else 0))
        -- A quarter of it a message: they are short.
        for q = 1, #ghost, 60 do core.net.send(p, "sorma\t" .. table.concat(ghost, ",", q, math.min(#ghost, q + 59))) end
    end
end
local PREPARES: { () -> () } = {
    function()
        row, post = P.FALLS[1], 1
        floors(P.FALLS[1], P.FALLS[2], true)
        for _, p in list do
            core.body_movement(p, 5, 8, 0, 8, -25)
            core.body_parkour(p, true)
        end
    end,
    function()
        laps = {}
        ghosts()
        for _, p in list do
            laps[p] = { gate = 0, path = {}, t = 0 }
            core.body_movement(p, 0, 0, 0, 8, -25, 12)
            core.body_drive(p, 14, 30, 2.5, 0.6, 1.7, 2.4)
            core.body_model(p, core.model_id("soglia:buggy"))
        end
    end,
    function()
        planes, bullets, down, left = {}, {}, 0, 27
        for _, p in list do core.body_movement(p, 9, 11, 0, 0, -25) end
        -- Three waves: straight, weaving, and from the two sides at once.
        for n = 0, 26 do
            local wave = n // 9
            local i = n % 9
            table.insert(planes, {
                x = if wave == 0 then (i - 4) * 2.3 elseif wave == 1 then (if i % 2 == 0 then -5 else 5) else (i % 3 - 1) * 7,
                amp = if wave == 1 then 4.5 elseif wave == 2 then 2.6 else 0, phase = i * 0.7,
                t = 0.5 + wave * 9.5 + (if wave == 0 then math.abs(i - 4) * 0.45 elseif wave == 1 then i * 0.75 else i // 3 * 1.8), hp = if wave == 2 then 2 else 1,
            })
        end
    end,
    function()
        hits, turn_t, edge, way = 0, 0, 14, -1
        high = {}
        for _, p in list do core.body_movement(p, 5.5, 8, 0, 14.5, -30) end
    end,
    function() ammo, left, next_foe = SHOTS * #list, 10, 0 end,
    function() gone, core_hp, coins, coin_t, towers = 0, CORE * (0.7 + 0.3 * #list), 3, 0, {} end,
    function()
        potion, left, next_foe = true, 18 + 4 * #list, 0
        for _, p in list do core.body_movement(p, 5.5, 6.5, 0, 8, -25) end
    end,
    function() steps = -14 end,
}

-- ------------------------------------------------ the cut slips
-- Whoever is in world i, onto splinter n (or the next of the deck).
function F.slips(i: number, who: { number }, n: number?)
    if phase ~= "" or #who == 0 then return end
    if n == nil then
        if #deck == 0 then
            for q = 1, P.N - 1 do table.insert(deck, math.random(#deck + 1), q) end
        end
        n = table.remove(deck) :: number
    end
    F.I, k, list, won, X = i, n :: number, table.clone(who), false, P.x(n :: number)
    due = 0
    core.log(`soglia: il taglio scivola, scheggia {k}`)
    phases("taglio")
    all("giro")
    if not said then
        said = true
        tells("dice\tLa Morte: «Il taglio è scivolato. Questo pezzo non era tuo. Nemmeno suo.»")
    end
end
-- Between an act and the next: not at once, the core is still closing.
function F.soon(i: number, late: number?)
    if phase == "" then F.I, due = i, T + 1.6 + (late or 0) end
end
-- Somebody goes in by a portal of the ring's: one of them is badly sewn.
F.led = {} :: { [number]: boolean }        -- not who was put there to look at something (init.luau)
function F.enters(i: number, p: number)
    if F.led[p] then F.led[p] = nil return end
    entries += 1
    if entries == hall_at and phase == "" then F.slips(i, { p }, P.BUIO) end
end
function F.waits(i: number): boolean return (phase ~= "" or due > 0) and F.I == i end
local function leaves()
    local who = list
    for _, p in who do
        frees(p)
        core.net.send(p, "sscheggia\t\t0\t0\t0\t0\t0\t0\t0")
    end
    -- What it has lost here it is slow to get back.
    if won then slow[F.I] = T + 50 end
    phase, list = "", {}
    F.back(F.I, who, won, k)
end
function F.resets()
    if phase ~= "" then
        for _, f in foes do core.mob_remove(f.id) end
        foes = {}
        won = false
        leaves()
    end
    deck, entries, hall_at, slow, due, said = {}, 0, 2 + math.random(2), {}, 0, false
end

-- ------------------------------------------------ one by one
local function boxed(p: number, x: number, z: number, hx: number, z1: number, z2: number)
    if math.abs(x) > hx or z < z1 or z > z2 then
        local dx, dy, dz = core.player_look(p)
        core.player_place(p, X + math.clamp(x, -hx, hx), G + 0.05, math.clamp(z, z1, z2), dx or 0, dy or 0, dz or 1)
    end
end
-- The nearest of them all.
local function nearest(x: number, z: number): (number?, number, number, number, number)
    local who, bx, by, bz, best = nil :: number?, 0.0, 0.0, 0.0, 1e9
    for _, p in list do
        local px, py, pz = at(p)
        if px and (px - x) ^ 2 + (pz - z) ^ 2 < best then who, bx, by, bz, best = p, px, py, pz, (px - x) ^ 2 + (pz - z) ^ 2 end
    end
    return who, bx, by, bz, math.sqrt(best)
end
-- The Scarti: they come on, crouch, and jump where somebody was.
local function herd(dt: number, most: number, every: number, spots: { { number } }, hurt: number, wind: number)
    next_foe -= dt
    if next_foe <= 0 and left > #foes and #foes < most then
        next_foe = every
        local s = spots[math.random(#spots)]
        local id = core.spawn_mob(SMALL, X + s[1], G + 0.05, s[2])
        if id ~= 0 then table.insert(foes, { id = id, x = X + s[1], z = s[2], does = "posa", t = 0.4, tx = 0, tz = 0, struck = false }) end
    end
    for n = #foes, 1, -1 do
        local f = foes[n]
        local x, y, z = core.mob_pos(f.id)
        if x == nil or y < G - 4 then
            if x then core.mob_remove(f.id) end
            table.remove(foes, n)
            left -= 1
            tells(string.format("sschizzo\t%.1f\t%.1f\t%.1f", f.x, G + 0.6, f.z))
            sound("scarto_giu", f.x - X, 1, f.z)
            tells(state())
            continue
        end
        f.x, f.z = x, z
        f.t -= dt
        if f.does == "salto" and not f.struck then
            for _, p in list do
                local px, py, pz = at(p)
                if px and (px + X - x) ^ 2 + (pz - z) ^ 2 < 1.7 and math.abs(py + G + 0.6 - y) < 1.5 then
                    f.struck = true
                    hurts(p, hurt)
                    break
                end
            end
        end
        if f.t > 0 then continue end
        if f.does == "punta" then
            f.does, f.t = "salto", 0.5
            core.mob_act(f.id, "salto")
            core.mob_velocity(f.id, (f.tx - x) / 0.46, 5.0, (f.tz - z) / 0.46)
            continue
        elseif f.does == "salto" then
            f.does, f.t = "posa", 0.8 + math.random() * 0.6
            core.mob_act(f.id, "")
            continue
        end
        f.t = 0.3
        local who, bx, _, bz, far = nearest(x - X, z)
        if who == nil then continue end
        if far < 3.6 then
            local u = math.min(3.8, far + 0.7) / math.max(far, 0.1)
            f.does, f.t, f.struck, f.tx, f.tz = "punta", wind, false, x + (bx + X - x) * u, z + (bz - z) * u
            core.mob_goto(f.id, math.floor(x), G, math.floor(z))
            core.mob_face(f.id, bx + X, bz)
            core.mob_act(f.id, "punta")
        else core.mob_goto(f.id, math.floor(bx + X), G, math.floor(bz)) end
    end
end
-- A cube of the shooter's at t: across and down the screen.
local function plane(a: Plane, u: number): (number, number)
    local v = u - a.t
    return a.x + math.sin(v * 1.5 + a.phase) * a.amp, 19 - v * 4.6
end
F.plane = plane
local THIN, TALL = 0.6, 3.1                 -- the enemy seen from the side: half as wide as its edge is taken, and as high
local GAMES: { (u: number, dt: number) -> () } = {
    -- 1 parkour
    function(u, _)
        local most = 1
        for _, p in list do
            local x, y, z = at(p)
            if x == nil then continue end
            for n, q in P.POSTS do if z < q[2] and y > -1 then most = math.max(most, n) end end
            if z < P.GOAL + 1.5 and y > -1 then ends(true) return end
            if y < -7 then
                core.damage(p, math.min(2, math.max(0, core.health(p) - 1)))
                if post == 1 then
                    row = P.FALLS[1]
                    since = T - READY - 0.5
                    floors(P.FALLS[1], P.FALLS[2], true)
                end
                starts(p, P.POSTS[post][1])
                core.net.send(p, "nero")
            end
        end
        if most > post then
            post = most
            all("leva")
        end
        -- The floor goes, from behind.
        local to = P.FALLS[1] - math.floor((u - 1.6) * 6.6)
        while row > to and row >= P.FALLS[2] do
            floors(row, row, false)
            tells(string.format("scrolla\t%d\t%.2f", row, T))
            if row % 4 == 0 then sound("crollo", 0, 0, row) end
            row -= 1
        end
    end,
    -- 2 kart
    function(u, _)
        for p, l in laps do
            local x, y, z = at(p)
            if x == nil then continue end
            local off, far = P.road(x, z)
            if y < -5 or off > P.WIDE + 6 then
                local rx, rz, dx, dz = P.round(l.gate / 8)
                core.player_place(p, X + rx, G + 0.2, rz, dx, 0, dz)
                continue
            end
            if T > l.t then
                l.t = T + 0.5
                table.insert(l.path, math.floor(x * 10) / 10)
                table.insert(l.path, math.floor(z * 10) / 10)
            end
            -- Eight gates, in their order: no way round.
            local g = math.floor(far * 8)
            if g == l.gate + 1 then l.gate = g end
            if l.gate == 7 and g == 0 then
                local win = u < ghost_t
                tells(string.format("sgiro\t%.2f\t%.2f", u, ghost_t))
                if win or not ghost_mine then
                    core.storage_set("giro", string.format("%.2f,", u) .. table.concat(l.path, ","))
                end
                ends(win)
                return
            end
        end
    end,
    -- 3 shooter
    function(u, dt)
        local over = true
        for n, a in planes do
            if a.hp <= 0 then continue end
            local x, z = plane(a, u)
            if z > -19 then over = false end
            if u < a.t or z < -19 then continue end
            -- Down they come, and shoot as they do.
            if z < 14 and z > 0 and math.random() < dt * 0.55 then
                local who, bx, _, bz, far = nearest(x, z)
                if who and far > 5 then
                    local b = { x = x, z = z, vx = (bx - x) / far * 7.5, vz = (bz - z) / far * 7.5, t = T }
                    table.insert(bullets, b)
                    tells(string.format("scolpo\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f", b.x, b.z, b.vx, b.vz, b.t))
                end
            end
            for _, p in list do
                local px, _, pz = at(p)
                if px and math.abs(px - x) < 1.2 and math.abs(pz - z) < 1.2 then
                    a.hp = 0
                    tells(`sabbattuto\t{n}`)
                    hurts(p, 4)
                end
            end
        end
        for n = #bullets, 1, -1 do
            local b = bullets[n]
            local v = T - b.t
            local x, z = b.x + b.vx * v, b.z + b.vz * v
            local spent = v > 5
            for _, p in list do
                local px, _, pz = at(p)
                if px and (px - x) ^ 2 + (pz - z) ^ 2 < 0.5 then
                    spent = true
                    hurts(p, 3)
                end
            end
            if spent then table.remove(bullets, n) end
        end
        for _, p in list do
            local x, _, z = at(p)
            if x then boxed(p, x, z, 11, -16.5, 4) end
        end
        if over then ends(down >= 18) end
    end,
    -- 4 platforms
    function(_, dt)
        turn_t -= dt
        if turn_t <= 0 then
            edge += way * (3.6 + 1.9 * hits) * dt
            if math.abs(edge) > 17.5 then
                edge, way = math.clamp(edge, -17.5, 17.5), -way
                tells(string.format("sbordo\t%.2f\t%d\t%.2f\t%d", edge, way, T, hits))
            end
        end
        for _, p in list do
            local x, y, z = at(p)
            if x == nil then continue end
            local was = high[p] or y
            high[p] = y
            if y < -6 then
                hurts(p, 2)
                starts(p)
                continue
            end
            if math.abs(z - 0.5) > 1.5 then core.player_place(p, X + x, G + y, 0.5, if way > 0 then -1 else 1, 0, 0) end
            if turn_t > 0 then continue end
            local dx = math.abs(x - edge)
            if dx < THIN + 0.4 and y < was - 0.001 and was >= TALL - 0.5 and y < TALL + 0.55 then
                hits += 1
                core.player_launch(p, 0, 11, 0, 0.25)
                sound("nocciolo", edge, 3, 0)
                tells(string.format("scolpito\t%.2f\t%d", edge, hits))
                if hits >= 3 then ends(true) return end
                -- Away from there, and round again.
                turn_t, edge = 1.3, if x > 0 then -16 else 16
                way = if edge > 0 then -1 else 1
                tells(string.format("sbordo\t%.2f\t%d\t%.2f\t%d", edge, way, T + turn_t, hits))
            elseif dx < 0.55 and y < TALL - 0.7 and T > (safe[p] or 0) then
                core.player_launch(p, (if x > edge then 1 else -1) * 9, 6, 0, 0.5)
                hurts(p, 4)
            end
        end
    end,
    -- 5 arena
    function(_, dt)
        herd(dt, 5, 1.3, { { -10, -10 }, { 10, -10 }, { 0, -10 }, { -10, 0 }, { 10, 0 } }, 3, 0.6)
        if left <= 0 then ends(true) end
    end,
    -- 6 towers
    function(_, dt)
        gone += WALKS * dt
        local x, z = P.along(P.WAY, gone)
        if T > coin_t and coin_t > 0 then
            coin_t = 0
            coins += 1
            tells(state())
        end
        for n, t in towers do
            local q = P.PADS[n]
            if T > t and (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < 100 then
                towers[n] = T + 0.5
                core_hp -= 3
                tells(string.format("storre\t%d\t%.2f", n, T))
                sound("rifle", q[1], 3, q[2])
            end
        end
        if core_hp <= 0 then ends(true) elseif gone > P.WALK then ends(false) end
    end,
    -- 7 wasteland
    function(_, dt)
        herd(dt, 9, 0.75, { { -14, -14 }, { 14, -14 }, { -14, 14 }, { 14, 14 }, { 0, -14 }, { 0, 14 }, { -14, 0 }, { 14, 0 } }, 3, 0.75)
        if left <= 0 then ends(true) end
    end,
    -- 8 backrooms
    function(_, dt)
        steps += dt * 3.7
        for _, p in list do
            local x, _, z = at(p)
            if x == nil then continue end
            local far = P.far(x, z)
            if far > P.HALL_LONG - 3 then ends(true) return end
            if far < steps then
                hurts(p, 5)
                steps = -10
                starts(p)
                core.net.send(p, "nero")
                all("zanne_sotto")
            end
        end
    end,
}

-- ------------------------------------------------ what a player does
-- With the gun in hand, a blow or the left button: true if it was for here.
function F.fires(p: number): boolean
    if phase ~= "gioco" or not table.find(list, p) then return phase ~= "" and table.find(list, p) ~= nil end
    local x, _, z = at(p)
    if x == nil then return true end
    if k == P.SPARA then
        -- Straight up the screen, as far as the first there.
        local best, far = 0, 34.0
        for n, a in planes do
            if a.hp <= 0 or T - since < a.t then continue end
            local ax, az = plane(a, T - since)
            if math.abs(ax - x) < 1.25 and az > z and az - z < far and az < 19 then best, far = n, az - z end
        end
        core.play_sound("soglia:colpo", X + x, G + 1, z)
        tells(string.format("sraggio\t%.2f\t%.2f\t%.2f", x, z, far))
        if best > 0 then
            planes[best].hp -= 1
            if planes[best].hp <= 0 then
                down += 1
                left -= 1
                tells(`sabbattuto\t{best}`)
                sound("scarto_giu", x, 1, z + far)
            end
        end
        return true
    elseif k == P.LANDA then
        core.play_sound("soglia:spada", X + x, G + 1, z)
        tells(string.format("sfendente\t%.2f\t%.2f\t%.2f", x, z, T))
        for _, f in foes do
            if (f.x - X - x) ^ 2 + (f.z - z) ^ 2 < 7.5 then
                core.mob_hurt(f.id, 6, X + x, z)
                f.t, f.does = math.max(f.t, 0.4), "posa"
            end
        end
        return true
    elseif k == P.TORRI then
        -- The core itself, if it is what is looked at.
        local cx, cz = P.along(P.WAY, gone)
        local ex, ey, ez = core.player_pos(p)
        local dx, dy, dz = core.player_look(p)
        if ex and dx then
            local ox, oy, oz = X + cx + 0.5 - ex, G + 1.6 - ey - 1.62, cz + 0.5 - ez
            local d = ox * dx + oy * dy + oz * dz
            local near = d > 0 and (dx * d - ox) ^ 2 + (dy * d - oy) ^ 2 + (dz * d - oz) ^ 2 < 1.7
            if near then core_hp -= 1.5 end
            if not near then d = 40 end
            core.play_sound("soglia:colpo", ex, ey + 1, ez)
            tells(string.format("sparo\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%d", ex, ey + 1.25, ez, ex + dx * d, ey + 1.62 + dy * d, ez + dz * d, if near then 2 else 0))
        end
        return true
    elseif k == P.ARENA then
        if ammo <= 0 then
            core.net.send(p, "svuoto")
            return true
        end
        ammo -= 1
        tells(state())
        return false
    end
    return true
end
-- A Scarto in the line of a shot.
function F.along(x: number, y: number, z: number, dx: number, dy: number, dz: number, far: number): (number?, number)
    local best, near = nil, far
    for _, f in foes do
        local d = (f.x - x) * dx + (G + 0.6 - y) * dy + (f.z - z) * dz
        if d > 0 and d < near and (x + dx * d - f.x) ^ 2 + (z + dz * d - f.z) ^ 2 + (y + dy * d - G - 0.6) ^ 2 < 0.8 then best, near = f.id, d end
    end
    return best, near
end
-- The right button: a tower, or the potion.
function F.uses(p: number)
    if phase ~= "gioco" or not table.find(list, p) then return end
    local x, _, z = at(p)
    if x == nil then return end
    if k == P.TORRI and coins > 0 then
        local best, far = 0, 12.0
        for n, q in P.PADS do
            local d = (q[1] + 0.5 - x) ^ 2 + (q[2] + 0.5 - z) ^ 2
            if d < far and towers[n] == nil then best, far = n, d end
        end
        if best == 0 then return end
        coins -= 1
        towers[best] = T + 0.6
        if coin_t == 0 then coin_t = T + 9 end
        tells(string.format("spianta\t%d\t%.2f", best, T))
        tells(state())
        sound("ripara", P.PADS[best][1], 1, P.PADS[best][2])
    elseif k == P.LANDA and potion then
        potion = false
        core.heal(p, 100)
        tells("spozione")
        all("buy")
    end
end
-- Fallen out of the bottom, which some of these see to themselves.
function F.falls(p: number)
    if phase == "" or not table.find(list, p) then
        core.player_place(p, L.SPAWN.x, L.SPAWN.y, L.SPAWN.z, 0, 0.1, -1)
    elseif k ~= P.PARKOUR or phase ~= "gioco" then starts(p) end
end

local sweep = 0.0
function F.tick(t: number, dt: number)
    T = t
    if due > 0 and T > due and phase == "" then
        due = 0
        local who = {}
        for _, p in core.players() do
            local x = core.player_pos(p)
            if x and M.where(x) == F.I then table.insert(who, p) end
        end
        F.slips(F.I, who)
    end
    if phase == "" then return end
    -- Whoever has left the game.
    local here: { [number]: boolean } = {}
    for _, p in core.players() do here[p] = true end
    for n = #list, 1, -1 do if not here[list[n]] then table.remove(list, n) end end
    for _, p in list do core.no_fall(p, 1) end   -- what a splinter costs is its own doing
    if #list == 0 then
        for _, f in foes do core.mob_remove(f.id) end
        foes, phase = {}, ""
        F.back(F.I, {}, false, k)
        return
    end
    local u = T - since
    if phase == "taglio" and u > 1.5 then
        for _, p in list do
            core.net.send(p, "nero")
            core.heal(p, 100)
            starts(p)
            safe[p] = T + READY
        end
        PREPARES[k]()
        phases("via")
        all("portale")
    elseif phase == "via" and u <= READY then
        -- Come before the ground had: on it again.
        for _, p in list do
            if at_start(p) then starts(p) end
        end
    elseif phase == "via" then
        if k == P.KART then for _, p in list do core.body_movement(p, 7, 21, 0, 8, -25, 12) end end
        if k == P.SALTI then tells(string.format("sbordo\t%.2f\t%d\t%.2f\t0", edge, way, T)) end
        phases("gioco")
        all("avviso")
    elseif phase == "gioco" then
        if u < 4 then
            for _, p in list do if at_start(p) then starts(p) end end
        end
        GAMES[k](u, dt)
        if phase == "gioco" and u > P.LIST[k].secs then ends(false) end
    elseif phase == "fine" and u > 2.6 then leaves() end
    sweep -= dt
    if sweep > 0 or not F.on() then return end
    sweep = 0.4
    tells(state())
end
return F
