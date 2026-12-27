--!strict
-- The player's half of pista.luau: the grapples on the rivals' trikes, their
-- ropes and whom they aim at, the bombs in the air and where they come down,
-- and what is said on the screen to whoever is caught.
local L = require("./layout")
local R = require("./corsa")
local Y = L.G + 1
local fx = core.render.fx
type Hook = { to: number, body: number, state: number, t: number, x: number, y: number, z: number }
local hooks: { [number]: Hook } = {}
type Bomb = { x0: number, y0: number, z0: number, x: number, z: number, t: number, long: number, r: number, n: number }
local bombs: { Bomb } = {}
type Burst = { x: number, z: number, t: number, k: number }
local bursts: { Burst } = {}
local strain, left = 0.0, 0.0
local tow: { [number]: { id: number, t: number } } = {}         -- by whose buggy, 0 this player's: whom it has on its rope
local rammer, at_me, slung = 0, false, -9.0
local gold: { [number]: number } = {}                           -- whose buggy carries the cup, and when it was last said
local clock, last = 0.0, 0.0
-- Off the track: for how long one still may be, how long one has yet to stand, and whether they are stuck.
local out, hold, stuck = 0.0, 0.0, false
core.register_key("wasteland:in_pista", "N", "Gran Premio: torna in pista")
core.event.on("core:input", function(ev)
    if ev.action == "key_wasteland:in_pista" and R.racing() then core.net.send(0, "in_pista") end
end)

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "rampino" then
        local by, state = n(2), n(4)
        if state == 0 then
            hooks[by] = nil
            return
        end
        hooks[by] = { to = n(3), body = n(5), state = state, t = 0, x = 0, y = 0, z = 0 }
        if state == 2 then strain, left = 0, 1 end
    elseif w[1] == "strappo" then strain, left = n(2), n(3)
    elseif w[1] == "bomba" then table.insert(bombs, { x0 = n(2), y0 = n(3), z0 = n(4), x = n(5), z = n(6), t = 0, long = n(7), r = n(8), n = n(9) })
    elseif w[1] == "scoppia" then table.insert(bursts, { x = n(2), z = n(3), t = 0, k = n(4) / 3 })
    elseif w[1] == "traino" then
        if n(2) == 0 then tow[n(3)] = nil else tow[n(3)] = { id = n(2), t = 0 } end
    elseif w[1] == "fuori" then out, hold, stuck = n(2), n(3), n(4) == 1
    elseif w[1] == "fionda" then slung = clock
    elseif w[1] == "sperona" then
        if n(2) ~= rammer then at_me = false end
        rammer = n(2)
        if n(3) == 1 then at_me = true end
    elseif w[1] == "coppa" then gold[n(2)] = clock
    elseif w[1] == "ripresa" then
        -- Taken out of the air.
        for i, b in bombs do
            if b.n == n(2) then
                table.remove(bombs, i)
                break
            end
        end
    elseif w[1] == "pista" then
        table.clear(tow)
        rammer, at_me = 0, false
        table.clear(hooks)
        table.clear(bombs)
    end
end)
core.event.on("core:tick", function(ev) clock += ev.dt end)

-- The back of whoever is grappled, as they are drawn: another trike, this player's buggy or somebody else's.
local function back(h: Hook): (number?, number, number)
    if h.to == 0 then
        local x, y, z = core.body_spot(h.body, 0, 0.75, -1.5)
        return x, y, z
    end
    for _, o in R.trikes() do
        if o.id == h.to then
            local x, _, z = core.mob_pos(o.id)
            if x == nil or z == nil then return nil, 0, 0 end
            local yaw = o.now + o.turn
            return x + math.sin(yaw) * 1.2, Y + 0.8, z + math.cos(yaw) * 1.2
        end
    end
    return nil, 0, 0
end

