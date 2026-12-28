--!strict
-- The belly, on the server (ventre_pianta.luau: its rooms; ventre_schermo.luau: what
-- is seen of it): the eighth notch. The seven worlds shut, the ring turns inside
-- out like a glove and everybody on it is inside the enemy, in the dark.
-- Nobody fights here. A room has three mouths, and one of them goes on; the
-- others fold back onto the room's own beginning.
--
--   1, 2  the way is where Vela's scream comes from. Words lie: the enemy has only
--         other people's, and says them from the wrong mouths. Behind, the belly closes;
--   3     it listens: whoever moves then is found. That is also when one hears the scream;
--   4     the scream does not get here any more. Two shadows go into two mouths, and the
--         taller one knows the way: he has been here longer;
--   5     home, or what was eaten of it. Bruno's device opens the way out, if one lives
--         long enough while the square closes on them. Somebody goes out behind them.
--
-- In between, what the taller copy remembers. Who gets caught begins the room
-- again; those inside go together, from a room to the next.
local L = require("./layout")
local P = require("./ventre_pianta")
local W = {}
local X, G = P.X, L.G
local TURNS = { 1, 2, 2, 2, 1 }             -- right mouths, room by room
local PACE = { 0.55, 0.75, 0, 0.8 }         -- how fast it closes, nodes a second
local SCREAM = 5.5                          -- seconds from one scream to the next
local HEAT = 16.0                           -- what Bruno's device takes, at the end
W.HEAT = HEAT

for _, n in { "camice", "camice_human", "camice_woman", "camice_mole", "camice_frog" } do core.register_model("soglia:" .. n, n .. ".gltf") end

type Battle = { hurts: (p: number, n: number) -> () }
local T = 0.0
local on = false
local room, turn, right, wrong = 1, 1, 2, 1
local since, from = 0.0, 0.0                -- when the room began, and when what follows wakes
local front = 0.0                           -- how far it has closed, along the room from its beginning
local next_call, next_voice = 0.0, 0.0
local listens = 0.0                         -- when it will be listening, the third room
local warned, haste = false, 1.0
local shades = 0.0
local heat, lit, out = 0.0, false, 0.0      -- the device: how warm, going, and when the way out opened
local next_mark = 0.0
local marks: { { x: number, z: number, t: number } } = {}
local safe: { [number]: number } = {}
local last: { [number]: { number } } = {}
local lines: { { t: number, text: string } } = {}
W.finished = function() end

function W.done(): boolean return core.storage_get("ventre") == "9" end
function W.inside(x: number): boolean return math.abs(x - X) < 200 end
local function there(): { number }
    local list = {}
    for _, p in core.players() do
        local x = core.player_pos(p)
        if x and W.inside(x) then table.insert(list, p) end
    end
    return list
end
local function tells(text: string) for _, p in there() do core.net.send(p, text) end end
local function says(wait: number, text: string) table.insert(lines, { t = T + wait, text = text }) end
local function sound(name: string, x: number, y: number, z: number) core.play_sound("soglia:" .. name, X + x, G + y, P.ROOMS[room].z + z) end
-- The middle of a mouth, from the room's.
local function mouth(side: number, far: number): (number, number)
    local w, h = P.WAYS[side], P.ROOMS[room].half + far
    return 0.5 + w[1] * h, 0.5 + w[2] * h
end
local function state(): string
    return string.format("ventre\t%d\t%d\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f", room, turn, since, from, front, listens, heat, if lit then 1 else 0, out)
end
local function puts(p: number, dx: number?, dy: number?, dz: number?, side: number?, deep: number?)
    local r = P.ROOMS[room]
    core.player_place(p, X + 0.5 + (side or (math.random() - 0.5) * 1.2), G + 1.05, r.z + 0.5 + r.half + 1 + (deep or 5.4), dx or 0, dy or 0.05, dz or -1)
    safe[p], last[p] = T + 2, nil :: any
