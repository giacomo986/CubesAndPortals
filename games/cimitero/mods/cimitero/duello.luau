--!strict
-- Out of the crypt a player fights as in the games where a fight is a
-- performance: a run of cuts, a rush, a blow that throws the dead up and the
-- cuts that keep them there, a leap off their heads, a roll through a blow.
--
-- The player's machine says what is pressed and which way (regia.luau), this
-- says what comes of it: who is struck, who flies, where the body goes and what
-- it plays. lottatori.luau is what the struck do about it.
--
--   in regia.luau's words, client to server:
--   duello 0|1            out of the crypt or back in it
--   regia YAW             which way the camera looks, degrees
--   mira 0|1, altro       aiming held or let go; at the next one
--   colpo DIR             the blade; DIR f b l r or - : the stick, seen from the camera
--   verso DIR             the stick, moved with a blow still waiting its turn
--   su 0|1                the blade held: as a lift ends, go up with them
--   luce                  a light thrown
--   salto DIR             the jump key, a second time in the air too
--   scatto DIR            a dash, on the ground or once a leap in the air
--   guanto DIR            the demon's glove, on the left hand, for who has found it
--   provoca               the beckoning hand
local D = {}
-- What the light one stands in does to who stands in it (vetrata.luau): how many times harder every blow is, given or taken; and
-- whether they weigh half. And what is told of each blow as it begins (ombra.luau): whose, which, from where and which way.
D.fierce = {} :: { [number]: number }
D.moon = {} :: { [number]: boolean }
D.begun = nil :: ((number, any, number, number, number, number, number) -> ())?

local SPADA = "cimitero:promessa"
local PALA, AFFILATA = "cimitero:pala", "cimitero:pala_affilata"        -- the gravedigger's: what one begins with (anime.luau)
core.register_item(SPADA, 1, "", 1, 4.0, "", 6, "", 0, 0)
core.register_model("cimitero:promessa_held", "promessa_held.gltf")
-- A demon's glove for the left hand (tools/make_guanto.py): worn as long as it is in the bag. Where it lies: L.GUANTO, layout.luau.
local GUANTO = "cimitero:guanto"
local RUSH = 15.9                       -- metres a second of a dash
local WORN = 7                          -- of core.player_wear's ten: mods/glider has 8
core.register_item(GUANTO, 1)
core.item_counts_as(GUANTO, "weapon")
local FALCE = "cimitero:falce"           -- the bride's, hers to give when all is done (celebrante.luau)
core.register_model("cimitero:guanto_held", "guanto_held.gltf")
core.register_model("cimitero:guanto_arms", "guanto_arms.gltf")           -- on the arms seen in first person
for _, body in { "human", "woman", "mole", "frog", "fox", "lizard" } do   -- each body its own fit: the client picks it by the name
    core.register_model(`cimitero:guanto_{body}`, `guanto_{body}.gltf`)
    core.register_model(`cimitero:guanto_{body}_arms`, `guanto_{body}_arms.gltf`)
end
local GUANTO_WORN = core.register_model("cimitero:guanto", "guanto.gltf")
core.register_model("cimitero:mano_aperta", "mano_aperta.gltf")
core.register_model("cimitero:mano_chiusa", "mano_chiusa.gltf")

type Move = { clip: string, long: number, free: number, hits: { number }, damage: number, reach: number, wide: number, high: number,
              step: number, stop: number, name: string, does: string, breaks: boolean?, up: number?, side: number?, falls: boolean?, claws: string?, iron: boolean? }
