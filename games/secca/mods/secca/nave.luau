--!strict
-- The Morsalto under a player's hands, and what is on their screen. The ship
-- is steered on this machine and told to the server ten times a second
-- (lotta.luau); mare.luau draws it where this says. Their body is meanwhile
-- somewhere below, and the camera hers: behind the ship, turned by the mouse.
local L = require("./layout")
local P = require("./pezzi")
local F = require("./forma")
local missioni = require("./missioni")
local N = {}
-- "viaggio": on the way here (arrivo.luau), which is where one begins; "ponte": waiting on her deck; "nave": at the
-- wheel; "piedi": on its back.
N.mode = "viaggio"
N.white, N.skip = 1.2, false                 -- the screen lit up, as one comes in; a click: enough of the way here
N.x, N.z, N.yaw, N.v, N.roll, N.pitch, N.shake = 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0
N.part = 0
N.clock = 0.0
N.coat = false                                -- the one who looks has the lab coat on
-- mare.luau's, for the camera and for what one runs into.
N.fish = { x = 0.0, y = 0.0, z = 0.0, yaw = 0.0, on = false, does = "", heart = 0.0 }
N.safe, N.near = false, false                 -- a wreck stands between her, or who walks, and the lamp; the chains are in range (lotta.luau, RANGE)
N.comes = false                               -- on its back: the light is about to be on them
-- What is shown, and not played, in the middle of it: "aggancia", the grapples go over (mare.luau draws it); "volo",
-- along its back to the lighthouse, before one runs it. Since when, and on which side of its tail the ship lies.
N.film, N.film_t, N.flank = "", 0.0, 1
N.shadows = false                             -- there are false ones in the mist
N.shore = 0.0                                 -- how far the place is to board it from
local HEARS, QUIET = 0.5, 10.8                -- lotta.luau: what it hears of; the most speed that it does not
local DASH, LONG = 64, 0.6                    -- how fast a dash begins, and how many seconds of it there are
local BACK = -3.5
local dash_t, dash_x, dash_z, dash_side, dashed = 9.0, 0.0, 0.0, 0, 0.0
local eye = 0                                 -- 0: it looks about; 1: it has heard; 2: it sees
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
local stunned = 0.0                          -- how long the guns take to come back after a bite; 0: only reloading

