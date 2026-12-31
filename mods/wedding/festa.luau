--!strict
-- What a player's machine draws of the wedding (init.luau): the arch and the chairs, the guests, the bride
-- and the groom, and what each says, as tempi.luau has it. The server says where it is and how far on.
-- Everything is drawn here and nothing is put in the world: the plaza stays as whoever builds on it left it.
local S = require("./tempi")
local tr = core.hud.tr or function(text: string): string return text end
local fx, box = core.render.fx, core.render.box
local on = false
local X, Y, Z = 0.0, 0.0, 0.0               -- the middle of the aisle, on the ground; the arch is towards -z
local state, fate, t = "", "", -1.0
local clock, seen = 0.0, 0.0
local guest = false                         -- the dancing ogre has come
local near = 99.0                           -- how far the one who looks is
local idle_t, idle_k = 0.0, 0               -- what is said when nothing happens
local ids: { [string]: number } = {}
local function model(name: string): number
    local m = ids[name]
    if m == nil or m == 0 then
        m = core.model_id("wedding:" .. name) or 0
        ids[name] = m
    end
    return m
end
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    if w[1] == "via" then on = false
    elseif w[1] == "festa" then
        on = true
        seen = clock
        X, Y, Z = (tonumber(w[2]) or 0) + 0.5, tonumber(w[3]) or 0, (tonumber(w[4]) or 0) + 0.5
        state, fate, guest = w[5], w[6], w[8] == "1"
        local at = tonumber(w[7]) or -1
        if at < 0 or t < 0 or math.abs(at - t) > 0.6 then t = at end
    end
end)
core.event.on("core:tick", function(ev)
    clock += ev.dt
    if not on then return end
    if clock - seen > 6 then on = false end
    if t >= 0 then t += ev.dt end
    local x, y, z = core.player_pos(1)
    near = if x then math.sqrt((x - X) ^ 2 + (z - Z) ^ 2 + (y - Y) ^ 2) else 99
    idle_t += ev.dt
    if idle_t > 13 then idle_t, idle_k = 0, idle_k + 1 end
end)

local function to(ax: number, az: number, bx: number, bz: number): number return math.atan2(ax - bx, az - bz) end
local function ease(a: number, b: number): number
    local k = math.clamp((t - a) / (b - a), 0, 1)
    return k * k * (3 - 2 * k)
end
local function put(name: string, x: number, z: number, yaw: number, clip: string?, up: number?, scale: number?, alpha: number?, at: number?, clip2: string?, at2: number?, mix: number?)
    core.render.model(model(name), X + x, Y + (up or 0), Z + z, yaw, scale or 1, 0, 0, 0, (alpha or 255) / 255, nil, clip or "idle", at or clock, clip2, at2 or 0, mix or 0)
end
-- Nobody looks elsewhere all at once: what they face they turn to, this many radians a second.
local TURNING = 7.0
local faced = {} :: { [string]: { yaw: number, at: number } }
local function turns(who: string, yaw: number): number
    local was = faced[who]
    if was == nil or clock - was.at > 0.5 then
        faced[who] = { yaw = yaw, at = clock }
        return yaw
    end
    local most = TURNING * (clock - was.at)
    was.yaw += math.clamp((yaw - was.yaw + math.pi) % (2 * math.pi) - math.pi, -most, most)
    was.at = clock
    return was.yaw
end
-- Nor is one thing done right after another: out of the last clip, where it was left, in a fifth of a second.
local PASSING = 0.2
type Doing = { clip: string, at: number, seen: number, last: string?, last_at: number, since: number }
local doing = {} :: { [string]: Doing }
local function passes(who: string, clip: string, at: number): (string?, number, number)
    local d = doing[who]
    if d == nil or clock - d.seen > 0.5 then
        doing[who] = { clip = clip, at = at, seen = clock, last = nil, last_at = 0, since = 0 } :: Doing
        return nil, 0, 0
    end
    if d.clip ~= clip then d.last, d.last_at, d.since, d.clip = d.clip, d.at, clock, clip end
    d.at, d.seen = at, clock
    local left = 1 - (clock - d.since) / PASSING
    if d.last == nil or left <= 0 then return nil, 0, 0 end
    return d.last, d.last_at, left