-- long: the clip; free: when the next may begin; hits: when it cuts, each time anew; wide: the least cosine it reaches to; stop: how
-- long the struck are held; does: what it makes of them (lottatori.luau, F.sent); breaks: a guard does not stop it; up: how it
-- holds or lifts whoever deals it in the air; side: how fast it goes the way the stick is held; falls: down until the ground, and
-- it strikes there; claws: dealt with the glove, and which way its fingers go (regia.luau, "graffio").
local MOVES: { [string]: Move } = {
    cut1 = { clip = "duel_cut1", long = 0.5, free = 0.32, hits = { 0.18 }, damage = 4, reach = 2.9, wide = 0.0, high = 2.0, step = 5, stop = 0.45, name = "taglio", does = "hold" },
    cut2 = { clip = "duel_cut2", long = 0.5, free = 0.32, hits = { 0.16 }, damage = 4, reach = 2.9, wide = 0.0, high = 2.0, step = 5, stop = 0.45, name = "rovescio", does = "hold" },
    cut3 = { clip = "duel_cut3", long = 0.74, free = 0.56, hits = { 0.27 }, damage = 9, reach = 3.1, wide = 0.3, high = 2.0, step = 6, stop = 0.8, name = "spaccapietra", does = "push" },
    flurry = { clip = "duel_flurry", long = 0.66, free = 0.48, hits = { 0.08, 0.2, 0.32, 0.44 }, damage = 2, reach = 3.1, wide = 0.5, high = 2.0, step = 7, stop = 0.5, name = "raffica", does = "hold" },
    sweep = { clip = "duel_sweep", long = 0.58, free = 0.4, hits = { 0.2 }, damage = 4, reach = 3.0, wide = -0.3, high = 1.4, step = 4, stop = 0.7, name = "falciata", does = "floor" },
    spin_l = { clip = "duel_spin_l", long = 0.64, free = 0.46, hits = { 0.12, 0.36 }, damage = 3, reach = 3.0, wide = -1, high = 2.0, step = 2, stop = 0.5, name = "mulinello", does = "hold", side = 5 },
    spin_r = { clip = "duel_spin_r", long = 0.64, free = 0.46, hits = { 0.12, 0.36 }, damage = 3, reach = 3.0, wide = -1, high = 2.0, step = 2, stop = 0.5, name = "mulinello", does = "hold", side = 5 },
    moon = { clip = "duel_moon", long = 0.76, free = 0.6, hits = { 0.32 }, damage = 8, reach = 3.5, wide = -0.5, high = 2.2, step = 6, stop = 0.9, name = "mezzaluna", does = "toss", side = 3 },
    thrust = { clip = "duel_thrust", long = 0.6, free = 0.46, hits = { 0.12, 0.2, 0.28, 0.36 }, damage = 7, reach = 2.7, wide = 0.55, high = 2.0, step = 15.5, stop = 0.9, name = "affondo", does = "push", breaks = true },
    lift = { clip = "duel_lift", long = 0.6, free = 0.36, hits = { 0.18 }, damage = 4, reach = 3.2, wide = 0.2, high = 2.6, step = 12, stop = 0.5, name = "montante", does = "lift" },
    air1 = { clip = "duel_air1", long = 0.36, free = 0.24, hits = { 0.12 }, damage = 3, reach = 3.2, wide = -0.2, high = 3.0, step = 5, stop = 0.5, name = "volo", does = "hold", up = 3.0 },
    air2 = { clip = "duel_air2", long = 0.42, free = 0.28, hits = { 0.08, 0.2 }, damage = 2, reach = 3.2, wide = -1, high = 3.0, step = 5, stop = 0.5, name = "vortice", does = "hold", up = 3.0 },
    arrow = { clip = "duel_air_thrust", long = 0.48, free = 0.34, hits = { 0.08, 0.18, 0.28 }, damage = 2, reach = 3.0, wide = 0.3, high = 3.0, step = 13, stop = 0.5, name = "freccia", does = "carry", up = 2.4 },
    wheel_l = { clip = "duel_air_wheel", long = 0.62, free = 0.46, hits = { 0.1, 0.22, 0.34, 0.46 }, damage = 2, reach = 3.0, wide = -1, high = 3.2, step = 5, stop = 0.5, name = "ruota", does = "hold", up = 4.2 },
    slam = { clip = "duel_air_slam", long = 0.56, free = 0.44, hits = { 0.2 }, damage = 7, reach = 3.3, wide = 0.0, high = 3.2, step = 4, stop = 1, name = "a piombo", does = "spike", up = 4.0 },
    hurl = { clip = "duel_air_hurl", long = 0.52, free = 0.42, hits = { 0.2 }, damage = 6, reach = 3.3, wide = -0.3, high = 3.2, step = 4, stop = 1, name = "cometa", does = "hurl", up = 3.6 },
    again = { clip = "duel_air_lift", long = 0.44, free = 0.34, hits = { 0.1 }, damage = 3, reach = 3.4, wide = -0.2, high = 3.4, step = 3, stop = 0.6, name = "rilancio", does = "again", up = 8.6 },
    drop = { clip = "duel_drop", long = 0.9, free = 0.9, hits = {}, damage = 8, reach = 3.4, wide = -1, high = 2.5, step = 0, stop = 1, name = "campana a morto", does = "slam", breaks = true, falls = true },
    -- The glove's. "grab" throws nobody by itself: who is caught comes along (lottatori.luau, F.pull and F.hold).
    grab = { clip = "duel_grab", long = 0.52, free = 0.4, hits = {}, damage = 0, reach = 12, wide = 0, high = 9, step = 0, stop = 0, name = "presa", does = "", up = 2.6 },
    bust = { clip = "duel_bust", long = 0.8, free = 0.6, hits = { 0.46 }, damage = 10, reach = 3.2, wide = -1, high = 2.6, step = 0, stop = 1, name = "schianto", does = "slam", breaks = true, claws = "down" },
    hook = { clip = "duel_hook", long = 0.56, free = 0.34, hits = { 0.17 }, damage = 5, reach = 3.4, wide = 0.1, high = 2.8, step = 9, stop = 0.5, name = "gancio", does = "lift", breaks = true, claws = "up" },
    shove = { clip = "duel_shove", long = 0.56, free = 0.42, hits = { 0.18 }, damage = 7, reach = 5.4, wide = 0.6, high = 2.6, step = 5, stop = 1, name = "spinta", does = "hurl", breaks = true, up = 3.4, claws = "out" },
    whip = { clip = "duel_whip", long = 0.72, free = 0.58, hits = { 0.54 }, damage = 7, reach = 3.4, wide = 0.2, high = 3.0, step = 0, stop = 1, name = "frusta", does = "hurl", breaks = true, up = 5.0, claws = "side" },
    plunge = { clip = "duel_bust", long = 0.9, free = 0.9, hits = {}, damage = 11, reach = 3.6, wide = -1, high = 2.8, step = 0, stop = 1, name = "meteora", does = "slam", breaks = true, falls = true, claws = "down" },
    land = { clip = "duel_land", long = 0.42, free = 0.26, hits = {}, damage = 0, reach = 0, wide = 0, high = 0, step = 0, stop = 0, name = "", does = "" },
}
-- The shovel's: half as many and half as quick, no run in the air; but nothing that is held up stops the flat of it.
for name, m in {
    pala1 = { clip = "duel_pala1", long = 0.78, free = 0.56, hits = { 0.32 }, damage = 5, reach = 2.8, wide = 0.0, high = 2.0, step = 4, stop = 0.6, name = "badilata", does = "hold" },
    pala2 = { clip = "duel_pala2", long = 0.78, free = 0.56, hits = { 0.30 }, damage = 5, reach = 2.8, wide = 0.0, high = 2.0, step = 4, stop = 0.6, name = "manrovescio", does = "hold" },
    pala3 = { clip = "duel_pala3", long = 1.05, free = 0.84, hits = { 0.48 }, damage = 10, reach = 3.0, wide = 0.2, high = 2.0, step = 4, stop = 1.2, name = "seppellisci", does = "floor", breaks = true },
    pala_f = { clip = "duel_pala_f", long = 0.8, free = 0.62, hits = { 0.30 }, damage = 7, reach = 3.1, wide = 0.5, high = 2.0, step = 9, stop = 0.9, name = "vangata", does = "push", breaks = true },
    pala_b = { clip = "duel_pala_b", long = 0.82, free = 0.6, hits = { 0.34 }, damage = 4, reach = 2.9, wide = 0.1, high = 2.6, step = 3, stop = 0.7, name = "sterro", does = "lift" },
    pala_giu = { clip = "duel_drop", long = 0.9, free = 0.9, hits = {}, damage = 7, reach = 3.0, wide = -1, high = 2.5, step = 0, stop = 1, name = "fossa", does = "slam", breaks = true, falls = true },
} :: { [string]: Move } do
    m.iron = true
    MOVES[name] = m
    -- With an edge on it, a third more.
    local sharp = table.clone(m)
    sharp.damage = math.ceil(m.damage * 1.34)
    MOVES[name .. "+"] = sharp
end
-- The scythe's: slow, and as wide as a door. It throws whoever is near all ways, and it fetches those that are not.
for name, m in {
    falce1 = { clip = "duel_falce1", long = 0.86, free = 0.6, hits = { 0.36 }, damage = 7, reach = 4.2, wide = -0.35, high = 2.0, step = 4, stop = 0.6, name = "mietitura", does = "hold" },
    falce2 = { clip = "duel_falce2", long = 0.86, free = 0.6, hits = { 0.34 }, damage = 7, reach = 4.2, wide = -0.35, high = 2.0, step = 4, stop = 0.6, name = "seconda messe", does = "floor" },
    falce3 = { clip = "duel_falce3", long = 1.15, free = 0.9, hits = { 0.36, 0.62 }, damage = 8, reach = 4.4, wide = -1, high = 2.2, step = 5, stop = 1, name = "luna piena", does = "toss", breaks = true },
    falce_f = { clip = "duel_falce_f", long = 0.9, free = 0.6, hits = { 0.44 }, damage = 6, reach = 6.6, wide = 0.7, high = 2.4, step = 3, stop = 1.1, name = "raccolto", does = "pull", breaks = true },
    falce_b = { clip = "duel_falce_b", long = 0.92, free = 0.62, hits = { 0.36 }, damage = 7, reach = 3.9, wide = -1, high = 2.8, step = 2, stop = 0.7, name = "covone", does = "lift" },
    falce_su = { clip = "duel_air_wheel", long = 0.62, free = 0.46, hits = { 0.12, 0.34 }, damage = 4, reach = 4.0, wide = -1, high = 3.4, step = 5, stop = 0.6, name = "ala nera", does = "hold", up = 4.2 },
    falce_giu = { clip = "duel_drop", long = 0.9, free = 0.9, hits = {}, damage = 11, reach = 4.4, wide = -1, high = 2.6, step = 0, stop = 1, name = "ultima ora", does = "slam", breaks = true, falls = true },
} :: { [string]: Move } do MOVES[name] = m end
MOVES.wheel_r = MOVES.wheel_l
-- The glove's, by the stick; whoever is too far off for them is fetched instead. None of them is one of the three: they go in
-- between, and the run goes on after.
local GLOVE: { [string]: string } = { ["-"] = "bust", f = "shove", b = "hook", l = "whip", r = "whip" }
local GLOVE_AIR: { [string]: string } = { ["-"] = "plunge", f = "shove", b = "plunge", l = "whip", r = "whip" }
-- A run of blows is three: the first is always the same, and the stick held while it goes on says what the second and the third are.
local GROUND: { { [string]: string } } = {
    { ["-"] = "cut2", f = "flurry", b = "sweep", l = "spin_l", r = "spin_r" },
    { ["-"] = "cut3", f = "thrust", b = "lift", l = "moon", r = "moon" },
}
local AIR: { { [string]: string } } = {
    { ["-"] = "air2", f = "arrow", b = "drop", l = "wheel_l", r = "wheel_r" },
    { ["-"] = "slam", f = "hurl", b = "drop", l = "again", r = "again" },
}

