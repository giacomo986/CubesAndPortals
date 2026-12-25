--!strict
-- The church turned over: the one scene of the Celebrante's that is directed.
-- He gets his hands into the floor and pulls; the lens goes round with the
-- whole nave until the pavement is on top; whoever stands on it hangs there a
-- moment, and then they fall, on the vault, and he after them.
--
-- When what happens is in T, which celebrante.luau keeps to (it moves who is
-- there, and the vaults are another place: layout.luau, VOLTA) and a player's
-- machine draws by. regia.luau asks `frame` for the lens while it lasts.
local L = require("./layout")
local M = {}
-- Seconds: he pulls it up; it begins to turn, it is over; they fall; the lens is let go once they are down that long.
M.T = { rips = 1.85, turns = 2.2, over = 4.05, falls = 4.55, free = 1.9 }
-- Tried again, one has seen him do it: from here.
M.AGAIN = 1.5
M.LENGTH = 12.0                                  -- at most
M.MARK = { him = 1637.5, them = 1625.5, high = 59.0, z = 1741.5, his = 1761.5 }     -- where each stands for it; and under what was the floor
local T, MARK = M.T, M.MARK

M.on = false
local t, down = 0.0, -1.0                        -- how long it has been; and since they are down
local him = 0
type Bit = { model: string, x: number, y: number, z: number, vx: number, vy: number, vz: number, turn: number, size: number, late: number }
local bits: { Bit } = {}
local dust: { { number } } = {}
local fell = false                               -- they are on the other side already
local flash = 9.0
local turned = 0.0                               -- degrees, as the lens is now

local function lot(i: number): number
    local v = math.sin(i * 91.7 + 3.1) * 43758.5453
    return v - math.floor(v)
end
local function smooth(a: number, b: number, v: number): number
    local u = math.clamp((v - a) / (b - a), 0, 1)
    return u * u * (3 - 2 * u)
end
local function lays()
    bits, dust = {}, {}
    for i = 1, 84 do
        table.insert(bits, {
            model = ({ "scheggia", "cero", "foglio", "scheggia", "cero", "leggio", "scheggia" })[i % 7 + 1],
            x = L.NAVE.x + (lot(i) - 0.5) * 22, y = L.NAVE.y + 0.1, z = MARK.them - 5 + lot(i + 100) * 32, vx = 0, vy = 0, vz = 0,
            turn = lot(i + 200) * 6, size = if i % 7 == 5 then 1.3 elseif i % 7 == 2 then 2 else 1.6 + 2.6 * lot(i + 300), late = lot(i + 400) * 0.7,
        })
    end
end