end
local saying, saying_t = "", 0.0
-- A face is a piece worn on the head: it has no clips, so it is drawn on the skeleton of whoever has it on.
local function worn(who: string, x: number, z: number, yaw: number, look: string, up: number?, on: string?, clip: string, at: number, clip2: string?, at2: number?, mix: number?)
    if on == nil then return end
    local blinks = (clock + #who * 1.7) % 4.3 < 0.13
    local talks = saying == who and saying_t < 3.4 and clock % 0.3 < 0.15
    for _, piece in { `{who}_eyes_{if blinks then "shut" else look}`, `{who}_mouth_{if talks then "open" else look}` } do
        core.render.model(model(piece), X + x, Y + (up or 0), Z + z, yaw, 1, 0, 0, 0, 1, nil, clip, at, clip2, at2 or 0, mix or 0, model(on))
    end
end
-- Somebody with a face: `body` the model, `who` whose eyes and mouth.
local function person(body: string, who: string, x: number, z: number, yaw: number, clip: string, look: string, up: number?, alpha: number?, since: number?)
    -- Each a little out of step, by who they are: by where they stand, whoever walks went at another pace.
    -- Not what is done once: that goes by how long ago it began.
    local at = since or clock + #who * 1.37
    local last, last_at, left = passes(who, clip, at)
    put(body, x, z, yaw, clip, up, nil, alpha, at, last, last_at, left)
    worn(who, x, z, yaw, look, up, if (alpha or 255) < 40 then nil else body, clip, at, last, last_at, left)
end
-- And one who dances: their own body on a skeleton that does (tools/make_nozze_clips.py), one step passing into another.
local function dances(body: string, who: string, x: number, z: number, yaw: number, look: string, up: number, clip: string, at: number, clip2: string?, at2: number?, mix: number?)
    local on = "ballo_" .. body
    core.render.model(model(body), X + x, Y + up, Z + z, yaw, 1, 0, 0, 0, 1, nil, clip, at, clip2, at2 or 0, mix or 0, model(on))
    worn(who, x, z, yaw, look, up, on, clip, at, clip2, at2, mix)
end

local PETAL = { { 255, 236, 240 }, { 255, 206, 220 }, { 255, 250, 244 }, { 244, 226, 255 } }
local function flower(x: number, y: number, z: number, s: number, k: number)
    local c = PETAL[k % 4 + 1]
    box(X + x, Y + y, Z + z, s, s, s, c[1], c[2], c[3], 255)
    box(X + x, Y + y, Z + z + s * 0.52, s * 0.4, s * 0.4, 0.04, 255, 206, 100, 255)
end
local function arch()
    for side = -1, 1, 2 do
        box(X + side * 1.9, Y + 1.5, Z - 6.2, 0.26, 3, 0.26, 236, 228, 216, 255)
        box(X + side * 1.9, Y + 1.5, Z - 7.2, 0.26, 3, 0.26, 236, 228, 216, 255)
    end
    for k = 0, 12 do
        local a = k / 12 * math.pi
        for q = 0, 1 do box(X + math.cos(a) * 1.9, Y + 3 + math.sin(a) * 1.25, Z - 6.2 - q, 0.5, 0.24, 0.24, 236, 228, 216, 255) end
        flower(math.cos(a) * 2.05, 3.05 + math.sin(a) * 1.4, -5.95, 0.3 + 0.1 * (k % 3), k)
        if k % 2 == 0 then box(X + math.cos(a) * 2.2, Y + 2.9 + math.sin(a) * 1.4, Z - 6.0, 0.34, 0.2, 0.2, 96, 140, 84, 255) end
    end
    for side = -1, 1, 2 do
        for k = 0, 9 do flower(side * (1.9 + math.sin(k * 2.3) * 0.2), 0.25 + k * 0.3, -6.0 + math.cos(k * 1.7) * 0.12, 0.2 + 0.07 * (k % 3), k + side) end
    end
end
local function chair(x: number, z: number)
    box(X + x, Y + 0.46, Z + z, 0.52, 0.07, 0.5, 246, 242, 234, 255)
    box(X + x, Y + 0.84, Z + z + 0.24, 0.52, 0.7, 0.06, 246, 242, 234, 255)
    for a = -1, 1, 2 do for b = -1, 1, 2 do box(X + x + a * 0.22, Y + 0.22, Z + z + b * 0.21, 0.06, 0.44, 0.06, 214, 204, 190, 255) end end
end
local function place(chairs: boolean)
    arch()
    if not chairs then return end
    -- The aisle, and what is strewn on it.
    box(X, Y + 0.02, Z + 1.6, 1.9, 0.03, 15.2, 250, 246, 240, 255)
    for k = 0, 45 do
        local c = PETAL[k % 4 + 1]
        box(X + ((k * 0.618) % 1 - 0.5) * 2.6, Y + 0.05, Z - 5.6 + (k * 0.377) % 1 * 14.6, 0.13, 0.02, 0.11, c[1], c[2], c[3], 255)
    end
    for row = 0, 2 do
        for side = -1, 1, 2 do
            for k = 0, 2 do chair(side * (1.75 + k * 0.9), -1.4 + row * 2.1) end
        end
    end
    -- One of them is taken, by somebody who is not coming.
    -- Laid over the back, the sleeves down.
    core.render.model(model("camice"), X + 1.75, Y + 0.02, Z - 1.12, math.pi, 0.86, 0.10, 0, 0, 1)
    flower(1.75, 0.56, -1.5, 0.14, 1)
end

local function guests()
    local late = t >= S.BOMB and t < S.TURN
    local lx, lz = 0.0, -5
    if t >= S.WALK - 1 and t < S.THERE then lz = 9.6 - 14.2 * ease(S.WALK, S.THERE) end
    if late then lz = -20 end               -- up at it
    local glad = t >= 60
    local moved = fate == "go" and t >= S.TURN
    local look = if moved then "sad" elseif glad then "happy" else "plain"
    if t >= S.DANCE + 6 and t < S.TURN - 1.5 then
        -- They have left the chairs: to the sides of the carpet, and in time. Who sat behind goes out between
        -- the rows and stays past the last chair: nearer they danced through one.
        local k = ease(S.DANCE + 6, S.DANCE + 8) * (1 - ease(S.TURN - 3, S.TURN - 1.5))
        local u = t - S.DANCE
        dances("vela", "vela", -1.75 - 2.85 * k, 0.2 - 0.6 * k, turns("vela", to(-4.6, -0.4, 0, -3.6)), "happy", 0, "tarantella", u)
        dances("bruno", "bruno", -2.7 - 0.9 * k, -1.95 - 0.7 * k, turns("bruno", to(-3.6, -2.7, 0, -3.6)), look, 0, "tarantella", u * 0.5)
        dances("pepe", "pepe", -1.75 - 1.1 * k, -1.95 - 2.2 * k, turns("pepe", to(-2.9, -4.2, 0, -3.6) + math.max(0, u - 12) * 1.6 * k), "happy", 0, "tarantella", u * 1.5)
        put("dado", 2.7 + 1.8 * k, 0.2 - 0.6 * k, turns("dado", to(4.5, -0.4, 0, -3.6) + math.sin(u * math.pi) * 0.5), "saluta", math.abs(math.sin(u * math.pi)) * 0.12)
        return
    end
    person("vela", "vela", -1.75, 0.2, turns("vela", to(-1.75, 0.2, lx, lz)), if late then "point" else "idle", if moved then "sad" else "happy")
    person("bruno", "bruno", -2.7, -1.95, turns("bruno", to(-2.7, -1.95, lx, lz)), "idle", look)
    -- The bomb leaves his hand at S.BOMB, two fifths of a second into the throw; and when it has gone off, he cheers.
    local swing, cheers = t - S.BOMB + 0.4, t - S.BURST - 0.3
    if swing > 0 and swing < 1.2 then person("pepe", "pepe", -1.75, -1.95, turns("pepe", to(-1.75, -1.95, 0, -20)), "bom_lancia", look, 0, nil, swing)
    elseif late and cheers > 0 then person("pepe", "pepe", -1.75, -1.95, turns("pepe", to(-1.75, -1.95, lx, lz)), "bom_esulta", look, 0, nil, cheers)
    else person("pepe", "pepe", -1.75, -1.95, turns("pepe", to(-1.75, -1.95, lx, lz)), "idle", look, 0) end
    put("dado", 2.7, 0.2, turns("dado", to(2.7, 0.2, lx, lz)), if saying == "dado" then "talk" elseif late then "saluta" else "idle")
end
-- The dancing ogre, if the village forgave him: past the chairs, on whatever ground there is, small steps for his size.
local OX, OZ = 10.5, -3.5
local under, under_at, under_t = 0.0, "", -9.0
local function ogre()
    if not guest then return end
    local key = `{X} {Z}`
    if key ~= under_at or clock > under_t + 5 then
        under_at, under_t = key, clock
        local _, _, _, d = core.raycast(X + OX, Y + 14, Z + OZ, 0, -1, 0, 24)
        under = if d then 14 - d else 0
    end
    local clip = "seduto"
    if state == "won" and t >= 0 then
        if t < 2 then clip = "idle"
        elseif t >= 60 and t < 65 then clip = "inchino"
        elseif t >= 65 and t < S.DANCE then clip = "festa"
        elseif t >= S.DANCE and t < S.DANCE + 14 then clip = "valzer"
        elseif t >= S.DANCE + 14 and t < S.TURN - 1 then clip = "tarantella"
        elseif t >= S.TURN and fate == "stay" then clip = "festa" end
    elseif state == "wed" and fate == "stay" then clip = "idle" end
    core.render.model(core.model_id("ogre:ogre") or 0, X + OX, Y + under, Z + OZ, to(OX, OZ, 0, -4.2), 0.72, 0, 0, 0, 1, nil, clip, if t > 0 then t else clock)
    if clip == "festa" or clip == "tarantella" then
        for k = 0, 11 do
            local u = (clock * 0.4 + k / 12) % 1
            local c = PETAL[k % 4 + 1]
            box(X + OX + math.cos(k * 2.4) * (1 + 2.5 * u), Y + under + 5.5 + 3 * u - 6 * u * u, Z + OZ + math.sin(k * 2.4) * (1 + 2.5 * u), 0.16, 0.06, 0.14, c[1], c[2], c[3], 255)
        end
    end
end
-- Pepe's: up, and for once it is what he meant.
local AFTER: { number } = { 0, 1.1, 2.0, 3.3 }
local function bomb()
    if t < S.BOMB then return end
    if t < S.BURST then
        local k = (t - S.BOMB) / (S.BURST - S.BOMB)
        local x, y, z = -1.75 + 1.4 * k, 1.2 + 10 * (1 - (1 - k) ^ 2), -1.4 - 6 * k
        put("bomba", x, z, t * 6, nil, y)
        fx("sparks", X + x, Y + y + 0.5, Z + z, 0.7, 255, 200, 90, 255, t * 3 % 1)
        return
    end
    for n = 0, 3 do
        local u = t - S.BURST - AFTER[n + 1]
        if u < 0 or u > 7 then continue end
        local cx, cy, cz = X + ({ -0.3, -7, 6, 0 })[n + 1], Y + ({ 11, 9.5, 10, 13 })[n + 1], Z + ({ -7.4, -10, -9, -12 })[n + 1]
        if u < 0.5 then fx("glow", cx, cy, cz, 9 * (1 - u), 255, 240, 220, 255 * (1 - u * 2) // 1, 0.2) end
        local out = 5.5 * (1 - math.exp(-u * 2.4))
        local a = 255 * math.clamp((7 - u) / 3, 0, 1) // 1
        for k = 0, 89 do
            local c = PETAL[(k + n) % 4 + 1]
            local h = 1 - 2 * (k + 0.5) / 90
            local r, q = math.sqrt(1 - h * h), k * 2.39996
            box(cx + math.cos(q) * r * out + math.sin(u * 1.6 + k) * 0.25 * u * 0.4, cy + h * out - 0.42 * u * u * 0.9, cz + math.sin(q) * r * out, 0.27, 0.1, 0.23, c[1], c[2], c[3], a)
        end
    end
    -- And it snows petals for a while.
    local a = 255 * math.clamp((S.TURN + 8 - t) / 5, 0, 1) * math.clamp((t - S.BURST - 2) / 2, 0, 1)
    if a > 1 then
        for k = 0, 109 do
            local u = (clock * 0.11 + k * 0.6180) % 1
            local c = PETAL[k % 4 + 1]
            box(X + ((k * 0.377) % 1 - 0.5) * 16 + math.sin(clock + k) * 0.5, Y + 9 * (1 - u), Z + ((k * 0.713) % 1 - 0.5) * 20, 0.13, 0.05, 0.11, c[1], c[2], c[3], a // 1)
        end
    end
end
local function ring(x: number, y: number, z: number, s: number)
    for k = 0, 11 do
        local a = k / 12 * 2 * math.pi
        box(x + math.cos(a) * s, y + math.sin(a) * s, z, s * 0.42, s * 0.42, s * 0.42, 255, 212, 110, 255)
    end
end
local function feast()
    -- She who counts, under the arch; and later, going.
    local walk = if fate == "stay" then ease(136, 144) else ease(S.LEAVE, S.GONE)
    local away = 255 * (1 - math.clamp((walk - 0.55) / 0.45, 0, 1)) // 1
    if away > 0 then
        local z = -6.7 - 9 * walk
        local clip = if walk > 0 then "walk" elseif t > S.TURN - 1 then "clessidra" else "idle"
        put("morte", 0, z, if walk > 0 then 0 else math.pi, clip, nil, nil, away)
    end
    -- The bride down the aisle, the groom who waits for her.
    local up = ease(S.WALK, S.THERE)
    local together = ease(61.5, 64)
    local sx, sz = 0.75 - 0.25 * together, 9.6 - 14.6 * up
    local gx, gz = -0.75 + 0.25 * together, -5.0
    local wed = t >= 64
    local dance = t >= S.DANCE and t < S.TURN - 1
    local sy: number, gy: number = 0.0, to(gx, gz, 0.2, 9)
    if up >= 1 then sy = to(sx, sz, gx, gz) gy = to(gx, gz, sx, sz) elseif t > S.WALK then gy = to(gx, gz, sx, sz) end
    if dance then
        -- In hold, a quarter round every bar, about a middle that goes round before the arch.
        local u = t - S.DANCE
        local k = ease(S.DANCE, S.DANCE + 1.2) * (1 - ease(S.TURN - 2.2, S.TURN - 1))
        local now, was, from, before = "valzer", nil :: string?, 0.0, 0.0
        for _, s in S.STEPS do if u >= s[1] :: number then was, before, now, from = if s[1] == 0 then nil else now, from, s[2] :: string, s[1] :: number end end
        local mix = if was then 1 - math.clamp((u - from) / 0.4, 0, 1) else 0
        local bars = 0.0
        for _, s in S.STEPS do
            -- Only a waltz turns them.
            local n = s[1] :: number
            if s[2] == "valzer" then
                local b = math.clamp(u - n, 0, if n == 0 then 10 elseif n == 14 then 8 else 4) / 2
                local f = b % 1
                bars += b // 1 + f * f * (3 - 2 * f)
            end
        end
        local a = bars * math.pi / 2
        local mx, mz = 0.55 * math.sin(a / 4) * k, -5.0 + 1.5 * k
        local r = 0.5 + (0.31 - 0.5) * k
        gx, gz, sx, sz = mx - r * math.cos(a), mz + r * math.sin(a), mx + r * math.cos(a), mz - r * math.sin(a)
        gy = to(gx, gz, sx, sz)
        sy = to(sx, sz, gx, gz)
        if k > 0.98 then
            local at, at2 = u - from, u - before
            if now == "casque" then at = math.min(at, 2.95) end
            dances("tobia", "tobia", gx, gz, gy :: number, "happy", 0, now, at, was, at2, mix)
            dances("sposa", "lisandra", sx, sz, sy, "happy", 0, now, at, was, at2, mix)
            guests()
            ogre()
            bomb()
            return
        end
    end
    local alpha = 255
    local sclip = if t >= S.WALK and up < 1 then "walk" elseif wed or up >= 1 then "calma" else "idle"
    local gclip = "idle"
    if fate == "go" and walk > 0 then
        sx, gx, sz, gz = 0.42, -0.42, -5 - 9.5 * walk, -5 - 9.5 * walk
        sy, gy, sclip, gclip = 0, 0, "walk", "walk"
        alpha = away
    end
    if alpha > 0 then
        if t >= S.WALK - 0.5 then person("sposa", "lisandra", sx, sz, sy, sclip, if t > 55 then "happy" else "plain", nil, alpha) end
        person("tobia", "tobia", gx, gz, gy :: number, gclip, if t > S.WALK then "happy" else "plain", nil, alpha)
    end
    if t >= 61.5 and t < 70 then
        local k: number = math.min(1, (t - 61.5) / 1.5, (70 - t) / 1.5)
        ring(X, Y + 1.5 + 0.5 * k, Z - 4.8, 0.16 * k)
        fx("glow", X, Y + 1.5 + 0.5 * k, Z - 4.8, 1.3 * k, 255, 220, 140, 190 * k // 1, 0.2)
    end
    if walk > 0 and fate == "go" then
        -- What they walk into.
        local k = math.min(1, walk * 3) * math.clamp((149 - t) / 4, 0, 1)
        fx("glow", X, Y + 1.6, Z - 15.5, 7 * k, 220, 236, 255, 230 * k // 1, 0.2)
        for n = 0, 30 do
            local u = (clock * 0.25 + n * 0.071) % 1
            box(X + math.cos(n * 2.4) * (0.5 + 2.4 * u), Y + 0.3 + 6 * u, Z - 14 + math.sin(n * 2.4) * (0.5 + 2.4 * u), 0.11, 0.11, 0.11, 214, 236, 255, 235 * (1 - u) * k // 1)
        end
    end
    guests()
    ogre()
    bomb()
end
-- What is left of them, where they stood.
local function left(a: number)
    core.render.model(model("falce"), X - 1.15, Y + 1.0, Z - 5.5, 0.5, 1.15, 1.42, 0, 0, a / 255)
    for k = 0, 5 do box(X + 0.2 + k * 0.17, Y + 0.07 + (k % 2) * 0.03, Z - 5.2 + math.sin(k * 1.3) * 0.1, 0.24, 0.06, 0.62, 246, 244, 250, a) end
    if a > 200 then ring(X + 0.62, Y + 0.3, Z - 5.2, 0.09) end
    fx("glow", X + 0.62, Y + 0.32, Z - 5.2, 0.5, 255, 220, 140, 150 * a // 255, 0.2)
end

core.render.pass("wedding:festa", 101, function()
    if not on or near > 110 then return end
    local line = if state == "won" and t >= 0 then (S.says(t, fate, guest)) else nil
    saying = if line then line.who else ""
    saying_t = if line then t - line.t else 9
    if state == "won" then
        place(true)
        if t < 0 then
            put("morte", 0, -6.7, math.pi, "idle")
            person("tobia", "tobia", -0.75, -5.0, to(-0.75, -5, 0.2, 9), "idle", "plain")
            guests()
            ogre()
        else
            feast()
            if fate == "go" and t > S.GONE then left(255 * math.min(1, (t - S.GONE) / 1.5) // 1) end
        end
    else
        place(false)
        if fate == "go" then left(255)
        else
            local px, _, pz = core.player_pos(1)
            local to_x, to_z = 0.0, 6.0
            if px and near < 9 then to_x, to_z = px - X, pz - Z end
            person("sposa", "lisandra", 0.6, -4.9, to(0.6, -4.9, to_x, to_z), "calma", "happy")
            person("tobia", "tobia", -0.6, -4.9, to(-0.6, -4.9, to_x, to_z), "idle", "happy")
            ogre()
        end
    end
end)
core.hud.pass("wedding:festa", 91, function()
    if not on or near > 26 then return end
    local text: string, a: number = "", 1.0
    if state == "won" and t >= 0 then
        local line, u = S.says(t, fate, guest)
        if line then text, a = line.say, math.clamp(math.min((u or 0) * 4, (6 - (u or 0)) * 2), 0, 1) end
    elseif near < 8 then
        if state == "wed" and fate == "go" then text = S.LEFT
        elseif idle_t < 6 then
            local list = if state == "won" then S.WAITING else S.AFTER
            text, a = list[idle_k % #list + 1], math.clamp(math.min(idle_t * 4, (6 - idle_t) * 2), 0, 1)
        end
    elseif state == "won" and t < 0 and near < 24 then text = "Percorri il tappeto bianco: aspettano solo te" end
    if text == "" then return end
    text = tr(text)
    local y = core.hud.above(0.80) - 0.03
    local lit = a :: number
    core.hud.rect(0.5, y + 0.001, (utf8.len(text) or 80) * 0.013 + 0.05, 0.046, 8, 5, 14, 170 * lit // 1)
    core.hud.text(0.5, y, text, 0.024, 1, 244, 238, 255, 255 * lit // 1)
end)
return {}
