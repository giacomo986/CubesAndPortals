--!strict
-- What is seen of the last enemy: the cuts of its body, one on the ring and one
-- in every world still open, worked out here a few layers a frame and handed
-- to core.render.blocks, and the light on them. The one the player stands
-- before moves; the others, seen through the portals, are worked out when
-- they change. What the server says of the battle is kept here (V).
local C = require("./corpo")
local L = require("./layout")
local M = require("./mondi")
local P = require("./schegge_pianta")
type Seen = M.State & { closed: boolean, cracks: number, need: number, bare: number }
-- echoes: those of the arena one is in, by id: its blow (kind, when it lands and is over, which way), when it was
-- last struck or glanced off, till when its core is open.
export type Echo = { kind: string, born: number, at: number, over: number, a: number, way: number, high: boolean, hurt: number, clang: number, open: number, up: boolean, shut: boolean, yaw: number, x: number, y: number, z: number, on: boolean }
-- ship: how good each part of the Morsalto is; souls: how many are put right, how many are enough, and what becomes of the two.
local V = { ship = { scafo = 1, cabina = 1, prua = 1, cannoni = 1, motori = 1, vele = 1 } :: { [string]: number }, souls = 0, need = 21, fate = "",
    inside = (nil :: any) :: (() -> ())?, splinter = (nil :: any) :: (() -> boolean)?, apart = false, echo = (nil :: any) :: ({ number }) -> (), t = 0.0, clock = 0.0, i = 0, worlds = {} :: { Seen }, echoes = {} :: { [number]: Echo } }
for i, w in M.LIST do V.worlds[i] = { from = w.shut, form = w.shut, at = -99, core = 0, closed = false, cracks = 0, need = 36, bare = 0 } end
local B = L.BODY
local N = C.N
local ids: { number } = {}
local FRAMES = 4                            -- a cut is worked out over this many frames
local EVERY = 1 / 15                        -- and not more often than this
local LONG = 6                              -- seconds from one form to the next

local form = -1
local from, to = table.clone(C.CUTS[1]), C.CUTS[1]
local went, clock, shown = LONG, 0.0, false
local out, layer, cut, gold, core_in = table.create(N * N * N, 0), -1, {} :: { number }, false, false
local job = 0                               -- whose cut is being worked out: 0 the ring's, or a world's
local drawn: { [number]: string } = {}      -- by world: the cut its body was last made from, "" while it moves
local due, glow = 0.0, 0.0
local work = 0.0                            -- seconds spent on it, for the measure

local function now(): { number }
    local k = math.clamp(went / LONG, 0, 1)
    k = k * k * (3 - 2 * k)
    local c = {}
    for i = 1, 7 do c[i] = from[i] + (to[i] - from[i]) * k end
    -- It is never quite still: the cut breathes.
    c[4] += math.sin(clock * 0.55) * 0.3
    c[5] += math.sin(clock * 0.31) * 0.018
    c[7] += math.cos(clock * 0.23) * 0.018
    return c
end
local function goes(n: number)
    if n == form then return end
    if n == 0 then
        shown = false
        core.render.blocks(1)
    else
        drawn[0] = ""
        if form < 1 then went = LONG else from, went = now(), 0 end
        if form < 1 then from = C.CUTS[n] end
        to, shown = C.CUTS[n], true
    end
    form = n
end