-- The shovel's second and third.
local DIG: { { [string]: string } } = {
    { ["-"] = "pala2", f = "pala_f", b = "pala_b", l = "pala2", r = "pala2" },
    { ["-"] = "pala3", f = "pala_f", b = "pala_b", l = "pala3", r = "pala3" },
}
-- And the scythe's.
local REAP: { { [string]: string } } = {
    { ["-"] = "falce2", f = "falce_f", b = "falce_b", l = "falce2", r = "falce2" },
    { ["-"] = "falce3", f = "falce_f", b = "falce_b", l = "falce3", r = "falce3" },
}
local function shovel(p: number): boolean
    local h = core.held_item(p)
    return h == PALA or h == AFFILATA
end
local function armed(p: number): boolean return core.bag_count(p, SPADA) + core.bag_count(p, PALA) + core.bag_count(p, AFFILATA) + core.bag_count(p, FALCE) > 0 end

-- What a blow is struck with here: this world's own arms, and nothing else that is carried. (The glove strikes by itself,
-- on the left hand, whatever the right one holds.)
local ARMS: { [string]: boolean } = { [SPADA] = true, [PALA] = true, [AFFILATA] = true, [FALCE] = true }
-- Something else is in the right hand: no blow comes of it, and no light either.
local function busy(p: number): boolean
    local h = core.held_item(p)
    return h ~= "" and h ~= GUANTO and not ARMS[h]
end

type Duel = {
    on: boolean, yaw: number, aim: boolean, target: number, move: Move?, t: number, done: number, struck: { [number]: boolean },
    fx: number, fz: number, combo: number, since: number, next: string?, clip: string, leave: number, y: number, vy: number,
    ground: boolean, foes: boolean, still: number, jumps: number, cuts: number, safe: number, light: number, saved: number, goes: boolean,
    held: boolean, again: boolean, run: string, runs: { string }, float: number, low: boolean, falls: number,
    glove: boolean, bare: boolean, don: number, what: string, lx: number, lz: number, shows: boolean, caught: number, dashes: number, dash: number, rush: number, stuck: number, pulls: number, had: number, had_t: number, sure: number, owed: number, spared: number, hurt: number, mends: number,
}
local all: { [number]: Duel } = {}
local clock = 0.0
local warned: { [number]: number } = {}
local function wrong(p: number, d: any)
    d.next = nil
    if clock < (warned[p] or 0) then return end
    warned[p] = clock + 4
    core.notice(p, if core.held_item(p) == GUANTO then "Il guanto colpisce dalla mano sinistra, con il tasto C." else "Con questo non si combatte. Qui servono le armi del cimitero.")
end

local stile: any, foes: any

local function of(p: number): Duel
    local d = all[p]
    if d == nil then
        local new: Duel = { on = false, yaw = 180, aim = false, target = 0, move = nil, t = 0, done = 0, struck = {}, fx = 0, fz = 1, combo = 0, since = 9,
              next = nil, clip = "", leave = 0, y = 0, vy = 0, ground = true, foes = false, still = 0, jumps = 0, cuts = 0, safe = 0, light = 0,
              saved = 0, goes = false, held = false, again = false, run = "", runs = {}, float = 0, low = false, falls = -25,
              glove = false, bare = false, don = 0, what = "", lx = 0, lz = 1, shows = false, caught = 0, dashes = 0, dash = 0, rush = 0, stuck = 0, pulls = 0, had = 0, had_t = 0, sure = 0, owed = 0, spared = 0, hurt = 0, mends = 0 }
        all[p] = new
        return new
    end
    return d
end

local function tell(p: number, text: string) core.net.send(p, text) end
-- What is drawn round somebody. Their own machine knows them as 1, whatever their number is here (come through a portal it is
-- not 1), and nobody else's machine can be asked where they are: so with it goes where they stand.
local function round(p: number, kind: string, rest: string)
    local x, y, z = core.player_pos(p)
    if x == nil then return end
    for _, q in core.players() do
        tell(q, string.format("%s\t%d\t%s\t%.2f\t%.2f\t%.2f", kind, if q == p then 1 else 0, rest, x, y, z))
    end
end
local function plays(p: number, d: Duel, clip: string, seconds: number, faced: boolean?)
    d.clip, d.leave = clip, clock + seconds
    if faced then core.player_clip(p, clip, d.fx, d.fz) else core.player_clip(p, clip) end
end

-- The stick's way in the world, by the camera.
local function way(d: Duel, dir: string): (number, number)
    local a = math.rad(d.yaw)
    local fx, fz = math.sin(a), -math.cos(a)
    if dir == "f" then return fx, fz elseif dir == "b" then return -fx, -fz elseif dir == "r" then return -fz, fx elseif dir == "l" then return fz, -fx end
    return 0, 0
end

-- Whom a blow looks for: the one aimed at, else the nearest about where the stick or the body points.
local function seek(p: number, d: Duel, x: number, y: number, z: number, r: number, lx: number, lz: number, least: number): number
    if d.target ~= 0 then
        local tx, _, tz = core.mob_pos(d.target)
        if tx and (tx - x) ^ 2 + (tz :: number - z) ^ 2 < 24 * 24 then return d.target end
    end
    local best, score = 0, -math.huge
    for _, id in core.mob_ids(x, y, z, r, true) do
        if not foes.fights(id) then continue end
        local mx, _, mz = core.mob_pos(id)
        if mx == nil then continue end
        local dx, dz = mx - x, mz :: number - z
        local far = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
        local c = (dx * lx + dz * lz) / far
        if c >= least and c * 3 - far > score then best, score = id, c * 3 - far end
    end
    return best
end

-- With the stick let go, whoever the glove has just fetched, and is still here, comes before anybody else.
local function fetched(d: Duel, dir: string, x: number, z: number): number
    if dir ~= "-" or d.had == 0 or clock > d.had_t or d.aim and d.target ~= 0 then return 0 end
    local mx, _, mz = core.mob_pos(d.had)
    return if mx and (mx - x) ^ 2 + (mz :: number - z) ^ 2 < 4.5 ^ 2 then d.had else 0
end

local function face(p: number, d: Duel, id: number, x: number, z: number, lx: number, lz: number)
    local tx, _, tz = core.mob_pos(id)
    if id ~= 0 and tx then lx, lz = tx - x, tz :: number - z end
    local l = math.sqrt(lx * lx + lz * lz)
    if l > 0.01 then d.fx, d.fz = lx / l, lz / l end
end

local function sound(name: string, x: number, y: number, z: number) core.play_sound("cimitero:" .. name, x, y, z) end

