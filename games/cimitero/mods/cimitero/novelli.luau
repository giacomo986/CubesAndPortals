--!strict
-- The Novelli: a dead pair that has not stopped waltzing since the wedding.
--
-- They go round in three beats, and each shields the other. For the first two
-- the one with its back to you is open, and there is a glow between its
-- shoulders; on the third they turn, blades glance off the turning, and it is
-- the other's back. Every few bars he dips her -- the glint, the sound -- and on
-- the third beat throws her out, heel first; until she is back both are open.
--
-- An "affondo" on the first beat goes between them and parts them: they look for
-- each other with open arms, and are only two dead people till they meet.
--
-- One brought to its knee stays there a moment. Bring down the other in that
-- time and they finish their turn, bow and fall together. Else it falls alone,
-- and the one that is left takes up its arm and has nothing to wait for.
local N = {}

local BEAT = 0.5
local SIDE = 0.30             -- half of what is between them as they dance
local KNEELS = 3.6            -- how long one waits on its knee
local HP = 40

local MANO = "cimitero:mano"
core.register_item(MANO, 1, "", 1, 3.0, "", 6, "", 0, 0)
core.register_model("cimitero:mano_held", "mano_held.gltf")

-- The sound ones and the half undone, who are the same to the eye but for the cracks.
local BROKEN: { [string]: string } = { ["cimitero:novello"] = "cimitero:novello_rotto", ["cimitero:novella"] = "cimitero:novella_rotta" }
for _, m in { { "novello", 3.0 }, { "novella", 3.0 }, { "novello_rotto", 5.4 }, { "novella_rotta", 5.4 } } :: { { any } } do
    local name = "cimitero:" .. m[1]
    core.register_mob(name, core.register_model(name, m[1] .. ".gltf"), HP, m[2], "worker", 0, 1, 1, "", 1, nil, false, nil, false, "mod:never")
    core.mob_voice(name, "mobs:skeleton")
end

type Body = {
    id: number, he: boolean, does: string, t: number, clip: string, held: string, y: number, still: number, out: number, spent: boolean,
    after: (() -> ())?, fx: number, fz: number, hits: number, rests: number, blows: number, broken: boolean, sent: number,
}
type Pair = {
    he: Body, she: Body, does: string, t: number, x: number, y: number, z: number, a: number, from: number, beat: number, bars: number,
    rests: number, p: number, hitter: number, dx: number, dz: number, far: number, hit: boolean, kneels: number, seed: number, goes: number,
}
local pairs_of: { [number]: Pair } = {}       -- by either's id
local all: { Pair } = {}
local clock = 0.0
local F: any, duello: any, stile: any
local floor_near: (number, number, number) -> number? = function() return nil end

local function other(c: Pair, b: Body): Body return if b.he then c.she else c.he end
local function sound(name: string, x: number, y: number, z: number) core.play_sound("cimitero:" .. name, x, y + 1.2, z) end
local function tell(kind: string, x: number, y: number, z: number) core.net.send(0, string.format("%s\t%.2f\t%.2f\t%.2f", kind, x, y, z)) end

local function act(b: Body, clip: string)
    if b.clip ~= clip then
        b.clip = clip
        core.mob_act(b.id, clip, b.held)
    end
end
local function now_does(b: Body, what: string, clip: string)
    b.does, b.t, b.hits = what, 0, 0
    act(b, clip)
end
local function both(c: Pair, what: string, clip: string)
    c.does, c.t, c.hit = what, 0, false
    act(c.he, clip)
    act(c.she, clip)
end

local function body(id: number, he: boolean): Body
    core.mob_undying(id, true)
    return { id = id, he = he, does = "dances", t = 0, clip = "", held = "", y = 0, still = 0, out = 0, spent = false, after = nil, fx = 0, fz = 0,
             hits = 0, rests = 0, blows = 0, broken = false, sent = 0 }
end

