--!strict
-- Vela's long scream, on a player's machine (secca.luau says when; secca_pianta.luau where, and how long): the breath she takes
-- at the bow, the sea that opens, the ships the enemy sank coming up all round it, their one broadside, and their bows.
local L = require("./layout")
local M = require("./mondi")
local P = require("./secca_pianta")
local V = require("./mostra")
local D = {}
local I = P.I
local X, SEA = M.LIST[I].x, L.G + P.SEA
local fx = core.render.fx
local LENS = 44
type Gives = {
    ship: { x: number, z: number, yaw: number, v: number, roll: number, pitch: number, heave: number },
    aboard: (r: number, u: number, a: number) -> (number, number, number), model: (name: string) -> number,
    cube: (x: number, y: number, z: number, w: number, h: number, r: number, g: number, b: number, a: number) -> (),
    splash: (x: number, z: number, s: number, n: number) -> (), heave: (x: number, z: number) -> number,
    burst: (x: number, y: number, z: number, s: number) -> (), shakes: (n: number) -> (),
}
local H: Gives
function D.gives(o: Gives) H = o end
local breath, drawn, filling = 0.0, 0.0, 0.0
local began, from = -99.0, 0.0              -- when she screamed; which way the Morsalto was from the enemy
local past = -1.0                           -- how far into it was last drawn: what splashes does it once
local close = false
local LAST = P.BLOWS[#P.BLOWS]
local OVER = LAST + 5.5
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "secca_fiato" then
        breath = n(2)
        if n(3) == 1 then filling = V.clock end
    elseif w[1] == "secca_flotta" then began, from, breath, past = n(2), n(3), 0, -1 end
end)
local function since(): number return V.t - began end
function D.full(): number return breath end
function D.sails(): boolean return since() >= 0 and since() < LAST end
-- What Vela is doing, if it is any of this.
function D.vela(): (string?, number?)
    local s = since()
    if s >= 0 and s < 1.8 then return "url_urlo", s end
    if s >= 4.5 and s < 5.7 then return "url_ordina", s - 4.5 end
    if s >= 7.1 and s < 8.3 then return "url_ordina", s - 7.1 end
    if s >= LAST and s < LAST + 4 then return "url_esulta", (s - LAST) % 1.2 end
    if drawn > 0.01 then return "url_fiato", math.min(2.98, drawn * 3) end
    return nil, nil
end
local function soft(u: number): number
    u = math.clamp(u, 0, 1)
    return u * u * (3 - 2 * u)
