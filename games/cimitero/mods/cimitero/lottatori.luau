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
local K = require("./compagnia")
local VELO = require("./velo")
local C = require("./cose")
local A = require("./conta")
local F = {}

local FIGHTS = {
    ["cimitero:scheletro"] = true, ["cimitero:scudiero"] = true, ["cimitero:spettro"] = true, ["cimitero:gargoyle"] = true,
    ["cimitero:sposa_pietra"] = true, ["cimitero:novello"] = true, ["cimitero:novella"] = true, ["cimitero:novello_rotto"] = true,
    ["cimitero:novella_rotta"] = true, ["cimitero:portatore"] = true, ["cimitero:portatore_rotto"] = true, ["cimitero:prefica"] = true,
    ["cimitero:prefica_rotta"] = true, ["cimitero:cerimoniere"] = true, ["cimitero:cerimoniere_2"] = true, ["cimitero:cerimoniere_3"] = true,
    ["cimitero:cerimoniere_duro"] = true, ["cimitero:cerimoniere_2_duro"] = true, ["cimitero:cerimoniere_3_duro"] = true,
    ["cimitero:campanaro"] = true, ["cimitero:campanaro_rotto"] = true, ["cimitero:velo"] = true, ["cimitero:lisandra"] = true, ["cimitero:falce_viva"] = true, ["cimitero:celebrante"] = true, ["cimitero:corista"] = true, ["cimitero:corista_rotto"] = true,
    ["cimitero:ombra"] = true, ["cimitero:vetrata"] = true, ["cimitero:vetrata_rotta"] = true, ["cimitero:orologiaio"] = true, ["cimitero:orologiaio_rotto"] = true,
    ["mobs:zombie"] = true, ["mobs:skeleton"] = true, ["mobs:runner"] = true,
}
function F.fights(id: number): boolean return FIGHTS[core.mob_kind(id)] == true end

type Dead = {
    id: number, squire: boolean, does: string, t: number, p: number, side: number, clip: string, x: number, y: number, z: number, still: number,
    up: number, out: number, after: (() -> ())?, open: number, hit: boolean, rests: number, bowls: number, hangs: number,
    by: number, how: string, fx: number, fz: number, high: boolean, quick: boolean, raised: boolean,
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
                x = 0, y = 0, z = 0, still = 0, up = 0, out = 0, after = nil, open = 0, hit = false, rests = 0.5 + math.random(), bowls = 0, hangs = 0, by = 0, how = "", fx = 0, fz = 1, high = false, quick = false, raised = false }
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

-- Those that have fallen, and where: they can be wept back on to their feet (prefiche.luau), once each.
type Fallen = { x: number, y: number, z: number, kind: string, t: number }
local fallen: { Fallen } = {}
function F.remember(x: number, y: number, z: number, kind: string)
    table.insert(fallen, { x = x, y = y, z = z, kind = kind, t = clock })
    if #fallen > 14 then table.remove(fallen, 1) end
end
-- Up again, `most` of them, within r of there. How many.
function F.raise(x: number, y: number, z: number, r: number, most: number): number
    local n = 0
    for i = #fallen, 1, -1 do
        local d = fallen[i]
        if clock - d.t > 70 then table.remove(fallen, i) elseif n < most and (d.x - x) ^ 2 + (d.z - z) ^ 2 < r * r and math.abs(d.y - y) < 5 then
            table.remove(fallen, i)
            local id = core.spawn_mob("cimitero:" .. d.kind, d.x, d.y, d.z)
            if id ~= 0 then
                n += 1
                F.add(id)
                all[id].raised = true
                core.net.send(0, string.format("colpo_\tanima\t%.2f\t%.2f\t%.2f\t0\t0\t0", d.x, d.y, d.z))
            end
        end
    end
    return n
end
-- Who might wear the Velo (velo.luau); and what it does to them.
function F.wearers(): { number }
    local ids = N.ids()
    for id, f in all do if f.does ~= "held" and f.does ~= "drawn" and f.does ~= "fly" then table.insert(ids, id) end end
    return ids
end
function F.quickens(id: number)
    local f = all[id]
    if f then f.quick, f.rests = true, 0 end
end