-- A pair there, coming up out of the ground. False where there is no room to dance.
function N.add(x: number, y: number, z: number): boolean
    local h = floor_near(x, y, z)
    if h == nil then return false end
    local he = core.spawn_mob("cimitero:novello", x, h, z - SIDE * 2)
    local she = core.spawn_mob("cimitero:novella", x, h, z + SIDE * 2)
    if he == 0 or she == 0 then
        if he ~= 0 then core.mob_remove(he) end
        if she ~= 0 then core.mob_remove(she) end
        return false
    end
    local c: Pair = { he = body(he, true), she = body(she, false), does = "", t = 0, x = x, y = h, z = z, a = math.pi / 2, from = 0, beat = -1, bars = 0,
                      rests = 3, p = 0, hitter = 0, dx = 0, dz = 1, far = 0, hit = false, kneels = 0, seed = 0, goes = 0 }
    table.insert(all, c)
    pairs_of[he], pairs_of[she] = c, c
    both(c, "enters", "inchino")
    tell("terra", x, h, z)
    return true
end

function N.has(id: number): boolean return pairs_of[id] ~= nil end
function N.ids(): { number }
    local ids = {}
    for id in pairs_of do table.insert(ids, id) end
    return ids
end

local PAIRED = { enters = true, waltz = true, dips = true, throws = true, back = true, ends = true, bows = true }

-- Where each of the two stands, and which way it looks: at the other.
local function stand(c: Pair, sep: number)
    local ux, uz = math.cos(c.a), math.sin(c.a)
    local hx, hz, sx, sz = c.x - ux * sep, c.z - uz * sep, c.x + ux * sep, c.z + uz * sep
    core.mob_place(c.he.id, hx, c.y, hz)
    core.mob_place(c.she.id, sx, c.y, sz)
    core.mob_face(c.he.id, sx + ux, sz + uz)
    core.mob_face(c.she.id, hx - ux, hz - uz)
end

-- The one between the player and the other: whose back it is.
local function exposed(c: Pair, px: number, pz: number): Body
    return if (px - c.x) * math.cos(c.a) + (pz - c.z) * math.sin(c.a) > 0 then c.she else c.he
end

local function part(c: Pair, dx: number, dz: number)
    c.does, c.t = "apart", 0
    for _, b in { c.he, c.she } do
        if b.spent then continue end
        now_does(b, "stagger", "stagger")
        b.out, b.rests = 1.1, 2.4
        -- To either side of the blade.
        local s = if b.he then 1 else -1
        core.mob_velocity(b.id, dx * 2 - dz * 5 * s, 2.6, dz * 2 + dx * 5 * s)
    end
    tell("spezza", c.x, c.y + 1.2, c.z)
    sound("novelli_divisi", c.x, c.y, c.z)
end

-- A blow of a player's on one of them. -1: it is not that one it reaches.
function N.struck(id: number, m: any, fx: number, fz: number, p: number): (number, boolean)
    local c = pairs_of[id]
    local b = if c.he.id == id then c.he else c.she
    if b.spent or c.does == "ends" or c.does == "bows" or c.does == "enters" then return -1, false end
    c.hitter = p
    local px, _, pz = core.player_pos(p)
    if c.does == "waltz" or c.does == "dips" then
        if px and pz and exposed(c, px, pz) ~= b then return -1, false end
        if c.does == "waltz" and c.beat % 3 == 2 then return 0, true end
        if m.name == "affondo" and (c.does == "dips" or c.beat % 3 == 0) then
            b.after = function() part(c, fx, fz) end
        end
        return m.damage, false
    end
    if c.does == "throws" or c.does == "back" then
        if m.name == "affondo" or m.name == "montante" then
            b.after = function()
                part(c, fx, fz)
                if m.name == "montante" then
                    now_does(b, "fly", "airborne")
                    core.mob_velocity(id, fx * 0.6, 9.0, fz * 0.6)
                end
            end
        end
        return m.damage, false
    end
    -- On its own.
    local flying = b.does == "fly"
    b.after = function()
        if m.name == "montante" then
            now_does(b, "fly", "airborne")
            core.mob_velocity(id, fx * 0.6, 9.0, fz * 0.6)
        elseif m.name == "campana a morto" then
            now_does(b, "fly", "airborne")
            core.mob_velocity(id, fx * 3, if flying then -10 else 5, fz * 3)
        elseif flying then
            b.t = 0
            core.mob_velocity(id, fx * 0.8, 3.4, fz * 0.8)
        elseif m.name == "affondo" or m.name == "spaccapietra" or b.does == "seeks" or b.does == "stagger" or b.does == "looks" then
            -- The last one does not flinch at a light blow while it runs or strikes.
            now_does(b, "stagger", "stagger")
            b.out = m.stop
            local k = if m.stop > 0.6 then 6 else 2.4
            core.mob_velocity(id, fx * k, k * 0.3, fz * k)
        end
    end
    return m.damage, false
