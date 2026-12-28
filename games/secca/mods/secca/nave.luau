--!strict
-- The Morsalto under a player's hands, and what is on their screen. The ship
-- is steered on this machine and told to the server ten times a second
-- (lotta.luau); mare.luau draws it where this says. Their body is meanwhile
-- somewhere below, and the camera hers: behind the ship, turned by the mouse.
local L = require("./layout")
local P = require("./pezzi")
local missioni = require("./missioni")
local N = {}
N.mode = "ponte"                             -- "ponte": waiting on her deck; "nave": at the wheel; "piedi": on its back
N.x, N.z, N.yaw, N.v, N.roll, N.pitch, N.shake = 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0
N.part = 0
N.clock = 0.0
N.coat = false                                -- the one who looks has the lab coat on
-- mare.luau's, for the camera and for what one runs into.
N.fish = { x = 0.0, y = 0.0, z = 0.0, yaw = 0.0, on = false, does = "" }
local BACK = -3.5
local want, turn = 0.0, 0.0
local down: { [string]: boolean } = {}
local pushx, pushz = 0.0, 0.0
local look, tilt, far = 0.0, 17.0, 41.0      -- the camera's turn from the ship's own, its height in degrees, how far
local calm = 0.0                             -- seconds since the mouse last turned it
local cam, lean = 0.0, 0.0
local last, told = 0.0, 0.0
local black, hit, seen, seen_on = -1.0, 0.0, 0.0, false
local title, title_t, cry, cry_t, lie, lie_t, lie_x = "", 0.0, "", 0.0, "", 0.0, 0.5
local chains, hearts = { 0, 0, 0 }, 0
local dark = false                           -- the lighthouse has been put out
local loaded, voiced, noise, shakes = 0.0, 0.0, 0.0, 0.0

local again = 0.0                            -- till the view is asked for once more: leaving the ship's camera can undo it
local function mode(to: string)
    if N.mode == to then return end
    N.mode = to
    missioni.hidden = to ~= "ponte"
    if to == "nave" then
        core.view(0)
        core.view_mouse(true)
        core.engine_hud(false)
    else
        core.view_mouse(false)
        core.fixed_view(0, 0, 0, 0)
        core.engine_hud(true)
        core.view(if to == "piedi" then 5 else 0)
        again = 0.4
    end
end

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    if w[1] == "posa" then
        N.x, N.z, N.yaw, N.v, want, turn, look, tilt, calm = n(2), n(3), n(4), 0, 0, 0, 0, 17, 9
        cam = N.yaw
        pushx, pushz = 0, 0
        mode("nave")
    elseif w[1] == "piedi" then mode("piedi")
    elseif w[1] == "fine" then N.part = 0 mode("ponte")
    elseif w[1] == "parte" then N.part, seen_on, lie_t, noise, dark = n(2), false, 0, 0, false
    elseif w[1] == "spento" then dark = true
    elseif w[1] == "conto" then chains, hearts = { n(3), n(4), n(5) }, n(6)
    elseif w[1] == "nero" then
        black = 0
        if N.mode == "piedi" and N.part == 0 then mode("ponte") end
    elseif w[1] == "dopo" then N.part = 0 mode("piedi")
    elseif w[1] == "botta" then
        hit = 1
        N.shake = 1
    elseif w[1] == "vista" then seen_on = w[2] == "1"
    elseif w[1] == "rumore" then noise = n(2)
    elseif w[1] == "scossa" then
        shakes = n(2)
        N.shake = math.max(N.shake, if shakes > 0 then 0.3 else 1.2)
    elseif w[1] == "spinta" then
        pushx, pushz = n(2), n(3)
        N.shake = 1.3
    elseif w[1] == "titolo" then title, title_t = w[2], 4
    elseif w[1] == "grida" then cry, cry_t = w[2], 6.5
    elseif w[1] == "voce" then
        lie, lie_t, lie_x = w[2], 5, 0.3 + math.random() * 0.4
    elseif w[1] == "camice" then
        N.coat = true
        core.view(4)
    end
