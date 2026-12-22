--!strict
-- The dead that take part in the performance: skeletons and squires moved from
-- here, as a stage's extras are. They come up, go round whoever they are after,
-- and strike by turns: two at once at most for each player, never one the
-- camera does not show, and never without saying so first -- arms up, a glint,
-- a sound. They stagger, fly, fall and get up again.
--
-- The squire is behind a coffin's lid: from the front blows glance off it, and
-- an "affondo" breaks it open, or one goes round.
local N = require("./novelli")
local F = {}

local FIGHTS = {
    ["cimitero:scheletro"] = true, ["cimitero:scudiero"] = true, ["cimitero:spettro"] = true, ["cimitero:gargoyle"] = true,
    ["cimitero:sposa_pietra"] = true, ["cimitero:novello"] = true, ["cimitero:novella"] = true, ["cimitero:novello_rotto"] = true,
    ["cimitero:novella_rotta"] = true, ["mobs:zombie"] = true, ["mobs:skeleton"] = true, ["mobs:runner"] = true,
}
function F.fights(id: number): boolean return FIGHTS[core.mob_kind(id)] == true end

type Dead = {
    id: number, squire: boolean, does: string, t: number, p: number, side: number, clip: string, y: number, still: number,
    up: number, out: number, after: (() -> ())?, open: number, hit: boolean, rests: number,
}
local all: { [number]: Dead } = {}
local clock = 0.0
local duello: any
local turn: { [number]: number } = {}        -- when somebody may next go for that player

function F.add(id: number)
    if id == 0 then return end
    local kind = core.mob_kind(id)
    if kind ~= "cimitero:scheletro" and kind ~= "cimitero:scudiero" then return end
    all[id] = { id = id, squire = kind == "cimitero:scudiero", does = "rise", t = 0, p = 0, side = if math.random() < 0.5 then -1 else 1, clip = "",
                y = 0, still = 0, up = 0, out = 0, after = nil, open = 0, hit = false, rests = 0.5 + math.random() }
end

local function act(f: Dead, clip: string)
    if f.clip ~= clip then
        f.clip = clip
        core.mob_act(f.id, clip)
    end
end
local function now_does(f: Dead, what: string, clip: string)
    f.does, f.t, f.hit = what, 0, false
    act(f, clip)
end

-- What a blow of a player's is worth on one of them, before it lands (under 0: it is not that one it finds); and how it
-- takes it, after.
function F.struck(id: number, m: any, fx: number, fz: number, p: number): (number, boolean)
    if N.has(id) then return N.struck(id, m, fx, fz, p) end
    local f = all[id]
    if f == nil then return m.damage, false end
    local flying = f.does == "fly"
    if f.squire and not flying and f.open < clock then
        if m.name == "affondo" or m.name == "campana a morto" then
            f.open = clock + 3.5
        else
            local x, _, z = core.mob_pos(id)
            local px, _, pz = core.player_pos(f.p)
            if x and px and z and pz then
                local dx, dz = px - x, pz - z
                local l = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
                if (fx * dx + fz * dz) / l < -0.2 then
                    f.after = function() end
                    return 1, true
                end
            end
        end
    end
    f.after = function()
        if m.name == "montante" then
            now_does(f, "fly", "airborne")
            f.up = 0
            core.mob_velocity(id, fx * 0.6, if f.squire then 7.6 else 9.2, fz * 0.6)
        elseif m.name == "campana a morto" then
            now_does(f, "fly", "airborne")
            core.mob_velocity(id, fx * 3, if flying then -10 else 5, fz * 3)
        elseif flying then
            f.t = 0
            core.mob_velocity(id, fx * 0.8, 3.4, fz * 0.8)
        elseif m.name == "affondo" or m.name == "spaccapietra" then
            now_does(f, "stagger", "stagger")
            f.out = m.stop
            core.mob_velocity(id, fx * 7, 2.5, fz * 7)
        else
            now_does(f, "stagger", "stagger")
            f.out = m.stop
            core.mob_velocity(id, fx * 2.4, 0.5, fz * 2.4)
        end
    end
    return m.damage, false
end
function F.shut(id: number, p: number): boolean return N.has(id) and N.shut(id, p) end
function F.grazed(id: number)
    if N.has(id) then return N.grazed(id) end
    local f = all[id]
    if f and f.does == "fly" then f.after = function() core.mob_velocity(id, 0, 1.6, 0) end end
end
function F.thrown(id: number)
    if N.has(id) then return N.thrown(id) end
    local f = all[id]
    if f == nil then return end
    local after = f.after
    f.after = nil
    if core.mob_life(id) == nil then
        all[id] = nil
        return
    end
    if after then after() end
end
function F.stepped(id: number)
    if N.has(id) then return N.stepped(id) end
    local f = all[id]
    if f == nil then return end
    if f.does == "fly" then core.mob_velocity(id, 0, -4, 0) else
        now_does(f, "stagger", "stagger")
        f.out = 0.6
    end
end
-- Beckoned, they come without waiting their turn. How many heard.
function F.taunted(x: number, y: number, z: number): number
    local n = 0
    for _, f in all do
        local mx, _, mz = core.mob_pos(f.id)
        if mx and mz and (mx - x) ^ 2 + (mz - z) ^ 2 < 14 * 14 then
            n += 1
            f.rests = 0
        end
    end
    for _, id in N.ids() do
        local mx, _, mz = core.mob_pos(id)
        if mx and mz and (mx - x) ^ 2 + (mz - z) ^ 2 < 14 * 14 then
            n += 1
            N.taunted()
        end
    end
    for p in turn do turn[p] = 0 end
    return n
end