end
function N.thrown(id: number)
    local c = pairs_of[id]
    local b = if c.he.id == id then c.he else c.she
    local after = b.after
    b.after = nil
    if after then after() end
end
function N.grazed(id: number)
    local c = pairs_of[id]
    local b = if c.he.id == id then c.he else c.she
    if b.does == "fly" and c.does ~= "waltz" then b.after = function() core.mob_velocity(id, 0, 1.6, 0) end end
end
function N.stepped(id: number)
    local c = pairs_of[id]
    local b = if c.he.id == id then c.he else c.she
    if PAIRED[c.does] or b.spent then return end
    if b.does == "fly" then core.mob_velocity(id, 0, -4, 0) else
        now_does(b, "stagger", "stagger")
        b.out = 0.6
    end
end
-- Whether a light thrown at it goes out on the other's back, or on the turn.
function N.shut(id: number, p: number): boolean
    local c = pairs_of[id]
    local b = if c.he.id == id then c.he else c.she
    if b.spent or c.does == "ends" or c.does == "bows" or c.does == "enters" then return true end
    if c.does ~= "waltz" and c.does ~= "dips" then return false end
    local px, _, pz = core.player_pos(p)
    return c.does == "waltz" and c.beat % 3 == 2 or px ~= nil and exposed(c, px, pz :: number) ~= b
end
function N.taunted()
    for _, c in all do
        c.rests = 0
        c.he.rests, c.she.rests = math.min(c.he.rests, 0), math.min(c.she.rests, 0)
    end
end

local function gone(c: Pair)
    for _, b in { c.he, c.she } do
        core.mob_remove(b.id)
        pairs_of[b.id] = nil
    end
end
local function falls(c: Pair, b: Body)
    local x, y, z = core.mob_pos(b.id)
    pairs_of[b.id] = nil
    core.mob_undying(b.id, false)
    core.mob_hurt(b.id, 999, c.x, c.z)
    if x and y and z then tell("terra", x, y, z) end
end

local function clear(x: number, y: number, z: number): boolean
    local h = floor_near(x, y, z)
    return h ~= nil and math.abs(h - y) < 1.1
end

-- ------------------------------------------------------------- the waltz
local function turn_to(a: number, to: number, most: number): number
    local d = (to - a + math.pi) % (2 * math.pi) - math.pi
    return a + math.clamp(d, -most, most)
end

local function waltz(c: Pair, dt: number, px: number, py: number, pz: number)
    local dx, dz = px - c.x, pz - c.z
    local far = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    dx, dz = dx / far, dz / far
    local n = c.t // BEAT
    if n ~= c.beat then
        c.beat = n
        local in_bar = n % 3
        local bar = n // 3 % 4 + 1
        sound(if in_bar == 0 then "valzer_" .. bar else "valzer_p", c.x, c.y, c.z)
        if in_bar == 2 then c.from = c.a end
        if in_bar == 0 then
            c.bars += 1
            tell("battuta", c.x, c.y, c.z)
            c.rests -= 1
            if far > 0.9 and far < 6.4 and c.rests <= 0 and math.abs(py - c.y) < 1.5 and F.may(c.p, -dx, -dz, far) then
                F.takes(c.p)
                both(c, "dips", "casque")
                c.dx, c.dz = dx, dz
                -- He is behind her and she lies towards whoever it is for.
                c.a = math.atan2(dz, dx)
                core.net.send(0, string.format("lampo\t%d\t1", c.he.id))
                core.play_sound("cimitero:lampo", c.x, c.y + 2, c.z)
                return
            end
        end
    end
    local in_bar = c.beat % 3
    local u = c.t / BEAT % 1
    if in_bar == 2 then
        c.a = c.from + math.pi * (u * u * (3 - 2 * u))
    else
        -- One back or the other to whoever it is, squarely.
        local to = math.atan2(dz, dx)
        if dx * math.cos(c.a) + dz * math.sin(c.a) < 0 then to += math.pi end
        c.a = turn_to(c.a, to, dt * 1.6)
        local b = exposed(c, px, pz)
        if u < 0.3 and b.sent ~= c.beat then
            b.sent = c.beat
            core.net.send(0, `schiena\t{b.id}\t{other(c, b).id}`)
        end
    end
    -- On the first and third beats they travel.
    if in_bar ~= 1 and (far > 2.7 or far < 2.0) then
        local v = math.min(3.4, 1.6 + far * 0.25) * dt
        if far < 2.0 then dx, dz = -dx, -dz end            -- and keep a blade's length off
        for _, turn in { 0, 0.7, -0.7, 1.4, -1.4 } do
            local cs, sn = math.cos(turn), math.sin(turn)
            local wx, wz = dx * cs - dz * sn, dz * cs + dx * sn
            local ax, az = c.x + wx * v, c.z + wz * v
            if clear(ax + wx * 0.7, c.y, az + wz * 0.7) and clear(ax - wz * 0.6, c.y, az + wx * 0.6) and clear(ax + wz * 0.6, c.y, az - wx * 0.6) then
                c.x, c.z = ax, az
                break
            end
        end
    end
    local h = floor_near(c.x, c.y, c.z)
    if h then c.y += math.clamp(h - c.y, -4 * dt, 4 * dt) end
    stand(c, SIDE)