-- For arrivo.luau: a line of somebody's, the name of a place, and the dark the way here ends in.
function N.cries(text: string) cry, cry_t = text, 5 end
function N.names(text: string) title, title_t = text, 4 end
function N.fades() black = 0 end
missioni.hidden = true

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
        dash_t = 9
        N.film = ""
        mode("nave")
    elseif w[1] == "piedi" then mode("piedi")
    elseif w[1] == "fine" then N.part = 0 mode("ponte")
    elseif w[1] == "parte" then
        N.part, seen_on, lie_t, noise, dark, eye, N.shadows = n(2), false, 0, 0, false, 0, false
        if n(3) ~= 0 then N.flank = n(3) end
        if N.part == 2 then N.film, N.film_t = "volo", -0.7 end
    elseif w[1] == "aggancia" then N.film, N.film_t, N.flank = "aggancia", 0, n(3)
    elseif w[1] == "occhio" then eye = n(2)
    elseif w[1] == "spento" then dark = true
    elseif w[1] == "conto" then chains, hearts = { n(3), n(4), n(5) }, n(6)
    elseif w[1] == "nero" then
        black = 0
        if N.mode == "piedi" and N.part == 0 then mode("ponte") end
    elseif w[1] == "dopo" then N.part = 0 mode("piedi")
    elseif w[1] == "arrivo_no" and N.mode == "viaggio" then mode("ponte")
    elseif w[1] == "botta" then
        hit = 1
        N.shake = 1
    elseif w[1] == "cannoni" then loaded, stunned = N.clock + n(2), n(2)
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
    if N.mode == "viaggio" then
        if a == "mouse_left" or a == "key_space" or a == "key_enter" then N.skip = true end
        return
    end
    local key = string.gsub(a, "_up$", "")
    if key == "key_w" or key == "key_s" or key == "key_a" or key == "key_d" then down[key] = key == a end
    if N.film ~= "" then
        if N.film == "volo" and N.film_t > 0.6 and (a == "mouse_left" or a == "key_space" or a == "key_enter") then N.film_t = 99 end
        if a == "mouse_left" or a == "mouse_right" then ev.cancel = true end
        return
    end
    if N.mode == "nave" then
        if a == "key_space" then
            if N.clock < dashed or N.part == 0 then return end
            -- Aside with the wheel, astern with the sails down, ahead otherwise.
            local side = (if down.key_a then 1 else 0) - (if down.key_d then 1 else 0)
            local along = if side ~= 0 then 0.35 elseif down.key_s then -1 else 1
            local s, c = math.sin(N.yaw), math.cos(N.yaw)
            dash_x, dash_z = -s * along - c * side * 0.94, -c * along + s * side * 0.94
            dash_t, dash_side, dashed = 0, side, N.clock + P.dash()
            core.net.send(0, "scatto\t" .. side)
            ev.cancel = true
        elseif a == "mouse_left" then
            if N.fish.does == "pende" then core.net.send(0, "rampini") else
                core.net.send(0, "fuoco")
                if N.clock > loaded then loaded, stunned = N.clock + P.reload(), 0 end
            end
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
    dash_t += dt
    local quick = DASH * math.max(0, 1 - dash_t / LONG) ^ 1.5
    N.x += (-math.sin(N.yaw) * N.v + pushx + dash_x * quick) * dt
    N.z += (-math.cos(N.yaw) * N.v + pushz + dash_z * quick) * dt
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
            if f.does == "pende" then
                -- Dazed, it lets one alongside: she only does not go through it.
                local wide = if ahead > -66 and ahead < 48 then F.side(ahead) + 4 else 0
                if math.abs(aside) < wide then
                    local out = (wide - math.abs(aside)) * (if aside < 0 then -1 else 1)
                    N.x, N.z = N.x + math.cos(f.yaw) * out, N.z - math.sin(f.yaw) * out
                    N.v = math.min(N.v, 5)
                end
            elseif math.sqrt((ahead / 62) ^ 2 + (aside / 27) ^ 2) < 1 then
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
    N.roll += (math.clamp(-turn * N.v * 0.022, -0.16, 0.16) + math.sin(N.clock * 0.7) * 0.02 - dash_side * 0.34 * math.max(0, 1 - dash_t / LONG) - N.roll) * (1 - math.exp(-dt * (if dash_t < LONG then 7 else 2)))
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
        far, -math.deg(cam + lean) + look, tilt, 64 + 9 * math.max(0, 1 - dash_t / LONG))
end
-- The grapples: the ship goes gently to where she lies alongside, seen from outside of her, and from astern.
local function alongside(dt: number)
    local f = N.fish
    local pose = { x = f.x, y = f.y, z = f.z, yaw = f.yaw, pitch = 0 }
    local x, z, yaw = F.board(pose, N.flank)
    local k = 1 - math.exp(-dt * 2.6)
    N.x, N.z, N.v = N.x + (x - N.x) * k, N.z + (z - N.z) * k, 0
    N.yaw += ((yaw - N.yaw + math.pi) % (2 * math.pi) - math.pi) * k
    N.roll += (math.sin(N.clock * 0.7) * 0.02 - (if N.film_t > 1.3 then 0.05 * N.flank * math.exp(-(N.film_t - 1.3) * 2) * math.sin(N.film_t * 9) else 0) - N.roll) * (1 - math.exp(-dt * 6))
    local q = math.clamp(N.film_t / 5.4, 0, 1)
    q = q * q * (3 - 2 * q)
    local tx, _, tz = F.spot(pose, -36 + 3 * q, N.flank * (9 - 4 * q), 0)
    local s = N.shake * N.shake * 0.5
    core.fixed_view(tx, L.SEA + 7 + 5 * q + math.sin(N.clock * 53) * s, tz, 33 - 5 * q, -math.deg(f.yaw - N.flank * (0.5 + 0.55 * q)), 15 - 7 * q, 58)