-- The echoes: each where its creature is, hopping as it goes, swelling before it strikes.
local ECHO = 2.9 / N
local turn = 0
local closed: { number }? = nil            -- the last cut of the arena's body with its core hidden, and whose
local closed_i = 0
local function echoing(dt: number)
    for id, e in V.echoes do
        local x, y, z = core.mob_pos(id)
        if x == nil then continue end
        local dx, dz = x - e.x, z - e.z
        local went2 = math.sqrt(dx * dx + dz * dz)
        if went2 > 0.004 and went2 < 3 then
            local want = math.atan2(dx, -dz)
            e.yaw += ((want - e.yaw + math.pi) % (2 * math.pi) - math.pi) * math.min(1, dt * 6)
        end
        e.x, e.y, e.z = x, y, z
        if not e.on then continue end
        local hop = if went2 > 0.004 then math.abs(math.sin(clock * 7 + id)) * 0.35 else math.sin(clock * 2 + id) * 0.05 + 0.05
        local wide, yaw = 1.0, e.yaw
        if e.kind ~= "" and V.t < e.over + 0.3 then
            -- Down on itself before the blow, and with the tentacle as it goes.
            local k = math.clamp((V.t - e.born) / math.max(0.1, e.at - e.born), 0, 1)
            hop, wide = 0, 1 - 0.14 * k + math.sin(clock * 40) * 0.012 * k
            if e.kind == "giro" then yaw += math.clamp((V.t - e.at) / (e.over - e.at), 0, 1) * 6.283 * e.way
            elseif V.t > e.at then wide = 1.12 end
        end
        if e.up then
            hop = 0.9 + math.sin(clock * 1.7 + id) * 0.3
            yaw += clock * 0.9
        end
        local ache = clock - e.hurt
        if ache < 0.25 then
            wide *= 1 - 0.16 * math.sin(ache / 0.25 * math.pi)
            x += math.sin(clock * 70) * 0.07
        end
        core.render.blocks(100 + id % 100000, x, y + hop, z, yaw, ECHO * wide)
    end
end
function V.echo(ids: { number })
    local now = {}
    for _, id in ids do now[id] = V.echoes[id] or { kind = "", born = 0, at = 0, over = 0, a = 0, way = 1, high = false, hurt = -9, clang = -9, open = -9, up = false, shut = false, yaw = 0, x = 0, y = 0, z = 0, on = false } end
    for id in V.echoes do if now[id] == nil then core.render.blocks(100 + id % 100000) end end
    V.echoes = now
end