end

local function dips(c: Pair, px: number, pz: number)
    stand(c, SIDE + 0.06)
    if c.t < BEAT * 2 then
        local dx, dz = px - c.x, pz - c.z
        local l = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
        if c.t < BEAT * 1.6 then c.a = turn_to(c.a, math.atan2(dz / l, dx / l), 0.12) end
        return
    end
    -- The third beat.
    c.dx, c.dz = math.cos(c.a), math.sin(c.a)
    local l = (px - c.x) * c.dx + (pz - c.z) * c.dz
    c.far = math.clamp(l - 0.8, 1.4, 5.2)
    local _, _, _, wall = core.raycast(c.x, c.y + 1.2, c.z, c.dx, 0, c.dz, c.far + 0.6)
    if wall ~= nil then c.far = math.max(0.6, wall - 0.6) end
    both(c, "throws", "lancio")
    sound("novelli_lancio", c.x, c.y, c.z)
end

local function throws(c: Pair, px: number, py: number, pz: number)
    -- She goes; he comes after with his arm, and is left with it held out.
    local u = math.clamp(c.t / 0.34, 0, 1)
    u = 1 - (1 - u) ^ 2
    local s, h = SIDE + (c.far - SIDE) * u, math.max(0, c.far - 1.3) * u
    local sx, sz = c.x + c.dx * s, c.z + c.dz * s
    core.mob_place(c.she.id, sx, c.y + 0.5 * math.sin(u * math.pi), sz)
    core.mob_place(c.he.id, c.x + c.dx * (h - SIDE), c.y, c.z + c.dz * (h - SIDE))
    core.mob_face(c.she.id, sx + c.dx * 3, sz + c.dz * 3)
    core.mob_face(c.he.id, sx + c.dx, sz + c.dz)
    if not c.hit and c.t > 0.2 and c.t < 0.6 then
        local dx, dz = px - sx, pz - sz
        local ahead, beside = dx * c.dx + dz * c.dz, math.abs(dx * c.dz - dz * c.dx)
        if ahead > -0.5 and ahead < 1.5 and beside < 0.8 and math.abs(py - c.y) < 1.5 then
            c.hit = true
            duello.reaches(c.p, 5, c.dx, c.dz)
        end
    end
    if c.t > 1.5 then
        c.x, c.z = c.x + c.dx * (h - SIDE), c.z + c.dz * (h - SIDE)     -- where he is
        c.far = s - h
        both(c, "back", "ritorno")
    end
end

local function back(c: Pair)
    local u = math.clamp(c.t / 0.6, 0, 1)
    u = u * u * (3 - 2 * u)
    local s = c.far + (SIDE * 2 - c.far) * u
    core.mob_place(c.she.id, c.x + c.dx * s, c.y, c.z + c.dz * s)
    core.mob_face(c.she.id, c.x, c.z)
    if c.t > 0.6 then
        c.x, c.z = c.x + c.dx * SIDE, c.z + c.dz * SIDE
        c.a = math.atan2(c.dz, c.dx)
        c.beat, c.rests = -1, math.random(2, 4)
        both(c, "waltz", "valzer")
    end
end

