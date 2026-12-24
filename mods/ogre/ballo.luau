--!strict
-- The dance-off with the ogre: the other way to beat him (docs/SPOSI_E_ORCO.it.md, section 3).
--
-- Three rounds, one a dance. Keys come along four rows to a line, on the notes of the song: pressed on the line they
-- are worth 100, near it 50, and one pressed for nothing takes 25 off. He dances the same keys in his half of the
-- screen. Whoever has more points at the end has won. init.luau keeps the time and counts the points; here are the
-- rounds, and what the player who dances sees.

local songs = require("./ballo_songs")

local M = {}

export type Round = { dance: string, clip: string, song: string, slot: number, beat: number, keys: string, len: number }
local function round(dance: string, clip: string, song: { slot: number, beat: number, keys: string }): Round
    return { dance = dance, clip = clip, song = "ogre:" .. clip, slot = song.slot, beat = song.beat, keys = song.keys, len = 24 }
end
-- A round's dance of his (init.luau DANCES) and of the player's (tools/make_ballo_clips.py), and its song
-- (tools/make_ballo_songs.py): a key for a note of the tune, `slot` seconds between two places one may come at.
M.ROUNDS = {
    round("valzer", "ballo_valzer", songs.ballo_valzer),
    round("tarantella", "ballo_tarantella", songs.ballo_tarantella),
    round("breakdance", "ballo_break", songs.ballo_break),
}
M.NAMES = { "Valzer", "Tarantella", "Break dance" }
M.QUIET = 3.0             -- seconds of music before the first key
M.REST = 5.0              -- between two rounds, and at the end: the points
M.SOUND = 0.08            -- from the word to play to the song in the speakers, as recorded: the keys wait for it
M.LATEST = 0.4            -- ... at most: wireless headphones and televisions are later, and each player sets his own
M.PERFECT, M.GOOD = 0.08, 0.17      -- seconds off the line
M.POINTS = { [0] = 0, 50, 100 }
M.WRONG = 25
M.ROW, M.BONUS = 10, 200  -- so many keys in a row, his or the player's, are worth so much more
local LANES = { "w", "a", "s", "d" }

-- How well he dances: how often he is on the line, and near it.
local SKILL: { [string]: { number } } = { easy = { 0.30, 0.40 }, normal = { 0.45, 0.35 }, hard = { 0.65, 0.25 } }

-- A round's keys, a letter a place ("." for none; an easy world has only those on the beat), and how he does each: 0 missed, 1 near, 2 on the line.
function M.chart(n: number, difficulty: string, random: () -> number): (string, string)
    local r = M.ROUNDS[n]
    local skill = SKILL[difficulty] or SKILL.normal
    local keys, his = {}, {}
    for i = 0, math.floor(r.len / r.slot + 0.5) - 1 do
        local t = i * r.slot
        local key = string.sub(r.keys, i + 1, i + 1)
        if t > r.len - 0.99 or (difficulty == "easy" and i % r.beat ~= 0) then key = "." end
        local luck = random()
        table.insert(keys, key)
        table.insert(his, if key == "." then "." elseif luck < skill[1] then "2" elseif luck < skill[1] + skill[2] then "1" else "0")
    end
    return table.concat(keys), table.concat(his)
end

