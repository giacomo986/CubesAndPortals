--!strict
-- A dialogue with the story's characters, for any scene: copy this file and
-- screen.luau with faces.luau into the scene's mod. This half runs on the
-- server and plays a scene to one player, line by line: the face and the
-- murmur of whoever speaks, and what to write on that player's screen, sent on
-- the mod's own channel. screen.luau draws it there and sends back "next" (a
-- click: the line is read) or "pick <n>" (an answer chosen).
--
-- It is heard by whoever else is about: they have the same lines and answers on
-- their screens, and T.with(scene) says who they are, so that what the scene
-- brings (a thing given, a step of the story) is brought to them all. The one it
-- was started for turns the lines and chooses; if they take too long over an
-- answer anybody may, and if they go, somebody who is there takes their place.
--
-- A scene is a list of steps, one after the other:
--   { who = "pepe", look = "happy", say = "..." }   a line, with the face it is said with;
--                                                   to = "bruno" is said to him, half turned,
--                                                   and to = "away" looking aside until their next line
--   { ask = { { "an answer", { steps } }, ... } }   the player chooses, up to four; then those steps
--     silent = { steps }                            and if a minute goes by with no answer: these, then
--                                                   on with the scene (without it the first answer is taken)
--   { wait = 30 }                                   nothing said for that many ticks; with who and look, a face only
--   { run = function(scene) ... end }               anything else: a puff of smoke, a walk
local F = require("./faces")

local CHARS = 1.1        -- letters said in a tick (20 a second)
local READ = 22          -- ticks a line stays after it is said, and
local READ_CHAR = 0.5    -- for each of its letters
local FAR, GONE = 7, 24  -- nodes: past the first the next line waits, past the second the scene ends
local ANSWER_FOR = 1200  -- ticks an answer is waited for; then `silent`, or the first one
local HEARS, LOST = 9, 14   -- nodes from who speaks: others begin to hear it, and hear it no more
local ANYBODY = 300      -- ticks after which any of them may answer

-- `beat`: how many ticks the voice's sound lasts, `up`: how high the mouth is.
-- `lines`: recorded lines by their text; a line found there is played once, whole,
-- instead of the murmur, and the mouth moves as long as it lasts.
export type Line = { sound: string, ticks: number }
export type Actor = {
    id: number, name: string, colour: string, voice: string, beat: number, up: number, face: F.Face,
    lines: { [string]: Line }?,
}
export type Step = {
    who: string?, to: string?, look: string?, say: string?, wait: number?,
    ask: { { any } }?, silent: { Step }?, run: ((Scene) -> ())?,
}
export type Scene = {
    player: number, actors: { [string]: Actor },
    todo: { Step },                -- what is left, the next one first
    ends: number, reads: number,   -- when this step is over, and when a click may end it
    ask: { { any } }?, silent: { Step }?,
    speaker: string, to: string?, away: string?, murmurs: number, murmur_at: number,
    others: { [number]: boolean }, -- who hears it, besides the player
    shown: { string }, asked_at: number,   -- what is on their screens, for whoever comes up
    seen: ((number, boolean) -> ())?,      -- called as each of them, the player too, comes into it and goes out
    done: (Scene, boolean) -> (),  -- once, at the end: true if it was played to the last line
    off: boolean?,                 -- the player has walked off, and has their screen and their clicks back
}

local T = {}
local playing: { [number]: Scene } = {}   -- by player
local hearing: { [number]: Scene } = {}   -- by each of the others
local now = 0

-- To everybody there; kept, for whoever comes up in the middle of it.
local function send(s: Scene, ...: string)
    s.shown = { ... }
    local text = table.concat(s.shown, "\t")
    core.net.send(s.player, text)
    for q in s.others do core.net.send(q, text) end
end

-- Everybody it is played to, the player it was started for first.
function T.with(s: Scene): { number }
    local list = { s.player }
    for q in s.others do table.insert(list, q) end
    return list
end

local function joins(s: Scene, q: number)
    s.others[q], hearing[q] = true, s
    core.net.send(q, "hear\t" .. core.player_name(s.player))
    if s.shown[1] then core.net.send(q, table.concat(s.shown, "\t")) end
    if s.ask and now - s.asked_at >= ANYBODY then core.net.send(q, "free") end
    if s.seen then s.seen(q, true) end
end
local function parts(s: Scene, q: number)
    s.others[q], hearing[q] = nil, nil
    core.net.send(q, "end")
    if s.seen then s.seen(q, false) end