end
local function picks()
    local was = right
    right = math.random(3)
    if right == was and math.random() < 0.6 then right = right % 3 + 1 end
    wrong = (right + math.random(2) - 1) % 3 + 1
end
-- What is remembered on coming into a room, and how long it takes; the rest waits.
local MEMORY = { 0, 11, 9, 13, 0 }
W.MEMORY = MEMORY
local function begins(first: boolean)
    picks()
    since = T
    from = T + (if first then MEMORY[room] else 0) + (if room == 1 then 7 else 3)
    front, shades = P.ROOMS[room].half + P.DEEP + 2, from
    next_call, next_voice = from - 1.5, from + 1.5
    listens, warned, haste = from + 3, false, 1
    heat, lit, out, marks = 0, false, 0, {}
    lines = {}
    if first then
        tells(string.format("vricordo\t%d\t%.2f", room, T))
        if room == 1 then
            says(1.5, "Vela: «Mi senti? Ti ha inghiottito! Non credere alle parole, là dentro. Nemmeno alle mie!»")
            says(5.5, "Vela: «Segui l'urlo. Quello non lo sa rifare nessuno.»")
        elseif room == 2 then
            says(1.0, "Un ponte che brucia. Fra i rottami c'è una bambina.")
            says(5.0, "Si toglie il camice e le spegne il fuoco addosso. Non dice una parola.")
        elseif room == 3 then
            says(0.8, "Lui si è svegliato prima di te. Anni prima.")
            says(4.6, "Stava ascoltando qualcosa. E qualcosa ascoltava lui.")
        elseif room == 4 then
            says(0.8, "Pepe e Bruno, e lui in piedi davanti alla porta.")
            says(4.6, "Si toglie il congegno dal polso e lo dà a Bruno. Loro scappano. Lui resta.")
            says(9.0, "Era la stessa persona. Vela, Bruno: sempre lui.")
        else
            says(1.5, "Casa. O quello che ne hanno mangiato.")
        end
    elseif room == 4 then says(0.5, "L'urlo qui non arriva più. Ma qualcuno conosce la strada.") end
    core.net.send(0, state())
end
function W.starts(k: number?)
    on = true
    room = math.clamp(k or tonumber(core.storage_get("ventre")) or 1, 1, P.LAST)
    turn = 1
    core.log(`soglia: ventre, stanza {room}`)
    begins(true)
end
-- Everybody in, from the ring.
function W.takes(list: { number }, k: number?)
    -- Whoever comes back to it finds the others where they are.
    if k or not on or #there() == 0 then W.starts(k) end
    for _, p in list do
        core.heal(p, 100)
        core.net.send(p, "nero")
        puts(p)
    end
    tells(state())
    tells(string.format("vricordo\t%d\t%.2f", room, T))
end
function W.resets()
    core.storage_set("ventre", "")
    on = false
end