function F.count(p: number, r: number): number
    local x, _, z = core.player_pos(p)
    if x == nil then return 0 end
    local n = 0
    for _, f in all do
        local mx, _, mz = core.mob_pos(f.id)
        if mx and mz and (mx - x) ^ 2 + (mz - z) ^ 2 < r * r then n += 1 end
    end
    for _, id in N.ids() do
        local mx, _, mz = core.mob_pos(id)
        if mx and mz and (mx - x) ^ 2 + (mz - z) ^ 2 < r * r then n += 1 end
    end
    return n
end

-- Whether that player's camera has them in the picture: what is behind it does not strike.
local function on_screen(p: number, dx: number, dz: number, far: number): boolean
    if not duello.on(p) or far < 2.5 then return true end
    local a = math.rad(duello.yaw(p))
    return (dx * math.sin(a) - dz * math.cos(a)) / far > -0.45
end

-- Whether one may go for that player now; dx, dz is the way from the player to it. And that it does.
local busy: { [number]: number } = {}
function F.may(p: number, dx: number, dz: number, far: number): boolean
    return (busy[p] or 0) < 2 and clock >= (turn[p] or 0) and on_screen(p, dx, dz, far)
end
function F.takes(p: number)
    busy[p] = (busy[p] or 0) + 1
    turn[p] = clock + 0.9
end

local function step(f: Dead, dt: number)
    local x, y, z = core.mob_pos(f.id)
    if x == nil or y == nil or z == nil or core.mob_life(f.id) == nil then
        all[f.id] = nil
        return
    end
    f.t += dt
    f.still = if math.abs(y - f.y) < 0.004 then f.still + dt else 0
    f.y = y
    local far, p = math.huge, 0
    for _, q in core.players() do
        local px, py, pz = core.player_pos(q)
        if px then
            local d = math.sqrt((px - x) ^ 2 + (pz - z) ^ 2) + math.abs(py - y)
            if d < far then far, p = d, q end
        end
    end
    if p == 0 or far > 60 then
        core.mob_remove(f.id)
        all[f.id] = nil
        return
    end
    f.p = p
    local px, py, pz = core.player_pos(p)
    if px == nil then return end
    local dx, dz = px - x, pz - z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    dx, dz = dx / flat, dz / flat
    local reach = if f.squire then 2.5 else 2.2
    if f.does == "fly" then
        if f.t > 0.25 and f.still > 0.1 then
            now_does(f, "down", "down")
            core.net.send(0, string.format("terra\t%.2f\t%.2f\t%.2f", x, y, z))
        end
    elseif f.does == "down" then
        if f.t > 0.7 then now_does(f, "rise", "rise") end
    elseif f.does == "rise" then
        if f.t > 0.8 then now_does(f, "come", "") end
    elseif f.does == "stagger" then
        if f.t > 0.38 and f.clip == "stagger" then act(f, "prowl") end
        if f.t > f.out then
            now_does(f, "come", "")
            f.rests = 0.3 + math.random() * 0.8
        end
    elseif f.does == "tell" then
        core.mob_face(f.id, px, pz)
        if f.t > (if f.squire then 0.8 else 0.6) then
            now_does(f, "strike", "strike")
            local leap = math.clamp((flat - 1.2) * 4, 0, 7)
            core.mob_velocity(f.id, dx * leap, 1.6, dz * leap)
            f.up, f.out = dx, dz
        end
    elseif f.does == "strike" then
        if not f.hit and f.t > 0.12 then
            if f.t > 0.3 then f.hit = true end
            if flat < reach and math.abs(py - y) < 1.6 and dx * f.up + dz * f.out > 0.3 then
                f.hit = true
                duello.reaches(p, if f.squire then 5 else 3, f.up, f.out)
            end
        end
        if f.t > 0.6 then
            now_does(f, "come", "")
            f.rests = 1.6 + math.random() * 1.6
        end
    else
        f.rests -= dt
        if f.t < 0.35 then return end
        local mine = flat < 4.6 and math.abs(py - y) < 2 and f.rests <= 0
        if mine and F.may(p, -dx, -dz, flat) then
            F.takes(p)
            core.mob_place(f.id, x, y, z)
            core.mob_face(f.id, px, pz)
            now_does(f, "tell", "tell")
            core.net.send(0, string.format("lampo\t%d\t%d", f.id, if f.squire then 1 else 0))
            core.play_sound("cimitero:lampo", x, y + 2, z)
            return
        end
        f.t = 0
        if flat > 6 then
            act(f, "")
            core.mob_goto(f.id, px // 1, (py + 0.01) // 1, pz // 1)
        else
            -- Round and round, a few steps off, until it is its turn.
            act(f, "prowl")
            if math.random() < 0.12 then f.side = -f.side end
            local a = math.atan2(-dz, -dx) + f.side * 0.55
            local r = if f.rests <= 0 then 3.4 else 4.6
            local gx, gz = (px + math.cos(a) * r) // 1, (pz + math.sin(a) * r) // 1
            local gy = (y + 0.01) // 1
            if core.node_solid(core.get_block(gx, gy, gz)) then
                f.side = -f.side
                core.mob_face(f.id, px, pz)
            else
                core.mob_goto(f.id, gx, gy, gz)
            end
        end
    end
end

function F.start(the_duel: any)
    duello = the_duel
    core.event.on("core:tick", function(ev)
        clock += ev.dt
        busy = {}
        for _, f in all do if f.does == "tell" or f.does == "strike" then busy[f.p] = (busy[f.p] or 0) + 1 end end
        N.busy(busy)
        for _, f in all do step(f, ev.dt) end
        N.step(ev.dt)
    end)
end

return F