-- ------------------------------------------------------------- on their own
-- What a body in the air, on its back or reeling does by itself. True while it does.
local function reels(b: Body, y: number, dt: number): boolean
    b.still = if math.abs(y - b.y) < 0.004 then b.still + dt else 0
    b.y = y
    if b.does == "fly" then
        if b.t > 0.25 and b.still > 0.1 then
            now_does(b, "down", "down")
            local x, _, z = core.mob_pos(b.id)
            if x and z then tell("terra", x, y, z) end
        end
    elseif b.does == "down" then
        if b.t > 0.7 then now_does(b, "rise", "rise") end
    elseif b.does == "rise" then
        if b.t > 0.8 then now_does(b, "seeks", "") end
    elseif b.does == "stagger" then
        if b.t > 0.4 then act(b, "cerca") end
        if b.t > b.out then now_does(b, "seeks", "") end
    else
        return false
    end
    return true
end

local function apart(c: Pair, dt: number)
    local hx, hy, hz = core.mob_pos(c.he.id)
    local sx, sy, sz = core.mob_pos(c.she.id)
    if hx == nil or sx == nil or hz == nil or sz == nil or hy == nil or sy == nil then return end
    local far = math.sqrt((hx - sx) ^ 2 + (hz - sz) ^ 2)
    local free = true
    for _, b in { c.he, c.she } do
        b.t += dt
        if b.spent then
            free = false
            continue
        end
        if reels(b, if b.he then hy else sy, dt) then
            free = false
            continue
        end
        act(b, "cerca")
        b.rests -= dt
        if b.t < 0.45 then continue end
        b.t = 0
        local o = other(c, b)
        local x, z, ox, oy, oz = if b.he then hx else sx, if b.he then hz else sz, if b.he then sx else hx, if b.he then sy else hy, if b.he then sz else hz
        if b.rests > 0 or o.spent and far < 1.6 then
            -- Not that way: they see little, after so long.
            local a = math.random() * math.pi * 2
            if o.spent then core.mob_face(b.id, ox, oz) else core.mob_goto(b.id, (x + math.cos(a) * 2) // 1, (oy + 0.01) // 1, (z + math.sin(a) * 2) // 1) end
        else
            core.mob_goto(b.id, ox // 1, (oy + 0.01) // 1, oz // 1)
        end
    end
    if free and far < 1.5 and c.t > 2.5 and math.abs(hy - sy) < 0.8 then
        c.x, c.y, c.z = (hx + sx) / 2, math.max(hy, sy), (hz + sz) / 2
        c.a = math.atan2(sz - hz, sx - hx)
        c.beat, c.rests = -1, 2
        both(c, "waltz", "valzer")
        sound("novelli_insieme", c.x, c.y, c.z)
    end
end

local function widowed(c: Pair, b: Body, dt: number, px: number, py: number, pz: number)
    local x, y, z = core.mob_pos(b.id)
    if x == nil or y == nil or z == nil then return end
    b.t += dt
    if b.does == "takes" then
        if b.t > 0.45 and b.held == "" then
            b.held = MANO
            core.mob_act(b.id, b.clip, b.held)
        end
        if b.t > 1.55 and b.hits == 0 then
            b.hits = 1
            sound("novelli_grido", x, y, z)
            core.net.send(0, string.format("lampo\t%d\t1", b.id))
            tell("spezza", x, y + 1.2, z)
        end
        if b.t > 2.15 then now_does(b, "seeks", "furia") end
        return
    end
    if reels(b, y, dt) then return end
    local dx, dz = px - x, pz - z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    dx, dz = dx / flat, dz / flat
    if b.does == "tell" then
        core.mob_face(b.id, px, pz)
        if b.t > 0.5 then
            now_does(b, "strike", "furia_colpo")
            b.fx, b.fz = dx, dz
            local leap = math.clamp((flat - 1.2) * 4, 0, 9)
            core.mob_velocity(b.id, dx * leap, 1.4, dz * leap)
            sound("spada", x, y, z)
        end
    elseif b.does == "strike" then
        -- One way at .14, and the other at .46, a step on.
        for n, at in { 0.12, 0.44 } do
            if b.hits < n and b.t > at then
                if b.t > at + 0.16 then b.hits = n end
                if flat < 2.5 and math.abs(py - y) < 1.7 and dx * b.fx + dz * b.fz > 0.1 then
                    b.hits = n
                    duello.reaches(c.p, 3, b.fx, b.fz)
                end
                break
            end
        end
        if b.t > 0.32 and b.out ~= 1 then
            b.out = 1
            b.fx, b.fz = dx, dz
            core.mob_face(b.id, px, pz)
            core.mob_velocity(b.id, dx * 4, 0.8, dz * 4)
            sound("spada", x, y, z)
        end
        if b.t > 0.88 then
            b.out = 0
            b.blows += 1
            if b.blows % 2 == 0 then now_does(b, "looks", "guarda") else now_does(b, "seeks", "furia") end
            b.rests = 0.3 + math.random() * 0.5
        end
    elseif b.does == "looks" then
        -- For a moment it only has eyes for what it holds.
        if b.t > 1.9 then now_does(b, "seeks", "furia") end
    else
        act(b, "furia")
        b.rests -= dt
        if flat < 3.8 and math.abs(py - y) < 1.8 and b.rests <= 0 and F.may(c.p, -dx, -dz, flat) then
            F.takes(c.p)
            core.mob_place(b.id, x, y, z)
            core.mob_face(b.id, px, pz)
            now_does(b, "tell", "furia_alza")
            core.net.send(0, string.format("lampo\t%d\t1", b.id))
            core.play_sound("cimitero:lampo", x, y + 2, z)
        elseif b.t > 0.3 then
            b.t = 0
            if flat > 1.8 then core.mob_goto(b.id, px // 1, (py + 0.01) // 1, pz // 1) else core.mob_face(b.id, px, pz) end
        end
    end
end

-- ------------------------------------------------------------- the ends
local function health(c: Pair)
    for _, b in { c.he, c.she } do
        local hp = core.mob_life(b.id)
        if hp == nil or b.spent then continue end
        if hp <= HP / 2 and not b.broken then
            b.broken = true
            core.mob_become(b.id, BROKEN[core.mob_kind(b.id)] or core.mob_kind(b.id))
            core.mob_undying(b.id, true)
            core.mob_act(b.id, b.clip, b.held)
            local x, y, z = core.mob_pos(b.id)
            if x and y and z then
                tell("spezza", x, y + 1.2, z)
                sound("novelli_crepa", x, y, z)
            end
        end
        if hp <= 1 and b.does ~= "fly" then
            b.spent = true
            if c.does == "alone" then continue end
            local o = other(c, b)
            if PAIRED[c.does] then
                c.does, c.t = "apart", 0
                if not o.spent then
                    now_does(o, "stagger", "stagger")
                    o.out, o.rests = 0.8, 0
                end
            end
            local x, y, z = core.mob_pos(b.id)
            if x and y and z then core.mob_place(b.id, x, floor_near(x, y, z) or y, z) end
            now_does(b, "kneels", "finito")
            if not o.spent then c.kneels = clock + KNEELS end
            if x and y and z then sound("novelli_ginocchio", x, y, z) end
        end
    end
end

-- False when nothing is left of them.
local function step(c: Pair, dt: number): boolean
    c.t += dt
    if core.mob_life(c.he.id) == nil and pairs_of[c.he.id] or core.mob_life(c.she.id) == nil and pairs_of[c.she.id] then
        gone(c)                -- somebody took one of them out of the world
        return false
    end
    local lead = if pairs_of[c.he.id] then c.he else c.she
    local x, y, z = core.mob_pos(lead.id)
    if x == nil or y == nil or z == nil then return false end
    local p, far = 0, math.huge
    for _, q in core.players() do
        local ax, ay, az = core.player_pos(q)
        if ax and ay and az then
            local d = math.sqrt((ax - x) ^ 2 + (az - z) ^ 2) + math.abs(ay - y)
            if d < far then p, far = q, d end
        end
    end
    if p == 0 or far > 64 then
        gone(c)
        return false
    end
    c.p = p
    local px, py, pz = core.player_pos(p)
    if px == nil then return true end
    if c.does ~= "ends" and c.does ~= "bows" then health(c) end
    local who = if c.hitter ~= 0 then c.hitter else p

    if c.does == "enters" then
        local dx, dz = px - c.x, pz - c.z
        stand(c, SIDE * 2 - math.clamp((c.t - 1.1) / 0.5, 0, 1) * SIDE)
        if c.t > 1.6 and dx * dx + dz * dz < 22 * 22 then
            both(c, "waltz", "valzer")
            c.t, c.beat = 0, -1
        elseif c.t > 1.6 then
            act(c.he, "valzer")
            act(c.she, "valzer")
        end
    elseif c.does == "waltz" then waltz(c, dt, px, py, pz)
    elseif c.does == "dips" then dips(c, px, pz)
    elseif c.does == "throws" then throws(c, px, py, pz)
    elseif c.does == "back" then back(c)
    elseif c.does == "apart" then
        apart(c, dt)
        if c.he.spent and c.she.spent then
            -- Together, then: up, and to each other.
            local hx, hy, hz = core.mob_pos(c.he.id)
            local sx, _, sz = core.mob_pos(c.she.id)
            if hx and hy and hz and sx and sz then
                c.x, c.y, c.z = hx, floor_near(hx, hy, hz) or hy, hz
                c.a = math.atan2(sz - hz, sx - hx)
                c.far = math.max(SIDE, math.sqrt((sx - hx) ^ 2 + (sz - hz) ^ 2))
                c.dx, c.dz = math.cos(c.a), math.sin(c.a)
                both(c, "ends", "ritorno")
                sound("novelli_fine", c.x, c.y, c.z)
            end
        elseif c.he.spent or c.she.spent then
            if clock > c.kneels then
                local b = if c.he.spent then c.he else c.she
                falls(c, b)
                stile.pay(who, 4)
                local o = other(c, b)
                c.does = "alone"
                if not o.broken then
                    o.broken = true
                    core.mob_become(o.id, BROKEN[core.mob_kind(o.id)] or core.mob_kind(o.id))
                    core.mob_undying(o.id, true)
                end
                local bx, by, bz = core.mob_pos(o.id)
                if bx and by and bz then core.mob_place(o.id, bx, floor_near(bx, by, bz) or by, bz) end
                -- It will not go down at a touch.
                local hp = core.mob_life(o.id)
                if hp and hp < 18 then core.mob_health(o.id, 18) end
                now_does(o, "takes", "raccoglie")
            end
        end
    elseif c.does == "ends" then
        if c.t < 0.6 then
            local u = c.t / 0.6
            local s = c.far + (SIDE * 2 - c.far) * u * u * (3 - 2 * u)
            core.mob_place(c.she.id, c.x + c.dx * s, c.y, c.z + c.dz * s)
            core.mob_face(c.she.id, c.x, c.z)
            core.mob_face(c.he.id, c.x + c.dx * 9, c.z + c.dz * 9)
            c.from = c.a
        elseif c.t < 2.1 then
            if c.beat ~= -2 then
                c.beat = -2
                c.x, c.z = c.x + c.dx * SIDE, c.z + c.dz * SIDE
                act(c.he, "valzer")
                act(c.she, "valzer")
            end
            local u = (c.t - 0.6) / 1.5
            c.a = c.from + 2 * math.pi * u * u * (3 - 2 * u)
            stand(c, SIDE)
        else
            both(c, "bows", "inchino")
        end
    elseif c.does == "bows" then
        stand(c, SIDE + math.clamp(c.t / 0.4, 0, 1) * 0.4)
        if c.t > 1.15 then
            falls(c, c.he)
            falls(c, c.she)
            stile.pay(who, 14)
            stile.gain(who, 25)
            tell("anello", c.x, c.y, c.z)
            return false
        end
    elseif c.does == "alone" then
        local b = if pairs_of[c.he.id] then c.he else c.she
        if b.spent then
            falls(c, b)
            stile.pay(who, 6)
            stile.gain(who, 8)
            return false
        end
        widowed(c, b, dt, px, py, pz)
    end
    return true
end

-- How many of them are at a blow, for each player: the dead strike two at a time and no more.
function N.busy(busy: { [number]: number })
    for _, c in all do
        local at_it = c.does == "dips" or c.does == "throws" and c.t < 0.6
        for _, b in { c.he, c.she } do if c.does == "alone" and (b.does == "tell" or b.does == "strike") then at_it = true end end
        if at_it then busy[c.p] = (busy[c.p] or 0) + 1 end
    end
end

function N.start(the_foes: any, the_duel: any, the_stile: any, floor: (number, number, number) -> number?)
    F, duello, stile, floor_near = the_foes, the_duel, the_stile, floor
end
function N.step(dt: number)
    clock += dt
    for i = #all, 1, -1 do if not step(all[i], dt) then table.remove(all, i) end end
end

return N