-- Where a blow sends one of them, by what the move does (duello.luau), and what it does from then on: "fly", "down" or
-- "stagger". `light` is under 1 for the heavy.
function F.sent(id: number, m: any, fx: number, fz: number, flying: boolean, light: number): string
    local does = m.does
    if does == "pull" then
        -- On the end of the scythe, to whoever holds it.
        core.mob_velocity(id, -fx * 9 * light, if flying then 2.5 else 4, -fz * 9 * light)
        return if flying then "fly" else "stagger"
    elseif does == "lift" or does == "again" then
        core.mob_velocity(id, fx * 0.6, (if does == "again" then 8.4 else 9.2) * light, fz * 0.6)
        return "fly"
    elseif does == "slam" then
        core.mob_velocity(id, fx * 3, if flying then -10 else 5, fz * 3)
        return "fly"
    elseif does == "spike" then
        core.mob_velocity(id, fx * 1.5, if flying then -17 else 4, fz * 1.5)
        return "fly"
    elseif does == "hurl" or does == "toss" then
        local k = if does == "hurl" then 13 else 8
        core.mob_velocity(id, fx * k * light, if flying then 2.5 else 4.6, fz * k * light)
        return "fly"
    elseif flying then
        if does == "carry" then core.mob_velocity(id, fx * 10, 2.8, fz * 10) else core.mob_velocity(id, fx * 0.8, if m.up then 3.4 else 4.5, fz * 0.8) end
        return "fly"
    elseif does == "floor" then
        core.mob_velocity(id, fx * 2, 2, fz * 2)
        return "down"
    elseif does == "push" or does == "carry" then
        core.mob_velocity(id, fx * 7, 2.5, fz * 7)
        return "stagger"
    end
    core.mob_velocity(id, fx * 2.4, 0.5, fz * 2.4)
    return "stagger"
end

-- What a blow of a player's is worth on one of them, before it lands (under 0: it is not that one it finds); and how it
-- takes it, after.
function F.struck(id: number, m: any, fx: number, fz: number, p: number): (number, boolean)
    local veiled, off = VELO.over(id, m, p)
    if veiled then return veiled, off end
    if N.has(id) then return N.struck(id, m, fx, fz, p) end
    local t, b = K.whose(id)
    if t and b then
        b.p = p
        if b.spent then return -1, false end
        return t.hit(b, m, fx, fz, p)
    end
    local f = all[id]
    if f == nil then return m.damage, false end
    local flying = f.does == "fly" or f.does == "held" and f.high
    if f.squire and not flying and f.open < clock then
        if m.breaks then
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
        local what = F.sent(id, m, fx, fz, flying, if f.squire then 0.82 else 1)
        now_does(f, what, if what == "fly" then "airborne" else what)
        f.up, f.out = 0, m.stop
        -- Up there it stays while there is somebody to go on with it (step, below).
        f.hangs = if m.does == "lift" or m.does == "again" then clock + 0.95 elseif what == "fly" and m.up and (m.does == "hold" or m.does == "carry") then clock + 0.6 else 0
        f.bowls = if m.does == "hurl" or m.does == "toss" then 1 else 0
    end
    return m.damage, false
end
-- The glove (duello.luau). Whether that is one it can lift; to have it come, to have it in the hand -- "bust": over the head
-- and down, "whip": round at arm's length, "plunge": under whoever falls on it -- and to let go.
function F.light(id: number): boolean return all[id] ~= nil end
function F.pull(id: number, p: number, fx: number, fz: number, high: boolean)
    local f = all[id]
    if f == nil then return end
    now_does(f, "drawn", "airborne")
    f.by, f.fx, f.fz, f.high = p, fx, fz, high
    if f.squire then f.open = clock + 4 end
end
function F.hold(id: number, p: number, how: string, fx: number, fz: number)
    local f = all[id]
    if f == nil then return end
    now_does(f, "held", "airborne")
    f.by, f.how, f.fx, f.fz, f.high = p, how, fx, fz, how ~= "bust"
    if f.squire then f.open = clock + 4 end
end
function F.let_go(id: number)
    local f = all[id]
    if f == nil or f.does ~= "held" then return end
    now_does(f, "fly", "airborne")
    f.hangs, f.bowls = 0, 0
    core.mob_velocity(id, 0, -1, 0)
end

function F.shut(id: number, p: number): boolean
    if VELO.worn[id] then return true end
    local t, b = K.whose(id)
    if t and b then return t.shut(b, p) end
    return N.has(id) and N.shut(id, p)
end
-- A cut that may find what is no creature: a handkerchief, a rope. Whether it did.
function F.slashed(p: number, x: number, y: number, z: number, m: any, fx: number, fz: number): boolean
    local any = false
    for _, t in K.all do any = t.slashed(p, x, y, z, m, fx, fz) or any end
    return any
end
function F.grazed(id: number)
    if N.has(id) then return N.grazed(id) end
    local t, b = K.whose(id)
    if t and b then return t.grazed(b) end
    local f = all[id]
    if f and f.does == "fly" then f.after = function() core.mob_velocity(id, 0, 1.6, 0) end end
end
function F.thrown(id: number)
    if N.has(id) then return N.thrown(id) end
    local t, b = K.whose(id)
    if t and b then
        local then_ = b.after
        b.after = nil
        if then_ then then_() end
        return
    end
    local f = all[id]
    if f == nil then return end
    local after = f.after
    f.after = nil
    if core.mob_life(id) == nil then
        if not f.raised then F.remember(f.x, f.y, f.z, if f.squire then "scudiero" else "scheletro") end
        all[id] = nil
        return
    end
    if after then after() end