end
local function streak(x: number, y: number, z: number, w: number, r: number, g: number, b: number, a: number, tx: number, ty: number, tz: number)
    fx("streak", x, y, z, w, r, g, b, math.clamp(a, 0, 255) // 1, 0.3, tx, ty, tz)
end
-- Air going in, from all round her.
local function breathing()
    local x, y, z = H.aboard(0, P.HIGH + 1.45, 11.0)
    local wx, wz = -math.sin(H.ship.yaw), -math.cos(H.ship.yaw)
    for i = 0, 25 do
        local u = (V.clock * (0.7 + drawn) + i * 0.137) % 1
        local a, b = i * 2.4, math.sin(i * 1.9) * 0.8
        local r = (1 - u) * (3 + 7 * drawn) + 0.2
        local cx, cy = math.cos(a + u * 2) * r, math.sin(a + u * 2) * r * 0.6
        local ahead = (1 - u) * 6 + b
        local px, py, pz = x + wx * ahead - wz * cx, y + cy + 0.4, z + wz * ahead + wx * cx
        streak(px, py, pz, 0.07, 196, 240, 255, 230 * u * math.min(1, drawn * 3 + 0.3), px + (x - px) * 0.12, py + (y - py) * 0.12, pz + (z - pz) * 0.12)
    end
    fx("glow", x, y - 0.4, z, 0.8 + 2.4 * drawn + 0.15 * math.sin(V.clock * 20) * drawn, 150, 226, 255, 16 + 44 * drawn // 1, 0.3)
end
-- The lane that opens from her bow to the enemy: a wall of water at either side, and nothing in the middle.
local function opens(s: number)
    local k = soft((s - 0.25) / 1.0) * (1 - soft((s - 3.0) / 1.2))
    if k <= 0 then return end
    local ox, oz = math.sin(from), math.cos(from)
    local far = math.max(P.RING, math.sqrt(H.ship.x ^ 2 + (H.ship.z - P.Z) ^ 2) - 13)
    local n = math.floor((far - 21) / 3.6)
    for i = 0, n do
        local d = far - i * 3.6
        local reach = math.clamp((s - 0.25) * 60 - i * 3.6, 0, 8) / 8
        if reach <= 0 then continue end
        local h = (4.5 + 5.5 * math.sin(i / n * math.pi)) * k * reach * (0.85 + 0.15 * math.sin(i * 1.7 + V.clock * 6))
        for _, side in { -1, 1 } do
            local w = side * (5 + 5 * k)
            local x, z = X + ox * d + oz * w, P.Z + oz * d - ox * w
            H.cube(x, SEA - 1 + h / 2, z, 4.2, h, 48, 116, 134, 235)
            H.cube(x + oz * side * 0.8, SEA - 0.7 + h, z - ox * side * 0.8, 3.8, 0.9, 214, 244, 250, 245)
            if i % 4 == 0 then fx("smoke", x, SEA + 1 + h, z, 3.6, 196, 230, 236, 120 * k // 1, 0.35) end
        end
        if i % 2 == 0 then H.cube(X + ox * d, SEA + 0.4, P.Z + oz * d, 5.5 * k, 0.2, 16, 40, 52, 200) end
    end
end
-- Where one of them is: place, which way, its lean, and how much of it there is.
type Wreck = { x: number, y: number, z: number, yaw: number, pitch: number, roll: number, up: number, a: number, r: number }
local function wreck(k: number, s: number): Wreck?
    local late = P.pair(k) * 0.22
    local at = s - P.RISES - late
    if at < 0 then return nil end
    local a = from + P.FLEET[k]
    local up = math.min(1, at / 1.7)
    -- Out of the water bow first, too high, and down on it.
    local y = -30 * (1 - soft(up)) + 3.4 * math.sin(math.clamp((at - 0.9) / 1.5, 0, 1) * math.pi)
    local pitch = 0.95 * (1 - soft((at - 0.7) / 1.3)) - 0.16 * math.sin(math.clamp((at - 1.7) / 1.4, 0, 1) * math.pi)
    local roll = math.sin(V.clock * 0.6 + k) * 0.04
    local r = P.RING
    -- Its side to the enemy, to fire; then its bow.
    local flank = if P.FLEET[k] > 0 then math.pi / 2 else -math.pi / 2
    local turned = soft((s - P.TURNS - late * 0.5) / 1.0)
    local yaw = a + flank * (1 - turned)
    local shot = s - P.FIRES - P.pair(k) * 0.35
    if shot > 0 and shot < 1.2 then roll += math.sin(shot * 9) * 0.13 * (1 - shot / 1.2) * (if flank > 0 then 1 else -1) end
    local run = math.clamp((s - P.CHARGES - late) / (P.RAMS - P.CHARGES), 0, 1)
    if run > 0 then
        r = P.RING - (P.RING - P.IN) * run * run
        y += 7 * run * run
        pitch += 0.20 * math.sin(run * math.pi) + 0.16 * run
    end
    local hit = s - P.RAMS - late
    if hit > 0 then
        -- Stuck in it; and down, slowly this time.
        pitch += 0.16 * math.min(1, hit * 6) + math.sin(math.min(hit, 0.6) * 30) * 0.05 * math.max(0, 1 - hit / 0.6)
        local down = math.max(0, hit - 1.6)
        y -= 0.95 * down * down + down
        r += 1.6 * down
    end
    local h = (H.heave(math.sin(a) * r, P.Z + math.cos(a) * r) + math.sin(V.clock * 0.9 + k) * 0.25) * up
    return { x = X + math.sin(a) * r, y = SEA - 2.2 + y + h, z = P.Z + math.cos(a) * r, yaw = yaw, pitch = pitch, roll = roll, up = up, a = a, r = r }
end
-- A place on it, as Lisandra's dead have on the core: to its right, up from its keel, ahead.
local function on(o: Wreck, right: number, high: number, ahead: number): (number, number, number)
    local sn, cs = math.sin(o.yaw), math.cos(o.yaw)
    local along, up = ahead * math.cos(o.pitch) - high * math.sin(o.pitch), high * math.cos(o.pitch) + ahead * math.sin(o.pitch)
    return o.x + cs * right - sn * along, o.y + up, o.z - sn * right - cs * along
end
local CREW = { { -1.9, 3.2 }, { 1.9, 3.2 }, { -1.9, -2.6 }, { 1.9, -2.6 }, { 0, 9.4 } }
local function fleet(s: number)
    local bx, by, bz, size = M.body(I, V.worlds[I], V.t)
    local cy = by + 13 * size
    for k = 1, #P.FLEET do
        local o = wreck(k, s)
        if o == nil or o.y < SEA - 34 then continue end
        local late = P.pair(k) * 0.22
        local function now(at: number): boolean return past < at and s >= at end
        local lx, lz = o.x - X, o.z
        if now(P.RISES + late + 0.55) then H.splash(lx, lz, 8, 10) end
        if now(P.RISES + late + 1.9) then H.splash(lx, lz, 10, 8) end
        if now(P.RAMS + late) then
            H.burst(o.x * 0.7 + X * 0.3, SEA + 9, P.Z + (o.z - P.Z) * 0.55, 16)
            H.splash(lx, lz, 8, 10)
            H.shakes(0.9)
        end
        core.render.model(H.model("relitto"), o.x, o.y, o.z, o.yaw, 0.92, o.pitch, o.roll)
        core.render.model(H.model("relitto_vele"), o.x, o.y, o.z, o.yaw, 0.92, o.pitch, o.roll)
        -- What keeps them afloat: the lamps they had, lit again.
        local beat = 0.8 + 0.2 * math.sin(V.clock * 4 + k)
        fx("glow", o.x, o.y + 3, o.z, 12 * beat, 90, 220, 226, 110 * o.up // 1, 0.3)
        for _, q in { 12.4, -12.0 } do
            local x, y, z = on(o, 0, 8.2, q)
            fx("glow", x, y, z, 3.4 * beat, 255, 226, 150, 235, 0.3)
        end
        if s < P.RISES + late + 3 then
            -- The sea runs off it.
            for i = 0, 11 do
                local side = if i % 2 == 0 then 1 else -1
                local x, y, z = on(o, side * 4.2, 6 - (V.clock * 2.4 + i * 0.37) % 1 * 5, (i - 5.5) * 2.1)
                if y > SEA then H.cube(x, y, z, 0.5, 1.5, 190, 232, 240, 210) end
            end
        end
        local shot = s - P.FIRES - P.pair(k) * 0.35
        for j, q in CREW do
            if k > 4 then break end         -- (nobody sees who is aboard the far ones)
            local x, y, z = on(o, q[1], 5.0, q[2])
            local clip, at, turn = "idle", (V.clock + j + k) % 2, if q[1] < 0 then math.pi / 2 elseif q[1] > 0 then -math.pi / 2 else 0
            if s > P.RAMS + late + 0.5 then clip, at, turn = "url_saluta", math.min(1.98, s - P.RAMS - late - 0.5), 0
            elseif shot > -0.42 and shot < 0.55 and j < 5 then clip, at = "url_spara", shot + 0.42 end
            core.render.model(H.model("cannoniere"), x, y, z, o.yaw + turn, 1, o.pitch, 0, 0, 0.82, nil, clip, at)
            fx("glow", x, y + 0.9, z, 1.7, 120, 236, 226, 90, 0.3)
        end
        -- Three guns a side: the side the enemy is on.
        if shot > 0 and shot < 0.7 then
            local side = if P.FLEET[k] > 0 then 1 else -1
            -- (The flank whose way out is towards the middle.)
            local tx, tz = X - o.x, P.Z - o.z
            if (math.cos(o.yaw) * tx - math.sin(o.yaw) * tz) * side < 0 then side = -side end
            for i = -1, 1 do
                local x, y, z = on(o, side * 4.4, 4.6, i * 4)
                local u = shot / 0.7
                local ex, ey, ez = bx + math.cos(i * 2 + k) * 3, cy + math.sin(i * 2 + k) * 3, bz + math.sin(k) * 2
                local function at(v: number): (number, number, number)
                    v = math.max(0, v)
                    return x + (ex - x) * v, y + (ey - y) * v + math.sin(v * math.pi) * 5, z + (ez - z) * v
                end
                local ax, ay, az = at(u)
                local qx, qy, qz = at(u - 0.2)
                streak(ax, ay, az, 0.9, 255, 206, 120, 245, qx, qy, qz)
                fx("glow", ax, ay, az, 2.8, 255, 224, 150, 235, 0.3)
                if shot < 0.3 then
                    fx("glow", x, y, z, 7 * (1 - shot / 0.3), 255, 200, 110, 250, 0.2)
                    fx("smoke", x, y, z, 3 + shot * 8, 190, 206, 206, 190, shot * 2)
                end
            end
        end
        if now(P.FIRES + P.pair(k) * 0.35 + 0.7) then
            H.burst(bx + math.cos(k) * 4, cy + math.sin(k * 2) * 3, bz + 4, 12)
            H.shakes(0.5)
        end
    end
    -- Whoever was aboard goes up, when they are down.
    local e = s - LAST - 1.2
    if e > 0 then
        for i = 0, 39 do
            local u = e - (i % 8) * 0.18
            if u < 0 then continue end
            local a = from + P.FLEET[i % 8 + 1] + math.sin(i * 1.7) * 0.12
            local r = P.IN + 6 + math.sin(i * 2.9) * 7
            local fade = math.clamp(1 - u / 3.6, 0, 1)
            local x, y, z = X + math.sin(a) * r + math.sin(u * 2 + i) * 0.8, SEA + 5 + u * u * 2.6 + u * 3, P.Z + math.cos(a) * r
            fx("glow", x, y, z, 1.6, 170, 244, 236, 235 * fade // 1, 0.3)
            streak(x, y, z, 0.25, 150, 236, 230, 160 * fade, x, y - 3 - u, z)
        end
    end
end
local function looks(px: number, py: number, pz: number, tx: number, ty: number, tz: number, fov: number)
    local dx, dy, dz = tx - px, ty - py, tz - pz
    core.render.camera(LENS, px, py, pz, math.atan2(dx, -dz), math.atan2(dy, math.sqrt(dx * dx + dz * dz)), fov)
    close = true
end
-- Seen from near, in a frame of its own.
local function near(s: number)
    if s < 0 or s > LAST + 4 then
        if drawn < 0.04 then return end
        local px, py, pz = H.aboard(1.0, P.HIGH + 3.5 - 0.3 * drawn, 12.5)
        local tx, ty, tz = H.aboard(0, P.HIGH + 0.98, 10.6)
        looks(px, py, pz, tx, ty, tz, 54 - 8 * drawn)
        return
    end
    if s < 1.7 then
        local q = 0.05 * math.sin(V.clock * 70)
        local px, py, pz = H.aboard(-1.9 + q, P.HIGH + 2.7 + q, 7.4)
        local tx, ty, tz = H.aboard(0.5, P.HIGH + 1.3, 12.5)
        looks(px, py, pz, tx, ty, tz, 60)
        return
    end
    local k = 2
    local a = from + P.FLEET[k]
    local ox, oz = math.sin(a), math.cos(a)
    if s < P.FIRES - 0.7 then
        looks(X + ox * (P.RING + 27) - oz * 17, SEA + 5, P.Z + oz * (P.RING + 27) + ox * 17, X + ox * P.RING, SEA + 7, P.Z + oz * P.RING, 62)
    elseif s < P.TURNS then
        local o = wreck(k, s)
        if o == nil then return end
        looks(X + ox * (P.RING - 13) - oz * 9, SEA + 9, P.Z + oz * (P.RING - 13) + ox * 9, o.x, o.y + 6, o.z, 62)
    elseif s < LAST + 0.9 then
        local b = from + 0.12
        looks(X + math.sin(b) * 66, SEA + 30, P.Z + math.cos(b) * 66, X, SEA + 9, P.Z, 72)
    else
        local o = wreck(k, s)
        if o == nil then return end
        looks(o.x + ox * 9 - oz * 15, SEA + 9, o.z + oz * 9 + ox * 15, o.x + ox * 3, math.max(SEA + 1, o.y + 5.6), o.z + oz * 3, 56)
    end
end
function D.draw(bare: boolean)
    close = false
    if V.i ~= I then return end
    local want = if bare then breath else 0
    drawn += (want - drawn) * 0.08
    local s = since()
    if s >= 0 and s < 1 then drawn = 0 end
    if s < 0 or s > OVER then
        if drawn > 0.01 and V.clock - filling < 0.4 then breathing() end
        if bare then near(-1) end
        return
    end
    if s < 2.4 then
        -- The scream: rings, wide as the sea, from her to it.
        local dx, dz = X - (X + H.ship.x), P.Z - H.ship.z
        local d = math.max(1, math.sqrt(dx * dx + dz * dz))
        dx, dz = dx / d, dz / d
        for k = 0, 11 do
            local far = (s - k * 0.11) * 75
            if far < 1 or far > d then continue end
            local r, a = 1.5 + far * 0.3, 235 * (1 - far / d * 0.7)
            local cx, cy, cz = X + H.ship.x + dx * (11 + far), SEA + 7, H.ship.z + dz * (11 + far)
            for j = 0, 19 do
                local u, v = j / 20 * 2 * math.pi, (j + 1) / 20 * 2 * math.pi
                streak(cx - dz * math.cos(u) * r, cy + math.sin(u) * r, cz + dx * math.cos(u) * r, 0.4 + far * 0.01, 196, 242, 255, a, cx - dz * math.cos(v) * r, cy + math.sin(v) * r, cz + dx * math.cos(v) * r)
            end
        end
        if s < 1.6 then H.shakes(0.55) end
    end
    opens(s)
    fleet(s)
    near(s)
    past = s
end
function D.hud()
    if not close then return end
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    local w, h = 0.60, 0.38
    local x = 1 - (w / 2 + 0.03) * wide
    core.hud.rect(x, 0.42, w + 0.022, h + 0.022, 12, 20, 26, 255)
    core.hud.rect(x, 0.42, w + 0.010, h + 0.010, 150, 226, 236, 255)
    core.hud.camera(LENS, x, 0.42, w, h)
end
return D