end)
core.event.on("core:input", function(ev)
    local a = ev.action :: string
    local key = string.gsub(a, "_up$", "")
    if key == "key_w" or key == "key_s" or key == "key_a" or key == "key_d" then down[key] = key == a end
    if N.mode == "nave" then
        if a == "mouse_left" then
            core.net.send(0, "fuoco")
            if N.clock > loaded then loaded = N.clock + P.reload() end
            ev.cancel = true
        elseif a == "mouse_right" then
            if N.part == 3 then
                core.net.send(0, "urlo")
                if N.clock > voiced then voiced = N.clock + P.breath() end
            end
            ev.cancel = true
        end
    elseif N.mode == "piedi" and N.part == 2 and (a == "mouse_left" or a == "mouse_right") then core.net.send(0, "spegni") end
end)

local function sail(dt: number)
    -- W and S are the sails: how much is up stays, till it is changed.
    if down.key_w then want = math.min(P.fast(), want + 9 * dt) elseif down.key_s then want = math.max(BACK, want - 11 * dt)
    elseif want < 0 then want = math.min(0, want + 6 * dt) end
    N.v += math.clamp(want - N.v, -5.5 * dt * P.push(), 4.2 * dt * P.push())
    local wheel = (if down.key_a then 1 else 0) - (if down.key_d then 1 else 0)
    turn += (wheel * P.push() * (0.34 + 0.34 * math.min(1, math.abs(N.v) / 8)) - turn) * (1 - math.exp(-dt * 2.6))
    N.yaw += turn * dt
    N.x += (-math.sin(N.yaw) * N.v + pushx) * dt
    N.z += (-math.cos(N.yaw) * N.v + pushz) * dt
    local k = math.exp(-dt * 2.2)
    pushx, pushz = pushx * k, pushz * k
    -- What stops her: the wrecks, the edge, the Lantern.
    if N.part == 1 then
        for _, o in L.WRECKS do
            local dx, dz = N.x - o.x, N.z - o.z
            local d = math.sqrt(dx * dx + dz * dz)
            if d < 12.5 and d > 0.01 then
                N.x, N.z = o.x + dx / d * 12.5, o.z + dz / d * 12.5
                if N.v > 5 then N.shake = 0.5 end
                N.v = math.min(N.v, 4)
            end
        end
        local f = N.fish
        if f.on then
            local dx, dz = N.x - f.x, N.z - f.z
            local ahead, aside = -(dx * math.sin(f.yaw) + dz * math.cos(f.yaw)), dx * math.cos(f.yaw) - dz * math.sin(f.yaw)
            local q = math.sqrt((ahead / 62) ^ 2 + (aside / 27) ^ 2)
            if q < 1 then
                local d = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
                pushx, pushz = dx / d * 16, dz / d * 16
            end
        end
    end
    local r = math.sqrt(N.x * N.x + N.z * N.z)
    if r > L.ARENA then
        N.x, N.z = N.x / r * L.ARENA, N.z / r * L.ARENA
        N.v = math.min(N.v, 5)
    end
    N.roll += (math.clamp(-turn * N.v * 0.022, -0.16, 0.16) + math.sin(N.clock * 0.7) * 0.02 - N.roll) * (1 - math.exp(-dt * 2))
    N.pitch = math.sin(N.clock * 0.55 + 1) * 0.018 + math.clamp((want - N.v) * 0.004, -0.03, 0.03)
    told -= dt
    if told <= 0 then
        told = 0.1
        core.net.send(0, string.format("nave\t%.2f\t%.2f\t%.3f\t%.2f", N.x, N.z, N.yaw, N.v))
    end