end
function F.stepped(id: number)
    if N.has(id) then return N.stepped(id) end
    local t, b = K.whose(id)
    if t and b then return t.stepped(b) end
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
    for _, t in K.all do
        for id in t.bodies do
            local mx, _, mz = core.mob_pos(id)
            if mx and mz and (mx - x) ^ 2 + (mz - z) ^ 2 < 14 * 14 then n += 1 end
        end
        t.taunted()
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
    for _, t in K.all do
        for id in t.bodies do
            if K.stile.spared[id] then continue end          -- the bride, once she is calm: nobody's enemy
            local mx, _, mz = core.mob_pos(id)
            if mx and mz and (mx - x) ^ 2 + (mz - z) ^ 2 < r * r then n += 1 end
        end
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
    f.x, f.z = x, z
    if f.quick and VELO.worn[f.id] == nil then f.quick = false end
    f.t += dt
    local falls = y < f.y - 0.01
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
        A.left(f.id)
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
    if f.does == "drawn" or f.does == "held" then
        local hx, hy, hz = core.player_pos(f.by)
        if hx == nil or f.t > 1.6 then return F.let_go(f.id) end
        if f.does == "drawn" then
            -- A moment for the hand to get there, then along with it.
            if f.t < 0.12 then return end
            local gx, gy, gz = hx + f.fx * 1.7 - x, hy + (if f.high then 0 else 0.25) - y, hz + f.fz * 1.7 - z
            local l = math.sqrt(gx * gx + gy * gy + gz * gz)
            if l < 0.7 or f.t > 0.75 then
                core.mob_velocity(f.id, 0, if f.high then 2 else 0, 0)
                now_does(f, if f.high then "fly" else "stagger", if f.high then "airborne" else "stagger")
                f.out, f.hangs, f.bowls = 1.1, clock + 0.9, 0
                return
            end
            local v = math.min(l * 11, 30) / l
            core.mob_velocity(f.id, gx * v, gy * v + 1.2, gz * v)
            return
        end
        local out, up, a = 1.4, 0.0, math.atan2(f.fz, f.fx)
        if f.how == "bust" then
            local k = if f.t < 0.34 then math.clamp((f.t - 0.08) / 0.26, 0, 1) * 105 else 105 - math.clamp((f.t - 0.34) / 0.12, 0, 1) * 105
            out, up = 1.5 * math.cos(math.rad(k)), 0.2 + 2.0 * math.sin(math.rad(k))
        elseif f.how == "whip" then
            out, up = 2.0, 0.5
            a += math.clamp(f.t / 0.54, 0, 1) * 6.28
        else
            out, up = 0.9, -0.3
        end
        local gx, gy, gz = hx + math.cos(a) * out, hy + up, hz + math.sin(a) * out
        if f.how == "plunge" then gy = math.max(gy, hy - 0.3) end
        if not core.node_solid(core.get_block(gx // 1, (gy + 0.5) // 1, gz // 1)) then
            if core.node_solid(core.get_block(gx // 1, gy // 1, gz // 1)) then gy = gy // 1 + 1.02 end
            core.mob_place(f.id, gx, gy, gz)
        end
        core.mob_face(f.id, hx, hz)
        if f.how ~= "whip" then return end
        x, y, z = gx, gy, gz
        f.bowls = 1
    end
    if f.does == "fly" or f.does == "held" then
        -- Thrown at the others, it takes them down with it.
        if f.bowls > 0 then
            for _, o in all do
                if o == f or o.does == "fly" or o.does == "down" or o.does == "held" then continue end
                local ox, oy, oz = core.mob_pos(o.id)
                if ox and oy and oz and (ox - x) ^ 2 + (oz - z) ^ 2 < 1.4 and math.abs(oy - y) < 1.8 then
                    core.mob_hurt(o.id, 4, x, z)
                    core.net.send(0, string.format("urto\t%.2f\t%.2f\t%.2f\t0", ox, oy + 1.1, oz))
                    core.play_sound("cimitero:colpo", ox, oy + 1, oz)
                    if core.mob_life(o.id) ~= nil then now_does(o, "down", "down") end
                end
            end
        end
        if f.does == "held" then return end
        if clock < f.hangs then
            if falls and f.t > 0.12 then core.mob_velocity(f.id, 0, 0.3, 0) end
        elseif f.t > 0.25 and f.still > 0.1 then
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
        if f.t > (if f.squire then 0.8 elseif f.quick then 0.42 else 0.6) then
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
            f.rests = (1.6 + math.random() * 1.6) * (if f.quick then 0.3 else 1)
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
        if f.quick and flat > 2.6 and flat < 12 then
            -- Not walking any more: made to go, by leaps.
            act(f, "strike")
            f.t = -0.25
            core.mob_place(f.id, x, y, z)
            core.mob_face(f.id, px, pz)
            core.mob_velocity(f.id, dx * 7 - dz * 2.5 * f.side, 3.2, dz * 7 + dx * 2.5 * f.side)
            f.side = -f.side
            return
        end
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
        K.clock += ev.dt
        for _, t in K.all do t.busy(busy) end
        for _, f in all do step(f, ev.dt) end
        N.step(ev.dt)
        for _, t in K.all do t.step(ev.dt * K.pace) end
        C.step(ev.dt)
    end)
end

return F