-- The measure: nothing, then every form, five seconds each once it is there.
local step, left, frames, moving = -1, 0.0, {} :: { number }, {} :: { number }
local base = 0.0
local NAMES = { "le dita", "la mano", "il guscio", "la gabbia", "la gabbia girata", "la parete" }
-- The frame only one in a hundred is longer than.
local function long(list: { number }): number
    table.sort(list)
    return list[math.max(1, math.ceil(#list * 0.99))] or 1
end
local function measured()
    local worst = long(frames)
    local sum = 0.0
    for _, f in frames do sum += f end
    local mean = sum / #frames
    if step == 0 then base = mean end
    local say = string.format("detto\t%s: %.0f FPS in media, %.0f nel peggiore 1%%", if step == 0 then "senza corpo" else NAMES[step], 1 / mean, 1 / worst)
    if step > 0 then say ..= string.format(", %.0f mentre cambia; %.2f ms in piu' a fotogramma (%.2f di calcolo)", 1 / long(moving), (mean - base) * 1000, work / #frames * 1000) end
    core.net.send(0, say)
end

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    if w[1] == "forma" and step < 0 then goes(tonumber(w[2]) or 1)
    elseif w[1] == "misura" then
        step, left = 0, 6
        goes(0)
        for i in M.LIST do core.render.blocks(10 + i) end
        drawn = {}
    elseif w[1] == "nave" then
        for k, name in { "scafo", "cabina", "prua", "cannoni", "motori", "vele" } do V.ship[name] = math.clamp(tonumber(w[k + 1]) or 1, 1, 3) end
    elseif w[1] == "anime" then V.souls, V.need, V.fate = tonumber(w[2]) or 0, tonumber(w[3]) or 0, w[5] or ""
    elseif w[1] == "ora" then
        local t = tonumber(w[2]) or 0
        V.t = if math.abs(t - V.t) > 0.4 then t else V.t + (t - V.t) * 0.15
    elseif w[1] == "mondo" then
        local q = V.worlds[tonumber(w[2]) or 0]
        if q == nil then return end
        local function n(k: number): number return tonumber(w[k]) or 0 end
        q.closed, q.from, q.form, q.at, q.cracks, q.need, q.core, q.bare = n(3) == 1, n(4), n(5), n(6), n(7), n(8), n(9), n(10)
    end
end)

core.event.on("core:tick", function(ev)
    clock += ev.dt
    V.t += ev.dt
    V.clock = clock
    local px = core.player_pos(1)
    V.i = if px then M.where(px) else 0
    V.apart = px ~= nil and P.where(px) > 0
    went += ev.dt
    if #ids == 0 then
        for i, name in C.BLOCKS do ids[i] = core.node_id("soglia:" .. name) end
    end
    if step >= 0 then
        left -= ev.dt
        if left < 5 then
            if #frames == 0 then work = 0 end
            table.insert(frames, ev.dt)
        elseif step > 0 and went > 0 then
            table.insert(moving, ev.dt)
        end
        if left <= 0 then
            measured()
            frames, moving = {}, {}
            step += 1
            if step > #C.CUTS then step = -1 else
                goes(step)
                left = 5 + LONG + 0.5
            end
        end
    end
    local t0 = core.render.time()
    due -= ev.dt
    if layer < 0 and (step < 0 or shown) then
        -- The one before the player first, then whichever is not as it should be.
        job = -1
        local mine = if step >= 0 then 0 else math.max(0, V.i)
        if due <= 0 and (if mine == 0 then shown else not V.worlds[mine].closed) then job, due = mine, EVERY
        elseif step < 0 then
            if shown and drawn[0] ~= "fatto" and went > LONG then job = 0 end
            for i, q in V.worlds do
                if job < 0 and i ~= mine and not q.closed and drawn[i] ~= `{q.form}` and V.t - q.at > M.CHANGE then job = i end
            end
        end
        if job >= 0 then
            layer, core_in = 0, false
            cut = if job == 0 then now() else M.cut(job, V.worlds[job], V.t)
        end
    end
    if layer >= 0 then
        local last = math.min(N - 1, layer + math.ceil(N / FRAMES) - 1)
        if C.fill(out, cut, ids, layer, last) then core_in = true end
        layer = last + 1
        if layer >= N then
            layer = -1
            if job == 0 then
                gold = core_in
                if shown then core.render.blocks(1, B.x, B.y, B.z, 0, B.scale, N, N, N, out) end
                drawn[0] = if went > LONG then "fatto" else ""
            else
                local q = V.worlds[job]
                local x, y, z, k, yaw = M.body(job, q, V.t)
                if not q.closed then core.render.blocks(10 + job, x, y, z, yaw, k, N, N, N, out) end
                -- The echoes are the same cut, a few times a second.
                turn += 1
                if job == V.i and turn % 3 == 0 then
                    if q.form == M.LIST[job].shut and V.t - q.at > M.CHANGE then closed, closed_i = table.clone(out), job end
                    for id, e in V.echoes do
                        -- While it keeps its core shut, the last cut that hid it.
                        local shut = q.form ~= M.LIST[job].shut and V.t > e.open and closed_i == job
                        if not (shut and e.shut) then core.render.blocks(100 + id % 100000, e.x, e.y, e.z, e.yaw, ECHO, N, N, N, if shut and closed then closed else out) end
                        e.on, e.shut = true, shut
                    end
                end
                drawn[job] = if job == V.i then "" else `{q.form}`
            end
        end
    end
    echoing(ev.dt)
    for i, q in V.worlds do
        if q.closed and drawn[i] then
            drawn[i] = nil :: any
            core.render.blocks(10 + i)
        elseif drawn[i] and i == V.i then
            local x, y, z, k, yaw = M.body(i, q, V.t)
            core.render.blocks(10 + i, x, y, z, yaw, k)
        end
    end
    work += core.render.time() - t0
    if V.i < 0 and V.splinter and V.splinter() then return end   -- in a piece of another world (schegge_schermo.luau)
    if V.i < 0 then
        -- In the belly, which has its own (ventre_schermo.luau).
        if V.inside then V.inside() end
        return
    end
    -- The light: the core's own, when a cut shows it, and a cold one round it.
    local at = V.worlds[V.i]
    glow += ((if at then (if at.form ~= M.LIST[V.i].shut and not at.closed then 1 else 0) elseif gold and shown then 1 else 0) - glow) * math.min(1, ev.dt * 2)
    local beat = 1 + math.sin(clock * 2.1) * 0.12
    if at then
        local w = M.LIST[V.i]
        local x, y, z, k = M.body(V.i, at, V.t)
        local m, l = w.mist, w.lamp
        if w.id == "secca" then core.mist(m[1], m[2], m[3], m[4], L.G - 5, 0.05, 7) else core.mist(m[1], m[2], m[3], m[4], L.G - 6, 0.03, 10) end
        core.mist_light(1, x, y + N * k / 2, z, 60 * glow, 2.0 * beat, 1.3 * beat, 0.38 * beat)
        if w.id == "secca" then
            -- The open sea: from high over it, and from under the enemy.
            core.mist_light(2, w.x, L.G + 95, w.z + 60, 170, l[1] * 1.3, l[2] * 1.3, l[3] * 1.3)
            core.mist_light(3, w.x, L.G + 90, w.z - 60, 150, l[1], l[2], l[3])
            core.mist_light(4, w.x, L.G + 10, w.z, 62, 0.6, 0.28, 1.3)
            return
        end
        if w.id == "isole" then
            -- One flies there: the lamps are where nobody goes.
            core.mist_light(2, w.x, L.G + 190, 60, 270, l[1], l[2], l[3])
            core.mist_light(3, w.x - 150, L.G + 90, 60, 250, l[1] * 0.8, l[2] * 0.8, l[3] * 0.9)
            core.mist_light(4, w.x + 50, L.G - 95, -40, 190, 0.8, 0.4, 1.7)
            return
        end
        if w.id == "wasteland" then
            -- Over the whole ring, higher than anybody driving looks.
            core.mist_light(2, w.x, L.G + 95, w.z, 165, l[1] * 1.2, l[2] * 1.2, l[3] * 1.2)
            core.mist_light(3, w.x - 60, L.G + 80, 40, 150, l[1] * 0.7, l[2] * 0.7, l[3] * 0.8)
            core.mist_light(4, w.x, L.G - 22, w.z, 70, 0.9, 0.4, 1.8)
            return
        end
        core.mist_light(2, w.x, L.G + 34, 22, 90, l[1], l[2], l[3])
        core.mist_light(3, w.x - 50, L.G + 44, 6, 110, l[1] * 0.7, l[2] * 0.7, l[3] * 0.8)
        core.mist_light(4, w.x + 40, L.G - 18, -30, 80, 0.9, 0.4, 1.8)
        return
    end
    local mid = B.y + N * B.scale / 2
    core.mist(0.010, 0.006, 0.022, 0.0013, L.G - 10, 0.02, 12)
    core.mist_light(1, B.x, mid, B.z, 44 * glow, 1.7 * beat, 1.1 * beat, 0.32 * beat)
    -- From the pit under it, and from over whoever looks: where no halo is looked into.
    core.mist_light(2, B.x, L.G - 26, B.z, 74, 1.1, 0.45, 2.2)
    -- Brighter on the fingers: they are thin, and stand one behind the other.
    local cold = 1 + 1.6 * math.clamp((math.abs(cut[4] or 0) - 4) / 3, 0, 1)
    core.mist_light(3, 30, mid + 84, 80, 170, 0.42 * cold, 0.40 * cold, 0.62 * cold)
    core.mist_light(4, -84, mid + 60, 96, 190, 0.22 * cold, 0.34 * cold, 0.62 * cold)
end)
return V
