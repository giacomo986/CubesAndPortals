--!strict
-- What is seen of the last enemy: the cut of its body, worked out here a few
-- layers a frame and handed to core.render.blocks, and the light on it.
local C = require("./corpo")
local L = require("./layout")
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
        if form < 1 then went = LONG else from, went = now(), 0 end
        if form < 1 then from = C.CUTS[n] end
        to, shown = C.CUTS[n], true
    end
    form = n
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
    end
end)

core.event.on("core:tick", function(ev)
    clock += ev.dt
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
    if shown then
        due -= ev.dt
        if layer < 0 and due <= 0 then layer, cut, core_in, due = 0, now(), false, EVERY end
        if layer >= 0 then
            local last = math.min(N - 1, layer + math.ceil(N / FRAMES) - 1)
            if C.fill(out, cut, ids, layer, last) then core_in = true end
            layer = last + 1
            if layer >= N then
                layer, gold = -1, core_in
                core.render.blocks(1, B.x, B.y, B.z, 0, B.scale, N, N, N, out)
            end
        end
    end
    work += core.render.time() - t0
    -- The light: the core's own, when a cut shows it, and a cold one round it.
    glow += ((if gold and shown then 1 else 0) - glow) * math.min(1, ev.dt * 2)
    local mid = B.y + N * B.scale / 2
    local beat = 1 + math.sin(clock * 2.1) * 0.12
    core.mist(0.010, 0.006, 0.022, 0.0013, L.G - 10, 0.02, 12)
    core.mist_light(1, B.x, mid, B.z, 44 * glow, 1.7 * beat, 1.1 * beat, 0.32 * beat)
    -- From the pit under it, and from over whoever looks: where no halo is looked into.
    core.mist_light(2, B.x, L.G - 26, B.z, 74, 1.1, 0.45, 2.2)
    -- Brighter on the fingers: they are thin, and stand one behind the other.
    local cold = 1 + 1.6 * math.clamp((math.abs(cut[4] or 0) - 4) / 3, 0, 1)
    core.mist_light(3, 30, mid + 84, 80, 170, 0.42 * cold, 0.40 * cold, 0.62 * cold)
    core.mist_light(4, -84, mid + 60, 96, 190, 0.22 * cold, 0.34 * cold, 0.62 * cold)
end)
return true