end
-- Over its back, from the ship at its tail to the lamp on its head: where one is, where to go.
local WAY = {   -- seconds; the eye, and what it looks at: ahead, aside, up
    -- Wide of the old ship's masts.
    { 0, -64, 25, 13, -38, 9, 5 }, { 1.7, -48, 29, 22, -24, 2, 13 }, { 3.5, -16, 28, 33, 10, 0, 23 }, { 5.3, 3, 19, 41, 29, 0, 37 }, { 6.6, 7, 16, 43, 30, 0, 41 },
}
local function flight()
    local t = math.clamp(N.film_t, 0, 6.6)
    local i = 1
    while i < #WAY - 1 and t > WAY[i + 1][1] do i += 1 end
    local p, q = WAY[i], WAY[i + 1]
    local before, after = WAY[math.max(i - 1, 1)], WAY[math.min(i + 2, #WAY)]
    local k = (t - p[1]) / (q[1] - p[1])
    local function at(n: number): number
        local a, b, c, d = before[n], p[n], q[n], after[n]
        return b + 0.5 * k * (c - a + k * (2 * a - 5 * b + 4 * c - d + k * (3 * (b - c) + d - a)))
    end
    local ex, ey, ez = L.on(at(2), at(3) * N.flank, at(4))
    local x, y, z = L.on(at(5), at(6) * N.flank, at(7))
    local dx, dy, dz = x - ex, y - ey, z - ez
    local far = math.sqrt(dx * dx + dy * dy + dz * dz)
    core.fixed_view(x, y, z, far, math.deg(math.atan2(dx, -dz)), math.deg(math.asin(-dy / far)), 62)
end

-- Called by mare.luau at the start of every frame, so that the two never disagree.
function N.frame(): number
    local dt = math.clamp(N.clock - last, 0, 0.1)
    last = N.clock
    if N.film ~= "" then N.film_t += dt end
    if N.film == "aggancia" and N.mode == "nave" then alongside(dt)
    elseif N.mode == "nave" then
        sail(dt)
        camera(dt)
    elseif N.film == "volo" and N.mode == "piedi" then
        core.engine_hud(false)
        if N.film_t < 7 then flight() else
            N.film = ""
            core.fixed_view(0, 0, 0, 0)
            core.engine_hud(true)
            again = 0.05
        end
    elseif N.film ~= "" then N.film = "" end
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
    N.white = math.max(0, N.white - dt * 1.6)
    if N.mode == "viaggio" then core.engine_hud(false) end
    if black >= 0 then
        black += dt
        if black > 1 and N.mode == "viaggio" then
            mode("ponte")
            core.net.send(0, "arrivato")
        end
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
    if N.mode == "viaggio" then
        core.hud.rect(0.5, 0.03, 4, 0.06, 0, 0, 0, 255)
        core.hud.rect(0.5, 0.97, 4, 0.06, 0, 0, 0, 255)
        shadow(0.5, 0.975, "Clic: salta", 0.018, 150, 164, 170, 170)
    end
    if N.film ~= "" then
        core.hud.rect(0.5, 0.03, 4, 0.06, 0, 0, 0, 255)
        core.hud.rect(0.5, 0.97, 4, 0.06, 0, 0, 0, 255)
        if N.film == "volo" then
            shadow(0.5, 0.975, "Clic: salta", 0.018, 150, 164, 170, 170)
            local a = 255 * math.clamp(math.min(N.film_t - 1, 7 - N.film_t) * 2, 0, 1) // 1
            shadow(0.5, 0.84, if N.film_t < 3.4 then "Sei sulla coda. La nave ti aspetta qui." else "Il faro è sulla testa: arrivaci, sali e spegnilo.", 0.032, 255, 232, 196, a)
        end
    end
    -- What there is to do, always there: how far along it is, and what is next.
    local function goal(text: string, far: number?)
        local w = text
        if far then w = text .. string.format("  %d m", math.max(far, 0)) end
        shadow(0.5, 0.082, w, 0.024, 236, 226, 200, 235)
    end
    if N.mode ~= "ponte" and N.part > 0 and N.film == "" then
        if N.part == 1 then
            -- A chain is four links; a broken one goes dark.
            for c = 1, 3 do
                for h = 1, 4 do
                    local left = h > chains[c]
                    core.hud.rect(0.5 + ((c - 2) * 0.13 + (h - 2.5) * 0.026) * wide, 0.05, 0.02, 0.011, if left then 178 else 40, if left then 188 else 44, if left then 198 else 48, if left then 245 else 170)
                end
            end
            if N.fish.does == "pende" then goal("Accosta alla coda del mostro e lancia i rampini", N.shore)
            elseif N.fish.on then goal("Spezza le tre catene del faro") end
        elseif N.part == 3 then
            for i = 1, 5 do
                local x = 0.5 + (i - 3) * 0.045 * wide
                local left = i > hearts
                core.hud.rect(x, 0.05, 0.032, 0.032, 12, 14, 18, 210)
                core.hud.rect(x, 0.05, 0.022, 0.022, if left then 255 else 60, if left then 186 else 44, if left then 60 else 30, 250)
            end
        elseif N.part == 2 and not dark then
            local x, y, z = core.player_pos(1)
            if x and y and z then
                local a = L.BACK.z - z
                local up = y > L.BACK.y + L.TOWER.base + 2.5 and (a - L.TOWER.a) ^ 2 + (x - L.BACK.x) ^ 2 < 64
                local n = if up then 3 elseif a > -11 then 2 else 1
                for i = 1, 3 do
                    core.hud.rect(0.5 + (i - 2) * 0.07 * wide, 0.05, 0.058, 0.012, if i < n then 120 elseif i == n then 255 else 60, if i < n then 206 elseif i == n then 214 else 66, if i < n then 150 elseif i == n then 130 else 72, 240)
                end
                if n == 1 then goal("Raggiungi la vecchia nave, da un riparo all'altro", -11 - a)
                elseif n == 2 then goal("Raggiungi i piedi del faro", L.TOWER.a - 7 - a)
                else goal("Sali in cima e spegni il faro", L.BACK.y + L.TOWER.top - y) end
            end
        end
    end
    if N.mode == "nave" and N.film == "" then
        -- The guns, the sails, the dash, and what it hears.
        local function bar(y: number, q: number, name: string, r: number, g: number, b: number, mark: number?)
            core.hud.rect(0.5, y, 0.262, 0.016, 8, 12, 16, 190)
            core.hud.rect(0.5 - 0.128 * (1 - q) * wide, y, 0.256 * q, 0.009, r, g, b, 245)
            if mark then core.hud.rect(0.5 + 0.256 * (mark - 0.5) * wide, y, 0.004, 0.02, 255, 120, 80, 245) end
            core.hud.text(0.5 - 0.145 * wide, y, name, 0.019, 2, 214, 226, 230, 230)
        end
        local f, hangs = N.fish, N.fish.does == "pende"
        local first = N.part == 1 and not hangs
        local down = stunned > 0 and N.clock < loaded
        if down then bar(0.93, math.clamp(1 - (loaded - N.clock) / stunned, 0, 1), "Cannoni", 255, 120, 80)
        else bar(0.93, math.clamp(1 - (loaded - N.clock) / P.reload(), 0, 1), "Cannoni", 130, 206, 255) end
        bar(0.955, math.clamp(N.v / P.fast(), 0, 1), "Vele", 226, 214, 184, if first then QUIET / P.fast() else nil)
        bar(0.905, math.clamp(1 - (dashed - N.clock) / P.dash(), 0, 1), "Scatto", 190, 240, 200)
        local q = math.clamp(noise / 1.5, 0, 1)
        if not hangs then bar(0.88, q, "Rumore", 120 + 135 * q // 1, 214 - 140 * q // 1, 110, if first then HEARS / 1.5 else nil) end
        if N.part == 3 then bar(0.855, math.clamp(1 - (voiced - N.clock) / P.breath(), 0, 1), "Urlo", 196, 236, 246) end
        local a = 215 + 40 * math.sin(N.clock * 12) // 1
        if first then
            -- What the lamp is about.
            if eye == 2 then shadow(0.5, 0.112, "Ti vede!", 0.024, 255, 120, 80, a)
            elseif eye == 1 then shadow(0.5, 0.112, "Ha sentito qualcosa", 0.024, 255, 206, 110, 250)
            elseif f.on then shadow(0.5, 0.112, "Non sa dove sei", 0.02, 150, 196, 206, 200) end
            if seen > 0.3 then shadow(0.5, 0.845, "Sei nella luce! Scatta via, o va' nel cerchio azzurro", 0.026, 255, 206, 110, 250)
            elseif down then shadow(0.5, 0.845, "Cannoni a terra: al riparo finché non si ricaricano", 0.026, 255, 206, 110, 250)
            elseif noise > HEARS then shadow(0.5, 0.845, "Troppo rumore: il faro ti sente. Ammaina (S)", 0.026, 255, 206, 110, 250)
            elseif N.safe then shadow(0.5, 0.845, if N.near then "Al riparo: due colpi, aspetta che la luce passi, e cambia posto" else "Al riparo, ma il faro è lontano: vagli dietro piano, o chiamalo con un colpo", 0.026, 150, 224, 255, 250) end
        elseif hangs then
            if N.shore < F.NEAR then
                if math.abs(N.v) < 6.5 then shadow(0.5, 0.42, "Clic sinistro: lancia i rampini!", 0.046, 150, 224, 255, a)
                else shadow(0.5, 0.42, "Troppo veloce: ammaina (S)", 0.04, 255, 206, 110, a) end
            elseif N.shore < 45 then shadow(0.5, 0.845, "Piano, adesso: fermati nel cerchio azzurro", 0.026, 150, 224, 255, 250) end
        end
        if N.part == 3 then
            shadow(0.5, 0.982, "W S: vele    A D: timone    Spazio: scatto    clic destro: Vela urla    clic sinistro: fuoco", 0.018, 190, 204, 208, 200)
            -- What to press, when it counts.
            if f.on and f.does == "carica" then
                if f.heart > 0.5 then shadow(0.5, 0.42, "Il cuore! Clic sinistro: fuoco!", 0.046, 255, 176, 80, a)
                elseif N.clock > voiced then shadow(0.5, 0.42, "Clic destro: Vela urla!", 0.046, 150, 224, 255, a)
                else shadow(0.5, 0.42, "Scansati! Spazio, di traverso", 0.04, 255, 206, 110, a) end
            elseif f.on and f.does == "affonda" then shadow(0.5, 0.42, "Affonda, ma colpisce ancora: via dal rosso! Spazio", 0.036, 255, 150, 90, a)
            elseif f.on and f.does == "gira" and noise > 0.8 then shadow(0.5, 0.815, "Ti sente: ammaina le vele (S)", 0.026, 255, 206, 110, 250)
            elseif f.on and f.does == "gira" and N.shadows then shadow(0.5, 0.815, "Una sola è vera. L'urlo di Vela scioglie le ombre", 0.026, 150, 224, 255, 250) end
        elseif N.part == 1 then
            shadow(0.5, 0.982, if hangs then "W S: vele    A D: timone    Spazio: scatto    clic sinistro: rampini" else "W S: vele    A D: timone    Spazio: scatto    clic sinistro: fuoco", 0.018, 190, 204, 208, 200)
        end
    elseif N.mode == "piedi" and N.part == 2 and N.film == "" then
        if shakes > 0 then shadow(0.5, 0.42, "Abbassati! (Ctrl)", 0.05, 255, 120, 90, 250)
        elseif N.safe then shadow(0.5, 0.84, "Al riparo: qui la luce non arriva", 0.026, 150, 224, 255, 250)
        elseif N.comes then shadow(0.5, 0.84, "Arriva la luce! Nel cerchio azzurro, dietro qualcosa", 0.028, 255, 206, 110, 250) end
        local x, y, z = core.player_pos(1)
        if not dark and x and y and z and y > L.BACK.y + L.TOWER.top - 1.5 and (L.BACK.z - z - L.TOWER.a) ^ 2 + (x - L.BACK.x) ^ 2 < 49 then shadow(0.5, 0.36, "Clic: spegni il faro", 0.03, 255, 236, 200, 245) end
    end
    if title_t > 0 and title ~= "" then
        local a = math.clamp(math.min((4 - title_t) * 2, title_t), 0, 1)
        shadow(0.5, 0.28, title, 0.066, 255, 214, 150, 255 * a // 1)
    end
    if cry_t > 0 and cry ~= "" then shadow(0.5, if N.film == "" and N.part > 0 then 0.155 else 0.115, cry, 0.027, 255, 228, 196, 250 * math.min(1, cry_t) // 1) end
    if lie_t > 0 and lie ~= "" then
        local a = math.clamp(math.min((5 - lie_t) * 1.5, lie_t), 0, 1)
        shadow(lie_x + math.sin(N.clock * 1.3) * 0.006, 0.36 + math.sin(N.clock * 0.9) * 0.008, lie, 0.026, 164, 222, 234, 205 * a // 1)
    end
    if N.white > 0.01 then core.hud.rect(0.5, 0.5, 4, 1.2, 222, 255, 248, 255 * math.clamp(N.white, 0, 1) // 1) end
    if black >= 0 then
        local a = if black < 1 then black * 1.2 elseif black < 1.8 then 1 else 2.8 - black
        core.hud.rect(0.5, 0.5, 4, 1.2, 4, 9, 11, 255 * math.clamp(a, 0, 1) // 1)
    end
end)
return N