function M.points(his: string, upto: number?): number
    local sum, run = 0, 0
    for i = 1, math.min(#his, upto or #his) do
        local q = tonumber(string.sub(his, i, i))
        if q then
            run = if q > 0 then run + 1 else 0
            sum += M.POINTS[q] + M.bonus(run)
        end
    end
    return sum
end

function M.bonus(run: number): number
    return if run > 0 and run % M.ROW == 0 then M.BONUS else 0
end

-- How many keys in a row with key i taken: `run` before it, up to key `last`; one left out between the two begins it
-- again. The server and the player's machine both count by it, so their points stay the same.
function M.row(keys: string, run: number, last: number, i: number): number
    return if string.find(string.sub(keys, last + 1, i - 1), "[^.]") then 1 else run + 1
end

-- ------------------------------------------------------------ the player's half of it

-- What the buttons on the line are showing, a row each: how a key was (2 on the line, 1 near it, 0 missed, -1 pressed
-- for nothing) and when, on the clock.
type Fx = { [number]: { q: number, at: number } }
type View = { stage: string, n: number, t: number, keys: string, his: string, mine0: number, his0: number, mine: number,
              got: { [number]: number }, run: number, last: number, off: number, hits: number, word: string, word_q: number, word_at: number, aim: number?, fx: Fx, ogre: { number }, me: { number }, cams: { { number } } }

-- say(text): to the server. Returns what a message of the server's does, the tick, a key, and whether he is dancing.
function M.screen(say: (string) -> ())
    local v: View? = nil
    local clock = 0.0
    local delay = M.SOUND     -- this player's, kept by the server
    local COLOURS = { { 255, 200, 60 }, { 90, 200, 255 }, { 255, 110, 160 }, { 130, 230, 110 } }
    local JUDGED = { [2] = { 255, 215, 70 }, { 130, 240, 120 }, [0] = { 190, 130, 140 }, [-1] = { 255, 70, 60 } }
    local BURST = 0.45        -- seconds a button shows how its key was
    local AHEAD = 2.2         -- seconds a key is in sight before the line
    local TOP = 0.70          -- the pictures' height, the rows are under them

    -- A camera before somebody: from look point x, y, z along (nx, nz), turned a little to a side with nothing in
    -- the way as far as `far`; kept as the point, the angle and how far.
    local function stand(x: number, y: number, z: number, nx: number, nz: number, far: number): { number }
        local base = math.atan2(nx, nz)
        local best, free = base, -1.0
        for _, off in { 0.4, -0.4, 0.8, -0.8, 0, 1.3, -1.3 } do
            local a = base + off
            local _, _, _, wall = core.raycast(x, y, z, math.sin(a), 0, math.cos(a), far + 0.5)
            local d = if wall then wall - 0.5 else far
            if d > free + 0.01 then best, free = a, d end
        end
        return { x, y, z, best, math.max(1.5, free) }
    end
    local function aim(id: number, c: { number }, up: number, fov: number)
        local a = c[4] + 0.12 * math.sin(clock * 0.6 + id)
        local dx, dz = math.sin(a), math.cos(a)
        core.render.camera(id, c[1] + dx * c[5], c[2] + up, c[3] + dz * c[5], math.atan2(-dx, dz), -math.atan2(up, c[5]), fov)
    end

    local function close()
        if v == nil then return end
        v = nil
        core.fixed_view(0, 0, 0, 0)
        core.engine_hud(true)
        core.render.camera_drop(1)
        core.render.camera_drop(2)
    end

    -- "delay ms", "round n mine his ox oy oz px py pz keys how", "rest n mine his", "end"
    local function heard(w: { string })
        local function num(i: number): number return tonumber(w[i]) or 0 end
        if w[2] == "delay" then
            delay = math.clamp(num(3) / 1000, 0, M.LATEST)
        elseif w[2] == "round" and M.ROUNDS[num(3)] then
            local ox, oy, oz, px, py, pz = num(6), num(7), num(8), num(9), num(10), num(11)
            local dx, dz = px - ox, pz - oz
            local l = math.max(0.1, math.sqrt(dx * dx + dz * dz))
            dx, dz = dx / l, dz / l
            v = { stage = "round", n = num(3), t = -delay, keys = w[12] or "", his = w[13] or "", mine0 = num(4), his0 = num(5),
                  mine = num(4), got = {}, run = 0, last = 0, off = 0, hits = 0, word = "", word_q = 0, word_at = -9, aim = nil, fx = {}, ogre = { ox, oy, oz }, me = { px, py, pz },
                  cams = { stand(ox, oy + 5.2, oz, dx, dz, 16), stand(px, py + 1.0, pz, -dx, -dz, 3.6) } }
            -- The body stands and the cursor is free; the eye looks at the ground between the two, a picture that is
            -- under the others and never seen.
            core.fixed_view((ox + px) / 2, py, (oz + pz) / 2, 2, 0, 89)
            core.engine_hud(false)
        elseif w[2] == "rest" and v then
            v.stage, v.t, v.mine, v.his0 = "rest", 0, num(4), num(5)
        elseif w[2] == "end" then
            close()
        end
    end

    -- How a key was: the word, the button, and where on the gauge (seconds off the line, less than 0 too early).
    local function judge(view: View, lane: number, q: number, word: string, off: number?)
        view.word, view.word_q, view.word_at, view.aim = word, q, clock, off
        view.fx[lane] = { q = q, at = clock }
    end

    local function press(lane: number)
        if v == nil or v.stage ~= "round" or v.t < M.QUIET - 0.5 then return end
        local slot = M.ROUNDS[v.n].slot
        local best, off = 0, M.GOOD
        for i = math.max(1, math.floor((v.t - M.GOOD) / slot)), math.ceil((v.t + M.GOOD) / slot) + 1 do
            local d = math.abs((i - 1) * slot - v.t)
            if v.got[i] == nil and string.sub(v.keys, i, i) == LANES[lane] and d <= off then best, off = i, d end
        end
        if best == 0 then
            v.mine = math.max(0, v.mine - M.WRONG)
            v.run = 0
            judge(v, lane, -1, "Wrong!")
            say("ballo wrong")
            return
        end
        local q = if off <= M.PERFECT then 2 else 1
        v.got[best] = q
        v.run, v.last = M.row(v.keys, v.run, v.last, best), math.max(v.last, best)
        v.mine += M.POINTS[q] + M.bonus(v.run)
        local by = v.t - (best - 1) * slot
        v.off, v.hits = v.off + by, v.hits + 1
        judge(v, lane, q, if q == 2 then "Perfect!" elseif by < 0 then "Good, a bit early" else "Good, a bit late", by)
        say(`ballo hit {v.n} {best} {q}`)
    end

    -- The song is heard later or sooner than it was thought: the keys move with it, at once.
    local function shift(by: number)
        if v == nil then return end
        local new = math.clamp(math.floor((delay + by) * 100 + 0.5) / 100, 0, M.LATEST)
        v.t -= new - delay
        delay = new
        v.off, v.hits = 0, 0
        say(`ballo delay {math.floor(delay * 1000 + 0.5)}`)
    end

    local function input(action: string)
        if v == nil then return end
        if action == "key_1" then shift(-0.01) elseif action == "key_2" then shift(0.01) end
        for i, k in LANES do
            if action == "key_" .. k then press(i) end
        end
        if action == "mouse_left" then             -- a row touched: a phone has no keys
            local x, y = core.hud.mouse()
            if x and y and x > 0.5 and y > TOP then press(math.clamp(1 + math.floor((y - TOP) / (1 - TOP) * 4), 1, 4)) end
        end
    end

    local function tick(dt: number)
        clock += dt
        if v == nil then return end
        v.t += dt
        if v.stage == "round" then
            local slot = M.ROUNDS[v.n].slot
            for i = 1, math.min(#v.keys, math.floor((v.t - M.GOOD) / slot) + 1) do
                local lane = table.find(LANES, string.sub(v.keys, i, i))
                if lane and v.got[i] == nil then
                    v.got[i] = 0
                    if i > v.last then v.run = 0 end
                    judge(v, lane, 0, "Missed")
                end
            end
        end
        if v.t > M.ROUNDS[v.n].len + 10 then close() end        -- the server has gone quiet
    end

    -- Round a button, k from 0 to 1 as it goes by: on the line two golden frames and eight cubes that fly off, near it
    -- one green frame, missed a grey one that closes in. Each has a shape of its own, not only a colour.
    local function burst(x: number, y: number, asp: number, q: number, k: number)
        local c = JUDGED[q]
        local a = math.floor(255 * (1 - k))
        local out = 1 - (1 - k) * (1 - k)      -- quick at first
        local function frame(size: number, thick: number)
            for _, s in { -0.5, 0.5 } do
                core.hud.rect(x, y + s * size, size + thick, thick, c[1], c[2], c[3], a)
                core.hud.rect(x + s * size / asp, y, thick, size - thick, c[1], c[2], c[3], a)
            end
        end
        if q == 2 then
            frame(0.066 + 0.075 * out, 0.008)
            frame(0.066 + 0.035 * out, 0.005)
            for i = 0, 7 do
                local r, turn = 0.04 + 0.075 * out, i * math.pi / 4 + 0.4
                local size = 0.016 * (1 - 0.6 * k)
                core.hud.rect(x + math.cos(turn) * r / asp, y + math.sin(turn) * r, size, size, 255, 245, 190, a)
            end
        elseif q == 1 then
            frame(0.066 + 0.03 * out, 0.006)
        elseif q == 0 then
            frame(0.090 - 0.026 * out, 0.004)
        end
    end

    -- One dancer's four rows, in the half of the screen that starts at x0.
    local function rows(view: View, x0: number, asp: number, how: (number) -> number?, fx: Fx)
        local slot = M.ROUNDS[view.n].slot
        local line = x0 + 0.07
        local high = (1 - TOP) / 4
        for i, c in COLOURS do
            local y = TOP + high * (i - 0.5)
            core.hud.rect(x0 + 0.25, y, asp / 2 - 0.03, 0.004, 255, 255, 255, 45)
            local f = fx[i]
            local k = if f then (clock - f.at) / BURST else 1
            local x = line
            if f and k < 1 then
                -- The button in the colour of how it went; one pressed for nothing shakes its head.
                c = JUDGED[f.q]
                if f.q == -1 then x += 0.008 * math.sin(k * 25) * (1 - k) / asp end
            end
            core.hud.rect(x, y, 0.062, 0.062, c[1], c[2], c[3], 255)
            core.hud.rect(x, y, 0.052, 0.052, 25, 14, 32, 255)
            if f and k < 1 and f.q ~= 0 then
                core.hud.rect(x, y, 0.052, 0.052, c[1], c[2], c[3], math.floor(200 * (1 - k)))
                c = { 255, 255, 255 }
            end
            core.hud.text(x, y, `\{key:{LANES[i]}}`, 0.03, 1, c[1], c[2], c[3], 255)
        end
        for i = math.max(1, math.floor((view.t - 0.35) / slot)), math.min(#view.keys, math.ceil((view.t + AHEAD) / slot) + 1) do
            local lane = table.find(LANES, string.sub(view.keys, i, i))
            local dt = (i - 1) * slot - view.t
            if lane and dt <= AHEAD and dt > -0.35 then
                local c, q = COLOURS[lane], how(i)
                local y = TOP + high * (lane - 0.5)
                local x = line + dt / AHEAD * 0.40
                if q == nil or q == 0 then         -- one taken is gone, and the button shows it
                    local late = q == 0
                    core.hud.rect(x, y, 0.05, 0.05, if late then 110 else c[1], if late then 60 else c[2], if late then 70 else c[3],
                                  math.floor(255 * math.clamp(1 + dt / 0.35, 0, 1)))
                    core.hud.text(x, y, `\{key:{LANES[lane]}}`, 0.028, 1, 20, 10, 25, 255)
                end
            end
        end
        for i, f in fx do
            local k = (clock - f.at) / BURST
            if k < 1 then burst(line, TOP + high * (i - 0.5), asp, f.q, math.max(0, k)) end
        end
    end

    local function late(y: number)
        core.hud.text(0.5, y, "{key:1} {key:2}: sound delay, " .. math.floor(delay * 1000 + 0.5) .. " ms", 0.028, 1, 255, 255, 255, 200)
    end

    core.hud.pass("ogre:ballo", 1000, function()
        local view = v
        if view == nil then return end
        local asp = core.hud.aspect()
        aim(1, view.cams[1], 1.5, 55)
        aim(2, view.cams[2], 0.5, 52)
        core.hud.rect(0.5, 0.5, asp, 1, 18, 10, 24, 255)
        core.hud.camera(1, 0.25, TOP / 2, asp / 2 - 0.008, TOP)
        core.hud.camera(2, 0.75, TOP / 2, asp / 2 - 0.008, TOP)

        local slot = M.ROUNDS[view.n].slot
        local playing = view.stage == "round"
        local tall = if playing then 1 else TOP
        core.hud.rect(0.5, tall / 2, 0.008, tall, 255, 220, 120, 255)
        local done = math.floor(view.t / slot) + 1
        local his = if playing then view.his0 + M.points(view.his, done) else view.his0
        core.hud.rect(0.5, 0.045, asp, 0.09, 18, 10, 24, 170)
        core.hud.text(0.02, 0.045, "L'Orco Tarantolone", 0.034, 0, 255, 170, 200, 255)
        core.hud.text(0.40, 0.045, tostring(his), 0.05, 2, 255, 255, 255, 255)
        core.hud.text(0.98, 0.045, "You", 0.034, 2, 150, 220, 255, 255)
        core.hud.text(0.60, 0.045, tostring(view.mine), 0.05, 0, 255, 255, 255, 255)
        core.hud.text(0.5, 0.032, M.NAMES[view.n], 0.034, 1, 255, 220, 120, 255)
        core.hud.text(0.5, 0.068, `{view.n} / 3`, 0.026, 1, 255, 255, 255, 200)

        if playing then
            local his_fx: Fx = {}
            for i = math.max(1, done - math.ceil(BURST / slot)), math.min(#view.his, done) do
                local lane, q = table.find(LANES, string.sub(view.keys, i, i)), tonumber(string.sub(view.his, i, i))
                if lane and q then his_fx[lane] = { q = q, at = clock - (view.t - (i - 1) * slot) } end
            end
            rows(view, 0, asp, function(i) return if (i - 1) * slot <= view.t then tonumber(string.sub(view.his, i, i)) else nil end, his_fx)
            rows(view, 0.5, asp, function(i) return view.got[i] end, view.fx)
            local since = clock - view.word_at
            local fade = math.min(1, 2 * (1 - since / 0.9))
            if fade > 0 then
                local c, a = JUDGED[view.word_q], math.floor(255 * fade)
                local big = (if view.word_q == 2 then 0.06 else 0.045) + 0.02 * math.max(0, 1 - since / 0.12)
                core.hud.rect(0.75, TOP - 0.065, asp / 2 - 0.008, 0.13, 18, 10, 24, math.floor(170 * fade))
                core.hud.text(0.75, TOP - 0.085, view.word, big, 1, c[1], c[2], c[3], a)
                -- The gauge: the line in the middle, too early on its left and too late on its right.
                local off = view.aim
                if off then
                    local wide = 0.36
                    local g, p = JUDGED[1], JUDGED[2]
                    core.hud.rect(0.75, TOP - 0.03, wide, 0.012, g[1], g[2], g[3], math.floor(150 * fade))
                    core.hud.rect(0.75, TOP - 0.03, wide * M.PERFECT / M.GOOD, 0.012, p[1], p[2], p[3], math.floor(220 * fade))
                    core.hud.rect(0.75 + off / M.GOOD * wide / 2 / asp, TOP - 0.03, 0.007, 0.034, 255, 255, 255, a)
                end
            end
            if view.run >= 3 then
                local ten = M.bonus(view.run) > 0
                local much = if ten then 0.055 else 0.036
                core.hud.text(0.75, 0.13, `{view.run} in a row`, much, 1, 255, 220, 120, 255)
                if ten then core.hud.text(0.75, 0.18, `+{M.BONUS}`, 0.045, 1, 170, 255, 120, 255) end
            end
            if view.t < M.QUIET then
                core.hud.text(0.5, 0.34, tostring(math.ceil(M.QUIET - math.max(0, view.t))), 0.16, 1, 255, 255, 255, 255)
                core.hud.text(0.5, 0.46, "Press each key when it reaches the line", 0.036, 1, 255, 255, 255, 255)
                core.hud.text(0.5, 0.51, "{key:ogre:ballo}: give up", 0.028, 1, 255, 255, 255, 200)
                late(0.56)
            end
        else
            local ahead = view.mine > view.his0
            core.hud.text(0.5, 0.80, if view.n < #M.ROUNDS then (if ahead then "You are ahead!" else "He is ahead!")
                elseif ahead then "You win the dance-off!" else "The ogre wins the dance-off!", 0.06, 1,
                if ahead then 170 else 255, if ahead then 255 else 150, 140, 255)
            if view.n < #M.ROUNDS then
                core.hud.text(0.5, 0.86, "Get ready for the next dance", 0.034, 1, 255, 255, 255, 220)
                -- ponytail: from the keys taken alone, so more than GOOD off the sound it has nothing to say.
                local off = if view.hits >= 8 then math.floor(view.off / view.hits * 1000 + 0.5) else 0
                if off >= 20 then
                    core.hud.text(0.5, 0.91, `You press {off} ms late: raise the sound delay`, 0.028, 1, 255, 220, 120, 255)
                elseif off <= -20 then
                    core.hud.text(0.5, 0.91, `You press {-off} ms early: lower the sound delay`, 0.028, 1, 255, 220, 120, 255)
                end
                late(0.95)
            end
        end
    end)

    return heard, tick, input, function(): boolean return v ~= nil end
end

return M
