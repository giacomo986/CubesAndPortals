--!strict
-- Il Palo: the raiders' lookout, at the top of a telescopic aerial on a
-- trailer, with a mirror and a long rifle. The mirror finds first: a patch of
-- sun that comes across the sand, and when it has stopped on somebody the shot
-- follows it. In the shade it finds nothing.
--
-- Three cables hold the aerial up, each to its winch: with two of them cut it
-- comes down, and the lookout with it. Alive. Left alone up there, with nobody
-- to be a lookout for, they slide down by themselves with their hands up.
local A = require("./conta")
local W = require("./banda")
local C = require("./cose")
local TALL, CABLE = 9.2, 6.0
W.kind("vedetta", 3)
W.kind("vedetta_rotta", 3)
W.kind("argano", 1)
core.register_item("wasteland:fucile", 1)
core.register_model("wasteland:fucile_held", "fucile_held.gltf")
for _, n in { "antenna", "coffa", "rimorchio", "fune_w" } do W.model(n) end

local T = {}
type Post = { b: W.Body, x: number, y: number, z: number, key: string, winches: { W.Body }, at: { { x: number, y: number, z: number } }, cut: number, does: string, t: number, sx: number, sy: number, sz: number, on: number, fell: number, fa: number, alone: number, friends: boolean, dark: number, wx: number, wz: number }
local all: { Post } = {}
local made = 0
-- Whether anybody is left whom a lookout is for: predoni.luau's, near there.
T.friends = function(_: number, _: number): boolean return true end :: (number, number) -> boolean

function T.add(x: number, y: number, z: number): boolean
    local h = W.floor(x, y, z)
    if h == nil then return false end
    local b = W.spawn("vedetta", x, h + TALL, z, 20)
    if b == nil then return false end
    made += 1
    b.held = "wasteland:fucile"
    W.does(b, "up", "scruta")
    local g: Post = { b = b, x = x, y = h, z = z, key = "palo" .. made, winches = {}, at = {}, cut = 0, does = "looks", t = 0, sx = x, sy = h, sz = z, on = 0, fell = 0, fa = 0, alone = 0, friends = false, dark = 0, wx = x, wz = z }
    for i = 0, 2 do
        -- Each as far out as there is ground for it.
        for _, r in { CABLE, 4.5, 3 } do
            local a = i * 2.094 + 0.5
            local ax, az = x + math.cos(a) * r, z + math.sin(a) * r
            local ah = W.floor(ax, h, az)
            if ah == nil or math.abs(ah - h) > 3 then continue end
            local w = W.spawn("argano", ax, ah, az, 9, i)
            if w then
                table.insert(g.winches, w)
                table.insert(g.at, { x = ax, y = ah, z = az })
            end
            break
        end
    end
    table.insert(all, g)
    return true
end
local function now(g: Post, what: string) g.does, g.t = what, 0 end

local function draws(g: Post, lean: number)
    -- The aerial, from the trailer up, leaning the way it is going to fall.
    local dx, dz = math.cos(g.fa) * math.sin(lean), math.sin(g.fa) * math.sin(lean)
    local up = math.cos(lean)
    local yaw = math.atan2(-math.cos(g.fa), -math.sin(g.fa))
    C.thing(g.key .. "_r", "wasteland:rimorchio", g.x, g.y, g.z, 0, 0, 0)
    for i = 0, 2 do
        local h = 0.45 + i * 2.9
        C.thing(g.key .. "_a" .. i, "wasteland:antenna", g.x + dx * h, g.y + up * h, g.z + dz * h, yaw, -lean, 0, 1 - i * 0.12)
    end
    local h = TALL - 0.05
    C.thing(g.key .. "_c", "wasteland:coffa", g.x + dx * h, g.y + up * h, g.z + dz * h, yaw, -lean, 0)
    for i, w in g.winches do
        local key = g.key .. "_f" .. i
        if W.bodies[w.id] and w.hp > 0 then
            local a = g.at[i]
            C.line(key, "wasteland:fune_w", C.at(a.x, a.y + 0.45, a.z), C.at(g.x + dx * h, g.y + up * h, g.z + dz * h), 0.6, 0.12)
        else C.drop(key) end
    end
end