-- Whether that run of three is one they have not just done: worth something.
local function ran(p: number, d: Duel)
    for _, r in d.runs do if r == d.run then return end end
    table.insert(d.runs, 1, d.run)
    d.runs[4] = nil
    stile.gain(p, 4)
end

-- Blows given in the air hold up whoever gives them: until `float` they fall slowly, so that a run has the time to be one.
local function floats(p: number, d: Duel)
    local low = not d.ground and clock < d.float and d.vy < 2.5
    local falls = if low then -10 elseif D.moon[p] then -9 else -25
    if falls == d.falls then return end
    d.low, d.falls = low, falls
    core.body_movement(p, 6.4, 6.4, 14, 8, falls)
end

local function begin(p: number, d: Duel, which: string, x: number, y: number, z: number, dir: string)
    local m = MOVES[which]
    d.move, d.t, d.done, d.struck, d.next, d.goes = m, 0, 0, {}, nil, false
    d.since = -m.long         -- counted from the end of the clip, so a click that comes in its tail still goes on with the run
    plays(p, d, m.clip, m.long, true)
    core.player_factors(p, 0.25, 1, 1, 1, "duello")
    if which ~= "land" then
        sound(if m.damage >= 6 then "spada_forte" else "spada", x, y + 1, z)
        if #dir < 2 then tell(p, `mossa\t{m.name}\t{if dir == "-" then "" else dir}\t{if d.ground then d.combo else d.cuts}`) end
    end
    if D.begun and which ~= "land" then D.begun(p, m, x, y, z, d.fx, d.fz) end
    round(p, "scia", string.format("%s\t%.3f\t%.3f", (string.gsub(which, "%+", "")), d.fx, d.fz))
    if m.step > 0 then
        -- Up to whom it is for and not through them.
        local tx, _, tz = core.mob_pos(d.target)
        local s = m.step
        if tx then s = math.clamp((math.sqrt((tx - x) ^ 2 + (tz :: number - z) ^ 2) - 1.5) * (if which == "thrust" or which == "arrow" then 4 else 7), 0, m.step) end
        local wx, wz = 0, 0
        if m.side then wx, wz = way(d, dir) end
        local vx, vz = d.fx * s + wx * (m.side or 0), d.fz * s + wz * (m.side or 0)
        if d.ground then
            if vx * vx + vz * vz > 0.1 then core.player_launch(p, vx, 0, vz, 0.5) end
        else
            core.player_launch(p, vx, m.up or 3, vz, 0.8)     -- held up by its own cuts
            d.float = clock + (if which == "again" then 1.1 else m.long + 0.25)
            if which ~= "again" then d.vy = 0 end
            floats(p, d)
        end
    end
end

-- Whoever the glove has is let go of, wherever that is.
local function drops(d: Duel)
    if d.caught ~= 0 then foes.let_go(d.caught) end
    d.caught = 0
end

-- What is found is taken with a gesture, and looked at: the glove that seizes the hand held up to it (and so every other time it
-- is put on), the blade drawn off its altar and raised. `at`: when it is theirs. The lens is regia.luau's.
local SCENES: { [string]: { clip: string, long: number, at: number, kind: string } } = {
    [GUANTO] = { clip = "duel_don", long = 2.0, at = 0.68, kind = "guanto" },
    [SPADA] = { clip = "duel_draw", long = 2.4, at = 0.5, kind = "spada" },
    [FALCE] = { clip = "duel_draw", long = 2.4, at = 0.5, kind = "spada" },
}
local function scene(p: number, d: Duel, what: string, tx: number?, tz: number?)
    local x, y, z = core.player_pos(p)
    local s = SCENES[what]
    if x == nil or d.don > 0 then return end
    drops(d)
    d.move, d.next = nil, nil
    local a, _, c = core.player_look(p)
    d.lx, d.lz = a or 0, c or 1
    local fx, fz = d.lx, d.lz
    if tx and tz then fx, fz = tx - x, tz - z end
    local l = math.sqrt(fx * fx + fz * fz)
    if (not d.on or tx) and l > 0.01 then d.fx, d.fz = fx / l, fz / l end
    d.what, d.don = what, clock + s.at
    plays(p, d, s.clip, s.long, true)
    if what == GUANTO then
        d.bare = false
        core.play_sound("cimitero:guanto_presa", x, y + 1, z)
    end
    round(p, "trova", string.format("%.3f\t%.3f\t%s", d.fx, d.fz, s.kind))
    tell(p, string.format("guarda\t%.3f\t%.3f\t%.2f", d.fx, d.fz, s.long))
end
-- The moment it is theirs.
local function takes(p: number, d: Duel, x: number, y: number, z: number)
    d.don = 0
    if d.what == GUANTO then
        d.shows, d.glove = true, true
        core.player_wear(p, WORN, GUANTO_WORN)
        core.play_sound("cimitero:guanto", x, y + 1, z)
        tell(p, "guanto\t1")
        tell(p, "scossa\t3")
    elseif core.bag_count(p, d.what) == 0 then
        -- It is raised with the hand that had the shovel: this goes a square on, if there is one.
        local had = core.held_item(p)
        local puts = had ~= "" and had ~= GUANTO and core.take_item(p, had, 1) > 0
        local got = core.give_item(p, d.what, 1) > 0
        if puts then core.give_item(p, had, 1) end
        if not got then return end
        core.play_sound("cimitero:spada_forte", x, y + 1, z)
        core.play_sound("cimitero:lampo", x, y + 2, z)
    end
end

-- The glove. On whom it can lift it does what the stick says; from far, it fetches them. Whom it cannot move, it goes to.
local function glove(p: number, d: Duel, dir: string)
    local x, y, z = core.player_pos(p)
    if x == nil or not d.glove then return end
    drops(d)
    local lx, lz = way(d, dir)
    if lx == 0 and lz == 0 then lx, lz = d.fx, d.fz end
    if not d.aim then d.target = 0 end
    local id = fetched(d, dir, x, z)
    if id == 0 then id = seek(p, d, x, y, z, 12, lx, lz, if d.aim then -1 else 0.35) end
    if id == 0 then id = seek(p, d, x, y, z, 5, lx, lz, -1) end
    face(p, d, id, x, z, lx, lz)
    local mx, my, mz = core.mob_pos(id)
    local far = math.huge
    if id ~= 0 and mx and my and mz then far = math.sqrt((mx - x) ^ 2 + (mz - z) ^ 2) + math.max(0, math.abs(my - y) - 1.5) end
    if d.ground and d.since >= 0.7 then
        d.combo = 0
        d.run = ""
    end
    if d.ground then d.cuts = 0 end
    local which = (if d.ground then GLOVE else GLOVE_AIR)[dir]
    local light_one = id ~= 0 and foes.light(id)
    local near = far < (if which == "shove" then 5 else 3.3)
    if not near then which = "grab"
    elseif not light_one and (which == "bust" or which == "whip" or which == "plunge") then which = "shove" end    -- too heavy to lift: struck
    if which == "grab" and not d.ground and d.pulls > 0 and near then which = "shove" end
    if which == "grab" and far <= 12.5 then
        local _, _, _, wall = core.raycast(x, y + 1.3, z, (mx :: number - x) / far, (my :: number - y) / far, (mz :: number - z) / far, far)
        if wall and wall < far - 1 then id, far = 0, math.huge end
    end
    local kept = d.target
    if which ~= "grab" and which ~= "plunge" then d.target = id end
    d.run ..= "g"
    local fresh = d.combo == 0 and d.ground
    begin(p, d, which, x, y, z, "g" .. dir)
    d.target = kept
    tell(p, `mossa\t{MOVES[which].name}\tg{dir}\t{if fresh then 1 else 9}`)
    round(p, "mano", string.format("%s\t%d\t%.3f\t%.3f", which, if far <= 12.5 then id else 0, d.fx, d.fz))
    sound(if which == "grab" then "guanto_presa" else "guanto", x, y + 1, z)
    if not d.ground and which == "grab" then
        d.pulls += 1
        if d.pulls <= 1 then d.cuts = 0 end
        core.player_launch(p, 0, 2.4, 0, 0.8)
        d.vy = 0
        d.float = clock + 0.9
        floats(p, d)
    end
    if which == "grab" and id ~= 0 and far <= 12.5 then
        d.had, d.had_t = id, clock + 1.7
        if light_one then
            foes.pull(id, p, d.fx, d.fz, not d.ground)
        else
            -- Heavier than whoever pulls: they are the one who goes.
            local go = math.clamp((far - 1.8) * 4, 0, 15.9)
            core.player_launch(p, d.fx * go, math.clamp((my :: number - y) * 3 + 4, 3, 12), d.fz * go, 1.2)
        end
    elseif which == "bust" or which == "whip" or which == "plunge" then
        d.caught = id
        foes.hold(id, p, which, d.fx, d.fz)
        d.sure = clock + (if which == "plunge" then 1.4 else MOVES[which].hits[1] + 0.1)
        if which == "plunge" then
            d.float = 0
            floats(p, d)
            core.player_launch(p, 0, -15, 0, 1.5)
        end
    elseif which == "hook" and d.ground then
        d.held = true                       -- up with them, always
    end