function M.shows(pass: string)
    core.event.on("core:net_message", function(ev)
        local w = string.split(ev.text :: string, "\t")
        if w[1] ~= "rovescio" then return end
        if w[2] == "comincia" then
            M.on, t, him, down, fell, turned = true, tonumber(w[3]) or 0, tonumber(w[4]) or 0, -1, false, 0
            lays()
        elseif w[2] == "atterra" then
            if M.on then down = 0 end
            flash = 0
        elseif w[2] == "lui" then him = tonumber(w[3]) or 0
        elseif w[2] == "fine" then M.stops() end
    end)
    core.event.on("core:tick", function(ev)
        flash += ev.dt
        if not M.on then return end
        t += ev.dt
        if down >= 0 then down += ev.dt end
        if t > M.LENGTH or down > T.free then M.stops() end
    end)
    local fx = core.render.fx
    local ids: { [string]: number } = {}
    local last = 0.0
    core.render.pass(pass, 78, function()
        if flash < 0.8 then
            -- The blow, where they come down: the dust of it runs off along the vault.
            local x, _, z = core.player_pos(1)
            if x and z then
                local q, y = flash / 0.8, L.VOLTA.y
                for k = 0, 2 do if q > k * 0.1 then fx("ring", x, y + 0.12 + k * 0.3, z, 12 - k * 2, 255, 220, 180, 255 * (1 - q) // 1, math.min(1, q - k * 0.1)) end end
                for k = 0, 19 do
                    local a = k * 0.314
                    fx("smoke", x + math.cos(a) * (1.4 + 8 * q), y + 0.4 + q, z + math.sin(a) * (1.4 + 8 * q), 1.4 + 2 * q, 120, 104, 118, 190 * (1 - q) // 1, q)
                end
            end
        end
        if not M.on then
            last = 0
            return
        end
        local dt = math.clamp(t - last, 0, 0.05)
        last = t
        -- What is loose goes where down is now: along the floor first, up the wall, and off it.
        local a = math.rad(if fell then 0 else turned)
        local gx, gy = math.sin(a) * 24, -math.cos(a) * 24
        local N = L.NAVE
        for i, b in bits do
            if t < T.rips - 0.4 + b.late * 0.5 then continue end
            if (ids[b.model] or 0) == 0 then ids[b.model] = core.model_id("cimitero:" .. b.model) end
            b.vx += gx * dt
            b.vy += gy * dt
            if not fell and t > T.rips and t - dt <= T.rips then b.vy += 3 + 4 * b.late end
            local slides = math.exp(-dt * 0.5)
            b.vx *= slides
            b.x += b.vx * dt
            b.y += b.vy * dt
            b.z += b.vz * dt
            if not fell then
                if b.x > N.x + 12.4 then b.x, b.vx = N.x + 12.4, -b.vx * 0.25 elseif b.x < N.x - 12.4 then b.x, b.vx = N.x - 12.4, -b.vx * 0.25 end
                if b.y < N.y + 0.05 then b.y, b.vy, b.vx = N.y + 0.05, math.max(0, -b.vy * 0.3), b.vx * (1 - math.min(1, dt * 3)) end
            elseif b.y < L.VOLTA.y + 0.1 then
                b.y, b.vy, b.vx = L.VOLTA.y + 0.1, -b.vy * 0.22, b.vx * 0.5
            end
            local v = math.sqrt(b.vx * b.vx + b.vy * b.vy)
            b.turn += dt * math.min(v, 9)
            core.render.model(ids[b.model], b.x, b.y, b.z, b.turn * 0.4 + i, b.size, b.turn, b.turn * 0.6)
            if b.model == "cero" then fx("glow", b.x, b.y + 0.3, b.z, 0.5, 255, 176, 90, 200, 0.3) end
        end
        -- The seams of the pavement, alight, out from under his hands as he pulls.
        local x, y, z = core.mob_pos(him)
        if not fell and x and y and z and t > 0.55 then
            local k = smooth(0.55, T.rips, t)
            for i = 0, 13 do
                local o, r = i / 14 * 6.283 + lot(i) * 0.4, (5 + 9 * lot(i + 30)) * k
                local mx, mz = x + math.cos(o + 0.25) * r * 0.5, z + math.sin(o + 0.25) * r * 0.5
                fx("bolt", x, N.y + 0.12, z, 0.34, 255, 140, 60, 235, 0, mx, N.y + 0.12, mz)
                fx("bolt", mx, N.y + 0.12, mz, 0.26, 255, 120, 60, 220, 0, x + math.cos(o) * r, N.y + 0.12, z + math.sin(o) * r)
                if i % 2 == 0 then fx("smoke", mx, N.y + 0.5 + (t * 2 + lot(i)) % 1.5, mz, 0.9, 110, 92, 100, 120, 0.4) end
            end
            fx("glow", x, y + 0.6, z, 3 + 2 * k, 255, 120, 50, (150 * k) // 1, 0.2)
            if t > T.rips and t < T.rips + 0.9 then
                local q = (t - T.rips) / 0.9
                for m = 0, 2 do if q > m * 0.14 then fx("ring", x, N.y + 0.2 + m * 1.4, z, 30, 255, 170, 90, 255 * (1 - q) // 1, math.min(1, q - m * 0.14)) end end
                fx("glow", x, N.y + 4, z, 14 * (1 - q), 255, 200, 140, 230 * (1 - q) // 1, 0.1)
            end
        end
        if fell and down < 0 then
            -- Air, going up past them.
            local px, py, pz = core.player_pos(1)
            if px and py and pz then
                for i = 0, 23 do
                    local o, r = lot(i) * 6.283, 1.6 + 5 * lot(i + 9)
                    local up = (t * 30 + lot(i + 19) * 16) % 16 - 7
                    fx("streak", px + math.cos(o) * r, py + up, pz + math.sin(o) * r, 0.05, 230, 214, 255, 110, 0.3, px + math.cos(o) * r, py + up + 2.4, pz + math.sin(o) * r)
                end
            end
        end
    end)
    core.hud.pass(pass .. "_bande", 63, function()
        if flash < 0.35 then core.hud.rect(0.5, 0.5, 4, 1.2, 255, 236, 214, 200 * (1 - flash / 0.35) // 1) end
        if not M.on then return end
        local k = math.min(1, t * 3) * (if down > 0 then math.clamp((T.free - down) * 3, 0, 1) else 1)
        core.hud.rect(0.5, 0.05 * k, 4, 0.10 * k, 0, 0, 0, 255)
        core.hud.rect(0.5, 1 - 0.05 * k, 4, 0.10 * k, 0, 0, 0, 255)
        -- The pavement gives way under their feet.
        local gone = math.abs(t - T.falls)
        if gone < 0.16 and down < 0 then core.hud.rect(0.5, 0.5, 4, 1.2, 255, 226, 200, 235 * (1 - gone / 0.16) // 1) end
    end)
end

function M.stops()
    if not M.on then return end
    M.on = false
    turned = 0
    core.view_roll(0)
    core.body_turn(0, 0)
    core.walk(0, 0, 0)
end

-- The lens, while it lasts, for whoever is at x, y, z. True when it has seen to it; and the way it looks as it lets go.
M.leaves = { yaw = 180.0, pitch = 12.0, dist = 9.0 }
function M.frame(x: number, y: number, z: number): boolean
    if not M.on then return false end
    core.walk(0, 1, 0)                          -- held: nobody walks about in the middle of it
    core.view_cut()
    if L.upside(z) and not fell then
        fell = true
        for i, b in bits do
            -- And with them, out of what was the floor.
            b.x, b.y, b.z, b.vx, b.vy = L.VOLTA.x + (lot(i + 7) - 0.5) * 22, MARK.high + 1 - lot(i + 8) * 3, MARK.z - 6 + lot(i + 9) * 30, 0, -3 * lot(i)
        end
    end
    local hard = if t < T.rips then 0.6 * smooth(0.5, T.rips, t) else if t < T.over then 1.3 else 0.25
    if down >= 0 then hard = 2.4 * math.exp(-down * 4) end
    local jx, jy = math.sin(t * 71) * hard, math.sin(t * 93) * hard
    if not fell then
        if t < T.rips + 0.12 then
            -- He, from the floor, nearer and nearer.
            local hx, hy, hz = core.mob_pos(him)
            local k = smooth(0, T.rips, t)
            if hx and hy and hz then
                core.view_roll(jx * 0.4)
                core.fixed_view(hx, L.NAVE.y + 2.7 + 0.7 * (1 - k), hz, 9.5 - 3.4 * k, 180 + 34 - 16 * k + jx * 0.4, -3 + jy * 0.4, 52, 0)
                return true
            end
        end
        -- The nave from behind them, and round it goes: a little too far, and back.
        turned = 180 * smooth(T.turns, T.over, t) ^ 1.25
        if t > T.over then turned += 9 * math.exp(-(t - T.over) * 5) * math.sin((t - T.over) * 14) end
        local q = turned / 180
        core.view_roll(turned + jx * 0.5)
        core.iso_view(7.4 + 2.4 * math.sin(q * math.pi), 180 + jx * 0.3, 9 - 15 * q + jy * 0.3, 66, 0)
        core.body_turn(0, 0)
        return true
    end
    core.view_roll(jx * 0.6)
    turned = 0
    local gone = MARK.high - y                  -- how far they have come
    local k = smooth(0, 14, gone)
    if down < 0 then
        core.body_turn(-14 * math.sin(k * math.pi), 180 + 180 * smooth(0, 17, gone))
        core.iso_view(9.4 - 1.4 * k, 180 + jx * 0.3, 6 + 34 * k + jy * 0.3, 66 + 8 * k, 0)
    else
        core.body_turn(0, 0)
        local c = smooth(0.2, 1.7, down)
        M.leaves.yaw, M.leaves.pitch, M.leaves.dist = 180, 40 - 28 * c, 8 + 2.5 * c
        core.iso_view(M.leaves.dist, 180 + jx, M.leaves.pitch + jy, 74 - 19 * c, 0)
    end
    return true
end
return M