local function step(g: Post, dt: number): boolean
    local b = g.b
    g.t += dt
    local x, y, z = core.mob_pos(b.id)
    local function over()
        C.clear(g.key)
        for _, w in g.winches do if W.bodies[w.id] then W.gone(w) end end
        if W.bodies[b.id] then W.gone(b) end
    end
    if x == nil or W.bodies[b.id] == nil then
        over()
        return false
    end
    local p, far = W.nearest(g.x, g.y, g.z)
    if p == 0 or far > 110 or g.does == "tied" and g.t > 16 then
        over()
        return false
    end
    local px, py, pz = core.player_pos(p)
    if px == nil then return true end
    local took = W.blows(b)
    -- The winches.
    for i, w in g.winches do
        if W.bodies[w.id] == nil or w.hp <= 0 then continue end
        local n = W.blows(w)
        local a = g.at[i]
        if n > 0 then
            w.hp -= n
            W.act(w, "gira")
            C.burst("scoppio", a.x, a.y + 0.5, a.z)
        end
        core.mob_place(w.id, a.x, a.y, a.z)
        if w.hp <= 0 then
            g.cut += 1
            W.falls(w)
            W.sound("palo_cavo", a.x, a.y, a.z)
            -- It leans away from the one that let go.
            if g.does ~= "falls" and g.does ~= "lies" and g.does ~= "tied" then g.fa = math.atan2(g.z - a.z, g.x - a.x) end
            if g.cut >= 2 and g.does ~= "towed" and g.does ~= "falls" and g.does ~= "lies" and g.does ~= "tied" and g.does ~= "slides" then
                now(g, "falls")
                C.drop(g.key .. "_l")
                W.act(b, "barcolla")
                W.sound("palo_cade", g.x, g.y, g.z)
            end
        end
    end
    local high = g.y + TALL
    if g.does == "towed" then
        -- Pulled off the top by a harpoon.
        draws(g, 0)
        b.hp -= took
        if b.hp > 0 then return true end
        A.beaten(b.id)
        for _ = 1, 2 do W.beaten(p, x, y, z) end
        W.falls(b)
        over()
        return false
    end
    if g.does == "falls" then
        local lean = math.min(1.5, 0.12 + g.t * g.t * 1.1)
        draws(g, lean)
        local h = TALL + 0.1
        local ax, az = g.x + math.cos(g.fa) * math.sin(lean) * h, g.z + math.sin(g.fa) * math.sin(lean) * h
        local ground = W.floor(ax, g.y + 1, az) or g.y
        core.mob_place(b.id, ax, math.max(ground, g.y + math.cos(lean) * h), az)
        if lean >= 1.5 then
            C.burst("polvere", ax, ground, az)
            C.burst("scoppio", ax, ground + 0.5, az)
            W.becomes(b, "vedetta_rotta")
            now(g, "lies")
            b.held = ""
            W.act(b, "down")
        end
        return true
    elseif g.does == "lies" then
        draws(g, 1.5)
        if g.t > 1.6 then
            now(g, "tied")
            W.act(b, "arrende")
            core.mob_face(b.id, px, pz)
            core.play_sound("wasteland:resa", x, y + 1.5, z)
            A.beaten(b.id)
            for _ = 1, 2 do W.beaten(p, x, y, z) end
        end
        return true
    elseif g.does == "tied" then
        if g.cut >= 2 then draws(g, 1.5) else draws(g, 0) end
        return true
    elseif g.does == "slides" then
        draws(g, 0)
        local ay = math.max(g.y, high - g.t * 4.5)
        core.mob_place(b.id, g.x + 0.75, ay, g.z)
        if ay <= g.y + 0.05 then
            b.held = ""
            now(g, "tied")
            W.act(b, "arrende")
            core.play_sound("wasteland:resa", x, y + 1.5, z)
            A.beaten(b.id)
            for _ = 1, 2 do W.beaten(p, x, y, z) end
        end
        return true
    end
    local sway = if g.cut == 1 then 0.1 + math.sin(W.clock * 2.3) * 0.03 else math.sin(W.clock * 0.9) * 0.012
    draws(g, sway)
    core.mob_place(b.id, g.x + math.cos(g.fa) * math.sin(sway) * TALL, high, g.z + math.sin(g.fa) * math.sin(sway) * TALL)
    core.mob_face(b.id, g.sx, g.sz)
    if took > 0 then W.act(b, "barcolla") end
    -- Alone?
    if T.friends(g.x, g.z) then
        g.friends = true
        g.alone = 0
    elseif g.friends then
        g.alone += dt
        if g.alone > 3 then
            now(g, "slides")
            C.drop(g.key .. "_l")
            W.act(b, "scivola")
            return true
        end
    end
    -- The mirror. In the open it comes for them quicker than one walks, and slower than one runs.
    local seen = far < 60 and W.open(g.x, high + 1.6, g.z, px, py + 1.2, pz)
    local tx, tz = px, pz
    if not seen or g.does == "looks" then
        if (g.sx - g.wx) ^ 2 + (g.sz - g.wz) ^ 2 < 1 then
            local a = math.random() * 6.28
            g.wx, g.wz = px + math.cos(a) * 7, pz + math.sin(a) * 7
        end
        tx, tz = g.wx, g.wz
    end
    if g.does == "looks" then
        W.act(b, "scruta")
        if g.t > 1.5 and seen then now(g, "seeks") end
    elseif g.does == "seeks" then
        W.act(b, "mira")
        g.dark = if seen then 0 else g.dark + dt
        if g.dark > 2 then now(g, "looks") end
        local d = math.sqrt((px - g.sx) ^ 2 + (pz - g.sz) ^ 2)
        g.on = if d < 0.9 and seen then g.on + dt else 0
        if g.on > 0.3 and W.may(p, g.x, g.z) or g.on > 1.2 then
            g.on = 0
            W.takes(p, 1)
            now(g, "holds")
            W.glint(b)
            W.sound("palo_specchio", px, py, pz)
        end
    end
    if g.does == "holds" then
        -- On them for as long as it takes to be behind something.
        if g.t < 0.75 then g.sx, g.sz = px, pz end
        if g.t > 1.0 then
            W.act(b, "spara")
            W.sound("palo_sparo", g.x, high, g.z)
            local hx, hz = px, pz
            local hit = seen and (px - g.sx) ^ 2 + (pz - g.sz) ^ 2 < 1.3
            if not hit then hx, hz = g.sx, g.sz end
            local hy = (if hit then py + 1 else g.sy)
            C.burst("sparo", g.x, high + 1.4, g.z, hx, hy, hz)
            C.burst("polvere", hx, g.sy, hz)
            if hit then
                local d = math.max(far, 1)
                W.reaches(p, 7, (px - g.x) / d, (pz - g.z) / d, 5)
            end
            now(g, "looks")
            g.wx, g.wz = g.sx, g.sz
        end
    else
        local dx, dz = tx - g.sx, tz - g.sz
        local d = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
        local v = math.min(d, (if g.does == "seeks" then 6.2 + d * 0.25 else 3.5) * dt)
        g.sx += dx / d * v
        g.sz += dz / d * v
    end
    g.sy = W.floor(g.sx, py + 1, g.sz) or g.sy
    if far < 64 then
        local s = if g.does == "holds" then 0.55 + 0.25 * math.sin(g.t * 40) else 0.5
        C.light(g.key .. "_l", C.at(g.sx, g.sy + 0.12, g.sz), s, 255, 246, 190)
        C.light(g.key .. "_m", C.at(g.x, high + 1.5, g.z), 0.16, 255, 250, 220)
    end
    return true
end
table.insert(W.prey, function(offer)
    for _, g in all do
        if g.does ~= "looks" and g.does ~= "seeks" and g.does ~= "holds" then continue end
        offer(g.b.id, 1, function(p: number)
            now(g, "towed")
            C.drop(g.key .. "_l")
            C.drop(g.key .. "_m")
            g.b.held = ""
            return W.caught(g.b, 20, "down", function()
                now(g, "tied")
                W.act(g.b, "arrende")
                A.beaten(g.b.id)
                local x, y, z = core.mob_pos(g.b.id)
                if x and y and z then for _ = 1, 2 do W.beaten(p, x, y, z) end end
            end)
        end)
    end
end)
table.insert(W.steps, function(dt: number) for i = #all, 1, -1 do if not step(all[i], dt) then table.remove(all, i) end end end)
return T