-- Found, or closed upon: the room from its beginning.
local CAUGHT = { "Ti ha rimesso all'inizio. Qui dentro la strada la decide lui.", "Inghiottito un'altra volta. Ricomincia da qui.", "Si è chiuso su di te. Un'altra volta, dall'inizio." }
local function caught(p: number)
    if T < (safe[p] or 0) then return end
    core.net.send(p, "nero")
    core.net.send(p, "botta")
    core.net.send(p, "dice\t" .. CAUGHT[math.random(#CAUGHT)])
    puts(p)
    core.play_sound("soglia:botto", X, G + 2, P.ROOMS[room].z)
    front, from = P.ROOMS[room].half + P.DEEP + 2, math.max(from, T + 2.5)
    if room == P.LAST then heat = math.max(0, heat - 4) end
end
-- Through a mouth: where space folds, on the same foot and looking the same way.
local function folds(p: number, side: number, off: number)
    local dx, dy, dz = core.player_look(p)
    if dx == nil or dy == nil or dz == nil then return end
    if side == 1 then dx, dz = -dz, dx elseif side == 3 then dx, dz = dz, -dx end
    if side == right then
        turn += 1
        if turn > TURNS[room] then
            room, turn = room + 1, 1
            core.storage_set("ventre", tostring(room))
            core.log(`soglia: ventre, stanza {room}`)
            begins(true)
        else begins(false) end
        for _, q in there() do
            if q == p then continue end
            core.net.send(q, "nero")
            puts(q)
        end
        core.play_sound("soglia:portale", X, G + 2, P.ROOMS[room].z + P.start(room))
    else
        front, haste = P.ROOMS[room].half + P.DEEP + 1, math.min(2, haste + 0.25)
        core.net.send(p, "vsbaglia")
        core.play_sound("soglia:scarto", X, G + 2, P.ROOMS[room].z + P.start(room))
    end
    core.net.send(p, "vpiega")
    -- Into a new room one looks where there is something to be seen.
    if T == since and turn == 1 then dx, dy, dz = 0, 0, -1 end
    puts(p, dx, dy, dz, math.clamp(off, -1, 1), P.FOLD)
    safe[p] = T + 1
end

-- Lines the game has already heard from somebody.
local STOLEN = {
    { "«Tu! Ti devo la vita.»" }, { "«Quella è la tua porta.»" }, { "«Di qua! Presto!»" }, { "«Quasi. Di nuovo.»", "bruno_line02" }, { "«Ti farai male, Pepe.»", "bruno_line01" },
    { "«Eri più alto, però.»" }, { "«Vieni. È da questa parte.»" }, { "«Questa volta no!»", "pepe_line01" },
} :: { { string } }
local function calls()
    local x, z = mouth(right, 5)
    sound("vela_urlo", x, 2, z)
    tells(string.format("vurlo\t%d\t%.2f", right, T))
end
local function lies()
    local s = STOLEN[math.random(#STOLEN)]
    local x, z = mouth(wrong, 4)
    if s[2] then sound(s[2], x, 2, z) else sound("eco_voce", x, 2, z) end
    tells(string.format("vvoce\t%d\t%.2f\t%s", wrong, T, s[1]))
    wrong = (right + math.random(2) - 1) % 3 + 1
end
-- The shadows of the fourth room: which mouth each goes into.
local function shadows()
    tells(string.format("vombre\t%d\t%d\t%.2f", right, wrong, T))
    sound("scarto", 0, 1, 0)
    wrong = (right + math.random(2) - 1) % 3 + 1
end

-- The square, and the way out of it.
function W.lights(p: number)
    if not on or room ~= P.LAST or lit or T < from then return end
    local x, _, z = core.player_pos(p)
    if x == nil or not W.inside(x) or (x - X - P.DOOR[1]) ^ 2 + (z - P.ROOMS[room].z - P.DOOR[3]) ^ 2 > 36 then return end
    lit, next_mark = true, T + 1.5
    says(0.3, "Bruno: «Un attimo. Si deve scaldare.»")
    sound("bruno_line12", P.DOOR[1], 2, P.DOOR[3])
    sound("ruggito", 0, 6, 0)
    tells(state())
end
function W.edge(): number return P.ROOMS[P.LAST].half - 11 * math.clamp(heat / HEAT, 0, 1) end
local function square(list: { number }, dt: number)
    local r = P.ROOMS[room]
    if not lit then return end
    if out == 0 then
        heat += dt
        if heat >= HEAT then
            out = T
            says(0.2, "È aperto. Fuori!")
            sound("portale", P.DOOR[1], 2, P.DOOR[3])
            tells(state())
        end
        if T > next_mark then
            next_mark = T + 1.5
            for _, p in list do
                local x, _, z = core.player_pos(p)
                if x == nil then continue end
                for n = 0, 2 do
                    local a, d = math.random() * 2 * math.pi, n * 3.4
                    local m = { x = x - X + math.cos(a) * d, z = z - r.z + math.sin(a) * d, t = T + 1.3 + n * 0.15 }
                    table.insert(marks, m)
                    tells(string.format("vmorso\t%.1f\t%.1f\t%.2f", m.x, m.z, m.t))
                end
            end
        end
    end
    for k = #marks, 1, -1 do
        local m = marks[k]
        if T < m.t then continue end
        table.remove(marks, k)
        sound("zanne_sotto", m.x, 1, m.z)
        for _, p in list do
            local x, y, z = core.player_pos(p)
            if x and (x - X - m.x) ^ 2 + (z - r.z - m.z) ^ 2 < 1.9 ^ 2 and y < G + 4 and T > (safe[p] or 0) then
                core.player_launch(p, 0, 9, 0, 0.7)
                heat = math.max(0, heat - 1.5)
                core.net.send(p, "botta")
                safe[p] = T + 1
            end
        end
    end
    local gone = false
    for _, p in list do
        local x, _, z = core.player_pos(p)
        if x == nil then continue end
        x, z = x - X, z - r.z
        if out > 0 and math.abs(x - P.DOOR[1]) < 1.6 and math.abs(z - P.DOOR[3]) < 1 then gone = true end
        -- Round the frame, which is on its edge, there is room till the end.
        local d = math.sqrt(x * x + (z + 7) ^ 2)
        if out == 0 and d > W.edge() + 6 then caught(p) end
    end
    if gone then
        core.storage_set("ventre", "9")
        on = false
        core.log("soglia: ventre passato")
        W.finished()
    end
end

local sweep = 0.0
function W.tick(t: number, dt: number)
    T = t
    if not on then return end
    local list = there()
    if #list == 0 then
        -- Left alone: it waits as it is.
        since += dt; from += dt; next_call += dt; next_voice += dt; shades += dt; listens += dt
        return
    end
    for k = #lines, 1, -1 do
        local s = lines[k]
        if T >= s.t then
            table.remove(lines, k)
            tells("dice\t" .. s.text)
        end
    end
    local r = P.ROOMS[room]
    for _, p in list do
        local x, y, z = core.player_pos(p)
        if x == nil then continue end
        x, z = x - X, z - r.z
        -- Whoever comes from far off may be here before the ground is, and sinks into it: out again.
        if P.room(z + r.z) ~= room or y < G - 6 or (y < G + 0.7 and T < (safe[p] or 0) + 2) then
            puts(p)
            continue
        end
        if room == P.LAST then continue end
        local side, deep, off = P.mouth(room, x, z)
        if side > 0 and deep > P.FOLD then
            folds(p, side, off)
            break
        end
        if PACE[room] > 0 and z > front - 0.3 then caught(p) end
    end
    if on and T > from then
        if room == P.LAST then square(list, dt)
        elseif PACE[room] > 0 then front -= PACE[room] * haste * dt end
    end
    if on and room < 3 then
        if T > next_call then
            next_call = T + SCREAM
            calls()
        end
        if T > next_voice then
            next_voice = T + (if room == 1 then 6.5 else 3.6)
            if room == 2 or turn > 1 then lies() end
        end
    elseif room == 3 then
        if not warned and T > listens - 1.3 then
            warned = true
            tells(string.format("vascolta\t%.2f", listens))
            sound("avviso", 0, 5, 0)
        end
        if T > listens then
            if T - dt <= listens then calls() end
            for _, p in list do
                local x, y, z = core.player_pos(p)
                if x == nil then continue end
                local was = last[p]
                last[p] = { x, y, z }
                if was and T > listens + 0.15 and (x - was[1]) ^ 2 + (y - was[2]) ^ 2 + (z - was[3]) ^ 2 > (0.8 * dt) ^ 2 then
                    tells(string.format("vmorso\t%.1f\t%.1f\t%.2f", x - X, z - r.z, T))
                    caught(p)
                end
            end
            if T > listens + 2.4 then
                listens, warned, last = T + 4.2 + math.random() * 1.6, false, {}
            end
        end
    elseif room == 4 and T > shades then
        shades = T + 7.5
        shadows()
    end
    sweep -= dt
    if sweep > 0 then return end
    sweep = 0.25
    tells(state())
end
return W
