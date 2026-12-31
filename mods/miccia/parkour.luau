--!strict
-- The trials: beside the pad after the second rope, the two of them falling
-- for ever, out of a portal and into the one under it. The rope gun (their own
-- machine tells of the shot: init.luau's `rope`) puts two ropes over a crane's arm
-- at the pad's edge: each takes his with both hands as he goes by, swings on
-- it, over the pad and out again, and lets go over the pad. The bomb stays in
-- there, falls faster and faster, and goes off twice.
local S = require("./scena")
local T = require("./talk")
local CX, CZ, LOW, TOP = -95, 10.5, 16, 42       -- the way they fall
local X, Y, Z = -95.5, 30, 3.0                   -- where they come down, on the pad
local FAST = 13                                   -- m/s: they are to be seen going by
local AT: { [string]: number } = { pepe = 0.6, bruno = -0.6 }           -- each on his own side of the middle, there and on the ropes

-- The swing, with the same numbers as tools/make_famiglia_clips.py (bom_corda, which leans them with the rope): the
-- arm's underside, and how far along z the ropes go through it; from their feet to their fists over their heads; the rope.
local BEAM, RING = 38, 6.5
local REACH: { [string]: number } = { pepe = 1.01, bruno = 1.75 }
local ROPE: { [string]: number } = { pepe = 6.49, bruno = 5.75 }
local IN, OUT, LETS_GO = math.rad(-36), math.rad(30), 3.35
local function ease(k: number): number return 0.5 - 0.5 * math.cos(math.clamp(k, 0, 1) * math.pi) end
local function swing(start: number, t: number): number       -- how far out from under the arm, t seconds after he took it
    if t < 1.15 then return start + (IN - start) * math.sin(t / 1.15 * math.pi / 2) end
    if t < 2.55 then return IN + (OUT - IN) * ease((t - 1.15) / 1.4) end
    return OUT + (IN - OUT) * ease((t - 2.55) / 1.15)
end

type Hung = { t: number, start: number, long: number, off: { number }? }      -- off: where he was when he let go, x y z t
local shot, finder = 0, 0                         -- ticks since the ropes were, and by whom
local hung: { [string]: Hung } = {}
local landed = 0

local function lands(s: S.Show, who: string, x: number, y: number, z: number)
    core.mob_velocity(s.actors[who].id, 0, 0, 0)
    S.act(s, who, "bom_china_su")                 -- down on a knee with it, and up
    S.after(11, function() if s.doing[who] == "bom_china_su" then S.act(s, who, "") end end)
    S.sound("tonfo", x, y, z)
    S.tell("puff", x, y + 0.2, z)
    landed += 1
    if landed == 2 then
        s.lamp = { s.x + s.dx * 0.8, s.y + 1.9, s.z + s.dz * 0.8, 1 }          -- up here at night there is no other
        S.after(24, function() S.go(finder) end)
    end
end
-- Where he is to be by the next tick.
local function hangs(s: S.Show, who: string, h: Hung, x: number, y: number, z: number)
    local id = s.actors[who].id
    h.t += 0.05
    local off = h.off
    if off then
        -- Down onto his place, as he would fall.
        local tx, ty, tz = S.at(s, if who == "pepe" then { 0, -0.8 } else { 0, 0.8 })
        local t = h.t - off[4]
        local whole = (2 + math.sqrt(4 + 50 * math.max(off[2] - ty, 0))) / 25
        if t >= whole then
            core.mob_place(id, tx, ty, tz)
            hung[who].t = -1
            return lands(s, who, tx, ty, tz)
        end
        local k = t / whole
        core.mob_velocity(id, (off[1] + (tx - off[1]) * k - x) * 20, (off[2] + 2 * t - 12.5 * t * t - y) * 20, (off[3] + (tz - off[3]) * k - z) * 20)
        return
    end
    if h.t >= LETS_GO then
        h.off = { x, y, z, h.t }
        S.act(s, who, "jump_loop")
        S.tell("rope_off", id)
        return
    end
    local out = swing(h.start, h.t)
    local lean = out * ease(h.t / 0.35)
    -- It gives a little as it takes his weight.
    local long = ROPE[who] + (h.long - ROPE[who]) * math.exp(-8 * h.t) + 0.2 * math.exp(-5 * h.t) * math.sin(16 * h.t)
    local ty = BEAM - long * math.cos(out) - REACH[who] * math.cos(lean)
    local tz = RING + long * math.sin(out) + REACH[who] * math.sin(lean)
    core.mob_velocity(id, (CX + AT[who] - x) * 20, (ty - y) * 20, (tz - z) * 20)
end
local function every(s: S.Show)
    if s.state ~= "here" then return end
    if shot > 0 then shot += 1 end
    for i, who in { "pepe", "bruno" } do
        local id = s.actors[who].id
        local x, y, z = core.mob_pos(id)
        if x == nil then continue end
        local h = hung[who]
        if h then
            if h.t >= 0 then hangs(s, who, h, x, y, z) end
            continue
        end
        -- In the middle of the two openings, or what comes out of one would miss the other; and with the ropes out,
        -- not all the way to the bottom first: from where nobody sees him.
        if math.abs(x - CX) > 1.3 or math.abs(z - CZ) > 1.3 or y < (if shot > 0 then Y - 5 else LOW - 2) then
            core.mob_place(id, CX + AT[who], TOP - 2.5 - i * 3, CZ)
        end
        core.mob_velocity(id, 0, -FAST, 0)
        if shot == 0 then continue end
        core.mob_face(id, x, z - 10)
        -- As he goes by the end of his.
        local over = y - (BEAM - math.sqrt(ROPE[who] ^ 2 - (CZ - RING) ^ 2) - REACH[who])
        if shot > 9 and over <= 0.4 and over > -0.4 then
            local down, out = BEAM - y - REACH[who], z - RING
            hung[who] = { t = 0, start = math.atan2(out, down), long = math.sqrt(down * down + out * out) }
            S.act(s, who, "bom_corda")
            S.tell("rope_on", id)
            S.sound("corda", x, y + REACH[who], z)
            hangs(s, who, hung[who], x, y, z)
        end
    end
end
local function catches(s: S.Show, p: number, dx: number, dy: number, dz: number)
    local x, y, z = core.player_pos(p)
    if x == nil then return end
    -- The nearest the shot comes to where they fall, seen from over it.
    local flat = dx * dx + dz * dz
    if flat < 0.02 then return end
    local t = ((CX - x) * dx + (CZ - z) * dz) / flat
    local ex, ey, ez = x + dx * t, y + 1.6 + dy * t, z + dz * t
    if t < 0 or t > 45 or (ex - CX) ^ 2 + (ez - CZ) ^ 2 > 2.2 ^ 2 or ey < LOW - 2 or ey > TOP + 2 then return end
    shot, finder = 1, p
    for who, a in s.actors do
        S.tell("rope", CX + AT[who], BEAM, RING, a.id, core.player_body(p), ROPE[who], math.asin((CZ - RING) / ROPE[who]), REACH[who])
    end
    s.lamp = { CX, Y + 3.5, RING + 1, 1 }
    S.tell("lamp", CX, Y + 3.5, RING + 1, 1)
    S.sound("corda", x, y + 1, z)
    S.tell("spin", CX, TOP - 0.3, CZ, LOW + 0.3, 300)
end
local function heard(s: S.Show, p: number, text: string)
    local dx, dy, dz = core.player_look(p)
    if text == "rope" and shot == 0 and dx then catches(s, p, dx, dy, dz) end
end
-- The rope that was not shot, straight at where they fall.
local function opens(s: S.Show, p: number)
    local x, y, z = core.player_pos(p)
    if x == nil or shot > 0 then return end
    local dx, dy, dz = CX - x, Y + 1 - y - 1.6, CZ - z
    local far = math.sqrt(dx * dx + dy * dy + dz * dz)
    catches(s, p, dx / far, dy / far, dz / far)
end
-- The crane is the course's own (games/parkour); a world kept from before has none.
local function crane()
    local steel = core.node_id("parkour:steel")
    if steel == 0 or core.get_block(-95, BEAM, 6) == steel then return end
    for x = -99, -93 do core.set_block(x, BEAM, 6, steel) end
    for y = 24, BEAM - 1 do core.set_block(-99, y, 6, steel) end
    core.set_block(-98, BEAM - 1, 6, steel)
end
local function gate(open: boolean)
    if not open then
        core.portal_close(CX, LOW, CZ)
        core.portal_close(CX, TOP, CZ)
        return
    end
    local low = core.portal_open(CX, LOW, CZ, 2, 1, 0, 1.6, 1.6, 1)
    local top = core.portal_open(CX, TOP, CZ, 2, -1, 0, 1.6, 1.6, 2)
    if low >= 0 and top >= 0 then core.portal_link(low, top) end
end

local function steps(s: S.Show, new: boolean): { T.Step }
    return S.join({
        { who = "pepe", look = "happy", say = "Terra! Terra vera! Bruno, senti com'è ferma!" },
        { who = "bruno", look = "plain", say = "Grazie. Cominciavo a contare i giri." },
        { who = "pepe", look = "happy", say = "Quattrocentododici!" },
    }, if new then { S.WHO[2], S.WHO[3] } else {
        { who = "pepe", look = "happy", say = "Ah, sei tu! Lo dicevo che prima o poi passava qualcuno." },
    }, S.counts(s), {
        { who = "pepe", look = "plain", say = "Solo che la bomba è rimasta là dentro." },
        { who = "bruno", to = "pepe", look = "scared", say = "Accesa, Pepe?" },
        { who = "pepe", to = "bruno", look = "happy", say = "Un po' sì." },
        { ask = {
            { "Come ci siete finiti?", {
                { who = "bruno", look = "sad", say = "Ho aperto un'uscita sotto i piedi." },
                { who = "pepe", look = "happy", say = "E l'altra sopra la testa. Così non ci perdevamo!" },
            } },
            { "E adesso cosa succede?", {
                { who = "pepe", look = "happy", say = "Cade sempre più forte. Quando scoppia, incolla il sopra col sotto!" },
                { who = "bruno", look = "scared", say = "Facciamo un passo indietro." },
            } },
        }, silent = { { who = "pepe", look = "sad", say = "Mi gira la testa. Dal basso in alto." } } },
        { who = "bruno", to = "pepe", look = "scared", say = "Pepe. Il fischio è cambiato." },
        { who = "bruno", look = "scared", wait = 30, run = function()
            S.tell("spin", 0, 0, 0, 0, 0)
            S.bang(s, CX, 24, CZ, false)
        end },
        { who = "pepe", to = "bruno", look = "angry", say = "...Quasi." },
        { wait = 26, run = function()
            S.bang(s, CX, 36, CZ, false)
            S.tell("fog", CX, 36, CZ, 0.8)
        end },
        { who = "pepe", to = "bruno", look = "scared", say = "...Quasi." },
        { who = "bruno", to = "pepe", look = "sad", say = "Quasi. Due volte." },
        { who = "pepe", to = "away", look = "sad", say = "Mentre cadevo ho pensato: se non arrivo mai in fondo, non rompo niente." },
        { who = "bruno", to = "pepe", look = "plain", say = "E nemmeno aggiusti niente." },
        { who = "pepe", to = "bruno", look = "happy", say = "...È vero! Non ci avevo pensato." },
        { who = "bruno", look = "plain", say = "Ci hai tirati fuori al volo. È la seconda volta." },
        { who = "pepe", to = "bruno", look = "scared", say = "La seconda? E la prima quand'è stata?" },
        { ask = {
            { "Già. Quando?", {
                { who = "bruno", to = "away", look = "sad", say = "...Dicevo così." },
                { who = "pepe", to = "bruno", look = "plain", say = "Non dici mai così." },
            } },
            { "Non ero io.", {
                { who = "bruno", look = "sad", say = "No. Però era uguale." },
                { who = "pepe", to = "bruno", look = "scared", say = "Uguale come?" },
            } },
        }, silent = { { who = "bruno", to = "away", look = "sad", say = "...Dicevo così." } } },
        S.hint(),
        { who = "pepe", to = "bruno", look = "happy", say = "Bruno, apri! Ma di lato, stavolta." },
        S.APRI[2],
    })
end

return {
    place = "parkour", rift = false, near = 4, waits = true,
    spot = { x = X, y = Y, z = Z, dx = 0, dz = -1, see = 46, from = { -92.5, 30, 0.8 }, inside = { -90.2, 30, 1.5, -94.6, 33.5, 7.5 } },
    stands = { pepe = { -7.5, 0 }, bruno = { -7.5, 0 } }, exit = { 0, 3 },
    calls = { { "pepe", "scared", "Bruno! Siamo caduti!" }, { "bruno", "plain", "Lo so. Da dieci minuti." } },
    chases = {},
    laid = function(_)
        shot, landed = 0, 0
        table.clear(hung)
        crane()
        gate(true)
    end,
    ends = function(_)
        gate(false)
        S.tell("spin", 0, 0, 0, 0, 0)
        S.tell("rope_none")
    end,
    every = every, heard = heard, opens = opens,
    busy = function(_) return shot > 0 and landed < 2 end,
    steps = steps,
} :: S.Play