end

-- A dash, whichever way: quicker than legs and nothing more -- it is the roll that nobody touches.
local function dashes(p: number, d: Duel, dir: string)
    local x, y, z = core.player_pos(p)
    if x == nil or clock < d.dash then return end
    if d.move and (d.move.falls or #d.move.hits > 0 and d.done == 0 and d.t > 0.05) then return end     -- not out of a blow about to land
    if not d.ground then
        if d.dashes > 0 then return end
        d.dashes += 1
    end
    drops(d)
    local wx, wz = way(d, dir)
    if wx == 0 and wz == 0 then
        local a, _, c = core.player_look(p)
        wx, wz = a or d.fx, c or d.fz
        local l = math.max(math.sqrt(wx * wx + wz * wz), 0.01)
        wx, wz = wx / l, wz / l
    end
    d.fx, d.fz = wx, wz
    d.move, d.next = nil, nil
    d.since = math.min(d.since, 0) - 0.24                 -- the run goes on after it
    d.dash = clock + 0.5
    core.player_factors(p, 1, 1, 1, 1, "duello")
    plays(p, d, "duel_dash", 0.3, true)
    d.rush = clock + 0.28
    if not d.ground then
        d.vy, d.float = 0, clock + 0.5
        floats(p, d)
    end
    sound("scatto", x, y, z)
    round(p, "scatto", string.format("%.3f\t%.3f", wx, wz))
end

-- A blow that waited its turn: the blade's, or the glove's ("g" before the way).
local blow: (number, Duel, string) -> ()
local function goes_on(p: number, d: Duel, dir: string)
    if #dir == 2 then glove(p, d, string.sub(dir, 2)) else blow(p, d, dir) end
end

function blow(p: number, d: Duel, dir: string)
    drops(d)
    local x, y, z = core.player_pos(p)
    if x == nil then return end
    if core.held_item(p) == "" then
        core.notice(p, "Ti serve qualcosa in mano. Nella cripta, sull'altare, c'è una pala.")
        return
    elseif not ARMS[core.held_item(p)] then return wrong(p, d) end
    local lx, lz = way(d, dir)
    if lx == 0 and lz == 0 then
        local a, _, c = core.player_look(p)
        lx, lz = a or 0, c or 1
    end
    if not d.aim then d.target = 0 end
    local id = fetched(d, dir, x, z)
    if id == 0 then id = seek(p, d, x, y, z, 7, lx, lz, 0.1) end
    local kept = d.target
    if kept == 0 then d.target = id end
    face(p, d, id, x, z, lx, lz)
    local dig = shovel(p)
    local edge = if core.held_item(p) == AFFILATA then "+" else ""
    local reap = core.held_item(p) == FALCE
    if d.ground then
        d.cuts = 0
        d.combo = if d.since < 0.7 then d.combo % 3 + 1 else 1
        if d.combo == 1 then
            d.run = ""
            -- Aimed, a run may open with the rush or the lift, and that is all of it.
            if d.aim and (dir == "f" or dir == "b") then
                begin(p, d, if dig then (if dir == "f" then "pala_f" else "pala_b") .. edge elseif reap then (if dir == "f" then "falce_f" else "falce_b") elseif dir == "f" then "thrust" else "lift", x, y, z, dir)
                d.combo = 3
            else
                begin(p, d, if dig then "pala1" .. edge elseif reap then "falce1" else "cut1", x, y, z, "-")
            end
        else
            d.run ..= dir
            begin(p, d, if dig then DIG[d.combo - 1][dir] .. edge elseif reap then REAP[d.combo - 1][dir] else GROUND[d.combo - 1][dir], x, y, z, dir)
        end
    else
        local which = "air1"
        if dig then which = "pala_giu" .. edge
        elseif reap then which = if d.cuts >= 2 or dir == "b" then "falce_giu" else "falce_su"
        elseif d.cuts >= 3 or d.aim and dir == "b" then which = "drop"
        elseif d.cuts > 0 then
            which = AIR[d.cuts][dir]
            if which == "again" and d.again then which = "hurl" end       -- up again once a leap
        end
        d.run = if d.cuts == 0 then "^" else d.run .. dir
        d.cuts += 1
        begin(p, d, which, x, y, z, if d.cuts == 1 and not MOVES[which].falls then "-" else dir)
        if which == "again" then d.cuts, d.again = 0, true end
        if MOVES[which].falls then
            d.float = 0
            floats(p, d)
            core.player_launch(p, 0, -15, 0, 1.5)
        end
    end
    d.target = kept
end

local function cut(p: number, d: Duel, m: Move, x: number, y: number, z: number)
    local any = false
    for _, id in core.mob_ids(x, y, z, m.reach + 2, true) do
        if d.struck[id] or not foes.fights(id) then continue end
        local mx, my, mz = core.mob_pos(id)
        if mx == nil or my == nil or mz == nil then continue end
        local dx, dz = mx - x, mz - z
        local far = math.sqrt(dx * dx + dz * dz)
        if far > m.reach or math.abs(my - y) > m.high then continue end
        if far > 0.6 and (dx * d.fx + dz * d.fz) / far < m.wide then continue end
        d.struck[id] = true
        -- What goes all round throws each its own way.
        local ax, az = d.fx, d.fz
        if m.wide < 0 and far > 0.3 and m.does ~= "hold" then ax, az = dx / far, dz / far end
        local full, guarded = foes.struck(id, m, ax, az, p)
        if full < 0 then continue end
        full = math.ceil(full * (D.fierce[p] or 1))
        any = true
        local r = if full > 0 then core.mob_hurt(id, full, x, z) else 1
        foes.thrown(id)
        tell(0, string.format("urto\t%.2f\t%.2f\t%.2f\t%d", mx, my + 1.1, mz, if guarded then 1 else 0))
        -- The demon's fingers leave their mark, whatever it was they did.
        if m.claws then tell(0, string.format("graffio\t%.2f\t%.2f\t%.2f\t%.3f\t%.3f\t%s", mx, my + 1.1, mz, ax, az, m.claws)) end
        sound(if guarded then "parata" elseif m.iron then "pala_colpo" else "colpo", mx, my + 1, mz)
        if not guarded then stile.hit(p, m.name, id, r == 2) end
    end
    if m.iron and D.digs(p, x + d.fx * 1.2, y, z + d.fz * 1.2) then any = true end
    if foes.slashed(p, x, y, z, m, d.fx, d.fz) then
        any = true
        tell(p, "scossa\t1")
    end
    if any and #d.run >= 2 and (m.does ~= "hold" or m.name == "ruota") then
        ran(p, d)
        d.run = ""
    end
    if any then tell(p, `scossa\t{if m.damage > 6 then 3 else 1}`) end
end

local function light(p: number, d: Duel)
    if clock < d.light then return end
    local x, y, z = core.player_pos(p)
    if x == nil then return end
    d.light = clock + 0.17
    local lx, lz = way(d, "f")
    if not d.aim then
        local a, _, c = core.player_look(p)
        lx, lz = a or lx, c or lz
    end
    local id = seek(p, d, x, y, z, 20, lx, lz, 0.35)
    if id == 0 and not d.aim then id = seek(p, d, x, y, z, 14, lx, lz, -1) end
    if id == 0 then
        -- Somebody to talk to is by: the click was for them.
        for _, o in core.mob_ids(x, y, z, 6, true) do if stile.spared[o] then return end end
    end
    if busy(p) then
        if id ~= 0 then wrong(p, d) end
        return
    end
    local ex, ey, ez = x + lx * 14, y + 1.4, z + lz * 14
    if id ~= 0 then
        local mx, my, mz = core.mob_pos(id)
        if mx and my and mz then ex, ey, ez = mx, my + 1, mz end
    end
    local dx, dy, dz = ex - x, ey - y - 1.4, ez - z
    local far = math.max(math.sqrt(dx * dx + dy * dy + dz * dz), 0.01)
    local _, _, _, wall = core.raycast(x, y + 1.4, z, dx / far, dy / far, dz / far, far)
    if wall ~= nil and wall < far - 0.8 then
        id = 0
        ex, ey, ez = x + dx / far * wall, y + 1.4 + dy / far * wall, z + dz / far * wall
    end
    if d.move == nil then
        d.fx, d.fz = dx / far, dz / far
        plays(p, d, "duel_shots", 0.3, true)
    end
    if not d.ground and d.vy < 0 then core.player_launch(p, 0, 0.8, 0, 0.4, false) end
    sound("lume", x, y + 1.4, z)
    tell(0, string.format("lume\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f", x + lx * 0.5, y + 1.4, z + lz * 0.5, ex, ey, ez))
    if id ~= 0 and foes.shut(id, p) then
        tell(0, string.format("urto\t%.2f\t%.2f\t%.2f\t1", ex, ey, ez))
    elseif id ~= 0 then
        foes.grazed(id)
        local r = core.mob_hurt(id, 1, x, z)
        foes.thrown(id)
        stile.hit(p, "lumi", id, r == 2)
    end
end

local function jump(p: number, d: Duel, dir: string)
    local x, y, z = core.player_pos(p)
    if x == nil then return end
    d.float = 0
    if d.ground then
        if d.aim and dir ~= "-" and dir ~= "f" then
            -- The roll: nobody touches who is in it.
            local wx, wz = way(d, dir)
            face(p, d, d.target, x, z, d.fx, d.fz)
            d.move, d.next = nil, nil
            d.safe = clock + 0.5
            if dir == "b" then
                plays(p, d, "backflip", 0.55, true)
                core.player_launch(p, wx * 9, 6, wz * 9, 1)
            else
                plays(p, d, if dir == "r" then "duel_roll_r" else "duel_roll_l", 0.5, true)
                core.player_launch(p, wx * 11, 0, wz * 11, 0.8)
            end
            core.player_factors(p, 1, 1, 1, 1, "duello")
            return
        end
        local wx, wz = way(d, dir)
        d.move, d.next = nil, nil
        core.player_factors(p, 1, 1, 1, 1, "duello")
        if d.clip ~= "duel_guard" then d.leave = 0 end
        core.player_launch(p, wx * 6, 9.2, wz * 6, 1.2)
        d.jumps = 0
        return
    end
    -- In the air: off somebody, if there is somebody; else once off nothing at all.
    for _, id in core.mob_ids(x, y, z, 3, true) do
        local mx, my, mz = core.mob_pos(id)
        if mx and my and mz and foes.fights(id) and (mx - x) ^ 2 + (mz - z) ^ 2 < 1.9 ^ 2 and my < y + 1.2 then
            d.move, d.jumps, d.cuts, d.dashes, d.pulls = nil, 0, 0, 0, 0
            drops(d)
            face(p, d, id, x, z, d.fx, d.fz)
            plays(p, d, "duel_step", 0.36, true)
            local wx, wz = way(d, dir)
            core.player_launch(p, wx * 4, 9.5, wz * 4, 1.2)
            foes.stepped(id)
            sound("passo", x, y, z)
            stile.gain(p, 4)
            tell(0, string.format("anello\t%.2f\t%.2f\t%.2f", mx, my + 1.6, mz))
            return
        end
    end
    if d.jumps < 1 then
        d.jumps += 1
        d.rush = 0
        d.move, d.cuts = nil, 0
        drops(d)
        plays(p, d, "duel_flip", 0.46, false)
        local wx, wz = way(d, dir)
        core.player_launch(p, wx * 6.5, 8.8, wz * 6.5, 1.2)
        sound("salto", x, y, z)
        tell(0, string.format("anello\t%.2f\t%.2f\t%.2f", x, y, z))
    end
end

-- Nothing reaches them for that long: they are looking at a soul that goes home (anime.luau).
function D.spares(p: number, seconds: number)
    local d = of(p)
    d.spared = math.max(d.spared, clock + seconds)
end

-- For the hand (mano.luau): which way the lens looks, and no light thrown by a click that was for something else.
function D.looks(p: number): (number, number) return way(of(p), "f") end
function D.holds(p: number) of(p).light = clock + 0.6 end

-- How hard it is on them. A blow takes HARD of what it says, the rest kept for the next; then for SPARES seconds nothing else
-- reaches them, so two of the dead do not take turns on somebody still reeling; and CALM seconds after the last one they mend.
local HARD, SPARES, CALM, MENDS = 0.5, 1.1, 5, 1.2
-- A blow of theirs that reaches a player: false when it went through a roll.
function D.reaches(p: number, damage: number, fx: number, fz: number): boolean
    local d = of(p)
    if d.on and clock < d.safe then
        if clock - d.saved > 0.4 then
            d.saved = clock
            stile.gain(p, 12)
            tell(p, "schivata")
        end
        return false
    end
    if d.on and clock < d.sure then return false end          -- with somebody in the glove, it is them the blow meets
    if clock < d.spared then return false end
    d.owed += damage * HARD * (D.fierce[p] or 1)
    local takes_ = math.max(1, math.floor(d.owed))
    d.owed = math.max(0, d.owed - takes_)
    d.spared, d.hurt = clock + SPARES, clock
    core.damage(p, takes_)
    stile.struck(p)
    if d.on then
        d.move, d.next, d.combo = nil, nil, 0
        drops(d)
        d.fx, d.fz = -fx, -fz
        plays(p, d, "duel_hurt", 0.36, true)
        core.player_launch(p, fx * 5, 1.5, fz * 5, 0.5)
        tell(p, "scossa\t3")
    end
    return true
end
-- The blade is in something that does not let go of it at once.
function D.sticks(p: number, seconds: number)
    local d = of(p)
    d.stuck = clock + seconds
    d.next = nil
end
function D.dodging(p: number): boolean
    local d = of(p)
    return clock < math.max(d.safe, d.rush)
end
function D.on(p: number): boolean return of(p).on end
function D.yaw(p: number): number return of(p).yaw end

local function begin_duel(p: number, d: Duel, on: boolean)
    if d.on == on then return end
    d.on, d.float, d.low, d.falls = on, 0, false, -25
    d.move, d.aim, d.target, d.next, d.clip = nil, false, 0, nil, ""
    core.player_clip(p, "")
    core.player_factors(p, 1, 1, 1, 1, "duello")
    if on then core.body_movement(p, 6.4, 6.4) else core.body_movement(p, 4.3, 5.6) end
end

local function heard(p: number, w: { string })
    local d = of(p)
    if w[1] == "duello" then
        -- Whoever comes out with nothing in their hands did not see the shovel: it is theirs all the same.
        local L = require("./layout")
        local x, _, z = core.player_pos(p)
        local at_door = x ~= nil and math.abs(x - L.AX - 0.5) < 4 and math.abs(z :: number - L.PORTA_Z) < 6
        if w[2] == "1" and at_door and not armed(p) then core.give_item(p, PALA, 1) end
        return begin_duel(p, d, w[2] == "1")
    end
    if w[1] == "infila" then
        -- With it in the right hand, the other button puts it on, or takes it off.
        local x, y, z = core.player_pos(p)
        if x == nil or core.held_item(p) ~= GUANTO or d.don > 0 or clock < d.leave then return end
        if d.bare then scene(p, d, GUANTO) else
            drops(d)
            d.bare = true
            core.play_sound("cimitero:guanto", x, y + 1, z)
        end
        return
    elseif w[1] == "visto" then
        -- The eyes were turned with the lens: back the way they looked.
        local x, y, z = core.player_pos(p)
        if x and not d.on and d.what ~= "" then core.player_place(p, x, y, z, d.lx, 0, d.lz) end
        d.what = ""
        return
    end
    if not d.on then return end
    local dir = if w[2] and #w[2] == 1 then w[2] else "-"
    if w[1] == "regia" then
        d.yaw = math.clamp(tonumber(w[2]) or 180, -720, 720)
    elseif w[1] == "mira" then
        d.aim = w[2] == "1"
        d.target = 0
        if d.aim then
            local x, y, z = core.player_pos(p)
            local lx, lz = way(d, "f")
            if x then d.target = seek(p, d, x, y, z, 20, lx, lz, 0.2) end
            if x and d.target == 0 then d.target = seek(p, d, x, y, z, 14, lx, lz, -1) end
        end
        tell(p, `mira\t{d.target}`)
    elseif w[1] == "altro" then
        local x, y, z = core.player_pos(p)
        if x == nil or not d.aim then return end
        local list, first = {} :: { number }, 0
        for _, id in core.mob_ids(x, y, z, 20, true) do if foes.fights(id) then table.insert(list, id) end end
        for i, id in list do if id == d.target then first = i end end
        if #list > 0 then d.target = list[first % #list + 1] end
        tell(p, `mira\t{d.target}`)
    elseif w[1] == "colpo" then
        if d.move and d.t < d.move.free or clock < math.max(d.safe - 0.1, d.rush, d.stuck) then d.next = dir else blow(p, d, dir) end
    elseif w[1] == "verso" then
        -- The stick a moment behind the click still counts, while the blow waits its turn.
        if d.next == "-" then d.next = dir elseif d.next == "g-" then d.next = "g" .. dir end
    elseif w[1] == "su" then d.held = w[2] == "1"
    elseif w[1] == "guanto" then
        if not d.glove then return end
        if d.move and d.t < d.move.free or clock < math.max(d.safe - 0.1, d.rush, d.stuck) then d.next = "g" .. dir else glove(p, d, dir) end
    elseif w[1] == "scatto" then dashes(p, d, dir)
    elseif w[1] == "luce" then light(p, d)
    elseif w[1] == "salto" then jump(p, d, dir)
    elseif w[1] == "provoca" and d.move == nil and d.ground and d.clip ~= "duel_taunt" then
        local x, y, z = core.player_pos(p)
        local a, _, c = core.player_look(p)
        d.fx, d.fz = a or d.fx, c or d.fz
        plays(p, d, "duel_taunt", 1.1, true)
        if x and y and z then
            stile.taunt(p, foes.taunted(x, y, z))
            sound("rintocco", x, y + 2, z)
        end
    end
end

core.event.on("core:net_message", function(ev) heard(ev.player :: number, string.split(ev.text :: string, "\t")) end)
-- Nor is a bow drawn here (mods/archery).
core.event.on("archery:pre_draw", function(ev)
    ev.cancel = true
    wrong(ev.player :: number, of(ev.player :: number))
end)
core.event.on("core:died", function(ev)
    local d = all[ev.player :: number]
    -- Still in the fight when they get up: their machine never left it.
    if d and d.on then
        begin_duel(ev.player :: number, d, false)
        begin_duel(ev.player :: number, d, true)
    end
end)

local function step(p: number, d: Duel, dt: number)
    local x, y, z = core.player_pos(p)
    if x == nil then
        all[p] = nil
        return
    end
    if d.on then core.no_fall(p, 1) end   -- who fights in the air comes down from there
    d.vy = (y - d.y) / math.max(dt, 0.001)
    d.y = y
    d.still = if math.abs(d.vy) < 0.3 then d.still + dt else 0
    local under = core.get_block(x // 1, (y - 0.15) // 1, z // 1)
    local was = d.ground
    d.ground = math.abs(d.vy) < 3.2 and (under ~= nil and core.node_solid(under) or d.still > (if d.low then 0.3 else 0.12))
    if d.don > 0 and clock >= d.don then takes(p, d, x, y, z) end
    if not d.on then
        if (d.clip == "duel_don" or d.clip == "duel_draw") and clock >= d.leave then
            d.clip = ""
            core.player_clip(p, "")
        end
        return
    end
    floats(p, d)
    if clock > d.hurt + CALM and clock >= d.mends then
        d.mends = clock + MENDS
        if core.health(p) > 0 then core.heal(p, 1) end
    end
    d.t += dt
    d.since += dt
    if d.ground and not was then
        d.jumps, d.cuts, d.again, d.dashes, d.pulls = 0, 0, false, 0, 0
        if d.move and d.move.falls then
            local fell = d.move
            drops(d)
            begin(p, d, "land", x, y, z, "-")
            cut(p, d, fell, x, y, z)
            sound("spada_forte", x, y, z)
            tell(0, string.format("botto\t%.2f\t%.2f\t%.2f", x, y, z))
            tell(p, "scossa\t4")
        elseif d.move and d.move.up then
            d.move, d.leave = nil, 0
        end
    end
    -- A dash lasts as long as it is pushed: the engine takes no more than 16 m/s at once, and legs would stop it.
    if clock < d.rush then
        core.player_launch(p, d.fx * RUSH, if d.ground then 0 else 0.6, d.fz * RUSH, 0.12)
    elseif d.rush > 0 then
        d.rush = 0
        if not d.ground then core.player_launch(p, d.fx * 4, 0, d.fz * 4, 0.1) end       -- in the air nothing else would
    end
    local m = d.move
    if m and (m == MOVES.lift or m == MOVES.hook) and d.held and not d.goes and d.t > 0.2 and d.ground then
        d.goes, d.float = true, clock + 1.1
        core.player_launch(p, d.fx * 0.5, 9.4, d.fz * 0.5, 1.4)
    end
    if m then
        while d.done < #m.hits and d.t >= m.hits[d.done + 1] do
            d.done += 1
            if m.name ~= "affondo" then d.struck = {} end
            if d.caught ~= 0 then
                drops(d)
                d.sure = 0
                if m == MOVES.bust then
                    sound("spada_forte", x, y, z)
                    tell(0, string.format("botto\t%.2f\t%.2f\t%.2f", x + d.fx * 1.5, y, z + d.fz * 1.5))
                    tell(p, "scossa\t3")
                end
            end
            cut(p, d, m, x, y, z)
        end
        if d.t >= m.free and d.next and clock >= d.stuck then
            local dir = d.next
            d.move, d.next, d.since = nil, nil, 0
            return goes_on(p, d, dir)
        end
        if d.t >= m.long then
            d.move, d.since = nil, 0
            core.player_factors(p, 1, 1, 1, 1, "duello")
        end
    elseif d.next and clock >= math.max(d.safe - 0.1, d.rush, d.stuck) then
        local dir = d.next
        d.next = nil
        return goes_on(p, d, dir)
    end
    if d.target ~= 0 and core.mob_life(d.target) == nil then
        d.target = if d.aim then seek(p, d, x, y, z, 16, d.fx, d.fz, -1) else 0
        if core.mob_life(d.target) == nil then d.target = 0 end
        tell(p, `mira\t{d.target}`)
    end
    -- Nothing doing: the blade on the shoulder, eyes on whom it aims at.
    if d.move == nil and clock >= d.leave then
        local clip = if core.held_item(p) == SPADA or core.held_item(p) == FALCE or shovel(p) then "duel_guard" else ""
        local tx = core.mob_pos(d.target)
        if d.target ~= 0 and tx and clip ~= "" then
            face(p, d, d.target, x, z, d.fx, d.fz)
            core.player_clip(p, clip, d.fx, d.fz)
            d.clip = "aims"
        elseif d.clip ~= clip then
            d.clip = clip
            core.player_clip(p, clip)
        end
    end
end

-- Something of the story put in their hands, with the gesture that goes with it.
function D.finds(p: number, item: string) scene(p, of(p), item) end
-- Whether their feet are on something.
function D.ground(p: number): boolean return of(p).ground end

-- What a shovel finds where it comes down (scavi.luau): whether there was anything.
function D.digs(_p: number, _x: number, _y: number, _z: number): boolean return false end

function D.start(the_stile: any, the_foes: any)
    stile, foes = the_stile, the_foes
    -- One begins with a shovel somebody left on the altar in the crypt. The blade is in the stone hands of the lady on the avenue, who
    -- opens them when two souls are at peace; and the glove is on the cathedral's altar.
    local L = require("./layout")
    local again = 0.0
    -- What lies in the world for whoever has not got it: over a stone, turning, and theirs when they come up to it.
    type Gift = { at: { x: number, y: number, z: number }, item: string, says: string, shown: boolean }
    local GIFTS: { Gift } = {
        { at = { x = L.ALTARE.x, y = L.ALTARE.y + 1, z = L.ALTARE.z }, item = PALA, shown = false,
          says = "Una pala da becchino, con la terra ancora fresca. Meglio di niente." },
        { at = L.SPADA, item = SPADA, shown = false,
          says = "La Promessa. Sul filo c'è inciso: «finché morte non ci riunisca»." },
        { at = L.GUANTO, item = GUANTO, shown = false,
          says = "Il guanto demoniaco. Si chiude da solo sulla mano sinistra: all'anulare ha già una fede.  (C)" },
    }
    local function at_peace(): number
        local n = 0
        for i = 1, 4 do if core.storage_get("lapidi:" .. i) == "1" then n += 1 end end
        return n
    end
    local told: { [number]: number } = {}
    core.event.on("core:tick", function(ev)
        clock += ev.dt
        for _, p in core.players() do step(p, of(p), ev.dt) end
        again -= ev.dt
        if again > 0 then return end
        again = 0.3
        for _, p in core.players() do
            local d = of(p)
            local near = d.on and foes.count(p, 12) > 0
            if near ~= d.foes then
                d.foes = near
                tell(p, if near then "vicini\t1" else "vicini\t0")
            end
        end
        for _, p in core.players() do
            local d = of(p)
            local has = core.bag_count(p, GUANTO) > 0
            if not has then d.bare = false end
            -- Already theirs when they come in: it is on them, with no gesture made of it.
            local on = has and not d.bare and not (d.don > 0 and d.what == GUANTO)
            if on ~= d.shows then
                d.shows, d.glove = on, on
                core.player_wear(p, WORN, if on then GUANTO_WORN else 0)
                tell(p, if on then "guanto\t1" else "guanto\t0")
            end
            local x, y, z = core.player_pos(p)
            if x == nil then continue end
            for _, g in GIFTS do
                local a = g.at
                local near2 = (x - a.x - 0.5) ^ 2 + (z - a.z - 0.5) ^ 2
                if near2 > 30 * 30 then continue end
                -- It is there until whoever comes near has one.
                local there = if g.item == PALA then not armed(p) else core.bag_count(p, g.item) == 0
                if there ~= g.shown then
                    g.shown = there
                    core.show_item(a.x, a.y, a.z, if there then core.item_id(g.item) else 0)
                end
                if g.item == SPADA then
                    local hands = if at_peace() < 2 then "cimitero:mani_chiuse" else "cimitero:mani_aperte"
                    if core.node_name(core.get_block(a.x, a.y, a.z)) ~= hands then core.set_block(a.x, a.y, a.z, core.node_id(hands)) end
                end
                if near2 >= 2.8 ^ 2 or math.abs(y - a.y) >= 3 or core.bag_count(p, g.item) > 0 or d.don > 0 or clock < d.leave then continue end
                if g.item == PALA then
                    if not armed(p) and core.give_item(p, PALA, 1) > 0 then
                        core.play_sound("cimitero:pala_colpo", x, y + 1, z)
                        core.notice(p, g.says)
                    end
                    continue
                end
                -- Not with the dead at one's throat, nor halfway through a blow.
                if foes.count(p, 6) > 0 or d.move or not d.ground then continue end
                if g.item == SPADA and at_peace() < 2 then
                    if clock > (told[p] or 0) then
                        told[p] = clock + 9
                        core.notice(p, "Due mani di pietra stringono una spada, ai piedi della Dama. Si apriranno quando due anime saranno in pace.")
                    end
                elseif g.item == GUANTO then
                    if core.give_item(p, GUANTO, 1) > 0 then
                        scene(p, d, GUANTO)
                        core.notice(p, g.says)
                    end
                else
                    D.spares(p, 3)
                    scene(p, d, SPADA, a.x + 0.5, a.z + 0.5)
                    core.notice(p, g.says)
                end
            end
        end
    end)
end

return D