end
local function camera(dt: number)
    local mx, my = core.view_mouse(true)
    if mx and (math.abs(mx) > 0.01 or math.abs(my) > 0.01) then
        look = (look + mx + 180) % 360 - 180
        tilt = math.clamp(tilt + my * 0.8, 3, 48)
        calm = 0
    end
    calm += dt
    -- Left alone it goes back behind her.
    if calm > 4 and math.abs(N.v) > 2 then look *= math.exp(-dt * 0.8) end
    cam += ((N.yaw - cam + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-dt * 3))
    -- And a little towards the Lantern, wherever one sails: in the dark, only when it comes.
    local f, to = N.fish, 0.0
    if f.on and (N.part == 1 or f.does == "carica" or f.does == "muore") then
        local off = (math.atan2(-(f.x - N.x), -(f.z - N.z)) - N.yaw + math.pi) % (2 * math.pi) - math.pi
        to = if N.part == 3 then off * 0.85 else math.clamp(off * 0.55, -1.15, 1.15) * math.clamp((2.6 - math.abs(off)) * 3, 0, 1)
    end
    lean += (to - lean) * (1 - math.exp(-dt * (if N.part == 3 then 2.6 else 1.6)))
    local s = N.shake * N.shake * 0.8
    core.fixed_view(N.x - math.sin(N.yaw) * 5 + math.sin(N.clock * 61) * s, L.SEA + 14.5 + math.sin(N.clock * 53) * s, N.z - math.cos(N.yaw) * 5 + math.sin(N.clock * 47) * s,
        far, -math.deg(cam + lean) + look, tilt, 64)
end

-- Called by mare.luau at the start of every frame, so that the two never disagree.
function N.frame(): number
    local dt = math.clamp(N.clock - last, 0, 0.1)
    last = N.clock
    if N.mode == "nave" then
        sail(dt)
        camera(dt)
    end
    return dt
end
core.event.on("core:tick", function(ev)
    local dt = ev.dt
    N.clock += dt
    if again > 0 then
        again -= dt
        if again <= 0 and N.mode ~= "nave" then core.view(if N.mode == "piedi" then (if N.coat then 4 else 5) else 0) end
    end
    title_t -= dt
    cry_t -= dt
    lie_t -= dt
    shakes = math.max(0, shakes - dt)
    hit = math.max(0, hit - dt * 1.8)
    N.shake = math.max(0, N.shake - dt * 1.3)
    seen += ((if seen_on then 1 else 0) - seen) * (1 - math.exp(-dt * 5))
    if black >= 0 then
        black += dt
        if black > 2.8 then black = -1 end
    end
end)