-- Smaller guns than the buggy's, on the right of the handlebars: ahead, aside and up from the middle of the trike.
local AHEAD, ASIDE, UP, SIZE = 0.5, 0.52, 0.86, 0.72
local function guns()
    for _, o in R.trikes() do
        local x, _, z = core.mob_pos(o.id)
        if x == nil or z == nil then continue end
        local yaw = o.now + o.turn
        local gx, gy, gz = x - math.sin(yaw) * AHEAD + math.cos(yaw) * ASIDE, Y + UP, z - math.cos(yaw) * AHEAD - math.sin(yaw) * ASIDE
        local h = hooks[o.id]
        local turn, pitch = yaw, 0.05
        local loaded = h == nil or h.state == 1
        if h then
            local tx, ty, tz = back(h)
            if tx then
                local dx, dy, dz = tx - gx, ty - gy, tz - gz
                local far = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
                turn, pitch = math.atan2(-dx, -dz), math.atan2(dy, far)
                if h.state == 1 then
                    -- The aim: red, along the ground of the rope to be, and quicker as it is about to go.
                    local q = math.min(1, h.t / 0.9)
                    local a = (0.55 + 0.45 * math.sin(clock * (12 + 30 * q))) * 255
                    local beads = math.clamp(far // 0.9, 3, 26)
                    for j = 1, beads do
                        local k = j / beads
                        fx("glow", gx + dx * k, gy + dy * k, gz + dz * k, 0.14 + 0.12 * q, 255, 60, 40, a * (0.4 + 0.6 * k) // 1, 0.3)
                    end
                    for j = 0, 7 do
                        local r = 1.5 - 0.7 * q
                        local e = j / 8 * 2 * math.pi + clock * 4
                        fx("glow", tx + math.cos(e) * r, ty + 0.2, tz + math.sin(e) * r, 0.3, 255, 60, 40, a // 1, 0.3)
                    end
                else
                    local k = math.min(1, h.t / 0.14)
                    if h.state == 3 and h.t > 0.2 then k = math.max(0, 1 - (h.t - 0.2) / 0.45) end
                    -- Missed: past them, and into the road.
                    local ex, ey, ez = gx + dx * k, gy + dy * k, gz + dz * k
                    if h.state == 3 then
                        if h.t < 0.14 then h.x, h.y, h.z = -dz / far * 2.4, -0.6, dx / far * 2.4 end
                        ex, ey, ez = ex + h.x * k, ey + h.y * k, ez + h.z * k
                    end
                    local quiver = if h.state == 2 then math.sin(clock * 60) * 0.03 * (1 + 3 * strain) else 0
                    R.line("fune_w", gx, gy, gz, ex, ey + quiver, ez, if h.state == 2 then 0.05 else 0.3, 1.5)
                    core.render.model(R.model("arpione"), ex, ey, ez, turn, 1.5, pitch, 0)
                    if h.state == 2 and k >= 1 then
                        fx("sparks", ex, ey, ez, 0.7 + strain * 1.4, 255, 200, 120, 230, (clock * 3) % 1)
                        if strain > 0.35 and h.to == 0 then fx("glow", (gx + ex) / 2, (gy + ey) / 2, (gz + ez) / 2, 0.5 * strain, 255, 240, 190, 220, 0.3) end
                    end
                end
            end
        end
        core.render.model(R.model("torretta"), gx, gy, gz, turn, SIZE)
        core.render.model(R.model("torretta_culla"), gx, gy + 0.26 * SIZE, gz, turn, SIZE, pitch, 0)
        if loaded then core.render.model(R.model("arpione"), gx, gy + 0.34 * SIZE, gz, turn, SIZE, pitch, 0) end
    end
end

local function draw()
    local dt = math.clamp(clock - last, 0, 0.1)
    last = clock
    for _, h in hooks do h.t += dt end
    guns()
    -- The player's own rope, or another's: from the gun on the roof to who is pulling.
    for by, w in tow do
        w.t += dt
        for _, o in R.trikes() do
            if o.id ~= w.id then continue end
            local tx, _, tz = core.mob_pos(o.id)
            if tx == nil or tz == nil or w.t < 0.12 then continue end
            local yaw = o.now + o.turn
            tx, tz = tx + math.sin(yaw) * 1.1, tz + math.cos(yaw) * 1.1
            local x, y, z = R.mouth(by, tx, Y + 0.8, tz)
            if x then
                R.line("fune_w", x, y, z, tx, Y + 0.8 + math.sin(clock * 60) * 0.03, tz, 0.05, 1.5)
                fx("sparks", tx, Y + 0.8, tz, 0.8, 255, 210, 130, 230, (clock * 3) % 1)
            end
        end
    end
    if clock - slung < 1.1 then
        local k = clock - slung
        for j = 0, 9 do
            local side = if j % 2 == 0 then -1 else 1
            local x, y, z = core.body_spot(0, side * (0.7 + j % 3 * 0.4), 0.4 + j % 4 * 0.35, -1.6 - (clock * 14 + j * 0.9) % 5)
            if x then fx("glow", x, y, z, 0.5 * (1.1 - k), 130, 214, 255, 235 * (1.1 - k) // 1.1, 0.3) end
        end
    end
    -- He who is about to ram: red all along his bars.
    for _, o in R.trikes() do
        if o.id ~= rammer then continue end
        local x, _, z = core.mob_pos(o.id)
        if x == nil or z == nil then continue end
        local s, c = math.sin(o.now + o.turn), math.cos(o.now + o.turn)
        for j = -3, 3 do fx("glow", x - s * 2.4 + c * j * 0.2, Y + 0.5, z - c * 2.4 - s * j * 0.2, 0.4 + 0.12 * math.sin(clock * 30 + j), 255, 60, 36, 240, 0.3) end
    end
    for by, last_ in gold do
        if clock - last_ > 3 then continue end
        local x, y, z = core.body_spot(by, 0, 1.02, -1.0)
        local x2, _, z2 = core.body_spot(by, 0, 1.02, 0)
        if x and x2 then
            core.render.model(R.model("coppa_3"), x, y, z, math.atan2(x - x2, z - z2), 0.8)
            if clock % 2.4 < 0.5 then fx("glow", x, y + 0.55, z, 0.5 * math.sin(clock % 2.4 / 0.5 * math.pi), 255, 236, 160, 220, 0.3) end
        end
    end
    for i = #bombs, 1, -1 do
        local b = bombs[i]
        b.t += dt
        local q = b.t / b.long
        if q >= 1.05 then
            table.remove(bombs, i)
            continue
        end
        q = math.min(q, 1)
        local x, z = b.x0 + (b.x - b.x0) * q, b.z0 + (b.z - b.z0) * q
        local y = b.y0 + (Y + 0.2 - b.y0) * q + math.sin(q * math.pi) * 5
        core.render.model(R.model("bomba_held"), x, y, z, b.t * 5, 1.5, b.t * 9, 0)
        fx("glow", x, y + 0.2, z, 0.75 + 0.2 * math.sin(clock * 40), 255, 170, 70, 255, 0.3)
        for j = 1, 5 do
            local k = math.max(0, q - j * 0.025)
            fx("smoke", b.x0 + (b.x - b.x0) * k, b.y0 + (Y + 0.2 - b.y0) * k + math.sin(k * math.pi) * 5, b.z0 + (b.z - b.z0) * k, 0.25 + j * 0.09, 60, 50, 46, 170 - j * 26, 0.4)
        end
        -- Where it comes down: the red ring, and how long there is, filling it.
        core.render.model(R.model("zona_tonda"), b.x, Y + 0.05, b.z, 0, b.r, 0, 0, 0, 0.7 + 0.3 * math.sin(clock * 20))
        core.render.model(R.model("zona_piena"), b.x, Y + 0.065, b.z, 0, b.r * math.max(0.05, q), 0, 0, 0, 0.7)
    end
    for i = #bursts, 1, -1 do
        local b = bursts[i]
        b.t += dt
        local t, k = b.t / 1.1, b.k
        if t >= 1 then
            table.remove(bursts, i)
            continue
        end
        if t < 0.35 then
            for j = 0, 8 do
                local o = j * 2.4
                local r = 1.9 * k * math.sqrt(j / 9) * (0.5 + t * 2)
                fx("glow", b.x + math.cos(o) * r, Y + 0.5 + t * 3 + j % 3 * 0.4, b.z + math.sin(o) * r, 2.1 * k * (1 - t * 2), 255, 190 - j * 12, 80, 250 * (1 - t * 2.6) // 1, 0.3)
            end
        end
        fx("ring", b.x, Y + 0.15, b.z, 3.4 * k, 255, 200, 130, 230, t)
        fx("sparks", b.x, Y + 0.8, b.z, 3 * k, 255, 200, 110, 255, t)
        for j = 0, 9 do
            local o = j * 0.63
            fx("smoke", b.x + math.cos(o) * (0.8 + t * 2.2) * k, Y + 0.5 + t * (1.4 + j % 3), b.z + math.sin(o) * (0.8 + t * 2.2) * k, (1.1 + t * 1.8) * k, 58, 48, 44, 215 * (1 - t) // 1, 0.4)
        end
    end
end
core.render.pass("wasteland:pubblico", 73, draw)

core.hud.pass("wasteland:pubblico", 91, function()
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    local function shadow(y: number, text: string, size: number, r: number, g: number, b: number, a: number)
        core.hud.text(0.5 + 0.0015 * wide, y + 0.002, text, size, 1, 0, 0, 0, a * 0.7 // 1)
        core.hud.text(0.5, y, text, size, 1, r, g, b, a)
    end
    if hold > 0 then shadow(0.42, `Fermo: {string.format("%.1f", hold)}`, 0.045, 255, 214, 120, 250)
    elseif out > 0 then
        shadow(0.4, "Fuori pista!", 0.045, 255, 110, 84, 250)
        shadow(0.455, `Rientra: {string.format("%.1f", out)}`, 0.03, 255, 226, 190, 250)
    end
    if hold <= 0 and (out > 0 or stuck or R.racing() and R.racing_for() < 7) then shadow(if out > 0 or stuck then 0.505 else 0.135, "{key:wasteland:in_pista}: torna in pista", 0.022, 255, 236, 200, 225) end
    if at_me and rammer ~= 0 then shadow(0.57, "Ti sperona: spostati!", 0.03, 255, 110, 84, 190 + 65 * math.sin(clock * 24) // 1) end
    if clock - slung < 1 then shadow(0.5, "Fionda!", 0.05, 150, 222, 255, 255 * (1 - (clock - slung)) // 1) end
    for _, h in hooks do
        if h.to ~= 0 or h.body ~= 0 then continue end
        if h.state == 1 then shadow(0.62, "Ti prendono di mira: scarta!", 0.032, 255, 110, 84, 190 + 65 * math.sin(clock * 24) // 1)
        elseif h.state == 2 then
            shadow(0.605, "Agganciato! Sterza di scatto o dai il nitro", 0.026, 255, 236, 200, 245)
            -- The time there is left, thin; and the rope, that snaps when it is full.
            core.hud.rect(0.5, 0.651, 0.34 * wide * 1.6, 0.024, 20, 14, 10, 210)
            core.hud.rect(0.5, 0.651, 0.332 * strain * wide * 1.6, 0.016, 255, 214 - 120 * strain // 1, 80, 250)
            core.hud.rect(0.5, 0.672, 0.34 * left * wide * 1.6, 0.005, 235, 70, 50, 240)
        end
    end
end)
return nil