end

local function close(s: Scene, whole: boolean)
    if playing[s.player] ~= s then return end
    playing[s.player] = nil
    for q in s.others do hearing[q] = nil end
    send(s, "end")
    if s.seen then for _, q in T.with(s) do s.seen(q, false) end end
    s.done(s, whole)
end

-- How far a player is from the nearest of those who speak.
local function far_from(s: Scene, q: number): number
    local px, py, pz = core.player_pos(q)
    local near = math.huge
    if px == nil then return near end
    for _, a in s.actors do
        local x, y, z = core.mob_pos(a.id)
        if x then near = math.min(near, math.sqrt((x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2)) end
    end
    return near
end
local function gathers(s: Scene)
    for q in table.clone(s.others) do if far_from(s, q) > LOST then parts(s, q) end end
    for _, q in core.players() do
        if q ~= s.player and playing[q] == nil and hearing[q] == nil and core.health(q) > 0 and far_from(s, q) <= HEARS then joins(s, q) end
    end
end
-- The player has gone: whoever is nearest of the others, and within that, is spoken to instead.
local function hands_over(s: Scene, within: number): boolean
    local to, near = 0, within
    for q in s.others do
        local d = far_from(s, q)
        if d < near then to, near = q, d end
    end
    if to == 0 then return false end
    local old = s.player
    playing[old], playing[to] = nil, s
    s.others[to], hearing[to] = nil, nil
    s.player, s.off = to, false
    core.net.send(old, "end")
    if s.seen then s.seen(old, false) end
    core.net.send(to, "hear\t")
    for q in s.others do core.net.send(q, "hear\t" .. core.player_name(to)) end
    return true
end

function T.start(player: number, actors: { [string]: Actor }, steps: { Step }, done: (Scene, boolean) -> (), seen: ((number, boolean) -> ())?)
    local old = playing[player]
    if old then close(old, false) end
    local heard = hearing[player]
    if heard then parts(heard, player) end
    local s: Scene = {
        others = {}, shown = {}, asked_at = 0, seen = seen,
        player = player, actors = actors, todo = table.clone(steps), ends = 0, reads = 0,
        speaker = "", murmurs = 0, murmur_at = 0, done = done,
    }
    playing[player] = s
    if seen then seen(player, true) end
    gathers(s)
end

function T.stop(player: number)
    local s = playing[player]
    if s then close(s, false) end
end

-- The scene a player is in, theirs or one they hear.
function T.of(player: number): Scene?
    return playing[player] or hearing[player]
end
-- Whether that creature is speaking to anybody.
function T.about(id: number): boolean
    for _, s in playing do
        for _, a in s.actors do if a.id == id then return true end end
    end
    return false
end

-- Answer n, or with none the silence's steps; then the rest of the scene.
local function take(s: Scene, n: number?, by: number?)
    local steps = if n then (s.ask :: { { any } })[n][2] else s.silent :: { Step }
    -- What was answered, for those who did not choose it.
    if n and by then
        for _, q in T.with(s) do
            if q ~= by then core.net.send(q, `took\t{core.player_name(by)}\t{(s.ask :: { { any } })[n][1]}`) end
        end
    end
    s.ask, s.silent = nil, nil
    s.ends = now
    local rest = s.todo
    s.todo = table.clone(steps)
    for _, step in rest do table.insert(s.todo, step) end
    if n == nil then send(s, "hush") end   -- the answers off the screen
end

local function begin(s: Scene, step: Step)
    s.ends, s.reads, s.to = now, now, step.to
    if step.to == "away" then
        s.away = step.who
    elseif step.who and step.who == s.away then
        s.away = nil
    end
    local a = if step.who then s.actors[step.who] else nil
    if a and step.look then F.feel(a.face, step.look, 0) end
    if a and step.say then
        local letters = utf8.len(step.say) or #step.say
        local said = math.ceil(letters / CHARS)
        local line = if a.lines then a.lines[step.say] else nil
        local voiced: number
        if line then
            -- The recorded line, once; the words on the screen keep pace with it.
            said = line.ticks
            s.speaker, s.murmurs = step.who :: string, 0
            local x, y, z = core.mob_pos(a.id)
            if x then core.play_sound(line.sound, x, y + a.up, z) end
            voiced = line.ticks
        else
            -- Whole murmurs, so that the mouth and the voice stop together.
            local n = math.max(1, math.ceil(letters / CHARS / a.beat))
            s.speaker, s.murmurs, s.murmur_at = step.who :: string, n, now
            voiced = n * a.beat
        end
        F.talk(a.face, voiced)
        -- With others there the line is left them long enough to be read.
        s.reads = now + (if next(s.others) then 10 + math.ceil(letters / CHARS * 0.6) else 4)
        s.ends = now + math.max(said, voiced) + READ + math.floor(letters * READ_CHAR)
        send(s, "say", a.name, a.colour, tostring(said), step.say)
    elseif step.ask then
        s.ask, s.silent, s.asked_at = step.ask, step.silent, now
        s.ends = now + ANSWER_FOR
        local texts = {}
        for _, answer in step.ask do table.insert(texts, answer[1]) end
        send(s, "ask", table.unpack(texts))
    elseif step.wait then
        s.speaker, s.murmurs = step.who or "", 0
        s.ends, s.reads = now + step.wait, now + step.wait
        send(s, "hush")
    end
    if step.run then step.run(s) end
end

-- What a player's screen says: theirs to make up, so only these two words.
function T.heard(player: number, text: string)
    local s = playing[player]
    if s == nil then
        s = hearing[player]
        if s == nil or text == "next" or now - s.asked_at < ANYBODY then return end
    end
    if text == "next" then
        if s.ask == nil and now >= s.reads and now < s.ends then
            s.ends = now
            s.murmurs = 0
            local a = s.actors[s.speaker]
            if a then F.talk(a.face, 0) end
        end
        return
    end
    local n = tonumber(string.match(text, "^pick ([1-4])$") or "")
    if n and s.ask and s.ask[n] then take(s, n, player) end
end

-- Everybody looks at the player; who speaks to another, at between the two.
local function look_about(s: Scene, px: number, pz: number)
    for who, a in s.actors do
        local x, z = px, pz
        local other = if who == s.speaker and s.to then s.actors[s.to] else nil
        if other then
            local ox, _, oz = core.mob_pos(other.id)
            if ox then x, z = (px + ox) / 2, (pz + oz) / 2 end
        elseif who == s.away then
            local ax, _, az = core.mob_pos(a.id)
            if ax then x, z = ax - (pz - az), az + (px - ax) end   -- a quarter turn from the player
        end
        if not core.mob_going(a.id) then core.mob_face(a.id, x, z) end
    end
end

-- Every tick. The faces are ticked by the scene's mod, with any others it has.
function T.tick()
    now += 1
    for player, s in table.clone(playing) do
        local px, py, pz = core.player_pos(player)
        local near = math.huge
        for _, a in s.actors do
            local x, y, z = core.mob_pos(a.id)
            if x == nil then
                near = -1   -- one of them is no more
                break
            end
            if px then near = math.min(near, math.sqrt((x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2)) end
        end
        if near < 0 or (px == nil or near > GONE) and not hands_over(s, LOST) then
            close(s, false)
            continue
        end
        if s.player ~= player then continue end
        if now % 5 == 0 then gathers(s) end
        if s.ask and now - s.asked_at == ANYBODY then for q in s.others do core.net.send(q, "free") end end
        local a = s.actors[s.speaker]
        if a and s.murmurs > 0 and now >= s.murmur_at then
            s.murmurs -= 1
            s.murmur_at = now + a.beat
            local x, y, z = core.mob_pos(a.id)
            if x then core.play_sound(a.voice, x, y + a.up, z) end
        end
        px, py, pz = core.player_pos(s.player)
        if px == nil then continue end
        if now % 10 == 0 then look_about(s, px, pz) end
        -- Walked off: it goes on with somebody who stayed. With nobody, the box and the clicks are theirs again (a portal
        -- gun shoots with them), until they are back.
        local off = near > FAR and (s.ask ~= nil or now >= s.ends)
        if off and next(s.others) and hands_over(s, FAR) then continue end
        if off ~= (s.off == true) then
            s.off = off
            if off then core.net.send(s.player, "end") elseif s.ask then core.net.send(s.player, table.concat(s.shown, "\t")) end
        end
        if now < s.ends then continue end
        if s.ask then take(s, if s.silent then nil else 1) end
        if near > FAR then continue end   -- walked off: said when they are back
        local step = table.remove(s.todo, 1)
        if step then begin(s, step) else close(s, true) end
    end
end

return T