core.hud.pass("secca:nave", 90, function()
    local wide = 1 / math.max(core.hud.aspect(), 0.1)
    local function shadow(x: number, y: number, text: string, size: number, r: number, g: number, b: number, a: number)
        core.hud.text(x + 0.0015 * wide, y + 0.002, text, size, 1, 0, 0, 0, a * 0.75 // 1)
        core.hud.text(x, y, text, size, 1, r, g, b, a)
    end
    if hit > 0 then core.hud.rect(0.5, 0.5, 4, 1.2, 190, 36, 20, 100 * hit // 1) end
    -- In the light: the picture's rim goes gold.
    if seen > 0.02 then
        for i = 0, 5 do
            local a = 46 * seen * (1 - i / 6) * (0.8 + 0.2 * math.sin(N.clock * 9)) // 1
            local d = 0.012 + i * 0.024
            core.hud.rect(0.5, d, 4, 0.026, 255, 196, 90, a)
            core.hud.rect(0.5, 1 - d, 4, 0.026, 255, 196, 90, a)
        end
    end
    if N.mode ~= "ponte" and N.part > 0 then
        local n, on = 3, 0
        if N.part == 1 then
            -- A chain is four links; a broken one goes dark.
            for c = 1, 3 do
                for h = 1, 4 do
                    local left = h > chains[c]
                    core.hud.rect(0.5 + ((c - 2) * 0.13 + (h - 2.5) * 0.026) * wide, 0.05, 0.02, 0.011, if left then 178 else 40, if left then 188 else 44, if left then 198 else 48, if left then 245 else 170)
                end
            end
        elseif N.part == 3 then
            n, on = 5, hearts
            for i = 1, n do
                local x = 0.5 + (i - 3) * 0.045 * wide
                core.hud.rect(x, 0.05, 0.032, 0.032, 12, 14, 18, 210)
                core.hud.rect(x, 0.05, 0.022, 0.022, if i <= on then 60 else 255, if i <= on then 44 else 186, if i <= on then 30 else 60, 250)
            end
        end
    end
    if N.mode == "nave" then
        -- The guns, the sails, and what it hears.
        local function bar(y: number, q: number, name: string, r: number, g: number, b: number)
            core.hud.rect(0.5, y, 0.262, 0.016, 8, 12, 16, 190)
            core.hud.rect(0.5 - 0.128 * (1 - q) * wide, y, 0.256 * q, 0.009, r, g, b, 245)
            core.hud.text(0.5 - 0.145 * wide, y, name, 0.019, 2, 214, 226, 230, 230)
        end
        bar(0.93, math.clamp(1 - (loaded - N.clock) / P.reload(), 0, 1), "Cannoni", 130, 206, 255)
        bar(0.955, math.clamp(N.v / P.fast(), 0, 1), "Vele", 226, 214, 184)
        if N.part == 3 then
            bar(0.905, math.clamp(1 - (voiced - N.clock) / P.breath(), 0, 1), "Urlo", 196, 236, 246)
            local q = math.clamp(noise / 1.5, 0, 1)
            bar(0.88, q, "Rumore", 120 + 135 * q // 1, 214 - 140 * q // 1, 110)
        end
        if N.part == 1 and N.clock > 0 then
            shadow(0.5, 0.982, "W S: vele    A D: timone    clic sinistro: fuoco", 0.018, 190, 204, 208, 200)
        elseif N.part == 3 then
            shadow(0.5, 0.982, "W S: vele    A D: timone    clic destro: Vela urla    clic sinistro: fuoco", 0.018, 190, 204, 208, 200)
        end
    elseif N.mode == "piedi" and N.part == 2 then
        if shakes > 0 then shadow(0.5, 0.42, "Abbassati! (Ctrl)", 0.05, 255, 120, 90, 250) end
        local x, y, z = core.player_pos(1)
        if not dark and x and y and z and y > L.BACK.y + L.TOWER.top - 1.5 and (L.BACK.z - z - L.TOWER.a) ^ 2 + (x - L.BACK.x) ^ 2 < 49 then shadow(0.5, 0.36, "Clic: spegni il faro", 0.03, 255, 236, 200, 245) end
    end
    if title_t > 0 and title ~= "" then
        local a = math.clamp(math.min((4 - title_t) * 2, title_t), 0, 1)
        shadow(0.5, 0.28, title, 0.066, 255, 214, 150, 255 * a // 1)
    end
    if cry_t > 0 and cry ~= "" then shadow(0.5, 0.115, cry, 0.027, 255, 228, 196, 250 * math.min(1, cry_t) // 1) end
    if lie_t > 0 and lie ~= "" then
        local a = math.clamp(math.min((5 - lie_t) * 1.5, lie_t), 0, 1)
        shadow(lie_x + math.sin(N.clock * 1.3) * 0.006, 0.36 + math.sin(N.clock * 0.9) * 0.008, lie, 0.026, 164, 222, 234, 205 * a // 1)
    end
    if black >= 0 then
        local a = if black < 1 then black * 1.2 elseif black < 1.8 then 1 else 2.8 - black
        core.hud.rect(0.5, 0.5, 4, 1.2, 4, 9, 11, 255 * math.clamp(a, 0, 1) // 1)
    end
end)
return N
